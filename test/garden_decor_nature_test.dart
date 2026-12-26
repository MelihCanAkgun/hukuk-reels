import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_cat_art.dart';
import 'package:hukuk_reels/features/garden/garden_decor_nature.dart';
import 'package:hukuk_reels/features/garden/garden_extras.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_px.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

/// `--dart-define=PREVIEW=1` verilirse 6× temas sayfası ve 4× sahne PNG'leri
/// yazılır.
const _previewFlag = String.fromEnvironment('PREVIEW');
const _previewDir =
    '/private/tmp/claude-501/s/303793203869/scratchpad/agents/v2/preview/nature';

const _orderedKinds = [
  'oak',
  'birch',
  'cherry',
  'smallPine',
  'bush',
  'hedge',
  'flowerBed',
  'roseBush',
  'sunflowers',
  'lavender',
  'tallGrass',
  'reeds',
  'stump',
  'log',
  'pumpkins',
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

bool _hasOpaqueNearFoot(PixelCanvas c, int ax, int ay) {
  for (var dy = -2; dy <= 0; dy++) {
    final y = ay + dy;
    if (y < 0 || y >= c.height) continue;
    for (var dx = -2; dx <= 2; dx++) {
      final x = ax + dx;
      if (x < 0 || x >= c.width) continue;
      if (c.pixel(x, y).a > 0) return true;
    }
  }
  return false;
}

Future<void> _writeCanvasPng(
  String path,
  PixelCanvas src, {
  int scale = 4,
}) async {
  final outW = src.width * scale;
  final outH = src.height * scale;
  final img = await src.toImage();

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint()
    ..filterQuality = ui.FilterQuality.none
    ..isAntiAlias = false;

  canvas.drawImageRect(
    img,
    ui.Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
    ui.Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
    paint,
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

Future<void> _writeSheet(
  String path,
  List<List<PixelCanvas>> rows, {
  ui.Color bg = const ui.Color(0xFF7B848E),
  int scale = 6,
  int pad = 4,
}) async {
  var maxRowW = 0;
  var totalH = pad;
  final rowHeights = <int>[];
  for (final row in rows) {
    var rw = pad;
    var rh = 0;
    for (final sprite in row) {
      rw += sprite.width + pad;
      rh = max(rh, sprite.height);
    }
    maxRowW = max(maxRowW, rw);
    rowHeights.add(rh);
    totalH += rh + pad;
  }

  final outW = maxRowW * scale;
  final outH = totalH * scale;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
    ui.Paint()..color = bg,
  );

  final imgPaint = ui.Paint()
    ..filterQuality = ui.FilterQuality.none
    ..isAntiAlias = false;
  final sepPaint = ui.Paint()..color = const ui.Color(0xFF636C76);

  var cy = pad;
  for (var r = 0; r < rows.length; r++) {
    final row = rows[r];
    final rh = rowHeights[r];
    if (r > 0) {
      canvas.drawRect(
        ui.Rect.fromLTWH(
            0, ((cy - pad ~/ 2) * scale).toDouble(), outW.toDouble(), 2),
        sepPaint,
      );
    }
    var cx = pad;
    for (final sprite in row) {
      final img = await sprite.toImage();
      final dy = cy + (rh - sprite.height);
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(
            0, 0, sprite.width.toDouble(), sprite.height.toDouble()),
        ui.Rect.fromLTWH(
          (cx * scale).toDouble(),
          (dy * scale).toDouble(),
          (sprite.width * scale).toDouble(),
          (sprite.height * scale).toDouble(),
        ),
        imgPaint,
      );
      img.dispose();
      cx += sprite.width + pad;
    }
    cy += rh + pad;
  }

  final picture = recorder.endRecording();
  final sheet = await picture.toImage(outW, outH);
  final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  sheet.dispose();

  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes!.buffer.asUint8List());
}

