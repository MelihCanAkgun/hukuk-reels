// Pazarın düzeni: raflar, rafların başlıklı bölümleri ve kartlardaki kısa
// "ne işe yarar" yazıları. Ekran bilmez; saf Dart.
import '../farm/farm_rules.dart';
import '../farm/farm_texts.dart';
import 'collectors.dart';
import 'shop_contract.dart';

/// Raflar, pazarda göründükleri sırayla.
enum ShopShelf {
  farm('Çiftlik', 'cropPlot'),
  useful('Yardımcılar', 'toolShed'),
  nature('Doğa', 'sunflowers'),
  fences('Çitler', 'picketFence'),
  decor('Süsler', 'fountain'),
  cats('Kedi köşesi', 'catHouse'),
  seasonal('Mevsimlik', 'snowman');

  const ShopShelf(this.label, this.icon);
  final String label, icon;
}

/// Rafın başlıklı bölümü.
enum ShopGroup {
  field(ShopShelf.farm, 'Tarla ve ambar', 'Ek, topla, sakla'),
  animals(ShopShelf.farm, 'Hayvanlar', 'Yemle, ürününü al'),
  fruit(ShopShelf.farm, 'Meyveler', 'Bir kez dik, hep topla'),
  workshops(ShopShelf.farm, 'Atölyeler', 'Ürünlerden yenisini yap'),
  boosters(
      ShopShelf.useful, 'Üretime destek', 'Hasadı artırır, işi hızlandırır'),
  trees(ShopShelf.nature, 'Ağaçlar', 'Fidanı sula, büyüsün'),
  flowers(ShopShelf.nature, 'Çiçekler', 'Bahçeye renk'),
  shrubs(ShopShelf.nature, 'Çalı ve otlar', 'Yeşil köşeler'),
  forest(ShopShelf.nature, 'Orman zemini', 'Taş, kütük, mantar'),
  fencing(ShopShelf.fences, 'Çit ve çalı çit', 'Peş peşe dizilir'),
  gates(ShopShelf.fences, 'Kemer', 'Yolun girişine'),
  lights(ShopShelf.decor, 'Işık ve bayrak', 'Akşamlar için'),
  seats(ShopShelf.decor, 'Oturma', 'İkinize mola yeri'),
  structures(ShopShelf.decor, 'Çeşme ve kameriye', 'Bahçenin gözdeleri'),
  statues(ShopShelf.decor, 'Heykel ve süs', 'Minik sürprizler'),
  birds(ShopShelf.decor, 'Kuş köşesi', 'Kuşlara yuva ve sofra'),
  village(ShopShelf.decor, 'Köy eşyası', 'Çiftlik havası'),
  cats(ShopShelf.cats, 'Kedinin eşyaları', 'Yuva, oyun, mama'),
  spring(ShopShelf.seasonal, 'İlkbahar', 'Yalnız ilkbaharda satılır'),
  summer(ShopShelf.seasonal, 'Yaz', 'Yalnız yazın satılır'),
  autumn(ShopShelf.seasonal, 'Sonbahar', 'Yalnız sonbaharda satılır'),
  winter(ShopShelf.seasonal, 'Kış', 'Yalnız kışın satılır');

  const ShopGroup(this.shelf, this.label, this.note);
  final ShopShelf shelf;
  final String label, note;
}

const _seasonGroups = [
  ShopGroup.spring,
  ShopGroup.summer,
  ShopGroup.autumn,
  ShopGroup.winter
];

