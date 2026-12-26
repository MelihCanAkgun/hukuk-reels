// Görünüş çizimleri: ahır, koyun ağılı, elma ağacı, ahududu çalısı.
// Sözleşme: garden_look.dart.
//
// - Koordinatlar ayak noktasına göredir: (0, 0) sprite'ın ayak pikseli, yukarı
//   doğru y eksi. Ağılların ayak izi: ahır 56 × 26, koyun ağılı 50 × 24.
// - Ağılların içi BOŞTUR (hayvanları garden_farm_life.dart çizer). Hayvanın
//   ayağı [penArea] içinde kaldıkça ön çitin üstüne binmez.
// - Meyveler sprite'ta yoktur; [paintFruitOverlay] üstüne çizer.
// - Mevsimi olmayan meyve ağacı/çalısı [kRestingVariant] ile çizilir.

import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_look.dart' show kLookMaxLevel, kTierHeadroom;
import 'garden_px.dart';
import 'garden_shop_kinds.dart';
import 'garden_time.dart';

part 'garden_side_buildings_ranch.dart';

/// [paintRanchLook]'un çizdiği, eski çizimi olmayan yeni türler.
const Set<String> kRanchKinds = {
  'cowShed',
  'sheepPen',
  'appleTree',
  'berryBush'
};

/// Elma ağacı ve ahududu çalısının dinlenen hâli (meyvesi bu mevsim
/// yetişmiyor): kışın çıplak dal, öteki mevsimlerde seyrek, soluk yaprak;
/// çiçek yok, dibinde birkaç dökük yaprak.
const int kRestingVariant = 1;

/// Bu dosyanın türü değilse null. Tuval tam `lookBox(kind, ad)` boyutunda.
PixelCanvas? paintRanchLook(
    String kind, int variant, int ad, int level, GardenTime t) {
  if (!kRanchKinds.contains(kind)) return null;
  final lv = level < 1 ? 1 : min(level, kLookMaxLevel);
  final k = kShopOnlyKinds[kind]!;
  final (top, side) = kTierHeadroom[kind]!;
  final b = _B(k.w + 2 * side, k.h + top, k.ax + side, k.ay + top, t);
  final rest = variant == kRestingVariant;
  switch (kind) {
    case 'cowShed':
      _paintCowShed(b, lv);
    case 'sheepPen':
      _paintSheepPen(b, lv);
    case 'appleTree':
      _paintAppleTree(b, lv, rest);
    default:
      _paintBerryBush(b, lv, rest);
  }
  return b.px.c;
}

/// Paysız temel çizim (market, çanta): türün tam w × h boyutu, 1. seviye ön.
PixelCanvas paintRanchBase(String kind, GardenTime t) {
  final k = kShopOnlyKinds[kind]!;
  final (top, side) = kTierHeadroom[kind]!;
  return PixelCanvas(k.w, k.h)
    ..blit(paintRanchLook(kind, 0, 0, 1, t)!, -side, -top);
}

/// Ağılın çitle çevrili boş içi, ayak noktasına (0,0) göre dünya birimi:
/// hayvanın AYAĞININ basabileceği alan (gövdenin yarı genişliği kadar yan
/// payı çağıran bırakır). Seviyeyle değişmez, yatayda simetriktir (ayna).
Rect penArea(String kind, int level) => switch (kind) {
      'cowShed' => const Rect.fromLTRB(-26, -19, 26, -7),
      _ => const Rect.fromLTRB(-23, -17, 23, -7),
    };

// ── Meyveler ──

/// Meyvelerin orta pikseli (ayak noktasına göre). İlk n tanesi kullanılır;
/// yerler ayna yönünde de tacın içinde kalır.
const _appleAt = <int, List<(int, int)>>{
  1: [(-6, -21), (4, -23), (-2, -28), (0, -18), (6, -18)],
  2: [(-8, -22), (7, -24), (0, -31), (-1, -20), (7, -17), (-6, -29)],
  3: [
    (-11, -23),
    (10, -24),
    (-4, -33),
    (5, -31),
    (-2, -23),
    (4, -18),
    (-8, -17)
  ],
  4: [
    (-12, -25), (11, -26), (-6, -36), (5, -37), (0, -30), //
    (-5, -21), (5, -20), (12, -20)
  ],
  5: [
    (-13, -34), (13, -35), (-6, -40), (6, -39), (0, -32), //
    (-8, -26), (8, -27), (-3, -21), (4, -20)
  ],
};

const _berryAt = <int, List<(int, int)>>{
  1: [(-5, -5), (4, -6), (0, -9), (0, -4), (-3, -8)],
  2: [(-6, -6), (6, -6), (0, -11), (1, -6), (-4, -10), (4, -10)],
  3: [(-7, -7), (7, -7), (0, -12), (-2, -7), (3, -6), (-4, -11), (4, -10)],
  4: [
    (-7, -8), (7, -8), (0, -16), (-2, -8), (3, -7), //
    (-5, -13), (5, -13), (0, -12)
  ],
  5: [
    (-6, -9), (6, -9), (-2, -7), (3, -7), (0, -11), //
    (-7, -14), (7, -14), (-4, -16), (4, -16)
  ],
};

Paint _paint(int argb) => Paint()
  ..isAntiAlias = false
  ..color = Color(argb);

final _fOl = _paint(0xFF3A1814);
final _fPetal = _paint(0xFFFFF6FA);
final _fPetalSh = _paint(0xFFFFB4D0);
final _fCore = _paint(0xFFFFD24A);
final _fHi = _paint(0xFFFFFFFF);
final _fLeaf = _paint(0xFF9BE86A);

/// (ışık, orta, gölge): ham, dönüyor, olgun.
final _appleTones = [
  (_paint(0xFFC4EE7A), _paint(0xFF8CCB4A), _paint(0xFF5C9A34)),
  (_paint(0xFFFFE07A), _paint(0xFFF0A040), _paint(0xFFC05A2C)),
  (_paint(0xFFFF8A78), _paint(0xFFEE2F3A), _paint(0xFFAE1430)),
];
final _berryTones = [
  (_paint(0xFFD8F0A0), _paint(0xFFA8CC6A), _paint(0xFF789C48)),
  (_paint(0xFFFFC8C0), _paint(0xFFF08A90), _paint(0xFFC05A6C)),
  (_paint(0xFFFF9CC4), _paint(0xFFEC2A72), _paint(0xFFA80E50)),
];

