// Ambar: taş temelli, koyu tahta duvarlı, bordo kiremitli köy ambarı. Alınlığı
// bize bakar; 2. seviyeden itibaren çatı kırmalıdır. Yanda uzun duvarı,
// arkada kapısız alınlığı görünür.

import 'dart:math' as math;

import '../kit.dart';
import 'homes_parts.dart';

/// Tuval ve ayak: eski çizimin kutusuyla aynı.
const barnBox = (w: 58, h: 60, ax: 29, ay: 59);

/// Seviyenin ölçüsü. [roof] sol yarının dış çizgisidir: saçak ucundan
/// tepeye; sağ yarı aynasıdır. [wl], [wr] duvarın kenarları, [base] temelin
/// üst satırı.
typedef _Shape = ({
  List<(int, int)> roof,
  int band,
  int wl,
  int wr,
  int base,
});

const List<_Shape> _shapes = [
  (roof: [(5, 34), (29, 17)], band: 5, wl: 9, wr: 49, base: 56),
  (roof: [(5, 36), (10, 22), (29, 12)], band: 6, wl: 8, wr: 50, base: 55),
  (roof: [(2, 36), (8, 19), (29, 7)], band: 7, wl: 6, wr: 52, base: 54),
  (roof: [(1, 36), (7, 20), (29, 9)], band: 7, wl: 5, wr: 53, base: 54),
  (
    roof: [(0, 37), (5, 32), (9, 21), (29, 10)],
    band: 7,
    wl: 4,
    wr: 54,
    base: 54
  ),
];

Art barnArt(int level, int dir, S s) {
  final a = Art(barnBox.w, barnBox.h);
  final lv = level.clamp(1, 5);
  switch (dir) {
    case 1:
      _side(a, lv, s);
    case 2:
      _back(a, lv, s);
    default:
      _front(a, lv, s);
  }
  return a;
}

// ── Ortak parçalar ──

/// Dikey tahta duvarın [x] sütunundaki tonu.
Tone _plank(int x, int wl, int wr, {bool old = false}) {
  final i = (x - wl) % 4;
  final dim = x > wr - 8;
  if (i == 3) return dim ? Tone.wood0 : Tone.wood1;
  if (dim) return Tone.wood1;
  if (i == 0 && x < wl + 12) return Tone.wood3;
  // Eski tahta: kimi güneşten ağarmış, kimi kararmış.
  if (old) {
    final k = hash2((x - wl) ~/ 4, 3, 11);
    if (k > .72) return Tone.wood3;
    if (k < .2) return Tone.wood1;
  }
  return Tone.wood2;
}

List<(int, int)> _outline(_Shape m) => [
      ...m.roof,
      for (final (x, y) in m.roof.reversed.skip(1)) (barnBox.w - x, y),
    ];

/// Çatı çizgisinin [x] sütunundaki en üst satırı.
double _topAt(List<(int, int)> line, double x) {
  for (var i = 1; i < line.length; i++) {
    final (x0, y0) = line[i - 1];
    final (x1, y1) = line[i];
    if (x >= x0 && x <= x1) return y0 + (y1 - y0) * (x - x0) / (x1 - x0);
  }
  return 1e9;
}

/// Noktanın çatı çizgisine uzaklığı ve en yakın yerin çizgi boyunca yeri.
(double, double, int) _near(List<(int, int)> line, double px, double py) {
  var best = 1e9, along = 0.0, walked = 0.0;
  var seg = 0;
  for (var i = 1; i < line.length; i++) {
    final (x0, y0) = line[i - 1];
    final (x1, y1) = line[i];
    final dx = (x1 - x0).toDouble(), dy = (y1 - y0).toDouble();
    final len = math.sqrt(dx * dx + dy * dy);
    final k = (((px - x0) * dx + (py - y0) * dy) / (len * len)).clamp(0.0, 1.0);
    final ex = x0 + dx * k - px, ey = y0 + dy * k - py;
    final d = math.sqrt(ex * ex + ey * ey);
    if (d < best) {
      best = d;
      along = walked + len * k;
      seg = i - 1;
    }
    walked += len;
  }
  return (best, along, seg);
}

/// Kırma çatının dik duran alt kanadı mı? Orası daha az ışık alır.
bool _steep(List<(int, int)> line, int seg) {
  final (x0, y0) = line[seg];
  final (x1, y1) = line[seg + 1];
  return (y1 - y0).abs() > (x1 - x0).abs() * 1.6;
}

/// Alınlık duvarı ile alt duvar: çatı çizgisinin altı, [wl]..[wr] arası.
void _wall(Art a, _Shape m, {bool old = false}) {
  final line = _outline(m);
  for (var x = m.wl; x < m.wr; x++) {
    final top = _topAt(line, x + .5);
    for (var y = top.floor() + 1; y < m.base; y++) {
      a.dot(x, y, _plank(x, m.wl, m.wr, old: old));
    }
  }
}

