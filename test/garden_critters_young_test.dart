import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_critters_water.dart';
import 'package:hukuk_reels/features/garden/garden_critters_young.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _springDay = GardenTime(GardenSeason.spring, GardenPhase.day, false, 0.5);
const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5);
const _autumnDay = GardenTime(GardenSeason.autumn, GardenPhase.day, false, 0.5);
const _winterDay = GardenTime(GardenSeason.winter, GardenPhase.day, false, 0.5);
const _springNight =
    GardenTime(GardenSeason.spring, GardenPhase.night, false, 0.5);
const _autumnNight =
    GardenTime(GardenSeason.autumn, GardenPhase.night, false, 0.5);

const _times = [
  _springDay,
  _summerDay,
  _autumnDay,
  _winterDay,
  _springNight,
  _autumnNight,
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

/// Belirli bir [row] satırında tam opak piksel olup olmadığını döndürür.
bool _hasOpaqueRowPixel(PixelCanvas c, int row) {
  for (var x = 0; x < c.width; x++) {
    if (c.pixel(x, row).a == 1.0) return true;
  }
  return false;
}

/// Önizleme satırındaki sprite'ları belirli [bg] renkli tek şerit üstüne
/// alt hizalı dizer.
PixelCanvas _stripOnBg(List<PixelCanvas> sprites, ui.Color bg,
    {int padX = 4, int padY = 3, int gap = 4}) {
  var w = padX * 2 + max(0, sprites.length - 1) * gap;
  var maxH = 0;
  for (final s in sprites) {
    w += s.width;
    maxH = max(maxH, s.height);
  }
  final h = maxH + padY * 2;
  final out = PixelCanvas(w, h)
    ..fillRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), bg);
  var x = padX;
  for (final s in sprites) {
    out.blit(s, x, padY + maxH - s.height);
    x += s.width + gap;
  }
  return out;
}

