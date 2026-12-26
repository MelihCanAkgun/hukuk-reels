// Marangoz yapılarının çizimleri (garden_wood.dart → kWoodKinds).
//
// Hepsi aynı malzemeden okunur: kabuğu üstünde duran kütükler, açık renk
// kesit halkaları, ip bağları. Mevsim yaprağa, çiçeğe ve kara; gece fenere
// ve pencereye yansır. Bazı yapıların küçük bir canlandırması vardır:
// [kWoodFrames], [woodFrameAt], [paintWoodFrame].

import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_facing.dart' show facedKind;
import 'garden_px.dart';
import 'garden_time.dart';
import 'garden_wood.dart';

part 'garden_side_buildings_wood.dart';

/// Canlandırması olan yapıların kare sayısı (kare 0 = durağan görünüş).
/// swingBench: sallanır; squirrelHouse: sincap başını çıkarır; dovecote:
/// güvercinler başını oynatır.
const Map<String, int> kWoodFrames = {
  'swingBench': 5,
  'squirrelHouse': 4,
  'dovecote': 3,
};

/// [kind]'ın [time] (saniye) anındaki karesi; [seed] eşyaları birbirinden
/// ayırır. Salıncak yalnız [busy] iken (dokunulunca) geniş sallanır, boşta
/// ara sıra hafifçe kıpırdar. Hareket azaltılmışsa kare 0 kullanılır.
int woodFrameAt(String kind, double time, {int seed = 0, bool busy = false}) {
  final t = time + seed * 3.7;
  switch (kind) {
    case 'swingBench':
      if (busy) return const [0, 1, 2, 1, 0, 3, 4, 3][(t / .16).floor() % 8];
      return const [0, 0, 0, 0, 1, 1, 0, 0, 3, 3, 0, 0][(t / .45).floor() % 12];
    case 'squirrelHouse':
      final p = busy ? 1.2 + t % 1.6 : t % 11;
      if (p < 1.2 || p > 5) return 0;
      if (p < 1.4 || p > 4.8) return 1;
      return (p * 1.6).floor() % 4 == 0 ? 3 : 2;
    case 'dovecote':
      return const [0, 0, 1, 0, 0, 0, 2, 2, 0, 1][(t / .7).floor() % 10];
  }
  return 0;
}

/// [kind] yapısının önden görünüşü (GardenKind.w × h).
PixelCanvas paintWoodBase(String kind, GardenTime t) =>
    paintWoodFrame(kind, 0, t);

/// [kind]'ın [dir] yönündeki [frame] karesi; boyu o yönün durağan
/// görünüşüyle aynıdır (yön 3 = yön 1'in aynası, burada çevrilir).
PixelCanvas paintWoodFrame(String kind, int frame, GardenTime t,
    {int dir = 0}) {
  if (dir != 0) return _woodTurnedFrame(kind, frame, t, dir);
  final k = kWoodKinds[kind]!;
  final px = GPx.size(k.w, k.h, t.soft);
  switch (kind) {
    case 'logBench':
      _logBench(px, t);
    case 'squirrelHouse':
      _squirrelHouse(px, t, frame);
    case 'campTable':
      _campTable(px, t);
    case 'flowerCart':
      _flowerCart(px, t);
    case 'pergola':
      _pergola(px, t);
    case 'swingBench':
      _swingBench(px, t, const [0, 1, 2, -1, -2][frame % 5]);
    case 'dovecote':
      _dovecote(px, t, frame);
    case 'treeHouse':
      _treeHouse(px, t);
  }
  return px.c;
}

// ── Palet ──

const _k = Color(0xFF2E2018);
const _barkHi = Color(0xFFAC7446), _bark = Color(0xFF8A5832);
const _barkDk = Color(0xFF663E24), _barkDp = Color(0xFF4A2B1A);
const _cutHi = Color(0xFFF6D9A2), _cut = Color(0xFFE3B878);
const _cutDk = Color(0xFFBE8A50);
const _plankHi = Color(0xFFE8B983), _plank = Color(0xFFCB9058);
const _plankDk = Color(0xFFA06A3E), _plankDp = Color(0xFF7A4C2C);
const _rope = Color(0xFFE6CF9A), _ropeDk = Color(0xFFB4965C);
const _moss = Color(0xFF7FB04A), _mossDk = Color(0xFF56843A);
const _snow = Color(0xFFF2F7FC), _snowSh = Color(0xFFC4D5E8);
const _red = Color(0xFFD9484A), _redDk = Color(0xFFA02E3A);
const _redHi = Color(0xFFF07A6E);
const _cream = Color(0xFFFFF6E4), _creamDk = Color(0xFFE2D0B4);
const _dark = Color(0xFF2A1A12);
const _iron = Color(0xFF55596A), _ironHi = Color(0xFF8A90A2);
const _lit = Color(0xFFFFE08A), _litHi = Color(0xFFFFF6C8);
const _glass = Color(0xFF9CD0E4), _glassHi = Color(0xFFDDF4FA);
const _shHi = Color(0xFFD9785A), _sh = Color(0xFFB85540);
const _shDk = Color(0xFF8C3A30), _shDp = Color(0xFF662822);

