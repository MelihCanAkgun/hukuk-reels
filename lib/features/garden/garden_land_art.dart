// ORTAK SÖZLEŞME (orkestra şefinin dosyası; çizimi Neon doldurur, imzalar
// sabit): satın alınabilir arazilerin zemini, kilitli arazi örtüsü ve
// "Satılık" tabelası. Kurallar: garden_lands.dart.
//
// Bahçe arka planı (garden_world.dart paintGardenBackground) köy zeminini
// çizdikten sonra her arazi için [paintLandGround] çağırır; kilitli arazide
// ardından [paintLandLocked]. Tabela ayrı bir sprite'tır (her karede
// çizilir, dokunulabilir): [kLandSignW]×[kLandSignH], [paintLandSign].
//
// Dört mevsim ve gün evresi: [GardenTime.season] (winter/spring/summer/
// autumn), px.tint gün evresine göre zaten gölgeler (gece koyulaşır); yanan
// şeyler (ateş böceği yok, bu durağan zemin) için px.lit. Kışın kar örtüsü,
// derede buz; sonbaharda sararmış çim ve yapraklar; ilkbaharda çiçekler;
// yazın gür yeşil. Yağmur/kar/fırtına efektleri ayrı katmandır (bu dosyanın
// işi değil) ama zemin kışın karlı olmalı.

import 'dart:math';
import 'dart:ui';

import 'garden_lands.dart';
import 'garden_px.dart';
import 'garden_time.dart';

// ── Ortak renk sabitleri (garden_terrain.dart ve garden_world.dart ile birebir) ──

const _k = Color(0xFF3B2416);
const _woodDeep = Color(0xFF5A3420);
const _woodDark = Color(0xFF7A4A2E);
const _wood = Color(0xFFB07A4C);
const _woodLight = Color(0xFFD19A68);
const _woodPanel = Color(0xFFE4BC88);
const _woodPanelDk = Color(0xFFCBA06E);
const _nail = Color(0xFFE6DCCB);

const _snow = Color(0xFFF2F7FD);
const _snowMid = Color(0xFFDCE7F6);
const _snowShadow = Color(0xFFC3D3EA);
const _snowDeep = Color(0xFFA2B6D2);
const _white = Color(0xFFFFFFFF);

// Tarla / verimli toprak (paintSoilPatch & garden_terrain.dart ile aynı)
const _f0 = Color(0xFF3A2114);
const _f1 = Color(0xFF4B2B1A);
const _f2 = Color(0xFF5A3622);
const _f3 = Color(0xFF6E442B);
const _f4 = Color(0xFF845538);

// Su ve kış buzu (garden_world.dart _pond ile uyumlu)
const _waterEdge = Color(0xFF2B679E);
const _waterDeep = Color(0xFF347AB6);
const _waterMid = Color(0xFF4798D2);
const _waterHi = Color(0xFF8FD0F6);
const _waterFoam = Color(0xFFC4EAFF);

const _iceRim = Color(0xFF89ACC8);
const _iceBase = Color(0xFFB2D4EC);
const _iceMid = Color(0xFFCDE6F6);
const _iceHi = Color(0xFFE6F4FC);
const _iceCrack = Color(0xFF7496B4);

// Taş (güneşli kaya & dere taşı)
const _stoneRim = Color(0xFF51493E);
const _stoneDk = Color(0xFF7E7668);
const _stoneMid = Color(0xFFA59C8C);
const _stoneLt = Color(0xFFC8C0B0);
const _stoneHi = Color(0xFFE8E0D2);

const _wStoneRim = Color(0xFF465064);
const _wStoneDk = Color(0xFF697488);
const _wStoneMid = Color(0xFF96A2B5);
const _wStoneLt = Color(0xFFC8D2E2);

// İp
const _ropeHi = Color(0xFFE2C38E);
const _ropeMid = Color(0xFFC29B62);
const _ropeDk = Color(0xFF825D34);

// Tabela çatısı (kır evi kiremitiyle uyumlu)
const _roofHi = Color(0xFFE0707A);
const _roof = Color(0xFFC9505C);
const _roofDk = Color(0xFFA53D4A);
const _roofEdge = Color(0xFF7E2A36);

// Altın kese / kalp / kurdele / kilit
const _goldHi = Color(0xFFFFF6B0);
const _gold = Color(0xFFFFD238);
const _goldDk = Color(0xFFD4921A);
const _goldDp = Color(0xFF8E580C);
const _tieRed = Color(0xFFB8342A);

const _heartHi = Color(0xFFFFC0D8);
const _heart = Color(0xFFF25C8E);
const _heartDk = Color(0xFFB83260);

const _badgeHi = Color(0xFFC8FFB4);
const _badgeLt = Color(0xFF5CE068);
const _badge = Color(0xFF2EA844);
const _badgeDk = Color(0xFF1B6B2B);

const _lockHi = Color(0xFFD8DEE8);
const _lockLt = Color(0xFFA8B0BE);
const _lock = Color(0xFF747C8C);
const _lockDk = Color(0xFF4A505E);
const _lockHole = Color(0xFF262A34);

// 4×4 düzenli Bayer noktalama matrisi (garden_terrain.dart ile aynı)
const List<int> _bayer4 = [
  0,
  8,
  2,
  10,
  12,
  4,
  14,
  6,
  3,
  11,
  1,
  9,
  15,
  7,
  13,
  5,
];

class _SeasonPal {
  const _SeasonPal({
    required this.g0,
    required this.g1,
    required this.g2,
    required this.g3,
    required this.g4,
    required this.o0,
    required this.o1,
    required this.o2,
    required this.o3,
    required this.o4,
    required this.worn,
    required this.sunLo,
    required this.sunMid,
    required this.sunHi,
    required this.bushDp,
    required this.bushDk,
    required this.bushMd,
    required this.bushLt,
    required this.bushHi,
    required this.weedDk,
    required this.weedMd,
    required this.weedLt,
  });

  final Color g0, g1, g2, g3, g4;
  final Color o0, o1, o2, o3, o4;
  final Color worn;
  final Color sunLo, sunMid, sunHi;
  final Color bushDp, bushDk, bushMd, bushLt, bushHi;
  final Color weedDk, weedMd, weedLt;
}

_SeasonPal _palFor(GardenSeason s) => switch (s) {
      GardenSeason.spring => const _SeasonPal(
          g0: Color(0xFF3E842A),
          g1: Color(0xFF53A038),
          g2: Color(0xFF6CBF4A),
          g3: Color(0xFF81CF5E),
          g4: Color(0xFF98E074),
          o0: Color(0xFF2D6B24),
          o1: Color(0xFF3D822E),
          o2: Color(0xFF509A3A),
          o3: Color(0xFF63AF47),
          o4: Color(0xFF79C459),
          worn: Color(0xFF7A9446),
          sunLo: Color(0xFF79CC54),
          sunMid: Color(0xFF94DE66),
          sunHi: Color(0xFFB4EE7C),
          bushDp: Color(0xFF1F4E20),
          bushDk: Color(0xFF2D6C2A),
          bushMd: Color(0xFF479438),
          bushLt: Color(0xFF6EC04E),
          bushHi: Color(0xFF94DC68),
          weedDk: Color(0xFF2F7228),
          weedMd: Color(0xFF54A83C),
          weedLt: Color(0xFF82CE5E),
        ),
      GardenSeason.summer => const _SeasonPal(
          g0: Color(0xFF317120),
          g1: Color(0xFF458C2D),
          g2: Color(0xFF5AAE3B),
          g3: Color(0xFF6EC04E),
          g4: Color(0xFF86D463),
          o0: Color(0xFF245A1B),
          o1: Color(0xFF337224),
          o2: Color(0xFF458B30),
          o3: Color(0xFF57A13D),
          o4: Color(0xFF6DB74E),
          worn: Color(0xFF6A8A3C),
          sunLo: Color(0xFF68BC44),
          sunMid: Color(0xFF86D052),
          sunHi: Color(0xFFA8E26A),
          bushDp: Color(0xFF1A421A),
          bushDk: Color(0xFF265C22),
          bushMd: Color(0xFF3E8430),
          bushLt: Color(0xFF60AD42),
          bushHi: Color(0xFF84CA58),
          weedDk: Color(0xFF286020),
          weedMd: Color(0xFF489432),
          weedLt: Color(0xFF72BC4E),
        ),
      GardenSeason.autumn => const _SeasonPal(
          g0: Color(0xFF616D29),
          g1: Color(0xFF7D8B3A),
          g2: Color(0xFF9AA64A),
          g3: Color(0xFFB0B454),
          g4: Color(0xFFC5C266),
          o0: Color(0xFF4D5822),
          o1: Color(0xFF64702D),
          o2: Color(0xFF7E8939),
          o3: Color(0xFF949B44),
          o4: Color(0xFFAAA952),
          worn: Color(0xFF908942),
          sunLo: Color(0xFFAAB04E),
          sunMid: Color(0xFFC2BE5A),
          sunHi: Color(0xFFDAD270),
          bushDp: Color(0xFF463218),
          bushDk: Color(0xFF6B4B24),
          bushMd: Color(0xFF94662C),
          bushLt: Color(0xFFBE8638),
          bushHi: Color(0xFFDAA84E),
          weedDk: Color(0xFF5A4420),
          weedMd: Color(0xFF886C34),
          weedLt: Color(0xFFB4944A),
        ),
      GardenSeason.winter => const _SeasonPal(
          g0: _snowDeep,
          g1: _snowShadow,
          g2: _snowMid,
          g3: _snow,
          g4: _white,
          o0: Color(0xFF95ACC9),
          o1: Color(0xFFB6C9E2),
          o2: Color(0xFFD2DFEF),
          o3: Color(0xFFEAF1FB),
          o4: Color(0xFFF7FAFF),
          worn: Color(0xFFBCCCE2),
          sunLo: Color(0xFFD6E3F3),
          sunMid: _snow,
          sunHi: _white,
          bushDp: Color(0xFF263C34),
          bushDk: Color(0xFF39564A),
          bushMd: Color(0xFF517264),
          bushLt: _snowShadow,
          bushHi: _snow,
          weedDk: Color(0xFF6E5E4E),
          weedMd: Color(0xFF948566),
          weedLt: Color(0xFFB8A988),
        ),
    };

