// ORTAK SÖZLEŞME (orkestra şefinin dosyası): bir eşyanın GÖRÜNÜŞÜ =
// tür + varyant + yön + seviye. Ajanlar okur ve kullanır, değiştirmez.
//
// Seviyeli türlerin ([kTieredKinds]) 1..5 her seviyesi BAŞTAN çizilir (yalnız
// süs eklenmez): seviye arttıkça malzeme, biçim ve boy belirgin değişir.
// Bu çizimler bugünkü sprite'tan büyük olabilir; [kTierHeadroom] kadar üstte
// ve yanlarda pay vardır. Ayak noktası ve ayak izi seviyeyle DEĞİŞMEZ.
//
// Çizim dosyaları (her biri yalnız kendi türlerini çizer, başkasına null):
//   garden_look_art_seats.dart   → paintSeatsLook   (oturma, çit, çalı)
//   garden_look_art_houses.dart  → paintHousesLook  (kulübeler, kuyu, çardak)
//   garden_look_art_decor.dart   → paintDecorLook   (ışık, su, süs, taşıtlar)

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import '../look2/look.dart';
import 'garden_decor_any.dart';
import 'garden_decor_built.dart' show paintBuiltDecor;
import 'garden_decor_levels.dart' show paintLevelOverlay;
import 'garden_facing.dart';
import 'garden_look_art_decor.dart';
import 'garden_look_art_farm.dart';
import 'garden_look_art_houses.dart';
import 'garden_look_art_ranch.dart';
import 'garden_look_art_seats.dart';
import 'garden_look_art_works.dart';
import 'garden_side_buildings.dart';
import 'garden_side_decor.dart';
import 'garden_side_nature.dart';
import 'garden_time.dart';

/// En yüksek seviye (lib/features/shop/upgrades.dart kMaxItemLevel ile aynı).
const int kLookMaxLevel = 5;

/// Seviyeli türler ve çizim payları: (üst, her yan). Çit ve çalının yan
/// payı 0'dır, yan yana dizilen parçalar boşluksuz birleşsin.
const Map<String, (int top, int side)> kTierHeadroom = {
  // garden_look_art_seats.dart
  'bench': (8, 3),
  'heartBench': (8, 3),
  'swing': (8, 3),
  'hammock': (8, 2),
  'picketFence': (6, 0),
  'hedge': (6, 0),
  // garden_look_art_houses.dart
  'catHouse': (10, 4),
  'toolShed': (10, 4),
  'birdhouse': (6, 2),
  'mailbox': (6, 2),
  'apiary': (8, 3),
  'well': (10, 3),
  'gazebo': (12, 4),
  // garden_look_art_decor.dart
  'scarecrow': (0, 0),
  'lamp': (8, 3),
  'fountain': (10, 4),
  'catTree': (8, 3),
  'firePit': (10, 3),
  'stoneLantern': (8, 2),
  'birdBath': (8, 3),
  'cropPlot': (4, 2),
  'chickenCoop': (10, 4),
  'barn': (12, 4),
  'stoneOven': (10, 4),
  // garden_look_art_ranch.dart (tarla, hayvanlar, meyveler)
  'cowShed': (10, 4),
  'sheepPen': (10, 4),
  'appleTree': (8, 4),
  'berryBush': (6, 3),
  // garden_look_art_works.dart (atölyeler)
  'feedMill': (10, 4),
  'windmill': (6, 6),
  'dairy': (10, 4),
  'jamPot': (10, 4),
  'loom': (8, 3),
  'pastryTable': (10, 4),
};

Set<String> get kTieredKinds => kTierHeadroom.keys.toSet();

/// Bir görünüşün sprite kutusu: boyut ve ayak noktası (sprite içinde).
typedef LookBox = ({int w, int h, int ax, int ay});

/// [kind]'ın [dir] yönünde, [level] seviyesindeki sprite kutusu. Seviyeli
/// türlerde her seviye aynı (paylı) kutuyu kullanır.
LookBox lookBox(String kind, int dir) {
  if (look2Box(kind, dir) case final box?) return box;
  final k = facedKind(kind, dir);
  final hr = kTierHeadroom[kind];
  if (hr == null) return (w: k.w, h: k.h, ax: k.ax, ay: k.ay);
  final (top, side) = hr;
  return (w: k.w + 2 * side, h: k.h + top, ax: k.ax + side, ay: k.ay + top);
}