/// Mevsim yaprağı: ışık, açık, orta, koyu, dip.
List<Color> _leaf(GardenTime t) => switch (t.season) {
      GardenSeason.spring => const [
          Color(0xFFB4EE72),
          Color(0xFF86D852),
          Color(0xFF5CB544),
          Color(0xFF3E8E3A),
          Color(0xFF2A6630)
        ],
      GardenSeason.summer => const [
          Color(0xFF8CCF5A),
          Color(0xFF5FAE48),
          Color(0xFF3F8C40),
          Color(0xFF2B6A38),
          Color(0xFF1D4A2C)
        ],
      GardenSeason.autumn => const [
          Color(0xFFFFCB55),
          Color(0xFFF09A34),
          Color(0xFFD4702A),
          Color(0xFFA84822),
          Color(0xFF76301C)
        ],
      GardenSeason.winter => const [
          Color(0xFF7FA886),
          Color(0xFF557F62),
          Color(0xFF3C6650),
          Color(0xFF2A4C3E),
          Color(0xFF1C362E)
        ],
    };

/// Mevsim çiçekleri.
List<Color> _blooms(GardenTime t) => switch (t.season) {
      GardenSeason.spring => const [
          Color(0xFFFF8FB4),
          Color(0xFFFFE066),
          Color(0xFFE05A72),
          Color(0xFFFFFFFF)
        ],
      GardenSeason.summer => const [
          Color(0xFFFF6E8C),
          Color(0xFFFFC83A),
          Color(0xFF9C7AE8),
          Color(0xFFFFFFFF)
        ],
      GardenSeason.autumn => const [
          Color(0xFFF08A2C),
          Color(0xFFFFCB45),
          Color(0xFFC64A3A),
          Color(0xFFFFE9C0)
        ],
      GardenSeason.winter => const [
          Color(0xFFD8323C),
          Color(0xFFD8323C),
          Color(0xFFB82838),
          Color(0xFFFFFFFF)
        ],
    };

// ── Ortak parçalar ──

/// Yatay kütük; solunda (ve [both] ise sağında) kesit halkası.
void _logH(GPx p, int x, int y, int w, int h, {bool both = false}) {
  p.r(x, y, w, h, _bark);
  p.r(x, y, w, 1, _barkHi);
  p.r(x, y + h - 1, w, 1, h > 2 ? _barkDp : _barkDk);
  if (h > 3) p.r(x, y + h - 2, w, 1, _barkDk);
  for (var i = x + 5; i < x + w - 3; i += 6) {
    p.r(i, y + 1 + (i ~/ 6) % max(1, h - 2), 2, 1, _barkDk);
  }
  void ring(int rx) {
    p.r(rx, y, 2, h, _cut);
    p.r(rx, y, 2, 1, _cutHi);
    if (h > 2) p.p(rx + 1, y + h ~/ 2, _cutDk);
  }

  ring(x);
  if (both) ring(x + w - 2);
}

/// Dik kütük direk: solu ışıklı, sağı gölgeli.
void _post(GPx p, int x, int y, int w, int h) {
  p.r(x, y, w, h, _bark);
  p.r(x, y, 1, h, _barkHi);
  if (w > 1) p.r(x + w - 1, y, 1, h, _barkDk);
  if (w > 2) {
    for (var i = y + 3; i < y + h - 1; i += 5) {
      p.p(x + 1, i, _barkDk);
    }
  }
}

/// Dikey tahtalı duvar.
void _planks(GPx p, int x, int y, int w, int h, {int step = 4}) {
  p.r(x, y, w, h, _plank);
  p.r(x, y, 1, h, _plankHi);
  for (var i = x + step; i < x + w; i += step) {
    p.r(i, y, 1, h, _plankDk);
    if (i + 1 < x + w) p.r(i + 1, y, 1, h - 2, _plankHi);
  }
  p.r(x + w - 1, y, 1, h, _plankDp);
  p.r(x, y + h - 1, w, 1, _plankDk);
}

/// Yaprak öbeği: sol üstten ışık alan yuvarlak küme.
void _clump(GPx p, double cx, double cy, double rx, double ry, List<Color> c) {
  p.ellipse(cx, cy, rx, ry, c[4]);
  p.ellipse(cx - .4, cy - .8, rx - .5, ry - .7, c[3]);
  p.ellipse(cx - .8, cy - 1.3, rx - 1.2, ry - 1.5, c[2]);
  if (rx > 3) {
    p.ellipse(cx - rx * .25, cy - ry * .38, rx * .55, ry * .42, c[1]);
    p.r((cx - rx * .5).round(), (cy - ry * .62).round(), max(1, rx ~/ 3), 1,
        c[0]);
  }
  if (rx < 5) return;
  // Yaprak dokusu: ışıkta açık, gölgede koyu küçük kertikler ve pürüzlü kenar.
  for (var i = 0; i < 22; i++) {
    final a = i * 2.4, d = .25 + (i * 7 % 11) / 14;
    final x = (cx + cos(a) * rx * d).floor(),
        y = (cy + sin(a) * ry * d).floor();
    final light = cos(a) + sin(a) * 1.4 < .2;
    if (d > .95) {
      p.r(x, y, 2, 2, light ? c[2] : c[4]);
    } else if (light) {
      p.r(x, y, 2, 1, d < .7 ? c[0] : c[1]);
      p.p(x + 1, y + 1, c[3]);
    } else {
      p.r(x, y, 2, 1, i.isEven ? c[3] : c[4]);
      p.p(x, y - 1, c[1]);
    }
  }
}