/// Eğime koşut kiremit sıraları; sol kanat ışıkta, sağ kanat gölgede.
void _roofBand(Art a, _Shape m, {bool trim = false}) {
  final line = _outline(m);
  final eave = m.roof.first.$2;
  for (var y = 0; y <= eave; y++) {
    for (var x = 0; x < a.w; x++) {
      if (y + .5 < _topAt(line, x + .5) - .2) continue;
      final (d, _, seg) = _near(line, x + .5, y + .5);
      if (d >= m.band) continue;
      final left = x < barnBox.ax;
      // Kırma çatıda alt kanat dik durur, daha az ışık alır.
      final lower = _steep(line, seg);
      final (edge, body, joint) = left
          ? (
              lower ? Tone.roof3 : Tone.roof4,
              lower ? Tone.roof2 : Tone.roof3,
              lower ? Tone.roof1 : Tone.roof2
            )
          : (
              lower ? Tone.roof2 : Tone.roof3,
              lower ? Tone.roof1 : Tone.roof2,
              lower ? Tone.roof0 : Tone.roof1
            );
      // Sakin kiremit: ışıklı dudak, düz yüz, ortada tek sıra çizgisi.
      var t = body;
      final mid = ((m.band - 1) / 2).floorToDouble();
      if (d < 1.1) {
        t = edge;
      } else if (d >= m.band - 1.2) {
        t = Tone.roof0;
      } else if (d >= mid && d < mid + 1) {
        t = joint;
      }
      if (trim && d >= m.band - 2.2 && d < m.band - 1.2) {
        t = left ? Tone.wood4 : Tone.wood3;
      }
      a.dot(x, y, t);
    }
  }
  // Saçak uçları.
  final (ex, ey) = m.roof.first;
  final w = m.wl - ex + 2;
  a.rect(ex, ey, w, 1, Tone.wood1);
  a.rect(barnBox.w - ex - w, ey, w, 1, Tone.wood0);
  // Çatının duvara düşürdüğü gölge.
  for (var x = m.wl; x < m.wr; x++) {
    var y = _topAt(line, x + .5).floor() + 1;
    while (y < m.base && a.at(x, y).ramp == 'roof') {
      y++;
    }
    for (var i = 0; i < 2 && y + i < m.base; i++) {
      final at = a.at(x, y + i);
      if (at.ramp == 'wood') a.dot(x, y + i, at.darker());
    }
  }
}

/// Çatıya oturmuş yumuşak kar.
void _roofSnow(Art a, _Shape m, {int seed = 0}) {
  final line = _outline(m);
  final eave = m.roof.first.$2;
  for (var y = 0; y <= eave + 1; y++) {
    for (var x = 0; x < a.w; x++) {
      final above = y + .5 < _topAt(line, x + .5);
      final (d, along, seg) = _near(line, x + .5, y + .5);
      final lower = _steep(line, seg);
      final wave = math.sin(along * .55 + seed) + math.sin(along * .23 + 2);
      final depth = (lower ? 2.0 : 3.2) + wave * .7;
      if (above) {
        if (d > 1.3 || y > eave) continue;
        a.dot(x, y, x < barnBox.ax ? Tone.cream : Tone.stone4);
        continue;
      }
      if (d >= depth) continue;
      final right = x >= barnBox.ax;
      a.dot(
          x,
          y,
          d > depth - 1
              ? (right ? Tone.water3 : Tone.stone4)
              : (right && d > depth - 2 ? Tone.stone4 : Tone.cream));
    }
  }
  // Saçak uçlarında birikinti ve buz.
  final (ex, ey) = m.roof.first;
  for (final (x, right) in [(ex, false), (barnBox.w - ex - 6, true)]) {
    a.rect(x + 1, ey - 2, 4, 1, right ? Tone.stone4 : Tone.cream);
    a.rect(x, ey - 1, 6, 2, right ? Tone.stone4 : Tone.cream);
    a.rect(x + 1, ey + 1, 4, 1, Tone.water3);
  }
  icicle(a, ex + 2, ey + 2, 3);
  icicle(a, barnBox.w - ex - 3, ey + 2, 4);
}

/// Köşe taşları: bir uzun bir kısa.
void _quoins(Art a, int x, int top, int bottom, {bool right = false}) {
  for (var y = bottom - 4, i = 0; y >= top; y -= 4, i++) {
    final w = i.isEven ? 6 : 4;
    final l = right ? x - w : x;
    a.rect(l, y, w, 3, right ? Tone.stone2 : Tone.stone3);
    a.rect(l, y, w, 1, right ? Tone.stone3 : Tone.stone4);
    a.rect(l, y + 2, w, 1, right ? Tone.stone1 : Tone.stone2);
    a.rect(l, y + 3, w, 1, Tone.stone0);
  }
}

