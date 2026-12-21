// ORTAK SÖZLEŞME: Çiftlik (tarla, ürünler, tarifler, ambar, siparişler).
// Orkestra şefinin dosyası; ajanlar okur, DEĞİŞTİRMEZ. Sunucudaki
// backend/src/farm_rules.js ile birebir aynı sayılar (eşitlik testi okur).
//
// Döngü (Hay Day / CoC karışımı, ikinize ortak):
//   1. Tarlaya (cropPlot) tohum ek: tohum altınla alınır, ekin gerçek
//      zamanla olgunlaşır. Sulanan ekin %25 hızlı olgunlaşır (bir kez).
//   2. Olgun ekini hasat et: ürün AMBARA (ortak depo) girer.
//   3. Ürünleri yapılarda işle: kümes (yumurta), yel değirmeni (un),
//      taş fırın (ekmek, kek, pasta, turta), ateş çukuru (közde mısır,
//      çorba). Her yapı aynı anda TEK iş yapar; bitince "Topla".
//   4. Sipariş panosundaki siparişleri ambardan doldur: altın + aşk puanı.
//      Aşk puanı bahçe seviyesini yükseltir; seviye yeni ekinleri ve
//      yapıları açar ve "bereket" verir (her seviye %1 hızlı üretim).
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
}

const String kCropPlot = 'cropPlot';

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
  FarmRecipe('chickenCoop', 'egg', 2, 30, 2, inputs: {'wheat': 2}),
  // Yel değirmeni
  FarmRecipe('windmill', 'flour', 2, 15, 1, inputs: {'wheat': 3}),
  // Ateş çukuru
  FarmRecipe('firePit', 'roastedCorn', 1, 10, 2, inputs: {'corn': 2}),
  FarmRecipe('firePit', 'tomatoSoup', 1, 30, 3,
      inputs: {'tomato': 2, 'carrot': 2}),
  // Taş fırın
  FarmRecipe('stoneOven', 'bread', 1, 20, 3, inputs: {'wheat': 3}),
  FarmRecipe('stoneOven', 'carrotCake', 1, 40, 3,
      inputs: {'carrot': 3, 'egg': 1, 'wheat': 2}),
  FarmRecipe('stoneOven', 'strawberryCake', 1, 120, 4,
      inputs: {'flour': 2, 'egg': 2, 'strawberry': 3}),
  FarmRecipe('stoneOven', 'pumpkinPie', 1, 90, 6,
      inputs: {'pumpkin': 1, 'egg': 2, 'wheat': 3}),
];

final Map<String, FarmRecipe> kFarmRecipeById = {
  for (final r in kFarmRecipes) r.id: r,
};

/// Üretim yapan türler (tarla dahil).
const Set<String> kFarmBuildings = {
  kCropPlot,
  'chickenCoop',
  'windmill',
  'firePit',
  'stoneOven',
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
};

/// Türden en çok kaç tane sahip olunabilir (çanta + bahçe). Tarla sayısı
/// bahçe seviyesiyle artar.
int farmKindLimit(String kind, int gardenLevel) => switch (kind) {
      kCropPlot => math.min(16, 4 + (gardenLevel - 1) ~/ 2),
      'chickenCoop' => 2,
      'stoneOven' => 2,
      'barn' => 1,
      _ => 1 << 20,
    };

// ── Ambar ──

/// Ambar yokken ortak depo sınırı.
const int kStoreBase = 40;

/// Ambar seviyesine göre (1..5) depo sınırı; birden çok ambar sayılmaz,
/// bahçedeki en yüksek seviyeli ambar geçerlidir.
const List<int> kBarnCapacity = [90, 130, 180, 240, 320];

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

/// Çıkacak adet. Tarlada seviye ~/ 2 eklenir (2-3: +1, 4-5: +2), korkuluk
/// +1..3, çiçek açan ekine arı kovanı +1.
int jobYield(
  FarmRecipe r, {
  required int buildingLevel,
  bool nearScarecrow = false,
  int scarecrowLevel = 1,
  LandPerk? perk,
  bool nearApiary = false,
}) {
  if (!r.isCrop) {
    return r.out +
        (perk == LandPerk.meadow && r.building == 'chickenCoop' ? 1 : 0);
  }
  return r.out +
      buildingLevel.clamp(1, 5) ~/ 2 +
      (nearScarecrow ? scarecrowBonus(scarecrowLevel) : 0) +
      (nearApiary && r.flowering ? 1 : 0) +
      (perk == LandPerk.blossom && r.flowering ? 1 : 0);
}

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

/// Çiftlikten (sipariş + satış) günlük toplam altın, ikinize ortak.
/// Sınıra gelince sipariş yine doldurulur: aşk puanı tam, altın kalan kadar.
const int kFarmGoldDailyCap = 1000;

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
double processedChance(int d) => math.min(0.8, d / 30);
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
