// Çardak (56 × 64): altıgen, hikâyenin düğün yeri. Yön 0'da açık yüz bize
// bakar, yön 1'de bir köşesi, yön 2'de arkası.

import '../kit.dart';
import 'retreat_kit.dart';

const int _w = 56, _h = 64;

typedef _Spot = (int, int);

/// Seviyenin malzemesi: (dikme, çatı, taban).
(Mat, Mat, Mat) _look(int level) => switch (level) {
      1 => (kWorn, kWorn, kWorn),
      2 => (kWood, kDark, kWood),
      3 => (kWood, kTile, kWood),
      4 => (kPaint, kTile, kStone),
      _ => (kPaint, kSlate, kStone),
    };

/// Bir yönün yerleşimi.
class _Plan {
  const _Plan(
      {required this.floor,
      required this.back,
      required this.front,
      required this.backRails,
      required this.frontRails,
      required this.eave,
      required this.lamp,
      this.step});

  /// Taban altıgeni, sol köşeden saat yönünün tersine.
  final List<_Spot> floor;

  /// Dikmelerin tabanı (orta sütun, son satır).
  final List<_Spot> back, front;
  final List<(_Spot, _Spot)> backRails, frontRails;

  /// Saçak köşeleri, soldan sağa.
  final List<_Spot> eave;
  final _Spot lamp;

  /// Girişin önündeki basamak (sol, sağ, üst).
  final (int, int, int)? step;
}

const _flatFloor = <_Spot>[
  (2, 53), (15, 59), (41, 59), (54, 53), (41, 47), (15, 47), //
];
const _flatBack = <_Spot>[(21, 49), (35, 49)];
const _flatFront = <_Spot>[(5, 53), (16, 58), (40, 58), (51, 53)];
const _flatEave = <_Spot>[(1, 26), (15, 31), (41, 31), (55, 26)];

const _front = _Plan(
  floor: _flatFloor,
  back: _flatBack,
  front: _flatFront,
  backRails: [
    ((6, 52), (20, 49)),
    ((22, 49), (34, 49)),
    ((36, 49), (50, 52)),
  ],
  frontRails: [((6, 53), (15, 57)), ((41, 57), (50, 53))],
  eave: _flatEave,
  lamp: (27, 31),
  step: (20, 36, 60),
);

const _back = _Plan(
  floor: _flatFloor,
  back: _flatBack,
  front: _flatFront,
  backRails: [((6, 52), (20, 49)), ((36, 49), (50, 52))],
  frontRails: [
    ((6, 53), (15, 57)),
    ((17, 58), (39, 58)),
    ((41, 57), (50, 53)),
  ],
  eave: _flatEave,
  lamp: (27, 31),
);

const _side = _Plan(
  floor: [(3, 56), (28, 61), (53, 56), (53, 50), (28, 45), (3, 50)],
  back: [(10, 49), (33, 47), (46, 49)],
  front: [(5, 55), (25, 60), (51, 55)],
  backRails: [
    ((6, 50), (9, 49)),
    ((11, 49), (32, 47)),
    ((34, 47), (45, 49)),
  ],
  frontRails: [((6, 55), (24, 59))],
  eave: [(1, 28), (26, 33), (55, 28)],
  lamp: (37, 31),
  step: (33, 45, 60),
);

int _lerp(_Spot a, _Spot b, int x) =>
    (a.$2 + (b.$2 - a.$2) * (x - a.$1) / (b.$1 - a.$1)).round();

/// Saçağın [x] sütunundaki satırı.
int _eaveAt(List<_Spot> eave, int x) {
  for (var i = 0; i + 1 < eave.length; i++) {
    if (x <= eave[i + 1].$1 || i + 2 == eave.length) {
      return _lerp(eave[i], eave[i + 1], x);
    }
  }
  return eave.last.$2;
}

