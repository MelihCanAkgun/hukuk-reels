// Dik bitkiler: gül, ayçiçeği, uzun ot ve saz.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'shrubs_kit.dart';

// ── Gül ──────────────────────────────────────────────────────────────────

const _rose4 = ['.33.', '3123', '3211', '.21.'];
const _rose3 = ['33.', '312', '.21'];

/// Alçak ve yayvan: yapraklar yere kadar iner, gövde görünmez. Ortası
/// boştur, iki yana kemerlenen sürgünlerden ağaç değil çalı olduğu anlaşılır.
const List<Clump> _roseLeaves = [
  (kClumpD, 3, 5, 0),
  (kClumpC, 8, 5, -1),
  (kClumpB, 0, 8, 0),
  (kClumpB, 10, 8, -1),
  (kClumpC, 5, 8, 0),
  (kClumpC, 0, 13, -1),
  (kClumpC, 11, 13, -1),
  (kClumpC, 5, 12, -1),
];

/// Yaprakların üstüne uzanan saplar: (dip x, dip y, uç x, uç y).
const _roseCanes = [(6, 8, 4, 3), (9, 7, 10, 1), (12, 9, 15, 5)];

/// (x, y, resim). İlk üçü sapların ucundadır.
const _roses = [
  (2, 1, _rose4),
  (9, 0, _rose4),
  (14, 4, _rose4),
  (5, 7, _rose4),
  (10, 10, _rose4),
  (0, 9, _rose3),
  (3, 13, _rose3),
];

Art roseBushArt(int v, int dir, GardenSeason s) {
  const w = 18, h = 18;
  final a = Art(w, h);
  final flip = dir == 2;
  int fx(int x, int width) => flip ? w - x - width : x;
  if (s == GardenSeason.winter) {
    // Dipten ayrı ayrı çıkıp dışa kemerlenen dikenli dallar.
    for (final (i, (x0, x, y, bend)) in const [
      (5, 1, 10, -1),
      (6, 4, 5, -2),
      (8, 8, 3, -1),
      (10, 13, 4, 2),
      (12, 16, 9, 2),
    ].indexed) {
      final x1 = fx(x0, 1), x2 = fx(x, 1), wood = i.isEven;
      bentLine(a, x1, h - 2, x2, y, wood ? Tone.wood1 : Tone.wood2,
          flip ? -bend : bend);
      final mx = (x1 + x2) ~/ 2 + (flip ? -bend : bend);
      a.dot(mx + (wood ? -1 : 1), (h - 2 + y) ~/ 2, Tone.wood1);
      snowCap(a, x2 - 1, y, 2);
      // Kışa kalan kuşburnu.
      if (i.isOdd) a.dot(x2, y + 2, v == 0 ? Tone.roof3 : Tone.bloom2);
    }
    snowMound(a, 9, h - 1, 8, 4);
    return a;
  }
  a
    ..ellipse(9, 13, 7.5, 4.5, Tone.leaf1)
    ..rect(3, h - 1, 12, 1, Tone.leaf1);
  var clumps = _roseLeaves;
  if (flip) clumps = flipClumps(clumps, w);
  if (dir == 1) {
    clumps = [
      for (final (i, c) in clumps.indexed)
        if (i < 2) flipClumps([c], w).first else c,
    ];
  }
  stampClumps(a, clumps);
  rimShade(a, (t) => t.ramp == 'leaf');
  a
    ..rect(3, h - 1, 12, 1, Tone.leaf1)
    ..rect(9, h - 1, 6, 1, Tone.leaf0);
  final turned = flip || dir == 1;
  int at(int x, int width) => turned ? w - x - width : x;
  for (final (x0, y0, x1, y1) in _roseCanes) {
    a.line(at(x0, 1), y0, at(x1, 1), y1, Tone.leaf1);
  }
  final key = v == 0
      ? const {'3': Tone.roof3, '2': Tone.roof2, '1': Tone.roof1}
      : const {'3': Tone.bloom3, '2': Tone.bloom2, '1': Tone.bloom1};
  for (final (i, (x, y, rows)) in _roses.indexed) {
    // Güzün birkaç çiçek kalır.
    if (s == GardenSeason.autumn && (i == 3 || i == 5)) continue;
    final width = rows.first.length;
    a.sprite(i < 3 ? at(x, width) : fx(x, width), y, rows, key);
  }
  if (s == GardenSeason.autumn) {
    a.sprite(fx(0, 3), h - 1, const ['443'],
        const {'4': Tone.leaf4, '3': Tone.leaf3});
  }
  return a;
}

