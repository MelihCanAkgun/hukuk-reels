import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/shop/shop_catalog.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';
import 'package:hukuk_reels/features/shop/collectors.dart';
import 'package:hukuk_reels/features/shop/upgrades.dart';
import 'package:hukuk_reels/features/shop/wallet_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sunucuyu taklit eden sahte taşıyıcı: ortak bakiye, idempotent kazanç.
class _FakeWallet implements WalletTransport {
  int gold = 0, today = 0, nextId = 1;
  bool online = true;
  int? errorStatus;
  final seen = <String, int>{};
  final inv = <Map<String, Object?>>[];
  final earnCalls = <String>[];

  Map<String, dynamic> get _down => const {'error': 'Bağlantı kurulamadı.'};

  @override
  Future<Map<String, dynamic>> get() async => !online
      ? _down
      : {'gold': gold, 'earned_today': today, 'inventory': inv, 'history': []};

  @override
  Future<Map<String, dynamic>> earn(
      String source, int amount, String id) async {
    earnCalls.add(id);
    if (!online) return _down;
    if (errorStatus != null) return {'error': 'x', 'status': errorStatus};
    var got = seen[id];
    if (got == null) {
      final cap = source == 'daily' ? 15 : 2000 - today;
      final max = kEarnMaxPerEvent.entries
          .firstWhere((e) => e.key.name == source)
          .value;
      got = amount.clamp(0, cap.clamp(0, max));
      seen[id] = got;
      gold += got;
      if (source != 'daily') today += got;
    }
    return {'granted': got, 'gold': gold, 'earned_today': today};
  }

  @override
  Future<Map<String, dynamic>> buy(String kind, int variant,
      {int count = 1}) async {
    if (!online) return _down;
    final price = kShopItems.firstWhere((i) => i.kind == kind).price;
    if (gold < price * count) {
      return {'error': 'Yeterli altın yok.', 'status': 409};
    }
    gold -= price * count;
    final items = [
      for (var k = 0; k < count; k++)
        {
          'id': nextId++,
          'kind': kind,
          'variant': variant,
          'price': price,
          'bought_by': 1,
          'at': 5,
          'placed_uid': null,
        }
    ];
    inv.addAll(items);
    await beforeReply?.call();
    return {'gold': gold, 'item': items.first, 'items': items};
  }

  /// Sunucu yazdıktan sonra, yanıt istemciye varmadan önce çalışır.
  Future<void> Function()? beforeReply;
  bool loseReply = false;

  @override
  Future<Map<String, dynamic>> craft(String kind) async {
    if (!online) return _down;
    gold -= 10;
    final row = {'id': nextId++, 'kind': kind, 'variant': 0, 'price': 90};
    inv.add(row);
    await beforeReply?.call();
    if (loseReply) return _down;
    return {'gold': gold, 'item': row, 'spent': 10, 'wood': 8};
  }

  @override
  Future<Map<String, dynamic>> sell(int id) async {
    if (!online) return _down;
    final it = inv.firstWhere((i) => i['id'] == id);
    inv.remove(it);
    final back = ((it['price'] as int) * .5).round();
    gold += back;
    return {'gold': gold, 'refund': back};
  }

  @override
  Future<Map<String, dynamic>> place(int id, int x, int y,
      {int dir = 0}) async {
    if (!online) return _down;
    inv.firstWhere((i) => i['id'] == id)['placed_uid'] = 'shop-$id';
    return {'uid': 'shop-$id'};
  }

  @override
  Future<Map<String, dynamic>> stash(String uid) async {
    if (!online) return _down;
    inv.firstWhere((i) => i['placed_uid'] == uid)['placed_uid'] = null;
    return {'ok': true, 'stash_dir': 3};
  }

  @override
  Future<Map<String, dynamic>> adopt(
      String uid, String kind, int variant, int x, int y,
      {int dir = 0}) async {
    if (!online) return _down;
    final id = inv.length + 1;
    final row = {
      'id': id,
      'kind': kind,
      'variant': variant,
      'price': 90,
      'bought_by': 1,
      'at': now,
      'placed_uid': 'shop-$id',
      'level': 1,
    };
    inv.add(row);
    return {'item': row, 'uid': 'shop-$id', 'gold': gold};
  }

  int now = 0;