void _floor(Art a, _Plan p, Mat m, int level) {
  final f = p.floor;
  a.poly([for (final (x, y) in f) (x, y)], m.mid);
  // Arka yarı loş; tahtaların derzi ya da taşın fugası.
  for (var y = 45; y < _h; y++) {
    for (var x = 0; x < _w; x++) {
      if (a.at(x, y) != m.mid) continue;
      if (y < 51) a.dot(x, y, m.low);
      final joint = level >= 4
          ? (y % 4 == 0 || (x + (y ~/ 4).isEven.hashCode) % 13 == 0)
          : y % 3 == 0;
      if (joint) a.dot(x, y, y < 51 ? m.deep : m.low);
    }
  }
  // Ön yüz: altıgenin alt kenarları boyunca.
  final under = f.length == 6 && p.eave.length == 4
      ? [(f[0], f[1]), (f[1], f[2]), (f[2], f[3])]
      : [(f[0], f[1]), (f[1], f[2])];
  for (final (i, (from, to)) in under.indexed) {
    final side = under.length == 3 ? i - 1 : (i == 0 ? -1 : 1);
    final face = side < 0
        ? m.mid
        : side == 0
            ? m.low
            : m.deep;
    a.poly([
      (from.$1, from.$2),
      (to.$1, to.$2),
      (to.$1, to.$2 + 4),
      (from.$1, from.$2 + 4),
    ], face);
    for (var x = from.$1; x < to.$1; x++) {
      final y = _lerp(from, to, x);
      a.dot(x, y, m.hi);
      a.dot(x, y + 3, m.deep);
      // Arkadan bakınca basamak yok: taban bir satır daha iner.
      if (side == 0 && p.step == null) a.dot(x, y + 4, m.deep);
      if (level >= 4 && x % 9 == i * 3 % 9) {
        a.rect(x, y + 1, 1, 2, m.deep);
      }
    }
  }
}

void _step(Art a, (int, int, int) step, Mat m, S s) {
  final (l, r, y) = step;
  a.rect(l, y, r - l, 1, m.hi);
  a.rect(l, y + 1, r - l, 2, m.mid);
  a.rect(l, y + 3, r - l, 1, m.deep);
  a.rect(r - 2, y + 1, 2, 2, m.low);
  if (s == S.winter) snowRun(a, l + 1, y, r - 3, y, seed: 3);
}

/// Çatı: dilimler, sıra çizgileri, sırtlar ve saçak.
Art _roof(_Plan p, Mat m, int level, S s) {
  final a = Art(_w, _h);
  final eave = p.eave;
  const apex = (28, 7);
  // Yan kenarlar içe kavisli: tepe sivri, saçak yayvan.
  final left = eave.first, right = eave.last;
  final shape = <(num, num)>[
    (left.$1, left.$2),
    for (final e in eave.skip(1).take(eave.length - 2)) (e.$1, e.$2 + 1),
    (right.$1 + 1, right.$2),
    (right.$1 - 8, right.$2 - 7),
    (right.$1 - 18, right.$2 - 14),
    (apex.$1 + 3, apex.$2),
    (apex.$1 - 2, apex.$2),
    (left.$1 + 18, left.$2 - 14),
    (left.$1 + 8, left.$2 - 7),
  ];
  a.poly(shape, m.mid);
  final flat = eave.length == 4;
  // Sırtlar: tepeden saçak köşelerine.
  final ribs = flat ? [eave[1], eave[2]] : [eave[1]];
  double ribX(_Spot foot, int y) =>
      apex.$1 + (foot.$1 - apex.$1) * (y - apex.$2) / (foot.$2 - apex.$2);
  for (var y = 0; y < _h; y++) {
    for (var x = 0; x < _w; x++) {
      if (a.at(x, y) == Tone.none) continue;
      var face = 0; // 0 sol (ışıkta), 1 ön, 2 sağ (gölgede)
      for (final r in ribs) {
        if (x >= ribX(r, y)) face++;
      }
      if (!flat && face == 1) face = 2;
      final base = face == 0
          ? m.mid
          : face == 1
              ? m.mid
              : m.low;
      final line = face == 2 ? m.deep : m.low;
      final d = _eaveAt(eave, x) - y;
      var t = base;
      if (d % 5 == 4) {
        t = line;
      } else if (level >= 3 && (x + (d ~/ 5) * 3) % 6 == 0 && d % 5 >= 2) {
        t = line;
      } else if (level < 3 && (x + (d ~/ 5) * 4) % 7 == 0) {
        t = line;
      }
      if (face == 0 && d % 5 == 3) t = m.hi;
      a.dot(x, y, t);
    }
  }
  // Sırt çizgileri: soldaki parlar, sağdaki koyu.
  for (final (i, r) in ribs.indexed) {
    for (var y = apex.$2 + 1; y <= r.$2; y++) {
      final x = ribX(r, y).round();
      a.dot(x, y, i == 0 ? m.hi : m.mid);
      a.dot(x + 1, y, i == 0 ? m.low : m.deep);
    }
  }
  // Dış kenar ve saçak tahtası.
  for (var x = left.$1; x <= right.$1; x++) {
    final y = _eaveAt(eave, x);
    final shade = x > 41;
    a.dot(x, y - 1, shade ? m.mid : m.hi);
    a.dot(x, y, shade ? m.deep : m.low);
    a.dot(x, y + 1, m.deep);
  }
  for (var y = 0; y < _h; y++) {
    var x = 0;
    while (x < _w && a.at(x, y) == Tone.none) {
      x++;
    }
    var end = _w - 1;
    while (end > x && a.at(end, y) == Tone.none) {
      end--;
    }
    if (x >= _w || y > 24) continue;
    a.dot(x, y, m.hi);
    a.dot(end, y, m.deep);
  }
  if (level == 1) _patches(a);
  if (s == S.winter) _snow(a, p, apex.$2);
  _crown(a, level, s);
  return a;
}