/// Kış: [x0]..[x1] sütunlarının en üst dolu pikseline kar yatırır.
void _snowTop(GPx p, GardenTime t, int x0, int x1, {int y0 = 0, int y1 = 999}) {
  if (!t.winter) return;
  final h = min(y1, p.c.height - 1);
  for (var x = x0; x <= x1; x++) {
    for (var y = y0; y <= h; y++) {
      if (p.c.pixel(x, y).a == 0) continue;
      p.p(x, y, _snow);
      if ((x + 1) % 5 < 3 && y < h && p.c.pixel(x, y + 1).a > 0) {
        p.p(x, y + 1, (x + 1) % 5 == 2 ? _snowSh : _snow);
      }
      break;
    }
  }
}

/// Ayak dibindeki ot (kışın kar) tutamları; dış hattan sonra konur.
void _tuft(GPx p, GardenTime t, int x, int y) {
  final c = _leaf(t);
  if (t.winter) {
    p.r(x, y, 3, 1, _snow);
    return;
  }
  p.r(x, y, 3, 1, c[2]);
  p.p(x, y - 1, c[1]);
  p.p(x + 2, y - 1, c[3]);
}

/// Küçük fener; gece camı ve çevresi yanar.
void _lantern(GPx p, GardenTime t, int x, int y) {
  p.r(x, y, 3, 1, _iron);
  p.p(x + 1, y - 1, _ironHi);
  if (t.dark) {
    p.lit(x, y + 1, 3, 2, _lit);
    p.lit(x + 1, y + 1, 1, 2, _litHi);
  } else {
    p.r(x, y + 1, 3, 2, const Color(0xFFEBD9A0));
  }
  p.r(x, y + 3, 3, 1, _iron);
}

void _flower(GPx p, int x, int y, Color c) {
  p.r(x, y, 2, 2, c);
  p.p(x, y, Color.lerp(c, const Color(0xFFFFFFFF), .45)!);
}

// ── Yapılar ──

/// Kütük bank (24×13): yarılmış kütük oturak, dal sırtlık.
void _logBench(GPx p, GardenTime t) {
  _post(p, 4, 1, 2, 6);
  _post(p, 18, 1, 2, 6);
  _logH(p, 2, 2, 20, 2);
  // Oturak: üstü düz yarılmış, açık renk.
  p.r(1, 6, 22, 1, _cutHi);
  p.r(1, 7, 22, 1, _cut);
  p.r(6, 7, 5, 1, _cutDk);
  p.r(14, 7, 4, 1, _cutDk);
  p.r(1, 8, 22, 1, _bark);
  p.r(2, 9, 20, 1, _barkDk);
  // Kütük ayaklar.
  for (final x in const [4, 16]) {
    _post(p, x, 9, 4, 3);
    p.r(x, 9, 4, 1, _barkDp);
  }
  if (!t.winter) {
    p.r(19, 6, 3, 1, _moss);
    p.r(20, 7, 2, 1, _mossDk);
    p.r(12, 2, 3, 1, _moss);
  }
  _snowTop(p, t, 2, 21);
  p.outline(_k);
  if (!t.winter) {
    // Dibinde kırmızı şapkalı mantar.
    p.r(10, 10, 3, 1, _red);
    p.p(11, 10, _cream);
    p.p(11, 11, _creamDk);
  }
  _tuft(p, t, 21, 11);
  _tuft(p, t, 1, 11);
}

/// Sincap yuvası (14×28): direkte küçük kulübe. [frame] 1..3: sincap.
void _squirrelHouse(GPx p, GardenTime t, int frame) {
  _post(p, 6, 17, 3, 10);
  p.line(4, 19, 5, 20, _barkDk);
  p.line(10, 19, 9, 20, _barkDk);
  _logH(p, 1, 16, 12, 2);
  _planks(p, 2, 8, 10, 8, step: 3);
  // Beşik çatı: iki kabuk levha.
  for (var i = 0; i < 6; i++) {
    final half = 1 + i;
    p.r(7 - half, 2 + i, half * 2, 1, i.isEven ? _sh : _shDk);
    p.r(7 - half, 2 + i, half, 1, i.isEven ? _shHi : _sh);
  }
  p.r(1, 8, 12, 1, _shDp);
  // Yuvarlak giriş.
  p.ellipse(7, 12, 2.6, 2.6, _plankDp);
  p.ellipse(7, 12, 2, 2, _dark);
  if (frame > 0) {
    const fur = Color(0xFFC8703A), furHi = Color(0xFFE79A5C);
    final y = frame == 1 ? 12 : 11;
    p.r(6, y, 3, frame == 1 ? 2 : 3, fur);
    p.p(6, y, furHi);
    if (frame > 1) {
      p.p(6, y - 1, fur);
      p.p(8, y - 1, fur);
      p.p(6, y + 1, _dark);
      p.p(8, y + 1, _dark);
      p.p(7, y + 2, _cream);
      if (frame == 3) p.p(7, y + 3, _cutDk); // fındık kemirir
    } else {
      p.p(6, y + 1, _dark);
      p.p(8, y + 1, _dark);
    }
  }
  _snowTop(p, t, 1, 12, y1: 8);
  p.outline(_k);
  // Tünek ve palamutlar.
  p.r(6, 15, 2, 1, _cutHi);
  for (final x in const [2, 10]) {
    p.r(x, 15, 2, 1, _cut);
    p.p(x, 14, _barkDk);
  }
  _tuft(p, t, 3, 26);
  _tuft(p, t, 9, 26);
}

