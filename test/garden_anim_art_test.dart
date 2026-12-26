import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_anim_art.dart';
import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _animatedKinds = [
  'fountain',
  'birdBath',
  'pinwheel',
  'kiddiePool',
  'firePit',
];

const _nonAnimatedKinds = [
  'bench',
  'lamp',
  'windmill',
  'barn',
  'cropPlot',
  'unknownKind',
];

const _springDay = GardenTime(GardenSeason.spring, GardenPhase.day, false, .5);
const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _autumnNight =
    GardenTime(GardenSeason.autumn, GardenPhase.night, false, .5);
const _winterDay = GardenTime(GardenSeason.winter, GardenPhase.day, true, .5);
const _winterNight =
    GardenTime(GardenSeason.winter, GardenPhase.night, true, .5);

const _allTimes = [
  _springDay,
  _summerDay,
  _autumnNight,
  _winterDay,
  _winterNight,
];

/// Sabit eşya resmi + üstüne [paintKindAnim] çizilmiş tek kare (1× ölçek).
Future<ui.Image> _renderFrame({
  required String kind,
  required int level,
  required int dir,
  required int variant,
  required double t,
  required int seed,
  required GardenTime time,
  required ui.Color bg,
  bool withAnim = true,
}) async {
  final look = paintLook(kind, variant, dir, level, time);
  final baseImg = await look.toImage();
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  final w = look.width.toDouble();
  final h = look.height.toDouble();
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = bg,
  );
  canvas.drawImage(baseImg, ui.Offset.zero, ui.Paint()..isAntiAlias = false);
  if (withAnim) {
    paintKindAnim(
      canvas,
      kind,
      x: 0,
      y: 0,
      level: level,
      dir: dir,
      variant: variant,
      t: t,
      seed: seed,
      time: time,
    );
  }
  final pic = rec.endRecording();
  final out = await pic.toImage(look.width, look.height);
  pic.dispose();
  baseImg.dispose();
  return out;
}

