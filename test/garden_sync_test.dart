import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sunucunun bahçe uç noktalarını birebir taklit eden sahte taşıyıcı.
class _FakeGardenTransport extends GardenTransport {
  final Map<String, GardenMove> serverMoves = {};
  int rev = 0;
  int resetAt = 0;
  bool connected = true;
  bool offline = false;
  bool throwOnCall = false;
  int? errorStatus;
  int resetNowMs = 5000;

  final List<int?> fetchRevs = [];
  final List<GardenMove> postedMoves = [];
  int resetCalls = 0;

  Completer<void>? fetchGate;
  Completer<void>? saveGate;

  /// Başka oyuncunun sunucuya yaptığı taşımayı işler.
  void remoteMove(GardenMove move) {
    if (move.at <= resetAt) return;
    final cur = serverMoves[move.uid];
    if (cur != null && move.at <= cur.at) return;
    serverMoves[move.uid] = move;
    rev++;
  }

  /// Başka oyuncunun sunucuyu sıfırlamasını işler.
  void remoteReset(int atMs) {
    serverMoves.clear();
    resetAt = atMs;
    rev++;
  }

  @override
  Future<Map<String, dynamic>> fetch({int? rev}) async {
    fetchRevs.add(rev);
    if (fetchGate != null) await fetchGate!.future;
    if (throwOnCall) throw StateError('ağ koptu');
    if (!connected) return {'connected': false};
    if (offline) return {'error': 'Bağlantı kurulamadı.'};
    if (errorStatus != null) {
      return {'error': 'Hata', 'status': errorStatus};
    }
    if (rev != null && rev == this.rev) {
      return {'rev': this.rev, 'same': true, 'connected': true};
    }
    return {
      'rev': this.rev,
      'reset_at': resetAt,
      'moves': [
        for (final m in serverMoves.values) {...m.toJson(), 'by': 2},
      ],
      'connected': true,
    };
  }

  @override
  Future<Map<String, dynamic>> saveMove(GardenMove move) async {
    postedMoves.add(move);
    if (saveGate != null) await saveGate!.future;
    if (throwOnCall) throw StateError('ağ koptu');
    if (!connected) return {'connected': false};
    if (offline) return {'error': 'Bağlantı kurulamadı.'};
    if (errorStatus != null) {
      return {'error': 'Hata', 'status': errorStatus};
    }
    if (move.at <= resetAt) {
      return {'rev': rev, 'applied': false, 'connected': true};
    }
    final cur = serverMoves[move.uid];
    if (cur != null && move.at <= cur.at) {
      return {'rev': rev, 'applied': false, 'connected': true};
    }
    serverMoves[move.uid] = move;
    rev++;
    return {'rev': rev, 'applied': true, 'connected': true};
  }

  @override
  Future<Map<String, dynamic>> reset() async {
    resetCalls++;
    if (throwOnCall) throw StateError('ağ koptu');
    if (!connected) return {'connected': false};
    if (offline) return {'error': 'Bağlantı kurulamadı.'};
    if (errorStatus != null) {
      return {'error': 'Hata', 'status': errorStatus};
    }
    serverMoves.clear();
    resetAt = resetNowMs;
    rev++;
    return {'rev': rev, 'reset_at': resetAt, 'connected': true};
  }
}

class _FakeVisibility {
  bool visible = true;
  final List<void Function(bool)> _listeners = [];

  void Function() listen(void Function(bool) cb) {
    _listeners.add(cb);
    return () => _listeners.remove(cb);
  }

  void setVisible(bool next) {
    visible = next;
    for (final cb in List.of(_listeners)) {
      cb(next);
    }
  }

  int get listenerCount => _listeners.length;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SharedPreferences> freshPrefs([Map<String, Object> init = const {}]) {
    SharedPreferences.setMockInitialValues(init);
    return SharedPreferences.getInstance();
  }

