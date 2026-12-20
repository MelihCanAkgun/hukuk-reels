// Bahçe Seviyesi ve Aşk puanı: Clash of Clans'taki Belediye Binası / XP gibi
// uzun vadeli hedef. Saf kurallar; sunucudaki backend/src/progress.js ile
// aynıdır (backend/test/progress.test.js bu dosyadaki sabitleri okur).
//
// Aşk puanı yalnız BAHÇEYE KONMUŞ eşyalardan gelir:
//   taban = max(1, round(sqrt(fiyat)))
//   puan  = round(taban × kCharmLevelMul[düzey − 1])   (1, 1.6, 2.4, 3.4, 4.6)
// Köyden sahiplenilen bedava eşya yalnız yükseltmeyle eklenen kısmı verir
// (puan − taban; 1. düzeyde 0). Süren yükseltme bitmeden sayılmaz. Çantadaki
// eşya puan vermez.
//
// Eşikler: round(10 × (L − 1)^1.6), L = 1..30. Ödül: her seviyeye bir kez
// 15 + 5×L altın (ikinize ortak; 2..30 toplamı 2755 altın).

import 'dart:math' as math;

import '../shop/shop_contract.dart' show InventoryItem;

const List<double> kCharmLevelMul = [1, 1.6, 2.4, 3.4, 4.6];
const int kGardenMaxLevel = 30;

/// [L]. seviyeye ulaşmak için gereken toplam aşk puanı (indeks L − 1).
const List<int> kGardenLevelThresholds = [
  0, 10, 30, 58, 92, 131, 176, 225, 279, 336, //
  398, 464, 533, 606, 682, 762, 844, 931, 1020, 1112, //
  1207, 1305, 1406, 1509, 1616, 1725, 1836, 1951, 2068, 2187, //
];

/// Seviye adları (indeks L − 1).
const List<String> kGardenLevelTitles = [
  'Tohum', 'Filiz', 'Fide', 'Tomurcuk', 'Gonca', //
  'Çiçek', 'Papatya Bahçesi', 'Lale Bahçesi', 'Menekşe Köşesi', 'Gül Bahçesi',
  'Leylak Yolu', 'Yasemin Çardağı', 'Sümbül Tarhı', 'Nergis Bahçesi',
  'Manolya Avlusu', //
  'Kiraz Bahçesi', 'Erguvan Tepesi', 'Lavanta Tarlası', 'Ihlamur Gölgesi',
  'Çınar Altı', //
  'Bülbül Yuvası', 'Kelebek Bahçesi', 'Ay Işığı Bahçesi', 'Yıldız Bahçesi',
  'Sevda Bahçesi', //
  'Gönül Bahçesi', 'Cennet Köşesi', 'Masal Bahçesi', 'Sonsuz Bahar',
  'Aşk Bahçesi', //
];

/// Tek eşyanın aşk puanı (fiyat, tamamlanmış düzey, bedava mı).
int charmOf(int price, int level, {bool free = false}) {
  final base = math.max(1, math.sqrt(math.max(0, price)).round());
  final l = level.clamp(1, kCharmLevelMul.length);
  final full = (base * kCharmLevelMul[l - 1]).round();
  return free ? full - base : full;
}

/// Puana karşılık gelen bahçe seviyesi (1..30).
int gardenLevelFor(int charm) {
  var level = 1;
  while (level < kGardenMaxLevel && charm >= kGardenLevelThresholds[level]) {
    level++;
  }
  return level;
}

/// [level] seviyesine ulaşmak için gereken toplam puan.
int gardenThresholdOf(int level) =>
    kGardenLevelThresholds[level.clamp(1, kGardenMaxLevel) - 1];

/// [level] seviyesinin tek seferlik altın ödülü (1. seviyede yok).
int gardenRewardOf(int level) =>
    level >= 2 && level <= kGardenMaxLevel ? 15 + 5 * level : 0;

/// [level] seviyesinin adı.
String gardenTitleOf(int level) =>
    kGardenLevelTitles[level.clamp(1, kGardenMaxLevel) - 1];

/// Envanterden (yalnız bahçedekiler) toplam aşk puanı; [nowMs] süren
/// yükseltmeleri ayırmak için.
int charmOfInventory(Iterable<InventoryItem> items, int nowMs) {
  var total = 0;
  for (final i in items) {
    if (!i.placed) continue;
    final until = i.upgradeUntil;
    final level = until != null && until > nowMs ? i.level - 1 : i.level;
    total += charmOf(i.price, level, free: i.free);
  }
  return total;
}

/// Seviye çubuğunun dolu oranı (0..1); en yüksek seviyede 1.
double gardenLevelProgress(int charm) {
  final level = gardenLevelFor(charm);
  if (level >= kGardenMaxLevel) return 1;
  final lo = gardenThresholdOf(level), hi = gardenThresholdOf(level + 1);
  return ((charm - lo) / (hi - lo)).clamp(0.0, 1.0);
}

/// Sonraki seviyeye kalan puan (en yüksek seviyede 0).
int charmToNextLevel(int charm) {
  final level = gardenLevelFor(charm);
  if (level >= kGardenMaxLevel) return 0;
  return math.max(0, gardenThresholdOf(level + 1) - charm);
}
