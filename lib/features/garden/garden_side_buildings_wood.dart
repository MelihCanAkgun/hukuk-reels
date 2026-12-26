// Marangoz yapılarının yan (1) ve arka (2) görünümleri. Yanda eşyanın önü
// SAĞA bakar: öndeki sağ uç derinde (üstte), sol uç yakında (altta) kalır.
// Yön 3, 1'in aynasıdır.
part of 'garden_look_art_wood.dart';

/// Ahşap türün [dir] (1 yan, 2 arka) görünüşü; bu dosyanın türü değilse null.
PixelCanvas? paintWoodSide(String kind, int dir, GardenTime t) =>
    kWoodKinds.containsKey(kind) ? paintWoodFrame(kind, 0, t, dir: dir) : null;

PixelCanvas _woodTurnedFrame(String kind, int frame, GardenTime t, int dir) {
  final back = dir == 2;
  final k = facedKind(kind, dir);
  final px = GPx.size(k.w, k.h, t.soft);
  switch (kind) {
    case 'logBench':
      (back ? _logBenchBack : _logBenchSide)(px, t);
    case 'squirrelHouse':
      back ? _squirrelHouseBack(px, t) : _squirrelHouseSide(px, t, frame);
    case 'campTable':
      (back ? _campTableBack : _campTableSide)(px, t);
    case 'flowerCart':
      (back ? _flowerCartBack : _flowerCartSide)(px, t);
    case 'pergola':
      (back ? _pergolaBack : _pergolaSide)(px, t);
    case 'swingBench':
      final dx = const [0, 1, 2, -1, -2][frame % 5];
      back ? _swingBenchBack(px, t, -dx) : _swingBenchSide(px, t, dx);
    case 'dovecote':
      _dovecoteTurned(px, t, frame, back: back);
    case 'treeHouse':
      _treeHouseTurned(px, t, back: back);
  }
  if (dir != 3) return px.c;
  final out = PixelCanvas(k.w, k.h);
  for (var y = 0; y < k.h; y++) {
    for (var x = 0; x < k.w; x++) {
      final c = px.c.pixel(x, y);
      if (c.a == 0) continue;
      out.fillRect(
          Rect.fromLTWH((k.w - 1 - x).toDouble(), y.toDouble(), 1, 1), c);
    }
  }
  return out;
}

// ── Ortak parçalar ──

/// Derinliğe uzanan kütük: üstten görünen şerit, yakın ucunda kesit halkası.
void _logDeep(GPx p, int x, int y, int w, int len) {
  p.r(x, y, w, len, _bark);
  p.r(x, y, 1, len, _barkHi);
  p.r(x + w - 1, y, 1, len, _barkDk);
  for (var i = y + 3; i < y + len - 4; i += 5) {
    p.p(x + w ~/ 2, i, _barkDk);
  }
  p.r(x, y + len - 2, w, 2, _cut);
  p.r(x, y + len - 2, w, 1, _cutHi);
  if (w > 2) p.p(x + w ~/ 2, y + len - 1, _cutDk);
}

// ── Kütük bank ──

void _logBenchSide(GPx p, GardenTime t) {
  // Sırtlık direkleri ve dal sırtlık solda, oturaktan yüksekte.
  _post(p, 1, 5, 2, 15);
  _logDeep(p, 1, 1, 2, 14);
  // Yarık yüzü yukarı bakan oturak.
  p.r(4, 4, 4, 11, _cut);
  p.r(4, 4, 1, 11, _cutHi);
  p.r(8, 4, 1, 12, _bark);
  p.r(6, 6, 1, 3, _cutDk);
  p.r(6, 11, 1, 2, _cutDk);
  p.r(3, 5, 1, 11, _barkDp);
  // Yakın uç: yarım ay kesit.
  p.r(3, 15, 6, 1, _cutHi);
  p.r(3, 16, 6, 1, _cut);
  p.r(4, 17, 4, 1, _cutDk);
  p.p(5, 16, _cutDk);
  _post(p, 4, 18, 4, 3);
  p.r(4, 18, 4, 1, _barkDp);
  if (t.winter) {
    p.r(4, 4, 3, 6, _snow);
    p.r(4, 12, 4, 2, _snow);
    p.r(7, 5, 1, 4, _snowSh);
    p.r(1, 1, 2, 7, _snow);
    p.p(2, 7, _snowSh);
  } else {
    p.r(6, 4, 2, 3, _moss);
    p.p(8, 5, _mossDk);
    p.r(1, 6, 1, 3, _moss);
  }
  p.outline(_k);
  _tuft(p, t, 0, 20);
}

void _logBenchBack(GPx p, GardenTime t) {
  // Oturağın kabuklu sırtı: açık yarık yüz yalnız ince bir çizgi.
  for (final x in const [4, 16]) {
    _post(p, x, 9, 4, 3);
  }
  p.r(1, 5, 22, 1, _cutHi);
  p.r(1, 6, 22, 3, _bark);
  p.r(1, 6, 22, 1, _barkHi);
  p.r(2, 9, 20, 1, _barkDp);
  for (final x in const [8, 13]) {
    p.r(x, 7, 3, 1, _barkDk);
  }
  // Sırtlık direkleri artık önde: yere kadar iner.
  _post(p, 4, 1, 2, 11);
  _post(p, 18, 1, 2, 11);
  _logH(p, 2, 2, 20, 2);
  p.r(2, 2, 2, 2, _bark);
  p.p(2, 2, _barkHi);
  p.r(20, 2, 2, 2, _cut);
  p.r(20, 2, 2, 1, _cutHi);
  // İp bağları.
  p.r(4, 2, 2, 2, _rope);
  p.r(18, 2, 2, 2, _ropeDk);
  if (!t.winter) {
    p.r(9, 6, 4, 1, _moss);
    p.r(10, 7, 2, 1, _mossDk);
    p.r(14, 2, 3, 1, _moss);
  }
  _snowTop(p, t, 2, 21);
  p.outline(_k);
  _tuft(p, t, 8, 11);
  _tuft(p, t, 21, 11);
}

