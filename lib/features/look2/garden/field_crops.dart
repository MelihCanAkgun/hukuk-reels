// Ekinler: 28 × 24, iki sıra. Arka sıranın kökü y=16, öndekinin y=22.
//
// Yan dönmüş tarlada oyun resmi ortadan ikiye böler (sol yarı arkada); bu
// yüzden her yarıda kendi başına duran bitkiler vardır. Salınımı motor
// yapar; ekin mevsimle renk değiştirmez.

import '../../garden/garden_time.dart';
import '../kit.dart';

const int _back = 16, _front = 22;

/// Kökü [root] satırında duran resim.
void _plant(Art a, int x, int root, List<String> rows, Map<String, Tone> key,
        {bool flip = false}) =>
    a.sprite(x, root - rows.length + 1, rows, key, flip: flip);

/// Bitkinin dibindeki koyu toprak: tarlaya oturtur.
void _foot(Art a, int x, int y, int w) => a
  ..rect(x, y, w, 1, Tone.earth0)
  ..rect(x + 1, y + 1, w - 2, 1, Tone.earth0);

const _green = {
  'h': Tone.leaf4,
  'l': Tone.leaf3,
  'm': Tone.leaf2,
  'd': Tone.leaf1,
};

// ── 0: yeni ekilmiş ────────────────────────────────────────────────────────

Tone _seedTone(String crop) => switch (crop) {
      'tomato' => Tone.roof4,
      'strawberry' => Tone.bloom2,
      'pumpkin' => Tone.cream,
      _ => Tone.gold2,
    };

void _sown(Art a, String crop) {
  final key = {
    'h': Tone.earth3,
    'm': Tone.earth2,
    'd': Tone.earth0,
    's': _seedTone(crop),
  };
  const mound = ['..hh..', '.hmmm.', 'dddddd'];
  const seeded = ['..ss..', '.hmmm.', 'dddddd'];
  for (final (i, (x, y)) in const [
    (1, _back), (8, _back), (16, _back), (22, _back), //
    (4, _front), (11, _front - 1), (19, _front),
  ].indexed) {
    _plant(a, x, y, i.isEven ? seeded : mound, key);
  }
}

// ── Buğday ─────────────────────────────────────────────────────────────────

const _ripe = {
  'a': Tone.gold2, // ışıklı tane ve kılçık
  'b': Tone.gold1,
  'c': Tone.gold0,
  's': Tone.earth2, // gölgede kalan sap
  'k': Tone.earth1, // demet dibi
};

/// İki ayrı buğday demeti (köşedekiler): sağa yatık başaklar.
const _sheafA = [
  '.....a.....',
  '..a..ab....',
  '.ab..abc.a.',
  '.abc.abc.ab',
  '.abcaabcabc',
  'a.bcabbcabc',
  'abccabcsabc',
  'abcscabcbcs',
  '.bcsbcbcscs',
  '.scsscscss.',
  '..ssksskss.',
  '..kkkkkkkk.',
];
const _sheafB = [
  '...........',
  '...a...a...',
  '..ab..ab...',
  '..abc.abca.',
  '.aabc.abcab',
  '.abbcaabcbc',
  '.abcsabcsbc',
  'abccsabcsc.',
  '.bcsscbcss.',
  '.csscsscs..',
  '..sksskss..',
  '..kkkkkkk..',
];

const _youngA = [
  '....h......',
  '.h..hl..h..',
  '.hl.hl.hl..',
  '..hl.hlhl.h',
  'h.hlmhl.lhl',
  '.lmhlmlmhm.',
  '..lmmlmmlm.',
  '...mmdmmd..',
  '..ddddddd..',
];
const _youngB = [
  '......h....',
  '..h...hl.h.',
  '..hl.hl.hl.',
  'h..hlhl.hl.',
  '.lh.hmlhlm.',
  '..hlmlmhm..',
  '..mlmmlmm..',
  '...dmmdm...',
  '..ddddddd..',
];