/// Tohumdan yeni büyüyen gül (12x9): iki küme yaprak, birkaç tomurcuk.
Art youngRoseArt(int v, GardenSeason s) {
  final a = Art(12, 9);
  if (s == GardenSeason.winter) {
    bentLine(a, 4, 7, 2, 2, Tone.wood1, -1);
    bentLine(a, 6, 7, 7, 1, Tone.wood2);
    bentLine(a, 7, 7, 10, 4, Tone.wood1, 1);
    snowCap(a, 1, 2, 2);
    snowCap(a, 6, 1, 2);
    snowMound(a, 6, 8, 5, 2);
    return a;
  }
  stampClumps(a, const [
    (kClumpD, 4, 2, 0),
    (kClumpC, 0, 4, 0),
    (kClumpC, 5, 4, -1),
  ]);
  a
    ..rect(2, 8, 8, 1, Tone.leaf0)
    ..line(3, 4, 2, 2, Tone.leaf1)
    ..line(8, 4, 9, 2, Tone.leaf1);
  final key = v == 0
      ? const {'2': Tone.roof3, '1': Tone.roof2}
      : const {'2': Tone.bloom3, '1': Tone.bloom2};
  for (final (x, y) in const [(1, 1), (8, 0), (5, 5)]) {
    a.sprite(x, y, const ['21', '11'], key);
  }
  return a;
}

// ── Ayçiçeği ─────────────────────────────────────────────────────────────

const _sunKey = {
  'y': Tone.gold2,
  'o': Tone.gold1,
  'g': Tone.gold0,
  'B': Tone.wood1,
  'b': Tone.wood2,
  's': Tone.leaf1,
  'l': Tone.leaf2,
  'm': Tone.leaf3,
};

/// Büyük baş, küçük baş ve eğik baş: önden, arkadan, yandan.
const _headBig = [
  '..yyo..',
  '.yyooo.',
  'yyBBBoo',
  'yoBbBog',
  'ooBBBgg',
  '.oogggg',
  '..ggg..',
];
const _headSmall = ['.yyo.', 'yobBo', 'ybBBg', 'oBBgg', '.ggg.'];
const _headBowed = [
  '..ooo..',
  '.oyyoo.',
  'oyyooog',
  'ooooogg',
  'gbbbBBg',
  '.gBBBg.',
  '..ggg..',
];
const _backBig = [
  '..yyo..',
  '.ymmmo.',
  'ymmllso',
  'omlllsg',
  'omlssgg',
  '.olssg.',
  '..ggg..',
];
const _backSmall = ['.yyo.', 'ymmlo', 'omlsg', 'olssg', '.ggg.'];
const _backBowed = [
  '..mm...',
  '.ymmmo.',
  'ymmllso',
  'omlllsg',
  'gllsssg',
  '.glssg.',
  '..g.g..',
];
const _sideBig = [
  '.yo.',
  'smBo',
  'mlbg',
  'lsBg',
  'lsbg',
  'ssBg',
  '.gg.',
];
const _sideSmall = ['.yo.', 'mbBo', 'lsbg', 'ssBg', '.gg.'];
const _sideBowed = [
  '.mm...',
  'mmlls.',
  'mlllsy',
  '.lssyo',
  '..ooBg',
  '...gBg',
  '....g.',
];

/// Yaprak: sapın soluna ve sağına.
const _leafL = ['mm..', 'lmmm', '.sll'];
const _leafR = ['..mm', '.mml', 'lls.'];

