// Sunucuya bağlı ORTAK kumbara, market ve çanta. Herkese açık API aynı:
// [WalletStore.instance]. Yerel önbellek (SharedPreferences) anında ve
// çevrimdışı gösterim sağlar; kazançlar iyimser eklenir ve kalıcı bir kuyruğa
// (idempotency kimlikleriyle) yazılır; alış/satış/yerleştirme yalnız çevrimiçi.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/social_bridge.dart';
import '../garden/garden_items.dart' show GardenMove;
import '../garden/garden_land_store.dart';
import '../garden/garden_sync.dart';
import 'shop_contract.dart';

/// Sunucu iletişim katmanı (testlerde sahte taşıyıcı verilebilir). Yanıtlar
/// köprüyle aynı: hata `{error, status}`, oturum yoksa `{connected: false}`.
abstract class WalletTransport {
  Future<Map<String, dynamic>> get();
  Future<Map<String, dynamic>> earn(String source, int amount, String id);
  Future<Map<String, dynamic>> buy(String kind, int variant, {int count = 1});
  Future<Map<String, dynamic>> sell(int id);
  Future<Map<String, dynamic>> place(int id, int x, int y, {int dir = 0});
  Future<Map<String, dynamic>> stash(String uid);
  Future<Map<String, dynamic>> upgrade(int id, InventoryItem expected);
  Future<Map<String, dynamic>> rush(int id, InventoryItem expected);
  Future<Map<String, dynamic>> collect(int id);

  /// Marangozda odunla yapar (`/shop/craft`, garden_wood.dart).
  Future<Map<String, dynamic>> craft(String kind) async =>
      const {'connected': false};

  /// Köy eşyasını envantere alır (`/shop/adopt`).
  Future<Map<String, dynamic>> adopt(
          String uid, String kind, int variant, int x, int y,
          {int dir = 0}) async =>
      const {'connected': false};
}

class _BridgeWalletTransport implements WalletTransport {
  const _BridgeWalletTransport();
  @override
  Future<Map<String, dynamic>> get() => walletCall('walletGet');
  @override
  Future<Map<String, dynamic>> earn(String source, int amount, String id) =>
      walletCall('walletEarn', {'source': source, 'amount': amount, 'id': id});
  @override
  Future<Map<String, dynamic>> buy(String kind, int variant, {int count = 1}) =>
      walletCall('shopBuy', {
        'kind': kind,
        'variant': variant,
        if (count != 1) 'count': count,
      });
  @override
  Future<Map<String, dynamic>> craft(String kind) =>
      walletCall('woodCraft', {'kind': kind});
  @override
  Future<Map<String, dynamic>> sell(int id) =>
      walletCall('shopSell', {'id': id});
  @override
  Future<Map<String, dynamic>> place(int id, int x, int y, {int dir = 0}) =>
      walletCall('shopPlace', {'id': id, 'x': x, 'y': y, 'dir': dir});
  @override
  Future<Map<String, dynamic>> stash(String uid) =>
      walletCall('shopStash', {'uid': uid});
  @override
  Future<Map<String, dynamic>> adopt(
          String uid, String kind, int variant, int x, int y, {int dir = 0}) =>
      walletCall('shopAdopt', {
        'uid': uid,
        'kind': kind,
        'variant': variant,
        'x': x,
        'y': y,
        'dir': dir
      });
  @override
  Future<Map<String, dynamic>> upgrade(int id, InventoryItem expected) =>
      walletCall('shopUpgrade', _selection(expected));
  @override
  Future<Map<String, dynamic>> rush(int id, InventoryItem expected) =>
      walletCall('shopRush', _selection(expected));

  Map<String, dynamic> _selection(InventoryItem i) =>
      {'id': i.id, 'level': i.level, 'at': i.at, 'placed_uid': i.placedUid};
  @override
  Future<Map<String, dynamic>> collect(int id) =>
      walletCall('shopCollect', {'id': id});
}

