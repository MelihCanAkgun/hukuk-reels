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

ShopShelf shelfOf(ShopItem item) => switch (item.category) {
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

List<ShopItem> shelfItems(
    List<ShopItem> catalog, ShopShelf? shelf, ShopSort sort) {
  final items =
      catalog.where((i) => shelf == null || shelfOf(i) == shelf).toList();
  if (sort == ShopSort.newest) {
    return [...items.where((i) => i.isNew), ...items.where((i) => !i.isNew)];
  }
  return items
    ..sort((a, b) {
      final order = a.price.compareTo(b.price);
      if (order == 0) return a.id.compareTo(b.id);
      return sort == ShopSort.ascending ? order : -order;
    });
}
