// ORTAK SÖZLEŞME: büyüyen bitkiler ve sulama (orkestra şefinin dosyası).
//
// Marketten alınan fidan ve tohumlar küçük başlar, gerçek zamanla büyür.
// Her sulama 24 saatlik büyüme verir; sulanmayan bitki durur (susar),
// 3 gün sulanmazsa solar (ama ölmez; sulanınca canlanır). Sulama iki oyuncu
// için ortaktır: biri sular, ikisinde de görünür. Durum yalnız zaman
// damgalarından hesaplanır (saf işlevler), böylece iki telefon aynı sonucu
// bulur.

import 'package:flutter/foundation.dart';

const int _hour = 3600 * 1000;

/// Bir sulamanın verdiği büyüme süresi.
const int kWaterSpanMs = 24 * _hour;

/// İki sulama arasında en az bu kadar beklenir (öncekiler yalnız sıçratır).
const int kWaterCooldownMs = 10 * _hour;

/// Son sulamadan bu kadar sonra bitki solar.
const int kWiltAfterMs = 72 * _hour;

/// Bir türün büyümesi: [stages] görünüm aşaması (0 fide/filiz ... son aşama =
/// tam boy çizim, paintGardenKind) ve tam boya ulaşmak için gereken SULANMIŞ
/// gün sayısı.
@immutable
class GrowthSpec {
  const GrowthSpec(this.stages, this.days);
  final int stages;
  final double days;
}

/// Büyüyen türler. Burada olmayan türler satın alınınca hemen tam boydur.
const Map<String, GrowthSpec> kGrowthSpecs = {
  // Ağaçlar (fidan): 4 aşama — fidan, genç, yetişkin, tam (meyveli ağaçta
  // tam aşamada mevsiminde meyve).
  'smallPine': GrowthSpec(4, 3),
  'birch': GrowthSpec(4, 4),
  'fruitTree': GrowthSpec(4, 5),
  'cherry': GrowthSpec(4, 5),
  'oak': GrowthSpec(4, 7),
  // Bitkiler (tohum): 3 aşama — filiz, gelişen, çiçekte.
  'flowers': GrowthSpec(3, 1),
  'tallGrass': GrowthSpec(3, 1),
  'roseBush': GrowthSpec(3, 2),
  'lavender': GrowthSpec(3, 2),
  'sunflowers': GrowthSpec(3, 2),
  'bush': GrowthSpec(3, 2),
  'pumpkins': GrowthSpec(3, 3),
};

enum Thirst {
  /// Son 24 saatte sulandı, büyüyor.
  ok,

  /// Susadı: büyüme durdu (damla simgesi).
  thirsty,

  /// 3 gündür sulanmadı: soluk görünür.
  wilted,

  /// Tam boyda: sulamaya gerek yok (sulanabilir ama büyüme bitti).
  grown,
}

/// Dikilmiş bir bitkinin durumu (sunucuda da aynı alanlar).
@immutable
class PlantState {
  const PlantState(this.uid, this.kind, this.plantedAt, this.waterings);
  final String uid, kind;
  final int plantedAt;

  /// Sulama zamanları (ms, artan sırada). Dikerken ilk sulama yapılmış sayılır
  /// (plantedAt bu listede de bulunur).
  final List<int> waterings;

  GrowthSpec? get spec => kGrowthSpecs[kind];

  /// Şimdiye kadar biriken sulanmış büyüme süresi (ms): her sulamanın
  /// [w, w + 24 sa] aralıklarının birleşimi, [now]'a kadar.
  int grownMs(int now) {
    var total = 0, end = 0;
    for (final w in waterings) {
      if (w > now) break;
      final s = w > end ? w : end, e = (w + kWaterSpanMs).clamp(0, now);
      if (e > s) total += e - s;
      if (e > end) end = e;
    }
    return total;
  }

  /// 0..1 büyüme oranı.
  double progress(int now) {
    final sp = spec;
    if (sp == null) return 1;
    return (grownMs(now) / (sp.days * 24 * _hour)).clamp(0, 1).toDouble();
  }

  /// Görünüm aşaması: 0..stages-1 (son aşama tam boy).
  int stage(int now) {
    final sp = spec;
    if (sp == null) return 0;
    final p = progress(now);
    if (p >= 1) return sp.stages - 1;
    return (p * (sp.stages - 1)).floor().clamp(0, sp.stages - 2);
  }

  bool grown(int now) => progress(now) >= 1;

  int get lastWater => waterings.isEmpty ? plantedAt : waterings.last;

  Thirst thirst(int now) {
    if (grown(now)) return Thirst.grown;
    final since = now - lastWater;
    if (since >= kWiltAfterMs) return Thirst.wilted;
    if (since >= kWaterSpanMs) return Thirst.thirsty;
    return Thirst.ok;
  }

  /// Şimdi sulamak büyümeye sayılır mı (bekleme süresi geçti mi)?
  bool canWater(int now) => !grown(now) && now - lastWater >= kWaterCooldownMs;

  /// Bir sonraki aşamaya kalan sulanmış süre (ms; ipucu balonu için).
  int msToNextStage(int now) {
    final sp = spec;
    if (sp == null || grown(now)) return 0;
    final full = sp.days * 24 * _hour;
    final next = (stage(now) + 1) / (sp.stages - 1) * full;
    return (next - grownMs(now)).ceil().clamp(0, full.ceil());
  }

  PlantState watered(int now) => canWater(now)
      ? PlantState(uid, kind, plantedAt, [...waterings, now])
      : this;
}
