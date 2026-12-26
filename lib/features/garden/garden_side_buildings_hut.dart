// Usta kulübesinin yan (1) ve arka (2) görünümü; ön çizim
// garden_decor_obstacles.dart → paintBuilderHut (palet onunla aynıdır).

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_px.dart';
import 'garden_time.dart';

const _k = Color(0xFF2E2018);
const _woodDp = Color(0xFF4A2E1A), _woodDk = Color(0xFF6B4226);
const _wood = Color(0xFF946238), _woodLt = Color(0xFFC08A56);
const _bark = Color(0xFF7D4E30), _barkLt = Color(0xFFA36D46);
const _cut = Color(0xFFE2BE86);
const _stoneDk = Color(0xFF6E737C);
const _white = Color(0xFFFFFFFF);
const _snow = Color(0xFFF2F7FD), _snowSh = Color(0xFFC3D3EA);
const _red = Color(0xFFD9364A), _redDk = Color(0xFF9E1F2E);
const _redLt = Color(0xFFFF7A88);
const _hatY = Color(0xFFF6C628), _hatHi = Color(0xFFFFE878);
const _hatDk = Color(0xFFCC9216), _hatDp = Color(0xFF9A680E);
const _ironDk = Color(0xFF3E424C), _iron = Color(0xFF646A76);
const _ironLt = Color(0xFF9EA6B4);
const _glow = Color(0xFFFFD86A), _glowHot = Color(0xFFFFF2B0);
const _roof = Color(0xFF9C5E3A), _roofLt = Color(0xFFC28254);
const _roofDk = Color(0xFF6E3C22);

PixelCanvas paintBuilderHutSide(int dir, GardenTime t) {
  final back = dir == 2;
  final px = GPx.size(18, 20, t.soft);
  px.r(2, 18, 14, 1, _stoneDk);
  px.r(3, 18, 12, 1, _woodDp);
  final w = back ? 12 : 11;
  px.r(3, 10, w, 8, _wood);
  for (final y in const [11, 14, 16]) {
    px.r(4, y, w - 2, 1, _woodLt);
  }
  for (final y in const [12, 15, 17]) {
    px.r(4, y, w - 2, 1, _woodDk);
  }
  px.r(3, 10, 1, 8, _woodLt);
  px.r(2 + w, 10, 1, 8, _woodDk);

  void window(int x) {
    px.r(x - 1, 14, 5, 1, _woodDp);
    if (t.dark) {
      px.lit(x, 11, 3, 3, _glow);
      px.lit(x, 11, 2, 2, _glowHot);
    } else {
      px.r(x, 11, 3, 3, const Color(0xFF4B84B8));
      px.p(x, 11, const Color(0xFFA2D8F6));
      px.r(x, 13, 3, 1, const Color(0xFF356290));
    }
  }

  if (back) {
    window(5);
    // Duvara asılı testere ve dibinde kereste istifi.
    px.r(10, 11, 4, 1, _ironLt);
    px.r(10, 12, 3, 1, _iron);
    px.r(13, 11, 1, 2, _red);
    for (final (x, y, n) in const [(8, 17, 4), (9, 15, 3)]) {
      px.r(x, y, n * 2, 2, _barkLt);
      for (var i = 0; i < n; i++) {
        px.p(x + i * 2, y, _cut);
        px.p(x + i * 2 + 1, y + 1, _woodDp);
      }
    }
  } else {
    window(5);
    // Kapı sağ yüzde: yalnız kenarı ve kolu; önünde alet kutusu.
    px.r(14, 11, 1, 7, _bark);
    px.r(14, 10, 1, 1, _woodDp);
    px.p(15, 14, _hatY);
    px.r(13, 16, 4, 3, _red);
    px.r(13, 16, 4, 1, _redLt);
    px.r(13, 18, 4, 1, _redDk);
    px.p(15, 17, _hatY);
    px.r(14, 15, 2, 1, _ironDk);
    // Çekiç yakın duvara dayalı.
    px.r(10, 14, 1, 5, _woodLt);
    px.r(9, 13, 3, 1, _ironLt);
    px.p(11, 13, _ironDk);
  }

  // Sedir çatı; yanda tek yamaç, arkada kırma.
  if (back) {
    px.r(4, 6, 10, 1, _k);
    px.r(3, 7, 12, 1, _roof);
    px.r(3, 7, 4, 1, _roofLt);
    px.r(2, 8, 14, 1, _roof);
    px.r(12, 8, 4, 1, _roofDk);
    px.r(1, 9, 16, 1, _roofDk);
    for (final x in const [6, 10]) {
      px.p(x, 8, _roofDk);
    }
  } else {
    px.r(3, 6, 11, 1, _k);
    px.r(2, 7, 13, 1, _roof);
    px.r(2, 7, 5, 1, _roofLt);
    px.r(2, 8, 13, 1, _roof);
    px.r(11, 8, 4, 1, _roofDk);
    px.r(1, 9, 15, 1, _roofDk);
    for (final x in const [4, 8, 12]) {
      px.p(x, 8, _roofDk);
    }
  }

  // Baret: yanda siperi sağa uzar; arkada siper yok, ense bandı görünür.
  px.r(7, 1, 4, 1, _hatHi);
  px.p(10, 1, _hatY);
  px.r(6, 2, 6, 1, _hatY);
  px.r(6, 2, 2, 1, _hatHi);
  px.p(11, 2, _hatDk);
  px.r(5, 3, 8, 2, _hatY);
  px.r(5, 3, 2, 1, _hatHi);
  px.r(11, 3, 2, 2, _hatDk);
  if (back) {
    px.r(8, 1, 1, 4, _hatDk);
    px.r(5, 5, 8, 1, _hatDk);
    px.r(7, 4, 4, 1, _hatDp);
    px.p(12, 5, _hatDp);
  } else {
    px.r(7, 2, 4, 1, _hatHi);
    px.r(5, 4, 8, 1, _hatDk);
    px.r(4, 5, 13, 1, _hatY);
    px.r(13, 5, 3, 1, _hatHi);
    px.p(16, 5, _hatDp);
  }

  if (t.winter) {
    px.r(7, 1, 4, 1, _snow);
    px.p(8, 1, _white);
    px.p(6, 2, _snow);
    px.r(2, 8, 5, 1, _snow);
    px.r(10, 8, 4, 1, _snow);
    px.r(3, 7, 3, 1, _white);
    px.r(11, 7, 3, 1, _snowSh);
    px.r(1, 18, 3, 1, _snow);
    px.p(back ? 11 : 14, back ? 15 : 16, _snow);
  } else if (t.season == GardenSeason.autumn) {
    px.p(3, 8, const Color(0xFFD9822B));
    px.p(13, 7, const Color(0xFFB8432A));
  }
  px.outline(_k);
  return px.c;
}