  test('Yön kayıt, taşıma ve eşitlemede korunur', () async {
    final prefs = await freshPrefs();
    final transport = _FakeGardenTransport();
    final sync = GardenSync.forTesting(transport: transport, prefs: prefs);
    addTearDown(sync.dispose);
    const m = GardenMove('bench-1', 44, 50, 1000, dir: 1);
    await sync.save(m);
    expect(transport.postedMoves.single.toJson()['dir'], 1);
    expect(GardenMove.fromJson(m.toJson())!.dir, 1);
    expect(const GardenMove('old', 1, 2, 3).toJson().containsKey('dir'), false);
    const bench = GardenItem('bench-1', 'bench', 0, 0);
    final it = applyMoves([bench], sync.moves).single.moved(5, 6);
    expect((it.dir, it.spec.fw, it.spec.fh), (1, 5, 16));
    transport.remoteMove(const GardenMove('bench-1', 44, 50, 1001, dir: 3));
    await sync.refresh();
    expect(applyMoves([bench], sync.moves).single.dir, 3);
    expect(
        applyMoves([], const {
          'shop-1':
              GardenMove('shop-1', 1, 2, kFourSidesSince, kind: 'lamp', dir: 1)
        }).single.dir,
        1);
  });

  test('GardenSync.instance implements GardenSyncApi', () {
    final GardenSyncApi api = GardenSync.instance;
    expect(api.moves, isA<Map<String, GardenMove>>());
    expect(api.changes, isA<Listenable>());
  });

  test('save applies locally and notifies at once before POST completes',
      () async {
    final prefs = await freshPrefs();
    final transport = _FakeGardenTransport()..saveGate = Completer<void>();
    final sync = GardenSync.forTesting(transport: transport, prefs: prefs);
    addTearDown(sync.dispose);

    var notifications = 0;
    sync.changes.addListener(() => notifications++);

    const move = GardenMove('tree-1', 120, 85, 1000);
    final future = sync.save(move);

    // Ağ yanıtı henüz gelmediği hâlde yerel durum ve bildirim hemen güncellenir.
    expect(sync.moves['tree-1']?.x, 120);
    expect(sync.moves['tree-1']?.y, 85);
    expect(notifications, 1);

    transport.saveGate!.complete();
    await future;

    expect(transport.postedMoves, hasLength(1));
    expect(sync.pendingCount, 0);
    expect(transport.serverMoves['tree-1']?.x, 120);

    // Yeni örnek aynı yerleşimi SharedPreferences önbelleğinden anında görür.
    final reloaded = GardenSync.forTesting(
      transport: _FakeGardenTransport()..offline = true,
      prefs: prefs,
    );
    addTearDown(reloaded.dispose);
    expect(reloaded.moves['tree-1']?.x, 120);
    expect(reloaded.moves['tree-1']?.y, 85);
  });

  test('lazy SharedPreferences load restores cached layout and notifies',
      () async {
    SharedPreferences.setMockInitialValues({
      'garden_sync_v1': jsonEncode({
        'rev': 4,
        'resetAt': 500,
        'moves': [
          {'uid': 'gazebo-1', 'x': 300, 'y': 140, 'at': 1200},
        ],
        'pending': <Object>[],
      }),
    });
    final sync = GardenSync.forTesting(
      transport: _FakeGardenTransport()..offline = true,
    );
    addTearDown(sync.dispose);

    var notifications = 0;
    sync.changes.addListener(() => notifications++);

    // İlk okuma önbellek yüklemesini tetikler; tamamlanınca bildirir.
    expect(sync.moves, isEmpty);
    await sync.ensureLoaded();
    expect(sync.moves['gazebo-1']?.x, 300);
    expect(sync.rev, 4);
    expect(sync.resetAt, 500);
    expect(notifications, 1);
  });

