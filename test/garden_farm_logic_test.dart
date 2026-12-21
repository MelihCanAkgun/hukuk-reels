import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';
import 'package:hukuk_reels/features/garden/garden_farm.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';

void main() {
  test('Kümesin üç yürüyüş yolu da boş zeminde ve yakın kalır', () {
    final layout = GardenLayout(0, moves: {
      for (final it in GardenLayout(0).items)
        if (it.x > 280 && it.y > 300)
          it.uid: GardenMove(it.uid, 0, 0, 0, kind: kGoneKind),
      'shop-1': const GardenMove('shop-1', 350, 360, 1, kind: 'chickenCoop'),
      'shop-2': const GardenMove('shop-2', 375, 380, 1, kind: 'cropPlot'),
    });
    final coop = layout.itemByUid('shop-1')!;
    final paths = layout.chickenRuns(coop);
    expect(paths, hasLength(3));
    for (final (left, right, y) in paths) {
      final dy = y - layout.ground - coop.y;
      for (var x = left; x <= right; x++) {
        final dx = x - coop.x;
        expect(dx * dx + dy * dy, lessThanOrEqualTo(28 * 28));
        expect(
            layout.isWorldSpotFree(x.toDouble(), y.toDouble(), pad: 3), isTrue);
      }
    }
  });
  const plot = GardenItem('shop-1', 'cropPlot', 100, 100);
  const well = GardenItem('well', 'well', 148, 100);
  const shed = GardenItem('woodshed-shed', 'toolShed', 10, 10);
  const adopted = GardenItem('shop-2', 'well', 160, 100);
  const inv = InventoryItem(
      id: 2,
      kind: 'well',
      variant: 0,
      price: 0,
      boughtBy: 1,
      at: 0,
      level: 3,
      upgradeUntil: 100,
      placedUid: 'shop-2',
      free: true);
  test('Köy, sahiplenme, süren yükseltme ve çanta', () {
    final placed = {adopted.uid: inv};
    expect(farmLevelOf(well, placed, 110), 1);
    expect(farmLevelOf(adopted, placed, 90), 2);
    expect(farmLevelOf(adopted, placed, 100), 3);
    expect(
        farmLevelOf(adopted, {adopted.uid: inv.copyWith(placedUid: null)}, 110),
        1);
  });
  test('Ayak uzaklığı, sınır, düzey ve tekil etkiler', () {
    final items = [
      well,
      adopted,
      const GardenItem('field', 'scarecrow', 100, 60),
      const GardenItem('orchard', 'apiary', 140, 100)
    ];
    expect(
        nearAuras(plot, items, farmLevelOf), ['well', 'scarecrow', 'apiary']);
    expect(
        nearAuras(plot, [well.moved(148, 101), adopted], farmLevelOf), isEmpty);
    expect(nearAuras(plot, [adopted], (_) => 2), ['well']);
  });
  test('Yalnız yerleşimdeki en yüksek kulübe', () {
    expect(shedLevelOf([plot], farmLevelOf), 1);
    expect(shedLevelOf([shed], farmLevelOf), 1);
    expect(
        shedLevelOf(
            [plot, const GardenItem('shop-3', 'toolShed', 20, 20), shed],
            (i) => i == plot
                ? 5
                : i == shed
                    ? 1
                    : 3),
        3);
  });
}
