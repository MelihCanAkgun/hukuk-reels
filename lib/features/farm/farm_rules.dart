// ORTAK SÖZLEŞME: Çiftlik (tarla, ürünler, tarifler, ambar, siparişler).
// Orkestra şefinin dosyası; ajanlar okur, DEĞİŞTİRMEZ. Sunucudaki
// backend/src/farm_rules.js ile birebir aynı sayılar (eşitlik testi okur).
//
// Döngü (Hay Day / CoC karışımı, ikinize ortak):
//   1. Tarlaya (cropPlot) tohum ek: tohum altınla alınır, ekin gerçek
//      zamanla olgunlaşır. Sulanan ekin %25 hızlı olgunlaşır (bir kez).
//   2. Olgun ekini hasat et: ürün AMBARA (ortak depo) girer.
//   3. Yem değirmeni ekinden YEM yapar; hayvanlar (kümes, ahır, ağıl) yemle
//      yumurta, süt, yün verir. Ağaç ve çalılar kendiliğinden meyve verir.
//      Bunlar (tarla, hayvan, meyve) aynı anda TEK iş yapar (FarmState.jobs).
//      ATÖLYELER ([kMachines]) ürünleri işler ve KUYRUK alır: aynı yapıya
//      [queueSlots] kadar iş sıralanır, sırayla pişer (FarmState.queues).
//   4. Sipariş panosundaki siparişleri ambardan doldur: altın + aşk puanı.
//      Aşk puanı bahçe seviyesini yükseltir; seviye yeni ekinleri ve
//      yapıları açar ve "bereket" verir (her seviye %1 hızlı üretim).
//      Hasat ve üretim de küçük aşk puanı verir ([jobXp]).
//   5. Ziyaretçiler ([kVisitors]) bahçeye gelip tek ürün ister. Balon
//      ([kBalloonCrates] sandık) arada iner; sandıkları ikiniz doldurursunuz.
//   6. Tüccar ([kMerchantLevel]) ara sıra uğrar, eksik malzemeyi altınla satar.
//   7. Bahçe ayarları (farm_settings.dart) mevsimi, havayı, meyve kuralını ve
//      sipariş zorluğunu İKİNİZ için değiştirir. İstekler yalnız o an
//      üretilebilen ürünlerden gelir.
//   8. Ağaç kesme, temizlik ve marangoz: ../garden/garden_wood.dart. Sayaçlar:
//      'clear' (temizlenen/kesilen), 'good:wood' (odun), 'build' (marangoz).
//   9. Görev defteri: Ari'nin dosyaları ([kStorySteps]), günlük görevler
//      ([kDailyPool]) ve rozetler ([kBadges]). Hepsi sayaçlardan
//      (FarmState.stats) hesaplanır.
//
// SÜSLER İŞE YARAR (yarıçap, ayak noktaları arası uzaklık, köy birimi):
//   kuyu     : yakınındaki tarlaya ekilen ekin kendiliğinden sulanmış başlar.
//   korkuluk : yakınındaki tarlanın hasadı düzeye göre +1..3.
//   arı kovanı: yakınındaki tarlada ÇİÇEK açan ekinlerin hasadı +1.
//   alet kulübesi: bütün üretim seviye başına %4 hızlı (en yüksek kulübe).
// Yakınlık İSTEMCİDE hesaplanır ve ekerken sunucuya `near` listesiyle
// bildirilir (köy yerleşimi yalnız istemcide; ikiniz için hile derdi yok).
// Korkuluk düzeyini ve menzilini sunucu ayrıca yerleşimden hesaplar.
//
// Süreler ms, ödüller altın. Hiçbir yerde `1 << 40` gibi büyük kaydırma
// kullanılmaz (web'de 0 olur).

import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../garden/garden_lands.dart';
import '../garden/garden_wood.dart' show kWood;
import 'farm_settings.dart';

const int _min = 60 * 1000;

/// Bir ürün (ambarda tutulan mal).
@immutable
class FarmGood {
  const FarmGood(this.id, this.label, this.value);
  final String id;

  /// Türkçe ad (tekil, küçük harfle cümle içinde de kullanılabilir).
  final String label;

  /// Altın değeri: sipariş ödülü ve satış fiyatı bundan hesaplanır.
  final int value;
}