/// Meyve ağacı/çalısının meyvelerini ayak noktası ([x], [y]) olan sprite'ın
/// üstüne çizer. [progress] 0..1: çiçek, ham, dönen, 1'de iri ve parlak.
/// Nesne üretmez; her karede çağrılabilir.
void paintFruitOverlay(Canvas c, String kind,
    {required double x,
    required double y,
    required int level,
    required double progress}) {
  final apple = kind == 'appleTree';
  if (!apple && kind != 'berryBush') return;
  final lv = level < 1 ? 1 : min(level, kLookMaxLevel);
  final at = (apple ? _appleAt : _berryAt)[lv]!;
  if (!(progress >= .08)) return;
  final ripe = progress >= 1;
  final tone =
      (apple ? _appleTones : _berryTones)[ripe ? 2 : (progress < .7 ? 0 : 1)];
  for (var i = 0; i < at.length; i++) {
    final fx = x + at[i].$1, fy = y + at[i].$2;
    void r(double dx, double dy, double w, double h, Paint p) =>
        c.drawRect(Rect.fromLTWH(fx + dx, fy + dy, w, h), p);
    if (progress < .35) {
      // Çiçek: artı biçimli taç yaprakları.
      r(-1, 0, 3, 1, _fPetal);
      r(0, -1, 1, 3, _fPetal);
      r(1, 0, 1, 1, _fPetalSh);
      r(0, 1, 1, 1, _fPetalSh);
      r(0, 0, 1, 1, _fCore);
    } else if (progress < .5) {
      r(0, 0, 2, 2, tone.$2);
      r(0, 0, 1, 1, tone.$1);
    } else if (!ripe) {
      r(-1, -1, 3, 3, tone.$3);
      r(-1, -1, 2, 2, tone.$2);
      r(-1, -1, 1, 1, tone.$1);
    } else if (apple) {
      // Olgun elma: 4 × 4, koyu hat, sap yaprağı, beyaz ışık.
      r(-2, -1, 6, 4, _fOl);
      r(-1, -2, 4, 6, _fOl);
      r(-1, 0, 4, 2, tone.$2);
      r(0, -1, 2, 4, tone.$2);
      r(0, 2, 2, 1, tone.$3);
      r(2, 0, 1, 2, tone.$3);
      r(0, -1, 1, 1, tone.$1);
      r(-1, 0, 1, 1, tone.$1);
      r(0, 0, 1, 1, _fHi);
      r(1, -2, 2, 1, _fLeaf);
    } else {
      // Olgun ahududu: aşağı daralan boncuklu salkım.
      r(-2, -1, 5, 3, _fOl);
      r(-1, -2, 3, 5, _fOl);
      r(-1, -1, 3, 3, tone.$2);
      r(1, 0, 1, 2, tone.$3);
      r(-1, 1, 1, 1, tone.$3);
      r(-1, -1, 1, 1, _fHi);
      r(0, 0, 1, 1, tone.$1);
      r(0, -2, 1, 1, _fLeaf);
    }
  }
}

// ── Fırça ──

/// Ayak noktasına göre çizen fırça.
class _B {
  _B(this.w, this.h, this.ox, this.oy, this.t) : px = GPx.size(w, h, t.soft);
  final int w, h, ox, oy;
  final GardenTime t;
  final GPx px;

  void r(num x, num y, num w, num h, Color c) => px.r(x + ox, y + oy, w, h, c);
  void p(num x, num y, Color c) => px.r(x + ox, y + oy, 1, 1, c);
  void lit(num x, num y, num w, num h, Color c) =>
      px.lit(x + ox, y + oy, w, h, c);
  void el(num cx, num cy, num rx, num ry, Color c) =>
      px.ellipse(cx + ox + .5, cy + oy + .5, rx, ry, c);

  /// Ayrı katman: çizilir, koyu hatla çevrilir, üste basılır.
  void layer(void Function(_B b) draw, {Color ol = _k}) {
    final l = _B(w, h, ox, oy, t);
    draw(l);
    l.px.outline(ol);
    px.blit(l.px, 0, 0);
  }

  void glow(num cx, num cy, num rx, num ry, Color c, double s) => px.c.glow(
      (cx + ox).toDouble(),
      (cy + oy).toDouble(),
      rx.toDouble(),
      ry.toDouble(),
      c,
      s,
      steps: 2);
}

int _hash(int x, int y) => ((x * 73 + 911) ^ (y * 151 + 377)) * 31 % 97;

// ── Palet ──

const _k = Color(0xFF2E2018);
const _snow = Color(0xFFF2F7FD);
const _snowSh = Color(0xFFC3D3EA);
const _gold = Color(0xFFFFC533);
const _goldHi = Color(0xFFFFF0A0);
const _goldDk = Color(0xFFC8881E);
const _red = Color(0xFFE23A4A);
const _redDk = Color(0xFFB02636);
const _rose = Color(0xFFFF6E9C);
const _roseHi = Color(0xFFFFCCE0);
const _dark = Color(0xFF2A1710);
const _straw = Color(0xFFDDB04A);
const _strawHi = Color(0xFFFFE48A);
const _strawDk = Color(0xFFA87830);
const _glowHi = Color(0xFFFFE9A8);
const _glow = Color(0xFFFFC867);
const _glass = Color(0xFFA2D8EE);
const _glassHi = Color(0xFFE6F8FF);

/// Dört tonlu malzeme: ışık, açık, gölge, derz.
typedef _Mat = (Color hi, Color md, Color dk, Color dp);

const _Mat _oldWood = (
  Color(0xFFB99872),
  Color(0xFF927253),
  Color(0xFF6B503A),
  Color(0xFF4A3526)
);
const _Mat _wood = (
  Color(0xFFE2B07E),
  Color(0xFFB9804F),
  Color(0xFF84532F),
  Color(0xFF5A3420)
);
const _Mat _barnRed = (
  Color(0xFFE0605A),
  Color(0xFFBC3A38),
  Color(0xFF8C2426),
  Color(0xFF66181C)
);
const _Mat _white = (
  Color(0xFFFFFFFF),
  Color(0xFFF3EDE2),
  Color(0xFFCFC5B6),
  Color(0xFFA79C8C)
);
const _Mat _stoneW = (
  Color(0xFFDFD8C8),
  Color(0xFFB9B0A0),
  Color(0xFF8B8375),
  Color(0xFF625A4E)
);
const _Mat _shingle = (
  Color(0xFFC98A5A),
  Color(0xFF9C5E3A),
  Color(0xFF703E24),
  Color(0xFF502A18)
);
const _Mat _slate = (
  Color(0xFF8FA2C2),
  Color(0xFF62749A),
  Color(0xFF445274),
  Color(0xFF2B3446)
);
const _Mat _tile = (
  Color(0xFFE8747C),
  Color(0xFFCB4C58),
  Color(0xFFA03A47),
  Color(0xFF742632)
);
const _Mat _thatch = (
  Color(0xFFFFE08A),
  Color(0xFFDDB04A),
  Color(0xFFB08030),
  Color(0xFF7C5620)
);
const _Mat _blue = (
  Color(0xFFA6CDE8),
  Color(0xFF6A9CC6),
  Color(0xFF47729E),
  Color(0xFF2F4E72)
);
const _Mat _sod = (
  Color(0xFFA4DC6A),
  Color(0xFF6DB348),
  Color(0xFF468A38),
  Color(0xFF2C6230)
);
const _Mat _wool = (
  Color(0xFFFFFFFF),
  Color(0xFFF7F1EA),
  Color(0xFFDDD3DA),
  Color(0xFFB9ACBE)
);
const _Mat _goldM = (_goldHi, _gold, _goldDk, Color(0xFF8E5A10));