  test('failed save stays persisted in pending queue and retries on refresh',
      () async {
    final prefs = await freshPrefs();
    final transport = _FakeGardenTransport()..offline = true;
    final sync = GardenSync.forTesting(transport: transport, prefs: prefs);
    addTearDown(sync.dispose);

    await sync.save(const GardenMove('bench-1', 64, 92, 2000));
    expect(sync.moves['bench-1']?.x, 64);
    expect(sync.pendingCount, 1);

    // Uygulama yeniden açıldı: bekleyen taşıma önbellekten gelir.
    final transport2 = _FakeGardenTransport();
    final sync2 = GardenSync.forTesting(transport: transport2, prefs: prefs);
    addTearDown(sync2.dispose);
    expect(sync2.moves['bench-1']?.x, 64);
    expect(sync2.pendingCount, 1);

    // Sonraki refresh bekleyen taşımayı sunucuya gönderir.
    await sync2.refresh();
    expect(sync2.pendingCount, 0);
    expect(transport2.serverMoves['bench-1']?.x, 64);
    expect(transport2.serverMoves['bench-1']?.y, 92);
  });

  testWidgets('pending move retries with exponential backoff and on app resume',
      (tester) async {
    final prefs = await freshPrefs();
    final transport = _FakeGardenTransport()..offline = true;
    final vis = _FakeVisibility();
    final sync = GardenSync.forTesting(
      transport: transport,
      prefs: prefs,
      isPageVisible: () => vis.visible,
      listenVisibility: vis.listen,
    );
    addTearDown(sync.dispose);

    unawaited(sync.save(const GardenMove('lamp-2', 40, 60, 1500)));
    await tester.pump();
    expect(transport.postedMoves, hasLength(1));
    expect(sync.pendingCount, 1);

    // İlk yeniden deneme 2 sn sonra, ikincisi 4 sn sonra (artan gecikme).
    await tester.pump(const Duration(seconds: 1));
    expect(transport.postedMoves, hasLength(1));
    await tester.pump(const Duration(seconds: 1));
    expect(transport.postedMoves, hasLength(2));

    await tester.pump(const Duration(seconds: 3));
    expect(transport.postedMoves, hasLength(2));
    await tester.pump(const Duration(seconds: 1));
    expect(transport.postedMoves, hasLength(3));

    // Arka planda yeniden deneme durur; öne gelince hemen dener ve başarır.
    sync.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 30));
    expect(transport.postedMoves, hasLength(3));

