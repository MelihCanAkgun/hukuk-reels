import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'garden_items.dart';
import 'garden_px.dart';
import 'garden_time.dart';

// ── Palet indeksleri ──

const int _pG0 = 0; // Varsayılan çim (derin -> parlak)
const int _pG1 = 1;
const int _pG2 = 2; // Ana zemin rengi (gardenGroundColor ile uyumlu)
const int _pG3 = 3;
const int _pG4 = 4;

const int _pL0 = 5; // Biçilmiş çim (lawn: 5..9)
const int _pL1 = 6;
const int _pL3 = 8;
const int _pL4 = 9;

const int _pO0 = 10; // Meyve bahçesi çimi (orchard: 10..14)
const int _pO1 = 11;
const int _pO2 = 12;
const int _pO3 = 13;

const int _pF0 = 15; // Sürülmüş tarla toprağı (paintSoilPatch paleti)
const int _pF1 = 16;
const int _pF2 = 17;
const int _pF3 = 18;
const int _pF4 = 19;
const int _pF5 = 20;
const int _pFPebLt = 21;
const int _pFPebDk = 22;
const int _pFStraw = 23;
const int _pFRoot = 24;

const int _pPlHi = 25; // Meydan taşı (plaza)
const int _pPlLt = 26;
const int _pPlMid = 27;
const int _pPlWarm = 28;
const int _pPlCool = 29;
const int _pPlDk = 30;
const int _pPlMortar = 31;
const int _pPlWornMortar = 32;
const int _pKbHi = 33; // Meydan bordürü
const int _pKbMid = 34;
const int _pKbDk = 35;
const int _pKbRim = 36;

const int _pCbHi = 37; // Parke yolu (cobble)
const int _pCbLt = 38;
const int _pCbMid = 39;
const int _pCbWarm = 40;
const int _pCbCool = 41;
const int _pCbDk = 42;
const int _pCbGap = 43;
const int _pCbRim = 44;

const int _pGrHi = 45; // Çakıl yolu (gravel)
const int _pGrLt = 46;
const int _pGrMid = 47;
const int _pGrDk = 48;
const int _pGrRim = 49;

const int _pDtLt = 50; // Toprak patika (dirt)
const int _pDtMid = 51;
const int _pDtWarm = 52;
const int _pDtRut = 53;
const int _pDtRim = 54;

const int _pStHi = 55; // Basamak taşı (stepping)
const int _pStLt = 56;
const int _pStMid = 57;
const int _pStDk = 58;
const int _pStRim = 59;

const int _pWorn0 = 60; // Yol kenarı aşınmış geçiş
const int _pWorn1 = 61;

const int _pPebLt = 62; // Çim çakılı ve yosun
const int _pPebDk = 63;
const int _pMossHi = 64;
const int _pMossMd = 65;
const int _pMossDk = 66;

const int _pAcc0 = 67; // Mevsimlik çiçek, yaprak, kış izi
const int _pAcc1 = 68;
const int _pAcc2 = 69;
const int _pAcc3 = 70;
const int _pAcc4 = 71;
const int _pAcc5 = 72;

// ── Yüzey türü kodları (0 = varsayılan çim) ──

const int _kLawn = 1;
const int _kMeadow = 2;
const int _kOrchard = 3;
const int _kField = 4;
const int _kPlazaEdge = 5;
const int _kPlazaIn = 6;
const int _kPath = 7;

// ── Sürekli yol stilleri (öncelik sırasıyla) ──

const int _psNone = 0;
const int _psDirt = 1;
const int _psGravel = 2;
const int _psCobble = 3;

// ── 4×4 düzenli Bayer noktalama matrisi ──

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

/// Köyün zeminini (çim, bölgeler, yollar) [px]'e çizer. Köyün y = 0 satırı
/// tuvalde [oy] satırına denk gelir; x kaydırması yoktur. Tuvalin genişliği
/// varsayılan olarak [GardenVillage.w]'dir. Gölet, yataklar, eşyalar ve gökyüzü BURADA çizilmez.
void paintTerrain(GPx px, GardenVillage v, GardenTime t,
    {required int oy, int? worldW}) {
  final w = worldW ?? v.w;
  final h = v.h;
  if (w <= 0 || h <= 0) return;

  final palette = _seasonPalette(t.season);
  final winter = t.winter;
  final baseIdx = winter ? _pG3 : _pG2;

  // 1. İki bağımsız tohumlu fBm gürültü alanı (tekrarsız, organik akışlı).
  final n = w * h;
  final fbmA = Uint8List(n);
  final fbmB = Uint8List(n);
  _fillFbm(fbmA, w, h, 101, 32, 118, 16, 84, 8, 54);
  _fillFbm(fbmB, w, h, 211, 16, 122, 8, 86, 4, 48);

  // 2. Sürekli yolları (parke, çakıl, toprak) tek kapsama maskesine işle.
  final pathSd = Float32List(n)..fillRange(0, n, 99.0);
  final cobbleSd = Float32List(n)..fillRange(0, n, 99.0);
  final branchSd = Float32List(n)..fillRange(0, n, 99.0);
  final pathStyle = Uint8List(n);
  final branchStyle = Uint8List(n);
  final pathU = Uint8List(n); // merkez çizgisinden normalize uzaklık 0..255
  final pathBounds = _rasterizePaths(
    v.paths,
    v.zones,
    w,
    h,
    pathSd,
    cobbleSd,
    branchSd,
    pathStyle,
    branchStyle,
    pathU,
  );

  // 3. Zemin ve yüzey türü tamponları.
  final buf = Uint8List(n);
  final kind = Uint8List(n);

  // Temel köy çimi (ya da kış kar örtüsü).
  _paintBaseGrass(buf, fbmA, w, h, winter);

  // 4. Bölgeleri çiz (önce organik çim bölgeleri, sonra tarla, en son meydan).
  for (final z in v.zones) {
    if (z.style == GardenZoneStyle.lawn) {
      _paintLawn(buf, kind, fbmA, fbmB, w, h, z.rect, winter);
    } else if (z.style == GardenZoneStyle.meadow) {
      _paintMeadow(buf, kind, fbmA, fbmB, w, h, z.rect, winter);
    } else if (z.style == GardenZoneStyle.orchard) {
      _paintOrchard(buf, kind, fbmA, fbmB, w, h, z.rect, winter);
    }
  }
  for (final z in v.zones) {
    if (z.style == GardenZoneStyle.field) {
      _paintField(buf, kind, fbmA, fbmB, w, h, z.rect, t.season);
    }
  }
  for (final z in v.zones) {
    if (z.style == GardenZoneStyle.plaza) {
      _paintPlaza(buf, kind, fbmA, fbmB, pathSd, w, h, z.rect, t.season);
    }
  }

  // 5. Sürekli yolları tek kapsama maskesinden dokulandır.
  if (pathBounds != null) {
    _texturePaths(
      buf,
      kind,
      fbmA,
      fbmB,
      pathSd,
      cobbleSd,
      branchSd,
      pathStyle,
      branchStyle,
      pathU,
      w,
      h,
      pathBounds,
      t.season,
    );
  }

  // 6. Basamak taşları (stepping) çimin üstüne yerleştirilir.
  _paintSteppingPaths(buf, kind, pathSd, w, h, v.paths, winter);

  // 7. Yüzey detayları: çim öbekleri, çakıl, yonca, çiçek/yaprak, kış izleri.
  _paintSurfaceDetails(buf, kind, fbmA, fbmB, w, h, t.season);
  if (winter) {
    _paintWinterFootprints(buf, kind, pathSd, w, h, v.paths, v.zones);
  }

  // 8. Hızlı yatay şerit birleştirmeli çizim (tüm renkler px.tint'ten geçer).
  _flushToCanvas(px, buf, w, h, oy, palette, baseIdx);
}

// ── JS-uyumlu deterministik 24-bit tamsayı özeti ──

@pragma('vm:prefer-inline')
int _hash2(int x, int y, int seed) {
  var h = (x * 374761 + y * 668263 + seed * 144269) & 0xFFFFFF;
  h = ((h ^ (h >> 11)) * 7385609) & 0xFFFFFF;
  h = ((h ^ (h >> 10)) * 19349663) & 0xFFFFFF;
  return h ^ (h >> 12);
}

@pragma('vm:prefer-inline')
int _hash1(int x, int seed) {
  var h = (x * 668263 + seed * 144269) & 0xFFFFFF;
  h = ((h ^ (h >> 11)) * 7385609) & 0xFFFFFF;
  h = ((h ^ (h >> 10)) * 19349663) & 0xFFFFFF;
  return h ^ (h >> 12);
}

// ── Hızlı 3 oktavlı yumuşak değer gürültüsü (fBm) ──

void _fillFbm(
  Uint8List out,
  int w,
  int h,
  int seed,
  int c0,
  int w0,
  int c1,
  int w1,
  int c2,
  int w2,
) {
  _addOctave(out, w, h, seed, c0, w0, 0, 0, first: true);
  _addOctave(out, w, h, seed + 37, c1, w1, 7, 11, first: false);
  _addOctave(out, w, h, seed + 73, c2, w2, 3, 5, first: false);
}

void _addOctave(
  Uint8List out,
  int w,
  int h,
  int seed,
  int cell,
  int weight,
  int ox,
  int oy, {
  required bool first,
}) {
  final shift = cell == 32 ? 5 : (cell == 16 ? 4 : (cell == 8 ? 3 : 2));
  final mask = cell - 1;

  final lut = Int32List(cell);
  for (var i = 0; i < cell; i++) {
    final u = (i + 0.5) / cell;
    lut[i] = (u * u * (3.0 - 2.0 * u) * 256.0).round();
  }

  final gx0 = ox >> shift;
  final gy0 = oy >> shift;
  final gw = ((w + ox) >> shift) - gx0 + 2;
  final gh = ((h + oy) >> shift) - gy0 + 2;

  final grid = Uint8List(gw * gh);
  for (var gy = 0; gy < gh; gy++) {
    final row = gy * gw;
    final wy = gy + gy0;
    for (var gx = 0; gx < gw; gx++) {
      grid[row + gx] = _hash2(gx + gx0, wy, seed) & 0xFF;
    }
  }

  final rowVals = Int32List(gw);
  for (var y = 0; y < h; y++) {
    final sy = y + oy;
    final gy = (sy >> shift) - gy0;
    final fy = lut[sy & mask];
    final iy = 256 - fy;
    final r0 = gy * gw;
    final r1 = r0 + gw;
    for (var gx = 0; gx < gw; gx++) {
      rowVals[gx] = (grid[r0 + gx] * iy + grid[r1 + gx] * fy) >> 8;
    }

    final outRow = y * w;
    var x = 0;
    while (x < w) {
      final sx = x + ox;
      final gx = (sx >> shift) - gx0;
      var k = sx & mask;
      final v0 = rowVals[gx];
      final dv = rowVals[gx + 1] - v0;
      var end = x + (cell - k);
      if (end > w) end = w;
      if (first) {
        for (; x < end; x++, k++) {
          final v = v0 + ((dv * lut[k]) >> 8);
          out[outRow + x] = (v * weight) >> 8;
        }
      } else {
        for (; x < end; x++, k++) {
          final v = v0 + ((dv * lut[k]) >> 8);
          out[outRow + x] += (v * weight) >> 8;
        }
      }
    }
  }
}

