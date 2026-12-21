// Görünüş çizimleri: yem değirmeni, yel değirmeni, mandıra, reçel ocağı, tezgâh. Sözleşme: garden_look.dart.

import '../../core/utils/pixel_canvas.dart';
import 'garden_shop_kinds.dart';
import 'garden_time.dart';

/// Bu dosyanın türü değilse null. Tuval tam `lookBox(kind, ad)` boyutunda.
PixelCanvas? paintWorksLook(
        String kind, int variant, int ad, int level, GardenTime t) =>
    null;

/// [paintWorksLook]'un çizdiği, eski çizimi olmayan yeni türler.
const Set<String> kWorksKinds = {'feedMill', 'dairy', 'jamPot', 'loom'};

/// Paysız temel çizim (market, çanta): türün tam w × h boyutu, 1. seviye ön.
PixelCanvas paintWorksBase(String kind, GardenTime t) {
  final k = kShopOnlyKinds[kind]!;
  return PixelCanvas(k.w, k.h);
}