    transport.offline = false;
    sync.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(transport.postedMoves, hasLength(4));
    expect(sync.pendingCount, 0);
    expect(transport.serverMoves['lamp-2']?.x, 40);
  });

  test('LWW merge on refresh: newer wins, older ignored, rev polling skips',
      () async {
    final prefs = await freshPrefs();
    final transport = _FakeGardenTransport();
    transport.remoteMove(const GardenMove('tree-1', 100, 100, 1000));
    transport.remoteMove(const GardenMove('oak-1', 200, 150, 2000));

    final sync = GardenSync.forTesting(transport: transport, prefs: prefs);
    addTearDown(sync.dispose);

    var notifications = 0;
    sync.changes.addListener(() => notifications++);

    // İlk çekim: rev yok, iki eşya gelir ve bildirir.
    expect(await sync.refresh(), isTrue);
    expect(transport.fetchRevs, [null]);
    expect(sync.rev, 2);
    expect(sync.moves['tree-1']?.x, 100);
    expect(sync.moves['oak-1']?.x, 200);
    expect(notifications, 1);

    // Değişiklik yok: ?rev=2 -> same:true, bildirim yok.
    expect(await sync.refresh(), isFalse);
    expect(transport.fetchRevs.last, 2);
    expect(notifications, 1);

    // Çevrimdışı yerel taşıma (tree-1@3000) sunucudaki eski taşımadan (tree-1@2500) üstün.
    transport.offline = true;
    await sync.save(const GardenMove('tree-1', 333, 444, 3000));
    expect(notifications, 2);

    transport.offline = false;
    transport.remoteMove(const GardenMove('tree-1', 250, 250, 2500));
    transport.remoteMove(const GardenMove('oak-1', 210, 160, 2600));

    // Refresh: oak-1 sunucudan güncellenir, tree-1 yereldeki 3000 korunur ve
    // hemen sunucuya gönderilir.
    expect(await sync.refresh(), isTrue);
    expect(sync.moves['oak-1']?.x, 210);
    expect(sync.moves['tree-1']?.x, 333);
    expect(transport.serverMoves['tree-1']?.x, 333);
    expect(sync.pendingCount, 0);
    expect(notifications, 3);

    // Başka oyuncu sunucuyu t=4000'de sıfırlar: 4000 ve öncesi tüm taşımalar düşer.
    transport.remoteReset(4000);
    expect(await sync.refresh(), isTrue);
    expect(sync.moves, isEmpty);
    expect(sync.resetAt, 4000);
    expect(notifications, 4);

    // Sıfırlama sonrası aynı boş durumda bildirim tekrarlanmaz.
    expect(await sync.refresh(), isFalse);
    expect(notifications, 4);
  });

  test('server rev gap or rejected save triggers catch-up refresh', () async {
    final prefs = await freshPrefs();
    final transport = _FakeGardenTransport();
    final sync = GardenSync.forTesting(transport: transport, prefs: prefs);
    addTearDown(sync.dispose);

    // Başlangıç rev = 0.
    await sync.refresh();
    expect(sync.rev, 0);

    // Başka oyuncu arada bir eşya taşır (sunucu rev = 1 olur).
    transport.remoteMove(const GardenMove('swing-1', 180, 95, 1500));

    // Bu oyuncu başka bir eşya taşır -> sunucu rev = 2 döner (0+1 değil).
    // İstemci ara değişikliği kaçırmamak için hemen refresh çeker.
    await sync.save(const GardenMove('tree-1', 50, 60, 2000));
    await Future<void>.delayed(Duration.zero);

    expect(sync.rev, 2);
    expect(sync.moves['swing-1']?.x, 180);
    expect(sync.moves['tree-1']?.x, 50);

    // Sunucuda daha yeni taşıma varsa applied:false döner ve istemci sunucuya uyar.
    transport.remoteMove(const GardenMove('tree-1', 400, 300, 5000));
    await sync.save(const GardenMove('tree-1', 10, 20, 3000));
    await Future<void>.delayed(Duration.zero);

    expect(sync.moves['tree-1']?.x, 400);
    expect(sync.moves['tree-1']?.at, 5000);
    expect(sync.pendingCount, 0);
  });

  test(
      'resetAll posts reset, clears local and pending, and ignores stale fetch',
      () async {
    final prefs = await freshPrefs();
    final transport = _FakeGardenTransport()..resetNowMs = 9000;
    final sync = GardenSync.forTesting(transport: transport, prefs: prefs);
    addTearDown(sync.dispose);

    await sync.save(const GardenMove('tree-1', 50, 60, 1000));
    transport.offline = true;
    await sync.save(const GardenMove('bench-1', 70, 80, 2000));
    expect(sync.moves, hasLength(2));
    expect(sync.pendingCount, 1);

    // Sıfırlama sırasında havada kalan eski bir GET yanıtı temizliği bozamaz.
    transport.offline = false;
    transport.fetchGate = Completer<void>();
    final staleRefresh = sync.refresh();

    var notifications = 0;
    sync.changes.addListener(() => notifications++);
    await sync.resetAll();

    transport.fetchGate!.complete();
    expect(await staleRefresh, isFalse);

    expect(transport.resetCalls, 1);
    expect(sync.moves, isEmpty);
    expect(sync.pendingCount, 0);
    expect(sync.resetAt, 9000);
    expect(notifications, 1);

    // Sıfırlama zamanından eski taşıma kabul edilmez, yenisi edilir.
    await sync.save(const GardenMove('tree-1', 10, 10, 9000));
    expect(sync.moves, isEmpty);
    await sync.save(const GardenMove('tree-1', 88, 99, 9001));
    expect(sync.moves['tree-1']?.x, 88);
  });

  testWidgets('polling interval, stop, visibility pause/resume and backoff',
      (tester) async {
    final prefs = await freshPrefs();
    final transport = _FakeGardenTransport();
    final vis = _FakeVisibility();
    final sync = GardenSync.forTesting(
      transport: transport,
      prefs: prefs,
      isPageVisible: () => vis.visible,
      listenVisibility: vis.listen,
    );
    addTearDown(sync.dispose);

    sync.startPolling();
    await tester.pump();
    expect(transport.fetchRevs, hasLength(1));

    // 9 sn aralıkla düzenli yoklar.
    await tester.pump(const Duration(seconds: 8));
    expect(transport.fetchRevs, hasLength(1));
    await tester.pump(const Duration(seconds: 1));
    expect(transport.fetchRevs, hasLength(2));
    await tester.pump(const Duration(seconds: 9));
    expect(transport.fetchRevs, hasLength(3));

    // Sekme arka plana geçince (visibility + lifecycle) yoklama tamamen durur.
    vis.setVisible(false);
    sync.didChangeAppLifecycleState(AppLifecycleState.hidden);
    await tester.pump(const Duration(seconds: 60));
    expect(transport.fetchRevs, hasLength(3));

    // Sekme öne gelince anında yeniler; ardışık resumed ikinci istek atmaz.
    transport.remoteMove(const GardenMove('flower-1', 12, 34, 5000));
    vis.setVisible(true);
    sync.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(transport.fetchRevs, hasLength(4));
    expect(sync.moves['flower-1']?.x, 12);

    // Hata olunca geri çekilir: 9s -> 18s -> 36s -> 60s.
    transport.offline = true;
    await tester.pump(const Duration(seconds: 9)); // başarısız #1 (toplam 5)
    expect(transport.fetchRevs, hasLength(5));
    await tester.pump(const Duration(seconds: 17));
    expect(transport.fetchRevs, hasLength(5));
    await tester
        .pump(const Duration(seconds: 1)); // 18s -> başarısız #2 (toplam 6)
    expect(transport.fetchRevs, hasLength(6));
    await tester.pump(const Duration(seconds: 35));
    expect(transport.fetchRevs, hasLength(6));
    await tester
        .pump(const Duration(seconds: 1)); // 36s -> başarısız #3 (toplam 7)
    expect(transport.fetchRevs, hasLength(7));
    await tester.pump(const Duration(seconds: 59));
    expect(transport.fetchRevs, hasLength(7));
    await tester.pump(const Duration(seconds: 1)); // 60s tavan -> #4 (toplam 8)
    expect(transport.fetchRevs, hasLength(8));

    // Bağlantı dönünce normal 9 sn aralığa geri döner.
    transport.offline = false;
    await tester.pump(const Duration(seconds: 60)); // başarılı (toplam 9)
    expect(transport.fetchRevs, hasLength(9));
    await tester.pump(const Duration(seconds: 9)); // tekrar 9s (toplam 10)
    expect(transport.fetchRevs, hasLength(10));

    // stopPolling tüm zamanlayıcıları ve dinleyicileri bırakır.
    sync.stopPolling();
    expect(vis.listenerCount, 0);
    await tester.pump(const Duration(seconds: 120));
    expect(transport.fetchRevs, hasLength(10));
  });

  testWidgets('not logged in, 403, or throwing transport works locally safely',
      (tester) async {
    final prefs = await freshPrefs();
    final transport = _FakeGardenTransport()..connected = false;
    final sync = GardenSync.forTesting(transport: transport, prefs: prefs);
    addTearDown(sync.dispose);

    await sync.save(const GardenMove('pond-rock', 15, 25, 1000));
    expect(sync.moves['pond-rock']?.x, 15);
    expect(await sync.refresh(), isFalse);
    // Giriş yokken yeniden deneme zamanlayıcısı kurulmaz.
    await tester.pump(const Duration(seconds: 30));
    expect(transport.postedMoves, hasLength(1));

    // 403 (test kimliği / pasif oyuncu) yeniden deneme döngüsüne girmez.
    transport
      ..connected = true
      ..errorStatus = 403;
    await sync.save(const GardenMove('pond-rock', 18, 28, 1500));
    final countAfter403 = transport.postedMoves.length;
    await tester.pump(const Duration(seconds: 30));
    expect(transport.postedMoves, hasLength(countAfter403));

    // Hata fırlatan taşıyıcıda bile refresh/save/resetAll asla fırlatmaz.
    transport
      ..errorStatus = null
      ..throwOnCall = true;
    expect(await sync.refresh(), isFalse);
    await sync.save(const GardenMove('pond-rock', 20, 30, 2000));
    expect(sync.moves['pond-rock']?.x, 20);
    await sync.resetAll();
    expect(sync.moves, isEmpty);
  });

  test('Kilitli arazi reddi kuyruğu açar ve sunucu konumunu geri getirir',
      () async {
    final transport = _FakeGardenTransport()
      ..remoteMove(const GardenMove('tree-1', 80, 70, 1000));
    final sync =
        GardenSync.forTesting(transport: transport, prefs: await freshPrefs());
    addTearDown(sync.dispose);
    await sync.refresh();
    transport.errorStatus = 409;
    await sync.save(const GardenMove('tree-1', 500, 70, 2000));
    expect(sync.pendingCount, 0);
    transport.errorStatus = null;
    await pumpEventQueue();
    await sync.refresh();
    expect(sync.moves['tree-1']?.x, 80);
    await sync.save(const GardenMove('tree-2', 90, 70, 3000));
    expect(transport.serverMoves['tree-2']?.x, 90);
  });

  test('400 drops invalid pending move; concurrent newer move is preserved',
      () async {
    final prefs = await freshPrefs();
    final transport = _FakeGardenTransport()..errorStatus = 400;
    final sync = GardenSync.forTesting(transport: transport, prefs: prefs);
    addTearDown(sync.dispose);

    await sync.save(const GardenMove('bad', 99999, 0, 1000));
    expect(sync.pendingCount, 0);

    // İlk POST havadayken aynı eşya yeniden taşınırsa yeni konum da gönderilir.
    transport
      ..errorStatus = null
      ..saveGate = Completer<void>();
    final first = sync.save(const GardenMove('tree-2', 10, 20, 2000));
    final second = sync.save(const GardenMove('tree-2', 30, 40, 3000));
    transport.saveGate!.complete();
    transport.saveGate = null;
    await Future.wait([first, second]);

    expect(sync.moves['tree-2']?.x, 30);
    expect(transport.serverMoves['tree-2']?.x, 30);
    expect(sync.pendingCount, 0);
  });

  group('market eşyaları ve bitkiler', () {
    const hour = 3600 * 1000;
    Map<String, dynamic> reply(
            {List<Map<String, Object?>>? moves, List? plants}) =>
        {
          'rev': 1,
          'reset_at': 0,
          'moves': moves ?? const [],
          if (plants != null) 'plants': plants,
          'connected': true,
        };

    test('shop- taşıması kind/variant verir, çantaya alınınca yerelden kalkar',
        () async {
      SharedPreferences.setMockInitialValues({});
      final t = _ShopTransport();
      final sync = GardenSync.forTesting(
          transport: t, prefs: await SharedPreferences.getInstance());
      addTearDown(sync.dispose);
      t.next = reply(moves: [
        {
          'uid': 'shop-3',
          'x': 10,
          'y': 20,
          'at': 100,
          'by': 2,
          'kind': 'gnome',
          'variant': 1
        },
        {'uid': 'tree-1', 'x': 1, 'y': 2, 'at': 90, 'by': 1},
      ]);
      expect(await sync.refresh(), isTrue);
      expect(sync.moves.keys, containsAll(['shop-3', 'tree-1']));
      expect(sync.shopPieces['shop-3'],
          const GardenShopPiece('shop-3', 'gnome', 1));
      expect(sync.shopPieces.containsKey('tree-1'), isFalse);
      // Öteki oyuncu çantaya aldı: shop-3 gider, köy eşyası kalır.
      t.next = {
        ...reply(moves: [
          {'uid': 'tree-1', 'x': 1, 'y': 2, 'at': 90, 'by': 1},
        ]),
        'rev': 2
      };
      expect(await sync.refresh(), isTrue);
      expect(sync.moves.keys, ['tree-1']);
      expect(sync.shopPieces, isEmpty);
    });

    test('bitkiler sunucudan gelir, önbellekten açılır, water() günceller',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final t = _ShopTransport();
      final sync = GardenSync.forTesting(transport: t, prefs: prefs);
      addTearDown(sync.dispose);
      final plant = {
        'uid': 'shop-1',
        'kind': 'oak',
        'planted_at': 1000,
        'waterings': [1000]
      };
      t.next = reply(plants: [plant]);
      await sync.refresh();
      expect(sync.plants['shop-1']!.kind, 'oak');
      expect(sync.plants['shop-1']!.waterings, [1000]);
      var notified = 0;
      sync.changes.addListener(() => notified++);
      t.waterReply = {
        'rev': 2,
        'watered': true,
        'plant': {
          ...plant,
          'waterings': [1000, 1000 + 10 * hour]
        },
        'connected': true,
      };
      expect(await sync.water('shop-1'), isTrue);
      expect(t.watered, ['shop-1']);
      expect(sync.plants['shop-1']!.waterings, [1000, 1000 + 10 * hour]);
      expect(notified, 1);
      // Bekleme süresi dolmadıysa sunucu watered:false döner; durum değişmez.
      t.waterReply = {
        'rev': 2,
        'watered': false,
        'plant': {
          ...plant,
          'waterings': [1000, 1000 + 10 * hour]
        },
        'connected': true
      };
      expect(await sync.water('shop-1'), isFalse);
      expect(notified, 1);
      // Çevrimdışı: false, hata yok.
      t.waterReply = {'error': 'x'};
      expect(await sync.water('shop-1'), isFalse);
      // Önbellekten yeni örnek açılır.
      final again =
          GardenSync.forTesting(transport: _ShopTransport(), prefs: prefs);
      addTearDown(again.dispose);
      expect(again.plants['shop-1']!.waterings.length, 2);
    });
  });

  group('Uçuştaki eski çekme yerel sonucu geri almaz:', () {
    // Çekme sunucuda işlemden önce okur, yanıtı işlemden sonra gelir.
    late _StaleFetchTransport t;
    late GardenSync sync;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      t = _StaleFetchTransport();
      sync = GardenSync.forTesting(
          transport: t, prefs: await SharedPreferences.getInstance());
      addTearDown(sync.dispose);
      await sync.refresh();
    });

    test('kesilen köy ağacı, engel ve market eşyası geri gelmez', () async {
      for (final (uid, stillThere) in <(String, bool Function())>[
        ('oak-1', () => !sync.adopted.contains('oak-1')),
        ('obs-7', () => sync.obstacles.isNotEmpty),
        ('shop-3', () => sync.shopPieces.isNotEmpty),
      ]) {
        final gate = t.gate = Completer<void>();
        t.bump();
        final stale = sync.refresh();
        await pumpEventQueue();
        await sync.cut(uid);
        expect(stillThere(), isFalse, reason: uid);
        t.gate = null;
        var flicker = false;
        void watch() => flicker |= stillThere();
        sync.changes.addListener(watch);
        gate.complete();
        await stale;
        sync.changes.removeListener(watch);
        expect(flicker || stillThere(), isFalse, reason: uid);
      }
    });

    test('gönderilemeyen taşıması bekleyen eşya kesilince taşıma da düşer',
        () async {
      for (final uid in ['shop-3', 'oak-1']) {
        t.offline = true;
        await sync.save(GardenMove(uid, 40, 41, 20));
        expect(sync.pendingCount, 1, reason: uid);
        await sync.cut(uid);
        expect(sync.pendingCount, 0, reason: uid);
        t.offline = false;
        await sync.refresh();
        expect(t.saved, isEmpty, reason: uid);
      }
    });

    test('sahiplenilen eşya kaybolmaz, temizlenen engel dönmez', () async {
      final gate = t.gate = Completer<void>();
      t.bump();
      final stale = sync.refresh();
      await pumpEventQueue();
      t.state['adopted'] = ['bench-1'];
      (t.state['moves'] as List).add(_shopMove('shop-9', 'bench'));
      t.bump();
      sync.markAdopted('bench-1',
          shop: const GardenMove('shop-9', 5, 5, 9, kind: 'bench', variant: 0));
      await sync.clearObstacle(7);
      t.gate = null;
      gate.complete();
      await stale;
      expect(sync.adopted, contains('bench-1'));
      expect(sync.shopPieces, contains('shop-9'));
      expect(sync.obstacles, isEmpty);
    });

    test('yerleştirmeden sonraki çekme eski yanıta katılmaz', () async {
      final gate = t.gate = Completer<void>();
      t.bump();
      final stale = sync.refresh();
      await pumpEventQueue();
      // Sunucu eşyayı koydu; kumbara yerleşimi çekmek istiyor.
      (t.state['moves'] as List).add(_shopMove('shop-9', 'bench'));
      t.bump();
      t.gate = null;
      final after = sync.refreshAfterWrite();
      gate.complete();
      await Future.wait([stale, after]);
      expect(sync.shopPieces, contains('shop-9'));
    });
  });
}

