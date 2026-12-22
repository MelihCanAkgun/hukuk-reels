import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_px.dart';
import 'package:hukuk_reels/features/garden/garden_terrain.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

const _previewFlag = String.fromEnvironment('PREVIEW');
const _previewDir =
    '/private/tmp/claude-501/s/303793203869/scratchpad/agents/v2/preview/terrain';

/// Test için 440×480 yapay köy: tüm bölge stilleri, kavşaklı parke cadde,
/// çakıl ve toprak dallar, basamak taşları ve gölet konumu.
GardenVillage _syntheticVillage({int w = 440, int h = 480}) => GardenVillage(
      w: w,
      h: h,
      cottageX: 196,
      titleX: 184,
      pond: const Point(345, 325),
      pondRx: 26,
      pondRy: 16,
      zones: const [
        // Ev önü biçilmiş çim
        GardenZone(Rectangle(146, 10, 148, 86), GardenZoneStyle.lawn),
        // Köy ortası taş döşeli meydan
        GardenZone(Rectangle(165, 166, 110, 88), GardenZoneStyle.plaza),
        // Batı sebze tarlası (sürülmüş toprak)
        GardenZone(Rectangle(26, 146, 112, 128), GardenZoneStyle.field),
        // Doğu meyve bahçesi (gölgeli çim)
        GardenZone(Rectangle(302, 108, 118, 142), GardenZoneStyle.orchard),
        // Güneybatı kır çiçekli çayır
        GardenZone(Rectangle(22, 330, 166, 126), GardenZoneStyle.meadow),
        // Güneydoğu çayır
        GardenZone(Rectangle(278, 362, 138, 96), GardenZoneStyle.meadow),
      ],
      paths: const [
        // Ana parke cadde (kuzey -> meydan, meydan -> güney)
        GardenPath(
          [Point(218, 14), Point(218, 118), Point(220, 168)],
          16,
          GardenPathStyle.cobble,
        ),
        GardenPath(
          [Point(220, 252), Point(220, 338), Point(208, 420), Point(208, 472)],
          16,
          GardenPathStyle.cobble,
        ),
        // Parke kavşak kolu (doğu-batı caddesi, (218, 118)'de 4 yollu kavşak)
        GardenPath(
          [Point(110, 118), Point(218, 118), Point(320, 118), Point(368, 92)],
          14,
          GardenPathStyle.cobble,
        ),
        // Çakıl yürüyüş yolu: güney parke caddesinden (220, 332)'de T-kavşağı
        // ile ayrılıp gölet yanından meyve bahçesine uzanır.
        GardenPath(
          [
            Point(220, 332),
            Point(278, 332),
            Point(314, 294),
            Point(346, 252),
            Point(362, 184),
          ],
          11,
          GardenPathStyle.gravel,
        ),
        // Meydan doğusundan meyve bahçesine çakıl kolu
        GardenPath(
          [Point(273, 210), Point(326, 210), Point(362, 184)],
          10,
          GardenPathStyle.gravel,
        ),
        // Toprak tarla patikası: batı parke ucundan tarlaya ve meydana
        GardenPath(
          [
            Point(110, 118),
            Point(82, 142),
            Point(82, 210),
            Point(138, 210),
            Point(167, 210),
          ],
          10,
          GardenPathStyle.dirt,
        ),
        // Tarladan güney çayıra toprak patika dalı
        GardenPath(
          [Point(82, 210), Point(78, 294), Point(116, 356)],
          10,
          GardenPathStyle.dirt,
        ),
        // Basamak taşları: güney caddesinden çayıra ve gölet çevresine
        GardenPath(
          [Point(208, 386), Point(172, 392), Point(136, 404), Point(92, 412)],
          8,
          GardenPathStyle.stepping,
        ),
        GardenPath(
          [Point(294, 316), Point(308, 354), Point(342, 378), Point(384, 362)],
          8,
          GardenPathStyle.stepping,
        ),
      ],
      items: const [],
    );

bool _sameCanvas(PixelCanvas a, PixelCanvas b) {
  if (a.width != b.width || a.height != b.height) return false;
  for (var y = 0; y < a.height; y++) {
    for (var x = 0; x < a.width; x++) {
      if (a.pixel(x, y) != b.pixel(x, y)) return false;
    }
  }
  return true;
}