/// Dikdörtgen sınırlarına kırpılmış hızlı piksel fırçası (yerel 0..w, 0..h).
class _LandBrush {
  _LandBrush(this.px, this.ox, this.oy, this.w, this.h, {this.bare = false});

  /// Kendi tabanı yok: yamalar sol kenarda kesilmez (kenarı LandBlend karıştırır).
  final bool bare;

  final GPx px;
  final int ox, oy, w, h;

  void p(int x, int y, Color col) {
    if (x < 0 || x >= w || y < 0 || y >= h) return;
    px.p(ox + x, oy + y, col);
  }

  void r(int x, int y, int rw, int rh, Color col) {
    final x0 = max(0, x);
    final y0 = max(0, y);
    final x1 = min(w, x + rw);
    final y1 = min(h, y + rh);
    if (x1 <= x0 || y1 <= y0) return;
    px.r(ox + x0, oy + y0, x1 - x0, y1 - y0, col);
  }

  /// Yarı saydam renkleri gün evresine uygun gölgelerken opaklığı korur.
  void alphaR(int x, int y, int rw, int rh, Color opaqueCol, int alpha) {
    final x0 = max(0, x);
    final y0 = max(0, y);
    final x1 = min(w, x + rw);
    final y1 = min(h, y + rh);
    if (x1 <= x0 || y1 <= y0) return;
    px.lit(ox + x0, oy + y0, x1 - x0, y1 - y0,
        px.tint(opaqueCol).withAlpha(alpha));
  }

  void shadowR(int x, int y, int rw, int rh, int alpha) {
    final x0 = max(0, x);
    final y0 = max(0, y);
    final x1 = min(w, x + rw);
    final y1 = min(h, y + rh);
    if (x1 <= x0 || y1 <= y0) return;
    px.lit(
        ox + x0, oy + y0, x1 - x0, y1 - y0, Color.fromARGB(alpha, 24, 14, 6));
  }

  void ellipse(double cx, double cy, double rx, double ry, Color col) {
    if (rx <= 0 || ry <= 0) return;
    final y0 = max(0, (cy - ry - 1).floor());
    final y1 = min(h - 1, (cy + ry).ceil());
    for (var y = y0; y <= y1; y++) {
      final dy = (y + .5 - cy) / ry;
      if (dy.abs() > 1) continue;
      final half = rx * sqrt(1 - dy * dy);
      final x0 = max(0, (cx - half - .5).ceil());
      final x1 = min(w - 1, (cx + half - .5).floor());
      if (x1 >= x0) px.r(ox + x0, oy + y, x1 - x0 + 1, 1, col);
    }
  }

  void shadowEllipse(double cx, double cy, double rx, double ry, int alpha) {
    if (rx <= 0 || ry <= 0) return;
    final y0 = max(0, (cy - ry - 1).floor());
    final y1 = min(h - 1, (cy + ry).ceil());
    final col = Color.fromARGB(alpha, 24, 14, 6);
    for (var y = y0; y <= y1; y++) {
      final dy = (y + .5 - cy) / ry;
      if (dy.abs() > 1) continue;
      final half = rx * sqrt(1 - dy * dy);
      final x0 = max(0, (cx - half - .5).ceil());
      final x1 = min(w - 1, (cx + half - .5).floor());
      if (x1 >= x0) px.lit(ox + x0, oy + y, x1 - x0 + 1, 1, col);
    }
  }

  /// Organik dalgalı kenarlı, 4×4 Bayer noktalamalı zemin yaması.
  /// Geometrik oval yerine köy zeminiyle aynı doğal piksel geçişini verir.
  void ditherPatch(
    double cx,
    double cy,
    double rx,
    double ry,
    Color col, {
    double phase = 0.0,
    double warp = 0.22,
    double feather = 3.2,
    int minX = 0,
  }) {
    if (rx <= 1 || ry <= 1) return;
    final padR = feather + max(rx, ry) * warp + 2;
    final y0 = max(0, (cy - ry - padR).floor());
    final y1 = min(h - 1, (cy + ry + padR).ceil());
    final xMin = max(bare ? 0 : minX, (cx - rx - padR).floor());
    final xMax = min(w - 1, (cx + rx + padR).ceil());
    if (xMin > xMax || y0 > y1) return;

    final invRx = 1.0 / rx;
    final invRy = 1.0 / ry;
    final scale = (rx + ry) * 0.5;
    final fInv = 1.0 / max(1.0, feather);

    for (var y = y0; y <= y1; y++) {
      final dy = (y + 0.5 - cy) * invRy;
      final dy2 = dy * dy;
      if (dy2 > 2.2) continue;

      // Yatay şeritleri birleştirerek çiz (dither kenarı + dolu iç şerit).
      var runStart = -1;
      for (var x = xMin; x <= xMax; x++) {
        final dx = (x + 0.5 - cx) * invRx;
        final d2 = dx * dx + dy2;
        if (d2 > 2.2) {
          if (runStart >= 0) {
            px.r(ox + runStart, oy + y, x - runStart, 1, col);
            runStart = -1;
          }
          continue;
        }
        final d = sqrt(d2);
        final ang = atan2(dy, dx);
        final wob = warp *
            (0.60 * sin(ang * 3.0 + phase) +
                0.28 * sin(ang * 5.0 - phase * 1.7) +
                0.12 * cos(ang * 2.0 + phase * 0.6));
        // İzin verilen sol geçiş yumuşatması (minX yakınına yavaşça erir).
        final sd = (d - (1.0 + wob)) * scale;
        bool inside;
        if (sd <= -feather) {
          inside = true;
        } else if (sd >= feather) {
          inside = false;
        } else {
          final f = (feather - sd) * 0.5 * fInv;
          final thresh = (f * 16.0).floor();
          final b = _bayer4[(((oy + y) & 3) << 2) | ((ox + x) & 3)];
          inside = thresh > b;
        }
        if (inside) {
          if (runStart < 0) runStart = x;
        } else if (runStart >= 0) {
          px.r(ox + runStart, oy + y, x - runStart, 1, col);
          runStart = -1;
        }
      }
      if (runStart >= 0) {
        px.r(ox + runStart, oy + y, xMax - runStart + 1, 1, col);
      }
    }
  }
}

int _landSeed(GardenLand land, int seed, int salt) =>
    ((seed * 1664525 + land.perk.index * 7919 + salt * 1013904223) &
        0x3FFFFFFF);

/// Arazinin zemini (sahipli ya da değil, her zaman çizilir). [rect]: köy
/// koordinatı; [oy]: köy y = 0'ın tuvaldeki satırı (arka planda zemin
/// çizgisi, paintTerrain'deki `oy` ile aynı). [base] kapalıysa düz çim tabanı
/// çizilmez: bahçede bütün araziler paintTerrain'in sürekli zeminine oturur,
/// kenarlarını LandBlend karıştırır.
void paintLandGround(GPx px, GardenLand land, Rectangle<int> rect, GardenTime t,
    {required int oy, required int seed, bool base = true}) {
  final w = rect.width;
  final h = rect.height;
  if (w <= 0 || h <= 0) return;

  final b = _LandBrush(px, rect.left, oy + rect.top, w, h, bare: !base);
  final pal = _palFor(t.season);
  final rng = Random(_landSeed(land, seed, 11));
  final winter = t.winter;

  // 1. Köy zeminiyle birebir aynı temel zemin rengi + Bayer noktalamalı doku.
  if (base) {
    b.r(0, 0, w, h, winter ? pal.g3 : pal.g2);
    _paintBaseUndulation(b, pal, rng, winter);
  }

  // 2. Araziye özgü karakter (sol kenardan yumuşakçe içeri başlar).
  switch (land.perk) {
    case LandPerk.meadow:
      _paintMeadowGround(b, pal, t.season, rng);
    case LandPerk.fertile:
      _paintFertileGround(b, pal, t.season, rng);
    case LandPerk.creek:
      _paintCreekGround(b, pal, t.season, rng);
    case LandPerk.sunny:
      _paintSunnyGround(b, pal, t.season, rng);
    case LandPerk.orchard:
      _paintOrchardGround(b, pal, t.season, rng);
    case LandPerk.blossom:
      _paintBlossomGround(b, pal, t.season, rng);
  }

  // 3. Köy çimiyle kesintisiz birleşen ince zemin dokusu (tutamlar / kar izi).
  _paintGroundMicroDetails(b, pal, t.season, land.perk, rng);
}

void _paintBaseUndulation(
  _LandBrush b,
  _SeasonPal pal,
  Random rng,
  bool winter,
) {
  final areaScale = max(1, (b.w * b.h) ~/ 25600);
  final darkCol = winter ? pal.g2 : pal.g1;
  final lightCol = winter ? pal.g4 : pal.g3;

  for (var i = 0; i < 11 * areaScale; i++) {
    b.ditherPatch(
      rng.nextDouble() * b.w,
      rng.nextDouble() * b.h,
      14.0 + rng.nextDouble() * 18.0,
      9.0 + rng.nextDouble() * 12.0,
      darkCol,
      phase: rng.nextDouble() * pi * 2,
      warp: 0.25,
      feather: 3.8,
    );
  }
  for (var i = 0; i < 11 * areaScale; i++) {
    b.ditherPatch(
      rng.nextDouble() * b.w,
      rng.nextDouble() * b.h,
      12.0 + rng.nextDouble() * 16.0,
      8.0 + rng.nextDouble() * 11.0,
      lightCol,
      phase: rng.nextDouble() * pi * 2,
      warp: 0.25,
      feather: 3.8,
    );
  }
}

