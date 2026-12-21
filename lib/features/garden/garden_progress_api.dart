// Bahçe Seviyesi için sunucu bağlantısı ve küçük durum deposu
// ([GardenProgressStore.instance]). Aşk puanı, envanterden ve çiftlikten
// anında yerelde hesaplanır; alınan ödüller ve
// sunucudaki puan `/garden/progress`ten gelir. Hiçbir çağrı hata fırlatmaz:
// bağlantı yoksa son bilinen durum gösterilir.

import 'dart:async';
import 'dart:math' show max;

import 'package:flutter/foundation.dart';

import '../../core/services/social_bridge.dart';
import '../farm/farm_state.dart';
import '../shop/shop_contract.dart' show InventoryItem;
import '../shop/wallet_store.dart';
import 'garden_land_store.dart';
import 'garden_progress.dart';

/// Sunucu iletişim katmanı (testlerde sahte taşıyıcı verilebilir). Yanıtlar
/// köprüyle aynı: hata `{error, status}`, oturum yoksa `{connected: false}`.
abstract class GardenProgressTransport {
  Future<Map<String, dynamic>> get();
  Future<Map<String, dynamic>> claim(int level);
}

class _BridgeProgressTransport implements GardenProgressTransport {
  const _BridgeProgressTransport();
  @override
  Future<Map<String, dynamic>> get() => walletCall('gardenProgressGet');
  @override
  Future<Map<String, dynamic>> claim(int level) =>
      walletCall('gardenProgressClaim', {'level': level});
}

/// Bahçe seviyesinin anlık görüntüsü (saf, değişmez).
@immutable
class GardenProgress {
  const GardenProgress({this.charm = 0, this.claimed = const {}});

  /// Toplam aşk puanı.
  final int charm;

  /// Ödülü alınmış seviyeler (ikinize ortak).
  final Set<int> claimed;

  int get level => gardenLevelFor(charm);
  String get title => gardenTitleOf(level);

  /// Sonraki seviyeye kalan puan (en yüksek seviyede 0).
  int get toNext => charmToNextLevel(charm);

  /// Çubuğun dolu oranı (0..1).
  double get fraction => gardenLevelProgress(charm);

  bool get maxed => level >= kGardenMaxLevel;

  /// Ulaşılmış ama ödülü alınmamış seviyeler (küçükten büyüğe).
  List<int> get claimable => [
        for (var l = 2; l <= level; l++)
          if (!claimed.contains(l)) l
      ];

  bool get hasClaimable => claimable.isNotEmpty;

  GardenProgress copyWith({int? charm, Set<int>? claimed}) => GardenProgress(
      charm: charm ?? this.charm, claimed: claimed ?? this.claimed);

  @override
  bool operator ==(Object other) =>
      other is GardenProgress &&
      other.charm == charm &&
      setEquals(other.claimed, claimed);

  @override
  int get hashCode => Object.hash(charm, Object.hashAllUnordered(claimed));
}

/// Ödül alma sonucu: [granted] verilen altın (0 ise alınamadı), [error]
/// kullanıcıya gösterilecek Türkçe ileti.
typedef GardenClaimResult = ({int granted, String? error});

class GardenProgressStore {
  GardenProgressStore._({
    GardenProgressTransport? transport,
    int Function()? now,
    Future<void> Function(Map<String, dynamic> r, int granted)? onGold,
  })  : _transport = transport ?? const _BridgeProgressTransport(),
        _clock = now ?? (() => DateTime.now().millisecondsSinceEpoch),
        _onGold = onGold ?? _walletGold;

  /// Testler için yalıtılmış örnek.
  @visibleForTesting
  factory GardenProgressStore.forTesting({
    required GardenProgressTransport transport,
    int Function()? now,
    Future<void> Function(Map<String, dynamic> r, int granted)? onGold,
  }) =>
      GardenProgressStore._(transport: transport, now: now, onGold: onGold);

  static final GardenProgressStore instance = GardenProgressStore._();

  static Future<void> _walletGold(Map<String, dynamic> r, int granted) async {
    final w = WalletStore.instance;
    await w.noteServerGain(r, granted, 'reward:glevel');
    unawaited(w.refresh());
  }

  final GardenProgressTransport _transport;
  final int Function() _clock;
  final Future<void> Function(Map<String, dynamic> r, int granted) _onGold;

  final _progress = ValueNotifier<GardenProgress>(const GardenProgress());
  final _claiming = ValueNotifier<int?>(null);