/// Kır masası (32×18): iki yanında oturaklı kütük masa, örtü, sepet, testi.
void _campTable(GPx p, GardenTime t) {
  // Arka oturak.
  p.r(3, 8, 26, 1, _plankDk);
  // Çapraz ayaklar.
  for (final (a, b) in const [(9, 5), (22, 26)]) {
    p.line(a, 8, b, 16, _barkDk);
    p.line(a + 1, 8, b + 1, 16, _bark);
  }
  // Masa üstü.
  p.r(2, 5, 28, 1, _plankHi);
  p.r(2, 6, 28, 1, _plank);
  p.r(2, 7, 28, 1, _plankDp);
  for (var x = 8; x < 30; x += 7) {
    p.p(x, 6, _plankDk);
  }
  // Kareli örtü ortadan sarkar.
  for (var y = 5; y < 10; y++) {
    for (var x = 11; x < 21; x++) {
      final on = (x ~/ 2 + y ~/ 2).isEven;
      if (y == 9 && x.isOdd) continue;
      p.p(x, y, on ? (y > 7 ? _redDk : _red) : (y > 7 ? _creamDk : _cream));
    }
  }
  // Ön oturak.
  p.r(1, 12, 30, 1, _cutHi);
  p.r(1, 13, 30, 1, _plank);
  p.r(1, 14, 30, 1, _plankDp);
  for (final x in const [5, 14, 23]) {
    p.r(x, 13, 3, 1, _plankDk);
  }
  // Sepet, somun ve testi.
  p.r(5, 3, 5, 2, _cutDk);
  p.r(5, 3, 5, 1, _cut);
  p.p(6, 2, _red);
  p.p(8, 2, t.winter ? _red : _moss);
  p.r(14, 3, 5, 2, const Color(0xFFD9924C));
  p.r(15, 3, 3, 1, const Color(0xFFF2BC74));
  p.r(23, 2, 3, 3, const Color(0xFF6FA8C8));
  p.p(23, 2, const Color(0xFFB4DCEC));
  p.p(26, 3, const Color(0xFF4C84A8));
  _snowTop(p, t, 2, 4);
  _snowTop(p, t, 27, 29);
  if (t.winter) {
    for (final (x, w) in const [(1, 6), (11, 7), (24, 7)]) {
      p.r(x, 12, w, 1, _snow);
    }
  }
  p.outline(_k);
  _tuft(p, t, 1, 16);
  _tuft(p, t, 28, 16);
}

void _wheel(GPx p, double cx, double cy, double r) {
  p.ellipse(cx, cy, r, r, _barkDp);
  p.ellipse(cx, cy, r - 1, r - 1, _plankDk);
  final x = cx.floor(), y = cy.floor(), q = (r - 1).floor();
  p.r(x - q + 1, y, q * 2 - 1, 1, _cutHi);
  p.r(x, y - q + 1, 1, q * 2 - 1, _cutHi);
  p.p(x, y, _iron);
}

/// Çiçek arabası (28×22): iki tekerlekli el arabası, tepesi mevsim çiçeği.
void _flowerCart(GPx p, GardenTime t) {
  final l = _leaf(t), b = _blooms(t);
  // Çiçek yığını.
  _clump(p, 7, 8, 4.5, 4, l);
  _clump(p, 18.5, 8, 4.5, 4, l);
  _clump(p, 13, 6.5, 6, 5, l);
  // Kasa.
  p.r(3, 10, 20, 5, _plank);
  p.r(3, 10, 20, 1, _plankHi);
  p.r(3, 12, 20, 1, _plankDk);
  p.r(3, 14, 20, 1, _plankDp);
  p.r(3, 10, 2, 5, _bark);
  p.r(21, 10, 2, 5, _barkDk);
  p.p(9, 11, _iron);
  p.p(16, 11, _iron);
  // Kol ve destek ayağı.
  p.line(23, 11, 26, 9, _bark);
  p.line(23, 12, 26, 10, _barkDk);
  p.r(20, 15, 2, 5, _barkDk);
  _wheel(p, 9, 16, 4.6);
  // Çiçekler.
  if (t.winter) {
    for (final (x, y) in const [(5, 7), (9, 5), (13, 4), (17, 6), (20, 8)]) {
      p.r(x, y, 2, 1, _snow);
    }
    for (final (x, y) in const [(7, 7), (12, 6), (15, 8), (19, 6), (10, 8)]) {
      p.p(x, y, b[0]);
      p.p(x + 1, y + 1, b[2]);
    }
  } else {
    const at = [
      (4, 6), (7, 8), (8, 4), (11, 2), (11, 6), //
      (14, 4), (15, 8), (17, 5), (20, 7), (17, 2)
    ];
    for (var i = 0; i < at.length; i++) {
      _flower(p, at[i].$1, at[i].$2, b[i % b.length]);
    }
  }
  p.outline(_k);
  // Kasadan sarkan yapraklar.
  for (final (x, h) in const [(6, 2), (13, 3), (18, 2)]) {
    p.r(x, 10, 1, h, l[1]);
    p.p(x + 1, 10, l[2]);
  }
  if (t.winter) p.r(4, 10, 2, 1, _snow);
  _tuft(p, t, 23, 20);
}

