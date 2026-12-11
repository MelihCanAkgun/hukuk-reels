import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_critters_pond.dart';
import 'package:hukuk_reels/features/garden/garden_critters_water.dart';
import 'package:hukuk_reels/features/garden/garden_critters_young.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _springDay = GardenTime(GardenSeason.spring, GardenPhase.day, false, 0.5);
const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5);
const _autumnDay = GardenTime(GardenSeason.autumn, GardenPhase.day, false, 0.5);
const _winterDay = GardenTime(GardenSeason.winter, GardenPhase.day, false, 0.5);
const _summerNight =
    GardenTime(GardenSeason.summer, GardenPhase.night, false, 0.5);

const _times = [
  _springDay,
  _summerDay,
  _autumnDay,
  _winterDay,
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

/// Tuvaldeki tam opak (alfa == 1.0) piksel sayısını döndürür.
int _opaqueCount(PixelCanvas c) {
  var n = 0;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a == 1.0) n++;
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

/// Önizleme satırındaki sprite'ları belirli [bg] renkli tek şerit üstüne
/// alt hizalı dizer.
PixelCanvas _stripOnBg(
  List<PixelCanvas> sprites,
  ui.Color bg, {
  int padX = 4,
  int padY = 3,
  int gap = 4,
}) {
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

/// Nilüfer yaprağı üstüne oturan kurbağa bileşik önizlemesi üretir.
PixelCanvas _frogOnPad(int frogFrame, int padVariant, GardenTime t) {
  final out = PixelCanvas(kLilyW, kFrogH + 2);
  out.blit(paintLilyPad(padVariant, t), 0, kFrogH - 3);
  out.blit(paintFrog(frogFrame, t), 1, 0);
  return out;
}

void main() {
  test('kurbağa: sabitler, boyutlar, ayaklar y=6 ve tüm kareler farklı', () {
    expect((kFrogW, kFrogH), (9, 7));
    expect(kFrogAnchor, (4, 6));
    expect(kFrogFrames, 6);

    for (final t in _times) {
      for (var f = 0; f < kFrogFrames; f++) {
        final c = paintFrog(f, t);
        expect((c.width, c.height), (kFrogW, kFrogH), reason: 'frog f$f $t');
        expect(_visibleCount(c), greaterThan(18),
            reason: 'frog f$f boş olmamalı');
        expect(_hasRowPixel(c, kFrogH - 1), isTrue,
            reason: 'frog f$f y=6 ayak teması olmalı');
      }
    }

    final sigs = {
      for (var f = 0; f < kFrogFrames; f++) _sig(paintFrog(f, _summerDay)),
    };
    expect(sigs.length, kFrogFrames,
        reason: 'kurbağa 6 karesi birbirinden farklı olmalı');

    for (var f = 0; f < kFrogFrames; f++) {
      expect(
        _sig(paintFrog(f, _summerDay)) == _sig(paintFrog(f, _summerNight)),
        isFalse,
        reason: 'frog f$f gece gölgelemesi uygulanmalı',
      );
    }

    // Negatif ve taşan kare numaraları güvenle sarılır.
    expect(_sig(paintFrog(-1, _summerDay)),
        _sig(paintFrog(kFrogFrames - 1, _summerDay)));
    expect(_sig(paintFrog(kFrogFrames, _summerDay)),
        _sig(paintFrog(0, _summerDay)));
  });

  test('nilüfer yaprağı: boyutlar, 3 çeşit, sonbahar/kış ve gece farkı', () {
    expect((kLilyW, kLilyH), (11, 5));
    expect(kLilyVariants, 3);

    for (final t in _times) {
      final variantSigs = <String>{};
      for (var v = 0; v < kLilyVariants; v++) {
        final c = paintLilyPad(v, t);
        expect((c.width, c.height), (kLilyW, kLilyH), reason: 'lily v$v $t');
        expect(_visibleCount(c), greaterThan(20),
            reason: 'lily v$v boş olmamalı');
        variantSigs.add(_sig(c));
      }
      expect(variantSigs.length, kLilyVariants,
          reason: '$t zamanında 3 nilüfer çeşidi farklı olmalı');
    }

    for (var v = 0; v < kLilyVariants; v++) {
      final summer = _sig(paintLilyPad(v, _summerDay));
      final autumn = _sig(paintLilyPad(v, _autumnDay));
      final winter = _sig(paintLilyPad(v, _winterDay));
      final night = _sig(paintLilyPad(v, _summerNight));
      expect(summer == autumn, isFalse,
          reason: 'lily v$v sonbahar sarı-kahve olmalı');
      expect(summer == winter, isFalse,
          reason: 'lily v$v kış buz altı görünümü yazdan farklı olmalı');
      expect(summer == night, isFalse,
          reason: 'lily v$v gece gölgelemesi gündüzden farklı olmalı');
      expect(autumn == winter, isFalse,
          reason: 'lily v$v sonbahar ve kış farklı olmalı');
    }

    expect(_sig(paintLilyPad(-1, _summerDay)),
        _sig(paintLilyPad(kLilyVariants - 1, _summerDay)));
    expect(_sig(paintLilyPad(kLilyVariants, _summerDay)),
        _sig(paintLilyPad(0, _summerDay)));
  });

  test('koi balığı: boyutlar, 4 kare, 2 çeşit, saydamlık ve gece/kış farkı',
      () {
    expect((kKoiW, kKoiH), (10, 5));
    expect(kKoiFrames, 4);
    expect(kKoiVariants, 2);

    for (final t in _times) {
      for (var v = 0; v < kKoiVariants; v++) {
        final frameSigs = <String>{};
        for (var f = 0; f < kKoiFrames; f++) {
          final c = paintKoi(f, v, t);
          expect((c.width, c.height), (kKoiW, kKoiH),
              reason: 'koi v$v f$f $t');
          expect(_visibleCount(c), greaterThan(10),
              reason: 'koi v$v f$f boş olmamalı');
          frameSigs.add(_sig(c));
        }
        expect(frameSigs.length, kKoiFrames,
            reason: 'koi v$v $t 4 kare birbirinden farklı olmalı');
      }
    }

    // Çeşitler her karede birbirinden farklıdır.
    for (var f = 0; f < kKoiFrames; f++) {
      expect(
        _sig(paintKoi(f, 0, _summerDay)) == _sig(paintKoi(f, 1, _summerDay)),
        isFalse,
        reason: 'koi f$f iki çeşit farklı olmalı',
      );
    }

    // Su altı kareleri (0, 1) yarı saydam; sıçrayış (2) tam opak gövdeli;
    // halka (3) ortası boş (balıksız).
    for (var v = 0; v < kKoiVariants; v++) {
      for (final f in [0, 1]) {
        final c = paintKoi(f, v, _summerDay);
        expect(_opaqueCount(c), 0,
            reason: 'koi v$v f$f su altında yarı saydam olmalı');
      }
      final leap = paintKoi(2, v, _summerDay);
      expect(_opaqueCount(leap), greaterThan(18),
          reason: 'koi v$v f2 sıçrayış tam opak olmalı');

      final ring = paintKoi(3, v, _summerDay);
      expect(ring.pixel(4, 3).a, 0.0,
          reason: 'koi v$v f3 sıçrama halkası ortası boş (balıksız) olmalı');
      expect(ring.pixel(5, 3).a, 0.0,
          reason: 'koi v$v f3 sıçrama halkası ortası boş (balıksız) olmalı');
    }

    // Gece gölgelemesi ve kış buz altı farkı.
    for (var v = 0; v < kKoiVariants; v++) {
      for (var f = 0; f < kKoiFrames; f++) {
        expect(
          _sig(paintKoi(f, v, _summerDay)) ==
              _sig(paintKoi(f, v, _summerNight)),
          isFalse,
          reason: 'koi v$v f$f gece farklı olmalı',
        );
      }
      for (final f in [0, 1, 2]) {
        expect(
          _sig(paintKoi(f, v, _summerDay)) == _sig(paintKoi(f, v, _winterDay)),
          isFalse,
          reason: 'koi v$v f$f kış buz tonu yazdan farklı olmalı',
        );
      }
    }
  });

  test('gölet su sıçraması: 3 kare tam 9×6, dolu ve birbirinden farklı', () {
    expect((kSplashW, kSplashH), (9, 6));
    expect(kSplashFrames, 3);

    final sigs = <String>{};
    for (var f = 0; f < kSplashFrames; f++) {
      final c = paintPondSplash(f);
      expect((c.width, c.height), (kSplashW, kSplashH), reason: 'splash f$f');
      expect(_visibleCount(c), greaterThan(8),
          reason: 'splash f$f boş olmamalı');
      sigs.add(_sig(c));
    }
    expect(sigs.length, kSplashFrames,
        reason: 'su sıçraması 3 kare farklı olmalı');

    // Tepe karesi (1) en üst satıra (y=0) ulaşır; yükseliş (0) ve düşüş (2) ulaşmaz.
    expect(_hasRowPixel(paintPondSplash(0), 0), isFalse);
    expect(_hasRowPixel(paintPondSplash(1), 0), isTrue);
    expect(_hasRowPixel(paintPondSplash(2), 0), isFalse);
  });

  test('PREVIEW=1: gölet suyu, gece ve kış şeritli önizleme sayfası yazar',
      () async {
    if (!previewEnabled) return;

    // garden_world.dart (_pond) gerçek gölet renkleri:
    const pondMid = ui.Color(0xFF4798D2);
    const pondDeep = ui.Color(0xFF3A86C4);
    const pondIce = ui.Color(0xFFCFE6F5);
    final pondNight = _summerNight.shade(pondMid);

    final rows = <List<PixelCanvas>>[
      // Satır 1: Kurbağa 6 kare (çimen zeminde siluet ve dış hat kontrolü)
      [for (var f = 0; f < kFrogFrames; f++) paintFrog(f, _summerDay)],

      // Satır 2: Gerçek gölet suyu şeridi (0xFF4798D2) — kurbağa 0..5 + nilüfer 0..2 + yaprak üstü kurbağa
      [
        _stripOnBg(
          [
            for (var f = 0; f < kFrogFrames; f++) paintFrog(f, _summerDay),
            for (var v = 0; v < kLilyVariants; v++)
              paintLilyPad(v, _summerDay),
            _frogOnPad(0, 0, _summerDay),
            _frogOnPad(1, 0, _summerDay),
            _frogOnPad(5, 1, _summerDay),
          ],
          pondMid,
        ),
      ],

      // Satır 3: Derin gölet suyu şeridi (0xFF3A86C4) — koi 0 (0..3), koi 1 (0..3) ve su sıçraması (0..2)
      [
        _stripOnBg(
          [
            for (var f = 0; f < kKoiFrames; f++) paintKoi(f, 0, _summerDay),
            for (var f = 0; f < kKoiFrames; f++) paintKoi(f, 1, _summerDay),
            for (var f = 0; f < kSplashFrames; f++) paintPondSplash(f),
          ],
          pondDeep,
        ),
      ],

      // Satır 4: Mevsim şeridi (gölet suyu üstünde İlkbahar / Yaz / Sonbahar nilüfer yaprakları)
      [
        _stripOnBg(
          [
            for (var v = 0; v < kLilyVariants; v++)
              paintLilyPad(v, _springDay),
            for (var v = 0; v < kLilyVariants; v++)
              paintLilyPad(v, _summerDay),
            for (var v = 0; v < kLilyVariants; v++)
              paintLilyPad(v, _autumnDay),
          ],
          pondMid,
        ),
      ],

      // Satır 5: Gece şeridi (gerçek gölgelemeli gece gölet suyu üstünde)
      [
        _stripOnBg(
          [
            paintFrog(0, _summerNight),
            paintFrog(1, _summerNight),
            paintFrog(4, _summerNight),
            paintFrog(5, _summerNight),
            for (var v = 0; v < kLilyVariants; v++)
              paintLilyPad(v, _summerNight),
            paintKoi(0, 0, _summerNight),
            paintKoi(2, 0, _summerNight),
            paintKoi(0, 1, _summerNight),
            paintKoi(2, 1, _summerNight),
            paintKoi(3, 0, _summerNight),
            paintPondSplash(1),
          ],
          pondNight,
        ),
      ],

      // Satır 6: Kış şeridi (gerçek donmuş gölet buzu 0xFFCFE6F5 üstünde)
      [
        _stripOnBg(
          [
            for (var v = 0; v < kLilyVariants; v++)
              paintLilyPad(v, _winterDay),
            paintKoi(0, 0, _winterDay),
            paintKoi(1, 0, _winterDay),
            paintKoi(0, 1, _winterDay),
            paintKoi(2, 1, _winterDay),
            paintFrog(0, _winterDay),
            paintFrog(1, _winterDay),
            paintDuck(3, _winterDay, drake: true),
          ],
          pondIce,
        ),
      ],

      // Satır 7: Ölçek ve palet karşılaştırması (aynı gölet: ördek, ördek yavrusu, kurbağa+nilüfer, koi, sıçrama)
      [
        _stripOnBg(
          [
            paintDuck(0, _summerDay, drake: true),
            paintDuckling(0, _summerDay),
            _frogOnPad(0, 0, _summerDay),
            paintLilyPad(1, _summerDay),
            paintKoi(0, 0, _summerDay),
            paintKoi(2, 1, _summerDay),
            paintPondSplash(1),
            paintDuck(0, _summerDay, drake: false),
          ],
          pondMid,
        ),
      ],
    ];

    const outPath = 'build/previews/critters_pond.png';
    await writeSheet(outPath, rows, scale: 8, pad: 4);
    expect(File(outPath).existsSync(), isTrue);
  });
}
