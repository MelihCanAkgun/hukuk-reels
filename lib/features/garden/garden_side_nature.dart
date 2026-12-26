// Doğa: ağaç, çalı, çiçek, taş, engel: yan (1) ve arka (2) görünümler. Yön 3,
// 1'in aynasıdır ve burada çizilmez (bkz. garden_facing.dart).
//
// Çizimler: garden_side_nature_rows.dart (sıralar), _small.dart (çalı, ot, taş,
// engel), _trees.dart (ağaçlar), _fruit.dart (elma, ahududu), tarla ve
// ekim yatağı garden_soil.dart içinde. Ortak fırçalar: _kit.dart.

import '../../core/utils/pixel_canvas.dart';
import 'garden_facing.dart';
import 'garden_look.dart' show lookBox;
import 'garden_look_art_ranch.dart' show kRestingVariant;
import 'garden_px.dart';
import 'garden_shop_kinds.dart';
import 'garden_side_nature_fruit.dart';
import 'garden_side_nature_rows.dart';
import 'garden_side_nature_small.dart';
import 'garden_side_nature_trees.dart';
import 'garden_soil.dart';
import 'garden_time.dart';

/// Yan görünüm ölçüleri. Buraya eklenen tür dört yöne döner.
const Map<String, FacingSide> kNatureSides = {
  // ── Yatay sıralar: yanda dar ve uzun ──
  'flowers': FacingSide(10, 18, fw: 5, fh: 12),
  'flowerBed': FacingSide(14, 28, fw: 8, fh: 24),
  'lavender': FacingSide(10, 28, fw: 5, fh: 24),
  'tulipBed': FacingSide(10, 28, fw: 6, fh: 24),
  'planter': FacingSide(10, 26, fw: 5, fh: 20),
  'heartFlowerBed': FacingSide(14, 26, fw: 10, fh: 24),
  'log': FacingSide(10, 22, fw: 5, fh: 18),
  'branch': FacingSide(10, 20, fw: 4, fh: 16),
  // ── Yuvarlaklar: ölçü ön görünümle aynı ──
  'bush': FacingSide(18, 12, fw: 16, fh: 6),
  'roseBush': FacingSide(14, 12, fw: 12, fh: 5),
  'sunflowers': FacingSide(14, 22, fw: 12, fh: 4),
  'tallGrass': FacingSide(12, 8, fw: 10, fh: 3),
  'reeds': FacingSide(12, 14, fw: 10, fh: 3),
  'stump': FacingSide(12, 9, fw: 11, fh: 5),
  'pumpkins': FacingSide(16, 9, fw: 15, fh: 5),
  'rock': FacingSide(14, 9, fw: 12, fh: 5),
  'mushrooms': FacingSide(11, 8, fw: 9, fh: 3),
  'leafPile': FacingSide(18, 9, fw: 16, fh: 5),
  'weeds': FacingSide(14, 10, fw: 12, fh: 5),
  'stones': FacingSide(14, 9, fw: 12, fh: 5),
  'molehill': FacingSide(12, 8, fw: 10, fh: 4),
  'mushroomRing': FacingSide(16, 8, fw: 14, fh: 5),
  // ── Ağaçlar ──
  'oak': FacingSide(44, 52, fw: 10, fh: 5),
  'birch': FacingSide(26, 48, fw: 6, fh: 4),
  'cherry': FacingSide(38, 44, fw: 8, fh: 4),
  'smallPine': FacingSide(20, 34, fw: 8, fh: 4),
  'bigPine': FacingSide(48, 72, fw: 16, fh: 7),
  'fruitTree': FacingSide(34, 46, fw: 10, fh: 5),
  'hiveTree': FacingSide(34, 46, fw: 10, fh: 5),
  // ── Meyve ve toprak ──
  'appleTree': FacingSide(34, 42, fw: 12, fh: 6),
  'berryBush': FacingSide(22, 16, fw: 20, fh: 7),
  'cropPlot': FacingSide(16, 30, fw: 12, fh: 28),
  'bed': FacingSide(14, 28, fw: 14, fh: 28),
};

/// [dir] 1 ya da 2; tuval tam `lookBox(kind, dir)` boyutunda. Bu dosyanın
/// türü değilse null.
PixelCanvas? paintNatureSide(
    String kind, int variant, int dir, int level, GardenTime t) {
  if (!kNatureSides.containsKey(kind)) return null;
  final n = gardenKind(kind)!.variants;
  final v = ((variant % n) + n) % n;
  final box = lookBox(kind, dir);
  final px = GPx.size(box.w, box.h, t.soft);
  switch (kind) {
    case 'flowers':
      paintWildFlowersTurned(px, v, dir, t);
    case 'flowerBed':
      paintFlowerBedTurned(px, v, dir, t);
    case 'lavender':
      paintLavenderTurned(px, dir, t);
    case 'tulipBed':
      paintTulipBedTurned(px, dir, t);
    case 'planter':
      paintPlanterTurned(px, v, dir, t);
    case 'heartFlowerBed':
      paintHeartBedTurned(px, dir, t);
    case 'log':
      paintLogTurned(px, dir, t);
    case 'branch':
      paintBranchTurned(px, v, dir, t);
    case 'bush':
      paintBushTurned(px, v, dir, t);
    case 'roseBush':
      paintRoseTurned(px, v, dir, t);
    case 'sunflowers':
      paintSunflowersTurned(px, dir, t);
    case 'tallGrass':
      paintTallGrassTurned(px, v, dir, t);
    case 'reeds':
      paintReedsTurned(px, v, dir, t);
    case 'stump':
      paintStumpTurned(px, dir, t);
    case 'pumpkins':
      paintPumpkinsTurned(px, dir, t);
    case 'rock':
      paintRockTurned(px, v, dir, t);
    case 'mushrooms':
      paintMushroomsTurned(px, dir, t);
    case 'leafPile':
      paintLeafPileTurned(px, dir, t);
    case 'weeds':
      paintWeedsTurned(px, v, dir, t);
    case 'stones':
      paintStonesTurned(px, v, dir, t);
    case 'molehill':
      paintMolehillTurned(px, v, dir, t);
    case 'mushroomRing':
      paintMushroomRingTurned(px, v, dir, t);
    case 'oak':
      paintOakTurned(px, v, dir, t);
    case 'birch':
      paintBirchTurned(px, v, dir, t);
    case 'cherry':
      paintCherryTurned(px, dir, t);
    case 'smallPine':
      paintSmallPineTurned(px, v, dir, t);
    case 'bigPine':
      // Ön çizim gibi tam gölgelenir (t.shade).
      final big = GPx.size(box.w, box.h, t.shade);
      paintBigTreeTurned(big, dir, t);
      return big.c;
    case 'fruitTree':
      paintFruitTreeTurned(px, v, dir, t);
    case 'hiveTree':
      paintFruitTreeTurned(px, 0, dir, t, hive: true);
    case 'appleTree':
      paintAppleTreeTurned(px, level, dir, variant == kRestingVariant, t);
    case 'berryBush':
      paintBerryBushTurned(px, level, dir, variant == kRestingVariant, t);
    case 'cropPlot':
      return paintPlotSoil(variant, level, t, dir: dir);
    case 'bed':
      return paintBedSoil(t, dir: dir);
  }
  return px.c;
}