/// Asma çardağı (40×38): dört direk, kirişler, mevsim asması, altında bank.
void _pergola(GPx p, GardenTime t) {
  final l = _leaf(t), b = _blooms(t);
  // Arka direkler ve arka kiriş.
  _post(p, 10, 12, 2, 20);
  _post(p, 28, 12, 2, 20);
  p.r(8, 12, 24, 1, _barkDk);
  // Taş döşeme.
  for (var x = 6; x < 34; x += 5) {
    p.r(x, 35, 4, 2,
        x.isEven ? const Color(0xFFB9B2A6) : const Color(0xFFA59E94));
    p.r(x, 35, 4, 1, const Color(0xFFD4CEC2));
  }
  // Kütük oturak ve minderler.
  p.r(13, 25, 14, 3, _barkDk);
  _logH(p, 11, 28, 18, 3, both: true);
  p.r(13, 31, 2, 4, _barkDk);
  p.r(25, 31, 2, 4, _barkDk);
  p.r(14, 26, 5, 2, _red);
  p.r(14, 26, 4, 1, _redHi);
  p.r(21, 26, 5, 2, _cream);
  p.r(21, 27, 5, 1, _creamDk);
  // Ön direkler, çapraz destekler.
  _post(p, 4, 11, 3, 26);
  _post(p, 33, 11, 3, 26);
  p.line(7, 16, 11, 12, _barkDk);
  p.line(32, 16, 28, 12, _barkDk);
  // Mertek uçları ve ön kiriş.
  for (var x = 4; x < 36; x += 6) {
    p.r(x, 4, 2, 6, _bark);
    p.r(x, 4, 2, 1, _cutHi);
    p.r(x + 1, 5, 1, 5, _barkDk);
  }
  _logH(p, 1, 9, 38, 3, both: true);
  // Asma.
  if (t.winter) {
    // Çıplak sarmaşık, kirişlerde kar.
    p.line(5, 30, 6, 20, _barkDp);
    p.line(6, 20, 4, 13, _barkDp);
    p.line(34, 28, 33, 18, _barkDp);
    for (final (x, w) in const [(1, 9), (12, 11), (25, 14)]) {
      p.r(x, 8, w, 1, _snow);
      p.r(x + 1, 9, w - 3, 1, _snowSh);
    }
    for (var x = 4; x < 36; x += 6) {
      p.r(x, 3, 2, 1, _snow);
    }
  } else {
    for (final (x, y, rx, ry) in const [
      (4.5, 7.0, 4.0, 3.5), (12.0, 5.5, 5.0, 4.0), (20.5, 5.0, 5.5, 4.0), //
      (29.0, 5.5, 5.0, 4.0), (35.5, 7.5, 4.0, 3.5),
      (4.0, 14.0, 2.5, 3.0), (35.5, 15.0, 2.5, 3.5), (5.0, 20.0, 2.0, 2.5),
    ]) {
      _clump(p, x, y, rx, ry, l);
    }
    // Sarkan salkımlar: ilkyazda mor çiçek, sonra üzüm.
    final spring = t.season == GardenSeason.spring;
    final a = spring ? const Color(0xFFCDA6F2) : const Color(0xFF8C5AB8);
    final d = spring ? const Color(0xFF9C78D8) : const Color(0xFF5E3A8C);
    for (final (x, y) in const [(9, 11), (16, 10), (23, 11), (30, 10)]) {
      p.r(x, y, 3, 2, a);
      p.p(x, y, spring ? _cream : const Color(0xFFB88AE0));
      p.r(x, y + 2, 2, 1, d);
      p.p(x + 1, y + 3, d);
    }
    for (final (x, y) in const [(6, 6), (14, 3), (26, 4), (34, 6)]) {
      p.p(x, y, b[1]);
    }
  }
  p.outline(_k);
  // Kirişten sarkan fener.
  p.r(20, 12, 1, 3, _iron);
  _lantern(p, t, 19, 16);
  if (t.dark) p.c.glow(20.5, 20, 15, 13, _lit, .3);
  if (t.christmas) {
    const bulbs = [Color(0xFFFF5A5A), Color(0xFFFFD24A), Color(0xFF6BD67A)];
    for (var i = 0; i < 8; i++) {
      final x = 4 + i * 4, y = 12 + (i.isEven ? 0 : 1);
      (t.dark ? p.lit : p.r)(x, y, 1, 1, bulbs[i % 3]);
    }
  }
  _tuft(p, t, 1, 37);
  _tuft(p, t, 36, 37);
}

