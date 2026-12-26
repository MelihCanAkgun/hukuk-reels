import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_obstacles.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';
import 'package:hukuk_reels/features/look2/background.dart';
import 'package:hukuk_reels/features/look2/garden/homes.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'package:hukuk_reels/features/look2/look.dart';
import 'package:flutter_test/flutter_test.dart';

/// Yeni görünümün sözleşmesi: bir tür, bir yönde her varyant, seviye ve
/// mevsimde aynı tuvali ve ayağı kullanır; ayağı yere basar.
void main() {
  tearDown(() => newLook.value = false);

  test('her tür bütün hâllerinde aynı kutuyu kullanır', () {
    for (final k in {
      ...kGardenKinds,
      ...kShopOnlyKinds,
      ...kObstacleGardenKinds
    }.values) {
      for (final dir in facingCycle(k.id)) {
        final first = look2(k.id, 0, dir, 1, GardenSeason.summer);
        for (var v = 0; v < (k.id == 'cropPlot' ? 32 : k.variants); v++) {
          for (var lv = 1; lv <= 5; lv++) {
            for (final s in GardenSeason.values) {
              final p = look2(k.id, v, dir, lv, s);
              final at = '${k.id} yön $dir varyant $v seviye $lv ${s.name}';
              expect(p == null, first == null, reason: '$at eksik');
              if (p == null) continue;
              expect((
                p.art.w,
                p.art.h,
                p.ax,
                p.ay
              ), (
                first!.art.w,
                first.art.h,
                first.ax,
                first.ay
              ), reason: at);
              expect([
                for (var x = 0; x < p.art.w; x++)
                  if (p.art.at(x, p.ay) != Tone.none) x
              ], isNotEmpty, reason: '$at yere basmıyor');
            }
          }
        }
      }
    }
  });

  test('ev her seviyede büyür, kapısı ve pencereleri resmin içindedir', () {
    for (var lv = 1; lv <= 5; lv++) {
      final look = homeLook(lv);
      for (final s in GardenSeason.values) {
        final p = homePiece(lv, s);
        expect((p.art.w, p.art.h, p.ax), (look.w, look.h, look.door));
        expect(p.ay, p.art.h - 1);
      }
      expect(look.windows.every((x) => x > 0 && x < look.w), isTrue);
      expect(look.chimney.x, inInclusiveRange(0, look.w));
      expect(look.w, lessThanOrEqualTo(104));
      expect(look.h, lessThanOrEqualTo(74));
    }
  });

  test('anahtar kapalıyken eski ölçüler, açıkken yeni çizim', () {
    const t = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
    final old = GardenLayout(0);
    expect(paintLook2('lamp', 0, 0, 1, t), isNull);
    newLook.value = true;
    final fresh = GardenLayout(0);
    // Köy koordinatları ortaktır: kayıt iki görünümde de aynıdır.
    expect([for (final i in fresh.items) (i.uid, i.x, i.y)],
        [for (final i in old.items) (i.uid, i.x, i.y)]);
    final clock = Stopwatch()..start();
    final c = paintBackground2(fresh, t);
    // ignore: avoid_print
    print('arka plan ${c.width}x${c.height}: ${clock.elapsedMilliseconds} ms');
    clock.reset();
    paintBackground2(
        fresh.withMoves(
            {'t-tea-bench': const GardenMove('t-tea-bench', 280, 44, 1)}),
        t);
    // ignore: avoid_print
    print('eşya taşınınca: ${clock.elapsedMilliseconds} ms');
  });
}
