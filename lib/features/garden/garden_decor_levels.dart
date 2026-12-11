// Yükseltme (seviye 2 ve 3) piksel süsleme katmanları.
// Herkese açık API: [kUpgradableKinds], [kMaxItemLevel], [paintLevelOverlay].
//
// Her katman tam [GardenKind.w]×[GardenKind.h] boyutunda, yalnız eklenen
// süslemelerin bulunduğu şeffaf bir tuval döndürür; normal eşya çiziminin
// üstüne doğrudan bindirilir. Seviye 1 tamamen şeffaftır; seviye 2 yapıyı
// daha sağlam ve özenli (taş kaide, pirinç aksam, boyalı pervaz, çiçeklik),
// seviye 3 ise seviye 2'nin üstüne altın varak, kalp süsleri, pembe/kırmızı
// kurdele-flama, peri ışıkları ve parlayan taşlar ekleyerek romantikleştirir.

import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_px.dart';
import 'garden_shop_kinds.dart';
import 'garden_time.dart';

/// Seviye yükseltmesi yapılabilen bahçe eşyası türleri.
const Set<String> kUpgradableKinds = {
  'picketFence',
  'hedge',
  'lamp',
  'bench',
  'well',
  'fountain',
  'gazebo',
  'catHouse',
  'apiary',
  'birdhouse',
  'mailbox',
  'toolShed',
  'heartBench',
  'catTree',
};

/// Bir eşyanın ulaşabileceği en yüksek seviye.
const int kMaxItemLevel = 3;

// ── Ortak palet (garden_decor_built.dart / garden_decor_shop.dart ile uyumlu) ──

const _k = Color(0xFF2E2018);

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

// Pirinç (seviye 2 donanım)
const _brassHi = Color(0xFFF6DC86);
const _brass = Color(0xFFC89A3A);
const _brassDk = Color(0xFF8A621E);

// Altın varak (seviye 3 lüks süsleme)
const _goldHi = Color(0xFFFFF5B8);
const _goldLt = Color(0xFFFFE26E);
const _gold = Color(0xFFFFC533);
const _goldDk = Color(0xFFC6841A);

// Boyalı krem ve yumuşak ahşap pervaz
const _creamHi = Color(0xFFFFFCF2);
const _cream = Color(0xFFF3EBDC);
const _creamMid = Color(0xFFDCD0BC);
const _creamDk = Color(0xFFA89882);

const _woodHi = Color(0xFFE2B07E);
const _wood = Color(0xFFB07A4C);
const _woodDk = Color(0xFF7A4A2E);

// Romantik pembe / yakut kırmızı (kurdele, flama, kalp, kadife)
const _roseHi = Color(0xFFFFD0E2);
const _rose = Color(0xFFFF6E9C);
const _roseDk = Color(0xFFD03E6E);

const _redHi = Color(0xFFFF8290);
const _red = Color(0xFFE23A4A);
const _redDk = Color(0xFFB02636);
const _redDp = Color(0xFF781826);

// Pişmiş tuğla / sıcak panjur yeşili (kulübe detayları)
const _brickHi = Color(0xFFD67A62);
const _brick = Color(0xFFB45A44);
const _brickDk = Color(0xFF7E3A2A);

const _sageHi = Color(0xFF9AC898);
const _sage = Color(0xFF649A68);
const _sageDk = Color(0xFF3E6E46);

// Kar
const _white = Color(0xFFFFFFFF);
const _snow = Color(0xFFF2F7FD);
const _snowSh = Color(0xFFC3D3EA);

// Mevsimlik yaprak & çiçekler
const _leafHi = Color(0xFF94DC68);
const _leaf = Color(0xFF58B14C);
const _leafDk = Color(0xFF3C8A36);
const _pineLt = Color(0xFF4CA864);
const _pine = Color(0xFF2F7D4A);
const _pineDk = Color(0xFF1F5A34);
const _autHi = Color(0xFFFFD662);
const _aut = Color(0xFFE07F28);
const _autRed = Color(0xFFC43A22);

// Işıklar ve parlayan taşlar
const _glowCore = Color(0xFFFFFBE0);
const _glowHi = Color(0xFFFFE9A8);
const _glow = Color(0xFFFFC867);
const _glowHalo = Color(0x48FFD870);

const _gemDayHi = Color(0xFFFFC8DC);
const _gemDay = Color(0xFFE83868);
const _gemLitCore = Color(0xFFFFF4FA);
const _gemLit = Color(0xFFFF6EA4);
const _gemHalo = Color(0x4CFF6E9C);

const _amberDayHi = Color(0xFFFFF0A8);
const _amberDay = Color(0xFFF2A828);
const _amberLitCore = Color(0xFFFFFCE0);
const _amberLit = Color(0xFFFFD458);

int _mod(int v, int n) => n <= 1 ? 0 : ((v % n) + n) % n;

/// [kind] eşyasının [level] yükseltme katmanı (tam `w × h`, şeffaf zeminli).
///
/// [level] 1 (veya daha küçük) ise tamamen şeffaf tuval döner. Seviye 2
/// dayanıklı ve özenli yükseltme, seviye 3 ise seviye 2 üstüne romantik altın
/// süslemeler, kalpler, peri ışıkları ve parlayan taşlar ekler.
PixelCanvas paintLevelOverlay(
  String kind,
  int variant,
  int level,
  GardenTime t,
) {
  final spec = gardenKind(kind);
  if (spec == null) {
    throw ArgumentError.value(kind, 'kind', 'Bilinmeyen bahçe eşyası');
  }
  if (level <= 1 || !kUpgradableKinds.contains(kind)) {
    return PixelCanvas(spec.w, spec.h);
  }
  final lv = level.clamp(2, kMaxItemLevel);
  final v = _mod(variant, spec.variants);
  final px = GPx.size(spec.w, spec.h, t.soft);
  switch (kind) {
    case 'picketFence':
      _picketFenceOverlay(px, v, lv, t);
    case 'hedge':
      _hedgeOverlay(px, v, lv, t);
    case 'lamp':
      _lampOverlay(px, lv, t);
    case 'bench':
      _benchOverlay(px, lv, t);
    case 'well':
      _wellOverlay(px, lv, t);
    case 'fountain':
      _fountainOverlay(px, lv, t);
    case 'gazebo':
      _gazeboOverlay(px, lv, t);
    case 'catHouse':
      _catHouseOverlay(px, lv, t);
    case 'apiary':
      _apiaryOverlay(px, lv, t);
    case 'birdhouse':
      _birdhouseOverlay(px, v, lv, t);
    case 'mailbox':
      _mailboxOverlay(px, lv, t);
    case 'toolShed':
      _toolShedOverlay(px, lv, t);
    case 'heartBench':
      _heartBenchOverlay(px, lv, t);
    case 'catTree':
      _catTreeOverlay(px, lv, t);
  }
  return px.c;
}

// ── Yardımcı çizim parçaları ──

/// Çıkıntılı bir süslemeyi kendi pürüzsüz 1px dış hattıyla ([_k]) çizip ana
/// katmana bindirir (köşeli siyah kutular oluşturmaz).
void _outlined(GPx dst, void Function(GPx s) draw) {
  final sub = GPx.size(dst.c.width, dst.c.height, dst.tint);
  draw(sub);
  sub.outline(_k);
  dst.blit(sub, 0, 0);
}

(Color hi, Color lt, Color md, Color dk, Color dp) _stone(GardenTime t) =>
    t.winter
        ? (_stWinHi, _stWinLt, _stWinMd, _stWinDk, _stWinDp)
        : (_stHi, _stLt, _stMd, _stDk, _stDp);

(Color leafDk, Color leaf, Color leafHi, Color flA, Color flB) _flora(
  GardenTime t,
) =>
    switch (t.season) {
      GardenSeason.spring => (_leafDk, _leaf, _leafHi, _rose, _goldLt),
      GardenSeason.summer => (_leafDk, _leaf, _leafHi, _redHi, _roseHi),
      GardenSeason.autumn => (_woodDk, _aut, _autHi, _autRed, _autHi),
      GardenSeason.winter => (_pineDk, _pine, _pineLt, _red, _redHi),
    };

/// Yukarı bakan yeni yüzeylere kış karı şapkası.
void _snowCap(GPx px, int x, int y, int w) {
  if (w <= 0) return;
  px.r(x, y, w, 1, _snow);
  final litW = max(1, (w * 2) ~/ 3);
  px.r(x, y, litW, 1, _white);
  if (w >= 4) {
    px.p(x + w - 1, y, _snowSh);
  }
}