// ── Ağıl parçaları ──

/// Otlak: ayak izini dolduran çim, kapı ([doorX]) önünde çiğnenmiş toprak.
void _pasture(_B b, int hw, int d, int lv, {int doorX = 0}) {
  final (hi, md, dk, soil) = switch (b.t.season) {
    GardenSeason.spring => (
        const Color(0xFFB4E874),
        const Color(0xFF8AD058),
        const Color(0xFF62AE42),
        const Color(0xFFB08A58)
      ),
    GardenSeason.summer => (
        const Color(0xFFC0E070),
        const Color(0xFF94C852),
        const Color(0xFF6CA63E),
        const Color(0xFFB88E58)
      ),
    GardenSeason.autumn => (
        const Color(0xFFE0D070),
        const Color(0xFFB8B050),
        const Color(0xFF8C903C),
        const Color(0xFFA67A4C)
      ),
    GardenSeason.winter => (
        const Color(0xFFFFFFFF),
        const Color(0xFFE2ECF6),
        const Color(0xFFC0D0E4),
        const Color(0xFFB49C86)
      ),
  };
  b.r(-hw, -d, hw * 2, d + 1, md);
  for (var y = -d; y <= 0; y++) {
    for (var x = -hw; x < hw; x++) {
      final n = _hash(x, y);
      if (n < 5) {
        b.p(x, y, hi);
      } else if (n > 91) {
        b.p(x, y, dk);
      }
    }
  }
  // Kapı önünde çiğnenmiş toprak; seviye arttıkça küçülür.
  final rx = 15 - lv * 1.6, ry = 5 - lv * .4;
  final cy = -d + 7;
  for (var y = -d; y <= -7; y++) {
    for (var x = -hw + 2; x < hw - 2; x++) {
      final v = pow((x - doorX) / rx, 2) + pow((y - cy) / ry, 2);
      if (v < .75 || (v < 1.15 && (x + y).isEven)) b.p(x, y, soil);
    }
  }
  if (lv == 1) {
    for (final (x, y) in const [(14, -9), (-19, -8), (20, -15)]) {
      b.r(x - 2, y, 5, 1, soil);
      b.r(x - 1, y - 1, 3, 1, soil);
    }
  }
  if (lv >= 3 && !b.t.winter) {
    // Otlakta seyrek papatyalar.
    const at = [(-22, -9), (19, -10), (11, -17), (-12, -8), (4, -9)];
    for (var i = 0; i < (lv == 3 ? 2 : (lv == 4 ? 3 : 5)); i++) {
      final (x, y) = at[i];
      if (x.abs() > hw - 3) continue;
      b.p(x, y, i.isEven ? const Color(0xFFFFFFFF) : _rose);
      b.p(x, y + 1, dk);
    }
  }
}

/// Çit malzemesi: seviye başına direk ve korkuluk.
(_Mat post, _Mat rail) _fenceMat(int lv, bool sheep) => switch (lv) {
      1 => (_oldWood, _oldWood),
      2 => (_wood, _wood),
      3 => (_white, sheep ? _blue : _white),
      4 => (_stoneW, _wood),
      _ => (_goldM, _white),
    };

/// Arka ve yan çit (hayvanın ve yapının arkasında kalır).
void _fenceBack(_B b, int hw, int d, int lv, bool sheep) {
  final (post, rail) = _fenceMat(lv, sheep);
  final y = -d;
  b.r(-hw, y - 4, hw * 2, 1, rail.$2);
  b.r(-hw, y - 3, hw * 2, 1, rail.$4);
  b.r(-hw, y - 1, hw * 2, 1, rail.$2);
  b.r(-hw, y, hw * 2, 1, rail.$4);
  for (var x = -hw; x <= hw - 2; x += (hw * 2 - 2) ~/ 6) {
    b.r(x, y - 5, 1, 6, post.$2);
    b.r(x + 1, y - 5, 1, 6, post.$4);
    b.p(x, y - 5, post.$1);
  }
  for (final x in [-hw, hw - 2]) {
    b.r(x, y - 4, 1, d + 4, rail.$1);
    b.r(x + 1, y - 4, 1, d + 4, rail.$4);
    for (var py = y - 3; py < -6; py += 6) {
      b.r(x, py, 2, 1, post.$1);
      b.r(x, py + 1, 2, 2, post.$3);
    }
  }
  if (b.t.winter) {
    b.r(-hw + 1, y - 5, hw * 2 - 2, 1, _snow);
  }
}

