// Doğa türlerinin dört yönü: kutu ölçüsü, birbirinden farklı görünüş, tacın
// meyveleri taşıması.
//
// Önizleme: --dart-define=PREVIEW=1 --dart-define=OUT=<klasör>
// [--dart-define=KINDS=oak,birch]
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_ranch.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_side_nature.dart';
import 'package:hukuk_reels/features/garden/garden_soil.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/previews/yan');
const _only = String.fromEnvironment('KINDS');

GardenTime _day(GardenSeason s) => GardenTime(s, GardenPhase.day, false, .5);

/// Dört yöne dönmesi gereken doğa türleri.
const _kinds = [
  'flowers', 'flowerBed', 'lavender', 'tulipBed', 'planter', //
  'heartFlowerBed', 'roseBush', 'sunflowers', 'bush', 'tallGrass', 'reeds',
  'log', 'stump', 'pumpkins', 'rock', 'mushrooms', 'leafPile', 'oak', 'birch',
  'cherry', 'smallPine', 'bigPine', 'fruitTree', 'hiveTree', 'appleTree',
  'berryBush', 'cropPlot', 'bed', 'weeds', 'stones', 'branch', 'molehill',
  'mushroomRing',
];

/// Bir türün sınanacak görünüşleri: (biçim, seviye).
List<(int, int)> _looks(String kind) => switch (kind) {
      // Komşuluk biçimleri: tek, araya sıkışmış, köşe, öbür kenar.
      'cropPlot' => [
          for (final v in const [0, 5, 10, 15, 16, 25])
            for (var lv = 1; lv <= 5; lv++) (v, lv)
        ],
      'appleTree' || 'berryBush' => [
          for (final v in const [0, kRestingVariant])
            for (var lv = 1; lv <= 5; lv++) (v, lv)
        ],
      _ => [for (var v = 0; v < gardenKind(kind)!.variants; v++) (v, 1)],
    };

final _times = [
  for (final s in GardenSeason.values) _day(s),
  const GardenTime(GardenSeason.winter, GardenPhase.night, true, 0),
];

/// İki resim arasında değişen piksel sayısı; boyut farklıysa -1.
int _diff(PixelCanvas a, PixelCanvas b, {bool mirror = false}) {
  if (a.width != b.width || a.height != b.height) return -1;
  var n = 0;
  for (var y = 0; y < a.height; y++) {
    for (var x = 0; x < a.width; x++) {
      if (a.pixel(x, y) != b.pixel(mirror ? b.width - 1 - x : x, y)) n++;
    }
  }
  return n;
}

int _filled(PixelCanvas c) {
  var n = 0;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a > 0) n++;
    }
  }
  return n;
}