/// Taş kaide / temel bloğu (üst aydınlık pah, derz çizgileri, koyu alt kenar).
void _stonePlinth(
  GPx px,
  int x,
  int y,
  int w,
  int h,
  GardenTime t, {
  int jointStep = 4,
  bool outlineBottom = true,
  bool outlineSides = true,
  bool snowTop = true,
}) {
  final (hi, lt, md, dk, dp) = _stone(t);
  final bodyH = outlineBottom && h >= 2 ? h - 1 : h;
  px.r(x, y, w, bodyH, md);
  px.r(x, y, w, 1, lt);
  px.r(x, y, max(1, w ~/ 2), 1, hi);
  if (bodyH >= 2) {
    px.r(x, y + bodyH - 1, w, 1, dk);
  }
  if (w >= 4) {
    px.r(x + w - 1, y, 1, bodyH, dk);
  }
  if (jointStep > 0 && w >= jointStep + 1) {
    for (var jx = x + jointStep; jx < x + w - 1; jx += jointStep) {
      px.r(jx, y, 1, bodyH, dp);
    }
  }
  if (outlineBottom) {
    px.r(x, y + h - 1, w, 1, _k);
  }
  if (outlineSides && x > 0) {
    px.r(x - 1, y, 1, h, _k);
  }
  if (outlineSides && x + w < px.c.width) {
    px.r(x + w, y, 1, h, _k);
  }
  if (t.winter && snowTop) {
    _snowCap(px, x, y, w);
  }
}

