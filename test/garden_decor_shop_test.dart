import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_decor_shop.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _times = [
  GardenTime(GardenSeason.spring, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.summer, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.winter, GardenPhase.day, true, .5),
  GardenTime(GardenSeason.autumn, GardenPhase.night, false, .5),
];

String _sig(PixelCanvas c) {
  final b = StringBuffer();
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      b.write(c.pixel(x, y).toARGB32().toRadixString(16));
    }
  }
  return b.toString();
}

void main() {
  test('Kalpli bankın temel çiziminde hiçbir piksel kırpılmaz', () {
    for (final t in _times) {
      final base = paintShopDecor('heartBench', 0, t);
      final look = paintLook('heartBench', 0, 0, 1, t);
      final padded = PixelCanvas(look.width, look.height)..blit(base, 3, 8);
      expect(_sig(padded), _sig(look));
    }
  });

  test('Korkuluk beş seviyede de aynı alanda farklı görünür', () {
    for (final t in _times) {
      final images = <String>{};
      for (var l = 1; l <= 5; l++) {
        final c = paintLook('scarecrow', 0, 0, l, t);
        expect((c.width, c.height), (13, 29));
        images.add(_sig(c));
      }
      expect(images.length, 5);
    }
  });

  test('her market eşyası tür boyutunda, ayağı dolu, ortası yer kaplar', () {
    for (final e in kShopOnlyKinds.entries) {
      for (var v = 0; v < e.value.variants; v++) {
        for (final t in _times) {
          final c = paintShopDecor(e.key, v, t);
          expect((c.width, c.height), (e.value.w, e.value.h), reason: e.key);
          var n = 0, bottom = -1;
          for (var y = 0; y < c.height; y++) {
            for (var x = 0; x < c.width; x++) {
              if (c.pixel(x, y).a > 0) {
                n++;
                bottom = y;
              }
            }
          }
          expect(n, greaterThan(e.value.w * e.value.h ~/ 8), reason: e.key);
          // Ayak noktası tuvalin dibinde: eşya havada durmaz.
          expect(bottom, greaterThanOrEqualTo(e.value.h - 2), reason: e.key);
          // Yer tutucu mor kutu kalmadı.
          expect(c.pixel(e.value.w ~/ 2, e.value.h ~/ 2),
              isNot(const Color(0xFFB07AC0)),
              reason: e.key);
        }
      }
    }
  });

  test('kışın her eşya yazdan farklı görünür', () {
    for (final kind in kShopOnlyKinds.keys) {
      // Tarla kışın da ekilir: sürülmüş toprak karla örtülmez.
      if (kind == 'cropPlot') continue;
      final summer = paintShopDecor(kind, 0, _times[1]);
      final winter = paintShopDecor(kind, 0, _times[3]);
      expect(_sig(summer) == _sig(winter), isFalse, reason: kind);
    }
  });

  test('PREVIEW=1: market eşyaları sayfası', () async {
    if (!previewEnabled) return;
    final rows = <List<PixelCanvas>>[];
    final kinds = [
      for (final e in kShopOnlyKinds.entries)
        for (var v = 0; v < e.value.variants; v++) (e.key, v)
    ];
    for (var i = 0; i < kinds.length; i += 5) {
      for (final t in _times) {
        rows.add([
          for (final (k, v) in kinds.skip(i).take(5)) paintShopDecor(k, v, t)
        ]);
      }
    }
    await writeSheet(
        '/private/tmp/claude-501/s/303793203869/scratchpad/preview/shop.png',
        rows,
        scale: 4);
  });
}