/// 0..255 gürültü değerini [baseIdx..baseIdx+3] arasında yalnızca ton
/// sınırlarında ince 4×4 Bayer noktalamasıyla 4 tona indirger.
@pragma('vm:prefer-inline')
int _dither4(int val255, int x, int y, int baseIdx) {
  final v = (val255 * 192) >> 8;
  final band = v >> 6;
  if (band >= 3) return baseIdx + 3;
  final frac = v & 63;
  if (frac < 22) return baseIdx + band;
  if (frac >= 42) return baseIdx + band + 1;
  final t = ((frac - 22) * 16) ~/ 20;
  final b = _bayer4[((y & 3) << 2) | (x & 3)];
  return baseIdx + (t > b ? band + 1 : band);
}

/// İki bölge arasındaki geçişte düzenli 4×4 Bayer noktalama maskesi.
@pragma('vm:prefer-inline')
bool _ditherEdge(double sdWarped, double halfBand, int x, int y) {
  if (sdWarped <= -halfBand) return true;
  if (sdWarped >= halfBand) return false;
  final f = (halfBand - sdWarped) / (2.0 * halfBand);
  final t = (f * 16.0).floor();
  final b = _bayer4[((y & 3) << 2) | (x & 3)];
  return t > b;
}

/// Yuvarlatılmış dikdörtgen işaretli uzaklığı (içeride negatif).
@pragma('vm:prefer-inline')
double _rrectSd(
  int x,
  int y,
  double cx,
  double cy,
  double hx,
  double hy,
  double cr,
) {
  final qx = (x + 0.5 - cx).abs() - hx;
  final qy = (y + 0.5 - cy).abs() - hy;
  final mx = qx > 0.0 ? qx : 0.0;
  final my = qy > 0.0 ? qy : 0.0;
  final inside = qx > qy ? qx : qy;
  return sqrt(mx * mx + my * my) + (inside < 0.0 ? inside : 0.0) - cr;
}

// ── 1. Temel çim / kış karı ──

void _paintBaseGrass(Uint8List buf, Uint8List fbmA, int w, int h, bool winter) {
  if (winter) {
    for (var y = 0; y < h; y++) {
      final row = y * w;
      for (var x = 0; x < w; x++) {
        final v = fbmA[row + x];
        final biased = (v + 38).clamp(0, 255);
        buf[row + x] = _dither4(biased, x, y, _pG1);
      }
    }
    return;
  }
  for (var y = 0; y < h; y++) {
    final row = y * w;
    for (var x = 0; x < w; x++) {
      final raw = fbmA[row + x];
      final stretched = ((raw - 30) * 255 ~/ 195).clamp(0, 255);
      buf[row + x] = _dither4(stretched, x, y, _pG0);
    }
  }
}

// ── 2. Bölge boyayıcıları ──

void _paintLawn(
  Uint8List buf,
  Uint8List kind,
  Uint8List fbmA,
  Uint8List fbmB,
  int w,
  int h,
  Rectangle<int> r,
  bool winter,
) {
  const pad = 12;
  final x0 = max(0, r.left - pad);
  final x1 = min(w, r.right + pad);
  final y0 = max(0, r.top - pad);
  final y1 = min(h, r.bottom + pad);
  final cx = r.left + r.width * 0.5;
  final cy = r.top + r.height * 0.5;
  final cr = min(14.0, min(r.width, r.height) * 0.35);
  final hx = r.width * 0.5 - cr;
  final hy = r.height * 0.5 - cr;

  for (var y = y0; y < y1; y++) {
    final row = y * w;
    for (var x = x0; x < x1; x++) {
      final idx = row + x;
      final sd = _rrectSd(x, y, cx, cy, hx, hy, cr);
      final warp = (fbmA[idx] - 128) * 0.085 + (fbmB[idx] - 128) * 0.032;
      final sdw = sd + warp;
      if (!_ditherEdge(sdw, 2.6, x, y)) continue;
      kind[idx] = _kLawn;
      if (winter) {
        final v = (fbmA[idx] + 44).clamp(0, 255);
        buf[idx] = _dither4(v, x, y, _pL1);
      } else {
        final edgeFade = (-sdw / 8.0).clamp(0.0, 1.0);
        final stripePos = (x + (y >> 2)) % 18;
        final rawStripe = stripePos < 9
            ? (stripePos == 0 || stripePos == 8 ? 8 : 22)
            : (stripePos == 9 || stripePos == 17 ? -6 : -16);
        final stripeShift = (rawStripe * edgeFade).round();
        final raw = fbmA[idx];
        final val =
            (((raw - 35) * 230 ~/ 190) + 14 + stripeShift).clamp(0, 255);
        buf[idx] = _dither4(val, x, y, _pL0);
      }
    }
  }
}

void _paintMeadow(
  Uint8List buf,
  Uint8List kind,
  Uint8List fbmA,
  Uint8List fbmB,
  int w,
  int h,
  Rectangle<int> r,
  bool winter,
) {
  const pad = 14;
  final x0 = max(0, r.left - pad);
  final x1 = min(w, r.right + pad);
  final y0 = max(0, r.top - pad);
  final y1 = min(h, r.bottom + pad);
  final cx = r.left + r.width * 0.5;
  final cy = r.top + r.height * 0.5;
  final cr = min(16.0, min(r.width, r.height) * 0.35);
  final hx = r.width * 0.5 - cr;
  final hy = r.height * 0.5 - cr;

  for (var y = y0; y < y1; y++) {
    final row = y * w;
    for (var x = x0; x < x1; x++) {
      final idx = row + x;
      final sd = _rrectSd(x, y, cx, cy, hx, hy, cr);
      final warp = (fbmA[idx] - 128) * 0.095 + (fbmB[idx] - 128) * 0.036;
      final sdw = sd + warp;
      if (!_ditherEdge(sdw, 2.8, x, y)) continue;
      kind[idx] = _kMeadow;
      if (winter) {
        final drift = ((fbmA[idx] * 3 + fbmB[idx]) >> 2) + 32;
        buf[idx] = _dither4(drift.clamp(0, 255), x, y, _pG1);
      } else {
        final edgeFade = (-sdw / 10.0).clamp(0.0, 1.0);
        final mix = ((fbmA[idx] * 3 + fbmB[idx]) >> 2);
        final lift = (36.0 * edgeFade).round();
        final stretched = (((mix - 30) * 255 ~/ 195) + lift).clamp(0, 255);
        buf[idx] = _dither4(stretched, x, y, _pG0);
      }
    }
  }
}

void _paintOrchard(
  Uint8List buf,
  Uint8List kind,
  Uint8List fbmA,
  Uint8List fbmB,
  int w,
  int h,
  Rectangle<int> r,
  bool winter,
) {
  const pad = 14;
  final x0 = max(0, r.left - pad);
  final x1 = min(w, r.right + pad);
  final y0 = max(0, r.top - pad);
  final y1 = min(h, r.bottom + pad);
  final cx = r.left + r.width * 0.5;
  final cy = r.top + r.height * 0.5;
  final cr = min(16.0, min(r.width, r.height) * 0.35);
  final hx = r.width * 0.5 - cr;
  final hy = r.height * 0.5 - cr;

  for (var y = y0; y < y1; y++) {
    final row = y * w;
    for (var x = x0; x < x1; x++) {
      final idx = row + x;
      final sd = _rrectSd(x, y, cx, cy, hx, hy, cr);
      final warp = (fbmA[idx] - 128) * 0.095 + (fbmB[idx] - 128) * 0.036;
      final sdw = sd + warp;
      if (!_ditherEdge(sdw, 2.8, x, y)) continue;
      kind[idx] = _kOrchard;

      final edgeFade = (-sdw / 12.0).clamp(0.0, 1.0);
      final canopy = ((fbmA[idx] * 2 + fbmB[idx] * 3) ~/ 5);
      final dapple = ((x * 3 + y * 5) ^ (fbmB[idx] >> 2)) & 7;
      var val = ((canopy - 25) * 255 ~/ 205).clamp(0, 255);
      if (canopy < 118) {
        final drop = ((dapple == 0 ? 12 : 44) * edgeFade).round();
        val = (val - drop).clamp(0, 255);
      } else if (canopy > 162) {
        val = (val + 22).clamp(0, 255);
      }

      if (winter) {
        if (edgeFade < 0.55) {
          final wv = (fbmA[idx] + 34 - (18 * edgeFade).round()).clamp(0, 255);
          buf[idx] = _dither4(wv, x, y, _pG1);
        } else {
          buf[idx] = _dither4((val + 44).clamp(0, 255), x, y, _pO1);
        }
      } else {
        if (edgeFade < 0.45 && !_ditherEdge(sdw + 4.0, 3.0, x, y)) {
          buf[idx] = _dither4((val - 20).clamp(0, 255), x, y, _pG0);
        } else {
          buf[idx] = _dither4(val, x, y, _pO0);
        }
      }
    }
  }
}

