import '../farm/farm_rules.dart';
import 'shop_contract.dart';

enum ShopShelf {
  fences('Çit & Çalı', 'picketFence'),
  plants('Bitkiler', 'sunflowers'),
  seats('Oturma', 'bench'),
  buildings('Yapılar', 'toolShed'),
  decor('Süsler', 'gnome'),
  cats('Kedi köşesi', 'catHouse'),
  farm('Çiftlik', 'cropPlot'),
  seasonal('Mevsimlik', 'snowman');

  const ShopShelf(this.label, this.icon);
  final String label, icon;
}

/// Üretim yapıları (ateş çukuru dahil) hep Çiftlik rafındadır.
ShopShelf shelfOf(ShopItem item) => kFarmBuildings.contains(item.kind)
    ? ShopShelf.farm
    : _shelfByCategory(item);

/// Çiftlik rafının okunuş sırası: tarla ve ambar, hayvanlar, meyveler,
/// atölyeler.
int farmGroupOf(String kind) => switch (kind) {
      kCropPlot => 0,
      _ when kAnimalBuildings.contains(kind) => 2,
      _ when kFruitBuildings.contains(kind) => 3,
      _ when kMachines.contains(kind) => 4,
      _ => 1,
    };

ShopShelf _shelfByCategory(ShopItem item) => switch (item.category) {
      ShopCategory.fences => ShopShelf.fences,
      ShopCategory.plants || ShopCategory.trees => ShopShelf.plants,
      ShopCategory.buildings => ShopShelf.buildings,
      ShopCategory.farm => ShopShelf.farm,
      ShopCategory.cat => ShopShelf.cats,
      ShopCategory.seasonal => ShopShelf.seasonal,
      ShopCategory.furniture => switch (item.kind) {
          'bench' ||
          'heartBench' ||
          'swing' ||
          'hammock' ||
          'picnic' =>
            ShopShelf.seats,
          'apiary' => ShopShelf.buildings,
          'catStatue' => ShopShelf.cats,
          _ => ShopShelf.decor,
        },
      ShopCategory.lights => ShopShelf.decor,
    };

enum ShopSort {
  ascending('Fiyat ↑'),
  descending('Fiyat ↓'),
  newest('Yeni');

  const ShopSort(this.label);
  final String label;
}

/// Raftaki eşyalar. Çiftlik rafında önce [farmGroupOf] sırası, [sort] her
/// grubun içinde geçerlidir.
List<ShopItem> shelfItems(
    List<ShopItem> catalog, ShopShelf? shelf, ShopSort sort) {
  final items = [
    for (final (n, i) in catalog.indexed)
      if (shelf == null || shelfOf(i) == shelf) (n, i)
  ];
  items.sort((x, y) {
    final (an, a) = x;
    final (bn, b) = y;
    if (shelf == ShopShelf.farm) {
      final group = farmGroupOf(a.kind).compareTo(farmGroupOf(b.kind));
      if (group != 0) return group;
    }
    if (sort == ShopSort.newest) {
      return a.isNew == b.isNew ? an.compareTo(bn) : (a.isNew ? -1 : 1);
    }
    final order = a.price.compareTo(b.price);
    if (order == 0) return a.id.compareTo(b.id);
    return sort == ShopSort.ascending ? order : -order;
  });
  return [for (final (_, i) in items) i];
}