void _paintGrassTuft(
  _LandBrush b,
  int x,
  int y,
  Color dk,
  Color md,
  Color lt,
  int shape,
) {
  b.p(x, y, dk);
  if (shape == 0) {
    b.p(x - 1, y - 1, lt);
    b.p(x + 1, y - 1, md);
  } else if (shape == 1) {
    b.p(x, y - 1, md);
    b.p(x - 1, y - 2, lt);
    b.p(x + 1, y - 1, lt);
  } else {
    b.p(x - 1, y, dk);
    b.p(x - 1, y - 1, md);
    b.p(x + 1, y - 1, md);
    b.p(x - 1, y - 2, lt);
    b.p(x + 1, y - 2, lt);
  }
}

void _paintRock(
  _LandBrush b,
  int x,
  int y,
  int rw,
  int rh,
  bool winter,
) {
  final rim = winter ? _wStoneRim : _stoneRim;
  final dk = winter ? _wStoneDk : _stoneDk;
  final md = winter ? _wStoneMid : _stoneMid;
  final lt = winter ? _wStoneLt : _stoneLt;
  final hi = winter ? _white : _stoneHi;

  b.shadowR(x, y + rh, rw + 1, 1, 0x3A);
  // Yuvarlatılmış kaya silüeti.
  b.r(x, y + 1, rw, max(1, rh - 1), rim);
  b.r(x + 1, y, max(1, rw - 2), rh, rim);
  if (rw >= 5 && rh >= 4) {
    b.r(x + 1, y + 1, rw - 2, rh - 2, md);
    b.r(x + 1, y + 1, rw - 3, 1, lt);
    b.r(x + 1, y + 1, 2, 1, hi);
    b.r(x + 1, y + rh - 2, rw - 2, 1, dk);
    b.p(x + rw - 2, y + 2, dk);
  } else if (rw >= 4 && rh >= 3) {
    b.r(x + 1, y + 1, rw - 2, rh - 2, md);
    b.r(x + 1, y + 1, max(1, rw - 3), 1, lt);
    b.p(x + 1, y + 1, hi);
    b.r(x + 1, y + rh - 2, rw - 2, 1, dk);
  } else {
    b.r(x + 1, y + 1, max(1, rw - 2), max(1, rh - 1), md);
    b.p(x + 1, y + 1, lt);
  }
  if (winter) {
    b.r(x + 1, y, max(1, rw - 2), 1, _snow);
    b.p(x + 1, y, _white);
  }
}

void _paintSnowMound(
  _LandBrush b,
  double cx,
  double cy,
  double rx,
  double ry,
  _SeasonPal pal,
  double phase,
) {
  b.ditherPatch(cx + 1.0, cy + 1.8, rx, ry * .85, pal.g1,
      phase: phase, warp: 0.18, feather: 2.2);
  b.ditherPatch(cx, cy, rx, ry, pal.g3, phase: phase, warp: 0.18, feather: 2.0);
  b.ditherPatch(cx - rx * .14, cy - ry * .22, rx * .68, ry * .52, pal.g4,
      phase: phase, warp: 0.14, feather: 1.8);
}

// ── 1. Geniş Çayır (meadow) ──

void _paintMeadowGround(
  _LandBrush b,
  _SeasonPal pal,
  GardenSeason season,
  Random rng,
) {
  final winter = season == GardenSeason.winter;
  if (winter) {
    // Karla örtülü yumuşak çayır tümsekleri ve kardan çıkan kuru otlar.
    final mounds = max(8, (b.w * b.h) ~/ 2400);
    for (var i = 0; i < mounds; i++) {
      final cx = 18.0 + rng.nextDouble() * max(1, b.w - 28);
      final cy = 12.0 + rng.nextDouble() * max(1, b.h - 24);
      final rx = 9.0 + rng.nextDouble() * 11.0;
      final ry = 4.5 + rng.nextDouble() * 4.5;
      _paintSnowMound(b, cx, cy, rx, ry, pal, rng.nextDouble() * pi * 2);
    }
    final stalks = max(16, (b.w * b.h) ~/ 1400);
    for (var i = 0; i < stalks; i++) {
      final x = 10 + rng.nextInt(max(1, b.w - 16));
      final y = 8 + rng.nextInt(max(1, b.h - 14));
      b.p(x, y, pal.weedMd);
      b.p(x, y - 1, pal.weedLt);
      if (rng.nextBool()) {
        b.p(x + 1, y, pal.g1);
        b.p(x + 1, y - 1, pal.weedMd);
      }
    }
    return;
  }

  // Açık güneşli çayır yamaları (Bayer noktalamalı yumuşak geçiş).
  final patches = max(10, (b.w * b.h) ~/ 2200);
  for (var i = 0; i < patches; i++) {
    b.ditherPatch(
      18.0 + rng.nextDouble() * max(1, b.w - 26),
      10.0 + rng.nextDouble() * max(1, b.h - 20),
      12.0 + rng.nextDouble() * 15.0,
      7.0 + rng.nextDouble() * 10.0,
      i.isEven ? pal.g3 : pal.g4,
      phase: rng.nextDouble() * pi * 2,
      warp: 0.24,
      feather: 3.6,
      minX: 8,
    );
  }

  if (season == GardenSeason.autumn) {
    // Sonbaharda kuru sarı-kahverengi ot öbekleri ve kır yaprakları.
    final dryCount = max(42, (b.w * b.h) ~/ 540);
    for (var i = 0; i < dryCount; i++) {
      final x = 10 + rng.nextInt(max(1, b.w - 16));
      final y = 8 + rng.nextInt(max(1, b.h - 14));
      b.p(x, y, pal.weedDk);
      b.p(x - 1, y - 1, pal.weedMd);
      b.p(x + 1, y - 1, pal.weedLt);
      if (rng.nextInt(3) == 0) b.p(x, y - 2, pal.weedLt);
    }
    final leaves = max(22, (b.w * b.h) ~/ 1100);
    const cols = [
      Color(0xFFE08A2E),
      Color(0xFFF2B33A),
      Color(0xFFC9452A),
      Color(0xFF9C6CE0),
    ];
    for (var i = 0; i < leaves; i++) {
      final x = 12 + rng.nextInt(max(1, b.w - 18));
      final y = 8 + rng.nextInt(max(1, b.h - 14));
      final c = cols[rng.nextInt(cols.length)];
      b.p(x, y, c);
      b.p(x + 1, y, rng.nextBool() ? c : const Color(0xFF8E341A));
    }
    return;
  }

  // İlkbahar: papatya ve gelincik kümeleri; Yaz: sıcak sarı kır çiçekleri.
  final clusters = max(14, (b.w * b.h) ~/ 1600);
  for (var c = 0; c < clusters; c++) {
    final cx = 14 + rng.nextInt(max(1, b.w - 22));
    final cy = 10 + rng.nextInt(max(1, b.h - 18));
    final count = 3 + rng.nextInt(4);
    for (var k = 0; k < count; k++) {
      final x = cx + rng.nextInt(15) - 7;
      final y = cy + rng.nextInt(11) - 5;
      b.p(x, y + 1, pal.g0);
      if (season == GardenSeason.spring) {
        final kind = rng.nextInt(10);
        if (kind < 5) {
          // Papatya (beyaz yapraklar + sarı göbek).
          b.p(x, y, const Color(0xFFFFE27A));
          b.p(x - 1, y, _white);
          b.p(x + 1, y, _white);
          b.p(x, y - 1, _white);
        } else if (kind < 9) {
          // Gelincik (kırmızı yapraklar + koyu merkez).
          b.p(x, y, const Color(0xFF3E1818));
          b.p(x - 1, y, const Color(0xFFE84C5A));
          b.p(x + 1, y, const Color(0xFFE84C5A));
          b.p(x, y - 1, const Color(0xFFFF7A88));
        } else {
          b.p(x, y, const Color(0xFFFFB3D1));
          b.p(x + 1, y, const Color(0xFFFF87B4));
        }
      } else {
        // Yaz: sarı kır çiçekleri öbekleri.
        final kind = rng.nextInt(10);
        if (kind < 6) {
          b.p(x, y, const Color(0xFFFFE27A));
          b.p(x + 1, y, const Color(0xFFFFC43A));
          b.p(x, y - 1, const Color(0xFFFFF4A8));
        } else if (kind < 8) {
          b.p(x, y, const Color(0xFFFFB64A));
          b.p(x - 1, y, const Color(0xFFFFE27A));
        } else {
          b.p(x, y, _white);
          b.p(x + 1, y - 1, const Color(0xFFFFE27A));
        }
      }
    }
  }
}

// ── 2. Verimli Ova (fertile) ──

