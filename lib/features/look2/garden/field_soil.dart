// Sürülmüş tarla (cropPlot) ve ekim yatağı (bed).
//
// Tarla 28 × 12'lik (yanda 12 × 28) bir karodur. Komşusu olan yanda kenar
// yoktur ve karık deseni karo boyunca yinelenir: yan yana ve alt alta konan
// tarlalar tek tarla olur.

import 'dart:math' as math;

import '../../garden/garden_soil.dart' show kPlotE, kPlotN, kPlotS, kPlotW;
import '../../garden/garden_time.dart';
import '../kit.dart';

/// Tuvalin karo çevresindeki payı.
const int _m = 3;

int _mod(int v, int n) => ((v % n) + n) % n;

bool _within(int v, List<(int, int)> spans) =>
    spans.any((s) => v >= s.$1 && v < s.$1 + s.$2);

/// Toprağın üç basamağı: karık, düz yüz, ışık alan sırt.
typedef _Soil = ({Tone furrow, Tone base, Tone lit});

_Soil _soil(int level) => switch (level) {
      5 => (furrow: Tone.wood0, base: Tone.earth0, lit: Tone.earth1),
      4 => (furrow: Tone.earth0, base: Tone.earth1, lit: Tone.earth2),
      _ => (furrow: Tone.earth0, base: Tone.earth1, lit: Tone.earth2),
    };

/// Sırttaki kesik açık çizgiler ve karığı kalınlaştıran kesekler: karık
/// boyunca (28 pikselde yinelenir), iki sıra için ayrı ayrı.
const _dashes = [
  [(2, 6), (13, 4), (21, 5)],
  [(6, 4), (15, 7), (25, 2)],
];
const _clods = [
  [(9, 3), (23, 2)],
  [(3, 2), (17, 3)],
];

/// Bakımsız toprakta karığın kapandığı yerler.
const _gaps = [
  [(5, 4), (18, 5)],
  [(0, 3), (11, 5), (24, 2)],
];

/// Açık yan kenarların dalgası: (başlangıç, uzunluk, kayma). Karonun iki ucu
/// hep sıfırdır, komşunun kenarıyla basamaksız birleşir.
const _jitter = [
  [(4, 5, -1), (14, 4, 1), (21, 4, -1)],
  [(3, 4, 1), (10, 7, -1), (22, 3, 1)],
];

int _jit(int p, int set) {
  for (final (from, len, d) in _jitter[set]) {
    if (p >= from && p < from + len) return d;
  }
  return 0;
}

/// Karık sırasının yeri ve pikselin ona uzaklığı: 0 karık, 1–5 sırt.
(int, int) _row(int across, int along) {
  // Karık düz bir cetvel değil: 28 pikselde bir dalgalanır.
  int at(int k) =>
      4 +
      6 * k +
      (math.sin(2 * math.pi * (along + 9 * (k & 1)) / 28) * .8).round();
  var k = (across / 6).floor() + 1;
  while (at(k) > across) {
    k--;
  }
  return (k & 1, across - at(k));
}

/// Uçlardaki toprak dilleri: sırt dışarı uzar, karık içeri çekilir.
int _tongue(int d) => const [-1, 0, 2, 2, 1, 0][d.clamp(0, 5)];