/// Alt kat için örme taş duvar.
void _stoneWall(Art a, int x0, int x1, int y0, int y1) {
  a.rect(x0, y0, x1 - x0, y1 - y0, Tone.stone1);
  for (var row = 0; y0 + row * 4 < y1; row++) {
    final y = y0 + row * 4;
    var x = x0 - (row.isOdd ? 4 : 0), i = row;
    while (x < x1) {
      final w = const [8, 6, 9, 7][i % 4];
      final l = math.max(x, x0), r = math.min(x + w - 1, x1);
      if (r - l >= 2) {
        final dim = l > x1 - 12;
        final h = math.min(3, y1 - y);
        a.rect(l, y, r - l, h, dim ? Tone.stone1 : Tone.stone2);
        a.rect(l, y, r - l - 1, 1, dim ? Tone.stone2 : Tone.stone3);
      }
      x += w;
      i++;
    }
  }
}

/// İki kanatlı kapı. [face] kanadın, [brace] çapraz kuşağın tonu.
void _bigDoor(Art a, int x, int y, int w, int h,
    {required Tone face,
    required Tone brace,
    required Tone frame,
    bool arch = false,
    bool rings = false}) {
  a.rect(x - 1, y - 1, w + 2, h + 1, frame);
  a.rect(x + w, y - 1, 1, h + 1, frame.darker());
  a.rect(x, y, w, h, face);
  final half = w ~/ 2;
  for (final (l, right) in [(x, false), (x + half + 1, true)]) {
    final lw = half - 1;
    for (var i = 3; i < lw; i += 3) {
      a.rect(l + i, y + 1, 1, h - 2, face.darker());
    }
    // Üst, orta ve alt kuşak; aralarında çapraz.
    final mid = y + h ~/ 2;
    for (final yy in [y + 1, mid, y + h - 3]) {
      a.rect(l, yy, lw, 1, brace);
      a.rect(l, yy + 1, lw, 1, face.darker());
    }
    for (final (y0, y1) in [(y + 2, mid - 1), (mid + 2, y + h - 4)]) {
      a.line(l, right ? y0 : y1, l + lw - 1, right ? y1 : y0, brace);
    }
    // Demir menteşeler.
    for (final yy in [y + 4, y + h - 6]) {
      a.rect(right ? l + lw - 3 : l, yy, 3, 1, Tone.stone1);
    }
  }
  a.rect(x + half - 1, y, 2, h, Tone.wood0);
  if (rings) {
    for (final xx in [x + half - 4, x + half + 2]) {
      a.rect(xx, y + h ~/ 2 + 2, 2, 2, Tone.gold1);
      a.dot(xx + 1, y + h ~/ 2 + 3, Tone.gold0);
    }
  }
  if (arch) {
    a.dot(x, y, frame);
    a.dot(x + 1, y, frame);
    a.dot(x, y + 1, frame);
    a.dot(x + w - 1, y, frame);
    a.dot(x + w - 2, y, frame);
    a.dot(x + w - 1, y + 1, frame);
  }
}

/// Samanlık ağzı: karanlıkta saman yığını, eşikten sarkan saplar.
void _loft(Art a, int x, int y, int w, int h,
    {Tone frame = Tone.wood4, bool spill = true}) {
  a.rect(x - 1, y - 1, w + 2, h + 2, frame);
  a.rect(x + w, y, 1, h + 1, frame.darker());
  a.rect(x, y, w, h, Tone.wood0);
  final n = h ~/ 2 + 1;
  for (var i = 0; i < n; i++) {
    final inset = n - 1 - i;
    a.rect(x + inset, y + h - n + i, w - inset * 2, 1,
        i == 0 ? Tone.gold2 : Tone.gold1);
  }
  a.rect(x, y + h - 1, w, 1, Tone.gold0);
  for (var i = 2; i < w - 1; i += 4) {
    a.dot(x + i, y + h - 2, Tone.gold0);
    a.dot(x + i + 1, y + h - 3, Tone.gold2);
  }
  a.rect(x - 1, y + h, w + 2, 1, frame);
  if (!spill) return;
  a.rect(x + 2, y + h + 1, 1, 3, Tone.gold1);
  a.rect(x + 3, y + h + 1, 1, 1, Tone.gold2);
  a.rect(x + w - 3, y + h + 1, 1, 2, Tone.gold0);
}

/// Yük kirişi, makara ve halat.
void _hoist(Art a, int cx, int y, int drop) {
  a.rect(cx - 2, y, 4, 3, Tone.wood3);
  a.rect(cx - 2, y, 4, 1, Tone.wood4);
  a.rect(cx - 2, y + 3, 4, 1, Tone.wood0);
  a.rect(cx - 1, y + 3, 2, 2, Tone.stone2);
  a.rect(cx, y + 5, 1, drop, Tone.plaster1);
  a.rect(cx - 1, y + 5 + drop, 3, 1, Tone.stone3);
  a.dot(cx + 1, y + 6 + drop, Tone.stone3);
}