// ── Kır masası ──

void _campTableSide(GPx p, GardenTime t) {
  // Yakın uçtaki çapraz ayak ve oturakları taşıyan kiriş.
  p.r(3, 25, 16, 2, _barkDk);
  p.line(8, 23, 4, 29, _bark);
  p.line(9, 23, 5, 29, _barkHi);
  p.line(13, 23, 17, 29, _barkDk);
  p.line(12, 23, 16, 29, _bark);
  // İki yanda derinliğe uzanan oturaklar.
  void seat(int x) {
    p.r(x, 7, 4, 18, _plank);
    p.r(x, 7, 1, 18, _cutHi);
    p.r(x + 3, 7, 1, 18, _plankDk);
    p.r(x, 25, 4, 1, _plankDk);
    p.r(x, 26, 4, 1, _plankDp);
    p.r(x + 1, 13, 2, 1, _plankDk);
    p.r(x + 1, 20, 2, 1, _plankDk);
    if (t.winter) {
      p.r(x, 8, 3, 6, _snow);
      p.r(x, 17, 3, 5, _snow);
      p.p(x + 2, 13, _snowSh);
    }
  }

  seat(1);
  seat(17);
  // Masa üstü.
  p.r(6, 3, 10, 19, _plank);
  p.r(6, 3, 1, 19, _plankHi);
  p.r(9, 3, 1, 19, _plankDk);
  p.r(12, 3, 1, 19, _plankDk);
  p.r(6, 22, 10, 1, _plankDk);
  p.r(6, 23, 10, 1, _plankDp);
  // Kareli örtü enine atılmış; iki yandan sarkar.
  for (var y = 9; y < 17; y++) {
    for (var x = 5; x < 17; x++) {
      final on = (x ~/ 2 + y ~/ 2).isEven, edge = x == 5 || x == 16;
      p.p(x, y, on ? (edge ? _redDk : _red) : (edge ? _creamDk : _cream));
    }
  }
  p.r(5, 17, 1, 1, _redDk);
  p.r(16, 17, 1, 1, _redDk);
  // Derinde testi, ortada somun, yakında sepet.
  p.r(9, 3, 3, 4, const Color(0xFF6FA8C8));
  p.r(9, 3, 1, 3, const Color(0xFFB4DCEC));
  p.r(9, 2, 3, 1, const Color(0xFF4C84A8));
  p.p(12, 4, const Color(0xFF4C84A8));
  p.r(9, 10, 4, 6, _barkDk);
  p.r(9, 10, 3, 5, const Color(0xFFD9924C));
  p.r(9, 10, 2, 4, const Color(0xFFF2BC74));
  p.p(10, 12, const Color(0xFFD9924C));
  p.r(8, 17, 5, 4, _cutDk);
  p.r(8, 17, 5, 1, _barkDp);
  p.r(8, 19, 5, 1, _cut);
  p.p(9, 17, _red);
  p.p(11, 17, t.winter ? _red : _moss);
  if (t.winter) {
    p.r(6, 3, 2, 4, _snow);
    p.r(13, 4, 2, 3, _snow);
    p.r(6, 19, 1, 3, _snow);
  }
  p.outline(_k);
  _tuft(p, t, 1, 30);
  _tuft(p, t, 18, 30);
}

void _campTableBack(GPx p, GardenTime t) {
  p.r(3, 8, 26, 1, _plankDk);
  for (final (a, b) in const [(9, 5), (22, 26)]) {
    p.line(a, 8, b, 16, _barkDk);
    p.line(a + 1, 8, b + 1, 16, _bark);
  }
  p.r(2, 5, 28, 1, _plankHi);
  p.r(2, 6, 28, 1, _plank);
  p.r(2, 7, 28, 1, _plankDp);
  for (final x in const [6, 25]) {
    p.p(x, 6, _plankDk);
  }
  // Örtünün bu yanı köşeli sarkar.
  for (var y = 5; y < 12; y++) {
    final cut = y < 8 ? 0 : y - 7;
    for (var x = 11 + cut; x < 21 - cut; x++) {
      final on = (x ~/ 2 + y ~/ 2).isEven;
      p.p(x, y, on ? (y > 8 ? _redDk : _red) : (y > 8 ? _creamDk : _cream));
    }
  }
  // Ön oturak; üstünde katlanmış battaniye.
  p.r(1, 12, 30, 1, _cutHi);
  p.r(1, 13, 30, 1, _plank);
  p.r(1, 14, 30, 1, _plankDp);
  for (final x in const [10, 18]) {
    p.r(x, 13, 3, 1, _plankDk);
  }
  if (t.winter) {
    for (final (x, w) in const [(1, 4), (12, 8), (28, 3)]) {
      p.r(x, 12, w, 1, _snow);
    }
  }
  p.r(23, 10, 5, 4, const Color(0xFF5C9ED0));
  p.r(23, 10, 4, 1, const Color(0xFF9CD0EE));
  p.r(23, 12, 5, 1, const Color(0xFF3F78A8));
  // Testi solda, sepet sağda (kapağı ve sapı bu yanda).
  p.r(6, 2, 3, 3, const Color(0xFF6FA8C8));
  p.p(6, 2, const Color(0xFFB4DCEC));
  p.p(5, 3, const Color(0xFF4C84A8));
  p.r(13, 3, 5, 2, const Color(0xFFD9924C));
  p.r(14, 3, 3, 1, const Color(0xFFF2BC74));
  p.r(22, 3, 5, 2, _cutDk);
  p.r(22, 3, 5, 1, _cut);
  p.r(23, 1, 3, 1, _barkDk);
  p.p(22, 2, _barkDk);
  p.p(26, 2, _barkDk);
  _snowTop(p, t, 2, 4);
  _snowTop(p, t, 28, 29);
  p.outline(_k);
  _tuft(p, t, 1, 16);
  _tuft(p, t, 28, 16);
}