/// Verilen mevsimde orman kenarı, çiçek bahçesi, döşeli çit çalısı, gölet
/// kıyısı, mevcut [paintFruitTree] ve 28×24 kedi ([paintCat]) sahnesi.
PixelCanvas _composeSeasonScene(GardenTime t) {
  const w = 236, h = 114;
  final px = GPx.size(w, h, t.shade);

  // Mevsimsel zemin rengi (garden_world.dart ile uyumlu).
  final (base, light, dark) = switch (t.season) {
    GardenSeason.winter => (
        const ui.Color(0xFFF2F7FD),
        const ui.Color(0xFFFFFFFF),
        const ui.Color(0xFFC3D3EA),
      ),
    GardenSeason.spring => (
        const ui.Color(0xFF6CBF4A),
        const ui.Color(0xFF8AD668),
        const ui.Color(0xFF4F9A36),
      ),
    GardenSeason.summer => (
        const ui.Color(0xFF5AAE3B),
        const ui.Color(0xFF76C653),
        const ui.Color(0xFF438A2C),
      ),
    GardenSeason.autumn => (
        const ui.Color(0xFF9AA64A),
        const ui.Color(0xFFB8B85A),
        const ui.Color(0xFF7C8A38),
      ),
  };

  px.r(0, 0, w, h, base);
  final rng = Random(42 + t.season.index);
  for (var i = 0; i < 160; i++) {
    final gx = rng.nextInt(w - 3);
    final gy = 2 + rng.nextInt(h - 4);
    if (t.winter) {
      px.r(gx, gy, 4, 1, dark);
      px.r(gx + 1, gy - 1, 2, 1, light);
    } else {
      px.p(gx, gy, dark);
      px.r(gx + 1, gy - 1, 1, 2, light);
    }
  }

  // Sağ altta küçük bir gölet kıyısı (sazları değerlendirmek için).
  px.ellipse(208, 92, 22, 11, const ui.Color(0xFF7E7668));
  px.ellipse(
    208,
    92,
    19,
    9,
    t.winter ? const ui.Color(0xFFCFE6F5) : const ui.Color(0xFF3A86C4),
  );
  px.ellipse(
    207,
    91,
    15,
    6,
    t.winter ? const ui.Color(0xFFE2F1FA) : const ui.Color(0xFF4FA3D9),
  );

  // Derinliğe göre sıralanacak sahne öğeleri (ayak y'sine göre).
  final items = <(int y, int order, void Function() draw)>[];
  void putNature(String kind, int variant, int fx, int fy) {
    final spec = kGardenKinds[kind]!;
    final sprite = paintNatureDecor(kind, variant, t);
    items.add((
      fy,
      items.length,
      () => px.c.blit(sprite, fx - spec.ax, fy - spec.ay),
    ));
  }

  // Arka orman kenarı: meşeler, huşlar, kiraz, küçük çamlar + referans meyve ağacı!
  putNature('oak', 0, 26, 56);
  putNature('smallPine', 0, 56, 50);
  putNature('birch', 0, 74, 54);
  // Mevcut meyve ağacı (ölçek ve uyum karşılaştırması için).
  final refTree = paintFruitTree(t, variant: 0);
  items.add((
    58,
    items.length,
    () =>
        px.c.blit(refTree, 102 - kFruitTreeAnchor.$1, 58 - kFruitTreeAnchor.$2),
  ));
  putNature('cherry', 0, 140, 56);
  putNature('birch', 1, 168, 55);
  putNature('oak', 1, 200, 58);
  putNature('smallPine', 1, 224, 52);

  // Orman altı detayları (sol yarı): kütük, devrik ağaç, çalılar, uzun otlar.
  putNature('stump', 0, 14, 72);
  putNature('log', 0, 38, 76);
  putNature('tallGrass', 0, 10, 64);
  putNature('tallGrass', 1, 58, 66);
  putNature('tallGrass', 2, 26, 86);
  putNature('bush', 0, 18, 98);
  putNature('bush', 1, 42, 98);
  putNature('bush', 2, 66, 98);
  putNature('bush', 3, 88, 98);

  // Kesintisiz yan yana döşeli 3 çit çalısı (v0 + v1 + v0)!
  putNature('hedge', 0, 120, 74);
  putNature('hedge', 1, 144, 74);
  putNature('hedge', 0, 168, 74);

  // Çiçek bahçesi: çiçek tarhları (3 varyant), güller, ayçiçekleri, lavanta, balkabakları.
  putNature('sunflowers', 0, 100, 84);
  putNature('roseBush', 0, 118, 88);
  putNature('roseBush', 1, 134, 88);
  putNature('lavender', 0, 158, 88);
  putNature('flowerBed', 0, 118, 104);
  putNature('flowerBed', 1, 148, 104);
  putNature('flowerBed', 2, 178, 104);
  putNature('pumpkins', 0, 58, 83);

  // Gölet kıyısı sazları.
  putNature('reeds', 0, 190, 92);
  putNature('reeds', 1, 225, 95);

  // Referans 28×24 kedi (ölçek yargısı için bahçe ortasında!).
  final cat = paintCat(CatPose.sit, t.soft);
  items.add((
    86,
    items.length,
    () => px.c.blit(cat, 80 - kCatFootX, 86 - (kCatH - 1)),
  ));

  items.sort((a, b) {
    final c = a.$1.compareTo(b.$1);
    return c != 0 ? c : a.$2.compareTo(b.$2);
  });
  for (final it in items) {
    it.$3();
  }

  return px.c;
}