/// Gönderilmeyi bekleyen kazanç (iyimser gösterilir, kimliği sunucuda bir kez
/// işlenir).
class _QueuedEarn {
  const _QueuedEarn(this.id, this.source, this.amount, this.granted, this.day);
  final String id, source, day;
  final int amount;

  /// İstemcinin iyimser tahmini (sınırlardan sonra).
  final int granted;

  Map<String, Object> toJson() => {
        'id': id,
        'source': source,
        'amount': amount,
        'granted': granted,
        'day': day,
      };

  static _QueuedEarn? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], s = j['source'], a = j['amount'], g = j['granted'];
    if (id is! String || s is! String || a is! num || g is! num) return null;
    return _QueuedEarn(
        id, s, a.toInt(), g.toInt(), (j['day'] as String?) ?? '');
  }
}

class WalletStore with WidgetsBindingObserver implements WalletApi {
  WalletStore._({
    WalletTransport? transport,
    SharedPreferences? prefs,
    int Function()? now,
    String Function()? newId,
  })  : _transport = transport ?? const _BridgeWalletTransport(),
        _clock = now ?? (() => DateTime.now().millisecondsSinceEpoch),
        _newId = newId ?? _randomId {
    if (prefs != null) {
      _prefs = prefs;
      _hydrate(prefs);
      _loaded = true;
    }
  }

  /// Testler için yalıtılmış örnek.
  @visibleForTesting
  factory WalletStore.forTesting({
    required WalletTransport transport,
    SharedPreferences? prefs,
    int Function()? now,
    String Function()? newId,
  }) =>
      WalletStore._(transport: transport, prefs: prefs, now: now, newId: newId);

  static final WalletStore instance = WalletStore._();

  static const _kKey = 'wallet_v1';
  static const retryDelay = Duration(seconds: 20);

  final WalletTransport _transport;
  final int Function() _clock;
  final String Function() _newId;

  final _gold = ValueNotifier<int>(0);
  final _today = ValueNotifier<int>(0);
  final _inv = ValueNotifier<List<InventoryItem>>(const []);
  final _history = ValueNotifier<List<WalletEntry>>(const []);

  // Sunucunun son bildirdiği değerler; ekrandaki = bunlar + kuyruktakiler.
  int _srvGold = 0, _srvToday = 0;

  /// Her yerel değişiklikte artar: ondan önce başlamış bir çekmenin eski
  /// yanıtı yeni durumu ezmesin.
  int _epoch = 0;
  String _day = '', _dailyDay = '';
  final _queue = <_QueuedEarn>[];

  SharedPreferences? _prefs;
  bool _loaded = false, _observing = false, _disposed = false;
  Future<void>? _loading, _flushing, _refreshing;
  Future<void> _writeChain = Future.value();
  Timer? _retry;

  @override
  ValueListenable<int> get gold => _touch(_gold);
  @override
  ValueListenable<int> get earnedToday => _touch(_today);
  @override
  ValueListenable<List<InventoryItem>> get inventory => _touch(_inv);
  @override
  ValueListenable<List<WalletEntry>> get history => _touch(_history);

  // İlk erişimde önbelleği yükler ve uygulama öne gelince yenilemeyi kurar.
  ValueListenable<T> _touch<T>(ValueListenable<T> v) {
    if (!_loaded && _loading == null && !_disposed) unawaited(_ensureLoaded());
    _observe();
    return v;
  }

  @visibleForTesting
  int get queuedCount => _queue.length;

  static String _randomId() {
    final r = Random.secure();
    final tail = List.generate(10, (_) => r.nextInt(36).toRadixString(36));
    return 'e${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}'
        '${tail.join()}';
  }

  /// Türkiye günü (UTC+3 sabit), sunucuyla aynı gün sınırı.
  String _dayOf(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true)
        .add(const Duration(hours: 3));
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  int get _queuedGold => _queue.fold(0, (a, q) => a + q.granted);