// ── Çiçek arabası ──

/// Kasadaki çiçekler; kışın kar ve kokina.
void _cartFlowers(GPx p, GardenTime t, List<(int, int)> at) {
  final b = _blooms(t);
  for (var i = 0; i < at.length; i++) {
    final (x, y) = at[i];
    if (!t.winter) {
      _flower(p, x, y, b[i % b.length]);
    } else if (i.isEven) {
      p.r(x, y, 2, 1, _snow);
    } else {
      p.p(x, y, b[0]);
      p.p(x + 1, y + 1, b[2]);
    }
  }
}

void _flowerCartSide(GPx p, GardenTime t) {
  final l = _leaf(t);
  // Kollar derine uzanır, ucunda tutamak.
  for (final x in const [4, 13]) {
    p.r(x, 1, 1, 8, x == 4 ? _barkHi : _bark);
    p.r(x, 1, 1, 2, _cutHi);
  }
  p.r(4, 4, 10, 1, _barkDk);
  // Kasanın uzun kenarları.
  p.r(3, 7, 12, 14, _plankDp);
  p.r(3, 7, 1, 14, _plankHi);
  p.r(14, 7, 1, 14, _plankDk);
  _clump(p, 9, 9.5, 5.2, 3.8, l);
  _clump(p, 9, 13, 5.6, 4, l);
  _clump(p, 9, 17, 5.2, 4, l);
  // Yakın yan: tahtalı burun.
  p.r(3, 20, 12, 6, _plank);
  p.r(3, 20, 12, 1, _plankHi);
  p.r(3, 22, 12, 1, _plankDk);
  p.r(3, 25, 12, 1, _plankDp);
  p.r(3, 20, 2, 6, _bark);
  p.r(13, 20, 2, 6, _barkDk);
  p.p(8, 21, _iron);
  p.p(8, 24, _iron);
  // Dingil ve sırtından görünen tekerlekler.
  p.r(3, 26, 12, 1, _barkDp);
  for (final x in const [1, 15]) {
    p.r(x, 18, 2, 10, _plankDk);
    p.r(x, 18, 1, 10, _cutHi);
    p.r(x, 22, 2, 2, _iron);
    p.r(x, 27, 2, 1, _barkDp);
  }
  _cartFlowers(p, t, const [
    (7, 6), (11, 7), (5, 9), (9, 10), (12, 11), //
    (6, 13), (10, 14), (4, 16), (8, 17), (12, 17)
  ]);
  p.outline(_k);
  for (final (x, h) in const [(6, 3), (11, 2)]) {
    p.r(x, 20, 1, h, l[1]);
    p.p(x + 1, 20, l[2]);
  }
  if (t.winter) p.r(4, 20, 2, 1, _snow);
  _tuft(p, t, 7, 28);
}

void _flowerCartBack(GPx p, GardenTime t) {
  final l = _leaf(t);
  _clump(p, 9.5, 8, 4.5, 4, l);
  _clump(p, 21, 8, 4.5, 4, l);
  _clump(p, 15.5, 6.5, 6, 5, l);
  // Kasa: bu yanı çapraz destekli.
  p.r(5, 10, 20, 5, _plank);
  p.r(5, 10, 20, 1, _plankHi);
  p.r(5, 14, 20, 1, _plankDp);
  p.line(8, 11, 14, 14, _plankDk);
  p.line(21, 11, 15, 14, _plankDk);
  p.r(5, 10, 2, 5, _bark);
  p.r(23, 10, 2, 5, _barkDk);
  // Kol solda, destek ayağı onun yanında.
  p.line(4, 11, 1, 9, _barkHi);
  p.line(4, 12, 1, 10, _barkDk);
  p.r(6, 15, 2, 5, _bark);
  _wheel(p, 19, 16, 4.6);
  // Kasaya asılı küçük sulama kabı.
  p.r(9, 12, 4, 3, const Color(0xFF6FA8C8));
  p.r(9, 12, 3, 1, const Color(0xFFB4DCEC));
  p.r(12, 13, 1, 2, const Color(0xFF4C84A8));
  p.p(8, 12, const Color(0xFF4C84A8));
  _cartFlowers(p, t, const [
    (22, 5), (19, 7), (18, 3), (15, 5), (13, 2), //
    (12, 6), (9, 4), (7, 7), (16, 8), (10, 8)
  ]);
  p.outline(_k);
  for (final (x, h) in const [(8, 2), (15, 2), (22, 3)]) {
    p.r(x, 10, 1, h, l[1]);
    p.p(x + 1, 10, l[2]);
  }
  if (t.winter) p.r(23, 10, 2, 1, _snow);
  _tuft(p, t, 2, 20);
}

// ── Asma çardağı ──

void _grapes(GPx p, GardenTime t, List<(int, int)> at) {
  final spring = t.season == GardenSeason.spring;
  final a = spring ? const Color(0xFFCDA6F2) : const Color(0xFF8C5AB8);
  final d = spring ? const Color(0xFF9C78D8) : const Color(0xFF5E3A8C);
  for (final (x, y) in at) {
    p.r(x, y, 3, 2, a);
    p.p(x, y, spring ? _cream : const Color(0xFFB88AE0));
    p.r(x, y + 2, 2, 1, d);
    p.p(x + 1, y + 3, d);
  }
}

void _pergolaBulbs(GPx p, GardenTime t, List<(int, int)> at) {
  if (!t.christmas) return;
  const c = [Color(0xFFFF5A5A), Color(0xFFFFD24A), Color(0xFF6BD67A)];
  for (var i = 0; i < at.length; i++) {
    (t.dark ? p.lit : p.r)(at[i].$1, at[i].$2, 1, 1, c[i % 3]);
  }
}