void _paintField(
  Uint8List buf,
  Uint8List kind,
  Uint8List fbmA,
  Uint8List fbmB,
  int w,
  int h,
  Rectangle<int> r,
  GardenSeason season,
) {
  final winter = season == GardenSeason.winter;
  const pad = 6;
  final x0 = max(0, r.left - pad);
  final x1 = min(w, r.right + pad);
  final y0 = max(0, r.top - pad);
  final y1 = min(h, r.bottom + pad);
  final cx = r.left + r.width * 0.5;
  final cy = r.top + r.height * 0.5;
  final cr = min(6.0, min(r.width, r.height) * 0.22);
  final hx = r.width * 0.5 - cr;
  final hy = r.height * 0.5 - cr;

  final wetBias = season == GardenSeason.spring ? 16 : 0;
  final dryBias = season == GardenSeason.summer ? 14 : 0;

  for (var y = y0; y < y1; y++) {
    final row = y * w;
    for (var x = x0; x < x1; x++) {
      final idx = row + x;
      final sd = _rrectSd(x, y, cx, cy, hx, hy, cr);
      final warp = (fbmA[idx] - 128) * 0.024 + (fbmB[idx] - 128) * 0.020;
      final sdw = sd + warp;
      if (sdw > 3.6) continue;

      final hh = _hash2(x, y, 419);

      if (winter) {
        // Kış tarlası: kenarları doğal kara karışan hafif karık tümsekleri.
        if (!_ditherEdge(sdw, 2.8, x, y)) continue;
        kind[idx] = _kField;
        final edgeFade = (-sdw / 10.0).clamp(0.0, 1.0);
        final furrowHint =
            sin((y + (fbmA[idx] - 128) * 0.025) * (2.0 * pi / 7.0));
        // İnce, organik dalgalı kar kabartıları (çizgili kutu gibi görünmez).
        final ridge = (fbmA[idx] + 34 + (furrowHint * 24.0 * edgeFade).round())
            .clamp(0, 255);
        buf[idx] = _dither4(ridge, x, y, _pG1);
        continue;
      }

      // Yumuşak 3-4 px toprak-çim geçiş kuşağı.
      if (sdw > 1.2) {
        if (!_ditherEdge(sdw - 2.3, 1.3, x, y)) continue;
        buf[idx] = (hh & 3) == 0 ? _pWorn0 : _pG1;
        continue;
      }
      if (sdw > -0.6) {
        if (!_ditherEdge(sdw - 0.3, 1.1, x, y)) {
          buf[idx] = (hh & 1) == 0 ? _pWorn0 : _pWorn1;
          continue;
        }
        kind[idx] = _kField;
        buf[idx] = (hh & 3) == 0 ? _pWorn1 : _pF2;
        continue;
      }

      kind[idx] = _kField;

      // Organik çapa karıkları (~6 px aralık, kesek ve nem lekeleriyle kırık).
      final rowWarp = (fbmA[idx] - 128) * 0.018 + (fbmB[idx] - 128) * 0.008;
      final phase = (y + rowWarp) * (2.0 * pi / 5.8);
      final furrow = sin(phase);
      final clump = ((fbmB[idx] - 128) * 0.010) +
          sin(x * 0.65 + y * 1.3 + fbmA[idx] * 0.03) * 0.16;
      final grain = (((hh & 31) - 16) * 0.018);
      final moist = fbmA[idx] < 104 ? (104 - fbmA[idx]) * 0.010 : 0.0;
      final edgeShade = sdw > -2.0 ? 0.22 : 0.0;

      final hVal = furrow * 0.68 +
          clump +
          grain +
          (dryBias - wetBias) * 0.01 -
          moist -
          edgeShade;

      int col;
      if (hVal < -0.58) {
        col = _pF0;
      } else if (hVal < -0.20) {
        col = moist > 0.22 ? _pF1 : _pF2;
      } else if (hVal < 0.22) {
        col = _pF3;
      } else if (hVal < 0.62) {
        col = _pF4;
      } else {
        col = _pF5;
      }

      final micro = (hh >> 6) & 127;
      if (micro == 0) {
        col = (hh & 1) == 0 ? _pFPebLt : _pFPebDk;
      } else if (micro == 1) {
        col = (hh & 1) == 0 ? _pFStraw : _pFRoot;
      }
      buf[idx] = col;
    }
  }

  // Kış tarlasında paintSoilPatch stilinde birkaç organik erimiş toprak deliği.
  if (winter) {
    const cell = 24;
    for (var gy = r.top + 10; gy < r.bottom - 10; gy += cell) {
      for (var gx = r.left + 10; gx < r.right - 10; gx += cell) {
        final hh = _hash2(gx, gy, 443);
        if ((hh & 3) != 0) continue;
        final hx0 = gx + (hh % 10) - 5;
        final hy0 = gy + ((hh >> 4) % 10) - 5;
        if (hx0 < 3 || hx0 >= w - 5 || hy0 < 3 || hy0 >= h - 4) continue;
        if (kind[hy0 * w + hx0] != _kField) continue;
        final shape = (hh >> 8) & 3;
        // Organik 3-4 piksellik kar çukuru (üstte kar gölgesi, altta parıltı).
        void putSoil(int sx, int sy, int col) {
          final i = sy * w + sx;
          if (kind[i] != _kField) return;
          if (buf[i - w] == _pG3 || buf[i - w] == _pG4) buf[i - w] = _pG1;
          if (buf[i + w] == _pG2 || buf[i + w] == _pG3) buf[i + w] = _pG4;
          buf[i] = col;
        }

        if (shape == 0) {
          putSoil(hx0, hy0, _pF0);
          putSoil(hx0 + 1, hy0, _pF2);
          putSoil(hx0 + 2, hy0, _pF3);
          putSoil(hx0 + 1, hy0 + 1, _pF3);
        } else if (shape == 1) {
          putSoil(hx0 + 1, hy0, _pF0);
          putSoil(hx0 + 2, hy0, _pF2);
          putSoil(hx0, hy0 + 1, _pF2);
          putSoil(hx0 + 1, hy0 + 1, _pF3);
        } else if (shape == 2) {
          putSoil(hx0, hy0, _pF0);
          putSoil(hx0 + 1, hy0, _pF2);
          putSoil(hx0 + 1, hy0 + 1, _pF3);
          putSoil(hx0 + 2, hy0 + 1, _pF4);
        } else {
          putSoil(hx0, hy0, _pF0);
          putSoil(hx0 + 1, hy0, _pF3);
          putSoil(hx0, hy0 + 1, _pF2);
        }
      }
    }
  }
}

void _paintPlaza(
  Uint8List buf,
  Uint8List kind,
  Uint8List fbmA,
  Uint8List fbmB,
  Float32List pathSd,
  int w,
  int h,
  Rectangle<int> r,
  GardenSeason season,
) {
  final winter = season == GardenSeason.winter;
  const pad = 2;
  final x0 = max(0, r.left - pad);
  final x1 = min(w, r.right + pad);
  final y0 = max(0, r.top - pad);
  final y1 = min(h, r.bottom + pad);
  final cx = r.left + r.width * 0.5;
  final cy = r.top + r.height * 0.5;
  final cr = min(3.5, min(r.width, r.height) * 0.2);
  final hx = r.width * 0.5 - cr;
  final hy = r.height * 0.5 - cr;
  final invRx = 1.0 / max(1.0, r.width * 0.5);
  final invRy = 1.0 / max(1.0, r.height * 0.5);

  for (var y = y0; y < y1; y++) {
    final row = y * w;
    final ly = y - r.top;
    final slabRow = ly ~/ 6;
    final slabY = ly - slabRow * 6;
    final rowShift = (slabRow.isOdd ? 4 : 0) + ((slabRow * 3) % 3);
    final slabCy = r.top + slabRow * 6 + 3.0;

    for (var x = x0; x < x1; x++) {
      final idx = row + x;
      final sd = _rrectSd(x, y, cx, cy, hx, hy, cr);
      if (sd > 1.2) continue;

      final pSd = pathSd[idx];
      final pathOpening = pSd <= 0.4;
      final nearDoorway = pSd <= 2.4;

      final dx = (x + 0.5 - cx) * invRx;
      final dy = (y + 0.5 - cy) * invRy;
      // Köşe ölçüsü: eksenlerde (yol girişlerinde) 0, 4 sessiz köşede ~1.
      final cornerFactor = dx.abs() * dy.abs();

      // Dış 1 px koyu bordür gölgesi (yol ağzında açılır).
      if (sd > 0.0) {
        if (!pathOpening) {
          if (winter &&
              !nearDoorway &&
              cornerFactor > 0.42 &&
              fbmA[idx] > 125) {
            buf[idx] = _pG1;
          } else if (!winter &&
              !nearDoorway &&
              fbmB[idx] > 168 &&
              (_hash2(x, y, 503) & 3) != 0) {
            buf[idx] = fbmB[idx] > 195 ? _pMossMd : _pMossDk;
          } else {
            buf[idx] = _pKbRim;
          }
          kind[idx] = _kPlazaEdge;
        }
        continue;
      }

      // Temiz 3 px meydan bordürü (-3.0 .. 0.0), yol girişinde açılır.
      if (sd > -3.0 && !pathOpening) {
        kind[idx] = _kPlazaEdge;
        // Kışın kar yalnız sessiz köşelerde bordüre yaslanır.
        if (winter &&
            !nearDoorway &&
            cornerFactor > 0.36 &&
            fbmA[idx] + cornerFactor * 60 > 166) {
          buf[idx] = sd > -1.0 ? _pG1 : (fbmA[idx] > 162 ? _pG4 : _pG3);
          continue;
        }
        final distLeft = x - r.left;
        final distRight = r.right - 1 - x;
        final distTop = y - r.top;
        final distBottom = r.bottom - 1 - y;
        final onHoriz = min(distTop, distBottom) <= min(distLeft, distRight);
        final along = onHoriz ? (x - r.left) : (y - r.top);
        final isJoint = along % 7 == 0;

        if (isJoint) {
          buf[idx] = (!winter && !nearDoorway && fbmB[idx] > 148)
              ? _pMossDk
              : _pPlMortar;
        } else if (sd > -1.0) {
          final topLeftSide = distTop < 3 || distLeft < 3;
          buf[idx] = topLeftSide ? _pKbHi : _pKbDk;
        } else if (sd < -2.1) {
          final topLeftSide = distTop < 4 || distLeft < 4;
          buf[idx] = topLeftSide ? _pKbDk : _pKbHi;
        } else {
          final kt = _hash1((along ~/ 7) * 31 + (onHoriz ? 1 : 2), 509) & 3;
          buf[idx] = kt == 0 ? _pKbHi : _pKbMid;
        }
        if (!winter &&
            !nearDoorway &&
            sd > -1.8 &&
            fbmB[idx] > 176 &&
            (_hash2(x, y, 521) & 3) == 0) {
          buf[idx] = fbmB[idx] > 196 ? _pMossHi : _pMossMd;
        }
        continue;
      }

      // İç bordür harç çizgisi (-3.8 .. -3.0).
      if (sd > -3.8 && !pathOpening) {
        kind[idx] = _kPlazaEdge;
        if (winter && !nearDoorway && cornerFactor > 0.32 && fbmA[idx] > 120) {
          buf[idx] = _pG2;
        } else if (!winter && !nearDoorway && fbmB[idx] > 152) {
          buf[idx] = _pMossDk;
        } else {
          buf[idx] = _pPlMortar;
        }
        continue;
      }

      // Meydan içi: şaşırtmalı taş döşeme + taş-bazlı yumuşak aşınmış merkez.
      kind[idx] = _kPlazaIn;
      final nearEdge = sd > -10.5 && !nearDoorway;

      // Kış: kar yalnız 4 sessiz köşede yumuşak yastıklar halinde toplanır;
      // meydanın orta kısmı ve 4 yol girişi tamamen açık ve yürünür kalır.
      if (winter && !nearDoorway) {
        final driftDepth =
            (cornerFactor - 0.34) * 26.0 + (fbmA[idx] - 132) * 0.065;
        if (driftDepth > 0.0 && _ditherEdge(-driftDepth + 1.4, 1.5, x, y)) {
          buf[idx] = driftDepth < 2.2 ? _pG1 : (driftDepth > 5.4 ? _pG4 : _pG3);
          continue;
        }
      }

      final lx = x - r.left + rowShift;
      final slabCol = lx ~/ 9;
      final slabX = lx - slabCol * 9;
      final slabCx = r.left + slabCol * 9 - rowShift + 4.5;

      // Aşınma düzeyini taş merkezinden hesapla (taş içi satranç gürültüsü yok!).
      final sdx = (slabCx - cx) * invRx;
      final sdy = (slabCy - cy) * invRy;
      final stoneDist = sqrt(sdx * sdx + sdy * sdy);
      final stoneHash = _hash2(slabCol, slabRow, 541);
      final pxHash = _hash2(x, y, 547);
      final wearJitter = ((stoneHash & 15) - 8) * 0.012;
      final wear = stoneDist + wearJitter < 0.34
          ? 2
          : (stoneDist + wearJitter < 0.54 ? 1 : 0);

      final isMortar = slabY == 0 || slabX == 0;
      if (isMortar) {
        if (winter) {
          buf[idx] =
              (cornerFactor > 0.16 || fbmB[idx] > 142) ? _pG2 : _pPlMortar;
        } else if (nearEdge && fbmB[idx] > 144) {
          buf[idx] = fbmB[idx] > 176 ? _pMossMd : _pMossDk;
        } else if (wear == 2 && (pxHash & 3) != 0) {
          buf[idx] = _pPlWornMortar;
        } else if (wear == 1 && (pxHash & 3) == 0) {
          buf[idx] = _pPlWornMortar;
        } else {
          buf[idx] = _pPlMortar;
        }
        continue;
      }

      int col;
      if (slabY == 1 && slabX < 8) {
        col = wear == 2
            ? _pPlHi
            : (wear == 1 || (stoneHash & 3) == 0 ? _pPlHi : _pPlLt);
      } else if (slabX == 1 && slabY < 5) {
        col = wear == 2 ? _pPlHi : _pPlLt;
      } else if (slabY == 5 || slabX == 8) {
        col = wear == 2 ? _pPlMid : _pPlDk;
      } else {
        if (wear == 2) {
          col = (stoneHash & 3) == 0 ? _pPlHi : _pPlLt;
        } else if (wear == 1) {
          final tone = stoneHash & 3;
          col = tone == 0 ? _pPlLt : (tone == 1 ? _pPlWarm : _pPlMid);
        } else {
          final tone = stoneHash & 7;
          if (tone < 2) {
            col = _pPlWarm;
          } else if (tone < 4) {
            col = _pPlCool;
          } else if (tone == 4) {
            col = _pPlLt;
          } else {
            col = _pPlMid;
          }
        }
        if ((pxHash & 15) == 0) {
          col = wear >= 1 ? _pPlMid : _pPlDk;
        } else if ((pxHash & 31) == 1) {
          col = _pPlHi;
        }
      }

      if (!winter &&
          nearEdge &&
          (slabX == 1 || slabY == 1) &&
          fbmB[idx] > 176 &&
          (pxHash & 3) == 0) {
        col = _pMossHi;
      }

      // Sonbaharda meydan kenar taşlarında tek tük dökülmüş yaprak.
      if (season == GardenSeason.autumn && nearEdge && (pxHash & 127) == 7) {
        col = _pAcc0 + ((pxHash >> 7) & 3);
      }

      buf[idx] = col;
    }
  }
}