/// Ön çit: y = -6..0, ortada kapı ([gate] false ise kapısız).
void _fenceFront(_B b, int hw, int lv, bool sheep, {bool gate = true}) {
  final (post, rail) = _fenceMat(lv, sheep);
  final w = hw * 2;
  if (lv == 1 && sheep) {
    // Hasır örgü çit.
    b.r(-hw, -4, w, 4, _oldWood.$3);
    for (var x = -hw; x < hw; x++) {
      for (var y = -4; y < 0; y++) {
        if (((x ~/ 2) + y).isEven) b.p(x, y, _oldWood.$1);
      }
    }
    b.r(-hw, 0, w, 1, _oldWood.$4);
  } else if (lv == 4) {
    // Alçak taş duvar, üstünde kalas.
    b.r(-hw, -3, w, 4, _stoneW.$2);
    for (var x = -hw; x < hw - 4; x += 5) {
      b.r(x, -3, 1, 2, _stoneW.$4);
      b.r(x + 2, -1, 1, 2, _stoneW.$4);
      b.r(x + 1, -3, 2, 1, _stoneW.$1);
      b.r(x + 3, -1, 2, 1, _stoneW.$1);
    }
    b.r(-hw, 0, w, 1, _stoneW.$3);
    b.r(-hw, -5, w, 1, sheep ? _blue.$1 : rail.$1);
    b.r(-hw, -4, w, 1, sheep ? _blue.$4 : rail.$4);
  } else {
    b.r(-hw, -5, w, 1, rail.$1);
    b.r(-hw, -4, w, 1, rail.$3);
    b.r(-hw, -2, w, 1, rail.$2);
    b.r(-hw, -1, w, 1, rail.$4);
    if (lv == 3 || lv == 5) {
      // Dik çıtalar: beyaz bahçe çiti.
      for (var x = -hw + 3; x < hw - 2; x += 3) {
        b.r(x, -5, 1, 5, _white.$1);
        b.r(x + 1, -4, 1, 4, _white.$3);
      }
    }
  }
  // Direkler ve kapı.
  final q = (hw - 7) ~/ 2;
  final xs = [
    -hw,
    -hw + q,
    if (gate) ...const [-8, 6] else -1,
    hw - 2 - q,
    hw - 2,
  ];
  for (var i = 0; i < xs.length; i++) {
    final x = xs[i];
    b.r(x, -6, 2, 7, post.$2);
    b.r(x + 1, -6, 1, 7, post.$4);
    b.r(x, -6, 2, 1, post.$1);
  }
  if (!gate) {
    if (b.t.winter) b.r(-hw + 2, -6, hw * 2 - 9, 1, _snow);
    return;
  }
  final (gHi, gMd, gDk, gDp) = switch (lv) {
    1 => _oldWood,
    2 => _wood,
    3 => sheep ? _blue : _barnRed,
    4 => sheep ? _blue : _wood,
    _ => sheep ? _blue : _tile,
  };
  b.r(-6, -5, 12, 5, gMd);
  b.r(-6, -5, 12, 1, gHi);
  b.r(-6, -1, 12, 1, gDp);
  for (var i = 0; i < 4; i++) {
    b.r(-5 + i, -4 + i, 1, 1, gDk);
    b.r(4 - i, -4 + i, 1, 1, gDk);
  }
  if (lv == 5) _heart(b, 0, -5, lit: true);
  if (b.t.winter) {
    b.r(-hw + 2, -6, 9, 1, _snow);
    b.r(9, -6, hw - 14, 1, _snow);
    b.r(-5, -6, 8, 1, _snow);
  }
}

void _heart(_B b, int cx, int y, {bool lit = false}) {
  final f = lit && b.t.dark ? b.lit : b.r;
  f(cx - 2, y, 2, 2, _red);
  f(cx + 1, y, 2, 2, _red);
  f(cx - 2, y + 1, 5, 1, _red);
  f(cx - 1, y + 2, 3, 1, _red);
  f(cx, y + 3, 1, 1, _redDk);
  f(cx - 2, y, 1, 1, _roseHi);
}

/// Duvar: 0 dikey tahta, 1 yatay tahta, 2 taş.
void _wall(_B b, int x, int y, int w, int h, _Mat m, int style) {
  b.r(x, y, w, h, m.$2);
  if (style == 0) {
    for (var i = 3; i < w - 1; i += 4) {
      b.r(x + i, y, 1, h, m.$3);
    }
  } else if (style == 1) {
    for (var i = 2; i < h; i += 3) {
      b.r(x, y + i, w, 1, m.$3);
    }
  } else {
    for (var yy = 0; yy < h; yy += 3) {
      if (yy + 2 < h) b.r(x, y + yy + 2, w, 1, m.$3);
      for (var i = (yy ~/ 3).isEven ? 2 : 5; i < w; i += 6) {
        b.r(x + i, y + yy, 1, min(2, h - yy), m.$3);
        if (i + 1 < w) b.p(x + i + 1, y + yy, m.$1);
      }
    }
  }
  b.r(x, y, 1, h, m.$1);
  b.r(x + w - 1, y, 1, h, m.$4);
  b.r(x, y, w, 1, m.$4); // saçak gölgesi
}

/// Çatı: satır başına yarı genişlik ([half]), solda ışık, üç satırda bir
/// kiremit çizgisi; kışın kar.
void _roof(_B b, int cx, int bot, List<int> half, _Mat m, {bool snow = true}) {
  final n = half.length;
  for (var i = 0; i < n; i++) {
    final y = bot - n + 1 + i, hw = half[i];
    final seam = (n - 1 - i) % 3 == 0;
    for (var x = cx - hw; x < cx + hw; x++) {
      final light = x < cx - hw * .2;
      var c = seam ? m.$3 : (light ? m.$1 : m.$2);
      if (!seam && (x + i ~/ 3 * 2) % 4 == 0) {
        c = light ? m.$2 : m.$3;
      }
      if (x == cx + hw - 1) c = m.$4;
      if (snow && b.t.winter && i < n - 3 - ((x + 40) ~/ 3) % 2) {
        c = x > cx + hw * .4 ? _snowSh : _snow;
      }
      b.p(x, y, c);
    }
    if (i == n - 1) b.r(cx - hw, y, hw * 2, 1, m.$4);
  }
}

List<int> _lerpHalf(int n, List<(double, double)> pts) => [
      for (var i = 0; i < n; i++)
        () {
          final f = n == 1 ? 0.0 : i / (n - 1);
          for (var k = 1; k < pts.length; k++) {
            if (f <= pts[k].$1 + 1e-9) {
              final (f0, v0) = pts[k - 1];
              final (f1, v1) = pts[k];
              return (v0 + (v1 - v0) * (f - f0) / (f1 - f0)).round();
            }
          }
          return pts.last.$2.round();
        }(),
    ];

/// Açık kapı: karanlık iç, dipte saman, gece sıcak ışık.
void _doorway(_B b, int cx, int base, int w, int h, _Mat frame,
    {bool arch = false}) {
  final x = cx - w ~/ 2;
  b.r(x - 1, base - h, w + 2, h + 1, frame.$1);
  b.r(x + w, base - h, 1, h + 1, frame.$3);
  b.r(x, base - h + 1, w, h, _dark);
  if (arch) {
    b.p(x, base - h + 1, frame.$1);
    b.p(x + w - 1, base - h + 1, frame.$3);
  }
  if (b.t.dark) {
    b.lit(x, base - h + 2, w, h - 1, const Color(0xFF9A5A24));
    b.lit(x + 1, base - h + 3, w - 2, h - 2, _glow);
    b.lit(x + 2, base - h + 4, w - 4, h - 4, _glowHi);
  }
  b.r(x, base - 1, w, 2, _straw);
  for (var i = 0; i < w; i += 3) {
    b.p(x + i, base - 1, _strawHi);
    b.p(x + i + 1, base, _strawDk);
    b.p(x + i + 1, base - 2, _straw);
  }
}

void _window(_B b, int x, int y, _Mat frame) {
  b.r(x, y, 5, 5, frame.$1);
  if (b.t.dark) {
    b.lit(x + 1, y + 1, 3, 3, _glowHi);
    b.lit(x + 1, y + 3, 3, 1, _glow);
  } else {
    b.r(x + 1, y + 1, 3, 3, _glass);
    b.p(x + 1, y + 1, _glassHi);
  }
  b.r(x, y + 4, 5, 1, frame.$3);
}