void _pergolaSide(GPx p, GardenTime t) {
  final l = _leaf(t), b = _blooms(t);
  // Taş döşeme derine uzanır.
  for (var y = 30; y < 47; y += 4) {
    p.r(6, y, 10, 3,
        y % 8 == 6 ? const Color(0xFFB9B2A6) : const Color(0xFFA59E94));
    p.r(6, y, 10, 1, const Color(0xFFD4CEC2));
  }
  // Uzak direkler.
  _post(p, 4, 24, 2, 12);
  _post(p, 16, 24, 2, 12);
  // Bank sola yaslı, önü sağa bakar; minderleri üstten görünür.
  p.r(5, 26, 2, 14, _barkHi);
  p.r(6, 26, 1, 14, _barkDk);
  p.r(7, 29, 5, 12, _cut);
  p.r(7, 30, 4, 5, _cream);
  p.r(7, 34, 4, 1, _creamDk);
  p.r(7, 35, 4, 5, _red);
  p.r(7, 35, 3, 1, _redHi);
  p.r(11, 29, 1, 12, _barkDk);
  p.r(5, 40, 7, 2, _cut);
  p.r(5, 40, 7, 1, _cutHi);
  p.r(5, 42, 2, 3, _barkDk);
  p.r(10, 42, 2, 3, _barkDk);
  // Yakın direkler ve çapraz destekleri.
  _post(p, 2, 25, 3, 23);
  _post(p, 17, 25, 3, 23);
  p.line(5, 31, 8, 27, _barkDk);
  p.line(16, 31, 13, 27, _barkDk);
  // Üst: derine uzanan iki kiriş, üstünde enine mertekler.
  _logDeep(p, 2, 3, 3, 24);
  _logDeep(p, 17, 3, 3, 24);
  for (var y = 4; y < 25; y += 4) {
    p.r(1, y, 20, 2, _bark);
    p.r(1, y, 20, 1, _barkHi);
    p.r(1, y, 1, 2, _cutHi);
    p.r(20, y, 1, 2, _barkDp);
  }
  if (t.winter) {
    p.line(3, 44, 2, 34, _barkDp);
    p.line(2, 34, 4, 27, _barkDp);
    p.line(18, 40, 19, 30, _barkDp);
    for (var y = 4; y < 25; y += 4) {
      final o = y % 8 == 0 ? 0 : 4;
      p.r(1 + o, y - 1, 13, 1, _snow);
      p.r(2 + o, y, 10, 1, _snowSh);
    }
  } else {
    for (final (x, y, rx, ry) in const [
      (7.0, 5.5, 5.0, 3.8), (15.0, 9.0, 5.0, 4.0), (6.0, 13.5, 4.8, 4.0), //
      (15.5, 18.0, 4.6, 4.0), (6.5, 21.5, 5.0, 3.6),
      (3.5, 30.0, 2.4, 3.2), (18.5, 33.0, 2.2, 3.4), (3.5, 38.0, 2.0, 2.4),
    ]) {
      _clump(p, x, y, rx, ry, l);
    }
    _grapes(p, t, const [(5, 25), (13, 22), (15, 27)]);
    for (final (x, y) in const [(8, 4), (16, 7), (4, 13), (15, 17)]) {
      p.p(x, y, b[1]);
    }
  }
  p.outline(_k);
  p.r(11, 26, 1, 2, _iron);
  _lantern(p, t, 10, 29);
  if (t.dark) p.c.glow(11.5, 33, 9, 12, _lit, .3);
  _pergolaBulbs(p, t, const [
    (5, 27), (8, 28), (14, 28), (17, 27), //
    (1, 8), (20, 12), (1, 16), (20, 20)
  ]);
  _tuft(p, t, 0, 48);
  _tuft(p, t, 18, 48);
}

