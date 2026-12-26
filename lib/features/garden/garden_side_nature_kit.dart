// Doğa türlerinin yan ve arka görünümlerinde ortak palet ve fırçalar
// (garden_side_nature.dart). Işık her yönde üst soldan gelir: dönen eşya,
// aydınlanan yüz değildir.

import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_decor_nature.dart';
import 'garden_extras.dart' show FruitBlob;
import 'garden_px.dart';
import 'garden_time.dart';

// ── Palet (ön çizimlerle aynı tonlar) ──

/// Dış hat: doğa ve market türleri; eski türler (çiçek, kaya, meyve ağacı).
const kInk = Color(0xFF2E2018), kInkWarm = Color(0xFF3B2416);

const kWhite = Color(0xFFFFFFFF), kSnow = Color(0xFFF2F7FD);
const kSnowSh = Color(0xFFC3D3EA);

const kSoilDp = Color(0xFF3C2315), kSoilDk = Color(0xFF543320);
const kSoil = Color(0xFF6E452C), kSoilLt = Color(0xFF88593B);

const kGold = Color(0xFFF4BE32), kGoldDk = Color(0xFFC88A1E);
const kGoldLt = Color(0xFFFFE67A), kGoldHi = Color(0xFFFFF6B8);
const kRed = Color(0xFFE6324A), kRedLt = Color(0xFFFF8898);
const kRedDp = Color(0xFF8C1426);
const kCream = Color(0xFFF3E6CE), kCreamDk = Color(0xFFD2BE9C);

const kLeafO = Color(0xFFD9822B), kLeafR = Color(0xFFB8432A);
const kLeafY = Color(0xFFE8B83A), kLeafB = Color(0xFF8A5A2A);

/// Gövde kabuğu, ışıktan gölgeye.
typedef Bark = (Color hi, Color lt, Color md, Color dk, Color dp);

const Bark kOakBark = (
  Color(0xFFBC8458),
  Color(0xFF9E6842),
  Color(0xFF7A4B2E),
  Color(0xFF5D3720),
  Color(0xFF422515)
);
const Bark kCherryBark = (
  Color(0xFFB5705A),
  Color(0xFF9A5946),
  Color(0xFF763E30),
  Color(0xFF592C23),
  Color(0xFF3E1E18)
);

bool isSeason(GardenTime t, GardenSeason s) => t.season == s;

/// 0..96 arası sabit gürültü.
int natureHash(int x, int y) => ((x * 73 + 911) ^ (y * 151 + 377)) * 31 % 97;

// ── Harf haritası ──

/// Küçük parçaları harf harf basar; [pal]'da olmayan harf boş geçilir.
void stamp(GPx px, int x, int y, List<String> rows, Map<String, Color> pal) {
  for (var j = 0; j < rows.length; j++) {
    for (var i = 0; i < rows[j].length; i++) {
      final c = pal[rows[j][i]];
      if (c != null) px.p(x + i, y + j, c);
    }
  }
}

/// [x0]..[x1] sütunlarının en üst dolu pikseline kar oturtur. [deep] sütunları
/// iki piksel kalındır.
void snowOn(GPx px, int x0, int x1,
    {int y0 = 0, int? y1, bool Function(int x)? deep}) {
  for (var x = max(0, x0); x <= min(x1, px.c.width - 1); x++) {
    for (var y = y0; y <= (y1 ?? px.c.height - 1); y++) {
      if (px.c.pixel(x, y).a == 0) continue;
      final f = (x - x0) / max(1, x1 - x0);
      px.p(x, y, f < .5 ? kWhite : (f < .8 ? kSnow : kSnowSh));
      if (deep?.call(x) ?? false) px.p(x, y + 1, f < .4 ? kSnow : kSnowSh);
      break;
    }
  }
}

// ── Çiçek ──

typedef Petals = (Color hi, Color md, Color core);

/// Dört yapraklı çiçeğin yandan (1: göbeği sağda) ve arkadan (2: göbek yerine
/// yeşil çanak) görünüşü.
void turnedBloom(GPx px, int x, int y, Petals c, int dir, Color calyx) {
  final (hi, md, core) = c;
  px.p(x, y - 1, hi);
  px.p(x - 1, y, hi);
  px.p(x, y + 1, md);
  if (dir == 1) {
    px.p(x, y, md);
    px.p(x + 1, y, core);
  } else {
    px.p(x + 1, y, md);
    px.p(x, y, calyx);
  }
}

// ── Dönen taç ──

/// Ön taçtaki kümelerin [z] derinlikleriyle (izleyiciye doğru artı) tacı
/// gerçekten döndürür: yanda derinlik ene, en derinliğe geçer; arkada ikisi de
/// ters döner. Yakına gelen küme biraz aşağı iner ve öne çizilir.
List<NatureClump> turnCrown(List<NatureClump> front, List<double> z,
        {required double cx,
        required int dir,
        required int w,
        double slope = .14}) =>
    [
      for (final (i, c) in front.indexed)
        () {
          final (x, d) =
              dir == 1 ? (cx + z[i], cx - c.cx) : (2 * cx - c.cx, -z[i]);
          return NatureClump(
            x.clamp(c.rx + 1.6, w - c.rx - 1.6),
            max(c.ry + 1.4, c.cy + (d - z[i]) * slope),
            c.rx,
            c.ry,
            tier: d > 5 ? max(1, c.tier) : (d < -5 ? min(1, c.tier) : c.tier),
          );
        }()
    ];

