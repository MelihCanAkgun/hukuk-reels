// Tür → çizim dağıtıcısı.

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_decor_built.dart';
import 'garden_decor_nature.dart';
import 'garden_extras.dart';
import 'garden_items.dart';
import 'garden_props.dart';
import 'garden_px.dart';
import 'garden_time.dart';

const _k = Color(0xFF3B2416);
const _wood = Color(0xFFB07A4C);
const _woodDark = Color(0xFF7A4A2E);
const _woodLight = Color(0xFFD19A68);
const _woodDeep = Color(0xFF5A3420);
const _snow = Color(0xFFF2F7FD);
const _snowShadow = Color(0xFFC3D3EA);
const _white = Color(0xFFFFFFFF);
const _soilDark = Color(0xFF4E2F20);

/// Yükseltilmiş tahta ekim yatağı (28×12, ayak noktası 14, 11).
PixelCanvas paintBed(GardenTime t) {
  final px = GPx.size(28, 12, t.soft);
  // Dış hat ve üst çerçeve (koyu tarla toprağında seçilsin diye belirgin üst kenar).
  px.r(0, 0, 28, 12, _k);
  px.r(1, 1, 26, 7, _wood);
  px.r(1, 1, 26, 1, _woodLight);
  px.r(1, 1, 1, 9, _woodLight);
  px.r(26, 1, 1, 9, _woodDark);
  for (var k = 5; k < 25; k += 7) {
    px.p(k, 1, _wood);
  }
  // Köşe direkleri (parlak başlık + gölge).
  for (final (cx, cy) in const [(1, 1), (25, 1), (1, 7), (25, 7)]) {
    px.r(cx, cy, 2, 2, _woodDark);
    px.p(cx, cy, const Color(0xFFE2B480));
  }
  // İç toprak (işlenmiş doku + üst-sol kenar gölgesi).
  px.c.blit(paintSoilPatch(t, 24, 6, 3), 2, 2);
  px.r(2, 2, 24, 1, _soilDark.withAlpha(0x88));
  px.r(2, 3, 1, 5, _soilDark.withAlpha(0x88));
  // Ön yüz tahtası, üst parlaklık, ek yerleri ve çiviler.
  px.r(1, 8, 26, 3, _wood);
  px.r(1, 8, 26, 1, _woodLight);
  px.r(1, 10, 26, 1, _woodDark);
  for (final sx in const [9, 18]) {
    px.r(sx, 8, 1, 3, _woodDeep);
  }
  for (final nx in const [2, 7, 11, 16, 20, 25]) {
    px.p(nx, 9, const Color(0xFFE6DCCB));
  }
  if (t.winter) {
    px.r(1, 0, 26, 1, _snow);
    px.r(2, 1, 24, 1, _snowShadow);
    px.r(3, 0, 6, 1, _white);
    px.r(17, 0, 7, 1, _white);
    px.r(2, 8, 5, 1, _snow);
    px.r(19, 8, 6, 1, _snow);
  }
  return px.c;
}

/// [kind] türünün [variant] çizimi, tam [GardenKind.w]×[GardenKind.h].
PixelCanvas paintGardenKind(String kind, int variant, GardenTime t) {
  final n = kGardenKinds[kind]!.variants;
  final v = ((variant % n) + n) % n;
  return switch (kind) {
    'fruitTree' => paintFruitTree(t, variant: v),
    'hiveTree' => paintFruitTree(t, hive: true),
    'bench' => paintBench(t),
    'well' => paintWell(t),
    'barrow' => paintWheelbarrow(t),
    'flowers' => paintFlowers(t, v),
    'rock' => paintRock(t, v),
    'mushrooms' => paintMushrooms(t),
    'lamp' => paintLamp(t),
    'snowman' => paintSnowman(t),
    'catHouse' => paintCatHouse(t),
    'bigPine' => paintBigTree(t).c,
    'bed' => paintBed(t),
    _ when kBuiltKinds.contains(kind) => paintBuiltDecor(kind, v, t),
    _ when kNatureKinds.contains(kind) => paintNatureDecor(kind, v, t),
    _ => throw ArgumentError('Bilinmeyen tür: $kind'),
  };
}