/// Çifte salıncak (34×32): A ayaklı kütük iskele, iki kişilik asılı bank.
/// [dx] oturağın yatay kayması.
void _swingBench(GPx p, GardenTime t, int dx) {
  // Arka ayaklar.
  p.line(6, 5, 9, 29, _barkDp);
  p.line(27, 5, 24, 29, _barkDp);
  // Halatlar: üstte sabit, altta oturakla kayar.
  for (final x in const [10, 23]) {
    p.line(x, 6, x + dx, 17, _rope);
    p.line(x + 1, 6, x + 1 + dx, 17, _ropeDk);
  }
  final s = dx, up = dx.abs() == 2 ? 1 : 0;
  // Sırtlık: kalp oymalı tahtalar.
  p.r(8 + s, 14 - up, 18, 6, _plank);
  p.r(8 + s, 14 - up, 18, 1, _plankHi);
  p.r(8 + s, 17 - up, 18, 1, _plankDk);
  p.r(8 + s, 14 - up, 1, 6, _plankHi);
  p.r(25 + s, 14 - up, 1, 6, _plankDp);
  p.r(15 + s, 15 - up, 2, 1, _dark);
  p.r(18 + s, 15 - up, 2, 1, _dark);
  p.r(15 + s, 16 - up, 5, 1, _dark);
  p.r(16 + s, 17 - up, 3, 1, _dark);
  p.p(17 + s, 18 - up, _dark);
  // Minderler ve oturak.
  p.r(9 + s, 20 - up, 8, 2, _red);
  p.r(9 + s, 20 - up, 7, 1, _redHi);
  p.r(17 + s, 20 - up, 8, 2, const Color(0xFF5C9ED0));
  p.r(17 + s, 20 - up, 7, 1, const Color(0xFF9CD0EE));
  p.r(7 + s, 22 - up, 20, 1, _cutHi);
  p.r(7 + s, 23 - up, 20, 1, _plank);
  p.r(7 + s, 24 - up, 20, 1, _plankDp);
  p.r(7 + s, 18 - up, 2, 4, _bark);
  p.r(25 + s, 18 - up, 2, 4, _barkDk);
  // Ön ayaklar.
  for (final (a, b) in const [(5, 2), (27, 30)]) {
    p.line(a, 5, b, 30, _barkHi);
    p.line(a + 1, 5, b + 1, 30, _bark);
  }
  _logH(p, 2, 3, 30, 3, both: true);
  // İp bağları.
  for (final x in const [5, 27]) {
    p.r(x, 3, 2, 3, _rope);
    p.r(x, 4, 2, 1, _ropeDk);
  }
  if (!t.winter) {
    final l = _leaf(t), b = _blooms(t);
    for (final (x, w) in const [(9, 5), (18, 4)]) {
      p.r(x, 2, w, 1, l[1]);
      p.r(x + 1, 3, w - 1, 1, l[2]);
      p.p(x + 1, 4, l[3]);
      p.p(x + w - 2, 2, b[0]);
    }
  }
  _snowTop(p, t, 2, 31, y1: 5);
  if (t.winter) p.r(9 + s, 13 - up, 15, 1, _snow);
  p.outline(_k);
  _tuft(p, t, 0, 30);
  _tuft(p, t, 31, 30);
}

