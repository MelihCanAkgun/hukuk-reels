import '../farm/farm_rules.dart';
import '../shop/shop_contract.dart';
import 'garden_items.dart';

/// Sahiplenilen köy eşyası da yerleştirilmiş envanter kimliğini kullanır.
int farmLevelOf(GardenItem it,
    [Map<String, InventoryItem> placed = const {}, int now = 0]) {
  final inv = placed[it.uid];
  return inv?.placedUid == it.uid ? inv!.shownLevel(now) : 1;
}

/// Yalnız yerleşimdeki ayak noktaları. Aynı tür iki kez bonus vermez.
List<String> nearAuras(GardenItem plot, Iterable<GardenItem> items,
    int Function(GardenItem) levelOf) {
  final near = <String>{};
  for (final it in items) {
    if (kFarmAuras.containsKey(it.kind) &&
        inAura(it.kind, levelOf(it), it.x, it.y, plot.x, plot.y)) {
      near.add(it.kind);
    }
  }
  return near.toList();
}

int shedLevelOf(Iterable<GardenItem> items, int Function(GardenItem) levelOf) {
  // Sunucu köy kulübesini her zaman birinci düzeyden sayar.
  var best = 1;
  for (final it in items) {
    if (it.kind != 'toolShed') continue;
    final level = levelOf(it);
    if (level > best) best = level;
  }
  return best;
}
