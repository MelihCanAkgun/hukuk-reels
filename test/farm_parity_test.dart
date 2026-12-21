import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';
import 'package:hukuk_reels/features/shop/upgrades.dart';

void main() {
  test('Çiftlik ve korkuluk hesapları Worker ile aynı', () async {
    final result = await Process.run('node', [
      '--input-type=module',
      '-e',
      r'''
import * as f from './backend/src/farm_rules.js';
import * as w from './backend/src/wallet.js';
const rows = [[f.FARM_GOLD_DAILY_CAP,w.EARN_DAILY_CAP,f.ORDER_PUSH_CHANCE]];
for (let l=1;l<=5;l++) {
  rows.push([f.scarecrowBonus(l), ...Object.keys(f.FARM_AURAS).map(k=>f.auraRadius(k,l))]);
  if (l>1) rows.push([w.upgradeCost(100,l), w.upgradeMs('scarecrow',100,l)]);
}
for (let l=1;l<=30;l++) {
  const d=f.orderDifficulty(l,l%17,l%9);
  rows.push([d,f.orderKinds(d),f.orderQty(d),f.processedChance(d),f.orderGold(l*17),f.orderCharm(l*17)]);
  for (const push of [false,true]) {
    rows.push([f.orderVolume(40,push), ...f.FARM_RECIPES.map(r=>f.orderBatch(d,r,push,0.87))]);
  }
}
console.log(JSON.stringify(rows));
'''
    ]);
    expect(result.exitCode, 0, reason: result.stderr.toString());
    final rows = <List<num>>[
      [kFarmGoldDailyCap, kEarnDailyCap, kOrderPushChance]
    ];
    for (var l = 1; l <= 5; l++) {
      rows.add([
        scarecrowBonus(l),
        for (final k in kFarmAuras.keys) auraRadius(k, l)
      ]);
      if (l > 1) {
        rows.add([
          upgradeCost(100, l),
          upgradeDuration('scarecrow', 100, l).inMilliseconds
        ]);
      }
    }
    for (var l = 1; l <= 30; l++) {
      final d = orderDifficulty(l, l % 17, l % 9);
      rows.add([
        d,
        orderKinds(d),
        orderQty(d),
        processedChance(d),
        orderGold(l * 17),
        orderCharm(l * 17)
      ]);
      for (final push in [false, true]) {
        rows.add([
          orderVolume(40, push),
          for (final r in kFarmRecipes) orderBatch(d, r, push, 0.87)
        ]);
      }
    }
    expect(jsonDecode(result.stdout as String), rows);
  });
}
