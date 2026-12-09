import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_cat_art.dart';
import 'package:hukuk_reels/features/garden/garden_decor_built.dart';
import 'package:hukuk_reels/features/garden/garden_extras.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_px.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

/// `--dart-define=PREVIEW=1` verilirse 6× temas sayfaları ve 4× sahne PNG'leri
/// önizleme klasörüne yazılır.
const _previewEnabled =
    String.fromEnvironment('PREVIEW') == '1' || bool.fromEnvironment('PREVIEW');

const _previewDir =
    '/private/tmp/claude-501/s/303793203869/scratchpad/agents/v2/preview/built';

const _orderedKinds = [
  'picketFence',
  'gardenArch',
  'gazebo',
  'swing',
  'birdhouse',
  'fountain',
  'mailbox',
  'signpost',
  'barrel',
  'crates',
  'haystack',
  'scarecrow',
  'picnic',
  'toolShed',
  'planter',
  'apiary',
  'woodpile',
];

bool _sameCanvas(PixelCanvas a, PixelCanvas b) {
  if (a.width != b.width || a.height != b.height) return false;
  for (var y = 0; y < a.height; y++) {
    for (var x = 0; x < a.width; x++) {
      if (a.pixel(x, y) != b.pixel(x, y)) return false;
    }
  }
  return true;
}

List<int> _opaqueXsOnRow(PixelCanvas c, int y) {
  final xs = <int>[];
  for (var x = 0; x < c.width; x++) {
    if (c.pixel(x, y).a > 0) xs.add(x);
  }
  return xs;
}

Future<void> _saveScaled(PixelCanvas src, String path, int scale) async {
  final img = await src.toImage();
  final outW = src.width * scale;
  final outH = src.height * scale;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawImageRect(
    img,
    ui.Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
    ui.Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
    ui.Paint()
      ..filterQuality = ui.FilterQuality.none
      ..isAntiAlias = false,
  );
  img.dispose();
  final picture = recorder.endRecording();
  final out = await picture.toImage(outW, outH);
  final bytes = await out.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  out.dispose();
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes!.buffer.asUint8List());
}

Future<void> _writeContactSheet(
  String path,
  List<List<(PixelCanvas, ui.Color)>> rows, {
  int scale = 6,
  int pad = 4,
  ui.Color sheetBg = const ui.Color(0xFF5D656E),
}) async {
  var maxRowW = 0;
  var totalH = pad;
  final rowHeights = <int>[];
  for (final row in rows) {
    var rw = pad;
    var rh = 0;
    for (final (sprite, _) in row) {
      rw += sprite.width + pad;
      rh = max(rh, sprite.height);
    }
    maxRowW = max(maxRowW, rw);
    rowHeights.add(rh);
    totalH += rh + pad;
  }

  final sheet = PixelCanvas(maxRowW, totalH);
  sheet.fillRect(
    ui.Rect.fromLTWH(0, 0, maxRowW.toDouble(), totalH.toDouble()),
    sheetBg,
  );

  var cy = pad;
  for (var r = 0; r < rows.length; r++) {
    final row = rows[r];
    final rh = rowHeights[r];
    var cx = pad;
    for (final (sprite, cellBg) in row) {
      sheet.fillRect(
        ui.Rect.fromLTWH(
          (cx - 1).toDouble(),
          (cy - 1).toDouble(),
          (sprite.width + 2).toDouble(),
          (rh + 2).toDouble(),
        ),
        cellBg,
      );
      final dy = cy + (rh - sprite.height);
      sheet.blit(sprite, cx, dy);
      cx += sprite.width + pad;
    }
    cy += rh + pad;
  }

  await _saveScaled(sheet, path, scale);
}