/// Yalak: içi su, kışın buz.
void _trough(_B b, int x, int y, int w, _Mat m) {
  b.r(x, y - 3, w, 4, m.$2);
  b.r(x, y - 3, w, 1, m.$1);
  b.r(x + 1, y - 3, w - 2, 1, b.t.winter ? _glassHi : const Color(0xFF6CC0EA));
  b.r(x, y, w, 1, m.$4);
  b.r(x + w - 1, y - 2, 1, 2, m.$3);
}

void _hayBale(_B b, int x, int y) {
  b.r(x, y - 4, 7, 5, _straw);
  b.r(x, y - 4, 7, 1, _strawHi);
  b.r(x, y, 7, 1, _strawDk);
  b.r(x + 2, y - 4, 1, 5, _strawDk);
  b.r(x + 5, y - 4, 1, 5, _strawDk);
  if (b.t.winter) b.r(x, y - 4, 6, 1, _snow);
}

/// Süt güğümü.
void _milkCan(_B b, int x, int y, {bool gold = false}) {
  final m = gold ? _goldM : _slate;
  b.r(x, y - 3, 4, 4, m.$2);
  b.r(x, y - 3, 1, 4, m.$1);
  b.r(x + 3, y - 3, 1, 4, m.$3);
  b.r(x + 1, y - 5, 2, 2, m.$2);
  b.r(x, y - 6, 4, 1, m.$1);
}

// ── Ahır (ayak izi 56 × 26) ──

void _paintCowShed(_B b, int lv) {
  const hw = 28, d = 25, base = -20;
  final cx = switch (lv) { 1 => -9, 2 => -8, 3 => -6, _ => -7 };
  _pasture(b, hw, d, lv, doorX: cx);
  _fenceBack(b, hw, d, lv, false);

  // Arkadaki silo (yapının sağında).
  if (lv >= 4) {
    final m = lv == 5 ? _white : _stoneW;
    b.layer((l) {
      const sx = 15, w = 10;
      final top = lv == 5 ? -46 : -42;
      _wall(l, sx, top, w, base - top + 1, m, 2);
      l.r(sx + 1, top, 2, base - top + 1, m.$1);
      for (var y = top + 6; y < base - 2; y += 8) {
        l.r(sx, y, w, 1, lv == 5 ? _gold : _slate.$3);
      }
      _roof(l, sx + w ~/ 2, top, _lerpHalf(7, const [(0, 1), (.5, 4), (1, 6)]),
          lv == 5 ? _tile : _slate);
      if (lv == 5) {
        l.r(sx + 4, top - 9, 2, 3, _gold);
        l.p(sx + 4, top - 9, _goldHi);
      }
    });
  }

  b.layer((l) {
    switch (lv) {
      case 1:
        // Eski tahtadan, tek eğimli sundurma.
        _wall(l, cx - 14, base - 14, 28, 15, _oldWood, 0);
        for (var i = 0; i < 6; i++) {
          final y = base - 19 + i;
          l.r(cx - 16, y, 32, 1, i.isEven ? _shingle.$2 : _shingle.$3);
          l.r(cx - 16, y, 13, 1, i.isEven ? _shingle.$1 : _shingle.$2);
        }
        l.r(cx - 16, base - 14, 32, 1, _shingle.$4);
        l.r(cx + 4, base - 18, 6, 2, _oldWood.$1); // yama
        if (l.t.winter) l.r(cx - 16, base - 19, 32, 3, _snow);
        _doorway(l, cx - 3, base, 14, 11, _oldWood);
        l.r(cx - 10, base - 6, 14, 1, _oldWood.$1); // sürgü kalası
        l.r(cx + 8, base - 10, 3, 3, _dark);
      case 2:
        // Yeni kereste, beşik çatı.
        _wall(l, cx - 15, base - 13, 30, 14, _wood, 1);
        _roof(
            l, cx, base - 12, _lerpHalf(13, const [(0, 3), (1, 18)]), _shingle);
        l.r(cx - 3, base - 18, 6, 4, _wood.$1);
        l.r(cx - 2, base - 17, 4, 3, _dark);
        l.r(cx - 2, base - 15, 4, 1, _straw);
        _doorway(l, cx, base, 14, 11, _wood);
        l.r(cx - 7, base - 4, 14, 1, _wood.$2);
        l.r(cx - 7, base - 3, 14, 1, _wood.$4);
      case 3:
        // Klasik kırmızı ahır, kırık çatı, beyaz pervaz.
        _wall(l, cx - 17, base - 14, 34, 15, _barnRed, 0);
        l.r(cx - 17, base - 14, 1, 15, _white.$1);
        l.r(cx + 16, base - 14, 1, 15, _white.$3);
        _roof(l, cx, base - 13,
            _lerpHalf(16, const [(0, 3), (.45, 13), (1, 20)]), _shingle);
        _loft(l, cx, base - 15, _barnRed);
        _doorway(l, cx, base, 14, 12, _white);
        _window(l, cx - 14, base - 9, _white);
        _window(l, cx + 9, base - 9, _white);
      case 4:
        // Taş ahır, arduvaz çatı.
        _wall(l, cx - 18, base - 15, 36, 16, _stoneW, 2);
        _roof(l, cx, base - 14,
            _lerpHalf(17, const [(0, 4), (.45, 15), (1, 21)]), _slate);
        _loft(l, cx, base - 16, _wood);
        _doorway(l, cx, base, 14, 12, _wood, arch: true);
        _window(l, cx - 15, base - 10, _wood);
        _window(l, cx + 10, base - 10, _wood);
        // Fener.
        l.r(cx - 9, base - 11, 1, 3, _gold);
      default:
        // Beyaz çiftlik sarayı: gül çatı, altın pervaz, çan kulesi.
        _wall(l, cx - 20, base - 15, 40, 16, _white, 0);
        l.r(cx - 20, base - 1, 40, 2, _stoneW.$2);
        l.r(cx - 3, base - 35, 6, 6, _white.$2);
        l.r(cx - 1, base - 34, 2, 4, _gold);
        l.r(cx - 1, base - 31, 3, 1, _goldDk);
        _roof(l, cx, base - 34, const [1, 3, 5], _tile);
        _roof(l, cx, base - 14,
            _lerpHalf(17, const [(0, 5), (.45, 17), (1, 22)]), _tile);
        l.r(cx - 22, base - 14, 44, 1, _gold);
        l.r(cx - 22, base - 14, 15, 1, _goldHi);
        l.r(cx - 5, base - 25, 10, 9, _gold);
        l.r(cx - 4, base - 24, 8, 8, _white.$2);
        _heart(l, cx, base - 23, lit: true);
        _doorway(l, cx, base, 14, 12, _goldM, arch: true);
        _window(l, cx - 16, base - 10, _goldM);
        _window(l, cx + 11, base - 10, _goldM);
    }
  });

  // Yan eşyalar (otlağın arka kenarında; orta alan boş kalır).
  b.layer((l) {
    if (lv == 1) {
      _hayBale(l, 13, base);
    } else if (lv == 2) {
      _hayBale(l, 12, base);
      _milkCan(l, 21, base);
    } else if (lv == 3) {
      _hayBale(l, 17, base);
      _hayBale(l, 17, base - 5);
    } else {
      _milkCan(l, 15, base + 1, gold: lv == 5);
      _milkCan(l, 20, base + 1, gold: lv == 5);
    }
  });
  b.layer((l) => _fenceFront(l, hw, lv, false));
}