void _paintFertileGround(
  _LandBrush b,
  _SeasonPal pal,
  GardenSeason season,
  Random rng,
) {
  final winter = season == GardenSeason.winter;

  // Gür çim alt tonları (kış hariç).
  if (!winter) {
    for (var i = 0; i < 8; i++) {
      b.ditherPatch(
        18.0 + rng.nextDouble() * max(1, b.w - 28),
        10.0 + rng.nextDouble() * max(1, b.h - 20),
        14.0 + rng.nextDouble() * 14.0,
        9.0 + rng.nextDouble() * 10.0,
        i.isEven ? pal.o2 : pal.g1,
        phase: rng.nextDouble() * pi * 2,
        warp: 0.24,
        feather: 3.6,
        minX: 8,
      );
    }
  }

  // Organik, düzensiz şekilli verimli toprak lekeleri (5 doğal yama).
  final spots = <(double, double, double, double)>[
    (b.w * .33, b.h * .23, 21, 11),
    (b.w * .71, b.h * .29, 25, 13),
    (b.w * .45, b.h * .54, 24, 12),
    (b.w * .27, b.h * .79, 20, 11),
    (b.w * .72, b.h * .76, 23, 12),
  ];

  for (final (sx, sy, srx, sry) in spots) {
    final cx = sx + (rng.nextDouble() - .5) * 10;
    final cy = sy + (rng.nextDouble() - .5) * 10;
    final rx = srx * (.85 + rng.nextDouble() * .24);
    final ry = sry * (.85 + rng.nextDouble() * .24);
    final ph = rng.nextDouble() * pi * 2;

    if (winter) {
      // Kış: kar örtüsünün altından organik koyu sürülmüş toprak çizgileri.
      b.ditherPatch(cx, cy, rx + 3, ry + 2, pal.g2,
          phase: ph, warp: 0.25, feather: 3.2, minX: 10);
      final topY = (cy - ry * .70).round();
      final botY = (cy + ry * .70).round();
      for (var y = topY; y <= botY; y += 4) {
        final dy = (y - cy) / ry;
        if (dy.abs() >= .90) continue;
        final half = (rx * sqrt(1 - dy * dy) * .88).round();
        var x = max(14, (cx - half).round() + rng.nextInt(4));
        final xEnd = min(b.w - 8, (cx + half).round());
        while (x < xEnd - 3) {
          final len = min(4 + rng.nextInt(7), xEnd - x);
          b.r(x, y - 1, len, 1, pal.g1);
          b.r(x, y, len, 1, _f1);
          if (len > 3) b.r(x + 1, y, len - 2, 1, _f2);
          b.r(x, y + 1, len, 1, pal.g4);
          x += len + 4 + rng.nextInt(5);
        }
      }
      continue;
    }

    // Yumuşak aşınmış çim -> koyu verimli toprak geçişi.
    b.ditherPatch(cx, cy, rx + 3.2, ry + 2.4, pal.worn,
        phase: ph, warp: 0.26, feather: 2.8, minX: 10);
    b.ditherPatch(cx, cy, rx, ry, _f2,
        phase: ph, warp: 0.26, feather: 2.2, minX: 12);
    b.ditherPatch(cx - 1.5, cy - .6, rx * .80, ry * .76, _f3,
        phase: ph + 0.5, warp: 0.22, feather: 2.2, minX: 13);

    // Kırık, organik karık çizgileri ve kesek dokusu.
    final topY = (cy - ry * .68).round();
    final botY = (cy + ry * .68).round();
    for (var y = topY; y <= botY; y += 3) {
      final dy = (y - cy) / ry;
      if (dy.abs() >= .88) continue;
      final half = (rx * sqrt(1 - dy * dy) * .78).round();
      var x = max(14, (cx - half).round() + rng.nextInt(3));
      final xEnd = min(b.w - 8, (cx + half).round());
      while (x < xEnd - 2) {
        final len = min(3 + rng.nextInt(6), xEnd - x);
        b.r(x, y, len, 1, _f1);
        if (y + 1 <= botY) {
          b.r(x + 1, y + 1, max(1, len - 1), 1, _f4);
        }
        if (rng.nextInt(4) == 0) b.p(x, y, _f0);
        x += len + 2 + rng.nextInt(4);
      }
    }

    // Gür çim tutamları ve ilkbaharda taze filizler.
    for (var k = 0; k < 7; k++) {
      final a = rng.nextDouble() * pi * 2;
      final gx = (cx + cos(a) * (rx + 1.5)).round();
      final gy = (cy + sin(a) * (ry + 1.5)).round();
      _paintGrassTuft(b, gx, gy, pal.o0, pal.o2, pal.g4, k % 3);
    }
    if (season == GardenSeason.spring) {
      for (var k = 0; k < 4; k++) {
        final sxp = (cx + (rng.nextDouble() - .5) * rx * .9).round();
        final syp = (cy + (rng.nextDouble() - .5) * ry * .9).round();
        b.p(sxp, syp, pal.g1);
        b.p(sxp, syp - 1, pal.g4);
        b.p(sxp + 1, syp - 1, pal.g3);
      }
    }
  }
}

// ── 3. Dere Kenarı (creek) ──

void _paintCreekGround(
  _LandBrush b,
  _SeasonPal pal,
  GardenSeason season,
  Random rng,
) {
  final winter = season == GardenSeason.winter;
  // İnce dere arazinin doğu (sağ) tarafında kıvrılır; orta kısım tarlalar
  // için geniş kalır.
  final baseX = max(24.0, b.w - 30.0);
  final amp = min(8.0, b.w * 0.06);
  final phase = rng.nextDouble() * pi * 2;

  double creekCenter(int y) {
    final fy = y / max(1, b.h);
    return baseX + sin(fy * pi * 2.2 + phase) * amp + sin(fy * pi * 5.0) * 1.6;
  }

  // Dere arazinin içinde, taşların arasındaki bir kaynaktan doğar; komşu
  // arazinin sınırında kesilmiş gibi durmaz.
  final spring = min(30, b.h ~/ 5);
  final sx0 = creekCenter(spring);
  b.ditherPatch(sx0, spring + 1.0, 10, 7, winter ? pal.g2 : pal.o2,
      phase: phase, warp: .2, feather: 2.6);

  // 1. Organik nemli dere kıyısı çimi (kışın kabarmış kar kıyısı).
  for (var y = spring; y < b.h; y++) {
    final cx = creekCenter(y);
    final halfW = 1.7 + 0.75 * sin(y * 0.09 + phase);
    final outer = halfW + 4.0 + sin(y * 0.21) * 1.2;
    final x0 = (cx - outer).round();
    final x1 = (cx + outer).round();
    if (winter) {
      b.r(x0, y, x1 - x0 + 1, 1, pal.g2);
      b.r((cx - halfW - 2.4).round(), y, 3, 1, pal.g4);
      b.r((cx + halfW + 0.6).round(), y, 3, 1, pal.g4);
    } else {
      for (var x = x0; x <= x1; x++) {
        final dist = (x - cx).abs() - halfW;
        if (dist <= 1.6) {
          b.p(x, y, pal.o1);
        } else if (dist <= 3.0) {
          b.p(x, y, pal.o2);
        } else if (((x + y) & 1) == 0) {
          b.p(x, y, pal.o2);
        }
      }
    }
  }

  // 2. Dere suyu (2..5 px genişlik) veya kışın belirgin donmuş buz şeridi.
  for (var y = spring; y < b.h; y++) {
    final cx = creekCenter(y);
    final wPx = (3.4 + 1.3 * sin(y * 0.08 + phase)).round().clamp(2, 5).toInt();
    final x0 = (cx - wPx * 0.5).round();

    if (winter) {
      b.r(x0 - 1, y, wPx + 2, 1, _iceRim);
      b.r(x0, y, wPx, 1, _iceBase);
      if (wPx >= 3) {
        b.r(x0 + 1, y, wPx - 2, 1, _iceMid);
      }
      if (y % 6 == 0 && wPx >= 3) {
        b.p(x0 + 1, y, _iceHi);
      }
      if (y % 11 == 4 && wPx >= 3) {
        b.p(x0, y, _iceCrack);
        b.p(x0 + 1, y + 1, _iceCrack);
      }
      if (y % 9 == 2) {
        b.p(x0 + (y % wPx), y, _white);
      }
    } else {
      b.r(x0, y, wPx, 1, _waterEdge);
      if (wPx >= 3) {
        b.r(x0 + 1, y, wPx - 2, 1, _waterMid);
      } else {
        b.p(x0, y, _waterDeep);
      }
      if (y % 5 == 0 && wPx >= 3) {
        b.p(x0 + 1, y, _waterHi);
      }
      if (y % 11 == 3 && wPx >= 4) {
        b.p(x0 + 2, y, _waterFoam);
      }
      // Sonbaharda derenin üstünde yüzen yapraklar.
      if (season == GardenSeason.autumn && y % 9 == 4) {
        const leafCols = [
          Color(0xFFE08A2E),
          Color(0xFFC9452A),
          Color(0xFFF2B33A),
        ];
        final lx = x0 + (y ~/ 9) % wPx;
        final col = leafCols[(y ~/ 9) % leafCols.length];
        b.p(lx, y, col);
        b.p(lx + 1, y, col);
      }
    }
  }

  b.ellipse(sx0, spring + .5, 5.4, 3.6, winter ? _iceRim : _waterEdge);
  b.ellipse(sx0, spring + .5, 4.2, 2.5, winter ? _iceBase : _waterMid);
  b.r(sx0.round() - 2, spring - 1, 3, 1, winter ? _iceHi : _waterHi);
  _paintRock(b, sx0.round() - 8, spring - 4, 6, 4, winter);
  _paintRock(b, sx0.round() - 2, spring - 6, 7, 4, winter);
  _paintRock(b, sx0.round() + 5, spring - 2, 4, 3, winter);

  // 3. Dere kenarı taşları ve sazlık öbekleri.
  for (var y = spring + 9; y < b.h - 7; y += 9 + rng.nextInt(6)) {
    final cx = creekCenter(y);
    final sideSign = rng.nextBool() ? -1 : 1;
    final sx = (cx + sideSign * (3.6 + rng.nextDouble() * 3.2)).round();

    if (rng.nextInt(3) == 0) {
      _paintRock(b, sx - 1, y, 4 + rng.nextInt(2), 2 + rng.nextInt(2), winter);
    } else {
      // Sazlık (4-6 px dikey saplar + kamış ucu).
      final stemDk = winter ? pal.weedDk : pal.o0;
      final stemLt = winter ? pal.weedLt : pal.g3;
      for (var k = -1; k <= 1; k++) {
        final hStalk = 4 + rng.nextInt(3);
        final rx = sx + k * 2;
        b.r(rx, y - hStalk, 1, hStalk, k == 0 ? stemDk : stemLt);
        if (!winter && k == 0 && season != GardenSeason.spring) {
          b.r(rx, y - hStalk - 1, 1, 2, const Color(0xFF6B3E22));
        } else if (winter && k == 0) {
          b.p(rx, y - hStalk, _snow);
        }
      }
    }
  }

  // 4. Mevsimsel kıyı süsleri.
  if (season == GardenSeason.spring) {
    for (var y = spring + 8; y < b.h - 10; y += 15) {
      final cx = creekCenter(y);
      final fx = (cx - 6 - rng.nextInt(4)).round();
      b.p(fx, y, const Color(0xFF94C8FF));
      b.p(fx + 1, y, _white);
      b.p(fx, y + 1, pal.o0);
    }
  } else if (season == GardenSeason.autumn) {
    const leafCols = [Color(0xFFE08A2E), Color(0xFFC9452A), Color(0xFFF2B33A)];
    for (var y = spring + 8; y < b.h - 8; y += 11) {
      final cx = creekCenter(y);
      final side = rng.nextBool() ? -1 : 1;
      final lx = (cx + side * (5 + rng.nextInt(6))).round();
      final col = leafCols[rng.nextInt(leafCols.length)];
      b.p(lx, y, col);
      b.p(lx + 1, y, col);
    }
  }
}

