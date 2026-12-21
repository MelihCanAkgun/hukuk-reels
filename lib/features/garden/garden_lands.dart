// ORTAK SÖZLEŞME (orkestra şefinin dosyası): satın alınabilir araziler.
// Ajanlar okur, değiştirmez. Sunucu aynası: backend/src/lands.js (eşitlik
// testi bu dosyadaki sayıları okur).
//
// Harita doğuya doğru büyür: eski köyün (0..kLandBaseW) sağına iki yeni
// sütun eklenir (A: 464..624, B: 624..784). Her sütun üç satıra bölünür
// (y < 160, 160 ≤ y < 320, y ≥ 320; alt satır köyün altına kadar uzar).
// Böylece eski eşyaların koordinatları hiç değişmez ve bir noktanın hangi
// araziye düştüğü yalnız (x, y)'den bulunur (sunucu da aynısını hesaplar).
//
// Kilitli arazi haritada görünür (çalılı, sisli, kazıklı; ortasında
// "Satılık" tabelası) ama içine eşya konamaz. Tabelaya dokununca satın alma
// sayfası açılır. B sütunundaki bir arazi, aynı satırdaki A arazisi
// alınmadan alınamaz (Hay Day'deki gibi yan yana genişleme).
//
// Her arazinin bir avantajı vardır; avantaj o arazinin İÇİNDE (eşyanın ayak
// noktası arazideyse) duran eşyalara uygulanır.

import 'dart:math';

/// Eski köyün genişliği (garden_village.dart `w`). Araziler bunun sağında.
const int kLandBaseW = 464;

/// Bir arazi sütununun genişliği.
const int kLandColW = 160;

/// Büyümüş haritanın genişliği (köy + iki sütun).
const int kLandWorldW = kLandBaseW + 2 * kLandColW; // 784

/// Satır sınırları (köy y'si): üst < 160 ≤ orta < 320 ≤ alt.
const int kLandRow1 = 160, kLandRow2 = 320;

enum LandPerk {
  /// Geniş Çayır: buradaki kümes, ahır ve ağıl her üretimde +1 ürün verir.
  meadow,

  /// Verimli Ova: buradaki tarlalarda ekinler %20 hızlı büyür.
  fertile,

  /// Dere Kenarı: buradaki tarlalar kendiliğinden sulanmış sayılır.
  creek,

  /// Güneşli Tepe: buradaki üretim yapıları (kümes, taş fırın, yel
  /// değirmeni, ateş çukuru) %15 hızlı çalışır.
  sunny,

  /// Meyve Bahçesi: buradaki meyve ağaçları (fruitTree, cherry) %25 daha
  /// çok altın biriktirir (birikim hızı ve depo).
  orchard,

  /// Çiçekli Yamaç: buradaki çiçekli ekinler hasatta +1 verir; arı kutuları
  /// ve kovanlı ağaçlar %25 daha çok bal biriktirir.
  blossom,
}

class GardenLand {
  const GardenLand(this.id, this.label, this.perk, this.col, this.row,
      {required this.price, required this.minLevel, required this.blurb});

  /// Kalıcı kimlik (sunucu tablosu garden_lands.id).
  final String id;
  final String label;
  final LandPerk perk;

  /// 0: A sütunu (464..624), 1: B sütunu (624..784).
  final int col;

  /// 0 üst, 1 orta, 2 alt.
  final int row;

  /// Altın fiyatı ve gereken bahçe seviyesi.
  final int price, minLevel;

  /// Avantajın tek cümlelik açıklaması (satın alma sayfası, rehber).
  final String blurb;

  /// B sütunundaysa önce alınması gereken komşu (aynı satır, A sütunu).
  String? get needs => col == 1
      ? kGardenLands.firstWhere((l) => l.col == 0 && l.row == row).id
      : null;

  /// Arazinin dikdörtgeni (köy koordinatı). [villageH]: köyün yüksekliği
  /// (alt satır onun sonuna kadar uzar).
  Rectangle<int> rect(int villageH) {
    final x = kLandBaseW + col * kLandColW;
    final y = switch (row) { 0 => 0, 1 => kLandRow1, _ => kLandRow2 };
    final h = switch (row) {
      0 => kLandRow1,
      1 => kLandRow2 - kLandRow1,
      _ => max(kLandRow1, villageH - kLandRow2),
    };
    return Rectangle(x, y, kLandColW, h);
  }
}

