import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/garden/garden_lands.dart';

void main() {
  test('Korkuluk hasadı ve etki alanları', () {
    for (var i = 1; i <= 5; i++) {
      expect(auraRadius('scarecrow', i), 40 + 16 * (i - 1));
      expect(auraRadius('well', i), 48 + 12 * (i - 1));
      expect(auraRadius('apiary', i), 40 + 10 * (i - 1));
      final n = jobYield(kFarmRecipeById['wheat']!,
          buildingLevel: 1, nearScarecrow: true, scarecrowLevel: i);
      expect(n, [4, 4, 5, 5, 6][i - 1]);
    }
  });

  test('Çiftlik büyüdükçe çeşit, adet ve prim artar', () {
    final d = orderDifficulty(8, 6, 5);
    expect(d, 16);
    expect(orderKinds(1), 1);
    expect(orderKinds(d), 4);
    expect(orderQty(d), 7);
    expect(orderVolume(40, true), 36);
    expect(orderBatch(d, kFarmRecipeById['bread']!, true, 0), 5);
    expect(orderBatch(d, kFarmRecipeById['wheat']!, false, 0.9), 5);
    expect(orderGold(100), 162);
    expect(orderCharm(100), 5);
  });

  test('Kuyruk boyu, hayvan ve atölye verimi', () {
    expect([for (var l = 1; l <= 5; l++) queueSlots(l)], [2, 3, 4, 5, 6]);
    final egg = kFarmRecipeById['egg']!, bread = kFarmRecipeById['bread']!;
    expect([for (var l = 1; l <= 5; l++) jobYield(egg, buildingLevel: l)],
        [2, 3, 3, 4, 4]);
    expect(jobYield(egg, buildingLevel: 1, perk: LandPerk.meadow), 3);
    expect(jobYield(bread, buildingLevel: 5, perk: LandPerk.meadow), 1);
    expect(farmRushCost(1), 1);
    expect(farmRushCost(600001), 2);
  });

  test('Her tarifin girdisi tarifle aynı ya da önceki seviyede açılır', () {
    for (final r in kFarmRecipes) {
      for (final id in r.inputs.keys) {
        expect(
            kFarmRecipeById[id]!.unlockLevel, lessThanOrEqualTo(r.unlockLevel),
            reason: '${r.id} <- $id');
      }
    }
  });
}