// ── 4. Güneşli Tepe (sunny) ──

void _paintSunnyGround(
  _LandBrush b,
  _SeasonPal pal,
  GardenSeason season,
  Random rng,
) {
  final winter = season == GardenSeason.winter;

  // Organik, Bayer noktalamalı hafif tepe sırtları (kuzeybatı ışıklı,
  // güneydoğu yumuşak yamaç gölgeli).
  final ridges = <(double, double, double, double)>[
    (b.w * .55, b.h * .46, b.w * .36, b.h * .30),
    (b.w * .42, b.h * .27, b.w * .24, b.h * .16),
    (b.w * .66, b.h * .72, b.w * .25, b.h * .17),
  ];

  for (final (hx, hy, hrx, hry) in ridges) {
    final ph = rng.nextDouble() * pi * 2;
    // Alt-sağ yumuşak yamaç gölgesi (yükselti konturu).
    b.ditherPatch(hx + 3.5, hy + 3.5, hrx, hry, pal.g1,
        phase: ph, warp: 0.22, feather: 4.5, minX: 10);
    // Ana güneşli tepe gövdesi.
    b.ditherPatch(hx, hy, hrx, hry, pal.sunLo,
        phase: ph, warp: 0.22, feather: 4.5, minX: 10);
    // Sıcak güneşli sırt.
    b.ditherPatch(
        hx - hrx * .10, hy - hry * .12, hrx * .74, hry * .68, pal.sunMid,
        phase: ph + 0.4, warp: 0.20, feather: 4.0, minX: 12);
    // Parlak tepe tepesi.
    b.ditherPatch(
        hx - hrx * .20, hy - hry * .22, hrx * .44, hry * .38, pal.sunHi,
        phase: ph + 0.8, warp: 0.18, feather: 3.5, minX: 14);
  }

  // Güneşli yamaç kayaları (orta tabela noktasından uzak).
  final rockSpots = <(double, double, int, int)>[
    (.22, .22, 7, 4),
    (.78, .20, 6, 4),
    (.82, .56, 7, 5),
    (.26, .78, 6, 4),
    (.68, .84, 8, 5),
    (.34, .44, 5, 3),
  ];
  for (final (rxF, ryF, rw, rh) in rockSpots) {
    final rx = (b.w * rxF).round() + rng.nextInt(5) - 2;
    final ry = (b.h * ryF).round() + rng.nextInt(5) - 2;
    _paintRock(b, rx, ry, rw, rh, winter);
    if (!winter) {
      _paintGrassTuft(b, rx - 1, ry + rh, pal.g0, pal.sunLo, pal.sunHi, 0);
      _paintGrassTuft(b, rx + rw, ry + rh, pal.g0, pal.sunLo, pal.sunMid, 1);
    }
  }

  // İlkbahar/yazda güneşli yamaçta sıcak sarı kır çiçekleri.
  if (season == GardenSeason.spring || season == GardenSeason.summer) {
    final count = max(18, (b.w * b.h) ~/ 1300);
    for (var i = 0; i < count; i++) {
      final x = 14 + rng.nextInt(max(1, b.w - 22));
      final y = 10 + rng.nextInt(max(1, b.h - 18));
      b.p(x, y, const Color(0xFFFFE86A));
      b.p(x + 1, y, const Color(0xFFFFC838));
      b.p(x, y + 1, pal.g0);
    }
  }
}

// ── 5. Meyve Bahçesi (orchard) ──

void _paintOrchardGround(
  _LandBrush b,
  _SeasonPal pal,
  GardenSeason season,
  Random rng,
) {
  final winter = season == GardenSeason.winter;

  // Koyu meyve bahçesi çimi (sol kenardan yumuşakçe içeri geçişli).
  final baseBlobs = max(14, (b.w * b.h) ~/ 1700);
  for (var i = 0; i < baseBlobs; i++) {
    b.ditherPatch(
      18.0 + rng.nextDouble() * max(1, b.w - 24),
      10.0 + rng.nextDouble() * max(1, b.h - 18),
      15.0 + rng.nextDouble() * 18.0,
      10.0 + rng.nextDouble() * 12.0,
      i % 3 == 0 ? pal.o1 : pal.o2,
      phase: rng.nextDouble() * pi * 2,
      warp: 0.25,
      feather: 4.2,
      minX: 8,
    );
  }

  // Organik ağaç altı gölge benekleri (içinde küçük güneş sızıntısı noktaları).
  final pools = max(7, (b.w * b.h) ~/ 3200);
  for (var i = 0; i < pools; i++) {
    final cx = 20.0 + rng.nextDouble() * max(1, b.w - 32);
    final cy = 14.0 + rng.nextDouble() * max(1, b.h - 26);
    final rx = 10.0 + rng.nextDouble() * 11.0;
    final ry = 6.0 + rng.nextDouble() * 7.0;
    b.ditherPatch(cx, cy, rx, ry, winter ? pal.o1 : pal.o0,
        phase: rng.nextDouble() * pi * 2, warp: 0.26, feather: 3.4, minX: 10);
    // Küçük organik ışık benekleri.
    for (var k = 0; k < 4; k++) {
      final dx = (cx + (rng.nextDouble() - .5) * rx).round();
      final dy = (cy + (rng.nextDouble() - .5) * ry).round();
      b.r(dx, dy, 2, 1, winter ? pal.o3 : pal.o2);
    }
  }

  if (winter) {
    for (var i = 0; i < 8; i++) {
      final cx = 18.0 + rng.nextDouble() * max(1, b.w - 28);
      final cy = 12.0 + rng.nextDouble() * max(1, b.h - 24);
      _paintSnowMound(b, cx, cy, 8 + rng.nextDouble() * 7, 4.2, pal,
          rng.nextDouble() * pi * 2);
    }
    return;
  }

  // Mevsime göre düşmüş çiçek yaprağı / meyve / sonbahar yaprağı.
  final count = max(46, (b.w * b.h) ~/ 520);
  for (var i = 0; i < count; i++) {
    final x = 12 + rng.nextInt(max(1, b.w - 18));
    final y = 8 + rng.nextInt(max(1, b.h - 14));
    if (season == GardenSeason.spring) {
      // İlkbahar: düşmüş beyaz ve açık pembe meyve çiçeği taç yaprakları.
      final c = switch (rng.nextInt(3)) {
        0 => _white,
        1 => const Color(0xFFFFDCEB),
        _ => const Color(0xFFFFB3D1),
      };
      b.p(x, y, c);
      if (rng.nextBool()) b.p(x + 1, y, _white);
      if (rng.nextInt(4) == 0) b.p(x + 2, y + 1, const Color(0xFFFFDCEB));
    } else if (season == GardenSeason.summer) {
      // Yaz: yeşil benekler ve düşmüş minik elma / armutlar.
      final roll = rng.nextInt(10);
      if (roll < 6) {
        b.p(x, y, pal.o4);
        b.p(x + 1, y, pal.o3);
      } else if (roll < 9) {
        // Minik kırmızı düşmüş elma (2×2 + sap).
        b.r(x, y, 2, 2, const Color(0xFFD93E3E));
        b.p(x, y, const Color(0xFFFF7A6A));
        b.p(x + 1, y - 1, pal.o4);
      } else {
        // Altın armut.
        b.r(x, y, 2, 2, const Color(0xFFE8C240));
        b.p(x, y, const Color(0xFFFFEA8A));
        b.p(x, y - 1, pal.o0);
      }
    } else {
      // Sonbahar: yoğun kırmızı ve turuncu düşmüş yapraklar.
      const cols = [
        Color(0xFFC9452A),
        Color(0xFFE08A2E),
        Color(0xFFF2B33A),
        Color(0xFFBD531F),
        Color(0xFF8E341A),
      ];
      final c1 = cols[rng.nextInt(cols.length)];
      final c2 = cols[rng.nextInt(cols.length)];
      b.p(x, y, c1);
      b.p(x + 1, y, c2);
      if (rng.nextInt(3) == 0) b.p(x, y + 1, c2);
    }
  }
}