/// Peri ışığı noktası (gece/akşam kendi ışığıyla parlar + yumuşak hale).
void _fairyLight(
  GPx px,
  int x,
  int y,
  GardenTime t, {
  bool rose = false,
  bool halo = true,
}) {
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

/// Parlayan mücevher taşı (yakut/pembe veya bal kehribarı).
void _gem(
  GPx px,
  int x,
  int y,
  GardenTime t, {
  bool wide = false,
  bool amber = false,
}) {
  final w = wide ? 2 : 1;
  if (t.dark) {
    final h = amber ? _glowHalo : _gemHalo;
    px.lit(x - 1, y, 1, 1, h);
    px.lit(x + w, y, 1, 1, h);
    px.lit(x, y - 1, w, 1, h);
    px.lit(x, y + 1, w, 1, h);
    px.lit(x, y, w, 1, amber ? _amberLit : _gemLit);
    px.lit(x, y, 1, 1, amber ? _amberLitCore : _gemLitCore);
  } else {
    px.r(x, y, w, 1, amber ? _amberDay : _gemDay);
    px.p(x, y, amber ? _amberDayHi : _gemDayHi);
  }
}

/// Küçük 3×3 mikro kalp (merkez x = [cx], üst satır = [topY]).
void _microHeart(
  GPx px,
  int cx,
  int topY,
  GardenTime t, {
  bool lit = false,
  bool pale = false,
}) {
  final hi = pale ? _white : _roseHi;
  final mid = pale ? _roseHi : _red;
  final left = pale ? _white : _rose;
  final dk = pale ? _rose : _redDk;
  px.p(cx - 1, topY, hi);
  px.p(cx + 1, topY, mid);
  px.r(cx - 1, topY + 1, 3, 1, mid);
  px.p(cx - 1, topY + 1, left);
  px.p(cx + 1, topY + 1, dk);
  px.p(cx, topY + 2, dk);
  if (lit && t.dark) {
    px.lit(cx, topY + 1, 1, 1, _gemLitCore);
  } else {
    px.p(cx, topY + 1, hi);
  }
}

/// 5×4 belirgin romantik kalp (temiz şekilli dış hatlı, isteğe bağlı altın çerçeveli).
void _heart5(
  GPx px,
  int cx,
  int topY,
  GardenTime t, {
  bool goldRim = false,
  bool litCenter = true,
}) {
  _outlined(px, (s) {
    if (goldRim) {
      // Kalp formunu saran zarif altın halka.
      s.r(cx - 2, topY, 5, 2, _gold);
      s.p(cx - 2, topY, _goldHi);
      s.p(cx + 2, topY, _goldDk);
      s.r(cx - 2, topY + 2, 5, 1, _gold);
      s.p(cx + 2, topY + 2, _goldDk);
      s.r(cx - 1, topY + 3, 3, 1, _goldDk);
      s.p(cx, topY + 4, _gold);
    }
    s.p(cx - 1, topY, _roseHi);
    s.p(cx + 1, topY, _red);
    s.r(cx - 2, topY + 1, 5, 1, _red);
    s.p(cx - 2, topY + 1, _roseHi);
    s.p(cx - 1, topY + 1, _rose);
    s.p(cx + 2, topY + 1, _redDk);
    s.r(cx - 1, topY + 2, 3, 1, _red);
    s.p(cx + 1, topY + 2, _redDk);
    s.p(cx, topY + 3, _redDp);
  });
  if (litCenter) {
    _gem(px, cx, topY + 1, t);
  }
}

/// Pembe/kırmızı saten fiyonk: tek piksel merkezli ([wideKnot]=false → 5px)
/// veya iki piksel merkezli ([wideKnot]=true → 6px, 2px geniş direkler için).
void _ribbonBow(
  GPx px,
  int cx,
  int cy,
  GardenTime t, {
  bool tails = true,
  bool goldKnot = false,
  bool wideKnot = false,
  bool outlined = false,
}) {
  final kw = wideKnot ? 2 : 1;
  void paint(GPx s) {
    s.r(cx - 2, cy, 2, 2, _rose);
    s.p(cx - 2, cy, _roseHi);
    s.p(cx - 1, cy + 1, _roseDk);
    s.r(cx + kw, cy, 2, 2, _rose);
    s.p(cx + kw + 1, cy + 1, _roseDk);
    s.r(cx, cy, kw, 2, goldKnot ? _gold : _red);
    s.p(cx, cy, goldKnot ? _goldHi : _redHi);
    if (tails) {
      s.p(cx - 1, cy + 2, _roseDk);
      s.p(cx + kw, cy + 2, _roseDk);
    }
  }

  if (outlined) {
    _outlined(px, paint);
  } else {
    paint(px);
  }
  if (t.dark && goldKnot) {
    px.lit(cx, cy, kw, 1, _glowHi);
  }
}

/// Küçük ahşap/boyalı çiçeklik kutusu (şekilli organik dış hatlı).
void _flowerBox(
  GPx px,
  int x,
  int y,
  int w,
  GardenTime t, {
  bool goldTrim = false,
}) {
  final (lfDk, lf, lfHi, flA, flB) = _flora(t);
  _outlined(px, (s) {
    s.r(x, y, w, 2, _wood);
    s.r(x, y, w, 1, goldTrim ? _gold : _woodHi);
    s.r(x, y + 1, w, 1, _woodDk);
    if (goldTrim) {
      s.p(x, y, _goldHi);
      s.p(x + w - 1, y, _goldDk);
    } else {
      s.p(x, y + 1, _brass);
      s.p(x + w - 1, y + 1, _brassDk);
    }
    s.r(x, y - 1, w, 1, lfDk);
    for (var fx = x; fx < x + w; fx++) {
      final i = fx - x;
      if (i.isEven) s.p(fx, y - 1, lf);
      if (w >= 4 && i % 2 == 1 && fx < x + w - 1) {
        s.p(fx, y - 2, i % 4 == 1 ? flA : flB);
        s.p(fx - 1, y - 1, lfHi);
      } else if (w < 4 && i == w ~/ 2) {
        s.p(fx, y - 2, flA);
      }
    }
    if (t.winter) {
      _snowCap(s, x, y - 1, w);
      if (w >= 4) {
        s.p(x + 1, y - 1, _red);
        s.p(x + w - 2, y - 1, _redHi);
      }
    }
  });
}

/// Küçük asılı fener (3×4, [x] sol üst; şekilli dış hatlı, gece sıcak parlar).
void _miniLantern(
  GPx px,
  int x,
  int y,
  GardenTime t, {
  bool gold = true,
  bool hookUp = false,
}) {
  final mHi = gold ? _goldHi : _brassHi;
  final m = gold ? _gold : _brass;
  final mDk = gold ? _goldDk : _brassDk;
  _outlined(px, (s) {
    if (hookUp) s.p(x + 1, y - 1, m);
    s.r(x, y, 3, 1, m);
    s.p(x, y, mHi);
    s.p(x + 2, y, mDk);
    s.r(x, y + 1, 1, 2, m);
    s.r(x + 2, y + 1, 1, 2, mDk);
    s.r(x, y + 3, 3, 1, mDk);
    s.p(x + 1, y + 3, m);
    s.r(x + 1, y + 1, 1, 2, const Color(0xFFD8ECF6));
    s.p(x + 1, y + 1, _white);
    if (t.winter) _snowCap(s, x, y, 3);
  });
  if (t.dark) {
    px.lit(x - 1, y + 1, 5, 2, _glowHalo);
    px.lit(x, y + 1, 3, 2, _glow);
    px.lit(x + 1, y + 1, 1, 2, _glowCore);
  }
}

// ── 1. Çit / picketFence (24×12, 2 varyant — yatay dikişsiz döşenir) ──

void _picketFenceOverlay(GPx px, int v, int lv, GardenTime t) {
  // Seviye 2: direk taş kaideleri, pirinç başlık/perçinler ve taban çiçek öbekleri.
  _stonePlinth(px, 0, 9, 3, 3, t, jointStep: 0, outlineSides: false);
  _stonePlinth(px, 21, 9, 3, 3, t, jointStep: 0, outlineSides: false);
  if (v == 1) {
    _stonePlinth(px, 10, 9, 4, 3, t, jointStep: 2);
  }

  // Pirinç direk başlıkları (yan yana birleşince 4px görkemli başlık).
  px.r(0, 0, 2, 2, _brass);
  px.p(0, 0, _brassHi);
  px.p(1, 1, _brassDk);
  px.r(22, 0, 2, 2, _brass);
  px.p(22, 0, _brassHi);
  px.p(23, 1, _brassDk);

  final (lfDk, lf, lfHi, flA, flB) = _flora(t);
  if (v == 0) {
    // Beyaz çit: pirinç kuşak bağlantıları + direk diplerinde taze çiçek öbekleri.
    for (final x in const [5, 11, 17]) {
      px.p(x, 5, _brass);
      px.p(x + 1, 9, _brassDk);
    }
    px.p(2, 5, _brassHi);
    px.p(21, 5, _brassDk);
    // Direk kenarlarında ferah çiçek demetleri (orta kısım lv3 çelengine açık).
    for (final (fx, fl) in const [(3, 0), (19, 1)]) {
      px.r(fx, 9, 2, 1, lfDk);
      px.p(fx, 8, lf);
      px.p(fx + 1, 8, fl == 0 ? flA : flB);
      px.p(fx, 7, fl == 0 ? flB : lfHi);
      if (t.winter) {
        px.r(fx, 8, 2, 1, _white);
        px.p(fx + 1, 9, _red);
      }
    }
  } else {
    // Kütük çit: orta direk pirinç başlığı, kuşak kelepçeleri ve sarmaşık çiçekleri.
    px.r(11, 1, 2, 2, _brass);
    px.p(11, 1, _brassHi);
    px.p(12, 2, _brassDk);
    px.r(11, 4, 2, 1, _brass);
    px.r(11, 8, 2, 1, _brassDk);
    for (final (fx, fl) in const [(5, 0), (16, 1)]) {
      px.r(fx, 4, 3, 1, lfDk);
      px.p(fx, 3, lfHi);
      px.p(fx + 1, 3, fl == 0 ? flA : flB);
      px.p(fx + 2, 4, lf);
      if (t.winter) {
        _snowCap(px, fx, 3, 3);
        px.p(fx + 1, 4, _red);
      }
    }
  }

  if (t.winter) {
    px.r(0, 0, 2, 1, _white);
    px.r(22, 0, 2, 1, _snow);
    if (v == 1) px.r(11, 1, 2, 1, _white);
  }

  if (lv < 3) return;

  // Seviye 3: altın direk küreleri, zarif pembe kurdele çelengi, kalp madalyon, peri ışıkları.
  px.r(0, 0, 2, 2, _gold);
  px.p(0, 0, _goldHi);
  px.p(1, 1, _goldDk);
  px.r(22, 0, 2, 2, _gold);
  px.p(22, 0, _goldHi);
  px.p(23, 1, _goldDk);
  if (v == 0) {
    for (final x in const [5, 11, 17]) {
      px.p(x, 2, _goldHi);
      px.p(x + 1, 2, _gold);
    }
  } else {
    px.r(11, 0, 2, 2, _gold);
    px.p(11, 0, _goldHi);
    px.p(12, 1, _goldDk);
  }

  // İki direk arasında zarif pembe/kırmızı kurdele sarkması (y = 5..7).
  for (var x = 2; x <= 21; x++) {
    final u = (x - 11.5) / 9.5;
    final sy = 5 + ((1 - u * u) * 2.0).round();
    px.p(x, sy, (x % 3 == 0) ? _roseHi : _rose);
    if (x == 2 || x == 21) px.p(x, sy - 1, _red);
  }
  // Tam ortada şekilli dış hatlı minik yakut kalp madalyon.
  _outlined(px, (s) {
    _microHeart(s, 11, 5, t, lit: false);
  });
  _gem(px, 11, 6, t);

  // Peri ışıkları.
  for (final (lx, ly, rose) in const [
    (3, 5, false),
    (7, 6, true),
    (16, 6, true),
    (20, 5, false),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
  if (t.winter) {
    px.p(0, 0, _white);
    px.p(22, 0, _white);
  }
}

// ── 2. Çit çalısı / hedge (24×12, 2 varyant — yatay dikişsiz döşenir) ──

void _hedgeOverlay(GPx px, int v, int lv, GardenTime t) {
  // Seviye 2: kesintisiz taş bahçe bordürü, yan taş payandalar, üst çiçek şeridi.
  _stonePlinth(px, 0, 9, 24, 3, t, jointStep: 6, outlineSides: false);
  px.r(0, 7, 2, 2, _stone(t).$2);
  px.p(0, 7, _brassHi);
  px.r(22, 7, 2, 2, _stone(t).$3);
  px.p(23, 7, _brass);

  final (_, lf, lfHi, flA, flB) = _flora(t);
  final spots = v == 0 ? const [3, 8, 15, 20] : const [5, 13, 18, 22];
  for (var i = 0; i < spots.length; i++) {
    final sx = spots[i];
    px.p(sx, 2, i.isEven ? flA : flB);
    px.p((sx + 1) % 24, 2, lfHi);
    px.p(sx, 3, lf);
  }
  if (t.winter) {
    px.r(0, 7, 2, 1, _white);
    px.r(22, 7, 2, 1, _snow);
  }

  if (lv < 3) return;

  // Seviye 3: altın bordür şeridi, üstte şekilli altın kalp tacı, simetrik fiyonk ve peri ışıkları.
  for (var x = 0; x < 24; x++) {
    if (x % 3 != 2) {
      px.p(x, 9, x.isEven ? _goldHi : _gold);
    }
  }
  // Üst merkezde temiz şekilli altın kalp tacı.
  _outlined(px, (s) {
    s.p(10, 1, _goldHi);
    s.p(14, 1, _goldDk);
    s.r(10, 2, 5, 1, _gold);
    _microHeart(s, 12, 0, t, lit: false);
  });
  _gem(px, 12, 1, t);
  if (t.winter) {
    px.p(10, 1, _white);
    px.p(14, 1, _snow);
  }

  // Ön merkezde simetrik 6px pembe fiyonk + parlayan taş.
  _ribbonBow(px, 11, 5, t, goldKnot: true, wideKnot: true);
  _gem(px, 11, 5, t, wide: true);

  // Çalıya serpilmiş peri ışıkları.
  for (final (lx, ly, rose) in const [
    (3, 4, false),
    (7, 6, true),
    (16, 6, true),
    (20, 4, false),
    (2, 7, false),
    (21, 7, false),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
}

// ── 3. Sokak lambası / lamp (9×28) ──

void _lampOverlay(GPx px, int lv, GardenTime t) {
  // Seviye 2: taş kaide, pirinç bilezikler & kıvrık dirsekler, yanda minik çiçek sepeti.
  _stonePlinth(px, 1, 25, 7, 3, t, jointStep: 3);
  final (stHi, stLt, _, stDk, _) = _stone(t);
  px.r(2, 24, 5, 1, stLt);
  px.r(2, 24, 2, 1, stHi);
  px.p(6, 24, stDk);
  if (t.winter) {
    _snowCap(px, 2, 24, 5);
  }

  // Pirinç direk bilezikleri ve fener altı zarif kıvrımlar.
  px.r(3, 17, 3, 1, _brass);
  px.p(3, 17, _brassHi);
  px.r(3, 9, 3, 1, _brass);
  px.p(3, 9, _brassHi);
  px.p(2, 10, _brass);
  px.p(6, 10, _brassDk);
  px.r(2, 2, 5, 1, _brass);
  px.p(2, 2, _brassHi);
  px.p(4, 0, _brassHi);

  // Sağ yanda şekilli dış hatlı minik çiçek sepeti (Noel çelengi 3..5,12..14'ü örtmez).
  final (lfDk, lf, _, flA, flB) = _flora(t);
  _outlined(px, (s) {
    s.r(5, 11, 3, 1, _brass);
    s.p(7, 12, _brassDk);
    s.r(6, 14, 2, 2, _wood);
    s.p(6, 14, _woodHi);
    s.p(7, 15, _woodDk);
    s.p(6, 13, lf);
    s.p(7, 13, flA);
    s.p(6, 12, flB);
    if (t.winter) {
      s.r(6, 13, 2, 1, _white);
      s.p(7, 14, lfDk);
    }
  });

  if (lv < 3) return;

  // Seviye 3: altın fener tacı, parlayan cam/taş, pembe kurdele fiyonk ve peri ışıkları.
  px.r(3, 1, 3, 1, _gold);
  px.p(3, 1, _goldHi);
  px.r(2, 2, 5, 1, _gold);
  px.r(2, 2, 2, 1, _goldHi);
  px.p(6, 2, _goldDk);
  px.r(2, 4, 1, 4, _gold);
  px.r(6, 4, 1, 4, _goldDk);
  px.r(2, 8, 5, 1, _gold);
  px.p(2, 8, _goldHi);
  px.r(3, 26, 3, 1, _gold);
  px.p(3, 26, _goldHi);

  // Tepe yakut taşı (gece parlar).
  _gem(px, 4, 0, t);

  // Fener camı: gece daha parlak sıcak ışıltı; gündüz altın parıltılı cam.
  if (t.dark) {
    px.lit(2, 4, 5, 4, _glowHalo);
    px.lit(3, 4, 3, 4, _glowHi);
    px.lit(4, 5, 1, 2, _glowCore);
  } else {
    px.p(4, 5, _goldHi);
    px.p(4, 6, _creamHi);
  }

  // Direkte şekilli dış hatlı romantik pembe fiyonk ve parlayan taş (y = 18..20).
  _ribbonBow(px, 4, 18, t, goldKnot: true, outlined: true);
  _gem(px, 4, 18, t);

  // Saçak ve direk peri ışıkları.
  for (final (lx, ly, rose) in const [
    (1, 3, false),
    (7, 3, false),
    (2, 10, true),
    (6, 10, true),
    (3, 22, false),
    (5, 22, false),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
  if (t.winter) {
    px.r(2, 2, 2, 1, _white);
    px.p(6, 2, _snow);
    _snowCap(px, 2, 24, 5);
  }
}

// ── 4. Park bankı / bench (26×16) ──

void _benchOverlay(GPx px, int lv, GardenTime t) {
  // Seviye 2: taş ayak altlıkları, üst taç pervazı, pirinç kolçak/başlıklar ve minder.
  _stonePlinth(px, 1, 14, 5, 2, t, jointStep: 0);
  _stonePlinth(px, 20, 14, 5, 2, t, jointStep: 0);

  // Sırtlık üstü oymalı pervaz ve pirinç köşe başlıkları.
  px.r(5, 1, 16, 1, _woodHi);
  px.r(13, 1, 8, 1, _wood);
  px.r(4, 1, 2, 2, _brass);
  px.p(4, 1, _brassHi);
  px.r(20, 1, 2, 2, _brass);
  px.p(20, 1, _brassHi);

  // Pirinç kolçak kaplamaları ve sırtlık perçinleri.
  px.r(2, 7, 3, 1, _brass);
  px.p(2, 7, _brassHi);
  px.r(21, 7, 3, 1, _brass);
  px.p(21, 7, _brassHi);
  px.p(5, 3, _brassHi);
  px.p(20, 3, _brassHi);
  px.p(5, 6, _brass);
  px.p(20, 6, _brass);

  // Sol-orta bölümde yumuşak oturma minderi (Noel battaniyesi 15..20'ye dokunmaz).
  _outlined(px, (s) {
    s.r(5, 7, 9, 2, _cream);
    s.r(5, 7, 9, 1, _creamHi);
    s.r(5, 9, 9, 1, _sage);
    s.p(8, 8, _creamMid);
    s.p(11, 8, _creamMid);
  });

  if (t.winter) {
    _snowCap(px, 6, 1, 5);
    _snowCap(px, 15, 1, 5);
    _snowCap(px, 5, 7, 8);
  }

  if (lv < 3) return;

  // Seviye 3: altın sırtlık kalp tacı, kadife pembe/kırmızı minder & yastık, kurdeleler, peri ışıkları.
  px.r(4, 1, 2, 2, _gold);
  px.p(4, 1, _goldHi);
  px.r(20, 1, 2, 2, _gold);
  px.p(20, 1, _goldHi);
  px.r(2, 7, 3, 1, _gold);
  px.p(2, 7, _goldHi);
  px.r(21, 7, 3, 1, _gold);
  px.p(21, 7, _goldHi);
  px.r(3, 10, 1, 4, _goldDk);
  px.r(22, 10, 1, 4, _goldDk);

  // Sırtlık üst ortasında şekilli altın çerçeveli yakut kalp tacı.
  px.r(9, 1, 8, 1, _gold);
  px.p(9, 1, _goldHi);
  _heart5(px, 13, 0, t, goldRim: true, litCenter: true);

  // Minder kadife gül-kırmızıya yükselir + altın şerit + yumuşak köşeli pembe yastık.
  px.r(5, 7, 9, 2, _red);
  px.r(5, 7, 9, 1, _rose);
  px.p(5, 7, _roseHi);
  px.r(5, 9, 9, 1, _gold);
  px.p(5, 9, _goldHi);
  _outlined(px, (s) {
    s.r(6, 5, 3, 2, _rose);
    s.p(6, 5, _roseHi);
    s.p(8, 6, _roseDk);
  });

  // Kolçaklarda pembe kurdele fiyonkları.
  px.r(1, 8, 2, 2, _rose);
  px.p(1, 8, _roseHi);
  px.p(1, 10, _roseDk);
  px.r(23, 8, 2, 2, _rose);
  px.p(23, 8, _roseHi);
  px.p(24, 10, _roseDk);

  // Peri ışıkları.
  for (final (lx, ly, rose) in const [
    (6, 2, false),
    (19, 2, false),
    (7, 10, true),
    (12, 10, false),
    (17, 10, true),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
  if (t.winter) {
    px.r(6, 5, 3, 1, _white);
    px.r(16, 1, 4, 1, _snow);
  }
}

// ── 5. Taş kuyu / well (24×30) ──

void _wellOverlay(GPx px, int lv, GardenTime t) {
  // Seviye 2: geniş basamaklı taş taban, pirinç çatı/direk/kova donanımı, kaide çiçek saksıları.
  _stonePlinth(px, 2, 27, 20, 3, t, jointStep: 5);

  // Pirinç mahya başlığı, saçak uçları, direk kelepçeleri ve çıkrık/kova çemberi.
  _outlined(px, (s) {
    s.r(11, 0, 2, 2, _brass);
    s.p(11, 0, _brassHi);
  });
  px.r(2, 9, 2, 1, _brass);
  px.p(2, 9, _brassHi);
  px.r(20, 9, 2, 1, _brassDk);
  for (final x in const [4, 18]) {
    px.r(x, 11, 2, 1, _brass);
    px.p(x, 11, _brassHi);
    px.r(x, 18, 2, 1, _brass);
  }
  px.r(21, 15, 2, 1, _brassHi);
  px.r(9, 17, 6, 1, _brass);
  px.p(9, 17, _brassHi);
  px.p(14, 17, _brassDk);

  // Taş kaidenin iki köşesinde derli toplu çiçek öbekleri (kuyu taş duvarı açık kalır!).
  _flowerBox(px, 2, 26, 4, t, goldTrim: lv >= 3);
  _flowerBox(px, 18, 26, 4, t, goldTrim: lv >= 3);

  if (t.winter) {
    px.r(11, 0, 2, 1, _white);
  }

  if (lv < 3) return;

  // Seviye 3: altın çatı pervazı & sivri altın taç, ön ortada şekilli flama, peri ışıkları.
  for (var y = 1; y <= 9; y++) {
    final half = 1.0 + (y - 1) * 1.18;
    final xl = (12.0 - half).round();
    final xr = (12.0 + half).round() - 1;
    px.p(xl, y, y <= 4 ? _goldHi : _gold);
    px.p(xr, y, y <= 4 ? _gold : _goldDk);
  }
  _outlined(px, (s) {
    s.r(10, 1, 4, 1, _gold);
    s.p(10, 0, _goldHi);
    s.p(13, 0, _gold);
    s.r(11, 0, 2, 2, _goldHi);
  });
  _gem(px, 11, 0, t, wide: true);

  // Kuyu taş duvarı ortasında V-çentikli pembe/kırmızı altın flama.
  _outlined(px, (s) {
    s.r(10, 21, 4, 1, _gold);
    s.p(10, 21, _goldHi);
    s.r(10, 22, 4, 4, _red);
    s.r(10, 22, 1, 4, _rose);
    s.r(13, 22, 1, 4, _redDk);
    s.p(10, 26, _gold);
    s.p(13, 26, _goldDk);
  });
  _gem(px, 11, 23, t, wide: true);

  // Kova altın askı ve gece sihirli su parıltısı.
  px.r(9, 17, 6, 1, _gold);
  px.p(10, 17, _goldHi);
  if (t.dark) {
    px.lit(11, 16, 2, 1, _glowHi);
    px.lit(10, 20, 4, 1, const Color(0xFF9AE8FF));
  }

  // Saçak ve direk peri ışıkları.
  for (final (lx, ly, rose) in const [
    (3, 10, false),
    (7, 10, true),
    (12, 10, false),
    (16, 10, true),
    (20, 10, false),
    (4, 15, false),
    (19, 15, false),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
  if (t.winter) {
    px.r(10, 21, 4, 1, _white);
  }
}

// ── 6. Taş çeşme / fountain (30×22) ──

void _fountainOverlay(GPx px, int lv, GardenTime t) {
  // Seviye 2: geniş basamaklı mermer/taş kaide, pirinç çanak bileziği, iki yan taş çiçek kâsesi.
  _stonePlinth(px, 2, 19, 26, 3, t, jointStep: 5);

  px.r(10, 7, 10, 1, _brass);
  px.r(10, 7, 4, 1, _brassHi);
  px.r(17, 7, 3, 1, _brassDk);
  px.r(14, 4, 2, 2, _brass);
  px.p(14, 4, _brassHi);
  for (final mx in const [6, 14, 22]) {
    px.r(mx, 17, 2, 2, _brass);
    px.p(mx, 17, _brassHi);
    px.p(mx + 1, 18, _brassDk);
  }

  // İki yanda zarif kadeh biçimli taş çiçek kâseleri (şekilli dış hatlı).
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  final (_, lf, lfHi, flA, flB) = _flora(t);
  for (final (ux, left) in const [(1, true), (25, false)]) {
    _outlined(px, (s) {
      s.r(ux, 17, 4, 2, left ? stLt : stMd);
      s.r(ux, 17, 2, 1, stHi);
      s.r(ux + 1, 19, 2, 1, stDk);
      s.r(ux, 16, 4, 1, lf);
      s.p(ux + 1, 15, flA);
      s.p(ux + 2, 16, flB);
      s.p(ux, 16, lfHi);
      if (t.winter) {
        _snowCap(s, ux, 16, 4);
        s.p(ux + 2, 16, _red);
      }
    });
  }

  if (lv < 3) return;

  // Seviye 3: altın çanak & kenar şeridi, ön ortada yakut kalp arması, peri ışıkları ve gül yaprakları.
  px.r(10, 7, 10, 1, _gold);
  px.r(10, 7, 4, 1, _goldHi);
  px.r(17, 7, 3, 1, _goldDk);
  px.r(13, 4, 4, 1, _gold);
  px.p(13, 4, _goldHi);
  px.p(16, 4, _goldDk);
  _gem(px, 14, 3, t, wide: true);

  for (final gx in const [5, 9, 13, 17, 21, 25]) {
    px.p(gx, 14, _gold);
    px.p(gx - 1, 14, _goldHi);
  }

  // Ön merkezde şekilli altın çerçeveli romantik kalp arması.
  _heart5(px, 15, 16, t, goldRim: true, litCenter: true);

  if (t.winter) {
    px.p(10, 12, _white);
    px.p(19, 12, _white);
  } else {
    px.p(7, 13, _rose);
    px.p(8, 12, _roseHi);
    px.p(22, 13, _rose);
    px.p(21, 12, _redHi);
  }

  // Havuz çevresi ve çanak peri ışıkları.
  for (final (lx, ly, rose) in const [
    (4, 12, false),
    (8, 14, true),
    (12, 15, false),
    (18, 15, false),
    (22, 14, true),
    (26, 12, false),
    (11, 6, false),
    (18, 6, false),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
  if (t.dark && !t.winter) {
    px.lit(14, 1, 2, 2, const Color(0xFFD8F6FF));
    px.lit(12, 13, 6, 1, const Color(0x90A8ECFF));
  }
}

// ── 7. Çardak / gazebo (46×42) ──

void _gazeboOverlay(GPx px, int lv, GardenTime t) {
  // Seviye 2: güçlü kesme taş temel & merdiven yan kaideleri, pirinç sütun başlıkları, korkuluk çiçeklikleri.
  _stonePlinth(px, 3, 39, 12, 3, t, jointStep: 4);
  _stonePlinth(px, 31, 39, 12, 3, t, jointStep: 4);

  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  for (final (px0, left) in const [(14, true), (29, false)]) {
    _outlined(px, (s) {
      s.r(px0, 36, 3, 4, left ? stLt : stMd);
      s.r(px0, 36, 1, 4, stHi);
      s.r(px0 + 2, 36, 1, 4, stDk);
      s.r(px0, 35, 3, 1, _brass);
      s.p(px0, 35, _brassHi);
      if (t.winter) _snowCap(s, px0, 35, 3);
    });
  }

  // 4 ön sütunda pirinç başlık ve taban bilezikleri.
  for (final (cx, w) in const [(5, 2), (15, 3), (28, 3), (39, 2)]) {
    px.r(cx - 1, 18, w + 2, 1, _brass);
    px.p(cx - 1, 18, _brassHi);
    px.r(cx, 19, w, 1, _brassDk);
    px.r(cx, 34, w, 1, _brass);
    px.p(cx, 34, _brassHi);
  }

  // Saçak kornişinde pirinç süs bandı, zarif köşe alemleri ve tepe alemi.
  for (var x = 4; x <= 41; x += 3) {
    px.r(x, 17, 2, 1, _brass);
    px.p(x, 17, _brassHi);
  }
  _outlined(px, (s) {
    s.r(2, 16, 2, 1, _brass);
    s.p(2, 15, _brassHi);
    s.r(42, 16, 2, 1, _brassDk);
    s.p(43, 15, _brass);
    s.r(22, 0, 2, 2, _brassHi);
    s.p(23, 1, _brass);
    if (t.winter) {
      s.p(2, 15, _white);
      s.p(43, 15, _snow);
    }
  });

  // Sol ve sağ korkuluklarda dolgun çiçeklik sandıkları.
  _flowerBox(px, 7, 27, 8, t, goldTrim: lv >= 3);
  _flowerBox(px, 31, 27, 8, t, goldTrim: lv >= 3);

  if (lv < 3) return;

  // Seviye 3: altın sekizgen çatı sırtları, yakut kalpli giriş tacı, gül perdeler, kırmızı halı, kristal avize & peri ışıkları.
  const gcx = 23.0;
  for (var y = 4; y <= 17; y++) {
    final f = (y - 4) / 13.0;
    final half = 1.5 + f * 20.5;
    final rL = (gcx - half * 0.36).round();
    final rR = (gcx + half * 0.36).round();
    px.p(rL, y, y <= 10 ? _goldHi : _gold);
    px.p(rR, y, y <= 10 ? _gold : _goldDk);
  }
  px.r(3, 17, 40, 1, _gold);
  px.r(3, 17, 16, 1, _goldHi);
  px.r(33, 17, 10, 1, _goldDk);
  _outlined(px, (s) {
    s.r(2, 16, 2, 1, _gold);
    s.p(2, 15, _goldHi);
    s.r(42, 16, 2, 1, _goldDk);
    s.p(43, 15, _goldHi);
    s.r(21, 1, 4, 2, _gold);
    s.p(21, 1, _goldHi);
    s.p(24, 2, _goldDk);
    s.r(22, 0, 2, 1, _goldHi);
  });
  _gem(px, 22, 0, t, wide: true);

  for (final (cx, w) in const [(5, 2), (15, 3), (28, 3), (39, 2)]) {
    px.r(cx - 1, 18, w + 2, 1, _gold);
    px.p(cx - 1, 18, _goldHi);
    px.r(cx, 34, w, 1, _gold);
  }

  // Giriş kemerinin tepesinde şekilli altın çerçeveli yakut kalp arması.
  _heart5(px, 23, 14, t, goldRim: true, litCenter: true);

  // Giriş sütunlarına altın kordonla toplanmış romantik gül-kırmızı perdeler.
  for (var y = 20; y <= 33; y++) {
    final pinch = (y - 26).abs() <= 1;
    final lw = pinch ? 1 : (y < 26 ? 3 : 2);
    px.r(18, y, lw, 1, _rose);
    px.p(18, y, _roseHi);
    if (lw >= 2) px.p(18 + lw - 1, y, _redDk);
    final rw = pinch ? 1 : (y < 26 ? 3 : 2);
    px.r(28 - rw, y, rw, 1, _rose);
    px.p(27, y, _redDk);
    if (rw >= 2) px.p(28 - rw, y, _roseHi);
  }
  px.r(17, 26, 2, 1, _goldHi);
  px.r(27, 26, 2, 1, _gold);

  // Giriş basamaklarından sarkan altın şeritli kraliyet kırmızı halısı.
  for (var y = 35; y <= 40; y++) {
    px.r(20, y, 6, 1, y.isEven ? _red : _redDk);
    px.p(20, y, _gold);
    px.p(25, y, _goldDk);
    if (y == 36 || y == 38) {
      px.r(21, y, 4, 1, _rose);
    }
  }

  // Ortada zarif şekilli asılı kristal avize (gece parlar!).
  _outlined(px, (s) {
    s.r(22, 19, 2, 1, _gold);
    s.r(21, 20, 4, 1, _gold);
    s.p(21, 20, _goldHi);
    s.r(22, 21, 2, 2, _roseHi);
  });
  _gem(px, 22, 21, t, wide: true);
  if (t.dark) {
    px.lit(20, 20, 6, 4, _glowHalo);
    px.lit(22, 21, 2, 1, _glowCore);
  }

  // Çatı sırtları ve korkuluk üstünde parlayan peri ışıkları.
  for (final (lx, ly, rose) in const [
    (19, 9, false),
    (17, 13, true),
    (27, 9, false),
    (29, 13, true),
    (6, 21, false),
    (14, 21, true),
    (31, 21, true),
    (39, 21, false),
    (15, 35, false),
    (30, 35, false),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
  if (t.winter) {
    px.r(20, 35, 6, 1, _snow);
  }
}

// ── 8. Kedi kulübesi / catHouse (32×27) ──

void _catHouseOverlay(GPx px, int lv, GardenTime t) {
  // Seviye 2: taş temel & eşik, çatı eğimine oturan tuğla baca, köşe pervazları, pirinç mama kabı.
  _stonePlinth(px, 2, 24, 8, 3, t, jointStep: 3);
  _stonePlinth(px, 18, 24, 7, 3, t, jointStep: 3);
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  px.r(10, 26, 8, 1, stLt);
  px.r(10, 26, 3, 1, stHi);
  px.r(16, 26, 2, 1, stDk);

  // Sağ çatı yamacına oturan sevimli küçük tuğla baca (altı eğime uyumlu).
  _outlined(px, (s) {
    s.r(19, 3, 4, 4, _brick);
    s.r(21, 7, 2, 1, _brick);
    s.r(19, 3, 1, 4, _brickHi);
    s.r(22, 3, 1, 5, _brickDk);
    s.r(19, 5, 4, 1, _brickDk);
    s.r(18, 2, 6, 1, _brickDk);
    s.r(19, 2, 3, 1, _brickHi);
    if (t.winter) _snowCap(s, 18, 2, 6);
  });

  // Krem-pirinç köşe direkleri ve çatı mahya başlığı.
  px.r(3, 13, 2, 11, _cream);
  px.r(3, 13, 1, 11, _creamHi);
  px.r(22, 13, 2, 11, _creamMid);
  px.r(23, 13, 1, 11, _creamDk);
  px.p(3, 13, _brassHi);
  px.p(23, 13, _brass);
  px.r(12, 1, 3, 1, _brass);
  px.p(12, 1, _brassHi);

  // Mama kabı için taş altlık ve pirinç ağız şeridi.
  _outlined(px, (s) {
    s.r(25, 25, 6, 1, stMd);
    s.r(25, 25, 2, 1, stHi);
  });
  px.r(25, 23, 6, 1, _brass);
  px.p(25, 23, _brassHi);

  if (lv < 3) return;

  // Seviye 3: altın alınlık & kedi kulaklı taç, yakut kalp plakası, sol asılı fener, peri ışıkları.
  for (var y = 1; y <= 12; y++) {
    final half = .6 + (y - 1) * 1.15;
    final xl = (13.5 - half).round();
    final xr = (13.5 + half).round() - 1;
    px.p(xl, y, y <= 6 ? _goldHi : _gold);
    px.p(xr, y, y <= 6 ? _gold : _goldDk);
  }
  // Tepe kedi-kulaklı altın taç + yakut taş.
  _outlined(px, (s) {
    s.p(11, 0, _goldHi);
    s.p(15, 0, _gold);
    s.r(11, 1, 5, 1, _gold);
    s.p(11, 1, _goldHi);
    s.p(15, 1, _goldDk);
  });
  _gem(px, 13, 1, t);

  // Kapı üstündeki kalbi şekilli altın çerçeveli yakut plakaya yükselt + kurdele.
  _heart5(px, 13, 12, t, goldRim: true, litCenter: true);
  for (var x = 5; x <= 9; x++) {
    px.p(x, 13 + (x == 7 ? 1 : 0), x.isEven ? _roseHi : _rose);
  }
  for (var x = 17; x <= 21; x++) {
    px.p(x, 13 + (x == 19 ? 1 : 0), x.isEven ? _rose : _roseHi);
  }

  // Sol saçaktan kanca ile sarkan minik altın fener.
  _miniLantern(px, 1, 14, t, gold: true, hookUp: true);

  // Altın mama kabı + pembe kaplama.
  px.r(25, 23, 6, 1, _gold);
  px.p(25, 23, _goldHi);
  px.r(26, 24, 4, 2, _rose);
  px.p(27, 24, _roseHi);
  px.p(29, 25, _roseDk);

  // Gece kulübe içinde sıcak uyku ışığı.
  if (t.dark) {
    px.lit(11, 21, 5, 3, const Color(0x55FFD882));
    px.lit(12, 22, 3, 2, const Color(0x66FFE8A8));
  }

  // Saçak ve kapı çevresi peri ışıkları.
  for (final (lx, ly, rose) in const [
    (5, 12, false),
    (9, 12, true),
    (18, 12, true),
    (22, 12, false),
    (8, 19, false),
    (19, 19, false),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
  if (t.winter) {
    px.p(11, 0, _white);
    px.p(15, 0, _snow);
    _snowCap(px, 18, 2, 6);
  }
}

// ── 9. Arı kutusu / apiary (12×16) ──

void _apiaryOverlay(GPx px, int lv, GardenTime t) {
  // Seviye 2: taş ayak altlıkları, pirinç köşe bantları & tutamaklar, taban kır çiçekleri.
  _stonePlinth(px, 1, 14, 4, 2, t, jointStep: 0);
  _stonePlinth(px, 7, 14, 4, 2, t, jointStep: 0);

  for (final y in const [5, 7, 9]) {
    px.p(2, y, _brassHi);
    px.p(9, y, _brassDk);
  }
  px.r(5, 6, 2, 1, _brass);
  px.p(5, 6, _brassHi);
  px.r(5, 9, 2, 1, _brass);
  px.p(5, 9, _brassHi);
  px.r(3, 1, 6, 1, _brass);
  px.r(3, 1, 3, 1, _brassHi);
  px.p(1, 4, _brassHi);
  px.p(10, 4, _brassDk);

  final (_, lf, lfHi, flA, flB) = _flora(t);
  px.r(5, 14, 2, 1, lf);
  px.p(5, 13, flA);
  px.p(6, 13, flB);
  px.p(4, 14, lfHi);
  if (t.winter) {
    _snowCap(px, 3, 1, 6);
    px.r(5, 13, 2, 1, _white);
  }

  if (lv < 3) return;

  // Seviye 3: şekilli altın bal tacı + kehribar taş, pembe kurdele + kalp rozeti, peri ışıkları.
  _outlined(px, (s) {
    s.p(4, 0, _goldHi);
    s.p(7, 0, _gold);
    s.r(4, 1, 4, 1, _gold);
    s.p(4, 1, _goldHi);
    s.p(7, 1, _goldDk);
  });
  _gem(px, 5, 1, t, wide: true, amber: true);

  // Altın saçak ve uçuş tahtası kenarı.
  px.r(1, 4, 3, 1, _gold);
  px.p(1, 4, _goldHi);
  px.r(8, 4, 3, 1, _goldDk);
  px.r(2, 11, 2, 1, _gold);
  px.r(8, 11, 2, 1, _goldDk);

  // Kovan kat ayrımında pembe kurdele şeridi + üstte sevimli kalp rozeti.
  px.r(2, 7, 8, 1, _rose);
  px.r(2, 7, 3, 1, _roseHi);
  px.r(8, 7, 2, 1, _roseDk);
  _microHeart(px, 5, 5, t, lit: true);

  // Gece kovan girişinden sızan sıcak bal ışığı ve köşe peri ışıkları.
  if (t.dark) {
    px.lit(4, 10, 4, 1, _glow);
    px.lit(5, 10, 2, 1, _glowCore);
  }
  for (final (lx, ly, rose) in const [
    (1, 5, false),
    (10, 5, false),
    (2, 8, true),
    (9, 8, true),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
  if (t.winter) {
    px.p(4, 0, _white);
    px.p(7, 0, _snow);
  }
}

// ── 10. Kuş evi / birdhouse (10×26, 2 varyant) ──

void _birdhouseOverlay(GPx px, int v, int lv, GardenTime t) {
  // Seviye 2: taş kaide, pirinç konsol & direk halkası, krem köşe pervazı, pervaz çiçekliği.
  _stonePlinth(px, 1, 23, 8, 3, t, jointStep: 3);
  final (stHi, stLt, _, stDk, _) = _stone(t);
  px.r(2, 22, 6, 1, stLt);
  px.r(2, 22, 3, 1, stHi);
  px.p(7, 22, stDk);
  if (t.winter) {
    _snowCap(px, 2, 22, 6);
  }

  px.r(3, 12, 4, 1, _brass);
  px.p(3, 12, _brassHi);
  px.p(3, 13, _brass);
  px.p(6, 13, _brassDk);
  px.r(4, 18, 2, 1, _brass);
  px.p(4, 18, _brassHi);

  final trim = v == 0 ? _creamHi : _cream;
  px.r(2, 6, 1, 4, trim);
  px.r(7, 6, 1, 4, _creamMid);
  px.r(4, 1, 2, 1, _brassHi);

  final (_, lf, lfHi, flA, flB) = _flora(t);
  px.p(2, 10, flA);
  px.p(3, 10, lf);
  px.p(2, 11, _brass);
  px.p(7, 10, flB);
  px.p(6, 10, lfHi);
  px.p(7, 11, _brassDk);
  if (t.winter) {
    px.p(2, 10, _white);
    px.p(7, 10, _snow);
  }

  if (lv < 3) return;

  // Seviye 3: altın çatı alınlığı & yakut tepelik, 2px direğe ortalı simetrik fiyonk, altın tünek ve peri ışıkları.
  for (final (gx, gy, hi) in const [
    (4, 1, true),
    (3, 2, true),
    (2, 3, true),
    (1, 4, true),
    (5, 1, false),
    (6, 2, false),
    (7, 3, false),
    (8, 4, false),
  ]) {
    px.p(gx, gy, hi ? _goldHi : _gold);
  }
  _outlined(px, (s) {
    s.r(4, 0, 2, 1, _gold);
  });
  _gem(px, 4, 0, t, wide: true);

  // Altın tünek ve çatı alınlığında minik pembe kalp dokunuşu.
  px.r(4, 9, 3, 1, _gold);
  px.p(4, 9, _goldHi);
  px.p(4, 4, _roseHi);
  px.p(5, 4, _red);

  // 2px direğe (x = 4..5) tam ortalı simetrik pembe fiyonk + parlayan taş.
  _ribbonBow(px, 4, 15, t, goldKnot: true, wideKnot: true, outlined: true);
  _gem(px, 4, 15, t, wide: true);

  if (t.dark) {
    px.lit(4, 6, 2, 2, _glow);
    px.lit(4, 6, 1, 1, _glowCore);
  }
  for (final (lx, ly, rose) in const [
    (1, 5, false),
    (8, 5, false),
    (3, 14, true),
    (6, 20, true),
    (3, 21, false),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
  if (t.winter) {
    px.p(2, 3, _white);
    px.p(7, 3, _snow);
    _snowCap(px, 2, 22, 6);
  }
}

// ── 11. Posta kutusu / mailbox (9×16) ──

void _mailboxOverlay(GPx px, int lv, GardenTime t) {
  // Seviye 2: taş taban kaidesi, pirinç kutu kuşakları ve konsol destekleri.
  _stonePlinth(px, 2, 13, 5, 3, t, jointStep: 0);

  px.r(3, 4, 1, 5, _brass);
  px.p(3, 4, _brassHi);
  px.r(6, 4, 1, 5, _brassDk);
  px.p(6, 4, _brass);
  px.r(2, 9, 6, 1, _brass);
  px.r(2, 9, 3, 1, _brassHi);
  px.p(2, 10, _brass);
  px.p(7, 10, _brassDk);
  px.p(1, 6, _white);
  px.p(2, 6, _red);

  if (lv < 3) return;

  // Seviye 3: altın kuşaklar, kırmızı kutu üstünde parlak pastel pembe-beyaz kalp, yakut bayrak, fiyonk ve peri ışıkları.
  px.r(3, 4, 1, 5, _gold);
  px.p(3, 4, _goldHi);
  px.r(6, 4, 1, 5, _goldDk);
  px.p(6, 4, _gold);
  px.r(2, 9, 6, 1, _gold);
  px.r(2, 9, 3, 1, _goldHi);

  px.r(2, 3, 3, 1, _goldHi);
  px.r(6, 1, 2, 2, _gold);
  _gem(px, 6, 1, t, wide: true);

  // Kırmızı kutuda net okunan açık pembe-beyaz romantik kalp işareti.
  _microHeart(px, 4, 5, t, lit: true, pale: true);

  // 2px direğe (x = 4..5) tam ortalı simetrik pembe kurdele fiyonk.
  _ribbonBow(px, 4, 11, t,
      tails: false, goldKnot: true, wideKnot: true, outlined: true);

  for (final (lx, ly, rose) in const [
    (1, 4, false),
    (7, 4, false),
    (2, 9, true),
    (7, 9, true),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
  if (t.winter) {
    px.r(2, 3, 3, 1, _white);
    px.r(2, 13, 3, 1, _white);
  }
}

// ── 12. Alet kulübesi / toolShed (32×32) ──

void _toolShedOverlay(GPx px, int lv, GardenTime t) {
  // Seviye 2: güçlü kesme taş temel & köşe taşları, boyalı panjurlar, çiçeklik, pirinç çatı/kapı aksamı.
  _stonePlinth(px, 2, 29, 25, 3, t, jointStep: 5);
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  for (final qy in const [24, 27]) {
    px.r(3, qy, 2, 2, stLt);
    px.p(3, qy, stHi);
    px.r(24, qy, 2, 2, stDk);
    px.p(24, qy, stMd);
  }
  px.r(7, 30, 8, 1, stHi);

  // Pirinç çatı sırtlığı, saçak şeridi, kapı menteşeleri ve lentosu.
  _outlined(px, (s) {
    s.r(13, 1, 4, 1, _brassHi);
    s.r(14, 0, 2, 1, _brass);
  });
  px.r(2, 13, 26, 1, _brass);
  px.r(2, 13, 12, 1, _brassHi);
  px.r(20, 13, 8, 1, _brassDk);
  px.r(7, 15, 8, 1, _cream);
  px.r(7, 15, 4, 1, _creamHi);
  px.r(8, 19, 3, 1, _brassHi);
  px.r(8, 26, 3, 1, _brass);
  px.p(13, 23, _goldHi);

  // Boyalı yeşil pencere panjurları ve pencere önü çiçeklik kutusu.
  px.r(15, 17, 1, 7, _sage);
  px.p(15, 17, _sageHi);
  px.p(15, 23, _sageDk);
  px.r(23, 17, 1, 7, _sageDk);
  px.p(23, 17, _sage);
  _flowerBox(px, 16, 24, 7, t, goldTrim: lv >= 3);

  if (t.winter) {
    _snowCap(px, 13, 1, 4);
    px.r(3, 24, 2, 1, _white);
    px.r(24, 24, 2, 1, _snow);
  }

  if (lv < 3) return;

  // Seviye 3: altın çatı pervazı & yakut kalp alınlık, kapı üstü fırfırlı tente, sol duvar feneri, peri ışıkları.
  const roofCx = 14.5;
  for (var y = 2; y <= 13; y++) {
    final half = 1.5 + (y - 2) * 1.12;
    final x0 = (roofCx - half).round().clamp(2, 27);
    final x1 = (roofCx + half).round().clamp(2, 27);
    px.p(x0, y, y <= 7 ? _goldHi : _gold);
    px.p(x1, y, y <= 7 ? _gold : _goldDk);
  }
  px.r(2, 13, 26, 1, _gold);
  px.r(2, 13, 12, 1, _goldHi);
  px.r(20, 13, 8, 1, _goldDk);
  _outlined(px, (s) {
    s.r(13, 1, 4, 1, _gold);
    s.p(13, 1, _goldHi);
    s.r(14, 0, 2, 1, _goldHi);
  });
  _gem(px, 14, 0, t, wide: true);

  // Çatı alınlığının tam ortasında şekilli altın çerçeveli yakut kalp madalyon.
  _heart5(px, 15, 5, t, goldRim: true, litCenter: true);

  // Kapı üstünde şekilli pembe-krem çizgili küçük tente.
  _outlined(px, (s) {
    for (var x = 7; x <= 14; x++) {
      final stripe = (x - 7).isEven;
      s.p(x, 14, stripe ? _roseHi : _creamHi);
      s.p(x, 15, stripe ? _red : _cream);
      if (x == 7 || x == 10 || x == 11 || x == 14) {
        s.p(x, 16, _gold);
      }
    }
    if (t.winter) _snowCap(s, 7, 14, 8);
  });

  // Sol duvarda kanca ile asılı altın fener (gece sıcak ışık!).
  _miniLantern(px, 2, 17, t, gold: true, hookUp: true);

  // Pencere panjurlarına altın köşe dokunuşları.
  px.p(15, 18, _goldHi);
  px.p(15, 22, _gold);
  px.p(23, 18, _gold);
  px.p(23, 22, _goldDk);

  // Saçak altı peri ışıkları.
  for (final (lx, ly, rose) in const [
    (4, 14, false),
    (16, 14, true),
    (20, 15, false),
    (24, 14, true),
    (17, 23, false),
    (21, 23, true),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
}

// ── 13. Kalpli bank / heartBench (26×18) ──

void _heartBenchOverlay(GPx px, int lv, GardenTime t) {
  // Seviye 2: ayaklara oturan taş kaideler, pirinç direk başlıkları, zarif kolçaklar, çerçeve ve minder.
  _stonePlinth(px, 2, 15, 4, 3, t, jointStep: 0);
  _stonePlinth(px, 20, 15, 4, 3, t, jointStep: 0);

  // İki sırtlık direğinde tornalı pirinç başlık (şekilli dış hatlı).
  _outlined(px, (s) {
    for (final x in const [3, 21]) {
      s.r(x, 0, 2, 2, _brass);
      s.p(x, 0, _brassHi);
      s.p(x + 1, 1, _brassDk);
    }
    // İki yanda zarif ahşap-pirinç kolçaklar.
    s.r(1, 8, 3, 1, _brassHi);
    s.r(1, 9, 2, 2, _wood);
    s.p(1, 9, _woodHi);
    s.r(22, 8, 3, 1, _brass);
    s.p(22, 8, _brassHi);
    s.r(23, 9, 2, 2, _woodDk);
    if (t.winter) {
      s.r(3, 0, 2, 1, _white);
      s.r(21, 0, 2, 1, _snow);
      s.r(1, 8, 3, 1, _white);
      s.r(22, 8, 3, 1, _snow);
    }
  });

  // Sırtlık paneline zarif pirinç çerçeve (ortadaki büyük kalp 9..16,3..8 tamamen açık kalır!).
  px.r(5, 2, 16, 1, _brass);
  px.r(5, 2, 8, 1, _brassHi);
  px.r(5, 3, 1, 7, _brass);
  px.r(20, 3, 1, 7, _brassDk);
  px.r(5, 9, 16, 1, _brassDk);

  // Yumuşak krem-gül oturma minderi.
  px.r(5, 10, 16, 2, _cream);
  px.r(5, 10, 16, 1, _creamHi);
  px.r(5, 11, 16, 1, _rose);

  if (t.winter) {
    _snowCap(px, 6, 10, 14);
  }

  if (lv < 3) return;

  // Seviye 3: üç dişli altın prenses tacı, kadife fırfırlı kırmızı örtü, kurdeleler ve peri ışıkları.
  for (final x in const [3, 21]) {
    px.r(x, 0, 2, 2, _gold);
    px.p(x, 0, _goldHi);
  }
  px.r(5, 2, 16, 1, _gold);
  px.r(5, 2, 8, 1, _goldHi);
  px.r(5, 3, 1, 7, _gold);
  px.r(20, 3, 1, 7, _goldDk);
  px.r(5, 9, 16, 1, _goldDk);
  px.r(1, 8, 3, 1, _goldHi);
  px.r(22, 8, 3, 1, _gold);

  // Sırtlık tam tepesinde zarif üç dişli altın prenses tacı + yakut taş.
  _outlined(px, (s) {
    s.r(10, 1, 6, 1, _gold);
    s.p(10, 0, _goldHi);
    s.r(12, 0, 2, 1, _goldHi);
    s.p(15, 0, _gold);
  });
  _gem(px, 12, 1, t, wide: true);

  for (final (gx, gy) in const [(6, 4), (19, 4), (6, 8), (19, 8)]) {
    px.p(gx, gy, _goldHi);
  }
  if (t.dark) {
    px.lit(10, 4, 1, 1, _gemLitCore);
    px.lit(15, 4, 1, 1, _gemLit);
  }

  // Kadife kırmızı minder + oturak altından sarkan şekilli altın püsküllü örtü.
  px.r(5, 10, 16, 2, _red);
  px.r(5, 10, 16, 1, _rose);
  px.p(5, 10, _roseHi);
  _outlined(px, (s) {
    s.r(6, 12, 14, 2, _red);
    s.r(6, 12, 14, 1, _redDk);
    for (var x = 6; x <= 19; x += 2) {
      s.p(x, 14, _gold);
      s.p(x + 1, 13, _rose);
    }
    s.p(12, 13, _goldHi);
    s.p(13, 13, _goldHi);
  });

  // Kolçaklarda pembe kurdele fiyonkları.
  px.r(1, 9, 2, 2, _rose);
  px.p(1, 9, _roseHi);
  px.p(1, 11, _roseDk);
  px.r(23, 9, 2, 2, _rose);
  px.p(23, 9, _roseHi);
  px.p(24, 11, _roseDk);

  for (final (lx, ly, rose) in const [
    (4, 1, false),
    (8, 2, true),
    (17, 2, true),
    (21, 1, false),
    (7, 13, false),
    (18, 13, false),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
  if (t.winter) {
    px.p(10, 0, _white);
    px.p(15, 0, _snow);
    px.r(6, 10, 6, 1, _white);
  }
}

// ── 14. Tırmalama ağacı / catTree (20×34) ──

void _catTreeOverlay(GPx px, int lv, GardenTime t) {
  // Seviye 2: ağır taş kaide, şekilli sağ gözlem rafı + pirinç destek, direk halkaları ve pervazlar.
  _stonePlinth(px, 1, 30, 18, 4, t, jointStep: 4);
  px.p(2, 31, _brassHi);
  px.p(17, 31, _brass);

  // Sağ tarafta şekilli dış hatlı yeni gözlem rafı + pirinç dirsek (raf altı ferah ve şeffaf!).
  _outlined(px, (s) {
    s.r(12, 21, 7, 2, _wood);
    s.r(12, 21, 7, 1, _woodHi);
    s.r(12, 22, 7, 1, _woodDk);
    s.r(12, 23, 2, 2, _brass);
    s.p(12, 23, _brassHi);
    s.p(14, 23, _brassDk);
    s.r(12, 20, 7, 1, _creamHi);
    s.p(18, 20, _creamMid);
    if (t.winter) _snowCap(s, 12, 19, 7);
  });

  px.r(8, 12, 4, 1, _brass);
  px.p(8, 12, _brassHi);
  px.r(8, 28, 4, 1, _brass);
  px.p(8, 28, _brassHi);

  px.r(5, 4, 11, 1, _cream);
  px.r(5, 4, 5, 1, _creamHi);
  px.r(1, 19, 9, 1, _brass);
  px.r(1, 19, 4, 1, _brassHi);

  if (t.winter) {
    _snowCap(px, 5, 3, 11);
  }

  if (lv < 3) return;

  // Seviye 3: belirgin kedi-kulaklı altın kraliyet tacı (kulak arası açık!), kadife minderler, kalp oyuncak, flama ve peri ışıkları.
  _outlined(px, (s) {
    // Sol sivri kedi kulağı.
    s.p(6, 0, _goldHi);
    s.r(5, 1, 3, 2, _gold);
    s.p(5, 1, _goldHi);
    s.p(6, 2, _rose);
    // Sağ sivri kedi kulağı.
    s.p(14, 0, _goldHi);
    s.r(13, 1, 3, 2, _gold);
    s.p(15, 2, _goldDk);
    s.p(14, 2, _rose);
    // Taç bandı ve kırmızı kadife gövde.
    s.r(7, 2, 7, 2, _red);
    s.r(7, 2, 3, 1, _rose);
    s.r(5, 3, 11, 2, _gold);
    s.r(5, 3, 5, 1, _goldHi);
    s.r(13, 4, 3, 1, _goldDk);
    _microHeart(s, 10, 1, t, lit: false);
    if (t.winter) {
      s.p(6, 0, _white);
      s.p(14, 0, _snow);
    }
  });
  _gem(px, 10, 2, t);

  // Yuva alt kenarı altın şerit ve gece içeriden sıcak ışıltı.
  px.r(5, 11, 11, 1, _gold);
  px.p(5, 11, _goldHi);
  if (t.dark) {
    px.lit(9, 7, 3, 3, const Color(0x66FFE294));
    px.lit(10, 8, 1, 1, _glowCore);
  }

  // Sol ve sağ raflarda kraliyet pembe/kırmızı kadife minder + altın kenar.
  px.r(1, 17, 9, 1, _rose);
  px.r(1, 17, 4, 1, _roseHi);
  px.r(1, 19, 9, 1, _gold);
  px.p(1, 19, _goldHi);
  px.r(12, 20, 7, 1, _rose);
  px.r(12, 20, 3, 1, _roseHi);
  px.r(12, 22, 7, 1, _gold);
  px.p(12, 22, _goldHi);

  // Sol sarkan oyuncağı altın zincirli şekilli kalp oyuncağa dönüştür.
  px.r(3, 20, 1, 3, _gold);
  _outlined(px, (s) {
    _microHeart(s, 3, 23, t, lit: false);
  });
  _gem(px, 3, 24, t);

  // Sağ raf altından sarkan şekilli pembe-altın V-flama.
  _outlined(px, (s) {
    s.r(15, 23, 3, 3, _red);
    s.p(15, 23, _roseHi);
    s.p(17, 25, _redDk);
    s.p(16, 26, _goldHi);
  });

  // Sisal direkte pembe fiyonk ve spiral peri ışıkları.
  _ribbonBow(px, 9, 14, t, tails: false, goldKnot: true, wideKnot: true);
  for (final (lx, ly, rose) in const [
    (5, 11, false),
    (15, 11, false),
    (8, 18, true),
    (11, 22, false),
    (8, 25, true),
    (11, 27, false),
  ]) {
    _fairyLight(px, lx, ly, t, rose: rose);
  }
  if (t.winter) {
    _snowCap(px, 12, 19, 7);
    _snowCap(px, 1, 16, 8);
  }
}