Art _till(int tw, int th,
    {required int mask,
    required int seed,
    required int level,
    required bool side,
    required bool winter}) {
  final a = Art(tw + _m * 2, th + _m * 2);
  final open = (
    n: mask & kPlotN == 0,
    e: mask & kPlotE == 0,
    s: mask & kPlotS == 0,
    w: mask & kPlotW == 0,
  );
  final soil = _soil(level);
  final framed = level == 5;

  /// Karonun içi ya da açık kenarın dalgasıyla biraz dışı.
  bool covered(int tx, int ty) {
    // Komşu yanında toprak tuvalin sonuna dek sürer; ama benim açık
    // kenarımın hizasına taşmaz, komşunun üstüne kenar çizmez.
    if ((!open.w && tx < 0) || (!open.e && tx >= tw)) {
      if ((open.n && ty < 2) || (open.s && ty >= th - 2)) return false;
    }
    if ((!open.n && ty < 0) || (!open.s && ty >= th)) {
      if ((open.w && tx < 2) || (open.e && tx >= tw - 2)) return false;
    }
    var left = 0, right = tw - 1, top = 0, bottom = th - 1;
    if (!framed) {
      if (side) {
        // Karıklar dikey: diller üst ve alt uçta, yanlar dalgalı.
        final (_, d) = _row(tx.clamp(0, tw - 1), ty);
        top = -_tongue(d);
        bottom = th - 1 + _tongue(d);
        left = _jit(_mod(ty, 28), seed);
        right = tw - 1 + _jit(_mod(ty, 28), 1 - seed);
      } else {
        final (_, d) = _row(ty.clamp(0, th - 1), tx);
        left = -_tongue(d);
        right = tw - 1 + _tongue(d);
        top = _jit(_mod(tx, 28), seed);
        bottom = th - 1 + math.max(0, _jit(_mod(tx, 28), 1 - seed).abs());
      }
    }
    if (open.w && tx < left) return false;
    if (open.e && tx > right) return false;
    if (open.n && ty < top) return false;
    if (open.s && ty > bottom) return false;
    // Köşeler yuvarlanır.
    if (!framed) {
      final dl = open.w ? tx - left : 9, dr = open.e ? right - tx : 9;
      final dt = open.n ? ty - top : 9, db = open.s ? bottom - ty : 9;
      if (math.min(dl, dr) + math.min(dt, db) < 2) return false;
    }
    return true;
  }

  for (var v = 0; v < a.h; v++) {
    for (var u = 0; u < a.w; u++) {
      final tx = u - _m, ty = v - _m;
      if (!covered(tx, ty)) continue;
      final across = side ? tx : ty, along = _mod(side ? ty : tx, 28);
      final (row, d) = _row(across, along);
      var t = soil.base;
      if (d == 0) {
        t = level <= 2 && _within(along, _gaps[row]) ? soil.base : soil.furrow;
      } else if (d == 5 &&
          (level >= 4 || (level == 3 && _within(along, _clods[row])))) {
        t = soil.furrow;
      } else if (d == 2 && _within(along, _dashes[row])) {
        t = level == 1 ? soil.base : soil.lit;
      }
      a.dot(u, v, t);
    }
  }

  // Ayrıntılar karonun içinde kalır, kenara taşıp komşuya değmez.
  void stamp(int tx, int ty, List<String> rows, Map<String, Tone> key) =>
      a.sprite(tx + _m, ty + _m, rows, key);

  const stone = {'h': Tone.stone4, 's': Tone.stone3, 'd': Tone.stone1};
  const weed = {'l': Tone.grass4, 'm': Tone.grass2, 'd': Tone.grass1};
  const crack = {'d': Tone.earth0};
  const dry = {'e': Tone.earth2};
  void spot(int x, int y, List<String> rows, Map<String, Tone> key) =>
      side ? stamp(y, x, rows, key) : stamp(x, y, rows, key);

  if (level == 1) {
    // Eski toprak: kurumuş kabuk, çatlak, taş ve ot.
    final flip = seed == 1;
    for (final (x, y) in flip ? [(4, 1), (19, 7)] : [(14, 2), (2, 7)]) {
      spot(x, y, const ['.eee', 'eeee', 'ee..'], dry);
    }
    for (final (x, y) in flip ? [(12, 6), (23, 1)] : [(8, 6), (22, 1)]) {
      spot(x, y, const ['d...', '.dd.', '...d'], crack);
    }
    spot(flip ? 7 : 18, 8, const ['.hh.', 'hssd', '.dd.'], stone);
    spot(flip ? 16 : 24, flip ? 1 : 6, const ['l.l.', '.mlm', '.dd.'], weed);
  } else if (level == 2) {
    spot(seed == 1 ? 8 : 19, seed == 1 ? 7 : 2, const ['hh.', 'ssd'], stone);
    spot(seed == 1 ? 20 : 5, seed == 1 ? 2 : 7, const ['l.l', 'mdm'], weed);
  } else if (level == 4) {
    // Gübre kırıntıları.
    for (final (x, y) in const [(5, 2), (17, 8), (23, 2), (11, 7)]) {
      spot(x, y, const ['cc', '.d'], const {'c': Tone.wood3, 'd': Tone.wood1});
    }
  }

  if (framed) {
    _frame(a, tw, th, open);
  } else if (level == 4) {
    _stakes(a, tw, th, open);
  }

  if (level <= 3) _edge(a, tw, th, open, seed, side, winter);
  if (level <= 3) _loose(a, tw, th, open, side);

  if (winter) _snow(a, tw, th, side, soil);

  // Ayak satırı boş kalmasın: açık ön kenarda kopuk bir kesek.
  if (open.s) {
    final x = side ? _m + 7 : _m + 16;
    a
      ..rect(x, a.h - 3, 3, 1, soil.base)
      ..rect(x, a.h - 2, 2, 1, framed ? Tone.wood1 : soil.furrow);
  }
  return a;
}