  @override
  Future<Map<String, dynamic>> upgrade(int id, InventoryItem expected) async {
    if (!online) return _down;
    final it = inv.firstWhere((i) => i['id'] == id);
    final to = ((it['level'] as int?) ?? 1) + 1;
    final cost = upgradeCost(it['price'] as int, to);
    if (gold < cost) return {'error': 'Yeterli altın yok.'};
    gold -= cost;
    it['level'] = to;
    it['upgrade_until'] = now + 60000;
    return {'gold': gold, 'item': Map.of(it), 'cost': cost};
  }

  @override
  Future<Map<String, dynamic>> rush(int id, InventoryItem expected) async {
    if (!online) return _down;
    final it = inv.firstWhere((i) => i['id'] == id);
    it['upgrade_until'] = null;
    gold -= 1;
    return {'gold': gold, 'item': Map.of(it), 'cost': 1};
  }

  @override
  Future<Map<String, dynamic>> collect(int id) async {
    if (!online) return _down;
    final it = inv.firstWhere((i) => i['id'] == id);
    if (it['placed_uid'] == null) return {'error': 'Önce bahçeye koy.'};
    gold += 6;
    it['collected_at'] = now;
    return {'gold': gold, 'item': Map.of(it), 'amount': 6};
  }
}

Future<(WalletStore, _FakeWallet, SharedPreferences)> _make(
    {Map<String, Object>? initial, int now = 1000}) async {
  SharedPreferences.setMockInitialValues(initial ?? {});
  final prefs = await SharedPreferences.getInstance();
  final t = _FakeWallet();
  var n = 0;
  final s = WalletStore.forTesting(
      transport: t,
      prefs: prefs,
      now: () => now,
      newId: () => 'id-${++n}-xxxxxx');
  addTearDown(s.dispose);
  return (s, t, prefs);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final gnome = kShopItems.firstWhere((i) => i.kind == 'gnome');
  final rock = kShopItems.firstWhere((i) => i.kind == 'rock');

  test('WalletApi sözleşmesini sağlar', () {
    expect(WalletStore.instance, isA<WalletApi>());
  });

  test('earn iyimser ekler, kuyruğu gönderir ve sunucu bakiyesine oturur',
      () async {
    final (s, t, _) = await _make();
    expect(await s.earn(EarnSource.flappy, 40), 40);
    expect(s.gold.value, 40); // anında
    await s.refresh();
    expect(t.gold, 40);
    expect(s.gold.value, 40);
    expect(s.earnedToday.value, 40);
    expect(s.queuedCount, 0);
    // Öteki oyuncu da kazandı: yenilemede ortak bakiye görünür.
    t.gold += 60;
    await s.refresh();
    expect(s.gold.value, 100);
  });

  test('günlük sınır ve olay sınırı istemcide de uygulanır', () async {
    final (s, _, _) = await _make();
    expect(await s.earn(EarnSource.block, 9999), 150);
    for (var i = 0; i < 4; i++) {
      expect(await s.earn(EarnSource.subway, 9999), 400);
    }
    expect(await s.earn(EarnSource.subway, 9999), 250); // günlükten kalan
    expect(await s.earn(EarnSource.subway, 5), 0);
    expect(s.earnedToday.value, 2000);
    expect(await s.earn(EarnSource.daily, 15), 15); // sınır dışı
    expect(await s.earn(EarnSource.daily, 15), 0); // günde bir
    expect(await s.earn(EarnSource.flappy, 0), 0);
    expect(s.gold.value, 2015);
  });

  test('çevrimdışı kazanç kalıcı kuyruğa girer, aynı kimlikle bir kez işlenir',
      () async {
    final (s, t, prefs) = await _make();
    t.online = false;
    await s.earn(EarnSource.tower, 70);
    await s.earn(EarnSource.yumak, 30);
    expect(s.gold.value, 100);
    expect(s.queuedCount, 2);
    await s.refresh(); // hâlâ çevrimdışı: kuyruk korunur
    expect(s.queuedCount, 2);
    // Uygulama yeniden açıldı: kuyruk ve bakiye önbellekten gelir.
    final reopened = WalletStore.forTesting(transport: t, prefs: prefs);
    addTearDown(reopened.dispose);
    expect(reopened.gold.value, 100);
    expect(reopened.queuedCount, 2);
    t.online = true;
    await reopened.refresh();
    expect(t.gold, 100);
    expect(reopened.queuedCount, 0);
    expect(reopened.gold.value, 100);
    // Aynı kimlikler tekrar gönderilse bakiye artmaz (sunucu idempotent).
    await t.earn('tower', 70, t.earnCalls.first);
    expect(t.gold, 100);
  });

  test('kalıcı hata (400) kuyruğu tıkamaz', () async {
    final (s, t, _) = await _make();
    t.errorStatus = 400;
    await s.earn(EarnSource.flappy, 10);
    await s.refresh();
    expect(s.queuedCount, 0);
    expect(s.gold.value, 0);
  });

  test('buy: yetersiz altın ve çevrimdışıyken false; başarıda çanta ve bakiye',
      () async {
    final (s, t, _) = await _make();
    expect(await s.buy(gnome, variant: 1), isFalse);
    await s.earn(EarnSource.tower, 100);
    t.online = false;
    expect(await s.buy(gnome, variant: 1), isFalse); // çevrimdışı
    t.online = true;
    expect(await s.buy(gnome, variant: 1), isTrue); // önce kuyruk gönderilir
    expect(s.gold.value, 100 - gnome.price);
    expect(s.inventory.value.single.kind, 'gnome');
    expect(s.inventory.value.single.variant, 1);
    expect(s.history.value.first.reason, 'buy:gnome');
  });

  test('adetli alış: hepsi çantaya, tek tek satılır', () async {
    final (s, t, _) = await _make();
    t.gold = 100;
    await s.refresh();
    expect(await s.buy(rock, count: 11), isFalse); // 110 > 100
    expect(s.inventory.value, isEmpty);
    expect(await s.buy(rock, count: 4), isTrue);
    expect(s.gold.value, 100 - rock.price * 4);
    expect(s.inventory.value.length, 4);
    expect(s.inventory.value.map((i) => i.id).toSet().length, 4);
    expect(s.history.value.first.delta, -rock.price * 4);
    expect(await s.buy(rock, count: 0), isFalse);
  });

  test('yükseltme formülleri sunucuyla aynı örnek sonuçları verir', () {
    expect([
      upgradeCost(12, 2),
      upgradeCost(300, 3),
      upgradeCost(3, 2),
      upgradeCost(80, 4),
      upgradeCost(80, 5),
    ], [
      12,
      600,
      5,
      320,
      560
    ]);
    expect([
      upgradeDuration('well', 300, 2).inMinutes,
      upgradeDuration('gazebo', 750, 3).inMinutes,
      upgradeDuration('hedge', 18, 3).inMinutes,
      upgradeDuration('bench', 80, 4).inMinutes,
      upgradeDuration('bench', 80, 5).inMinutes,
      upgradeDuration('gazebo', 750, 5).inMinutes,
    ], [
      300,
      720,
      0,
      240,
      320,
      1440
    ]);
    expect(rushCost(61 * 60000), 11);
    expect(investedIn(300, 3), 1200);
  });

  test('yükseltme: düzey, inşaat süresi, hızlandırma ve hata nedeni', () async {
    final (s, t, _) = await _make();
    t.gold = 30;
    await s.refresh();
    await s.buy(rock);
    final id = s.inventory.value.single.id;
    expect(await s.upgrade(id), isNull);
    final it = s.inventory.value.single;
    expect((it.level, it.shownLevel(0), it.upgrading(0)), (2, 1, true));
    expect(it.shownLevel(60001), 2);
    expect(s.gold.value, 30 - rock.price - upgradeCost(rock.price, 2));
    expect(await s.rush(id), isNull);
    expect(s.inventory.value.single.upgrading(0), isFalse);
    expect(await s.upgrade(id), 'Yeterli altın yok.');
    t.online = false;
    expect(await s.upgrade(id), contains('Bağlantı'));
  });

  test('Köy toplayıcısı sahiplenilmeden üretir, sahiplenince tek kayıt kalır',
      () async {
    final (s, t, _) = await _make();
    const uid = 'orchard-apiary-1';
    t.inv.add({
      'id': 7,
      'kind': 'apiary',
      'placed_uid': uid,
      'free': true,
      'collected_at': 1
    });
    t.now = 42;
    await s.refresh();
    final virtual = s.inventory.value.single;
    expect(virtual.id, isNegative);
    expect(await s.collect(virtual.id), (6, null));
    expect(s.inventory.value.single.collectedAt, 42);
    final (key, error) = await s.adopt(uid, 'apiary', 0, 700, 345);
    expect(error, isNull);
    expect(s.inventory.value.single.placedUid, key);
    expect(s.inventory.value.single.id, isPositive);
  });

  test('üretici: birikim hesabı ve toplama', () async {
    const h = 3600 * 1000;
    expect(storedAmount('apiary', 1, 0 + h, 4 * h), 6);
    expect(storedAmount('apiary', 3, h, 100 * h), storeCap('apiary', 3));
    expect(storeCap('apiary', 3), 32);
    expect(storedAmount('rock', 1, h, 9 * h), 0);
    expect(storedAmount('cherry', 1, null, 9 * h), 0);
    final (s, t, _) = await _make();
    t.gold = 200;
    await s.refresh();
    await s.buy(kShopItems.firstWhere((i) => i.kind == 'apiary'));
    final id = s.inventory.value.single.id;
    expect(await s.collect(id), (0, 'Önce bahçeye koy.'));
    await s.place(id, 10, 20);
    t.now = 777;
    final before = s.gold.value;
    expect(await s.collect(id), (6, null));
    expect(s.gold.value, before + 6);
    expect(s.inventory.value.single.collectedAt, 777);
    t.online = false;
    expect((await s.collect(id)).$2, contains('Bağlantı'));
  });

  test('place / stash / sell kuralları', () async {
    final (s, t, _) = await _make();
    t.gold = 100;
    await s.refresh();
    await s.buy(rock);
    final id = s.inventory.value.single.id;
    expect(await s.place(id, 10, 20), isTrue);
    expect(s.inventory.value.single.placedUid, 'shop-$id');
    expect(await s.place(id, 11, 20), isFalse); // zaten bahçede
    expect(await s.sell(id), isFalse); // yerleştirilmişken satılmaz
    expect(await s.stash('shop-$id'), isTrue);
    expect(s.inventory.value.single.placed, isFalse);
    expect(s.inventory.value.single.stashDir, 3);
    final before = s.gold.value;
    expect(await s.sell(id), isTrue);
    expect(s.gold.value, before + (rock.price * kSellBack).round());
    expect(s.inventory.value, isEmpty);
    t.online = false;
    expect(await s.place(99, 1, 1), isFalse);
    expect(await s.stash('shop-1'), isFalse);
  });

  test('refresh çantayı ve geçmişi önbelleğe yazar', () async {
    final (s, t, prefs) = await _make();
    t.gold = 5;
    t.inv.add({
      'id': 7,
      'kind': 'bench',
      'variant': 0,
      'price': 80,
      'bought_by': 2,
      'at': 1,
      'placed_uid': 'shop-7',
    });
    await s.refresh();
    expect(s.inventory.value.single.placedUid, 'shop-7');
    final again = WalletStore.forTesting(transport: t, prefs: prefs);
    addTearDown(again.dispose);
    expect(again.gold.value, 5);
    expect(again.inventory.value.single.boughtBy, 2);
  });

  test('gün değişince günlük sayaç sıfırlanır', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final t = _FakeWallet();
    var now = DateTime.utc(2026, 12, 9, 10).millisecondsSinceEpoch;
    final s = WalletStore.forTesting(
        transport: t,
        prefs: prefs,
        now: () => now,
        newId: () => 'x-${now++}-yyyy');
    addTearDown(s.dispose);
    await s.earn(EarnSource.subway, 400);
    expect(s.earnedToday.value, 400);
    // Türkiye saatiyle ertesi gün (21:00 UTC = 00:00).
    now = DateTime.utc(2026, 12, 9, 21).millisecondsSinceEpoch;
    t.today = 0;
    await s.refresh();
    expect(s.earnedToday.value, 0);
    expect(await s.earn(EarnSource.subway, 100), 100);
    expect(await s.earn(EarnSource.daily, 15), 15);
  });

  test('alış ve marangoz yanıtından önce çanta tazelenirse eşya iki kez girmez',
      () async {
    final (s, t, _) = await _make();
    t.gold = 500;
    await s.refresh();
    // Sunucu işledi, ama yanıt yoldayken başka bir tazeleme çantayı getirdi.
    t.beforeReply = s.refresh;
    expect(await s.buy(gnome), isTrue);
    expect(s.inventory.value.map((i) => i.id), [1]);
    final (item, error) = await s.craft('logBench');
    expect(error, isNull);
    expect(s.inventory.value.map((i) => i.id), [1, item!.id]);
  });

  test('marangoz yanıtı yolda kaybolursa yapılan eşya çantada görünür',
      () async {
    final (s, t, _) = await _make();
    t.gold = 500;
    await s.refresh();
    t.loseReply = true;
    final (item, error) = await s.craft('logBench');
    expect(item, isNull);
    expect(error, isNotNull);
    await pumpEventQueue();
    expect(s.inventory.value.single.kind, 'logBench');
    expect(s.gold.value, 490);
  });
}