const List<GardenLand> kGardenLands = [
  GardenLand('meadow', 'Geniş Çayır', LandPerk.meadow, 0, 0,
      price: 400,
      minLevel: 2,
      blurb: 'Buradaki kümes, ahır ve ağıl her seferinde +1 ürün verir.'),
  GardenLand('fertile', 'Verimli Ova', LandPerk.fertile, 0, 1,
      price: 700,
      minLevel: 3,
      blurb: 'Buradaki tarlalarda ekinler %20 hızlı büyür.'),
  GardenLand('creek', 'Dere Kenarı', LandPerk.creek, 0, 2,
      price: 1000,
      minLevel: 4,
      blurb: 'Buradaki tarlalar kendiliğinden sulanır.'),
  GardenLand('sunny', 'Güneşli Tepe', LandPerk.sunny, 1, 0,
      price: 1400,
      minLevel: 5,
      blurb: 'Hayvanlar ve atölyeler burada %15 hızlı çalışır.'),
  GardenLand('orchard', 'Meyve Bahçesi', LandPerk.orchard, 1, 1,
      price: 1800,
      minLevel: 6,
      blurb:
          'Elma ve ahududu +1 ürün, süs meyve ağaçları %25 çok altın verir.'),
  GardenLand('blossom', 'Çiçekli Yamaç', LandPerk.blossom, 1, 2,
      price: 2500,
      minLevel: 8,
      blurb: 'Çiçekli ekinler +1 hasat verir, arılar %25 daha çok bal yapar.'),
];

final Map<String, GardenLand> kGardenLandById = {
  for (final l in kGardenLands) l.id: l,
};

/// (x, y) noktası (köy koordinatı, eşyanın ayak noktası) hangi arazide;
/// eski köydeyse ya da harita dışındaysa null.
GardenLand? landAt(int x, int y) {
  if (x < kLandBaseW || x >= kLandWorldW || y < 0) return null;
  final col = (x - kLandBaseW) ~/ kLandColW;
  final row = y < kLandRow1 ? 0 : (y < kLandRow2 ? 1 : 2);
  for (final l in kGardenLands) {
    if (l.col == col && l.row == row) return l;
  }
  return null;
}

// ── Avantaj sayıları (sunucu aynası lands.js; eşitlik testi okur) ──

/// Verimli Ova: ekin süresi çarpanı.
const double kLandFertileMul = 0.8;

/// Güneşli Tepe: üretim yapısı süresi çarpanı.
const double kLandSunnyMul = 0.85;

/// Güneşli Tepe'nin hızlandırdığı yapılar.
const Set<String> kLandSunnyKinds = {
  'chickenCoop',
  'cowShed',
  'sheepPen',
  'feedMill',
  'windmill',
  'firePit',
  'stoneOven',
  'jamPot',
  'dairy',
  'loom',
  'pastryTable',
};

/// Meyve Bahçesi / Çiçekli Yamaç: toplayıcı birikim çarpanı (yüzde).
const int kLandCollectorBonusPct = 25;

/// Meyve Bahçesi'nin, Çiçekli Yamaç'ın güçlendirdiği toplayıcılar.
const Set<String> kLandOrchardKinds = {'fruitTree', 'cherry'};
const Set<String> kLandBlossomKinds = {'apiary', 'hiveTree'};

/// Arazi alınabilir mi: seviye, komşu, sahiplik. Hata metni ya da null.
String? landBuyBlocker(GardenLand land,
    {required Set<String> owned, required int gardenLevel, required int gold}) {
  if (owned.contains(land.id)) return 'Bu arazi zaten sizin.';
  if (gardenLevel < land.minLevel) {
    return 'Bahçe seviyesi ${land.minLevel} olmalı.';
  }
  final need = land.needs;
  if (need != null && !owned.contains(need)) {
    return 'Önce ${kGardenLandById[need]!.label} alınmalı.';
  }
  if (gold < land.price) return 'Altın yetmiyor.';
  return null;
}