// ── 3. Birleşik yol kapsama maskesi ──

class _Bounds {
  _Bounds(this.x0, this.y0, this.x1, this.y1);
  int x0, y0, x1, y1;
}

/// Yolun bu ucu boşlukta mı bitiyor (başka yola, meydana ya da tarlaya
/// bağlanmıyor)? Böyle uçlar incelip çime karışır.
bool _isLooseEnd(Point<int> e, GardenPath own, List<GardenPath> paths,
    List<GardenZone> zones) {
  if (e.y <= 0) return false;
  for (final z in zones) {
    if (z.style != GardenZoneStyle.plaza && z.style != GardenZoneStyle.field) {
      continue;
    }
    final r = z.rect;
    if (e.x >= r.left - 8 &&
        e.x <= r.right + 8 &&
        e.y >= r.top - 8 &&
        e.y <= r.bottom + 8) {
      return false;
    }
  }
  for (final p in paths) {
    if (identical(p, own)) continue;
    for (var i = 0; i + 1 < p.points.length; i++) {
      final a = p.points[i], b = p.points[i + 1];
      final dx = b.x - a.x, dy = b.y - a.y;
      final len2 = dx * dx + dy * dy;
      final t = len2 == 0
          ? 0.0
          : (((e.x - a.x) * dx + (e.y - a.y) * dy) / len2).clamp(0.0, 1.0);
      final qx = e.x - a.x - dx * t, qy = e.y - a.y - dy * t;
      if (qx * qx + qy * qy < 64) return false;
    }
  }
  return true;
}

/// Boş yol ucunun çime karıştığı uzunluk.
const double _pathFade = 22;

_Bounds? _rasterizePaths(
  List<GardenPath> paths,
  List<GardenZone> zones,
  int w,
  int h,
  Float32List pathSd,
  Float32List cobbleSd,
  Float32List branchSd,
  Uint8List pathStyle,
  Uint8List branchStyle,
  Uint8List pathU,
) {
  const margin = 4.0;
  var bx0 = w, by0 = h, bx1 = 0, by1 = 0;
  var any = false;

  for (final p in paths) {
    if (p.style == GardenPathStyle.stepping || p.points.isEmpty) continue;
    final styleCode = switch (p.style) {
      GardenPathStyle.cobble => _psCobble,
      GardenPathStyle.gravel => _psGravel,
      GardenPathStyle.dirt => _psDirt,
      GardenPathStyle.stepping => _psNone,
    };
    final halfW = max(1.5, p.width * 0.5);
    final reach = halfW + margin;
    final reach2 = reach * reach;
    final invHalfW = 255.0 / halfW;

    final segCount = max(1, p.points.length - 1);
    final looseStart = _isLooseEnd(p.points.first, p, paths, zones);
    final looseEnd = _isLooseEnd(p.points.last, p, paths, zones);
    for (var i = 0; i < segCount; i++) {
      final a = p.points[i];
      final b = i + 1 < p.points.length ? p.points[i + 1] : a;
      final len = sqrt(pow(b.x - a.x, 2) + pow(b.y - a.y, 2));
      final fadeA = i == 0 && looseStart, fadeB = i == segCount - 1 && looseEnd;
      final ax = a.x.toDouble();
      final ay = a.y.toDouble();
      final dx = (b.x - a.x).toDouble();
      final dy = (b.y - a.y).toDouble();
      final len2 = dx * dx + dy * dy;
      final invLen2 = len2 > 0.0 ? 1.0 / len2 : 0.0;

      final x0 = max(0, (min(ax, b.x.toDouble()) - reach).floor());
      final x1 = min(w - 1, (max(ax, b.x.toDouble()) + reach).ceil());
      final y0 = max(0, (min(ay, b.y.toDouble()) - reach).floor());
      final y1 = min(h - 1, (max(ay, b.y.toDouble()) + reach).ceil());
      if (x0 > x1 || y0 > y1) continue;

      any = true;
      if (x0 < bx0) bx0 = x0;
      if (y0 < by0) by0 = y0;
      if (x1 > bx1) bx1 = x1;
      if (y1 > by1) by1 = y1;

      for (var y = y0; y <= y1; y++) {
        final py = y + 0.5 - ay;
        final row = y * w;
        for (var x = x0; x <= x1; x++) {
          final px = x + 0.5 - ax;
          var t = (px * dx + py * dy) * invLen2;
          if (t < 0.0) {
            t = 0.0;
          } else if (t > 1.0) {
            t = 1.0;
          }
          final rx = px - dx * t;
          final ry = py - dy * t;
          final d2 = rx * rx + ry * ry;
          if (d2 >= reach2) continue;

          final dist = sqrt(d2);
          var sd = dist - halfW;
          if (fadeA || fadeB) {
            final left =
                min(fadeA ? t * len : 1e9, fadeB ? (1 - t) * len : 1e9);
            if (left < _pathFade) {
              // Uca doğru daralır, taşları seyrekleşir.
              final f = 1 - left / _pathFade;
              if ((_hash2(x, y, 919) & 0xFF) < f * f * 235) continue;
              sd += f * f * halfW;
            }
          }
          final idx = row + x;

          if (sd < pathSd[idx]) {
            pathSd[idx] = sd;
          }
          if (styleCode == _psCobble) {
            if (sd < cobbleSd[idx]) cobbleSd[idx] = sd;
          } else if (sd < branchSd[idx]) {
            branchSd[idx] = sd;
            branchStyle[idx] = styleCode;
          }

          final curStyle = pathStyle[idx];
          if (sd <= 0.0) {
            final u = (dist * invHalfW).round().clamp(0, 255);
            if (styleCode > curStyle) {
              pathStyle[idx] = styleCode;
              pathU[idx] = u;
            } else if (styleCode == curStyle && u < pathU[idx]) {
              pathU[idx] = u;
            }
          } else if (curStyle == _psNone ||
              (pathSd[idx] == sd && styleCode >= curStyle)) {
            pathStyle[idx] = styleCode;
          }
        }
      }
    }
  }
  return any ? _Bounds(bx0, by0, bx1, by1) : null;
}

// ── 4. Yol dokulandırma (parke, çakıl, toprak + kenar geçişi) ──