/// Küçük, karanlık camlı ambar penceresi.
void _window(Art a, int x, int y, int w, int h,
    {Tone frame = Tone.wood4, required S s}) {
  a.rect(x - 1, y - 1, w + 2, h + 2, frame);
  a.rect(x + w, y - 1, 1, h + 2, frame.darker());
  a.rect(x, y, w, h, Tone.water0);
  a.rect(x, y, w ~/ 2, h ~/ 2, Tone.water1);
  a.dot(x, y, Tone.water2);
  a.dot(x + 1, y, Tone.water2);
  a.rect(x + w ~/ 2, y, 1, h, frame);
  a.rect(x, y + h ~/ 2, w, 1, frame);
  a.rect(x - 2, y + h + 1, w + 4, 1, frame);
  if (s == S.winter) {
    a.rect(x - 2, y + h, w + 4, 1, Tone.cream);
    a.rect(x + 1, y + h - 1, 3, 1, Tone.cream);
  }
}

/// Tepedeki havalandırma kulesi. [y] çatı tepesi, [tall] kutunun boyu.
void _cupola(Art a, int cx, int y, int tall, S s, {bool vane = false}) {
  final box = y - tall + 2;
  a.rect(cx - 5, box, 10, tall, Tone.wood3);
  a.rect(cx - 5, box, 1, tall, Tone.wood4);
  a.rect(cx + 3, box, 2, tall, Tone.wood2);
  for (var yy = box + 1; yy < box + tall - 1; yy += 2) {
    a.rect(cx - 3, yy, 6, 1, Tone.wood1);
  }
  // Küçük piramit külah.
  final top = box - 5;
  for (var i = 0; i < 5; i++) {
    final half = 1 + i * 7 ~/ 4;
    a.rect(cx - half, top + i, half * 2, 1, Tone.roof2);
    a.rect(cx - half, top + i, half, 1, Tone.roof3);
    a.dot(cx + half - 1, top + i, Tone.roof1);
  }
  a.rect(cx - 8, top + 5, 16, 1, Tone.roof0);
  if (s == S.winter) {
    a.rect(cx - 2, top, 4, 2, Tone.cream);
    a.rect(cx - 4, top + 2, 6, 1, Tone.cream);
    a.rect(cx - 6, top + 4, 5, 1, Tone.cream);
    a.rect(cx + 2, top + 4, 4, 1, Tone.stone4);
  }
  if (!vane) return;
  // Rüzgâr gülü: direk, ok ve horoz.
  a.rect(cx - 1, top - 1, 1, 1, Tone.stone1);
  a.sprite(cx - 4, top - 4, const [
    '   r  ',
    'k kg g',
    'kkkggg',
  ], const {
    'k': Tone.stone1,
    'g': Tone.gold1,
    'r': Tone.roof3
  });
}

/// Kapının üstünden boydan boya geçen kiremitli küçük sundurma.
void _pentRoof(Art a, int x0, int x1, int y, S s) {
  for (var i = 0; i < 4; i++) {
    final l = x0 + 3 - i, r = x1 - 3 + i;
    a.rect(l, y + i, r - l, 1, i == 0 ? Tone.roof1 : Tone.roof2);
    a.dot(l, y + i, Tone.roof3);
    a.dot(r - 1, y + i, Tone.roof1);
  }
  a.rect(x0 + 2, y + 1, (x1 - x0) ~/ 2, 1, Tone.roof3);
  for (var x = x0 + 4; x < x1 - 3; x += 5) {
    a.rect(x, y + 2, 1, 2, Tone.roof1);
  }
  a.rect(x0, y + 4, x1 - x0, 1, Tone.wood4);
  a.rect(x0, y + 5, x1 - x0, 1, Tone.wood0);
  // Oyma destekler.
  for (final (x, flip) in [(x0 + 4, false), (x1 - 7, true)]) {
    a.sprite(x, y + 6, const ['www', 'w w', 'ww', 'w'], const {'w': Tone.wood4},
        flip: flip);
  }
  if (s != S.winter) return;
  a.rect(x0 + 3, y - 1, x1 - x0 - 6, 1, Tone.cream);
  a.rect(x0 + 2, y, x1 - x0 - 4, 2, Tone.cream);
  a.rect(x1 - 14, y + 1, 11, 1, Tone.stone4);
  for (var x = x0 + 4; x < x1 - 4; x += 9) {
    a.rect(x, y + 2, 4, 1, Tone.cream);
  }
  icicle(a, x0 + 1, y + 5, 3);
  icicle(a, x1 - 3, y + 5, 4);
}

/// Mevsimin temel dibine bıraktıkları.
void _ground(Art a, _Shape m, S s, {bool pumpkins = true}) {
  final y = barnBox.ay;
  drift(a, m.wl - 3, m.wl + 9, y, s);
  drift(a, m.wr - 10, m.wr + 3, y, s);
  switch (s) {
    case S.autumn:
      litter(a, m.wr - 6, y, s);
      if (pumpkins) _pumpkin(a, m.wl - 3, y);
    case S.spring:
      weeds(a, m.wl - 3, y, s, 2);
      weeds(a, m.wr - 2, y, s, 1);
      a.rect(m.wr, y - 3, 2, 2, Tone.bloom2);
    case S.summer:
      weeds(a, m.wl - 4, y, s, 1);
      weeds(a, m.wr - 2, y, s, 2);
    case S.winter:
  }
}