// ── 6. Çiçekli Yamaç (blossom) ──

void _paintBlossomGround(
  _LandBrush b,
  _SeasonPal pal,
  GardenSeason season,
  Random rng,
) {
  final winter = season == GardenSeason.winter;

  // Yumuşak yamaç ton geçişi (köy zemininde önce bir ara halka).
  if (b.bare) {
    b.ditherPatch(
        b.w * .54, b.h * .48, b.w * .5, b.h * .43, winter ? pal.g3 : pal.g2,
        phase: 1.1, warp: 0.22, feather: 7.0);
  }
  b.ditherPatch(
      b.w * .54, b.h * .48, b.w * .42, b.h * .36, winter ? pal.g2 : pal.g3,
      phase: 1.1, warp: 0.22, feather: 5.0, minX: 8);

  // Yamaç boyunca doğal, çapraz dalgalanan 13 çiçek öbeği (ızgara görünümü yok).
  final centers = <(double, double, double)>[
    (.22, .16, 1.1),
    (.56, .13, 0.9),
    (.83, .22, 1.0),
    (.34, .32, 1.25),
    (.68, .35, 0.95),
    (.19, .50, 0.9),
    (.49, .49, 1.15),
    (.82, .53, 1.05),
    (.31, .69, 1.2),
    (.64, .67, 1.0),
    (.20, .86, 0.95),
    (.48, .85, 1.15),
    (.79, .84, 1.0),
  ];
  const springColors = [
    Color(0xFFFF87B4),
    Color(0xFFFFB3D1),
    Color(0xFFC4A8FF),
    Color(0xFFFFE27A),
    Color(0xFF94C8FF),
    _white,
  ];
  const summerColors = [
    Color(0xFFE84C7A),
    Color(0xFFFFB64A),
    Color(0xFFFFE27A),
    Color(0xFF6EA8FF),
    Color(0xFFFF8AD8),
    _white,
  ];
  const autumnMuted = [
    Color(0xFF9E7488),
    Color(0xFFB88844),
    Color(0xFF8C6A36),
    Color(0xFFA05A44),
    Color(0xFF725A34),
  ];

  for (var i = 0; i < centers.length; i++) {
    final (xf, yf, sc) = centers[i];
    final cx =
        (b.w * xf + (rng.nextDouble() - .5) * 18).clamp(18.0, b.w - 14.0);
    final cy =
        (b.h * yf + (rng.nextDouble() - .5) * 16).clamp(12.0, b.h - 12.0);
    final rx = (8.0 + rng.nextDouble() * 7.0) * sc;
    final ry = (5.0 + rng.nextDouble() * 5.0) * sc;
    final ph = rng.nextDouble() * pi * 2;

    if (winter) {
      _paintSnowMound(b, cx, cy, rx, ry, pal, ph);
      for (var k = 0; k < 3; k++) {
        final fx = (cx + (rng.nextDouble() - .5) * rx).round();
        final fy = (cy + (rng.nextDouble() - .5) * ry).round();
        b.p(fx, fy, pal.weedMd);
        b.p(fx, fy - 1, pal.weedLt);
      }
      continue;
    }

    // Dithered yaprak altlığı.
    b.ditherPatch(
        cx, cy, rx, ry, season == GardenSeason.autumn ? pal.g1 : pal.o2,
        phase: ph, warp: 0.26, feather: 2.6, minX: 10);

    final palette = switch (season) {
      GardenSeason.spring => springColors,
      GardenSeason.summer => summerColors,
      _ => autumnMuted,
    };
    final mainCol = palette[i % palette.length];
    final altCol = palette[(i + 2) % palette.length];
    final florets = season == GardenSeason.autumn ? 10 : 18;

    for (var k = 0; k < florets; k++) {
      final a = rng.nextDouble() * pi * 2;
      final d = sqrt(rng.nextDouble());
      final fx = (cx + cos(a) * rx * .92 * d).round();
      final fy = (cy + sin(a) * ry * .92 * d).round();
      final col = rng.nextInt(3) == 0 ? altCol : mainCol;
      b.p(fx, fy + 1, season == GardenSeason.autumn ? pal.weedDk : pal.o0);
      b.p(fx, fy, col);
      if (season != GardenSeason.autumn) {
        b.p(fx + 1, fy, col);
        if (rng.nextBool()) {
          b.p(fx, fy - 1, rng.nextInt(3) == 0 ? _white : col);
        }
      }
    }
  }
}

void _paintGroundMicroDetails(
  _LandBrush b,
  _SeasonPal pal,
  GardenSeason season,
  LandPerk perk,
  Random rng,
) {
  final area = max(1, (b.w * b.h) ~/ 25600);
  if (season == GardenSeason.winter) {
    final drifts = 10 * area;
    for (var i = 0; i < drifts; i++) {
      final x = 4 + rng.nextInt(max(1, b.w - 10));
      final y = 4 + rng.nextInt(max(1, b.h - 8));
      b.r(x, y, 3, 1, pal.g1);
      b.r(x + 1, y - 1, 2, 1, pal.g4);
      b.p(x + 3, y - 1, pal.g2);
    }
    final sparkles = 18 * area;
    for (var i = 0; i < sparkles; i++) {
      final x = 2 + rng.nextInt(max(1, b.w - 4));
      final y = 2 + rng.nextInt(max(1, b.h - 4));
      b.p(x, y, _white);
    }
    return;
  }

  final tufts = 30 * area;
  final (dk, md, lt) = perk == LandPerk.orchard
      ? (pal.o0, pal.o2, pal.o3)
      : (pal.g0, pal.g2, pal.g4);
  for (var i = 0; i < tufts; i++) {
    final x = 2 + rng.nextInt(max(1, b.w - 4));
    final y = 4 + rng.nextInt(max(1, b.h - 6));
    _paintGrassTuft(b, x, y, dk, md, lt, i % 3);
  }
}

/// Arazi sınırlarının iki yanına serpilen ot öbekleri, taşlar ve çiçekler:
/// geçiş bandı boş kalmaz, göz sınırı aramaz.
void paintLandSeams(GPx px, GardenTime t,
    {required int oy, required int villageH}) {
  final b = _LandBrush(px, 0, oy, kLandWorldW, villageH);
  final pal = _palFor(t.season);
  final rng = Random(villageH * 7 + 5);
  void scatter(int x, int y) {
    final kind = rng.nextInt(12), shape = rng.nextInt(3), pick = rng.nextInt(3);
    if (kind == 0) {
      _paintRock(b, x, y, 4 + pick % 2, 3, t.winter);
    } else if (t.winter) {
      if (kind < 5) {
        b.p(x, y, pal.weedMd);
        b.p(x, y - 1, pal.weedLt);
      } else {
        b.r(x, y, 3, 1, pal.g1);
        b.r(x + 1, y - 1, 2, 1, pal.g4);
      }
    } else if (kind < 4) {
      final col = t.season == GardenSeason.autumn
          ? const [Color(0xFFE08A2E), Color(0xFFC9452A), Color(0xFFF2B33A)]
          : const [_white, Color(0xFFFFE27A), Color(0xFFFFB3D1)];
      b.p(x, y + 1, pal.g0);
      b.p(x, y, col[pick]);
      b.p(x + 1, y, col[pick]);
    } else {
      _paintGrassTuft(b, x, y, pal.g0, pal.g3, pal.g4, shape);
    }
  }

  for (final x in const [kLandBaseW, kLandBaseW + kLandColW]) {
    for (var y = 6; y < villageH - 4; y += 5 + rng.nextInt(6)) {
      scatter(x + rng.nextInt(29) - 14, y);
    }
  }
  for (final y in const [kLandRow1, kLandRow2]) {
    for (var x = kLandBaseW + 6; x < kLandWorldW - 6; x += 5 + rng.nextInt(6)) {
      scatter(x, y + rng.nextInt(25) - 12);
    }
  }
}

// ── Kilitli arazi örtüsü (paintLandLocked) ──

