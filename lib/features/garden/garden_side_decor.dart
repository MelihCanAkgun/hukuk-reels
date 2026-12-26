// Süsler ve küçük yapılar: yan (1) ve arka (2) görünümler. Yön 3,
// 1'in aynasıdır ve burada çizilmez (bkz. garden_facing.dart).
//
// Parçalar: garden_side_decor_kit.dart (palet, fırçalar), _small (market
// süsleri), _built (köy eşyaları), _lights (lamba, fener, ateş), _water
// (çeşme, kuş banyosu, kuyu), _big (çardak, tırmalama ağacı, korkuluk).

import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_facing.dart';
import 'garden_look.dart';
import 'garden_look_art_houses.dart';
import 'garden_px.dart';
import 'garden_time.dart';

part 'garden_side_decor_big.dart';
part 'garden_side_decor_built.dart';
part 'garden_side_decor_kit.dart';
part 'garden_side_decor_lights.dart';
part 'garden_side_decor_small.dart';
part 'garden_side_decor_water.dart';

/// Yan görünüm ölçüleri. Buraya eklenen tür dört yöne döner.
const Map<String, FacingSide> kDecorSides = {
  // ── Kedi köşesi ve süsler ──
  'catBed': FacingSide(16, 9, fw: 15, fh: 6),
  'foodBowl': FacingSide(8, 6, fw: 8, fh: 4),
  'gnome': FacingSide(9, 13, fw: 7, fh: 3),
  'flamingo': FacingSide(10, 18, fw: 4, fh: 2),
  'sundial': FacingSide(14, 14, fw: 10, fh: 4),
  'catStatue': FacingSide(14, 22, fw: 12, fh: 5),
  'pinwheel': FacingSide(8, 16, fw: 3, fh: 2),
  'birdFeeder': FacingSide(12, 24, fw: 4, fh: 3),
  'snowCat': FacingSide(16, 16, fw: 12, fh: 5),
  'jackLantern': FacingSide(10, 10, fw: 9, fh: 4),
  'parasol': FacingSide(24, 26, fw: 6, fh: 3),
  'kiddiePool': FacingSide(26, 12, fw: 26, fh: 9),
  'snowman': FacingSide(19, 24, fw: 12, fh: 5),
  'barrel': FacingSide(10, 13, fw: 9, fh: 4),
  'haystack': FacingSide(22, 16, fw: 20, fh: 6),
  // ── Derinliğe dönenler: dar ve uzun ──
  'bunting': FacingSide(10, 44, fw: 4, fh: 36),
  'gardenArch': FacingSide(14, 46, fw: 8, fh: 26),
  'signpost': FacingSide(14, 24, fw: 4, fh: 3),
  'crates': FacingSide(13, 22, fw: 10, fh: 13),
  'woodpile': FacingSide(16, 29, fw: 13, fh: 22),
  // ── Seviyeli türler (paylar kTierHeadroom'dan eklenir) ──
  'lamp': FacingSide(9, 28, fw: 5, fh: 3),
  'stoneLantern': FacingSide(10, 20, fw: 8, fh: 4),
  'firePit': FacingSide(20, 12, fw: 18, fh: 7),
  'fountain': FacingSide(30, 22, fw: 28, fh: 10),
  'birdBath': FacingSide(14, 16, fw: 8, fh: 4),
  'well': FacingSide(24, 30, fw: 22, fh: 9),
  'gazebo': FacingSide(46, 42, fw: 42, fh: 14),
  'catTree': FacingSide(20, 34, fw: 14, fh: 5),
  'scarecrow': FacingSide(13, 29, fw: 4, fh: 3),
};

/// [dir] 1 ya da 2; tuval tam `lookBox(kind, dir)` boyutunda. Bu dosyanın
/// türü değilse null.
PixelCanvas? paintDecorSide(
    String kind, int variant, int dir, int level, GardenTime t) {
  if (!kDecorSides.containsKey(kind) || (dir != 1 && dir != 2)) return null;
  final px = _canvas(kind, dir, t);
  switch (kind) {
    case 'catBed':
      _catBed(px, dir, t);
    case 'foodBowl':
      _foodBowl(px, dir, t);
    case 'gnome':
      _gnome(px, dir, t, variant);
    case 'flamingo':
      _flamingo(px, dir, t);
    case 'sundial':
      _sundial(px, dir, t);
    case 'catStatue':
      _catStatue(px, dir, t);
    case 'pinwheel':
      _pinwheel(px, dir, t);
    case 'birdFeeder':
      _birdFeeder(px, dir, t);
    case 'snowCat':
      _snowCat(px, dir, t);
    case 'jackLantern':
      _jackLantern(px, dir, t);
    case 'parasol':
      _parasol(px, dir, t);
    case 'kiddiePool':
      _kiddiePool(px, dir, t);
    case 'barrel':
      _barrel(px, dir, t, variant.isOdd ? 1 : 0);
    case 'haystack':
      _haystack(px, dir, t);
    case 'signpost':
      _signpost(px, dir, t);
    case 'woodpile':
      _woodpile(px, dir, t);
    // Dış hattını kendi çizenler.
    case 'snowman':
      _snowman(px, dir, t);
      return px.c;
    case 'bunting':
      _bunting(px, dir, t);
      return px.c;
    case 'crates':
      _crates(px, dir, t);
      return px.c;
    case 'lamp':
      _lamp(px, dir, level, t);
      return px.c;
    case 'stoneLantern':
      _stoneLantern(px, dir, level, t);
      return px.c;
    case 'firePit':
      _firePit(px, dir, level, t);
      return px.c;
    case 'fountain':
      _fountain(px, dir, level, t);
      return px.c;
    case 'birdBath':
      _birdBath(px, dir, level, t);
      return px.c;
    case 'well':
      _well(px, dir, level, t);
      return px.c;
    case 'gazebo':
      _gazebo(px, dir, level, t);
      return px.c;
    case 'catTree':
      _catTree(px, dir, level, t);
      return px.c;
    case 'scarecrow':
      _scarecrow(px, dir, level, t);
      return px.c;
    case 'gardenArch':
      _gardenArch(px, dir, t);
      return px.c;
  }
  px.outline(_k);
  return px.c;
}
