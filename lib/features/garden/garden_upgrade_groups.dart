import '../shop/upgrades.dart' as rules;

/// Envanterde inşaat başlar başlamaz [level] hedef seviyeye geçer.
/// [upgradeUntil] ve [groupUpgrades] içindeki now milisaniye cinsindendir.
class UpgradeCandidate {
  const UpgradeCandidate(
      {required this.uid,
      required this.kind,
      this.variant = 0,
      required this.label,
      required this.level,
      required this.price,
      this.upgradeUntil});
  final String uid, kind, label;
  final int variant, level, price;
  final int? upgradeUntil;
  bool get instant => rules.kInstantUpgradeKinds.contains(kind);
}

class UpgradeGroup {
  UpgradeGroup._(
      List<UpgradeCandidate> items, this.left, int gold, int freeBuilders)
      : first = items.first,
        uids = List.unmodifiable(items.map((i) => i.uid)),
        variant = items.every((i) => i.variant == items.first.variant)
            ? items.first.variant
            : null {
    affordableCount = upgrading ? 0 : (gold ~/ unitCost).clamp(0, count);
    startableCount =
        instant ? affordableCount : freeBuilders.clamp(0, affordableCount);
  }

  final UpgradeCandidate first;
  final List<String> uids;

  /// Farklı renkler aynı gruptaysa null. Görsel için ilk eşya kullanılır.
  final int? variant;
  final Duration? left;
  late final int affordableCount, startableCount;
  String get kind => first.kind;
  int get count => uids.length;
  String get label => count == 1 ? first.label : '${first.label} ×$count';
  bool get upgrading => left != null;
  List<String> get upgradingUids => upgrading ? uids : const [];
  int get fromLevel => upgrading ? first.level - 1 : first.level;
  int get unitCost => rules.upgradeCost(first.price, fromLevel + 1);
  int get totalCost => count * unitCost;
  Duration get duration =>
      rules.upgradeDuration(kind, first.price, fromLevel + 1);
  bool get instant => first.instant;
  int get rushCost => left == null ? 0 : rules.rushCost(left!.inMilliseconds);
  List<String> get startableUids =>
      uids.take(startableCount).toList(growable: false);
}

/// Her satır aynı bakiye ve usta durumuyla bağımsız hesaplanır.
/// Aynı türün varyantları aynı katalog fiyatını kullanır.
List<UpgradeGroup> groupUpgrades(Iterable<UpgradeCandidate> candidates,
    {required int gold, required int freeBuilders, required int now}) {
  final builds = <UpgradeGroup>[];
  final buckets = <(String, int), List<UpgradeCandidate>>{};
  for (final c in candidates) {
    if (!rules.kUpgradableKinds.contains(c.kind)) continue;
    final until = c.upgradeUntil;
    if (until != null && until > now) {
      builds.add(UpgradeGroup._(
          [c], Duration(milliseconds: until - now), gold, freeBuilders));
    } else if (c.level < rules.kMaxItemLevel) {
      (buckets[(c.kind, c.level)] ??= []).add(c);
    }
  }
  builds.sort((a, b) => a.left!.compareTo(b.left!));
  final offers = [
    for (final items in buckets.values)
      UpgradeGroup._(items, null, gold, freeBuilders)
  ];
  offers.sort((a, b) {
    if ((a.affordableCount > 0) != (b.affordableCount > 0)) {
      return a.affordableCount > 0 ? -1 : 1;
    }
    final cost = a.unitCost.compareTo(b.unitCost);
    return cost != 0 ? cost : a.label.compareTo(b.label);
  });
  return [...builds, ...offers];
}