/// Kilitli arazinin örtüsü: zeminin üstüne sık çalı/yabani ot, hafif sis,
/// kenarda kazıklar ve ip (sınır belli olsun). Mevsime uygun (kışın karlı
/// çalılar). Ortası tabela için boş kalabilir. [left]/[top]: o kenarda çit
/// çizilsin mi (bitişikteki kilitli arazinin çiti yetiyorsa çizilmez).
void paintLandLocked(GPx px, GardenLand land, Rectangle<int> rect, GardenTime t,
    {required int oy, required int seed, bool left = true, bool top = true}) {
  final w = rect.width;
  final h = rect.height;
  if (w <= 0 || h <= 0) return;

  final b = _LandBrush(px, rect.left, oy + rect.top, w, h);
  final pal = _palFor(t.season);
  final rng = Random(_landSeed(land, seed, 37));
  final winter = t.winter;

  final cx = w * 0.5;
  final cy = h * 0.5;
  // Ortada ~30×30 tabela boşluğu.
  bool inSignClearing(double x, double y, double pad) {
    final dx = (x - cx).abs();
    final dy = (y - cy).abs();
    return dx < 16.0 + pad && dy < 16.0 + pad;
  }

  // 1. Çok hafif sis (seyrek açık piksel şeritleri, zemini kapatmaz).
  final mistCol = winter ? _white : const Color(0xFFF2F7F0);
  final mistRows = max(12, h ~/ 11);
  for (var i = 0; i < mistRows; i++) {
    final my = 8 + rng.nextInt(max(1, h - 16));
    final mx = 6 + rng.nextInt(max(1, w - 34));
    final mw = 14 + rng.nextInt(min(38, max(1, w - mx - 6)));
    b.alphaR(mx, my, mw, 1, mistCol, winter ? 0x26 : 0x22);
    if (mw > 10) {
      b.alphaR(mx + 3, my + 1, mw - 6, 1, mistCol, winter ? 0x1A : 0x16);
    }
  }

  // 2. Üst kenar kazık ve ipi (arka plan).
  const margin = 4;
  final topY = margin + 4;
  final botY = h - margin - 2;
  final leftX = margin;
  final rightX = w - margin - 3;

  final fence = Random(_landSeed(land, seed, 53));
  List<_Stake> row(int y) => _wobble(
      [for (final x in _stakePositions(leftX, rightX, 26)) (x, y)], fence, 0);
  List<_Stake> column(int x, int dx) => _wobble(
      [for (final y in _stakePositions(topY, botY, 26)) (x, y)], fence, dx);

  if (top) _paintHorizFence(b, row(topY), winter);

  // 3. Yabani uzun otlar ve sık çalılar (köşelerde yoğun, ortada tabela boş).
  final props = <({int y, bool bush, int x, int size, int varIdx})>[];

  // Dört köşede yoğun çalı öbekleri.
  final corners = [
    (margin + 13, margin + 13),
    (w - margin - 15, margin + 13),
    (margin + 13, h - margin - 14),
    (w - margin - 15, h - margin - 14),
  ];
  for (final (kx, ky) in corners) {
    for (var j = 0; j < 5; j++) {
      final bx = (kx + rng.nextInt(26) - 13).clamp(9, max(9, w - 11)).toInt();
      final by = (ky + rng.nextInt(24) - 12).clamp(12, max(12, h - 9)).toInt();
      if (inSignClearing(bx.toDouble(), by.toDouble(), 8)) continue;
      props.add((
        y: by,
        bush: true,
        x: bx,
        size: 11 + rng.nextInt(6),
        varIdx: rng.nextInt(3),
      ));
    }
  }

  // Kenar şeritleri ve arazi içine dağılmış çalılar.
  final midBushes = max(16, (w * h) ~/ 1500);
  for (var i = 0; i < midBushes; i++) {
    final bx = 10 + rng.nextInt(max(1, w - 20));
    final by = 13 + rng.nextInt(max(1, h - 22));
    if (inSignClearing(bx.toDouble(), by.toDouble(), 9)) continue;
    props.add((
      y: by,
      bush: true,
      x: bx,
      size: 9 + rng.nextInt(6),
      varIdx: rng.nextInt(3),
    ));
  }

  // Karışık uzun yabani otlar.
  final weeds = max(46, (w * h) ~/ 520);
  for (var i = 0; i < weeds; i++) {
    final wx = 8 + rng.nextInt(max(1, w - 16));
    final wy = 10 + rng.nextInt(max(1, h - 16));
    if (inSignClearing(wx.toDouble(), wy.toDouble(), 3)) continue;
    props.add((
      y: wy,
      bush: false,
      x: wx,
      size: 4 + rng.nextInt(4),
      varIdx: rng.nextInt(3),
    ));
  }

  props.sort((a, bProp) => a.y.compareTo(bProp.y));
  for (final item in props) {
    if (item.bush) {
      _paintWildBush(b, item.x, item.y, item.size, pal, t.season, item.varIdx);
    } else {
      _paintTallWeed(b, item.x, item.y, item.size, pal, t.season, item.varIdx);
    }
  }

  // 4. Sol, sağ ve alt kenar kazıkları ve aralarındaki ipler.
  if (left) _paintVertFence(b, column(leftX, 1), winter);
  _paintVertFence(b, column(rightX, -1), winter);
  _paintHorizFence(b, row(botY), winter);
}

List<int> _stakePositions(int a, int b, int step) {
  if (b <= a) return [a];
  final count = max(2, ((b - a) / step).round() + 1);
  return [
    for (var i = 0; i < count; i++) (a + (b - a) * i / (count - 1)).round(),
  ];
}

/// Çitin kazıkları cetvelle dizilmiş gibi durmasın: her biri biraz oynar.
/// Kimi aralığın ipi düşmüştür ([gapAfter]).
typedef _Stake = ({int x, int y, bool gapAfter});

/// [dx]: dikey çitte kazıkların kayacağı yön (arazinin içine doğru); yatay
/// çitte 0. Köşe kazıkları yerinde kalır.
List<_Stake> _wobble(List<(int, int)> at, Random rng, int dx) => [
      for (final (i, (x, y)) in at.indexed)
        () {
          final corner = i == 0 || i == at.length - 1, k = rng.nextInt(4);
          return (
            x: corner ? x : x + dx * k,
            y: corner || dx != 0 ? y : y + k - 2,
            gapAfter: i > 0 && i < at.length - 2 && rng.nextInt(3) == 0,
          );
        }()
    ];

void _paintStake(_LandBrush b, int x, int baseY, bool winter) {
  b.shadowR(x, baseY + 1, 4, 1, 0x42);
  b.r(x - 1, baseY - 7, 5, 8, _k);
  b.p(x + 1, baseY - 8, _k);
  b.r(x, baseY - 7, 1, 7, _woodLight);
  b.r(x + 1, baseY - 7, 1, 7, _wood);
  b.r(x + 2, baseY - 7, 1, 7, _woodDark);
  b.p(x + 1, baseY - 7, _woodLight);
  if (winter) {
    b.r(x, baseY - 8, 3, 1, _snow);
    b.p(x + 1, baseY - 9, _white);
    b.p(x + 2, baseY - 7, _snowShadow);
  }
}

void _paintHorizFence(_LandBrush b, List<_Stake> stakes, bool winter) {
  for (var i = 0; i + 1 < stakes.length; i++) {
    final a = stakes[i], z = stakes[i + 1];
    if (a.gapAfter) continue;
    final span = max(1, z.x - a.x);
    for (var x = a.x + 1; x <= z.x + 1; x++) {
      final f = (x - a.x - 1) / span;
      final ry =
          (a.y + (z.y - a.y) * f).round() - 5 + (sin(pi * f) * 2.1).round();
      b.p(x, ry, _ropeHi);
      b.p(x, ry + 1, _ropeDk);
      if (winter && x % 5 == 0) b.p(x, ry - 1, _snow);
    }
  }
  for (final s in stakes) {
    _paintStake(b, s.x, s.y, winter);
    b.r(s.x, s.y - 5, 3, 1, _ropeMid);
    b.p(s.x, s.y - 5, _ropeHi);
  }
}

void _paintVertFence(_LandBrush b, List<_Stake> stakes, bool winter) {
  for (var i = 0; i + 1 < stakes.length; i++) {
    final a = stakes[i], z = stakes[i + 1];
    if (a.gapAfter) continue;
    final span = max(1, z.y - a.y);
    for (var y = a.y; y <= z.y; y++) {
      final x = (a.x + (z.x - a.x) * (y - a.y) / span).round() +
          ((y - a.y) % 7 == 3 ? 1 : 0);
      b.p(x + 1, y - 5, _ropeHi);
      b.p(x + 2, y - 5, _ropeDk);
    }
  }
  for (final s in stakes) {
    _paintStake(b, s.x, s.y, winter);
    b.r(s.x, s.y - 5, 3, 1, _ropeMid);
  }
}

void _paintWildBush(
  _LandBrush b,
  int cx,
  int baseY,
  int size,
  _SeasonPal pal,
  GardenSeason season,
  int variant,
) {
  final rx = size * 0.56;
  final ry = size * 0.34;
  final cy = baseY - ry;
  final winter = season == GardenSeason.winter;

  // Yumuşak zemin gölgesi.
  b.shadowEllipse(cx + .5, baseY + .5, rx + 1.4, ry * .55, 0x3A);

  // Çok boğumlu düzensiz çalı silüeti (3 yaprak kümesi).
  final lx = cx - rx * .46;
  final rx2 = cx + rx * .44;
  final topY = cy - ry * .32;

  b.ellipse(lx, cy + .4, rx * .56, ry * .76, pal.bushDp);
  b.ellipse(rx2, cy + .4, rx * .54, ry * .74, pal.bushDp);
  b.ellipse(cx.toDouble(), topY, rx * .66, ry * .84, pal.bushDp);

  b.ellipse(lx, cy + .2, rx * .48, ry * .64, pal.bushDk);
  b.ellipse(rx2, cy + .3, rx * .46, ry * .62, pal.bushDk);
  b.ellipse(cx.toDouble(), topY + .1, rx * .58, ry * .72, pal.bushMd);
  b.ellipse(lx + .4, cy - .3, rx * .38, ry * .48, pal.bushMd);

  // Yaprak uçlarında hafif tırtıklı piksel çıkıntıları.
  b.p((cx - rx * .85).round(), (cy + .2).round(), pal.bushDk);
  b.p((cx + rx * .85).round(), (cy + .2).round(), pal.bushDp);
  b.p(cx - 1, (topY - ry * .82).round(), pal.bushMd);

  if (winter) {
    // Kışın çalı üstünde kalın kar yığını ve koyu dallar.
    b.ellipse(cx - rx * .12, topY - ry * .14, rx * .56, ry * .48, _snowShadow);
    b.ellipse(lx + .4, cy - ry * .34, rx * .36, ry * .34, _snow);
    b.ellipse(cx - rx * .18, topY - ry * .28, rx * .48, ry * .36, _snow);
    b.r((cx - rx * .28).round(), (topY - ry * .52).round(), max(2, size ~/ 3),
        1, _white);
    b.p(cx + (rx * .4).round(), baseY - 2, _woodDeep);
    b.p(cx - (rx * .5).round(), baseY - 1, _woodDeep);
    return;
  }

  // Sol-üst güneş vurgusu.
  b.ellipse(cx - rx * .18, topY - ry * .16, rx * .42, ry * .40, pal.bushLt);
  b.ellipse(lx + .4, cy - ry * .28, rx * .28, ry * .28, pal.bushLt);
  b.r((cx - rx * .30).round(), (topY - ry * .40).round(), max(2, size ~/ 4), 1,
      pal.bushHi);

  // Mevsimlik küçük detaylar.
  if (season == GardenSeason.spring && variant == 0) {
    b.p(cx - 2, cy.round() - 1, const Color(0xFFFFB3D1));
    b.p(cx + 2, cy.round(), const Color(0xFFFFE27A));
  } else if (season == GardenSeason.summer && variant == 1) {
    b.p(cx - 1, cy.round(), const Color(0xFFD9364A));
    b.p(cx + 2, cy.round() - 1, const Color(0xFFFFE27A));
  } else if (season == GardenSeason.autumn) {
    b.p(cx - 2, cy.round() - 1, const Color(0xFFB8432A));
    b.p(cx + 1, cy.round() - 1, const Color(0xFFE08A2E));
    if (variant != 0) b.p(cx + 2, cy.round(), const Color(0xFFF2B33A));
  }
}