PixelCanvas _buildScene(GardenTime t) {
  const w = 260, h = 158;
  final px = GPx.size(w, h, t.shade);
  final rng = Random(42);

  // Zemin: oyun paletiyle çimen veya kar.
  final (base, light, dark) = t.winter
      ? (
          const ui.Color(0xFFF2F7FD),
          const ui.Color(0xFFFFFFFF),
          const ui.Color(0xFFC3D3EA),
        )
      : (
          const ui.Color(0xFF5AAE3B),
          const ui.Color(0xFF76C653),
          const ui.Color(0xFF438A2C),
        );
  px.r(0, 0, w, h, base);
  for (var i = 0; i < 420; i++) {
    final gx = rng.nextInt(w - 3);
    final gy = 4 + rng.nextInt(h - 6);
    if (t.winter) {
      px.r(gx, gy, 3 + rng.nextInt(4), 1, dark);
      px.p(gx + 1, gy - 1, light);
    } else {
      px.p(gx, gy, dark);
      px.r(gx + 1, gy - 1, 1, 2, light);
      px.p(gx + 2, gy, dark);
    }
  }

  // Basit parke patika (kemer ve posta kutusunun yolu).
  final pathMid =
      t.winter ? const ui.Color(0xFF9EA6B6) : const ui.Color(0xFFC6BA9E);
  final pathDk =
      t.winter ? const ui.Color(0xFF7C8496) : const ui.Color(0xFF9F9278);
  px.r(108, 40, 22, 114, pathMid);
  px.r(108, 40, 1, 114, pathDk);
  px.r(129, 40, 1, 114, pathDk);
  px.r(24, 92, 212, 14, pathMid);
  px.r(24, 92, 212, 1, pathDk);
  px.r(24, 105, 212, 1, pathDk);

  final sprites = <(int, int, PixelCanvas)>[];
  void put(int fx, int fy, PixelCanvas c) => sprites.add((fy, fx, c));
  void putBuilt(String kind, int fx, int fy, {int v = 0}) =>
      put(fx, fy, paintBuiltDecor(kind, v, t));

  // Üst sıra: yan yana 3'er çit (kesintisiz döşeme testi!), çardak, kemer, alet kulübesi.
  for (var i = 0; i < 3; i++) {
    putBuilt('picketFence', 20 + i * 24, 24, v: 0);
  }
  putBuilt('gazebo', 194, 52);
  putBuilt('gardenArch', 119, 54);
  putBuilt('toolShed', 56, 62);
  putBuilt('woodpile', 84, 62);
  putBuilt('barrel', 34, 64, v: 0);
  putBuilt('barrel', 24, 68, v: 1);

  // Orta sıra: var olan referanslar (kuyu, bank, kedi kulübesi, kedi) + yeni eşyalar.
  put(152, 74, paintWell(t));
  putBuilt('fountain', 119, 88);
  putBuilt('swing', 230, 86);
  putBuilt('birdhouse', 16, 86, v: 0);
  putBuilt('birdhouse', 248, 86, v: 1);
  putBuilt('mailbox', 102, 88);
  putBuilt('signpost', 142, 92);

  // Alt sıra: kedi ölçek kıyası + bank + meyve ağacı + tarla/piknik eşyaları + rustik çit dizisi.
  put(66, 122, paintBench(t));
  put(38, 124, paintFruitTree(t, variant: 0));
  put(58, 126, paintCat(CatPose.sit, t.soft));
  put(46, 65,
      paintCat(CatPose.sit, t.soft)); // Alet kulübesi kapısı ölçek kıyası
  put(118, 118, paintCat(CatPose.walk0, t.soft));
  put(170, 124, paintWheelbarrow(t));

  putBuilt('picnic', 118, 146);
  putBuilt('scarecrow', 194, 134);
  putBuilt('haystack', 222, 136);
  putBuilt('crates', 244, 138);
  putBuilt('apiary', 16, 136);
  putBuilt('planter', 28, 152, v: 0);
  putBuilt('planter', 54, 152, v: 1);
  putBuilt('planter', 80, 152, v: 2);

  // Rustik çit (v1) yan yana 3 parça.
  for (var i = 0; i < 3; i++) {
    putBuilt('picketFence', 176 + i * 24, 152, v: 1);
  }

  // Derinlik sırası (ayak y'sine göre).
  sprites.sort((a, b) => a.$1.compareTo(b.$1));
  for (final (fy, fx, c) in sprites) {
    px.c.blit(c, fx - c.width ~/ 2, fy - (c.height - 1));
  }
  return px.c;
}