/// Satır satır [ui.Image] listesini piksel-keskin [scale] kat büyütüp PNG yazar.
Future<void> _writeImageSheet(
  String path,
  List<List<ui.Image>> rows, {
  int scale = 6,
  int pad = 3,
  ui.Color bg = const ui.Color(0xFF4F7A46),
}) async {
  var w = 0;
  var h = pad;
  final rh = <int>[];
  for (final row in rows) {
    var rw = pad;
    var hh = 0;
    for (final img in row) {
      rw += img.width + pad;
      hh = max(hh, img.height);
    }
    w = max(w, rw);
    rh.add(hh);
    h += hh + pad;
  }

  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, (w * scale).toDouble(), (h * scale).toDouble()),
    ui.Paint()..color = bg,
  );
  final paint = ui.Paint()
    ..isAntiAlias = false
    ..filterQuality = ui.FilterQuality.none;

  var cy = pad;
  for (var r = 0; r < rows.length; r++) {
    var cx = pad;
    for (final img in rows[r]) {
      final dy = cy + rh[r] - img.height;
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        ui.Rect.fromLTWH(
          (cx * scale).toDouble(),
          (dy * scale).toDouble(),
          (img.width * scale).toDouble(),
          (img.height * scale).toDouble(),
        ),
        paint,
      );
      cx += img.width + pad;
    }
    cy += rh[r] + pad;
  }

  final pic = rec.endRecording();
  final out = await pic.toImage(w * scale, h * scale);
  final data = await out.toByteData(format: ui.ImageByteFormat.png);
  pic.dispose();
  out.dispose();
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  test('hasKindAnim yalnız desteklenen türler için true döner', () {
    for (final kind in _animatedKinds) {
      expect(hasKindAnim(kind), isTrue, reason: '$kind animasyonlu olmalı');
    }
    for (final kind in _nonAnimatedKinds) {
      expect(hasKindAnim(kind), isFalse, reason: '$kind animasyonsuz olmalı');
    }
  });

  test('paintKindAnim her tür × seviye × yön × mevsim/gece hata fırlatmaz', () {
    for (final kind in [..._animatedKinds, ..._nonAnimatedKinds]) {
      final dirs = kind == 'unknownKind' ? const [0] : facingCycle(kind);
      for (final dir in dirs) {
        for (var lv = 0; lv <= kLookMaxLevel + 1; lv++) {
          for (final time in _allTimes) {
            for (final t in const [0.0, 0.17, 1.5, 99.9, -2.5, double.nan]) {
              final rec = ui.PictureRecorder();
              final canvas = ui.Canvas(rec);
              expect(
                () => paintKindAnim(
                  canvas,
                  kind,
                  x: 12,
                  y: 24,
                  level: lv,
                  dir: dir,
                  variant: 0,
                  t: t,
                  seed: 42,
                  time: time,
                ),
                returnsNormally,
                reason: '$kind lv$lv dir$dir t=$t $time',
              );
              rec.endRecording().dispose();
            }
          }
        }
      }
    }
  });

  testWidgets('animasyon kareleri zamana göre değişir, kışın su donuk kalır',
      (tester) async {
    await tester.runAsync(() async {
      // Çeşme (gündüz): farklı anlarda çizim değişmeli
      final f0 = await _renderFrame(
        kind: 'fountain',
        level: 1,
        dir: 0,
        variant: 0,
        t: 0.0,
        seed: 0,
        time: _springDay,
        bg: const ui.Color(0xFF7FB069),
      );
      final f1 = await _renderFrame(
        kind: 'fountain',
        level: 1,
        dir: 0,
        variant: 0,
        t: 0.35,
        seed: 0,
        time: _springDay,
        bg: const ui.Color(0xFF7FB069),
      );
      final b0 = (await f0.toByteData())!.buffer.asUint8List();
      final b1 = (await f1.toByteData())!.buffer.asUint8List();
      expect(b0, isNot(equals(b1)),
          reason: 'çeşme animasyonu zamana göre değişmeli');
      f0.dispose();
      f1.dispose();

      // Kışın su türleri donuk kalır (statik kareyle birebir aynı)
      for (final waterKind in const ['fountain', 'birdBath', 'kiddiePool']) {
        final stat = await _renderFrame(
          kind: waterKind,
          level: 1,
          dir: 0,
          variant: 0,
          t: 0.25,
          seed: 7,
          time: _winterDay,
          bg: const ui.Color(0xFF8CA0B8),
          withAnim: false,
        );
        final anim = await _renderFrame(
          kind: waterKind,
          level: 1,
          dir: 0,
          variant: 0,
          t: 0.25,
          seed: 7,
          time: _winterDay,
          bg: const ui.Color(0xFF8CA0B8),
          withAnim: true,
        );
        final bs = (await stat.toByteData())!.buffer.asUint8List();
        final ba = (await anim.toByteData())!.buffer.asUint8List();
        expect(ba, equals(bs), reason: '$waterKind kışın donuk kalmalı');
        stat.dispose();
        anim.dispose();
      }
    });
  });

  testWidgets('canlı katman her yönde çizimin üstünde kalır', (tester) async {
    await tester.runAsync(() async {
      for (final kind in _animatedKinds) {
        final tiered = kTieredKinds.contains(kind);
        for (var lv = 1; lv <= (tiered ? kLookMaxLevel : 1); lv++) {
          for (final dir in const [0, 1, 2]) {
            final look = paintLook(kind, 0, dir, lv, _summerDay);
            for (var k = 0; k < 24; k++) {
              final rec = ui.PictureRecorder();
              paintKindAnim(ui.Canvas(rec), kind,
                  x: 0,
                  y: 0,
                  level: lv,
                  dir: dir,
                  variant: 0,
                  t: k / 8 + .01,
                  seed: 0,
                  time: _summerDay);
              final pic = rec.endRecording();
              final img = await pic.toImage(look.width, look.height);
              final data = (await img.toByteData())!;
              pic.dispose();
              img.dispose();
              // Fıskiye ve alev havaya çıkar; altındaki her şey resimdedir.
              final airY =
                  switch (kind) { 'fountain' => 14, 'firePit' => 13, _ => 0 };
              for (var y = airY; y < look.height; y++) {
                for (var x = 0; x < look.width; x++) {
                  if (data.getUint8((y * look.width + x) * 4 + 3) == 0) {
                    continue;
                  }
                  expect(look.pixel(x, y).a, greaterThan(0),
                      reason: '$kind sv$lv yön$dir ($x,$y) boşlukta');
                }
              }
            }
          }
        }
      }
    });
  });

  testWidgets('dört yönün canlı kareleri (göz denetimi)', (tester) async {
    if (!previewEnabled) return;
    const out = String.fromEnvironment('OUT', defaultValue: 'build/previews');
    await tester.runAsync(() async {
      for (final kind in _animatedKinds) {
        final rows = <List<ui.Image>>[];
        for (var lv = 1; lv <= (kTieredKinds.contains(kind) ? 5 : 1); lv++) {
          rows.add([
            for (final dir in const [1, 2])
              for (var k = 0; k < 4; k++)
                await _renderFrame(
                    kind: kind,
                    level: lv,
                    dir: dir,
                    variant: 0,
                    t: k * .27 + .01,
                    seed: 0,
                    time: _summerDay,
                    bg: const ui.Color(0xFF7FB069))
          ]);
        }
        await _writeImageSheet('$out/anim_$kind.png', rows, scale: 5);
      }
    });
  });

  testWidgets('önizleme PNG şeritleri (--dart-define=PREVIEW=1)',
      (tester) async {
    if (!previewEnabled) return;

    await tester.runAsync(() async {
      // 1) fountain: L1..L5 gündüz + L5 gece (sabit + 6 animasyon karesi)
      final fountainRows = <List<ui.Image>>[];
      for (var lv = 1; lv <= kLookMaxLevel; lv++) {
        final row = <ui.Image>[
          await _renderFrame(
            kind: 'fountain',
            level: lv,
            dir: 0,
            variant: 0,
            t: 0,
            seed: 0,
            time: _springDay,
            bg: const ui.Color(0xFF7FB069),
            withAnim: false,
          ),
        ];
        for (var k = 0; k < 6; k++) {
          row.add(await _renderFrame(
            kind: 'fountain',
            level: lv,
            dir: 0,
            variant: 0,
            t: k / 7.5 + 0.01,
            seed: 0,
            time: _springDay,
            bg: const ui.Color(0xFF7FB069),
          ));
        }
        fountainRows.add(row);
      }
      // L5 gece (büyülü parlayan su) + L1 kış (donuk)
      for (final (lv, time, bg) in const [
        (5, _autumnNight, ui.Color(0xFF232B4A)),
        (1, _winterDay, ui.Color(0xFF9EB4CC)),
      ]) {
        final row = <ui.Image>[
          await _renderFrame(
            kind: 'fountain',
            level: lv,
            dir: 0,
            variant: 0,
            t: 0,
            seed: 0,
            time: time,
            bg: bg,
            withAnim: false,
          ),
        ];
        for (var k = 0; k < 6; k++) {
          row.add(await _renderFrame(
            kind: 'fountain',
            level: lv,
            dir: 0,
            variant: 0,
            t: k / 7.5 + 0.01,
            seed: 0,
            time: time,
            bg: bg,
          ));
        }
        fountainRows.add(row);
      }
      await _writeImageSheet(
        'build/previews/anim/fountain.png',
        fountainRows,
        scale: 5,
      );
      for (final r in fountainRows) {
        for (final i in r) {
          i.dispose();
        }
      }

      // 2) birdBath: L1..L5 gündüz + L5 gece
      final bbRows = <List<ui.Image>>[];
      for (var lv = 1; lv <= kLookMaxLevel; lv++) {
        final row = <ui.Image>[
          await _renderFrame(
            kind: 'birdBath',
            level: lv,
            dir: 0,
            variant: 0,
            t: 0,
            seed: 0,
            time: _springDay,
            bg: const ui.Color(0xFF7FB069),
            withAnim: false,
          ),
        ];
        for (var k = 0; k < 6; k++) {
          row.add(await _renderFrame(
            kind: 'birdBath',
            level: lv,
            dir: 0,
            variant: 0,
            t: k / 5.0 + 0.01,
            seed: 0,
            time: _springDay,
            bg: const ui.Color(0xFF7FB069),
          ));
        }
        bbRows.add(row);
      }
      await _writeImageSheet(
        'build/previews/anim/birdBath.png',
        bbRows,
        scale: 6,
      );
      for (final r in bbRows) {
        for (final i in r) {
          i.dispose();
        }
      }

      // 3) pinwheel: ilkbahar + yaz + kış (sabit + 6 animasyon karesi)
      final pwRows = <List<ui.Image>>[];
      for (final (time, bg) in const [
        (_springDay, ui.Color(0xFF7FB069)),
        (_summerDay, ui.Color(0xFF7FB069)),
        (_winterDay, ui.Color(0xFF9EB4CC)),
      ]) {
        final row = <ui.Image>[
          await _renderFrame(
            kind: 'pinwheel',
            level: 1,
            dir: 0,
            variant: 0,
            t: 0,
            seed: 0,
            time: time,
            bg: bg,
            withAnim: false,
          ),
        ];
        for (var k = 0; k < 6; k++) {
          row.add(await _renderFrame(
            kind: 'pinwheel',
            level: 1,
            dir: 0,
            variant: 0,
            t: k / 8.0 + 0.01,
            seed: 0,
            time: time,
            bg: bg,
          ));
        }
        pwRows.add(row);
      }
      await _writeImageSheet(
        'build/previews/anim/pinwheel.png',
        pwRows,
        scale: 8,
      );
      for (final r in pwRows) {
        for (final i in r) {
          i.dispose();
        }
      }

      // 4) kiddiePool: yaz gündüz + gece
      final kpRows = <List<ui.Image>>[];
      for (final (time, bg) in const [
        (_summerDay, ui.Color(0xFF7FB069)),
        (_autumnNight, ui.Color(0xFF232B4A)),
      ]) {
        final row = <ui.Image>[
          await _renderFrame(
            kind: 'kiddiePool',
            level: 1,
            dir: 0,
            variant: 0,
            t: 0,
            seed: 0,
            time: time,
            bg: bg,
            withAnim: false,
          ),
        ];
        for (var k = 0; k < 6; k++) {
          row.add(await _renderFrame(
            kind: 'kiddiePool',
            level: 1,
            dir: 0,
            variant: 0,
            t: k / 4.0 + 0.01,
            seed: 0,
            time: time,
            bg: bg,
          ));
        }
        kpRows.add(row);
      }
      await _writeImageSheet(
        'build/previews/anim/kiddiePool.png',
        kpRows,
        scale: 7,
      );
      for (final r in kpRows) {
        for (final i in r) {
          i.dispose();
        }
      }

      // 5) firePit: L1..L5 gece
      final fpRows = <List<ui.Image>>[];
      for (var lv = 1; lv <= kLookMaxLevel; lv++) {
        final row = <ui.Image>[
          await _renderFrame(
            kind: 'firePit',
            level: lv,
            dir: 0,
            variant: 0,
            t: 0,
            seed: 0,
            time: _autumnNight,
            bg: const ui.Color(0xFF232B4A),
            withAnim: false,
          ),
        ];
        for (var k = 0; k < 6; k++) {
          row.add(await _renderFrame(
            kind: 'firePit',
            level: lv,
            dir: 0,
            variant: 0,
            t: k / 8.0 + 0.01,
            seed: 0,
            time: _autumnNight,
            bg: const ui.Color(0xFF232B4A),
          ));
        }
        fpRows.add(row);
      }
      await _writeImageSheet(
        'build/previews/anim/firePit.png',
        fpRows,
        scale: 6,
      );
      for (final r in fpRows) {
        for (final i in r) {
          i.dispose();
        }
      }

      for (final name in _animatedKinds) {
        expect(File('build/previews/anim/$name.png').existsSync(), isTrue);
      }
    });
  });
}
