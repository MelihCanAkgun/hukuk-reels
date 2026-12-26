import 'dart:ui' as ui;

import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/look2/garden/works.dart';
import 'package:hukuk_reels/features/look2/garden/works_anim.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'package:hukuk_reels/features/look2/look.dart';
import 'package:flutter_test/flutter_test.dart';

import 'check.dart';

const _kinds = [
  'stoneOven',
  'windmill',
  'feedMill',
  'dairy',
  'jamPot',
  'loom',
  'pastryTable',
];

/// Hareketi çizip boyanan yerin kutusunu döner (boşsa null). Ayak ([x], [y]).
Future<ui.Rect?> _painted(String kind,
    {required int level,
    required int dir,
    required double time,
    GardenPhase phase = GardenPhase.day,
    GardenSeason season = GardenSeason.summer,
    bool working = true}) async {
  const w = 120, h = 120, x = 60.0, y = 90.0;
  final rec = ui.PictureRecorder();
  final did = paintWorks2(ui.Canvas(rec), kind,
      x: x,
      y: y,
      level: level,
      dir: dir,
      working: working,
      t: GardenTime(season, phase, false, .5),
      time: time);
  expect(did, isTrue, reason: kind);
  final image = await rec.endRecording().toImage(w, h);
  final data = (await image.toByteData())!;
  var l = w, t = h, r = -1, b = -1;
  for (var py = 0; py < h; py++) {
    for (var px = 0; px < w; px++) {
      if (data.getUint8((py * w + px) * 4 + 3) == 0) continue;
      if (px < l) l = px;
      if (px > r) r = px;
      if (py < t) t = py;
      if (py > b) b = py;
    }
  }
  return r < 0 ? null : ui.Rect.fromLTRB(l - x, t - y, r + 1 - x, b + 1 - y);
}

void main() {
  tearDown(() => newLook.value = false);

  test('her tür, yön, seviye ve mevsim eski kutunun boyunda ve temiz', () {
    newLook.value = false;
    for (final kind in _kinds) {
      for (var dir = 0; dir < 3; dir++) {
        final old = lookBox(kind, dir);
        for (var lv = 1; lv <= 5; lv++) {
          for (final s in GardenSeason.values) {
            final p = worksPiece(kind, 0, dir, lv, s)!;
            final name = '$kind>$dir@$lv ${s.name}';
            expect((p.ax, p.ay), (old.ax, old.ay), reason: '$name ayağı');
            // Yapılarda birkaç malzeme bir arada: ev ve ahır testleriyle aynı
            // genişlikte sınır (24–34).
            checkPiece(name, p, old.w, old.h, tones: 27);
          }
        }
      }
    }
  });

  test('seviyeler ve yönler birbirinden ayrı resimlerdir', () {
    for (final kind in _kinds) {
      final seen = <String>{};
      for (var lv = 1; lv <= 5; lv++) {
        final a = worksPiece(kind, 0, 0, lv, GardenSeason.summer)!.art;
        expect(seen.add(String.fromCharCodes(a.cells)), isTrue,
            reason: '$kind $lv. seviye bir öncekinin aynısı');
      }
      final front = worksPiece(kind, 0, 0, 3, GardenSeason.summer)!.art;
      final side = worksPiece(kind, 0, 1, 3, GardenSeason.summer)!.art;
      final back = worksPiece(kind, 0, 2, 3, GardenSeason.summer)!.art;
      expect(side.cells, isNot(front.cells), reason: '$kind yan');
      expect(back.cells, isNot(front.cells), reason: '$kind arka');
      final winter = worksPiece(kind, 0, 0, 3, GardenSeason.winter)!.art;
      expect(winter.cells, isNot(front.cells), reason: '$kind kış');
    }
  });

  test('yeni görünüm kapalıyken ve başka türde hareket devralınmaz', () {
    final canvas = ui.Canvas(ui.PictureRecorder());
    bool call(String kind) => paintWorks2(canvas, kind,
        x: 0,
        y: 0,
        level: 1,
        dir: 0,
        working: true,
        t: const GardenTime(GardenSeason.summer, GardenPhase.day, false, .5),
        time: 1);
    newLook.value = false;
    expect(call('stoneOven'), isFalse);
    newLook.value = true;
    expect(call('stoneOven'), isTrue);
    expect(call('beehive'), isFalse);
  });

  test('hareket yapının üstünde kalır, boşta yalnız kanat döner', () async {
    newLook.value = true;
    for (final kind in _kinds) {
      for (var dir = 0; dir < 4; dir++) {
        final box = lookBox(kind, dir);
        for (var lv = 1; lv <= 5; lv++) {
          for (final time in const [0.2, 1.7, 3.4]) {
            final r = await _painted(kind, level: lv, dir: dir, time: time);
            if (r == null) continue;
            final name = '$kind>$dir@$lv $time: $r';
            expect(r.left, greaterThanOrEqualTo(-box.ax - 2), reason: name);
            expect(r.right, lessThanOrEqualTo(box.w - box.ax + 2),
                reason: name);
            expect(r.bottom, lessThanOrEqualTo(1), reason: name);
            // Duman tuvalin biraz üstüne çıkabilir.
            expect(r.top, greaterThanOrEqualTo(-box.ay - 16), reason: name);
          }
        }
      }
      final idle =
          await _painted(kind, level: 3, dir: 0, time: 1, working: false);
      expect(idle != null, kind == 'windmill', reason: '$kind boşta');
    }
  });

  test('kanatlar döner; gece ve kışın da çizilir', () async {
    newLook.value = true;
    for (var dir = 0; dir < 3; dir++) {
      final a = worksSail(3, dir, 0, GardenSeason.summer);
      final b = worksSail(3, dir, 3, GardenSeason.summer);
      expect(a.cells, isNot(b.cells), reason: 'yön $dir');
      expect(a.cells.any((c) => c != 0), isTrue, reason: 'yön $dir boş');
    }
    for (final phase in GardenPhase.values) {
      final r = await _painted('windmill',
          level: 5, dir: 2, time: 2, phase: phase, season: GardenSeason.winter);
      expect(r, isNotNull);
    }
  });

  test('önizleme', () async {
    for (final s in const [GardenSeason.summer, GardenSeason.winter]) {
      await sheet(
          'tarla_atolyeler_${s.name}',
          [
            for (final kind in _kinds)
              for (final lv in const [1, 2, 3, 4, 5])
                worksPiece(kind, 0, 0, lv, s)!,
          ],
          width: 280);
    }
    expect(Tone.values, isNotEmpty);
  });
}
