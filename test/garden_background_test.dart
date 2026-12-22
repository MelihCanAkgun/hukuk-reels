// Arka plan (784×554 nokta) yalnız görünüşü değişecekse yeniden çizilir:
// her eşya taşımada baştan çizmek telefonda takılma yapar.
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_lands.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

const _day = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _night = GardenTime(GardenSeason.summer, GardenPhase.night, false, 0);
const _xmas = GardenTime(GardenSeason.winter, GardenPhase.night, true, 0);

GardenMove _put(String uid, int x, int y, [String? kind]) =>
    GardenMove(uid, x, y, 1, kind: kind, variant: kind == null ? null : 0);

/// Geceyi değiştirebilen market eşyaları da bahçede.
final _shop = {
  for (final (i, k) in const ['gazebo', 'toolShed', 'lamp', 'bigPine'].indexed)
    'shop-${i + 1}': _put('shop-${i + 1}', 80 + 70 * i, 200, k),
};

bool _same(PixelCanvas a, PixelCanvas b) {
  for (var y = 0; y < a.height; y++) {
    for (var x = 0; x < a.width; x++) {
      if (a.pixel(x, y) != b.pixel(x, y)) return false;
    }
  }
  return true;
}

void main() {
  testWidgets('Eşya taşımak arka planı yeniden çizdirmez', (t) async {
    await t.runAsync(() async {
      final l = GardenLayout(6);
      final art = await GardenArt.load(l, _day);
      final bg = art.background;
      final bench = l.items.firstWhere((i) => i.kind == 'bench');
      final moved =
          l.withMoves({bench.uid: _put(bench.uid, bench.x + 9, bench.y + 5)});
      expect(await art.rebakeBackground(moved), isNull);
      expect(identical(art.background, bg), isTrue);
      expect(art.layout, same(moved));

      // Yatağın toprağı ve alınan arazi arka plandadır.
      final bed = l.beds.first;
      final dug = moved.withMoves({bed.uid: _put(bed.uid, bed.x + 9, bed.y)});
      expect(await art.rebakeBackground(dug), same(bg));
      bg.dispose();
      final before = art.background;
      final bought = dug.withMoves({bed.uid: _put(bed.uid, bed.x + 9, bed.y)},
          lands: {kGardenLands.first.id});
      expect(await art.rebakeBackground(bought), same(before));
      before.dispose();
      art.dispose();
    });
  });

  testWidgets('Süren çizim, geri alınan taşımanın üstüne yazmaz', (t) async {
    await t.runAsync(() async {
      final l = GardenLayout(6);
      final art = await GardenArt.load(l, _day);
      final bg = art.background;
      final bed = l.beds.first;
      final slow = art.rebakeBackground(
          l.withMoves({bed.uid: _put(bed.uid, bed.x + 9, bed.y)}));
      final undo = l.withMoves(const {});
      expect(await art.rebakeBackground(undo), isNull);
      expect(await slow, isNull);
      expect(identical(art.background, bg), isTrue);
      expect(art.layout, same(undo));
      art.dispose();
    });
  });

  // Atlanan her çizim gerçekten aynı olmalı: her eşya, gündüz/gece/Noel.
  for (final (name, time) in const [
    ('gündüz', _day),
    ('gece', _night),
    ('Noel', _xmas),
  ]) {
    test('Atlanan arka plan nokta nokta aynıdır: $name', () {
      final l = GardenLayout(6).withMoves(_shop);
      final base = paintGardenBackground(l, time);
      final seen = <String>{};
      var skipped = 0;
      for (final it in l.items) {
        if (!seen.add(it.kind)) continue;
        final next = l.withMoves({
          ..._shop,
          it.uid: _put(it.uid, it.x + 9, it.y + 5,
              it.uid.startsWith('shop-') ? it.kind : null)
        });
        if (!sameGardenBackground(l, next, time)) continue;
        skipped++;
        expect(_same(base, paintGardenBackground(next, time)), isTrue,
            reason: it.kind);
      }
      if (name != 'Noel') expect(skipped, greaterThan(5));
    });
  }
}
