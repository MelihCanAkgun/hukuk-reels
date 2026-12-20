import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_upgrade_groups.dart';

UpgradeCandidate bank(int id, {int level = 1, int? until}) => UpgradeCandidate(
    uid: 'b$id',
    kind: 'bench',
    variant: id % 2,
    label: 'Bank',
    level: level,
    price: 20,
    upgradeUntil: until);
void main() {
  test('Renkleri birleştirir, seviyeleri ayırır ve usta sayısını gözetir', () {
    final groups = groupUpgrades([
      for (int i = 0; i < 5; i++) bank(i),
      bank(5, level: 2),
      bank(6, level: 5)
    ], gold: 65, freeBuilders: 2, now: 0);
    expect(groups.length, 2);
    final g = groups.first;
    expect(g.variant, isNull);
    expect(g.label, 'Bank ×5');
    expect(g.totalCost, 100);
    expect(g.affordableCount, 3);
    expect(g.startableUids, ['b0', 'b1']);
    expect(groups.last.unitCost, 40);
  });
  test('Süren işler ayrı ve önce gelir, biten son seviye çıkar', () {
    final groups = groupUpgrades([
      bank(0),
      bank(1, level: 5, until: 360011),
      bank(2, level: 5, until: 11),
      bank(3, level: 5, until: 10)
    ], gold: 200, freeBuilders: 0, now: 10);
    expect(groups.map((g) => g.first.uid), ['b2', 'b1', 'b0']);
    expect(groups.first.left, const Duration(milliseconds: 1));
    expect(groups[1].rushCost, 2);
    expect(groups[1].fromLevel, 4);
    expect(groups[1].duration, const Duration(hours: 2));
    expect(groups[1].startableCount, 0);
    expect(groups.last.startableCount, 0);
  });
  test(
      'Anında yükseltme ustasız yapılır, ucuz ve alınabilir gruplar önce gelir',
      () {
    final groups = groupUpgrades([
      bank(1, level: 3),
      bank(0),
      for (int i = 0; i < 6; i++)
        UpgradeCandidate(
            uid: 'c$i', kind: 'hedge', label: 'Çalı', level: 1, price: 4)
    ], gold: 22, freeBuilders: 0, now: 0);
    expect(groups.map((g) => g.unitCost), [5, 20, 80]);
    expect(groups.first.startableCount, 4);
    expect(groups.first.duration, Duration.zero);
    expect(groups.last.affordableCount, 0);
  });
}