void _pumpkin(Art a, int x, int y) {
  a.sprite(x, y - 4, const [
    '   g  ',
    ' pooo ',
    'ppopod',
    'popood',
    ' oodd ',
  ], const {
    'g': Tone.leaf2,
    'p': Tone.gold1,
    'o': Tone.gold0,
    'd': Tone.wood3
  });
}

/// Saman balyası (9 × 7); ([x], [y]) sol alt köşe.
void bale(Art a, int x, int y, S s) {
  a.sprite(x, y - 6, const [
    ' ppppppp ',
    'ppgpppgpp',
    'gggwgggwd',
    'gggwgggwd',
    'ggdwggdwd',
    'gggwgggwd',
    ' dddddddd',
  ], const {
    'p': Tone.gold2,
    'g': Tone.gold1,
    'd': Tone.gold0,
    'w': Tone.wood3
  });
  if (s == S.winter) {
    a.rect(x + 1, y - 7, 6, 1, Tone.cream);
    a.rect(x, y - 6, 9, 1, Tone.cream);
    a.rect(x + 6, y - 5, 3, 1, Tone.stone4);
  }
}

/// Fıçı (8 × 11).
void _barrel(Art a, int x, int y, S s) {
  a.sprite(x, y - 10, const [
    ' wwwwww ',
    'whhwwwwd',
    'kkkkkkkk',
    'hhwhwhdd',
    'hhwhwhdd',
    'hhwhwhdd',
    'hhwhwhdd',
    'kkkkkkkk',
    'hhwhwhdd',
    'whhwwwdd',
    ' dddddd ',
  ], const {
    'w': Tone.wood3,
    'h': Tone.wood4,
    'd': Tone.wood2,
    'k': Tone.stone1
  });
  if (s == S.winter) {
    a.rect(x + 1, y - 11, 6, 1, Tone.cream);
    a.rect(x, y - 10, 8, 1, Tone.cream);
  }
}

/// Temel: seviye 1'de dağınık taşlar, sonra örme.
void _base(Art a, _Shape m, int lv) {
  final y = m.base, h = barnBox.h - m.base;
  if (lv == 1) {
    a.rect(m.wl, y, m.wr - m.wl, h, Tone.wood1);
    for (final (x, w) in [
      (m.wl - 1, 8),
      (m.wl + 9, 6),
      (m.wr - 17, 7),
      (m.wr - 7, 8)
    ]) {
      a.rect(x + 1, y, w - 2, 1, Tone.stone3);
      a.rect(x, y + 1, w, h - 2, Tone.stone2);
      a.rect(x, y + h - 1, w, 1, Tone.stone1);
    }
    return;
  }
  foundation(a, m.wl - 1, m.wr + 1, y, h, seed: lv);
}

// ── Ön ──