void main() {
  test('ördek yavrusu sabitleri, boyutları ve alt satır teması tamdır', () {
    expect((kDucklingW, kDucklingH), (7, 6));
    expect(kDucklingAnchor, (3, 5));
    expect(kDucklingFrames, 4);

    for (final t in _times) {
      for (var f = 0; f < kDucklingFrames; f++) {
        final c = paintDuckling(f, t);
        expect((c.width, c.height), (kDucklingW, kDucklingH),
            reason: 'duckling f$f $t');
        expect(_visibleCount(c), greaterThan(10),
            reason: 'duckling f$f boş olmamalı');
        // 0-1 su halkası, 2-3 minik turuncu ayaklar y = 5 satırında.
        expect(_hasRowPixel(c, kDucklingH - 1), isTrue,
            reason: 'duckling f$f y=5 satırı dolu olmalı');
      }
    }

    // Paytak yürüyüş karelerinde (2-3) y = 5'te opak ayak pikseli bulunmalı.
    for (final f in [2, 3]) {
      final c = paintDuckling(f, _springDay);
      expect(_hasOpaqueRowPixel(c, kDucklingH - 1), isTrue,
          reason: 'duckling f$f y=5 opak ayak');
    }
  });

  test(
      'ördek yavrusu: 4 kare birbirinden, gece gündüzden farklı ve sarma güvenli',
      () {
    final sigs = {
      for (var f = 0; f < kDucklingFrames; f++)
        _sig(paintDuckling(f, _springDay)),
    };
    expect(sigs.length, kDucklingFrames,
        reason: 'ördek yavrusu 4 kare birbirinden farklı olmalı');

    for (var f = 0; f < kDucklingFrames; f++) {
      expect(
        _sig(paintDuckling(f, _springDay)) ==
            _sig(paintDuckling(f, _springNight)),
        isFalse,
        reason: 'duckling f$f gece gölgelemesi uygulanmalı',
      );
    }

    expect(
      _sig(paintDuckling(-1, _springDay)),
      _sig(paintDuckling(kDucklingFrames - 1, _springDay)),
    );
    expect(
      _sig(paintDuckling(kDucklingFrames, _springDay)),
      _sig(paintDuckling(0, _springDay)),
    );
  });

  test('kirpi sabitleri, boyutları ve tüm karelerde y=8 zemin teması tamdır',
      () {
    expect((kHedgehogW, kHedgehogH), (13, 9));
    expect(kHedgehogAnchor, (6, 8));
    expect(kHedgehogFrames, 6);

    for (final t in _times) {
      for (var f = 0; f < kHedgehogFrames; f++) {
        final c = paintHedgehog(f, t);
        expect((c.width, c.height), (kHedgehogW, kHedgehogH),
            reason: 'hedgehog f$f $t');
        expect(_visibleCount(c), greaterThan(25),
            reason: 'hedgehog f$f boş olmamalı');
        // Tüm kareler (dikenli top dahil) y = 8 satırına oturur.
        expect(_hasOpaqueRowPixel(c, kHedgehogH - 1), isTrue,
            reason: 'hedgehog f$f y=8 zeminine basmalı');
      }
    }
  });

  test('kirpi: 6 kare birbirinden, gece gündüzden farklı ve sarma güvenli', () {
    final sigs = {
      for (var f = 0; f < kHedgehogFrames; f++)
        _sig(paintHedgehog(f, _autumnDay)),
    };
    expect(sigs.length, kHedgehogFrames,
        reason: 'kirpi 6 kare birbirinden farklı olmalı');

    for (var f = 0; f < kHedgehogFrames; f++) {
      expect(
        _sig(paintHedgehog(f, _autumnDay)) ==
            _sig(paintHedgehog(f, _autumnNight)),
        isFalse,
        reason: 'hedgehog f$f gece gölgelemesi uygulanmalı',
      );
    }

    expect(
      _sig(paintHedgehog(-1, _autumnDay)),
      _sig(paintHedgehog(kHedgehogFrames - 1, _autumnDay)),
    );
    expect(
      _sig(paintHedgehog(kHedgehogFrames, _autumnDay)),
      _sig(paintHedgehog(0, _autumnDay)),
    );
  });

  test('PREVIEW=1: gölet suyu ve sonbahar yapraklı önizleme sayfası yazar',
      () async {
    if (!previewEnabled) return;

    const pondBg = ui.Color(0xFF5B9BD5);
    const autumnBg = ui.Color(0xFFB9894E);
    const nightBg = ui.Color(0xFF1E2A3A);

    final rows = <List<PixelCanvas>>[
      // Satır 1: Ördek yavrusu 4 kare (çimen zeminde)
      [for (var f = 0; f < kDucklingFrames; f++) paintDuckling(f, _springDay)],
      // Satır 2: Gölet suyu şeridi (0xFF5B9BD5) — tüm kareler + anne ördek ölçek karşılaştırması
      [
        _stripOnBg(
          [
            for (var f = 0; f < kDucklingFrames; f++)
              paintDuckling(f, _springDay),
            paintDuck(0, _springDay, drake: false),
            paintDuckling(0, _springDay),
            paintDuckling(1, _springDay),
            paintDuck(0, _springDay, drake: true),
          ],
          pondBg,
        ),
      ],
      // Satır 3: Kirpi 6 kare (çimen zeminde)
      [for (var f = 0; f < kHedgehogFrames; f++) paintHedgehog(f, _autumnDay)],
      // Satır 4: Sonbahar yaprak zemini şeridi (0xFFB9894E) — kirpi 6 kare okunabilirlik kontrolü
      [
        _stripOnBg(
          [
            for (var f = 0; f < kHedgehogFrames; f++)
              paintHedgehog(f, _autumnDay),
          ],
          autumnBg,
        ),
      ],
      // Satır 5: Gece gölgelemesi kontrolü (koyu gece şeridinde)
      [
        _stripOnBg(
          [
            paintDuckling(0, _springNight),
            paintDuckling(2, _springNight),
            paintHedgehog(0, _autumnNight),
            paintHedgehog(3, _autumnNight),
            paintHedgehog(4, _autumnNight),
          ],
          nightBg,
        ),
      ],
    ];

    const outPath = 'build/previews/critters_young.png';
    await writeSheet(outPath, rows, scale: 8, pad: 4);
    expect(File(outPath).existsSync(), isTrue);
  });
}
