import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' show listEquals, mapEquals, setEquals;
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/social_bridge.dart';
import 'garden_growth.dart';
import 'garden_obstacles.dart';
import 'garden_items.dart';

/// Sunucu iletişim katmanı (testlerde sahte taşıyıcı verilebilir).
abstract class GardenTransport {
  Future<Map<String, dynamic>> fetch({int? rev});
  Future<Map<String, dynamic>> saveMove(GardenMove move);
  Future<Map<String, dynamic>> reset();

  /// Bitkiyi sular (iki oyuncu da sulayabilir). Varsayılan: çevrimdışı.
  Future<Map<String, dynamic>> water(String uid) async =>
      const {'connected': false};

  /// Engel isteği: [op] 'spawn' ya da 'clear'. Varsayılan: çevrimdışı.
  /// Ağaç keser ya da fazlalığı temizler (`/garden/cut`, garden_wood.dart).
  Future<Map<String, dynamic>> cut(String uid) async =>
      const {'connected': false};

  Future<Map<String, dynamic>> obstacle(
          String op, Map<String, Object> body) async =>
      const {'connected': false};
}

/// Bahçedeki market eşyası: `shop-ID` uid'li taşımanın türü ve varyantı
/// (GardenMove bunları taşımaz; sunucu GET /garden'da verir).
@immutable
class GardenShopPiece {
  const GardenShopPiece(this.uid, this.kind, this.variant);
  final String uid, kind;
  final int variant;

  Map<String, Object> toJson() =>
      {'uid': uid, 'kind': kind, 'variant': variant};

  @override
  bool operator ==(Object other) =>
      other is GardenShopPiece &&
      other.uid == uid &&
      other.kind == kind &&
      other.variant == variant;

  @override
  int get hashCode => Object.hash(uid, kind, variant);
}

PlantState? _plantFromJson(Object? j) {
  if (j is! Map) return null;
  final uid = j['uid'], kind = j['kind'], at = j['planted_at'];
  final w = j['waterings'];
  if (uid is! String || kind is! String || at is! num || w is! List) {
    return null;
  }
  return PlantState(uid, kind, at.toInt(), [
    for (final x in w)
      if (x is num) x.toInt()
  ]);
}

Map<String, Object> _plantToJson(PlantState p) => {
      'uid': p.uid,
      'kind': p.kind,
      'planted_at': p.plantedAt,
      'waterings': p.waterings,
    };

bool _samePlants(Map<String, PlantState> a, Map<String, PlantState> b) {
  if (a.length != b.length) return false;
  for (final e in a.entries) {
    final o = b[e.key];
    if (o == null ||
        o.kind != e.value.kind ||
        o.plantedAt != e.value.plantedAt ||
        o.waterings.length != e.value.waterings.length) {
      return false;
    }
    for (var i = 0; i < o.waterings.length; i++) {
      if (o.waterings[i] != e.value.waterings[i]) return false;
    }
  }
  return true;
}

class _BridgeGardenTransport implements GardenTransport {
  const _BridgeGardenTransport();

  @override
  Future<Map<String, dynamic>> fetch({int? rev}) => gardenFetch(rev: rev);

  @override
  Future<Map<String, dynamic>> saveMove(GardenMove move) =>
      gardenSaveMove(move.toJson());

  @override
  Future<Map<String, dynamic>> reset() => gardenReset();

  @override
  Future<Map<String, dynamic>> water(String uid) =>
      walletCall('gardenWater', {'uid': uid});

  @override
  Future<Map<String, dynamic>> cut(String uid) =>
      walletCall('gardenCut', {'uid': uid});
  @override
  Future<Map<String, dynamic>> obstacle(String op, Map<String, Object> body) =>
      walletCall(
          op == 'clear' ? 'gardenObstacleClear' : 'gardenObstacleSpawn', body);
}

enum _RefreshOutcome { ok, disconnected, transientError, forbidden }

