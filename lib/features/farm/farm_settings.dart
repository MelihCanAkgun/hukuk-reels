// ORTAK SÖZLEŞME: bahçe ayarları (mevsim, hava, meyve kuralı, siparişler,
// tüccar). Ayarlar sunucuda tek satırdır, İKİ OYUNCUYU birden etkiler.
// Saf veri: ağ, ekran ve saklama bilmez. Sunucu aynası farm_rules.js.
//
// Tek kişilik/native sürüm notu: aynı sınıf cihazda saklanan bir kayıttan da
// okunabilir (docs/NATIVE_TEK_KISILIK_NOTLARI.md).

import 'package:flutter/foundation.dart';

import '../garden/garden_time.dart';

/// Hava: takvimden, hep açık ya da hep yağışlı (kışın kar fırtınası).
enum FarmWeather { auto, clear, wet }

/// Meyve kuralı. [always]: elma ve ahududu her mevsim yetişir (varsayılan,
/// eski davranış). [season]: yalnız [kFruitSeasons] mevsimlerinde.
enum FarmFruitRule { always, season }

/// Sipariş zorluğu: [easy] çoğunlukla tarla ürünü, [balanced] karışık,
/// [master] çoğunlukla çok aşamalı ürünler.
enum FarmOrderMode { easy, balanced, master }

/// Meyvenin yetiştiği mevsimler (yalnız [FarmFruitRule.season] iken geçerli).
const Map<String, Set<GardenSeason>> kFruitSeasons = {
  'apple': {GardenSeason.summer, GardenSeason.autumn},
  'raspberry': {GardenSeason.spring, GardenSeason.summer},
};

/// Takvim mevsimi ([GardenTime.at] ile aynı).
GardenSeason calendarSeason(int month) => month == 12 || month <= 2
    ? GardenSeason.winter
    : month <= 5
        ? GardenSeason.spring
        : month <= 8
            ? GardenSeason.summer
            : GardenSeason.autumn;

@immutable
class FarmSettings {
  const FarmSettings({
    this.season,
    this.weather = FarmWeather.auto,
    this.fruit = FarmFruitRule.always,
    this.orders = FarmOrderMode.balanced,
    this.merchant = true,
    this.by,
    this.at = 0,
  });

  factory FarmSettings.fromJson(Map<String, dynamic> j) {
    T pick<T extends Enum>(List<T> values, Object? id, T fallback) =>
        values.where((v) => v.name == id).firstOrNull ?? fallback;
    return FarmSettings(
      season:
          GardenSeason.values.where((s) => s.name == j['season']).firstOrNull,
      weather: pick(FarmWeather.values, j['weather'], FarmWeather.auto),
      fruit: pick(FarmFruitRule.values, j['fruit'], FarmFruitRule.always),
      orders: pick(FarmOrderMode.values, j['orders'], FarmOrderMode.balanced),
      merchant: j['merchant'] != false,
      by: (j['by'] as num?)?.toInt(),
      at: (j['at'] as num?)?.toInt() ?? 0,
    );
  }

  /// Seçilen mevsim; null: takvime göre.
  final GardenSeason? season;
  final FarmWeather weather;
  final FarmFruitRule fruit;
  final FarmOrderMode orders;

  /// Tüccar uğrasın mı.
  final bool merchant;

  /// Son değiştiren oyuncu ve zamanı (0: hiç değişmedi).
  final int? by;
  final int at;

  Map<String, dynamic> toJson() => {
        'season': season?.name ?? 'auto',
        'weather': weather.name,
        'fruit': fruit.name,
        'orders': orders.name,
        'merchant': merchant,
        'by': by,
        'at': at,
      };

  GardenSeason seasonAt(DateTime t) => season ?? calendarSeason(t.month);

  /// [good] meyvesi [now] mevsiminde yetişir mi (meyve olmayan: hep true).
  bool grows(String good, GardenSeason now) =>
      fruit == FarmFruitRule.always ||
      (kFruitSeasons[good]?.contains(now) ?? true);

  /// Görünen bahçe zamanı.
  GardenTime timeAt(DateTime t) => GardenTime.at(t, season: season);

  @override
  bool operator ==(Object other) =>
      other is FarmSettings &&
      other.season == season &&
      other.weather == weather &&
      other.fruit == fruit &&
      other.orders == orders &&
      other.merchant == merchant &&
      other.by == by &&
      other.at == at;

  @override
  int get hashCode =>
      Object.hash(season, weather, fruit, orders, merchant, by, at);
}