Art sunflowersArt(int dir, GardenSeason s) {
  const w = 18, h = 30;
  final a = Art(w, h);
  final winter = s == GardenSeason.winter;
  final flip = dir == 2;
  int fx(int x, int width) => flip ? w - x - width : x;
  // (sap x, sap tepesi)
  for (final (x, top) in const [(3, 17), (13, 12), (8, 5)]) {
    if (winter) break;
    final xx = fx(x, 1);
    a.line(xx, h - 1, xx, top, Tone.leaf2);
    a.line(xx + 1, h - 1, xx + 1, top + 2, Tone.leaf1);
  }
  if (winter) return _dryFlowers(a, fx, flip);
  for (final (x, y, rows) in const [
    (4, 14, _leafL),
    (10, 18, _leafR),
    (4, 22, _leafL),
    (14, 19, _leafR),
    (9, 9, _leafR),
    (0, 23, _leafL),
    (5, 26, _leafL),
    (14, 25, _leafR),
  ]) {
    final r = flip ? (rows == _leafL ? _leafR : _leafL) : rows;
    a.sprite(fx(x, 4), y, r, _sunKey);
  }
  final (big, small, bowed) = switch (dir) {
    1 => (_sideBig, _sideSmall, _sideBowed),
    2 => (_backBig, _backSmall, _backBowed),
    _ => (_headBig, _headSmall, _headBowed),
  };
  for (final (cx, y, rows) in [
    (3, 14, small),
    (13, 10, bowed),
    (8, 1, big),
  ]) {
    final width = rows.first.length;
    a.sprite(fx(cx - width ~/ 2 + 1, width), y, rows, _sunKey);
  }
  if (s == GardenSeason.autumn) {
    // Yapraklar döner, dibine birkaç taç yaprak düşer.
    a.sprite(fx(9, 3), h - 1, const ['oog'], _sunKey);
  }
  return a;
}

/// Kışlık hâl: saplar eğilmiş, kurumuş başlar aşağı bakar.
Art _dryFlowers(Art a, int Function(int, int) fx, bool flip) {
  const h = 30;
  // (dip, dirsek x, dirsek y, boyun x, boyun y)
  for (final (foot, mx, my, x, y) in const [
    (4, 3, 21, 1, 18),
    (12, 13, 19, 16, 15),
    (8, 9, 16, 7, 9),
  ]) {
    a
      ..line(fx(foot, 1), h - 1, fx(mx, 1), my, Tone.wood2)
      ..line(fx(mx, 1), my, fx(x, 1), y, Tone.wood2)
      ..line(fx(foot + 1, 1), h - 1, fx(mx + 1, 1), my + 1, Tone.wood1);
  }
  // Boynu bükük başlar: sapın ucu kıvrılıp aşağı sarkar.
  for (final (x, y, lean) in const [(1, 18, -1), (16, 15, 1), (7, 9, -1)]) {
    final xx = fx(x, 1), d = flip ? -lean : lean;
    final hx = (xx + d * 2 - 1).clamp(0, a.w - 4);
    a
      ..line(xx, y, xx + d, y - 2, Tone.wood2)
      ..line(xx + d, y - 2, hx + 1, y - 1, Tone.wood2)
      ..sprite(
          hx,
          y,
          const [
            '.bb.',
            'bBbB',
            'BBBB',
            '.BB.',
            '..B.',
          ],
          _sunKey);
    snowCap(a, hx, y - 1, 4);
  }
  // Sarkan kuru yapraklar.
  for (final (x, y, d) in const [(8, 21, -1), (12, 23, 1), (8, 15, 1)]) {
    final xx = fx(x, 1), k = flip ? -d : d;
    a
      ..line(xx, y, xx + k * 3, y - 1, Tone.wood2)
      ..line(xx + k * 3, y - 1, xx + k * 4, y + 3, Tone.wood1)
      ..line(xx + k * 2, y, xx + k * 3, y + 2, Tone.wood3);
  }
  snowMound(a, 6, h - 1, 4.5, 3);
  snowMound(a, 12.5, h - 1, 4, 2);
  return a;
}

// ── Uzun ot ──────────────────────────────────────────────────────────────

/// (dip x, uç x, uç y); arkadakiler önce.
const _grass = [
  [
    (5, 1, 4),
    (7, 6, 1),
    (8, 11, 3),
    (4, 0, 8),
    (9, 13, 7),
    (6, 3, 2),
    (8, 9, 0),
    (6, 6, 5),
    (7, 11, 8),
    (5, 2, 9),
  ],
  [
    (5, 3, 2),
    (7, 8, 0),
    (9, 10, 3),
    (4, 1, 6),
    (8, 12, 6),
    (6, 5, 1),
    (7, 6, 6),
    (6, 3, 8),
    (8, 10, 8),
  ],
  [
    (4, 3, 4),
    (6, 9, 1),
    (7, 12, 3),
    (5, 6, 2),
    (8, 13, 7),
    (3, 0, 7),
    (6, 11, 5),
    (5, 4, 7),
    (7, 10, 9),
  ],
];