/// Bütün ürünler, gösterim sırasıyla (önce ekinler, sonra işlenmişler).
const List<FarmGood> kFarmGoods = [
  FarmGood('wheat', 'Buğday', 1),
  FarmGood('carrot', 'Havuç', 2),
  FarmGood('corn', 'Mısır', 3),
  FarmGood('tomato', 'Domates', 5),
  FarmGood('strawberry', 'Çilek', 8),
  FarmGood('pumpkin', 'Balkabağı', 14),
  FarmGood('egg', 'Yumurta', 3),
  FarmGood('flour', 'Un', 3),
  FarmGood('bread', 'Ekmek', 6),
  FarmGood('roastedCorn', 'Közde mısır', 9),
  FarmGood('carrotCake', 'Havuçlu kek', 16),
  FarmGood('tomatoSoup', 'Domates çorbası', 16),
  FarmGood('pumpkinPie', 'Balkabağı turtası', 40),
  FarmGood('strawberryCake', 'Çilekli pasta', 45),
  FarmGood('feed', 'Yem', 2),
  FarmGood('apple', 'Elma', 6),
  FarmGood('raspberry', 'Ahududu', 9),
  FarmGood('milk', 'Süt', 8),
  FarmGood('wool', 'Yün', 14),
  FarmGood('menemen', 'Menemen', 26),
  FarmGood('appleJam', 'Elma reçeli', 24),
  FarmGood('berryJam', 'Ahududu reçeli', 34),
  FarmGood('butter', 'Tereyağı', 20),
  FarmGood('cheese', 'Peynir', 30),
  FarmGood('applePie', 'Elmalı turta', 36),
  FarmGood('cheesePide', 'Peynirli pide', 55),
  FarmGood('scarf', 'Atkı', 38),
  FarmGood('sweater', 'Kazak', 75),
  // Çok aşamalı ürünler (pasta tezgâhı ve dokuma)
  FarmGood('butterCookie', 'Tereyağlı kurabiye', 18),
  FarmGood('raspberryTart', 'Ahududulu tart', 75),
  FarmGood('breakfastPlate', 'Köy kahvaltısı', 108),
  FarmGood('cheesecake', 'Çilekli cheesecake', 120),
  FarmGood('weddingCake', 'Kat kat aşk pastası', 160),
  FarmGood('teddy', 'Örgü ayıcık', 100),
  // Ağaçtan kesilir, marangozda harcanır; ambarda yer kaplamaz ([kNoRoom]).
  FarmGood(kWood, 'Odun', 4),
];

final Map<String, FarmGood> kFarmGoodById = {
  for (final g in kFarmGoods) g.id: g,
};

/// Bir tarif: [building] yapısında [inputs] harcanır, [minutes] sonra
/// [output] üründen [out] adet çıkar. Ekinlerde yapı `cropPlot`, girdi yok,
/// bedel [seedGold] altın; [flowering] çiçek açan ekin (arı kovanı bonusu).
/// Tarif kimliği her zaman çıktı ürününün kimliğidir.
@immutable
class FarmRecipe {
  const FarmRecipe(
    this.building,
    this.output,
    this.out,
    this.minutes,
    this.unlockLevel, {
    this.inputs = const {},
    this.seedGold = 0,
    this.flowering = false,
  });
  final String building, output;
  final int out, minutes, unlockLevel, seedGold;
  final Map<String, int> inputs;
  final bool flowering;

  String get id => output;
  bool get isCrop => building == kCropPlot;
  bool get isMachine => kMachines.contains(building);
}

const String kCropPlot = 'cropPlot';

/// Atölyeler: iş KUYRUĞU alır (FarmState.queues). Öteki üretim yapıları
/// (tarla, hayvan, meyve) tek işlidir (FarmState.jobs).
const Set<String> kMachines = {
  'feedMill',
  'windmill',
  'firePit',
  'stoneOven',
  'jamPot',
  'dairy',
  'loom',
  'pastryTable',
};

/// Hayvan yapıları (yem ister) ve kendiliğinden meyve verenler.
const Set<String> kAnimalBuildings = {'chickenCoop', 'cowShed', 'sheepPen'};
const Set<String> kFruitBuildings = {'appleTree', 'berryBush'};

/// Atölyenin kuyruk boyu (süren ve toplanmayı bekleyen işler dahil).
int queueSlots(int buildingLevel) => 1 + buildingLevel.clamp(1, 5);