void _wheat(Art a, int stage) {
  if (stage == 1) {
    const blade = ['h...h', '.h.l.', '.lhl.', '..m..'];
    const small = ['...h.', 'h.l..', '.lm..', '..m..'];
    for (final (i, x) in const [0, 7, 14, 21].indexed) {
      _plant(a, x + 1, _back, i.isEven ? blade : small, _green);
    }
    for (final (i, x) in const [3, 10, 17, 23].indexed) {
      _plant(a, x, _front, i.isOdd ? blade : small, _green);
    }
    return;
  }
  final young = stage == 2;
  final key = young
      ? const {
          'h': Tone.leaf4,
          'l': Tone.leaf3,
          'm': Tone.leaf2,
          'd': Tone.leaf1,
        }
      : _ripe;
  final (one, two) = young ? (_youngA, _youngB) : (_sheafA, _sheafB);
  _plant(a, -1, _back, two, key);
  _plant(a, 17, _back, two, key);
  _plant(a, 8, _back - 1, one, key);
  _plant(a, 2, _front + 1, one, key);
  _plant(a, 16, _front, one, key);
  _plant(a, 10, _front, two, key);
}

// ── Havuç ──────────────────────────────────────────────────────────────────

const _frondBig = [
  '.h...h...',
  '.lh..lh.h',
  'h.lh.l.hl',
  '.h.llmhl.',
  'h.lhmlm.h',
  '.llmmmlhl',
  '..mlmlmm.',
  '...mmmm..',
];
const _frondMid = [
  '..h...h..',
  'h.lh.hl.h',
  '.lhl.lhl.',
  '..lmhml..',
  '...mmm...',
];
const _frondSmall = ['h.h.h', '.lhl.', '..m..'];

/// Topraktan çıkan turuncu omuz.
const _shoulder = ['.aa.', 'abbc', 'abbc', '.bc.'];
const _carrotKey = {'a': Tone.gold1, 'b': Tone.gold0, 'c': Tone.wood3};

void _carrot(Art a, int stage) {
  final art = switch (stage) {
    1 => _frondSmall,
    2 => _frondMid,
    _ => _frondBig,
  };
  void one(int x, int y, {bool flip = false}) {
    final w = art.first.length;
    if (stage == 3) {
      _foot(a, x + 2, y, 5);
      _plant(a, x, y - 3, art, _green, flip: flip);
      _plant(a, x + 2, y, _shoulder, _carrotKey);
    } else {
      _plant(a, x + (9 - w) ~/ 2, y, art, _green, flip: flip);
    }
  }

  for (final (i, x) in const [-1, 7, 15, 21].indexed) {
    one(x, _back, flip: i.isOdd);
  }
  for (final (i, x) in const [3, 11, 18].indexed) {
    one(x, _front, flip: i.isEven);
  }
}

// ── Mısır ──────────────────────────────────────────────────────────────────

const _cornTall = [
  '.....t.....',
  '....tT.....',
  '.....tT....',
  '.....l.....',
  '..hh.lm....',
  '.hllhlm....',
  '.ll.llmhhh.',
  'll...lmlllh',
  'd....lm..ll',
  '....aklm..d',
  '....akcm...',
  '.hh.akclhh.',
  'hllhlkclllh',
  'll.llllm.ll',
  'd...hlmak.d',
  '.....lmakh.',
  '.hhh.lmkch.',
  'hlllllm.h..',
  'l..dllm....',
  '....dmmd...',
];
const _cornBack = [
  '.....t.....',
  '....tT.....',
  '.....tT....',
  '.....l.....',
  '..hh.lm.hh.',
  '.hllhlmhllh',
  '.ll.llmll.l',
  'd...aklm..d',
  '....akcm...',
  '.hhhakclhh.',
  'hll.llmaklh',
  'l...hlmakll',
  'd....lmkc.d',
  '....dmmd...',
];
const _cornHalf = [
  '.....h.....',
  '....hl.....',
  '..hh.lm.hh.',
  '.hllhlmhllh',
  '.ll.llmll.l',
  'd....lm...d',
  '.hhh.lm....',
  'hlllllm.hh.',
  'l..dllmhllh',
  'd....lmll.l',
  '....dmmd..d',
];
const _cornShoot = [
  '..h..',
  '..hl.',
  'h.l..',
  '.hl.h',
  '..lh.',
  '..m..',
];
const _cornKey = {
  'h': Tone.leaf4,
  'l': Tone.leaf3,
  'm': Tone.leaf2,
  'd': Tone.leaf1,
  't': Tone.earth3,
  'T': Tone.earth2,
  'a': Tone.gold2,
  'k': Tone.gold1,
  'c': Tone.gold0,
};