/// İki oyuncunun ortak bahçe yerleşimi:
/// - Son bilinen taşımaları [SharedPreferences]'ta önbellekler (anında ve
///   çevrimdışı açılış).
/// - [save] değişikliği yerelde anında uygular ve bildirir; ağ başarısızsa
///   kalıcı bekleyen kuyruğa alır ve artan gecikmeyle, sonraki yenilemede ya da
///   uygulama öne gelince yeniden dener.
/// - [refresh] `?rev=N` ile ucuz yoklama yapar, eşya başına son yazan kazanır
///   (`at`) kuralıyla birleştirir ve `reset_at` öncesini atar.
/// - [startPolling] ekran açık ve sayfa görünürken düzenli çeker; arka planda
///   durur, öne gelince hemen yeniler ve hatalarda geri çekilir.
class GardenSync with WidgetsBindingObserver implements GardenSyncApi {
  GardenSync._({
    GardenTransport? transport,
    SharedPreferences? prefs,
    Future<SharedPreferences?> Function()? prefsProvider,
    bool Function()? isPageVisible,
    void Function() Function(void Function(bool))? listenVisibility,
  })  : _transport = transport ?? const _BridgeGardenTransport(),
        _prefsProvider = prefsProvider ?? _defaultPrefs,
        _isPageVisible = isPageVisible ?? socialPageVisible,
        _listenVisibility = listenVisibility ?? socialListenVisibility {
    if (prefs != null) {
      _prefs = prefs;
      _hydrateFromPrefs(prefs);
      _loaded = true;
    }
  }

  /// Testler için yalıtılmış örnek oluşturur.
  @visibleForTesting
  factory GardenSync.forTesting({
    required GardenTransport transport,
    SharedPreferences? prefs,
    Future<SharedPreferences?> Function()? prefsProvider,
    bool Function()? isPageVisible,
    void Function() Function(void Function(bool))? listenVisibility,
  }) =>
      GardenSync._(
        transport: transport,
        prefs: prefs,
        prefsProvider: prefsProvider,
        isPageVisible: isPageVisible,
        listenVisibility: listenVisibility,
      );

  static final GardenSync instance = GardenSync._();

  static const _kStorageKey = 'garden_sync_v1';

  /// `wrangler.jsonc` `REQUEST_LIMIT` 120 istek / 60 sn (IP başına). 9 saniyelik
  /// aralıkla iki telefon aynı ağda bile dakikada ~13 istekte kalır.
  static const pollInterval = Duration(seconds: 9);
  static const pollMaxInterval = Duration(seconds: 60);
  static const retryBaseDelay = Duration(seconds: 2);
  static const retryMaxDelay = Duration(seconds: 60);

  final GardenTransport _transport;
  final Future<SharedPreferences?> Function() _prefsProvider;
  final bool Function() _isPageVisible;
  final void Function() Function(void Function(bool)) _listenVisibility;

  final _moves = <String, GardenMove>{};
  final _pending = <String, GardenMove>{};
  var _pieces = <String, GardenShopPiece>{};
  var _plants = <String, PlantState>{};
  var _obstacles = <GardenObstacle>[];
  var _adopted = <String>{};
  final _changes = ValueNotifier<int>(0);

  SharedPreferences? _prefs;
  bool _loaded = false;
  bool _resetBeforeLoad = false;
  bool _disposed = false;
  Future<void>? _loading;
  Future<void> _writeChain = Future.value();

  int? _rev;
  int _resetAt = 0;
  int _epoch = 0;

  /// Sunucunun onayladığı yerel sonuçlar (kesme, sahiplenme, sulama…). Ondan
  /// önce başlamış bir çekmenin eski yanıtı sonucu geri almasın.
  int _writes = 0;

  /// Son çekme başlarken [_writes].
  int _fetchedWrites = 0;

  Future<bool>? _refreshing;
  Future<void>? _flushing;
  _RefreshOutcome _lastRefreshOutcome = _RefreshOutcome.ok;

  bool _polling = false;
  bool _pageVisible = true;
  bool _appResumed = true;
  bool _observingLifecycle = false;
  void Function()? _unsubVisibility;

  Timer? _pollTimer;
  Timer? _retryTimer;
  int _pollFailures = 0;
  int _retryFailures = 0;

  static Future<SharedPreferences?> _defaultPrefs() async {
    try {
      // Eklenti yanıt vermezse uygulamayı kilitleme (ProgressService ile aynı).
      return await SharedPreferences.getInstance()
          .timeout(const Duration(seconds: 3));
    } catch (_) {
      return null;
    }
  }

  bool get _isVisible => _pageVisible && _appResumed;

  @visibleForTesting
  int get pendingCount => _pending.length;

