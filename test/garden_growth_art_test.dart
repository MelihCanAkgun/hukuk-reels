import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_decor_any.dart';
import 'package:hukuk_reels/features/garden/garden_decor_growth.dart';
import 'package:hukuk_reels/features/garden/garden_growth.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _seasons = [
  GardenTime(GardenSeason.spring, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.summer, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.winter, GardenPhase.day, true, .5),
];

int _opaque(PixelCanvas c) {
  var n = 0;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a > 0) n++;
    }
  }
  return n;
}

void main() {
  test('her aşama tür boyutunda, büyüdükçe dolar, solgun hâli farklı', () {
    for (final kind in kGrowthSpecs.keys) {
      final k = gardenKind(kind)!;
      final sp = kGrowthSpecs[kind]!;
      for (final t in _seasons) {
        var last = 0;
        for (var st = 0; st < sp.stages; st++) {
          final c = paintAnyKind(kind, 0, t, stage: st);
          expect((c.width, c.height), (k.w, k.h), reason: '$kind $st');
          final n = _opaque(c);
          expect(n, greaterThan(0), reason: '$kind $st');
          if (st > 0) {
            expect(n, greaterThanOrEqualTo(last), reason: '$kind $st');
          }
          last = n;
        }
        if (!t.winter) {
          final a = paintGrowthStage(kind, 0, sp.stages - 2, t);
          final b = paintGrowthStage(kind, 0, sp.stages - 2, t, wilted: true);
          var diff = 0;
          for (var y = 0; y < a.height; y++) {
            for (var x = 0; x < a.width; x++) {
              if (a.pixel(x, y) != b.pixel(x, y)) diff++;
            }
          }
          expect(diff, greaterThan(3), reason: 'solgun $kind');
        }
      }
    }
  });

  test('sulama simgesi 9x11 ve iki karesi farklı', () {
    final a = paintWaterIcon(0), b = paintWaterIcon(1);
    expect((a.width, a.height), (kWaterIconW, kWaterIconH));
    expect(_opaque(a), greaterThan(40));
    expect(a.pixel(3, 4) == b.pixel(3, 4), isFalse);
  });

  test('PREVIEW=1: büyüme aşamaları sayfası', () async {
    if (!previewEnabled) return;
    final rows = <List<PixelCanvas>>[];
    for (final kind in kGrowthSpecs.keys) {
      final sp = kGrowthSpecs[kind]!;
      for (final t in [_seasons[1], _seasons[3]]) {
        rows.add([
          for (var st = 0; st < sp.stages; st++)
            paintAnyKind(kind, 0, t, stage: st),
          paintAnyKind(kind, 0, t, stage: sp.stages - 2, wilted: true),
          paintWaterIcon(0),
        ]);
      }
    }
    await writeSheet(
        '/private/tmp/claude-501/s/303793203869/scratchpad/preview/growth.png',
        rows,
        scale: 4);
  });
}
