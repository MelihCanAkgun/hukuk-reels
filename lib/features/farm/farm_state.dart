// ORTAK SÖZLEŞME: çiftlik durumu ve sunucu bağlantısı ([FarmStore.instance]).
// Orkestra şefinin dosyası; ajanlar kullanır, imzaları DEĞİŞTİRMEZ (iç
// düzeltme serbest, ama bildirilsin).
//
// Sunucu yanıtı (GET /farm ve bütün POST /farm/* yanıtları aynı gövdeyi
// döndürür, işleme özgü alanlar ek olarak gelir):
// {
//   "now": 1797800000000,                 // sunucu saati (ms)
//   "goods": {"wheat": 5, "egg": 2},     // ambar (0 olanlar yazılmaz)
//   "capacity": 90,                       // ambar sınırı (storeCapacity)
//   "jobs": [{"uid": "shop-12", "recipe": "wheat", "started_at": ms,
//             "ready_at": ms, "watered": false, "yield": 4, "by": 1}],
//   "orders": [{"slot": 0, "items": {"wheat": 4, "egg": 2}, "gold": 14,
//               "charm": 1, "ready_at": ms}],   // ready_at > now: boş yuva,
//                                               // yeni sipariş o an gelir
//   "farm_gold_today": 20,                // bugün çiftlikten gelen altın
//   "gold_cap": 1000,                     // kFarmGoldDailyCap
//   "xp": 12,                             // siparişlerden toplam aşk puanı
//   "gold": 2010,                         // kumbara bakiyesi
//   // işleme özgü: "gained": {"wheat": 4} (hasat), "paid": 14 (sipariş/
//   // satış altını), "charm": 1 (sipariş aşk puanı), "spent": 3 (tohum)
// }
// Hata: {"error": "Türkçe ileti", "status": 409}; oturum yoksa
// {"connected": false}.
//
// İstekler:
//   POST /farm/start   {uid, recipe, near: ['well','scarecrow','apiary']}
//   POST /farm/water   {uid}
//   POST /farm/harvest {uid}
//   POST /farm/order   {slot}
//   POST /farm/order/skip {slot}
//   POST /farm/sell    {good, qty}

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/services/social_bridge.dart';
import '../shop/wallet_store.dart';
import 'farm_rules.dart';

abstract class FarmTransport {
  Future<Map<String, dynamic>> call(String action,
      [Map<String, dynamic>? data]);
}

class _BridgeFarmTransport implements FarmTransport {
  const _BridgeFarmTransport();
  @override
  Future<Map<String, dynamic>> call(String action,
          [Map<String, dynamic>? data]) =>
      data == null ? walletCall(action) : walletCall(action, data);
}

@immutable
class FarmJob {
  const FarmJob({
    required this.uid,
    required this.recipe,
    required this.startedAt,
    required this.readyAt,
    required this.watered,
    required this.yieldCount,
    this.by,
  });

  factory FarmJob.fromJson(Map<String, dynamic> j) => FarmJob(
        uid: j['uid'] as String,
        recipe: j['recipe'] as String,
        startedAt: (j['started_at'] as num).toInt(),
        readyAt: (j['ready_at'] as num).toInt(),
        watered: j['watered'] == true,
        yieldCount: (j['yield'] as num?)?.toInt() ?? 1,
        by: (j['by'] as num?)?.toInt(),
      );

  final String uid, recipe;
  final int startedAt, readyAt, yieldCount;
  final bool watered;
  final int? by;

  FarmRecipe? get spec => kFarmRecipeById[recipe];
  bool readyAtTime(int now) => now >= readyAt;

  /// 0..1 ilerleme.
  double progress(int now) {
    final span = readyAt - startedAt;
    if (span <= 0 || now >= readyAt) return 1;
    return ((now - startedAt) / span).clamp(0.0, 1.0);
  }

  int stage(int now) => cropStage(startedAt, readyAt, now);

  FarmJob copyWith({int? readyAt, bool? watered}) => FarmJob(
        uid: uid,
        recipe: recipe,
        startedAt: startedAt,
        readyAt: readyAt ?? this.readyAt,
        watered: watered ?? this.watered,
        yieldCount: yieldCount,
        by: by,
      );
}

@immutable
class FarmOrder {
  const FarmOrder({
    required this.slot,
    required this.items,
    required this.gold,
    required this.charm,
    required this.readyAt,
  });

  factory FarmOrder.fromJson(Map<String, dynamic> j) => FarmOrder(
        slot: (j['slot'] as num).toInt(),
        items: {
          for (final e in ((j['items'] as Map?) ?? const {}).entries)
            e.key as String: (e.value as num).toInt(),
        },
        gold: (j['gold'] as num?)?.toInt() ?? 0,
        charm: (j['charm'] as num?)?.toInt() ?? 0,
        readyAt: (j['ready_at'] as num?)?.toInt() ?? 0,
      );