/// Bütün tarifler (ekinler dahil), yapıya ve açılma seviyesine göre sıralı.
const List<FarmRecipe> kFarmRecipes = [
  // Ekinler (tarla). out = 1. seviye tarlada hasat.
  FarmRecipe(kCropPlot, 'wheat', 3, 5, 1, seedGold: 1),
  FarmRecipe(kCropPlot, 'carrot', 3, 20, 1, seedGold: 2),
  FarmRecipe(kCropPlot, 'corn', 3, 60, 2, seedGold: 3),
  FarmRecipe(kCropPlot, 'tomato', 3, 120, 3, seedGold: 5, flowering: true),
  FarmRecipe(kCropPlot, 'strawberry', 3, 240, 4, seedGold: 8, flowering: true),
  FarmRecipe(kCropPlot, 'pumpkin', 2, 480, 6, seedGold: 12, flowering: true),
  // Kümes
  FarmRecipe('chickenCoop', 'egg', 2, 20, 2, inputs: {'feed': 1}),
  // Ahır ve ağıl
  FarmRecipe('cowShed', 'milk', 2, 60, 4, inputs: {'feed': 2}),
  FarmRecipe('sheepPen', 'wool', 2, 180, 7, inputs: {'feed': 3}),
  // Meyveler (girdisiz)
  FarmRecipe('appleTree', 'apple', 3, 180, 3),
  FarmRecipe('berryBush', 'raspberry', 3, 240, 5),
  // Yem değirmeni
  FarmRecipe('feedMill', 'feed', 3, 5, 2, inputs: {'wheat': 2, 'corn': 1}),
  // Yel değirmeni
  FarmRecipe('windmill', 'flour', 2, 15, 1, inputs: {'wheat': 3}),
  // Ateş çukuru
  FarmRecipe('firePit', 'roastedCorn', 1, 10, 2, inputs: {'corn': 2}),
  FarmRecipe('firePit', 'tomatoSoup', 1, 30, 3,
      inputs: {'tomato': 2, 'carrot': 2}),
  FarmRecipe('firePit', 'menemen', 1, 25, 4, inputs: {'tomato': 2, 'egg': 2}),
  // Taş fırın
  FarmRecipe('stoneOven', 'bread', 1, 20, 3, inputs: {'wheat': 3}),
  FarmRecipe('stoneOven', 'carrotCake', 1, 40, 3,
      inputs: {'carrot': 3, 'egg': 1, 'wheat': 2}),
  FarmRecipe('stoneOven', 'strawberryCake', 1, 120, 4,
      inputs: {'flour': 2, 'egg': 2, 'strawberry': 3}),
  FarmRecipe('stoneOven', 'pumpkinPie', 1, 90, 6,
      inputs: {'pumpkin': 1, 'egg': 2, 'wheat': 3}),
  FarmRecipe('stoneOven', 'applePie', 1, 60, 5,
      inputs: {'apple': 3, 'flour': 2, 'egg': 1}),
  FarmRecipe('stoneOven', 'cheesePide', 1, 45, 7,
      inputs: {'flour': 2, 'cheese': 1, 'tomato': 2}),
  // Reçel ocağı
  FarmRecipe('jamPot', 'appleJam', 1, 45, 4, inputs: {'apple': 3}),
  FarmRecipe('jamPot', 'berryJam', 1, 60, 5, inputs: {'raspberry': 3}),
  // Mandıra
  FarmRecipe('dairy', 'butter', 1, 20, 5, inputs: {'milk': 2}),
  FarmRecipe('dairy', 'cheese', 1, 45, 6, inputs: {'milk': 3}),
  // Dokuma tezgâhı
  FarmRecipe('loom', 'scarf', 1, 90, 8, inputs: {'wool': 2}),
  FarmRecipe('loom', 'sweater', 1, 180, 10, inputs: {'wool': 4}),
  FarmRecipe('loom', 'teddy', 1, 150, 9, inputs: {'scarf': 1, 'wool': 3}),
  // Pasta tezgâhı: başka atölyelerin ürünlerini birleştirir
  FarmRecipe('pastryTable', 'butterCookie', 2, 30, 6,
      inputs: {'flour': 2, 'butter': 1, 'egg': 1}),
  FarmRecipe('pastryTable', 'raspberryTart', 1, 75, 7,
      inputs: {'flour': 2, 'butter': 1, 'berryJam': 1}),
  FarmRecipe('pastryTable', 'breakfastPlate', 1, 20, 8,
      inputs: {'menemen': 1, 'bread': 1, 'cheese': 1, 'appleJam': 1}),
  FarmRecipe('pastryTable', 'cheesecake', 1, 100, 8,
      inputs: {'cheese': 1, 'butterCookie': 2, 'strawberry': 3, 'egg': 2}),
  FarmRecipe('pastryTable', 'weddingCake', 1, 180, 10,
      inputs: {'strawberryCake': 1, 'butter': 2, 'berryJam': 1, 'flour': 2}),
];

final Map<String, FarmRecipe> kFarmRecipeById = {
  for (final r in kFarmRecipes) r.id: r,
};

/// Ürünün aşama derinliği: tarla, meyve ve hayvan ürünü 0; atölye ürünü en
/// derin malzemesinin bir fazlası (un 1, çilekli pasta 2, aşk pastası 3).
int goodDepth(String good) {
  final r = kFarmRecipeById[good];
  if (r == null || !r.isMachine) return 0;
  return 1 + r.inputs.keys.map(goodDepth).reduce(math.max);
}