void _texturePaths(
  Uint8List buf,
  Uint8List kind,
  Uint8List fbmA,
  Uint8List fbmB,
  Float32List pathSd,
  Float32List cobbleSd,
  Float32List branchSd,
  Uint8List pathStyle,
  Uint8List branchStyle,
  Uint8List pathU,
  int w,
  int h,
  _Bounds b,
  GardenSeason season,
) {
  final winter = season == GardenSeason.winter;

  for (var y = b.y0; y <= b.y1; y++) {
    final row = y * w;
    for (var x = b.x0; x <= b.x1; x++) {
      final idx = row + x;
      final sd = pathSd[idx];
      if (sd > 3.5) continue;

      if (kind[idx] == _kPlazaIn) continue;

      final prevKind = kind[idx];
      final onField = prevKind == _kField;
      var style = pathStyle[idx];
      final hh = _hash2(x, y, 607);

      // Parke + çakıl/toprak kavşağı: düz kesim yerine taş-çakıl kademeli geçişi.
      final cSd = cobbleSd[idx];
      final bSd = branchSd[idx];
      if (style == _psCobble && bSd <= 0.0 && cSd > -2.4) {
        final blendWarp = (fbmB[idx] - 128) * 0.022;
        if (!_ditherEdge(cSd + blendWarp + 1.0, 1.5, x, y)) {
          style = branchStyle[idx];
        }
      }

      // Toprak patika.
      if (style == _psDirt) {
        final dirtWarp = (fbmB[idx] - 128) * 0.016;
        final dsd = sd + dirtWarp;
        if (dsd > 3.2) continue;

        if (dsd > 1.0) {
          if (_ditherEdge(dsd - 2.0, 1.1, x, y)) {
            if (winter) {
              buf[idx] = _pG2;
            } else if (onField) {
              buf[idx] = (hh & 1) == 0 ? _pF2 : _pF3;
            } else {
              buf[idx] = (hh & 3) == 0 ? _pWorn1 : _pWorn0;
            }
          }
          continue;
        }
        if (dsd > 0.0) {
          kind[idx] = _kPath;
          if (winter) {
            buf[idx] = fbmA[idx] > 106 ? _pG1 : _pDtRim;
          } else if (onField) {
            buf[idx] = (hh & 3) == 0 ? _pF1 : _pDtRim;
          } else {
            buf[idx] = (hh & 5) != 0 ? _pDtRim : _pWorn0;
          }
          continue;
        }

        kind[idx] = _kPath;
        buf[idx] = _sampleDirt(
          x,
          y,
          dsd,
          pathU[idx],
          fbmA[idx],
          fbmB[idx],
          hh,
          winter,
          onField,
        );
        continue;
      }

      // Parke ve çakıl dış kenar: 1 px koyu hat + yumuşak aşınmış geçiş.
      if (sd > 1.05) {
        final edgeNoise = (fbmB[idx] - 128) * 0.010;
        if (_ditherEdge(sd + edgeNoise - 2.0, 1.1, x, y)) {
          if (winter) {
            buf[idx] = _pG2;
          } else if (onField) {
            buf[idx] = _pF2;
          } else if (style == _psGravel && (hh & 7) == 0) {
            buf[idx] = _pGrDk;
          } else {
            buf[idx] = (hh & 1) == 0 ? _pWorn0 : _pWorn1;
          }
        }
        continue;
      }

      if (sd > 0.0) {
        kind[idx] = _kPath;
        if (style == _psCobble) {
          // Kışın bordür karla örtülüyse dış hat da yumuşak kar gölgesine döner.
          buf[idx] = winter ? (fbmA[idx] > 118 ? _pG1 : _pCbRim) : _pCbRim;
        } else {
          buf[idx] = winter
              ? (fbmA[idx] > 118 ? _pG1 : _pGrRim)
              : ((hh & 5) == 0 ? _pWorn1 : _pGrRim);
        }
        continue;
      }

      kind[idx] = _kPath;
      int col;
      if (style == _psCobble) {
        col = _sampleCobble(
            x, y, idx, sd, pathSd, w, h, fbmA[idx], fbmB[idx], hh, winter);
      } else {
        col = _sampleGravel(x, y, sd, cSd, fbmA[idx], fbmB[idx], hh, winter);
      }
      // Sonbaharda yol kenarlarında tek tük dökülmüş yaprak.
      if (season == GardenSeason.autumn && sd > -2.5 && (hh & 127) == 3) {
        col = _pAcc0 + ((hh >> 7) & 3);
      }
      buf[idx] = col;
    }
  }
}

/// Yuvarlak parke taşları (Voronoi hücresel), 1 px koyu derz, her taşta
/// üst-sol parıltı / alt-sağ gölge ve belirgin derzli kenar bordür taşları.
int _sampleCobble(
  int x,
  int y,
  int idx,
  double sd,
  Float32List pathSd,
  int w,
  int h,
  int nA,
  int nB,
  int hh,
  bool winter,
) {
  if (winter) {
    if (sd > -2.1 && nA > 118) {
      return nA > 172 ? _pG4 : (nA > 138 ? _pG3 : _pG1);
    }
    if (sd <= -2.1 && nA > 192 && nB > 130) {
      return nA > 212 ? _pG4 : (nA < 200 ? _pG1 : _pG3);
    }
  }

  // Dış bordür taşları: yalnızca birleşik yolun gerçek dış sınırında (-2.2..0).
  if (sd > -2.2) {
    final gx =
        (x + 1 < w ? pathSd[idx + 1] : sd) - (x > 0 ? pathSd[idx - 1] : sd);
    final gy =
        (y + 1 < h ? pathSd[idx + w] : sd) - (y > 0 ? pathSd[idx - w] : sd);
    final ax = gx.abs();
    final ay = gy.abs();

    int along;
    if (ax > ay * 1.6) {
      along = y;
    } else if (ay > ax * 1.6) {
      along = x;
    } else {
      along = gx * gy >= 0.0 ? (x - y) : (x + y);
    }
    final mod6 = ((along % 6) + 6) % 6;
    if (mod6 == 0) {
      return winter && nB > 125 ? _pG2 : _pCbGap;
    }

    final litSide = gx + gy < 0.0;
    final blockId = _hash1((along ~/ 6) * 19 + (ax > ay ? 1 : 2), 641);
    if (sd < -1.35) {
      return litSide ? _pCbLt : _pCbHi;
    }
    if (sd > -0.65) {
      return litSide ? _pCbMid : _pCbDk;
    }
    if (mod6 == 1) return _pCbHi;
    if (mod6 == 5) return _pCbDk;
    return (blockId & 1) == 0 ? _pCbLt : _pCbMid;
  }

  // Bordür ile iç parke arasındaki 1 px harç oluğu.
  if (sd > -2.85) {
    return winter && nB > 120 ? _pG2 : _pCbGap;
  }

  // İç yuvarlak parke taşları (~5.2×4.4 px, şaşırtmalı Voronoi).
  final (edgeD, cx, cy, id) = _voronoiStone(x, y, 5.2, 4.4, 653, 0.34);

  if (edgeD < 0.76) {
    if (winter) {
      return nB > 118 ? _pG2 : _pCbGap;
    }
    return _pCbGap;
  }

  if (winter && edgeD < 1.15 && nA > 144 && (hh & 1) == 0) {
    return _pG2;
  }

  final dx = x + 0.5 - cx;
  final dy = (y + 0.5 - cy) * 1.15;
  final shade = -dx * 0.60 - dy * 0.85;

  if (edgeD < 1.55 && shade < -0.32) {
    return _pCbDk;
  }
  if (edgeD < 1.70 && shade > 0.42 && dy < 0.35) {
    return _pCbHi;
  }
  if (shade > 0.82) return _pCbHi;
  if (shade < -0.82) return _pCbDk;

  final tone = id & 7;
  if (tone == 0 || tone == 1) return _pCbLt;
  if (tone == 2 || tone == 3) return _pCbWarm;
  if (tone == 4) return _pCbCool;
  return _pCbMid;
}

/// Şaşırtmalı 2B hücresel Voronoi (kenar uzaklığı, en yakın merkez ve kimlik).
@pragma('vm:prefer-inline')
(double, double, double, int) _voronoiStone(
  int x,
  int y,
  double cellW,
  double cellH,
  int seed,
  double jitter,
) {
  final px = x + 0.5;
  final py = y + 0.5;
  final cyBase = (py / cellH).floor();

  var d1 = 1e9;
  var d2 = 1e9;
  var bestX = px;
  var bestY = py;
  var bestId = 0;

  for (var oy = -1; oy <= 1; oy++) {
    final cy = cyBase + oy;
    final rowShift = (cy & 1) == 1 ? cellW * 0.5 : 0.0;
    final cxBase = ((px - rowShift) / cellW).floor();
    for (var ox = -1; ox <= 1; ox++) {
      final cx = cxBase + ox;
      final h = _hash2(cx, cy, seed);
      final jx = ((h & 255) / 255.0 - 0.5) * 2.0 * jitter;
      final jy = (((h >> 8) & 255) / 255.0 - 0.5) * 2.0 * jitter;
      final sx = (cx + 0.5 + jx) * cellW + rowShift;
      final sy = (cy + 0.5 + jy) * cellH;
      final dx = px - sx;
      final dy = (py - sy) * (cellW / cellH);
      final dist2 = dx * dx + dy * dy;
      if (dist2 < d1) {
        d2 = d1;
        d1 = dist2;
        bestX = sx;
        bestY = sy;
        bestId = h;
      } else if (dist2 < d2) {
        d2 = dist2;
      }
    }
  }
  return (sqrt(d2) - sqrt(d1), bestX, bestY, bestId);
}

/// Çakıl yolu: 3 tonlu benekli kum-çakıl dokusu, daha koyu kenarlar.
@pragma('vm:prefer-inline')
int _sampleGravel(
  int x,
  int y,
  double sd,
  double cobbleSd,
  int nA,
  int nB,
  int hh,
  bool winter,
) {
  if (winter) {
    if (sd > -1.7 && nA > 118) {
      return nA > 164 ? _pG4 : (nA > 134 ? _pG3 : _pG1);
    }
    final slush = nA + ((hh & 31) - 16) * 2;
    if (slush > 170) return _pG3;
    if (slush > 142) return _pAcc4;
    final g = hh & 7;
    if (g < 2) return _pGrDk;
    if (g < 5) return _pGrMid;
    return _pGrLt;
  }

  if (cobbleSd > -1.0 && cobbleSd < 2.8 && (hh & 3) == 0) {
    return (hh & 4) == 0 ? _pCbLt : _pGrDk;
  }

  final edgeDark = sd > -2.2 ? ((2.2 + sd) * 22.0).round() : 0;
  final patch = ((nA - 128) >> 2) + ((nB - 128) >> 3);
  final speckle = ((hh & 63) - 32) * 2;
  final v = 128 + patch + speckle - edgeDark;

  if (v < 82) return _pGrDk;
  if (v < 138) return _pGrMid;
  if (v < 182) return _pGrLt;
  return _pGrHi;
}

/// Toprak patika: sıcak kahverengi, doğal teker/ayak izi ve kenarda çim.
@pragma('vm:prefer-inline')
int _sampleDirt(
  int x,
  int y,
  double dsd,
  int u255,
  int nA,
  int nB,
  int hh,
  bool winter,
  bool onField,
) {
  final u = u255 / 255.0;
  final rutWave = (nA - 128) * 0.0018;
  final rutDist = ((u + rutWave) - 0.45).abs();
  final inRut = rutDist < 0.17 && nB > 82;
  final inCrown = u < 0.24 && nB < 185;

  if (winter) {
    if (dsd > -1.6 && nA > 106) {
      return nA > 156 ? _pG4 : (nA > 128 ? _pG3 : _pG1);
    }
    if (inRut && nA < 188) {
      return (hh & 3) == 0 ? _pDtRut : _pDtWarm;
    }
    final s = nA + ((hh & 31) - 16);
    if (s > 162) return _pG3;
    if (s > 130) return _pDtLt;
    return (hh & 1) == 0 ? _pDtMid : _pDtWarm;
  }

  if (!onField && dsd > -1.6 && nB > 142 && (hh & 3) == 0) {
    return (hh & 4) == 0 ? _pWorn0 : _pG1;
  }

  final grain = ((hh & 31) - 16) * 2 + ((nB - 128) >> 2);
  if ((hh & 127) == 0) return _pPebDk;

  if (inRut) {
    return grain > 16 ? _pDtWarm : _pDtRut;
  }
  if (inCrown) {
    return grain < -10 ? _pDtMid : _pDtLt;
  }
  if (dsd > -1.7) {
    return grain > 14 ? _pDtWarm : _pDtRut;
  }
  if (grain > 24) return _pDtLt;
  if (grain < -20) return _pDtWarm;
  return _pDtMid;
}

