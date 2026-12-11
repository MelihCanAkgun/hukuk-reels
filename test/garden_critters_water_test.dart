import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_critters_water.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5);
const _winterDay = GardenTime(GardenSeason.winter, GardenPhase.day, false, 0.5);
const _summerNight =
    GardenTime(GardenSeason.summer, GardenPhase.night, false, 0.5);

const _times = [
  GardenTime(GardenSeason.spring, GardenPhase.day, false, 0.5),
  _summerDay,
  GardenTime(GardenSeason.autumn, GardenPhase.day, false, 0.5),
  _winterDay,
  GardenTime(GardenSeason.winter, GardenPhase.day, true, 0.5),
  _summerNight,
];

/// Piksel tuvalinin birebir karşılaştırma imzasını üretir.
String _sig(PixelCanvas c) {
  final b = StringBuffer();
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      b.write(c.pixel(x, y).toARGB32().toRadixString(16));
      b.write(',');
    }
  }
  return b.toString();
}

/// Tuvaldeki görünür (alfa > 0) piksel sayısını döndürür.
int _visibleCount(PixelCanvas c) {
  var n = 0;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a > 0) n++;
    }
  }
  return n;
}

/// Belirli bir [row] satırında görünür piksel olup olmadığını döndürür.
bool _hasRowPixel(PixelCanvas c, int row) {
  for (var x = 0; x < c.width; x++) {
    if (c.pixel(x, row).a > 0) return true;
  }
  return false;
}

/// Önizleme için [sprite]'ı [bg] renkli [pad] kenar boşluklu kareye yerleştirir.
PixelCanvas _onTile(PixelCanvas sprite, ui.Color bg, {int pad = 2}) {
  final w = sprite.width + pad * 2;
  final h = sprite.height + pad * 2;
  return PixelCanvas(w, h)
    ..fillRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), bg)
    ..blit(sprite, pad, pad);
}

