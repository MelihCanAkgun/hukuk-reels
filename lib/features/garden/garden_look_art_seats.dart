// Görünüş çizimleri (seats): bench, heartBench, swing, hammock, picketFence,
// hedge. Sözleşme: garden_look.dart, garden_facing.dart.
//
// Her tür için 5 yükseltme seviyesi (L1 bugünkü sade görünüm → L5 görkemli
// final tasarımı) ve 3 çizim yönü (0 ön, 1 sağ yan [önü sağa bakar], 2 arka;
// yön 3 çağıranda aynalanır).

import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_look.dart';
import 'garden_px.dart';
import 'garden_shop_kinds.dart';
import 'garden_time.dart';

/// Bu dosyanın türleri için [kind]'ın [variant] varyantını [dir] (0 ön,
/// 1 sağ yan, 2 arka) yönünde, [level] (1..5) seviyesinde çizer; tam
/// `lookBox(kind, dir)` boyutunda. Bu dosyanın türü değilse null.
PixelCanvas? paintSeatsLook(
    String kind, int variant, int dir, int level, GardenTime t) {
  if (!_kSeatsKinds.contains(kind)) return null;
  final spec = gardenKind(kind);
  if (spec == null) return null;
  final v = spec.variants <= 1
      ? 0
      : ((variant % spec.variants) + spec.variants) % spec.variants;
  final lv = level.clamp(1, kLookMaxLevel);
  final d = (dir == 1 || dir == 2) ? dir : 0;
  final box = lookBox(kind, d);
  final px = GPx.size(box.w, box.h, t.soft);

  switch (kind) {
    case 'bench':
      _paintBench(px, d, lv, t);
    case 'heartBench':
      _paintHeartBench(px, d, lv, t);
    case 'swing':
      _paintSwing(px, d, lv, t);
    case 'hammock':
      _paintHammock(px, d, lv, t);
    case 'picketFence':
      _paintPicketFence(px, v, d, lv, t);
    case 'hedge':
      _paintHedge(px, v, d, lv, t);
  }
  return px.c;
}

const Set<String> _kSeatsKinds = {
  'bench',
  'heartBench',
  'swing',
  'hammock',
  'picketFence',
  'hedge',
};

// ── Ortak palet (garden_extras / garden_decor_built / garden_decor_nature uyumlu) ──

const _k = Color(0xFF2E2018);
const _shadow = Color(0x3820140A);

// Sıcak meşe ahşap
const _woodHi = Color(0xFFE2B07E);
const _woodLt = Color(0xFFD19A68);
const _wood = Color(0xFFB07A4C);
const _woodDk = Color(0xFF7A4A2E);
const _woodDp = Color(0xFF5A3420);

// Rustik koyu kabuk / kütük
const _barkLt = Color(0xFF8C5B38);
const _bark = Color(0xFF6B4226);
const _barkDk = Color(0xFF4D2D19);

// Park yeşili boyalı ahşap (L2 bank / aksan)
const _parkHi = Color(0xFF74C286);
const _park = Color(0xFF448E56);
const _parkDk = Color(0xFF2B663A);
const _parkDp = Color(0xFF1D4828);

// Sıcak krem-beyaz boyalı ahşap
const _creamHi = Color(0xFFFFFCF2);
const _cream = Color(0xFFF3EBDC);
const _creamMid = Color(0xFFDCD0BC);
const _creamDk = Color(0xFFB8A994);

// Taş (gündüz sıcak kireçtaşı, kışın serin gri)
const _stHi = Color(0xFFDFD8C8);
const _stLt = Color(0xFFC8C0B0);
const _stMd = Color(0xFFA59C8C);
const _stDk = Color(0xFF7D7567);
const _stDp = Color(0xFF595247);

const _stWinHi = Color(0xFFBAC4D4);
const _stWinLt = Color(0xFF98A3B6);
const _stWinMd = Color(0xFF788396);
const _stWinDk = Color(0xFF5A6476);
const _stWinDp = Color(0xFF3E4656);

// Mermer (L5)
const _mrbHi = Color(0xFFFFFEFA);
const _mrb = Color(0xFFF2ECE2);
const _mrbMid = Color(0xFFD8D0C4);
const _mrbDk = Color(0xFFB0A698);

// Gül mermeri (L5 v1)
const _pmrbHi = Color(0xFFFFF4F6);
const _pmrb = Color(0xFFF5DFE4);
const _pmrbMid = Color(0xFFDDBCC4);
const _pmrbDk = Color(0xFFB6929C);

// Tuğla / pişmiş toprak
const _brickHi = Color(0xFFD67A62);
const _brick = Color(0xFFB45A44);
const _brickDk = Color(0xFF7E3A2A);

// Sedir kiremit (L3 salıncak çatısı)
const _shingleHi = Color(0xFFC28254);
const _shingle = Color(0xFF9C5E3A);
const _shingleDk = Color(0xFF703E24);
const _shingleDp = Color(0xFF502A18);

// Döküm demir
const _ironHi = Color(0xFF767488);
const _iron = Color(0xFF424052);
const _ironDk = Color(0xFF282636);

// Pirinç ve Altın
const _brassHi = Color(0xFFF6DC86);
const _brass = Color(0xFFC89A3A);
const _brassDk = Color(0xFF8A621E);

const _goldHi = Color(0xFFFFF5B8);
const _gold = Color(0xFFFFC533);
const _goldDk = Color(0xFFC6841A);

// Romantik pembe / yakut / kadife / adaçayı
const _roseHi = Color(0xFFFFD0E2);
const _rose = Color(0xFFFF6E9C);
const _roseDk = Color(0xFFD03E6E);
const _roseDp = Color(0xFF94244C);

const _redHi = Color(0xFFFF8290);
const _red = Color(0xFFE23A4A);
const _redDk = Color(0xFFB02636);
const _redDp = Color(0xFF781826);

const _sageHi = Color(0xFF9AC898);
const _sage = Color(0xFF649A68);
const _sageDk = Color(0xFF3E6E46);

// Halat & saman
const _ropeHi = Color(0xFFF2DC9E);
const _rope = Color(0xFFD9BC84);
const _ropeDk = Color(0xFFA68652);

// Kar ve buz
const _white = Color(0xFFFFFFFF);
const _snow = Color(0xFFF2F7FD);
const _snowSh = Color(0xFFC3D3EA);

// Yaprak & mevsimler
const _leafHi = Color(0xFF94DC68);
const _leafLt = Color(0xFF7FD15E);
const _leaf = Color(0xFF58B14C);
const _leafDk = Color(0xFF3C8A36);
const _leafDp = Color(0xFF245A24);

const _pineLt = Color(0xFF4CA864);
const _pine = Color(0xFF2F7D4A);
const _pineDk = Color(0xFF1F5A34);

const _autHi = Color(0xFFFFD662);
const _autLt = Color(0xFFF4AE36);
const _aut = Color(0xFFE07F28);
const _autDk = Color(0xFFBD531F);
const _autRed = Color(0xFFC43A22);

// Işıklar ve parlayan taşlar
const _glowCore = Color(0xFFFFFBE0);
const _glow = Color(0xFFFFC867);
const _glowHalo = Color(0x48FFD870);

const _gemDayHi = Color(0xFFFFC8DC);
const _gemDay = Color(0xFFE83868);
const _gemLitCore = Color(0xFFFFF4FA);
const _gemLit = Color(0xFFFF6EA4);
const _gemHalo = Color(0x4CFF6E9C);

// ── Yardımcı renk / çizim fonksiyonları ──

Color _dk(Color c, [double k = .26]) =>
    Color.lerp(c, const Color(0xFF000000), k)!;
Color _lt(Color c, [double k = .32]) =>
    Color.lerp(c, const Color(0xFFFFFFFF), k)!;

(Color hi, Color lt, Color md, Color dk, Color dp) _stone(GardenTime t) =>
    t.winter
        ? (_stWinHi, _stWinLt, _stWinMd, _stWinDk, _stWinDp)
        : (_stHi, _stLt, _stMd, _stDk, _stDp);

(Color hi, Color md, Color dk, Color dp) _foliage(GardenTime t) =>
    switch (t.season) {
      GardenSeason.spring => (_leafHi, _leaf, _leafDk, _leafDp),
      GardenSeason.summer => (
          _leafLt,
          const Color(0xFF40943C),
          _leafDk,
          _leafDp
        ),
      GardenSeason.autumn => (_autHi, _aut, _autDk, const Color(0xFF7A2E14)),
      GardenSeason.winter => (_pineLt, _pine, _pineDk, const Color(0xFF143C26)),
    };

(Color hi, Color md, Color dk) _bloom(GardenTime t, {bool alt = false}) =>
    switch (t.season) {
      GardenSeason.spring => alt
          ? (_goldHi, _gold, _goldDk)
          : (const Color(0xFFFFE4F0), const Color(0xFFFF82B2), _roseDk),
      GardenSeason.summer =>
        alt ? (_goldHi, _gold, _goldDk) : (_roseHi, _rose, _roseDk),
      GardenSeason.autumn =>
        alt ? (_autHi, _autLt, _autDk) : (_redHi, _autRed, _redDp),
      GardenSeason.winter => (_redHi, _red, _redDk),
    };

