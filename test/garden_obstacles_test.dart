import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_decor_any.dart';
import 'package:hukuk_reels/features/garden/garden_decor_obstacles.dart';
import 'package:hukuk_reels/features/garden/garden_edit.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_obstacles.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/garden/garden_village.dart';

void main() {
  test('engel türleri çizimle aynı boyda, taşınamaz ve ödüllü', () {
    expect(kObstacleGardenKinds.keys.toSet(), kObstacleKinds.keys.toSet());
    expect(kObstacleRewards.keys.toSet(), kObstacleKinds.keys.toSet());
    for (final e in kObstacleKinds.entries) {
      final k = gardenKind(e.key)!;
      expect((
        k.w,
        k.h,
        k.fw,
        k.fh
      ), (
        e.value.w,
        e.value.h,
        e.value.fw,
        e.value.fh
      ), reason: e.key);
      expect(k.movable, isFalse);
      expect(k.variants, kObstacleVariants);
      const t = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
      for (var v = 0; v < kObstacleVariants; v++) {
        final c = paintAnyKind(e.key, v, t);
        expect((c.width, c.height), (k.w, k.h));
      }
    }
  });

  test('engel JSON\'u ve bahçe eşyası', () {
    final o = GardenObstacle.fromJson(
        {'id': 7, 'kind': 'stones', 'variant': 2, 'x': 40, 'y': 90})!;
    expect(o.uid, 'obs-7');
    expect(
        GardenObstacle.fromJson({'id': 1, 'kind': 'volcano', 'x': 1, 'y': 1}),
        isNull);
    final items = applyMoves(const [], {
      o.uid: GardenMove(o.uid, o.x, o.y, 0, kind: o.kind, variant: o.variant),
    });
    expect(items.single.kind, 'stones');
    // Engelin üstüne eşya konamaz.
    final village = buildVillage(beds: 6);
    const bench = GardenItem('x', 'birdhouse', 40, 90);
    expect(canPlaceGardenItem(bench, 40, 90, village, items), isFalse);
  });
}
