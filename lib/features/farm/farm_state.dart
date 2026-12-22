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
//               "charm": 1, "ready_at": ms,
//               "theme": "wedding"}],  // kOrderThemes ya da null.
//                                               // ready_at > now: boş yuva,
//                                               // yeni sipariş o an gelir
//   // Atölye kuyrukları (kMachines): sırayla pişer, ready_at artan sırada.
//   // Eski istemciler için ilk iş "jobs" içinde de yer alır; yeni istemci
//   // atölye uid'lerini "jobs"tan yok sayar.
//   "queues": [{"id": 7, "uid": "shop-9", "recipe": "bread",
//               "started_at": ms, "ready_at": ms, "yield": 1, "by": 2}],
//   // Ziyaretçiler: at > now ise yolda (boş yuva), until'de gider.
//   "visitors": [{"slot": 0, "who": "hakim", "good": "egg", "qty": 3,
//                 "gold": 12, "charm": 1, "at": ms, "until": ms}],
//   // Balon: trip her seferde artar. here=false iken at yeni iniş anı.
//   // Seviye < kBalloonLevel: null.
//   "balloon": {"trip": 3, "here": true, "at": ms, "until": ms,
//     "bonus_gold": 90, "bonus_charm": 7,
//     "crates": [{"idx": 0, "good": "milk", "qty": 3, "gold": 41,
//                 "charm": 2, "by": null}]},   // by dolu: sandık dolduruldu
//   // Bahçe ayarları (farm_settings.dart), ikinize ortak
//   "settings": {"season": "auto", "weather": "auto", "fruit": "always",
//                "orders": "balanced", "merchant": true, "by": 1, "at": ms},
//   // Tüccar: here=false iken at geliş anı, offers boş. Seviye <
//   // kMerchantLevel ya da ayar kapalı: null. by dolu: göz satıldı.
//   "merchant": {"trip": 4, "here": true, "at": ms, "until": ms, "offers":
//     [{"idx": 0, "good": "milk", "qty": 3, "price": 26, "deal": false,
//       "needed": true, "by": null}]},   // needed: bir isteğinizde eksik
//   // Görev defteri
//   "stats": {"harvest": 120, "good:egg": 14},
//   "story": 4,                        // sıradaki dosya (kStorySteps indeksi)
//   "daily": {"day": "2026-12-22", "quests": [{"idx": 0, "stat": "order",
//     "target": 3, "done": 1, "gold": 25, "claimed": false}],
//     "chest_gold": 48, "chest_claimed": false},
//   "badges": {"harvest": 1},          // alınmış kademe sayısı (0..3)
//   "farm_gold_today": 20,                // bugün çiftlikten gelen altın
//   "gold_cap": 1500,                     // kFarmGoldDailyCap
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
//   -- toplu (kaydırarak): biri olmazsa ötekiler yine işlenir; yanıtta
//      "done": {uid: {"good": id, "qty": n}} ve ilk hata "skipped": "ileti"
//      (hiçbiri olmadıysa {"error"}). En çok 40 uid.
//   POST /farm/plant       {recipe, plots: [{uid, near: [...]}]}
//   POST /farm/harvest     {uids: [...]}  // atölyede hazır işlerin hepsi
//   POST /farm/water       {uids: [...]}
//   POST /farm/rush        {uid, id?}     // id: kuyruk işi; bedel farmRushCost
//   POST /farm/visitor      {slot, at}    // sat   -> paid, charm
//   POST /farm/visitor/skip {slot, at}
//   POST /farm/balloon/fill {trip, idx}   // sandık -> paid, charm; son
//                                         // sandıkta "bonus": {gold, charm}
//   POST /farm/claim   {kind: 'story'|'daily'|'chest'|'badge', idx?, id?,
//                       day?}             // ödül -> paid (sınıra girmez)
//   POST /farm/merchant/buy {trip, idx}   // -> spent, gained {ürün: adet}
//   POST /farm/settings {season?, weather?, fruit?, orders?, merchant?}
//                                         // yalnız değişen alanlar

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/services/social_bridge.dart';
import '../shop/wallet_store.dart';
import '../garden/garden_wood.dart' show kNoRoom;
import 'farm_rules.dart';
import 'farm_settings.dart';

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
    this.theme,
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
        theme: kOrderThemeById[j['theme']],
      );

  /// Özel sipariş; null: olağan.
  final FarmOrderTheme? theme;
  final int slot, gold, charm, readyAt;
  final Map<String, int> items;

  /// Sipariş görünür mü (boş yuvada bekleme sürüyorsa false).
  bool openAt(int now) => now >= readyAt && items.isNotEmpty;
}

