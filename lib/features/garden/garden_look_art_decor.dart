// Görünüş çizimleri (decor). Sözleşme: garden_look.dart, garden_facing.dart.
//
// Seviyeli türler (yalnız yön 0, seviye 1..5):
//   lamp, fountain, catTree, firePit, stoneLantern, birdBath
// Yalnız yan (1) ve arka (2) görünüm isteyenler (yön 0 null, seviye yoksayılır):
//   barrow, sled, picnic

import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_look.dart';
import 'garden_px.dart';
import 'garden_time.dart';

// ── Ortak palet (mevcut bahçe ressamlarıyla uyumlu) ──

const _k = Color(0xFF2E2018);
const _kIron = Color(0xFF1C1A22);

// Ahşap
const _woodHi = Color(0xFFE2B07E);
const _woodLt = Color(0xFFD19A68);
const _wood = Color(0xFFB07A4C);
const _woodDk = Color(0xFF7A4A2E);
const _woodDp = Color(0xFF5A3420);

const _bark = Color(0xFF6B4226);
const _barkDk = Color(0xFF4D2D19);

// Taş & mermer
const _stHi = Color(0xFFDFD8C8);
const _stLt = Color(0xFFC8C0B0);
const _st = Color(0xFFA59C8C);
const _stDk = Color(0xFF7D7567);
const _stDp = Color(0xFF595247);

const _stWinHi = Color(0xFFBAC4D4);
const _stWinLt = Color(0xFF98A3B6);
const _stWin = Color(0xFF788396);
const _stWinDk = Color(0xFF5A6476);
const _stWinDp = Color(0xFF3E4656);

const _marbHi = Color(0xFFFFFEFA);
const _marb = Color(0xFFF3EFE8);
const _marbMid = Color(0xFFDDD6CA);
const _marbDk = Color(0xFFB6ADA0);

// Tuğla & sedir
const _brickHi = Color(0xFFD87E64);
const _brick = Color(0xFFB45A44);
const _brickDk = Color(0xFF7E3A2A);
const _brickDp = Color(0xFF5A261A);

const _tileHi = Color(0xFFE0707A);
const _tile = Color(0xFFC9505C);
const _tileDk = Color(0xFFA53D4A);

// Demir, pirinç, altın
const _ironHi = Color(0xFF6E6C7E);
const _iron = Color(0xFF3E3C4A);
const _ironDk = Color(0xFF262430);

const _brassHi = Color(0xFFF6DC86);
const _brass = Color(0xFFC89A3A);
const _brassDk = Color(0xFF8A621E);

const _goldHi = Color(0xFFFFF5B8);
const _goldLt = Color(0xFFFFE26E);
const _gold = Color(0xFFFFC533);
const _goldDk = Color(0xFFC6841A);

// Krem, beyaz, kar, buz
const _white = Color(0xFFFFFFFF);
const _creamHi = Color(0xFFFFFCF2);
const _cream = Color(0xFFF3EBDC);
const _creamMid = Color(0xFFDCD0BC);
const _creamDk = Color(0xFFB8A994);

const _snow = Color(0xFFF2F7FD);
const _snowSh = Color(0xFFC3D3EA);
const _icicle = Color(0xFFDDEFFF);

// Su & parlayan su
const _waterHi = Color(0xFFD8F4FF);
const _waterLt = Color(0xFF84CCF0);
const _water = Color(0xFF4CA0D6);
const _waterDp = Color(0xFF1D466E);
const _iceLt = Color(0xFFDDF2FF);
const _ice = Color(0xFFAAD4EC);

const _magicWaterCore = Color(0xFFE8FFFF);
const _magicWaterHi = Color(0xFF98F6FF);
const _magicWater = Color(0xFF4CDCF2);
const _magicWaterHalo = Color(0x4C64E8FF);

// Romantik pembe, yakut, kırmızı, mevsim yaprakları
const _roseHi = Color(0xFFFFD0E2);
const _rose = Color(0xFFFF6E9C);
const _roseDk = Color(0xFFD03E6E);

const _redHi = Color(0xFFFF7A86);
const _red = Color(0xFFE23A4A);
const _redDk = Color(0xFFB02636);
const _redDp = Color(0xFF7E1A28);

const _leafHi = Color(0xFF94DC68);
const _leafLt = Color(0xFF7FD15E);
const _leaf = Color(0xFF58B14C);
const _leafDk = Color(0xFF3C8A36);
const _stem = Color(0xFF2E7A33);

const _pineLt = Color(0xFF4CA864);
const _pine = Color(0xFF2F7D4A);
const _pineDk = Color(0xFF1F5A34);

const _autHi = Color(0xFFFFD662);
const _autLt = Color(0xFFF4AE36);
const _aut = Color(0xFFE07F28);
const _autRed = Color(0xFFC43A22);

const _strawHi = Color(0xFFFFEC94);
const _strawLt = Color(0xFFF5D36C);
const _straw = Color(0xFFDDB04A);
const _strawDk = Color(0xFFB5822E);

// Işıklar, alev ve mücevher
const _glowCore = Color(0xFFFFFBE0);
const _glowHi = Color(0xFFFFE9A8);
const _glow = Color(0xFFFFC867);
const _glowWarm = Color(0xFFFF9A3C);
const _glowHalo = Color(0x48FFD870);

const _gemDayHi = Color(0xFFFFC8DC);
const _gemDay = Color(0xFFE83868);
const _gemDayDk = Color(0xFFA81C44);
const _gemLitCore = Color(0xFFFFF4FA);
const _gemLit = Color(0xFFFF6EA4);
const _gemHalo = Color(0x4CFF6E9C);

const _glassDay = Color(0xFFCFE0EA);
const _glassDayDk = Color(0xFF9AB8CA);

Color _lt(Color c, [double k = .32]) => Color.lerp(c, _white, k)!;
Color _dk(Color c, [double k = .28]) =>
    Color.lerp(c, const Color(0xFF000000), k)!;

(Color hi, Color lt, Color md, Color dk, Color dp) _stonePal(GardenTime t) =>
    t.winter
        ? (_stWinHi, _stWinLt, _stWin, _stWinDk, _stWinDp)
        : (_stHi, _stLt, _st, _stDk, _stDp);

(Color lfDk, Color lf, Color lfHi, Color flA, Color flB) _flora(GardenTime t) =>
    switch (t.season) {
      GardenSeason.spring => (_leafDk, _leaf, _leafHi, _rose, _goldLt),
      GardenSeason.summer => (_leafDk, _leaf, _leafHi, _redHi, _roseHi),
      GardenSeason.autumn => (_woodDk, _aut, _autHi, _autRed, _autHi),
      GardenSeason.winter => (_pineDk, _pine, _pineLt, _red, _redHi),
    };

void _snowCap(GPx px, int x, int y, int w) {
  if (w <= 0) return;
  px.r(x, y, w, 1, _snow);
  final litW = max(1, (w * 2) ~/ 3);
  px.r(x, y, litW, 1, _white);
  if (w >= 4) px.p(x + w - 1, y, _snowSh);
}

void _fairyLight(GPx px, int x, int y, GardenTime t,
    {bool rose = false, bool halo = true}) {
  if (t.dark) {
    if (halo) {
      final h = rose ? _gemHalo : _glowHalo;
      px.lit(x - 1, y, 1, 1, h);
      px.lit(x + 1, y, 1, 1, h);
      px.lit(x, y - 1, 1, 1, h);
      px.lit(x, y + 1, 1, 1, h);
    }
    px.lit(x, y, 1, 1, rose ? _gemLit : _glowCore);
  } else {
    px.p(x, y, rose ? _roseHi : _goldHi);
  }
}

void _gem(GPx px, int x, int y, GardenTime t, {int w = 1, int h = 1}) {
  if (t.dark) {
    px.lit(x - 1, y, 1, h, _gemHalo);
    px.lit(x + w, y, 1, h, _gemHalo);
    px.lit(x, y - 1, w, 1, _gemHalo);
    px.lit(x, y + h, w, 1, _gemHalo);
    px.lit(x, y, w, h, _gemLit);
    px.lit(x, y, 1, 1, _gemLitCore);
  } else {
    px.r(x, y, w, h, _gemDay);
    px.p(x, y, _gemDayHi);
    if (w > 1 || h > 1) px.p(x + w - 1, y + h - 1, _gemDayDk);
  }
}

void _heart3(GPx px, int cx, int topY, GardenTime t, {bool lit = false}) {
  if (lit && t.dark) {
    px.lit(cx - 1, topY, 1, 1, _gemLitCore);
    px.lit(cx + 1, topY, 1, 1, _gemLit);
    px.lit(cx - 1, topY + 1, 3, 1, _gemLit);
    px.lit(cx, topY + 1, 1, 1, _gemLitCore);
    px.lit(cx, topY + 2, 1, 1, _rose);
  } else {
    px.p(cx - 1, topY, _roseHi);
    px.p(cx + 1, topY, _red);
    px.r(cx - 1, topY + 1, 3, 1, _red);
    px.p(cx - 1, topY + 1, _rose);
    px.p(cx + 1, topY + 1, _redDk);
    px.p(cx, topY + 2, _redDk);
  }
}

void _heart5(GPx px, int cx, int topY, GardenTime t, {bool lit = false}) {
  if (lit && t.dark) {
    px.lit(cx - 1, topY, 1, 1, _gemLitCore);
    px.lit(cx + 1, topY, 1, 1, _gemLit);
    px.lit(cx - 2, topY + 1, 5, 1, _gemLit);
    px.lit(cx - 1, topY + 1, 2, 1, _gemLitCore);
    px.lit(cx - 1, topY + 2, 3, 1, _rose);
    px.lit(cx, topY + 2, 1, 1, _gemLitCore);
    px.lit(cx, topY + 3, 1, 1, _red);
  } else {
    px.p(cx - 1, topY, _roseHi);
    px.p(cx + 1, topY, _red);
    px.r(cx - 2, topY + 1, 5, 1, _red);
    px.p(cx - 2, topY + 1, _roseHi);
    px.p(cx - 1, topY + 1, _rose);
    px.p(cx + 2, topY + 1, _redDk);
    px.r(cx - 1, topY + 2, 3, 1, _red);
    px.p(cx + 1, topY + 2, _redDk);
    px.p(cx, topY + 3, _redDp);
  }
}