void main() {
  test('ördek: tüm kareler, cinsiyetler ve zamanlarda tam boyut ve dolu', () {
    expect(kDuckAnchor, (6, 9));
    expect(kDuckFrames, 6);

    for (final t in _times) {
      for (final drake in [true, false]) {
        for (var f = 0; f < kDuckFrames; f++) {
          final c = paintDuck(f, t, drake: drake);
          expect((c.width, c.height), (kDuckW, kDuckH),
              reason: 'drake=$drake f=$f');
          expect(_visibleCount(c), greaterThan(12),
              reason: 'drake=$drake f=$f boş olmamalı');
          // 0-2 su halkası, 3-5 ayaklar/karın y = 9 satırına değer.
          expect(_hasRowPixel(c, 9), isTrue,
              reason: 'drake=$drake f=$f satır 9 dolu olmalı');
        }
      }
    }

    // Ayakta ve kayma karelerinde (3-5) satır 9'da opak ördek pikseli bulunur.
    for (final drake in [true, false]) {
      for (final f in [3, 4, 5]) {
        final c = paintDuck(f, _winterDay, drake: drake);
        var opaqueOnRow9 = 0;
        for (var x = 0; x < c.width; x++) {
          if (c.pixel(x, 9).a == 1.0) opaqueOnRow9++;
        }
        expect(opaqueOnRow9, greaterThan(0),
            reason: 'drake=$drake f=$f satır 9 opak piksel');
      }
    }
  });

  test('ördek: 6 kare birbirinden, erkek dişiden ve gece gündüzden farklıdır',
      () {
    for (final drake in [true, false]) {
      final sigs = {
        for (var f = 0; f < kDuckFrames; f++)
          _sig(paintDuck(f, _summerDay, drake: drake)),
      };
      expect(sigs.length, kDuckFrames,
          reason: 'drake=$drake tüm kareler farklı olmalı');
    }

    for (var f = 0; f < kDuckFrames; f++) {
      expect(
        _sig(paintDuck(f, _summerDay, drake: true)) ==
            _sig(paintDuck(f, _summerDay, drake: false)),
        isFalse,
        reason: 'f=$f erkek ve dişi farklı olmalı',
      );
      expect(
        _sig(paintDuck(f, _summerDay, drake: true)) ==
            _sig(paintDuck(f, _summerNight, drake: true)),
        isFalse,
        reason: 'f=$f gece gölgelemesi uygulanmalı',
      );
    }

    // Taşan ve negatif kare numaraları güvenle sarılır.
    expect(
      _sig(paintDuck(-1, _summerDay, drake: true)),
      _sig(paintDuck(kDuckFrames - 1, _summerDay, drake: true)),
    );
    expect(
      _sig(paintDuck(kDuckFrames, _summerDay, drake: false)),
      _sig(paintDuck(0, _summerDay, drake: false)),
    );
  });

  test('kelebek: tüm varyant ve kareler tam boyutta, dolu ve farklı', () {
    expect(kButterflyW, 7);
    expect(kButterflyH, 6);
    expect(kButterflyFrames, 2);
    expect(kButterflyVariants, 3);

    for (var v = 0; v < kButterflyVariants; v++) {
      final f0 = paintButterfly(0, v);
      final f1 = paintButterfly(1, v);
      for (final c in [f0, f1]) {
        expect((c.width, c.height), (kButterflyW, kButterflyH));
        expect(_visibleCount(c), greaterThan(8));
      }
      expect(_sig(f0) == _sig(f1), isFalse,
          reason: 'v=$v iki kare farklı olmalı');
    }

    for (var f = 0; f < kButterflyFrames; f++) {
      final variantSigs = {
        for (var v = 0; v < kButterflyVariants; v++) _sig(paintButterfly(f, v)),
      };
      expect(variantSigs.length, kButterflyVariants,
          reason: 'f=$f tüm renk çeşitleri farklı olmalı');
    }
  });

  test('ateşböceği: 3 kare tam 5×5, dolu, (2,2) merkezli ve birbirinden farklı',
      () {
    expect(kFireflyW, 5);
    expect(kFireflyH, 5);
    expect(kFireflyFrames, 3);

    final sigs = <String>{};
    final counts = <int>[];
    for (var f = 0; f < kFireflyFrames; f++) {
      final c = paintFirefly(f);
      expect((c.width, c.height), (kFireflyW, kFireflyH));
      expect(c.pixel(2, 2).a, greaterThan(0),
          reason: 'f=$f (2,2) merkez dolu olmalı');
      final n = _visibleCount(c);
      expect(n, greaterThan(0));
      counts.add(n);
      sigs.add(_sig(c));
    }
    expect(sigs.length, kFireflyFrames, reason: '3 kare farklı olmalı');
    // Parlaklık arttıkça hale genişler.
    expect(counts[2], greaterThan(counts[1]));
    expect(counts[1], greaterThan(counts[0]));
  });

  test('PREVIEW=1: gölet canlıları önizleme sayfası üretilir', () async {
    if (!previewEnabled) return;

    const pondBg = ui.Color(0xFF4798D2);
    const iceBg = ui.Color(0xFFD8ECF8);
    const nightBg = ui.Color(0xFF1E2A3A);

    final rows = <List<PixelCanvas>>[
      // Satır 1: Erkek ördek 6 kare (yaz gündüz)
      [
        for (var f = 0; f < kDuckFrames; f++)
          paintDuck(f, _summerDay, drake: true)
      ],
      // Satır 2: Dişi ördek 6 kare (yaz gündüz)
      [
        for (var f = 0; f < kDuckFrames; f++)
          paintDuck(f, _summerDay, drake: false)
      ],
      // Satır 3: Kış erkek ördek 6 kare (buz üstünde okunabilirlik testi için buz karosu + ham)
      [
        for (var f = 0; f < kDuckFrames; f++)
          _onTile(paintDuck(f, _winterDay, drake: true), iceBg)
      ],
      // Satır 4: Kış dişi ördek 6 kare (buz karosu üstünde)
      [
        for (var f = 0; f < kDuckFrames; f++)
          _onTile(paintDuck(f, _winterDay, drake: false), iceBg)
      ],
      // Satır 5: Gölet suyu üstünde yüzme ve dalış (erkek + dişi 0..2)
      [
        for (var f = 0; f < 3; f++)
          _onTile(paintDuck(f, _summerDay, drake: true), pondBg),
        for (var f = 0; f < 3; f++)
          _onTile(paintDuck(f, _summerDay, drake: false), pondBg),
      ],
      // Satır 6: Kelebekler — tüm çeşitler × tüm kareler
      [
        for (var v = 0; v < kButterflyVariants; v++)
          for (var f = 0; f < kButterflyFrames; f++) paintButterfly(f, v),
      ],
      // Satır 7: Ateşböcekleri koyu gece karosu üstünde
      [
        for (var f = 0; f < kFireflyFrames; f++)
          _onTile(paintFirefly(f), nightBg, pad: 3),
      ],
    ];

    await writeSheet(
      'build/previews/critters_water.png',
      rows,
      scale: 6,
      pad: 4,
    );

    final nightRows = <List<PixelCanvas>>[
      // Gece zemininde ham ateşböcekleri (0..2)
      [for (var f = 0; f < kFireflyFrames; f++) paintFirefly(f)],
      // Gece erkek ördek (0..5)
      [
        for (var f = 0; f < kDuckFrames; f++)
          paintDuck(f, _summerNight, drake: true),
      ],
      // Gece dişi ördek (0..5)
      [
        for (var f = 0; f < kDuckFrames; f++)
          paintDuck(f, _summerNight, drake: false),
      ],
    ];

    await writeSheet(
      'build/previews/critters_water_night.png',
      nightRows,
      scale: 6,
      pad: 4,
      bg: nightBg,
    );

    expect(File('build/previews/critters_water.png').existsSync(), isTrue);
    expect(
        File('build/previews/critters_water_night.png').existsSync(), isTrue);
  });
}