Art tallGrassArt(int v, int dir, GardenSeason s) {
  const w = 14, h = 13;
  final a = Art(w, h);
  final winter = s == GardenSeason.winter;
  int fx(int x) => dir == 0 ? x : w - 1 - x;
  final blades = _grass[dir == 1 ? (v + 1) % 3 : v];
  for (final (i, (foot, tx, ty)) in blades.indexed) {
    final back = i < 5;
    final t = winter
        ? (back ? Tone.wood3 : (i.isEven ? Tone.plaster1 : Tone.plaster0))
        : (back ? (i.isEven ? Tone.leaf2 : Tone.leaf1) : Tone.leaf3);
    // Kışın uçlar kırılıp sarkar.
    final y = winter ? ty + 3 : ty;
    final bend = tx < foot ? 1 : -1;
    bentLine(a, fx(foot), h - 1, fx(tx), y, t, dir == 0 ? bend : -bend);
    a.line(fx(foot + (tx < foot ? -1 : 1)), h - 1, fx((foot + tx) ~/ 2),
        (h - 1 + y) ~/ 2, t);
    if (!winter && !back) {
      a
        ..dot(fx(tx), y, Tone.leaf4)
        ..dot(fx(tx), y + 1, Tone.leaf4);
    }
  }
  // Dibinde sık bir tutam.
  if (!winter) {
    stampClump(a, 4, h - 4, kClumpD, 0);
    stampClump(a, 6, h - 5, kClumpD, -1);
  }
  // Tohumlu başaklar.
  if (v == 1 && !winter) {
    for (final (x, y) in const [(2, 1), (8, 0), (11, 3)]) {
      a.sprite(fx(x), y, const ['o.', 'og', '.g'],
          const {'o': Tone.gold1, 'g': Tone.gold0});
    }
  }
  a.rect(4, h - 1, 6, 1, winter ? Tone.wood2 : Tone.leaf0);
  if (winter) {
    snowMound(a, 5, h - 1, 4, 3);
    snowMound(a, 10, h - 1, 3, 2);
  }
  return a;
}

// ── Saz ──────────────────────────────────────────────────────────────────

/// (x, baş üstü) kamışlar ve (dip, uç x, uç y) yapraklar.
const _cattails = [
  [(3, 3), (7, 0), (10, 6)],
  [(4, 1), (9, 4)],
];
const _blades = [
  [(4, 1, 5), (8, 12, 3), (6, 5, 6), (9, 13, 10), (5, 0, 12), (7, 9, 8)],
  [(5, 2, 4), (7, 7, 0), (9, 12, 2), (4, 0, 9), (8, 13, 9), (6, 2, 12)],
];

Art reedsArt(int v, int dir, GardenSeason s) {
  const w = 14, h = 20;
  final a = Art(w, h);
  final winter = s == GardenSeason.winter;
  int fx(int x, [int width = 1]) => dir == 0 ? x : w - x - width;
  for (final (i, (foot, tx, ty)) in _blades[v].indexed) {
    final t = winter
        ? (i.isEven ? Tone.wood3 : Tone.plaster0)
        : (i < 3 ? Tone.leaf2 : Tone.leaf3);
    final y = winter ? ty + 2 : ty;
    bentLine(a, fx(foot), h - 1, fx(tx), y, t,
        (tx < foot ? 1 : -1) * (dir == 0 ? 1 : -1));
    a.line(fx(foot + (i.isEven ? 1 : -1)), h - 1, fx((foot + tx) ~/ 2),
        (h - 1 + y) ~/ 2, t);
  }
  for (final (i, (x, y)) in _cattails[v].indexed) {
    // Yandan bakınca kamışların boyu yer değiştirir.
    final yy = dir == 1 ? y + (i.isEven ? 2 : -0) : y;
    final xx = fx(x, 2);
    a
      ..line(xx, h - 1, xx, yy + 6, winter ? Tone.plaster0 : Tone.leaf3)
      ..line(xx, yy + 1, xx, yy, winter ? Tone.wood3 : Tone.leaf4)
      ..sprite(xx, yy + 2, const [
        '32',
        '32',
        '32',
        '21',
      ], const {
        '3': Tone.wood3,
        '2': Tone.wood2,
        '1': Tone.wood1
      });
    if (winter) snowCap(a, xx - 1, yy + 2, 3);
  }
  a.rect(3, h - 1, 9, 1, winter ? Tone.wood2 : Tone.leaf1);
  if (winter) {
    snowMound(a, 5, h - 1, 4, 3);
    snowMound(a, 10, h - 1, 3.5, 2);
  }
  return a;
}