/// Atölye kuyruğundaki bir iş (sırası [startedAt] ile belli).
@immutable
class FarmBatch {
  const FarmBatch({
    required this.id,
    required this.uid,
    required this.recipe,
    required this.startedAt,
    required this.readyAt,
    required this.yieldCount,
    this.by,
  });

  factory FarmBatch.fromJson(Map<String, dynamic> j) => FarmBatch(
        id: (j['id'] as num).toInt(),
        uid: j['uid'] as String,
        recipe: j['recipe'] as String,
        startedAt: (j['started_at'] as num).toInt(),
        readyAt: (j['ready_at'] as num).toInt(),
        yieldCount: (j['yield'] as num?)?.toInt() ?? 1,
        by: (j['by'] as num?)?.toInt(),
      );

  final int id, startedAt, readyAt, yieldCount;
  final String uid, recipe;
  final int? by;

  bool readyAtTime(int now) => now >= readyAt;
  bool runningAt(int now) => now >= startedAt && now < readyAt;
  double progress(int now) {
    final span = readyAt - startedAt;
    if (span <= 0 || now >= readyAt) return 1;
    return ((now - startedAt) / span).clamp(0.0, 1.0);
  }
}

@immutable
class FarmVisitor {
  const FarmVisitor({
    required this.slot,
    required this.who,
    required this.good,
    required this.qty,
    required this.gold,
    required this.charm,
    required this.at,
    required this.until,
  });

  factory FarmVisitor.fromJson(Map<String, dynamic> j) => FarmVisitor(
        slot: (j['slot'] as num).toInt(),
        who: j['who'] as String? ?? '',
        good: j['good'] as String? ?? '',
        qty: (j['qty'] as num?)?.toInt() ?? 0,
        gold: (j['gold'] as num?)?.toInt() ?? 0,
        charm: (j['charm'] as num?)?.toInt() ?? 0,
        at: (j['at'] as num?)?.toInt() ?? 0,
        until: (j['until'] as num?)?.toInt() ?? 0,
      );

  final int slot, qty, gold, charm, at, until;
  final String who, good;

  /// Bahçede bekliyor mu (yoldaysa ya da yuva boşsa false).
  bool hereAt(int now) => qty > 0 && now >= at && now < until;
  FarmVisitorKind? get kind => kVisitorById[who];
}

@immutable
class BalloonCrate {
  const BalloonCrate(
      this.idx, this.good, this.qty, this.gold, this.charm, this.by);
  factory BalloonCrate.fromJson(Map<String, dynamic> j) => BalloonCrate(
        (j['idx'] as num).toInt(),
        j['good'] as String,
        (j['qty'] as num).toInt(),
        (j['gold'] as num?)?.toInt() ?? 0,
        (j['charm'] as num?)?.toInt() ?? 0,
        (j['by'] as num?)?.toInt(),
      );
  final int idx, qty, gold, charm;
  final String good;

  /// Dolduran oyuncu; null: boş sandık.
  final int? by;
  bool get filled => by != null;
}

@immutable
class FarmBalloon {
  const FarmBalloon({
    required this.trip,
    required this.here,
    required this.at,
    required this.until,
    this.bonusGold = 0,
    this.bonusCharm = 0,
    this.crates = const [],
  });
  factory FarmBalloon.fromJson(Map<String, dynamic> j) => FarmBalloon(
        trip: (j['trip'] as num).toInt(),
        here: j['here'] == true,
        at: (j['at'] as num?)?.toInt() ?? 0,
        until: (j['until'] as num?)?.toInt() ?? 0,
        bonusGold: (j['bonus_gold'] as num?)?.toInt() ?? 0,
        bonusCharm: (j['bonus_charm'] as num?)?.toInt() ?? 0,
        crates: [
          for (final c in (j['crates'] as List?) ?? const [])
            BalloonCrate.fromJson(Map<String, dynamic>.from(c as Map)),
        ],
      );
  final int trip, at, until, bonusGold, bonusCharm;
  final bool here;
  final List<BalloonCrate> crates;