/// Bu dosyanın türleri için [kind]'ın [variant] varyantını [dir] (0 ön,
/// 1 sağ yan, 2 arka) yönünde, [level] (1..5) seviyesinde çizer; tam
/// `lookBox(kind, dir)` boyutunda. Bu dosyanın türü değilse null.
PixelCanvas? paintDecorLook(
    String kind, int variant, int dir, int level, GardenTime t) {
  final lv = level.clamp(1, kLookMaxLevel);
  switch (kind) {
    // ── Seviyeli türler (yalnız yön 0) ──
    case 'lamp':
      if (dir != 0) return null;
      return _paintLamp(lv, t);
    case 'fountain':
      if (dir != 0) return null;
      return _paintFountain(lv, t);
    case 'catTree':
      if (dir != 0) return null;
      return _paintCatTree(lv, t);
    case 'firePit':
      if (dir != 0) return null;
      return _paintFirePit(lv, t);
    case 'stoneLantern':
      if (dir != 0) return null;
      return _paintStoneLantern(lv, t);
    case 'birdBath':
      if (dir != 0) return null;
      return _paintBirdBath(lv, t);

    // ── Seviyesiz, yalnız yön 1 ve 2 ──
    case 'barrow':
      if (dir != 1 && dir != 2) return null;
      return _paintBarrow(dir, t);
    case 'sled':
      if (dir != 1 && dir != 2) return null;
      return _paintSled(dir, t);
    case 'picnic':
      if (dir != 1 && dir != 2) return null;
      return _paintPicnic(dir, t);

    default:
      return null;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 1. SOKAK LAMBASI (lamp) — 15×36, ax=7, ay=35
//    L1: Ahşap direkli rustik lamba (cam tam (6,12) 3×4, eski 9×28'in (3,4)'ü!)
//    L2: Taş kaideli klasik demir sokak lambası
//    L3: Çift başlıklı Viktorya sokak lambası
//    L4: Süslü üçlü fener + çiçek sepetleri
//    L5: Efsanevi altın kalpli kraliyet lambası + parlayan mücevherler
// ═══════════════════════════════════════════════════════════════════════════

PixelCanvas _paintLamp(int lv, GardenTime t) {
  final px = GPx.size(15, 36, t.soft);
  final (stHi, stLt, stMd, stDk, stDp) = _stonePal(t);
  final (lfDk, lf, lfHi, flA, flB) = _flora(t);

  void lanternGlass(int x, int y, int w, int h, {bool warmExtra = false}) {
    if (t.dark) {
      if (warmExtra) {
        px.lit(x - 1, y - 1, w + 2, h + 2, _glowHalo);
      }
      px.lit(x, y, w, h, warmExtra ? _glowHi : const Color(0xFFFFE08A));
      if (w >= 3 && h >= 2) {
        px.lit(x + 1, y + (h > 2 ? 1 : 0), w - 2, max(1, h - 2), _glowCore);
      } else {
        px.lit(x, y, 1, 1, _glowCore);
      }
    } else {
      px.r(x, y, w, h, _glassDay);
      px.p(x, y, _white);
      if (w >= 2 && h >= 2) px.p(x + w - 1, y + h - 1, _glassDayDk);
    }
  }

  switch (lv) {
    case 1:
      // Ahşap direkli sade bahçe lambası — 9×28 kutusuna sığar (x=3..11, y=8..35),
      // cam kesinlikle (6, 12) 3×4 konumunda!
      px.r(5, 33, 5, 2, _woodDk);
      px.r(5, 33, 5, 1, _wood);
      px.r(5, 33, 2, 1, _woodLt);
      px.r(6, 30, 3, 3, _wood);
      px.r(6, 30, 1, 3, _woodLt);
      px.r(8, 30, 1, 3, _woodDk);
      // Ahşap direk (y=17..29) + demir bilezikler
      px.r(7, 17, 1, 13, _wood);
      px.r(6, 25, 3, 1, _iron);
      px.p(6, 25, _ironHi);
      px.r(6, 17, 3, 1, _iron);
      // Sade demir fener başlığı (y=8..16, cam y=12..15, x=6..8)
      px.p(7, 8, _iron);
      px.r(6, 9, 3, 1, _iron);
      px.r(5, 10, 5, 1, _ironHi);
      px.r(4, 11, 7, 1, _iron);
      px.r(5, 12, 1, 4, _iron);
      px.r(9, 12, 1, 4, _iron);
      px.r(6, 12, 3, 4, _iron);
      px.r(5, 16, 5, 1, _iron);
      if (t.winter) {
        px.r(5, 10, 5, 1, _snow);
        px.r(4, 11, 7, 1, _snowSh);
        px.r(5, 33, 5, 1, _snow);
      }
      if (t.christmas) {
        px.r(6, 20, 3, 2, _pine);
        px.p(7, 20, _pineLt);
        px.r(6, 22, 3, 1, _red);
        px.p(5, 23, _red);
        px.p(9, 23, _red);
      }
      px.outline(_kIron);
      lanternGlass(6, 12, 3, 4);

    case 2:
      // Taş kaideli klasik dövme demir sokak lambası (y=5..35)
      px.r(4, 32, 7, 3, stMd);
      px.r(4, 32, 7, 1, stLt);
      px.r(4, 32, 3, 1, stHi);
      px.r(4, 34, 7, 1, stDk);
      px.r(7, 32, 1, 3, stDp);
      // Demir kaide ve yivli direk
      px.r(5, 29, 5, 3, _iron);
      px.r(5, 29, 2, 3, _ironHi);
      px.r(9, 29, 1, 3, _ironDk);
      px.r(6, 24, 3, 5, _iron);
      px.r(6, 24, 1, 5, _ironHi);
      px.r(7, 15, 1, 9, _iron);
      px.r(6, 23, 3, 1, _brass);
      px.p(6, 23, _brassHi);
      // Üst kıvrım konsolları
      px.r(5, 15, 5, 1, _iron);
      px.p(5, 16, _brass);
      px.p(9, 16, _brassDk);
      px.r(6, 16, 3, 1, _brass);
      // Geniş Viktorya fener başlığı (y=5..14)
      px.p(7, 5, _brassHi);
      px.p(7, 6, _brass);
      px.r(6, 7, 3, 1, _ironHi);
      px.r(5, 8, 5, 1, _iron);
      px.r(4, 9, 7, 1, _ironHi);
      px.r(3, 10, 9, 1, _iron);
      px.r(4, 11, 7, 3, _iron);
      px.r(5, 11, 1, 3, _ironHi);
      px.r(9, 11, 1, 3, _ironDk);
      px.r(5, 14, 5, 1, _brass);
      px.p(5, 14, _brassHi);
      if (t.winter) {
        _snowCap(px, 5, 8, 5);
        _snowCap(px, 4, 9, 7);
        _snowCap(px, 4, 32, 7);
      }
      if (t.christmas) {
        px.r(6, 19, 3, 2, _pine);
        px.p(7, 19, _pineLt);
        px.r(6, 21, 3, 1, _red);
      }
      px.outline(_kIron);
      lanternGlass(6, 11, 3, 3, warmExtra: true);
      if (t.dark) {
        px.c.glow(7.5, 13.0, 5.5, 5.5, _glow, 0.28, steps: 2);
      }

    case 3:
      // Çift başlıklı Viktorya sokak lambası — belirgin geniş T silueti (x=1..13, y=5..35)
      px.r(4, 31, 7, 4, stMd);
      px.r(4, 31, 7, 1, stLt);
      px.r(4, 31, 3, 1, stHi);
      px.r(4, 34, 7, 1, stDk);
      px.r(7, 31, 1, 4, stDp);
      // Demir gövde
      px.r(5, 28, 5, 3, _iron);
      px.r(5, 28, 2, 3, _ironHi);
      px.r(6, 22, 3, 6, _iron);
      px.r(6, 22, 1, 6, _ironHi);
      px.r(6, 22, 3, 1, _brass);
      px.p(6, 22, _brassHi);
      px.r(7, 10, 1, 12, _iron);
      // Merkez alem
      px.p(7, 5, _brassHi);
      px.r(6, 6, 3, 2, _iron);
      px.p(6, 6, _ironHi);
      px.r(6, 8, 3, 1, _brass);
      // Kıvrık çift kol (sol & sağ)
      px.r(3, 9, 9, 1, _iron);
      px.r(3, 9, 4, 1, _ironHi);
      px.p(2, 10, _iron);
      px.p(12, 10, _iron);
      // Alt süslü kıvrımlar
      px.r(5, 12, 2, 1, _brass);
      px.r(8, 12, 2, 1, _brassDk);
      px.p(4, 11, _brassHi);
      px.p(10, 11, _brass);
      // Sol fener (x=1..5, y=10..17) ve sağ fener (x=9..13, y=10..17)
      for (final fx in const [1, 9]) {
        px.r(fx + 1, 10, 3, 1, _ironHi);
        px.r(fx, 11, 5, 1, _iron);
        px.r(fx + 1, 12, 3, 4, _iron);
        px.r(fx + 1, 16, 3, 1, _brass);
        px.p(fx + 2, 17, _brassDk);
      }
      if (t.winter) {
        _snowCap(px, 2, 10, 3);
        _snowCap(px, 10, 10, 3);
        _snowCap(px, 6, 6, 3);
        _snowCap(px, 4, 31, 7);
      }
      if (t.christmas) {
        px.r(6, 17, 3, 2, _pine);
        px.p(7, 18, _red);
        px.p(6, 19, _red);
        px.p(8, 19, _red);
      }
      px.outline(_kIron);
      lanternGlass(2, 12, 3, 3, warmExtra: true);
      lanternGlass(10, 12, 3, 3, warmExtra: true);
      if (t.dark) {
        px.c.glow(3.5, 14.0, 4.5, 4.5, _glow, 0.30, steps: 2);
        px.c.glow(11.5, 14.0, 4.5, 4.5, _glow, 0.30, steps: 2);
      }

    case 4:
      // Süslü üçlü fener + asılı çiçek sepetleri (x=1..13, y=2..35)
      // Mermer ve demir kaide
      px.r(3, 31, 9, 4, _marb);
      px.r(3, 31, 9, 1, _marbHi);
      px.r(3, 34, 9, 1, _marbDk);
      px.r(4, 29, 7, 2, _iron);
      px.r(4, 29, 3, 1, _ironHi);
      px.r(5, 29, 5, 1, _brass);
      // Yivli demir & pirinç gövde
      px.r(6, 12, 3, 17, _iron);
      px.r(6, 12, 1, 17, _ironHi);
      px.r(8, 12, 1, 17, _ironDk);
      px.r(6, 24, 3, 1, _brass);
      px.r(6, 17, 3, 1, _brass);
      px.p(6, 17, _brassHi);
      // Tepe merkez fener (x=5..9, y=2..11)
      px.p(7, 2, _gemDay);
      px.r(6, 3, 3, 1, _brassHi);
      px.r(5, 4, 5, 1, _ironHi);
      px.r(4, 5, 7, 1, _iron);
      px.r(5, 6, 5, 4, _iron);
      px.r(5, 10, 5, 1, _brass);
      // Yan kıvrık kollar + iki yan fener (gövdeden belirgin ayrık siluet)
      px.r(1, 10, 13, 1, _iron);
      px.r(1, 10, 6, 1, _ironHi);
      px.p(4, 11, _brass);
      px.p(10, 11, _brassDk);
      px.p(5, 12, _brass);
      px.p(9, 12, _brassDk);
      for (final fx in const [0, 11]) {
        px.r(fx + 1, 9, 2, 1, _brassHi);
        px.r(fx, 10, 4, 1, _iron);
        px.r(fx + 1, 11, 2, 4, _iron);
        px.r(fx + 1, 15, 2, 1, _brass);
      }
      // İki yanda asılı çiçek sepeti (y=19..23)
      for (final (bx, armX) in const [(2, 4), (10, 10)]) {
        px.r(armX, 18, 2, 1, _iron);
        px.p(bx + 1, 19, _ironHi);
        px.r(bx, 21, 3, 2, _wood);
        px.p(bx, 21, _woodLt);
        px.p(bx + 2, 22, _woodDk);
        px.r(bx, 20, 3, 1, lf);
        px.p(bx, 19, flA);
        px.p(bx + 2, 19, flB);
        if (t.winter) {
          _snowCap(px, bx, 20, 3);
          px.p(bx + 1, 20, _red);
        }
      }
      if (t.winter) {
        _snowCap(px, 5, 4, 5);
        _snowCap(px, 1, 9, 2);
        _snowCap(px, 12, 9, 2);
        _snowCap(px, 3, 31, 9);
      }
      px.outline(_kIron);
      lanternGlass(6, 6, 3, 4, warmExtra: true);
      lanternGlass(1, 11, 2, 3, warmExtra: true);
      lanternGlass(12, 11, 2, 3, warmExtra: true);
      _gem(px, 7, 2, t);
      _fairyLight(px, 4, 12, t, rose: true, halo: false);
      _fairyLight(px, 10, 12, t, rose: true, halo: false);
      if (t.dark) {
        px.c.glow(7.5, 11.0, 6.5, 6.0, _glow, 0.24, steps: 2);
      }

    default:
      // Seviye 5: Efsanevi altın kalpli kraliyet lambası (TAM 15×36, x=0..14, y=0..35)
      // Mermer ve altın işlemeli görkemli kaide + yakut çerçevesi
      px.r(2, 31, 11, 4, _marb);
      px.r(2, 31, 11, 1, _gold);
      px.r(2, 31, 5, 1, _goldHi);
      px.r(2, 34, 11, 1, _marbDk);
      px.r(6, 31, 3, 3, _gold);
      px.p(6, 31, _goldHi);
      px.r(3, 28, 9, 3, _gold);
      px.r(3, 28, 4, 3, _goldLt);
      px.r(10, 28, 2, 3, _goldDk);
      px.r(5, 29, 5, 2, _marbHi);
      // Altın yivli sütun (x=6..8, y=13..28)
      px.r(6, 13, 3, 15, _gold);
      px.r(6, 13, 1, 15, _goldHi);
      px.r(8, 13, 1, 15, _goldDk);
      // Gövdeye dolanan gül sarmaşığı / pembe kurdele
      for (final (vx, vy) in const [(5, 25), (9, 23), (5, 21), (9, 19)]) {
        px.p(vx, vy, t.winter ? _pine : _rose);
        px.p(vx == 5 ? 6 : 8, vy, t.winter ? _red : _roseHi);
      }
      // Geniş kanatlı altın kollar (x=1..13)
      px.r(1, 13, 13, 1, _gold);
      px.r(1, 13, 6, 1, _goldHi);
      px.r(2, 12, 3, 1, _goldLt);
      px.r(10, 12, 3, 1, _gold);
      px.p(4, 14, _goldDk);
      px.p(5, 15, _gold);
      px.p(10, 14, _goldDk);
      px.p(9, 15, _goldDk);
      // İki yanda kristal asılı altın fenerler (x=1..4 ve x=10..13, y=14..20)
      for (final fx in const [1, 10]) {
        px.r(fx, 14, 4, 1, _goldHi);
        px.r(fx + 1, 15, 2, 4, _gold);
        px.r(fx + 1, 19, 2, 1, _goldDk);
        px.p(fx + 1, 20, _gold);
      }
      // Tepe belirgin KALP BİÇİMLİ altın taç feneri (üstte net V çentiği!)
      // Sol ve sağ kalp lobları (y=2..4)
      px.r(4, 2, 2, 1, _goldHi);
      px.r(9, 2, 2, 1, _gold);
      px.r(3, 3, 4, 1, _goldHi);
      px.r(8, 3, 4, 1, _gold);
      px.r(2, 4, 5, 1, _goldHi);
      px.r(8, 4, 5, 1, _gold);
      px.p(7, 4, _goldLt); // kalp üst çentiği
      // Kalp gövdesi ve aşağı sivrilen uç (y=5..12)
      px.r(2, 5, 11, 3, _gold);
      px.r(2, 5, 2, 3, _goldHi);
      px.r(11, 5, 2, 3, _goldDk);
      px.r(3, 8, 9, 2, _gold);
      px.r(3, 8, 2, 2, _goldLt);
      px.r(10, 8, 2, 2, _goldDk);
      px.r(4, 10, 7, 1, _gold);
      px.r(5, 11, 5, 1, _goldDk);
      px.r(6, 12, 3, 1, _gold);
      if (t.winter) {
        px.r(4, 2, 2, 1, _white);
        px.r(9, 2, 2, 1, _snow);
        _snowCap(px, 2, 31, 4);
        _snowCap(px, 9, 31, 4);
      }
      px.outline(_k);
      // Kalp fenerin içindeki parlayan kalp cam/kristal!
      _heart5(px, 7, 5, t, lit: true);
      if (t.dark) {
        px.lit(6, 6, 3, 2, _glowHi);
        px.lit(7, 6, 1, 2, _glowCore);
      }
      // Yan fener camları
      lanternGlass(2, 15, 2, 3, warmExtra: true);
      lanternGlass(11, 15, 2, 3, warmExtra: true);
      // Mücevherler (kalp çentiği + kaide)
      _gem(px, 7, 3, t);
      _gem(px, 7, 32, t);
      // İki fener arasında peri ışığı sarkıtı
      for (final (lx, ly, rose) in const [
        (4, 17, false),
        (6, 18, true),
        (8, 18, true),
        (10, 17, false),
      ]) {
        _fairyLight(px, lx, ly, t, rose: rose);
      }
      if (t.dark) {
        px.c.glow(7.5, 11.0, 6.5, 8.0, _glow, 0.22, steps: 2);
      }
  }
  return px.c;
}

// ═══════════════════════════════════════════════════════════════════════════
// 2. ÇEŞME (fountain) — 38×32, ax=19, ay=31
//    L1: Taş havuz (mevcut sprite 30×22, +4,+10 hizalı)
//    L2: İki katlı yontma taş çeşme + pirinç plakalar
//    L3: Üç katlı çeşme + kedi/melek heykeli + köşe çiçeklikleri
//    L4: Beyaz mermer çeşme + karşılıklı iki kuğu + fenerler
//    L5: Efsanevi altın kalpli çeşme + gece parlayan büyülü su
// ═══════════════════════════════════════════════════════════════════════════

PixelCanvas _paintFountain(int lv, GardenTime t) {
  final px = GPx.size(38, 32, t.soft);
  const cx = 19.0;
  final (stHi, stLt, stMd, stDk, stDp) = _stonePal(t);
  final (lfDk, lf, lfHi, flA, flB) = _flora(t);

  void waterSurface(double cy, double rx, double ry, {bool magic = false}) {
    if (t.winter && !magic) {
      px.ellipse(cx, cy, rx, ry, _ice);
      px.ellipse(cx - 1.2, cy - .3, rx * .72, ry * .68, _iceLt);
      px.line((cx - rx * .5).round(), cy.round(), (cx - rx * .2).round(),
          cy.round() + 1, _white);
      px.line((cx + rx * .2).round(), cy.round(), (cx + rx * .5).round(),
          cy.round() + 1, _white);
    } else if (magic && t.dark) {
      px.ellipse(cx, cy, rx, ry, _magicWater, glow: true);
      px.ellipse(cx - 1.0, cy - .2, rx * .72, ry * .65, _magicWaterHi,
          glow: true);
      px.ellipse(cx - 1.5, cy - .3, rx * .35, ry * .38, _magicWaterCore,
          glow: true);
    } else if (magic && t.winter) {
      px.ellipse(cx, cy, rx, ry, _iceLt);
      px.ellipse(cx - 1.0, cy - .3, rx * .65, ry * .6, _white);
    } else {
      px.ellipse(cx, cy, rx, ry, _waterDp);
      px.ellipse(cx, cy + .2, rx * .94, ry * .8, _water);
      px.ellipse(cx - 1.4, cy, rx * .66, ry * .55, _waterLt);
      px.r((cx - rx * .55).round(), cy.round(), 3, 1, _waterHi);
      px.r((cx + rx * .3).round(), cy.round(), 3, 1, _waterHi);
      if (t.season == GardenSeason.spring) {
        px.p((cx - rx * .45).round(), cy.round(), _roseHi);
        px.p((cx + rx * .4).round(), cy.round(), _rose);
      } else if (t.season == GardenSeason.autumn) {
        px.r((cx - rx * .5).round(), cy.round(), 2, 1, _aut);
        px.p((cx + rx * .45).round(), cy.round(), _autRed);
      }
    }
  }

  void drawArcJet(int topY, int botY, int spread, {bool magic = false}) {
    final cHi = magic && t.dark ? _magicWaterCore : _white;
    final cMd = magic && t.dark ? _magicWaterHi : _waterHi;
    final cLo = magic && t.dark ? _magicWater : _waterLt;
    void dot(int x, int y, Color col) =>
        (magic && t.dark) ? px.lit(x, y, 1, 1, col) : px.p(x, y, col);

    if (t.winter && !magic) {
      // Donmuş buz sarkıtları
      px.r(18, topY, 2, 2, _iceLt);
      px.p(18, topY - 1, _white);
      px.r(19 - spread, botY, 1, 3, _icicle);
      px.r(19 + spread - 1, botY, 1, 3, _iceLt);
      return;
    }
    dot(18, topY, cHi);
    dot(19, topY, cHi);
    for (var i = 1; i <= spread; i++) {
      final f = i / spread;
      final y = topY + (f * f * (botY - topY)).round();
      dot(18 - i, y, i == 1 ? cHi : (i < spread ? cMd : cLo));
      dot(19 + i, y, i == 1 ? cMd : cLo);
    }
  }

  switch (lv) {
    case 1:
      // Mevcut 30×22 taş çeşme (+4, +10 hizalı)
      px.ellipse(cx, 29.0, 12.2, 2.2, stDk);
      px.r(7, 24, 24, 6, stMd);
      px.r(7, 24, 8, 6, stLt);
      px.r(7, 24, 3, 5, stHi);
      px.r(23, 24, 8, 6, stDk);
      px.r(28, 25, 3, 5, stDp);
      px.r(8, 29, 22, 2, stDk);
      px.r(8, 29, 8, 1, stLt);
      px.r(10, 30, 18, 1, stDp);
      px.r(7, 26, 24, 1, stDp);
      for (final jx in const [11, 17, 23, 27]) {
        px.r(jx, 24, 1, 2, stDp);
      }
      for (final jx in const [9, 14, 20, 26]) {
        px.r(jx, 27, 1, 2, stDp);
      }
      px.ellipse(cx, 23.0, 13.0, 3.0, stDk);
      px.ellipse(cx - 0.4, 22.5, 12.6, 2.6, stLt);
      px.ellipse(cx - 2.0, 21.8, 7.0, 1.3, stHi);
      waterSurface(22.8, 10.4, 1.9);
      // Orta sütun ve tek çanak
      px.r(17, 18, 4, 6, stMd);
      px.r(17, 18, 1, 6, stHi);
      px.r(20, 18, 1, 6, stDp);
      px.r(14, 18, 10, 1, stDp);
      px.r(13, 17, 12, 1, stMd);
      px.r(13, 17, 4, 1, stLt);
      px.r(21, 17, 4, 1, stDk);
      px.r(13, 16, 12, 1, stHi);
      px.r(15, 16, 8, 1, t.winter ? _iceLt : _waterLt);
      px.r(18, 13, 2, 4, stLt);
      px.p(18, 13, stHi);
      if (t.winter) {
        _snowCap(px, 7, 21, 5);
        _snowCap(px, 26, 21, 5);
        _snowCap(px, 13, 15, 4);
        _snowCap(px, 21, 15, 4);
      }
      if (t.christmas) {
        for (var x = 10; x <= 27; x++) {
          final sag = (x >= 15 && x <= 22) ? 1 : 0;
          px.p(x, 25 + sag, x.isEven ? _pine : _pineDk);
        }
        px.r(18, 26, 2, 2, _red);
      }
      px.outline(_k);
      if (t.winter) {
        px.r(14, 18, 1, 4, _icicle);
        px.r(23, 18, 1, 4, _iceLt);
        px.r(18, 11, 2, 2, _iceLt);
      } else {
        drawArcJet(11, 16, 4);
        px.r(13, 17, 1, 6, _waterLt);
        px.r(24, 17, 1, 6, _water);
        px.r(12, 23, 3, 1, _white);
        px.r(23, 23, 3, 1, _waterHi);
      }

    case 2:
      // İki katlı yontma taş çeşme + pirinç rozetler (x=4..33, y=7..31)
      px.r(5, 29, 28, 2, stDk);
      px.r(5, 29, 10, 1, stLt);
      px.r(6, 23, 26, 6, stMd);
      px.r(6, 23, 8, 6, stLt);
      px.r(6, 23, 3, 5, stHi);
      px.r(24, 23, 8, 6, stDk);
      px.r(6, 26, 26, 1, stDp);
      // Pirinç ön rozetler
      for (final bx in const [11, 18, 25]) {
        px.r(bx, 25, 2, 2, _brass);
        px.p(bx, 25, _brassHi);
      }
      px.ellipse(cx, 22.5, 13.8, 3.0, stDk);
      px.ellipse(cx - 0.3, 22.0, 13.4, 2.6, stLt);
      px.ellipse(cx - 2.0, 21.4, 7.5, 1.3, stHi);
      waterSurface(22.2, 11.2, 1.9);
      // Alt sütun + geniş 1. kat çanak (y=15..18)
      px.r(16, 17, 6, 6, stMd);
      px.r(16, 17, 2, 6, stHi);
      px.r(20, 17, 2, 6, stDk);
      px.r(11, 16, 16, 2, stMd);
      px.r(11, 16, 6, 1, stHi);
      px.r(12, 18, 14, 1, stDp);
      px.r(13, 16, 12, 1, t.winter ? _iceLt : _waterLt);
      // Üst sütun + 2. kat çanak (y=10..12)
      px.r(17, 12, 4, 4, stLt);
      px.p(17, 12, stHi);
      px.r(14, 10, 10, 2, stLt);
      px.r(14, 10, 4, 1, stHi);
      px.r(15, 12, 8, 1, stDk);
      px.r(16, 10, 6, 1, t.winter ? _iceLt : _waterHi);
      // Tepe pirinç fıskiye
      px.r(18, 7, 2, 3, _brass);
      px.p(18, 7, _brassHi);
      if (t.winter) {
        _snowCap(px, 6, 20, 6);
        _snowCap(px, 26, 20, 6);
        _snowCap(px, 11, 15, 5);
        _snowCap(px, 22, 15, 5);
        _snowCap(px, 14, 9, 4);
      }
      px.outline(_k);
      if (t.winter) {
        for (final ix in const [12, 16, 21, 25]) {
          px.r(ix, 18, 1, 3, _icicle);
        }
        px.r(15, 12, 1, 3, _iceLt);
        px.r(22, 12, 1, 3, _icicle);
      } else {
        drawArcJet(6, 10, 4);
        px.r(14, 11, 1, 5, _waterHi);
        px.r(23, 11, 1, 5, _waterLt);
        px.r(11, 17, 1, 6, _waterLt);
        px.r(26, 17, 1, 6, _water);
        px.r(10, 22, 3, 1, _white);
        px.r(25, 22, 3, 1, _waterHi);
      }

    case 3:
      // Üç katlı çeşme + tepe kedi heykeli + yan çiçeklikler (x=2..35, y=4..31)
      px.r(4, 29, 30, 2, _brickDk);
      px.r(5, 23, 28, 6, stLt);
      px.r(5, 23, 9, 6, stHi);
      px.r(25, 23, 8, 6, stDk);
      px.r(5, 27, 28, 2, _brick);
      px.r(5, 27, 10, 1, _brickHi);
      // Sol ve sağ küçük taş çiçeklikler
      for (final fx in const [2, 32]) {
        px.r(fx, 27, 4, 3, _brick);
        px.r(fx, 27, 4, 1, _brickHi);
        px.r(fx, 26, 4, 1, lf);
        px.p(fx + 1, 25, flA);
        px.p(fx + 2, 25, flB);
        if (t.winter) _snowCap(px, fx, 26, 4);
      }
      px.ellipse(cx, 22.4, 14.2, 3.0, stDk);
      px.ellipse(cx - 0.3, 21.8, 13.8, 2.5, _cream);
      px.ellipse(cx - 2.0, 21.2, 8.0, 1.3, _creamHi);
      waterSurface(22.0, 11.6, 1.8);
      // 3 katlı çanaklar
      px.r(16, 18, 6, 5, _creamMid);
      px.r(16, 18, 2, 5, _creamHi);
      px.r(10, 16, 18, 2, _cream);
      px.r(10, 16, 6, 1, _creamHi);
      px.r(11, 18, 16, 1, stDk);
      px.r(12, 16, 14, 1, t.winter ? _iceLt : _waterLt);

      px.r(17, 13, 4, 3, _creamMid);
      px.r(13, 11, 12, 2, _cream);
      px.r(13, 11, 5, 1, _creamHi);
      px.r(14, 13, 10, 1, stDk);
      px.r(15, 11, 8, 1, t.winter ? _iceLt : _waterHi);

      // Tepe taş kedi heykeli (y=5..10)
      px.r(17, 8, 4, 3, stLt);
      px.r(17, 8, 2, 3, stHi);
      px.r(17, 6, 4, 2, stHi);
      px.p(17, 5, stHi);
      px.p(20, 5, stLt);
      px.p(18, 7, stDp);
      px.p(19, 7, stDp);
      if (t.winter) {
        _snowCap(px, 6, 20, 6);
        _snowCap(px, 26, 20, 6);
        _snowCap(px, 10, 15, 4);
        _snowCap(px, 24, 15, 4);
        // Kedi kulakları kar altında da seçilsin!
        px.p(17, 5, _white);
        px.p(20, 5, _snow);
      }
      px.outline(_k);
      if (t.winter) {
        for (final ix in const [11, 14, 23, 26]) {
          px.r(ix, 18, 1, 3, _icicle);
        }
        px.r(14, 13, 1, 2, _iceLt);
        px.r(23, 13, 1, 2, _iceLt);
      } else {
        drawArcJet(6, 11, 5);
        px.r(13, 12, 1, 4, _waterHi);
        px.r(24, 12, 1, 4, _waterLt);
        px.r(10, 17, 1, 5, _waterLt);
        px.r(27, 17, 1, 5, _water);
        px.r(9, 22, 3, 1, _white);
        px.r(26, 22, 3, 1, _waterHi);
      }

    case 4:
      // Beyaz mermer çeşme + karşılıklı iki kuğu + köşe fenerleri (x=1..36, y=2..31)
      px.r(3, 28, 32, 3, _marbDk);
      px.r(3, 28, 12, 2, _marb);
      px.r(4, 23, 30, 6, _marb);
      px.r(4, 23, 10, 6, _marbHi);
      px.r(25, 23, 9, 6, _marbMid);
      // Pembe mermer paneller
      px.r(9, 25, 4, 2, _rose);
      px.r(17, 25, 4, 2, _rose);
      px.r(25, 25, 4, 2, _roseDk);
      px.p(9, 25, _roseHi);
      px.p(17, 25, _roseHi);
      px.ellipse(cx, 22.0, 15.2, 3.1, _marbDk);
      px.ellipse(cx - 0.3, 21.4, 14.8, 2.6, _marbHi);
      waterSurface(21.6, 12.6, 1.9);
      // Merkez mermer sütun + gül çanağı
      px.r(16, 15, 6, 7, _marb);
      px.r(16, 15, 2, 7, _marbHi);
      px.r(20, 15, 2, 7, _marbDk);
      px.r(12, 13, 14, 2, _marbHi);
      px.r(13, 15, 12, 1, _marbDk);
      px.r(14, 13, 10, 1, t.winter ? _iceLt : _waterLt);
      px.r(17, 8, 4, 5, _marbHi);
      px.r(15, 7, 8, 2, _marb);
      px.r(15, 7, 4, 1, _marbHi);
      px.r(18, 4, 2, 3, _rose);
      px.p(18, 4, _roseHi);
      // Karşılıklı İKİ MERMER KUĞU (belirgin S-boyun, kanat gölgesi, göz, turuncu gaga!)
      // Sol kuğu (sağa bakar, x=4..11, y=13..21)
      px.ellipse(7.0, 19.2, 3.0, 1.8, _marbHi);
      px.r(5, 19, 4, 1, _marbDk); // kanat kıvrımı gölgesi
      px.r(5, 18, 3, 1, _marbMid);
      px.r(8, 14, 2, 5, _marbHi);
      px.r(9, 15, 1, 3, _marbMid);
      px.r(9, 13, 2, 2, _marbHi);
      px.p(10, 13, _k); // minik göz
      px.p(11, 14, _aut); // turuncu-altın gaga
      // Sağ kuğu (sola bakar, x=26..33, y=13..21)
      px.ellipse(31.0, 19.2, 3.0, 1.8, _marb);
      px.r(29, 19, 4, 1, _marbDk);
      px.r(30, 18, 3, 1, _marbMid);
      px.r(28, 14, 2, 5, _marb);
      px.r(28, 15, 1, 3, _marbMid);
      px.r(27, 13, 2, 2, _marbHi);
      px.p(27, 13, _k); // minik göz
      px.p(26, 14, _aut); // turuncu-altın gaga
      // Sol ve sağ küçük mermer köşe fenerleri (x=1..3 ve x=34..36)
      for (final lx in const [1, 34]) {
        px.r(lx, 22, 3, 7, _marbMid);
        px.r(lx, 22, 1, 7, _marbHi);
        px.r(lx, 18, 3, 4, _iron);
        px.p(lx + 1, 17, _brassHi);
      }
      if (t.winter) {
        _snowCap(px, 4, 19, 4);
        _snowCap(px, 30, 19, 4);
        _snowCap(px, 12, 12, 4);
        _snowCap(px, 22, 12, 4);
      }
      px.outline(_k);
      // Köşe fener ışıkları
      for (final lx in const [2, 35]) {
        if (t.dark) {
          px.lit(lx - 1, 19, 3, 2, _glowHalo);
          px.lit(lx, 19, 1, 2, _glowCore);
        } else {
          px.r(lx, 19, 1, 2, _glassDay);
        }
      }
      if (t.winter) {
        px.r(13, 15, 1, 4, _icicle);
        px.r(24, 15, 1, 4, _iceLt);
        px.r(18, 2, 2, 2, _iceLt);
      } else {
        // Tepeden ve kuğuların gagalarından su kemerleri!
        drawArcJet(2, 7, 4);
        px.line(12, 15, 14, 18, _waterHi);
        px.line(25, 15, 23, 18, _waterLt);
        px.r(12, 14, 1, 6, _waterHi);
        px.r(25, 14, 1, 6, _waterLt);
        px.r(11, 21, 3, 1, _white);
        px.r(24, 21, 3, 1, _waterHi);
      }

    default:
      // Seviye 5: Efsanevi ALTIN KALP ÇEŞMESİ + gece parlayan büyülü su (TAM 38×32)
      // Mermer ve altın basamaklı büyük havuz
      px.r(2, 29, 34, 2, _goldDk);
      px.r(2, 29, 14, 1, _gold);
      px.r(3, 22, 32, 7, _marb);
      px.r(3, 22, 11, 7, _marbHi);
      px.r(25, 22, 10, 7, _marbMid);
      // Altın friz ve pilasterler
      px.r(3, 23, 32, 1, _gold);
      px.r(3, 23, 14, 1, _goldHi);
      px.r(3, 28, 32, 1, _goldDk);
      for (final pxX in const [7, 13, 24, 30]) {
        px.r(pxX, 24, 2, 4, _gold);
        px.p(pxX, 24, _goldHi);
      }
      // Geniş altın kenarlı havuz
      px.ellipse(cx, 21.8, 16.4, 3.3, _goldDk);
      px.ellipse(cx - 0.3, 21.2, 16.0, 2.8, _gold);
      px.ellipse(cx - 2.5, 20.5, 9.0, 1.4, _goldHi);
      waterSurface(21.4, 13.6, 2.1, magic: true);
      // İki yan altın meşale-sütun (x=1..3 ve x=34..36, y=15..24)
      for (final lx in const [1, 34]) {
        px.r(lx, 20, 3, 7, _gold);
        px.r(lx, 20, 1, 7, _goldHi);
        px.r(lx, 17, 3, 3, _goldLt);
        px.p(lx + 1, 16, _goldHi);
      }
      // İki yan altın kuğu / kanatlı fıskiye (x=5..10 ve x=27..32)
      px.ellipse(7.5, 19.0, 2.5, 1.5, _goldLt);
      px.r(8, 15, 2, 4, _gold);
      px.p(9, 14, _goldHi);
      px.p(10, 14, _gold);
      px.ellipse(30.5, 19.0, 2.5, 1.5, _gold);
      px.r(28, 15, 2, 4, _goldDk);
      px.p(28, 14, _goldLt);
      px.p(27, 14, _gold);
      // Orta altın kadeh çanak (y=12..19)
      px.r(16, 15, 6, 6, _gold);
      px.r(16, 15, 2, 6, _goldHi);
      px.r(20, 15, 2, 6, _goldDk);
      px.r(12, 13, 14, 2, _goldLt);
      px.r(12, 13, 6, 1, _goldHi);
      px.r(13, 15, 12, 1, _goldDk);
      px.r(14, 13, 10, 1,
          t.dark ? _magicWaterHi : (t.winter ? _iceLt : _waterHi));
      // Üstte görkemli ALTIN KALP KEMERİ (x=12..25, y=1..12)
      for (var y = 2; y <= 11; y++) {
        for (var x = 12; x <= 25; x++) {
          final u = (x + .5 - cx) / 6.2;
          final v = -(y - 6.8) / 4.8;
          final q = u * u + v * v - 1;
          final hOut = q * q * q - u * u * v * v * v;
          final ui = (x + .5 - cx) / 3.8;
          final vi = -(y - 6.6) / 3.0;
          final qi = ui * ui + vi * vi - 1;
          final hIn = qi * qi * qi - ui * ui * vi * vi * vi;
          if (hOut <= 0 && hIn > 0) {
            px.p(x, y, x < 17 ? _goldHi : (x > 21 ? _goldDk : _gold));
          }
        }
      }
      // Tepe taç ucu
      px.r(18, 1, 2, 2, _goldHi);
      if (t.winter) {
        _snowCap(px, 3, 20, 4);
        _snowCap(px, 31, 20, 4);
      }
      px.outline(_k);
      // Kalp kemerinin ortasında parlayan yakut kalp mücevheri!
      _heart3(px, 19, 5, t, lit: true);
      // Havuz ön ortasında parlayan yakut taş + yan meşale ışıkları
      _gem(px, 18, 25, t, w: 2, h: 2);
      _fairyLight(px, 2, 17, t, rose: false);
      _fairyLight(px, 35, 17, t, rose: false);
      _fairyLight(px, 13, 3, t, rose: true, halo: false);
      _fairyLight(px, 24, 3, t, rose: true, halo: false);
      // Akan büyülü su kemerleri (gece lit ile ışıldar!)
      drawArcJet(9, 13, 5, magic: true);
      final streamC = t.dark ? _magicWaterHi : (t.winter ? _icicle : _waterHi);
      final streamC2 = t.dark ? _magicWater : (t.winter ? _iceLt : _waterLt);
      void sRect(int x, int y, int w, int h, Color c) =>
          t.dark ? px.lit(x, y, w, h, c) : px.r(x, y, w, h, c);
      sRect(12, 14, 1, 7, streamC);
      sRect(25, 14, 1, 7, streamC2);
      sRect(10, 15, 2, 5, streamC2);
      sRect(26, 15, 2, 5, streamC);
      if (t.dark) {
        px.lit(8, 20, 22, 3, _magicWaterHalo);
        px.lit(11, 21, 4, 1, _magicWaterCore);
        px.lit(23, 21, 4, 1, _magicWaterCore);
        px.c.glow(cx, 20.5, 15.0, 6.5, _magicWater, 0.28, steps: 2);
      }
  }
  return px.c;
}

// ═══════════════════════════════════════════════════════════════════════════
// 3. TIRMALAMA AĞACI (catTree) — 26×42, ax=13, ay=41
//    L1: Tek direkli tırmalama ağacı (mevcut 20×34, +3,+8 hizalı)
//    L2: Çift direkli + tırmalama rampalı + kedi kulaklı üst hamak
//    L3: Çok katlı kedi kulesi + alt mağara + kiremitli çatı kulübe
//    L4: Viktorya kedi konağı + balkon + ikiz kuleler + fener
//    L5: Efsanevi KEDİ ŞATOSU (üç kuleli, altın taçlı, peri ışıklı!)
// ═══════════════════════════════════════════════════════════════════════════

PixelCanvas _paintCatTree(int lv, GardenTime t) {
  final px = GPx.size(26, 42, t.soft);
  final carpet = switch (t.season) {
    GardenSeason.spring => const Color(0xFF8CC08A),
    GardenSeason.summer => const Color(0xFF6FA8DC),
    GardenSeason.autumn => const Color(0xFFC9783A),
    GardenSeason.winter => const Color(0xFFB84A5A),
  };
  const rope = Color(0xFFC8A46A), ropeDk = Color(0xFFA07E48);
  const darkHole = Color(0xFF3A2A3E), holeHi = Color(0xFF5A4A5E);

  void sisalPost(int x, int y, int w, int h) {
    px.r(x, y, w, h, rope);
    for (var yy = y + 1; yy < y + h; yy += 2) {
      px.r(x, yy, w, 1, ropeDk);
    }
    px.r(x + w - 1, y, 1, h, ropeDk);
  }

  switch (lv) {
    case 1:
      // Mevcut 20×34 tırmalama ağacı (+3, +8 hizalı)
      px.r(5, 37, 16, 4, carpet);
      px.r(5, 37, 16, 1, _lt(carpet));
      px.r(5, 40, 16, 1, _dk(carpet));
      sisalPost(11, 19, 4, 18);
      // Orta raf + sallanan oyuncak
      px.r(4, 25, 9, 3, carpet);
      px.r(4, 25, 9, 1, _lt(carpet));
      px.r(4, 27, 9, 1, _dk(carpet));
      px.r(6, 28, 1, 3, _woodDk);
      px.ellipse(6.5, 32, 1.5, 1.2, _rose);
      px.p(6, 31, _roseHi);
      // Üst yuva
      px.r(8, 12, 11, 8, carpet);
      px.r(8, 12, 11, 1, _lt(carpet));
      px.r(18, 13, 1, 7, _dk(carpet));
      px.ellipse(13.5, 16.5, 2.5, 2.0, darkHole);
      px.p(12, 15, holeHi);
      if (t.winter) {
        _snowCap(px, 8, 11, 11);
        _snowCap(px, 4, 24, 9);
        px.r(5, 36, 5, 1, _snow);
        if (t.christmas) {
          px.r(12, 13, 3, 1, _red);
          px.p(13, 14, _red);
          px.p(13, 13, _glow);
        }
      } else if (t.season == GardenSeason.autumn) {
        px.p(10, 11, _aut);
        px.p(11, 11, _autRed);
        px.p(17, 36, _autHi);
      } else if (t.season == GardenSeason.spring) {
        px.p(17, 11, _rose);
        px.p(16, 11, _leafLt);
      }
      px.outline(_k);

    case 2:
      // Çift direkli + tırmalama rampalı + kedi kulaklı üst yatak (x=2..23, y=6..41)
      px.r(3, 37, 20, 4, _wood);
      px.r(3, 37, 20, 1, _woodLt);
      px.r(4, 37, 18, 2, carpet);
      px.r(4, 37, 18, 1, _lt(carpet));
      px.r(3, 40, 20, 1, _woodDk);
      // İki sisal direk
      sisalPost(7, 22, 3, 15);
      sisalPost(16, 14, 3, 23);
      // Sağ tırmalama rampası (y=29..37)
      for (var i = 0; i < 8; i++) {
        px.r(17 + i ~/ 2, 29 + i, 3, 1, i.isEven ? rope : ropeDk);
      }
      // Sağ orta raf
      px.r(14, 26, 9, 3, carpet);
      px.r(14, 26, 9, 1, _lt(carpet));
      px.r(14, 28, 9, 1, _dk(carpet));
      // Sol orta kedi evi (x=3..12, y=16..24)
      px.r(3, 16, 10, 8, carpet);
      px.r(3, 16, 10, 1, _lt(carpet));
      px.r(12, 17, 1, 7, _dk(carpet));
      px.ellipse(8.0, 20.5, 2.3, 2.2, darkHole);
      px.p(7, 19, holeHi);
      // Sarkan zil/oyuncak
      px.r(5, 24, 1, 3, _woodDk);
      px.r(4, 27, 2, 2, _gold);
      px.p(4, 27, _goldHi);
      // Üst kedi kulaklı gözetleme yatağı (x=11..22, y=8..14)
      px.r(11, 10, 12, 4, carpet);
      px.r(11, 13, 12, 1, _dk(carpet));
      px.r(12, 10, 10, 2, _creamHi);
      // Kedi kulakları
      px.r(12, 8, 3, 2, carpet);
      px.p(13, 7, _lt(carpet));
      px.p(13, 9, _rose);
      px.r(19, 8, 3, 2, carpet);
      px.p(20, 7, _lt(carpet));
      px.p(20, 9, _rose);
      if (t.winter) {
        _snowCap(px, 3, 15, 10);
        _snowCap(px, 14, 25, 9);
        px.r(14, 10, 6, 1, _snow);
      }
      px.outline(_k);

    case 3:
      // Çok katlı kedi kulesi + alt mağara + kiremit çatılı üst kulübe (x=1..24, y=4..41)
      px.r(2, 37, 22, 4, _wood);
      px.r(2, 37, 22, 1, _woodHi);
      px.r(2, 40, 22, 1, _woodDk);
      // Zemin kat sol kedi mağarası (x=3..12, y=29..37)
      px.r(3, 29, 10, 8, _cream);
      px.r(3, 29, 10, 1, _creamHi);
      px.r(12, 30, 1, 7, _creamDk);
      px.ellipse(8.0, 34.0, 2.8, 3.0, darkHole);
      px.r(6, 35, 4, 2, _rose);
      px.r(6, 35, 4, 1, _roseHi);
      // Direkler
      sisalPost(14, 18, 3, 19);
      sisalPost(6, 21, 3, 8);
      sisalPost(19, 27, 3, 10);
      // Sağ orta balkon
      px.r(15, 25, 9, 3, carpet);
      px.r(15, 25, 9, 1, _lt(carpet));
      px.r(15, 27, 9, 1, _dk(carpet));
      px.r(22, 28, 1, 3, _woodDk);
      px.ellipse(22.5, 32, 1.5, 1.2, _rose);
      // Sol üst balkon + kedi nanesi saksısı
      px.r(2, 19, 10, 3, carpet);
      px.r(2, 19, 10, 1, _lt(carpet));
      px.r(3, 17, 3, 2, _brick);
      px.r(3, 16, 3, 1, t.winter ? _pine : _leaf);
      px.p(4, 15, t.winter ? _red : _leafHi);
      // Üst kiremit çatılı kedi kulübesi (x=10..22, y=5..18)
      px.r(11, 10, 11, 8, _cream);
      px.r(11, 10, 2, 8, _creamHi);
      px.r(21, 10, 1, 8, _creamDk);
      px.ellipse(16.5, 14.5, 2.5, 2.5, darkHole);
      px.p(15, 13, holeHi);
      // Kiremit üçgen çatı
      for (var y = 5; y <= 10; y++) {
        final half = 1 + (y - 5) * 1.2;
        final x0 = (16.5 - half).round();
        final x1 = (16.5 + half).round();
        px.r(x0, y, x1 - x0 + 1, 1, y.isEven ? _tileDk : _tile);
        px.p(x0, y, _tileHi);
        if (t.winter && y <= 8) px.r(x0, y, x1 - x0 + 1, 1, _snow);
      }
      if (t.winter) {
        _snowCap(px, 2, 18, 9);
        _snowCap(px, 15, 24, 9);
      }
      px.outline(_k);

    case 4:
      // Viktorya kedi konağı — ikiz kuleli, kadife pembe + krem, asılı fener (x=1..24, y=2..41)
      px.r(2, 37, 22, 4, _marb);
      px.r(2, 37, 22, 1, _marbHi);
      px.r(2, 40, 22, 1, _marbDk);
      // Çift zemin kemerli yuva + ortada ahşap sütun & süpürgelik (x=3..22, y=27..37)
      px.r(3, 27, 20, 10, _cream);
      px.r(3, 27, 2, 10, _creamHi);
      px.r(21, 27, 2, 10, _creamDk);
      px.r(12, 27, 2, 10, _wood); // orta ahşap sütun (iki yuvayı net ayırır!)
      px.r(12, 27, 1, 10, _woodLt);
      px.r(3, 36, 20, 1, _woodDk);
      for (final hx in const [7.5, 18.5]) {
        final ix = hx.floor();
        px.r(ix - 2, 30, 5, 7, _woodDk); // kemer çerçevesi
        px.ellipse(hx, 32.5, 2.2, 2.8, darkHole);
        px.r(ix - 1, 32, 3, 5, darkHole);
        px.r(ix - 1, 35, 3, 2, _rose);
        px.r(ix - 1, 35, 3, 1, _roseHi);
      }
      // Geniş orta veranda + korkuluk (x=1..24, y=23..27)
      px.r(1, 25, 24, 2, _wood);
      px.r(1, 25, 24, 1, _woodHi);
      px.r(2, 23, 22, 1, _creamHi);
      for (var x = 2; x <= 23; x += 3) {
        px.r(x, 23, 1, 2, _creamMid);
      }
      // Sol küçük kule + konik çatı (x=2..9, y=8..23)
      sisalPost(4, 16, 3, 7);
      px.r(2, 13, 7, 5, _cream);
      px.r(2, 13, 2, 5, _creamHi);
      px.r(4, 14, 3, 3, darkHole);
      for (var y = 8; y <= 13; y++) {
        final w = 1 + (y - 8) * 2;
        px.r(5 - w ~/ 2, y, w, 1, y.isEven ? _tileDk : _tile);
        if (t.winter && y <= 11) px.r(5 - w ~/ 2, y, w, 1, _snow);
      }
      // Sağ ana Viktorya süiti (x=11..23, y=3..23)
      sisalPost(12, 17, 3, 6);
      sisalPost(19, 17, 3, 6);
      px.r(11, 10, 12, 8, _cream);
      px.r(11, 10, 2, 8, _creamHi);
      px.r(22, 10, 1, 8, _creamDk);
      // Kalp kapı
      px.r(15, 13, 4, 4, darkHole);
      px.p(15, 12, darkHole);
      px.p(18, 12, darkHole);
      px.r(15, 16, 4, 2, _rose);
      // Beşik çatı + pirinç alem
      for (var y = 4; y <= 10; y++) {
        final half = 1 + (y - 4) * 1.1;
        final x0 = (17.0 - half).round();
        final x1 = (17.0 + half).round();
        px.r(x0, y, x1 - x0 + 1, 1, y.isEven ? _tileDk : _tile);
        px.p(x0, y, _tileHi);
        if (t.winter && y <= 8) px.r(x0, y, x1 - x0 + 1, 1, _snow);
      }
      px.p(17, 2, _brassHi);
      px.p(17, 3, _brass);
      // Asılı minik fener (x=9, y=19..21)
      px.r(9, 18, 1, 3, _iron);
      if (t.winter) {
        _snowCap(px, 2, 22, 5);
      }
      px.outline(_k);
      if (t.dark) {
        px.lit(8, 19, 3, 2, _glowHalo);
        px.lit(9, 19, 1, 2, _glowCore);
      } else {
        px.p(9, 19, _goldHi);
      }

    default:
      // Seviye 5: Efsanevi KRALİYET KEDİ ŞATOSU (TAM 26×42, x=0..25, y=0..41)
      // Taş ve altın temelli kale tabanı + kırmızı halı merdiven
      px.r(1, 37, 24, 4, _marb);
      px.r(1, 37, 24, 1, _gold);
      px.r(1, 37, 10, 1, _goldHi);
      px.r(1, 40, 24, 1, _marbDk);
      // Ana kale gövdesi (x=2..23, y=24..37)
      px.r(2, 24, 22, 13, _marb);
      px.r(2, 24, 4, 13, _marbHi);
      px.r(21, 24, 3, 13, _marbDk);
      // Büyük kemerli kale kapısı + kırmızı halı
      px.ellipse(13.0, 32.0, 3.6, 4.0, darkHole);
      px.r(10, 32, 6, 5, darkHole);
      px.r(10, 36, 6, 4, _red);
      px.r(11, 36, 4, 4, _rose);
      px.r(10, 36, 1, 4, _gold);
      px.r(15, 36, 1, 4, _gold);
      // İki yan şato kulesi (sol x=1..6, sağ x=19..24, y=12..37)
      for (final tx in const [1, 19]) {
        px.r(tx, 14, 6, 23, _marb);
        px.r(tx, 14, 2, 23, _marbHi);
        px.r(tx + 5, 14, 1, 23, _marbDk);
        // Sisal tırmalama paneli
        sisalPost(tx + 2, 27, 2, 9);
        // Mazgal altın kemer
        px.r(tx, 13, 6, 1, _gold);
        px.p(tx, 12, _goldHi);
        px.p(tx + 2, 12, _gold);
        px.p(tx + 5, 12, _goldDk);
        // Konik gül-kırmızı şato kule çatısı (y=7..12)
        for (var y = 7; y <= 12; y++) {
          final w = 1 + (y - 7);
          final cxT = tx + 3;
          px.r(cxT - w ~/ 2, y, w, 1, y.isEven ? _roseDk : _rose);
          px.p(cxT - w ~/ 2, y, _roseHi);
          if (t.winter && y <= 10) px.r(cxT - w ~/ 2, y, w, 1, _snow);
        }
        // Minik altın flama
        px.r(tx + 3, 5, 1, 2, _goldHi);
        px.p(tx + 4, 5, _gold);
      }
      // Merkez yüksek KEDİ TAHT KULESİ (x=7..18, y=10..24)
      px.r(7, 23, 12, 2, _gold);
      px.r(7, 23, 6, 1, _goldHi);
      px.r(8, 11, 10, 12, _marbHi);
      px.r(16, 11, 2, 12, _marbMid);
      // Kalp pencere / taht balkonu
      px.r(11, 16, 4, 5, darkHole);
      px.r(11, 20, 4, 2, _rose);
      px.r(11, 20, 4, 1, _roseHi);
      // Kedi kulaklı altın kraliyet tacı ve yüksek merkez çatı (y=1..11)
      px.r(7, 10, 12, 2, _gold);
      px.r(7, 10, 5, 1, _goldHi);
      for (var y = 3; y <= 10; y++) {
        final w = 2 + (y - 3) * 2;
        final x0 = 13 - w ~/ 2;
        px.r(x0, y, w, 1, y.isEven ? _tileDk : _tile);
        px.r(x0, y, max(1, w ~/ 3), 1, _tileHi);
        if (t.winter && y <= 7) px.r(x0, y, w, 1, _snow);
      }
      // Kedi kulağı biçimli altın taç (y=0..3)
      px.r(11, 2, 4, 2, _gold);
      px.p(11, 1, _goldHi);
      px.p(14, 1, _gold);
      px.p(12, 2, _goldHi);
      px.outline(_k);
      // Gece parlayan şato pencereleri, yakut kalp ve peri ışıkları!
      for (final (wx, wy) in const [(3, 17), (21, 17), (3, 22), (21, 22)]) {
        if (t.dark) {
          px.lit(wx, wy, 2, 3, _glowHi);
          px.lit(wx, wy, 1, 2, _glowCore);
        } else {
          px.r(wx, wy, 2, 3, darkHole);
        }
      }
      _heart3(px, 13, 12, t, lit: true);
      _gem(px, 13, 2, t);
      for (final (lx, ly, rose) in const [
        (7, 15, false),
        (18, 15, false),
        (9, 25, true),
        (16, 25, true),
      ]) {
        _fairyLight(px, lx, ly, t, rose: rose);
      }
      if (t.dark) {
        px.c.glow(13.0, 19.0, 9.0, 9.0, _glow, 0.16, steps: 2);
      }
  }
  return px.c;
}

// ═══════════════════════════════════════════════════════════════════════════
// 4. ATEŞ ÇUKURU (firePit) — 26×22, ax=13, ay=21
//    L1: Taş halka kamp ateşi (mevcut 20×12, +3,+10 hizalı)
//    L2: Tuğla çukur + iki kütük bank
//    L3: Yontma taş ocak / kemerli şömine + istifli odunlar
//    L4: Dövme demir mangal + üçayaklı marshmallow kızartma askısı
//    L5: Efsanevi altın ateş kasesi + kalp biçimli parlayan kıvılcımlar!
// ═══════════════════════════════════════════════════════════════════════════

PixelCanvas _paintFirePit(int lv, GardenTime t) {
  final px = GPx.size(26, 22, t.soft);
  const cx = 13.0;
  final (stHi, stLt, stMd, stDk, stDp) = _stonePal(t);

  void flamePixel(num x, num y, num w, num h, Color col) =>
      t.dark ? px.lit(x, y, w, h, col) : px.r(x, y, w, h, col);

  void drawFlame(int fx, int baseY, int height, int halfW) {
    const o = Color(0xFFE07222);
    const y = Color(0xFFF6C840);
    for (var dy = 0; dy < height; dy++) {
      final f = dy / max(1, height - 1);
      final w = max(1, ((1 - f * .82) * halfW * 2 + 1).round());
      final sway = (dy == height - 1) ? 0 : ((dy % 3 == 1) ? -1 : 0);
      flamePixel(fx - w ~/ 2 + sway, baseY - dy, w, 1, o);
      if (w >= 3 && dy < height - 1) {
        final iw = max(1, w - 2);
        flamePixel(fx - iw ~/ 2, baseY - dy, iw, 1, y);
      }
      if (dy <= height ~/ 2 && dy >= 1) {
        flamePixel(fx, baseY - dy, 1, 1, _glowCore);
      }
    }
  }

  switch (lv) {
    case 1:
      // Mevcut 20×12 taş halka ateş çukuru (+3, +10 hizalı)
      px.ellipse(cx, 18.0, 8.5, 2.5, stMd);
      for (var x = 5; x <= 21; x += 3) {
        px.p(x, 18, stDk);
        px.p(x + 1, 17, stLt);
      }
      px.ellipse(cx, 17.5, 6.5, 1.5, const Color(0xFF3A3030));
      px.r(9, 17, 8, 1, _woodDk);
      px.line(10, 16, 15, 18, _wood);
      if (t.winter) {
        px.r(5, 17, 3, 1, _snow);
        px.r(19, 17, 2, 1, _snow);
      } else if (t.season == GardenSeason.autumn) {
        px.p(6, 19, _aut);
      }
      px.outline(_k);
      drawFlame(13, 16, 6, 2);
      if (t.dark) {
        px.lit(16, 12, 1, 1, _glow);
        px.c.glow(cx, 16.0, 8.0, 5.0, _glowWarm, 0.36, steps: 2);
      }

    case 2:
      // Tuğla duvarlı ateş çukuru + iki kütük oturma bankı (x=1..24, y=8..21)
      // Sol ve sağ kütük banklar
      px.r(1, 16, 5, 3, _bark);
      px.r(1, 16, 5, 1, _woodLt);
      px.r(1, 18, 5, 1, _barkDk);
      px.r(5, 16, 1, 3, _woodHi); // kesik uç
      px.r(20, 16, 5, 3, _bark);
      px.r(20, 16, 5, 1, _woodLt);
      px.r(20, 18, 5, 1, _barkDk);
      px.r(20, 16, 1, 3, _woodHi);
      // Tuğla çukur gövdesi (x=6..19, y=14..20)
      px.ellipse(cx, 19.0, 7.0, 1.8, _brickDp);
      px.r(6, 15, 14, 5, _brick);
      px.r(6, 15, 5, 5, _brickHi);
      px.r(16, 15, 4, 5, _brickDk);
      px.r(6, 17, 14, 1, _brickDp);
      for (final bx in const [8, 12, 16]) {
        px.r(bx, 15, 1, 2, _brickDp);
      }
      for (final bx in const [10, 14, 18]) {
        px.r(bx, 18, 1, 2, _brickDp);
      }
      // Taş ağız kenarı ve odunlar
      px.ellipse(cx, 15.0, 7.2, 1.8, stLt);
      px.ellipse(cx, 14.8, 5.4, 1.2, const Color(0xFF342624));
      px.line(9, 14, 16, 16, _wood);
      px.line(10, 16, 16, 14, _woodDk);
      if (t.winter) {
        _snowCap(px, 1, 15, 4);
        _snowCap(px, 21, 15, 4);
      }
      px.outline(_k);
      drawFlame(13, 15, 7, 3);
      if (t.dark) {
        px.lit(10, 9, 1, 1, _glow);
        px.lit(16, 10, 1, 1, _glowHi);
        px.c.glow(cx, 14.0, 10.0, 6.0, _glowWarm, 0.38, steps: 3);
      }

    case 3:
      // Yükseltilmiş kemerli taş ocak / bahçe şöminesi + istifli odun (x=1..24, y=5..21)
      // Geniş taş temel
      px.r(2, 18, 22, 3, stMd);
      px.r(2, 18, 8, 1, stHi);
      px.r(2, 20, 22, 1, stDp);
      // Yan istifli odun kütükleri
      for (final ox in const [2, 20]) {
        px.r(ox, 15, 4, 3, _bark);
        px.p(ox + 1, 15, _woodHi);
        px.p(ox + 3, 16, _woodLt);
        px.p(ox + 1, 17, _woodLt);
      }
      // Arka kemerli taş şömine duvarı (x=6..19, y=6..18)
      px.r(6, 9, 14, 9, stMd);
      px.r(6, 9, 4, 9, stLt);
      px.r(17, 9, 3, 9, stDk);
      px.r(7, 7, 12, 2, stLt);
      px.r(9, 6, 8, 1, stHi);
      // Kilit taşı
      px.r(12, 6, 2, 3, stHi);
      // Koyu ocak içi kemeri
      px.ellipse(cx, 13.5, 4.5, 4.0, const Color(0xFF281C1C));
      px.r(9, 13, 8, 5, const Color(0xFF281C1C));
      // Ön alçak taş duvar
      px.r(6, 16, 14, 3, stLt);
      px.r(6, 16, 6, 1, stHi);
      px.r(6, 18, 14, 1, stDk);
      px.r(9, 15, 8, 1, _woodDk);
      if (t.winter) {
        _snowCap(px, 9, 5, 8);
        _snowCap(px, 2, 14, 4);
        _snowCap(px, 20, 14, 4);
      }
      px.outline(_k);
      drawFlame(13, 15, 7, 3);
      if (t.dark) {
        px.lit(11, 16, 4, 1, _glowWarm);
        px.c.glow(cx, 13.0, 9.5, 7.0, _glowWarm, 0.42, steps: 3);
      }

    case 4:
      // Dövme demir mangal + üçayaklı marshmallow kızartma askısı (x=1..24, y=3..21)
      // Taş döşeme zemin halkası
      px.ellipse(cx, 19.2, 10.5, 2.0, stDk);
      px.ellipse(cx - 0.5, 18.8, 10.0, 1.6, stLt);
      // Kıvrık demir ayaklar
      px.r(7, 16, 2, 4, _iron);
      px.r(12, 17, 2, 3, _ironDk);
      px.r(17, 16, 2, 4, _ironDk);
      px.p(7, 16, _ironHi);
      // Dövme demir ateş çanağı (x=6..19, y=12..17)
      px.r(7, 14, 12, 3, _iron);
      px.r(7, 14, 4, 3, _ironHi);
      px.r(16, 14, 3, 3, _ironDk);
      px.r(6, 12, 14, 2, _iron);
      px.r(6, 12, 6, 1, _ironHi);
      px.r(6, 13, 14, 1, _brass);
      // Kızartma üçayağı / yüksek kemer demiri (x=4..21, y=3..18)
      px.line(4, 18, 7, 3, _iron);
      px.line(21, 18, 18, 3, _ironDk);
      px.r(7, 3, 12, 1, _ironHi);
      px.p(7, 3, _brassHi);
      px.p(18, 3, _brass);
      // Yanlardan uzanan çapraz marshmallow şişleri + ateşin üstünde net görünen marshmallowlar!
      px.line(2, 10, 9, 6, _woodLt);
      px.line(23, 10, 16, 6, _wood);
      px.r(9, 5, 2, 2, _white);
      px.p(10, 6, _strawLt); // hafif kızarmış
      px.r(15, 5, 2, 2, _white);
      px.p(15, 6, _strawLt);
      if (t.winter) {
        _snowCap(px, 3, 18, 4);
        _snowCap(px, 19, 18, 4);
      }
      px.outline(_k);
      // Mangal yan kor delikleri + alevler (marshmallowların hemen altında!)
      for (final gx in const [9, 12, 15]) {
        flamePixel(gx, 15, 2, 1, _glowWarm);
      }
      drawFlame(13, 12, 6, 3);
      if (t.dark) {
        px.lit(13, 4, 1, 1, _glowHi);
        px.c.glow(cx, 12.0, 9.5, 7.0, _glowWarm, 0.34, steps: 2);
      }

    default:
      // Seviye 5: Efsanevi ALTIN ATEŞ KASESİ + parlayan kalp kıvılcımları (TAM 26×22)
      // Mermer ve altın yuvarlak podyum
      px.ellipse(cx, 19.0, 11.4, 2.2, _marbDk);
      px.ellipse(cx - 0.3, 18.4, 11.0, 1.8, _marbHi);
      px.ellipse(cx, 18.2, 8.6, 1.3, _gold);
      // Altın kadeh ayak + gövde
      px.r(10, 15, 6, 4, _gold);
      px.r(10, 15, 2, 4, _goldHi);
      px.r(14, 15, 2, 4, _goldDk);
      // Geniş oymalı altın ateş kasesi (x=5..20, y=11..16)
      px.r(5, 11, 16, 2, _goldHi);
      px.r(6, 13, 14, 2, _gold);
      px.r(6, 13, 5, 2, _goldLt);
      px.r(17, 13, 3, 2, _goldDk);
      px.r(8, 15, 10, 1, _goldDk);
      // İki yanda kıvrık altın kulplar (x=2..5 ve x=20..23)
      px.r(3, 11, 2, 1, _goldHi);
      px.p(2, 12, _gold);
      px.r(3, 13, 3, 1, _goldDk);
      px.r(21, 11, 2, 1, _gold);
      px.p(23, 12, _goldDk);
      px.r(20, 13, 3, 1, _goldDk);
      if (t.winter) {
        _snowCap(px, 2, 18, 4);
        _snowCap(px, 20, 18, 4);
      }
      px.outline(_k);
      // Kaide ortasında parlayan yakut taş
      _gem(px, 12, 16, t, w: 2, h: 2);
      // Görkemli alevler
      drawFlame(13, 11, 6, 4);
      // Yükselen parlak KALP KIVILCIMLARI (y=0..6)!
      _heart5(px, 13, 1, t, lit: true);
      if (t.dark) {
        px.lit(12, 2, 3, 1, _glowCore);
        px.lit(7, 4, 1, 1, _gemLit);
        px.lit(19, 3, 1, 1, _glowHi);
        px.lit(6, 7, 1, 1, _glow);
        px.lit(19, 7, 1, 1, _gemLit);
        px.c.glow(cx, 11.0, 11.5, 9.0, _glowWarm, 0.42, steps: 3);
        px.c.glow(cx, 4.0, 7.0, 5.0, _gemLit, 0.28, steps: 2);
      } else {
        px.p(7, 4, _rose);
        px.p(19, 4, _goldHi);
      }
  }
  return px.c;
}

// ═══════════════════════════════════════════════════════════════════════════
// 5. TAŞ FENER (stoneLantern) — 14×28, ax=7, ay=27
//    L1: Klasik Japon taş feneri (mevcut 10×20, +2,+8 hizalı)
//    L2: Oymalı yosunlu bahçe Tōrō (basamaklı kaide + kıvrık saçak)
//    L3: İki katlı Japon taş pagoda feneri
//    L4: Kızıl lake & granit üç katlı tapınak pagodası
//    L5: Efsanevi YALDIZLI İMPARATORLUK PAGODASI (altın çatılar, yakut alem)
// ═══════════════════════════════════════════════════════════════════════════

PixelCanvas _paintStoneLantern(int lv, GardenTime t) {
  final px = GPx.size(14, 28, t.soft);
  final (stHi, stLt, stMd, stDk, stDp) = _stonePal(t);

  void shojiLight(int x, int y, int w, int h, {bool warmGold = false}) {
    if (t.dark) {
      px.lit(x, y, w, h, warmGold ? _glowHi : _glow);
      if (h >= 2) px.lit(x, y + 1, w, 1, _glowCore);
    } else {
      px.r(x, y, w, h, warmGold ? _cream : const Color(0xFF4A3E36));
      px.p(x, y, warmGold ? _creamHi : const Color(0xFF6A5A4A));
    }
  }

  void pagodaRoof(int yBot, int halfW, Color main, Color hi, Color dk) {
    final x0 = 7 - halfW;
    final w = halfW * 2;
    px.r(x0, yBot, w, 1, dk);
    px.r(x0 + 1, yBot - 1, max(2, w - 2), 1, main);
    px.r(x0 + 1, yBot - 1, max(1, w ~/ 3), 1, hi);
    // Kalkık saçak uçları!
    px.p(x0, yBot - 1, hi);
    px.p(x0 + w - 1, yBot - 1, dk);
    if (w >= 8) {
      px.r(x0 + 2, yBot - 2, w - 4, 1, main);
      px.p(x0 + 2, yBot - 2, hi);
    }
    if (t.winter) {
      _snowCap(px, x0 + 1, yBot - (w >= 8 ? 2 : 1), max(2, w - 2));
    }
  }

  switch (lv) {
    case 1:
      // Mevcut 10×20 taş fener (+2, +8 hizalı)
      px.r(3, 25, 8, 2, stMd);
      px.r(3, 26, 8, 1, stDk);
      px.r(4, 24, 6, 1, stLt);
      px.r(6, 19, 2, 5, stMd);
      px.p(6, 19, stLt);
      px.r(4, 18, 6, 1, stLt);
      px.r(5, 15, 4, 3, stMd);
      px.r(3, 14, 8, 1, stDk);
      px.r(4, 13, 6, 1, stMd);
      px.p(3, 13, stDk);
      px.p(10, 13, stDk);
      px.r(5, 12, 4, 1, stMd);
      px.r(6, 11, 2, 1, stLt);
      px.r(6, 10, 2, 1, stMd);
      if (t.winter) {
        px.r(5, 11, 4, 1, _snow);
        px.r(6, 10, 2, 1, _white);
        px.p(4, 12, _snow);
        px.p(9, 12, _snow);
        px.p(4, 17, _snow);
      } else {
        px.p(4, 24, _pineDk);
        px.p(9, 25, _leaf);
        if (t.season == GardenSeason.autumn) px.p(8, 24, _autRed);
      }
      px.outline(_k);
      shojiLight(6, 15, 2, 3);

    case 2:
      // Oymalı yosunlu bahçe Tōrō (x=2..11, y=6..27)
      px.r(2, 25, 10, 2, stDk);
      px.r(3, 23, 8, 2, stMd);
      px.r(3, 23, 4, 1, stHi);
      px.r(5, 17, 4, 6, stMd);
      px.r(5, 17, 1, 6, stHi);
      px.r(8, 17, 1, 6, stDk);
      px.r(4, 20, 6, 1, stLt);
      px.r(3, 16, 8, 1, stHi);
      // Işık odası
      px.r(4, 12, 6, 4, stMd);
      px.r(4, 12, 1, 4, stHi);
      px.r(9, 12, 1, 4, stDk);
      // Kıvrık Japon çatısı
      pagodaRoof(11, 5, stMd, stHi, stDk);
      px.r(5, 8, 4, 1, stLt);
      px.r(6, 6, 2, 2, stHi);
      if (!t.winter) {
        px.r(3, 24, 2, 1, _leafDk);
        px.p(10, 25, _leaf);
        if (t.season == GardenSeason.spring) px.p(3, 23, _rose);
      }
      px.outline(_k);
      shojiLight(5, 12, 4, 4, warmGold: true);
      // Simetrik ince ahşap shoji kafesi
      px.r(5, 14, 4, 1, _woodDk);
      if (t.dark) {
        px.c.glow(7.0, 14.0, 5.5, 5.0, _glow, 0.28, steps: 2);
      }

    case 3:
      // İki katlı Japon taş pagoda feneri (x=1..12, y=4..27)
      px.r(2, 25, 10, 2, stDk);
      px.r(3, 23, 8, 2, stLt);
      px.r(5, 21, 4, 2, stMd);
      // 1. Kat
      px.r(3, 20, 8, 1, _redDk);
      px.r(4, 17, 6, 3, stMd);
      pagodaRoof(16, 6, stMd, stHi, stDp);
      // 2. Kat
      px.r(5, 11, 4, 3, stLt);
      pagodaRoof(10, 5, stMd, stHi, stDp);
      // Simetrik lotus tomurcuğu alemi
      px.r(6, 5, 2, 3, _brass);
      px.r(6, 5, 1, 2, _brassHi);
      px.r(6, 4, 2, 1, _brassHi);
      px.outline(_k);
      shojiLight(5, 17, 4, 3, warmGold: true);
      shojiLight(6, 11, 2, 3, warmGold: true);
      if (t.dark) {
        px.c.glow(7.0, 15.0, 6.0, 7.0, _glow, 0.30, steps: 2);
      }

    case 4:
      // Kızıl lake & granit ÜÇ KATLI tapınak pagodası (x=1..12, y=2..27)
      const jade = Color(0xFF3E6E68);
      const jadeHi = Color(0xFF669E94);
      const jadeDk = Color(0xFF244642);
      // Taş ve kızıl temel
      px.r(1, 25, 12, 2, stMd);
      px.r(1, 25, 5, 1, stHi);
      px.r(5, 25, 4, 2, stLt); // merdiven
      px.r(2, 24, 10, 1, _redDk);
      // 1. Kat
      px.r(3, 21, 8, 3, _red);
      px.r(3, 21, 1, 3, _redHi);
      pagodaRoof(20, 6, jade, jadeHi, jadeDk);
      // 2. Kat
      px.r(4, 15, 6, 3, _red);
      pagodaRoof(14, 5, jade, jadeHi, jadeDk);
      // 3. Kat
      px.r(5, 10, 4, 2, _red);
      pagodaRoof(9, 4, jade, jadeHi, jadeDk);
      // Tunç pagoda alemi (sōrin)
      px.r(6, 3, 2, 4, _brass);
      px.p(6, 2, _brassHi);
      px.r(5, 5, 4, 1, _brassHi);
      // Köşe çanları
      px.p(1, 21, _brassHi);
      px.p(12, 21, _brass);
      px.p(2, 15, _brassHi);
      px.p(11, 15, _brass);
      px.outline(_k);
      shojiLight(4, 21, 6, 3, warmGold: true);
      px.r(6, 21, 2, 3, _redDk);
      shojiLight(5, 15, 4, 3, warmGold: true);
      shojiLight(6, 10, 2, 2, warmGold: true);
      if (t.dark) {
        px.c.glow(7.0, 16.0, 6.5, 9.0, _glow, 0.34, steps: 3);
      }

    default:
      // Seviye 5: Efsanevi YALDIZLI İMPARATORLUK PAGODASI (TAM 14×28, x=0..13, y=0..27)
      // Mermer ve altın tapınak podyumu
      px.r(1, 24, 12, 3, _marb);
      px.r(1, 24, 5, 1, _marbHi);
      px.r(1, 26, 12, 1, _marbDk);
      px.r(5, 24, 4, 3, _gold);
      px.r(5, 24, 2, 3, _goldHi);
      // 1. Kat (kızıl lake + altın sütunlar + en geniş altın çatı)
      px.r(2, 20, 10, 4, _red);
      px.r(2, 20, 1, 4, _goldHi);
      px.r(11, 20, 1, 4, _goldDk);
      pagodaRoof(19, 6, _gold, _goldHi, _goldDk);
      px.p(0, 18, _goldHi);
      px.p(13, 18, _gold);
      // 2. Kat
      px.r(3, 14, 8, 3, _red);
      px.r(3, 14, 1, 3, _goldHi);
      px.r(10, 14, 1, 3, _goldDk);
      pagodaRoof(13, 5, _gold, _goldHi, _goldDk);
      // 3. Kat
      px.r(4, 8, 6, 3, _red);
      px.r(4, 8, 1, 3, _goldHi);
      px.r(9, 8, 1, 3, _goldDk);
      pagodaRoof(7, 4, _gold, _goldHi, _goldDk);
      // Yüce altın kule alemi (y=0..4)
      px.r(6, 1, 2, 4, _gold);
      px.p(6, 1, _goldHi);
      px.r(5, 3, 4, 1, _goldHi);
      px.outline(_k);
      // Üç katın parlayan shoji pencereleri
      shojiLight(3, 21, 8, 3, warmGold: true);
      px.r(6, 21, 2, 3, _gold);
      shojiLight(4, 14, 6, 3, warmGold: true);
      px.p(7, 14, _gold);
      shojiLight(5, 8, 4, 3, warmGold: true);
      // Tepe yakut küre ve saçak fenerleri
      _gem(px, 6, 1, t, w: 2, h: 1);
      _fairyLight(px, 1, 20, t, rose: false);
      _fairyLight(px, 12, 20, t, rose: false);
      _fairyLight(px, 2, 14, t, rose: true);
      _fairyLight(px, 11, 14, t, rose: true);
      if (t.dark) {
        px.c.glow(7.0, 15.0, 7.0, 11.0, _glow, 0.36, steps: 3);
      }
  }
  return px.c;
}

// ═══════════════════════════════════════════════════════════════════════════
// 6. KUŞ BANYOSU (birdBath) — 20×24, ax=10, ay=23
//    L1: Taş sütunlu sade çanak (mevcut 14×16, +3,+8 hizalı)
//    L2: İki katlı yontma taş kuş banyosu + minik su fıskiyesi
//    L3: Sarmaşıklı & kemerli bahçe kuş banyosu + 2 kuş
//    L4: Beyaz mermer kuş banyosu + karşılıklı 2 muhabbet kuşu + kalp
//    L5: Efsanevi ALTIN KALPLİ kuş banyosu + gece parlayan su & peri ışıkları
// ═══════════════════════════════════════════════════════════════════════════

PixelCanvas _paintBirdBath(int lv, GardenTime t) {
  final px = GPx.size(20, 24, t.soft);
  final (stHi, stLt, stMd, stDk, stDp) = _stonePal(t);
  final (lfDk, lf, lfHi, flA, flB) = _flora(t);

  void drawBird(int x, int y, Color body, {required bool faceRight}) {
    final hi = _lt(body, .35);
    final dk = _dk(body, .25);
    if (faceRight) {
      px.r(x, y, 2, 1, body);
      px.p(x + 1, y - 1, body);
      px.p(x, y, hi);
      px.p(x + 2, y - 1, _gold); // gaga
      px.p(x - 1, y, dk); // kuyruk
    } else {
      px.r(x, y, 2, 1, body);
      px.p(x, y - 1, body);
      px.p(x + 1, y, hi);
      px.p(x - 1, y - 1, _gold); // gaga
      px.p(x + 2, y, dk); // kuyruk
    }
  }

  switch (lv) {
    case 1:
      // Mevcut 14×16 kuş banyosu (+3, +8 hizalı)
      px.r(6, 21, 8, 2, stMd);
      px.r(6, 22, 8, 1, stDk);
      px.r(8, 16, 4, 5, stMd);
      px.r(8, 16, 1, 5, stLt);
      px.r(11, 16, 1, 5, stDk);
      px.r(5, 12, 10, 1, stLt);
      px.r(4, 13, 12, 2, stMd);
      px.r(6, 15, 8, 1, stDk);
      final w = t.winter ? _ice : _water;
      px.r(6, 13, 8, 1, w);
      px.p(7, 13, t.winter ? _white : _waterLt);
      if (t.winter) {
        _snowCap(px, 5, 12, 3);
        _snowCap(px, 12, 12, 3);
        px.r(6, 20, 3, 1, _snow);
      } else {
        if (t.season == GardenSeason.autumn) px.p(11, 13, _aut);
        final bCol = t.season == GardenSeason.summer
            ? const Color(0xFF3F7FD8)
            : const Color(0xFF8A5A3A);
        drawBird(12, 11, bCol, faceRight: true);
        if (t.season == GardenSeason.spring) px.p(8, 20, _rose);
      }
      px.outline(_k);

    case 2:
      // İki katlı yontma taş kuş banyosu (x=2..17, y=6..23)
      px.r(5, 21, 10, 2, stMd);
      px.r(5, 21, 4, 1, stHi);
      px.r(5, 22, 10, 1, stDk);
      px.r(8, 15, 4, 6, stMd);
      px.r(8, 15, 1, 6, stHi);
      px.r(11, 15, 1, 6, stDk);
      px.r(7, 18, 6, 1, stLt);
      // Alt büyük çanak
      px.r(3, 12, 14, 3, stMd);
      px.r(3, 12, 6, 1, stHi);
      px.r(5, 15, 10, 1, stDp);
      px.r(5, 13, 10, 1, t.winter ? _ice : _water);
      px.r(6, 13, 4, 1, t.winter ? _white : _waterLt);
      // Üst ikinci küçük çanak (pürüzsüz taş sütun: koyu boşluk yok)
      px.r(8, 10, 4, 3, stMd);
      px.r(8, 10, 1, 3, stHi);
      px.r(11, 10, 1, 3, stDk);
      px.r(7, 8, 6, 2, stLt);
      px.r(7, 8, 3, 1, stHi);
      px.r(8, 8, 4, 1, t.winter ? _iceLt : _waterHi);
      if (t.winter) {
        _snowCap(px, 3, 11, 4);
        _snowCap(px, 13, 11, 4);
        _snowCap(px, 7, 7, 6);
      } else {
        px.p(5, 20, lf);
        px.p(6, 20, flA);
        drawBird(4, 11, const Color(0xFF3F7FD8), faceRight: true);
      }
      px.outline(_k);
      if (!t.winter) {
        px.r(7, 9, 1, 4, _waterHi);
        px.r(12, 9, 1, 4, _waterLt);
      }

    case 3:
      // Sarmaşıklı & kemerli bahçe kuş banyosu + 2 kuş (x=2..17, y=4..23)
      px.r(4, 20, 12, 3, _creamMid);
      px.r(4, 20, 5, 1, _creamHi);
      px.r(4, 22, 12, 1, _creamDk);
      px.r(8, 14, 4, 6, _cream);
      px.r(8, 14, 1, 6, _creamHi);
      px.r(11, 14, 1, 6, _creamDk);
      // Sütuna sarılan çiçekli sarmaşık
      px.p(7, 19, lf);
      px.p(8, 18, lfDk);
      px.p(11, 17, lf);
      px.p(12, 16, flA);
      px.p(7, 15, flB);
      // Geniş çanak
      px.r(2, 11, 16, 3, _cream);
      px.r(2, 11, 7, 1, _creamHi);
      px.r(4, 14, 12, 1, _creamDk);
      px.r(4, 12, 12, 1, t.winter ? _ice : _water);
      px.r(5, 12, 5, 1, t.winter ? _white : _waterLt);
      // Çanağın üstünden geçen zarif dövme demir/taş kemer + tepe süsü
      px.r(4, 7, 1, 4, _iron);
      px.r(15, 7, 1, 4, _iron);
      px.r(5, 6, 10, 1, _ironHi);
      px.r(7, 5, 6, 1, _iron);
      px.p(9, 4, _brassHi);
      px.p(10, 4, _brass);
      if (t.winter) {
        _snowCap(px, 6, 5, 8);
        _snowCap(px, 2, 10, 4);
        _snowCap(px, 14, 10, 4);
      } else {
        // Kemerde minik çiçekler ve 2 kuş!
        px.p(5, 6, flA);
        px.p(14, 6, flB);
        drawBird(4, 10, const Color(0xFFE06834), faceRight: true);
        drawBird(11, 5, const Color(0xFF4F8FD8), faceRight: false);
      }
      px.outline(_k);

    case 4:
      // Beyaz mermer kuş banyosu + iki muhabbet kuşu + kalp (x=1..18, y=2..23)
      px.r(4, 20, 12, 3, _marb);
      px.r(4, 20, 5, 1, _marbHi);
      px.r(4, 22, 12, 1, _marbDk);
      px.r(7, 15, 6, 5, _marb);
      px.r(7, 15, 2, 5, _marbHi);
      px.r(12, 15, 1, 5, _marbDk);
      // Kıvrık mermer destekler
      px.r(5, 15, 2, 2, _marbMid);
      px.r(13, 15, 2, 2, _marbDk);
      // Geniş mermer kabuk çanak
      px.r(2, 11, 16, 4, _marb);
      px.r(2, 11, 7, 2, _marbHi);
      px.r(4, 15, 12, 1, _marbDk);
      px.r(4, 12, 12, 1, t.winter ? _ice : _water);
      px.r(6, 12, 6, 1, t.winter ? _white : _waterHi);
      // Üst mermer kat ve pembe kalp başlık (dolu mermer çanak altı: koyu boşluk yok!)
      px.r(7, 9, 6, 2, _marbDk);
      px.r(7, 9, 2, 2, _marbMid);
      px.r(8, 9, 4, 3, _marb);
      px.r(8, 9, 2, 3, _marbHi);
      px.r(11, 9, 1, 3, _marbDk);
      px.r(6, 7, 8, 2, _marb);
      px.r(6, 7, 4, 1, _marbHi);
      px.r(7, 7, 6, 1, t.winter ? _iceLt : _waterHi);
      // Karşılıklı İKİ MUHABBET KUŞU (mavi ve pembe-kırmızı!)
      drawBird(3, 10, const Color(0xFF4FA8E8), faceRight: true);
      drawBird(15, 10, _rose, faceRight: false);
      if (t.winter) {
        _snowCap(px, 6, 6, 8);
        px.r(4, 19, 3, 1, _snow);
      }
      px.outline(_k);
      // Üstte romantik kalp ve gece parlayan minik ışıklar
      _heart3(px, 10, 3, t, lit: true);
      _fairyLight(px, 2, 12, t, rose: false, halo: false);
      _fairyLight(px, 17, 12, t, rose: false, halo: false);
      if (!t.winter) {
        px.r(6, 8, 1, 4, _waterHi);
        px.r(13, 8, 1, 4, _waterLt);
      }

    default:
      // Seviye 5: Efsanevi ALTIN KALPLİ KUŞ BANYOSU + büyülü parlayan su (TAM 20×24)
      px.r(3, 20, 14, 3, _marb);
      px.r(3, 20, 6, 1, _marbHi);
      px.r(3, 22, 14, 1, _goldDk);
      px.r(4, 19, 12, 1, _gold);
      px.r(4, 19, 5, 1, _goldHi);
      // Altın yivli sütun ve kanatlı destekler
      px.r(8, 15, 4, 4, _gold);
      px.r(8, 15, 1, 4, _goldHi);
      px.r(11, 15, 1, 4, _goldDk);
      px.r(5, 15, 3, 2, _goldLt);
      px.r(12, 15, 3, 2, _goldDk);
      // Geniş altın oymalı çanak (x=1..18, y=11..15)
      px.r(1, 11, 18, 3, _gold);
      px.r(1, 11, 8, 1, _goldHi);
      px.r(3, 14, 14, 1, _goldDk);
      // Büyülü su!
      if (t.dark) {
        px.lit(3, 12, 14, 1, _magicWater);
        px.lit(5, 12, 8, 1, _magicWaterCore);
      } else {
        px.r(3, 12, 14, 1, t.winter ? _iceLt : _waterLt);
        px.r(5, 12, 6, 1, _white);
      }
      // Arkada yükselen zarif ALTIN KEMER + tepede taç kalp (x=4..15, y=2..11)
      px.r(4, 5, 1, 6, _goldHi);
      px.r(15, 5, 1, 6, _goldDk);
      px.p(5, 4, _goldHi);
      px.p(14, 4, _gold);
      px.r(6, 3, 8, 1, _goldHi);
      px.r(10, 3, 4, 1, _gold);
      // İki kraliyet kuşu (mavi + gül-pembe)
      drawBird(2, 10, const Color(0xFF4FC0F8), faceRight: true);
      drawBird(16, 10, _rose, faceRight: false);
      if (t.winter) {
        _snowCap(px, 6, 2, 3);
        _snowCap(px, 11, 2, 3);
      }
      px.outline(_k);
      // Kemer tepesinde belirgin parlayan yakut kalp tacı + kaide mücevheri + peri ışıkları!
      _heart5(px, 10, 1, t, lit: true);
      _gem(px, 9, 20, t, w: 2, h: 2);
      _fairyLight(px, 4, 7, t, rose: false);
      _fairyLight(px, 15, 7, t, rose: false);
      _fairyLight(px, 6, 4, t, rose: true, halo: false);
      _fairyLight(px, 13, 4, t, rose: true, halo: false);
      if (t.dark) {
        px.lit(2, 11, 16, 2, _magicWaterHalo);
        px.lit(4, 12, 12, 1, _magicWaterHi);
        px.lit(7, 12, 6, 1, _magicWaterCore);
        px.c.glow(10.0, 12.0, 8.0, 5.0, _magicWater, 0.24, steps: 2);
      }
  }
  return px.c;
}

// ═══════════════════════════════════════════════════════════════════════════
// 7. EL ARABASI (barrow) — Seviyesiz; yön 1 (12×24, derinlemesine) ve yön 2 (24×15, arka)
// ═══════════════════════════════════════════════════════════════════════════

PixelCanvas _paintBarrow(int dir, GardenTime t) {
  if (dir == 1) {
    // Yan görünüm (12×24, ax=6, ay=23): derinliğe doğru uzanan hafif 3/4 açı —
    // ön tekerlek sağ-önde/altta, ahşap tekne ortada, iki tutma kolu üst-solda!
    final px = GPx.size(12, 24, t.soft);

    // İki ahşap tutma kolu (üst-sol, koyu tutamak ucu)
    px.r(2, 2, 1, 5, _woodLt);
    px.p(2, 2, _barkDk);
    px.r(7, 2, 1, 5, _wood);
    px.p(7, 2, _barkDk);
    // Arka tahta enine destek
    px.r(2, 6, 6, 1, _woodDk);
    // Arka destek ayakları (yanlardan görünür)
    px.r(2, 12, 1, 4, _woodDk);
    px.r(9, 13, 1, 3, _woodDp);

    // Ahşap tekne (derinlemesine 3/4 perspektif, hafif sağa açılı)
    for (var y = 6; y <= 17; y++) {
      final skew = y >= 13 ? 1 : 0;
      final narrow = y >= 15 ? 1 : 0;
      final x0 = 2 + skew + narrow;
      final x1 = 9 + (y >= 15 ? 0 : 0) - (y >= 16 ? 1 : 0);
      for (var x = x0; x <= x1; x++) {
        Color col;
        if (x == x0) {
          col = _woodHi;
        } else if (x == x1) {
          col = _woodDp;
        } else if (y == 6 || y == 17) {
          col = _woodLt;
        } else if (y == 16) {
          col = _woodDk;
        } else {
          col = y.isEven ? _wood : _woodDk;
        }
        px.p(x, y, col);
      }
    }
    // İç kargo (mevsimsel!)
    _barrowCargoSide(px, t);

    // Ön çatal kolları ve sağ-önde tekerlek (y=17..22, x=6..7)
    px.r(5, 17, 1, 3, _wood);
    px.r(8, 17, 1, 3, _woodDk);
    px.r(5, 19, 4, 1, _iron);
    px.r(6, 18, 2, 5, _iron);
    px.r(6, 18, 1, 4, _ironHi);
    px.p(7, 22, _ironDk);
    px.p(6, 20, _woodLt);

    if (t.winter) {
      px.p(2, 2, _snow);
      px.p(7, 2, _snow);
      px.r(6, 17, 2, 1, _white);
    }
    px.outline(_k);
    return px.c;
  }

  // Yön 2 (24×15, ax=12, ay=14): 180° dönmüş görünüm —
  // tekerlek SOLDA, tutma kolları SAĞDA (arka yan görünüm)
  final px = GPx.size(24, 15, t.soft);
  _barrowCargoBack(px, t);

  // Tutma kolu sağda
  px.r(18, 7, 5, 1, _woodLt);
  px.p(22, 7, _wood);
  px.r(17, 8, 3, 1, _woodDk);
  px.line(5, 11, 17, 10, _woodDk);
  px.line(6, 10, 17, 9, _wood);

  // Arka destek ayağı sağda (y=10..13)
  px.r(15, 10, 2, 4, _woodDk);
  px.r(15, 10, 1, 4, _wood);

  // Ahşap tekne (ön yüz sola eğimli)
  for (var y = 6; y <= 10; y++) {
    final x0 = 4 + (y - 6) ~/ 2;
    final x1 = 17 - (y >= 9 ? 1 : 0);
    for (var x = x0; x <= x1; x++) {
      var col = _wood;
      if (y == 6) {
        col = _woodLt;
      } else if (y == 8) {
        col = _woodDk;
      } else if (y == 10) {
        col = _woodDp;
      } else if (x == x0) {
        col = _woodLt;
      } else if (x == x1) {
        col = _woodDk;
      }
      px.p(x, y, col);
    }
  }
  px.p(6, 7, _ironHi);
  px.p(16, 7, _iron);

  // Sol ön tekerlek: merkez (3.5, 11.5)
  px.ellipse(3.5, 11.5, 2.5, 2.5, _iron);
  px.p(2, 9, _ironHi);
  px.p(1, 10, _ironHi);
  px.r(2, 10, 3, 3, _woodDk);
  px.p(3, 10, _woodLt);
  px.p(2, 11, _woodLt);
  px.p(4, 11, _wood);
  px.p(3, 12, _wood);
  px.p(3, 11, _ironHi);

  if (t.winter) {
    px.r(20, 6, 2, 1, _snow);
    px.r(3, 8, 2, 1, _snow);
  }
  px.outline(_k);
  return px.c;
}

void _barrowCargoSide(GPx px, GardenTime t) {
  switch (t.season) {
    case GardenSeason.spring:
      const sack = Color(0xFFD9BE8C);
      const sackHi = Color(0xFFF2E0B6);
      const sackDk = Color(0xFFA28252);
      // İki boğumlu çuval + önde taze yeşil filizler
      px.ellipse(5.5, 9.2, 2.5, 2.2, sack);
      px.r(4, 8, 2, 2, sackHi);
      px.p(7, 10, sackDk);
      px.ellipse(6.0, 12.8, 2.3, 1.8, sack);
      px.r(4, 12, 2, 1, sackHi);
      px.p(7, 13, sackDk);
      px.r(5, 14, 1, 2, _stem);
      px.p(4, 14, _leafLt);
      px.p(6, 14, _leaf);
      px.p(7, 15, _leafHi);
    case GardenSeason.summer:
      const rind = Color(0xFF4CA844);
      const rindHi = Color(0xFF8CE070);
      const stripe = Color(0xFF1F5E28);
      px.ellipse(6.0, 9.5, 2.8, 2.4, rind);
      px.p(4, 8, rindHi);
      px.r(6, 8, 1, 3, stripe);
      px.p(5, 7, _stem);
      px.ellipse(6.0, 14.0, 2.4, 2.0, rind);
      px.p(5, 13, rindHi);
      px.r(7, 13, 1, 2, stripe);
    case GardenSeason.autumn:
      const pump = Color(0xFFE87822);
      const pumpHi = Color(0xFFFFB044);
      const pumpDk = Color(0xFFB24A12);
      px.ellipse(6.0, 9.5, 2.8, 2.4, pump);
      px.r(4, 8, 1, 3, pumpHi);
      px.r(6, 7, 1, 4, pumpDk);
      px.p(6, 6, _stem);
      px.ellipse(6.0, 14.0, 2.4, 2.0, const Color(0xFFF0902A));
      px.r(5, 13, 1, 2, pumpHi);
      px.r(7, 13, 1, 2, pumpDk);
    case GardenSeason.winter:
      px.ellipse(6.0, 10.0, 3.0, 3.5, _snow);
      px.ellipse(5.5, 8.8, 2.0, 2.0, _white);
      px.r(6, 13, 3, 2, _snowSh);
      if (t.christmas) {
        px.r(4, 7, 4, 4, _red);
        px.r(5, 7, 1, 4, _gold);
        px.r(4, 9, 4, 1, _gold);
        px.r(4, 12, 4, 3, _pine);
        px.r(6, 12, 1, 3, _red);
      }
  }
}

void _barrowCargoBack(GPx px, GardenTime t) {
  switch (t.season) {
    case GardenSeason.spring:
      const sack = Color(0xFFD9BE8C);
      const sackHi = Color(0xFFF2E0B6);
      const sackDk = Color(0xFFA28252);
      px.r(13, 3, 4, 3, sack);
      px.r(13, 3, 2, 3, sackHi);
      px.r(13, 3, 3, 1, _woodDk);
      px.r(9, 4, 4, 2, sack);
      px.r(12, 4, 1, 2, sackDk);
      px.r(9, 3, 3, 1, sackHi);
      px.r(7, 4, 1, 2, _stem);
      px.p(6, 3, _leafLt);
      px.p(8, 3, _leaf);
    case GardenSeason.summer:
      const rind = Color(0xFF4CA844);
      const rindHi = Color(0xFF8CE070);
      const stripe = Color(0xFF1F5E28);
      px.ellipse(14.0, 4.3, 3.0, 2.5, rind);
      px.p(12, 3, rindHi);
      px.r(14, 2, 1, 3, stripe);
      px.p(14, 1, _stem);
      px.ellipse(8.5, 4.9, 2.6, 2.0, rind);
      px.p(7, 3, rindHi);
      px.r(9, 3, 1, 3, stripe);
    case GardenSeason.autumn:
      const pump = Color(0xFFE87822);
      const pumpHi = Color(0xFFFFB044);
      const pumpDk = Color(0xFFB24A12);
      px.ellipse(13.8, 4.6, 3.1, 2.4, pump);
      px.r(12, 3, 1, 3, pumpHi);
      px.r(14, 2, 1, 4, pumpDk);
      px.r(14, 1, 1, 2, _stem);
      px.ellipse(8.8, 5.0, 2.6, 2.0, const Color(0xFFF0902A));
      px.r(8, 4, 1, 2, pumpHi);
      px.r(10, 3, 1, 3, pumpDk);
    case GardenSeason.winter:
      px.ellipse(13.0, 4.5, 3.8, 2.6, _snow);
      px.ellipse(9.0, 5.1, 3.2, 1.8, _snow);
      px.ellipse(12.2, 3.4, 2.4, 1.4, _white);
      px.r(7, 5, 5, 1, _snowSh);
      if (t.christmas) {
        px.r(11, 2, 5, 4, _red);
        px.r(13, 2, 1, 4, _gold);
        px.r(11, 4, 5, 1, _gold);
        px.r(6, 3, 4, 3, _pine);
        px.r(8, 3, 1, 3, _red);
        px.r(6, 4, 4, 1, _red);
      }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 8. KIZAK (sled) — Seviyesiz; yön 1 (10×22, derinlemesine) ve yön 2 (18×10, arka)
// ═══════════════════════════════════════════════════════════════════════════

PixelCanvas _paintSled(int dir, GardenTime t) {
  const runner = Color(0xFFB83A3A);
  const runnerHi = Color(0xFFE05A5A);
  const runnerDk = Color(0xFF822424);

  if (dir == 1) {
    // Yan görünüm (10×22, ax=5, ay=21): iki zarif kırmızı kızak rayı derinliğe
    // uzanır, önde/altta yukarı kıvrılır + çekme ipi!
    final px = GPx.size(10, 22, t.soft);
    // Sol ve sağ kızak rayları (y=3..20)
    px.r(2, 3, 1, 17, runnerHi);
    px.r(7, 3, 1, 17, runner);
    // Önde kıvrık ray uçları ve krem çekme ipi
    px.r(2, 17, 1, 4, runnerHi);
    px.r(7, 17, 1, 4, runnerDk);
    px.p(2, 19, _redHi);
    px.p(7, 19, runnerHi);
    px.r(2, 18, 6, 1, _woodLt);
    px.r(3, 20, 4, 1, _cream); // önde kıvrık çekme ipi
    px.p(4, 20, _creamHi);
    // Ahşap kızak çıtaları (boylamasına 3 şerit + çapraz destek gölgesi)
    px.r(3, 4, 4, 13, _wood);
    px.r(3, 4, 1, 13, _woodHi);
    px.r(6, 4, 1, 13, _woodDk);
    for (final gy in const [7, 11, 15]) {
      px.r(3, gy, 4, 1, _woodDk);
      px.p(3, gy, _wood);
    }
    // Mevsimsel detaylar
    if (t.winter) {
      px.ellipse(5.0, 7.5, 2.2, 2.4, _snow);
      px.r(4, 6, 2, 2, _white);
      px.r(3, 13, 4, 2, _snow);
      px.r(5, 14, 2, 1, _snowSh);
      if (t.christmas) {
        px.r(3, 9, 4, 4, _red);
        px.r(3, 9, 4, 1, _redHi);
        px.r(4, 9, 2, 4, _gold);
        px.r(3, 11, 4, 1, _gold);
        px.p(4, 8, _goldHi);
        px.p(5, 8, _gold);
      }
    } else if (t.season == GardenSeason.autumn) {
      px.p(4, 8, _aut);
      px.p(5, 12, _autRed);
    }
    px.outline(_k);
    return px.c;
  }

  // Yön 2 (18×10, ax=9, ay=9): 180° dönmüş görünüm — kıvrık uç SOLDA!
  final px = GPx.size(18, 10, t.soft);
  px.r(3, 8, 13, 1, runner);
  px.p(2, 7, runnerHi);
  px.p(1, 6, runnerHi);
  px.p(1, 5, runner);
  px.p(2, 4, runnerDk);
  for (final x in const [5, 9, 13]) {
    px.p(x, 7, _woodDk);
  }
  px.r(3, 5, 13, 2, _wood);
  px.r(3, 5, 13, 1, _woodLt);
  for (final x in const [4, 8, 12]) {
    px.p(x, 5, _woodDk);
  }
  if (t.winter) {
    _snowCap(px, 6, 4, 9);
    if (t.christmas) {
      px.r(8, 2, 4, 2, _red);
      px.r(10, 2, 1, 2, _gold);
      px.p(9, 1, _goldHi);
      px.p(10, 1, _gold);
    }
  } else if (t.season == GardenSeason.autumn) {
    px.p(7, 4, _aut);
    px.p(11, 4, _autRed);
  }
  px.outline(_k);
  return px.c;
}

// ═══════════════════════════════════════════════════════════════════════════
// 9. PİKNİK ÖRTÜSÜ (picnic) — Seviyesiz; yön 1 (14×32, derinlemesine) ve yön 2 (30×14, arka)
// ═══════════════════════════════════════════════════════════════════════════

PixelCanvas _paintPicnic(int dir, GardenTime t) {
  if (dir == 1) {
    // Yan görünüm (14×32, ax=7, ay=31): örtü + sepet derinlemesine uzanır!
    // Sepet üst-solda konumlanır (asimetrik 3/4 yerleşim -> yön 1 ve 3 net ayrılır!).
    final px = GPx.size(14, 32, t.soft);
    if (t.winter) {
      // Kış: uzunlamasına katlanmış dolgun kırmızı ekose örtü + yumuşak kar yastığı
      px.r(2, 9, 10, 19, _redDk);
      px.r(2, 9, 2, 19, _creamMid);
      px.r(11, 9, 1, 19, _redDp);
      px.p(4, 8, _cream);
      px.p(9, 28, _creamMid);
      for (var y = 10; y <= 26; y++) {
        for (var x = 4; x <= 10; x++) {
          final gx = (x ~/ 2).isEven;
          final gy = (y ~/ 2).isEven;
          px.p(
            x,
            y,
            (gx && gy)
                ? _red
                : ((gx || gy) ? const Color(0xFFFF9AA6) : _creamHi),
          );
        }
      }
      // Yumuşak yuvarlak kar yastığı (üst-sol)
      px.ellipse(6.0, 15.5, 2.8, 5.2, _snow);
      px.ellipse(5.5, 14.5, 1.8, 3.6, _white);
      px.r(7, 17, 2, 4, _snowSh);
      if (t.christmas) {
        px.r(6, 23, 3, 2, _pine);
        px.p(7, 23, _red);
        px.p(8, 24, _redHi);
      }
      px.outline(_k);
      return px.c;
    }

    // İlkbahar / Yaz / Sonbahar: derinliğe uzanan geniş pötikare örtü (x=2..11, y=5..29)
    for (var y = 5; y <= 29; y++) {
      final f = (y - 5) / 24.0;
      final x0 = (2.6 - f * 1.1).round();
      final x1 = (11.2 + f * 0.9).round();
      for (var x = x0; x <= x1; x++) {
        final gx = ((x - 1) ~/ 2).isEven;
        final gy = ((y - 5) ~/ 2).isEven;
        Color col;
        if (gx && gy) {
          col = y == 29 ? _redDk : _red;
        } else if (gx || gy) {
          col = y == 29 ? _red : const Color(0xFFFF9AA6);
        } else {
          col = y == 29 ? _creamMid : _creamHi;
        }
        if (x == x1) col = _redDk;
        px.p(x, y, col);
      }
    }
    // Püsküller (üst ve alt kenar)
    for (var x = 3; x <= 10; x += 2) {
      px.p(x, 4, _cream);
      px.p(x, 30, _creamMid);
    }

    // Üst-solda yan dönmüş hasır piknik sepeti (x=2..8, y=5..14 — sağda örtü görünür!)
    px.r(4, 3, 3, 1, _woodLt);
    px.p(3, 4, _wood);
    px.p(7, 4, _woodDk);
    px.r(2, 5, 7, 2, _strawLt);
    px.r(2, 5, 4, 1, _strawHi);
    px.r(7, 5, 2, 2, _wood);
    px.r(4, 6, 3, 2, _creamHi);
    for (var y = 7; y <= 13; y++) {
      for (var x = 2; x <= 8; x++) {
        if (y == 7 && x >= 4 && x <= 6) continue;
        final weave = (x + y).isEven;
        var col = weave ? _straw : _wood;
        if (x <= 3 && weave) col = _strawLt;
        if (x >= 7) col = _woodDk;
        if (y == 13) col = _woodDp;
        px.p(x, y, col);
      }
    }

    // Alt-sağda porselen tabak ve mevsimsel yiyecek (y=18..23)
    px.ellipse(8.0, 20.5, 2.8, 2.1, const Color(0xFF6B809A));
    px.ellipse(7.9, 20.2, 2.2, 1.6, _white);
    switch (t.season) {
      case GardenSeason.spring:
        px.r(7, 19, 2, 2, _red);
        px.p(7, 19, _redHi);
        px.p(9, 20, _leafLt);
      case GardenSeason.summer:
        px.r(6, 20, 4, 1, _leafDk);
        px.r(7, 19, 2, 1, _red);
        px.p(7, 19, _redHi);
      case GardenSeason.autumn:
        px.r(6, 20, 4, 1, _strawDk);
        px.r(7, 19, 2, 1, _autLt);
      case GardenSeason.winter:
        break;
    }

    // Alt-solda minik seramik fincan (y=25..27)
    px.r(4, 25, 2, 2, const Color(0xFF8AA8C8));
    px.p(4, 25, _white);
    px.p(5, 26, const Color(0xFF5A7290));

    px.outline(_k);
    return px.c;
  }

  // Yön 2 (30×14, ax=15, ay=13): 180° arka görünüm —
  // sepet sağ-önde (arka yüzü görünür), tabak ve fincan sol-arkada!
  final px = GPx.size(30, 14, t.soft);
  if (t.winter) {
    px.r(6, 10, 18, 3, _redDk);
    px.r(6, 10, 18, 1, _creamMid);
    px.r(6, 12, 18, 1, _redDp);
    px.p(5, 12, _creamMid);
    px.p(24, 12, _cream);
    for (var y = 6; y <= 9; y++) {
      final inset = y == 6 ? 2 : (y == 7 ? 1 : 0);
      for (var x = 7 + inset; x <= 22 - inset; x++) {
        final gx = (x ~/ 2).isEven;
        final gy = (y - 6).isEven;
        px.p(
          x,
          y,
          (gx && gy) ? _red : ((gx || gy) ? const Color(0xFFFF9AA6) : _creamHi),
        );
      }
    }
    // Kar yastığı ters köşede (sağ-üst)
    px.r(13, 4, 8, 1, _white);
    px.r(11, 5, 11, 2, _snow);
    px.r(11, 5, 6, 1, _white);
    px.r(17, 6, 5, 1, _snowSh);
    px.r(18, 7, 4, 1, _snow);
    if (t.christmas) {
      px.r(8, 7, 3, 2, _pine);
      px.p(9, 7, _red);
      px.p(8, 8, _redHi);
    }
    px.outline(_k);
    return px.c;
  }

  // Pötikare örtü
  for (var y = 5; y <= 12; y++) {
    final f = (y - 5) / 7.0;
    final x0 = (6.0 - f * 4.0).round();
    final x1 = (23.0 + f * 4.0).round();
    for (var x = x0; x <= x1; x++) {
      final gx = ((x - 2) ~/ 2).isEven;
      final gy = ((y - 5) ~/ 2).isEven;
      Color col;
      if (gx && gy) {
        col = y == 12 ? _redDk : _red;
      } else if (gx || gy) {
        col = y == 12 ? _red : const Color(0xFFFF9AA6);
      } else {
        col = y == 12 ? _creamMid : _creamHi;
      }
      if (x == x1) col = _redDk;
      px.p(x, y, col);
    }
  }
  for (var y = 6; y <= 11; y += 2) {
    final f = (y - 5) / 7.0;
    px.p((6.0 - f * 4.0).round() - 1, y, _cream);
    px.p((23.0 + f * 4.0).round() + 1, y, _creamMid);
  }

  // Sol-arkada porselen tabak ve fincan
  px.ellipse(11.0, 7.6, 3.4, 1.8, const Color(0xFF6B809A));
  px.ellipse(10.9, 7.3, 2.8, 1.3, _white);
  switch (t.season) {
    case GardenSeason.spring:
      px.r(10, 6, 2, 1, _red);
      px.p(10, 6, _redHi);
      px.p(12, 7, _leafLt);
    case GardenSeason.summer:
      px.r(9, 7, 4, 1, _leafDk);
      px.r(10, 6, 2, 1, _red);
    case GardenSeason.autumn:
      px.r(9, 7, 4, 1, _strawDk);
      px.r(10, 6, 2, 1, _autLt);
    case GardenSeason.winter:
      break;
  }
  px.r(5, 8, 2, 2, const Color(0xFF8AA8C8));
  px.p(5, 8, _white);

  // Sağ-önde arkadan görünen hasır sepet (kapak menteşeleri arkada!)
  px.r(18, 3, 5, 1, _woodLt);
  px.p(17, 4, _wood);
  px.p(23, 4, _woodDk);
  px.r(16, 5, 9, 2, _strawLt);
  px.r(16, 5, 5, 1, _strawHi);
  px.r(22, 5, 3, 2, _wood);
  // Arka kapak menteşeleri
  px.p(18, 7, _woodDp);
  px.p(22, 7, _woodDp);
  for (var y = 7; y <= 10; y++) {
    for (var x = 16; x <= 24; x++) {
      final weave = (x + y).isEven;
      var col = weave ? _straw : _wood;
      if (x <= 17 && weave) col = _strawLt;
      if (x >= 23) col = _woodDk;
      if (y == 10) col = _woodDp;
      px.p(x, y, col);
    }
  }
  px.p(18, 7, _iron);
  px.p(22, 7, _iron);

  px.outline(_k);
  return px.c;
}