typedef _Open = ({bool n, bool e, bool s, bool w});

/// Kenardan içeri sokulan ot öbekleri (köşe tarlasındaki gibi).
void _edge(
    Art a, int tw, int th, _Open open, int seed, bool side, bool winter) {
  // Kışın tutamlar kar olur: kenarı yine dişler, benek bırakmaz.
  final key = {'d': winter ? Tone.grass3 : Tone.grass2, 'g': Tone.grass3};
  const tuft = ['.d..d', '.dgdg', 'ggggg', '.gg..'];
  const tuftDown = ['.ggg.', 'ggggg', 'd.gdg', '...d.'];
  const tuftSide = ['gg.', 'ggd', 'gg.', 'ggd', 'g..'];
  final xs = seed == 0 ? [5, 18] : [11, 21];
  final ys = seed == 0 ? [3, 19] : [8, 15];
  if (side) {
    if (open.n) a.sprite(_m + 4, 0, tuft, key);
    if (open.s) a.sprite(_m + 2, _m + th - 1, tuftDown, key);
    for (final y in ys) {
      if (open.w) a.sprite(_m - 2, _m + y, tuftSide, key);
      if (open.e) a.sprite(_m + tw - 1, _m + y + 4, tuftSide, key, flip: true);
    }
  } else {
    for (final x in xs) {
      if (open.n) a.sprite(_m + x, _m - 3, tuft, key);
      if (open.s) a.sprite(_m + x - 4, _m + th - 1, tuftDown, key);
    }
    if (open.w) a.sprite(_m - 3, _m + (seed == 0 ? 2 : 6), tuftSide, key);
    if (open.e) {
      a.sprite(_m + tw, _m + (seed == 0 ? 7 : 1), tuftSide, key, flip: true);
    }
  }
}

/// Dışarı saçılmış kesekler.
void _loose(Art a, int tw, int th, _Open open, bool side) {
  const key = {'e': Tone.earth1, 'd': Tone.earth0};
  const clod = ['ee', '.d'];
  if (side) {
    if (open.w) a.sprite(0, _m + 12, clod, key);
    if (open.e) a.sprite(_m + tw + 1, _m + 6, clod, key);
  } else {
    if (open.w) a.sprite(0, _m + 9, clod, key);
    if (open.e) a.sprite(_m + tw + 1, _m + 3, clod, key);
    if (open.n) a.sprite(_m + 13, 0, clod, key);
  }
}

/// 4. seviye: açık köşelere çakılı kazıklar.
void _stakes(Art a, int tw, int th, _Open open) {
  void stake(int x, int y) => a.sprite(x, y, const [
        'hh',
        'ml',
        'ml',
        'dd',
      ], const {
        'h': Tone.wood4,
        'm': Tone.wood3,
        'l': Tone.wood2,
        'd': Tone.wood1,
      });
  const x0 = _m - 1, y0 = _m - 3;
  final x1 = _m + tw - 1, y1 = _m + th - 3;
  if (open.n && open.w) stake(x0, y0);
  if (open.n && open.e) stake(x1, y0);
  if (open.s && open.w) stake(x0, y1);
  if (open.s && open.e) stake(x1, y1);
}