/// [turnCrown]'un meyve ağacı kümeleri için olanı; uzaktan yakına sıralı.
List<FruitBlob> turnBlobs(List<FruitBlob> front, List<double> z,
    {required double cx, required int dir, required int w}) {
  final out = [
    for (final (i, (x, y, rx, ry)) in front.indexed)
      () {
        final (nx, d) = dir == 1 ? (cx + z[i], cx - x) : (2 * cx - x, -z[i]);
        return (
          d,
          (
            nx.clamp(rx + 1.6, w - rx - 1.6).toDouble(),
            max(ry + 1.4, y + (d - z[i]) * .14),
            rx,
            ry
          )
        );
      }()
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final (_, b) in out) b];
}

// ── Gövde ve dal ──

/// [top]..[bot] arası gövde: [mid] ve [half] satırın ortası ile yarı eni.
void trunk(GPx px, int top, int bot, double Function(int y) mid,
    double Function(int y) half, Bark b,
    {List<(int x, int y)> knots = const []}) {
  final (hi, lt, md, dk, dp) = b;
  for (var y = top; y <= bot; y++) {
    final cx = mid(y), hw = half(y);
    final x0 = (cx - hw).round(), x1 = (cx + hw).round();
    for (var x = x0; x <= x1; x++) {
      final u = (x - cx) / max(1, hw);
      var c = u < -.55
          ? lt
          : u < -.3
              ? (y % 4 == 0 ? hi : lt)
              : u > .5
                  ? dp
                  : u > .2
                      ? dk
                      : md;
      // Kabuk yarıkları.
      if (x > x0 && x < x1 && natureHash(x, y ~/ 3) < 12) c = dk;
      px.p(x, y, c);
    }
  }
  for (final (x, y) in knots) {
    px.r(x, y, 2, 3, dp);
    px.p(x - 1, y, lt);
    px.p(x + 1, y + 2, dk);
  }
}

typedef Limb = (double x0, double y0, double x1, double y1);

/// Yukarı kıvrılan ana dallar.
void limbs(GPx px, List<Limb> all, Bark b, {bool snow = false, int thick = 9}) {
  for (final (i, (x0, y0, x1, y1)) in all.indexed) {
    natureBranch(
        px, x0, y0, (x0 + x1 * 1.2) / 2.2, y0 + (y1 - y0) * .35, x1, y1,
        mid: b.$3, light: b.$2, dark: b.$5, thick: i < thick, snowTop: snow);
  }
}

/// Dal uçlarından yelpaze gibi açılan kış dalcıkları (dış hattan sonra).
void limbTwigs(GPx px, List<Limb> all, double cx, Color base, {int len = 6}) {
  final w = px.c.width;
  double fx(double x) => x.clamp(2.0, w - 3.0);
  double fy(double y) => max(3.0, y);
  for (final (i, (x0, y0, x, y)) in all.indexed) {
    final s = x < cx - 1.5
        ? -1
        : x > cx + 1.5
            ? 1
            : (i.isEven ? -1 : 1);
    void twig(double ax, double ay, double bx, double by, bool snow) =>
        natureTwig(px, ax, ay, (ax + fx(bx)) / 2 + s * .8,
            (ay * 1.4 + fy(by)) / 2.4, fx(bx), fy(by),
            base: base, snow: snow);
    twig(x, y, x + s * len * .7, y - len * .8, true);
    twig(x, y, x - s * len * .35, y - len * 1.2, i.isEven);
    final mx = (x0 + x * 2) / 3, my = (y0 + y * 2) / 3;
    twig(mx, my, mx + s * len, my - len * .25, true);
  }
}

// ── Taş ──

typedef Stone = (Color hi, Color lt, Color md, Color dk, Color dp);

/// Köşesi yumuşak taş; [cut] üst köşelerden alınan piksel (sol, sağ).
void boulder(GPx px, int x, int y, int w, int h, Stone s,
    {int cutL = 1, int cutR = 1}) {
  for (var j = 0; j < h; j++) {
    final l = max(0, cutL - j), r = max(0, cutR - j);
    for (var i = l; i < w - r; i++) {
      final u = i / max(1, w - 1), v = j / max(1, h - 1);
      final k = u * .62 + v * .55;
      px.p(
          x + i,
          y + j,
          j == h - 1 && h > 2
              ? s.$5
              : k < .22
                  ? s.$1
                  : k < .45
                      ? s.$2
                      : k < .82
                          ? s.$3
                          : s.$4);
    }
  }
}

/// Ayrı katman: çizilir, koyu hatla çevrilir, üste basılır.
void inkLayer(GPx px, void Function(GPx l) draw, {Color ink = kInk}) {
  final l = GPx(PixelCanvas(px.c.width, px.c.height), px.tint);
  draw(l);
  l.outline(ink);
  px.blit(l, 0, 0);
}
