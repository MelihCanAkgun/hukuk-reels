import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/farm/farm_settings.dart';
import 'package:hukuk_reels/features/garden/garden_lands.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';
import 'package:hukuk_reels/features/shop/upgrades.dart';

/// Worker kurallarını [script] ile çalıştırır; `out(ad, değer)` çıktısı.
Future<Map<String, dynamic>> _worker(String script) async {
  final result = await Process.run('node', [
    '--input-type=module',
    '-e',
    '''
import * as f from './backend/src/farm_rules.js';
import * as w from './backend/src/wallet.js';
import * as l from './backend/src/lands.js';
const all = {};
const out = (k, v) => { all[k] = v; };
const range = (a, b) => Array.from({length: b - a + 1}, (_, i) => a + i);
$script
console.log(JSON.stringify(all));
'''
  ]);
  expect(result.exitCode, 0, reason: result.stderr.toString());
  return jsonDecode(result.stdout as String) as Map<String, dynamic>;
}

List<int> _range(int a, int b) => [for (var i = a; i <= b; i++) i];

void _same(Map<String, dynamic> worker, Map<String, Object?> dart) {
  expect(worker.keys.toSet(), dart.keys.toSet());
  for (final e in dart.entries) {
    expect(worker[e.key], e.value, reason: e.key);
  }
}