  /// Güncel bahçe seviyesi durumu.
  ValueListenable<GardenProgress> get progress => _progress;

  /// Ödülü alınmakta olan seviye (yoksa null); düğmeyi kilitlemek için.
  ValueListenable<int?> get claiming => _claiming;

  ValueListenable<List<InventoryItem>>? _inv;
  int? _localCharm;
  int _serverCharm = 0;

  /// Sunucunun bildirdiği sipariş puanı (`farm_xp`). Çiftlik henüz
  /// yüklenmediyse ya da ortağın siparişi çiftlikte görünmeden geldiyse
  /// seviye düşük görünmesin; puan yalnız artar, büyüğü alınır.
  int _serverFarmXp = 0;
  Future<void>? _refreshing;

  /// Envanteri dinlemeye başlar ve sunucudan çeker (birden çok çağrı zararsız).
  /// [inventory] verilmezse ortak kumbaranın envanteri kullanılır.
  void start({ValueListenable<List<InventoryItem>>? inventory}) {
    final inv = inventory ?? WalletStore.instance.inventory;
    if (_inv == null) FarmStore.instance.state.addListener(recompute);
    if (!identical(inv, _inv)) {
      _inv?.removeListener(recompute);
      _inv = inv..addListener(recompute);
      recompute();
    }
    unawaited(refresh());
  }

  /// Envanter dinlemeyi bırakır.
  void stop() {
    _inv?.removeListener(recompute);
    FarmStore.instance.state.removeListener(recompute);
    _inv = null;
  }

  /// Yerel puanı envanterden yeniden hesaplar (yükseltme bitince de çağrılabilir).
  void recompute() {
    final inv = _inv;
    if (inv == null) return;
    try {
      _localCharm = charmOfInventory(inv.value, _clock()) +
          max(FarmStore.instance.state.value.xp, _serverFarmXp);
    } catch (_) {
      _localCharm = null;
    }
    _publish();
  }

  void _publish({Set<int>? claimed}) {
    _progress.value = _progress.value
        .copyWith(charm: _localCharm ?? _serverCharm, claimed: claimed);
  }

  static Set<int> _claimedOf(Object? j) => {
        for (final v in (j is List ? j : const []))
          if (v is num) v.toInt()
      };

  /// Sunucudaki puanı ve alınan ödülleri çeker (hata fırlatmaz).
  Future<void> refresh() =>
      _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<void> _doRefresh() async {
    try {
      final r = await _transport.get();
      if (r['connected'] == false || r['error'] != null) return;
      LandStore.instance.merge(r['lands']);
      _serverCharm = (r['charm'] as num?)?.toInt() ?? _serverCharm;
      _serverFarmXp = (r['farm_xp'] as num?)?.toInt() ?? _serverFarmXp;
      recompute();
      // Ödül kalıcıdır. Geciken GET, arada alınmış ödülü geri açmasın.
      _publish(
          claimed: {..._progress.value.claimed, ..._claimedOf(r['claimed'])});
    } catch (_) {}
  }

  /// [level] seviyesinin ödülünü alır; altın kumbaraya işlenir.
  Future<GardenClaimResult> claim(int level) async {
    if (_claiming.value != null) {
      return (granted: 0, error: 'Bir ödül zaten alınıyor.');
    }
    _claiming.value = level;
    try {
      final r = await _transport.claim(level);
      if (r['connected'] == false) {
        return (
          granted: 0,
          error: 'Bağlantı yok. İnternet bağlantını kontrol et.'
        );
      }
      if (r['error'] != null) {
        // Partner az önce almış ya da puan sunucuda farklı olabilir.
        unawaited(refresh());
        return (granted: 0, error: '${r['error']}');
      }
      final granted = (r['granted'] as num?)?.toInt() ?? 0;
      LandStore.instance.merge(r['lands']);
      _serverCharm = (r['charm'] as num?)?.toInt() ?? _serverCharm;
      _serverFarmXp = (r['farm_xp'] as num?)?.toInt() ?? _serverFarmXp;
      _publish(
          claimed: {..._progress.value.claimed, ..._claimedOf(r['claimed'])});
      if (granted > 0) {
        try {
          await _onGold(r, granted);
        } catch (_) {}
      }
      return (granted: granted, error: null);
    } catch (_) {
      return (
        granted: 0,
        error: 'Bağlantı yok. İnternet bağlantını kontrol et.'
      );
    } finally {
      _claiming.value = null;
    }
  }
}