/// Güvercinlik (22×44): direk üstünde konik çatılı kule.
void _dovecote(GPx p, GardenTime t, int frame) {
  _post(p, 9, 27, 4, 15);
  p.line(5, 28, 8, 32, _barkDk);
  p.line(16, 28, 13, 32, _barkDk);
  p.r(7, 41, 8, 2, _barkDk);
  p.r(7, 41, 8, 1, _bark);
  // Gövde: uçuk mavi boyalı tahta, üç yüzlü (beyaz kuşlar önünde seçilir).
  p.r(4, 13, 14, 13, const Color(0xFF8FBCCB));
  p.r(4, 13, 3, 13, const Color(0xFFA6CEDA));
  p.r(14, 13, 4, 13, const Color(0xFF6A97AA));
  p.r(7, 13, 1, 13, const Color(0xFF6A97AA));
  p.r(13, 13, 1, 13, const Color(0xFF55808F));
  // Kemerli gözler ve tünekler.
  void hole(int x, int y) {
    p.r(x, y + 1, 3, 3, _dark);
    p.p(x + 1, y, _dark);
    p.r(x - 1, y + 4, 5, 1, _plank);
  }

  hole(9, 14);
  hole(9, 20);
  p.r(5, 17, 1, 3, _dark);
  p.r(15, 17, 2, 3, const Color(0xFF3A261A));
  p.r(2, 19 + 7, 18, 2, _plankDk);
  p.r(2, 26, 18, 1, _plankHi);
  // Konik ahşap kiremit çatı.
  for (var i = 0; i < 10; i++) {
    final half = 1 + i;
    final y = 3 + i;
    p.r(11 - half, y, half * 2, 1, i % 3 == 2 ? _shDk : _sh);
    p.r(11 - half, y, max(1, half * 2 ~/ 3), 1, i % 3 == 2 ? _sh : _shHi);
    p.r(11 + half - max(1, half ~/ 2), y, max(1, half ~/ 2), 1, _shDk);
  }
  p.r(1, 13, 20, 1, _shDp);
  p.r(10, 1, 2, 2, _cutHi);
  _snowTop(p, t, 1, 20, y1: 13);
  // Güvercinler: biri tünekte, biri çatının sağ yamacında.
  void dove(int x, int y, {bool left = false, bool peck = false}) {
    void d(int dx, int dy, int w, Color c) =>
        p.r(left ? x + 6 - dx - w : x + dx, y + dy, w, 1, c);
    const w = Color(0xFFFFFFFF), sh = Color(0xFFBECADF);
    final hy = peck ? 1 : 0;
    d(1, 1, 4, w);
    d(0, 2, 4, w);
    d(1, 2, 2, sh); // kanat
    d(1, 3, 3, sh);
    d(3, hy, 2, w);
    d(4, hy, 1, _dark);
    d(5, hy, 1, const Color(0xFFF0A040));
  }

  dove(1, 22, left: true, peck: frame == 1);
  dove(14, 5, peck: frame == 2);
  if (frame != 2) {
    // Yuvada uyuklayan.
    p.r(9, 16, 3, 2, const Color(0xFFE6ECF6));
    p.p(frame == 1 ? 9 : 11, 16, _dark);
  }
  p.outline(_k);
  _tuft(p, t, 4, 42);
  _tuft(p, t, 15, 42);
}

void _attic(GPx p, GardenTime t) {
  p.r(25, 19, 4, 5, _shDp);
  p.r(24, 20, 6, 3, _shDp);
  (t.dark ? p.lit : p.r)(25, 20, 4, 3, t.dark ? _lit : _glass);
  (t.dark ? p.lit : p.r)(25, 20, 2, 1, t.dark ? _litHi : _glassHi);
  p.r(27, 20, 1, 3, _shDp);
}

/// Ağaç evin dalları ve tacı; [flip] arkadan bakışta sağı sola geçirir (ışık
/// yine soldan gelir).
void _treeTop(GPx p, GardenTime t, List<Color> l, {bool flip = false}) {
  int m(int x) => flip ? 55 - x : x;
  // Arka dallar ve taç.
  void branch(int x0, int y0, int x1, int y1, int w) {
    for (var i = 0; i < w; i++) {
      p.line(m(x0) + i, y0, m(x1) + (i * .6).round(), y1,
          i == 0 ? _barkHi : (i == w - 1 ? _barkDk : _bark));
    }
  }

  branch(24, 40, 6, 20, 4);
  branch(29, 40, 47, 18, 4);
  branch(26, 40, 17, 6, 3);
  branch(28, 40, 37, 5, 3);
  branch(27, 40, 27, 3, 3);
  if (t.winter) {
    for (final (a, b, c, d) in const [
      (12, 26, 3, 26), (9, 23, 9, 12), (43, 25, 52, 25), (46, 19, 45, 9), //
      (18, 10, 12, 4), (36, 9, 43, 3), (6, 20, 2, 16), (48, 18, 53, 13),
      (28, 8, 32, 2), (20, 18, 13, 14), (35, 14, 41, 11),
    ]) {
      p.line(m(a), b, m(c), d, _bark);
      p.line(m(a), b - 1, m(c), d - 1, _snow);
    }
  } else {
    for (final (x, y, rx, ry) in const [
      (28.0, 9.0, 12.0, 8.0), (14.0, 14.0, 10.5, 8.5), (42.0, 13.5, 10.5, 8.5),
      (8.5, 25.0, 7.5, 7.5), (47.5, 25.0, 7.5, 7.5), (20.0, 8.0, 8.0, 6.5), //
      (36.0, 7.5, 8.0, 6.0), (10.0, 33.0, 6.0, 4.5), (46.5, 33.5, 6.0, 4.5),
      (28.0, 17.0, 12.0, 7.0),
    ]) {
      _clump(p, flip ? 56 - x : x, y, rx, ry, l);
    }
  }
}

void _treeTrunk(GPx p) {
  // Gövde ve kökler.
  for (var y = 40; y < 67; y++) {
    final f = y > 60 ? (y - 60) : 0;
    final x0 = 21 - f, x1 = 35 + f;
    p.r(x0, y, x1 - x0, 1, _bark);
    p.r(x0, y, 3, 1, _barkHi);
    p.r(x1 - 4, y, 4, 1, _barkDk);
    p.p(x1 - 1, y, _barkDp);
  }
  for (final (x, y, h) in const [
    (25, 48, 5), (29, 53, 6), (26, 60, 4), (32, 47, 4), (30, 62, 4) //
  ]) {
    p.r(x, y, 1, h, _barkDk);
  }
}