  final int slot, gold, charm, readyAt;
  final Map<String, int> items;

  /// Sipariş görünür mü (boş yuvada bekleme sürüyorsa false).
  bool openAt(int now) => now >= readyAt && items.isNotEmpty;
}

@immutable
class FarmState {
  const FarmState({
    this.goods = const {},
    this.capacity = kStoreBase,
    this.jobs = const {},
    this.orders = const [],
    this.goldToday = 0,
    this.goldCap = kFarmGoldDailyCap,
    this.xp = 0,
    this.loaded = false,
  });

  factory FarmState.fromJson(Map<String, dynamic> j) => FarmState(
        goods: {
          for (final e in ((j['goods'] as Map?) ?? const {}).entries)
            if ((e.value as num) > 0) e.key as String: (e.value as num).toInt(),
        },
        capacity: (j['capacity'] as num?)?.toInt() ?? kStoreBase,
        jobs: {
          for (final o in (j['jobs'] as List?) ?? const [])
            (o as Map)['uid'] as String:
                FarmJob.fromJson(Map<String, dynamic>.from(o)),
        },
        orders: [
          for (final o in (j['orders'] as List?) ?? const [])
            FarmOrder.fromJson(Map<String, dynamic>.from(o as Map)),
        ]..sort((a, b) => a.slot.compareTo(b.slot)),
        goldToday: (j['farm_gold_today'] as num?)?.toInt() ?? 0,
        goldCap: (j['gold_cap'] as num?)?.toInt() ?? kFarmGoldDailyCap,
        xp: (j['xp'] as num?)?.toInt() ?? 0,
        loaded: true,
      );

  /// Ambar: ürün -> adet (yalnız > 0).
  final Map<String, int> goods;
  final int capacity;

  /// Yapı uid'si -> süren ya da toplanmayı bekleyen iş.
  final Map<String, FarmJob> jobs;
  final List<FarmOrder> orders;
  final int goldToday, goldCap, xp;

  /// Sunucudan en az bir kez yüklendi mi.
  final bool loaded;

  int get stored => goods.values.fold(0, (a, b) => a + b);
  int get free => capacity - stored;
  int have(String good) => goods[good] ?? 0;

  /// [inputs] ambarda var mı.
  bool hasAll(Map<String, int> inputs) =>
      inputs.entries.every((e) => have(e.key) >= e.value);

  /// Ambar içeriğiyle doldurulabilen açık siparişler.
  int fillableOrders(int now) =>
      orders.where((o) => o.openAt(now) && hasAll(o.items)).length;

  /// Toplanmaya hazır işler.
  int readyJobs(int now) => jobs.values.where((j) => j.readyAtTime(now)).length;
}

/// İşlem sonucu: [error] kullanıcıya gösterilecek kısa Türkçe ileti (başarıda
/// null). [gained] hasatta alınan ürünler, [paid] alınan altın, [charm]
/// kazanılan aşk puanı.
typedef FarmResult = ({
  String? error,
  Map<String, int> gained,
  int paid,
  int charm,
});

class FarmStore {
  FarmStore._({FarmTransport? transport, int Function()? now})
      : _transport = transport ?? const _BridgeFarmTransport(),
        _clock = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  @visibleForTesting
  factory FarmStore.forTesting(
          {required FarmTransport transport, int Function()? now}) =>
      FarmStore._(transport: transport, now: now);

  static final FarmStore instance = FarmStore._();

  final FarmTransport _transport;
  final int Function() _clock;
  final _state = ValueNotifier<FarmState>(const FarmState());

  /// Sunucu saati ile cihaz saati farkı (ms): sunucu - cihaz.
  int _skew = 0;
  Future<void>? _refreshing;
  final _busy = ValueNotifier<String?>(null);

  ValueListenable<FarmState> get state => _state;

  /// Süren istek (yapı uid'si ya da 'order:N', 'sell'); düğmeleri kilitler.
  ValueListenable<String?> get busy => _busy;

  /// Sunucu saatine göre şimdi (ms). Geri sayımlar bunu kullanır.
  int now() => _clock() + _skew;

  FarmJob? jobFor(String uid) => _state.value.jobs[uid];

  /// Uygulanan her işlem yanıtında artar. Bir işlemden önce başlamış GET'in
  /// (eski) yanıtı, işlemin yeni durumunu ve altınını geri almasın.
  int _epoch = 0;
  int _refreshingEpoch = -1;

