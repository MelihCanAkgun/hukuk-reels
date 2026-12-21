// Aşk Bahçesi üreticileri: Clash of Clans toplayıcıları gibi bahçedeki arı
// kovanı bal, meyve ağacı ve kiraz meyve biriktirir; dokununca altına döner.
// Kurallar sunucudaki (backend/src/wallet.js) PRODUCERS ile aynıdır.

import '../garden/garden_lands.dart';

/// Üreticinin biriktirdiği şey (baloncuk görseli için).
enum GardenResource { honey, fruit }

/// tür -> (kaynak, 1. düzeyde saatte altın).
const Map<String, (GardenResource, int)> kProducers = {
  'hiveTree': (GardenResource.honey, 2),
  'apiary': (GardenResource.honey, 2),
  'fruitTree': (GardenResource.fruit, 2),
  'cherry': (GardenResource.fruit, 3),
};

/// Depo en çok bu kadar saatlik üretimi tutar.
const int kStoreHours = 8;

/// Üreticilerden günlük ortak toplam (oyun kazancından ayrı).
const int kCollectDailyCap = 60;

const _hourMs = 3600 * 1000;

/// Saatte altın: her düzey yarım kat ekler (1x, 1.5x, 2x).
double produceRate(String kind, int level, {LandPerk? perk}) {
  final p = kProducers[kind];
  if (p == null) return 0;
  final boosted =
      (perk == LandPerk.orchard && kLandOrchardKinds.contains(kind)) ||
          (perk == LandPerk.blossom && kLandBlossomKinds.contains(kind));
  return (boosted ? 1 + kLandCollectorBonusPct / 100 : 1.0) *
      p.$2 *
      (1 + ((level < 1 ? 1 : level) - 1) * 0.5);
}

int storeCap(String kind, int level, {LandPerk? perk}) =>
    (produceRate(kind, level, perk: perk) * kStoreHours).round();

/// [since]..[now] arasında biriken tam altın (depo sınırında).
int storedAmount(String kind, int level, int? since, int now,
    {LandPerk? perk}) {
  final r = produceRate(kind, level, perk: perk);
  if (r == 0 || since == null || now <= since) return 0;
  // Tam üretim eşiğinde bölmenin yuvarlama hatasını önlemek için önce çarp.
  final n = ((now - since) * r / _hourMs).floor();
  final cap = storeCap(kind, level, perk: perk);
  return n > cap ? cap : n;
}