void _front(Art a, int lv, S s) {
  final m = _shapes[lv - 1];
  final winter = s == S.winter;
  const cx = 29;
  _wall(a, m, old: lv == 1);
  if (lv >= 4) {
    // Taş alt kat ve ahşap kuşak.
    _stoneWall(a, m.wl, m.wr, 41, m.base);
    a.rect(m.wl, 39, m.wr - m.wl, 2, Tone.wood4);
    a.rect(m.wl, 41, m.wr - m.wl, 1, Tone.wood1);
  }
  if (lv == 1) _patches(a, m);
  _roofBand(a, m, trim: lv == 5);
  if (lv == 1) _holes(a, m);
  _base(a, m, lv);

  switch (lv) {
    case 1:
      _loft(a, cx - 4, 25, 8, 6, frame: Tone.wood3);
      _brokenDoor(a, cx - 10, 36, 20, 23);
    case 2:
      _loft(a, cx - 5, 23, 10, 7, frame: Tone.wood4);
      _bigDoor(a, cx - 11, 35, 22, 23,
          face: Tone.wood3, brace: Tone.wood4, frame: Tone.wood1);
    case 3:
      _quoins(a, m.wl - 1, 37, m.base);
      _quoins(a, m.wr + 1, 37, m.base, right: true);
      _loft(a, cx - 5, 19, 10, 9);
      _hoist(a, cx, 15, 4);
      _bigDoor(a, cx - 11, 34, 22, 24,
          face: Tone.roof2, brace: Tone.plaster2, frame: Tone.plaster1);
      _window(a, 10, 44, 5, 6, s: s);
      _window(a, 43, 44, 5, 6, s: s);
      lantern(a, 43, 34, s);
    case 4:
      _loft(a, cx - 6, 21, 12, 10);
      _hoist(a, cx, 17, 4);
      _bigDoor(a, cx - 11, 34, 22, 24,
          face: Tone.roof2,
          brace: Tone.plaster2,
          frame: Tone.wood4,
          rings: true);
      _window(a, 8, 46, 6, 6, s: s, frame: Tone.stone4);
      _window(a, 46, 46, 5, 6, s: s, frame: Tone.stone4);
      _window(a, 12, 31, 5, 5, s: s);
      _window(a, 41, 31, 5, 5, s: s);
      lantern(a, 41, 44, s);
      _cupola(a, cx, 10, 6, s);
    default:
      _loft(a, cx - 5, 20, 10, 7, spill: false);
      _bigDoor(a, cx - 11, 36, 22, 22,
          face: Tone.roof2,
          brace: Tone.plaster3,
          frame: Tone.plaster2,
          arch: true,
          rings: true);
      _window(a, 7, 46, 7, 6, s: s, frame: Tone.stone4);
      _window(a, 44, 46, 7, 6, s: s, frame: Tone.stone4);
      _window(a, 13, 22, 5, 5, s: s);
      _window(a, 40, 22, 5, 5, s: s);
      _pentRoof(a, m.wl - 3, m.wr + 3, 29, s);
      lantern(a, 12, 37, s);
      lantern(a, 41, 37, s);
      _cupola(a, cx, 11, 4, s, vane: true);
      _strings(a, s);
  }

  // Kapı önündeki taş eşik.
  final sill = lv == 1 ? 10 : 13;
  a.rect(cx - sill, 58, sill * 2, 1, Tone.stone3);
  a.rect(cx - sill, 59, sill * 2, 1, Tone.stone2);
  a.rect(cx + sill - 5, 59, 5, 1, Tone.stone1);
  if (winter) {
    a.rect(cx - sill, 58, 5, 1, Tone.cream);
    a.rect(cx + sill - 7, 58, 7, 1, Tone.cream);
  }

  if (lv == 2) bale(a, m.wr - 7, 59, s);
  if (lv == 3) _barrel(a, m.wr - 8, 58, s);
  _ground(a, m, s, pumpkins: lv >= 2);
  if (winter) {
    _roofSnow(a, m, seed: lv);
    if (lv >= 4) {
      _cupola(a, cx, lv == 4 ? 10 : 11, lv == 4 ? 6 : 4, s, vane: lv == 5);
    }
  }
}

/// Sonradan çakılmış tahtalar ve aralanmış yerler.
void _patches(Art a, _Shape m) {
  // Çapraz çakılmış iki eski kalas.
  for (final (x, y, dy) in [(m.wl + 1, 45, -4), (m.wr - 10, 41, 3)]) {
    a.line(x, y, x + 8, y + dy, Tone.wood3);
    a.line(x, y + 1, x + 8, y + dy + 1, Tone.wood3);
    a.line(x, y + 2, x + 8, y + dy + 2, Tone.wood1);
    a.dot(x + 1, y + 1, Tone.wood0);
    a.dot(x + 7, y + dy + 1, Tone.wood0);
  }
  a.rect(m.wl + 8, 49, 1, m.base - 49, Tone.wood0);
  a.rect(m.wr - 4, 45, 2, 7, Tone.wood0);
}

/// Düşmüş kiremitler: altından lata görünür.
void _holes(Art a, _Shape m) {
  final line = _outline(m);
  for (final (x0, rows) in [
    (13, const [' kk', 'kkkkk', 'kwwwkk', ' kkk']),
    (38, const ['kk', 'kkkk', ' wwk', '  kk']),
  ]) {
    for (var i = 0; i < rows.first.length + 3; i++) {
      final x = x0 + i;
      final top = _topAt(line, x + .5).floor();
      for (var j = 0; j < rows.length; j++) {
        if (i >= rows[j].length || rows[j][i] == ' ') continue;
        a.dot(x, top + 2 + j, rows[j][i] == 'w' ? Tone.wood2 : Tone.wood0);
      }
    }
  }
}

/// Bir kanadı menteşesinden düşmüş kapı; aralıktan saman görünür.
void _brokenDoor(Art a, int x, int y, int w, int h) {
  a.rect(x - 1, y - 1, w + 2, h + 1, Tone.wood1);
  a.rect(x, y, w, h, Tone.wood0);
  // İçeride saman yığını.
  for (var i = 0; i < 6; i++) {
    a.rect(x + 9 - i ~/ 2, y + h - 6 + i, 6 + i, 1,
        i == 0 ? Tone.gold1 : Tone.gold0);
  }
  // Sağlam sol kanat.
  a.rect(x, y, 9, h, Tone.wood3);
  for (var i = 2; i < 9; i += 3) {
    a.rect(x + i, y, 1, h, Tone.wood2);
  }
  a.rect(x, y + 3, 9, 1, Tone.wood4);
  a.rect(x, y + h - 5, 9, 1, Tone.wood4);
  a.line(x, y + h - 6, x + 8, y + 4, Tone.wood4);
  // Sağ kanat: üst menteşesi kopmuş, eğik asılı.
  a.poly([
    (x + 14, y + 4),
    (x + 21, y + 2),
    (x + 22, y + h - 2),
    (x + 15, y + h),
  ], Tone.wood2);
  a.line(x + 14, y + 4, x + 15, y + h - 1, Tone.wood3);
  a.line(x + 18, y + 3, x + 19, y + h - 2, Tone.wood1);
  a.line(x + 14, y + 7, x + 21, y + 5, Tone.wood4);
  a.line(x + 15, y + h - 5, x + 21, y + h - 7, Tone.wood4);
}