  /// Sunucudaki bahçe sürümü (her taşıma, yükseltme, sulamada artar).
  int? get rev => _rev;

  @visibleForTesting
  int get resetAt => _resetAt;

  @visibleForTesting
  bool get isPolling => _polling;

  @visibleForTesting
  Future<void> ensureLoaded() => _ensureLoaded();

  @override
  Map<String, GardenMove> get moves {
    if (!_loaded && _loading == null && !_disposed) {
      unawaited(_ensureLoaded());
    }
    return Map.unmodifiable(_moves);
  }

  @override
  Listenable get changes => _changes;

  /// Bahçedeki market eşyalarının türü ve varyantı (uid -> parça). Köy
  /// eşyaları burada yoktur.
  Map<String, GardenShopPiece> get shopPieces {
    moves; // önbelleği yüklemeyi başlatır
    return Map.unmodifiable(_pieces);
  }

  /// Dikili bitkiler (uid -> durum); değişince [changes] haber verir.
  Map<String, PlantState> get plants {
    moves;
    return Map.unmodifiable(_plants);
  }

  /// Envantere sahiplenilmiş köy eşyaları (köydeki kopyaları gizlenir).
  Set<String> get adopted {
    moves;
    return Set.unmodifiable(_adopted);
  }

  /// Sahiplenme yanıtı gelince, çekmeyi beklemeden köy kopyasını gizler ve
  /// yeni market eşyasını ([shop]) aynı anda yerine koyar: eşya bir an bile
  /// kaybolmaz (eski bir çekme yanıtı beklenmez).
  void markAdopted(String uid, {GardenMove? shop}) {
    if (_adopted.contains(uid) && shop == null) return;
    _writes++;
    _adopted = {..._adopted, uid};
    if (shop != null && shop.kind != null) {
      _moves.putIfAbsent(shop.uid, () => shop);
      _pieces = {
        ..._pieces,
        shop.uid: GardenShopPiece(shop.uid, shop.kind!, shop.variant ?? 0),
      };
    }
    // Sonraki çekme tam olsun (sürüm farkı bu yerel kaydı atlamasın).
    _rev = null;
    _notify();
    unawaited(_persist());
  }

  /// Bahçedeki engeller (ot, taş…); değişince [changes] haber verir.
  List<GardenObstacle> get obstacles {
    moves;
    return List.unmodifiable(_obstacles);
  }

  /// Engeli temizler. Başarılıysa sunucu yanıtı (`gold`, `amount`), değilse
  /// `error` ya da `connected: false` taşıyan harita döner.
  Future<Map<String, dynamic>> clearObstacle(int id) async {
    if (_disposed) return const {'connected': false};
    try {
      final r = await _transport.obstacle('clear', {'id': id});
      if (_disposed || r['connected'] == false) return r;
      if (r['error'] == null || '${r['error']}'.contains('zaten')) {
        _writes++;
        _obstacles = [
          for (final o in _obstacles)
            if (o.id != id) o
        ];
        await _ensureLoaded();
        await _persist();
        _notify();
        _rev = null;
      }
      return r;
    } catch (_) {
      return const {'connected': false};
    }
  }

  /// Ağacı keser ya da fazlalığı temizler. Başarılıysa eşya hemen kaybolur ve
  /// sunucu yanıtı (`gold`, `spent`, `xp`, `wood`, `kind`, `sapling`) döner;
  /// değilse `error` ya da `connected: false`. Fidanı ve altını
  /// WalletStore.noteCut işler.
  Future<Map<String, dynamic>> cut(String uid) async {
    if (_disposed) return const {'connected': false};
    try {
      final r = await _transport.cut(uid);
      if (_disposed || r['connected'] == false || r['error'] != null) return r;
      _writes++;
      await _ensureLoaded();
      // Az önce taşınıp henüz gönderilmemiş yeri de artık geçersiz.
      _pending.remove(uid);
      if (uid.startsWith('obs-')) {
        _obstacles = [
          for (final o in _obstacles)
            if (o.uid != uid) o
        ];
      } else if (uid.startsWith('shop-')) {
        _moves.remove(uid);
        _pieces = {..._pieces}..remove(uid);
      } else {
        _adopted = {..._adopted, uid};
      }
      _rev = null;
      await _persist();
      _notify();
      return r;
    } catch (_) {
      return const {'connected': false};
    }
  }