/// Gece titremesinde kapatılan camlar, paylı lamba resmi içinde.
const lampGlass = <int, List<Rect>>{
  1: [Rect.fromLTWH(6, 12, 3, 4)],
  2: [Rect.fromLTWH(6, 11, 3, 3)],
  3: [Rect.fromLTWH(2, 12, 3, 3), Rect.fromLTWH(10, 12, 3, 3)],
  4: [
    Rect.fromLTWH(6, 6, 3, 4),
    Rect.fromLTWH(1, 11, 2, 3),
    Rect.fromLTWH(12, 11, 2, 3)
  ],
  5: [
    Rect.fromLTWH(6, 6, 3, 2),
    Rect.fromLTWH(2, 15, 2, 3),
    Rect.fromLTWH(11, 15, 2, 3)
  ],
};

/// Önbellek anahtarı (`GardenArt.props`).
String lookKey(String kind, int variant, int dir, int level) =>
    'look:$kind#$variant>$dir@$level';

/// Görünüşü çizer: tam [lookBox] boyutunda. Yön 3 (ve aynalanan türlerde
/// 3) yatay aynadır. Çizim dosyası bir görünüşü henüz çizmiyorsa ön çizim
/// (ve eski seviye süsü) kutunun ayak noktasına oturtulur.
PixelCanvas paintLook(
    String kind, int variant, int dir, int level, GardenTime t) {
  if (paintLook2(kind, variant, dir, level, t) case final c?) return c;
  return tinted(_paintOldLook(kind, variant, dir, level, t), t);
}

PixelCanvas _paintOldLook(
    String kind, int variant, int dir, int level, GardenTime t) {
  final lv = level < 1 ? 1 : (level > kLookMaxLevel ? kLookMaxLevel : level);
  if (kind == 'scarecrow' && dir == 0) {
    return paintBuiltDecor(kind, variant, t, level: lv);
  }
  final ad = facingArtDir(kind, dir);
  final box = lookBox(kind, dir);
  var c = (ad == 0
          ? null
          : paintNatureSide(kind, variant, ad, lv, t) ??
              paintDecorSide(kind, variant, ad, lv, t) ??
              paintBuildingSide(kind, variant, ad, lv, t)) ??
      paintRanchLook(kind, variant, ad, lv, t) ??
      paintWorksLook(kind, variant, ad, lv, t) ??
      paintSeatsLook(kind, variant, ad, lv, t) ??
      paintHousesLook(kind, variant, ad, lv, t) ??
      paintDecorLook(kind, variant, ad, lv, t) ??
      paintFarmLook(kind, variant, ad, lv, t);
  if (c != null && (c.width != box.w || c.height != box.h)) c = null;
  c ??= _fallback(kind, variant, dir, lv, t, box);
  return facingMirrored(dir) ? _mirror(c) : c;
}

PixelCanvas _fallback(
    String kind, int variant, int dir, int level, GardenTime t, LookBox box) {
  final front = lookBox(kind, 0);
  final base = paintAnyKind(kind, variant, t);
  final out = PixelCanvas(box.w, box.h);
  // Ön çizim (paysız boyut) ayak noktasından hizalanır.
  final fk = facedKind(kind, 0);
  final dx = box.ax - fk.ax, dy = box.ay - fk.ay;
  out.blit(base, dx, dy);
  if (level >= 2 && level <= 3 && front.w == box.w) {
    out.blit(paintLevelOverlay(kind, variant, level, t), dx, dy);
  }
  return out;
}

PixelCanvas _mirror(PixelCanvas src) {
  final out = PixelCanvas(src.width, src.height);
  for (var y = 0; y < src.height; y++) {
    for (var x = 0; x < src.width; x++) {
      final p = src.pixel(x, y);
      if (p.a == 0) continue;
      out.fillRect(
          Rect.fromLTWH((src.width - 1 - x).toDouble(), y.toDouble(), 1, 1), p);
    }
  }
  return out;
}

/// Durağan küçük resim (market, çanta, yükseltme): bahçede hareketli çizilen
/// parçalar (yel değirmeninin kanatları) da resmin içindedir.
PixelCanvas paintLookStill(
        String kind, int variant, int dir, int level, GardenTime t) =>
    kind != 'windmill'
        ? paintLook(kind, variant, dir, level, t)
        : drawsNew(kind, dir)
            ? (paintLook(kind, variant, dir, level, t)
              ..blit(millSail2(level, dir, t), 0, 0))
            : paintWindmillPortrait(level, t);
