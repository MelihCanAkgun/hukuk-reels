// İki görünüm arasındaki anahtar ve yeni görünümün çizim kapısı.
//
// Kayıt, kurallar ve ayak izleri ortaktır; yalnız çizim değişir. Yeni dilde
// henüz çizilmemiş her şey null döner ve eski hâliyle görünür.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/pixel_canvas.dart';
import '../farm/farm_rules.dart' show kCropArtH, kCropArtW;
import '../garden/garden_facing.dart';
import '../garden/garden_shop_kinds.dart' show gardenKind;
import '../garden/garden_time.dart';
import 'garden/barns.dart';
import 'garden/carry.dart';
import 'garden/decor.dart';
import 'garden/field.dart';
import 'garden/homes.dart';
import 'garden/retreat.dart';
import 'garden/shrubs.dart';
import 'garden/things.dart';
import 'garden/things_live.dart';
import 'garden/trees.dart';
import 'garden/works.dart';
import 'garden/works_anim.dart' show worksSail;
import 'kit.dart';
import 'palette.dart';

/// Yeni görünüm açık mı; seçim yapılmadıysa açıktır. Kayda değil cihaza yazılır.
final ValueNotifier<bool> newLook = ValueNotifier(true);
const _key = 'yeni_gorunum';

Future<void> loadLook() async {
  final prefs = await SharedPreferences.getInstance();
  newLook.value = prefs.getBool(_key) ?? true;
}

void setLook(bool on) {
  if (newLook.value == on) return;
  newLook.value = on;
  unawaited(SharedPreferences.getInstance()
      .then((p) => p.setBool(_key, on))
      .catchError((_) => false));
}

/// Çizim dosyalarının sırası; ilk çizen kazanır.
const _makers = [
  homesPiece,
  treesPiece,
  shrubsPiece,
  thingsPiece,
  fieldPiece,
  barnsPiece,
  worksPiece,
  decorPiece,
  retreatPiece,
];

final _pieces = <(String, int, int, int, GardenSeason), Piece?>{};

/// Yeni dildeki eşya; çizilmediyse null. Yön 3, yön 1'in (yalnız aynalanan
/// türde 0'ın) aynasıdır. Aynı türün aynı yönü her seviye, varyant ve
/// mevsimde aynı tuval ve ayak noktasını kullanır ([look2Box]).
Piece? look2(String kind, int variant, int dir, int level, GardenSeason s) {
  final lv = level.clamp(1, 5);
  return _pieces.putIfAbsent((kind, variant, dir, lv, s), () {
    final ad = facingArtDir(kind, dir);
    for (final make in _makers) {
      final p = make(kind, variant, ad, lv, s);
      if (p != null) return facingMirrored(dir) ? p.mirrored : p;
    }
    return null;
  });
}

/// Şu an bu eşya yeni dilde mi çiziliyor?
bool drawsNew(String kind, int dir) =>
    newLook.value && look2(kind, 0, dir, 1, GardenSeason.summer) != null;

({int w, int h, int ax, int ay})? look2Box(String kind, int dir) {
  if (!newLook.value || gardenKind(kind) == null) return null;
  final p = look2(kind, 0, dir, 1, GardenSeason.summer);
  return p == null ? null : (w: p.art.w, h: p.art.h, ax: p.ax, ay: p.ay);
}

PixelCanvas bakePiece(Piece p, GardenTime t, {bool soft = false}) =>
    bakeArt(p.art, t, wild: p.wild, soft: soft);

PixelCanvas bakeArt(Art a, GardenTime t,
    {bool wild = false, bool soft = false}) {
  final cells = Uint8List.fromList(a.cells);
  if (wild) {
    for (var i = 0; i < cells.length; i++) {
      if (cells[i] != 0) cells[i] |= kWildBit;
    }
  }
  return PixelCanvas(a.w, a.h)
    ..paintCells(cells, a.w, a.h, toneTable(t, soft: soft));
}

/// Yeni görünümün eşya resmi ya da null (eski çizim kullanılır).
PixelCanvas? paintLook2(
    String kind, int variant, int dir, int level, GardenTime t) {
  if (!newLook.value) return null;
  final p = look2(kind, variant, dir, level, t.season);
  return p == null ? null : bakePiece(p, t);
}

/// Canlanan eşyanın kare sayısı; canlanmayan ya da eski çizilen türde 0.
int liveFrames(String kind, int dir, GardenSeason s) =>
    drawsNew(kind, dir) && !(kind == 'fountain' && s == GardenSeason.winter)
        ? kLiveFrames[kind] ?? 0
        : 0;

PixelCanvas? paintLive(
    String kind, int variant, int dir, int level, int frame, GardenTime t) {
  final p =
      livePiece(kind, variant, facingArtDir(kind, dir), level, t.season, frame);
  return p == null ? null : bakePiece(facingMirrored(dir) ? p.mirrored : p, t);
}

