import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_progress.dart';
import 'package:hukuk_reels/features/garden/garden_progress_api.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';

InventoryItem _item(int id, int price,
        {int level = 1,
        bool placed = true,
        bool free = false,
        int? upgradeUntil}) =>
    InventoryItem(
      id: id,
      kind: 'bench',
      variant: 0,
      price: price,
      boughtBy: 1,
      at: 0,
      placedUid: placed ? 'shop-$id' : null,
      level: level,
      upgradeUntil: upgradeUntil,
      free: free,
    );

class _FakeTransport implements GardenProgressTransport {
  Map<String, dynamic> getReply = {'charm': 0, 'claimed': []};
  Map<String, dynamic> claimReply = {};
  final claims = <int>[];
  @override
  Future<Map<String, dynamic>> get() async => getReply;
  @override
  Future<Map<String, dynamic>> claim(int level) async {
    claims.add(level);
    return claimReply;
  }
}

void main() {
  test('Sipariş puanı envantere eklenir, sunucu toplamı iki kez sayılmaz',
      () async {
    final farm = FarmStore.instance;
    final before = farm.state.value;
    addTearDown(() => farm.debugSet(before));
    farm.debugSet(const FarmState(xp: 2));
    final store = GardenProgressStore.forTesting(
        transport: _FakeTransport()..getReply = {'charm': 11});
    final inv = ValueNotifier([_item(1, 80)]);
    store.start(inventory: inv);
    await store.refresh();
    expect(store.progress.value.charm, 11);
    farm.debugSet(const FarmState(xp: 26));
    expect(store.progress.value.charm, 35);
    expect(store.progress.value.level, 3);
    inv.value = [];
    expect(store.progress.value.charm, 26);
    store.stop();
    farm.debugSet(const FarmState(xp: 28));
    expect(store.progress.value.charm, 26);
  });

  test(
      'Çiftlik yüklenmeden sunucunun sipariş puanı kullanılır, iki kez sayılmaz',
      () async {
    final farm = FarmStore.instance;
    final before = farm.state.value;
    addTearDown(() => farm.debugSet(before));
    farm.debugSet(const FarmState());
    final transport = _FakeTransport()..getReply = {'charm': 35, 'farm_xp': 26};
    final store = GardenProgressStore.forTesting(transport: transport);
    addTearDown(store.stop);
    final inv = ValueNotifier([_item(1, 80)]);
    store.start(inventory: inv);
    await store.refresh();
    // Envanter 9 + sunucudaki sipariş puanı 26 (sunucu toplamı 35 ile aynı).
    expect(store.progress.value.charm, 35);
    // Çiftlik yüklenince aynı puan yeniden eklenmez.
    farm.debugSet(const FarmState(loaded: true, xp: 26));
    expect(store.progress.value.charm, 35);
    // Sipariş teslim edildi: seviye çipi hemen artar.
    farm.debugSet(const FarmState(loaded: true, xp: 30));
    expect(store.progress.value.charm, 39);
  });

  test('charmOf sample vectors (backend/test/progress.test.js ile aynı)', () {
    expect(charmOf(12, 1), 3);
    expect(charmOf(80, 1), 9);
    expect(charmOf(80, 5), 41);
    expect(charmOf(300, 3), 41);
    expect(charmOf(1200, 1), 35);
    expect(charmOf(0, 1), 1);
    expect(charmOf(80, 1, free: true), 0);
    expect(charmOf(80, 2, free: true), 5);
    expect(charmOf(80, 9), 41);
  });

  test('levels, thresholds, rewards, titles', () {
    expect([0, 9, 10, 29, 30, 2186, 2187, 99999].map(gardenLevelFor),
        [1, 1, 2, 2, 3, 29, 30, 30]);
    expect([1, 2, 10, 30, 31].map(gardenRewardOf), [0, 25, 65, 165, 0]);
    var total = 0;
    for (var l = 2; l <= 30; l++) {
      total += gardenRewardOf(l);
    }
    expect(total, 2755);
    expect(kGardenLevelThresholds.length, kGardenMaxLevel);
    expect(kGardenLevelTitles.length, kGardenMaxLevel);
    for (var i = 1; i < kGardenMaxLevel; i++) {
      expect(kGardenLevelThresholds[i],
          greaterThan(kGardenLevelThresholds[i - 1]));
    }
    expect(gardenTitleOf(2), 'Filiz');
    expect(charmToNextLevel(20), 10);
    expect(gardenLevelProgress(20), closeTo(0.5, 1e-9));
    expect(gardenLevelProgress(5000), 1);
    expect(charmToNextLevel(5000), 0);
  });

  test('charmOfInventory: only placed, finished level, free bonus', () {
    const now = 1000;
    final items = [
      _item(1, 80),
      _item(2, 80, placed: false),
      _item(3, 80, free: true),
      _item(4, 80, free: true, level: 2),
      _item(5, 80, level: 3, upgradeUntil: now + 1),
      _item(6, 144, level: 2, upgradeUntil: now - 1),
    ];
    expect(charmOfInventory(items, now), 9 + 5 + 14 + 19);
  });

  test('GardenProgress claimable and store claim flow', () async {
    final t = _FakeTransport()
      ..getReply = {
        'charm': 35,
        'claimed': [2]
      };
    final gains = <int>[];
    final store = GardenProgressStore.forTesting(
        transport: t, now: () => 0, onGold: (r, g) async => gains.add(g));
    final inv = ValueNotifier<List<InventoryItem>>([_item(1, 1200)]);
    store.start(inventory: inv);
    await store.refresh();
    expect(store.progress.value.charm, 35);
    expect(store.progress.value.level, 3);
    expect(store.progress.value.claimable, [3]);

    // Yeni eşya konunca puan anında yerelde artar.
    inv.value = [...inv.value, _item(2, 80)];
    expect(store.progress.value.charm, 44);

    t.claimReply = {
      'granted': 30,
      'gold': 55,
      'charm': 44,
      'claimed': [2, 3]
    };
    final r = await store.claim(3);
    expect(r.granted, 30);
    expect(r.error, isNull);
    expect(gains, [30]);
    expect(store.progress.value.claimable, isEmpty);
    expect(store.claiming.value, isNull);
    await store.refresh(); // Eski GET yanıtında yalnız 2 var.
    expect(store.progress.value.claimable, isEmpty);

    t.claimReply = {'error': 'Bu ödül zaten alındı.', 'status': 409};
    final again = await store.claim(3);
    expect(again.granted, 0);
    expect(again.error, 'Bu ödül zaten alındı.');

    t.claimReply = {'connected': false};
    expect((await store.claim(4)).error, contains('Bağlantı yok'));
    store.stop();
  });

  test('store never throws when transport fails', () async {
    final store =
        GardenProgressStore.forTesting(transport: _ThrowingTransport());
    await store.refresh();
    expect(store.progress.value.level, 1);
    final r = await store.claim(2);
    expect(r.granted, 0);
    expect(r.error, isNotNull);
  });
}

class _ThrowingTransport implements GardenProgressTransport {
  @override
  Future<Map<String, dynamic>> get() async => throw Exception('x');
  @override
  Future<Map<String, dynamic>> claim(int level) async => throw Exception('x');
}