/// Ürünün bölümü. Bilinmeyen yeni tür rafının en genel bölümüne düşer.
ShopGroup groupOf(ShopItem item) {
  if (item.seasons case final s? when s.isNotEmpty) {
    return _seasonGroups[s.first];
  }
  final kind = item.kind;
  if (kAnimalBuildings.contains(kind)) return ShopGroup.animals;
  if (kFruitBuildings.contains(kind)) return ShopGroup.fruit;
  if (kMachines.contains(kind)) return ShopGroup.workshops;
  if (kind == kCropPlot || kind == 'barn') return ShopGroup.field;
  if (kFarmAuras.containsKey(kind) || kind == 'toolShed') {
    return ShopGroup.boosters;
  }
  return switch (kind) {
    'gardenArch' => ShopGroup.gates,
    'bush' || 'roseBush' || 'tallGrass' || 'reeds' => ShopGroup.shrubs,
    'mushrooms' || 'rock' || 'stump' || 'log' => ShopGroup.forest,
    'bench' ||
    'heartBench' ||
    'swing' ||
    'hammock' ||
    'picnic' =>
      ShopGroup.seats,
    'birdhouse' || 'birdFeeder' || 'birdBath' => ShopGroup.birds,
    'gnome' || 'flamingo' || 'pinwheel' || 'sundial' => ShopGroup.statues,
    'catStatue' => ShopGroup.cats,
    _ => switch (item.category) {
        ShopCategory.fences => ShopGroup.fencing,
        ShopCategory.plants => ShopGroup.flowers,
        ShopCategory.trees => ShopGroup.trees,
        ShopCategory.lights => ShopGroup.lights,
        ShopCategory.buildings => ShopGroup.structures,
        ShopCategory.farm => ShopGroup.workshops,
        ShopCategory.cat => ShopGroup.cats,
        ShopCategory.seasonal => ShopGroup.winter,
        ShopCategory.furniture => ShopGroup.village,
      },
  };
}

ShopShelf shelfOf(ShopItem item) => groupOf(item).shelf;

/// Üretir, saklar, hızlandırır ya da altın biriktirir; değilse yalnız süstür.
bool isUseful(String kind) =>
    kFarmBuildings.contains(kind) ||
    kind == 'barn' ||
    kind == 'toolShed' ||
    kFarmAuras.containsKey(kind) ||
    kProducers.containsKey(kind);

const _purposes = {
  // Çiftlik
  'cropPlot': 'Tohum ek, ürün topla',
  'barn': 'Ambarın büyür',
  'chickenCoop': 'Yumurta verir',
  'cowShed': 'Süt verir',
  'sheepPen': 'Yün verir',
  'appleTree': 'Elma verir',
  'berryBush': 'Ahududu verir',
  'feedMill': 'Hayvanlara yem yapar',
  'windmill': 'Buğdayı un yapar',
  'firePit': 'Mısır, çorba, menemen',
  'stoneOven': 'Ekmek, kek ve turta',
  'jamPot': 'Meyveden reçel yapar',
  'dairy': 'Tereyağı ve peynir',
  'loom': 'Atkı, kazak, ayıcık',
  'pastryTable': 'Kurabiyeden aşk pastasına',
  // Yardımcılar
  'well': 'Yakın tarlayı sular',
  'scarecrow': 'Yakın tarlada ürün artar',
  'toolShed': 'Bütün işler hızlanır',
  'apiary': 'Bal altını biriktirir',
  // Doğa
  'fruitTree': 'Meyve altını biriktirir',
  'cherry': 'Kiraz altını biriktirir',
  'smallPine': 'Dört mevsim yeşil',
  'birch': 'Açık gövdeli, ince uzun',
  'oak': 'Koca gölgeli ağaç',
  'flowers': 'Yol kenarına renk',
  'lavender': 'Mor çiçek sırası',
  'sunflowers': 'Güneşe bakan sarılar',
  'flowerBed': 'Rengârenk bir tarh',
  'planter': 'Saksıda çiçekler',
  'heartFlowerBed': 'Kalp biçimli tarh',
  'tallGrass': 'Doğal çayır görünümü',
  'reeds': 'Su kenarına sazlık',
  'bush': 'Köşeleri yeşillendirir',
  'roseBush': 'Güllü romantik köşe',
  'mushrooms': 'Ağaç diplerine',
  'rock': 'Yosunlu bahçe taşı',
  'stump': 'Kesilmiş ağaç kökü',
  'log': 'Devrilmiş kütük',
  // Çitler
  'picketFence': 'Bahçeyi çevirir',
  'hedge': 'Yeşil duvar örer',
  'gardenArch': 'Güllü giriş kapısı',
  // Süsler
  'lamp': 'Akşam yolu aydınlatır',
  'stoneLantern': 'Geceye yumuşak ışık',
  'bunting': 'Şenlik bayrakları',
  'bench': 'İki kişilik mola',
  'heartBench': 'İkiniz için romantik mola',
  'swing': 'İkinize sallanma köşesi',
  'hammock': 'Ağaç altı uykusu',
  'picnic': 'Çimlerde atıştırma',
  'fountain': 'Meydana su sesi',
  'gazebo': 'Gölgeli buluşma yeri',
  'gnome': 'Çiçeklerin bekçisi',
  'flamingo': 'Tek ayaklı pembe konuk',
  'pinwheel': 'Rüzgârda döner',
  'sundial': 'Güneşle saati söyler',
  'birdhouse': 'Kuşlara yuva',
  'birdFeeder': 'Kuşlara yem sofrası',
  'birdBath': 'Kuşlara minik havuz',
  'barrel': 'Yağmur suyu fıçısı',
  'crates': 'Üst üste tahta kasalar',
  'haystack': 'Saman balyası',
  'mailbox': 'Bahçenin posta kutusu',
  'signpost': 'Yol gösteren tabela',
  'woodpile': 'İstiflenmiş odunlar',
  'barrow': 'Eski el arabası',
  // Kedi
  'catHouse': 'Kedinin yuvası',
  'catTree': 'Tırmanma kulesi',
  'catBed': 'Yumuşacık yatak',
  'foodBowl': 'Mama kabı',
  'catStatue': 'Taştan patili nöbetçi',
  // Mevsimlik
  'tulipBed': 'Lalelerle bahar',
  'parasol': 'Yaz gölgeliği',
  'kiddiePool': 'Serin çocuk havuzu',
  'jackLantern': 'Gece gülen yüz',
  'leafPile': 'Sonbahar renkleri',
  'snowCat': 'Kar yığınından patiler',
  'sled': 'Kırmızı kış kızağı',
  'snowman': 'Havuç burunlu dost',
  'bigPine': 'Süslenen dev çam',
};