void _paintTallWeed(
  _LandBrush b,
  int x,
  int baseY,
  int h,
  _SeasonPal pal,
  GardenSeason season,
  int variant,
) {
  final winter = season == GardenSeason.winter;
  b.p(x, baseY, pal.weedDk);
  b.p(x + 1, baseY, pal.weedDk);
  b.r(x, baseY - h + 1, 1, h - 1, pal.weedMd);
  b.p(x, baseY - h, winter ? _snow : pal.weedLt);
  b.p(x - 1, baseY - 1, pal.weedDk);
  b.p(x - 2, baseY - max(2, h - 2), pal.weedLt);
  b.p(x + 1, baseY - 2, pal.weedMd);
  b.p(x + 2, baseY - max(2, h - 1), winter ? _snowShadow : pal.weedLt);
  if (variant == 2 && !winter) {
    b.p(
      x,
      baseY - h - 1,
      season == GardenSeason.autumn
          ? const Color(0xFFDAA84E)
          : const Color(0xFFF6CA2A),
    );
  }
}

// ── "Satılık" tabelası sprite'ı (24×22) ──

/// "Satılık" tabelası sprite'ı ölçüsü (ayak noktası alt orta).
const int kLandSignW = 24, kLandSignH = 22;

/// Tabelayı [px]'e (0,0) köşesinden çizer. [affordable]: alınabilir mi
/// (seviye + komşu tamam; altın hariç) — alınabilir tabelada küçük parlak
/// bir işaret/kurdele, alınamayanda kilit simgesi. Kışın tepesinde kar.
void paintLandSign(GPx px, GardenLand land, GardenTime t,
    {required bool affordable}) {
  final winter = t.winter;

  // 1. İki ahşap ayak (alt kenar y = 20, dış hat y = 21'e oturur).
  for (final lx in [6, 16]) {
    px.r(lx, 17, 1, 4, _woodLight);
    px.r(lx + 1, 17, 1, 4, _woodDark);
    px.r(lx, 17, 2, 1, _woodDeep);
  }

  // 2. Ahşap levha çerçevesi ve iç yüzeyi (x: 3..20, y: 7..16).
  px.r(3, 7, 18, 10, _wood);
  px.r(3, 7, 18, 1, _woodDark);
  px.r(3, 16, 18, 1, _woodDark);
  px.r(3, 8, 1, 8, _woodLight);
  px.r(20, 8, 1, 8, _woodDark);
  px.r(4, 8, 16, 8, _woodPanel);
  px.r(4, 11, 16, 1, _woodPanelDk);
  px.r(4, 15, 16, 1, _woodPanelDk);
  // Köşe çivileri (kilitli sürümde alt köşeler simgeyle çakışmasın).
  px.p(4, 8, _nail);
  px.p(19, 8, _nail);
  if (affordable) {
    px.p(4, 15, _nail);
    px.p(19, 15, _nail);
  }

  // 3. Üstteki küçük kiremit çatı / şapka (y: 3..6).
  const roofRows = [
    (3, 7, 10),
    (4, 5, 14),
    (5, 3, 18),
    (6, 2, 20),
  ];
  for (final (ry, rx, rw) in roofRows) {
    px.r(rx, ry, rw, 1, ry.isEven ? _roof : _roofDk);
    px.r(rx, ry, max(2, rw ~/ 3), 1, ry.isEven ? _roofHi : _roof);
    px.p(rx, ry, _roofEdge);
    px.p(rx + rw - 1, ry, _roofEdge);
  }
  px.r(2, 6, 20, 1, _roofEdge);

  // Kışın çatı tepesinde kar örtüsü.
  if (winter) {
    px.r(7, 2, 10, 1, _white);
    px.r(5, 3, 14, 1, _snow);
    px.r(3, 4, 18, 1, _snow);
    px.r(3, 5, 18, 1, _snowShadow);
    px.r(2, 5, 3, 1, _snow);
    px.r(19, 5, 3, 1, _snowShadow);
    px.p(5, 6, _snow);
    px.p(17, 6, _snow);
  }

  // 4. Alınabilirse tepede parlak yeşil kurdele fiyongu / yıldız (x: 8..15, y: 1..5).
  if (affordable) {
    // İki yana açılan kurdele kanatları.
    px.r(8, 2, 3, 2, _badge);
    px.p(9, 2, _badgeLt);
    px.r(13, 2, 3, 2, _badge);
    px.p(14, 2, _badgeLt);
    // Aşağı sarkan kurdele uçları.
    px.p(9, 4, _badgeDk);
    px.p(8, 5, _badgeDk);
    px.p(14, 4, _badgeDk);
    px.p(15, 5, _badgeDk);
    // Ortadaki parlak yıldız düğümü.
    px.r(11, 1, 2, 3, _badgeLt);
    px.r(10, 2, 4, 1, _badgeLt);
    px.p(11, 2, _badgeHi);
  }

  // Tüm dış şekle tek piksellik koyu kontur (0..23 × 0..21 içinde kalır).
  px.outline(_k);

  // 5. Tabela yüzü simgeleri.
  if (affordable) {
    _paintGoldPouch(px, 5, 9, wide: true);
    _paintHeart(px, 13, 10, large: true);
    // Kurdele düğümünde canlı parlaklık pikseli.
    px.lit(11, 2, 1, 1, _badgeHi);
  } else {
    _paintGoldPouch(px, 4, 9, wide: false);
    _paintHeart(px, 11, 9, large: false);
    _paintPadlock(px, 15, 10);
  }
}

void _paintGoldPouch(GPx px, int x, int y, {required bool wide}) {
  if (wide) {
    px.r(x + 2, y, 3, 1, _gold);
    px.p(x + 2, y, _goldHi);
    px.r(x + 2, y + 1, 3, 1, _tieRed);
    px.r(x + 1, y + 2, 5, 1, _gold);
    px.p(x + 2, y + 2, _goldHi);
    px.p(x + 5, y + 2, _goldDk);
    px.r(x, y + 3, 7, 2, _gold);
    px.r(x + 1, y + 3, 2, 1, _goldHi);
    px.r(x + 5, y + 3, 2, 2, _goldDk);
    px.p(x + 6, y + 4, _goldDp);
    px.r(x + 1, y + 5, 5, 1, _goldDk);
    px.r(x + 2, y + 5, 2, 1, _gold);
    px.r(x + 2, y + 6, 3, 1, _goldDp);
  } else {
    px.r(x + 2, y, 2, 1, _gold);
    px.p(x + 2, y, _goldHi);
    px.r(x + 2, y + 1, 2, 1, _tieRed);
    px.r(x + 1, y + 2, 4, 1, _gold);
    px.p(x + 1, y + 2, _goldHi);
    px.r(x, y + 3, 6, 2, _gold);
    px.p(x + 1, y + 3, _goldHi);
    px.r(x + 4, y + 3, 2, 2, _goldDk);
    px.r(x + 1, y + 5, 4, 1, _goldDk);
    px.p(x + 2, y + 5, _gold);
    px.r(x + 2, y + 6, 2, 1, _goldDp);
  }
}

void _paintHeart(GPx px, int x, int y, {required bool large}) {
  if (large) {
    px.p(x + 1, y, _heartHi);
    px.p(x + 3, y, _heart);
    px.r(x, y + 1, 5, 1, _heart);
    px.p(x + 1, y + 1, _heartHi);
    px.p(x + 4, y + 1, _heartDk);
    px.r(x + 1, y + 2, 3, 1, _heart);
    px.p(x + 3, y + 2, _heartDk);
    px.p(x + 2, y + 3, _heartDk);
  } else {
    px.p(x, y, _heartHi);
    px.p(x + 2, y, _heart);
    px.r(x, y + 1, 3, 1, _heart);
    px.p(x + 2, y + 1, _heartDk);
    px.p(x + 1, y + 2, _heartDk);
  }
}

void _paintPadlock(GPx px, int x, int y) {
  px.r(x + 1, y, 3, 1, _lockLt);
  px.p(x + 1, y, _lockHi);
  px.p(x + 1, y + 1, _lockLt);
  px.p(x + 3, y + 1, _lockDk);
  px.r(x, y + 2, 5, 4, _lock);
  px.r(x, y + 2, 4, 1, _lockLt);
  px.p(x, y + 2, _lockHi);
  px.r(x + 4, y + 2, 1, 4, _lockDk);
  px.r(x, y + 5, 5, 1, _lockDk);
  px.r(x + 2, y + 3, 1, 2, _lockHole);
}