/// Çatı arası kapağı: saman görünür.
void _loft(_B b, int cx, int bot, _Mat m) {
  b.r(cx - 4, bot - 8, 8, 8, _white.$1);
  b.r(cx - 3, bot - 7, 6, 7, _dark);
  b.r(cx - 3, bot - 3, 6, 3, _straw);
  b.r(cx - 3, bot - 3, 3, 1, _strawHi);
  b.r(cx - 4, bot, 8, 1, m.$4);
}

// ── Koyun ağılı (ayak izi 50 × 24) ──

void _paintSheepPen(_B b, int lv) {
  const hw = 25, d = 23, base = -18;
  final cx = switch (lv) { 1 => -8, 2 => -7, _ => -6 };
  _pasture(b, hw, d, lv, doorX: cx);
  _fenceBack(b, hw, d, lv, true);
  b.layer((l) {
    switch (lv) {
      case 1:
        // Yere kadar inen saz çatılı küçük barınak.
        _roof(l, cx, base + 1, _lerpHalf(17, const [(0, 2), (.6, 9), (1, 12)]),
            _thatch);
        _doorway(l, cx, base, 9, 9, _oldWood);
      case 2:
        // Kütük kulübe, kubbeli saz çatı.
        _wall(l, cx - 11, base - 10, 22, 11, _wood, 1);
        _roof(l, cx, base - 8,
            _lerpHalf(12, const [(0, 4), (.35, 10), (1, 14)]), _thatch);
        _doorway(l, cx, base, 10, 9, _wood, arch: true);
      case 3:
        // Kireç badanalı kulübe, mavi çatı.
        _wall(l, cx - 13, base - 11, 26, 12, _white, 1);
        _roof(l, cx, base - 10,
            _lerpHalf(13, const [(0, 5), (.3, 10), (1, 16)]), _blue);
        _doorway(l, cx, base, 10, 10, _blue, arch: true);
        _window(l, cx + 7, base - 8, _blue);
        _window(l, cx - 12, base - 8, _blue);
      case 4:
        // Taş kulübe, üstünde çiçekli çim çatı.
        _wall(l, cx - 14, base - 12, 28, 13, _stoneW, 2);
        _roof(
            l,
            cx,
            base - 11,
            _lerpHalf(14, const [(0, 6), (.3, 13), (1, 17)]),
            l.t.season == GardenSeason.autumn ? _thatch : _sod);
        if (!l.t.winter) {
          for (final (x, y) in const [
            (-9, -15),
            (-2, -20),
            (6, -17),
            (11, -14)
          ]) {
            l.p(cx + x, base + y, x.isEven ? _rose : _white.$1);
            l.p(cx + x + 1, base + y, x.isEven ? _roseHi : _gold);
          }
        }
        l.r(cx + 7, base - 28, 4, 6, _stoneW.$2); // baca
        l.r(cx + 7, base - 28, 4, 1, _stoneW.$1);
        l.r(cx + 10, base - 28, 1, 6, _stoneW.$4);
        _doorway(l, cx, base, 10, 10, _blue, arch: true);
        _window(l, cx + 7, base - 9, _blue);
        _window(l, cx - 12, base - 9, _blue);
      default:
        // Yün bulutu çatılı köşk.
        _wall(l, cx - 15, base - 13, 30, 14, _white, 0);
        l.r(cx - 15, base - 1, 30, 2, _gold);
        l.r(cx - 15, base, 30, 1, _goldDk);
        _woolRoof(l, cx, base - 13);
        l.r(cx - 16, base - 12, 32, 1, _gold);
        l.r(cx - 16, base - 12, 11, 1, _goldHi);
        _doorway(l, cx, base, 10, 10, _goldM, arch: true);
        _window(l, cx + 8, base - 9, _blue);
        _window(l, cx - 13, base - 9, _blue);
        _heart(l, cx, base - 21, lit: true);
    }
  });
  b.layer((l) {
    if (lv == 1) {
      _hayBale(l, 10, base);
    } else if (lv < 4) {
      _trough(l, 12, base + 1, 9, lv == 2 ? _wood : _blue);
    } else {
      _basket(l, 11, base + 1);
      _trough(l, 18, base + 1, 5, lv == 5 ? _goldM : _stoneW);
    }
  });
  b.layer((l) => _fenceFront(l, hw, lv, true));
}

/// Yumak dolu sepet.
void _basket(_B b, int x, int y) {
  b.r(x, y - 3, 6, 4, _wood.$2);
  b.r(x, y - 3, 6, 1, _wood.$1);
  b.r(x, y, 6, 1, _wood.$4);
  b.r(x + 1, y - 6, 3, 3, _rose);
  b.p(x + 1, y - 6, _roseHi);
  b.r(x + 4, y - 5, 2, 2, _blue.$1);
}

void _woolRoof(_B b, int cx, int bot) {
  const puffs = [
    (0, -13, 8.0, 6.0), //
    (-9, -9, 7.0, 6.0), (9, -9, 7.0, 6.0),
    (-13, -3, 6.0, 5.0), (13, -3, 6.0, 5.0),
    (-4, -4, 7.0, 6.0), (5, -4, 7.0, 6.0),
  ];
  for (final (x, y, rx, ry) in puffs) {
    b.el(cx + x, bot + y, rx, ry, _wool.$4);
    b.el(cx + x - .4, bot + y - .6, rx - .7, ry - .7, _wool.$3);
    b.el(cx + x - 1, bot + y - 1.2, rx - 1.8, ry - 1.6, _wool.$2);
    b.el(cx + x - 2, bot + y - 2.2, rx * .4, ry * .35, _wool.$1);
  }
}

// ── Elma ağacı (ayak izi 12 × 6) ──

