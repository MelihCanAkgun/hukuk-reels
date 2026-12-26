// Temizlenen fazlalıklar (ot, taş, kuru dal, köstebek yuvası, mantar
// halkası) ve ahududu çalısı.
//
// Oyuncu bunlara dokunacak: her biri zeminden ton farkıyla ayrılır.

import '../../garden/garden_time.dart';
import '../kit.dart';

const _leaf = {
  'h': Tone.leaf4,
  'l': Tone.leaf3,
  'm': Tone.leaf2,
  'd': Tone.leaf1,
};

const _rock = {
  'h': Tone.stone4,
  's': Tone.stone3,
  'm': Tone.stone2,
  'd': Tone.stone1,
  'k': Tone.stone0,
  'g': Tone.leaf3, // yosun
  'G': Tone.leaf2,
};

/// Sütunun tepesindeki dolu piksele kar; [spans] (sütun, genişlik).
void _caps(Art a, List<(int, int)> spans, {int deep = 1}) {
  for (final (from, w) in spans) {
    for (var x = from; x < from + w; x++) {
      for (var y = 0; y < a.h; y++) {
        if (a.at(x, y) == Tone.none) continue;
        for (var i = 0; i < deep; i++) {
          a.dot(x, y + i, Tone.cream);
        }
        if (x > from && x < from + w - 1) a.dot(x, y + deep, Tone.stone4);
        break;
      }
    }
  }
}

// ── Yabani ot ──────────────────────────────────────────────────────────────

/// Üç yabani ot da seyrek ve diktir: saplar arasından çimen görünür (süs
/// çalısı sanılmasın), boyları ayrıdır, testere kenarlı yaprakları dibe
/// yayılır. a kuru diken, w kuru sap, g sap, m yaprak, d dip.

/// Dikenli saplar; soldaki kırılmış, ucu sarkmış.
const _thorns = [
  '........a.......',
  '......a.w.a.....',
  '.......awa......',
  '........g....a.a',
  '.......ag.....w.',
  '........ga...aga',
  '..wwww..g....g..',
  '.ww..wa.g.m.mga.',
  '.w....g.gmmmmg..',
  'aaam..g.gm...g.m',
  '.a.mm.g.g..m.gmm',
  'm.m.mmgmg.mmmgm.',
  '.dd..ddddd..ddd.',
];

/// Karahindiba: sarı başlar ve uçmaya hazır beyaz tüy.
const _dandelion = [
  '..........cc....',
  '...yy....cscc...',
  '..yYYy...cccs...',
  '...yy.....sc..c.',
  '....g.....g...c.',
  '....g.....g.....',
  '....g....g..yy..',
  'a...g....g.yYYy.',
  '.w..g.m..g..gg..',
  'm.w.g.mm.g..g.m.',
  'mm.mgm.mmg.mgmmm',
  '.mmmmm..mmmmmm.m',
  '.d.dd....dd.dd..',
];

/// Devedikeni: mor-pembe püsküllü başlar, dikenli yaprak.
const _thistle = [
  '.......PP.......',
  '......pPPp......',
  '.......bb.....P.',
  '.PP....bb....pPp',
  'pPPp...g.....bb.',
  '.bb.a..g..a..g..',
  '..g..a.g.a...g..',
  '..g...mg.....g.a',
  'm.g.m..g...m.g..',
  'mmgmm..g.m.mmg.m',
  '.mgm.m.gmmm..gmm',
  'm.mmmmggm..mmgm.',
  '.dd..dddd...ddd.',
];

/// Otlar çimenin koyu tonlarındandır: açık zeminde dik ve keskin durur,
/// sonbaharda süs çalısı gibi kızarmaz.
const _summerWeed = {
  'a': Tone.earth4,
  'w': Tone.wood3,
  'g': Tone.grass0,
  'm': Tone.grass1,
  'd': Tone.grass0,
  'y': Tone.gold1,
  'Y': Tone.gold2,
  'c': Tone.cream,
  's': Tone.stone4,
  'P': Tone.bloom2,
  'p': Tone.bloom1,
  'b': Tone.grass0,
};