// ── 5. Basamak taşları (stepping) ──

void _paintSteppingPaths(
  Uint8List buf,
  Uint8List kind,
  Float32List pathSd,
  int w,
  int h,
  List<GardenPath> paths,
  bool winter,
) {
  for (var pi = 0; pi < paths.length; pi++) {
    final p = paths[pi];
    if (p.style != GardenPathStyle.stepping || p.points.length < 2) continue;

    final baseRx = (p.width * 0.34).clamp(2.4, 3.1);
    final baseRy = (p.width * 0.24).clamp(1.7, 2.2);

    var carry = 5.0;
    var stepIdx = 0;

    for (var i = 0; i + 1 < p.points.length; i++) {
      final a = p.points[i];
      final b = p.points[i + 1];
      final dx = (b.x - a.x).toDouble();
      final dy = (b.y - a.y).toDouble();
      final segLen = sqrt(dx * dx + dy * dy);
      if (segLen < 0.01) continue;
      final tx = dx / segLen;
      final ty = dy / segLen;
      final nx = -ty;
      final ny = tx;

      var s = carry;
      while (s <= segLen) {
        final hStone = _hash1(pi * 1009 + stepIdx * 37, 701);
        final jitterS = ((hStone & 15) / 15.0 - 0.5) * 0.6;
        final side = stepIdx.isEven ? 1.0 : -1.0;
        final lat = side * (1.1 + ((hStone >> 4) & 7) / 20.0);

        final cx = a.x + tx * (s + jitterS) + nx * lat;
        final cy = a.y + ty * (s + jitterS) + ny * lat;
        final icx = cx.round();
        final icy = cy.round();

        if (icx >= 4 && icx < w - 4 && icy >= 4 && icy < h - 4) {
          final cIdx = icy * w + icx;
          if (pathSd[cIdx] > 2.4 && kind[cIdx] != _kPlazaIn) {
            final rx = baseRx + (((hStone >> 7) & 3) - 1.5) * 0.18;
            final ry = baseRy + (((hStone >> 9) & 3) - 1.5) * 0.14;
            _stampSteppingStone(
                buf, kind, w, h, cx, cy, rx, ry, hStone, winter);
          }
        }

        stepIdx++;
        s += 9.4;
      }
      carry = s - segLen;
    }
  }
}

void _stampSteppingStone(
  Uint8List buf,
  Uint8List kind,
  int w,
  int h,
  double cx,
  double cy,
  double rx,
  double ry,
  int hStone,
  bool winter,
) {
  final x0 = max(0, (cx - rx - 2).floor());
  final x1 = min(w - 1, (cx + rx + 2).ceil());
  final y0 = max(0, (cy - ry - 2).floor());
  final y1 = min(h - 1, (cy + ry + 3).ceil());
  final warmStone = !winter && ((hStone >> 11) & 3) == 0;
  final mossy = !winter && ((hStone >> 13) & 3) == 0;

  // 1. Alt-sağ yumuşak gölge (üst-soldan ışık).
  for (var y = y0; y <= y1; y++) {
    final dy = (y + 0.5 - (cy + 0.95)) / (ry + 0.35);
    final row = y * w;
    for (var x = x0; x <= x1; x++) {
      final dx = (x + 0.5 - (cx + 0.55)) / (rx + 0.3);
      if (dx * dx + dy * dy <= 1.0) {
        buf[row + x] = _pG0;
        kind[row + x] = _kPath;
      }
    }
  }

  // 2. Koyu dış hat ve 3-4 ton gölgeli düz taş yüzeyi.
  final rimRx = rx + 0.85;
  final rimRy = ry + 0.80;
  for (var y = y0; y <= y1; y++) {
    final dy = (y + 0.5 - cy) / ry;
    final rdy = (y + 0.5 - cy) / rimRy;
    final row = y * w;
    for (var x = x0; x <= x1; x++) {
      final dx = (x + 0.5 - cx) / rx;
      final rdx = (x + 0.5 - cx) / rimRx;
      final r2 = rdx * rdx + rdy * rdy;
      if (r2 > 1.0) continue;

      final idx = row + x;
      kind[idx] = _kPath;
      final d2 = dx * dx + dy * dy;
      if (d2 > 1.0) {
        if (mossy && dx < -0.45 && dy < -0.25) {
          buf[idx] = _pMossMd;
        } else {
          buf[idx] = winter ? (dy > 0.1 ? _pStRim : _pG1) : _pStRim;
        }
        continue;
      }

      if (winter && dy < -0.40 && dx < 0.25 && (hStone & 3) != 0) {
        buf[idx] = _pG4;
        continue;
      }

      final shade = -dx * 0.55 - dy * 0.85;
      if (shade > 0.42) {
        buf[idx] = _pStHi;
      } else if (shade > -0.05) {
        buf[idx] = warmStone ? _pCbWarm : _pStLt;
      } else if (shade < -0.48 || dy > 0.52) {
        buf[idx] = _pStDk;
      } else {
        buf[idx] = warmStone ? _pCbMid : _pStMid;
      }
    }
  }
}

// ── 6. Çim detayları (açık yapraklı tutamlar, çakıl, yonca, çiçek/yaprak) ──

void _paintSurfaceDetails(
  Uint8List buf,
  Uint8List kind,
  Uint8List fbmA,
  Uint8List fbmB,
  int w,
  int h,
  GardenSeason season,
) {
  if (season == GardenSeason.winter) {
    _paintWinterDetails(buf, kind, fbmA, fbmB, w, h);
    return;
  }

  // A. İnce yapraklı V biçimli çim tutamları (7×7 kayık hücre ağı).
  const tuftCell = 7;
  final tCols = w ~/ tuftCell;
  final tRows = h ~/ tuftCell;
  for (var cy = 0; cy < tRows; cy++) {
    for (var cx = 0; cx < tCols; cx++) {
      final hh = _hash2(cx, cy, 809);
      final x = cx * tuftCell + 2 + (hh % (tuftCell - 3));
      final y = cy * tuftCell + 3 + ((hh >> 4) % (tuftCell - 4));
      if (x < 3 || x >= w - 3 || y < 3 || y >= h - 2) continue;

      final idx = y * w + x;
      final k = kind[idx];
      if (k > _kOrchard) continue;

      final prob = switch (k) {
        _kLawn => 24,
        _kMeadow => 112,
        _kOrchard => 54,
        _ => 64,
      };
      if (((hh >> 8) & 255) >= prob) continue;
      if (kind[idx - 1] > _kOrchard ||
          kind[idx + 1] > _kOrchard ||
          kind[idx - w] > _kOrchard ||
          kind[idx - 2 * w] > _kOrchard) {
        continue;
      }

      final (dk, md, lt) = switch (k) {
        _kLawn => (_pL1, _pL3, _pL4),
        _kOrchard => (_pO0, _pO2, _pO3),
        _ => (_pG0, _pG2, _pG4),
      };

      final shape = (hh >> 16) & 3;
      if (k == _kLawn) {
        buf[idx] = dk;
        buf[idx - w] = lt;
      } else if (k == _kMeadow && shape >= 2) {
        buf[idx] = dk;
        buf[idx - w - 1] = md;
        buf[idx - w + 1] = md;
        buf[idx - 2 * w - 1] = lt;
        buf[idx - 2 * w + 1] = lt;
        if (shape == 3) {
          buf[idx - w] = lt;
        }
      } else if (shape == 0) {
        buf[idx] = dk;
        buf[idx - w - 1] = lt;
        buf[idx - w + 1] = md;
      } else if (shape == 1) {
        buf[idx] = dk;
        buf[idx - w] = md;
        buf[idx - 2 * w - 1] = lt;
        buf[idx - w + 1] = lt;
      } else {
        buf[idx] = dk;
        buf[idx - 1] = dk;
        buf[idx - w - 1] = lt;
        buf[idx - w + 1] = lt;
        buf[idx - 2 * w + 1] = lt;
      }
    }
  }

  // B. Minik çakıl taşları ve yoncalar (12×12 kayık hücre).
  const pebCell = 12;
  final pCols = w ~/ pebCell;
  final pRows = h ~/ pebCell;
  for (var cy = 0; cy < pRows; cy++) {
    for (var cx = 0; cx < pCols; cx++) {
      final hh = _hash2(cx, cy, 823);
      final x = cx * pebCell + 2 + (hh % (pebCell - 4));
      final y = cy * pebCell + 2 + ((hh >> 4) % (pebCell - 4));
      if (x < 2 || x >= w - 2 || y < 2 || y >= h - 2) continue;

      final idx = y * w + x;
      final k = kind[idx];
      if (k > _kOrchard) continue;

      final roll = (hh >> 8) & 255;
      if (roll < 20 && k != _kLawn) {
        buf[idx] = _pPebLt;
        if ((hh & 1) == 0 && kind[idx + 1] <= _kOrchard) {
          buf[idx + 1] = _pPebDk;
        }
        if (kind[idx + w] <= _kOrchard) buf[idx + w] = _pG0;
      } else if (roll < 68) {
        final cDk = k == _kOrchard ? _pO0 : (k == _kLawn ? _pL1 : _pG0);
        final cLt = k == _kOrchard ? _pO3 : (k == _kLawn ? _pL4 : _pG3);
        buf[idx] = cDk;
        if (kind[idx - 1] <= _kOrchard) buf[idx - 1] = cLt;
        if (kind[idx + 1] <= _kOrchard) buf[idx + 1] = cLt;
        if (kind[idx - w] <= _kOrchard) buf[idx - w] = cLt;
      }
    }
  }

  // C. Mevsimlik kır çiçekleri, bahar taç yaprakları ve sonbahar yaprakları (9×9 hücre).
  const flCell = 9;
  final fCols = w ~/ flCell;
  final fRows = h ~/ flCell;
  for (var cy = 0; cy < fRows; cy++) {
    for (var cx = 0; cx < fCols; cx++) {
      final hh = _hash2(cx, cy, 839);
      final x = cx * flCell + 2 + (hh % (flCell - 4));
      final y = cy * flCell + 2 + ((hh >> 4) % (flCell - 4));
      if (x < 2 || x >= w - 2 || y < 2 || y >= h - 2) continue;

      final idx = y * w + x;
      final k = kind[idx];
      if (k > _kOrchard) continue;
      if (kind[idx - 1] > _kOrchard ||
          kind[idx + 1] > _kOrchard ||
          kind[idx - w] > _kOrchard ||
          kind[idx + w] > _kOrchard) {
        continue;
      }

      final cluster = fbmA[idx];
      var chance = switch (k) {
        _kMeadow => 126,
        _kLawn => season == GardenSeason.autumn ? 30 : 16,
        _kOrchard =>
          season == GardenSeason.spring || season == GardenSeason.autumn
              ? 88
              : 26,
        _ => season == GardenSeason.spring
            ? 50
            : (season == GardenSeason.autumn ? 62 : 26),
      };
      if (cluster > 150) {
        chance = (chance * 3) >> 1;
      } else if (cluster < 95) {
        chance >>= 1;
      }
      if (((hh >> 8) & 255) >= chance) continue;

      if (season == GardenSeason.autumn) {
        final leafCol = _pAcc0 + ((hh >> 16) & 3);
        buf[idx] = leafCol;
        buf[idx + 1] = (hh & 1) == 0 ? leafCol : _pAcc5;
        if (k == _kMeadow && ((hh >> 18) & 7) == 0) {
          buf[idx] = _pAcc4;
          buf[idx + 1] = _pAcc2;
        }
      } else if (season == GardenSeason.spring) {
        final pick = (hh >> 16) & 7;
        if (pick < 3) {
          buf[idx] = pick == 0 ? _pAcc0 : (pick == 1 ? _pAcc1 : _pAcc2);
          if ((hh & 1) == 0) buf[idx + w] = _pG0;
        } else if (pick < 6) {
          if (k == _kMeadow || (hh & 1) == 0) {
            buf[idx] = _pAcc3;
            buf[idx - 1] = _pAcc2;
            buf[idx + 1] = _pAcc2;
            buf[idx - w] = _pAcc2;
            buf[idx + w] = _pG0;
          } else {
            buf[idx] = _pAcc2;
            buf[idx + w] = _pG0;
          }
        } else {
          buf[idx] = pick == 6 ? _pAcc4 : _pAcc5;
          buf[idx + w] = _pG0;
          if (k == _kMeadow) buf[idx - w] = _pAcc2;
        }
      } else {
        final pick = (hh >> 16) & 7;
        final col = switch (pick) {
          0 || 1 => _pAcc0,
          2 || 3 => _pAcc1,
          4 || 5 => _pAcc2,
          6 => _pAcc4,
          _ => k == _kMeadow ? _pAcc3 : _pAcc1,
        };
        buf[idx] = col;
        buf[idx + w] = _pG0;
        if (k == _kMeadow && pick <= 3) {
          buf[idx - 1] = pick <= 1 ? _pAcc1 : _pAcc0;
        }
      }
    }
  }
}