  /// Boş bir yerde yeni engel önerir; sunucu sıklığı ve sayıyı denetler.
  /// Engel çıktıysa true.
  Future<bool> spawnObstacle(String kind, int variant, int x, int y) async {
    if (_disposed) return false;
    try {
      final r = await _transport.obstacle(
          'spawn', {'kind': kind, 'variant': variant, 'x': x, 'y': y});
      final o = GardenObstacle.fromJson(r);
      if (_disposed || r['error'] != null || o == null) return false;
      _writes++;
      if (!_obstacles.any((e) => e.id == o.id)) {
        _obstacles = [..._obstacles, o];
        await _ensureLoaded();
        await _persist();
        _notify();
      }
      _rev = null;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Bitkiyi sular; sunucu bekleme süresini ve tam boyu denetler. Sulama
  /// sayıldıysa true. Çevrimdışıysa false (hata fırlatmaz).
  Future<bool> water(String uid) async {
    if (_disposed) return false;
    try {
      final r = await _transport.water(uid);
      if (_disposed || r['connected'] == false || r['error'] != null) {
        return false;
      }
      _writes++;
      final plant = _plantFromJson(r['plant']);
      if (plant != null) {
        final cur = _plants[uid];
        if (cur == null || !_samePlants({uid: cur}, {uid: plant})) {
          _plants = {..._plants, uid: plant};
          await _ensureLoaded();
          await _persist();
          _notify();
        }
      }
      // Sunucu sürümü ilerledi: ilk fırsatta tam durum çek (öteki bitkiler).
      _rev = null;
      return r['watered'] == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> refresh() {
    if (_disposed) return Future.value(false);
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  /// Başka bir uçtan sunucuya yazıldıktan sonra (yerleştirme, çantaya alma)
  /// çeker: yazmadan önce başlamış bir çekmenin yanıtıyla yetinmez.
  Future<bool> refreshAfterWrite() async {
    final write = ++_writes;
    final changed = await refresh();
    return _disposed || _fetchedWrites >= write ? changed : refresh();
  }

  @override
  Future<void> save(GardenMove move) async {
    if (_disposed) return;
    if (move.at <= _resetAt) return;
    final existing = _moves[move.uid];
    if (existing != null && existing.at > move.at) return;
    final sameValue = existing != null &&
        existing.at == move.at &&
        existing.x == move.x &&
        existing.y == move.y &&
        existing.dir == move.dir;
    if (existing != null && existing.at == move.at && !sameValue) return;

    if (!sameValue) {
      _moves[move.uid] = move;
      _pending[move.uid] = move;
      _notify();
    } else if (!_pending.containsKey(move.uid)) {
      return;
    }

    await _ensureLoaded();
    if (_disposed) return;
    await _persist();
    _syncObservers();
    await _flushPending();
  }

  @override
  void startPolling() {
    if (_disposed || _polling) return;
    _polling = true;
    _pollFailures = 0;
    _pageVisible = _safePageVisible();
    _appResumed = _currentLifecycleResumed();
    _syncObservers();
    if (_isVisible) {
      unawaited(_pollCycle());
    }
  }

  @override
  void stopPolling() {
    if (!_polling) return;
    _polling = false;
    _pollTimer?.cancel();
    _pollTimer = null;
    _pollFailures = 0;
    _syncObservers();
  }

  @override
  Future<void> resetAll() async {
    if (_disposed) return;
    _epoch++;
    _resetBeforeLoad = true;
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryFailures = 0;
    _moves.clear();
    _pending.clear();
    _pieces = {};
    _obstacles = const [];
    _rev = null;
    _notify();
    await _ensureLoaded();
    if (_disposed) return;
    await _persist();
    _syncObservers();
    try {
      final r = await _transport.reset();
      if (_disposed) return;
      if (r['connected'] != false && r['error'] == null) {
        final serverRev = (r['rev'] as num?)?.toInt();
        final serverResetAt = (r['reset_at'] as num?)?.toInt();
        if (serverRev != null) _rev = serverRev;
        if (serverResetAt != null && serverResetAt > _resetAt) {
          _resetAt = serverResetAt;
          final before = _moves.length;
          _moves.removeWhere((_, m) => m.at <= _resetAt);
          _pending.removeWhere((_, m) => m.at <= _resetAt);
          if (_moves.length != before) _notify();
        }
        _obstacles = const [];
        await _persist();
      }
    } catch (_) {
      // Hata fırlatmaz; yerel yerleşim zaten sıfırlandı.
    }
  }

  /// Test sonunda zamanlayıcıları ve dinleyicileri temizler.
  @visibleForTesting
  void dispose() {
    _disposed = true;
    _polling = false;
    _pollTimer?.cancel();
    _pollTimer = null;
    _retryTimer?.cancel();
    _retryTimer = null;
    _detachObservers();
  }

  Future<void> _ensureLoaded() {
    if (_loaded || _disposed) return Future.value();
    return _loading ??= _loadFromPrefs().whenComplete(() {
      _loaded = true;
      _loading = null;
    });
  }

  Future<void> _loadFromPrefs() async {
    try {
      _prefs ??= await _prefsProvider();
    } catch (_) {
      _prefs = null;
    }
    final p = _prefs;
    if (p == null || _disposed || _resetBeforeLoad) return;
    if (_hydrateFromPrefs(p)) _notify();
  }

  /// Önbellekten okur ve bellekteki olası yeni taşımalarla LWW birleştirir.
  bool _hydrateFromPrefs(SharedPreferences p) {
    final raw = p.getString(_kStorageKey);
    if (raw == null || raw.isEmpty) return false;
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return false;
      final cachedResetAt = (map['resetAt'] as num?)?.toInt() ?? 0;
      if (cachedResetAt > _resetAt) _resetAt = cachedResetAt;
      final cachedRev = (map['rev'] as num?)?.toInt();
      if (_rev == null && cachedRev != null && cachedRev >= 0) {
        _rev = cachedRev;
      }

      var changed = false;
      final beforeLen = _moves.length;
      _moves.removeWhere((_, m) => m.at <= _resetAt);
      _pending.removeWhere((_, m) => m.at <= _resetAt);
      if (_moves.length != beforeLen) changed = true;

      for (final item in (map['moves'] as List? ?? const [])) {
        final m = GardenMove.fromJson(item);
        if (m == null || m.at <= _resetAt) continue;
        final cur = _moves[m.uid];
        if (cur == null || m.at > cur.at) {
          _moves[m.uid] = m;
          changed = true;
        }
      }
      for (final item in (map['pending'] as List? ?? const [])) {
        final m = GardenMove.fromJson(item);
        if (m == null || m.at <= _resetAt) continue;
        final curMove = _moves[m.uid];
        if (curMove == null || m.at > curMove.at) {
          _moves[m.uid] = m;
          changed = true;
        }
        final curPend = _pending[m.uid];
        if ((curPend == null || m.at > curPend.at) &&
            (_moves[m.uid]?.at ?? 0) <= m.at) {
          _pending[m.uid] = m;
        }
      }
      if (_pieces.isEmpty && _plants.isEmpty) {
        for (final j in (map['pieces'] as List? ?? const [])) {
          if (j is Map && j['uid'] is String && j['kind'] is String) {
            _pieces[j['uid'] as String] = GardenShopPiece(j['uid'] as String,
                j['kind'] as String, (j['variant'] as num?)?.toInt() ?? 0);
            changed = true;
          }
        }
        for (final j in (map['plants'] as List? ?? const [])) {
          final pl = _plantFromJson(j);
          if (pl != null) {
            _plants[pl.uid] = pl;
            changed = true;
          }
        }
        _obstacles = [
          for (final j in (map['obstacles'] as List? ?? const []))
            if (GardenObstacle.fromJson(j) case final o?) o
        ];
        if (_obstacles.isNotEmpty) changed = true;
        _adopted = {
          for (final u in (map['adopted'] as List? ?? const []))
            if (u is String) u
        };
        if (_adopted.isNotEmpty) changed = true;
      }
      if (_pending.isNotEmpty) _syncObservers();
      return changed;
    } catch (_) {
      return false;
    }
  }

  Future<void> _persist() {
    final p = _prefs;
    if (p == null || _disposed) return Future.value();
    final payload = jsonEncode({
      if (_rev != null) 'rev': _rev,
      'resetAt': _resetAt,
      'moves': [for (final m in _moves.values) m.toJson()],
      'pending': [for (final m in _pending.values) m.toJson()],
      'pieces': [for (final p in _pieces.values) p.toJson()],
      'plants': [for (final p in _plants.values) _plantToJson(p)],
      'obstacles': [
        for (final o in _obstacles)
          {'id': o.id, 'kind': o.kind, 'variant': o.variant, 'x': o.x, 'y': o.y}
      ],
      if (_adopted.isNotEmpty) 'adopted': _adopted.toList(),
    });
    // Yazımları sıraya al: eski asenkron yazım yenisinin üstüne binmesin.
    return _writeChain = _writeChain.then((_) async {
      try {
        await p.setString(_kStorageKey, payload);
      } catch (_) {}
    });
  }

  Future<bool> _doRefresh() async {
    try {
      await _ensureLoaded();
      if (_disposed) return false;
      final myEpoch = _epoch;
      Map<String, dynamic> r;
      for (var attempt = 0;; attempt++) {
        final writes = _fetchedWrites = _writes;
        r = await _transport.fetch(rev: _rev);
        if (_disposed || myEpoch != _epoch) return false;
        if (writes == _writes ||
            r['connected'] == false ||
            r['error'] != null) {
          break;
        }
        // Yanıt eskidi; yeniden çek. Olmazsa sıradaki yoklama çeker.
        if (attempt >= 2) return false;
      }

      if (r['connected'] == false) {
        _lastRefreshOutcome = _RefreshOutcome.disconnected;
        return false;
      }
      if (r['error'] != null) {
        final status = r['status'];
        _lastRefreshOutcome =
            (status is int && (status == 401 || status == 403))
                ? _RefreshOutcome.forbidden
                : _RefreshOutcome.transientError;
        return false;
      }

      _lastRefreshOutcome = _RefreshOutcome.ok;
      var changed = false;
      if (r['same'] == true) {
        final serverRev = (r['rev'] as num?)?.toInt();
        if (serverRev != null && serverRev != _rev) {
          _rev = serverRev;
          await _persist();
        }
      } else if (r['moves'] is List) {
        changed = await _mergeServerState(r);
      }

      if (_pending.isNotEmpty && !_disposed && myEpoch == _epoch) {
        await _flushPending();
      }
      return changed;
    } catch (_) {
      _lastRefreshOutcome = _RefreshOutcome.transientError;
      return false;
    }
  }

  Future<bool> _mergeServerState(Map<String, dynamic> r) async {
    final serverRev = (r['rev'] as num?)?.toInt();
    final serverResetAt = (r['reset_at'] as num?)?.toInt() ?? 0;
    final nextResetAt = max(_resetAt, serverResetAt);
    final nextMoves = <String, GardenMove>{};

    for (final entry in _moves.entries) {
      if (entry.value.at > nextResetAt) nextMoves[entry.key] = entry.value;
    }

    var pendingChanged = false;
    _pending.removeWhere((_, m) {
      if (m.at <= nextResetAt) {
        pendingChanged = true;
        return true;
      }
      return false;
    });

    final serverUids = <String>{};
    final nextPieces = <String, GardenShopPiece>{};
    for (final raw in (r['moves'] as List)) {
      final sm = GardenMove.fromJson(raw);
      if (sm == null || sm.at <= nextResetAt) continue;
      serverUids.add(sm.uid);
      if (sm.uid.startsWith('shop-') && raw is Map && raw['kind'] is String) {
        nextPieces[sm.uid] = GardenShopPiece(sm.uid, raw['kind'] as String,
            (raw['variant'] as num?)?.toInt() ?? 0);
      }
      final cur = nextMoves[sm.uid];
      if (cur == null ||
          sm.at > cur.at ||
          (sm.at == cur.at &&
              (sm.x != cur.x || sm.y != cur.y || sm.dir != cur.dir))) {
        nextMoves[sm.uid] = sm;
      }
      final pend = _pending[sm.uid];
      if (pend != null && sm.at >= pend.at) {
        _pending.remove(sm.uid);
        pendingChanged = true;
      }
    }

    // Çantaya alınan (sunucuda satırı silinen) market eşyası yerelden de kalkar.
    for (final k in [
      for (final k in nextMoves.keys)
        if (k.startsWith('shop-') && !serverUids.contains(k)) k
    ]) {
      nextMoves.remove(k);
      if (_pending.remove(k) != null) pendingChanged = true;
    }
    final nextPlants = <String, PlantState>{};
    for (final j in (r['plants'] as List? ?? const [])) {
      final pl = _plantFromJson(j);
      if (pl != null) nextPlants[pl.uid] = pl;
    }
    final nextObstacles = [
      for (final j in (r['obstacles'] as List? ?? const []))
        if (GardenObstacle.fromJson(j) case final o?) o
    ];
    final nextAdopted = {
      for (final u in (r['adopted'] as List? ?? const []))
        if (u is String) u
    };
    final extrasChanged = !mapEquals(_pieces, nextPieces) ||
        !_samePlants(_plants, nextPlants) ||
        !listEquals(_obstacles, nextObstacles) ||
        !setEquals(_adopted, nextAdopted);
    _pieces = nextPieces;
    _plants = nextPlants;
    _obstacles = nextObstacles;
    _adopted = nextAdopted;

    final movesChanged = !_sameMoves(_moves, nextMoves) || extrasChanged;
    final metaChanged =
        (serverRev != null && serverRev != _rev) || nextResetAt != _resetAt;

    if (movesChanged) {
      _moves
        ..clear()
        ..addAll(nextMoves);
    }
    if (serverRev != null) _rev = serverRev;
    _resetAt = nextResetAt;

    if (movesChanged || pendingChanged || metaChanged || extrasChanged) {
      await _persist();
    }
    if (pendingChanged) _syncObservers();
    // Sürüm değişip taşıma değişmediyse de (yükseltme, sulama) dinleyenler
    // haber alır: bahçe ekranı kumbarayı ve çantayı yeniler.
    if (movesChanged || metaChanged) _notify();
    return movesChanged;
  }

  Future<void> _flushPending() {
    if (_disposed || _pending.isEmpty) return Future.value();
    return _flushing ??= _drainPending().whenComplete(() {
      _flushing = null;
      _syncObservers();
    });
  }

  Future<void> _drainPending() async {
    _retryTimer?.cancel();
    _retryTimer = null;
    var needRefresh = false;

    while (!_disposed && _pending.isNotEmpty) {
      // En eski bekleyen taşımadan başla.
      final list = _pending.values.toList()
        ..sort((a, b) => a.at.compareTo(b.at));
      final move = list.first;
      Map<String, dynamic> r;
      try {
        r = await _transport.saveMove(move);
      } catch (_) {
        r = const {'error': 'Bağlantı kurulamadı.'};
      }
      if (_disposed) return;

      if (r['connected'] == false) {
        _retryFailures = 0;
        return;
      }
      if (r['error'] != null) {
        final status = r['status'];
        if (status == 400 || status == 409) {
          // Sunucu kalıcı olarak reddetti: kuyruğu tıkamasın.
          if (_pending[move.uid]?.at == move.at) {
            _pending.remove(move.uid);
            if (status == 409) {
              // Kilitli araziye iyimser taşıma, eski sunucu konumunu
              // zaman damgasıyla ezmesin. Sürüm değişmese de tam konumu çek.
              _moves.remove(move.uid);
              _rev = null;
              _epoch++;
              needRefresh = true;
              _notify();
            }
            await _persist();
          }
          continue;
        }
        if (status is int && (status == 401 || status == 403)) {
          _retryFailures = 0;
          return;
        }
        _retryFailures++;
        _scheduleRetry();
        return;
      }

      _retryFailures = 0;
      if (_pending[move.uid]?.at == move.at) {
        _pending.remove(move.uid);
      }
      final serverRev = (r['rev'] as num?)?.toInt();
      final applied = r['applied'] == true;
      if (applied && _rev != null && serverRev == _rev! + 1) {
        _rev = serverRev;
      } else if (!applied ||
          (_rev != null && serverRev != null && serverRev > _rev! + 1)) {
        needRefresh = true;
      }
      await _persist();
    }

    if (needRefresh && !_disposed && _refreshing == null) {
      unawaited(refresh());
    }
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    if (_disposed || _pending.isEmpty || !_isVisible) return;
    final delay = _backoffDelay(
      retryBaseDelay,
      retryMaxDelay,
      max(0, _retryFailures - 1),
    );
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      unawaited(_flushPending());
    });
  }

  Future<void> _pollCycle() async {
    _pollTimer?.cancel();
    _pollTimer = null;
    if (_disposed || !_polling || !_isVisible) return;
    await refresh();
    if (_disposed || !_polling || !_isVisible) return;
    switch (_lastRefreshOutcome) {
      case _RefreshOutcome.ok:
      case _RefreshOutcome.disconnected:
        _pollFailures = 0;
      case _RefreshOutcome.transientError:
        _pollFailures++;
      case _RefreshOutcome.forbidden:
        _pollFailures = 4;
    }
    _schedulePoll();
  }

  void _schedulePoll() {
    _pollTimer?.cancel();
    if (_disposed || !_polling || !_isVisible) return;
    final delay = _backoffDelay(pollInterval, pollMaxInterval, _pollFailures);
    _pollTimer = Timer(delay, () {
      _pollTimer = null;
      unawaited(_pollCycle());
    });
  }

  void _syncObservers() {
    final needed = !_disposed && (_polling || _pending.isNotEmpty);
    if (needed) {
      if (_unsubVisibility == null) {
        _pageVisible = _safePageVisible();
        _unsubVisibility = _listenVisibility(_onPageVisibilityChanged);
      }
      if (!_observingLifecycle) {
        try {
          WidgetsBinding.instance.addObserver(this);
          _observingLifecycle = true;
        } catch (_) {
          // Saf birim testlerinde WidgetsBinding kurulu olmayabilir.
        }
      }
    } else {
      _detachObservers();
    }
  }

  void _detachObservers() {
    final unsub = _unsubVisibility;
    _unsubVisibility = null;
    unsub?.call();
    if (_observingLifecycle) {
      _observingLifecycle = false;
      try {
        WidgetsBinding.instance.removeObserver(this);
      } catch (_) {}
    }
  }

  void _onPageVisibilityChanged(bool visible) {
    if (_disposed) return;
    final wasVisible = _isVisible;
    _pageVisible = visible;
    // Web'de sekme görünür olduğunda (ör. iPad bölünmüş ekran) odak olmasa da
    // yoklama hemen devam etsin.
    if (visible) _appResumed = true;
    _handleVisibilityTransition(wasVisible);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    if (state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive) {
      final wasVisible = _isVisible;
      _appResumed = true;
      _pageVisible = _safePageVisible();
      if (_isVisible && !wasVisible) {
        _onBecameVisible();
      } else if (state == AppLifecycleState.resumed &&
          _isVisible &&
          _pending.isNotEmpty) {
        _retryFailures = 0;
        unawaited(_flushPending());
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      final wasVisible = _isVisible;
      _appResumed = false;
      _handleVisibilityTransition(wasVisible);
    }
  }

  void _handleVisibilityTransition(bool wasVisible) {
    final nowVisible = _isVisible;
    if (nowVisible == wasVisible) return;
    if (nowVisible) {
      _onBecameVisible();
    } else {
      _pollTimer?.cancel();
      _pollTimer = null;
      _retryTimer?.cancel();
      _retryTimer = null;
    }
  }

  void _onBecameVisible() {
    _pollFailures = 0;
    _retryFailures = 0;
    if (_polling) {
      unawaited(_pollCycle());
    } else if (_pending.isNotEmpty) {
      unawaited(_flushPending());
    }
  }

  bool _safePageVisible() {
    try {
      return _isPageVisible();
    } catch (_) {
      return true;
    }
  }

  bool _currentLifecycleResumed() {
    try {
      final s = WidgetsBinding.instance.lifecycleState;
      return s == null ||
          s == AppLifecycleState.resumed ||
          s == AppLifecycleState.inactive;
    } catch (_) {
      return true;
    }
  }

  void _notify() {
    if (!_disposed) _changes.value++;
  }

  static bool _sameMoves(
    Map<String, GardenMove> a,
    Map<String, GardenMove> b,
  ) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      final other = b[entry.key];
      if (other == null ||
          other.dir != entry.value.dir ||
          other.x != entry.value.x ||
          other.y != entry.value.y ||
          other.at != entry.value.at) {
        return false;
      }
    }
    return true;
  }

  static Duration _backoffDelay(Duration base, Duration cap, int failures) {
    if (failures <= 0) return base;
    final shift = failures > 10 ? 10 : failures;
    final ms = base.inMilliseconds * (1 << shift);
    return Duration(
      milliseconds: ms > cap.inMilliseconds ? cap.inMilliseconds : ms,
    );
  }
}
