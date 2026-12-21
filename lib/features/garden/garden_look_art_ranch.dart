// Görünüş çizimleri: tarla, ahır, ağıl, elma ağacı, ahududu. Sözleşme: garden_look.dart.

import '../../core/utils/pixel_canvas.dart';
import 'garden_shop_kinds.dart';
import 'garden_time.dart';

/// Bu dosyanın türü değilse null. Tuval tam `lookBox(kind, ad)` boyutunda.
PixelCanvas? paintRanchLook(
        String kind, int variant, int ad, int level, GardenTime t) =>
    null;

/// [paintRanchLook]'un çizdiği, eski çizimi olmayan yeni türler.
const Set<String> kRanchKinds = {
  'cowShed',
  'sheepPen',
  'appleTree',
  'berryBush'
};

/// Paysız temel çizim (market, çanta): türün tam w × h boyutu, 1. seviye ön.
PixelCanvas paintRanchBase(String kind, GardenTime t) {
  final k = kShopOnlyKinds[kind]!;
  return PixelCanvas(k.w, k.h);
}
