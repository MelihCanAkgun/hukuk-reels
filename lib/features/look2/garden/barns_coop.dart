// Kümes: ayakların üstünde küçük ev, tünek rampası, yanda folluk kutusu.
// Seviye arttıkça tahta kutu beşik çatılı, sonra iki katlı bir eve döner.

import '../kit.dart';
import 'homes_parts.dart';

/// Tuval ve ayak: eski çizimin kutusuyla aynı.
const coopBox = (w: 44, h: 44, ax: 22, ay: 43);

Art coopArt(int level, int dir, S s) {
  final a = Art(coopBox.w, coopBox.h);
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

/// Gövdenin sol, üst, eni ve tabanı; ayaklar tabandan yere iner.
typedef _Body = ({int x, int y, int w, int floor});

const List<_Body> _bodies = [
  (x: 11, y: 23, w: 20, floor: 34),
  (x: 9, y: 22, w: 22, floor: 34),
  (x: 8, y: 20, w: 23, floor: 34),
  (x: 7, y: 17, w: 24, floor: 34),
  (x: 7, y: 17, w: 24, floor: 34),
];

/// Ayaklar; [run] ise altı ince çıtalarla kapalı gezinti yeri.
void _legs(Art a, _Body b, S s, {required bool run, bool stone = false}) {
  final y = b.floor + 2;
  // Altın gölgesi.
  a.rect(b.x + 3, y, b.w - 6, 2, Tone.wood0);
  // Arka ayaklar.
  for (final x in [b.x + 4, b.x + b.w - 6]) {
    a.rect(x, y, 2, 42 - y, Tone.wood1);
  }
  if (run) {
    for (var x = b.x + 3; x < b.x + b.w - 3; x += 3) {
      a.rect(x, y, 1, 43 - y, Tone.wood3);
    }
    a.rect(b.x + 1, y + 3, b.w - 2, 1, Tone.wood4);
    a.rect(b.x + 1, y + 4, b.w - 2, 1, Tone.wood1);
  }
  // Ön ayaklar.
  for (final x in [b.x + 1, b.x + b.w - 3]) {
    a.rect(x, y, 2, 44 - y, Tone.wood2);
    a.rect(x, y, 1, 44 - y, Tone.wood3);
    if (stone) {
      a.rect(x - 1, 41, 4, 2, Tone.stone3);
      a.rect(x - 1, 43, 4, 1, Tone.stone1);
    }
  }
  if (s == S.winter) {
    drift(a, b.x - 1, b.x + 5, 43, s);
    drift(a, b.x + b.w - 6, b.x + b.w + 1, 43, s);
  }
}

/// Tahta duvar; [old] seviyede aralıklı ve yamalı.
void _boards(Art a, _Body b, {bool old = false, bool red = false}) {
  final (lit, body, gap, dim) = red
      ? (Tone.roof3, Tone.roof2, Tone.roof1, Tone.roof1)
      : (Tone.wood4, Tone.wood3, Tone.wood2, Tone.wood2);
  a.rect(b.x, b.y, b.w, b.floor - b.y, body);
  for (var x = b.x + 3; x < b.x + b.w - 1; x += 4) {
    a.rect(x, b.y, 1, b.floor - b.y, gap);
  }
  a.rect(b.x, b.y, 2, b.floor - b.y, lit);
  a.rect(b.x + b.w - 3, b.y, 3, b.floor - b.y, dim);
  a.rect(b.x + b.w - 1, b.y, 1, b.floor - b.y, Tone.wood1);
  if (!old) return;
  a.rect(b.x + 3, b.y + 2, 1, 7, Tone.wood0);
  a.rect(b.x + b.w - 6, b.y + 6, 1, 6, Tone.wood0);
  a.rect(b.x + b.w - 9, b.y + 2, 7, 4, Tone.wood4);
  a.rect(b.x + b.w - 9, b.y + 5, 7, 1, Tone.wood1);
  a.line(b.x + b.w - 8, b.y + 4, b.x + b.w - 4, b.y + 3, Tone.wood2);
}

/// Krem sıva ve ahşap çatkı.
void _framed(Art a, _Body b) {
  plaster(a, b.x, b.y, b.w, b.floor - b.y, eave: false);
  a.rect(b.x, b.y, 2, b.floor - b.y, Tone.wood3);
  a.rect(b.x + b.w - 2, b.y, 2, b.floor - b.y, Tone.wood2);
  a.rect(b.x, b.y + 7, b.w, 1, Tone.wood3);
  a.rect(b.x, b.y + 8, b.w, 1, Tone.plaster0);
}

/// Taban kirişi.
void _sill(Art a, _Body b, S s) {
  a.rect(b.x - 1, b.floor, b.w + 2, 1, Tone.wood4);
  a.rect(b.x - 1, b.floor + 1, b.w + 2, 1, Tone.wood1);
  if (s == S.winter) {
    a.rect(b.x - 1, b.floor, 4, 1, Tone.cream);
    a.rect(b.x + b.w - 3, b.floor, 4, 1, Tone.stone4);
  }
}

/// Tavuk kapısı: karanlık ağız, dipte saman.
void _hatch(Art a, int x, int floor, {Tone frame = Tone.wood4}) {
  a.rect(x - 1, floor - 10, 10, 10, frame);
  a.rect(x + 8, floor - 10, 1, 10, frame.darker());
  a.rect(x, floor - 9, 8, 9, Tone.wood0);
  a.dot(x, floor - 9, frame);
  a.dot(x + 7, floor - 9, frame);
  a.rect(x + 1, floor - 2, 6, 1, Tone.gold0);
  a.rect(x + 2, floor - 3, 3, 1, Tone.gold1);
}

/// Kapıdan yere inen tırtıklı rampa; [dir] -1 sola, 1 sağa yaslanır.
void _ramp(Art a, int x, int floor, int dir, S s, {bool rail = false}) {
  final n = 43 - floor;
  for (var i = 1; i <= n; i++) {
    final l = x + dir * (i * 2 ~/ 3);
    final cleat = i % 3 == 0;
    a.rect(l, floor + i, 8, 1, cleat ? Tone.wood4 : Tone.wood2);
    a.dot(l, floor + i, Tone.wood4);
    a.dot(l + 7, floor + i, Tone.wood1);
    if (cleat && s == S.winter) a.rect(l + 1, floor + i, 4, 1, Tone.cream);
  }
  a.rect(x + dir * (n * 2 ~/ 3), 43, 8, 1, Tone.wood1);
  if (!rail) return;
  final far = x + dir * (n * 2 ~/ 3);
  final side = dir < 0 ? 0 : 7;
  a.line(x + side, floor - 4, far + side, 39, Tone.wood4);
  a.line(x + side, floor - 3, far + side, 40, Tone.wood2);
  a.rect(far + side, 39, 1, 4, Tone.wood3);
  a.rect((x + far) ~/ 2 + side, (floor + 35) ~/ 2, 1, 5, Tone.wood3);
}

/// Folluk kutusu: yan duvara çakılı, eğik kapaklı; yarıktan yumurta görünür.
void _nest(Art a, int x, int y, S s,
    {bool left = false,
    bool tiled = false,
    int eggs = 2,
    bool flowers = false}) {
  a.rect(x, y + 2, 9, 7, Tone.wood3);
  a.rect(x, y + 2, 1, 7, Tone.wood4);
  a.rect(x + 7, y + 2, 2, 7, Tone.wood2);
  a.rect(x, y + 9, 9, 1, Tone.wood0);
  // Yarık: saman ve yumurta.
  a.rect(x + 1, y + 4, 7, 4, Tone.wood0);
  a.rect(x + 1, y + 7, 7, 1, Tone.gold1);
  for (var i = 0; i < eggs; i++) {
    a.rect(x + 2 + i * 3, y + 5, 2, 2, Tone.cream);
    a.dot(x + 3 + i * 3, y + 6, Tone.plaster1);
  }
  // Kapak duvardan dışa doğru iner.
  final (hi, mid, low) = tiled
      ? (Tone.roof3, Tone.roof2, Tone.roof1)
      : (Tone.wood4, Tone.wood2, Tone.wood1);
  for (var i = 0; i < 4; i++) {
    final xx = left ? x + 4 - i * 2 : x - 1 + i * 2;
    final yy = y + (i + 1) ~/ 2;
    a.rect(xx, yy, 3, 1, s == S.winter ? Tone.cream : hi);
    a.rect(xx, yy + 1, 3, 1, s == S.winter ? Tone.cream : mid);
    a.rect(xx, yy + 2, 3, 1, s == S.winter ? Tone.stone4 : low);
  }
  if (flowers && s != S.winter) {
    final key = s == S.autumn
        ? const {'p': Tone.gold1, 'g': Tone.wood3}
        : const {'p': Tone.bloom2, 'g': Tone.leaf3};
    a.sprite(x + 1, y + 9, const ['gpg gpg', ' g   g '], key);
  }
}

/// 6 × 6 dört gözlü küçük pencere.
void _pane(Art a, int x, int y, S s, {Tone frame = Tone.plaster2}) {
  a.rect(x - 1, y - 1, 8, 8, frame);
  a.rect(x + 6, y - 1, 1, 8, frame.darker());
  a.rect(x, y, 6, 6, Tone.water0);
  a.rect(x, y, 3, 3, Tone.water1);
  a.dot(x, y, Tone.water2);
  a.rect(x + 2, y, 1, 6, frame);
  a.rect(x, y + 3, 6, 1, frame);
  a.rect(x - 2, y + 7, 10, 1, Tone.wood1);
  if (s == S.winter) a.rect(x - 2, y + 6, 10, 1, Tone.cream);
}

/// Seviye 1'in yamalı, eğri tek eğimli damı.
void _leanRoof(Art a, int x0, int x1, int y, S s, {bool high = true}) {
  final w = x1 - x0;
  for (var i = 0; i < w; i++) {
    final drop = (high ? i : w - 1 - i) * 4 ~/ w;
    final top = y + drop;
    final board = (i ~/ 5) % 3;
    a.rect(x0 + i, top, 1, 5,
        board == 0 ? Tone.wood3 : (board == 1 ? Tone.wood2 : Tone.stone2));
    a.dot(x0 + i, top, board == 2 ? Tone.stone3 : Tone.wood4);
    a.dot(x0 + i, top + 4, Tone.wood1);
    a.dot(x0 + i, top + 5, Tone.wood0);
    if (i % 5 == 4) a.rect(x0 + i, top + 1, 1, 3, Tone.wood1);
    if (s == S.winter) {
      final d = 2 + ((i ~/ 3) % 2);
      a.rect(x0 + i, top - 1, 1, d, Tone.cream);
      a.dot(x0 + i, top + d - 1, i > w * 2 ~/ 3 ? Tone.water3 : Tone.stone4);
    }
  }
  // Aralığı kapatan çapraz çıta.
  a.line(x0 + 4, y + (high ? 1 : 4), x0 + 13, y + (high ? 5 : 8), Tone.wood4);
}

/// Sepette yumurta (folluğu olmayan ilk seviye için).
void _basket(Art a, int x, int y, S s) {
  a.sprite(x, y - 4, const [
    ' ee ee ',
    'weeeeew',
    'wwkwkwd',
    ' kwkwd ',
    ' ddddd ',
  ], const {
    'e': Tone.cream,
    'w': Tone.wood4,
    'k': Tone.wood3,
    'd': Tone.wood2
  });
}

/// Saman tutamları ve mevsimin döktükleri.
void _ground(Art a, _Body b, S s) {
  if (s == S.winter) return;
  final key = const {'p': Tone.gold2, 'g': Tone.gold1, 'd': Tone.gold0};
  a.sprite(b.x - 4, 41, const ['  p g', 'gpggp', 'dgdgd'], key);
  a.sprite(b.x + b.w - 1, 42, const [' pg', 'gdgd'], key);
  if (s == S.autumn) litter(a, b.x + 4, 43, s);
  if (s == S.spring) weeds(a, b.x + b.w + 3, 43, s, 2);
}

/// Damda horozlu rüzgâr gülü.
void _rooster(Art a, int cx, int top) {
  a.rect(cx, top + 3, 1, 2, Tone.stone1);
  a.sprite(cx - 3, top, const [
    '    r ',
    'g  gg ',
    'ggggg ',
    ' ggg  ',
  ], const {
    'g': Tone.gold1,
    'r': Tone.roof3
  });
}

// ── Ön ──

void _front(Art a, int lv, S s) {
  final b = _bodies[lv - 1];
  final cx = b.x + b.w ~/ 2;
  _legs(a, b, s, run: lv >= 3, stone: lv >= 4);
  switch (lv) {
    case 1:
      _boards(a, b, old: true);
      _leanRoof(a, b.x - 3, b.x + b.w + 3, b.y - 5, s);
      _sill(a, b, s);
      _hatch(a, b.x + 3, b.floor, frame: Tone.wood2);
      _ramp(a, b.x + 2, b.floor, -1, s);
      _basket(a, b.x + b.w + 2, 43, s);
    case 2:
      _boards(a, b);
      gable(a, cx, 11, 16, 12, band: 4, fill: false, wood: true, s: s);
      _gableWall(a, b, cx, 11, 16, 12, 4, Tone.wood3, Tone.wood2);
      _sill(a, b, s);
      _hatch(a, b.x + 3, b.floor);
      _pane(a, b.x + b.w - 9, b.y + 3, s, frame: Tone.wood4);
      _ramp(a, b.x + 2, b.floor, -1, s);
      _nest(a, b.x + b.w, b.floor - 10, s, eggs: 1);
    case 3:
      _boards(a, b, red: true);
      _gableWall(a, b, cx, 8, 17, 13, 5, Tone.roof2, Tone.roof1);
      gable(a, cx, 8, 17, 13, band: 5, fill: false, s: s);
      _sill(a, b, s);
      _hatch(a, b.x + 3, b.floor, frame: Tone.plaster2);
      _pane(a, b.x + b.w - 9, b.y + 4, s);
      _ramp(a, b.x + 2, b.floor, -1, s);
      _nest(a, b.x + b.w, b.floor - 10, s, tiled: true);
      // Alınlıkta havalandırma deliği.
      a.rect(cx - 2, 15, 4, 4, Tone.plaster2);
      a.rect(cx - 1, 16, 2, 2, Tone.wood0);
    case 4:
      _boards(a, b, red: true);
      _gableWall(a, b, cx, 5, 17, 13, 5, Tone.roof2, Tone.roof1);
      gable(a, cx, 5, 17, 13, band: 5, fill: false, s: s);
      // Kat arası tünek ve güvercin gözü.
      a.rect(b.x - 2, b.floor - 13, b.w + 4, 1, Tone.wood4);
      a.rect(b.x - 2, b.floor - 12, b.w + 4, 1, Tone.wood1);
      _loftHole(a, cx - 4, b.floor - 20, s);
      _sill(a, b, s);
      _hatch(a, b.x + 3, b.floor, frame: Tone.plaster2);
      _pane(a, b.x + b.w - 9, b.floor - 8, s);
      _ramp(a, b.x + 2, b.floor, -1, s, rail: true);
      _nest(a, b.x + b.w, b.floor - 10, s, tiled: true, eggs: 2);
      _nest(a, b.x - 7, b.floor - 10, s, left: true, tiled: true);
    default:
      _framed(a, b);
      _gableFill(a, cx, 5, 17, 13, 5, b.y);
      gable(a, cx, 5, 17, 13, band: 5, fill: false, s: s);
      a.rect(b.x - 2, b.floor - 13, b.w + 4, 1, Tone.wood4);
      a.rect(b.x - 2, b.floor - 12, b.w + 4, 1, Tone.wood1);
      _loftHole(a, cx - 4, b.floor - 20, s);
      _sill(a, b, s);
      _hatch(a, b.x + 3, b.floor, frame: Tone.wood3);
      _pane(a, b.x + b.w - 9, b.floor - 8, s, frame: Tone.wood3);
      _ramp(a, b.x + 2, b.floor, -1, s, rail: true);
      _nest(a, b.x + b.w, b.floor - 10, s, tiled: true, eggs: 2, flowers: true);
      _nest(a, b.x - 7, b.floor - 10, s,
          left: true, tiled: true, flowers: true);
      lantern(a, b.x + 2, b.floor - 21, s, hook: false);
      _rooster(a, cx, 0);
  }
  _ground(a, b, s);
}

/// Alınlığın tahtası: gövde duvarı çatının altına kadar yükselir.
void _gableWall(Art a, _Body b, int cx, int top, int half, int rise, int band,
    Tone body, Tone gap) {
  for (var x = b.x; x < b.x + b.w; x++) {
    final from = top + ((x - cx).abs() * rise / half).round() + band - 1;
    final t = (x - b.x) % 4 == 3 || x > b.x + b.w - 4 ? gap : body;
    for (var y = from; y < b.y; y++) {
      a.dot(x, y, y < from + 2 ? gap : t);
    }
  }
}

/// Sıvalı alınlık.
void _gableFill(
    Art a, int cx, int top, int half, int rise, int band, int wall) {
  for (var dx = -half + 3; dx <= half - 3; dx++) {
    final from = top + (dx.abs() * rise / half).round() + band - 1;
    for (var y = from; y < wall; y++) {
      a.dot(
          cx + dx,
          y,
          y < from + 2
              ? Tone.plaster0
              : (dx > 6 ? Tone.plaster1 : Tone.plaster2));
    }
  }
}

/// Üst katın gözü, önünde tünek çubuğu.
void _loftHole(Art a, int x, int y, S s) {
  a.sprite(x, y, const [
    '  wwww  ',
    ' wkkkkw ',
    'wkkkkkkw',
    'wkkkkkkw',
    'wkkkkkkw',
    'wwwwwwww',
  ], const {
    'w': Tone.wood4,
    'k': Tone.wood0
  });
  a.rect(x - 1, y + 6, 10, 1, Tone.wood2);
  if (s == S.winter) a.rect(x - 1, y + 5, 10, 1, Tone.cream);
}

// ── Arka ──

void _back(Art a, int lv, S s) {
  final b = _bodies[lv - 1];
  final cx = b.x + b.w ~/ 2;
  _legs(a, b, s, run: lv >= 3, stone: lv >= 4);
  void vent(int y) {
    a.rect(cx - 3, y, 6, 4, Tone.wood4);
    a.rect(cx - 2, y + 1, 4, 2, Tone.wood0);
  }

  switch (lv) {
    case 1:
      _boards(a, b, old: true);
      _leanRoof(a, b.x - 3, b.x + b.w + 3, b.y - 5, s, high: false);
      a.line(b.x + 2, b.floor - 2, b.x + 10, b.y + 3, Tone.wood1);
    case 2:
      _boards(a, b);
      gable(a, cx, 11, 16, 12, band: 4, fill: false, wood: true, s: s);
      _gableWall(a, b, cx, 11, 16, 12, 4, Tone.wood3, Tone.wood2);
      vent(b.y - 2);
      _nest(a, b.x - 9, b.floor - 10, s, left: true, eggs: 1);
    case 3:
      _boards(a, b, red: true);
      _gableWall(a, b, cx, 8, 17, 13, 5, Tone.roof2, Tone.roof1);
      gable(a, cx, 8, 17, 13, band: 5, fill: false, s: s);
      vent(16);
      _pane(a, cx - 3, b.y + 5, s);
      _nest(a, b.x - 9, b.floor - 10, s, left: true, tiled: true);
    case 4:
      _boards(a, b, red: true);
      _gableWall(a, b, cx, 5, 17, 13, 5, Tone.roof2, Tone.roof1);
      gable(a, cx, 5, 17, 13, band: 5, fill: false, s: s);
      vent(14);
      _pane(a, b.x + 4, b.floor - 9, s);
      _pane(a, b.x + b.w - 10, b.floor - 9, s);
      _nest(a, b.x - 7, b.floor - 10, s, left: true, tiled: true);
    default:
      _framed(a, b);
      _gableFill(a, cx, 5, 17, 13, 5, b.y);
      gable(a, cx, 5, 17, 13, band: 5, fill: false, s: s);
      vent(14);
      _pane(a, b.x + 4, b.floor - 7, s, frame: Tone.wood3);
      _pane(a, b.x + b.w - 10, b.floor - 7, s, frame: Tone.wood3);
      _nest(a, b.x - 7, b.floor - 10, s, left: true, tiled: true, eggs: 2);
      _rooster(a, cx, 0);
  }
  _sill(a, b, s);
  _ground(a, b, s);
}

// ── Yan ──

/// Kapı ve rampa sağda; folluk bize bakar.
void _side(Art a, int lv, S s) {
  final base = _bodies[lv - 1];
  final b = (x: base.x - 1, y: base.y, w: base.w - 1, floor: base.floor);
  _legs(a, b, s, run: lv >= 3, stone: lv >= 4);
  switch (lv) {
    case 1:
      _boards(a, b, old: true);
    case 2:
      _boards(a, b);
    case 3 || 4:
      _boards(a, b, red: true);
    default:
      _framed(a, b);
  }
  // Sağ uçta kapının ağzı ve açılmış kanadı.
  final r = b.x + b.w;
  a.rect(r - 2, b.floor - 9, 2, 9, Tone.wood0);
  a.rect(r, b.floor - 9, 3, 8, lv == 1 ? Tone.wood2 : Tone.wood3);
  a.rect(r, b.floor - 9, 3, 1, Tone.wood4);
  a.rect(r + 2, b.floor - 8, 1, 7, Tone.wood1);

  if (lv == 1) {
    _leanRoof(a, b.x - 3, b.x + b.w + 3, b.y - 5, s);
  } else {
    final top = const [0, 12, 9, 6, 6][lv - 1];
    final roof =
        Roof(top, b.y + 3, b.x + 1, r - 1, b.x - 4, r + 4, seed: lv + 2);
    if (lv == 2) {
      shingleRoof(a, roof, s);
    } else {
      roof.paint(a, rafters: false);
      if (s == S.winter) roof.snow(a, cover: .42, icicles: [r + 1]);
    }
    if (lv == 5) _rooster(a, b.x + b.w ~/ 2, top - 5);
  }
  _sill(a, b, s);
  _ramp(a, r - 3, b.floor, 1, s, rail: lv >= 4);
  switch (lv) {
    case 1:
      _pane(a, b.x + 5, b.y + 4, s, frame: Tone.wood2);
      _basket(a, b.x - 5, 43, s);
    case 2:
      _nest(a, b.x + 3, b.floor - 10, s, eggs: 1);
    case 3:
      _nest(a, b.x + 2, b.floor - 10, s, tiled: true);
      _pane(a, b.x + 13, b.y + 4, s);
    case 4:
      _nest(a, b.x + 2, b.floor - 10, s, tiled: true);
      _pane(a, b.x + 13, b.floor - 8, s);
      _loftHole(a, b.x + 7, b.floor - 20, s);
    default:
      _nest(a, b.x + 2, b.floor - 10, s, tiled: true, flowers: true);
      _pane(a, b.x + 13, b.floor - 8, s, frame: Tone.wood3);
      _loftHole(a, b.x + 7, b.floor - 20, s);
  }
  _ground(a, b, s);
}

/// Mahyası yatay ahşap padavra dam (kümesin yanı, ahırın 2. seviyesi).
void shingleRoof(Art a, Roof r, S s) {
  for (var y = r.top; y <= r.bottom; y++) {
    final l = r.left(y), w = r.right(y) - l;
    final i = y - r.top;
    final t = y >= r.bottom - 1
        ? Tone.wood1
        : (i % 4 == 3 ? Tone.wood1 : (i < 4 ? Tone.wood3 : Tone.wood2));
    a.rect(l, y, w, 1, t);
    a.dot(l, y, Tone.wood4);
    a.dot(l + w - 1, y, Tone.wood0);
    if (i % 4 != 3 && y < r.bottom - 1) {
      for (var x = l + 3 + ((i ~/ 4).isOdd ? 2 : 0); x < l + w - 2; x += 5) {
        a.dot(x, y, Tone.wood1);
      }
    }
  }
  a.rect(r.tl - 1, r.top, r.tr - r.tl + 2, 1, Tone.wood4);
  if (s != S.winter) return;
  for (var x = r.bl; x < r.br; x++) {
    final d = 3 + (hash2(x ~/ 4, 7) * 3).floor();
    for (var y = r.top - 1; y < r.top + d; y++) {
      if (y >= r.top && (x < r.left(y) || x >= r.right(y))) continue;
      if (y < r.top && (x < r.tl || x >= r.tr)) continue;
      a.dot(x, y, y == r.top + d - 1 ? Tone.stone4 : Tone.cream);
    }
  }
  a.rect(r.bl, r.bottom - 2, r.br - r.bl, 1, Tone.cream);
  icicle(a, r.br - 2, r.bottom, 3);
}