void _pergolaBack(GPx p, GardenTime t) {
  final l = _leaf(t), b = _blooms(t);
  _post(p, 10, 12, 2, 20);
  _post(p, 28, 12, 2, 20);
  p.r(8, 12, 24, 1, _barkDk);
  for (var x = 6; x < 34; x += 5) {
    p.r(x, 35, 4, 2,
        x.isEven ? const Color(0xFFB9B2A6) : const Color(0xFFA59E94));
    p.r(x, 35, 4, 1, const Color(0xFFD4CEC2));
  }
  // Bankın sırtı: tahtalar, üstünden taşan minder uçları.
  p.r(13, 31, 2, 5, _barkDk);
  p.r(25, 31, 2, 5, _barkDk);
  p.r(14, 22, 5, 1, _creamDk);
  p.r(21, 22, 5, 1, _redDk);
  _planks(p, 12, 23, 16, 8);
  p.r(12, 23, 16, 1, _cutHi);
  p.r(12, 27, 16, 1, _plankDp);
  // Yanlarda asmanın tırmandığı kafes.
  void trellis(int x0) {
    for (var x = x0; x < x0 + 6; x += 2) {
      p.r(x, 14, 1, 21, _plankDk);
    }
    for (var y = 15; y < 34; y += 4) {
      p.r(x0 - 1, y, 6, 1, _plank);
    }
  }

  trellis(7);
  trellis(28);
  _post(p, 4, 11, 3, 26);
  _post(p, 33, 11, 3, 26);
  for (var x = 4; x < 36; x += 6) {
    p.r(x, 4, 2, 6, _bark);
    p.r(x, 4, 2, 1, _cutHi);
    p.r(x + 1, 5, 1, 5, _barkDk);
  }
  _logH(p, 1, 9, 38, 3, both: true);
  if (t.winter) {
    // Çıplak sarmaşık kafesten geçer.
    p.line(8, 34, 11, 26, _barkDp);
    p.line(11, 26, 7, 18, _barkDp);
    p.line(32, 34, 28, 24, _barkDp);
    p.line(28, 24, 32, 14, _barkDp);
    for (final (x, w) in const [(1, 13), (16, 9), (28, 11)]) {
      p.r(x, 8, w, 1, _snow);
      p.r(x + 1, 9, w - 3, 1, _snowSh);
    }
    for (var x = 4; x < 36; x += 6) {
      p.r(x, 3, 2, 1, _snow);
    }
    p.r(12, 22, 16, 1, _snow);
  } else {
    for (final (x, y, rx, ry) in const [
      (5.0, 7.5, 4.0, 3.5), (12.5, 5.0, 5.0, 4.0), (21.0, 5.5, 5.5, 4.0), //
      (29.5, 5.0, 5.0, 4.0), (35.0, 7.0, 4.0, 3.5),
      (8.0, 16.0, 3.6, 3.6), (9.5, 24.0, 3.0, 3.6), (7.5, 31.0, 3.4, 3.2),
      (32.0, 17.0, 3.8, 4.0), (30.5, 28.0, 3.2, 4.2),
    ]) {
      _clump(p, x, y, rx, ry, l);
    }
    _grapes(p, t, const [(14, 11), (24, 10), (30, 22), (9, 19)]);
    for (final (x, y) in const [(7, 15), (13, 4), (31, 15), (33, 6), (8, 30)]) {
      p.p(x, y, b[1]);
    }
  }
  p.outline(_k);
  p.r(20, 12, 1, 3, _iron);
  _lantern(p, t, 19, 16);
  if (t.dark) p.c.glow(20.5, 19, 13, 9, _lit, .3);
  _pergolaBulbs(p, t, [
    for (var i = 0; i < 8; i++) (5 + i * 4, i.isEven ? 13 : 12),
  ]);
  _tuft(p, t, 1, 37);
  _tuft(p, t, 36, 37);
}

// ── Çifte salıncak ──

/// A ayaklı iskele uçtan görünür; bank [dx] kadar ileri (sağa) geri sallanır.
/// Uzak ayak, bank ve yakın ayak ayrı katmandır: kendi dış hatlarıyla seçilir.
void _swingBenchSide(GPx p, GardenTime t, int dx) {
  // Uzak A ayak.
  p.line(10, 5, 5, 27, _barkDp);
  p.line(12, 5, 17, 27, _barkDp);
  p.outline(_k);
  // Bank, kirişin altında derine uzanır.
  final q = GPx.size(22, 42, t.soft);
  final s = dx, u = dx.abs() == 2 ? 1 : 0;
  q.r(7 + s, 17 - u, 9, 14, _plank);
  q.r(8 + s, 18 - u, 6, 6, const Color(0xFF5C9ED0));
  q.r(8 + s, 18 - u, 5, 1, const Color(0xFF9CD0EE));
  q.r(8 + s, 24 - u, 6, 6, _red);
  q.r(8 + s, 24 - u, 5, 1, _redHi);
  q.r(15 + s, 17 - u, 1, 14, _cutHi);
  q.r(6 + s, 31 - u, 10, 1, _cutHi);
  q.r(6 + s, 32 - u, 10, 1, _plankDp);
  // Sırtlık solda: üst kenarı ve yakın ucu.
  q.r(5 + s, 11 - u, 3, 15, _plank);
  q.r(5 + s, 11 - u, 1, 15, _plankHi);
  q.r(7 + s, 11 - u, 1, 15, _plankDk);
  q.r(5 + s, 26 - u, 3, 1, _cutHi);
  q.r(5 + s, 27 - u, 3, 5, _plankDk);
  if (t.winter) q.r(5 + s, 11 - u, 3, 6, _snow);
  q.outline(_k);
  p.blit(q, 0, 0);
  // Yakın halat, A ayak ve üst kiriş.
  p.line(11, 20, 10 + s, 30 - u, _rope);
  final n = GPx.size(22, 42, t.soft);
  n.line(9, 17, 2, 40, _barkHi);
  n.line(10, 17, 3, 40, _bark);
  n.line(12, 17, 18, 40, _bark);
  n.line(13, 17, 19, 40, _barkDk);
  _logDeep(n, 10, 2, 3, 19);
  for (final y in const [5, 15]) {
    n.r(10, y, 3, 2, _rope);
    n.r(10, y + 1, 3, 1, _ropeDk);
  }
  if (t.winter) {
    n.r(10, 2, 3, 3, _snow);
    n.r(10, 8, 2, 6, _snow);
    n.p(11, 13, _snowSh);
  } else {
    final l = _leaf(t), b = _blooms(t);
    n.r(10, 8, 2, 5, l[1]);
    n.r(11, 9, 2, 4, l[2]);
    n.p(12, 12, l[3]);
    n.p(10, 9, b[0]);
    n.p(12, 11, b[0]);
  }
  n.outline(_k);
  p.blit(n, 0, 0);
  _tuft(p, t, 0, 40);
  _tuft(p, t, 18, 40);
}