  bool hereAt(int now) => here && now >= at && now < until;
  int get filled => crates.where((c) => c.filled).length;
}

@immutable
class MerchantOffer {
  const MerchantOffer(this.idx, this.good, this.qty, this.price,
      {this.deal = false, this.needed = false, this.by});
  factory MerchantOffer.fromJson(Map<String, dynamic> j) => MerchantOffer(
        (j['idx'] as num).toInt(),
        j['good'] as String,
        (j['qty'] as num).toInt(),
        (j['price'] as num).toInt(),
        deal: j['deal'] == true,
        needed: j['needed'] == true,
        by: (j['by'] as num?)?.toInt(),
      );
  final int idx, qty, price;
  final String good;

  /// Günün fırsatı; [needed] bir sipariş, sandık ya da ziyaretçide eksik.
  final bool deal, needed;

  /// Alan oyuncu; null: hâlâ satılık.
  final int? by;
  bool get sold => by != null;
}

@immutable
class FarmMerchant {
  const FarmMerchant(
      {required this.trip,
      required this.here,
      required this.at,
      required this.until,
      this.offers = const []});
  factory FarmMerchant.fromJson(Map<String, dynamic> j) => FarmMerchant(
        trip: (j['trip'] as num).toInt(),
        here: j['here'] == true,
        at: (j['at'] as num?)?.toInt() ?? 0,
        until: (j['until'] as num?)?.toInt() ?? 0,
        offers: [
          for (final o in (j['offers'] as List?) ?? const [])
            MerchantOffer.fromJson(Map<String, dynamic>.from(o as Map)),
        ],
      );
  final int trip, at, until;
  final bool here;
  final List<MerchantOffer> offers;

  bool hereAt(int now) => here && now >= at && now < until;
}

@immutable
class DailyEntry {
  const DailyEntry(
      this.idx, this.stat, this.target, this.done, this.gold, this.claimed);
  factory DailyEntry.fromJson(Map<String, dynamic> j) => DailyEntry(
        (j['idx'] as num).toInt(),
        j['stat'] as String,
        (j['target'] as num).toInt(),
        (j['done'] as num?)?.toInt() ?? 0,
        (j['gold'] as num?)?.toInt() ?? 0,
        j['claimed'] == true,
      );
  final int idx, target, done, gold;
  final String stat;
  final bool claimed;

  bool get complete => done >= target;
  String get label {
    for (final q in kDailyPool) {
      if (q.stat == stat) return q.label(target);
    }
    return stat;
  }
}

@immutable
class FarmDaily {
  const FarmDaily(
      {this.day = '',
      this.quests = const [],
      this.chestGold = 0,
      this.chestClaimed = false});
  factory FarmDaily.fromJson(Map<String, dynamic> j) => FarmDaily(
        day: j['day'] as String? ?? '',
        quests: [
          for (final q in (j['quests'] as List?) ?? const [])
            DailyEntry.fromJson(Map<String, dynamic>.from(q as Map)),
        ],
        chestGold: (j['chest_gold'] as num?)?.toInt() ?? 0,
        chestClaimed: j['chest_claimed'] == true,
      );
  final String day;
  final List<DailyEntry> quests;
  final int chestGold;
  final bool chestClaimed;

  bool get chestReady =>
      !chestClaimed && quests.isNotEmpty && quests.every((q) => q.claimed);
}

@immutable
class FarmState {
  const FarmState({
    this.goods = const {},
    this.capacity = kStoreBase,
    this.jobs = const {},
    this.orders = const [],
    this.queues = const {},
    this.visitors = const [],
    this.balloon,
    this.stats = const {},
    this.story = 0,
    this.daily = const FarmDaily(),
    this.badges = const {},
    this.goldToday = 0,
    this.goldCap = kFarmGoldDailyCap,
    this.xp = 0,
    this.loaded = false,
    this.settings = const FarmSettings(),
    this.merchant,
  });