/// 5. seviye: yalnız komşusuz kenarda ince ahşap çerçeve, köşede dikme.
void _frame(Art a, int tw, int th, _Open open) {
  const x0 = _m - 1, y0 = _m - 1;
  final x1 = _m + tw, y1 = _m + th;
  // Komşu yanında çerçeve karonun sınırında biter.
  final from = open.w ? x0 : _m, to = open.e ? x1 : x1 - 1;
  final top = open.n ? y0 : _m, bottom = open.s ? y1 : y1 - 1;
  if (open.w) {
    a
      ..rect(x0 - 1, top, 1, bottom - top + 1, Tone.wood4)
      ..rect(x0, top, 1, bottom - top + 1, Tone.wood2);
  }
  if (open.e) {
    a
      ..rect(x1, top, 1, bottom - top + 1, Tone.wood3)
      ..rect(x1 + 1, top, 1, bottom - top + 1, Tone.wood1);
  }
  if (open.n) {
    a
      ..rect(from, y0 - 1, to - from + 1, 1, Tone.wood4)
      ..rect(from, y0, to - from + 1, 1, Tone.wood2);
  }
  if (open.s) {
    // Öndeki tahtanın ön yüzü görünür: üstü açık, yüzü koyu.
    a
      ..rect(from, y1 - 1, to - from + 1, 1, Tone.wood4)
      ..rect(from, y1, to - from + 1, 1, Tone.wood3)
      ..rect(from, y1 + 1, to - from + 1, 1, Tone.wood1);
    for (var x = from + 8; x < to - 3; x += 11) {
      a.rect(x, y1, 1, 1, Tone.wood1);
    }
  }
  void post(int x, int y) => a.sprite(x, y, const [
        'hhh',
        'mmd',
        'mld',
        'ddd',
      ], const {
        'h': Tone.wood4,
        'm': Tone.wood3,
        'l': Tone.wood2,
        'd': Tone.wood1,
      });
  if (open.n && open.w) post(x0 - 1, y0 - 2);
  if (open.n && open.e) post(x1 - 1, y0 - 2);
  if (open.s && open.w) post(x0 - 1, y1 - 2);
  if (open.s && open.e) post(x1 - 1, y1 - 2);
}

/// Kışın sırtların üstünde ince, uzun, uçları sivri kar şeritleri.
void _snow(Art a, int tw, int th, bool side, _Soil soil) {
  const drifts = [
    [(1, 15), (20, 5)],
    [(3, 6), (13, 13)],
  ];
  for (var v = 0; v < a.h; v++) {
    for (var u = 0; u < a.w; u++) {
      final t = a.at(u, v);
      if (t != soil.base && t != soil.lit) continue;
      final tx = u - _m, ty = v - _m;
      final across = side ? tx : ty, along = _mod(side ? ty : tx, 28);
      final (row, d) = _row(across, along);
      for (final (from, len) in drifts[row]) {
        final i = _mod(along - from, 28);
        if (i >= len) continue;
        final end = math.min(i, len - 1 - i);
        if (d == 2 || (d == 1 && end >= 3 && i < len ~/ 2 + 2)) {
          a.dot(u, v, Tone.cream);
        }
        if (d == 3 && end >= 2) a.dot(u, v, Tone.stone4);
      }
    }
  }
}

/// `cropPlot`: [variant] komşuluk (alt dört bit) ve kenar biçimi (16).
Piece plotPiece(int variant, int dir, int level, GardenSeason s) {
  final side = dir == 1;
  final seed = ((variant >> 4) + (dir == 2 ? 1 : 0)) & 1;
  final a = _till(side ? 12 : 28, side ? 28 : 12,
      mask: variant & 15,
      seed: seed,
      level: level,
      side: side,
      winter: s == GardenSeason.winter);
  // Ayak satırı karonun iki piksel altındadır (eski toprağın hizası).
  return Piece(a, ax: side ? 9 : 17, ay: a.h - 2, tall: 0, wild: true);
}