void _corn(Art a, int stage) {
  if (stage == 1) {
    for (final (i, x) in const [2, 9, 16, 22].indexed) {
      _plant(a, x, _back, _cornShoot, _green, flip: i.isOdd);
    }
    for (final (i, x) in const [5, 13, 20].indexed) {
      _plant(a, x, _front, _cornShoot, _green, flip: i.isEven);
    }
    return;
  }
  final back = stage == 2 ? _cornHalf : _cornBack;
  final front = stage == 2 ? _cornHalf : _cornTall;
  _plant(a, 5, _back, back, _cornKey);
  _plant(a, 17, _back, back, _cornKey, flip: true);
  _foot(a, 2, _front - 1, 6);
  _foot(a, 14, _front - 1, 6);
  _plant(a, -1, _front, front, _cornKey);
  _plant(a, 11, _front, front, _cornKey, flip: true);
}

// ── Domates ────────────────────────────────────────────────────────────────

const _tomato = [
  '....W....',
  '....w....',
  '..h.w.h..',
  '.hllmhll.',
  '.mrRmmlm.',
  '.rRrsm.h.',
  '..rsmhhll',
  'hh.wmlrRm',
  'hllm.mRrs',
  '.mlmwmrs.',
  '.hrRmhll.',
  'hrRrslllm',
  '.lrsmmm..',
  '..mmwm...',
  '....w....',
];
const _tomatoHalf = [
  '....W....',
  '....w....',
  '....w....',
  '..h.w.h..',
  '.hllmhll.',
  '..mlamlm.',
  '.hh.wm...',
  '.hllmhhl.',
  '..mlmlll.',
  '...mwmm..',
  '....w....',
];
const _tomatoShoot = [
  '....W....',
  '....w....',
  '.h..w..h.',
  '.hlhwhll.',
  '..lmmml..',
  '....m....',
];
const _tomatoKey = {
  'W': Tone.wood4,
  'w': Tone.wood3,
  'h': Tone.leaf4,
  'l': Tone.leaf3,
  'm': Tone.leaf2,
  'R': Tone.roof4,
  'r': Tone.roof3,
  's': Tone.roof2,
  'a': Tone.gold1, // çiçek
};

void _tom(Art a, int stage) {
  final art = switch (stage) {
    1 => _tomatoShoot,
    2 => _tomatoHalf,
    _ => _tomato,
  };
  _plant(a, 6, _back, art, _tomatoKey);
  _plant(a, 18, _back, art, _tomatoKey, flip: true);
  _foot(a, 1, _front - 1, 7);
  _foot(a, 14, _front - 1, 7);
  _plant(a, 0, _front, art, _tomatoKey, flip: true);
  _plant(a, 13, _front, art, _tomatoKey);
}

// ── Çilek ──────────────────────────────────────────────────────────────────

const _berry = [
  '...hh....',
  '.hhllhh..',
  'hllmhlllh',
  'lmmhllmml',
  '.mrRmmrR.',
  '.rrrsmrrs',
  '..rs...s.',
];
const _berryFlower = [
  '...hh....',
  '.hhllhc..',
  'hcllhlcgc',
  'lgchllmcl',
  '.cmmmmmm.',
  '..m.m.m..',
];
const _berryShoot = ['.h.h.', 'hlhlh', '..m..'];
const _berryKey = {
  'h': Tone.leaf4,
  'l': Tone.leaf3,
  'm': Tone.leaf2,
  'R': Tone.roof4,
  'r': Tone.roof3,
  's': Tone.roof2,
  'c': Tone.cream,
  'g': Tone.gold1,
};

void _strawberry(Art a, int stage) {
  final art = switch (stage) {
    1 => _berryShoot,
    2 => _berryFlower,
    _ => _berry,
  };
  final shift = stage == 1 ? 2 : 0;
  for (final (i, x) in const [0, 10, 19].indexed) {
    _plant(a, x + shift, _back, art, _berryKey, flip: i.isOdd);
  }
  for (final (i, x) in const [4, 15].indexed) {
    if (stage == 3) _foot(a, x + 2, _front, 5);
    _plant(a, x + shift, _front, art, _berryKey, flip: i.isEven);
  }
}

// ── Balkabağı ──────────────────────────────────────────────────────────────