void main() {
  test('kBuiltKinds kataloğu eksiksiz ve 17 tür içerir', () {
    expect(kBuiltKinds, hasLength(17));
    expect(kBuiltKinds, containsAll(_orderedKinds));
    for (final kind in kBuiltKinds) {
      expect(kGardenKinds[kind], isNotNull, reason: 'Katalogda eksik: $kind');
    }
    expect(
      () => paintBuiltDecor(
        'unknownKind',
        0,
        const GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5),
      ),
      throwsArgumentError,
    );
  });

  test('her tür × varyant × mevsim tam boyutta, yere basılı ve deterministik',
      () {
    const times = [
      GardenTime(GardenSeason.spring, GardenPhase.day, false, 0.5),
      GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5),
      GardenTime(GardenSeason.autumn, GardenPhase.day, false, 0.5),
      GardenTime(GardenSeason.winter, GardenPhase.day, false, 0.5),
      GardenTime(GardenSeason.winter, GardenPhase.night, false, 0.5),
      GardenTime(GardenSeason.winter, GardenPhase.night, true, 0.5),
    ];

    for (final kind in _orderedKinds) {
      final spec = kGardenKinds[kind]!;
      for (var v = 0; v < spec.variants; v++) {
        for (final t in times) {
          final c1 = paintBuiltDecor(kind, v, t);
          final c2 = paintBuiltDecor(kind, v, t);

          // 1. Tam katalog boyutu.
          expect(c1.width, spec.w, reason: '$kind v$v genişlik');
          expect(c1.height, spec.h, reason: '$kind v$v yükseklik');

          // 2. Determinizm.
          expect(_sameCanvas(c1, c2), isTrue, reason: '$kind v$v determinizm');

          // 3. Alt satırda ayak noktası çevresinde opak pikseller.
          final footXs = _opaqueXsOnRow(c1, spec.ay);
          expect(footXs, isNotEmpty, reason: '$kind v$v alt satır boş');
          final centerOfFoot = (footXs.first + footXs.last) / 2.0;
          expect(
            (centerOfFoot - spec.ax).abs(),
            lessThanOrEqualTo(3.0),
            reason: '$kind v$v ayak merkezi ($centerOfFoot) != ax (${spec.ax})',
          );
          if (kind != 'gardenArch' && kind != 'swing') {
            final nearCenter = footXs.any((x) => (x - spec.ax).abs() <= 4);
            expect(
              nearCenter,
              isTrue,
              reason: '$kind v$v alt orta yakında piksel yok: $footXs',
            );
          }
        }
      }

      // Çoklu varyantlar birbirinden farklı olmalı.
      if (spec.variants > 1) {
        const summer =
            GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5);
        final first = paintBuiltDecor(kind, 0, summer);
        for (var v = 1; v < spec.variants; v++) {
          final other = paintBuiltDecor(kind, v, summer);
          expect(_sameCanvas(first, other), isFalse,
              reason: '$kind v0 ve v$v aynı');
        }
      }
    }
  });

  test('gece yanan ışıklar ve mevsimsel farklılıklar çalışır', () {
    const summerDay =
        GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5);
    const summerNight =
        GardenTime(GardenSeason.summer, GardenPhase.night, false, 0.5);
    const winterDay =
        GardenTime(GardenSeason.winter, GardenPhase.day, false, 0.5);
    const xmasNight =
        GardenTime(GardenSeason.winter, GardenPhase.night, true, 0.5);

    for (final kind in const [
      'gardenArch',
      'gazebo',
      'fountain',
      'crates',
      'haystack',
      'picnic',
      'toolShed',
      'planter',
      'woodpile',
    ]) {
      expect(
        _sameCanvas(
          paintBuiltDecor(kind, 0, summerDay),
          paintBuiltDecor(kind, 0, winterDay),
        ),
        isFalse,
        reason: '$kind yaz ile kış aynı olmamalı',
      );
    }

    // Alet kulübesi penceresi gece px.lit ile sıcak parlar.
    final shedNight = paintBuiltDecor('toolShed', 0, summerNight);
    final winPx = shedNight.pixel(18, 19);
    expect(winPx.r, greaterThan(0.9));
    expect(winPx.g, greaterThan(0.8));

    // Çardak ışık dizisi gece ve Noel'de parlak yanar (`px.lit`).
    final gazeboNight = paintBuiltDecor('gazebo', 0, summerNight);
    var litBulbs = 0;
    for (var y = 19; y <= 23; y++) {
      for (var x = 8; x <= 38; x++) {
        final p = gazeboNight.pixel(x, y);
        if (p.a > 0.9 && p.r > 0.95 && p.g > 0.85) litBulbs++;
      }
    }
    expect(litBulbs, greaterThanOrEqualTo(6));
    expect(
      _sameCanvas(
        paintBuiltDecor('gazebo', 0, winterDay),
        paintBuiltDecor('gazebo', 0, xmasNight),
      ),
      isFalse,
    );

    // Çit parçaları yan yana kesintisiz döşenir: iki uçtaki yarım direkler
    // aynı satırlarda buluşur.
    for (var v = 0; v < 2; v++) {
      final fence = paintBuiltDecor('picketFence', v, summerDay);
      for (var y = 1; y <= 10; y++) {
        expect(fence.pixel(0, y).a, greaterThan(0),
            reason: 'picketFence v$v sol yarım direk y=$y');
        expect(fence.pixel(23, y).a, greaterThan(0),
            reason: 'picketFence v$v sağ yarım direk y=$y');
      }
    }
  });

  test('PREVIEW=1 verilirse 6x temas sayfaları ve 4x sahne yazılır', () async {
    if (!_previewEnabled) return;

    const cols = [
      (
        GardenTime(GardenSeason.spring, GardenPhase.day, false, 0.5),
        ui.Color(0xFF6CBF4A),
      ),
      (
        GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5),
        ui.Color(0xFF5AAE3B),
      ),
      (
        GardenTime(GardenSeason.autumn, GardenPhase.day, false, 0.5),
        ui.Color(0xFF9AA64A),
      ),
      (
        GardenTime(GardenSeason.winter, GardenPhase.day, false, 0.5),
        ui.Color(0xFFE6EEF8),
      ),
      (
        GardenTime(GardenSeason.winter, GardenPhase.night, false, 0.5),
        ui.Color(0xFF5B6B8A),
      ),
      (
        GardenTime(GardenSeason.winter, GardenPhase.night, true, 0.5),
        ui.Color(0xFF475678),
      ),
    ];

    const grey = ui.Color(0xFF7D858E);
    final greyRows = <List<(PixelCanvas, ui.Color)>>[];
    final seasonalRows = <List<(PixelCanvas, ui.Color)>>[];

    for (final kind in _orderedKinds) {
      final spec = kGardenKinds[kind]!;
      final gRow = <(PixelCanvas, ui.Color)>[];
      final sRow = <(PixelCanvas, ui.Color)>[];
      for (var v = 0; v < spec.variants; v++) {
        for (final (t, bg) in cols) {
          final c = paintBuiltDecor(kind, v, t);
          gRow.add((c, grey));
          sRow.add((c, bg));
        }
      }
      greyRows.add(gRow);
      seasonalRows.add(sRow);
    }

    await _writeContactSheet('$_previewDir/sheet_6x.png', greyRows, scale: 6);
    await _writeContactSheet(
      '$_previewDir/sheet_seasonal_6x.png',
      seasonalRows,
      scale: 6,
    );

    const summerDay =
        GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5);
    const xmasNight =
        GardenTime(GardenSeason.winter, GardenPhase.night, true, 0.5);
    await _saveScaled(_buildScene(summerDay), '$_previewDir/scene_4x.png', 4);
    await _saveScaled(
      _buildScene(xmasNight),
      '$_previewDir/scene_winter_night_4x.png',
      4,
    );

    expect(File('$_previewDir/sheet_6x.png').existsSync(), isTrue);
    expect(File('$_previewDir/sheet_seasonal_6x.png').existsSync(), isTrue);
    expect(File('$_previewDir/scene_4x.png').existsSync(), isTrue);
    expect(File('$_previewDir/scene_winter_night_4x.png').existsSync(), isTrue);
  });
}