/// Kurumaya asılmış mısır ve soğan dizileri.
void _strings(Art a, S s) {
  for (final (x, corn) in const [(8, true), (49, false)]) {
    a.rect(x, 35, 1, 2, Tone.plaster1);
    for (var i = 0; i < 3; i++) {
      final y = 37 + i * 2;
      a.rect(x - 1 + i % 2, y, 2, 2, corn ? Tone.gold1 : Tone.plaster2);
      a.dot(x - 1 + i % 2, y + 1, corn ? Tone.gold0 : Tone.plaster0);
    }
  }
}

// ── Arka ──

void _back(Art a, int lv, S s) {
  final m = _shapes[lv - 1];
  const cx = 29;
  _wall(a, m, old: lv == 1);
  if (lv >= 4) {
    _stoneWall(a, m.wl, m.wr, 41, m.base);
    a.rect(m.wl, 39, m.wr - m.wl, 2, Tone.wood4);
    a.rect(m.wl, 41, m.wr - m.wl, 1, Tone.wood1);
  }
  if (lv == 1) _patches(a, m);
  _roofBand(a, m, trim: lv == 5);
  if (lv == 1) _holes(a, m);
  _base(a, m, lv);
  // Arkada büyük kapı yok: havalandırma ve küçük bir arka pencere.
  final top = m.roof.last.$2;
  final vent = top + m.band + 3;
  a.rect(cx - 4, vent, 8, 7, lv == 1 ? Tone.wood3 : Tone.wood4);
  a.rect(cx - 3, vent + 1, 6, 5, Tone.wood0);
  a.rect(cx - 3, vent + 2, 6, 1, Tone.wood2);
  a.rect(cx - 3, vent + 4, 6, 1, Tone.wood2);
  switch (lv) {
    case 1:
      a.rect(cx - 12, 42, 24, 2, Tone.wood4);
      a.rect(cx - 12, 44, 24, 1, Tone.wood1);
      bale(a, m.wl + 2, 58, s);
    case 2:
      _window(a, cx - 4, 41, 8, 7, s: s);
      woodpile(a, m.wl + 2, 59, s);
    case 3:
      _quoins(a, m.wl - 1, 37, m.base);
      _quoins(a, m.wr + 1, 37, m.base, right: true);
      _window(a, cx - 13, 40, 7, 7, s: s);
      _window(a, cx + 6, 40, 7, 7, s: s);
      woodpile(a, cx - 8, 59, s, base: 4);
      _barrel(a, m.wr - 9, 58, s);
    case 4:
      _window(a, cx - 14, 45, 7, 6, s: s, frame: Tone.stone4);
      _window(a, cx + 7, 45, 7, 6, s: s, frame: Tone.stone4);
      _window(a, cx - 4, 31, 8, 5, s: s);
      _barrel(a, cx - 9, 58, s);
      _barrel(a, cx + 1, 58, s);
      _cupola(a, cx, 10, 6, s);
    default:
      _window(a, 9, 46, 7, 6, s: s, frame: Tone.stone4);
      _window(a, 42, 46, 7, 6, s: s, frame: Tone.stone4);
      _window(a, cx - 11, 22, 7, 5, s: s);
      _window(a, cx + 4, 22, 7, 5, s: s);
      _pentRoof(a, m.wl - 3, m.wr + 3, 31, s);
      bale(a, cx - 10, 59, s);
      bale(a, cx + 1, 59, s);
      bale(a, cx - 4, 52, s);
      _cupola(a, cx, 11, 4, s, vane: true);
  }
  _ground(a, m, s, pumpkins: false);
  if (s == S.winter) {
    _roofSnow(a, m, seed: lv + 3);
    if (lv >= 4) {
      _cupola(a, cx, lv == 4 ? 10 : 11, lv == 4 ? 6 : 4, s, vane: lv == 5);
    }
  }
}

// ── Yan ──