  /// Sunucudan durumu çeker (eşzamanlı çağrılar birleşir, hata fırlatmaz).
  /// Süren GET bir işlemden önce başladıysa yenisi başlar.
  Future<void> refresh() {
    final pending = _refreshing;
    if (pending != null && _refreshingEpoch == _epoch) return pending;
    final epoch = _epoch;
    late final Future<void> request;
    request = _get(epoch).whenComplete(() {
      if (identical(_refreshing, request)) _refreshing = null;
    });
    _refreshingEpoch = epoch;
    return _refreshing = request;
  }

  Future<void> _get(int epoch) async {
    try {
      final r = await _transport.call('farmGet');
      if (epoch != _epoch) return;
      _apply(r);
    } catch (_) {}
  }

  bool _apply(Map<String, dynamic> r) {
    if (r['error'] != null || r['connected'] == false) return false;
    final srv = (r['now'] as num?)?.toInt();
    if (srv != null) _skew = srv - _clock();
    if (r.containsKey('goods') || r.containsKey('jobs')) {
      _state.value = FarmState.fromJson(r);
    }
    if (r['gold'] != null) WalletStore.instance.noteServerGold(r);
    return true;
  }

  Future<FarmResult> _run(
      String key, String action, Map<String, dynamic> data) async {
    if (_busy.value != null) {
      return (
        error: 'Biraz bekle…',
        gained: const <String, int>{},
        paid: 0,
        charm: 0
      );
    }
    _busy.value = key;
    try {
      final r = await _transport.call(action, data);
      if (r['connected'] == false) {
        return (
          error: 'Bağlantı yok.',
          gained: const <String, int>{},
          paid: 0,
          charm: 0
        );
      }
      if (r['error'] != null) {
        unawaited(refresh());
        return (
          error: '${r['error']}',
          gained: const <String, int>{},
          paid: 0,
          charm: 0
        );
      }
      _epoch++;
      _apply(r);
      // Altın hareketini kumbara geçmişine de yaz (bakiye _apply'da işlendi).
      final paid = (r['paid'] as num?)?.toInt() ?? 0;
      final spent = (r['spent'] as num?)?.toInt() ?? 0;
      if (paid > 0) {
        unawaited(WalletStore.instance.noteServerGain(
            r, paid, action == 'farmSell' ? 'farm:sell' : 'farm:order'));
      }
      if (spent > 0) {
        unawaited(WalletStore.instance.noteServerGain(r, -spent, 'farm:seed'));
      }
      return (
        error: null,
        gained: {
          for (final e in ((r['gained'] as Map?) ?? const {}).entries)
            e.key as String: (e.value as num).toInt(),
        },
        paid: (r['paid'] as num?)?.toInt() ?? 0,
        charm: (r['charm'] is num) ? (r['charm'] as num).toInt() : 0,
      );
    } catch (_) {
      return (
        error: 'Bağlantı kurulamadı.',
        gained: const <String, int>{},
        paid: 0,
        charm: 0
      );
    } finally {
      _busy.value = null;
    }
  }

  /// Ekim ya da üretim başlatır. [near] yakındaki etkili süs türleri
  /// (kFarmAuras anahtarları).
  Future<FarmResult> start(String uid, String recipe,
          {List<String> near = const []}) =>
      _run(uid, 'farmStart', {'uid': uid, 'recipe': recipe, 'near': near});

  Future<FarmResult> water(String uid) => _run(uid, 'farmWater', {'uid': uid});

  Future<FarmResult> harvest(String uid) =>
      _run(uid, 'farmHarvest', {'uid': uid});

  Future<FarmResult> fillOrder(int slot) =>
      _run('order:$slot', 'farmOrder', {'slot': slot, ..._orderGuard(slot)});

  Future<FarmResult> skipOrder(int slot) =>
      _run('order:$slot', 'farmSkip', {'slot': slot, ..._orderGuard(slot)});

  Future<FarmResult> sell(String good, int qty) => _run('sell', 'farmSell',
      {'good': good, 'qty': qty, 'request_id': _requestId()});

  /// Geciken bir isteğin aynı yuvaya gelmiş YENİ siparişi etkilememesi için
  /// gördüğümüz siparişin zamanı da gönderilir.
  Map<String, dynamic> _orderGuard(int slot) {
    for (final o in _state.value.orders) {
      if (o.slot == slot) return {'ready_at': o.readyAt};
    }
    return const {};
  }

  /// Satışın tekrar gönderilmesinde iki kez ödenmesin diye tek kullanımlık
  /// istek kimliği (sunucu aynı kimliği bir kez işler).
  static String _requestId() {
    const abc =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final r = math.Random.secure();
    return List.generate(20, (_) => abc[r.nextInt(abc.length)]).join();
  }

  @visibleForTesting
  void debugSet(FarmState s) => _state.value = s;
}