void _swingBenchBack(GPx p, GardenTime t, int dx) {
  p.line(6, 5, 9, 29, _barkDp);
  p.line(27, 5, 24, 29, _barkDp);
  final s = dx, up = dx.abs() == 2 ? 1 : 0;
  // Oturağın arka kenarı, sırtlığın altından görünür.
  p.r(8 + s, 22 - up, 18, 1, _plankDk);
  p.r(8 + s, 23 - up, 18, 1, _plankDp);
  // Sırtlığın arkası: enine tahtalar, dik çıtalar, oyma kalpten minder.
  p.r(7 + s, 14 - up, 20, 8, _plank);
  p.r(7 + s, 14 - up, 20, 1, _plankHi);
  p.r(7 + s, 17 - up, 20, 1, _plankDk);
  p.r(7 + s, 21 - up, 20, 1, _plankDk);
  p.r(26 + s, 14 - up, 1, 8, _plankDp);
  p.r(14 + s, 15 - up, 2, 1, _dark);
  p.r(17 + s, 15 - up, 2, 1, _dark);
  p.r(14 + s, 16 - up, 5, 1, _dark);
  p.r(15 + s, 17 - up, 3, 1, _dark);
  p.p(16 + s, 18 - up, _dark);
  for (final x in const [10, 22]) {
    p.r(x + s, 14 - up, 2, 10, _bark);
    p.r(x + s, 14 - up, 1, 10, _barkHi);
    p.p(x + s, 16 - up, _iron);
    p.p(x + s, 20 - up, _iron);
  }
  // Halatlar bu yanda, sırtlığa bağlı.
  for (final x in const [10, 22]) {
    p.line(x, 6, x + dx, 13 - up, _rope);
    p.line(x + 1, 6, x + 1 + dx, 13 - up, _ropeDk);
    p.r(x + s, 14 - up, 2, 1, _rope);
  }
  for (final (a, b) in const [(5, 2), (27, 30)]) {
    p.line(a, 5, b, 30, _barkHi);
    p.line(a + 1, 5, b + 1, 30, _bark);
  }
  _logH(p, 2, 3, 30, 3, both: true);
  for (final x in const [5, 27]) {
    p.r(x, 3, 2, 3, _rope);
    p.r(x, 4, 2, 1, _ropeDk);
  }
  if (!t.winter) {
    final l = _leaf(t), b = _blooms(t);
    for (final (x, w) in const [(12, 4), (20, 6)]) {
      p.r(x, 2, w, 1, l[1]);
      p.r(x, 3, w - 1, 1, l[2]);
      p.p(x + w - 2, 4, l[3]);
      p.p(x + 1, 2, b[0]);
    }
  }
  _snowTop(p, t, 2, 31, y1: 5);
  if (t.winter) p.r(8 + s, 13 - up, 17, 1, _snow);
  p.outline(_k);
  _tuft(p, t, 0, 30);
  _tuft(p, t, 31, 30);
}

// ── Sincap yuvası ──

void _squirrelHouseSide(GPx p, GardenTime t, int frame) {
  _post(p, 5, 17, 3, 10);
  p.line(9, 19, 8, 20, _barkDk);
  // Taban kütüğü öne (sağa) tünek gibi uzar.
  _logH(p, 1, 16, 12, 2);
  _planks(p, 2, 8, 8, 8, step: 3);
  // Çatının yan yamacı.
  for (var i = 0; i < 6; i++) {
    p.r(i < 1 ? 2 : 1, 2 + i, i < 1 ? 9 : 11, 1, i.isEven ? _sh : _shDk);
    p.r(i < 1 ? 2 : 1, 2 + i, 4, 1, i.isEven ? _shHi : _sh);
    if (i.isOdd) {
      for (var x = 3 + i % 4; x < 11; x += 4) {
        p.p(x, 2 + i, _shDp);
      }
    }
  }
  p.r(1, 8, 11, 1, _shDp);
  // Duvara oyulmuş küçük palamut.
  p.r(5, 11, 2, 1, _barkDp);
  p.r(5, 12, 2, 2, _cutDk);
  p.p(5, 12, _cutHi);
  // Giriş sağ yüzde: kenarından halkası ve karanlığı seçilir.
  p.r(10, 10, 1, 5, _plankDp);
  p.r(10, 11, 1, 3, _dark);
  if (frame > 0) {
    const fur = Color(0xFFC8703A), furHi = Color(0xFFE79A5C);
    if (frame == 1) {
      p.r(10, 11, 1, 3, fur);
      p.p(11, 12, _dark);
    } else {
      p.r(10, 11, 2, 3, fur);
      p.r(10, 11, 2, 1, furHi);
      p.p(10, 10, fur);
      p.p(11, 12, _dark);
      p.p(12, 13, _cream);
      if (frame == 3) p.r(12, 14, 1, 1, _cutDk);
    }
  }
  _snowTop(p, t, 1, 11, y1: 8);
  p.outline(_k);
  p.r(11, 15, 2, 1, _cutHi);
  p.r(2, 15, 2, 1, _cut);
  p.p(2, 14, _barkDk);
  _tuft(p, t, 2, 26);
  _tuft(p, t, 8, 26);
}

void _squirrelHouseBack(GPx p, GardenTime t) {
  _post(p, 5, 17, 3, 10);
  p.line(3, 19, 4, 20, _barkDk);
  p.line(9, 19, 8, 20, _barkDk);
  _logH(p, 1, 16, 12, 2);
  // Enine tahtalı arka duvar, menteşeli temizlik kapağı.
  p.r(2, 8, 10, 8, _plank);
  p.r(2, 8, 1, 8, _plankHi);
  p.r(11, 8, 1, 8, _plankDp);
  for (final y in const [10, 13, 15]) {
    p.r(2, y, 10, 1, _plankDk);
  }
  p.r(4, 10, 6, 5, _barkDp);
  p.r(5, 11, 4, 3, _bark);
  p.r(5, 11, 4, 1, _barkHi);
  p.p(4, 11, _ironHi);
  p.p(4, 13, _ironHi);
  p.p(8, 12, _cutHi);
  for (var i = 0; i < 6; i++) {
    final half = 1 + i;
    p.r(7 - half, 2 + i, half * 2, 1, i.isEven ? _sh : _shDk);
    p.r(7 - half, 2 + i, half, 1, i.isEven ? _shHi : _sh);
  }
  p.r(1, 8, 12, 1, _shDp);
  _snowTop(p, t, 1, 12, y1: 8);
  p.outline(_k);
  _tuft(p, t, 2, 26);
  _tuft(p, t, 8, 26);
}