class _ShopTransport extends GardenTransport {
  Map<String, dynamic> next = {
    'rev': 0,
    'reset_at': 0,
    'moves': const [],
    'connected': true
  };
  Map<String, dynamic> waterReply = {'connected': false};
  final watered = <String>[];

  @override
  Future<Map<String, dynamic>> fetch({int? rev}) async => next;
  @override
  Future<Map<String, dynamic>> saveMove(GardenMove move) async =>
      {'rev': 1, 'applied': true, 'connected': true};
  @override
  Future<Map<String, dynamic>> reset() async => {'rev': 1, 'reset_at': 1};
  @override
  Future<Map<String, dynamic>> water(String uid) async {
    watered.add(uid);
    return waterReply;
  }
}

Map<String, Object> _shopMove(String uid, String kind) => {
      'uid': uid,
      'x': 5,
      'y': 5,
      'at': 9,
      'kind': kind,
      'variant': 0,
    };

/// Yanıtı isteğin geldiği andaki durumdan üretir, [gate] açılınca verir.
class _StaleFetchTransport extends GardenTransport {
  int rev = 1;
  Completer<void>? gate;
  final state = <String, Object>{
    'reset_at': 0,
    'moves': [_shopMove('shop-3', 'oak')],
    'adopted': <String>[],
    'obstacles': [
      {'id': 7, 'kind': 'weeds', 'variant': 0, 'x': 9, 'y': 9}
    ],
  };
  void bump() => rev++;

