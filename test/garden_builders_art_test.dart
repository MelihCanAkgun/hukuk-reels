import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_builders_art.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _springDay = GardenTime(GardenSeason.spring, GardenPhase.day, false, .5);
const _autumnDusk =
    GardenTime(GardenSeason.autumn, GardenPhase.dusk, false, .5);
const _winterDay = GardenTime(GardenSeason.winter, GardenPhase.day, false, .5);
const _summerNight =
    GardenTime(GardenSeason.summer, GardenPhase.night, false, .5);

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

({int opaque, int bottom}) _stats(PixelCanvas c) {
  var opaque = 0;
  var bottom = -1;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a > 0) {
        opaque++;
        bottom = y;
      }
    }
  }
  return (opaque: opaque, bottom: bottom);
}

void main() {
  test('ustalar, kıvılcım ve uyku zZ tam boyutlardadır', () {
    expect((kBuilderW, kBuilderH), (11, 15));
    expect(kBuilderAnchor, (5, 14));
    expect(kBuilderFrames, 11);
    expect((kSparkW, kSparkH, kSparkFrames), (7, 5, 3));
    expect(kSleepZFrames, 2);

    for (final who in [0, 1]) {
      for (final t in [_summerDay, _winterDay, _summerNight]) {
        for (var f = 0; f < kBuilderFrames; f++) {
          final c = paintBuilder(f, who, t);
          expect((c.width, c.height), (kBuilderW, kBuilderH),
              reason: 'who=$who f=$f');
          final st = _stats(c);
          expect(st.opaque, greaterThan(45), reason: 'who=$who f=$f');
        }
      }
    }

    for (var f = 0; f < kSparkFrames; f++) {
      final c = paintHammerSpark(f);
      expect((c.width, c.height), (kSparkW, kSparkH), reason: 'spark f=$f');
      expect(_stats(c).opaque, greaterThanOrEqualTo(3), reason: 'spark f=$f');
    }

    for (var f = 0; f < kSleepZFrames; f++) {
      final c = paintSleepZ(f);
      expect((c.width, c.height), (7, 7), reason: 'sleepZ f=$f');
      expect(_stats(c).opaque, greaterThan(10), reason: 'sleepZ f=$f');
    }
  });

  test('tüm kareler birbirinden farklıdır', () {
    for (final who in [0, 1]) {
      for (final t in [_summerDay, _winterDay]) {
        final sigs = {
          for (var f = 0; f < kBuilderFrames; f++)
            _sig(paintBuilder(f, who, t)),
        };
        expect(sigs.length, kBuilderFrames,
            reason: 'who=$who winter=${t.winter}');
      }
    }

    final sparkSigs = {
      for (var f = 0; f < kSparkFrames; f++) _sig(paintHammerSpark(f)),
    };
    expect(sparkSigs.length, kSparkFrames);

    final zSigs = {
      for (var f = 0; f < kSleepZFrames; f++) _sig(paintSleepZ(f)),
    };
    expect(zSigs.length, kSleepZFrames);
  });

  test('iki usta tüm karelerde ve mevsimlerde birbirinden farklıdır', () {
    for (final t in [_summerDay, _winterDay]) {
      for (var f = 0; f < kBuilderFrames; f++) {
        final a = paintBuilder(f, 0, t);
        final b = paintBuilder(f, 1, t);
        expect(_sig(a) == _sig(b), isFalse, reason: 'f=$f winter=${t.winter}');
      }
    }
  });

  test('tüm karelerde ayaklar veya tabure ayakları en alt satıra (y=14) basar',
      () {
    for (final who in [0, 1]) {
      for (final t in [_summerDay, _winterDay]) {
        for (var f = 0; f < kBuilderFrames; f++) {
          final st = _stats(paintBuilder(f, who, t));
          expect(st.bottom, kBuilderH - 1,
              reason: 'who=$who f=$f winter=${t.winter}');
        }
      }
    }
  });

  test('kış görünümü yazdan, gece gölgelemesi gündüzden farklıdır', () {
    for (final who in [0, 1]) {
      for (var f = 0; f < kBuilderFrames; f++) {
        final summer = paintBuilder(f, who, _summerDay);
        final winter = paintBuilder(f, who, _winterDay);
        final night = paintBuilder(f, who, _summerNight);
        expect(_sig(summer) == _sig(winter), isFalse,
            reason: 'kış atkısı who=$who f=$f');
        expect(_sig(summer) == _sig(night), isFalse,
            reason: 'gece tonu who=$who f=$f');
      }
    }
  });

  test('sınır dışı kare indeksleri güvenle döner', () {
    expect(_sig(paintBuilder(-1, 0, _summerDay)),
        _sig(paintBuilder(kBuilderFrames - 1, 0, _summerDay)));
    expect(_sig(paintBuilder(kBuilderFrames, 1, _winterDay)),
        _sig(paintBuilder(0, 1, _winterDay)));
    expect(_sig(paintHammerSpark(kSparkFrames)), _sig(paintHammerSpark(0)));
    expect(_sig(paintSleepZ(kSleepZFrames)), _sig(paintSleepZ(0)));
  });

  test(
      'şemsiyeli kareler (8-10) ayrıdır, üst satırlarda tente vardır ve iki usta farklıdır',
      () {
    for (final who in [0, 1]) {
      final sigs = {
        for (final f in [8, 9, 10]) _sig(paintBuilder(f, who, _springDay)),
      };
      expect(sigs.length, 3, reason: 'who=$who şemsiye kareleri farklı olmalı');

      int topRow(PixelCanvas c) {
        for (var y = 0; y < c.height; y++) {
          for (var x = 0; x < c.width; x++) {
            if (c.pixel(x, y).a > 0) return y;
          }
        }
        return c.height;
      }

      // Yürüyüş A (kare 9), bekleme (8) ve yürüyüş B'den (10) 1px yukarıdadır.
      expect(topRow(paintBuilder(9, who, _springDay)),
          topRow(paintBuilder(8, who, _springDay)) - 1,
          reason: 'who=$who yürüyüş A 1px yukarı yaylanmalı');
      expect(topRow(paintBuilder(10, who, _springDay)),
          topRow(paintBuilder(8, who, _springDay)),
          reason: 'who=$who yürüyüş B taban yükseklikte olmalı');

      for (final f in [8, 9, 10]) {
        final c = paintBuilder(f, who, _springDay);
        // Üst satırlarda (y=0..4) geniş şemsiye tentesi pikselleri bulunmalı.
        var topOpaque = 0;
        var minX = c.width, maxX = -1;
        for (var y = 0; y <= 4; y++) {
          for (var x = 0; x < c.width; x++) {
            if (c.pixel(x, y).a > 0) {
              topOpaque++;
              if (x < minX) minX = x;
              if (x > maxX) maxX = x;
            }
          }
        }
        expect(topOpaque, greaterThanOrEqualTo(20),
            reason: 'who=$who f=$f üst satırlarda şemsiye tentesi olmalı');
        expect(maxX - minX + 1, greaterThanOrEqualTo(9),
            reason: 'who=$who f=$f şemsiye tentesi en az 9px geniş olmalı');
      }
    }

    // İki ustanın şemsiyeli kareleri ve özellikle üst tente renkleri farklıdır.
    for (final f in [8, 9, 10]) {
      final her = paintBuilder(f, 0, _springDay);
      final him = paintBuilder(f, 1, _springDay);
      expect(_sig(her) == _sig(him), isFalse, reason: 'f=$f iki usta farklı');

      var canopyDiff = 0;
      for (var y = 0; y <= 4; y++) {
        for (var x = 0; x < her.width; x++) {
          if (her.pixel(x, y) != him.pixel(x, y)) canopyDiff++;
        }
      }
      expect(canopyDiff, greaterThanOrEqualTo(10),
          reason: 'f=$f pembe ve mavi şemsiye tentesi farklı olmalı');
    }
  });

  test('PREVIEW=1: ustalar, kıvılcım ve zZ önizleme sayfaları', () async {
    if (!previewEnabled) return;
    final rows = <List<PixelCanvas>>[
      [for (var f = 0; f < kBuilderFrames; f++) paintBuilder(f, 0, _summerDay)],
      [for (var f = 0; f < kBuilderFrames; f++) paintBuilder(f, 1, _summerDay)],
      [for (var f = 0; f < kBuilderFrames; f++) paintBuilder(f, 0, _winterDay)],
      [for (var f = 0; f < kBuilderFrames; f++) paintBuilder(f, 1, _winterDay)],
      [
        for (final f in [8, 9, 10]) paintBuilder(f, 0, _springDay),
        for (final f in [8, 9, 10]) paintBuilder(f, 1, _springDay),
        for (final f in [8, 9, 10]) paintBuilder(f, 0, _autumnDusk),
        for (final f in [8, 9, 10]) paintBuilder(f, 1, _autumnDusk),
      ],
      [
        for (var f = 0; f < kSparkFrames; f++) paintHammerSpark(f),
        for (var f = 0; f < kSleepZFrames; f++) paintSleepZ(f),
      ],
    ];

    await writeSheet('build/previews/builders.png', rows, scale: 6);
    await writeSheet(
      'build/previews/builders_snow.png',
      rows,
      scale: 6,
      bg: const Color(0xFFE8EEF6),
    );
  });
}