void main() {
  test('Bütün doğa türleri tabloda ve dört yöne döner', () {
    expect(kNatureSides.keys.toSet(), _kinds.toSet());
    for (final kind in _kinds) {
      expect(facingCycle(kind), [0, 1, 2, 3], reason: kind);
    }
  });

  test('Yatay sıralar yanda dikey uzanır', () {
    for (final kind in const [
      'flowers', 'flowerBed', 'lavender', 'tulipBed', 'planter', //
      'heartFlowerBed', 'log', 'branch', 'cropPlot', 'bed',
    ]) {
      final s = kNatureSides[kind]!;
      expect(s.h, greaterThan(s.w), reason: kind);
      expect(s.fh, greaterThan(s.fw), reason: kind);
    }
    final plot = kNatureSides['cropPlot']!;
    expect((plot.w, plot.h, plot.fw, plot.fh), (16, 30, 12, 28));
  });

  test('Yan ve arka çizim kutuya tam oturur, dört yön birbirinden farklı', () {
    final bad = <String>{};
    for (final kind in _kinds) {
      for (final t in _times) {
        for (final (v, lv) in _looks(kind)) {
          final at = '$kind#$v@$lv ${t.season.name} ${t.phase.name}';
          for (final d in const [1, 2]) {
            final own = paintNatureSide(kind, v, d, lv, t);
            final box = lookBox(kind, d);
            if (own == null || own.width != box.w || own.height != box.h) {
              bad.add('$at yön $d: kutu');
            }
          }
          final c = [
            for (final d in const [0, 1, 2, 3]) paintLook(kind, v, d, lv, t)
          ];
          // Birkaç piksel değil, gözle görülür fark; ayna da sayılmaz.
          final least = _filled(c[0]) * .12;
          for (var a = 0; a < 4; a++) {
            for (var b = a + 1; b < 4; b++) {
              final plain = _diff(c[a], c[b]);
              if (plain >= 0 && plain < least) {
                bad.add('$at: $a ile $b benzer ($plain / ${least.round()})');
              }
              final flip = _diff(c[a], c[b], mirror: true);
              if ((a, b) != (1, 3) && flip >= 0 && flip < least) {
                bad.add('$at: $b, $a yönünün aynası ($flip)');
              }
            }
          }
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('Meyveler her yönde yaprağın üstüne düşer', () async {
    final bad = <String>{};
    for (final kind in const ['appleTree', 'berryBush']) {
      for (var lv = 1; lv <= 5; lv++) {
        for (final d in const [1, 2, 3]) {
          final box = lookBox(kind, d);
          final c = paintLook(kind, 0, d, lv, _day(GardenSeason.summer));
          // Yarı büyümüş meyve: hatsız, 3 × 3 nokta.
          final rec = ui.PictureRecorder();
          paintFruitOverlay(ui.Canvas(rec), kind,
              x: box.ax.toDouble(),
              y: box.ay.toDouble(),
              level: lv,
              progress: .6);
          final img = await rec.endRecording().toImage(box.w, box.h);
          final data = (await img.toByteData())!;
          for (var y = 0; y < box.h; y++) {
            for (var x = 0; x < box.w; x++) {
              if (data.getUint8((y * box.w + x) * 4 + 3) == 0) continue;
              if (c.pixel(x, y).a == 0) bad.add('$kind@$lv yön $d: $x,$y');
            }
          }
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('Önizleme', () async {
    final kinds = _only.isEmpty ? kNatureSides.keys : _only.split(',');
    for (final kind in kinds) {
      final tiered = kTierHeadroom.containsKey(kind);
      await writeSheet(
          '$_out/$kind.png',
          [
            for (var v = 0; v < (tiered ? 5 : gardenKind(kind)!.variants); v++)
              [
                for (final s in const [
                  GardenSeason.spring,
                  GardenSeason.summer,
                  GardenSeason.autumn,
                  GardenSeason.winter
                ])
                  for (final d in const [0, 1, 2, 3])
                    tiered
                        ? paintLook(kind, 0, d, v + 1, _day(s))
                        : paintLook(kind, v, d, 1, _day(s)),
              ],
          ],
          scale: 5);
    }
  }, skip: !previewEnabled);

  test('Önizleme: dinlenen ağaçlar ve Noel gecesi', () async {
    for (final kind in const ['appleTree', 'berryBush']) {
      await writeSheet(
          '$_out/rest_$kind.png',
          [
            for (var lv = 1; lv <= 5; lv++)
              [
                for (final s in GardenSeason.values)
                  for (final d in const [0, 1, 2, 3])
                    paintLook(kind, kRestingVariant, d, lv, _day(s)),
              ],
          ],
          scale: 5);
    }
    await writeSheet(
        '$_out/noel.png',
        [
          for (final kind in const ['bigPine', 'hiveTree', 'planter'])
            [
              for (final p in const [GardenPhase.day, GardenPhase.night])
                for (final d in const [0, 1, 2, 3])
                  paintLook(kind, 0, d, 1,
                      GardenTime(GardenSeason.winter, p, true, .5)),
            ],
        ],
        scale: 5);
  }, skip: !previewEnabled);

  test('Önizleme: yan yana yan tarlalar', () async {
    PixelCanvas patch(int lv, GardenTime t) {
      final out = PixelCanvas(44, 64);
      for (var r = 0; r < 2; r++) {
        for (var q = 0; q < 3; q++) {
          final mask = (r > 0 ? kPlotN : kPlotS) |
              (q < 2 ? kPlotE : 0) |
              (q > 0 ? kPlotW : 0);
          out.blit(paintPlotSoil(mask, lv, t, dir: 1), q * 12, r * 28);
        }
      }
      return out;
    }

    await writeSheet(
        '$_out/tarlalar.png',
        [
          for (final s in const [GardenSeason.summer, GardenSeason.winter])
            [for (var lv = 1; lv <= 5; lv++) patch(lv, _day(s))],
        ],
        scale: 5);
  }, skip: !previewEnabled);
}