  factory FarmState.fromJson(Map<String, dynamic> j) => FarmState(
        goods: {
          for (final e in ((j['goods'] as Map?) ?? const {}).entries)
            if ((e.value as num) > 0) e.key as String: (e.value as num).toInt(),
        },
        capacity: (j['capacity'] as num?)?.toInt() ?? kStoreBase,
        jobs: {
          for (final o in (j['jobs'] as List?) ?? const [])
            // Atölye işleri kuyruktan okunur (jobs'taki kopyası eski istemciye).
            if (!kMachines
                .contains(kFarmRecipeById[(o as Map)['recipe']]?.building))
              o['uid'] as String:
                  FarmJob.fromJson(Map<String, dynamic>.from(o)),
        },
        queues: _queues(j['queues'] as List?),
        visitors: [
          for (final v in (j['visitors'] as List?) ?? const [])
            FarmVisitor.fromJson(Map<String, dynamic>.from(v as Map)),
        ],
        balloon: j['balloon'] is Map
            ? FarmBalloon.fromJson(
                Map<String, dynamic>.from(j['balloon'] as Map))
            : null,
        stats: _ints(j['stats']),
        settings: j['settings'] is Map
            ? FarmSettings.fromJson(
                Map<String, dynamic>.from(j['settings'] as Map))
            : const FarmSettings(),
        merchant: j['merchant'] is Map
            ? FarmMerchant.fromJson(
                Map<String, dynamic>.from(j['merchant'] as Map))
            : null,
        story: (j['story'] as num?)?.toInt() ?? 0,
        daily: j['daily'] is Map
            ? FarmDaily.fromJson(Map<String, dynamic>.from(j['daily'] as Map))
            : const FarmDaily(),
        badges: _ints(j['badges']),
        orders: [
          for (final o in (j['orders'] as List?) ?? const [])
            FarmOrder.fromJson(Map<String, dynamic>.from(o as Map)),
        ]..sort((a, b) => a.slot.compareTo(b.slot)),
        goldToday: (j['farm_gold_today'] as num?)?.toInt() ?? 0,
        goldCap: (j['gold_cap'] as num?)?.toInt() ?? kFarmGoldDailyCap,
        xp: (j['xp'] as num?)?.toInt() ?? 0,
        loaded: true,
      );

  static Map<String, int> _ints(Object? m) => {
        for (final e in ((m as Map?) ?? const {}).entries)
          e.key as String: (e.value as num).toInt(),
      };

  static Map<String, List<FarmBatch>> _queues(List? rows) {
    final out = <String, List<FarmBatch>>{};
    for (final r in rows ?? const []) {
      final b = FarmBatch.fromJson(Map<String, dynamic>.from(r as Map));
      (out[b.uid] ??= []).add(b);
    }
    for (final q in out.values) {
      q.sort((a, b) => a.readyAt.compareTo(b.readyAt));
    }
    return out;
  }

  /// Atölye uid'si -> kuyruğu (ready_at artan sırada; hazırlar önde).
  final Map<String, List<FarmBatch>> queues;
  final List<FarmVisitor> visitors;
  final FarmBalloon? balloon;
  final FarmSettings settings;
  final FarmMerchant? merchant;

  /// Görev sayaçları (anahtarlar farm_rules.dart "Görev defteri").
  final Map<String, int> stats;

  /// Sıradaki dosya (kStorySteps indeksi; uzunluğa eşitse hepsi bitti).
  final int story;
  final FarmDaily daily;

  /// Rozet kimliği -> alınmış kademe sayısı.
  final Map<String, int> badges;

  int stat(String key) => stats[key] ?? 0;
  List<FarmBatch> queueOf(String uid) => queues[uid] ?? const [];

  /// [uid] yapısında toplanabilecek iş var mı (tarla, hayvan, atölye).
  bool readyAt(String uid, int now) =>
      (jobs[uid]?.readyAtTime(now) ?? false) ||
      queueOf(uid).any((b) => b.readyAtTime(now));