/// Yatağın toprağı: alçak, çerçevesiz bir sırt. Uçlar saçak saçaktır ve
/// tarlanın karığına karışır; dibinde yalnız kesik gölge vardır, dış hat yok.
/// L ışık alan kesek, l üst yüz, m karışan etek, d gölge.
const _ridge = [
  '..............................',
  '........ll.....lll.....ll.....',
  '.....lLLLLlllLLLllllLLLlll....',
  '...LLLllllllllllllllllLLLll...',
  'llllllllmmlllllllmmlllllll....',
  '..ddllllllllllllllllllllllllll',
  '....llllllllllllllllllllllddd.',
  '.lllllLLlmmmmllllllmmlllll....',
  'ddlllllllllllllllLLlllllllll..',
  '..mmllllllllllllllllllllmmllll',
  '...mmmmmmllmmmmmmllmmmmmmmmdd.',
  '..dddddddmmmddddddmmmdddddm...',
  '......dd....dddd......ddd.....',
  '..............................',
];

const _ridgeKey = {
  'L': Tone.earth3,
  'l': Tone.earth2,
  'm': Tone.earth1,
  'd': Tone.earth0,
};

/// İki sıra filizin (kışın kuru sap ve yaprağın) yerleri: sol üst köşe.
const _backRow = [(5, 3), (12, 2), (18, 3), (23, 2)];
const _frontRow = [(3, 7), (9, 8), (16, 7), (22, 8)];

const _sprout = ['hh.ll', '.mmm.', '..dd.'];
const _sproutSmall = ['.....', '.hll.', '..mm.'];

/// `bed`: alçak toprak sırtı, iki sıra küçük filiz.
Piece bedPiece(int dir, GardenSeason s) {
  final side = dir == 1, winter = s == GardenSeason.winter;
  var a = Art(30, 14)..sprite(0, 0, _ridge, _ridgeKey);
  // Yan duran yatak: ışık solda, gölge sağda kalacak biçimde döndürülür.
  if (side) {
    final turned = Art(16, 30);
    for (var y = 0; y < a.h; y++) {
      for (var x = 0; x < a.w; x++) {
        turned.dot(y + 1, x, a.at(x, y));
      }
    }
    a = turned;
  }
  // Üstündekiler döndürülmez: hep dik durur.
  void put(int x, int y, List<String> rows, Map<String, Tone> key) =>
      a.sprite(side ? y + 1 : x, side ? x : y, rows, key);

  if (winter) {
    // Yalnız sırtın tepesinde kesik kesik ince kar.
    for (final (x, y, w) in const [
      (5, 2, 7),
      (15, 2, 7),
      (2, 4, 4),
      (22, 5, 5),
    ]) {
      put(x, y, ['c' * w], const {'c': Tone.cream});
      put(x + 1, y + 1, ['s' * (w - 2)], const {'s': Tone.stone4});
    }
    // Kuru saplar.
    for (final (x, y) in const [(7, 4), (19, 3), (14, 8)]) {
      put(x, y - 1, const [
        'h..h',
        '.ww.',
        '.w..',
        '.dd.',
      ], const {
        'h': Tone.wood4,
        'w': Tone.wood2,
        'd': Tone.earth0,
      });
    }
    // Kışlık yeşil yaprak: üç küçük demet.
    for (final (x, y) in const [(11, 3), (4, 7), (20, 8)]) {
      put(x, y, const [
        '.hh..',
        'hlmll',
        '.mmm.',
        '..dd.',
      ], const {
        'h': Tone.leaf4,
        'l': Tone.leaf3,
        'm': Tone.leaf2,
        'd': Tone.earth0,
      });
    }
  } else {
    // Çimen tonları: sonbaharda yaprak gibi kızarmaz, solgun yeşil kalır.
    // Boyları bir olmasın: her sırada iri ve ufak filiz sırayla.
    for (final (i, (x, y)) in const [..._backRow, ..._frontRow].indexed) {
      put(x, y, i % 3 == 1 ? _sproutSmall : _sprout, const {
        'h': Tone.grass4,
        'l': Tone.grass3,
        'm': Tone.grass1,
        'd': Tone.earth0,
      });
    }
  }
  // Kışın mevsim renkleri kullanılmaz: kışlık yaprak yeşil kalsın (kış
  // paleti yaprağı maviye çeker). Toprak tonu tarlanınkine yakındır.
  return Piece(a,
      ax: side ? 8 : 15, ay: side ? 28 : 12, tall: 0, wild: !winter);
}
