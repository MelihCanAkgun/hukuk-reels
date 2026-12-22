// Dikey çit ve çalı yatay olanla aynı çit gibi görünür: aynı kazık, aynı
// kiriş, aynı renk; uç uca ve köşede kesintisiz birleşir.
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _summer = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _winter = GardenTime(GardenSeason.winter, GardenPhase.day, false, .5);

/// Oyundaki gibi ayak noktasına göre, ayağı aşağıda olan önde.
PixelCanvas scene(
    int w, int h, List<(String, int, int, int, int, int)> items, GardenTime t) {
  final out = PixelCanvas(w, h);
  final sorted = [...items]..sort((a, b) => a.$4.compareTo(b.$4));
  for (final (kind, v, x, y, dir, lv) in sorted) {
    final b = lookBox(kind, dir);
    out.blit(paintLook(kind, v, dir, lv, t), x - b.ax, y - b.ay);
  }
  return out;
}

/// Kapalı kare + yanında uzun dikey sıra.
List<(String, int, int, int, int, int)> yard(String kind, int v, int lv) => [
      for (var i = 0; i < 3; i++) (kind, v, 20 + i * 24, 30, 0, lv),
      for (var i = 0; i < 3; i++) (kind, v, 20 + i * 24, 78, 0, lv),
      for (var i = 0; i < 2; i++)
        (kind, v, kind == 'hedge' ? 10 : 9, 54 + i * 24, 1, lv),
      for (var i = 0; i < 2; i++)
        (kind, v, kind == 'hedge' ? 77 : 78, 54 + i * 24, 1, lv),
    ];

const _night = GardenTime(GardenSeason.summer, GardenPhase.night, false, .5);

void main() {
  for (final t in [_summer, _winter, _night]) {
    test(
        'dikey çitin direği yatay sıranın direğiyle aynıdır (${t.season.name},'
        ' ${t.phase.name})', () {
      for (var v = 0; v < 2; v++) {
        for (var lv = 1; lv <= 5; lv++) {
          final front = paintLook('picketFence', v, 0, lv, t);
          final side = paintLook('picketFence', v, 1, lv, t);
          // Yan yana iki yatay parçanın birleşen direği: 22, 23 | 0, 1.
          // Kapak, gövde ve ayak satırları (fener ve alem ışığı dışında).
          for (var y = 6; y <= 16; y++) {
            for (final (i, c) in const [22, 23, 0, 1].indexed) {
              expect(side.pixel(3 + i, side.height - 18 + y).toARGB32(),
                  front.pixel(c, y).toARGB32(),
                  reason: 'v$v L$lv ($c, $y)');
            }
          }
        }
      }
    });
  }

  test('dikey sıra kopmaz: arada çim deliği yok, ek yeri belli olmaz', () {
    for (final (kind, x0, x1) in const [
      ('picketFence', 3, 6),
      ('hedge', 2, 9)
    ]) {
      for (final t in [_summer, _winter, _night]) {
        for (var v = 0; v < 2; v++) {
          for (var lv = 1; lv <= 5; lv++) {
            final b = lookBox(kind, 1);
            final one = scene(
                b.w,
                110,
                [
                  for (var i = 0; i < 3; i++)
                    (kind, v, b.ax, 60 + i * 24, 1, lv),
                ],
                t);
            // Ortadaki parça boyunca her satır dolu.
            for (var y = 60 - 10; y <= 107; y++) {
              for (var x = x0; x <= x1; x++) {
                expect(one.pixel(x, y).a, greaterThan(0),
                    reason: '$kind v$v L$lv ($x, $y)');
              }
            }
            // Desen her 24 birimde birebir yinelenir.
            for (var y = 46; y < 70; y++) {
              for (var x = 0; x < b.w; x++) {
                expect(
                    one.pixel(x, y).toARGB32(), one.pixel(x, y + 24).toARGB32(),
                    reason: '$kind v$v L$lv ek yeri ($x, $y)');
              }
            }
          }
        }
      }
    }
  });

  test('PREVIEW=1: çit ve çalı avluları', () async {
    if (!previewEnabled) return;
    for (final kind in ['picketFence', 'hedge']) {
      await writeSheet(
          'build/previews/cit/$kind.png',
          [
            for (var v = 0; v < 2; v++)
              [
                for (var lv = 1; lv <= 5; lv++)
                  scene(92, 84, yard(kind, v, lv), _summer)
              ],
            [
              for (var lv = 1; lv <= 5; lv++)
                scene(92, 84, yard(kind, lv % 2, lv), _winter)
            ],
          ],
          scale: 4,
          bg: const ui.Color(0xFF55A24A));
    }
  });
}
