import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/garden/garden_land_store.dart';
import 'package:hukuk_reels/features/garden/garden_lands.dart';
import 'package:hukuk_reels/features/shop/collectors.dart';

void main() {
  test('Sınırlar, komşuluk ve kalıcı sahiplik', () async {
    final store = LandStore.instance;
    store.debugSet({});
    addTearDown(() => store.debugSet({}));
    expect(landAt(463, 0), isNull);
    expect(landAt(784, 500), isNull);
    expect(landAt(624, -1), isNull);
    for (final land in kGardenLands) {
      final rect = land.rect(630);
      expect(landAt(rect.left, rect.top), land);
      expect(landAt(rect.right - 1, rect.bottom - 1), land);
      expect(store.perkAt(rect.left, rect.top), isNull);
      expect(
          landBuyBlocker(land,
                  owned: {}, gardenLevel: land.minLevel, gold: land.price) ==
              null,
          land.col == 0);
      final owned = {if (land.needs != null) land.needs!};
      expect(
          landBuyBlocker(land,
              owned: owned, gardenLevel: land.minLevel, gold: land.price),
          isNull);
      store.merge([land.id]);
      store.merge([]);
      expect(store.perkAt(rect.left, rect.top), land.perk);
      expect(await store.buy(land.id), 'Bu arazi zaten sizin.');
    }
    expect(store.owned.value, kGardenLandById.keys.toSet());
  });

  test('Kiraz ağacı tam üretim eşiğinde bir altın kaybetmez', () {
    for (final start in [0, 1]) {
      int amount(int elapsed) =>
          storedAmount('cherry', 2, start, start + elapsed,
              perk: LandPerk.orchard);
      expect(amount(8319999), 12);
      expect(amount(8320000), 13);
    }
  });

  test('Tüm tarif ve toplayıcılar her arazide Worker ile aynı', () async {
    final result = await Process.run('node', [
      '--input-type=module',
      '-e',
      r'''
import * as f from './backend/src/farm_rules.js';
import * as w from './backend/src/wallet.js';
import {LANDS} from './backend/src/lands.js';
const rows = [];
for (const perk of [null,...LANDS.map(l=>l.perk)]) {
  for (const r of f.FARM_RECIPES) {
    const opts={buildingLevel:3, gardenLevel:9, shedLevel:2, nearApiary:true, nearScarecrow:true, perk};
    rows.push([f.jobMs(r,opts),f.jobMs(r,{...opts,watered:true}),f.jobYield(r,opts)]);
  }
  for(const kind of Object.keys(w.PRODUCERS).sort()) {
    rows.push([w.produceRate(kind,2,perk),w.storeCap(kind,2,perk),w.storedAmount(kind,2,1,8000000,perk),w.storedAmount(kind,2,0,8320000,perk)]);
  }
}
console.log(JSON.stringify(rows));
'''
    ]);
    expect(result.exitCode, 0, reason: result.stderr.toString());
    final rows = <List<num>>[];
    for (final perk in [null, ...kGardenLands.map((l) => l.perk)]) {
      for (final r in kFarmRecipes) {
        int ms(bool watered) => jobMs(r,
            buildingLevel: 3,
            gardenLevel: 9,
            shedLevel: 2,
            watered: watered,
            perk: perk);
        rows.add([
          ms(false),
          ms(true),
          jobYield(r,
              buildingLevel: 3,
              nearApiary: true,
              nearScarecrow: true,
              perk: perk)
        ]);
      }
      for (final kind in kProducers.keys.toList()..sort()) {
        rows.add([
          produceRate(kind, 2, perk: perk),
          storeCap(kind, 2, perk: perk),
          storedAmount(kind, 2, 1, 8000000, perk: perk),
          storedAmount(kind, 2, 0, 8320000, perk: perk)
        ]);
      }
    }
    expect(jsonDecode(result.stdout as String), rows);
  });
}