void main() {
  test('kNatureKinds tüm beklenen türleri kapsar', () {
    expect(kNatureKinds, equals(_orderedKinds.toSet()));
    for (final kind in kNatureKinds) {
      expect(kGardenKinds.containsKey(kind), isTrue, reason: kind);
    }
  });

  test(
      'her tür × varyant × mevsim: tam boyut, taban ortası dolu, deterministik',
      () {
    const seasons = GardenSeason.values;
    for (final kind in _orderedKinds) {
      final spec = kGardenKinds[kind]!;
      for (var v = 0; v < spec.variants; v++) {
        final bySeason = <GardenSeason, PixelCanvas>{};
        for (final season in seasons) {
          final t = GardenTime(season, GardenPhase.day, false, 0.5);
          final c1 = paintNatureDecor(kind, v, t);
          final c2 = paintNatureDecor(kind, v, t);

          expect(c1.width, spec.w, reason: '$kind v$v $season width');
          expect(c1.height, spec.h, reason: '$kind v$v $season height');
          expect(
            _hasOpaqueNearFoot(c1, spec.ax, spec.ay),
            isTrue,
            reason: '$kind v$v $season foot (${spec.ax},${spec.ay})',
          );
          expect(
            _sameCanvas(c1, c2),
            isTrue,
            reason: '$kind v$v $season determinizm',
          );
          bySeason[season] = c1;
        }

        // Her mevsim birbirinden açıkça farklı olmalı.
        for (var i = 0; i < seasons.length; i++) {
          for (var j = i + 1; j < seasons.length; j++) {
            expect(
              _sameCanvas(bySeason[seasons[i]]!, bySeason[seasons[j]]!),
              isFalse,
              reason: '$kind v$v ${seasons[i]} == ${seasons[j]}',
            );
          }
        }

        // Gece tonlaması gündüzden farklı olmalı.
        final day = paintNatureDecor(kind, v,
            const GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5));
        final night = paintNatureDecor(
            kind,
            v,
            const GardenTime(
                GardenSeason.summer, GardenPhase.night, false, 0.5));
        expect(_sameCanvas(day, night), isFalse, reason: '$kind v$v gece tonu');
      }

      // Birden fazla varyantı olan türlerde varyantlar birbirinden farklı olmalı.
      if (spec.variants > 1) {
        const summer =
            GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5);
        for (var i = 0; i < spec.variants; i++) {
          for (var j = i + 1; j < spec.variants; j++) {
            expect(
              _sameCanvas(
                paintNatureDecor(kind, i, summer),
                paintNatureDecor(kind, j, summer),
              ),
              isFalse,
              reason: '$kind v$i == v$j',
            );
          }
        }
      }
    }
  });

  test('hedge yan yana kesintisiz döşenir (yan kenarlarda koyu dikiş yok)', () {
    const ol = ui.Color(0xFF2E2018);
    for (final season in GardenSeason.values) {
      final t = GardenTime(season, GardenPhase.day, false, 0.5);
      for (var v = 0; v < 2; v++) {
        final h = paintNatureDecor('hedge', v, t);
        var leftFilled = 0, rightFilled = 0;
        for (var y = 2; y <= 10; y++) {
          final l = h.pixel(0, y);
          final r = h.pixel(h.width - 1, y);
          if (l.a > 0 && l != ol) leftFilled++;
          if (r.a > 0 && r != ol) rightFilled++;
        }
        expect(leftFilled, greaterThanOrEqualTo(7),
            reason: 'hedge v$v $season sol kenar dolu olmalı');
        expect(rightFilled, greaterThanOrEqualTo(7),
            reason: 'hedge v$v $season sağ kenar dolu olmalı');
      }
    }
  });

  test('smallPine Noel ışığı içermez', () {
    const winterPlain =
        GardenTime(GardenSeason.winter, GardenPhase.night, false, 0.5);
    const winterXmas =
        GardenTime(GardenSeason.winter, GardenPhase.night, true, 0.5);
    for (var v = 0; v < 2; v++) {
      expect(
        _sameCanvas(
          paintNatureDecor('smallPine', v, winterPlain),
          paintNatureDecor('smallPine', v, winterXmas),
        ),
        isTrue,
        reason: 'smallPine v$v Noel ışığı eklememeli',
      );
    }
  });

  test('PREVIEW=1 verilirse 6x temas sayfası ve 4x sahne PNG\'leri yazılır',
      () async {
    if (_previewFlag != '1' && _previewFlag != 'true') return;

    const times = [
      GardenTime(GardenSeason.spring, GardenPhase.day, false, 0.5),
      GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5),
      GardenTime(GardenSeason.autumn, GardenPhase.day, false, 0.5),
      GardenTime(GardenSeason.winter, GardenPhase.day, false, 0.5),
      GardenTime(GardenSeason.summer, GardenPhase.night, false, 0.5),
    ];

    // 6× tam temas sayfası: satırlar = türler, sütunlar = varyantlar × 5 zaman.
    final allRows = <List<PixelCanvas>>[
      for (final kind in _orderedKinds)
        [
          for (var v = 0; v < kGardenKinds[kind]!.variants; v++)
            for (final t in times) paintNatureDecor(kind, v, t),
        ],
    ];
    await _writeSheet('$_previewDir/contact_sheet.png', allRows, scale: 6);

    // Yakın inceleme için ağaçlar ve küçük bitkiler ayrı 6× sayfalar.
    await _writeSheet(
      '$_previewDir/contact_trees.png',
      allRows.sublist(0, 4),
      scale: 6,
    );
    await _writeSheet(
      '$_previewDir/contact_flora.png',
      allRows.sublist(4),
      scale: 6,
    );

    // 4× dört mevsimlik sahne (2×2 ızgara: İlkbahar, Yaz, Sonbahar, Kış).
    final springScene = _composeSeasonScene(times[0]);
    final summerScene = _composeSeasonScene(times[1]);
    final autumnScene = _composeSeasonScene(times[2]);
    final winterScene = _composeSeasonScene(times[3]);

    const gap = 4;
    final sw = springScene.width, sh = springScene.height;
    final grid = PixelCanvas(sw * 2 + gap, sh * 2 + gap);
    grid.fillRect(
      ui.Rect.fromLTWH(0, 0, grid.width.toDouble(), grid.height.toDouble()),
      const ui.Color(0xFF2E2018),
    );
    grid.blit(springScene, 0, 0);
    grid.blit(summerScene, sw + gap, 0);
    grid.blit(autumnScene, 0, sh + gap);
    grid.blit(winterScene, sw + gap, sh + gap);

    await _writeCanvasPng('$_previewDir/scene.png', grid, scale: 4);
    await _writeCanvasPng('$_previewDir/scene_summer.png', summerScene,
        scale: 4);
    await _writeCanvasPng('$_previewDir/scene_winter.png', winterScene,
        scale: 4);

    expect(File('$_previewDir/contact_sheet.png').existsSync(), isTrue);
    expect(File('$_previewDir/scene.png').existsSync(), isTrue);
  });
}
