import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_wood.dart';
import 'package:hukuk_reels/features/shop/shop_catalog.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';

void main() {
  test('Kesme, temizlik ve marangoz kuralları Worker ile aynı', () async {
    final r = await Process.run('node', [
      '--input-type=module',
      '-e',
      '''
import * as w from './backend/src/wood.js';
console.log(JSON.stringify({trees: [...w.CUT_TREES], cut: w.CUT_SPECS,
  noRoom: [...w.NO_ROOM], builds: w.WOOD_BUILDS, prices: w.WOOD_BUILDS.map(w.woodPrice),
  woodParts: [...w.WOOD_BUILDS.map(b => b[0]), 'oak'].map(w.woodPart)}));
'''
    ]);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    expect(jsonDecode(r.stdout as String), {
      'trees': kCutTrees.toList(),
      'cut': {
        for (final e in kCutSpecs.entries)
          e.key: [e.value.cost, e.value.xp, e.value.wood]
      },
      'noRoom': kNoRoom.toList(),
      'builds': [
        for (final b in kWoodBuilds) [b.kind, b.wood, b.gold, b.unlock, b.limit]
      ],
      'prices': [for (final b in kWoodBuilds) b.price],
      'woodParts': [for (final b in kWoodBuilds) b.wood * kWoodWorth, 0],
    });
  });

  test('Marangoz işi geri satılınca kâr bırakmaz', () {
    for (final b in kWoodBuilds) {
      final item = InventoryItem(
          id: 1, kind: b.kind, variant: 0, price: b.price, boughtBy: 1, at: 0);
      expect(item.sellBack, (b.gold * kSellBack).round(), reason: b.kind);
    }
  });

  test('Kurallar bahçeyle tutarlı', () {
    for (final kind in kCutSpecs.keys) {
      expect(gardenKind(kind), isNotNull, reason: kind);
    }
    for (final t in kCutTrees) {
      expect(kCutSpecs[t]!.wood, greaterThan(0), reason: t);
    }
    expect(kFarmGoodById, contains(kWood));
    // Marangoz yapıları pazarda satılmaz.
    final sold = {for (final i in kShopItems) i.kind};
    for (final b in kWoodBuilds) {
      expect(kWoodKinds, contains(b.kind));
      expect(gardenKind(b.kind), isNotNull, reason: b.kind);
      expect(sold, isNot(contains(b.kind)), reason: b.kind);
    }
    expect(kWoodKinds, hasLength(kWoodBuilds.length));
  });
}
