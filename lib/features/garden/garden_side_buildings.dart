// Çiftlik yapıları, atölyeler ve ahşap yapılar: yan (1) ve arka (2) görünümler. Yön 3,
// 1'in aynasıdır ve burada çizilmez (bkz. garden_facing.dart).
//
// Çizimler, ön görünümün paletini ve parçalarını kullanabilmek için ön çizim
// dosyalarının parçalarıdır (garden_side_buildings_*.dart).

import '../../core/utils/pixel_canvas.dart';
import 'garden_facing.dart';
import 'garden_look_art_farm.dart' show paintFarmSide;
import 'garden_look_art_ranch.dart' show paintRanchSide;
import 'garden_look_art_wood.dart' show paintWoodSide;
import 'garden_look_art_works.dart' show paintWorksSide;
import 'garden_side_buildings_hut.dart';
import 'garden_time.dart';

/// Yan görünüm ölçüleri. Buraya eklenen tür dört yöne döner.
const Map<String, FacingSide> kBuildingSides = {
  // Kare tabanlılar: ölçü ve ayak izi ön görünümle aynıdır.
  'chickenCoop': FacingSide(36, 34, fw: 32, fh: 11),
  'barn': FacingSide(50, 48, fw: 44, fh: 14),
  'stoneOven': FacingSide(28, 30, fw: 24, fh: 10),
  'cowShed': FacingSide(60, 48, fw: 56, fh: 26),
  'sheepPen': FacingSide(54, 40, fw: 50, fh: 24),
  'feedMill': FacingSide(32, 34, fw: 28, fh: 10),
  'dairy': FacingSide(38, 36, fw: 34, fh: 11),
  'jamPot': FacingSide(28, 28, fw: 24, fh: 9),
  'pastryTable': FacingSide(36, 34, fw: 32, fh: 10),
  'windmill': FacingSide(34, 56, fw: 22, fh: 10),
  // Tezgâh yanda daha dar, daha derin durur.
  'loom': FacingSide(30, 28, fw: 22, fh: 11),
  // ── Ahşaplar: uzun olanlar yanda derinliğe uzanır ──
  'logBench': FacingSide(10, 22, fw: 6, fh: 16),
  'campTable': FacingSide(22, 31, fw: 18, fh: 24),
  'flowerCart': FacingSide(18, 29, fw: 14, fh: 20),
  'pergola': FacingSide(22, 50, fw: 16, fh: 28),
  'swingBench': FacingSide(22, 42, fw: 18, fh: 24),
  'squirrelHouse': FacingSide(14, 28, fw: 6, fh: 4),
  'dovecote': FacingSide(22, 44, fw: 14, fh: 6),
  'treeHouse': FacingSide(56, 68, fw: 28, fh: 10),
  'builderHut': FacingSide(18, 20, fw: 16, fh: 6),
};

/// [dir] 1 ya da 2; tuval tam `lookBox(kind, dir)` boyutunda. Bu dosyanın
/// türü değilse null.
PixelCanvas? paintBuildingSide(
        String kind, int variant, int dir, int level, GardenTime t) =>
    paintFarmSide(kind, dir, level, t) ??
    paintRanchSide(kind, dir, level, t) ??
    paintWorksSide(kind, dir, level, t) ??
    paintWoodSide(kind, dir, t) ??
    (kind == 'builderHut' ? paintBuilderHutSide(dir, t) : null);