void _paintWinterDetails(
  Uint8List buf,
  Uint8List kind,
  Uint8List fbmA,
  Uint8List fbmB,
  int w,
  int h,
) {
  // 1. Yumuşak kavisli rüzgarlı kar izleri.
  const driftCell = 22;
  final dCols = w ~/ driftCell;
  final dRows = h ~/ driftCell;
  for (var cy = 0; cy < dRows; cy++) {
    for (var cx = 0; cx < dCols; cx++) {
      final hh = _hash2(cx, cy, 853);
      if ((hh & 3) != 0) continue;
      final x = cx * driftCell + 3 + ((hh >> 2) % (driftCell - 9));
      final y = cy * driftCell + 3 + ((hh >> 6) % (driftCell - 6));
      if (x < 3 || x >= w - 8 || y < 3 || y >= h - 3) continue;
      if (kind[y * w + x] > _kOrchard || kind[y * w + x + 4] > _kOrchard) {
        continue;
      }
      buf[y * w + x] = _pG2;
      buf[y * w + x + 1] = _pG1;
      buf[y * w + x + 2] = _pG1;
      buf[(y - 1) * w + x + 3] = _pG2;
      buf[(y - 1) * w + x + 1] = _pG4;
      buf[(y - 1) * w + x + 2] = _pG4;
    }
  }

  // 2. Çayırda kardan baş veren tek tük kuru kış otu.
  const dryCell = 14;
  final gCols = w ~/ dryCell;
  final gRows = h ~/ dryCell;
  for (var cy = 0; cy < gRows; cy++) {
    for (var cx = 0; cx < gCols; cx++) {
      final hh = _hash2(cx, cy, 859);
      if (((hh >> 8) & 7) != 0) continue;
      final x = cx * dryCell + 2 + (hh % (dryCell - 4));
      final y = cy * dryCell + 3 + ((hh >> 4) % (dryCell - 5));
      final idx = y * w + x;
      if (kind[idx] != _kMeadow) continue;
      buf[idx] = _pAcc3;
      buf[idx - w] = _pAcc2;
      if ((hh & 1) == 0 && kind[idx + 1] == _kMeadow) {
        buf[idx + 1] = _pG1;
        buf[idx - w + 1] = _pAcc3;
      }
    }
  }

  // 3. Parıltı pikselleri (gölgeli kar yamaçlarında parlayan kristaller).
  const spCell = 10;
  final sCols = w ~/ spCell;
  final sRows = h ~/ spCell;
  for (var cy = 0; cy < sRows; cy++) {
    for (var cx = 0; cx < sCols; cx++) {
      final hh = _hash2(cx, cy, 863);
      if (((hh >> 8) & 15) > 5) continue;
      final x = cx * spCell + 1 + (hh % (spCell - 2));
      final y = cy * spCell + 1 + ((hh >> 4) % (spCell - 2));
      final idx = y * w + x;
      final k = kind[idx];
      final cur = buf[idx];
      if (k <= _kField &&
          (cur == _pG1 || cur == _pG2 || cur == _pO1 || cur == _pO2)) {
        buf[idx] = _pAcc5;
      }
    }
  }
}

/// Kışın yolların karlı kısımlarında ve meydan köşelerinde birkaç çizme izi.
void _paintWinterFootprints(
  Uint8List buf,
  Uint8List kind,
  Float32List pathSd,
  int w,
  int h,
  List<GardenPath> paths,
  List<GardenZone> zones,
) {
  void stampPrint(int px, int py, bool slush) {
    if (px < 2 || px >= w - 2 || py < 2 || py >= h - 2) return;
    final idx = py * w + px;
    final cur = buf[idx];
    final isSnowy = cur == _pG3 ||
        cur == _pG4 ||
        cur == _pG2 ||
        cur == _pG1 ||
        cur == _pAcc4;
    if (!isSnowy) return;
    final col = slush ? _pAcc1 : _pAcc0;
    buf[idx] = col;
    buf[idx + 1] = col;
    buf[idx + w] = _pG1;
    if (py > 1 && buf[idx - w] != _pAcc0 && buf[idx - w] != _pAcc1) {
      buf[idx - w] = _pG4;
    }
  }

  for (var pi = 0; pi < paths.length; pi++) {
    final p = paths[pi];
    if (p.style == GardenPathStyle.stepping || p.points.length < 2) continue;
    var step = 0;
    var carry = 5.0;
    for (var i = 0; i + 1 < p.points.length; i++) {
      final a = p.points[i];
      final b = p.points[i + 1];
      final dx = (b.x - a.x).toDouble();
      final dy = (b.y - a.y).toDouble();
      final segLen = sqrt(dx * dx + dy * dy);
      if (segLen < 0.01) continue;
      final tx = dx / segLen;
      final ty = dy / segLen;
      final nx = -ty;
      final ny = tx;
      var s = carry;
      while (s <= segLen) {
        final hh = _hash1(pi * 733 + step * 29, 907);
        if ((hh & 3) != 0) {
          final side = step.isEven ? 1.5 : -1.5;
          final fx = (a.x + tx * s + nx * side).round();
          final fy = (a.y + ty * s + ny * side).round();
          stampPrint(fx, fy, p.style != GardenPathStyle.cobble);
        }
        step++;
        s += 6.2;
      }
      carry = s - segLen;
    }
  }

  // Meydanın karlı köşesinden geçen kısa, doğal çapraz ayak izi.
  for (final z in zones) {
    if (z.style != GardenZoneStyle.plaza) continue;
    final r = z.rect;
    for (var k = 0; k < 5; k++) {
      final fx = r.right - 28 + k * 4;
      final fy = r.top + 8 + k * 3 + (k.isEven ? 0 : 2);
      stampPrint(fx, fy, false);
    }
  }
}

// ── 7. Yatay şerit birleştirmeli hızlı tuval aktarımı ──

void _flushToCanvas(
  GPx px,
  Uint8List buf,
  int w,
  int h,
  int oy,
  List<Color> palette,
  int baseIdx,
) {
  px.r(0, oy, w, h, palette[baseIdx]);

  final tinted = List<Color>.generate(
    palette.length,
    (i) => px.tint(palette[i]),
    growable: false,
  );
  final canvas = px.c;

  for (var y = 0; y < h; y++) {
    final row = y * w;
    final dy = (oy + y).toDouble();
    var x = 0;
    while (x < w) {
      final c = buf[row + x];
      var end = x + 1;
      while (end < w && buf[row + end] == c) {
        end++;
      }
      if (c != baseIdx) {
        canvas.fillRect(
          Rect.fromLTWH(x.toDouble(), dy, (end - x).toDouble(), 1.0),
          tinted[c],
        );
      }
      x = end;
    }
  }
}

// ── 8. Mevsim paletleri (garden_world.dart ve paintSoilPatch ile uyumlu) ──

List<Color> _seasonPalette(GardenSeason s) => switch (s) {
      GardenSeason.spring => _kSpringPalette,
      GardenSeason.summer => _kSummerPalette,
      GardenSeason.autumn => _kAutumnPalette,
      GardenSeason.winter => _kWinterPalette,
    };

const List<Color> _kSpringPalette = [
  // Varsayılan çim (g2 = 0xFF6CBF4A garden_world.dart ile birebir)
  Color(0xFF3E842A),
  Color(0xFF53A038),
  Color(0xFF6CBF4A),
  Color(0xFF81CF5E),
  Color(0xFF98E074),
  // Biçilmiş çim (lawn)
  Color(0xFF4B9633),
  Color(0xFF62B542),
  Color(0xFF77CB54),
  Color(0xFF8CD967),
  Color(0xFFA2E87E),
  // Meyve bahçesi çimi (orchard)
  Color(0xFF2D6B24),
  Color(0xFF3D822E),
  Color(0xFF509A3A),
  Color(0xFF63AF47),
  Color(0xFF79C459),
  // Tarla toprağı (paintSoilPatch ile birebir)
  Color(0xFF3A2114),
  Color(0xFF4B2B1A),
  Color(0xFF5A3622),
  Color(0xFF6E442B),
  Color(0xFF845538),
  Color(0xFF9A6846),
  Color(0xFFB2A896),
  Color(0xFF7D7466),
  Color(0xFFC8A468),
  Color(0xFF9E784A),
  // Meydan taşı ve bordürü (plaza)
  Color(0xFFE6DEC9),
  Color(0xFFD4CBB5),
  Color(0xFFBFB59E),
  Color(0xFFC9BC9F),
  Color(0xFFADA696),
  Color(0xFF918875),
  Color(0xFF61584A),
  Color(0xFF9E9480),
  Color(0xFFE8E0CC),
  Color(0xFFC4B9A2),
  Color(0xFF837968),
  Color(0xFF4B4235),
  // Parke yolu (cobble)
  Color(0xFFEAE1CF),
  Color(0xFFD6CBB7),
  Color(0xFFBEB29C),
  Color(0xFFC9B79B),
  Color(0xFFAAA395),
  Color(0xFF8B8170),
  Color(0xFF5A5043),
  Color(0xFF453C30),
  // Çakıl yolu (gravel)
  Color(0xFFE8DDC2),
  Color(0xFFD6C7A6),
  Color(0xFFC0B08E),
  Color(0xFF9C8D6E),
  Color(0xFF70634B),
  // Toprak patika (dirt)
  Color(0xFFCD9F6E),
  Color(0xFFB78858),
  Color(0xFFA07246),
  Color(0xFF855A34),
  Color(0xFF634125),
  // Basamak taşı (stepping)
  Color(0xFFE5DDD0),
  Color(0xFFCEC5B4),
  Color(0xFFABA291),
  Color(0xFF817869),
  Color(0xFF51493E),
  // Aşınmış kenar geçişi
  Color(0xFF7A9446),
  Color(0xFF958F52),
  // Çakıl ve yosun
  Color(0xFFC7C0B0),
  Color(0xFF8A8273),
  Color(0xFF7ED15B),
  Color(0xFF56A63C),
  Color(0xFF3B7D2A),
  // İlkbahar çiçekleri ve taç yaprakları
  Color(0xFFFFB3D1),
  Color(0xFFFF87B4),
  Color(0xFFFFFFFF),
  Color(0xFFFFE27A),
  Color(0xFFC4A8FF),
  Color(0xFF94C8FF),
];

