import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_extras.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

/// `--dart-define=EXTRAS_PREVIEW=/klasör` verilirse her sprite 6× en yakın
/// komşu ölçeklemesiyle orta gri ve kar beyazı zeminli temas sayfalarına
/// yazılır.
const _previewDir = String.fromEnvironment('EXTRAS_PREVIEW');

bool _hasOpaquePixel(PixelCanvas c) {
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a > 0) return true;
    }
  }
  return false;
}

bool _allOpaque(PixelCanvas c) {
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a < 1.0) return false;
    }
  }
  return true;
}

bool _sameCanvas(PixelCanvas a, PixelCanvas b) {
  if (a.width != b.width || a.height != b.height) return false;
  for (var y = 0; y < a.height; y++) {
    for (var x = 0; x < a.width; x++) {
      if (a.pixel(x, y) != b.pixel(x, y)) return false;
    }
  }
  return true;
}

Future<void> _writeSheet(
  String path,
  List<List<PixelCanvas>> rows,
  ui.Color bg, {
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

  var cy = pad;
  for (var r = 0; r < rows.length; r++) {
    final row = rows[r];
    final rh = rowHeights[r];
    var cx = pad;
    for (final sprite in row) {
      final img = await sprite.toImage();
      final dy = cy + (rh - sprite.height); // zemin hizalı yerleşim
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

void main() {
  final times = <GardenTime>[
    for (final season in GardenSeason.values)
      for (final phase in [GardenPhase.day, GardenPhase.night]) ...[
        GardenTime(season, phase, false, 0.5),
        if (season == GardenSeason.winter) GardenTime(season, phase, true, 0.5),
      ],
  ];

  test('tüm ek sprite\'lar her mevsim, varyant ve karede çizilir', () {
    // 1. Meyve ağacı (3 varyant × kovanlı/kovansız)
    for (final t in times) {
      for (var v = 0; v < kFruitTreeVariants; v++) {
        for (final hive in [false, true]) {
          final c = paintFruitTree(t, variant: v, hive: hive);
          expect(c.width, kFruitTreeW);
          expect(c.height, kFruitTreeH);
          expect(_hasOpaquePixel(c), isTrue);
          if (hive) {
            final (hx, hy) = kHiveSpot;
            expect(hx, inExclusiveRange(0, kFruitTreeW));
            expect(hy, inExclusiveRange(0, kFruitTreeH));
            expect(c.pixel(hx, hy).a, greaterThan(0));
          }
        }
      }
    }

    // 2. Arı (2 kare)
    final bee0 = paintBee(0);
    final bee1 = paintBee(1);
    for (final c in [bee0, bee1]) {
      expect(c.width, kBeeW);
      expect(c.height, kBeeH);
      expect(_hasOpaquePixel(c), isTrue);
    }
    expect(_sameCanvas(bee0, bee1), isFalse);

    // 3. Kuş (5 kare)
    for (final t in times) {
      for (var f = 0; f < kBirdFrames; f++) {
        final c = paintBird(f, t);
        expect(c.width, kBirdW);
        expect(c.height, kBirdH);
        expect(_hasOpaquePixel(c), isTrue);
      }
    }

    // 4. Park bankı
    for (final t in times) {
      final c = paintBench(t);
      expect(c.width, kBenchW);
      expect(c.height, kBenchH);
      expect(_hasOpaquePixel(c), isTrue);
    }

    // 5. Taş kuyu
    for (final t in times) {
      final c = paintWell(t);
      expect(c.width, kWellW);
      expect(c.height, kWellH);
      expect(_hasOpaquePixel(c), isTrue);
    }

    // 6. Kır çiçekleri (4 varyant)
    for (final t in times) {
      for (var v = 0; v < kFlowersVariants; v++) {
        final c = paintFlowers(t, v);
        expect(c.width, kFlowersW);
        expect(c.height, kFlowersH);
        expect(_hasOpaquePixel(c), isTrue);
      }
    }

    // 7. Yosunlu kaya (2 varyant)
    for (final t in times) {
      for (var v = 0; v < kRockVariants; v++) {
        final c = paintRock(t, v);
        expect(c.width, kRockW);
        expect(c.height, kRockH);
        expect(_hasOpaquePixel(c), isTrue);
      }
    }

    // 8. Mantarlar
    for (final t in times) {
      final c = paintMushrooms(t);
      expect(c.width, kMushroomsW);
      expect(c.height, kMushroomsH);
      expect(_hasOpaquePixel(c), isTrue);
    }

    // 9. El arabası
    for (final t in times) {
      final c = paintWheelbarrow(t);
      expect(c.width, kWheelbarrowW);
      expect(c.height, kWheelbarrowH);
      expect(_hasOpaquePixel(c), isTrue);
    }

    // 10. İşlenmiş toprak dokusu (çeşitli boyutlar + determinizm)
    for (final t in times) {
      for (final (w, h) in [(24, 8), (18, 6), (12, 8)]) {
        final c1 = paintSoilPatch(t, w, h, 42);
        final c2 = paintSoilPatch(t, w, h, 42);
        final c3 = paintSoilPatch(t, w, h, 99);
        expect(c1.width, w);
        expect(c1.height, h);
        expect(_allOpaque(c1), isTrue);
        expect(_sameCanvas(c1, c2), isTrue);
        expect(_sameCanvas(c1, c3), isFalse);
      }
    }
  });

  test('EXTRAS_PREVIEW verilirse 6x temas sayfaları üretilir', () async {
    if (_previewDir.isEmpty) return;

    const springDay =
        GardenTime(GardenSeason.spring, GardenPhase.day, false, 0.5);
    const summerDay =
        GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5);
    const autumnDay =
        GardenTime(GardenSeason.autumn, GardenPhase.day, false, 0.5);
    const winterDay =
        GardenTime(GardenSeason.winter, GardenPhase.day, false, 0.5);
    const xmasDay = GardenTime(GardenSeason.winter, GardenPhase.day, true, 0.5);
    const xmasNight =
        GardenTime(GardenSeason.winter, GardenPhase.night, true, 0.5);
    const summerNight =
        GardenTime(GardenSeason.summer, GardenPhase.night, false, 0.5);

    final seasonalTimes = [
      springDay,
      summerDay,
      autumnDay,
      winterDay,
      xmasDay,
      xmasNight,
    ];

    // Sayfa 1: Meyve ağaçları (3 varyant × mevsimler + kovanlı).
    final treeRows = <List<PixelCanvas>>[
      for (var v = 0; v < kFruitTreeVariants; v++)
        [
          for (final t in seasonalTimes) paintFruitTree(t, variant: v),
        ],
      [
        paintFruitTree(springDay, variant: 0, hive: true),
        paintFruitTree(summerDay, variant: 1, hive: true),
        paintFruitTree(autumnDay, variant: 2, hive: true),
        paintFruitTree(winterDay, variant: 0, hive: true),
        paintFruitTree(xmasDay, variant: 1, hive: true),
        paintFruitTree(xmasNight, variant: 2, hive: true),
      ],
    ];

    // Sayfa 2: Canlılar ve büyük bahçe nesneleri.
    final propRows = <List<PixelCanvas>>[
      // Arı + Kuş (gündüz ve gece)
      [
        paintBee(0),
        paintBee(1),
        for (var f = 0; f < kBirdFrames; f++) paintBird(f, summerDay),
        paintBird(0, summerNight),
        paintBird(3, winterDay),
      ],
      // Bank
      [for (final t in seasonalTimes) paintBench(t)],
      // Kuyu
      [for (final t in seasonalTimes) paintWell(t)],
      // El arabası
      [for (final t in seasonalTimes) paintWheelbarrow(t)],
    ];

    // Sayfa 3: Küçük zemin detayları (çiçekler, kayalar, mantarlar, toprak).
    final detailRows = <List<PixelCanvas>>[
      // İlkbahar + Yaz çiçekleri (4'er varyant)
      [
        for (var v = 0; v < kFlowersVariants; v++) paintFlowers(springDay, v),
        for (var v = 0; v < kFlowersVariants; v++) paintFlowers(summerDay, v),
      ],
      // Sonbahar + Kış/Noel çiçekleri
      [
        for (var v = 0; v < kFlowersVariants; v++) paintFlowers(autumnDay, v),
        for (var v = 0; v < kFlowersVariants; v++) paintFlowers(winterDay, v),
        paintFlowers(xmasDay, 1),
        paintFlowers(xmasDay, 3),
      ],
      // Kayalar (2 varyant × mevsimler)
      [
        for (final t in [springDay, summerDay, autumnDay, winterDay, xmasNight])
          for (var v = 0; v < kRockVariants; v++) paintRock(t, v),
      ],
      // Mantarlar
      [
        paintMushrooms(springDay),
        paintMushrooms(summerDay),
        paintMushrooms(autumnDay),
        paintMushrooms(winterDay),
        paintMushrooms(summerNight),
      ],
      // İşlenmiş toprak (24×8 × tohumlar ve mevsimler)
      [
        paintSoilPatch(springDay, 24, 8, 1),
        paintSoilPatch(summerDay, 24, 8, 2),
        paintSoilPatch(autumnDay, 24, 8, 3),
        paintSoilPatch(winterDay, 24, 8, 4),
        paintSoilPatch(summerNight, 24, 8, 2),
      ],
      [
        paintSoilPatch(summerDay, 24, 8, 10),
        paintSoilPatch(summerDay, 24, 8, 20),
        paintSoilPatch(winterDay, 24, 8, 10),
        paintSoilPatch(winterDay, 24, 8, 20),
        paintSoilPatch(springDay, 16, 6, 7),
      ],
    ];

    const grey = ui.Color(0xFF7D858E);
    const white = ui.Color(0xFFFFFFFF);

    await _writeSheet('$_previewDir/trees_grey.png', treeRows, grey);
    await _writeSheet('$_previewDir/trees_white.png', treeRows, white);
    await _writeSheet('$_previewDir/props_grey.png', propRows, grey);
    await _writeSheet('$_previewDir/props_white.png', propRows, white);
    await _writeSheet('$_previewDir/details_grey.png', detailRows, grey);
    await _writeSheet('$_previewDir/details_white.png', detailRows, white);

    expect(File('$_previewDir/trees_grey.png').existsSync(), isTrue);
    expect(File('$_previewDir/trees_white.png').existsSync(), isTrue);
    expect(File('$_previewDir/props_grey.png').existsSync(), isTrue);
    expect(File('$_previewDir/props_white.png').existsSync(), isTrue);
    expect(File('$_previewDir/details_grey.png').existsSync(), isTrue);
    expect(File('$_previewDir/details_white.png').existsSync(), isTrue);
  });
}
