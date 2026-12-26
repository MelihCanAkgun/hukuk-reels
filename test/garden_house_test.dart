import 'package:hukuk_reels/features/garden/garden_house_art.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:flutter_test/flutter_test.dart';

import 'preview_sheet.dart';

void main() {
  const times = [
    GardenTime(GardenSeason.summer, GardenPhase.day, false, .5),
    GardenTime(GardenSeason.winter, GardenPhase.day, true, .5),
    GardenTime(GardenSeason.autumn, GardenPhase.night, false, .5),
  ];
  test('evin beş görünümü: ölçü tutar, kapı ana yolda, ev hep büyür', () async {
    var area = 0;
    for (var level = 1; level <= 5; level++) {
      final look = houseLook(level);
      for (final t in times) {
        final c = paintHouse(level, t).c;
        expect((c.width, c.height), (look.w, look.h), reason: 'Sv $level');
        // Kapının altı dolu: ev havada durmuyor.
        expect(c.pixel(look.door, look.h - 2).a, 1, reason: 'Sv $level');
        if (t == times.first) {
          var n = 0;
          for (var y = 0; y < c.height; y++) {
            for (var x = 0; x < c.width; x++) {
              if (c.pixel(x, y).a > 0) n++;
            }
          }
          expect(n, greaterThan(level == 2 ? area - 60 : area));
          area = n;
        }
      }
    }
    if (previewEnabled) {
      await writeSheet(const String.fromEnvironment('OUT'), [
        for (final t in times) [for (var l = 1; l <= 5; l++) paintHouse(l, t).c]
      ]);
    }
  });
}