/// Uzun yüz: mahyası yatay çatı, sağ uçta açık duran ön kapı kanadı.
void _side(Art a, int lv, S s) {
  final m = _shapes[lv - 1];
  final winter = s == S.winter;
  final top = m.roof.last.$2 + (lv == 1 ? 2 : 1);
  final eave = const [34, 35, 34, 34, 35][lv - 1];
  final wl = m.wl + 1, wr = const [46, 47, 48, 48, 49][lv - 1];
  // Duvar.
  for (var x = wl; x < wr; x++) {
    a.rect(x, eave, 1, m.base - eave, _plank(x, wl, wr, old: lv == 1));
  }
  a.rect(wl, eave + 2, wr - wl, 2, Tone.wood1);
  if (lv >= 4) {
    _stoneWall(a, wl, wr, 43, m.base);
    a.rect(wl, 41, wr - wl, 2, Tone.wood4);
    a.rect(wl, 43, wr - wl, 1, Tone.wood1);
  }
  _base(a, (roof: m.roof, band: m.band, wl: wl, wr: wr, base: m.base), lv);

  final roof = Roof(top, eave + 3, wl + 3, wr - 3, wl - 4, wr + 4, seed: lv);
  roof.paint(a, rafters: lv >= 3);
  if (lv >= 2) {
    // Kırma çatının diz çizgisi: üst kanat yatık, alt kanat dik.
    final knee = top + (eave - top) * 2 ~/ 5;
    for (var x = roof.left(knee); x < roof.right(knee) - 1; x++) {
      a.dot(x, knee, Tone.roof4);
      a.dot(x, knee + 1, Tone.roof1);
    }
    for (var y = knee + 2; y < eave; y++) {
      for (var x = roof.left(y) + 2; x < roof.right(y) - 3; x++) {
        final t = a.at(x, y);
        if (t == Tone.roof3) a.dot(x, y, Tone.roof2);
      }
    }
  }
  if (lv == 1) {
    for (final (x, y) in [(wl + 6, top + 6), (wr - 14, top + 10)]) {
      a.rect(x, y, 6, 3, Tone.wood0);
      a.rect(x + 1, y + 1, 5, 1, Tone.wood3);
      a.rect(x, y + 3, 4, 1, Tone.roof1);
    }
  }

  // Sağ uç: öne bakan yüzün kapısı açık durur.
  final doorTop = eave + 5;
  a.rect(wr - 3, doorTop - 1, 1, m.base - doorTop + 1, Tone.wood4);
  a.rect(wr - 2, doorTop, 3, m.base - doorTop + 2, Tone.wood0);
  a.rect(wr - 3, doorTop - 1, 4, 1, Tone.wood4);
  final face = lv >= 3 ? Tone.roof2 : Tone.wood3;
  final brace = lv >= 3 ? Tone.plaster2 : Tone.wood4;
  a.poly([
    (wr + 1, doorTop + 1),
    (wr + 7, doorTop - 1),
    (wr + 7, 57),
    (wr + 1, 59),
  ], face);
  a.rect(wr + 1, doorTop + 1, 1, 58 - doorTop, face.darker());
  a.line(wr + 2, doorTop + 4, wr + 6, doorTop + 2, brace);
  a.line(wr + 2, 54, wr + 6, 52, brace);
  if (lv == 1) {
    a.line(wr + 2, 53, wr + 6, doorTop + 4, Tone.wood2);
  } else {
    a.line(wr + 2, 52, wr + 6, doorTop + 5, brace);
  }

  switch (lv) {
    case 1:
      a.line(wl + 3, 48, wl + 13, 43, Tone.wood3);
      a.line(wl + 3, 49, wl + 13, 44, Tone.wood3);
      a.line(wl + 3, 50, wl + 13, 45, Tone.wood1);
      _window(a, wl + 20, 42, 5, 5, s: s, frame: Tone.wood3);
      bale(a, wl + 3, 59, s);
    case 2:
      _window(a, wl + 8, 42, 6, 6, s: s);
      _window(a, wl + 24, 42, 6, 6, s: s);
      bale(a, wl + 1, 59, s);
      bale(a, wl + 11, 59, s);
      bale(a, wl + 6, 52, s);
    case 3:
      _quoins(a, wl - 1, 40, m.base);
      _window(a, wl + 9, 42, 6, 7, s: s);
      _window(a, wl + 21, 42, 6, 7, s: s);
      _window(a, wl + 33, 42, 6, 7, s: s);
      _barrel(a, wl + 1, 58, s);
      bale(a, wl + 11, 59, s);
    case 4:
      _window(a, wl + 7, 46, 6, 6, s: s, frame: Tone.stone4);
      _window(a, wl + 20, 46, 6, 6, s: s, frame: Tone.stone4);
      _window(a, wl + 33, 46, 6, 6, s: s, frame: Tone.stone4);
      _cupola(a, 29, top, 6, s);
    default:
      for (final x in [wl + 7, wl + 20, wl + 33]) {
        _window(a, x, 46, 6, 6, s: s, frame: Tone.stone4);
      }
      _pentRoof(a, wl - 3, wr + 3, 37, s);
      lantern(a, wr - 7, 46, s);
      _cupola(a, 29, top, 4, s, vane: true);
  }
  _ground(a, (roof: m.roof, band: m.band, wl: wl, wr: wr, base: m.base), s,
      pumpkins: false);
  if (winter) {
    roof.snow(a, cover: .42, icicles: [wl - 2, wr + 1]);
    if (lv >= 4) _cupola(a, 29, top, lv == 4 ? 6 : 4, s, vane: lv == 5);
  }
}