final _glass = <(String, int, int, int), List<Rect>>{};

/// Yeni çizimde ışık veren camın satırları, tuvalin kendi ölçüsünde.
List<Rect> glass2(String kind, int variant, int dir, int level) =>
    _glass.putIfAbsent((kind, variant, dir, level), () {
      final a = look2(kind, variant, dir, level, GardenSeason.summer)?.art;
      if (a == null) return const [];
      bool lit(int x, int y) =>
          a.at(x, y) == Tone.glow0 || a.at(x, y) == Tone.glow1;
      return [
        for (var y = 0; y < a.h; y++)
          for (var x = 0; x < a.w; x++)
            if (lit(x, y) && (x == 0 || !lit(x - 1, y)))
              Rect.fromLTWH(x + .0, y + .0,
                  [for (var i = x; i < a.w && lit(i, y); i++) i].length + .0, 1)
      ];
    });

/// İlk çizimin ayrıntısını bozmadan yeni bahçenin ışığına alır: renkler biraz
/// durulur, beyaz kreme, siyah sıcak koyuya döner; gece bir tık koyulur.
/// Kişiler, hayvanlar ve yeni dilde henüz çizilmemiş eşya böyle görünür.
PixelCanvas tinted(PixelCanvas c, GardenTime t) {
  if (!newLook.value) return c;
  return c
    ..mapColors((rgb) {
      final r = (rgb >> 16 & 255) / 255, g = (rgb >> 8 & 255) / 255;
      final b = (rgb & 255) / 255, l = .3 * r + .59 * g + .11 * b;
      int one(double v, double top, double low) =>
          ((low + (l + (v - l) * .87) * (top - low)) * 255)
              .round()
              .clamp(0, 255);
      return phaseColor(
              one(r, .99, .045) << 16 |
                  one(g, .955, .025) << 8 |
                  one(b, .885, .055),
              t.phase,
              .22) &
          0xFFFFFF;
    });
}

/// Yel değirmeninin duran kanatları, yapının tuvali boyunda.
PixelCanvas millSail2(int level, int dir, GardenTime t) {
  final a =
      worksSail(level.clamp(1, 5), facingArtDir('windmill', dir), 2, t.season);
  return bakePiece(facingMirrored(dir) ? Piece(a).mirrored : Piece(a), t);
}

/// Kamyon, tezgâh, sepet… yeni çizimi ya da yeni ışığa alınmış ilk çizim.
PixelCanvas carryOr(String key, PixelCanvas first, GardenTime t) {
  if (!newLook.value) return first;
  final a = carryArt(key, first.width, first.height, t.season);
  return a == null ? tinted(first, t) : bakeArt(a, t);
}

/// Ürün ve arayüz ikonu: ilk çizim, yeni görünümde yeni paletin tonlarıyla.
PixelCanvas iconTone(PixelCanvas c) => newLook.value ? tinted(c, _noon) : c;

const _noon = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);

/// Hayvan resmi: ilk çizim, yeni görünümde [tinted].
PixelCanvas animalOr(String key, GardenTime t, PixelCanvas Function() old) =>
    tinted(old(), t);

/// Ekinin [stage] aşaması (0–3).
PixelCanvas? paintCrop2(String crop, int stage, GardenTime t) {
  if (!newLook.value) return null;
  final a = cropArt(crop, stage, t.season);
  return a == null ? null : bakeArt(a, t, soft: true);
}

/// Rüzgârda sallanan ekin: [frames] kare yan yana. Kök kımıldamaz, tepe en
/// çok bir piksel kayar.
PixelCanvas? paintCropSway2(String crop, int stage, GardenTime t,
    {required int frames, bool gust = false}) {
  if (!newLook.value) return null;
  final a = cropArt(crop, stage, t.season);
  if (a == null) return null;
  final out = Art(kCropArtW * frames, kCropArtH);
  final amp = gust ? 1.4 : .9;
  for (var f = 0; f < frames; f++) {
    for (var x = 0; x < a.w; x++) {
      // Komşu saplar aynı anda değil, sırayla eğilir.
      final wave = math.sin(2 * math.pi * (f / frames - (x ~/ 4) * 4 / 64));
      for (var y = 0; y < a.h; y++) {
        final tone = a.at(x, y);
        if (tone == Tone.none) continue;
        final up = ((a.h - 1 - y) / a.h).clamp(0.0, 1.0);
        final to = (x + (amp * wave * math.pow(up, 1.5)).round())
            .clamp(0, kCropArtW - 1);
        out.dot(f * kCropArtW + to, y, tone);
      }
    }
  }
  return bakeArt(out, t, soft: true);
}