/// Üretim yapan türler (tarla dahil).
const Set<String> kFarmBuildings = {
  kCropPlot,
  ...kAnimalBuildings,
  ...kFruitBuildings,
  ...kMachines,
};

/// [building] yapısının tarifleri, listedeki sırayla.
List<FarmRecipe> recipesOf(String building) => [
      for (final r in kFarmRecipes)
        if (r.building == building) r
    ];

// ── Yeni market türleri ──

/// Çiftlik türlerinin markette açıldığı bahçe seviyesi (burada olmayan
/// türler her zaman açık).
const Map<String, int> kFarmKindUnlock = {
  kCropPlot: 1,
  'barn': 1,
  'chickenCoop': 2,
  'stoneOven': 3,
  'feedMill': 2,
  'appleTree': 3,
  'jamPot': 4,
  'cowShed': 4,
  'dairy': 5,
  'berryBush': 5,
  'sheepPen': 7,
  'loom': 8,
  'pastryTable': 6,
};

/// Türden en çok kaç tane sahip olunabilir (çanta + bahçe). Tarla sayısı
/// bahçe seviyesiyle artar.
int farmKindLimit(String kind, int gardenLevel) => switch (kind) {
      kCropPlot => math.min(36, 5 + gardenLevel),
      'chickenCoop' || 'cowShed' || 'sheepPen' => 2,
      'stoneOven' || 'feedMill' || 'jamPot' => 2,
      'appleTree' || 'berryBush' => math.min(8, 2 + gardenLevel ~/ 4),
      'dairy' || 'loom' || 'pastryTable' || 'barn' => 1,
      _ => 1 << 20,
    };

// ── Ambar ──

/// Ambar yokken ortak depo sınırı.
const int kStoreBase = 50;

/// Ambar seviyesine göre (1..5) depo sınırı; birden çok ambar sayılmaz,
/// bahçedeki en yüksek seviyeli ambar geçerlidir.
const List<int> kBarnCapacity = [120, 170, 230, 300, 400];

/// [barnLevel] 0 = ambar yok.
int storeCapacity(int barnLevel) =>
    barnLevel <= 0 ? kStoreBase : kBarnCapacity[math.min(5, barnLevel) - 1];

// ── Süre ve hasat ──

/// Sulanan ekinin süre çarpanı.
const double kWaterMul = 0.75;

/// Alet kulübesi: seviye başına hızlanma.
const double kShedPerLevel = 0.04;

/// Bereket: bahçe seviyesi başına hızlanma (en çok 29 seviye).
const double kBlessPerLevel = 0.01;

/// Üretim yapısı seviyesi başına hızlanma (tarla hariç).
const double kBuildingPerLevel = 0.08;

/// En kısa iş süresi.
const int kMinJobMs = _min;

/// İşin süresi (ms). [shedLevel] 0 = kulübe yok. Tarlada [buildingLevel]
/// süreyi değiştirmez (tarla seviyesi hasadı artırır). [watered] yalnız
/// ekinlerde anlamlıdır.
int jobMs(
  FarmRecipe r, {
  required int buildingLevel,
  required int gardenLevel,
  required int shedLevel,
  LandPerk? perk,
  bool watered = false,
}) {
  var mul = 1 - kShedPerLevel * shedLevel.clamp(0, 5);
  mul *= 1 - kBlessPerLevel * (gardenLevel - 1).clamp(0, 29);
  if (!r.isCrop) mul *= 1 - kBuildingPerLevel * (buildingLevel - 1).clamp(0, 4);
  if (r.isCrop && (watered || perk == LandPerk.creek)) mul *= kWaterMul;
  if (r.isCrop && perk == LandPerk.fertile) mul *= kLandFertileMul;
  if (perk == LandPerk.sunny && kLandSunnyKinds.contains(r.building)) {
    mul *= kLandSunnyMul;
  }
  return math.max(kMinJobMs, (r.minutes * _min * mul).round());
}

/// Sonradan sulamada kalan süre: hazır olma anı öne çekilir.
int wateredReadyAt(int readyAt, int now) =>
    readyAt <= now ? readyAt : now + ((readyAt - now) * kWaterMul).round();

int scarecrowBonus(int level) => (level.clamp(1, 5) + 1) ~/ 2;