/// İlk seviye: kayıp padavraların yerinde karanlık, üstüne çakılmış tahta.
void _patches(Art a) {
  a.sprite(33, 18, const [
    '..kkk.',
    '.kkkkk',
    'kkkrkk',
    'kkkrk.',
    '.kk...',
  ], const {
    'k': Tone.wood0,
    'r': Tone.wood2
  });
  a.sprite(13, 17, const [
    '......aab',
    '...aabbbc',
    'aabbbcc..',
    'bbcc.....',
  ], const {
    'a': Tone.wood4,
    'b': Tone.wood3,
    'c': Tone.wood1
  });
  a.dot(15, 19, Tone.ink);
  a.dot(20, 17, Tone.ink);
}

void _snow(Art a, _Plan p, int top) {
  final eave = p.eave;
  const wave = [0, 1, 2, 2, 1, 0, 0, 1, 3, 2, 1, 0, 1, 1, 2, 1];
  // Gölge, çatının sağ sırtını izler; öteki sırt karın altından belli olur.
  final flat = eave.length == 4;
  double ribX(_Spot foot, int y) =>
      28 + (foot.$1 - 28) * (y - top) / (foot.$2 - top);
  final dark = flat ? eave[2] : eave[1];
  for (var x = 0; x < _w; x++) {
    var y0 = 0;
    while (y0 < _h && a.at(x, y0) == Tone.none) {
      y0++;
    }
    if (y0 >= _h) continue;
    final low = _eaveAt(eave, x);
    final edge = y0 + ((low - y0) * .5).round() + wave[x % 16];
    var shade = false;
    for (var y = y0; y <= edge && y < low - 2; y++) {
      shade = x >= ribX(dark, y);
      var t = shade && y > y0 + 1 ? Tone.stone4 : Tone.cream;
      if (flat && x == ribX(eave[1], y).round() + 1 && y > top + 3) {
        t = Tone.stone4;
      }
      if (y >= edge - 1) t = shade ? Tone.water3 : Tone.stone4;
      a.dot(x, y, t);
    }
    // Saçak dudağındaki yumuşak kar.
    final lip = wave[(x + 5) % 16];
    a.dot(x, low - 1, Tone.cream);
    a.dot(x, low, shade ? Tone.stone4 : Tone.cream);
    if (lip > 0) a.dot(x, low + 1, Tone.stone4);
    if (lip > 2) a.dot(x, low + 2, Tone.water3);
  }
}