/// Karttaki kısa amaç satırı (en çok [kPurposeMax] harf).
String kindPurpose(String kind) =>
    _purposes[kind] ?? farmUseText(kind) ?? 'Bahçeye süs';
const int kPurposeMax = 26;

enum ShopSort {
  ascending('Fiyat ↑'),
  descending('Fiyat ↓'),
  newest('Yeni');

  const ShopSort(this.label);
  final String label;
}

/// Başlığı ve ürünleriyle bir bölüm.
typedef ShopSection = ({ShopGroup group, List<ShopItem> items});

/// [shelf] rafının (null: hepsi) dolu bölümleri; [sort] bölümün içinde
/// geçerlidir. [season] verilirse o mevsimin bölümü mevsimliklerin başına
/// geçer (0 ilkbahar … 3 kış).
List<ShopSection> shopSections(
    List<ShopItem> catalog, ShopShelf? shelf, ShopSort sort,
    {int? season}) {
  final by = <ShopGroup, List<(int, ShopItem)>>{};
  for (final (n, i) in catalog.indexed) {
    final g = groupOf(i);
    if (shelf == null || g.shelf == shelf) (by[g] ??= []).add((n, i));
  }
  int compare((int, ShopItem) x, (int, ShopItem) y) {
    final (an, a) = x;
    final (bn, b) = y;
    if (sort == ShopSort.newest) {
      return a.isNew == b.isNew ? an.compareTo(bn) : (a.isNew ? -1 : 1);
    }
    final order = a.price.compareTo(b.price);
    if (order == 0) return a.id.compareTo(b.id);
    return sort == ShopSort.ascending ? order : -order;
  }

  final now = season == null ? null : _seasonGroups[season];
  // Mevsimlikler şimdiki mevsimden başlayıp takvim sırasıyla döner.
  int rank(ShopGroup g) => now == null || g.shelf != ShopShelf.seasonal
      ? g.index
      : ShopGroup.spring.index + (g.index - now.index) % 4;
  final groups = by.keys.toList()..sort((a, b) => rank(a) - rank(b));
  return [
    for (final g in groups)
      (group: g, items: [for (final (_, i) in by[g]!..sort(compare)) i])
  ];
}

/// Raftaki ürünler, bölüm sırasıyla düz liste.
List<ShopItem> shelfItems(
        List<ShopItem> catalog, ShopShelf? shelf, ShopSort sort) =>
    [for (final s in shopSections(catalog, shelf, sort)) ...s.items];