/// Çıkacak adet. Tarla, hayvan ve meyvede seviye ~/ 2 eklenir (2-3: +1,
/// 4-5: +2); atölyede seviye hız ve kuyruk verir. Korkuluk +1..3, çiçek
/// açan ekine arı kovanı +1; Geniş Çayır hayvana, Meyve Bahçesi meyveye +1.
int jobYield(
  FarmRecipe r, {
  required int buildingLevel,
  bool nearScarecrow = false,
  int scarecrowLevel = 1,
  LandPerk? perk,
  bool nearApiary = false,
}) {
  if (r.isMachine) return r.out;
  if (!r.isCrop) {
    return r.out +
        buildingLevel.clamp(1, 5) ~/ 2 +
        (perk == LandPerk.meadow && kAnimalBuildings.contains(r.building)
            ? 1
            : 0) +
        (perk == LandPerk.orchard && kFruitBuildings.contains(r.building)
            ? 1
            : 0);
  }
  return r.out +
      buildingLevel.clamp(1, 5) ~/ 2 +
      (nearScarecrow ? scarecrowBonus(scarecrowLevel) : 0) +
      (nearApiary && r.flowering ? 1 : 0) +
      (perk == LandPerk.blossom && r.flowering ? 1 : 0);
}

/// Hasatta / toplamada kazanılan aşk puanı (iş başına). Kısa işler vermez.
int jobXp(FarmRecipe r) =>
    r.minutes < 20 ? 0 : 1 + (kFarmGoodById[r.id]!.value * r.out) ~/ 40;

/// Süren işi hemen bitirme bedeli (altın): başlayan her 10 dakika 1 altın.
int farmRushCost(int leftMs) => math.max(1, (leftMs / (10 * _min)).ceil());

// ── Yakınlık (süsler işe yarar) ──

/// Etki eden süs türleri ve yarıçapları: (1. seviye, seviye başına artış).
const Map<String, (int base, int perLevel)> kFarmAuras = {
  'well': (48, 12),
  'scarecrow': (40, 16),
  'apiary': (40, 10),
};

int auraRadius(String kind, int level) {
  final a = kFarmAuras[kind];
  if (a == null) return 0;
  return a.$1 + a.$2 * (level.clamp(1, 5) - 1);
}

/// Ayak noktaları arası uzaklık yarıçap içinde mi (sınır dahil).
bool inAura(String kind, int level, int ax, int ay, int px, int py) {
  final r = auraRadius(kind, level);
  final dx = ax - px, dy = ay - py;
  return dx * dx + dy * dy <= r * r;
}

// ── Siparişler ──

/// Aynı anda açık sipariş sayısı (bahçe seviyesine göre).
int orderSlots(int gardenLevel) =>
    3 + (gardenLevel >= 5 ? 1 : 0) + (gardenLevel >= 10 ? 1 : 0);

/// Doldurulan siparişin yerine yenisi bu kadar sonra gelir.
const int kOrderNextMs = 5 * _min;

/// Atılan (vazgeçilen) siparişin yerine yenisi bu kadar sonra gelir.
const int kOrderSkipMs = 20 * _min;

/// Çiftlikten (sipariş + satış + ziyaretçi + balon sandığı) günlük toplam
/// altın, ikinize ortak. Görev, rozet ve balon ikramiyesi sınıra girmez.
/// Sınıra gelince sipariş yine doldurulur: aşk puanı tam, altın kalan kadar.
const int kFarmGoldDailyCap = 1500;

/// Siparişte en çok kaç çeşit ve bir çeşitten en çok kaç adet.
const int kOrderMaxKinds = 4;
const int kOrderMaxQty = 12;

const int kOrderStarGold = 150;
const int kOrderPushMin = 6;
const double kOrderPushChance = 1 / 3;
int orderDifficulty(int level, int plots, int buildingLevels) =>
    level + plots ~/ 2 + buildingLevels;
int orderKinds(int d) => math.min(kOrderMaxKinds, 1 + d ~/ 5);
int orderQty(int d) => math.min(kOrderMaxQty, 2 + d ~/ 3);

/// Çeşidin atölye ürünü olma olasılığı ([mode]: bahçe ayarı).
double processedChance(int d, [FarmOrderMode mode = FarmOrderMode.balanced]) =>
    switch (mode) {
      FarmOrderMode.easy => math.min(0.4, d / 40),
      FarmOrderMode.balanced => math.min(0.85, 0.25 + d / 30),
      FarmOrderMode.master => math.min(1.0, 0.5 + d / 25),
    };

/// Atölye ürünleri arasında [depth] derinliğindekinin seçilme ağırlığı.
double orderDepthWeight(int depth, FarmOrderMode mode) => switch (mode) {
      FarmOrderMode.easy => 1 / (1 + depth),
      FarmOrderMode.balanced => 1.0 + depth,
      FarmOrderMode.master => (1.0 + depth) * (1 + depth),
    };

/// Özel siparişler: aynı sofraya ait ürünler, üstünde adı yazar ve
/// [kOrderThemeMul] kat öder. En az iki ürünü üretilebiliyorsa gelir.
class FarmOrderTheme {
  const FarmOrderTheme(this.id, this.label, this.goods);
  final String id, label;
  final List<String> goods;
}