/// Tepe: topuz, demir alem ya da küçük fener kulesi.
void _crown(Art a, int level, S s) {
  switch (level) {
    case 1:
      // Yamuk bir kazık ucu.
      a.sprite(27, 3, const ['.ab', '.ab', 'ab.', 'abc'],
          const {'a': Tone.earth3, 'b': Tone.earth1, 'c': Tone.earth0});
    case 2:
      a.sprite(25, 3, const [
        '..ab..',
        '.aabb.',
        '.abbc.',
        'abbbbc',
        '.cccc.',
      ], const {
        'a': Tone.wood4,
        'b': Tone.wood3,
        'c': Tone.wood1
      });
    case 3 || 4:
      a.sprite(25, 1, const [
        '..ab..',
        '..bc..',
        '.aabb.',
        'aabbbc',
        '.abbc.',
        '..bc..',
        'aabbbc',
      ], const {
        'a': Tone.roof3,
        'b': Tone.roof2,
        'c': Tone.roof0
      });
    default:
      // Sekizgen küçük kule: kemerli pencere, külah, demir alem.
      a.sprite(22, 0, const [
        '......k.....',
        '.....kkk....',
        '.....332....',
        '....33221...',
        '...3322211..',
        '..322222111.',
        '.00000000000',
        '..PPqqqqqr..',
        '..Pq0q0q0r..',
        '..Pqgqgqgr..',
        '..Pqgqgqgr..',
        '.PPqqqqqqrr.',
      ], const {
        'k': Tone.stone1,
        '3': Tone.stone3,
        '2': Tone.stone2,
        '1': Tone.stone1,
        '0': Tone.stone0,
        'P': Tone.plaster3,
        'q': Tone.plaster2,
        'r': Tone.plaster1,
        'g': Tone.glow0,
      });
  }
  if (s == S.winter) {
    if (level == 5) {
      a.sprite(24, 3, const ['...cc...', '.cccccs.', 'cccccsss'],
          const {'c': Tone.cream, 's': Tone.stone4});
    } else {
      a.sprite(26, level == 1 ? 2 : 1, const ['.cc.', 'cccs'],
          const {'c': Tone.cream, 's': Tone.stone4});
    }
  }
}

/// Dikme ve üstündeki destek dirsekleri.
void _column(Art a, _Spot at, _Plan p, Mat m, int level, {bool lean = false}) {
  final (x, y) = at;
  final top = _eaveAt(p.eave, x) + 1;
  final w = level == 1 ? 2 : 3;
  post(a, x - 1, lean ? (top + y) ~/ 2 : top, y, m, w);
  if (lean) post(a, x, top, (top + y) ~/ 2, m, w);
  if (level >= 4) {
    // Başlık ve kaide.
    a.rect(x - 2, y - 2, 5, 3, m.mid);
    a.rect(x - 2, y - 2, 4, 1, m.hi);
    a.rect(x - 2, y, 5, 1, m.deep);
    a.rect(x - 2, top + 3, 5, 2, m.hi);
    a.rect(x - 2, top + 4, 5, 1, m.low);
  }
  if (level >= 3) {
    final rise = level >= 4 ? const [7, 5, 3, 2, 1, 1] : const [3, 2, 1];
    for (final dir in [
      if (x > p.front.first.$1) -1,
      if (x < p.front.last.$1) 1,
    ]) {
      var from = rise.first + 1;
      for (var k = 0; k < rise.length; k++) {
        final bx = x + dir * (2 + k);
        final eave = _eaveAt(p.eave, bx) + 1;
        for (var y = rise[k]; y <= from; y++) {
          a.dot(bx, eave + y, dir < 0 ? m.mid : m.low);
        }
        from = rise[k];
      }
    }
  }
}

/// Dikmeye dolanarak tırmanan sarmaşık: dipten [top]'a.
void _twine(Art a, int x, int from, int top, S s, {bool roses = false}) {
  final path = <(int, int)>[];
  final bunches = <(int, int)>[];
  var side = 1;
  for (var y = from; y > top; y -= 5, side = -side) {
    path.add((x + side, y));
    bunches.add((x - 2 + side * 2, y - 3));
  }
  path.add((x, top));
  bunches.add((x - 1, top - 1));
  climber(a, path, bunches, s, roses: roses);
}