/// [src]'nin [crop] bölgesini [scale]× en yakın komşu ölçeklemesiyle PNG yazar.
Future<void> _writePng(
  String path,
  PixelCanvas src, {
  required int scale,
  Rectangle<int>? crop,
}) async {
  final r = crop ?? Rectangle(0, 0, src.width, src.height);
  final outW = r.width * scale;
  final outH = r.height * scale;

  final img = await src.toImage();
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint()
    ..filterQuality = ui.FilterQuality.none
    ..isAntiAlias = false;

  canvas.drawImageRect(
    img,
    ui.Rect.fromLTWH(
      r.left.toDouble(),
      r.top.toDouble(),
      r.width.toDouble(),
      r.height.toDouble(),
    ),
    ui.Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
    paint,
  );
  img.dispose();

  final picture = recorder.endRecording();
  final scaled = await picture.toImage(outW, outH);
  final bytes = await scaled.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  scaled.dispose();

  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes!.buffer.asUint8List());
}

void main() {
  final village = _syntheticVillage();
  const springDay =
      GardenTime(GardenSeason.spring, GardenPhase.day, false, 0.5);
  const summerDay =
      GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5);
  const autumnEvening =
      GardenTime(GardenSeason.autumn, GardenPhase.dusk, false, 0.85);
  const winterDay =
      GardenTime(GardenSeason.winter, GardenPhase.day, false, 0.5);
  const winterNight =
      GardenTime(GardenSeason.winter, GardenPhase.night, true, 0.5);

  test('determinizm: aynı girdiler birebir aynı pikselleri üretir', () {
    for (final t in [springDay, autumnEvening, winterNight]) {
      final a = GPx.size(village.w, village.h + 24, t.shade);
      final b = GPx.size(village.w, village.h + 24, t.shade);
      paintTerrain(a, village, t, oy: 24);
      paintTerrain(b, village, t, oy: 24);
      expect(_sameCanvas(a.c, b.c), isTrue);

      // oy üstündeki gökyüzü satırlarına dokunulmaz.
      expect(a.c.pixel(10, 0).a, 0.0);
      expect(a.c.pixel(200, 23).a, 0.0);
      // Zemin içi tamamen opak.
      expect(a.c.pixel(10, 24).a, 1.0);
      expect(a.c.pixel(village.w - 1, village.h + 23).a, 1.0);
    }
  });

  test('yol pikselleri çimden belirgin biçimde ayrılır ve gece kararır', () {
    const oy = 12;
    final dayPx = GPx.size(village.w, village.h + oy, springDay.shade);
    paintTerrain(dayPx, village, springDay, oy: oy);

    // Saf çim örneği (köşede, bölge ve yol dışı).
    final grassColors = <ui.Color>{};
    for (var y = 10; y < 50; y += 3) {
      for (var x = 10; x < 70; x += 3) {
        grassColors.add(dayPx.c.pixel(x, oy + y));
      }
    }

    // Parke kavşak ortası (218, 118), çakıl (278, 332), toprak (82, 260)
    // pikselleri çim tonlarından farklı olmalı.
    final cobbleSample = [
      for (var dy = -2; dy <= 2; dy++)
        for (var dx = -2; dx <= 2; dx++) dayPx.c.pixel(218 + dx, oy + 118 + dy),
    ];
    final gravelSample = [
      for (var dy = -2; dy <= 2; dy++)
        for (var dx = -2; dx <= 2; dx++) dayPx.c.pixel(278 + dx, oy + 332 + dy),
    ];
    final dirtSample = [
      for (var dy = -2; dy <= 2; dy++)
        for (var dx = -2; dx <= 2; dx++) dayPx.c.pixel(80 + dx, oy + 260 + dy),
    ];

    expect(cobbleSample.any((c) => !grassColors.contains(c)), isTrue);
    expect(gravelSample.any((c) => !grassColors.contains(c)), isTrue);
    expect(dirtSample.any((c) => !grassColors.contains(c)), isTrue);

    // Basamak taşları boyunca taş pikselleri çimden ayrılır.
    final steppingSample = [
      for (var y = 384; y <= 416; y++)
        for (var x = 132; x <= 198; x++) dayPx.c.pixel(x, oy + y),
    ];
    expect(steppingSample.any((c) => !grassColors.contains(c)), isTrue);

    // Boş yol/bölge listesiyle de sorunsuz çalışır.
    const emptyVillage = GardenVillage(
      w: 64,
      h: 48,
      cottageX: 10,
      titleX: 10,
      pond: Point(32, 24),
      pondRx: 8,
      pondRy: 5,
      paths: [],
      zones: [],
      items: [],
    );
    final emptyPx = GPx.size(64, 56, springDay.shade);
    paintTerrain(emptyPx, emptyVillage, springDay, oy: 8);
    expect(emptyPx.c.pixel(10, 0).a, 0.0);
    expect(emptyPx.c.pixel(10, 8).a, 1.0);

    // Gece otomatik kararır (t.shade üzerinden).
    final wDay = GPx.size(village.w, village.h + oy, winterDay.shade);
    final wNight = GPx.size(village.w, village.h + oy, winterNight.shade);
    paintTerrain(wDay, village, winterDay, oy: oy);
    paintTerrain(wNight, village, winterNight, oy: oy);
    final cDay = wDay.c.pixel(40, oy + 40);
    final cNight = wNight.c.pixel(40, oy + 40);
    expect(cNight.r + cNight.g + cNight.b, lessThan(cDay.r + cDay.g + cDay.b));
  });

  test('performans: 480×520 zemin 40 ms altında çizilir', () {
    final big = _syntheticVillage(w: 480, h: 520);
    // JIT ısınması için bir kez çalıştır.
    final warm = GPx.size(big.w, big.h, springDay.shade);
    paintTerrain(warm, big, springDay, oy: 0);

    for (final (label, t) in [
      ('spring_day', springDay),
      ('autumn_evening', autumnEvening),
      ('winter_night', winterNight),
    ]) {
      final px = GPx.size(big.w, big.h, t.shade);
      // En iyi üç ölçüm: ısınma ve makine yükü sonucu bozmasın.
      var best = 1 << 30;
      for (var i = 0; i < 3; i++) {
        final sw = Stopwatch()..start();
        paintTerrain(px, big, t, oy: 0);
        best = min(best, sw.elapsedMilliseconds);
      }
      // ignore: avoid_print
      print('paintTerrain(480x520, $label): $best ms');
      expect(
        best,
        lessThan(40),
        reason: '$label süresi 40 ms bütçesini aştı: $best ms',
      );
    }
  });

  test('PREVIEW=1 verilirse 3x tam ve 8x kırpma önizlemeleri üretilir',
      () async {
    if (_previewFlag != '1' && _previewFlag != 'true') return;

    final presets = <(String, GardenTime)>[
      ('spring_day', springDay),
      ('summer_day', summerDay),
      ('autumn_evening', autumnEvening),
      ('winter_day', winterDay),
      ('winter_night', winterNight),
    ];

    // 8× kırpma pencereleri (80×80 dünya birimi -> 640×640 PNG).
    const crops = <(String, Rectangle<int>)>[
      // Kavşak: parke-parke 4 yollu kavşak + biçilmiş çim kenarı + meydan kuzey girişi
      ('junction', Rectangle(178, 82, 80, 80)),
      // Karışık kavşak: parke caddeden ayrılan çakıl T-kavşağı
      ('junction_branch', Rectangle(192, 296, 80, 80)),
      // Meydan kenarı: aşınmış merkez, taş döşeme, yosunlu bordür, çakıl girişi, meyve bahçesi
      ('plaza_edge', Rectangle(228, 160, 80, 80)),
      // Basamak taşları: parke caddeden çayıra kıvrılan basamak taşları
      ('stepping', Rectangle(132, 360, 80, 80)),
      // Tarla ve toprak patika kenarı
      ('field_dirt', Rectangle(56, 134, 80, 80)),
    ];

    for (final (name, t) in presets) {
      final px = GPx.size(village.w, village.h, t.shade);
      paintTerrain(px, village, t, oy: 0);

      await _writePng(
        '$_previewDir/full_${name}_3x.png',
        px.c,
        scale: 3,
      );
      for (final (cropName, rect) in crops) {
        await _writePng(
          '$_previewDir/crop_${cropName}_${name}_8x.png',
          px.c,
          scale: 8,
          crop: rect,
        );
      }
    }

    expect(File('$_previewDir/full_spring_day_3x.png').existsSync(), isTrue);
    expect(
      File('$_previewDir/crop_junction_winter_night_8x.png').existsSync(),
      isTrue,
    );
  });
}