  /// [uid] şu an çalışıyor mu.
  bool workingAt(String uid, int now) =>
      (jobs[uid] != null && !jobs[uid]!.readyAtTime(now)) ||
      queueOf(uid).any((b) => !b.readyAtTime(now));

  /// Sıradaki dosya tamamlandı mı ([placed]: bahçedeki türler).
  bool storyDone(Set<String> placed) {
    if (story >= kStorySteps.length) return false;
    final s = kStorySteps[story];
    return s.own != null ? placed.contains(s.own) : stat(s.stat!) >= s.target;
  }

  /// Alınmayı bekleyen ödül sayısı (dosya, günlük, sandık, rozet).
  int claimable(Set<String> placed) =>
      (storyDone(placed) ? 1 : 0) +
      daily.quests.where((q) => q.complete && !q.claimed).length +
      (daily.chestReady ? 1 : 0) +
      kBadges.where((b) {
        final t = badges[b.id] ?? 0;
        return t < b.tiers.length && stat(b.stat) >= b.tiers[t];
      }).length;

  /// Ambar: ürün -> adet (yalnız > 0).
  final Map<String, int> goods;
  final int capacity;

  /// Yapı uid'si -> süren ya da toplanmayı bekleyen iş.
  final Map<String, FarmJob> jobs;
  final List<FarmOrder> orders;
  final int goldToday, goldCap, xp;

  /// Sunucudan en az bir kez yüklendi mi.
  final bool loaded;

  /// Ambarda yer kaplayan toplam (odun sayılmaz).
  int get stored => goods.entries
      .fold(0, (a, e) => kNoRoom.contains(e.key) ? a : a + e.value);
  int get free => capacity - stored;
  int have(String good) => goods[good] ?? 0;

  /// [inputs] ambarda var mı.
  bool hasAll(Map<String, int> inputs) =>
      inputs.entries.every((e) => have(e.key) >= e.value);

  /// Ambar içeriğiyle doldurulabilen açık siparişler.
  int fillableOrders(int now) =>
      orders.where((o) => o.openAt(now) && hasAll(o.items)).length;

  /// Toplanmaya hazır işler.
  int readyJobs(int now) =>
      jobs.values.where((j) => j.readyAtTime(now)).length +
      queues.values.expand((q) => q).where((b) => b.readyAtTime(now)).length;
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

/// Toplu işlemin ayrıntısı: işlenen uid'ler ve atlananların ilk nedeni;
/// balonda son sandığın ikramiyesi.
class FarmBatchResult {
  const FarmBatchResult(this.result, this.raw);
  final FarmResult result;
  final Map<String, dynamic> raw;

  String? get error => result.error;
  String? get skipped => raw['skipped'] as String?;
  int get bonusGold => ((raw['bonus'] as Map?)?['gold'] as num?)?.toInt() ?? 0;