(Color hi, Color lt, Color md, Color dk, Color dp) _leaves(GardenTime t) =>
    switch (t.season) {
      GardenSeason.spring => (
          const Color(0xFFC6F088),
          const Color(0xFF90D860),
          const Color(0xFF5CB64A),
          const Color(0xFF3C8E40),
          const Color(0xFF28683A)
        ),
      GardenSeason.summer => (
          const Color(0xFFA0E068),
          const Color(0xFF68C04C),
          const Color(0xFF449C40),
          const Color(0xFF2E7638),
          const Color(0xFF1E5430)
        ),
      GardenSeason.autumn => (
          const Color(0xFFFFE07A),
          const Color(0xFFF8B848),
          const Color(0xFFE08A30),
          const Color(0xFFB45E28),
          const Color(0xFF7E3E22)
        ),
      GardenSeason.winter => (
          const Color(0xFFBCD8C4),
          const Color(0xFF7CAC90),
          const Color(0xFF568A72),
          const Color(0xFF3C6A5A),
          const Color(0xFF284A44)
        ),
    };

/// Yaprak kümeleri: her küme gölgeden ışığa dört kat, kenarı tırtıklı.
void _foliage(_B b, List<(num, num, double, double)> blobs,
    {bool rest = false}) {
  if (rest) {
    // Yaprak kümeleri küçülür; aralarından dallar görünür.
    blobs = [
      for (final (x, y, rx, ry) in blobs) (x, y, rx * .78, ry * .74),
    ];
  }
  var (hi, lt, md, dk, dp) = _leaves(b.t);
  if (rest) {
    Color dull(Color c) => Color.lerp(c, const Color(0xFF9A8C5C), .42)!;
    (hi, lt, md, dk, dp) = (lt, dull(lt), dull(md), dull(dk), dull(dp));
  }
  for (final (x, y, rx, ry) in blobs) {
    b.el(x, y, rx, ry, dp);
  }
  for (final (x, y, rx, ry) in blobs) {
    b.el(x - .3, y - .8, rx - .8, ry - .8, dk);
    b.el(x - 1, y - 1.6, rx * .78, ry * .74, md);
    b.el(x - rx * .28, y - ry * .38, rx * .46, ry * .4, lt);
    // Yaprak dokusu.
    for (var yy = (y - ry).round(); yy <= y + ry; yy++) {
      for (var xx = (x - rx).round(); xx <= x + rx; xx++) {
        final u = (xx - x) / rx, v = (yy - y) / ry, q = u * u + v * v;
        if (q > .62) continue;
        final n = _hash(xx, yy);
        final up = -u * .6 - v; // sol üst ışık
        if (n < 11 && up > .1) b.r(xx, yy, 2, 1, up > .5 ? hi : lt);
        if (n > 88 && up < .3) b.r(xx, yy, 2, 1, dk);
      }
    }
    if (b.t.winter) {
      // Kümenin tepesinde kar.
      for (var xx = (x - rx * .75).round(); xx <= x + rx * .7; xx++) {
        final u = (xx - x) / rx;
        final top = (y - ry * sqrt(1 - u * u) + .6).round();
        final h = 2 + (xx + 60) ~/ 2 % 2;
        b.r(xx, top, 1, h, u > .35 ? _snowSh : _snow);
      }
    }
  }
}

/// Gövdeden küme ortalarına uzanan çıplak dallar; kışın üstleri karlı.
/// Dallar (0, [from]) noktasından çıkar.
void _branches(_B b, int from, List<(num, num, double, double)> blobs,
    {int thick = 2}) {
  const hi = Color(0xFFB07C50), md = Color(0xFF85573A), dk = Color(0xFF5C3826);
  void limb(num x0, num y0, num x1, num y1, int w) {
    final n = max((x1 - x0).abs(), (y1 - y0).abs()).ceil();
    for (var i = 0; i <= n; i++) {
      final k = n == 0 ? 0.0 : i / n;
      final x = (x0 + (x1 - x0) * k).round();
      // Dal ucuna doğru yukarı kıvrılır.
      final y = (y0 + (y1 - y0) * k * k * .4 + (y1 - y0) * k * .6).round();
      b.r(x, y, w, 1, md);
      b.p(x, y, hi);
      if (w > 1) b.p(x + w - 1, y, dk);
      if (b.t.winter && i > n * .35 && i.isOdd) b.p(x, y - 1, _snow);
    }
  }

  for (final (x, y, rx, ry) in blobs) {
    limb(0, from, x, y, thick);
    limb(x, y, x - rx * .55, y - ry * .7, 1);
    limb(x, y, x + rx * .6, y - ry * .55, 1);
    limb(x, y, x + (x < 0 ? -1 : 1) * rx * .1, y - ry * .95, 1);
  }
}

/// Dipteki birkaç dökük yaprak.
void _fallen(_B b, int half) {
  if (b.t.winter) return;
  for (final (k, c) in const [
    (-1.0, Color(0xFFC08A3C)),
    (-.45, Color(0xFFA8683A)),
    (.5, Color(0xFFD0A04C)),
    (.95, Color(0xFFA8683A)),
  ]) {
    final x = (half * k).round();
    b.r(x, k.abs() > .9 ? -1 : 0, 2, 1, c);
  }
}

void _trunk(_B b, int w, int h, int y) {
  const hi = Color(0xFFB07C50), md = Color(0xFF85573A), dk = Color(0xFF5C3826);
  final x = -(w ~/ 2);
  b.r(x, y - h, w, h + 1, md);
  b.r(x, y - h, 1, h + 1, hi);
  b.r(x + w - 1, y - h, 1, h + 1, dk);
  b.r(x - 1, y - 1, w + 2, 2, md);
  b.r(x - 2, y, 2, 1, hi);
  b.r(x + w, y, 2, 1, dk);
  b.r(x + w ~/ 2, y - h + 3, 1, 3, dk);
}

