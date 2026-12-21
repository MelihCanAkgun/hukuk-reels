import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/services/social_bridge.dart';
import '../shop/wallet_store.dart';
import 'garden_lands.dart';

class LandStore {
  LandStore._();
  static final instance = LandStore._();

  final _owned = ValueNotifier<Set<String>>(const {});
  ValueListenable<Set<String>> get owned => _owned;

  LandPerk? perkAt(int x, int y) {
    final land = landAt(x, y);
    return land != null && _owned.value.contains(land.id) ? land.perk : null;
  }

  // Satış yok. Gecikmiş bir yanıt yeni alınan araziyi kilitlemesin.
  void merge(Object? lands) {
    if (lands is! List) return;
    final next = {
      ..._owned.value,
      ...lands.whereType<String>().where(kGardenLandById.containsKey)
    };
    if (next.length != _owned.value.length) {
      _owned.value = Set.unmodifiable(next);
    }
  }

  Future<String?> buy(String id) async {
    if (!kGardenLandById.containsKey(id)) return 'Geçersiz arazi.';
    if (_owned.value.contains(id)) return 'Bu arazi zaten sizin.';
    const offline = 'Bağlantı yok. Tekrar dene.';
    try {
      final r = await walletCall('gardenLandBuy', {'id': id});
      if (r['connected'] == false) return offline;
      final wallet = WalletStore.instance;
      if (r['error'] != null) {
        unawaited(wallet.refresh());
        return '${r['error']}';
      }
      merge(r['lands']);
      if (!_owned.value.contains(id) || r['gold'] is! num) return offline;
      wallet.noteServerGold(r);
      unawaited(wallet.refresh());
      return null;
    } catch (_) {
      return offline;
    }
  }

  @visibleForTesting
  void debugSet(Set<String> ids) => _owned.value = Set.unmodifiable(ids);
}