  @override
  Future<Map<String, dynamic>> fetch({int? rev}) async {
    final Map<String, dynamic> r = rev == this.rev
        ? {'rev': rev, 'same': true}
        : jsonDecode(jsonEncode({...state, 'rev': this.rev}))
            as Map<String, dynamic>;
    if (gate != null) await gate!.future;
    return r;
  }

  @override
  Future<Map<String, dynamic>> cut(String uid) async {
    if (uid.startsWith('obs-')) {
      state['obstacles'] = const [];
    } else if (uid.startsWith('shop-')) {
      state['moves'] = [
        for (final m in state['moves'] as List)
          if ((m as Map)['uid'] != uid) m
      ];
    } else {
      state['adopted'] = [...state['adopted'] as List, uid];
    }
    bump();
    return {'gold': 1, 'rev': rev};
  }

  @override
  Future<Map<String, dynamic>> obstacle(
      String op, Map<String, Object> body) async {
    state['obstacles'] = const [];
    bump();
    return {'gold': 1, 'amount': 2};
  }

  /// true: kaydetme isteği ağa takılır.
  bool offline = false;
  final saved = <String>[];
  @override
  Future<Map<String, dynamic>> saveMove(GardenMove move) async {
    if (offline) return {'connected': false};
    saved.add(move.uid);
    return {'rev': rev, 'applied': true};
  }

  @override
  Future<Map<String, dynamic>> reset() async => {'rev': rev, 'reset_at': 0};
}