void _paintAppleTree(_B b, int lv, bool rest) {
  if (lv >= 4) {
    // Gövde çevresinde taş (4) ya da altın çizgili mermer (5) yatak.
    b.layer((l) {
      final m = lv == 5 ? _white : _stoneW;
      l.el(0, -3, 14, 4, m.$1);
      l.el(0, -3, 12, 2.6, const Color(0xFF6B4226));
      l.r(-13, -2, 27, 2, m.$2);
      l.r(-11, 0, 23, 1, m.$3);
      for (var x = -10; x < 13; x += 5) {
        l.r(x, -2, 1, 2, m.$4);
      }
      if (lv == 5) {
        l.r(-13, -2, 27, 1, _gold);
        _heart(l, 0, -3, lit: true);
      }
      if (!l.t.winter && !rest) {
        for (final x in const [-9, -6, 6, 9]) {
          l.r(x, -5, 2, 2, x.isEven ? _rose : _gold);
          l.p(x, -5, _white.$1);
        }
      } else if (l.t.winter) {
        l.r(-10, -5, 6, 1, _snow);
        l.r(5, -5, 6, 1, _snow);
      }
    });
  }
  b.layer((l) {
    final lift = lv >= 4 ? 3 : 0;
    _trunk(l, lv < 3 ? 3 + lv : 7, 16 - lift, -lift);
    final List<(num, num, double, double)> crown = switch (lv) {
      1 => const [(0, -20, 11, 7.5), (0, -26, 8, 7)],
      2 => const [(-6, -20, 9, 7), (6, -20, 9, 7), (0, -28, 10, 8)],
      3 => const [
          (-9, -20, 9.5, 7.5), (9, -21, 9.5, 7.5), //
          (0, -21, 9, 7), (-5, -30, 9, 7.5), (5, -31, 9, 8),
        ],
      4 => const [
          (-11, -23, 9, 8), (11, -23, 9, 8), (0, -22, 11, 8), //
          (-8, -33, 9.5, 8.5), (8, -34, 9.5, 8.5), (0, -39, 9, 7),
        ],
      // Kalp biçimli taç.
      _ => const [
          (0, -18, 7, 5.5), (-6, -23, 8, 7), (6, -23, 8, 7), //
          (0, -29, 11, 8), (-11, -31, 8.5, 8.5), (11, -31, 8.5, 8.5),
          (-9, -38, 9, 8.5), (9, -38, 9, 8.5),
        ],
    };
    if (rest) _branches(l, -13 - lift, crown);
    if (!rest || !l.t.winter) _foliage(l, crown, rest: rest);
    if (l.t.season == GardenSeason.spring && !rest) {
      // Bahar çiçekleri.
      for (var i = 0; i < 6 + lv * 3; i++) {
        final x = (i * i * 7 + i * 5 + 3) % 27 - 13;
        final y = -17 - (i * i * 3 + i * 8 + 5) % (11 + lv * 3);
        if (l.px.c.pixel(x + l.ox, y + l.oy).a == 0) continue;
        if (l.px.c.pixel(x + 1 + l.ox, y + 1 + l.oy).a == 0) continue;
        l.r(x, y, 2, 2, _roseHi);
        l.p(x, y, const Color(0xFFFFFFFF));
        l.p(x + 1, y + 1, _rose);
      }
    }
  });
  if (rest) {
    if (lv < 4) _fallen(b, 10);
  } else if (lv == 2) {
    // Dibinde hasat sepeti.
    b.layer((l) => _crate(l, 7, 0));
  } else if (lv == 3) {
    // Dayalı merdiven ve kasa.
    b.layer((l) {
      for (var i = 0; i < 20; i++) {
        l.p(-13 + i ~/ 4, -i, _wood.$1);
        l.p(-9 + i ~/ 4, -i, _wood.$3);
        if (i % 4 == 2) l.r(-12 + i ~/ 4, -i, 3, 1, _wood.$2);
      }
      _crate(l, 7, 0);
    });
  } else if (lv == 5 && b.t.dark) {
    for (final (x, y) in const [
      (-15, -28),
      (-4, -25),
      (6, -32),
      (15, -29),
      (0, -36)
    ]) {
      b.lit(x, y, 1, 1, const Color(0xFFFFFBE0));
      b.glow(x, y, 3, 3, _glow, .5);
    }
  }
}

void _crate(_B b, int x, int y) {
  b.r(x, y - 4, 8, 5, _wood.$2);
  b.r(x, y - 4, 8, 1, _wood.$1);
  b.r(x, y - 2, 8, 1, _wood.$4);
  b.r(x + 7, y - 4, 1, 5, _wood.$3);
  if (b.t.winter) b.r(x, y - 5, 7, 1, _snow);
}

// ── Ahududu çalısı (ayak izi 20 × 7) ──

void _paintBerryBush(_B b, int lv, bool rest) {
  // Arkadaki destek.
  if (lv >= 2) {
    b.layer((l) {
      final m =
          switch (lv) { 2 => _oldWood, 3 => _wood, 4 => _blue, _ => _white };
      final top = switch (lv) { 2 => -13, 3 => -17, 4 => -19, _ => -18 };
      for (final x in lv == 2 ? const [-9, 8] : const [-11, 0, 10]) {
        l.r(x, top, 1, -top, m.$1);
        l.r(x + 1, top, 1, -top, m.$3);
      }
      if (lv >= 3) {
        for (var y = top + 2; y < -4; y += 5) {
          l.r(-12, y, 25, 1, m.$1);
          l.r(-12, y + 1, 25, 1, m.$3);
        }
        if (l.t.winter) l.r(-12, top + 1, 25, 1, _snow);
      }
      if (lv == 5) {
        l.r(-12, top - 1, 4, 2, _gold);
        l.r(9, top - 1, 4, 2, _gold);
        l.p(-12, top - 1, _goldHi);
        l.p(9, top - 1, _goldHi);
      }
    });
  }
  final List<(num, num, double, double)> crown = switch (lv) {
    1 => const [(-4, -5, 5.5, 4.5), (4, -5, 5.5, 4.5), (0, -8, 6, 5)],
    2 => const [(-6, -6, 5.5, 5.5), (6, -6, 5.5, 5.5), (0, -9, 7, 6)],
    3 => const [(-7, -7, 5.5, 5), (7, -7, 5.5, 5), (0, -9, 7, 6)],
    4 => const [
        (-7, -8, 5.5, 5), (7, -8, 5.5, 5), //
        (-4, -12, 6, 5), (4, -12, 6, 5), (0, -15, 5, 4),
      ],
    // Kalp biçimli budanmış çalı.
    _ => const [
        (0, -7, 5, 4), (-4, -10, 6, 5), (4, -10, 6, 5), //
        (-5, -14, 5.5, 5), (5, -14, 5.5, 5),
      ],
  };
  b.layer((l) {
    if (rest) _branches(l, -1, crown, thick: 1);
    if (!rest || !l.t.winter) _foliage(l, crown, rest: rest);
  });
  if (lv >= 4) {
    // Yükseltilmiş yatak: taş ya da beyaz-altın sandık.
    b.layer((l) {
      final m = lv == 5 ? _white : _stoneW;
      l.r(-11, -4, 23, 5, m.$2);
      l.r(-11, -4, 23, 1, m.$1);
      l.r(-11, 0, 23, 1, m.$3);
      for (var x = -7; x < 11; x += 5) {
        l.r(x, -3, 1, 3, m.$3);
      }
      if (lv == 5) {
        l.r(-11, -4, 23, 1, _gold);
        l.r(-11, -4, 8, 1, _goldHi);
        _heart(l, 0, -3, lit: true);
      }
      if (l.t.winter) l.r(-10, -5, 20, 1, _snow);
    });
  }
  if (rest && lv < 3) _fallen(b, 8);
  if (lv == 3) {
    b.layer((l) {
      l.r(-11, -2, 23, 3, _wood.$2);
      l.r(-11, -2, 23, 1, _wood.$1);
      l.r(-11, 0, 23, 1, _wood.$4);
    });
  }
}
