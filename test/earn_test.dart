import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/shop/earn.dart';
import 'package:hukuk_reels/features/shop/gold_pill.dart';
import 'package:hukuk_reels/features/shop/shop_catalog.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';
import 'package:hukuk_reels/features/shop/shop_screen.dart';

void main() {
  test('oyun altın kuralları ve olay başı tavan', () {
    expect(EarnRules.subway(37), 37);
    expect(EarnRules.flappy(4), 20);
    expect(EarnRules.collected(9), 9);
    expect(EarnRules.battle(5, won: true), 35);
    expect(EarnRules.battle(5, won: false), 13);
    expect(EarnRules.clamp(EarnSource.battle, 35), 30);
    expect(EarnRules.clamp(EarnSource.flappy, 999), 200);
    expect(EarnRules.clamp(EarnSource.yumak, -3), 0);
    for (final s in EarnSource.values) {
      expect(kEarnMaxPerEvent[s], isNotNull, reason: s.name);
    }
  });

  test('günlük hediye günü İstanbul saatine göre döner', () {
    expect(GoldRewards.istanbulDay(DateTime.utc(2026, 12, 9, 20, 59)),
        '2026-12-09');
    expect(GoldRewards.istanbulDay(DateTime.utc(2026, 12, 9, 21, 0)),
        '2026-12-10');
    expect(GoldRewards.istanbulDay(DateTime.utc(2026, 1, 1, 0)), '2026-01-01');
  });

  test('altın biçimi binlik noktalı', () {
    expect(formatGold(0), '0');
    expect(formatGold(950), '950');
    expect(formatGold(1250), '1.250');
    expect(formatGold(-12000), '-12.000');
  });

  test('katalog: türler bilinir, fiyatlar pozitif, mevsimlik satış', () {
    expect(kShopItems, isNotEmpty);
    for (final i in kShopItems) {
      expect(i.price, greaterThan(0), reason: i.kind);
      expect(shopName(i), isNotEmpty, reason: i.kind);
    }
    final winterOnly = kShopItems.firstWhere((i) =>
        i.seasons != null && i.seasons!.length == 1 && i.seasons!.first == 3);
    expect(onSale(winterOnly, DateTime(2026, 12, 9)), isTrue);
    expect(onSale(winterOnly, DateTime(2026, 7, 1)), isFalse);
  });

  test('market eşyası taşıması türüyle köye eklenir, bilinmeyen yok sayılır',
      () {
    const base = [GardenItem('lamp-1', 'lamp', 40, 40)];
    final moves = {
      'lamp-1': const GardenMove('lamp-1', 50, 41, 1),
      'shop-7':
          const GardenMove('shop-7', 90, 60, 2, kind: 'gnome', variant: 1),
      'shop-8': const GardenMove('shop-8', 10, 10, 3),
      'shop-9': const GardenMove('shop-9', 10, 10, 3, kind: 'nope'),
    };
    final out = applyMoves(base, moves);
    expect(out.map((i) => i.uid), ['lamp-1', 'shop-7']);
    expect((out[0].x, out[0].y), (50, 41));
    expect((out[1].kind, out[1].variant, out[1].x), ('gnome', 1, 90));

    final j = moves['shop-7']!.toJson();
    final back = GardenMove.fromJson(j)!;
    expect((back.kind, back.variant, back.at), ('gnome', 1, 2));
    expect(GardenMove.fromJson(moves['lamp-1']!.toJson())!.kind, isNull);
  });
}