// ── Güvercinlik ──

void _dovecoteTurned(GPx p, GardenTime t, int frame, {required bool back}) {
  const wall = Color(0xFF8FBCCB), wallHi = Color(0xFFA6CEDA);
  const wallDk = Color(0xFF6A97AA), wallDp = Color(0xFF55808F);
  _post(p, 9, 27, 4, 15);
  p.line(5, 28, 8, 32, _barkDk);
  p.line(16, 28, 13, 32, _barkDk);
  p.r(7, 41, 8, 2, _barkDk);
  p.r(7, 41, 8, 1, _bark);
  p.r(4, 13, 14, 13, wall);
  p.r(4, 13, 3, 13, wallHi);
  p.r(14, 13, 4, 13, wallDk);
  p.r(7, 13, 1, 13, wallDk);
  p.r(13, 13, 1, 13, wallDp);
  if (back) {
    // Temizlik kapağı: menteşe ve mandal; göz yok.
    p.r(8, 15, 5, 9, wallDp);
    p.r(9, 16, 3, 7, wallHi);
    p.r(9, 19, 3, 1, wallDk);
    p.r(8, 17, 2, 1, _iron);
    p.r(8, 21, 2, 1, _iron);
    p.p(11, 19, _ironHi);
    p.r(5, 17, 1, 3, _dark);
    p.r(15, 17, 2, 3, const Color(0xFF3A261A));
  } else {
    // Yan yüzde tek dar göz; asıl gözler sağ yüzde, tünekleri dışa çıkar.
    p.r(10, 16, 1, 1, _dark);
    p.r(9, 17, 3, 3, _dark);
    p.r(8, 20, 5, 1, _plank);
    p.r(8, 23, 5, 1, wallDk);
    p.r(5, 17, 1, 3, _dark);
    for (final y in const [15, 21]) {
      p.r(16, y, 2, 3, _dark);
      p.r(16, y + 3, 4, 1, _plank);
      p.p(16, y + 3, _plankHi);
    }
  }
  p.r(2, 26, 18, 2, _plankDk);
  p.r(2, 26, 18, 1, _plankHi);
  for (var i = 0; i < 10; i++) {
    final half = 1 + i, y = 3 + i;
    p.r(11 - half, y, half * 2, 1, i % 3 == 2 ? _shDk : _sh);
    p.r(11 - half, y, max(1, half * 2 ~/ 3), 1, i % 3 == 2 ? _sh : _shHi);
    p.r(11 + half - max(1, half ~/ 2), y, max(1, half ~/ 2), 1, _shDk);
  }
  p.r(1, 13, 20, 1, _shDp);
  p.r(10, 1, 2, 2, _cutHi);
  _snowTop(p, t, 1, 20, y1: 13);
  void dove(int x, int y, {bool left = false, bool peck = false}) {
    void d(int dx, int dy, int w, Color c) =>
        p.r(left ? x + 6 - dx - w : x + dx, y + dy, w, 1, c);
    const w = Color(0xFFFFFFFF), sh = Color(0xFFBECADF);
    final hy = peck ? 1 : 0;
    d(1, 1, 4, w);
    d(0, 2, 4, w);
    d(1, 2, 2, sh);
    d(1, 3, 3, sh);
    d(3, hy, 2, w);
    d(4, hy, 1, _dark);
    d(5, hy, 1, const Color(0xFFF0A040));
  }

  if (back) {
    // Çatıdaki güvercin sol yamaca, tünekteki sağa geçer.
    dove(2, 5, left: true, peck: frame == 2);
    dove(15, 22, peck: frame == 1);
  } else {
    // Çatıdaki tepenin ardında; tünekteki yakın yüzün önünde.
    dove(5, 22, peck: frame == 1);
    dove(12, 3, peck: frame == 2);
  }
  p.outline(_k);
  _tuft(p, t, back ? 3 : 5, 42);
  _tuft(p, t, back ? 14 : 16, 42);
}

// ── Ağaç ev ──