void _snowCap(GPx px, int x, int y, int w) {
  if (w <= 0) return;
  px.r(x, y, w, 1, _snow);
  px.r(x, y, max(1, (w * 2) ~/ 3), 1, _white);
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

void _gem(GPx px, int x, int y, GardenTime t, {bool wide = false}) {
  final w = wide ? 2 : 1;
  if (t.dark) {
    px.lit(x - 1, y, 1, 1, _gemHalo);
    px.lit(x + w, y, 1, 1, _gemHalo);
    px.lit(x, y - 1, w, 1, _gemHalo);
    px.lit(x, y + 1, w, 1, _gemHalo);
    px.lit(x, y, w, 1, _gemLit);
    px.lit(x, y, 1, 1, _gemLitCore);
  } else {
    px.r(x, y, w, 1, _gemDay);
    px.p(x, y, _gemDayHi);
  }
}

/// 5×4 kalp tacı (altın çerçeveli veya düz yakut).
void _heartCrest(GPx px, int cx, int topY, GardenTime t,
    {bool goldFrame = true}) {
  if (goldFrame) {
    px.r(cx - 2, topY, 5, 1, _gold);
    px.p(cx - 2, topY, _goldHi);
    px.p(cx + 2, topY, _goldDk);
    px.r(cx - 2, topY + 1, 5, 2, _gold);
    px.p(cx + 2, topY + 2, _goldDk);
    px.r(cx - 1, topY + 3, 3, 1, _goldDk);
    px.p(cx, topY + 4, _gold);
  }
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

/// 3×3 küçük kalp.
void _microHeart(GPx px, int cx, int topY, {bool gold = false}) {
  final hi = gold ? _goldHi : _roseHi;
  final md = gold ? _gold : _red;
  final dk = gold ? _goldDk : _redDk;
  px.p(cx - 1, topY, hi);
  px.p(cx + 1, topY, md);
  px.r(cx - 1, topY + 1, 3, 1, md);
  px.p(cx - 1, topY + 1, hi);
  px.p(cx + 1, topY + 1, dk);
  px.p(cx, topY + 2, dk);
}

/// Küçük asılı fener gövdesi (dış hattan önce çizilir); ışığı [ _lanternLight ]
/// ile dış hattan sonra eklenir.
void _lanternBody(GPx px, int x, int y, GardenTime t, {bool gold = false}) {
  final hi = gold ? _goldHi : _ironHi;
  final md = gold ? _gold : _iron;
  final dk = gold ? _goldDk : _ironDk;
  px.r(x, y, 3, 1, md);
  px.p(x, y, hi);
  px.r(x, y + 1, 1, 2, md);
  px.r(x + 2, y + 1, 1, 2, dk);
  px.r(x, y + 3, 3, 1, dk);
  px.p(x + 1, y + 3, md);
  px.r(x + 1, y + 1, 1, 2, const Color(0xFFD8ECF6));
  px.p(x + 1, y + 1, _white);
  if (t.winter) _snowCap(px, x, y, 3);
}

void _lanternLight(GPx px, int x, int y, GardenTime t) {
  if (t.dark) {
    px.lit(x - 1, y + 1, 5, 2, _glowHalo);
    px.lit(x, y + 1, 3, 2, _glow);
    px.lit(x + 1, y + 1, 1, 2, _glowCore);
  }
}

void _flowerPot(GPx px, int x, int y, GardenTime t) {
  final (lfHi, lf, lfDk, _) = _foliage(t);
  final (flHi, fl, flDk) = _bloom(t);
  // Saksı gövdesi (4×4, y..y+3).
  px.r(x, y, 4, 1, _brickHi);
  px.p(x + 3, y, _brickDk);
  px.r(x, y + 1, 4, 2, _brick);
  px.p(x, y + 1, _brickHi);
  px.r(x + 3, y + 1, 1, 2, _brickDk);
  px.r(x + 1, y + 3, 2, 1, _brickDk);
  // Yaprak ve çiçekler.
  px.r(x, y - 1, 4, 1, lfDk);
  px.p(x + 1, y - 1, lf);
  px.p(x + 2, y - 1, lfHi);
  px.p(x, y - 2, lf);
  px.p(x + 1, y - 2, flHi);
  px.p(x + 2, y - 2, fl);
  px.p(x + 3, y - 2, flDk);
  if (t.winter) {
    _snowCap(px, x, y - 1, 4);
    px.p(x + 2, y - 2, _red);
  }
}

void _groundShadow(GPx px, int x, int y, int w) {
  // Yalnız boş piksellerin altına hafif gölge düşürmek yerine doğrudan zemin
  // satırına yarı saydam şerit (dış hattan sonra çizilir).
  px.r(x, y, w, 1, _shadow);
}

// ═══════════════════════════════════════════════════════════════════════════
// 1. BANK (`bench`): ön/arka 32×26 (ax=16,ay=25), yan 18×38 (ax=9,ay=37)
// ═══════════════════════════════════════════════════════════════════════════

void _paintBench(GPx px, int dir, int lv, GardenTime t) {
  if (dir == 1) {
    _benchSide(px, lv, t);
  } else if (dir == 2) {
    _benchBack(px, lv, t);
  } else {
    _benchFront(px, lv, t);
  }
}

void _benchFront(GPx px, int lv, GardenTime t) {
  // Orijinal alan: x = 3..28, y = 10..25 (ayak satırı y = 24..25).
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (lfHi, lf, lfDk, lfDp) = _foliage(t);
  final (flHi, fl, flDk) = _bloom(t);

  switch (lv) {
    case 1:
      // L1: Bugünkü klasik ahşap çıtalı, döküm demir ayaklı park bankı.
      for (final x in const [8, 23]) {
        px.r(x, 12, 1, 7, _ironDk);
        px.r(x, 21, 1, 3, _ironDk);
      }
      px.r(6, 12, 20, 2, _wood);
      px.r(6, 12, 20, 1, _woodLt);
      px.p(11, 13, _woodDk);
      px.r(6, 15, 20, 2, _wood);
      px.r(6, 15, 20, 1, _woodLt);
      px.r(6, 16, 20, 1, _woodDk);
      for (final x in const [8, 23]) {
        px.p(x, 13, _ironHi);
        px.p(x, 16, _ironHi);
      }
      // Oturak.
      px.r(5, 18, 22, 3, _wood);
      px.r(5, 18, 22, 1, _woodDk);
      px.r(5, 19, 22, 1, _woodLt);
      px.r(5, 20, 22, 1, _woodDk);
      px.r(26, 19, 1, 2, _woodDp);
      // Yan demir kolçaklar ve ayaklar.
      px.r(5, 17, 3, 1, _ironHi);
      px.p(4, 18, _ironHi);
      px.r(5, 18, 1, 3, _iron);
      px.r(6, 20, 2, 4, _iron);
      px.r(6, 20, 1, 4, _ironHi);
      px.r(5, 24, 2, 1, _ironDk);

      px.r(24, 17, 3, 1, _ironHi);
      px.p(27, 18, _iron);
      px.r(26, 18, 1, 3, _iron);
      px.r(24, 20, 2, 4, _iron);
      px.r(25, 20, 1, 4, _ironDk);
      px.r(25, 24, 2, 1, _ironDk);
      px.r(8, 21, 16, 1, _ironDk);

      if (t.winter) {
        px.r(7, 11, 7, 1, _white);
        px.r(17, 11, 7, 1, _white);
        px.r(6, 12, 20, 1, _snow);
        px.r(21, 12, 5, 1, _snowSh);
        px.r(6, 18, 20, 1, _white);
        px.r(6, 19, 20, 1, _snow);
        px.r(17, 19, 9, 1, _snowSh);
      }
      if (t.christmas) {
        px.r(18, 17, 6, 5, _red);
        px.r(18, 17, 6, 1, _redHi);
        px.r(20, 17, 1, 5, _pine);
        px.r(18, 19, 6, 1, _pine);
        px.p(20, 19, _gold);
        px.r(18, 22, 6, 1, _redDk);
        px.p(18, 22, _goldHi);
        px.p(20, 22, _gold);
        px.p(22, 22, _goldHi);
      }
      px.outline(_k);

    case 2:
      // L2: Park yeşili boyalı çıtalı bank, yüksek kavisli sırtlık, kalın kolçak,
      // pirinç başlıklar ve taş ayak altlıkları.
      // Taş altlıklar.
      px.r(4, 23, 5, 2, stMd);
      px.r(4, 23, 3, 1, stHi);
      px.r(23, 23, 5, 2, stMd);
      px.r(23, 23, 3, 1, stLt);
      // Kavisli park yeşili sırtlık (y = 9..17).
      px.r(9, 9, 14, 1, _parkHi);
      px.r(6, 10, 20, 7, _park);
      px.r(6, 10, 20, 1, _parkHi);
      px.r(6, 16, 20, 1, _parkDp);
      // Dikey çıta aralıkları.
      for (var x = 8; x <= 23; x += 3) {
        px.r(x, 11, 1, 5, _parkDk);
        px.r(x + 1, 11, 1, 5, _parkHi);
      }
      // Yan direkler + pirinç topuzlar.
      for (final x in const [5, 25]) {
        px.r(x, 10, 2, 13, _parkDk);
        px.r(x, 10, 1, 13, _park);
        px.r(x, 9, 2, 1, _brass);
        px.p(x, 9, _brassHi);
      }
      // Oturak ve kalın boyalı kolçaklar.
      px.r(4, 17, 24, 4, _park);
      px.r(4, 17, 24, 1, _parkHi);
      px.r(4, 19, 24, 1, _parkDk);
      px.r(4, 20, 24, 1, _parkDp);
      // Kolçaklar.
      px.r(3, 15, 3, 2, _parkHi);
      px.r(3, 16, 3, 1, _parkDk);
      px.r(4, 17, 2, 6, _park);
      px.p(4, 15, _brassHi);
      px.r(26, 15, 3, 2, _park);
      px.r(26, 16, 3, 1, _parkDp);
      px.r(26, 17, 2, 6, _parkDk);
      px.p(27, 15, _brass);
      px.r(7, 21, 18, 1, _parkDp);

      if (t.winter) {
        _snowCap(px, 8, 9, 16);
        _snowCap(px, 6, 17, 20);
        _snowCap(px, 3, 15, 3);
        _snowCap(px, 26, 15, 3);
      }
      px.outline(_k);

    case 3:
      // L3: Oyma taş ayaklı, minderli, iki yanında çiçek saksılı bahçe bankı.
      // İki yanda çiçek saksıları (yan payı kullanır: x=1..4 ve x=27..30).
      _flowerPot(px, 1, 21, t);
      _flowerPot(px, 27, 21, t);

      // Taş ayaklar ve kaide.
      for (final x in const [5, 23]) {
        px.r(x, 18, 4, 7, stMd);
        px.r(x, 18, 1, 7, stHi);
        px.r(x + 1, 18, 1, 7, stLt);
        px.r(x + 3, 18, 1, 7, stDk);
        px.r(x - 1, 23, 6, 2, stDk);
        px.r(x - 1, 23, 4, 1, stLt);
      }
      // Kemerli ahşap sırtlık (y = 8..16).
      px.r(11, 8, 10, 1, _woodHi);
      px.r(8, 9, 16, 1, _woodHi);
      px.r(6, 10, 20, 7, _wood);
      px.r(6, 10, 20, 1, _woodLt);
      for (var x = 8; x <= 23; x += 3) {
        px.r(x, 11, 1, 5, _woodDk);
      }
      px.r(6, 15, 20, 1, _woodDk);
      // Pirinç sırtlık arması.
      px.r(15, 10, 2, 2, _brass);
      px.p(15, 10, _brassHi);

      // Taş oturak kaidesi + yumuşak krem-adaçayı minder ve kırlent.
      px.r(5, 18, 22, 3, stLt);
      px.r(5, 18, 22, 1, stHi);
      px.r(5, 20, 22, 1, stDk);
      px.r(7, 16, 18, 3, _cream);
      px.r(7, 16, 18, 1, _creamHi);
      px.r(7, 18, 18, 1, _sage);
      for (final tx in const [11, 16, 20]) {
        px.p(tx, 17, _creamDk);
      }
      // Sağ kırlent.
      px.r(21, 14, 4, 3, _sage);
      px.r(21, 14, 3, 1, _sageHi);
      px.p(24, 16, _sageDk);
      // Yan taş kolçaklar.
      px.r(5, 14, 2, 4, stLt);
      px.p(5, 14, stHi);
      px.r(25, 14, 2, 4, stMd);
      px.p(26, 14, stDk);

      if (t.winter) {
        _snowCap(px, 10, 8, 12);
        _snowCap(px, 7, 16, 14);
      }
      px.outline(_k);

    case 4:
      // L4: Ferforje kıvrımlı romantik bank, gül kadife minder, sol sarmaşık
      // güller ve sağda asılı fener direği!
      // Sağdaki ferforje fener direği (y = 3..24).
      px.r(27, 4, 2, 20, _iron);
      px.r(27, 4, 1, 20, _ironHi);
      px.r(26, 23, 4, 2, _ironDk);
      px.r(26, 3, 4, 1, _ironHi);
      px.p(29, 4, _ironHi);
      px.p(29, 5, _iron);
      _lanternBody(px, 28, 6, t, gold: false);

      // Kemerli ferforje sırtlık (y = 6..16).
      px.r(10, 6, 11, 1, _ironHi);
      px.r(7, 7, 17, 1, _iron);
      px.r(5, 8, 2, 16, _iron);
      px.r(5, 8, 1, 16, _ironHi);
      px.r(24, 8, 2, 16, _iron);
      px.r(25, 8, 1, 16, _ironDk);
      // Ferforje iç kafes & kıvrımlar.
      px.r(7, 9, 17, 1, _ironDk);
      for (final x in const [8, 12, 15, 19, 22]) {
        px.r(x, 8, 1, 8, _iron);
      }
      px.p(10, 10, _ironHi);
      px.p(17, 10, _ironHi);
      px.p(13, 12, _ironHi);
      // Ortada yakut kalp madalyon.
      _microHeart(px, 15, 8);

      // Sol sütunda tırmanan güller.
      px.r(3, 11, 3, 6, lfDk);
      px.p(3, 12, lf);
      px.p(4, 10, lfHi);
      px.p(4, 14, lf);
      px.p(3, 11, flHi);
      px.p(4, 11, fl);
      px.p(4, 15, fl);
      px.p(3, 15, flHi);
      px.p(6, 8, lf);
      px.p(7, 7, fl);

      // Kadife pembe/kırmızı minder + iki silindir yastık.
      px.r(5, 18, 21, 3, _ironDk);
      px.r(5, 18, 21, 1, _ironHi);
      px.r(7, 16, 17, 3, _rose);
      px.r(7, 16, 17, 1, _roseHi);
      px.r(7, 18, 17, 1, _roseDk);
      for (final tx in const [11, 15, 19]) {
        px.p(tx, 17, _roseDp);
      }
      // Yastıklar.
      px.r(7, 14, 3, 3, _red);
      px.p(7, 14, _redHi);
      px.r(21, 14, 3, 3, _red);
      px.p(21, 14, _redHi);
      // Kıvrık ayaklar ve kolçaklar.
      px.r(3, 14, 3, 2, _ironHi);
      px.p(3, 15, _iron);
      px.r(25, 14, 2, 2, _ironHi);
      px.r(4, 23, 4, 2, _ironDk);
      px.r(23, 23, 4, 2, _ironDk);
      px.r(7, 21, 17, 1, _iron);

      if (t.winter) {
        _snowCap(px, 10, 6, 11);
        _snowCap(px, 8, 16, 15);
      }
      px.outline(_k);
      _lanternLight(px, 28, 6, t);

    default:
      // L5: Efsanevi güllü kameriye kanopili aşk koltuğu, altın kalp tacı ve
      // peri ışıkları (tam pay: y = 0..25, x = 1..30).
      // Mermer kaide ve 4 fildişi-altın kameriye sütunu.
      px.r(3, 23, 26, 2, _mrbMid);
      px.r(3, 23, 16, 1, _mrbHi);
      px.r(20, 23, 9, 2, _mrbDk);
      px.r(3, 24, 26, 1, _mrbDk);

      // Arka kafes direkler.
      for (final x in const [4, 26]) {
        px.r(x, 8, 2, 15, _mrb);
        px.r(x, 8, 1, 15, _mrbHi);
        px.r(x + 1, 8, 1, 15, _mrbDk);
        px.r(x, 8, 2, 1, _gold);
        px.r(x, 22, 2, 1, _goldDk);
      }
      // Yan bağlanmış pembe ipek perdeler.
      px.r(2, 9, 2, 10, _rose);
      px.r(2, 9, 1, 9, _roseHi);
      px.r(3, 13, 2, 1, _gold); // perde bağı
      px.r(2, 15, 3, 5, _roseDk);
      px.r(28, 9, 2, 10, _rose);
      px.r(29, 9, 1, 9, _roseDk);
      px.r(27, 13, 2, 1, _gold);
      px.r(27, 15, 3, 5, _roseDp);

      // Arka fildişi-altın sırtlık kafesi ve kadife aşk koltuğu.
      px.r(6, 11, 20, 6, _creamMid);
      for (var x = 7; x <= 24; x += 3) {
        px.r(x, 11, 1, 6, _goldDk);
      }
      px.r(6, 11, 20, 1, _gold);
      // Kadife koltuk minderi ve altın püskül.
      px.r(6, 17, 20, 4, _red);
      px.r(6, 17, 20, 1, _redHi);
      px.r(6, 19, 20, 1, _redDk);
      px.r(6, 20, 20, 1, _gold);
      for (var x = 7; x <= 24; x += 3) {
        px.p(x, 20, _goldHi);
        px.p(x, 21, _goldDk);
      }
      // Kalpli yastıklar.
      px.r(8, 14, 4, 3, _rose);
      px.p(9, 14, _roseHi);
      px.r(20, 14, 4, 3, _rose);
      px.p(21, 14, _roseHi);
      px.r(14, 14, 4, 3, _creamHi);
      px.p(15, 15, _red);
      px.p(16, 15, _red);

      // Üst güllü kanopi çatısı (y = 3..9, organik yapraklı kemer silueti).
      px.r(9, 3, 14, 1, lfHi);
      px.r(6, 4, 20, 2, lf);
      px.r(6, 4, 10, 1, lfHi);
      px.r(3, 5, 26, 3, lf);
      px.r(4, 5, 11, 2, lfHi);
      px.r(2, 7, 28, 2, lfDk);
      px.r(20, 6, 9, 2, lfDp);
      // Altın saçak pervazı.
      px.r(3, 8, 26, 1, _gold);
      px.r(3, 8, 13, 1, _goldHi);
      px.r(20, 8, 9, 1, _goldDk);
      // Kanopide güller.
      for (final (rx, ry) in const [
        (5, 6),
        (9, 4),
        (13, 6),
        (19, 5),
        (23, 6),
        (26, 7),
      ]) {
        px.p(rx, ry, flHi);
        px.p(rx + 1, ry, fl);
        px.p(rx, ry + 1, flDk);
      }
      // Tepe altın kalp tacı (y = 0..4).
      _heartCrest(px, 16, 0, t, goldFrame: true);

      if (t.winter) {
        _snowCap(px, 6, 4, 7);
        _snowCap(px, 19, 4, 7);
        _snowCap(px, 2, 7, 5);
        _snowCap(px, 25, 7, 5);
      }
      px.outline(_k);

      // Parlayan yakut taş ve peri ışıkları.
      _gem(px, 16, 1, t);
      for (final (lx, ly, r) in const [
        (5, 9, false),
        (9, 10, true),
        (13, 9, false),
        (19, 9, false),
        (23, 10, true),
        (27, 9, false),
      ]) {
        _fairyLight(px, lx, ly, t, rose: r);
      }
      if (t.dark) {
        px.c.glow(16.0, 11.0, 13.0, 5.0, const Color(0xFFFFD688), 0.25,
            steps: 2);
      }
  }
  _groundShadow(px, 4, 25, 24);
}

void _benchSide(GPx px, int lv, GardenTime t) {
  // Sağ yan (18×38, ax=9, ay=37): eşyanın ÖNÜ SAĞA bakar!
  // Yani sırtlık SOLDA (x=4..6), oturak SAĞA uzanır (x=7..13), derinlik y=15..36.
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (lfHi, lf, lfDk, lfDp) = _foliage(t);
  final (flHi, fl, flDk) = _bloom(t);

  switch (lv) {
    case 1:
      // L1: Klasik bank yandan görünüm.
      // Üst (arka) ve alt (ön) demir ayak & kolçak çifti.
      px.r(5, 16, 7, 2, _ironDk);
      px.r(6, 17, 1, 2, _iron);
      px.r(11, 17, 1, 2, _ironDk);
      // Sırtlık çıtaları (solda dikey şerit, y=13..33).
      px.r(5, 13, 2, 20, _wood);
      px.r(5, 13, 1, 20, _woodLt);
      px.r(6, 13, 1, 20, _woodDk);
      // Oturak (sağa uzanan dikey tahta şerit, y=17..34).
      px.r(7, 17, 5, 17, _wood);
      px.r(7, 17, 2, 17, _woodLt);
      px.r(11, 17, 1, 17, _woodDk);
      // Ön kenar yüksekliği (kalınlık) ve ön (alt) demir kolçak & ayaklar.
      px.r(7, 33, 5, 2, _woodDk);
      px.r(5, 31, 8, 2, _ironHi);
      px.r(5, 32, 8, 1, _iron);
      px.r(5, 33, 2, 4, _iron);
      px.p(5, 33, _ironHi);
      px.r(11, 33, 2, 4, _ironDk);
      px.p(11, 33, _iron);
      px.r(7, 35, 4, 1, _ironDk);

      if (t.winter) {
        px.r(5, 13, 2, 18, _snow);
        px.r(5, 13, 1, 12, _white);
        px.r(7, 18, 4, 14, _snow);
        px.r(7, 18, 2, 10, _white);
      }
      if (t.christmas) {
        px.r(7, 26, 5, 5, _red);
        px.r(9, 26, 1, 5, _pine);
        px.r(7, 28, 5, 1, _pine);
        px.p(9, 28, _gold);
      }
      px.outline(_k);

    case 2:
      // L2: Park yeşili boyalı bank yandan görünüm.
      // Taş altlıklar (arka ve ön).
      px.r(4, 16, 9, 2, stMd);
      px.r(4, 35, 10, 2, stMd);
      px.r(4, 35, 5, 1, stHi);
      // Yüksek park yeşili sırtlık (solda, y=11..33).
      px.r(4, 11, 3, 22, _park);
      px.r(4, 11, 1, 22, _parkHi);
      px.r(6, 11, 1, 22, _parkDk);
      for (var y = 14; y <= 30; y += 4) {
        px.p(5, y, _parkDk);
      }
      // Pirinç direk başları (arka ve ön).
      px.r(4, 10, 2, 2, _brass);
      px.p(4, 10, _brassHi);
      px.r(4, 30, 2, 2, _brass);
      px.p(4, 30, _brassHi);
      // Park yeşili oturak (sağda, y=16..34).
      px.r(7, 16, 6, 18, _park);
      px.r(7, 16, 2, 18, _parkHi);
      px.r(12, 16, 1, 18, _parkDk);
      px.r(7, 33, 6, 2, _parkDp);
      // Kalın boyalı ön kolçak ve ayaklar.
      px.r(5, 31, 9, 2, _parkHi);
      px.r(5, 32, 9, 1, _parkDk);
      px.r(5, 33, 2, 3, _park);
      px.r(11, 33, 2, 3, _parkDk);
      px.p(12, 31, _brassHi);

      if (t.winter) {
        px.r(4, 12, 2, 18, _snow);
        px.r(7, 17, 5, 14, _snow);
        px.r(7, 17, 2, 10, _white);
      }
      px.outline(_k);

    case 3:
      // L3: Taş ayaklı, minderli, uçlarda saksılı bank yandan görünüm.
      // Arka saksı (arka köşe zeminde, sağ tarafta yere oturur).
      _flowerPot(px, 10, 14, t);
      // Sırtlık (solda ahşap kavisli, y=11..33).
      px.r(4, 11, 3, 22, _wood);
      px.r(4, 11, 1, 22, _woodHi);
      px.r(6, 11, 1, 22, _woodDk);
      px.r(3, 18, 1, 8, _woodHi); // orta kavis çıkıntısı
      // Taş oturak tabanı + krem/adaçayı minder.
      px.r(7, 17, 7, 17, stLt);
      px.r(7, 33, 7, 2, stDk);
      px.r(7, 18, 6, 14, _cream);
      px.r(7, 18, 2, 14, _creamHi);
      px.r(12, 18, 1, 14, _sage);
      for (final ty in const [21, 25, 29]) {
        px.p(10, ty, _creamDk);
      }
      // Kırlent.
      px.r(7, 28, 3, 4, _sage);
      px.r(7, 28, 1, 4, _sageHi);
      // Ön taş ayak & kolçak.
      px.r(4, 30, 10, 2, stHi);
      px.r(4, 32, 3, 5, stMd);
      px.r(4, 32, 1, 5, stHi);
      px.r(11, 32, 3, 5, stDk);
      // Ön saksı (sağ alt köşede).
      _flowerPot(px, 13, 33, t);

      if (t.winter) {
        px.r(4, 12, 2, 18, _snow);
        px.r(7, 19, 5, 9, _white);
      }
      px.outline(_k);

    case 4:
      // L4: Ferforje bank + gül kadife minder + arka köşede fener direği.
      // Fener direği (arka solda yükselir, y=3..18, fener sağa sarkar).
      px.r(4, 4, 2, 14, _iron);
      px.r(4, 4, 1, 14, _ironHi);
      px.r(4, 3, 6, 1, _ironHi);
      px.p(9, 4, _iron);
      _lanternBody(px, 8, 5, t, gold: false);

      // Ferforje sırtlık (solda, güller sarılı, y=11..33).
      px.r(3, 11, 3, 22, _iron);
      px.r(3, 11, 1, 22, _ironHi);
      px.r(2, 18, 1, 8, _ironHi); // üst kavis
      for (final (ry, c) in const [(14, 0), (20, 1), (26, 0)]) {
        px.r(2, ry, 3, 2, lfDk);
        px.p(3, ry, c == 0 ? flHi : fl);
        px.p(4, ry + 1, fl);
      }
      // Kadife oturak minderi (sağa bakan, y=16..34).
      px.r(6, 16, 8, 18, _rose);
      px.r(6, 16, 3, 18, _roseHi);
      px.r(13, 16, 1, 18, _roseDk);
      for (final ty in const [19, 24, 29]) {
        px.p(10, ty, _roseDp);
      }
      // Yastıklar.
      px.r(6, 17, 3, 3, _red);
      px.p(6, 17, _redHi);
      px.r(6, 29, 3, 3, _red);
      px.p(6, 29, _redHi);
      // Ön ferforje kolçak & ayaklar.
      px.r(4, 31, 10, 2, _ironHi);
      px.r(4, 32, 10, 1, _ironDk);
      px.r(4, 33, 2, 4, _iron);
      px.r(12, 33, 2, 4, _ironDk);
      px.r(6, 35, 6, 1, _ironDk);

      if (t.winter) {
        px.r(7, 20, 5, 9, _snow);
        px.r(7, 20, 2, 7, _white);
      }
      px.outline(_k);
      _lanternLight(px, 8, 5, t);

    default:
      // L5: Efsanevi kanopili aşk koltuğu yandan görünüm (tam pay: y=0..37).
      // Mermer taban kaidesi ve 4 fildişi-altın sütun.
      px.r(3, 35, 12, 2, _mrbMid);
      px.r(3, 35, 6, 1, _mrbHi);
      px.r(3, 15, 2, 21, _mrb);
      px.r(3, 15, 1, 21, _mrbHi);
      px.r(13, 16, 2, 20, _mrbDk);
      px.r(13, 16, 1, 20, _mrb);
      // İçeride sağa bakan kırmızı kadife koltuk (alt yarıda net görünür!).
      px.r(5, 19, 2, 16, _creamMid); // sırtlık
      px.r(5, 19, 1, 16, _goldDk);
      px.r(7, 20, 6, 14, _red);
      px.r(7, 20, 2, 14, _redHi);
      px.r(12, 20, 1, 14, _redDk);
      px.r(7, 33, 6, 2, _gold); // altın püskül
      px.r(7, 21, 3, 3, _roseHi);
      px.r(7, 29, 3, 3, _roseHi);
      // Ön köşede bağlanmış gül ipek perde.
      px.r(13, 21, 2, 12, _rose);
      px.r(14, 21, 1, 12, _roseDk);
      px.r(13, 26, 2, 1, _gold);
      // Üst eğimli güllü kameriye kanopisi (y=4..21, iki yamaçlı çatı + kemerli saçak!).
      for (var y = 4; y <= 20; y++) {
        final taper = y <= 6 ? (6 - y) : (y >= 18 ? (y - 18) : 0);
        final x0 = 1 + taper, x1 = 15 - taper;
        for (var x = x0; x <= x1; x++) {
          Color col;
          if (x < 7) {
            col = ((x * 3 + y * 5) % 4 == 0) ? lfHi : lf;
          } else if (x <= 10) {
            col = ((x + y * 2) % 5 == 0) ? lfHi : lf;
          } else {
            col = ((x * 2 + y * 3) % 4 == 0) ? lfDp : lfDk;
          }
          if (x == 8) col = lfHi; // mahya sırtı
          if (t.winter && y >= 5 && y <= 18 && x >= x0 + 1 && x <= x1 - 1) {
            col = x < 9 ? _white : _snowSh;
          }
          px.p(x, y, col);
        }
      }
      // Altın ön/sağ saçak şeridi ve kameriye kirişleri.
      px.r(2, 20, 14, 2, _gold);
      px.r(2, 20, 8, 1, _goldHi);
      px.r(14, 6, 2, 15, _gold);
      px.r(14, 6, 1, 15, _goldHi);
      // Güller kanopide.
      for (final (rx, ry) in const [(4, 8), (10, 10), (5, 15), (11, 16)]) {
        px.p(rx, ry, flHi);
        px.p(rx + 1, ry, fl);
      }
      // Tepe altın kalp tacı (y=0..4).
      _heartCrest(px, 8, 0, t, goldFrame: true);

      px.outline(_k);
      _gem(px, 8, 1, t);
      for (final (lx, ly, r) in const [
        (15, 8, false),
        (15, 13, true),
        (15, 18, false),
        (8, 22, true),
        (12, 22, false),
      ]) {
        _fairyLight(px, lx, ly, t, rose: r);
      }
      if (t.dark) {
        px.c.glow(11.0, 22.0, 6.0, 6.0, const Color(0xFFFFD688), 0.28,
            steps: 2);
      }
  }
  _groundShadow(px, 4, 37, 10);
}

void _benchBack(GPx px, int lv, GardenTime t) {
  // Arka görünüm (32×26): sırtlığın ARKASI, arka destek demirleri, oturak gizli.
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (lfHi, lf, lfDk, lfDp) = _foliage(t);
  final (flHi, fl, flDk) = _bloom(t);

  switch (lv) {
    case 1:
      // Sırtlık çıtalarının arkası (hafif daha koyu gölgeli).
      px.r(6, 12, 20, 2, _wood);
      px.r(6, 12, 20, 1, _woodLt);
      px.r(6, 13, 20, 1, _woodDk);
      px.r(6, 15, 20, 2, _woodDk);
      px.r(6, 15, 20, 1, _wood);
      // Oturak altı arka kenar.
      px.r(5, 19, 22, 2, _woodDp);
      // İki kalın arka dikey demir omurga (arkadan bakıldığı hemen anlaşılır!).
      for (final x in const [8, 22]) {
        px.r(x, 11, 2, 14, _iron);
        px.r(x, 11, 1, 14, _ironHi);
        px.r(x + 1, 11, 1, 14, _ironDk);
      }
      px.r(5, 17, 2, 7, _ironDk);
      px.r(25, 17, 2, 7, _ironDk);
      px.r(8, 21, 16, 2, _ironDk);

      if (t.winter) {
        px.r(6, 11, 20, 2, _snow);
        px.r(7, 11, 10, 1, _white);
      }
      if (t.christmas) {
        // Battaniye arkada sol uçta görünür (aynalı konum).
        px.r(8, 17, 6, 4, _redDk);
        px.r(10, 17, 1, 4, _pineDk);
      }
      px.outline(_k);

    case 2:
      px.r(4, 23, 5, 2, stMd);
      px.r(23, 23, 5, 2, stDk);
      px.r(9, 9, 14, 1, _parkHi);
      px.r(6, 10, 20, 10, _parkDk);
      px.r(6, 10, 20, 1, _park);
      // Arkada X-çapraz destek çıtaları.
      px.line(7, 11, 15, 18, _parkDp);
      px.line(24, 11, 16, 18, _parkDp);
      px.r(6, 18, 20, 2, _parkDp);
      for (final x in const [5, 25]) {
        px.r(x, 10, 2, 14, _park);
        px.r(x + 1, 10, 1, 14, _parkDp);
        px.r(x, 9, 2, 1, _brass);
        px.p(x, 9, _brassHi);
      }
      px.r(7, 21, 18, 1, _parkDp);
      if (t.winter) _snowCap(px, 8, 9, 16);
      px.outline(_k);

    case 3:
      _flowerPot(px, 1, 21, t);
      _flowerPot(px, 27, 21, t);
      for (final x in const [5, 23]) {
        px.r(x, 16, 4, 9, stMd);
        px.r(x, 16, 1, 9, stLt);
        px.r(x + 3, 16, 1, 9, stDk);
        px.r(x - 1, 23, 6, 2, stDk);
      }
      // Arka ahşap pano ve dikey destek kayıtları.
      px.r(11, 8, 10, 1, _woodLt);
      px.r(8, 9, 16, 1, _wood);
      px.r(6, 10, 20, 10, _woodDk);
      px.r(8, 11, 16, 7, _wood);
      px.r(15, 10, 2, 10, _woodDp);
      px.r(6, 18, 20, 2, stDk);
      if (t.winter) _snowCap(px, 10, 8, 12);
      px.outline(_k);

    case 4:
      // Fener direği arkadan bakınca SOLDA!
      px.r(3, 4, 2, 20, _iron);
      px.r(3, 4, 1, 20, _ironHi);
      px.r(2, 23, 4, 2, _ironDk);
      px.r(2, 3, 4, 1, _ironHi);
      _lanternBody(px, 1, 6, t, gold: false);

      px.r(11, 6, 11, 1, _ironHi);
      px.r(8, 7, 17, 1, _iron);
      px.r(6, 8, 2, 16, _iron);
      px.r(25, 8, 2, 16, _ironDk);
      for (final x in const [9, 13, 16, 20, 23]) {
        px.r(x, 8, 1, 10, _ironDk);
      }
      px.r(7, 17, 19, 3, _roseDk);
      px.r(7, 19, 19, 2, _ironDk);
      // Güller sağ sütunda (ön soldakinin arkası).
      px.r(26, 11, 3, 6, lfDk);
      px.p(27, 11, fl);
      px.p(26, 15, flHi);
      px.r(5, 23, 4, 2, _ironDk);
      px.r(24, 23, 4, 2, _ironDk);
      if (t.winter) _snowCap(px, 11, 6, 11);
      px.outline(_k);
      _lanternLight(px, 1, 6, t);

    default:
      // L5 arka: güllü kanopinin ve fildişi kafesin arkası.
      px.r(3, 23, 26, 2, _mrbDk);
      px.r(3, 23, 14, 1, _mrbMid);
      for (final x in const [4, 26]) {
        px.r(x, 8, 2, 15, _mrbMid);
        px.r(x, 8, 1, 15, _mrb);
        px.r(x, 8, 2, 1, _gold);
      }
      // Arka kafes + sarmaşık güller.
      px.r(6, 10, 20, 12, _creamDk);
      for (var x = 8; x <= 23; x += 3) {
        px.r(x, 10, 1, 12, _goldDk);
      }
      for (var y = 13; y <= 19; y += 3) {
        px.r(6, y, 20, 1, _goldDk);
      }
      // Arkada perdeler ve güller.
      px.r(2, 9, 2, 11, _roseDk);
      px.r(28, 9, 2, 11, _roseDp);
      for (final (rx, ry) in const [(9, 13), (15, 16), (21, 12)]) {
        px.r(rx, ry, 2, 2, lfDk);
        px.p(rx, ry, fl);
      }
      // Kanopi çatısı.
      px.r(7, 3, 18, 2, lfDk);
      px.r(4, 5, 24, 3, lf);
      px.r(2, 7, 28, 2, lfDp);
      px.r(3, 8, 26, 1, _goldDk);
      _heartCrest(px, 16, 0, t, goldFrame: true);
      if (t.winter) {
        _snowCap(px, 5, 4, 8);
        _snowCap(px, 19, 4, 8);
      }
      px.outline(_k);
      _gem(px, 16, 1, t);
      if (t.dark) {
        for (final (lx, ly) in const [(8, 9), (16, 9), (24, 9)]) {
          _fairyLight(px, lx, ly, t);
        }
      }
  }
  _groundShadow(px, 4, 25, 24);
}

// ═══════════════════════════════════════════════════════════════════════════
// 2. KALPLİ BANK (`heartBench`): ön/arka 32×28 (ax=16,ay=27), yan 18×40
// ═══════════════════════════════════════════════════════════════════════════

const _heartMask = [
  '.XX..XX.',
  'XXXXXXXX',
  'XXXXXXXX',
  '.XXXXXX.',
  '..XXXX..',
  '...XX...',
];

void _paintHeartBench(GPx px, int dir, int lv, GardenTime t) {
  if (dir == 1) {
    _heartBenchSide(px, lv, t);
  } else if (dir == 2) {
    _heartBenchBack(px, lv, t);
  } else {
    _heartBenchFront(px, lv, t);
  }
}

void _heartBenchFront(GPx px, int lv, GardenTime t) {
  // Orijinal alan: x = 3..28, y = 10..27 (ayak y = 26..27).
  final heartCol = t.season == GardenSeason.spring ? _rose : _red;
  final heartHi = t.season == GardenSeason.spring ? _roseHi : _redHi;
  final heartDk = t.season == GardenSeason.spring ? _roseDk : _redDk;
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (lfHi, lf, lfDk, lfDp) = _foliage(t);
  final (flHi, fl, _) = _bloom(t);

  switch (lv) {
    case 1:
      // L1: Bugünkü kalpli bank.
      for (final x in const [6, 24]) {
        px.r(x, 22, 2, 5, _woodDk);
      }
      px.r(4, 21, 24, 2, _wood);
      px.r(4, 21, 24, 1, _woodLt);
      px.r(6, 12, 2, 9, _wood);
      px.r(24, 12, 2, 9, _wood);
      px.r(6, 12, 20, 1, _woodLt);
      px.r(8, 13, 16, 7, _cream);
      px.r(8, 19, 16, 1, _creamMid);
      for (var y = 0; y < _heartMask.length; y++) {
        for (var x = 0; x < 8; x++) {
          if (_heartMask[y][x] == 'X') px.p(12 + x, 13 + y, heartCol);
        }
      }
      px.p(13, 14, heartHi);
      if (t.winter) {
        _snowCap(px, 6, 11, 20);
        px.r(5, 20, 9, 1, _snow);
        px.r(19, 20, 7, 1, _snow);
      } else if (t.season == GardenSeason.autumn) {
        px.p(9, 20, _aut);
        px.p(21, 20, _autRed);
      }
      px.outline(_k);

    case 2:
      // L2: Boyalı krem & gül-ahşap yüksek oymalı kalp taçlı bank + pembe minder.
      for (final x in const [5, 24]) {
        px.r(x, 21, 3, 6, _creamMid);
        px.r(x, 21, 1, 6, _creamHi);
        px.r(x + 2, 21, 1, 6, _creamDk);
      }
      // Yükselen oymalı sırtlık (y = 9..20).
      px.r(11, 9, 10, 2, _creamHi);
      px.r(7, 11, 18, 10, _cream);
      px.r(7, 11, 18, 1, _creamHi);
      px.r(7, 19, 18, 1, _creamDk);
      // Yan krem direkler ve pembe topuzlar.
      for (final x in const [5, 25]) {
        px.r(x, 11, 2, 10, _creamMid);
        px.r(x, 11, 1, 10, _creamHi);
        px.r(x, 10, 2, 1, _rose);
        px.p(x, 10, _roseHi);
      }
      // Büyük gölgeli kalp + tepede minik altın nokta.
      for (var y = 0; y < _heartMask.length; y++) {
        for (var x = 0; x < 8; x++) {
          if (_heartMask[y][x] == 'X') {
            px.p(12 + x, 12 + y, x > 5 ? heartDk : heartCol);
          }
        }
      }
      px.p(13, 13, heartHi);
      px.p(14, 13, heartHi);
      px.r(15, 9, 2, 1, _brassHi);
      // Oturak ve yumuşak pembe minder.
      px.r(4, 21, 24, 2, _creamMid);
      px.r(6, 19, 20, 2, _rose);
      px.r(6, 19, 20, 1, _roseHi);
      px.r(6, 21, 20, 1, _roseDk);
      // Kıvrık kolçaklar.
      px.r(3, 17, 3, 2, _creamHi);
      px.r(3, 18, 2, 4, _creamMid);
      px.r(26, 17, 3, 2, _cream);
      px.r(27, 18, 2, 4, _creamDk);

      if (t.winter) {
        _snowCap(px, 11, 9, 10);
        _snowCap(px, 7, 19, 18);
      }
      px.outline(_k);

    case 3:
      // L3: Çift loblu gerçek kalp biçimli sırtlık + taş ayaklar + iki yan çiçeklik!
      _flowerPot(px, 1, 23, t);
      _flowerPot(px, 27, 23, t);
      for (final x in const [5, 23]) {
        px.r(x, 20, 4, 7, stMd);
        px.r(x, 20, 1, 7, stHi);
        px.r(x + 3, 20, 1, 7, stDk);
        px.r(x - 1, 25, 6, 2, stDk);
      }
      // Çift loblu kalp-siluet sırtlık (y = 8..19)!
      px.r(9, 8, 5, 2, _woodHi);
      px.r(18, 8, 5, 2, _woodHi);
      px.r(7, 10, 18, 9, _wood);
      px.r(8, 10, 16, 8, _cream);
      // Kalp lobları dolgusu.
      px.r(10, 9, 4, 2, _creamHi);
      px.r(18, 9, 4, 2, _creamHi);
      // İçte büyük parlak kalp.
      for (var y = 0; y < _heartMask.length; y++) {
        for (var x = 0; x < 8; x++) {
          if (_heartMask[y][x] == 'X') {
            px.p(12 + x, 11 + y, x > 5 ? heartDk : heartCol);
          }
        }
      }
      px.r(13, 12, 2, 1, heartHi);
      // Yakut minder ve yan yastıklar.
      px.r(5, 20, 22, 3, stLt);
      px.r(7, 18, 18, 3, _red);
      px.r(7, 18, 18, 1, _redHi);
      px.r(7, 20, 18, 1, _redDk);
      px.r(7, 16, 3, 3, _rose);
      px.p(7, 16, _roseHi);
      px.r(22, 16, 3, 3, _rose);
      px.p(22, 16, _roseHi);

      if (t.winter) {
        _snowCap(px, 9, 8, 5);
        _snowCap(px, 18, 8, 5);
        _snowCap(px, 10, 18, 12);
      }
      px.outline(_k);

    case 4:
      // L4: Ferforje & güllü DEV KALP KEMERİ + iki asılı fener + kadife koltuk!
      // Dev kalp kemeri (y = 3..24, x = 2..29).
      // Sol ve sağ kemer lobları:
      px.line(4, 14, 4, 25, _iron);
      px.line(5, 14, 5, 25, _ironHi);
      px.line(26, 14, 26, 25, _ironHi);
      px.line(27, 14, 27, 25, _ironDk);
      // Üst çift loblu kalp kemeri.
      px.r(7, 3, 6, 2, _ironHi);
      px.r(19, 3, 6, 2, _ironHi);
      px.r(4, 5, 4, 9, _iron);
      px.r(24, 5, 4, 9, _iron);
      px.r(12, 5, 3, 2, _iron);
      px.r(17, 5, 3, 2, _iron);
      px.r(15, 6, 2, 3, _ironHi); // kalp çentiği!
      // Güllü sarmaşıklar kemer boyunca.
      for (final (vx, vy) in const [
        (4, 7),
        (7, 3),
        (11, 4),
        (20, 4),
        (24, 3),
        (26, 7),
        (3, 12),
        (27, 12),
      ]) {
        px.r(vx, vy, 2, 2, lf);
        px.p(vx, vy, lfHi);
        px.p(vx + 1, vy + 1, fl);
      }
      // İki asılı fener kemerin içinden sarkar.
      _lanternBody(px, 7, 7, t, gold: false);
      _lanternBody(px, 22, 7, t, gold: false);

      // İçte kadife kalpli koltuk.
      px.r(8, 13, 16, 7, _cream);
      for (var y = 0; y < _heartMask.length; y++) {
        for (var x = 0; x < 8; x++) {
          if (_heartMask[y][x] == 'X') px.p(12 + x, 13 + y, heartCol);
        }
      }
      px.p(13, 14, heartHi);
      px.r(6, 20, 20, 3, _rose);
      px.r(6, 20, 20, 1, _roseHi);
      px.r(6, 22, 20, 1, _roseDk);
      px.r(5, 23, 22, 1, _ironDk);
      px.r(3, 25, 5, 2, _ironDk);
      px.r(24, 25, 5, 2, _ironDk);

      if (t.winter) {
        _snowCap(px, 7, 3, 6);
        _snowCap(px, 19, 3, 6);
        _snowCap(px, 8, 20, 16);
      }
      px.outline(_k);
      _lanternLight(px, 7, 7, t);
      _lanternLight(px, 22, 7, t);

    default:
      // L5: Efsanevi MERMER & ALTIN KALP ÇARDAK TAHTI (tam pay: y=0..27)!
      // Mermer basamaklı kaide.
      px.r(2, 25, 28, 2, _mrbMid);
      px.r(2, 25, 16, 1, _mrbHi);
      px.r(20, 25, 10, 2, _mrbDk);
      // Mermer sütunlar & ipek perdeler.
      for (final x in const [3, 26]) {
        px.r(x, 9, 3, 16, _mrb);
        px.r(x, 9, 1, 16, _mrbHi);
        px.r(x + 2, 9, 1, 16, _mrbDk);
        px.r(x, 9, 3, 1, _gold);
        px.r(x, 24, 3, 1, _goldDk);
      }
      px.r(1, 10, 2, 13, _rose);
      px.r(1, 10, 1, 12, _roseHi);
      px.r(2, 16, 2, 1, _gold);
      px.r(29, 10, 2, 13, _roseDk);
      px.r(28, 16, 2, 1, _gold);

      // Üst dev kalp biçimli güllü-altın kubbe (y = 2..11, net çift lob çentiği)!
      px.ellipse(10.5, 6.2, 5.8, 3.6, lf);
      px.ellipse(21.5, 6.2, 5.8, 3.6, lf);
      px.ellipse(9.5, 5.2, 4.2, 2.3, lfHi);
      px.ellipse(22.5, 7.0, 4.4, 2.4, lfDk);
      px.r(14, 7, 4, 3, lfDk);
      // Altın kalp kemer şeridi.
      px.r(6, 9, 20, 1, _gold);
      px.r(6, 9, 10, 1, _goldHi);
      px.r(14, 8, 4, 2, _goldHi);
      // Güller kubbede.
      for (final (rx, ry) in const [
        (7, 5),
        (11, 4),
        (20, 4),
        (24, 5),
        (5, 8),
        (26, 8),
      ]) {
        px.p(rx, ry, flHi);
        px.p(rx + 1, ry, fl);
      }
      // Tepe altın kalp tacı (y = 0..4).
      _heartCrest(px, 16, 0, t, goldFrame: true);

      // İçeride altın çerçeveli kraliyet kalp sırtlığı ve yakut koltuk.
      px.r(7, 13, 18, 7, _mrb);
      px.r(7, 13, 18, 1, _gold);
      for (var y = 0; y < _heartMask.length; y++) {
        for (var x = 0; x < 8; x++) {
          if (_heartMask[y][x] == 'X') px.p(12 + x, 14 + y, _red);
        }
      }
      px.p(13, 15, _redHi);
      px.r(6, 20, 20, 4, _red);
      px.r(6, 20, 20, 1, _redHi);
      px.r(6, 22, 20, 1, _redDk);
      px.r(6, 23, 20, 1, _gold);
      px.r(8, 17, 3, 3, _roseHi);
      px.r(21, 17, 3, 3, _roseHi);

      if (t.winter) {
        _snowCap(px, 7, 3, 7);
        _snowCap(px, 18, 3, 7);
      }
      px.outline(_k);
      _gem(px, 16, 1, t);
      _gem(px, 15, 16, t, wide: true);
      for (final (lx, ly, r) in const [
        (6, 10, false),
        (10, 11, true),
        (16, 10, false),
        (22, 11, true),
        (26, 10, false),
      ]) {
        _fairyLight(px, lx, ly, t, rose: r);
      }
  }
  _groundShadow(px, 4, 27, 24);
}

void _heartBenchSide(GPx px, int lv, GardenTime t) {
  // Sağ yan (18×40, ax=9, ay=39): sırtlık solda, oturak sağa bakar.
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (lfHi, lf, lfDk, lfDp) = _foliage(t);
  final (flHi, fl, _) = _bloom(t);
  final heartCol = t.season == GardenSeason.spring ? _rose : _red;

  switch (lv) {
    case 1:
      // L1: Ahşap kalpli bank yandan.
      px.r(5, 13, 2, 22, _wood);
      px.r(5, 13, 1, 22, _woodLt);
      px.r(6, 15, 1, 18, _cream);
      px.r(6, 21, 1, 6, heartCol);
      px.r(7, 19, 5, 17, _wood);
      px.r(7, 19, 2, 17, _woodLt);
      px.r(7, 35, 5, 2, _woodDk);
      px.r(5, 34, 2, 5, _woodDk);
      px.r(11, 35, 2, 4, _woodDk);
      if (t.winter) {
        px.r(5, 13, 2, 18, _snow);
        px.r(7, 20, 4, 13, _snow);
      }
      px.outline(_k);

    case 2:
      // L2: Yüksek oymalı krem sırtlık + pembe minder.
      px.r(4, 12, 3, 23, _cream);
      px.r(4, 12, 1, 23, _creamHi);
      px.r(3, 19, 1, 8, _creamHi); // orta taç yükseltisi
      px.r(6, 20, 1, 7, heartCol);
      px.r(7, 18, 6, 17, _rose);
      px.r(7, 18, 2, 17, _roseHi);
      px.r(12, 18, 1, 17, _roseDk);
      px.r(5, 33, 9, 2, _creamHi);
      px.r(5, 35, 2, 4, _creamMid);
      px.r(11, 35, 2, 4, _creamDk);
      px.p(4, 11, _roseHi);
      px.p(4, 32, _roseHi);
      if (t.winter) px.r(7, 19, 5, 13, _snow);
      px.outline(_k);

    case 3:
      // L3: Taş ayaklı kalp-siluet sırtlık + yakut minder + saksılar.
      _flowerPot(px, 10, 15, t);
      px.r(4, 12, 3, 23, _wood);
      px.r(3, 17, 1, 12, _woodHi);
      px.r(6, 20, 1, 8, heartCol);
      px.r(7, 19, 7, 16, _red);
      px.r(7, 19, 2, 16, _redHi);
      px.r(13, 19, 1, 16, _redDk);
      px.r(7, 30, 3, 4, _rose);
      px.r(4, 32, 10, 2, stHi);
      px.r(4, 34, 3, 5, stMd);
      px.r(11, 34, 3, 5, stDk);
      _flowerPot(px, 13, 35, t);
      if (t.winter) px.r(7, 20, 5, 10, _snow);
      px.outline(_k);

    case 4:
      // L4: Ferforje & güllü kemer bank yandan + asılı fener.
      // Kemer üstten sağa-sola kıvrılır.
      px.r(3, 6, 2, 32, _iron);
      px.r(3, 6, 1, 32, _ironHi);
      px.r(5, 4, 9, 2, _ironHi);
      px.r(13, 6, 2, 24, _iron);
      for (final (vx, vy) in const [
        (3, 9),
        (8, 4),
        (13, 10),
        (3, 22),
        (13, 22)
      ]) {
        px.r(vx, vy, 2, 2, lf);
        px.p(vx, vy, flHi);
      }
      _lanternBody(px, 9, 8, t, gold: false);
      // İçte koltuk.
      px.r(5, 15, 2, 19, _cream);
      px.r(6, 21, 1, 6, heartCol);
      px.r(7, 18, 7, 16, _rose);
      px.r(7, 18, 2, 16, _roseHi);
      px.r(5, 34, 9, 2, _ironHi);
      px.r(5, 36, 2, 3, _iron);
      px.r(12, 36, 2, 3, _ironDk);
      if (t.winter) {
        _snowCap(px, 5, 4, 9);
        px.r(7, 20, 5, 11, _snow);
      }
      px.outline(_k);
      _lanternLight(px, 9, 8, t);

    default:
      // L5: Grand Mermer & Altın Kalp Çardak Tahtı yandan (y=0..39).
      px.r(3, 37, 12, 2, _mrbMid);
      px.r(3, 37, 6, 1, _mrbHi);
      px.r(3, 16, 2, 21, _mrb);
      px.r(3, 16, 1, 21, _mrbHi);
      px.r(13, 17, 2, 20, _mrbDk);
      // İçte kraliyet koltuğu (net açık kemer altında sağa bakar!).
      px.r(5, 20, 2, 16, _mrb);
      px.r(6, 24, 1, 6, _red);
      px.r(7, 21, 6, 14, _red);
      px.r(7, 21, 2, 14, _redHi);
      px.r(7, 35, 6, 2, _gold);
      px.r(7, 22, 3, 3, _roseHi);
      // Yan ipek perde.
      px.r(13, 22, 2, 13, _rose);
      px.r(13, 28, 2, 1, _gold);
      // Üst eğimli kalp-çardak güllü kubbesi (y=4..22).
      for (var y = 4; y <= 21; y++) {
        final taper = y <= 6 ? (6 - y) : (y >= 19 ? (y - 19) : 0);
        final x0 = 1 + taper, x1 = 15 - taper;
        for (var x = x0; x <= x1; x++) {
          Color col = x < 8
              ? (((x * 3 + y * 5) % 4 == 0) ? lfHi : lf)
              : (((x * 2 + y * 3) % 4 == 0) ? lfDp : lfDk);
          if (x == 8) col = lfHi;
          if (t.winter && y >= 5 && y <= 19 && x >= x0 + 1 && x <= x1 - 1) {
            col = x < 9 ? _white : _snowSh;
          }
          px.p(x, y, col);
        }
      }
      px.r(2, 21, 14, 2, _gold);
      px.r(2, 21, 8, 1, _goldHi);
      px.r(14, 6, 2, 16, _gold);
      px.r(14, 6, 1, 16, _goldHi);
      for (final (rx, ry) in const [(4, 8), (10, 11), (5, 16), (11, 17)]) {
        px.p(rx, ry, flHi);
        px.p(rx + 1, ry, fl);
      }
      _heartCrest(px, 8, 0, t, goldFrame: true);
      px.outline(_k);
      _gem(px, 8, 1, t);
      for (final (lx, ly, r) in const [
        (15, 9, false),
        (15, 15, true),
        (15, 20, false),
        (8, 23, true),
        (12, 23, false),
      ]) {
        _fairyLight(px, lx, ly, t, rose: r);
      }
      if (t.dark) {
        px.c.glow(11.0, 23.0, 6.0, 6.0, const Color(0xFFFFD688), 0.28,
            steps: 2);
      }
  }
  _groundShadow(px, 4, 39, 10);
}

void _heartBenchBack(GPx px, int lv, GardenTime t) {
  // Arka görünüm (32×28): sırtlık arkası, oturak görünmez.
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (lfHi, lf, lfDk, _) = _foliage(t);
  final (flHi, fl, _) = _bloom(t);

  switch (lv) {
    case 1:
      for (final x in const [6, 24]) {
        px.r(x, 12, 2, 15, _woodDk);
        px.r(x, 12, 1, 15, _wood);
      }
      px.r(6, 12, 20, 1, _woodLt);
      px.r(8, 13, 16, 8, _creamMid);
      px.r(8, 20, 16, 2, _woodDk);
      // Arkada ahşap destek kayıtları.
      px.r(15, 13, 2, 8, _woodDk);
      px.r(8, 16, 16, 1, _woodDk);
      if (t.winter) _snowCap(px, 6, 11, 20);
      px.outline(_k);

    case 2:
      px.r(11, 9, 10, 2, _creamMid);
      px.r(7, 11, 18, 11, _creamMid);
      px.r(7, 11, 18, 1, _cream);
      px.r(15, 11, 2, 11, _creamDk);
      px.r(7, 16, 18, 1, _creamDk);
      for (final x in const [5, 25]) {
        px.r(x, 11, 2, 16, _creamDk);
        px.r(x, 10, 2, 1, _roseDk);
      }
      if (t.winter) _snowCap(px, 11, 9, 10);
      px.outline(_k);

    case 3:
      _flowerPot(px, 1, 23, t);
      _flowerPot(px, 27, 23, t);
      for (final x in const [5, 23]) {
        px.r(x, 19, 4, 8, stMd);
        px.r(x + 3, 19, 1, 8, stDk);
      }
      px.r(9, 8, 5, 2, _wood);
      px.r(18, 8, 5, 2, _wood);
      px.r(7, 10, 18, 12, _woodDk);
      px.r(9, 11, 14, 8, _wood);
      px.r(15, 10, 2, 11, _woodDp);
      if (t.winter) {
        _snowCap(px, 9, 8, 5);
        _snowCap(px, 18, 8, 5);
      }
      px.outline(_k);

    case 4:
      px.r(4, 14, 2, 12, _iron);
      px.r(26, 14, 2, 12, _ironDk);
      px.r(7, 3, 6, 2, _ironHi);
      px.r(19, 3, 6, 2, _ironHi);
      px.r(4, 5, 4, 9, _iron);
      px.r(24, 5, 4, 9, _ironDk);
      px.r(12, 5, 3, 2, _iron);
      px.r(17, 5, 3, 2, _iron);
      px.r(15, 6, 2, 3, _ironDk);
      for (final (vx, vy) in const [(5, 6), (25, 6), (10, 4), (20, 4)]) {
        px.r(vx, vy, 2, 2, lfDk);
        px.p(vx, vy, fl);
      }
      _lanternBody(px, 7, 7, t, gold: false);
      _lanternBody(px, 22, 7, t, gold: false);
      px.r(8, 13, 16, 10, _creamDk);
      px.r(15, 13, 2, 10, _ironDk);
      px.r(5, 22, 22, 2, _ironDk);
      if (t.winter) {
        _snowCap(px, 7, 3, 6);
        _snowCap(px, 19, 3, 6);
      }
      px.outline(_k);
      _lanternLight(px, 7, 7, t);
      _lanternLight(px, 22, 7, t);

    default:
      px.r(2, 25, 28, 2, _mrbDk);
      for (final x in const [3, 26]) {
        px.r(x, 9, 3, 16, _mrbMid);
        px.r(x, 9, 1, 16, _mrb);
        px.r(x, 9, 3, 1, _goldDk);
      }
      px.r(1, 10, 2, 13, _roseDk);
      px.r(29, 10, 2, 13, _roseDp);
      px.r(6, 12, 20, 13, _mrbMid);
      for (var x = 8; x <= 23; x += 3) {
        px.r(x, 12, 1, 12, _goldDk);
      }
      px.ellipse(11, 6.5, 6.2, 3.8, lfDk);
      px.ellipse(21, 6.5, 6.2, 3.8, lfDk);
      px.ellipse(11, 5.5, 4.4, 2.4, lf);
      px.r(6, 9, 20, 1, _goldDk);
      for (final (rx, ry) in const [(8, 5), (22, 5), (15, 15)]) {
        px.p(rx, ry, flHi);
        px.p(rx + 1, ry, fl);
      }
      _heartCrest(px, 16, 0, t, goldFrame: true);
      if (t.winter) {
        _snowCap(px, 7, 3, 7);
        _snowCap(px, 18, 3, 7);
      }
      px.outline(_k);
      _gem(px, 16, 1, t);
      if (t.dark) {
        _fairyLight(px, 8, 10, t);
        _fairyLight(px, 16, 10, t, rose: true);
        _fairyLight(px, 24, 10, t);
      }
  }
  _groundShadow(px, 4, 27, 24);
}

// ═══════════════════════════════════════════════════════════════════════════
// 3. SALINCAK (`swing`): ön/arka 36×38 (ax=18,ay=37), yan 20×44 (ax=10,ay=43)
// NOT: Oyun salıncağı satır dilimleyerek sallar (oturak+halatlar alt yarıda,
// çatı/üst kiriş üst satırlarda kalmalıdır).
// ═══════════════════════════════════════════════════════════════════════════

void _paintSwing(GPx px, int dir, int lv, GardenTime t) {
  if (dir == 1) {
    _swingSide(px, lv, t);
  } else if (dir == 2) {
    _swingBack(px, lv, t);
  } else {
    _swingFront(px, lv, t);
  }
}

void _swingFront(GPx px, int lv, GardenTime t) {
  // Orijinal alan: x = 3..32, y = 8..37 (üst pay y = 0..7, yan pay 0..2 / 33..35).
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (lfHi, lf, lfDk, _) = _foliage(t);
  final (flHi, fl, flDk) = _bloom(t);

  switch (lv) {
    case 1:
      // L1: Bugünkü klasik ahşap A-çerçeve halatlı salıncak.
      for (var y = 13; y <= 34; y++) {
        final f = (y - 13) / 21.0;
        final lx = (9.0 + f * 2.6).round();
        final rx = (26.0 - f * 2.6).round();
        px.r(lx, y, 2, 1, _woodDk);
        px.p(lx + 1, y, _woodDp);
        px.r(rx, y, 2, 1, _woodDk);
        px.p(rx + 1, y, _woodDp);
      }
      for (var y = 13; y <= 36; y++) {
        final f = (y - 13) / 23.0;
        final lx = (9.0 - f * 3.0).round();
        final rx = (26.0 + f * 3.0).round();
        px.r(lx, y, 2, 1, _wood);
        px.p(lx, y, _woodLt);
        px.p(lx + 1, y, _woodDk);
        px.r(rx, y, 2, 1, _wood);
        px.p(rx, y, _woodLt);
        px.p(rx + 1, y, _woodDk);
      }
      px.r(7, 24, 5, 2, _woodDk);
      px.r(7, 24, 5, 1, _wood);
      px.r(24, 24, 5, 2, _woodDk);
      px.r(24, 24, 5, 1, _wood);
      // Üst kiriş.
      px.r(6, 11, 24, 3, _wood);
      px.r(6, 11, 24, 1, _woodLt);
      px.r(6, 13, 24, 1, _woodDk);
      px.r(9, 11, 2, 3, _iron);
      px.p(9, 11, _ironHi);
      px.r(25, 11, 2, 3, _iron);
      px.p(25, 11, _ironHi);
      // Ahşap oturak (y = 29..31).
      px.r(13, 29, 10, 3, _wood);
      px.r(13, 29, 10, 1, _woodHi);
      px.r(13, 30, 10, 1, _woodLt);
      px.r(13, 31, 10, 1, _woodDk);

      if (t.winter) {
        _snowCap(px, 6, 10, 24);
        _snowCap(px, 13, 28, 10);
      } else if (t.season == GardenSeason.spring) {
        px.p(8, 17, lf);
        px.p(8, 16, fl);
      }
      px.outline(_k);
      // İnce halatlar dış hattan sonra.
      for (var y = 14; y <= 28; y++) {
        final c = y.isEven ? _ropeHi : _rope;
        px.p(14, y, c);
        px.p(21, y, c);
      }
      px.p(14, 14, _woodDp);
      px.p(21, 14, _woodDp);

    case 2:
      // L2: Boyalı krem & adaçayı direkli, zincirli, sırtlıklı bank salıncak.
      // Arka ve ön A-ayaklar.
      for (var y = 11; y <= 35; y++) {
        final f = (y - 11) / 24.0;
        final lx = (7.5 - f * 2.5).round();
        final rx = (27.5 + f * 2.5).round();
        px.r(lx, y, 2, 1, _cream);
        px.p(lx, y, _creamHi);
        px.p(lx + 1, y, _creamDk);
        px.r(rx, y, 2, 1, _cream);
        px.p(rx, y, _creamHi);
        px.p(rx + 1, y, _creamDk);
      }
      // Taş ayaklar.
      px.r(4, 34, 4, 3, stMd);
      px.r(4, 34, 2, 1, stHi);
      px.r(28, 34, 4, 3, stMd);
      px.r(28, 34, 2, 1, stLt);
      // Yan destek ve köşe payandaları.
      px.r(6, 22, 4, 2, _creamMid);
      px.r(26, 22, 4, 2, _creamMid);
      // Üst kalın çift katlı kiriş + pirinç uçlar.
      px.r(5, 9, 26, 3, _cream);
      px.r(5, 9, 26, 1, _creamHi);
      px.r(5, 11, 26, 1, _creamDk);
      px.r(4, 8, 28, 1, _sage);
      px.r(4, 8, 14, 1, _sageHi);
      px.p(4, 9, _brassHi);
      px.p(31, 9, _brass);
      // Sırtlıklı ve kolçaklı salıncak bankı (y = 24..31).
      px.r(11, 24, 14, 4, _sage);
      px.r(11, 24, 14, 1, _sageHi);
      for (var x = 13; x <= 22; x += 3) {
        px.r(x, 25, 1, 3, _sageDk);
      }
      px.r(10, 28, 16, 3, _cream);
      px.r(10, 28, 16, 1, _creamHi);
      px.r(10, 30, 16, 1, _creamDk);
      px.r(10, 26, 2, 3, _creamHi);
      px.r(24, 26, 2, 3, _creamMid);

      if (t.winter) {
        _snowCap(px, 4, 8, 28);
        _snowCap(px, 11, 24, 14);
      }
      px.outline(_k);
      // Metal zincirler (dış hattan sonra).
      for (var y = 12; y <= 27; y++) {
        final c = y.isEven ? _ironHi : _iron;
        px.p(12, y, c);
        px.p(23, y, c);
      }

    case 3:
      // L3: Sedir kiremitli sundurma çatılı, minderli veranda salıncağı!
      // Taş kaideli sağlam dikey direkler + küçük çiçeklikler.
      for (final x in const [5, 29]) {
        px.r(x, 11, 2, 24, _wood);
        px.r(x, 11, 1, 24, _woodLt);
        px.r(x + 1, 11, 1, 24, _woodDk);
        px.r(x - 1, 33, 4, 4, stMd);
        px.r(x - 1, 33, 2, 1, stHi);
        px.r(x + 2, 34, 1, 3, stDk);
      }
      px.r(7, 12, 2, 2, _woodDk);
      px.r(27, 12, 2, 2, _woodDk);
      // Kiremitli beşik çatı (y = 4..12).
      for (var y = 4; y <= 11; y++) {
        final inset = (11 - y) * 2 ~/ 3;
        final x0 = 2 + inset, x1 = 33 - inset;
        for (var x = x0; x <= x1; x++) {
          var col = y.isOdd ? _shingleDk : _shingle;
          if (y.isEven && x < 18) col = _shingleHi;
          if (x == x0 || x == x1 || y == 11) col = _shingleDp;
          if (t.winter && y <= 9) {
            col = y <= 6 ? _white : (x > 22 ? _snowSh : _snow);
          }
          px.p(x, y, col);
        }
      }
      px.r(4, 11, 28, 1, _woodDp);
      // Minderli veranda salıncağı (y = 24..31).
      px.r(10, 24, 16, 4, _wood);
      px.r(10, 24, 16, 1, _woodHi);
      for (var x = 12; x <= 23; x += 3) {
        px.r(x, 25, 1, 3, _woodDk);
      }
      px.r(10, 28, 16, 3, _cream);
      px.r(10, 28, 16, 1, _creamHi);
      px.r(10, 30, 16, 1, _sage);
      px.r(9, 26, 2, 4, _woodLt);
      px.r(25, 26, 2, 4, _woodDk);
      // Kırlent.
      px.r(21, 25, 3, 3, _sage);
      px.p(21, 25, _sageHi);
      // Taban çiçekleri.
      px.r(2, 34, 2, 2, lfDk);
      px.p(2, 33, flHi);
      px.r(32, 34, 2, 2, lfDk);
      px.p(33, 33, fl);

      px.outline(_k);
      for (var y = 12; y <= 27; y++) {
        final c = y.isEven ? _brassHi : _brass;
        px.p(11, y, c);
        px.p(24, y, c);
      }

    case 4:
      // L4: Ferforje & güllü kafesli, dalgalı gül tenteli ve çift fenerli salıncak!
      // Ferforje kafes yan sütunlar (y = 10..36).
      for (final x in const [4, 29]) {
        px.r(x, 11, 3, 25, _iron);
        px.r(x, 11, 1, 25, _ironHi);
        px.r(x + 2, 11, 1, 25, _ironDk);
        px.r(x - 1, 34, 5, 3, _ironDk);
        px.r(x - 1, 34, 2, 1, _ironHi);
        // Sütuna sarılan güller.
        for (var y = 14; y <= 28; y += 6) {
          px.r(x, y, 3, 2, lfDk);
          px.p(x + 1, y, flHi);
          px.p(x + 2, y + 1, fl);
        }
      }
      // Dalgalı gül-kırmızı tente çatısı (y = 3..11).
      for (var y = 3; y <= 10; y++) {
        final inset = (10 - y);
        final x0 = 2 + inset, x1 = 33 - inset;
        for (var x = x0; x <= x1; x++) {
          final stripe = ((x - 2) ~/ 3).isEven;
          Color col = stripe ? _rose : _cream;
          if (y <= 5) col = stripe ? _roseHi : _creamHi;
          if (y >= 9) col = stripe ? _roseDk : _creamMid;
          if (t.winter && y <= 8) col = y <= 5 ? _white : _snow;
          px.p(x, y, col);
        }
      }
      // Dalgalı tente saçağı.
      for (var x = 2; x <= 33; x++) {
        if (x % 3 != 0) px.p(x, 11, _roseDk);
      }
      // İki asılı fener.
      _lanternBody(px, 7, 12, t, gold: false);
      _lanternBody(px, 26, 12, t, gold: false);

      // Kadife minderli romantik salıncak (y = 24..31).
      px.r(10, 24, 16, 4, _iron);
      px.r(11, 25, 14, 3, _roseDk);
      px.r(10, 28, 16, 3, _rose);
      px.r(10, 28, 16, 1, _roseHi);
      px.r(10, 30, 16, 1, _roseDp);
      px.r(11, 25, 3, 3, _red);
      px.p(11, 25, _redHi);
      px.r(22, 25, 3, 3, _red);
      px.p(22, 25, _redHi);

      px.outline(_k);
      for (var y = 11; y <= 27; y++) {
        final c = y.isEven ? _ironHi : _iron;
        px.p(11, y, c);
        px.p(24, y, c);
      }
      _lanternLight(px, 7, 12, t);
      _lanternLight(px, 26, 12, t);

    default:
      // L5: Efsanevi YALDIZLI KRALİYET KANOPİ SALINCAK, perdeler, kalp tacı ve
      // peri ışıkları (tam pay: y = 0..37, x = 1..34)!
      // Mermer kaideli fildişi-altın sütunlar.
      for (final x in const [4, 29]) {
        px.r(x, 10, 3, 25, _mrb);
        px.r(x, 10, 1, 25, _mrbHi);
        px.r(x + 2, 10, 1, 25, _mrbDk);
        px.r(x - 1, 34, 5, 3, _mrbMid);
        px.r(x - 1, 34, 3, 1, _mrbHi);
        px.r(x, 33, 3, 1, _gold);
      }
      // Bağlanmış gül ipek perdeler.
      px.r(2, 11, 3, 19, _rose);
      px.r(2, 11, 1, 18, _roseHi);
      px.r(2, 21, 3, 1, _gold);
      px.r(2, 23, 2, 8, _roseDk);
      px.r(31, 11, 3, 19, _rose);
      px.r(33, 11, 1, 18, _roseDk);
      px.r(31, 21, 3, 1, _gold);
      px.r(32, 23, 2, 8, _roseDp);

      // Kubbeli altın-yakut kraliyet kanopisi (y = 3..11).
      for (var y = 4; y <= 10; y++) {
        final inset = ((10 - y) * 1.4).round();
        final x0 = 2 + inset, x1 = 33 - inset;
        for (var x = x0; x <= x1; x++) {
          Color col = (x < 18) ? _red : _redDk;
          if (y <= 6 && x < 20) col = _redHi;
          if ((x - 18).abs() % 6 == 0) col = _gold;
          if (t.winter && y <= 8) col = y <= 6 ? _white : _snow;
          px.p(x, y, col);
        }
      }
      // Altın korniş & köşe topuzları.
      px.r(1, 10, 34, 2, _gold);
      px.r(1, 10, 17, 1, _goldHi);
      px.r(22, 11, 13, 1, _goldDk);
      px.p(2, 9, _goldHi);
      px.p(33, 9, _gold);
      // Tepe altın kalp tacı (y = 0..4).
      _heartCrest(px, 18, 0, t, goldFrame: true);

      // Kraliyet yakut-altın salıncak koltuğu (y = 24..32).
      px.r(10, 23, 16, 5, _mrb);
      px.r(10, 23, 16, 1, _gold);
      px.r(11, 24, 14, 4, _red);
      px.r(11, 24, 14, 1, _redHi);
      px.r(9, 28, 18, 4, _red);
      px.r(9, 28, 18, 1, _redHi);
      px.r(9, 30, 18, 1, _redDk);
      px.r(9, 31, 18, 1, _gold);
      // Kalpli yastıklar.
      px.r(11, 25, 3, 3, _roseHi);
      px.r(22, 25, 3, 3, _roseHi);
      _microHeart(px, 18, 25);

      px.outline(_k);
      // Altın zincirler.
      for (var y = 12; y <= 27; y++) {
        final c = y.isEven ? _goldHi : _gold;
        px.p(10, y, c);
        px.p(25, y, c);
      }
      _gem(px, 18, 1, t);
      for (final (lx, ly, r) in const [
        (6, 12, false),
        (11, 13, true),
        (16, 12, false),
        (20, 12, false),
        (25, 13, true),
        (30, 12, false),
      ]) {
        _fairyLight(px, lx, ly, t, rose: r);
      }
  }
  _groundShadow(px, 4, 37, 28);
}

void _swingSide(GPx px, int lv, GardenTime t) {
  // Sağ yan (20×44, ax=10, ay=43): önü SAĞA bakar.
  // A-çerçeve bacakları ters "V" oluşturur (arka bacak sola, ön bacak sağa
  // açılır), üst kiriş uçtan görünür, halat/zincir yukarıdan düz iner,
  // oturak altta kenarından dar bir şerit olarak asılıdır ve bacaklar ile
  // halatlar arasında çim/gökyüzü net biçimde görünür.
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (lfHi, lf, lfDk, _) = _foliage(t);
  final (flHi, fl, _) = _bloom(t);

  switch (lv) {
    case 1:
      // L1: Klasik ahşap A-çerçeve halatlı salıncak (geniş ters V + açık ara boşluk).
      for (var y = 16; y <= 42; y++) {
        final f = (y - 16) / 26.0;
        final lx = (8.2 - f * 7.2).round();
        final rx = (10.0 + f * 7.0).round();
        px.r(lx, y, 2, 1, _wood);
        px.p(lx, y, _woodLt);
        px.p(lx + 1, y, _woodDk);
        px.r(rx, y, 2, 1, _wood);
        px.p(rx, y, _woodLt);
        px.p(rx + 1, y, _woodDk);
      }
      // Tepe altında küçük üçgen bağlantı destekleri (açıklığı kapatmadan).
      px.r(8, 17, 4, 1, _woodDk);
      // Üst kiriş ucu (uçtan görünen kare/yuvarlak ahşap başlık + demir kelepçe).
      px.r(8, 13, 4, 4, _iron);
      px.r(8, 13, 4, 1, _ironHi);
      px.r(9, 14, 2, 2, _woodLt);
      px.p(9, 14, _woodHi);
      px.p(10, 15, _woodDk);
      // Kenarından görünen kısa kalın ahşap oturak tahtası (y=33..36, x=7..12).
      px.r(7, 33, 6, 4, _wood);
      px.r(7, 33, 6, 1, _woodHi);
      px.r(7, 34, 4, 2, _woodLt);
      px.r(12, 34, 1, 2, _woodDk);
      px.r(7, 36, 6, 1, _woodDk);
      if (t.winter) {
        _snowCap(px, 8, 12, 4);
        _snowCap(px, 7, 33, 6);
      } else if (t.season == GardenSeason.spring) {
        px.p(4, 29, lf);
        px.p(4, 28, fl);
      }
      px.outline(_k);
      // İnce halat: üst kirişten oturağa düz iner (dış hattan sonra).
      for (var y = 18; y <= 32; y++) {
        px.p(10, y, y.isEven ? _ropeHi : _rope);
      }
      px.p(10, 18, _woodDp);

    case 2:
      // L2: Boyalı krem & adaçayı A-çerçeve, sırtlıklı oturak, metal zincir, taş ayak.
      for (var y = 14; y <= 40; y++) {
        final f = (y - 14) / 26.0;
        final lx = (8.2 - f * 7.0).round();
        final rx = (10.0 + f * 6.8).round();
        px.r(lx, y, 2, 1, _cream);
        px.p(lx, y, _creamHi);
        px.p(lx + 1, y, _creamDk);
        px.r(rx, y, 2, 1, _cream);
        px.p(rx, y, _creamHi);
        px.p(rx + 1, y, _creamMid);
      }
      // Taş ayak altlıkları.
      px.r(1, 39, 4, 4, stMd);
      px.r(1, 39, 2, 1, stHi);
      px.r(15, 39, 4, 4, stMd);
      px.r(15, 39, 2, 1, stLt);
      px.r(18, 40, 1, 3, stDk);
      // Üst kiriş ucu (çift katlı krem + adaçayı tepe + pirinç kapak).
      px.r(7, 11, 6, 4, _cream);
      px.r(7, 11, 6, 1, _creamHi);
      px.r(7, 14, 6, 1, _creamDk);
      px.r(7, 10, 6, 1, _sage);
      px.r(7, 10, 3, 1, _sageHi);
      px.r(9, 12, 2, 2, _brass);
      px.p(9, 12, _brassHi);
      // Sırtlıklı & kolçaklı oturak (önü sağa bakar: bacaklardan net boşluklu!).
      px.r(7, 29, 2, 8, _sage);
      px.r(7, 29, 1, 8, _sageHi);
      px.r(8, 33, 5, 4, _cream);
      px.r(8, 33, 5, 1, _creamHi);
      px.r(8, 36, 5, 1, _creamDk);
      // Yan kolçak kenarı.
      px.r(8, 31, 4, 1, _creamHi);
      px.p(12, 32, _creamMid);
      if (t.winter) {
        _snowCap(px, 7, 10, 6);
        _snowCap(px, 7, 29, 2);
        _snowCap(px, 9, 33, 4);
      }
      px.outline(_k);
      // İnce metal zincir (tepeden düz inip oturağın ön/arkasına ayrılır).
      for (var y = 16; y <= 28; y++) {
        px.p(10, y, y.isEven ? _ironHi : _iron);
      }
      px.p(9, 29, _ironHi);
      px.p(11, 29, _iron);
      px.p(11, 30, _ironHi);
      px.p(12, 31, _iron);

    case 3:
      // L3: Dar beşik sedir kiremit çatılı, açık A-çerçeveli ve minderli salıncak!
      // Hafif açılı ahşap bacaklar + taş kaideler (geniş şeffaf orta boşluk!).
      for (var y = 15; y <= 39; y++) {
        final f = (y - 15) / 24.0;
        final lx = (4.0 - f * 2.2).round();
        final rx = (14.2 + f * 2.0).round();
        px.r(lx, y, 2, 1, _wood);
        px.p(lx, y, _woodLt);
        px.p(lx + 1, y, _woodDk);
        px.r(rx, y, 2, 1, _wood);
        px.p(rx, y, _woodLt);
        px.p(rx + 1, y, _woodDk);
      }
      // Köşe payandaları (saçak altında kısa destek).
      px.r(6, 15, 2, 2, _woodDk);
      px.r(12, 15, 2, 2, _woodDk);
      // Taş kaideler + taban çiçekleri.
      px.r(1, 39, 4, 4, stMd);
      px.r(1, 39, 2, 1, stHi);
      px.r(15, 39, 4, 4, stMd);
      px.r(15, 39, 2, 1, stLt);
      px.r(18, 40, 1, 3, stDk);
      px.r(1, 38, 1, 2, lfDk);
      px.p(1, 37, flHi);
      px.r(18, 38, 1, 2, lfDk);
      px.p(18, 37, fl);
      // Dar üçgen beşik kiremit çatı (y=6..15 — keskin üçgen kalkan + çıkıntılı saçak!).
      for (var y = 6; y <= 14; y++) {
        final span = y - 6; // 0..8 -> genişlik 2..18
        final x0 = 9 - span, x1 = 10 + span;
        for (var x = x0; x <= x1; x++) {
          final onSlope = (x <= x0 + 2 || x >= x1 - 2 || y <= 8);
          Color col;
          if (onSlope) {
            col = x < 10
                ? (y.isEven ? _shingleHi : _shingle)
                : (y.isEven ? _shingle : _shingleDk);
            if (x == x0 || x == x1) col = _shingleDp;
          } else {
            // Kalkan alınlığı (gölgeli ahşap üçgen içi).
            col = y <= 11 ? _woodDk : _wood;
            if (y == 13) col = _woodDp;
          }
          if (t.winter && onSlope && y <= 12) {
            col = x < 10 ? _white : _snowSh;
          }
          px.p(x, y, col);
        }
      }
      px.r(3, 14, 14, 1, _woodDp);
      // Minderli oturak (ortalanmış, her iki yanda net çim boşluğu!).
      px.r(7, 27, 2, 9, _wood);
      px.r(7, 27, 1, 9, _woodLt);
      px.r(9, 28, 2, 4, _sage);
      px.p(9, 28, _sageHi);
      px.r(9, 32, 4, 2, _cream);
      px.r(9, 32, 4, 1, _creamHi);
      px.r(8, 34, 5, 2, _wood);
      px.r(8, 35, 5, 1, _woodDk);
      px.r(9, 31, 4, 1, _woodLt);
      px.outline(_k);
      // Pirinç zincir (kalkan kirişinden düz inip oturağa bağlanır).
      for (var y = 16; y <= 27; y++) {
        px.p(10, y, y.isEven ? _brassHi : _brass);
      }
      px.p(9, 28, _brassHi);
      px.p(11, 28, _brass);
      px.p(11, 29, _brassHi);
      px.p(12, 30, _brass);

    case 4:
      // L4: Ferforje & güllü açık çerçeve, ince kalkan çizgili tente, arka perde & fener!
      // Arka (sol) taraftan sarkan ince gül kumaş kenarı (orta boşluğu kapatmaz!).
      px.r(1, 14, 2, 14, _roseDk);
      px.r(1, 14, 1, 13, _rose);
      px.r(1, 22, 2, 1, _ironHi);
      // Ferforje A-sütunlar (açık kafes yapısı).
      for (var y = 14; y <= 40; y++) {
        final f = (y - 14) / 26.0;
        final lx = (3.8 - f * 1.8).round();
        final rx = (14.4 + f * 1.8).round();
        px.r(lx, y, 2, 1, _iron);
        px.p(lx, y, _ironHi);
        px.r(rx, y, 2, 1, _iron);
        px.p(rx + 1, y, _ironDk);
      }
      px.r(1, 40, 4, 3, _ironDk);
      px.r(1, 40, 2, 1, _ironHi);
      px.r(15, 40, 4, 3, _ironDk);
      px.r(15, 40, 2, 1, _ironHi);
      // Sütunlara sarılan güller.
      for (final (vx, vy) in const [(3, 21), (2, 31), (15, 22), (16, 32)]) {
        px.r(vx, vy, 2, 2, lfDk);
        px.p(vx, vy, flHi);
        px.p(vx + 1, vy + 1, fl);
      }
      // İnce kalkan/tente çatısı (y=5..14 — dar üçgen çatı + dalgalı saçak!).
      for (var y = 5; y <= 13; y++) {
        final span = y - 5; // 0..8 -> genişlik 2..18
        final x0 = 9 - span, x1 = 10 + span;
        for (var x = x0; x <= x1; x++) {
          final stripe = ((x - 1) ~/ 2).isEven;
          var col = stripe ? _rose : _cream;
          if (y <= 7) col = stripe ? _roseHi : _creamHi;
          if (y >= 12) col = stripe ? _roseDk : _creamMid;
          if (t.winter && y <= 11) col = x < 10 ? _white : _snow;
          px.p(x, y, col);
        }
      }
      // Dalgalı tente saçağı.
      for (var x = 1; x <= 18; x++) {
        if (x % 3 != 0) px.p(x, 14, _roseDk);
      }
      // Saçak altından serbest sarkan küçük fener (direğe yapışmaz!).
      _lanternBody(px, 11, 15, t, gold: false);
      // Kadife minderli oturak (her iki yanda net çim boşluğu!).
      px.r(7, 27, 2, 9, _iron);
      px.r(7, 27, 1, 8, _ironHi);
      px.r(9, 28, 2, 4, _red);
      px.p(9, 28, _redHi);
      px.r(9, 32, 4, 3, _rose);
      px.r(9, 32, 4, 1, _roseHi);
      px.r(9, 34, 4, 1, _roseDk);
      px.r(8, 35, 5, 1, _ironDk);
      px.outline(_k);
      // Ferforje zincir (dış hattan sonra).
      for (var y = 15; y <= 27; y++) {
        px.p(9, y, y.isEven ? _ironHi : _iron);
      }
      px.p(10, 28, _iron);
      px.p(11, 29, _ironHi);
      px.p(12, 30, _iron);
      _lanternLight(px, 11, 15, t);

    default:
      // L5: Kraliyet kanopi salıncak yandan (dar kubbeli çatı, arka ipek perde,
      // mermer sütunlar, yakut minder kenarı, altın zincir ve saçak peri ışıkları)!
      // Arka (sol) taraftan dökülen gül ipek perde (altın bağcıklı, sağ taraf tamamen açık!).
      px.r(1, 14, 3, 21, _rose);
      px.r(1, 14, 1, 20, _roseHi);
      px.r(3, 14, 1, 20, _roseDk);
      px.r(1, 24, 3, 1, _gold);
      px.r(1, 26, 2, 10, _roseDk);
      // Mermer sütunlar & kaideler (geniş şeffaf orta açıklık!).
      px.r(3, 14, 2, 25, _mrb);
      px.r(3, 14, 1, 25, _mrbHi);
      px.r(3, 14, 2, 1, _gold);
      px.r(15, 14, 2, 25, _mrb);
      px.r(15, 14, 1, 25, _mrbHi);
      px.r(16, 14, 1, 25, _mrbDk);
      px.r(15, 14, 2, 1, _gold);
      // Mermer plinth kaideler.
      px.r(1, 39, 5, 4, _mrbMid);
      px.r(1, 39, 3, 1, _mrbHi);
      px.r(2, 38, 3, 1, _gold);
      px.r(14, 39, 5, 4, _mrbMid);
      px.r(14, 39, 3, 1, _mrbHi);
      px.r(18, 40, 1, 3, _mrbDk);
      px.r(15, 38, 3, 1, _gold);
      // Dar kubbeli yakut & altın kanopi (y=4..13, ince kalkan profil!).
      for (var y = 4; y <= 11; y++) {
        final span = ((y - 3) * 1.15).round().clamp(2, 8);
        final x0 = 9 - span, x1 = 10 + span;
        for (var x = x0; x <= x1; x++) {
          var col = x < 10 ? _red : _redDk;
          if (y <= 7 && x < 11) col = _redHi;
          if (x == 9 || x == 10 || (x - 9).abs() == 5) col = _gold;
          if (t.winter && y <= 9) col = x < 10 ? _white : _snow;
          px.p(x, y, col);
        }
      }
      // Altın korniş & köşe topuzları.
      px.r(1, 12, 18, 2, _gold);
      px.r(1, 12, 9, 1, _goldHi);
      px.r(12, 13, 7, 1, _goldDk);
      px.p(1, 11, _goldHi);
      px.p(18, 11, _gold);
      // Tepe altın kalp tacı (y=0..4).
      _heartCrest(px, 10, 0, t, goldFrame: true);
      // Kraliyet yakut & altın salıncak koltuğu (ortalanmış, her iki yanı açık!).
      px.r(7, 26, 2, 10, _mrb);
      px.r(7, 26, 1, 10, _mrbHi);
      px.r(7, 26, 2, 1, _gold);
      px.r(9, 27, 2, 4, _roseHi);
      px.p(9, 27, _creamHi);
      px.r(9, 31, 4, 4, _red);
      px.r(9, 31, 4, 1, _redHi);
      px.r(9, 34, 4, 1, _redDk);
      px.r(8, 35, 5, 1, _gold);
      px.p(8, 35, _goldHi);
      px.outline(_k);
      // Altın zincir (kanopiden düz inip koltuğa bağlanır).
      for (var y = 15; y <= 26; y++) {
        px.p(10, y, y.isEven ? _goldHi : _gold);
      }
      px.p(9, 27, _goldHi);
      px.p(11, 27, _gold);
      px.p(11, 28, _goldHi);
      px.p(12, 29, _gold);
      px.p(12, 30, _goldHi);
      // Tepe yakut taş ve saçak boyunca peri ışıkları!
      _gem(px, 10, 1, t);
      for (final (lx, ly, r) in const [
        (4, 14, false),
        (7, 15, true),
        (10, 14, false),
        (13, 15, true),
        (16, 14, false),
      ]) {
        _fairyLight(px, lx, ly, t, rose: r);
      }
      if (t.dark) {
        px.c.glow(10.0, 15.0, 7.0, 4.0, const Color(0xFFFFD688), 0.25,
            steps: 2);
      }
  }
  _groundShadow(px, 2, 43, 16);
}

void _swingBack(GPx px, int lv, GardenTime t) {
  // Arka görünüm (36×38): oturak sırtlığının arkası ve arka ayaklar önde.
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (lfHi, lf, lfDk, _) = _foliage(t);
  final (flHi, fl, _) = _bloom(t);

  switch (lv) {
    case 1:
      // Uzak (ön) ayaklar koyu, yakın (arka) ayaklar daha aydınlık.
      for (var y = 13; y <= 34; y++) {
        final f = (y - 13) / 21.0;
        px.r((9.0 - f * 3.0).round(), y, 2, 1, _woodDk);
        px.r((26.0 + f * 3.0).round(), y, 2, 1, _woodDk);
      }
      for (var y = 13; y <= 36; y++) {
        final f = (y - 13) / 23.0;
        final lx = (9.0 + f * 2.4).round();
        final rx = (26.0 - f * 2.4).round();
        px.r(lx, y, 2, 1, _wood);
        px.p(lx, y, _woodLt);
        px.r(rx, y, 2, 1, _wood);
        px.p(rx + 1, y, _woodDk);
      }
      px.r(6, 11, 24, 3, _wood);
      px.r(6, 11, 24, 1, _woodLt);
      px.r(13, 29, 10, 3, _woodDk);
      px.r(13, 29, 10, 1, _wood);
      if (t.winter) _snowCap(px, 6, 10, 24);
      px.outline(_k);
      for (var y = 14; y <= 28; y++) {
        final c = y.isEven ? _rope : _ropeDk;
        px.p(14, y, c);
        px.p(21, y, c);
      }

    case 2:
      for (var y = 11; y <= 35; y++) {
        final f = (y - 11) / 24.0;
        px.r((7.5 - f * 2.5).round(), y, 2, 1, _creamMid);
        px.r((27.5 + f * 2.5).round(), y, 2, 1, _creamDk);
      }
      px.r(4, 34, 4, 3, stMd);
      px.r(28, 34, 4, 3, stDk);
      px.r(5, 9, 26, 3, _creamMid);
      px.r(4, 8, 28, 1, _sageDk);
      // Bank sırtlığının arkası (çapraz destekli).
      px.r(11, 24, 14, 7, _sageDk);
      px.r(11, 24, 14, 1, _sage);
      px.r(17, 25, 2, 6, _creamDk);
      if (t.winter) _snowCap(px, 4, 8, 28);
      px.outline(_k);
      for (var y = 12; y <= 24; y++) {
        px.p(12, y, _iron);
        px.p(23, y, _iron);
      }

    case 3:
      for (final x in const [5, 29]) {
        px.r(x, 11, 2, 24, _woodDk);
        px.r(x - 1, 33, 4, 4, stDk);
      }
      for (var y = 4; y <= 11; y++) {
        final inset = (11 - y) * 2 ~/ 3;
        for (var x = 2 + inset; x <= 33 - inset; x++) {
          var col = y.isOdd ? _shingleDp : _shingleDk;
          if (t.winter && y <= 9) col = y <= 6 ? _snow : _snowSh;
          px.p(x, y, col);
        }
      }
      px.r(10, 24, 16, 7, _woodDk);
      px.r(10, 24, 16, 1, _wood);
      px.r(17, 25, 2, 6, _woodDp);
      px.outline(_k);
      for (var y = 12; y <= 24; y++) {
        px.p(11, y, _brassDk);
        px.p(24, y, _brassDk);
      }

    case 4:
      for (final x in const [4, 29]) {
        px.r(x, 11, 3, 25, _ironDk);
        px.r(x - 1, 34, 5, 3, _ironDk);
        px.r(x, 18, 3, 2, lfDk);
        px.p(x + 1, 18, fl);
      }
      for (var y = 3; y <= 10; y++) {
        final inset = (10 - y);
        for (var x = 2 + inset; x <= 33 - inset; x++) {
          final stripe = ((x - 2) ~/ 3).isEven;
          var col = stripe ? _roseDk : _creamMid;
          if (t.winter && y <= 8) col = _snow;
          px.p(x, y, col);
        }
      }
      _lanternBody(px, 7, 12, t, gold: false);
      _lanternBody(px, 26, 12, t, gold: false);
      px.r(10, 24, 16, 7, _roseDp);
      px.r(10, 24, 16, 1, _iron);
      px.outline(_k);
      for (var y = 11; y <= 24; y++) {
        px.p(11, y, _ironDk);
        px.p(24, y, _ironDk);
      }
      _lanternLight(px, 7, 12, t);
      _lanternLight(px, 26, 12, t);

    default:
      for (final x in const [4, 29]) {
        px.r(x, 10, 3, 25, _mrbMid);
        px.r(x - 1, 34, 5, 3, _mrbDk);
      }
      px.r(2, 11, 3, 19, _roseDk);
      px.r(31, 11, 3, 19, _roseDp);
      for (var y = 4; y <= 10; y++) {
        final inset = ((10 - y) * 1.4).round();
        for (var x = 2 + inset; x <= 33 - inset; x++) {
          var col = _redDk;
          if ((x - 18).abs() % 6 == 0) col = _goldDk;
          if (t.winter && y <= 8) col = _snow;
          px.p(x, y, col);
        }
      }
      px.r(1, 10, 34, 2, _goldDk);
      _heartCrest(px, 18, 0, t, goldFrame: true);
      px.r(10, 23, 16, 9, _redDp);
      px.r(10, 23, 16, 1, _goldDk);
      px.r(10, 31, 16, 1, _goldDk);
      px.outline(_k);
      for (var y = 12; y <= 23; y++) {
        px.p(10, y, _goldDk);
        px.p(25, y, _goldDk);
      }
      _gem(px, 18, 1, t);
      if (t.dark) {
        _fairyLight(px, 10, 12, t);
        _fairyLight(px, 18, 12, t, rose: true);
        _fairyLight(px, 26, 12, t);
      }
  }
  _groundShadow(px, 4, 37, 28);
}

// ═══════════════════════════════════════════════════════════════════════════
// 4. HAMAK (`hammock`): ön/arka 44×30 (ax=22,ay=29), yan 16×52 (ax=8,ay=51)
// ═══════════════════════════════════════════════════════════════════════════

(Color a, Color b) _hammockStripes(GardenTime t) => t.christmas
    ? (_red, _pine)
    : switch (t.season) {
        GardenSeason.spring => (const Color(0xFF6FB86A), _cream),
        GardenSeason.summer => (const Color(0xFFD9483B), _white),
        GardenSeason.autumn => (_aut, _barkLt),
        GardenSeason.winter => (const Color(0xFF4F8FD8), _white),
      };

void _paintHammock(GPx px, int dir, int lv, GardenTime t) {
  if (dir == 1) {
    _hammockSide(px, lv, t);
  } else if (dir == 2) {
    _hammockBack(px, lv, t);
  } else {
    _hammockFront(px, lv, t);
  }
}

void _hammockFront(GPx px, int lv, GardenTime t) {
  // Orijinal alan: x = 2..41, y = 8..29 (ayak y = 28..29).
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (lfHi, lf, lfDk, _) = _foliage(t);
  final (flHi, fl, _) = _bloom(t);
  final (sa, sb) = _hammockStripes(t);

  void drawCloth(int x0, int x1, int baseY, int depth, Color c1, Color c2,
      {bool backView = false}) {
    final mid = (x0 + x1) / 2.0;
    final half = (x1 - x0) / 2.0;
    for (var x = x0; x <= x1; x++) {
      final u = (x - mid) / half;
      final sag = (depth * (1 - u * u)).round();
      final c = ((x - x0) ~/ 3).isEven ? c1 : c2;
      px.r(x, baseY + sag, 1, 4, backView ? _dk(c, .15) : c);
      px.p(x, baseY + sag, backView ? c : _lt(c, .2));
      px.p(x, baseY + 3 + sag, _dk(c, .28));
      if (t.winter && x > x0 + 1 && x < x1 - 1) {
        px.p(x, baseY - 1 + sag, _snow);
      }
    }
  }

  /// İnce altın püsküller: dış hattan SONRA çizilir ki alt eğri tırtıklanmasın.
  void drawTassels(int x0, int x1, int baseY, int depth, Color col) {
    final mid = (x0 + x1) / 2.0;
    final half = (x1 - x0) / 2.0;
    for (var x = x0 + 2; x <= x1 - 2; x += 2) {
      final u = (x - mid) / half;
      final sag = (depth * (1 - u * u)).round();
      px.p(x, baseY + 5 + sag, col);
    }
  }

  switch (lv) {
    case 1:
      // L1: Bugünkü iki direkli çizgili hamak.
      for (final x in const [4, 38]) {
        px.r(x, 11, 2, 18, _wood);
        px.r(x, 11, 1, 18, _woodLt);
        px.r(x - 1, 28, 4, 1, _woodDk);
        px.r(x, 10, 2, 1, _woodDk);
      }
      px.line(6, 13, 10, 18, _cream);
      px.line(37, 13, 33, 18, _cream);
      drawCloth(10, 33, 18, 4, sa, sb);
      if (!t.winter) {
        px.r(11, 17, 3, 2, _white);
        px.p(11, 18, _snowSh);
      }
      px.outline(_k);

    case 2:
      // L2: Açılı sağlam direkler + taş kaide + ahşap gergi çubukları + püskül + yastıklar!
      for (final (x, dirX) in const [(4, -1), (38, 1)]) {
        for (var y = 10; y <= 27; y++) {
          final sx = x + ((27 - y) * dirX) ~/ 9;
          px.r(sx, y, 2, 1, _wood);
          px.p(sx, y, _woodLt);
        }
        px.r(x - 1, 26, 4, 3, stMd);
        px.r(x - 1, 26, 2, 1, stHi);
        px.r(x + dirX * 2, 9, 2, 1, _brassHi);
      }
      // İpler ve gergi çubukları.
      px.line(5, 13, 10, 17, _rope);
      px.line(38, 13, 33, 17, _rope);
      px.r(10, 16, 1, 5, _woodHi);
      px.r(33, 16, 1, 5, _woodDk);
      drawCloth(11, 32, 17, 4, sa, sb);
      if (!t.winter) {
        px.r(12, 16, 4, 2, _creamHi);
        px.r(28, 16, 4, 2, _rose);
        px.p(28, 16, _roseHi);
      }
      px.outline(_k);
      drawTassels(11, 32, 17, 4, _creamHi);

    case 3:
      // L3: Sedir pergola çatılı hamak + direk diplerinde çiçek kasaları!
      for (final x in const [4, 38]) {
        px.r(x, 8, 2, 20, _wood);
        px.r(x, 8, 1, 20, _woodLt);
        px.r(x - 1, 26, 4, 3, stMd);
        px.r(x - 1, 26, 2, 1, stHi);
      }
      // Pergola üst kiriş & çıkıntılı mertekler (y = 4..9).
      px.r(1, 7, 42, 2, _wood);
      px.r(1, 7, 42, 1, _woodHi);
      px.r(2, 5, 40, 2, _woodDk);
      for (var x = 4; x <= 39; x += 5) {
        px.r(x, 4, 2, 4, _woodLt);
        px.p(x, 4, _woodHi);
      }
      // Direk diplerinde saksılar.
      _flowerPot(px, 1, 25, t);
      _flowerPot(px, 39, 25, t);
      // Krem & adaçayı hamak.
      px.line(6, 13, 10, 17, _rope);
      px.line(37, 13, 33, 17, _rope);
      px.r(10, 16, 1, 5, _woodHi);
      px.r(33, 16, 1, 5, _woodDk);
      drawCloth(11, 32, 17, 4, _cream, _sage);
      if (!t.winter) {
        px.r(12, 16, 4, 3, _creamHi);
        px.r(28, 16, 4, 3, _sageHi);
      }
      if (t.winter) _snowCap(px, 2, 4, 40);
      px.outline(_k);
      drawTassels(11, 32, 17, 4, _creamHi);

    case 4:
      // L4: Güllü fildişi pergola + iki asılı fener + gül kapitone hamak!
      for (final x in const [4, 38]) {
        px.r(x, 8, 2, 20, _cream);
        px.r(x, 8, 1, 20, _creamHi);
        px.r(x - 1, 26, 4, 3, stMd);
        px.r(x - 1, 26, 2, 1, stHi);
      }
      // Üst pergola + sarmaşık güller (y = 3..9).
      px.r(2, 6, 40, 3, _cream);
      px.r(2, 6, 40, 1, _creamHi);
      px.r(3, 4, 38, 3, lf);
      px.r(5, 3, 18, 2, lfHi);
      px.r(24, 5, 16, 2, lfDk);
      for (final (rx, ry) in const [
        (6, 5),
        (13, 4),
        (21, 5),
        (29, 4),
        (36, 5)
      ]) {
        px.p(rx, ry, flHi);
        px.p(rx + 1, ry, fl);
      }
      // İki asılı fener.
      _lanternBody(px, 8, 9, t, gold: false);
      _lanternBody(px, 33, 9, t, gold: false);
      // Gül kapitone hamak.
      px.line(6, 13, 10, 17, _ropeHi);
      px.line(37, 13, 33, 17, _ropeHi);
      px.r(10, 16, 1, 5, _brassHi);
      px.r(33, 16, 1, 5, _brassDk);
      drawCloth(11, 32, 17, 4, _rose, _cream);
      px.r(12, 16, 4, 3, _red);
      px.p(12, 16, _redHi);
      px.r(28, 16, 4, 3, _roseHi);
      if (t.winter) _snowCap(px, 3, 3, 38);
      px.outline(_k);
      drawTassels(11, 32, 17, 4, _roseHi);
      _lanternLight(px, 8, 9, t);
      _lanternLight(px, 33, 9, t);

    default:
      // L5: Efsanevi KRALİYET PAVYON HAMAK (tam pay: y=0..29, x=1..42)!
      for (final x in const [3, 38]) {
        px.r(x, 9, 3, 19, _mrb);
        px.r(x, 9, 1, 19, _mrbHi);
        px.r(x + 2, 9, 1, 19, _mrbDk);
        px.r(x - 1, 26, 5, 3, _mrbMid);
        px.r(x - 1, 26, 3, 1, _mrbHi);
        px.r(x, 25, 3, 1, _gold);
      }
      // Yan ipek perdeler.
      px.r(1, 10, 2, 15, _rose);
      px.r(1, 10, 1, 14, _roseHi);
      px.r(1, 17, 3, 1, _gold);
      px.r(41, 10, 2, 15, _roseDk);
      px.r(40, 17, 3, 1, _gold);

      // Eğimli yakut-altın pavyon çatısı (y = 3..10).
      for (var y = 3; y <= 9; y++) {
        final inset = (9 - y) * 2;
        final x0 = 1 + inset, x1 = 42 - inset;
        for (var x = x0; x <= x1; x++) {
          var col = x < 22 ? _red : _redDk;
          if (y <= 5 && x < 24) col = _redHi;
          if ((x - 22).abs() % 7 == 0) col = _gold;
          if (t.winter && y <= 7) col = y <= 5 ? _white : _snow;
          px.p(x, y, col);
        }
      }
      px.r(1, 9, 42, 1, _gold);
      px.r(1, 9, 21, 1, _goldHi);
      _heartCrest(px, 22, 0, t, goldFrame: true);

      // Kraliyet yakut-altın hamak + kalpli yastıklar.
      px.line(6, 13, 10, 17, _goldHi);
      px.line(37, 13, 33, 17, _gold);
      px.r(10, 16, 1, 5, _goldHi);
      px.r(33, 16, 1, 5, _goldDk);
      drawCloth(11, 32, 17, 4, _red, _rose);
      px.r(12, 16, 4, 3, _creamHi);
      px.p(13, 17, _red);
      px.r(28, 16, 4, 3, _creamHi);
      px.p(29, 17, _red);

      px.outline(_k);
      drawTassels(11, 32, 17, 4, _goldHi);
      _gem(px, 22, 1, t);
      for (final (lx, ly, r) in const [
        (7, 10, false),
        (13, 11, true),
        (19, 10, false),
        (25, 10, false),
        (31, 11, true),
        (37, 10, false),
      ]) {
        _fairyLight(px, lx, ly, t, rose: r);
      }
  }
  _groundShadow(px, 4, 29, 36);
}

void _hammockSide(GPx px, int lv, GardenTime t) {
  // Sağ yan (16×52, ax=8, ay=51): iki direk derinlikte (arka y~18, ön y~50),
  // hamak bezi aralarında dikey gerili, sağa doğru yumuşak açılı.
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (lfHi, lf, lfDk, _) = _foliage(t);
  final (flHi, fl, _) = _bloom(t);
  final (sa, sb) = _hammockStripes(t);

  void drawVerticalCloth(int y0, int y1, Color c1, Color c2) {
    final mid = (y0 + y1) / 2.0;
    final half = (y1 - y0) / 2.0;
    for (var y = y0; y <= y1; y++) {
      final u = (y - mid) / half;
      final bulge = (2.2 * (1 - u * u)).round();
      final c = ((y - y0) ~/ 3).isEven ? c1 : c2;
      px.r(5, y, 4 + bulge, 1, c);
      px.p(5, y, _dk(c, .22));
      px.p(8 + bulge, y, _lt(c, .2));
      if (t.winter && y > y0 + 2 && y < y1 - 2) px.p(6, y, _snow);
    }
  }

  switch (lv) {
    case 1:
      // Arka direk (y=9..20) ve ön direk (y=38..50).
      px.r(7, 9, 2, 11, _wood);
      px.r(7, 9, 1, 11, _woodLt);
      px.r(7, 19, 1, 3, _cream); // arka ip
      drawVerticalCloth(18, 41, sa, sb);
      if (!t.winter) {
        px.r(6, 19, 3, 3, _white);
      }
      px.r(7, 40, 1, 3, _cream); // ön ip
      px.r(7, 39, 2, 11, _wood);
      px.r(7, 39, 1, 11, _woodLt);
      px.r(6, 49, 4, 1, _woodDk);
      px.outline(_k);

    case 2:
      px.r(6, 16, 4, 3, stMd);
      px.r(7, 8, 2, 11, _wood);
      px.p(7, 8, _brassHi);
      px.r(5, 17, 6, 1, _woodHi); // gergi
      drawVerticalCloth(18, 40, sa, sb);
      px.r(6, 19, 4, 3, _creamHi);
      px.r(6, 36, 4, 3, _rose);
      px.r(5, 41, 6, 1, _woodDk);
      px.r(7, 40, 2, 10, _wood);
      px.p(7, 40, _brassHi);
      px.r(6, 48, 4, 3, stMd);
      px.r(6, 48, 2, 1, stHi);
      px.outline(_k);

    case 3:
      // Sedir pergola yandan: üstte açık aralıklı mertekler, altta görünen hamak!
      px.r(3, 18, 2, 31, _woodDk);
      px.r(11, 18, 2, 31, _wood);
      px.r(2, 47, 4, 4, stMd);
      px.r(10, 47, 4, 4, stDk);
      drawVerticalCloth(24, 44, _cream, _sage);
      px.r(6, 38, 4, 3, _creamHi);
      // Açık mertekli sedir pergola çatısı (y=4..27, hamak ön bölmede görünür!).
      px.r(2, 4, 2, 24, _woodDk);
      px.r(12, 4, 2, 24, _wood);
      for (var y = 4; y <= 26; y += 3) {
        px.r(2, y, 12, 2, _wood);
        px.r(2, y, 7, 1, _woodHi);
      }
      if (t.winter) {
        for (var y = 4; y <= 25; y += 3) {
          _snowCap(px, 3, y, 9);
        }
      }
      px.outline(_k);

    case 4:
      // Güllü fildişi pergola yandan + saçak altında fener + görünen gül hamak!
      px.r(3, 18, 2, 31, _cream);
      px.r(11, 18, 2, 31, _creamMid);
      px.r(2, 47, 4, 4, stMd);
      px.r(10, 47, 4, 4, stDk);
      drawVerticalCloth(25, 44, _rose, _cream);
      px.r(6, 39, 4, 3, _red);
      // Güllü çatı (y=4..27, ön eğimli saçak!).
      for (var y = 4; y <= 26; y++) {
        final taper = y < 6 ? (6 - y) : 0;
        for (var x = 2 + taper; x <= 13 - taper; x++) {
          var col = x < 7
              ? (((x * 3 + y * 5) % 4 == 0) ? lfHi : lf)
              : (((x * 2 + y * 3) % 4 == 0) ? lfDk : lf);
          if (t.winter && x >= 3 + taper && x <= 12 - taper && y <= 24) {
            col = x < 7 ? _white : _snow;
          }
          px.p(x, y, col);
        }
      }
      px.r(2, 26, 12, 2, _creamHi);
      for (final (rx, ry) in const [(4, 8), (9, 13), (4, 19), (9, 23)]) {
        px.p(rx, ry, flHi);
        px.p(rx + 1, ry, fl);
      }
      // Saçak altından sarkan fener (çatı üstünde değil, altında!).
      _lanternBody(px, 7, 28, t, gold: false);
      px.outline(_k);
      _lanternLight(px, 7, 28, t);

    default:
      // L5: Kraliyet pavyon hamak yandan (tam pay: y=0..51, görünür hamak!).
      px.r(3, 19, 2, 30, _mrb);
      px.r(3, 19, 1, 30, _mrbHi);
      px.r(11, 19, 2, 30, _mrbDk);
      px.r(2, 47, 4, 4, _mrbMid);
      px.r(10, 47, 4, 4, _mrbDk);
      // Perde.
      px.r(11, 29, 2, 16, _rose);
      px.r(11, 36, 2, 1, _gold);
      drawVerticalCloth(26, 44, _red, _rose);
      px.r(6, 39, 4, 3, _creamHi);
      // Eğimli yakut-altın pavyon çatısı (y=4..28, kalkan alınlıklı!).
      for (var y = 4; y <= 27; y++) {
        final topTaper = y < 7 ? (7 - y) : 0;
        for (var x = 2 + topTaper; x <= 13 - topTaper; x++) {
          var col = x < 8 ? _red : _redDk;
          if (x < 6) col = _redHi;
          if (y % 6 == 0) col = _gold;
          if (t.winter && x >= 3 + topTaper && x <= 12 - topTaper && y <= 25) {
            col = x < 7 ? _white : _snow;
          }
          px.p(x, y, col);
        }
      }
      px.r(2, 27, 12, 2, _gold);
      px.r(2, 27, 6, 1, _goldHi);
      px.r(12, 7, 2, 21, _gold);
      px.r(12, 7, 1, 21, _goldHi);
      _heartCrest(px, 8, 0, t, goldFrame: true);
      px.outline(_k);
      _gem(px, 8, 1, t);
      for (final (lx, ly, r) in const [
        (13, 10, false),
        (13, 17, true),
        (13, 24, false),
        (6, 29, true),
        (10, 29, false),
      ]) {
        _fairyLight(px, lx, ly, t, rose: r);
      }
      if (t.dark) {
        px.c.glow(8.0, 29.0, 6.0, 6.0, const Color(0xFFFFD688), 0.28, steps: 2);
      }
  }
  _groundShadow(px, 3, 51, 10);
}

void _hammockBack(GPx px, int lv, GardenTime t) {
  // Arka görünüm (44×30): yastık sağ uçta (aynalı), kumaşın gölgeli arka karnı.
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (lfHi, lf, lfDk, _) = _foliage(t);
  final (sa, sb) = _hammockStripes(t);

  void drawBackCloth(int x0, int x1, int baseY, int depth, Color c1, Color c2) {
    final mid = (x0 + x1) / 2.0;
    final half = (x1 - x0) / 2.0;
    for (var x = x0; x <= x1; x++) {
      final u = (x - mid) / half;
      final sag = (depth * (1 - u * u)).round();
      final c = ((x - x0) ~/ 3).isEven ? c1 : c2;
      px.r(x, baseY + sag, 1, 4, _dk(c, .18));
      px.p(x, baseY + 3 + sag, _dk(c, .35));
      if (t.winter && x > x0 + 1 && x < x1 - 1) {
        px.p(x, baseY - 1 + sag, _snowSh);
      }
    }
  }

  switch (lv) {
    case 1:
      for (final x in const [4, 38]) {
        px.r(x, 11, 2, 18, _woodDk);
        px.r(x, 11, 1, 18, _wood);
        px.r(x - 1, 28, 4, 1, _woodDp);
      }
      px.line(6, 13, 10, 18, _creamMid);
      px.line(37, 13, 33, 18, _creamMid);
      drawBackCloth(10, 33, 18, 4, sa, sb);
      if (!t.winter) px.r(30, 17, 3, 2, _snowSh); // yastık sağda
      px.outline(_k);

    case 2:
      for (final (x, dirX) in const [(4, -1), (38, 1)]) {
        for (var y = 10; y <= 27; y++) {
          final sx = x + ((27 - y) * dirX) ~/ 9;
          px.r(sx, y, 2, 1, _woodDk);
        }
        px.r(x - 1, 26, 4, 3, stDk);
      }
      px.line(5, 13, 10, 17, _ropeDk);
      px.line(38, 13, 33, 17, _ropeDk);
      px.r(10, 16, 1, 5, _woodDk);
      px.r(33, 16, 1, 5, _woodDk);
      drawBackCloth(11, 32, 17, 4, sa, sb);
      px.outline(_k);

    case 3:
      for (final x in const [4, 38]) {
        px.r(x, 8, 2, 20, _woodDk);
        px.r(x - 1, 26, 4, 3, stDk);
      }
      px.r(1, 7, 42, 2, _woodDk);
      px.r(2, 5, 40, 2, _woodDp);
      for (var x = 4; x <= 39; x += 5) {
        px.r(x, 4, 2, 4, _wood);
      }
      _flowerPot(px, 1, 25, t);
      _flowerPot(px, 39, 25, t);
      px.line(6, 13, 10, 17, _ropeDk);
      px.line(37, 13, 33, 17, _ropeDk);
      drawBackCloth(11, 32, 17, 4, _cream, _sage);
      if (t.winter) _snowCap(px, 2, 4, 40);
      px.outline(_k);

    case 4:
      for (final x in const [4, 38]) {
        px.r(x, 8, 2, 20, _creamMid);
        px.r(x - 1, 26, 4, 3, stDk);
      }
      px.r(2, 6, 40, 3, _creamDk);
      px.r(3, 4, 38, 3, lfDk);
      px.r(5, 3, 18, 2, lf);
      _lanternBody(px, 8, 9, t, gold: false);
      _lanternBody(px, 33, 9, t, gold: false);
      px.line(6, 13, 10, 17, _rope);
      px.line(37, 13, 33, 17, _rope);
      drawBackCloth(11, 32, 17, 4, _rose, _cream);
      if (t.winter) _snowCap(px, 3, 3, 38);
      px.outline(_k);
      _lanternLight(px, 8, 9, t);
      _lanternLight(px, 33, 9, t);

    default:
      for (final x in const [3, 38]) {
        px.r(x, 9, 3, 19, _mrbMid);
        px.r(x - 1, 26, 5, 3, _mrbDk);
      }
      px.r(1, 10, 2, 15, _roseDk);
      px.r(41, 10, 2, 15, _roseDp);
      for (var y = 3; y <= 9; y++) {
        final inset = (9 - y) * 2;
        for (var x = 1 + inset; x <= 42 - inset; x++) {
          var col = _redDk;
          if ((x - 22).abs() % 7 == 0) col = _goldDk;
          if (t.winter && y <= 7) col = _snow;
          px.p(x, y, col);
        }
      }
      px.r(1, 9, 42, 1, _goldDk);
      _heartCrest(px, 22, 0, t, goldFrame: true);
      px.line(6, 13, 10, 17, _goldDk);
      px.line(37, 13, 33, 17, _goldDk);
      drawBackCloth(11, 32, 17, 4, _red, _rose);
      px.outline(_k);
      _gem(px, 22, 1, t);
      if (t.dark) {
        _fairyLight(px, 11, 10, t);
        _fairyLight(px, 22, 10, t, rose: true);
        _fairyLight(px, 33, 10, t);
      }
  }
  _groundShadow(px, 4, 29, 36);
}

// ═══════════════════════════════════════════════════════════════════════════
// 5. ÇİT (`picketFence`, 2 varyant, KESİNTİSİZ DÖŞENİR!):
//    ön/arka 24×18 (ax=12,ay=17), yan 6×40 (ax=3,ay=39, dikey adım fh=24).
// ═══════════════════════════════════════════════════════════════════════════

void _paintPicketFence(GPx px, int v, int dir, int lv, GardenTime t) {
  if (dir == 1) {
    _fenceSide(px, v, lv, t);
  } else {
    _fenceFrontBack(px, v, dir == 2, lv, t);
  }
}

void _fenceFrontBack(GPx px, int v, bool back, int lv, GardenTime t) {
  // Orijinal alan: x = 0..23, y = 6..17 (üst pay y = 0..5).
  final (stHi, stLt, stMd, stDk, stDp) = _stone(t);
  final (lfHi, lf, lfDk, _) = _foliage(t);
  final (flHi, fl, _) = _bloom(t, alt: v == 1);

  switch (lv) {
    case 1:
      // L1: Bugünkü çit (v0 beyaz çıtalı, v1 rustik kütük).
      if (v == 0) {
        if (!back) {
          px.r(0, 11, 24, 1, _creamMid);
          px.r(0, 15, 24, 1, _creamDk);
        }
        for (final x in const [5, 11, 17]) {
          px.p(x, 8, back ? _cream : _creamHi);
          px.p(x + 1, 8, back ? _creamMid : _cream);
          px.r(x, 9, 1, 8, back ? _cream : _creamHi);
          px.r(x + 1, 9, 1, 8, back ? _creamMid : _cream);
          px.p(x + 1, 16, _creamDk);
        }
        if (back) {
          // Arkada yatay kuşaklar çıtaların ÖNÜNDE görünür!
          px.r(0, 11, 24, 1, _creamMid);
          px.r(0, 15, 24, 1, _creamDk);
          for (final x in const [5, 11, 17]) {
            px.p(x, 11, _iron);
            px.p(x, 15, _iron);
          }
        }
        px.r(0, 7, 2, 10, _cream);
        px.r(1, 8, 1, 9, _creamDk);
        px.r(22, 7, 2, 10, _creamHi);
        px.r(23, 8, 1, 9, _cream);
        if (t.winter) {
          px.r(0, 7, 2, 1, _snow);
          px.r(22, 7, 2, 1, _white);
          for (final x in const [5, 11, 17]) {
            px.r(x, 8, 2, 1, _white);
          }
        }
      } else {
        // v1: Rustik ahşap kütük çit.
        void drawRails() {
          for (final ry in const [10, 14]) {
            for (var x = 0; x < 24; x++) {
              final bend = (x >= 5 && x <= 7) || (x >= 16 && x <= 18) ? 1 : 0;
              px.p(x, ry + bend, back ? _wood : _woodLt);
              px.p(x, ry + 1 + bend, back ? _woodDp : _woodDk);
            }
          }
        }

        if (!back) drawRails();
        px.r(11, 8, 2, 9, _bark);
        px.r(11, 8, 1, 9, _wood);
        px.r(0, 7, 2, 10, _bark);
        px.r(1, 7, 1, 10, _barkDk);
        px.r(22, 7, 2, 10, _wood);
        px.r(23, 8, 1, 9, _bark);
        if (back) drawRails();
        if (t.winter) {
          px.r(0, 7, 2, 1, _snow);
          px.r(22, 7, 2, 1, _white);
          px.r(11, 8, 2, 1, _white);
          px.r(3, 9, 7, 1, _white);
          px.r(14, 9, 7, 1, _snow);
        }
      }
      px.outline(_k);

    case 2:
      // L2: Sağlam boyalı çıtalı çit + kapaklı kalın direkler + pirinç topuz.
      final pHi = v == 0 ? _creamHi : _sageHi;
      final pMd = v == 0 ? _cream : _sage;
      final pDk = v == 0 ? _creamDk : _sageDk;
      if (!back) {
        px.r(0, 9, 24, 1, pDk);
        px.r(0, 14, 24, 1, pDk);
      }
      // 4 düzgün çıta (y = 6..16).
      for (final x in const [4, 9, 14, 19]) {
        px.p(x, 6, pHi);
        px.p(x + 1, 6, pMd);
        px.r(x, 7, 1, 10, back ? pMd : pHi);
        px.r(x + 1, 7, 1, 10, back ? pDk : pMd);
      }
      if (back) {
        px.r(0, 9, 24, 2, pDk);
        px.r(0, 14, 24, 1, pDk);
        px.r(0, 9, 24, 1, pMd);
      }
      // Yarım direkler (0..1 ve 22..23 -> birleşince 4px) + pirinç topuzlar.
      px.r(0, 5, 2, 12, pMd);
      px.r(1, 5, 1, 12, pDk);
      px.r(0, 4, 2, 1, _brass);
      px.p(0, 4, _brassHi);
      px.r(22, 5, 2, 12, pHi);
      px.r(23, 5, 1, 12, pMd);
      px.r(22, 4, 2, 1, _brassHi);
      px.p(23, 4, _brass);
      // Taş ayak altlıkları.
      px.r(0, 15, 2, 2, stMd);
      px.r(22, 15, 2, 2, stLt);
      if (t.winter) {
        _snowCap(px, 0, 5, 2);
        _snowCap(px, 22, 5, 2);
        for (final x in const [4, 9, 14, 19]) {
          px.r(x, 6, 2, 1, _white);
        }
      }
      px.outline(_k);

    case 3:
      // L3: Taş sütunlar + alçak taş bordür + kavisli çıtalar + çiçekler.
      final pHi = v == 0 ? _creamHi : _woodHi;
      final pMd = v == 0 ? _cream : _wood;
      final pDk = v == 0 ? _creamDk : _woodDk;
      final sHi = v == 0 ? stHi : const Color(0xFFEBD8B8);
      final sLt = v == 0 ? stLt : const Color(0xFFD4BC96);
      final sMd = v == 0 ? stMd : const Color(0xFFB49872);
      final sDk = v == 0 ? stDk : const Color(0xFF8A7050);

      // Alt taş bordür (y = 14..16, kesintisiz).
      px.r(0, 14, 24, 3, sMd);
      px.r(0, 14, 24, 1, sHi);
      px.r(0, 16, 24, 1, sDk);
      for (final jx in const [6, 12, 18]) {
        px.r(jx, 15, 1, 2, sDk);
      }

      // Kavisli çıtalar (ortada daha yüksek: y = 5..14).
      if (!back) px.r(0, 9, 24, 1, pDk);
      for (final (x, topY) in const [
        (5, 7),
        (8, 6),
        (11, 5),
        (14, 6),
        (17, 7),
      ]) {
        px.r(x, topY, 2, 14 - topY, back ? pDk : pMd);
        px.r(x, topY, 1, 14 - topY, back ? pMd : pHi);
      }
      if (back) {
        px.r(0, 9, 24, 1, pMd);
        px.r(0, 10, 24, 1, pDk);
      }

      // Yarım taş sütunlar (0..3 ve 20..23, y = 3..16).
      px.r(0, 4, 3, 13, sMd);
      px.r(2, 4, 1, 13, sDk);
      px.r(0, 3, 4, 1, sLt);
      px.r(21, 4, 3, 13, sLt);
      px.r(21, 4, 1, 13, sHi);
      px.r(20, 3, 4, 1, sHi);
      px.p(0, 2, _brassHi);
      px.p(23, 2, _brass);

      // Çiçek öbeği.
      if (!back) {
        px.r(4, 13, 3, 1, lfDk);
        px.p(5, 12, flHi);
        px.r(17, 13, 3, 1, lf);
        px.p(18, 12, fl);
      }
      if (t.winter) {
        _snowCap(px, 0, 3, 4);
        _snowCap(px, 20, 3, 4);
        _snowCap(px, 8, 5, 8);
      }
      px.outline(_k);

    case 4:
      // L4: Tuğla duvar kaidesi + ferforje parmaklık + sütun fenerleri!
      final bHi = v == 0 ? _brickHi : const Color(0xFFD8A878);
      final bMd = v == 0 ? _brick : const Color(0xFFB88454);
      final bDk = v == 0 ? _brickDk : const Color(0xFF885C34);
      final mHi = v == 0 ? _ironHi : _brassHi;
      final mMd = v == 0 ? _iron : _brass;
      final mDk = v == 0 ? _ironDk : _brassDk;

      // Tuğla duvar kaidesi (y = 11..16).
      px.r(0, 11, 24, 6, bMd);
      px.r(0, 10, 24, 1, stHi); // taş harpuşta
      px.r(0, 16, 24, 1, bDk);
      for (var y = 12; y <= 15; y += 2) {
        px.r(0, y, 24, 1, bDk);
      }
      for (var x = 3; x < 24; x += 6) {
        px.p(x, 11, bHi);
        px.p(x + 2, 13, bDk);
      }

      // Ferforje parmaklık (y = 4..10).
      px.r(0, 5, 24, 1, mMd);
      px.r(0, 9, 24, 1, mDk);
      for (final x in const [5, 8, 11, 14, 17, 20]) {
        px.r(x, 4, 1, 6, back ? mDk : mMd);
        px.p(x, 3, mHi); // mızrak ucu
      }
      if (!back) {
        // Ortada küçük süslü kıvrım.
        px.p(12, 6, mHi);
        px.p(13, 6, mHi);
        px.p(12, 7, fl);
      }

      // Tuğla köşe babaları (0..2 ve 21..23) + tepe fenerleri!
      px.r(0, 4, 3, 13, bMd);
      px.r(2, 4, 1, 13, bDk);
      px.r(0, 4, 3, 1, stLt);
      px.r(21, 4, 3, 13, bHi);
      px.r(23, 4, 1, 13, bMd);
      px.r(21, 4, 3, 1, stHi);
      // Yarım fener camı (yan yana gelince 2px tam fener!).
      px.r(0, 1, 2, 3, mMd);
      px.p(0, 2, _white);
      px.r(22, 1, 2, 3, mHi);
      px.p(23, 2, _white);

      if (t.winter) {
        _snowCap(px, 0, 1, 2);
        _snowCap(px, 22, 1, 2);
        _snowCap(px, 4, 10, 16);
      }
      px.outline(_k);
      if (t.dark) {
        px.lit(0, 1, 3, 3, _glowHalo);
        px.lit(21, 1, 3, 3, _glowHalo);
        px.lit(0, 2, 2, 2, _glow);
        px.lit(22, 2, 2, 2, _glow);
        px.lit(0, 2, 1, 1, _glowCore);
        px.lit(23, 2, 1, 1, _glowCore);
      }

    default:
      // L5: Mermer sütunlar + altın alemler + KALP OYMALI korkuluk + peri ışıkları!
      final mHi = v == 0 ? _mrbHi : _pmrbHi;
      final mMd = v == 0 ? _mrb : _pmrb;
      final mMid = v == 0 ? _mrbMid : _pmrbMid;
      final mDk = v == 0 ? _mrbDk : _pmrbDk;

      // Mermer alt kaide (y = 13..16).
      px.r(0, 13, 24, 4, mMid);
      px.r(0, 13, 24, 1, mHi);
      px.r(0, 16, 24, 1, mDk);
      px.r(0, 14, 24, 1, _gold);

      // Mermer ve altın korkuluk (y = 5..13).
      px.r(0, 5, 24, 2, mHi);
      px.r(0, 6, 24, 1, _gold);
      for (final x in const [4, 18]) {
        px.r(x, 7, 2, 6, back ? mDk : mMd);
        px.r(x, 7, 1, 6, back ? mMid : mHi);
      }
      // Ortada belirgin altın çerçeveli KALP MADALYON OYMASI (x = 8..15, y = 7..12)!
      px.r(8, 7, 8, 6, back ? mMid : mHi);
      px.r(8, 7, 8, 1, _gold);
      px.r(8, 12, 8, 1, _goldDk);
      // 5×4 belirgin kalp.
      px.p(10, 8, back ? _goldHi : _roseHi);
      px.p(11, 8, back ? _gold : _red);
      px.p(13, 8, back ? _gold : _red);
      px.r(9, 9, 6, 1, back ? _gold : _red);
      px.p(9, 9, back ? _goldHi : _roseHi);
      px.r(10, 10, 4, 1, back ? _goldDk : _red);
      px.r(11, 11, 2, 1, back ? _goldDk : _redDk);

      // Mermer köşe sütunları (0..2 ve 21..23) + uzun altın alemler (y = 0..4)!
      px.r(0, 3, 3, 14, mMd);
      px.r(2, 3, 1, 14, mDk);
      px.r(0, 3, 3, 1, _gold);
      px.r(0, 1, 2, 2, _gold);
      px.p(0, 0, _goldHi);

      px.r(21, 3, 3, 14, mHi);
      px.r(23, 3, 1, 14, mMd);
      px.r(21, 3, 3, 1, _goldHi);
      px.r(22, 1, 2, 2, _goldHi);
      px.p(23, 0, _goldHi);

      if (t.winter) {
        _snowCap(px, 3, 5, 18);
      }
      px.outline(_k);
      if (!back) {
        _gem(px, 11, 9, t, wide: true);
      }
      // Sütunlar arası peri ışıkları.
      for (final (lx, ly, r) in const [
        (4, 6, false),
        (7, 7, true),
        (16, 7, true),
        (19, 6, false),
      ]) {
        _fairyLight(px, lx, ly, t, rose: r, halo: true);
      }
  }
}

void _fenceSide(GPx px, int v, int lv, GardenTime t) {
  // Sağ yan (6×40, ax=3, ay=39): dikey adım fh=24 ile KESİNTİSİZ DÖŞENİR!
  // Her 8 px'de bir direk/çıta dizilir (y=11, 19, 27, 35 → 11+24=35):
  //   y=11..15 arka ana direk (6 px geniş düz kapak + y=8..10 alem/fener)
  //   y=16..18 açık aralık (iki ince dikey ray x=1 ve x=5, ortada 3 px çim boşluğu!)
  //   y=19..23 1. ara çıta (1 px keskin sivri sivri tepe x=3 + düz kenar + düz alt gölge)
  //   y=24..26 açık aralık
  //   y=27..31 2. ara çıta
  //   y=32..34 açık aralık (+ y=32..34 ön ana direk alemi/feneri)
  //   y=35..39 ön ana direk (arka ana direkle birebir örtüşür!)
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (_, fl, _) = _bloom(t, alt: v == 1);

  void drawRails(int y0, int y1, Color leftCol, Color rightCol,
      {Color? outerLeft}) {
    for (var y = y0; y <= y1; y++) {
      if (outerLeft != null) px.p(0, y, outerLeft);
      px.p(1, y, leftCol);
      px.p(5, y, rightCol);
    }
  }

  /// 5 px yüksekliğinde keskin 1 px sivri sivri tepeli çıta + düz alt gölge.
  /// İki ray (x=1, x=5) keskin sivri tepenin iki yanından akmaya devam eder!
  void drawSharpPicket(
      int topY, Color hi, Color md, Color dk, Color railL, Color railR,
      {Color? outerLeft}) {
    // y0: 1 px keskin sivri tepe (x=3), iki yanında boşluk (x=2, x=4) + raylar (x=1, x=5).
    if (outerLeft != null) px.p(0, topY, outerLeft);
    px.p(1, topY, railL);
    px.p(3, topY, t.winter ? _white : hi);
    px.p(5, topY, railR);
    // y0+1: 3 px sivri üçgen omuz (x=2..4), düz dış kenar (x=1, x=5).
    if (outerLeft != null) px.p(0, topY + 1, outerLeft);
    px.p(1, topY + 1, _k);
    px.p(2, topY + 1, t.winter ? _white : hi);
    px.p(3, topY + 1, t.winter ? _white : hi);
    px.p(4, topY + 1, t.winter ? _snow : md);
    px.p(5, topY + 1, _k);
    // y0+2: düz gövde.
    if (outerLeft != null) px.p(0, topY + 2, outerLeft);
    px.p(1, topY + 2, _k);
    px.p(2, topY + 2, hi);
    px.p(3, topY + 2, md);
    px.p(4, topY + 2, dk);
    px.p(5, topY + 2, _k);
    // y0+3: düz alt gövde.
    if (outerLeft != null) px.p(0, topY + 3, outerLeft);
    px.p(1, topY + 3, _k);
    px.p(2, topY + 3, md);
    px.p(3, topY + 3, dk);
    px.p(4, topY + 3, dk);
    px.p(5, topY + 3, _k);
    // y0+4: düz yatay çıta altı gölgesi (yuvarlak değil, köşeli!).
    if (outerLeft != null) px.p(0, topY + 4, outerLeft);
    px.r(1, topY + 4, 5, 1, _k);
  }

  /// 5 px yüksekliğinde düz kapaklı ana direk (y=11..15 ve y=35..39).
  void drawPost(int topY, Color hi, Color md, Color dk,
      {Color? capCol, Color? baseCol}) {
    px.p(0, topY, _k);
    px.r(1, topY, 4, 1, capCol ?? hi);
    if (capCol == null) {
      px.p(3, topY, md);
      px.p(4, topY, dk);
    }
    px.p(5, topY, _k);
    for (var dy = 1; dy <= 2; dy++) {
      px.p(0, topY + dy, _k);
      px.p(1, topY + dy, hi);
      px.p(2, topY + dy, dy == 1 ? hi : md);
      px.p(3, topY + dy, md);
      px.p(4, topY + dy, dk);
      px.p(5, topY + dy, _k);
    }
    px.p(0, topY + 3, _k);
    px.r(1, topY + 3, 4, 1, baseCol ?? dk);
    if (baseCol != null) px.p(1, topY + 3, _lt(baseCol, .2));
    px.p(5, topY + 3, _k);
    px.r(0, topY + 4, 6, 1, _k);
    if (t.winter) {
      px.p(1, topY, _white);
      px.p(2, topY, _white);
      px.p(3, topY, _snow);
    }
  }

  switch (lv) {
    case 1:
      // L1: v0 klasik beyaz çıtalı çit, v1 rustik kütük çit (3 px geniş şeffaf boşluk!).
      final cHi = v == 0 ? _creamHi : _woodLt;
      final cMd = v == 0 ? _cream : _bark;
      final cDk = v == 0 ? _creamDk : _barkDk;
      final rL = v == 0 ? _k : _barkDk;
      final rR = v == 0 ? _creamDk : _wood;
      drawRails(16, 18, rL, rR);
      drawRails(24, 26, rL, rR);
      drawRails(32, 34, rL, rR);
      for (final py in const [19, 27]) {
        if (v == 0) {
          drawSharpPicket(py, cHi, cMd, cDk, rL, rR);
        } else {
          // v1: Rustik ahşap kütük kazık.
          px.p(1, py, rL);
          px.p(3, py, t.winter ? _white : _woodLt);
          px.p(5, py, rR);
          px.p(1, py + 1, _k);
          px.p(2, py + 1, _wood);
          px.p(3, py + 1, _bark);
          px.p(4, py + 1, _barkDk);
          px.p(5, py + 1, _k);
          px.p(1, py + 2, _k);
          px.p(2, py + 2, _bark);
          px.p(3, py + 2, _barkDk);
          px.p(4, py + 2, _barkDk);
          px.p(5, py + 2, _k);
          px.r(1, py + 3, 5, 1, _k);
          px.p(1, py + 4, rL);
          px.p(5, py + 4, rR);
        }
      }
      for (final py in const [11, 35]) {
        drawPost(py, cHi, cMd, cDk);
      }

    case 2:
      // L2: Boyalı çerçeveli çit + pirinç topuzlu direkler + taş altlık!
      final pHi = v == 0 ? _creamHi : _sageHi;
      final pMd = v == 0 ? _cream : _sage;
      final pDk = v == 0 ? _creamDk : _sageDk;
      final rL = v == 0 ? _k : _parkDp;
      drawRails(16, 18, rL, pDk);
      drawRails(24, 26, rL, pDk);
      drawRails(32, 34, rL, pDk);
      for (final py in const [19, 27]) {
        drawSharpPicket(py, pHi, pMd, pDk, rL, pDk);
      }
      for (final py in const [11, 35]) {
        drawPost(py, pHi, pMd, pDk, baseCol: stMd);
        // Sivri pirinç topuz (py-2..py-1: y=9..10 ve y=33..34).
        px.p(2, py - 1, _k);
        px.p(3, py - 1, _brassHi);
        px.p(4, py - 1, _k);
        px.p(3, py - 2, _brass);
      }

    case 3:
      // L3: Sol kenar taş taban şeridi + taş sütunlar + sivri sivri çıtalar + çiçek!
      final pHi = v == 0 ? _creamHi : _woodHi;
      final pMd = v == 0 ? _cream : _wood;
      final pDk = v == 0 ? _creamDk : _woodDk;
      final sHi = v == 0 ? stHi : const Color(0xFFEBD8B8);
      final sLt = v == 0 ? stLt : const Color(0xFFD4BC96);
      final sMd = v == 0 ? stMd : const Color(0xFFB49872);
      final sDk = v == 0 ? stDk : const Color(0xFF8A7050);
      for (final (y0, y1) in const [(16, 18), (24, 26), (32, 34)]) {
        drawRails(y0, y1, sMd, pDk, outerLeft: _k);
        px.p(1, y0, sLt);
      }
      for (final py in const [19, 27]) {
        drawSharpPicket(py, pHi, pMd, pDk, sMd, pDk, outerLeft: _k);
        // Taş alt taban ve çiçek noktası.
        px.p(1, py + 2, sLt);
        px.p(1, py + 3, sMd);
        px.p(2, py + 3, sDk);
        px.p(2, py + 2, fl);
      }
      for (final py in const [11, 35]) {
        drawPost(py, sHi, sMd, sDk, capCol: sHi, baseCol: sDk);
        px.p(2, py - 1, _k);
        px.p(3, py - 1, _brassHi);
        px.p(4, py - 1, _k);
        px.p(3, py - 2, _brass);
      }

    case 4:
      // L4: Tuğla taban şeridi + keskin ferforje sivri mızraklar + sütun fenerleri!
      final bHi = v == 0 ? _brickHi : const Color(0xFFD8A878);
      final bMd = v == 0 ? _brick : const Color(0xFFB88454);
      final bDk = v == 0 ? _brickDk : const Color(0xFF885C34);
      final mHi = v == 0 ? _ironHi : _brassHi;
      final mMd = v == 0 ? _iron : _brass;
      final mDk = v == 0 ? _ironDk : _brassDk;
      for (final (y0, y1) in const [(16, 18), (24, 26), (32, 34)]) {
        drawRails(y0, y1, bMd, mMd, outerLeft: _k);
        px.p(1, y0, bHi);
        px.p(1, y1, bDk);
      }
      for (final py in const [19, 27]) {
        // Keskin sivri demir mızrak ucu + taş harpuşta + tuğla taban!
        px.p(0, py, _k);
        px.p(1, py, bMd);
        px.p(3, py, t.winter ? _white : mHi);
        px.p(5, py, mMd);
        px.p(0, py + 1, _k);
        px.p(1, py + 1, bHi);
        px.p(2, py + 1, mHi);
        px.p(3, py + 1, mMd);
        px.p(4, py + 1, mDk);
        px.p(5, py + 1, _k);
        px.p(0, py + 2, _k);
        px.p(1, py + 2, stHi);
        px.p(2, py + 2, stLt);
        px.p(3, py + 2, mMd);
        px.p(4, py + 2, mDk);
        px.p(5, py + 2, _k);
        px.p(0, py + 3, _k);
        px.p(1, py + 3, bHi);
        px.p(2, py + 3, bMd);
        px.p(3, py + 3, bMd);
        px.p(4, py + 3, bDk);
        px.p(5, py + 3, _k);
        px.r(0, py + 4, 6, 1, _k);
      }
      // Tuğla köşe babaları + tepe fenerleri (y=8..10 ve y=32..34).
      for (final py in const [11, 35]) {
        drawPost(py, bHi, bMd, bDk, capCol: stHi, baseCol: bDk);
        px.r(2, py - 3, 3, 1, _k);
        px.p(1, py - 2, mMd);
        px.p(2, py - 2, _white);
        px.p(3, py - 2, _white);
        px.p(4, py - 2, mDk);
        px.p(1, py - 1, _k);
        px.p(2, py - 1, mMd);
        px.p(3, py - 1, mDk);
        px.p(4, py - 1, _k);
        if (t.winter) {
          px.p(2, py - 3, _white);
          px.p(3, py - 3, _snow);
        }
      }
      if (t.dark) {
        for (final py in const [11, 35]) {
          px.lit(1, py - 3, 4, 3, _glowHalo);
          px.lit(2, py - 2, 2, 1, _glowCore);
        }
      }

    default:
      // L5: Mermer taban + sivri altın alem + pembe kalp detaylı korkuluk + peri ışıkları!
      final mHi = v == 0 ? _mrbHi : _pmrbHi;
      final mMd = v == 0 ? _mrb : _pmrb;
      final mMid = v == 0 ? _mrbMid : _pmrbMid;
      final mDk = v == 0 ? _mrbDk : _pmrbDk;
      for (final (y0, y1) in const [(16, 18), (24, 26), (32, 34)]) {
        drawRails(y0, y1, mMid, _gold, outerLeft: _k);
        px.p(1, y0, mHi);
        px.p(5, y0, _goldHi);
      }
      // Pembe kalp detaylı mermer korkuluk birimleri (y=19..23 ve y=27..31).
      for (final py in const [19, 27]) {
        px.p(0, py, _k);
        px.p(1, py, mHi);
        px.p(3, py, t.winter ? _white : _goldHi);
        px.p(5, py, _gold);
        px.p(0, py + 1, _k);
        px.p(1, py + 1, mHi);
        px.p(2, py + 1, _roseHi);
        px.p(3, py + 1, _rose);
        px.p(4, py + 1, _roseHi);
        px.p(5, py + 1, _k);
        px.p(0, py + 2, _k);
        px.p(1, py + 2, mMd);
        px.p(2, py + 2, _red);
        px.p(3, py + 2, _red);
        px.p(4, py + 2, _roseDk);
        px.p(5, py + 2, _k);
        px.p(0, py + 3, _k);
        px.p(1, py + 3, mHi);
        px.p(2, py + 3, mMid);
        px.p(3, py + 3, _gold);
        px.p(4, py + 3, _goldDk);
        px.p(5, py + 3, _k);
        px.r(0, py + 4, 6, 1, _k);
      }
      // Mermer köşe sütunları + sivri altın alemler (y=8..10 ve y=32..34)!
      for (final py in const [11, 35]) {
        drawPost(py, mHi, mMd, mDk, capCol: _gold, baseCol: mMid);
        px.p(2, py - 3, _k);
        px.p(3, py - 3, _goldHi);
        px.p(4, py - 3, _k);
        px.p(1, py - 2, _k);
        px.p(2, py - 2, _goldHi);
        px.p(3, py - 2, _gold);
        px.p(4, py - 2, _k);
        px.p(1, py - 1, _k);
        px.p(2, py - 1, _goldHi);
        px.p(3, py - 1, _gold);
        px.p(4, py - 1, _goldDk);
        px.p(5, py - 1, _k);
      }
      // Peri ışıkları ve parlayan kalp taşı.
      for (final (ly, r) in const [(17, false), (25, true)]) {
        _fairyLight(px, 5, ly, t, rose: r, halo: false);
      }
      if (t.dark) {
        px.lit(2, 20, 2, 1, _gemLitCore);
        px.lit(2, 28, 2, 1, _gemLitCore);
      }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 6. ÇİT ÇALISI (`hedge`, 2 varyant, KESİNTİSİZ DÖŞENİR!):
//    ön/arka 24×18 (ax=12,ay=17), yan 8×38 (ax=4,ay=37, dikey adım fh=24).
// ═══════════════════════════════════════════════════════════════════════════

(Color hi, Color lt, Color md, Color dk, Color dp) _hedgeRamp(GardenTime t) =>
    switch (t.season) {
      GardenSeason.spring => (
          const Color(0xFFA8EA78),
          const Color(0xFF7CCC58),
          const Color(0xFF52A844),
          const Color(0xFF347E36),
          const Color(0xFF1F5826),
        ),
      GardenSeason.summer => (
          const Color(0xFF80CC6A),
          const Color(0xFF56A64E),
          const Color(0xFF36803C),
          const Color(0xFF225E2E),
          const Color(0xFF154022),
        ),
      GardenSeason.autumn => (
          const Color(0xFFD8C462),
          const Color(0xFFB8A646),
          const Color(0xFF928834),
          const Color(0xFF6C6A26),
          const Color(0xFF4A4A1C),
        ),
      GardenSeason.winter => (
          const Color(0xFF66AC78),
          const Color(0xFF468E5E),
          const Color(0xFF2F704A),
          const Color(0xFF205438),
          const Color(0xFF143926),
        ),
    };

void _paintHedge(GPx px, int v, int dir, int lv, GardenTime t) {
  if (dir == 1) {
    _hedgeSide(px, v, lv, t);
  } else {
    _hedgeFrontBack(px, v, dir == 2, lv, t);
  }
}

void _hedgeFrontBack(GPx px, int v, bool back, int lv, GardenTime t) {
  // Orijinal alan: x = 0..23, y = 6..17 (üst pay y = 0..5).
  final (hi, lt, md, dk, dp) = _hedgeRamp(t);
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (flHi, fl, flDk) = _bloom(t);
  final (fl2Hi, fl2, _) = _bloom(t, alt: true);

  void fillFoliageBand(int yTop, int yBot, {bool scallopedTop = false}) {
    for (var x = 0; x < 24; x++) {
      final bump = scallopedTop && ((x % 8 == 0) || (x % 8 == 7)) ? 1 : 0;
      final t0 = yTop + bump;
      for (var y = t0; y <= yBot; y++) {
        Color col;
        if (y <= t0 + 1) {
          col = back ? md : lt;
        } else if (y == t0 + 2) {
          col = back ? dk : md;
        } else if (y < yBot - 1) {
          col = back ? dp : dk;
        } else {
          col = dp;
        }
        px.p(x, y, col);
      }
    }
    // Şaşırtmalı yaprak yastıkları (dikişsiz 24px sarmalı).
    final shift = back ? 3 : 0;
    for (final cx in const [1, 9, 17]) {
      for (var dx = 0; dx < 5; dx++) {
        px.p((cx + dx + shift) % 24, yTop + 1, back ? lt : hi);
      }
    }
    for (var row = yTop + 3; row <= yBot - 2; row += 2) {
      final rowOff = ((row - yTop) ~/ 2).isOdd ? 3 : 0;
      for (final cx in const [0, 6, 12, 18]) {
        for (var dx = 0; dx < 4; dx++) {
          px.p((cx + dx + rowOff + shift) % 24, row, back ? dk : md);
        }
        px.p((cx + rowOff + shift) % 24, row, back ? md : lt);
      }
    }
  }

  void addFlowers(List<(int, int)> spots) {
    for (var i = 0; i < spots.length; i++) {
      final (fx, fy) = spots[i];
      final cHi = i.isEven ? flHi : fl2Hi;
      final cMd = i.isEven ? fl : fl2;
      px.p(fx % 24, fy, cHi);
      px.p((fx + 1) % 24, fy, cMd);
      if (fy + 1 <= 15) px.p(fx % 24, fy + 1, flDk);
    }
  }

  switch (lv) {
    case 1:
      // L1: Doğal, hafif dağınık/alçak bahçe çalısı (y = 8..16).
      fillFoliageBand(8, 16, scallopedTop: true);
      if (t.winter) {
        for (var x = 0; x < 24; x++) {
          final t0 = (x % 8 == 0 || x % 8 == 7) ? 9 : 8;
          px.r(x, t0, 1, 2, _white);
          px.p(x, t0 + 2, _snowSh);
        }
      }
      if (v == 1) {
        addFlowers(
            const [(2, 9), (7, 12), (11, 9), (15, 12), (20, 10), (4, 13)]);
      }
      px.outline(_k);

    case 2:
      // L2: Düzgün yüksek şimşir duvar (y = 5..14) + ahşap/parke alt bordür (y = 14..16).
      fillFoliageBand(5, 14, scallopedTop: false);
      // Alt ahşap/taş bahçe bordürü.
      px.r(0, 14, 24, 3, _wood);
      px.r(0, 14, 24, 1, _woodLt);
      px.r(0, 16, 24, 1, _woodDk);
      for (final jx in const [4, 10, 16, 22]) {
        px.r(jx, 14, 1, 3, _woodDp);
      }
      if (t.winter) {
        for (var x = 0; x < 24; x++) {
          final drop = (x % 6 < 3) ? 2 : 1;
          px.r(x, 5, 1, drop, _white);
          px.p(x, 5 + drop, _snowSh);
        }
      }
      if (v == 1) {
        addFlowers(
            const [(3, 7), (9, 9), (15, 7), (21, 10), (6, 11), (18, 11)]);
      }
      px.outline(_k);

    case 3:
      // L3: Kesme taş duvar kaidesi + dalgalı yüksek çiçekli çalı!
      fillFoliageBand(4, 13, scallopedTop: true);
      // Kesme taş duvar (y = 13..16).
      px.r(0, 13, 24, 4, stMd);
      px.r(0, 13, 24, 1, stHi);
      px.r(0, 16, 24, 1, stDk);
      for (final jx in const [6, 12, 18]) {
        px.r(jx, 14, 1, 3, stDk);
      }
      // Taş kenar babaları (döşenince birleşir).
      px.r(0, 11, 2, 6, stLt);
      px.r(22, 11, 2, 6, stHi);
      if (t.winter) {
        for (var x = 0; x < 24; x++) {
          final t0 = (x % 8 == 0 || x % 8 == 7) ? 5 : 4;
          px.r(x, t0, 1, 2, _white);
          px.p(x, t0 + 2, _snowSh);
        }
      }
      // v0 ince beyaz tomurcuklar, v1 bol çiçek şöleni.
      if (v == 1) {
        addFlowers(const [
          (2, 6),
          (6, 9),
          (10, 6),
          (14, 8),
          (18, 6),
          (21, 9),
          (8, 11),
          (16, 11),
        ]);
      } else {
        for (final (fx, fy) in const [(5, 7), (12, 6), (19, 8)]) {
          px.p(fx, fy, _creamHi);
          px.p(fx + 1, fy, _cream);
        }
      }
      px.outline(_k);

    case 4:
      // L4: Oymalı taş duvar üstünde İKİ TOPİARY KÜRESİ + gül çelengi!
      fillFoliageBand(6, 12, scallopedTop: false);
      // İki budanmış topiary küresi (x=6 ve x=18 merkezli, y=1..6)!
      for (final cx in const [6.5, 17.5]) {
        px.r(cx.round() - 1, 5, 2, 2, _bark); // küçük gövde
        px.ellipse(cx, 3.5, 3.2, 2.5, dk);
        px.ellipse(cx - 0.3, 3.2, 2.6, 2.0, md);
        px.ellipse(cx - 0.8, 2.6, 1.5, 1.1, back ? lt : hi);
      }
      // Oymalı taş duvar (y = 12..16).
      px.r(0, 12, 24, 5, stMd);
      px.r(0, 12, 24, 1, stHi);
      px.r(0, 13, 24, 1, stLt);
      px.r(0, 16, 24, 1, stDk);
      for (final jx in const [0, 8, 16, 23]) {
        px.r(jx, 13, 1, 4, stDk);
      }
      // Ön yüzde gül çelengi (v1 ekstra zengin).
      if (!back) {
        for (var x = 2; x <= 21; x += 3) {
          final sy = 8 + ((x - 12).abs() < 5 ? 1 : 0);
          px.p(x, sy, flHi);
          px.p(x + 1, sy, fl);
        }
      }
      if (v == 1) {
        addFlowers(const [(5, 2), (17, 2), (11, 7), (2, 9), (21, 9)]);
      }
      if (t.winter) {
        _snowCap(px, 4, 1, 5);
        _snowCap(px, 15, 1, 5);
        _snowCap(px, 0, 6, 24);
      }
      px.outline(_k);

    default:
      // L5: Mermer-altın duvar + MERKEZ KALP TOPİARY + kenar altın sütunlar + peri ışıkları!
      final mHi = v == 0 ? _mrbHi : _pmrbHi;
      final mMd = v == 0 ? _mrb : _pmrb;
      final mMid = v == 0 ? _mrbMid : _pmrbMid;
      final mDk = v == 0 ? _mrbDk : _pmrbDk;

      fillFoliageBand(6, 12, scallopedTop: false);
      // Kenarlarda altın uçlu küçük budanmış sütunlar (0..2 ve 21..23).
      px.r(0, 3, 2, 4, md);
      px.p(0, 3, hi);
      px.p(0, 2, _goldHi);
      px.r(22, 3, 2, 4, dk);
      px.p(23, 2, _gold);

      // Merkezde büyük KALP ŞEKLİNDE TOPİARY (x=7..16, y=0..6)!
      px.ellipse(9.5, 2.5, 2.6, 2.0, dk);
      px.ellipse(14.5, 2.5, 2.6, 2.0, dk);
      px.ellipse(9.2, 2.2, 2.1, 1.6, back ? md : lt);
      px.ellipse(14.2, 2.2, 2.1, 1.6, back ? md : lt);
      px.p(8, 1, back ? lt : hi);
      px.p(13, 1, back ? lt : hi);
      px.r(9, 4, 6, 2, md);
      px.r(10, 5, 4, 2, dk);
      px.r(11, 6, 2, 1, dp);

      // Mermer & altın duvar tabanı (y = 12..16).
      px.r(0, 12, 24, 5, mMid);
      px.r(0, 12, 24, 1, mHi);
      px.r(0, 13, 24, 1, _gold);
      px.r(0, 16, 24, 1, mDk);
      px.r(0, 11, 2, 6, mMd);
      px.r(22, 11, 2, 6, mHi);
      px.p(0, 11, _goldHi);
      px.p(23, 11, _goldHi);

      // Ön merkezde altın fiyonk & yakut taş.
      if (!back) {
        px.r(9, 7, 2, 2, _rose);
        px.r(13, 7, 2, 2, _rose);
        px.r(11, 7, 2, 2, _gold);
        px.p(11, 7, _goldHi);
      }
      if (v == 1) {
        addFlowers(const [(8, 2), (14, 2), (4, 8), (19, 8), (6, 10), (17, 10)]);
      }
      if (t.winter) {
        _snowCap(px, 8, 0, 3);
        _snowCap(px, 13, 0, 3);
        _snowCap(px, 2, 6, 5);
        _snowCap(px, 17, 6, 5);
      }
      px.outline(_k);
      if (!back) {
        _gem(px, 11, 7, t, wide: true);
      }
      for (final (lx, ly, r) in const [
        (3, 8, false),
        (7, 10, true),
        (16, 10, true),
        (20, 8, false),
        (12, 3, false),
      ]) {
        _fairyLight(px, lx, ly, t, rose: r, halo: true);
      }
  }
}

void _hedgeSide(GPx px, int v, int lv, GardenTime t) {
  // Sağ yan (8×38, ax=4, ay=37): dikey adım fh=24 ile KESİNTİSİZ DÖŞENİR!
  // Üst düzlem y=top..29, ön dikey yüz y=30..36, dış hat x=0, x=7, y=37.
  // Dikişsiz birleşim için üst uç (y=top) keskin siyah bar yerine yumuşak koyu
  // yaprakla biter; sol/sağ/alt kenarlar net dış hatlıdır.
  final (hi, lt, md, dk, dp) = _hedgeRamp(t);
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (flHi, fl, _) = _bloom(t);
  final (fl2Hi, fl2, _) = _bloom(t, alt: true);

  void fillVerticalHedge(int yTop, int frontY,
      {bool hasBase = false, Color? baseHi, Color? baseMd, Color? baseDk}) {
    // Gövde (x = 1..6, y = yTop..36).
    for (var y = yTop; y <= 36; y++) {
      final isFront = y >= frontY;
      for (var x = 1; x <= 6; x++) {
        Color col;
        if (isFront) {
          col = x <= 2 ? md : (x <= 4 ? dk : dp);
        } else {
          col = x == 1 ? hi : (x <= 3 ? lt : (x <= 5 ? md : dk));
        }
        // 8px periyotlu yaprak dokusu (24'ü tam böler!).
        final py = (y - yTop) % 8;
        if (!isFront && (py == 1 || py == 2) && x >= 2 && x <= 4) {
          col = x == 2 ? hi : lt;
        }
        if (!isFront && (py == 5) && x >= 3 && x <= 5) {
          col = dk;
        }
        px.p(x, y, col);
      }
    }
    if (hasBase && baseMd != null) {
      // Sağ yan alt bordür + ön taban kaidesi.
      px.r(1, 33, 6, 4, baseMd);
      px.r(1, 33, 6, 1, baseHi ?? baseMd);
      px.r(1, 36, 6, 1, baseDk ?? baseMd);
      // Sağ kenarda baştan sona kesintisiz bordür şeridi (önü sağa bakar!).
      px.r(6, yTop, 1, 33 - yTop, baseMd);
    }
  }

  void outlineSidesAndBottom(int yTop) {
    // Sol ve sağ dikey dış hatlar + alt yatay dış hat (üstte sert çizgi koyma
    // ki 24px aralıkla üst üste binince kara dikiş oluşmasın).
    for (var y = yTop; y <= 37; y++) {
      for (final x in const [0, 7]) {
        if (px.c.pixel(x, y).a == 0) {
          final adj = x == 0 ? 1 : 6;
          if (px.c.pixel(adj, y).a > 0) px.p(x, y, _k);
        }
      }
    }
    for (var x = 1; x <= 6; x++) {
      if (px.c.pixel(x, 36).a > 0) px.p(x, 37, _k);
    }
  }

  switch (lv) {
    case 1:
      // L1: Doğal, daha ince ve hafif dağınık çalı (x = 2..5 + yaprak çıkıntıları, y = 9..36).
      // 24 px dikey adımda dikişsiz birleşim için ön yüz y>=33 (24+9=33) başlar!
      for (var y = 9; y <= 36; y++) {
        final isFront = y >= 33;
        final py = (y - 9) % 8;
        final x0 = (py == 2 || py == 3) ? 1 : 2;
        final x1 = (py == 5 || py == 6) ? 6 : 5;
        for (var x = x0; x <= x1; x++) {
          Color col;
          if (isFront) {
            col = x <= 2 ? md : (x <= 4 ? dk : dp);
          } else {
            col = x == x0 ? hi : (x <= 3 ? lt : (x <= 4 ? md : dk));
          }
          px.p(x, y, col);
        }
      }
      if (t.winter) {
        for (var y = 9; y <= 32; y++) {
          px.r(2, y, 3, 1, y % 4 == 0 ? _white : _snow);
        }
      }
      if (v == 1) {
        for (var y = 11; y <= 29; y += 6) {
          px.p(2, y, (y ~/ 6).isEven ? flHi : fl2Hi);
          px.p(3, y, (y ~/ 6).isEven ? fl : fl2);
        }
      }
      // Doğal kontur: sol ve sağ kenar yaprak sınırına tam oturur, alt dış hat
      // yalnızca gövde genişliğince çizilir (y+24 bindirmesinde çıkıntı/dikiş bırakmaz).
      for (var y = 9; y <= 36; y++) {
        final py = (y - 9) % 8;
        final x0 = (py == 2 || py == 3) ? 1 : 2;
        final x1 = (py == 5 || py == 6) ? 6 : 5;
        px.p(x0 - 1, y, _k);
        px.p(x1 + 1, y, _k);
      }
      for (var x = 2; x <= 5; x++) {
        px.p(x, 37, _k);
      }

    case 2:
      fillVerticalHedge(5, 29,
          hasBase: true, baseHi: _woodLt, baseMd: _wood, baseDk: _woodDk);
      if (t.winter) {
        for (var y = 5; y <= 28; y++) {
          px.r(1, y, 4, 1, _white);
          px.p(5, y, _snow);
        }
      }
      if (v == 1) {
        for (var y = 7; y <= 31; y += 6) {
          px.p(2, y, flHi);
          px.p(3, y, fl);
          px.p(5, y + 2, fl2);
        }
      }
      outlineSidesAndBottom(5);

    case 3:
      fillVerticalHedge(4, 28,
          hasBase: true, baseHi: stHi, baseMd: stMd, baseDk: stDk);
      if (t.winter) {
        for (var y = 4; y <= 27; y++) {
          px.r(1, y, 4, 1, _white);
          px.p(5, y, _snowSh);
        }
      }
      if (v == 1) {
        for (var y = 6; y <= 30; y += 4) {
          px.p(2, y, (y ~/ 4).isEven ? flHi : fl2Hi);
          px.p(4, y + 1, (y ~/ 4).isEven ? fl : fl2);
        }
      } else {
        for (var y = 8; y <= 28; y += 8) {
          px.p(3, y, _creamHi);
        }
      }
      outlineSidesAndBottom(4);

    case 4:
      // L4: Taş kaide + 12px periyotlu topiary küreleri (24'ü tam böler!).
      fillVerticalHedge(6, 30,
          hasBase: true, baseHi: stHi, baseMd: stMd, baseDk: stDk);
      for (final cy in const [3.5, 15.5, 27.5]) {
        px.ellipse(4.0, cy, 2.8, 2.4, dk);
        px.ellipse(3.6, cy - 0.3, 2.2, 1.8, md);
        px.ellipse(3.0, cy - 0.7, 1.2, 1.0, hi);
        if (v == 1) px.p(4, cy.round(), flHi);
        if (t.winter) _snowCap(px, 2, (cy - 2).round(), 4);
      }
      outlineSidesAndBottom(1);

    default:
      // L5: Mermer & altın kaide + 24px periyotlu KALP TOPİARY + peri ışıkları!
      final mHi = v == 0 ? _mrbHi : _pmrbHi;
      final mMid = v == 0 ? _mrbMid : _pmrbMid;
      final mDk = v == 0 ? _mrbDk : _pmrbDk;
      fillVerticalHedge(6, 30,
          hasBase: true, baseHi: mHi, baseMd: mMid, baseDk: mDk);
      px.r(1, 34, 6, 1, _gold);
      // 24px periyotla tekrarlanan belirgin kalp topiary tepeleri (y=1..6 ve y=25..30)!
      for (final topY in const [1, 25]) {
        // Çift loblu kalp tacı.
        px.r(1, topY + 1, 2, 2, lt);
        px.p(1, topY + 1, hi);
        px.r(5, topY + 1, 2, 2, dk);
        px.p(5, topY + 1, md);
        px.r(1, topY + 2, 6, 2, md);
        px.r(1, topY + 2, 2, 1, hi);
        px.r(2, topY + 4, 4, 1, dk);
        px.r(3, topY + 5, 2, 1, _gold);
        px.p(3, topY + 5, _goldHi);
        if (v == 1) {
          px.p(2, topY + 2, flHi);
          px.p(5, topY + 3, fl);
        }
        if (t.winter) {
          px.r(1, topY, 2, 1, _white);
          px.r(5, topY, 2, 1, _snow);
        }
      }
      outlineSidesAndBottom(0);
      for (final (ly, r) in const [
        (10, false),
        (16, true),
        (22, false),
        (34, false),
      ]) {
        _fairyLight(px, 5, ly, t, rose: r, halo: false);
      }
      if (t.dark) {
        px.lit(3, 6, 2, 1, _gemLitCore);
        px.lit(3, 30, 2, 1, _gemLitCore);
      }
  }
}