void _treeDeck(GPx p) {
  // Taban: kirişler, payandalar, korkuluk.
  p.line(14, 46, 21, 54, _barkDk);
  p.line(15, 46, 22, 54, _bark);
  p.line(42, 46, 35, 54, _barkDk);
  p.line(41, 46, 34, 54, _barkDp);
  _logH(p, 8, 43, 41, 3, both: true);
  p.r(9, 42, 39, 1, _cutHi);
}

/// Ağaç ev (56×68): koca gövdenin üstünde kulübe, merdiven, fener, bayrak.
void _treeHouse(GPx p, GardenTime t) {
  final l = _leaf(t);
  _treeTop(p, t, l);
  _treeTrunk(p);
  // Kovuk.
  p.ellipse(29, 57, 2.4, 2.9, _barkDp);
  p.ellipse(29, 57.3, 1.5, 2, _dark);
  _treeDeck(p);
  // Kulübe.
  _planks(p, 14, 25, 26, 17);
  p.r(14, 25, 26, 1, _plankDp);
  // Kapı.
  p.r(17, 31, 7, 11, _barkDp);
  p.r(18, 32, 5, 10, _bark);
  p.r(18, 32, 1, 10, _barkHi);
  p.r(20, 32, 1, 10, _barkDk);
  p.p(22, 37, const Color(0xFFFFD24A));
  // Pencere: gece ışıklı.
  p.r(28, 30, 9, 8, _barkDp);
  p.r(28, 38, 9, 1, _cutHi);
  if (t.dark) {
    p.lit(29, 31, 7, 6, _lit);
    p.lit(30, 32, 3, 2, _litHi);
  } else {
    p.r(29, 31, 7, 6, _glass);
    p.r(29, 31, 3, 2, _glassHi);
  }
  p.r(32, 31, 1, 6, _barkDk);
  p.r(29, 34, 7, 1, _barkDk);
  // Perde uçları.
  p.p(29, 31, _red);
  p.p(35, 31, _red);
  p.p(29, 32, _red);
  p.p(35, 32, _red);
  // Beşik çatı.
  for (var i = 0; i < 12; i++) {
    final half = 3 + i * 14 ~/ 11, y = 14 + i;
    final x0 = 27 - half, w = half * 2;
    p.r(x0, y, w, 1, i.isOdd ? _shDk : _sh);
    p.r(x0, y, w * 2 ~/ 5, 1, i.isOdd ? _sh : _shHi);
    for (var x = x0 + 2 + (i ~/ 2 % 2) * 2; x < x0 + w - 1; x += 4) {
      if (i.isEven) p.p(x, y, _shDk);
    }
    p.p(x0, y, _shDp);
    p.p(x0 + w - 1, y, _shDp);
  }
  p.r(10, 26, 34, 1, _shDp);
  p.r(24, 13, 6, 1, _shDp);
  // Çatı arası yuvarlak cam.
  _attic(p, t);
  // Bayrak.
  p.r(38, 9, 1, 10, _cutHi);
  p.r(39, 9, 6, 2, _red);
  p.r(39, 11, 4, 1, _redDk);
  p.r(39, 9, 3, 1, _redHi);
  // Merdiven.
  for (final x in const [11, 17]) {
    p.r(x, 44, 1, 23, _rope);
  }
  for (var y = 47; y < 66; y += 3) {
    p.r(11, y, 7, 1, _cutHi);
    p.r(11, y + 1, 7, 1, _plankDk);
  }
  // Korkuluk direkleri ve ip.
  for (final x in const [9, 12, 43, 47]) {
    p.r(x, 37, 1, 5, _bark);
  }
  p.r(9, 38, 4, 1, _rope);
  p.r(43, 38, 5, 1, _rope);
  if (t.winter) {
    for (var i = 0; i < 8; i++) {
      final half = 2 + i * 14 ~/ 11;
      for (var x = 27 - half; x < 27 + half; x++) {
        // Alt kenarı dalgalı kar örtüsü; sağ yamaç gölgede.
        if (i > 5 + (x ~/ 3) % 3) continue;
        p.p(x, 14 + i, x > 27 + half * .4 ? _snowSh : _snow);
      }
    }
    p.r(24, 13, 6, 1, _snow);
    _attic(p, t);
    p.r(28, 38, 9, 1, _snow);
    for (final (x, w) in const [(9, 5), (25, 3), (40, 8)]) {
      p.r(x, 42, w, 1, _snow);
    }
  } else {
    // Pencere önü çiçekliği.
    final b = _blooms(t);
    p.r(28, 38, 9, 1, l[2]);
    for (var i = 0; i < 4; i++) {
      p.p(28 + i * 2 + 1, 37 + i % 2, b[i]);
    }
  }
  p.outline(_k);
  // Tabandan sarkan fener ve kova.
  p.r(45, 46, 1, 3, _iron);
  _lantern(p, t, 44, 50);
  if (t.dark) {
    p.c.glow(45.5, 52, 9, 9, _lit, .35);
    p.c.glow(32, 36, 13, 9, _lit, .22);
  }
  _tuft(p, t, 13, 66);
  _tuft(p, t, 41, 66);
  if (!t.winter) {
    p.r(37, 64, 3, 1, _red);
    p.p(38, 65, _cream);
  }
}
