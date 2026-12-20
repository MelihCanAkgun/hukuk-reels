// Çiftlik yapılarının görünüşleri (tarla, kümes, ambar, taş fırın), 1-5.
// seviye. GEÇİCİ YER TUTUCU: Neon ajanı gerçek çizimle değiştirecek.
//
// Sözleşme:
// - paintFarmLook(kind, variant, dir, level, t): [kind] çiftlik türü değilse
//   null. Tuval boyutu TAM OLARAK lookBox(kind, dir) (garden_look.dart):
//   genişlik k.w + 2*side, yükseklik k.h + top (kTierHeadroom). Ayak noktası
//   lookBox.ax/ay. dir yalnız 0 gelir (ayna paintLook'ta yapılır).
// - paintFarmBase(kind, t): 1. seviyenin ön görünüşü, GardenKind boyutunda
//   (k.w × k.h, başlık payı YOK). Market küçük resmi ve yedek çizim bunu
//   kullanır.

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_look.dart' show lookBox;
import 'garden_shop_kinds.dart';
import 'garden_time.dart';

const Set<String> kFarmLookKinds = {
  'cropPlot',
  'chickenCoop',
  'barn',
  'stoneOven'
};

PixelCanvas? paintFarmLook(
    String kind, int variant, int dir, int level, GardenTime t) {
  if (!kFarmLookKinds.contains(kind)) return null;
  final box = lookBox(kind, 0);
  final base = paintFarmBase(kind, t);
  final out = PixelCanvas(box.w, box.h);
  final k = kShopOnlyKinds[kind]!;
  out.blit(base, box.ax - k.ax, box.ay - k.ay);
  return out;
}

PixelCanvas paintFarmBase(String kind, GardenTime t) {
  final k = kShopOnlyKinds[kind]!;
  final c = PixelCanvas(k.w, k.h);
  final color = switch (kind) {
    'cropPlot' => const Color(0xFF6B4423),
    'chickenCoop' => const Color(0xFFB5523B),
    'barn' => const Color(0xFF9E2B25),
    _ => const Color(0xFF8C8C8C),
  };
  c.fillRect(Rect.fromLTWH(0, 0, k.w.toDouble(), k.h.toDouble()), color);
  return c;
}