/// Kışın sararmış, kurumuş: karın üstünde sıcak saman rengiyle ayrılır.
const _winterWeed = {
  'a': Tone.wood4,
  'w': Tone.wood3,
  'g': Tone.wood2,
  'm': Tone.gold0,
  'd': Tone.wood1,
  'y': Tone.wood3,
  'Y': Tone.wood4,
  'c': Tone.cream,
  's': Tone.stone4,
  'P': Tone.wood2,
  'p': Tone.wood1,
  'b': Tone.wood1,
};

Piece _weeds(int v, GardenSeason s) {
  final a = Art(16, 13), winter = s == GardenSeason.winter;
  final rows = [_thorns, _dandelion, _thistle][v % 3];
  a.sprite(0, 0, rows, winter ? _winterWeed : _summerWeed);
  if (winter) {
    // Başların tepesinde ve dipte kar.
    for (final (x, y) in const [
      [(7, 1), (13, 3), (2, 8)],
      [(3, 1), (12, 6), (9, 0)],
      [(7, 0), (1, 3), (13, 2)],
    ][v % 3]) {
      a
        ..rect(x, y, 2, 1, Tone.cream)
        ..rect(x, y + 1, 2, 1, Tone.stone4);
    }
    a.sprite(2, 11, const [
      '.ccc...cc.',
      'cccssscccs'
    ], const {
      'c': Tone.cream,
      's': Tone.stone4,
    });
  }
  return Piece(a, ax: 8, ay: 12, wild: true);
}

// ── Taşlar ─────────────────────────────────────────────────────────────────

const _stoneRows = [
  [
    '.....hhhh.......',
    '...hhhssssm.....',
    '..hhssssssmm....',
    '..hsssssmmmmd...',
    '.hsssmmmmmmmd...',
    '.smmmmmmmmddk...',
    '.dmmmddddddkhhs.',
    '..kdddkkkk.hsmmd',
    '.hhs.......smmdk',
    'hsmmd.......ddk.',
    '.ddk............',
  ],
  [
    '................',
    '................',
    '.........hhs....',
    '..ghh...hsssmd..',
    '.ggGhhhhsmmmmd..',
    'hgGsssssssmddk..',
    'hssssssssmmmddk.',
    'smmmmmmmmmmddhs.',
    '.dddddddddkkhsmd',
    '..kkkkkkk...smmd',
    '.............dk.',
  ],
  [
    '................',
    '..........hhh...',
    '...hhh..hhsssm..',
    '..hsssmhssssmmd.',
    '.hssssmhsmmmmmd.',
    '.hssmmmdmmmmddk.',
    '.smmmmddhhhddk..',
    '.dmmddkhsssmd...',
    '..kkkk.hsmmmmd..',
    '.......smmmddk..',
    '........dddkk...',
  ],
];

Piece _stones(int v, GardenSeason s) {
  final a = Art(16, 11)..sprite(0, 0, _stoneRows[v % 3], _rock);
  if (s == GardenSeason.winter) {
    _caps(
        a,
        const [
          [(3, 8), (12, 3)],
          [(3, 4), (8, 5)],
          [(3, 4), (8, 6)],
        ][v % 3],
        deep: 2);
  }
  return Piece(a, ax: 8, ay: 10, wild: true);
}

// ── Kuru dal ───────────────────────────────────────────────────────────────

const _branchKey = {
  'h': Tone.wood4,
  'l': Tone.wood3,
  'm': Tone.wood2,
  'd': Tone.wood1,
  'e': Tone.earth4, // kırık uç
  'y': Tone.gold0, // kurumuş yaprak
  'Y': Tone.gold1,
};

const _branchRows = [
  [
    '......h...............',
    '......lm.........h....',
    '...Yy..lm......hlm....',
    '...yy...lm....lm......',
    '....h...llm..lm...h...',
    '..hhhhhhhlllllhhhhlm..',
    'ehllllllllmmllllllllh.',
    'eemmmmmmmmmmmmmmmmmmle',
    '.eddddddd..ddddmmmmdee',
    '..............yy.dd...',
    '...............y......',
  ],
  [
    '...............h......',
    '....h.........lm..Yy..',
    '....lm.......lm...yy..',
    '.....lm...h.lm........',
    '......llmlm.lm....h...',
    '.hhhhhhllllllhhhhlm...',
    'ehlllllllmmmlllllll...',
    'eemmmmmmmmmmmmmmmmlhh.',
    '.eddddddmm..ddddmmmmle',
    '........lm.......ddde.',
    '.........d............',
  ],
  [
    '......................',
    '..h..............h....',
    '..lm....h.......lm....',
    '...lm..hm......lm..h..',
    '....lmhm......lm..lm..',
    'eh...lm..hhhhhlhhlm...',
    'eelhhhllllllllllll....',
    '.edmmmmmmmmmmmmmmhhhe.',
    '...dddd.ddlm..ddmmmde.',
    '...........dm.Yy..dd..',
    '..............yy......',
  ],
];