/// Saçağın altında sarkan çelenk: iki dikme arasında tek kavis.
void _swag(Art a, int x0, int x1, int y, S s, {bool roses = false}) {
  final path = <(int, int)>[
    for (var i = 0; i <= 6; i++)
      (
        x0 + (x1 - x0) * i ~/ 6,
        y + const [0, 2, 3, 4, 3, 2, 0][i],
      )
  ];
  climber(a, path, [for (final (px, py) in path) (px - 2, py - 2)], s,
      roses: roses);
}

Art gazebo(int dir, int level, S s) {
  final (wood, roof, base) = _look(level);
  final plan = switch (dir) { 1 => _side, 2 => _back, _ => _front };
  final a = Art(_w, _h);
  _floor(a, plan, base, level);

  // Arka yüz: bir basamak koyu, içerisi derin görünür.
  for (final (from, to) in plan.backRails) {
    rail(a, from, to, dim(wood),
        h: 8, step: level >= 3 ? 3 : 5, lattice: level == 5);
  }
  for (final (x, y) in plan.back) {
    post(a, x - 1, _eaveAt(plan.eave, x) + 1, y, dim(wood), 2);
  }
  // Saçağın altındaki karanlık ve arka kiriş.
  for (var x = plan.eave.first.$1 + 2; x < plan.eave.last.$1 - 1; x++) {
    final y = _eaveAt(plan.eave, x) + 1;
    a.rect(x, y + 1, 1, 2, dim(wood).deep);
    a.dot(x, y + 3, dim(wood).low);
  }

  for (final (i, (from, to)) in plan.frontRails.indexed) {
    rail(a, from, to, wood,
        h: 9,
        step: level >= 3 ? 3 : 4,
        gap: level == 1 && i == 1 ? 1 : null,
        lattice: level == 5);
    if (s == S.winter) {
      snowRun(a, from.$1 + 1, from.$2 - 9, to.$1 - 1, to.$2 - 9, seed: i);
    }
  }
  for (final (i, spot) in plan.front.indexed) {
    _column(a, spot, plan, wood, level, lean: level == 1 && i == 0);
  }
  if (plan.step case final step?) _step(a, step, base, s);

  a.blit(_roof(plan, roof, level, s), 0, 0);

  final (lx, ly) = plan.lamp;
  if (level >= 3) hangLantern(a, lx, ly + 2, s, chain: level == 5 ? 2 : 4);
  if (level == 1) {
    // Dipten sarkan cılız bir sarmaşık ve kopmuş tahta.
    climber(a, const [(6, 58), (4, 48), (7, 40)], const [(2, 46), (4, 39)], s);
    a.line(42, 62, 50, 60, Tone.earth1);
    a.line(42, 63, 50, 61, Tone.earth0);
  }
  if (level >= 3) {
    final roses = level == 5;
    final (x, y) = plan.front.first;
    final top = _eaveAt(plan.eave, x);
    _twine(a, x, y - 1, level == 3 ? top + 8 : top, s, roses: roses);
    climber(a, [(x, top), (x + 5, top + 1), (x + 9, top + 3)],
        [(x + 2, top - 1), if (level >= 4) (x + 7, top + 1)], s,
        roses: roses);
  }
  if (level == 5) {
    final (x, y) = plan.front.last;
    _twine(a, x, y - 1, _eaveAt(plan.eave, x), s, roses: true);
    // Giriş kirişinden sarkan çelenkler.
    final posts = plan.front;
    for (var i = 0; i + 1 < posts.length; i++) {
      if (i != posts.length ~/ 2 - 1 && posts.length == 4) continue;
      final (x0, _) = posts[i];
      final (x1, _) = posts[i + 1];
      _swag(a, x0 + 1, x1 - 1, _eaveAt(plan.eave, (x0 + x1) ~/ 2) + 1, s,
          roses: true);
    }
  }
  foot(a, plan.front.first.$1 - 3, _h - 3, s);
  foot(a, plan.front.last.$1, _h - 4, s, 1);
  return a;
}