void _treeHouseTurned(GPx p, GardenTime t, {required bool back}) {
  final l = _leaf(t), b = _blooms(t);
  _treeTop(p, t, l, flip: back);
  _treeTrunk(p);
  if (back) {
    // Budak izi; kovuk öbür yanda.
    p.ellipse(26.5, 56, 2, 2.4, _barkDk);
    p.ellipse(26.5, 56, 1, 1.4, _cutDk);
  } else {
    // Kovuğun sağ kenardan görünen ağzı.
    p.r(33, 55, 2, 5, _barkDp);
    p.r(34, 56, 1, 3, _dark);
  }
  _treeDeck(p);
  void window(int x, int y, int w, int h) {
    p.r(x, y, w, h, _barkDp);
    p.r(x, y + h, w, 1, _cutHi);
    if (t.dark) {
      p.lit(x + 1, y + 1, w - 2, h - 2, _lit);
      p.lit(x + 2, y + 2, max(1, w ~/ 3), 2, _litHi);
    } else {
      p.r(x + 1, y + 1, w - 2, h - 2, _glass);
      p.r(x + 1, y + 1, max(1, w ~/ 3), 2, _glassHi);
    }
    p.r(x + w ~/ 2, y + 1, 1, h - 2, _barkDk);
  }

  if (back) {
    _planks(p, 14, 25, 26, 17);
    p.r(14, 25, 26, 1, _plankDp);
    // Küçük arka pencere, istiflenmiş odun, asılı ip kangalı.
    window(17, 30, 7, 7);
    p.r(26, 38, 13, 4, _barkDp);
    p.r(28, 35, 9, 3, _barkDp);
    for (final (x, y, n) in const [(26, 39, 4), (28, 36, 3)]) {
      for (var i = 0; i < n; i++) {
        p.r(x + i * 3, y, 3, 3, _bark);
        p.r(x + i * 3, y, 2, 2, _cut);
        p.p(x + i * 3, y, _cutHi);
      }
    }
    p.ellipse(33, 31, 2.6, 2.9, _barkDk);
    p.ellipse(33, 30.8, 2.4, 2.6, _rope);
    p.ellipse(33, 31, 1.2, 1.4, _plankDk);
    p.p(33, 27, _iron);
    // Bayrak, öbür yamacın ardından solda.
    p.r(16, 9, 1, 10, _cutHi);
    p.r(17, 9, 6, 2, _red);
    p.r(17, 11, 4, 1, _redDk);
    p.r(17, 9, 3, 1, _redHi);
    // Kalkan çatı.
    for (var i = 0; i < 12; i++) {
      final half = 3 + i * 14 ~/ 11, y = 14 + i;
      final x0 = 27 - half, w = half * 2;
      p.r(x0, y, w, 1, i.isOdd ? _shDk : _sh);
      p.r(x0, y, w * 2 ~/ 5, 1, i.isOdd ? _sh : _shHi);
      for (var x = x0 + 3 + (i ~/ 2 % 2) * 2; x < x0 + w - 1; x += 4) {
        if (i.isEven) p.p(x, y, _shDk);
      }
      p.p(x0, y, _shDp);
      p.p(x0 + w - 1, y, _shDp);
    }
    p.r(10, 26, 34, 1, _shDp);
    p.r(24, 13, 6, 1, _shDp);
  } else {
    // Bayrak derinde, mahyanın ardında.
    p.r(16, 7, 1, 10, _cutHi);
    p.r(17, 7, 6, 2, _red);
    p.r(17, 9, 4, 1, _redDk);
    p.r(17, 7, 3, 1, _redHi);
    // Uzun yan duvar; kapı sağ yüzde, aralık kanadı görünür.
    _planks(p, 13, 25, 26, 17);
    p.r(13, 25, 26, 1, _plankDp);
    window(17, 30, 8, 8);
    window(28, 30, 7, 8);
    p.r(39, 31, 3, 11, _barkDp);
    p.r(39, 32, 2, 10, _bark);
    p.r(39, 32, 1, 10, _barkHi);
    p.p(41, 37, const Color(0xFFFFD24A));
    // Yan yamaç: boydan boya kiremit.
    for (var i = 0; i < 12; i++) {
      final x0 = i < 2 ? 12 - i : 10, w = i < 2 ? 28 + i * 2 : 32;
      final y = 14 + i;
      p.r(x0, y, w, 1, i.isOdd ? _shDk : _sh);
      p.r(x0, y, w * 2 ~/ 5, 1, i.isOdd ? _sh : _shHi);
      for (var x = x0 + 2 + (i ~/ 2 % 2) * 2; x < x0 + w - 1; x += 4) {
        if (i.isEven) p.p(x, y, _shDk);
      }
      p.p(x0, y, _shDp);
      p.p(x0 + w - 1, y, _shDp);
    }
    p.r(10, 26, 32, 1, _shDp);
    p.r(12, 13, 28, 1, _shDp);
  }
  // Merdiven: arkadan sağda gölgede, yandan öne (sağa) dayalı ince.
  if (back) {
    for (final x in const [38, 44]) {
      p.r(x, 46, 1, 21, _ropeDk);
    }
    for (var y = 48; y < 66; y += 3) {
      p.r(38, y, 7, 1, _plank);
      p.r(38, y + 1, 7, 1, _plankDp);
    }
  } else {
    p.line(44, 46, 48, 66, _rope);
    p.line(46, 46, 50, 66, _ropeDk);
    for (var y = 48; y < 66; y += 3) {
      p.r(44 + (y - 46) ~/ 5, y, 3, 1, _cutHi);
    }
  }
  // Korkuluk: önü (sağ) açık, yanda ip boydan boya.
  final posts = back ? const [9, 12, 43, 47] : const [9, 11, 43];
  for (final x in posts) {
    p.r(x, 37, 1, 5, _bark);
  }
  p.r(9, 38, back ? 4 : 3, 1, _rope);
  if (back) p.r(43, 38, 5, 1, _rope);
  if (t.winter) {
    for (var i = 0; i < 8; i++) {
      final half = 2 + i * 14 ~/ 11;
      final x0 = back ? 27 - half : (i < 2 ? 12 - i : 10);
      final x1 = back ? 27 + half : (i < 2 ? 40 + i : 42);
      for (var x = x0; x < x1; x++) {
        if (i > 5 + (x ~/ 3) % 3) continue;
        final shade = back ? x > 27 + half * .4 : x > 31;
        p.p(x, 14 + i, shade ? _snowSh : _snow);
      }
    }
    p.r(back ? 24 : 12, 13, back ? 6 : 28, 1, _snow);
    for (final (x, w) in back
        ? const [(9, 5), (41, 7)]
        : const [(17, 8), (9, 4), (28, 7), (43, 5)]) {
      p.r(x, w > 6 && !back ? 38 : 42, w, 1, _snow);
    }
  } else if (!back) {
    // Uzun pencerenin çiçekliği.
    p.r(17, 38, 8, 1, l[2]);
    for (var i = 0; i < 4; i++) {
      p.p(17 + i * 2, 37 + i % 2, b[i]);
    }
  }
  p.outline(_k);
  final lx = back ? 8 : 38;
  p.r(lx + 1, 46, 1, 3, _iron);
  _lantern(p, t, lx, 50);
  if (t.dark) {
    p.c.glow(lx + 1.5, 52, 9, 9, _lit, .35);
    p.c.glow(back ? 20 : 26, 35, 13, 9, _lit, .22);
  }
  _tuft(p, t, 13, 66);
  _tuft(p, t, back ? 34 : 41, 66);
}