/// Yan duran dal: derinliğe doğru uzanır, ışık solundan.
const _branchSide = [
  [
    '.....ee...',
    '.....hme..',
    '.h...lm...',
    '.lm..lmd..',
    '..lm.lm...',
    '...lmlm...',
    '....llm...',
    '....hlm...',
    '....lmm...',
    '....lmd.h.',
    '....hlmlm.',
    '....lmmd..',
    '...hlmd...',
    'Yy.lmm....',
    'yyhlmd....',
    '.hllm.....',
    '.lm.lm....',
    'h...lmm...',
    '....hlmd..',
    '....eemd..',
    '.....ee...',
  ],
];

Piece _branch(int v, int dir, GardenSeason s) {
  final side = dir == 1, winter = s == GardenSeason.winter;
  final a = side ? Art(12, 23) : Art(22, 11);
  if (side) {
    a.sprite(1, 1, _branchSide[0], _branchKey, flip: v == 2);
    if (v == 1) a.sprite(2, 8, const ['Yy', 'yy'], _branchKey);
  } else {
    a.sprite(0, 0, _branchRows[v % 3], _branchKey);
  }
  if (winter) {
    _caps(
        a,
        side
            ? const [(5, 3), (1, 3), (8, 3)]
            : const [(3, 4), (10, 5), (17, 3)],
        deep: side ? 2 : 1);
  }
  return Piece(a, ax: side ? 6 : 11, ay: side ? 21 : 8);
}

// ── Köstebek yuvası ────────────────────────────────────────────────────────

/// Taze kazılmış, kesek kesek toprak: her keseğin üstü açık, altı koyu.
const _moleRows = [
  [
    '......hh......',
    '.....heee.....',
    '....heeddhh...',
    '...hhdddhee...',
    '..heeehheemm..',
    '..eemmheemddh.',
    '.hhddmmmddheem',
    'heeedhhhmmemmd',
    'emmmmeemmmmddd',
    'he.ddddddd.hed',
  ],
  [
    '........hh....',
    '...hh..heed...',
    '..heeehhddd...',
    '..edddheehh...',
    '.hhheemmheem..',
    '.heemddmmmdd..',
    '.emmdhhemmhhm.',
    'hhddmeemddeemd',
    'eemmmmmmmmmmdd',
    '.dddddddd.hed.',
  ],
  [
    '....hh........',
    '...heed.......',
    '...hdd.hhh....',
    '..hhhhheeee...',
    '..eeeemmmddhh.',
    '.hemddhhhmheed',
    '.emmheeemmemmd',
    'hhmmmmddmmmmdd',
    'eemdmmmmmdddd.',
    'hd.ddddddd..he',
  ],
];

Piece _molehill(int v, GardenSeason s) {
  final a = Art(14, 10)
    ..sprite(0, 0, _moleRows[v % 3], const {
      'h': Tone.earth3,
      'e': Tone.earth2,
      'm': Tone.earth1,
      'd': Tone.earth0,
    });
  if (s == GardenSeason.winter) {
    _caps(a, const [(2, 3), (8, 4)], deep: 2);
  }
  return Piece(a, ax: 7, ay: 9, wild: true);
}

// ── Mantar halkası ─────────────────────────────────────────────────────────

const _capBig = [
  '.RRr.',
  'RccRr',
  'rrrrr',
  '.ppP.',
  '.ppP.',
];
const _capSmall = [
  '.RR.',
  'RRrr',
  '.pp.',
];