const List<Color> _kSummerPalette = [
  // Varsayılan çim (g2 = 0xFF5AAE3B garden_world.dart ile birebir)
  Color(0xFF317120),
  Color(0xFF458C2D),
  Color(0xFF5AAE3B),
  Color(0xFF6EC04E),
  Color(0xFF86D463),
  // Biçilmiş çim (lawn)
  Color(0xFF3D8228),
  Color(0xFF51A035),
  Color(0xFF66BA44),
  Color(0xFF7ACA57),
  Color(0xFF90DC6C),
  // Meyve bahçesi çimi (orchard)
  Color(0xFF245A1B),
  Color(0xFF337224),
  Color(0xFF458B30),
  Color(0xFF57A13D),
  Color(0xFF6DB74E),
  // Tarla toprağı
  Color(0xFF3A2114),
  Color(0xFF4B2B1A),
  Color(0xFF5A3622),
  Color(0xFF6E442B),
  Color(0xFF845538),
  Color(0xFF9A6846),
  Color(0xFFB2A896),
  Color(0xFF7D7466),
  Color(0xFFC8A468),
  Color(0xFF9E784A),
  // Meydan taşı ve bordürü
  Color(0xFFE6DEC9),
  Color(0xFFD4CBB5),
  Color(0xFFBFB59E),
  Color(0xFFC9BC9F),
  Color(0xFFADA696),
  Color(0xFF918875),
  Color(0xFF61584A),
  Color(0xFF9E9480),
  Color(0xFFE8E0CC),
  Color(0xFFC4B9A2),
  Color(0xFF837968),
  Color(0xFF4B4235),
  // Parke yolu
  Color(0xFFEAE1CF),
  Color(0xFFD6CBB7),
  Color(0xFFBEB29C),
  Color(0xFFC9B79B),
  Color(0xFFAAA395),
  Color(0xFF8B8170),
  Color(0xFF5A5043),
  Color(0xFF453C30),
  // Çakıl yolu
  Color(0xFFE8DDC2),
  Color(0xFFD6C7A6),
  Color(0xFFC0B08E),
  Color(0xFF9C8D6E),
  Color(0xFF70634B),
  // Toprak patika
  Color(0xFFCD9F6E),
  Color(0xFFB78858),
  Color(0xFFA07246),
  Color(0xFF855A34),
  Color(0xFF634125),
  // Basamak taşı
  Color(0xFFE5DDD0),
  Color(0xFFCEC5B4),
  Color(0xFFABA291),
  Color(0xFF817869),
  Color(0xFF51493E),
  // Aşınmış kenar geçişi
  Color(0xFF6A8A3C),
  Color(0xFF8B844A),
  // Çakıl ve yosun
  Color(0xFFC7C0B0),
  Color(0xFF8A8273),
  Color(0xFF6EC04E),
  Color(0xFF4A9834),
  Color(0xFF337322),
  // Yaz kır çiçekleri
  Color(0xFFFFE27A),
  Color(0xFFFFFFFF),
  Color(0xFF82B6FF),
  Color(0xFFE84C5A),
  Color(0xFFFFB64A),
  Color(0xFF3E8434),
];

const List<Color> _kAutumnPalette = [
  // Varsayılan çim (g2 = 0xFF9AA64A garden_world.dart ile birebir)
  Color(0xFF616D29),
  Color(0xFF7D8B3A),
  Color(0xFF9AA64A),
  Color(0xFFB0B454),
  Color(0xFFC5C266),
  // Biçilmiş çim (lawn)
  Color(0xFF6F7B30),
  Color(0xFF8B9840),
  Color(0xFFA6B050),
  Color(0xFFBABE5E),
  Color(0xFFCECA70),
  // Meyve bahçesi çimi (orchard)
  Color(0xFF4D5822),
  Color(0xFF64702D),
  Color(0xFF7E8939),
  Color(0xFF949B44),
  Color(0xFFAAA952),
  // Tarla toprağı
  Color(0xFF3A2114),
  Color(0xFF4B2B1A),
  Color(0xFF5A3622),
  Color(0xFF6E442B),
  Color(0xFF845538),
  Color(0xFF9A6846),
  Color(0xFFB2A896),
  Color(0xFF7D7466),
  Color(0xFFC8A468),
  Color(0xFF9E784A),
  // Meydan taşı ve bordürü
  Color(0xFFE6DEC9),
  Color(0xFFD4CBB5),
  Color(0xFFBFB59E),
  Color(0xFFC9BC9F),
  Color(0xFFADA696),
  Color(0xFF918875),
  Color(0xFF61584A),
  Color(0xFF9E9480),
  Color(0xFFE8E0CC),
  Color(0xFFC4B9A2),
  Color(0xFF837968),
  Color(0xFF4B4235),
  // Parke yolu
  Color(0xFFEAE1CF),
  Color(0xFFD6CBB7),
  Color(0xFFBEB29C),
  Color(0xFFC9B79B),
  Color(0xFFAAA395),
  Color(0xFF8B8170),
  Color(0xFF5A5043),
  Color(0xFF453C30),
  // Çakıl yolu
  Color(0xFFE8DDC2),
  Color(0xFFD6C7A6),
  Color(0xFFC0B08E),
  Color(0xFF9C8D6E),
  Color(0xFF70634B),
  // Toprak patika
  Color(0xFFCD9F6E),
  Color(0xFFB78858),
  Color(0xFFA07246),
  Color(0xFF855A34),
  Color(0xFF634125),
  // Basamak taşı
  Color(0xFFE5DDD0),
  Color(0xFFCEC5B4),
  Color(0xFFABA291),
  Color(0xFF817869),
  Color(0xFF51493E),
  // Aşınmış kenar geçişi
  Color(0xFF908942),
  Color(0xFF9E844A),
  // Çakıl ve yosun
  Color(0xFFC7C0B0),
  Color(0xFF8A8273),
  Color(0xFFAAB44A),
  Color(0xFF889238),
  Color(0xFF606824),
  // Sonbahar yaprakları ve aster
  Color(0xFFE08A2E),
  Color(0xFFC9452A),
  Color(0xFFF2B33A),
  Color(0xFFBD531F),
  Color(0xFF9C6CE0),
  Color(0xFF8E341A),
];

const List<Color> _kWinterPalette = [
  // Kar örtüsü (g3 = 0xFFF2F7FD garden_world.dart _snow ile birebir)
  Color(0xFFA2B6D2),
  Color(0xFFC3D3EA),
  Color(0xFFDCE7F6),
  Color(0xFFF2F7FD),
  Color(0xFFFFFFFF),
  // Biçilmiş alan karı
  Color(0xFFACBED8),
  Color(0xFFC9D8EE),
  Color(0xFFE2ECF8),
  Color(0xFFF5F9FE),
  Color(0xFFFFFFFF),
  // Meyve bahçesi (ağaç altı serin mavi kar gölgesi)
  Color(0xFF95ACC9),
  Color(0xFFB6C9E2),
  Color(0xFFD2DFEF),
  Color(0xFFEAF1FB),
  Color(0xFFF7FAFF),
  // Donmuş / erimiş toprak delikleri
  Color(0xFF3A2114),
  Color(0xFF4B2B1A),
  Color(0xFF5A3622),
  Color(0xFF6E442B),
  Color(0xFF845538),
  Color(0xFF9A6846),
  Color(0xFF9AA6B8),
  Color(0xFF6E7A8E),
  Color(0xFFB8A988),
  Color(0xFF948566),
  // Kış meydan taşı
  Color(0xFFC8D2E0),
  Color(0xFFB1BCCB),
  Color(0xFF96A2B5),
  Color(0xFFA2ABB9),
  Color(0xFF8490A4),
  Color(0xFF697488),
  Color(0xFF4B5466),
  Color(0xFF7B879B),
  Color(0xFFCFD8E6),
  Color(0xFF9AA6B8),
  Color(0xFF687387),
  Color(0xFF4A5364),
  // Kış parke yolu
  Color(0xFFC4CEDD),
  Color(0xFFAAB6C8),
  Color(0xFF8D99AD),
  Color(0xFF99A2B2),
  Color(0xFF7B879C),
  Color(0xFF5D687B),
  Color(0xFF465063),
  Color(0xFF6B7B94),
  // Kış çakıl yolu
  Color(0xFFD0DAE8),
  Color(0xFFB3BDCB),
  Color(0xFF949FAE),
  Color(0xFF727C8E),
  Color(0xFF586375),
  // Kış toprak patika (sulu kar ve donuk çamur)
  Color(0xFFB4ACB0),
  Color(0xFF968B82),
  Color(0xFF7D7066),
  Color(0xFF63564D),
  Color(0xFF4D423B),
  // Kış basamak taşı
  Color(0xFFC8D2E2),
  Color(0xFFA7B3C6),
  Color(0xFF8592A8),
  Color(0xFF626E84),
  Color(0xFF465064),
  // Aşınmış kar kenarı
  Color(0xFFBCCCE2),
  Color(0xFF99ADC9),
  // Çakıl ve kırağılı yosun
  Color(0xFF9AA6B8),
  Color(0xFF6E7A8E),
  Color(0xFF789684),
  Color(0xFF567364),
  Color(0xFF3F574C),
  // Kış detayları: ayak izi gölgesi, sulu iz, kuru ot, sulu kar, parıltı
  Color(0xFF879DBE),
  Color(0xFF6A7F9E),
  Color(0xFFB8A988),
  Color(0xFF948566),
  Color(0xFFD4E2F2),
  Color(0xFFFFFFFF),
];