const _pumpkin = [
  '......w....',
  '.....ww....',
  '..bbbwwbb..',
  '.aabcbbcbb.',
  'aabcaabbcbc',
  'abbcabbbcbc',
  'abbcbbbbcbc',
  'bbbcbbbbcbc',
  '.cbbcbbcbc.',
  '..ccccccc..',
];
const _pumpkinYoung = [
  '...m...',
  '.hhmhl.',
  'hhlhllm',
  'hllhlmm',
  '.lmlmm.',
];
const _leafBig = [
  '..hhh..',
  'hhlhlh.',
  'hllhllm',
  '.lmhmm.',
  '..mdm..',
];
const _cotyledon = [
  '.hh...hh.',
  'hllh.hllh',
  '.lllmlll.',
  '....m....',
];
const _pumpKey = {
  'a': Tone.gold1,
  'b': Tone.gold0,
  'c': Tone.wood3,
  'w': Tone.wood2,
  'h': Tone.leaf4,
  'l': Tone.leaf3,
  'm': Tone.leaf2,
  'd': Tone.leaf1,
  'y': Tone.gold2,
};

void _pump(Art a, int stage) {
  if (stage == 1) {
    _plant(a, 2, _back, _cotyledon, _pumpKey);
    _plant(a, 17, _back, _cotyledon, _pumpKey);
    _plant(a, 9, _front, _cotyledon, _pumpKey);
    return;
  }
  // Arkada geniş yapraklar, aralarında dolanan sap.
  for (final (x, y, f) in const [
    (0, _back - 1, false),
    (8, _back - 3, true),
    (15, _back - 1, false),
    (21, _back - 3, true),
  ]) {
    _plant(a, x, y, _leafBig, _pumpKey, flip: f);
  }
  for (final (x, y) in const [
    (6, 14), (7, 14), (8, 15), (9, 16), (10, 16), (11, 16), (12, 15), //
    (13, 14), (14, 14), (15, 15), (20, 16), (21, 16), (22, 15), (23, 15), //
    (24, 14), (25, 14), (26, 15), (26, 16), (25, 17),
  ]) {
    a.dot(x, y, Tone.leaf2);
  }
  if (stage == 2) {
    _plant(a, 3, _front - 1, _pumpkinYoung, _pumpKey);
    _plant(a, 17, _front - 1, _pumpkinYoung, _pumpKey, flip: true);
    for (final (x, y) in const [(11, 18), (24, 17)]) {
      a.sprite(x, y, const ['y.y', '.a.', '.m.'], _pumpKey);
    }
    _plant(a, 0, _front + 1, _leafBig, _pumpKey);
    _plant(a, 10, _front + 1, _leafBig, _pumpKey, flip: true);
    _plant(a, 21, _front + 1, _leafBig, _pumpKey);
    return;
  }
  _foot(a, 3, _front - 1, 8);
  _foot(a, 17, _front - 1, 8);
  _plant(a, 1, _front, _pumpkin, _pumpKey);
  _plant(a, 15, _front, _pumpkin, _pumpKey);
  _plant(a, 9, _front + 1, const ['.hh.', 'hllm', '.mm.'], _pumpKey);
  _plant(a, 24, _front + 1, const ['.h.', 'hlm', '.m.'], _pumpKey);
}

/// Kış kırağısı: bitkinin tepesine birkaç küçük küme.
void _frost(Art a) {
  for (final x in const [3, 9, 16, 23]) {
    for (var y = 0; y < a.h; y++) {
      if (a.at(x, y) == Tone.none && a.at(x + 1, y) == Tone.none) continue;
      final at = a.at(x, y) == Tone.none ? x + 1 : x;
      a.dot(at, y, Tone.cream);
      for (final dx in const [-1, 1]) {
        if (a.at(at + dx, y + 1) != Tone.none) {
          a.dot(at + dx, y + 1, Tone.cream);
        }
      }
      break;
    }
  }
}

Art? cropArt2(String crop, int stage, GardenSeason s) {
  final draw = switch (crop) {
    'wheat' => _wheat,
    'carrot' => _carrot,
    'corn' => _corn,
    'tomato' => _tom,
    'strawberry' => _strawberry,
    'pumpkin' => _pump,
    _ => null,
  };
  if (draw == null) return null;
  final a = Art(28, 24);
  final st = stage.clamp(0, 3);
  if (st == 0) {
    _sown(a, crop);
  } else {
    draw(a, st);
  }
  if (s == GardenSeason.winter && st >= 1) _frost(a);
  return a;
}