Piece _mushrooms(int v, GardenSeason s) {
  final a = Art(18, 11), winter = s == GardenSeason.winter;
  final red = v % 3 != 1;
  final key = {
    'R': red ? Tone.roof3 : Tone.earth3,
    'r': red ? Tone.roof2 : Tone.wood3,
    // Kışın benekler karın altında kalır.
    'c': winter ? (red ? Tone.roof3 : Tone.earth3) : Tone.cream,
    'p': Tone.plaster3,
    'P': Tone.plaster2,
  };
  // Halkanın içinde koyu çimen: perilerin bastığı yer. Kışın kar örter.
  for (var y = 0; y < (winter ? 0 : a.h); y++) {
    for (var x = 0; x < a.w; x++) {
      final dx = (x + .5 - 9) / 8.2, dy = (y + .5 - 6.8) / 3.6;
      final d = dx * dx + dy * dy;
      if (d > .4 && d < 1) a.dot(x, y, Tone.grass2);
    }
  }
  final shift = v % 3 == 2 ? 1 : 0;
  // Arkadan öne: uzaktakiler küçük.
  for (final (x, y) in [
    (3 + shift, 1), (8, 0), (13 - shift, 1), //
    (0, 4), (14, 4),
  ]) {
    a.sprite(x, y + 1, _capSmall, key);
  }
  a
    ..sprite(2 + shift, 6, _capBig, key)
    ..sprite(11 - shift, 6, _capBig, key)
    ..sprite(7, 8, _capSmall, key);
  if (winter) {
    for (final (x, y, w) in [
      (4 + shift, 2, 2),
      (9, 1, 2),
      (14 - shift, 2, 2),
      (1, 5, 2),
      (15, 5, 2),
      (3 + shift, 6, 3),
      (12 - shift, 6, 3),
      (8, 8, 2),
    ]) {
      a.rect(x, y, w, 1, Tone.cream);
    }
  }
  return Piece(a, ax: 9, ay: 10, tall: 5, wild: true);
}

// ── Ahududu çalısı ─────────────────────────────────────────────────────────

const _clumpBig = [
  '...hhhh....',
  '.hhhllhh...',
  'hhllllllh..',
  'hlllllmllm.',
  'llmlllllmmm',
  'lmmmlmmmmmd',
  '.mmmmmdmmd.',
  '..ddmd.dd..',
];
const _clump = [
  '..hhh...',
  '.hhllh..',
  'hllllmm.',
  'llmllmmm',
  '.mmmmmd.',
  '..dd.d..',
];
const _raspberry = ['.l.', 'Rrs', 'rss', '.s.'];
const _berryKey = {'R': Tone.roof4, 'r': Tone.roof3, 's': Tone.roof2, ..._leaf};

/// Ham meyve: olgununun yerinde, ondan ufak, açık sarımsı yeşil. Yaprağın
/// yeşiline karışmasın diye altında bir basamak koyu yaprak vardır.
const _unripe = ['.d.', 'Hgd', 'ggm', '.m.'];
const _unripeKey = {
  'H': Tone.gold2,
  'g': Tone.grass4,
  'm': Tone.grass3,
  'd': Tone.leaf1,
};

/// Çalının yaprak kümeleri (x, y, büyük mü) ve meyveleri, seviyeye göre.
const _bushes = [
  (
    [(6, 12, false), (13, 13, false), (10, 9, false)],
    [(9, 13), (17, 15)],
  ),
  (
    [(5, 12, false), (15, 11, false), (9, 7, false), (10, 13, false)],
    [(8, 11), (17, 13), (13, 16)],
  ),
  (
    [
      (3, 11, false), (16, 11, false), (8, 6, true), (4, 12, true), //
      (13, 12, true)
    ],
    [(7, 11), (19, 13), (13, 9), (11, 17), (5, 16)],
  ),
  (
    [
      (2, 10, false), (18, 10, false), (6, 5, true), (12, 6, true), //
      (2, 12, true), (14, 12, true), (8, 11, false)
    ],
    [(5, 10), (20, 14), (11, 8), (17, 9), (9, 16), (15, 17), (4, 15)],
  ),
  (
    [
      (1, 9, true), (16, 9, true), (5, 3, true), (12, 4, true), //
      (2, 12, true), (15, 12, true), (8, 9, true), (9, 13, false)
    ],
    [
      (4, 10), (22, 12), (10, 6), (17, 7), (8, 15), (14, 16), (3, 16), //
      (20, 17), (13, 11)
    ],
  ),
];

