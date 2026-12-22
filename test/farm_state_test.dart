import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/shop/wallet_store.dart';

/// Yanıtları elle tamamlanan sahte taşıyıcı.
class _Transport implements FarmTransport {
  final calls = <(String, Map<String, dynamic>?)>[];
  final pending = <Completer<Map<String, dynamic>>>[];
  @override
  Future<Map<String, dynamic>> call(String action,
      [Map<String, dynamic>? data]) {
    calls.add((action, data));
    final c = Completer<Map<String, dynamic>>();
    pending.add(c);
    return c.future;
  }
}

Map<String, dynamic> _state(int now,
        {Map<String, int> goods = const {},
        List<Map<String, dynamic>> jobs = const [],
        int xp = 0,
        int gold = 100}) =>
    {
      'now': now,
      'goods': goods,
      'capacity': 90,
      'jobs': jobs,
      'orders': const [],
      'farm_gold_today': 0,
      'gold_cap': 1000,
      'xp': xp,
      'gold': gold,
    };

Map<String, dynamic> _job(String uid, int ready) => {
      'uid': uid,
      'recipe': 'wheat',
      'started_at': ready - 1000,
      'ready_at': ready,
      'watered': false,
      'yield': 4,
      'by': 1,
    };

void main() {
  test('İşlemden önce başlayan GET işlemin sonucunu geri almaz', () async {
    final t = _Transport();
    final store = FarmStore.forTesting(transport: t, now: () => 1000);
    final get = store.refresh();
    expect(t.calls.single.$1, 'farmGet');
    final harvest = store.harvest('shop-1');
    // Hasat önce döner: ekin ambara girdi.
    t.pending[1].complete({
      ..._state(5000, goods: {'wheat': 4}, gold: 120),
      'gained': {'wheat': 4},
    });
    final r = await harvest;
    expect(r.error, isNull);
    expect(r.gained, {'wheat': 4});
    expect(store.state.value.have('wheat'), 4);
    // Eski GET (hasattan önceki durum) sonra gelir: yok sayılır.
    t.pending[0].complete(_state(4000, jobs: [_job('shop-1', 3000)]));
    await get;
    expect(store.state.value.have('wheat'), 4);
    expect(store.jobFor('shop-1'), isNull);
    expect(WalletStore.instance.gold.value, 120);
    // İşlemden sonra istenen tazeleme eskisine katılmaz, yenisini gönderir.
    final again = store.refresh();
    expect(t.calls.where((c) => c.$1 == 'farmGet'), hasLength(2));
    expect(identical(store.refresh(), again), isTrue);
    t.pending[2].complete(_state(6000, goods: {'wheat': 3}, gold: 130));
    await again;
    expect(store.state.value.have('wheat'), 3);
    expect(WalletStore.instance.gold.value, 130);
  });

  test('Kilit, hata yolları ve sunucu saati', () async {
    final t = _Transport();
    var clock = 1000;
    final store = FarmStore.forTesting(transport: t, now: () => clock);
    final first = store.water('shop-2');
    expect(store.busy.value, 'shop-2');
    final second = await store.harvest('shop-3');
    expect(second.error, 'Biraz bekle…');
    expect(t.calls, hasLength(1));
    t.pending[0].complete({'error': 'İş bulunamadı.', 'status': 409});
    expect((await first).error, 'İş bulunamadı.');
    expect(store.busy.value, isNull);
    // Hata sonrası durum tazelenir.
    expect(t.calls.last.$1, 'farmGet');
    t.pending[1].complete(_state(61000));
    await store.refresh();
    expect(store.state.value.loaded, isTrue);
    expect(store.now(), 61000);
    clock = 2000;
    expect(store.now(), 62000);

    final offline = store.fillOrder(1);
    expect(store.busy.value, 'order:1');
    t.pending[2].complete({'connected': false});
    expect((await offline).error, 'Bağlantı yok.');
    expect(store.busy.value, isNull);

    final broken = store.sell('wheat', 2);
    t.pending[3].completeError(StateError('ağ'));
    expect((await broken).error, 'Bağlantı kurulamadı.');
    expect(store.busy.value, isNull);
  });

  test('çiftlik yanıtı uçarken yapılan alışın bakiyesini geri almaz', () async {
    final t = _Transport();
    final store = FarmStore.forTesting(transport: t, now: () => 1000);
    final wallet = WalletStore.instance;
    // Çekme alıştan önce okundu, yanıtı alıştan sonra geldi.
    final get = store.refresh();
    wallet.noteServerGold({'gold': 40});
    t.pending[0].complete(_state(5000, goods: {'egg': 1}, gold: 100));
    await get;
    expect(wallet.gold.value, 40);
    expect(store.state.value.have('egg'), 1);
    // Araya bir şey girmediyse bakiye çiftlikten güncellenir.
    final next = store.refresh();
    t.pending[1].complete(_state(6000, gold: 70));
    await next;
    expect(wallet.gold.value, 70);
    // Tohum ekilirken satış döndü: ekim yanıtı ve geçmiş kaydı da ezmez.
    final plant = store.start('shop-1', 'wheat');
    wallet.noteServerGold({'gold': 95});
    t.pending[2].complete({..._state(7000, gold: 69), 'spent': 1});
    expect((await plant).error, isNull);
    await pumpEventQueue();
    expect(wallet.gold.value, 95);
  });
}