  int get _queuedToday => _queue
      .where((q) => q.source != 'daily' && q.day == _day)
      .fold(0, (a, q) => a + q.granted);

  void _publish() {
    if (_disposed) return;
    _gold.value = _srvGold + _queuedGold;
    _today.value = _srvToday + _queuedToday;
  }

  /// Gün değiştiyse günlük sayaçları sıfırlar.
  void _rollover() {
    final d = _dayOf(_clock());
    if (d == _day) return;
    _day = d;
    _srvToday = 0;
    _publish();
  }

  void _observe() {
    if (_observing || _disposed) return;
    try {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    } catch (_) {
      // Saf birim testlerinde WidgetsBinding kurulu olmayabilir.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(refresh());
  }

  @visibleForTesting
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    if (_observing) {
      _observing = false;
      try {
        WidgetsBinding.instance.removeObserver(this);
      } catch (_) {}
    }
  }

  // ── Önbellek ──

  Future<void> _ensureLoaded() {
    if (_loaded || _disposed) return Future.value();
    return _loading ??= () async {
      try {
        _prefs ??= await SharedPreferences.getInstance()
            .timeout(const Duration(seconds: 3));
      } catch (_) {
        _prefs = null;
      }
      final p = _prefs;
      if (p != null && !_disposed) _hydrate(p);
    }()
        .whenComplete(() {
      _loaded = true;
      _loading = null;
    });
  }

  void _hydrate(SharedPreferences p) {
    final raw = p.getString(_kKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final m = jsonDecode(raw);
      if (m is! Map) return;
      LandStore.instance.merge(m['lands']);
      _srvGold = (m['gold'] as num?)?.toInt() ?? 0;
      _srvToday = (m['today'] as num?)?.toInt() ?? 0;
      _day = (m['day'] as String?) ?? '';
      _dailyDay = (m['dailyDay'] as String?) ?? '';
      _queue
        ..clear()
        ..addAll([
          for (final j in (m['queue'] as List? ?? const []))
            if (_QueuedEarn.fromJson(j) case final q?) q
        ]);
      _inv.value = [
        for (final j in (m['inventory'] as List? ?? const []))
          if (_itemFromJson(j) case final i?) i
      ];
      _history.value = [
        for (final j in (m['history'] as List? ?? const []))
          if (j is Map)
            WalletEntry(
                (j['delta'] as num?)?.toInt() ?? 0,
                (j['reason'] as String?) ?? '',
                (j['player'] as num?)?.toInt() ?? 0,
                (j['at'] as num?)?.toInt() ?? 0)
      ];
      _rollover();
      _publish();
    } catch (_) {}
  }

  Future<void> _persist() {
    final p = _prefs;
    if (p == null || _disposed) return Future.value();
    final payload = jsonEncode({
      'gold': _srvGold,
      'lands': LandStore.instance.owned.value.toList(),
      'today': _srvToday,
      'day': _day,
      'dailyDay': _dailyDay,
      'queue': [for (final q in _queue) q.toJson()],
      'inventory': [for (final i in _inv.value) _itemToJson(i)],
      'history': [
        for (final h in _history.value)
          {'delta': h.delta, 'reason': h.reason, 'player': h.player, 'at': h.at}
      ],
    });
    // Yazımları sıraya al: eski yazım yenisinin üstüne binmesin.
    return _writeChain = _writeChain.then((_) async {
      try {
        await p.setString(_kKey, payload);
      } catch (_) {}
    });
  }

  static Map<String, Object?> _itemToJson(InventoryItem i) => {
        'id': i.id,
        'kind': i.kind,
        'variant': i.variant,
        'price': i.price,
        'bought_by': i.boughtBy,
        'at': i.at,
        'placed_uid': i.placedUid,
        'stash_dir': i.stashDir,
        'level': i.level,
        'upgrade_until': i.upgradeUntil,
        'upgrade_by': i.upgradeBy,
        'collected_at': i.collectedAt,
        if (i.free) 'free': true,
        if (i.sapling) 'sapling': true,
      };