void main() {
  test('Çiftlik ve korkuluk hesapları Worker ile aynı', () async {
    final worker = await _worker(r'''
out('caps', [f.FARM_GOLD_DAILY_CAP, w.EARN_DAILY_CAP, f.ORDER_PUSH_CHANCE]);
out('auras', range(1,5).map(l=>[f.scarecrowBonus(l), ...Object.keys(f.FARM_AURAS).map(k=>f.auraRadius(k,l))]));
out('upgrades', range(2,5).map(l=>[w.upgradeCost(100,l), w.upgradeMs('scarecrow',100,l)]));
out('orders', range(1,30).map(l=>{
  const d=f.orderDifficulty(l,l%17,l%9);
  return [d,f.orderKinds(d),f.orderQty(d),f.processedChance(d),f.orderGold(l*17),f.orderCharm(l*17),f.orderSlots(l),
    ...[false,true].flatMap(p=>[f.orderVolume(40,p), ...f.FARM_RECIPES.map(r=>f.orderBatch(d,r,p,0.87))])];
}));
''');
    _same(worker, {
      'caps': [kFarmGoldDailyCap, kEarnDailyCap, kOrderPushChance],
      'auras': [
        for (final l in _range(1, 5))
          [scarecrowBonus(l), for (final k in kFarmAuras.keys) auraRadius(k, l)]
      ],
      'upgrades': [
        for (final l in _range(2, 5))
          [
            upgradeCost(100, l),
            upgradeDuration('scarecrow', 100, l).inMilliseconds
          ]
      ],
      'orders': [
        for (final l in _range(1, 30))
          () {
            final d = orderDifficulty(l, l % 17, l % 9);
            return [
              d,
              orderKinds(d),
              orderQty(d),
              processedChance(d),
              orderGold(l * 17),
              orderCharm(l * 17),
              orderSlots(l),
              for (final p in [false, true]) ...[
                orderVolume(40, p),
                for (final r in kFarmRecipes) orderBatch(d, r, p, 0.87)
              ],
            ];
          }()
      ],
    });
  });

  test('Ürünler, yapılar, sınırlar ve sabitler Worker ile aynı', () async {
    final worker = await _worker(r'''
out('goods', f.FARM_GOODS);
out('recipes', f.FARM_RECIPES.map(r=>[r.building,r.id,r.out,r.minutes,r.unlock,r.inputs,r.seedGold,r.flowering,r.isCrop,r.isMachine]));
out('sets', [f.FARM_BUILDINGS,f.MACHINES,f.ANIMAL_BUILDINGS,f.FRUIT_BUILDINGS,l.SUNNY_KINDS].map(s=>[...s].sort()));
out('unlock', f.FARM_KIND_UNLOCK);
out('limits', range(1,30).map(n=>[...f.FARM_BUILDINGS,'barn','bench'].sort().map(k=>f.farmKindLimit(k,n))));
out('store', range(0,6).map(f.storeCapacity));
out('slots', range(0,6).map(f.queueSlots));
out('sell', f.FARM_GOODS.map(([id])=>f.sellPrice(id)));
out('numbers', [f.WATER_MUL,f.SHED_PER_LEVEL,f.BLESS_PER_LEVEL,f.BUILDING_PER_LEVEL,f.MIN_JOB_MS,f.ORDER_NEXT_MS,
  f.ORDER_SKIP_MS,f.ORDER_MAX_KINDS,f.ORDER_MAX_QTY,f.ORDER_STAR_GOLD,f.ORDER_PUSH_MIN]);
''');
    List<String> sorted(Iterable<String> s) => s.toList()..sort();
    final kinds = sorted([...kFarmBuildings, 'barn', 'bench']);
    _same(worker, {
      'goods': [
        for (final g in kFarmGoods) [g.id, g.label, g.value]
      ],
      'recipes': [
        for (final r in kFarmRecipes)
          [
            r.building,
            r.id,
            r.out,
            r.minutes,
            r.unlockLevel,
            r.inputs,
            r.seedGold,
            r.flowering,
            r.isCrop,
            r.isMachine
          ]
      ],
      'sets': [
        for (final s in [
          kFarmBuildings,
          kMachines,
          kAnimalBuildings,
          kFruitBuildings,
          kLandSunnyKinds
        ])
          sorted(s)
      ],
      'unlock': kFarmKindUnlock,
      'limits': [
        for (final n in _range(1, 30))
          [for (final k in kinds) farmKindLimit(k, n)]
      ],
      'store': [for (final n in _range(0, 6)) storeCapacity(n)],
      'slots': [for (final n in _range(0, 6)) queueSlots(n)],
      'sell': [for (final g in kFarmGoods) sellPrice(g.id)],
      'numbers': [
        kWaterMul,
        kShedPerLevel,
        kBlessPerLevel,
        kBuildingPerLevel,
        kMinJobMs,
        kOrderNextMs,
        kOrderSkipMs,
        kOrderMaxKinds,
        kOrderMaxQty,
        kOrderStarGold,
        kOrderPushMin
      ],
    });
  });

  test('Süre, hasat, aşk puanı ve hızlandırma Worker ile aynı', () async {
    final worker = await _worker(r'''
const perks = [undefined,'meadow','fertile','creek','sunny','orchard','blossom'];
out('jobs', f.FARM_RECIPES.map(r=>[f.jobXp(r), ...perks.flatMap(perk=>range(1,5).flatMap(n=>[false,true].flatMap(on=>[
  f.jobMs(r,{buildingLevel:n,gardenLevel:n*7,shedLevel:n,watered:on,perk}),
  f.jobYield(r,{buildingLevel:n,nearScarecrow:on,scarecrowLevel:n,nearApiary:on,perk})])))]));
const lefts = [0,1,600000,600001,3600000,86399999];
out('rush', lefts.map(f.farmRushCost));
out('water', lefts.map(n=>f.wateredReadyAt(1000+n,1000)));
''');
    const perks = [null, ...LandPerk.values];
    const lefts = [0, 1, 600000, 600001, 3600000, 86399999];
    _same(worker, {
      'jobs': [
        for (final r in kFarmRecipes)
          [
            jobXp(r),
            for (final perk in perks)
              for (final n in _range(1, 5))
                for (final on in [false, true]) ...[
                  jobMs(r,
                      buildingLevel: n,
                      gardenLevel: n * 7,
                      shedLevel: n,
                      watered: on,
                      perk: perk),
                  jobYield(r,
                      buildingLevel: n,
                      nearScarecrow: on,
                      scarecrowLevel: n,
                      nearApiary: on,
                      perk: perk),
                ],
          ]
      ],
      'rush': [for (final n in lefts) farmRushCost(n)],
      'water': [for (final n in lefts) wateredReadyAt(1000 + n, 1000)],
    });
  });

  test('Ziyaretçi, balon ve görev defteri Worker ile aynı', () async {
    final worker = await _worker(r'''
out('visitors', f.VISITORS);
out('visitorPay', f.FARM_GOODS.map(([id])=>[f.visitorMaxQty(id), ...range(1,6).map(n=>f.visitorGold(id,n))]));
out('times', [f.VISITOR_NEXT_MS,f.VISITOR_SKIP_MS,f.VISITOR_STAY_MS,f.BALLOON_LEVEL,f.BALLOON_CRATES,f.BALLOON_STAY_MS,f.BALLOON_AWAY_MS,f.DAILY_COUNT]);
out('levels', range(1,30).map(n=>[f.visitorSlots(n),f.balloonBonusGold(n),f.balloonBonusCharm(n),f.dailyChestGold(n),
  ...f.DAILY_POOL.map(q=>f.dailyTarget(q,n))]));
out('crates', range(0,300).map(n=>[f.crateGold(n),f.crateCharm(n)]));
out('story', f.STORY_STEPS.map(s=>[s.text,s.gold,s.stat??null,s.target??1,s.own??null]));
out('daily', f.DAILY_POOL.map(q=>[q.stat,q.text,q.gold,q.minLevel]));
out('badges', f.BADGES.map(b=>[b.id,b.stat,b.label,b.tiers]));
out('badgeGold', f.BADGE_GOLD);
const modes = ['easy','balanced','master'];
out('themes', f.ORDER_THEMES);
out('orderModes', modes.map(m=>[...range(0,40).map(d=>f.processedChance(d,m)), ...range(0,4).map(n=>f.orderDepthWeight(n,m))]));
out('depths', f.FARM_GOODS.map(([id])=>f.goodDepth(id)));
out('merchant', [f.MERCHANT_LEVEL,f.MERCHANT_OFFERS,f.MERCHANT_STAY_MS,f.MERCHANT_AWAY_MIN_MS,f.MERCHANT_AWAY_MAX_MS,
  f.MERCHANT_MAX_DEPTH,f.ORDER_THEME_CHANCE,f.ORDER_THEME_MUL]);
out('merchantPay', f.FARM_GOODS.map(([id])=>[f.merchantMaxQty(id), ...range(1,10).flatMap(n=>[f.merchantPrice(id,n),f.merchantPrice(id,n,true)])]));
out('settings', Object.fromEntries(Object.entries(f.FARM_SETTINGS).map(([k,v])=>[k,[v[0],[...v].sort()]])));
out('fruitSeasons', Object.fromEntries(Object.entries(f.FRUIT_SEASONS).map(([k,v])=>[k,[...v].sort()])));
out('months', range(1,12).map(f.calendarSeason));
''');
    List<Object> choice(List<Enum> values, Enum first, [String? extra]) => [
          extra ?? first.name,
          [if (extra != null) extra, for (final v in values) v.name]..sort()
        ];
    const basic = FarmSettings();
    _same(worker, {
      'themes': [
        for (final t in kOrderThemes) [t.id, t.label, t.goods]
      ],
      'orderModes': [
        for (final m in FarmOrderMode.values)
          [
            for (final d in _range(0, 40)) processedChance(d, m),
            for (final n in _range(0, 4)) orderDepthWeight(n, m)
          ]
      ],
      'depths': [for (final g in kFarmGoods) goodDepth(g.id)],
      'merchant': [
        kMerchantLevel,
        kMerchantOffers,
        kMerchantStayMs,
        kMerchantAwayMinMs,
        kMerchantAwayMaxMs,
        kMerchantMaxDepth,
        kOrderThemeChance,
        kOrderThemeMul
      ],
      'merchantPay': [
        for (final g in kFarmGoods)
          [
            merchantMaxQty(g.id),
            for (final n in _range(1, 10)) ...[
              merchantPrice(g.id, n),
              merchantPrice(g.id, n, deal: true)
            ]
          ]
      ],
      'settings': {
        'season': choice(GardenSeason.values, GardenSeason.winter, 'auto'),
        'weather': choice(FarmWeather.values, basic.weather),
        'fruit': choice(FarmFruitRule.values, basic.fruit),
        'orders': choice(FarmOrderMode.values, basic.orders),
      },
      'fruitSeasons': {
        for (final e in kFruitSeasons.entries)
          e.key: [for (final s in e.value) s.name]..sort()
      },
      'months': [for (final m in _range(1, 12)) calendarSeason(m).name],
      'visitors': [
        for (final v in kVisitors) [v.id, v.name, v.hello]
      ],
      'visitorPay': [
        for (final g in kFarmGoods)
          [
            visitorMaxQty(g.id),
            for (final n in _range(1, 6)) visitorGold(g.id, n)
          ]
      ],
      'times': [
        kVisitorNextMs,
        kVisitorSkipMs,
        kVisitorStayMs,
        kBalloonLevel,
        kBalloonCrates,
        kBalloonStayMs,
        kBalloonAwayMs,
        kDailyCount
      ],
      'levels': [
        for (final n in _range(1, 30))
          [
            visitorSlots(n),
            balloonBonusGold(n),
            balloonBonusCharm(n),
            dailyChestGold(n),
            for (final q in kDailyPool) q.targetAt(n)
          ]
      ],
      'crates': [
        for (final n in _range(0, 300)) [crateGold(n), crateCharm(n)]
      ],
      'story': [
        for (final s in kStorySteps) [s.text, s.gold, s.stat, s.target, s.own]
      ],
      'daily': [
        for (final q in kDailyPool) [q.stat, q.text, q.gold, q.minLevel]
      ],
      'badges': [
        for (final b in kBadges) [b.id, b.stat, b.label, b.tiers]
      ],
      'badgeGold': kBadgeGold,
    });
  });
}