  /// uid -> (ürün, adet).
  Map<String, (String, int)> get done => {
        for (final e in ((raw['done'] as Map?) ?? const {}).entries)
          e.key as String: (
            (e.value as Map)['good'] as String,
            (e.value['qty'] as num).toInt()
          ),
      };
}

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
      final wallet = WalletStore.instance.revision;
      final r = await _transport.call('farmGet');
      if (epoch != _epoch) return;
      _apply(_dropStaleGold(r, wallet));
    } catch (_) {}
  }

  /// [wallet]: istek başlarken kumbaranın sürümü. Arada bir alış ya da satış
  /// işlendiyse yanıttaki bakiye ondan eski olabilir: atılır, doğrusu
  /// kumbaradan istenir.
  Map<String, dynamic> _dropStaleGold(Map<String, dynamic> r, int wallet) {
    final store = WalletStore.instance;
    if (r['gold'] == null || store.revision == wallet) return r;
    unawaited(store.refresh());
    return {...r}..remove('gold');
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

  Future<FarmBatchResult> _runBatch(
      String key, String action, Map<String, dynamic> data) async {
    var raw = const <String, dynamic>{};
    final r = await _run(key, action, data, onRaw: (m) => raw = m);
    return FarmBatchResult(r, raw);
  }

  Future<FarmResult> _run(String key, String action, Map<String, dynamic> data,
      {void Function(Map<String, dynamic>)? onRaw}) async {
    if (_busy.value != null) {
      return (
        error: 'Biraz bekle…',
        gained: const <String, int>{},
        paid: 0,
        charm: 0
      );
    }
    _busy.value = key;
    final wallet = WalletStore.instance.revision;
    try {
      var r = await _transport.call(action, data);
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
      r = _dropStaleGold(r, wallet);
      onRaw?.call(r);
      _apply(r);
      // Altın hareketini kumbara geçmişine de yaz (bakiye _apply'da işlendi).
      final paid = (r['paid'] as num?)?.toInt() ?? 0;
      final spent = (r['spent'] as num?)?.toInt() ?? 0;
      if (paid > 0) {
        unawaited(WalletStore.instance.noteServerGain(
            r,
            paid,
            switch (action) {
              'farmSell' => 'farm:sell',
              'farmVisitor' => 'farm:visitor',
              'farmBalloon' => 'farm:balloon',
              'farmClaim' => 'reward:quest',
              _ => 'farm:order',
            }));
      }
      if (spent > 0) {
        unawaited(WalletStore.instance.noteServerGain(
            r,
            -spent,
            switch (action) {
              'farmRush' => 'farm:rush',
              'farmMerchant' => 'farm:merchant',
              _ => 'farm:seed',
            }));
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

  /// Kaydırarak ekim: aynı ekin, birden çok tarla (en çok 40).
  Future<FarmBatchResult> plantMany(
          String recipe, Map<String, List<String>> nearByUid) =>
      _runBatch('batch', 'farmPlant', {
        'recipe': recipe,
        'plots': [
          for (final e in nearByUid.entries) {'uid': e.key, 'near': e.value},
        ],
      });

  /// Kaydırarak hasat (tarla, hayvan, meyve, atölye karışık olabilir).
  Future<FarmBatchResult> harvestMany(List<String> uids) =>
      _runBatch('batch', 'farmHarvest', {'uids': uids});

  Future<FarmBatchResult> waterMany(List<String> uids) =>
      _runBatch('batch', 'farmWater', {'uids': uids});

  /// Süren işi altınla bitirir; [id] kuyruktaki iş.
  Future<FarmResult> rush(String uid, {int? id}) =>
      _run(uid, 'farmRush', {'uid': uid, if (id != null) 'id': id});

  Future<FarmResult> serveVisitor(FarmVisitor v) =>
      _run('visitor:${v.slot}', 'farmVisitor', {'slot': v.slot, 'at': v.at});

  Future<FarmResult> skipVisitor(FarmVisitor v) => _run(
      'visitor:${v.slot}', 'farmVisitorSkip', {'slot': v.slot, 'at': v.at});

  Future<FarmBatchResult> fillCrate(int trip, int idx) =>
      _runBatch('crate:$idx', 'farmBalloon', {'trip': trip, 'idx': idx});

  Future<FarmResult> buyOffer(int trip, int idx) =>
      _run('offer:$idx', 'farmMerchant', {'trip': trip, 'idx': idx});

  /// Ortak bahçe ayarları; yalnız verilen alanlar değişir. Mevsimi takvime
  /// döndürmek için `season: 'auto'`.
  Future<FarmResult> saveSettings(Map<String, Object> changes) =>
      _run('settings', 'farmSettings', changes);

  Future<FarmResult> claimStory(int idx) =>
      _run('claim', 'farmClaim', {'kind': 'story', 'idx': idx});
  Future<FarmResult> claimDaily(String day, int idx) =>
      _run('claim', 'farmClaim', {'kind': 'daily', 'day': day, 'idx': idx});
  Future<FarmResult> claimChest(String day) =>
      _run('claim', 'farmClaim', {'kind': 'chest', 'day': day});
  Future<FarmResult> claimBadge(String id, int tier) =>
      _run('claim', 'farmClaim', {'kind': 'badge', 'id': id, 'idx': tier});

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