/// Kışın: çıplak dallar.
void _canes(Art a, int level) {
  const canes = [
    (14, 21, 8, 11), (14, 21, 19, 10), (13, 21, 14, 7), //
    (13, 21, 4, 13), (15, 21, 23, 13), (14, 20, 10, 4), (14, 20, 19, 4),
  ];
  for (final (i, (x0, y0, x1, y1)) in canes.take(level + 2).indexed) {
    final mx = (x0 + x1) ~/ 2 + (x1 < x0 ? -1 : 1), my = (y0 + y1) ~/ 2 - 2;
    a
      ..line(x0, y0, mx, my, Tone.wood2)
      ..line(mx, my, x1, y1, i.isEven ? Tone.wood3 : Tone.wood2)
      ..line(mx, my, mx + (i.isEven ? 3 : -3), my - 2, Tone.wood2)
      ..line(x1, y1, x1 + (x1 < 14 ? -2 : 2), y1 + 1, Tone.wood3);
  }
  // Dip topağı.
  a
    ..rect(11, 20, 7, 1, Tone.wood2)
    ..rect(10, 21, 9, 1, Tone.wood1);
}

Piece _bush(int variant, int level, GardenSeason s) {
  final a = Art(28, 22), winter = s == GardenSeason.winter;
  final lv = level.clamp(1, 5);
  // 1: meyve büyürken (ya da mevsimi değilken) dalında ham meyve durur.
  final unripe = variant == 1;
  final (clumps, berries) = _bushes[lv - 1];
  // 1–3: çatal destek; 4: çıtalı destek; 5: örme çit.
  if (lv >= 4) {
    for (final x in const [1, 25]) {
      a
        ..rect(x, lv == 5 ? 6 : 9, 1, lv == 5 ? 16 : 13, Tone.wood3)
        ..rect(x + 1, lv == 5 ? 6 : 9, 1, lv == 5 ? 16 : 13, Tone.wood1);
    }
    a.rect(2, lv == 5 ? 8 : 12, 23, 1, Tone.wood2);
  } else if (lv == 1) {
    a
      ..rect(19, 8, 1, 14, Tone.wood3)
      ..rect(20, 8, 1, 14, Tone.wood1);
  }
  if (winter) {
    _canes(a, lv);
    _caps(
        a,
        lv >= 3
            ? const [(5, 4), (11, 3), (18, 4), (23, 2)]
            : const [(8, 3), (16, 4)]);
    a.sprite(8, 19, const [
      '...cccc.....',
      '.cccccccccc.',
      'sssssssssssd',
    ], const {
      'c': Tone.cream,
      's': Tone.stone4,
      'd': Tone.stone3,
    });
  } else {
    // Gövde dibi.
    a
      ..rect(13, 18, 1, 4, Tone.wood2)
      ..rect(14, 19, 1, 3, Tone.wood1)
      ..rect(10, 20, 1, 2, Tone.wood2)
      ..rect(18, 20, 1, 2, Tone.wood1);
    for (final (x, y, big) in clumps) {
      a.sprite(x, y + 1, big ? _clumpBig : _clump, _leaf);
    }
    // Etekteki yapraklar gövdeyi örter.
    for (final x in [
      if (lv == 1) ...[7, 12],
      if (lv == 2) ...[6, 14],
      if (lv >= 3) ...[3, 9, 16],
    ]) {
      a.sprite(x, 15, _clump, _leaf);
    }
    for (final (x, y) in berries) {
      a.sprite(x - 1, y - 2, unripe ? _unripe : _raspberry,
          unripe ? _unripeKey : _berryKey);
    }
  }
  if (lv == 5) {
    // Öndeki alçak örme çit.
    a
      ..rect(3, 19, 22, 1, Tone.wood4)
      ..rect(3, 20, 22, 1, Tone.wood2)
      ..rect(3, 21, 22, 1, Tone.wood1);
    for (var x = 4; x < 25; x += 4) {
      a
        ..rect(x, 18, 1, 4, Tone.wood3)
        ..rect(x + 1, 19, 1, 3, Tone.wood1);
    }
    if (winter) a.rect(5, 19, 8, 1, Tone.cream);
  }
  return Piece(a, ax: 14, ay: 21, wild: true);
}

Piece? clutterPiece(
        String kind, int variant, int dir, int level, GardenSeason s) =>
    switch (kind) {
      'weeds' => _weeds(variant, s),
      'stones' => _stones(variant, s),
      'branch' => _branch(variant, dir, s),
      'molehill' => _molehill(variant, s),
      'mushroomRing' => _mushrooms(variant, s),
      'berryBush' => _bush(variant, level, s),
      _ => null,
    };