const List<FarmOrderTheme> kOrderThemes = [
  FarmOrderTheme('breakfast', 'Köy kahvaltısı', [
    'breakfastPlate',
    'bread',
    'cheese',
    'butter',
    'appleJam',
    'berryJam',
    'menemen'
  ]),
  FarmOrderTheme('wedding', 'Nikâh masası', [
    'weddingCake',
    'cheesecake',
    'strawberryCake',
    'raspberryTart',
    'butterCookie'
  ]),
  FarmOrderTheme('canteen', 'Adliye kantini',
      ['cheesePide', 'tomatoSoup', 'roastedCorn', 'bread', 'butterCookie']),
  FarmOrderTheme('winter', 'Kış sandığı',
      ['teddy', 'sweater', 'scarf', 'berryJam', 'appleJam', 'tomatoSoup']),
  FarmOrderTheme('tea', 'Beş çayı', [
    'raspberryTart',
    'applePie',
    'pumpkinPie',
    'carrotCake',
    'butterCookie'
  ]),
];
final Map<String, FarmOrderTheme> kOrderThemeById = {
  for (final t in kOrderThemes) t.id: t,
};
const double kOrderThemeChance = 0.3;
const double kOrderThemeMul = 1.25;
int orderVolume(int capacity, bool push) =>
    (capacity * (push ? 0.9 : 0.7)).floor();

int orderBatch(int d, FarmRecipe r, bool push, double roll) {
  final max =
      (orderQty(d) / (r.isCrop ? 1 : math.sqrt(kFarmGoodById[r.id]!.value / 3)))
          .ceil();
  return push ? max : max - (roll * max / 3).floor();
}

/// Her 100 değer için 10 altın ek prim.
int orderGold(int worth) => (worth * 1.5).round() + 2 + worth ~/ 100 * 10;
int orderCharm(int worth) => 1 + worth ~/ 25;

/// Ambardan satış birim fiyatı.
int sellPrice(String good) =>
    math.max(1, (kFarmGoodById[good]?.value ?? 0) ~/ 2);

// ── Ziyaretçiler ──

/// Bahçeye uğrayan köylüler. [hello] kısa selam (konuşma balonu/kart).
class FarmVisitorKind {
  const FarmVisitorKind(this.id, this.name, this.hello);
  final String id, name, hello;
}

const List<FarmVisitorKind> kVisitors = [
  FarmVisitorKind('hakim', 'Hâkim Selma', 'Duruşma arasında uğradım!'),
  FarmVisitorKind('katip', 'Kâtip Orhan', 'Tutanağa geçsin: çok acıktım.'),
  FarmVisitorKind('postaci', 'Postacı Rıfat', 'Mektup yok ama iştahım var!'),
  FarmVisitorKind('teyze', 'Nermin Teyze', 'Kolay gelsin yavrularım.'),
  FarmVisitorKind('cocuk', 'Minik Ece', 'Bundan biraz alabilir miyim?'),
  FarmVisitorKind('asci', 'Aşçı Kemal', 'En tazesi sizde diyorlar.'),
  FarmVisitorKind('ressam', 'Ressam Deniz', 'Bahçeniz tablo gibi!'),
  FarmVisitorKind('kaptan', 'Kaptan Barış', 'Yola çıkmadan alayım.'),
];

final Map<String, FarmVisitorKind> kVisitorById = {
  for (final v in kVisitors) v.id: v,
};

/// Aynı anda bahçede olabilecek ziyaretçi sayısı.
int visitorSlots(int gardenLevel) =>
    1 + (gardenLevel >= 4 ? 1 : 0) + (gardenLevel >= 8 ? 1 : 0);

/// Uğurlanan (satılan) ve geri çevrilen ziyaretçinin yerine yenisi.
const int kVisitorNextMs = 8 * _min;
const int kVisitorSkipMs = 3 * _min;

/// Ziyaretçi bu kadar bekler, sonra yerine başkası gelir.
const int kVisitorStayMs = 8 * 60 * _min;

/// Ziyaretçinin ödediği altın (satıştan iyi, siparişten az).
int visitorGold(String good, int qty) =>
    math.max(2, (kFarmGoodById[good]!.value * qty * 13 / 10).round());

/// Bir ziyaretçinin en çok isteyeceği adet: pahalı ürün az istenir.
int visitorMaxQty(String good) =>
    (24 ~/ (kFarmGoodById[good]!.value + 3)).clamp(1, 6);

// ── Tüccar ──

const int kMerchantLevel = 3;
const int kMerchantOffers = 5;

