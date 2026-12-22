// Tür → çizim dağıtıcısı.

import '../../core/utils/pixel_canvas.dart';
import 'garden_decor_built.dart';
import 'garden_decor_nature.dart';
import 'garden_extras.dart';
import 'garden_items.dart';
import 'garden_props.dart';
import 'garden_soil.dart';
import 'garden_time.dart';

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
    'bed' => paintBedSoil(t),
    _ when kBuiltKinds.contains(kind) => paintBuiltDecor(kind, v, t),
    _ when kNatureKinds.contains(kind) => paintNatureDecor(kind, v, t),
    _ => throw ArgumentError('Bilinmeyen tür: $kind'),
  };
}