  static InventoryItem? _itemFromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], kind = j['kind'];
    if (id is! num || kind is! String) return null;
    // Üreten köy eşyası da yükseltilmeden önce sahiplenilmeli.
    // Ekran, henüz sahiplenilmemiş kayıtları negatif kimlikten tanır.
    final uid = j['placed_uid'] as String?;
    final village =
        uid != null && !uid.startsWith('shop-') && j['collected_at'] != null;
    return InventoryItem(
      id: village ? -id.toInt().abs() : id.toInt(),
      kind: kind,
      variant: (j['variant'] as num?)?.toInt() ?? 0,
      price: (j['price'] as num?)?.toInt() ?? 0,
      boughtBy: (j['bought_by'] as num?)?.toInt() ?? 0,
      at: (j['at'] as num?)?.toInt() ?? 0,
      placedUid: uid,
      stashDir: (j['stash_dir'] as num?)?.toInt() ?? 0,
      level: (j['level'] as num?)?.toInt() ?? 1,
      upgradeUntil: (j['upgrade_until'] as num?)?.toInt(),
      upgradeBy: (j['upgrade_by'] as num?)?.toInt(),
      collectedAt: (j['collected_at'] as num?)?.toInt(),
      free: j['free'] == true || j['free'] == 1,
      sapling: j['sapling'] == true,
    );
  }

  static bool _failed(Map<String, dynamic> r) =>
      r['connected'] == false || r['error'] != null;

  static bool _permanent(Map<String, dynamic> r) =>
      r['error'] != null && r['status'] == 400;

  // ── Kazanç ──

  @override
  Future<int> earn(EarnSource source, int amount) async {
    try {
      await _ensureLoaded();
      _rollover();
      final isDaily = source == EarnSource.daily;
      if (isDaily && _dailyDay == _day) return 0;
      final room =
          isDaily ? kEarnMaxPerEvent[source]! : kEarnDailyCap - _today.value;
      final got = amount.clamp(0, room.clamp(0, kEarnMaxPerEvent[source]!));
      if (got <= 0) return 0;
      if (isDaily) _dailyDay = _day;
      _queue.add(_QueuedEarn(_newId(), source.name, got, got, _day));
      _publish();
      await _persist();
      unawaited(_flush());
      return got;
    } catch (_) {
      return 0;
    }
  }

  /// Kuyruğu sırayla gönderir; ağ yoksa bekler (sonraki yenileme/yeniden dene).
  Future<void> _flush() => _flushing ??= _drain().whenComplete(() {
        _flushing = null;
      });

  Future<void> _drain() async {
    _retry?.cancel();
    _retry = null;
    while (!_disposed && _queue.isNotEmpty) {
      final q = _queue.first;
      Map<String, dynamic> r;
      try {
        r = await _transport.earn(q.source, q.amount, q.id);
      } catch (_) {
        r = const {'error': 'Bağlantı kurulamadı.'};
      }
      if (_disposed) return;
      if (r['connected'] == false) return; // giriş yok: yerelde kalır
      if (_failed(r)) {
        if (_permanent(r)) {
          _queue.removeAt(0); // geçersiz istek kuyruğu tıkamasın
          _publish();
          await _persist();
          continue;
        }
        if (r['status'] != 401 && r['status'] != 403) {
          _retry = Timer(retryDelay, () => unawaited(_flush()));
        }
        return;
      }
      _queue.removeAt(0);
      final g = (r['gold'] as num?)?.toInt();
      final t = (r['earned_today'] as num?)?.toInt();
      if (g != null) {
        _epoch++;
        _srvGold = g;
      }
      if (t != null && q.day == _day) _srvToday = t;
      _publish();
      await _persist();
    }
  }

  // ── Market, çanta ──

  /// Çevrimiçi işlem öncesi bekleyen kazançları gönderir (bakiye güncel olsun).
  Future<void> _prepare() async {
    await _ensureLoaded();
    _rollover();
    await _flush();
  }

  void _applyGold(Map<String, dynamic> r) {
    _epoch++;
    final g = (r['gold'] as num?)?.toInt();
    if (g != null) _srvGold = g;
    _publish();
  }

  /// Bakiyeyi ya da çantayı değiştiren her yanıtta artar ([noteServerGold]
  /// çağıran, isteği uçarken araya giren işlemi bununla görür).
  int get revision => _epoch;

  /// Çiftlik gibi başka uçlardan gelen güncel bakiyeyi işler (geçmişe
  /// yazmaz; kazancı geçmişe işlemek için [noteServerGain]).
  void noteServerGold(Map<String, dynamic> r) => _applyGold(r);

  /// Bahçeden gelen sunucu kazancını (engel temizleme) bakiyeye ve geçmişe
  /// işler; [r] sunucunun `gold` alanını taşır.
  Future<void> noteServerGain(
      Map<String, dynamic> r, int amount, String reason) async {
    await _ensureLoaded();
    _applyGold(r);
    _addHistory(amount, reason);
    await _persist();
  }

  /// Kesme/temizleme yanıtını ([GardenSync.cut]) işler: altın, geçmiş, silinen
  /// market eşyası ([uid]) ve çantaya gelen fidan.
  Future<void> noteCut(String uid, Map<String, dynamic> r) async {
    await _ensureLoaded();
    _epoch++;
    final sapling = _itemFromJson(r['sapling']);
    _inv.value = [
      for (final i in _inv.value)
        if (i.placedUid != uid && i.id != sapling?.id) i,
      if (sapling != null) sapling,
    ];
    _applyGold(r);
    final spent = (r['spent'] as num?)?.toInt() ?? 0;
    if (spent > 0) _addHistory(-spent, 'cut:${r['kind']}');
    await _persist();
  }

  /// Marangozda odun ve altınla [kind] yapar; eşya çantaya girer. (eşya, hata).
  Future<(InventoryItem?, String?)> craft(String kind) async {
    try {
      await _prepare();
      final r = await _transport.craft(kind);
      if (r['connected'] == false) return (null, 'Bağlantı yok.');
      if (r['error'] != null) {
        // Yanıt yolda kaybolduysa eşya yapılmış olabilir: çanta doğruyu göstersin.
        unawaited(refresh());
        return (null, '${r['error']}');
      }
      final item = _itemFromJson(r['item']);
      if (item == null) return (null, 'Yapılamadı. Tekrar dene.');
      _epoch++;
      _addItems([item]);
      _applyGold(r);
      final spent = (r['spent'] as num?)?.toInt() ?? 0;
      if (spent > 0) _addHistory(-spent, 'craft:$kind');
      await _persist();
      return (item, null);
    } catch (_) {
      return (null, 'Bağlantı yok.');
    }
  }

  /// Yanıt yoldayken bitmiş bir tazeleme eşyayı zaten getirmiş olabilir.
  void _addItems(List<InventoryItem> items) {
    final ids = {for (final i in items) i.id};
    _inv.value = [
      for (final i in _inv.value)
        if (!ids.contains(i.id)) i,
      ...items,
    ];
  }

  void _addHistory(int delta, String reason) {
    _history.value = [
      WalletEntry(delta, reason, 0, _clock()),
      ..._history.value.take(29),
    ];
  }

  @override
  Future<bool> buy(ShopItem item, {int variant = 0, int count = 1}) async {
    if (count < 1) return false;
    try {
      await _prepare();
      final v = item.variant ?? variant;
      final r = await _transport.buy(item.kind, v, count: count);
      if (_failed(r)) return false;
      final bought = [
        for (final j in (r['items'] as List?) ?? [r['item']])
          if (_itemFromJson(j) case final i?) i
      ];
      if (bought.isEmpty) return false;
      _epoch++;
      _addItems(bought);
      _applyGold(r);
      _addHistory(-bought.fold<int>(0, (a, i) => a + i.price),
          'buy:${bought.first.kind}');
      await _persist();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> sell(int inventoryId) async {
    try {
      await _prepare();
      final it = _inv.value.where((i) => i.id == inventoryId).firstOrNull;
      if (it == null || it.placed) return false;
      final r = await _transport.sell(inventoryId);
      if (_failed(r)) return false;
      _epoch++;
      _inv.value = [
        for (final i in _inv.value)
          if (i.id != inventoryId) i
      ];
      _applyGold(r);
      _addHistory(
          (r['refund'] as num?)?.toInt() ?? it.sellBack, 'sell:${it.kind}');
      await _persist();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> upgrade(int inventoryId, {InventoryItem? expected}) =>
      _levelOp(inventoryId, _transport.upgrade, 'upgrade', expected);

  @override
  Future<String?> rush(int inventoryId, {InventoryItem? expected}) =>
      _levelOp(inventoryId, _transport.rush, 'rush', expected);

  @override
  Future<(int, String?)> collect(int inventoryId) async {
    try {
      await _ensureLoaded();
      final it = _inv.value.where((i) => i.id == inventoryId).firstOrNull;
      if (it == null) return (0, 'Eşya bulunamadı.');
      final r = await _transport.collect(inventoryId.abs());
      if (r['connected'] == false) {
        return (0, 'Bağlantı yok. İnternet bağlantını kontrol et.');
      }
      if (r['error'] != null) {
        // Partner az önce toplamış olabilir: eski baloncuk takılı kalmasın.
        unawaited(refresh());
        return (0, '${r['error']}');
      }
      final next = _itemFromJson(r['item']);
      if (next != null) {
        _epoch++;
        _inv.value = [
          for (final i in _inv.value) i.id == inventoryId ? next : i
        ];
      }
      _applyGold(r);
      final amount = (r['amount'] as num?)?.toInt() ?? 0;
      if (amount > 0) _addHistory(amount, 'collect:${it.kind}');
      await _persist();
      return (amount, null);
    } catch (_) {
      return (0, 'Bağlantı yok. İnternet bağlantını kontrol et.');
    }
  }

  Future<String?> _levelOp(
      int id,
      Future<Map<String, dynamic>> Function(int, InventoryItem) call,
      String reason,
      InventoryItem? expected) async {
    try {
      // Bekleyen kazançlar önce gönderilir: bakiyede görünen altın sunucuda
      // da olsun (yoksa "Yeterli altın yok" çıkabilirdi).
      await _prepare();
      final it = _inv.value.where((i) => i.id == id).firstOrNull;
      if (it == null) return 'Eşya bulunamadı.';
      final r = await call(id, expected ?? it);
      if (r['connected'] == false) {
        return 'Bağlantı yok. İnternet bağlantını kontrol et.';
      }
      if (r['error'] != null) {
        // Partner aynı eşyayı az önce yükseltmiş/hızlandırmış olabilir.
        unawaited(refresh());
        return '${r['error']}';
      }
      final next = _itemFromJson(r['item']);
      if (next != null) {
        _epoch++;
        _inv.value = [for (final i in _inv.value) i.id == id ? next : i];
      }
      _applyGold(r);
      final cost = (r['cost'] as num?)?.toInt() ?? 0;
      if (cost > 0) _addHistory(-cost, '$reason:${it.kind}');
      await _persist();
      return null;
    } catch (_) {
      return 'Bağlantı yok. İnternet bağlantını kontrol et.';
    }
  }

  @override
  Future<bool> place(int inventoryId, int x, int y, {int dir = 0}) async {
    try {
      await _ensureLoaded();
      final it = _inv.value.where((i) => i.id == inventoryId).firstOrNull;
      if (it == null || it.placed) return false;
      final r = await _transport.place(inventoryId, x, y, dir: dir);
      if (_failed(r)) return false;
      // Sunucu üreticinin birikimini yerleştirme anından başlatır.
      final at = (r['at'] as num?)?.toInt();
      _epoch++;
      _inv.value = [
        for (final i in _inv.value)
          i.id == inventoryId
              ? i.copyWith(
                  placedUid: 'shop-$inventoryId',
                  stashDir: 0,
                  collectedAt: at ?? i.collectedAt)
              : i
      ];
      await _persist();
      await GardenSync.instance.refreshAfterWrite();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Köyle gelen eşyayı envantere alır; aynı yerde bedava bir market eşyası
  /// olur. Başarıda yeni uid (`shop-ID`), değilse (null, neden).
  Future<(String?, String?)> adopt(
      String uid, String kind, int variant, int x, int y,
      {int dir = 0}) async {
    try {
      await _ensureLoaded();
      final r = await _transport.adopt(uid, kind, variant, x, y, dir: dir);
      if (r['connected'] == false) {
        return (null, 'Bağlantı yok. İnternet bağlantını kontrol et.');
      }
      if (r['error'] != null) {
        unawaited(GardenSync.instance.refresh());
        return (null, '${r['error']}');
      }
      final next = _itemFromJson(r['item']);
      final newUid = r['uid'] as String?;
      if (next == null || newUid == null) return (null, 'Eşya alınamadı.');
      _epoch++;
      _inv.value = [
        ..._inv.value.where((i) => i.id != next.id && i.placedUid != uid),
        next
      ];
      _applyGold(r);
      await _persist();
      // Yeni eşya köy kopyasıyla aynı anda yer değiştirir; ardından çekme.
      GardenSync.instance.markAdopted(uid,
          shop: GardenMove(newUid, x, y, (r['at'] as num?)?.toInt() ?? 0,
              kind: next.kind, variant: next.variant, dir: dir));
      unawaited(GardenSync.instance.refresh());
      return (newUid, null);
    } catch (_) {
      return (null, 'Eşya alınamadı.');
    }
  }

  @override
  Future<bool> stash(String uid) async {
    try {
      await _ensureLoaded();
      final r = await _transport.stash(uid);
      if (_failed(r)) return false;
      _epoch++;
      _inv.value = [
        for (final i in _inv.value)
          i.placedUid == uid
              ? i.copyWith(
                  placedUid: null,
                  stashDir: (r['stash_dir'] as num?)?.toInt() ?? 0)
              : i
      ];
      await _persist();
      await GardenSync.instance.refreshAfterWrite();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> refresh() {
    if (_disposed) return Future.value();
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<void> _doRefresh() async {
    try {
      await _ensureLoaded();
      _rollover();
      await _flush();
      // Çekme sürerken bir alış/yükseltme yanıtı gelirse eski yanıt atılır,
      // yeniden çekilir.
      Map<String, dynamic> r;
      for (var attempt = 0;; attempt++) {
        final epoch = _epoch;
        r = await _transport.get();
        if (_disposed || _failed(r)) return;
        if (epoch == _epoch) break;
        if (attempt >= 2) return;
      }
      LandStore.instance.merge(r['lands']);
      _srvGold = (r['gold'] as num?)?.toInt() ?? _srvGold;
      _srvToday = (r['earned_today'] as num?)?.toInt() ?? _srvToday;
      _inv.value = [
        for (final j in (r['inventory'] as List? ?? const []))
          if (_itemFromJson(j) case final i?) i
      ];
      _history.value = [
        for (final j in (r['history'] as List? ?? const []))
          if (j is Map)
            WalletEntry(
                (j['delta'] as num?)?.toInt() ?? 0,
                (j['reason'] as String?) ?? '',
                (j['player'] as num?)?.toInt() ?? 0,
                (j['at'] as num?)?.toInt() ?? 0)
      ];
      _publish();
      await _persist();
    } catch (_) {}
  }
}