/// Tezgâhını açınca bu kadar kalır. Gidince [kMerchantAwayMinMs]..
/// [kMerchantAwayMaxMs] arası rastgele bir süre sonra döner. Geldiğini kimse
/// görmediyse beklemiş sayılır (süre ilk görülünce başlar).
const int kMerchantStayMs = 3 * 60 * _min;
const int kMerchantAwayMinMs = 5 * 60 * _min;
const int kMerchantAwayMaxMs = 9 * 60 * _min;

/// En çok bu derinlikte ürün satar: son ürünü hep siz yaparsınız.
const int kMerchantMaxDepth = 2;

/// Bir tezgâh gözünde en çok kaç adet.
int merchantMaxQty(String good) =>
    (90 ~/ (kFarmGoodById[good]!.value + 4)).clamp(1, 10);

/// Göz fiyatı; [deal] günün fırsatı. Satış fiyatının (değerin yarısı) hep
/// üstünde: alıp ambardan satmak kâr ettirmez, siparişe yetiştirmek ettirir.
int merchantPrice(String good, int qty, {bool deal = false}) => math.max(
    qty * sellPrice(good) + 1,
    (kFarmGoodById[good]!.value * qty * (deal ? 8 : 11) / 10).round());

// ── Balon (büyük teslimat) ──

const int kBalloonLevel = 5;
const int kBalloonCrates = 6;

/// Balon bahçede bu kadar bekler; gidince [kBalloonAwayMs] sonra yenisi iner.
const int kBalloonStayMs = 14 * 60 * _min;
const int kBalloonAwayMs = 6 * 60 * _min;

/// Dolan sandığın altını ve aşk puanı; bütün sandıklar dolunca ikramiye.
int crateGold(int worth) => (worth * 1.6).round() + 3;
int crateCharm(int worth) => 2 + worth ~/ 25;
int balloonBonusGold(int gardenLevel) => 40 + 10 * gardenLevel;
int balloonBonusCharm(int gardenLevel) => 5 + gardenLevel ~/ 2;

// ── Görev defteri ──
//
// Sayaç anahtarları (FarmState.stats, sunucuda farm_stats):
//   plant   ekilen tarla        harvest hasat edilen ekin adedi
//   water   sulanan tarla       animal  hayvan ürünü adedi
//   fruit   toplanan meyve      craft   atölyede üretilen adet
//   order   sipariş             visitor uğurlanan ziyaretçi
//   crate   dolan balon sandığı balloon tamamı dolu uçan balon
//   merchant tüccardan alınan göz sayısı
//   good:<ürün>  üretilen adet

/// Ari'nin dosyaları: sırayla açılan başlangıç görevleri. Ya bir sayaç
/// ([stat] >= [target]) ya da bahçede bir yapı ([own]) ister.
class StoryStep {
  const StoryStep(this.text, this.gold, {this.stat, this.target = 1, this.own});
  final String text;
  final String? stat, own;
  final int target, gold;
}

const List<StoryStep> kStorySteps = [
  StoryStep('4 tarlaya tohum ek', 10, stat: 'plant', target: 4),
  StoryStep('3 tarlayı sula', 10, stat: 'water', target: 3),
  StoryStep('12 ekin hasat et', 15, stat: 'harvest', target: 12),
  StoryStep('Bir sipariş teslim et', 20, stat: 'order'),
  StoryStep('Bir ziyaretçiyi uğurla', 20, stat: 'visitor'),
  StoryStep('Bahçeye yem değirmeni koy', 30, own: 'feedMill'),
  StoryStep('6 yem üret', 15, stat: 'good:feed', target: 6),
  StoryStep('Bahçeye kümes koy', 40, own: 'chickenCoop'),
  StoryStep('6 yumurta topla', 20, stat: 'good:egg', target: 6),
  StoryStep('Bahçeye taş fırın koy', 50, own: 'stoneOven'),
  StoryStep('3 ekmek pişir', 25, stat: 'good:bread', target: 3),
  StoryStep('Elma ağacı dik', 25, own: 'appleTree'),
  StoryStep('Reçel ocağı kur', 50, own: 'jamPot'),
  StoryStep('2 elma reçeli yap', 30, stat: 'good:appleJam', target: 2),
  StoryStep('Bahçeye ahır koy', 60, own: 'cowShed'),
  StoryStep('8 süt topla', 30, stat: 'good:milk', target: 8),
  StoryStep('Mandırayı kur', 70, own: 'dairy'),
  StoryStep('3 balon sandığı doldur', 50, stat: 'crate', target: 3),
  StoryStep('2 peynir yap', 40, stat: 'good:cheese', target: 2),
  StoryStep('Bahçeye koyun ağılı koy', 80, own: 'sheepPen'),
  StoryStep('Dokuma tezgâhını kur', 90, own: 'loom'),
  StoryStep('Bir atkı doku', 100, stat: 'good:scarf'),
  StoryStep('Tüccardan bir şey al', 40, stat: 'merchant'),
  StoryStep('Pasta tezgâhını kur', 100, own: 'pastryTable'),
  StoryStep('4 tereyağlı kurabiye yap', 60,
      stat: 'good:butterCookie', target: 4),
  StoryStep('Kat kat aşk pastası yap', 200, stat: 'good:weddingCake'),
  StoryStep('15 odun topla', 50, stat: 'good:wood', target: 15),
  StoryStep('Marangozda bir şey yap', 80, stat: 'build'),
];

/// Günlük görev havuzu: [target] + [perLevel] × bahçe seviyesi.
class DailyQuest {
  const DailyQuest(this.stat, this.text, this.target, this.perLevel, this.gold,
      {this.minLevel = 1});
  final String stat;

  /// `{n}` hedefle değişir.
  final String text;
  final int target, gold, minLevel;
  final double perLevel;

  int targetAt(int gardenLevel) => target + (perLevel * gardenLevel).floor();
  String label(int n) => text.replaceFirst('{n}', '$n');
}

const List<DailyQuest> kDailyPool = [
  DailyQuest('harvest', '{n} ekin hasat edin', 12, 2, 15),
  DailyQuest('plant', '{n} tarlaya tohum ekin', 5, 1, 12),
  DailyQuest('water', '{n} tarla sulayın', 3, .5, 12),
  DailyQuest('order', '{n} sipariş teslim edin', 2, .25, 25),
  DailyQuest('visitor', '{n} ziyaretçi uğurlayın', 2, .25, 20),
  DailyQuest('craft', '{n} ürün üretin', 3, .5, 20, minLevel: 2),
  DailyQuest('animal', '{n} hayvan ürünü toplayın', 4, .5, 18, minLevel: 3),
  DailyQuest('fruit', '{n} meyve toplayın', 3, .5, 18, minLevel: 4),
  DailyQuest('crate', '{n} balon sandığı doldurun', 2, 0, 30, minLevel: 6),
];

/// Her gün bu kadar görev; hepsi bitince sandık.
const int kDailyCount = 3;
int dailyChestGold(int gardenLevel) => 30 + 3 * gardenLevel;

/// Rozetler: üç kademe.
class FarmBadge {
  const FarmBadge(this.id, this.stat, this.label, this.tiers);
  final String id, stat, label;
  final List<int> tiers;
}

const List<int> kBadgeGold = [25, 75, 200];

const List<FarmBadge> kBadges = [
  FarmBadge('harvest', 'harvest', 'Bereketli eller', [100, 1000, 5000]),
  FarmBadge('water', 'water', 'Yağmur dostu', [25, 200, 1000]),
  FarmBadge('animal', 'animal', 'Hayvan sever', [30, 300, 1500]),
  FarmBadge('fruit', 'fruit', 'Meyve bahçıvanı', [30, 300, 1500]),
  FarmBadge('craft', 'craft', 'Usta eller', [30, 300, 1500]),
  FarmBadge('order', 'order', 'Sözünün eri', [10, 100, 500]),
  FarmBadge('visitor', 'visitor', 'Gönül kapısı', [10, 100, 500]),
  FarmBadge('balloon', 'balloon', 'Bulutların üstünde', [1, 10, 50]),
  FarmBadge('bread', 'good:bread', 'Mis gibi ekmek', [10, 75, 300]),
  FarmBadge('cheese', 'good:cheese', 'Peynir ustası', [5, 50, 200]),
  FarmBadge('merchant', 'merchant', 'Sıkı pazarlıkçı', [5, 40, 150]),
  FarmBadge('cake', 'good:weddingCake', 'Pasta sanatçısı', [1, 10, 50]),
  FarmBadge('clear', 'clear', 'Tertemiz bahçe', [5, 30, 120]),
  FarmBadge('wood', 'good:wood', 'Usta oduncu', [25, 150, 600]),
];

// ── Çizim sözleşmesi (ekin aşamaları) ──

/// Ekin çizimi (tarlanın ÜSTÜNE çizilen katman) boyutu. Katmanın alt kenarı
/// tarla sprite'ının alt kenarından [kCropArtLift] px yukarıda, yatayda
/// ortalı durur.
const int kCropArtW = 28, kCropArtH = 24, kCropArtLift = 2;

/// Ekin görünüm aşaması: 0 yeni ekilmiş (toprakta tohum), 1 filiz,
/// 2 gelişen, 3 olgun (hasada hazır).
int cropStage(int startedAt, int readyAt, int now) {
  if (now >= readyAt) return 3;
  final span = readyAt - startedAt;
  final p = span <= 0 ? 1.0 : (now - startedAt) / span;
  return p < 0.15 ? 0 : (p < 0.55 ? 1 : 2);
}
