// Kütük, devrik ağaç, taş, kardan adam ve piknik örtüsü.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'things_kit.dart';

/// Kesik yüz a b c, kabuk B C D E, yosun m M.
const _trunk = {
  ...kWoodKey,
  'a': Tone.wood4,
  'b': Tone.wood3,
  'c': Tone.wood2,
  'm': Tone.leaf3,
  'M': Tone.leaf2,
};

// ── Kütük (15×12): halkaları görünen kesik; Ari üstünde yemin eder. ──

Piece stumpPiece(int dir, GardenSeason s) {
  final a = Art(15, 12)
    ..sprite(
        0,
        0,
        const [
          '....aaaaaaa....',
          '..aabbbbbbbaa..',
          '.aabaaaaaaabaa.',
          '.abaabbcbbaaba.',
          '.BabbaaaaabbaC.',
          '.BCaaabbbaaaCD.',
          '.BCCCaaaaaCCDD.',
          '.BCDCCCCCCDCDE.',
          '.BCDCCDCCCDCDE.',
          '.BCDCCDCCDDCDE.',
          'BCCDCCDCCDDCDDE',
          'CC.DDD.CC.DD.EE',
        ],
        _trunk);
  // Yönlere göre başka yarık ve sürgün.
  switch (dir) {
    case 1:
      a
        ..line(10, 2, 8, 4, Tone.wood2)
        ..sprite(0, 6, const ['mm.', '.mM', '..B'], _trunk);
    case 2:
      a
        ..line(4, 2, 6, 4, Tone.wood2)
        ..sprite(12, 7, const ['.mm', 'mM.'], _trunk);
    default:
      a
        ..line(8, 4, 12, 3, Tone.wood2)
        ..sprite(1, 8, const ['m..', 'mm.', 'MMm'], _trunk);
  }
  switch (s) {
    case GardenSeason.winter:
      drift(a, 2, 2, '123');
      drift(a, 5, 1, '2222');
      drift(a, 9, 2, '321');
      drift(a, 0, 11, '22');
    case GardenSeason.autumn:
      leaf(a, dir == 1 ? 9 : 3, 2);
      leaf(a, 11, 10, red: true);
    case GardenSeason.spring:
      bloom(a, dir == 2 ? 0 : 12, 9);
    case GardenSeason.summer:
      break;
  }
  return Piece(a);
}

// ── Devrik ağaç (önden 23×11, yandan 12×28) ──

const _logFace = [
  '..DDD..',
  '.DaaaD.',
  'DaabbaD',
  'DabccbD',
  'DabccbE',
  'DaabbaE',
  '.DaaaE.',
  '..EEE..',
];

Piece logPiece(int dir, GardenSeason s) {
  if (dir == 1) return _logSide(s);
  // Gövde bir satır indirilir: alt kenarı her mevsim yere basar.
  final raw = Art(23, 11);
  final back = dir == 2;
  // Gövde: üst aydınlık, alt gölge.
  final x = back ? 4 : 1;
  raw
    ..rect(x, 2, 18, 1, Tone.wood3)
    ..rect(x, 3, 18, 3, Tone.wood2)
    ..rect(x, 6, 18, 2, Tone.wood1)
    ..rect(x, 8, 18, 2, Tone.wood0)
    // Kabuk yarıkları.
    ..rect(x + 2, 4, 5, 1, Tone.wood1)
    ..rect(x + 9, 5, 4, 1, Tone.wood1)
    ..rect(x + 5, 7, 6, 1, Tone.wood0)
    ..rect(x + 12, 3, 3, 1, Tone.wood3)
    // Kırık dal.
    ..sprite(back ? 14 : 6, 0, const ['ab', 'BC', 'BCD'], _trunk);
  if (back) {
    raw
      ..sprite(1, 2, _logFace, _trunk, flip: true)
      ..dot(22, 3, Tone.wood2)
      ..rect(21, 2, 1, 8, Tone.wood1);
  } else {
    raw
      ..sprite(15, 2, _logFace, _trunk)
      ..rect(0, 3, 1, 6, Tone.wood1);
  }
  // Yosun.
  raw.sprite(
      back ? 10 : 2,
      1,
      const [
        '.mm....',
        'mmmmm..',
        'MmMMmm.',
        '.M..M..',
      ],
      _trunk);
  final a = Art(23, 11)..blit(raw, 0, 1);
  switch (s) {
    case GardenSeason.winter:
      drift(a, back ? 8 : 1, 4, '1233322');
      drift(a, back ? 16 : 9, 3, '1222');
      drift(a, back ? 2 : 17, 4, '232');
      drift(a, 10, 10, '1221');
    case GardenSeason.autumn:
      leaf(a, back ? 17 : 11, 3);
      leaf(a, back ? 9 : 3, 9, red: true);
    case GardenSeason.spring:
      bloom(a, back ? 0 : 20, 8, pink: true);
    case GardenSeason.summer:
      break;
  }
  return Piece(a);
}

Piece _logSide(GardenSeason s) {
  final a = Art(12, 28)
    // Uzak uç yuvarlanır.
    ..rect(4, 2, 4, 1, Tone.wood3)
    ..rect(3, 3, 6, 18, Tone.wood2)
    ..rect(2, 4, 1, 18, Tone.wood3)
    ..rect(3, 3, 1, 19, Tone.wood3)
    ..rect(8, 4, 2, 18, Tone.wood1)
    ..rect(9, 5, 1, 17, Tone.wood0)
    // Boyuna kabuk yarıkları.
    ..rect(5, 5, 1, 5, Tone.wood1)
    ..rect(6, 11, 1, 6, Tone.wood1)
    ..rect(4, 15, 1, 4, Tone.wood1)
    // Kırık dal sağa uzanır.
    ..sprite(9, 9, const ['.a', 'bC', 'D.'], _trunk);
  // Yakın uçta kesik yüz.
  a
    ..sprite(
        1,
        19,
        const [
          '..DDDDD..',
          '.DaaaaaD.',
          'DaabbbaaD',
          'DabacabaD',
          'DabacabaE',
          'DaabbbaaE',
          '.DaaaaaE.',
          '..DDDDE..',
          '...EEE...',
        ],
        _trunk)
    ..sprite(
        3,
        5,
        const [
          'mm..',
          'mmm.',
          'Mmmm',
          '.MM.',
        ],
        _trunk)
    ..sprite(2, 14, const ['m.', 'mm', 'MM'], _trunk);
  switch (s) {
    case GardenSeason.winter:
      patch(a, 3, 2, const ['.WWW..', 'WWWWW.', 'wWWWWw', '.wwww.']);
      patch(a, 4, 12, const ['.WW.', 'WWWW', 'wWWw', '.ww.']);
      patch(a, 3, 19, const ['.WWWW.', 'WWwwWW']);
    case GardenSeason.autumn:
      leaf(a, 5, 10);
      leaf(a, 0, 26, red: true);
    case GardenSeason.spring:
      bloom(a, 9, 24, pink: true);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 6, tall: 0);
}

// ── Taş (16×12): yüzleri belli kaya, yosun lekesi. ──

const _rock = {
  '4': Tone.stone4,
  '3': Tone.stone3,
  '2': Tone.stone2,
  '1': Tone.stone1,
  'm': Tone.leaf3,
  'M': Tone.leaf2,
};

const _rocks = [
  // Varyant 0: tek büyük kaya.
  [
    [
      '................',
      '......4444......',
      '....444444433...',
      '...44444433332..',
      '..3444443333222.',
      '.33344333332222.',
      '.333333333222221',
      '3333332333222211',
      '3333322222222111',
      '2333322222221111',
      '.22222221111111.',
      '..1111111111....',
    ],
    [
      '................',
      '.......444......',
      '.....4444443....',
      '...444444433....',
      '..4444433333322.',
      '..33333333322222',
      '.333333232222221',
      '.333322222222211',
      '3333222222222111',
      '2332222221111111',
      '.22222211111111.',
      '...1111111111...',
    ],
    [
      '................',
      '................',
      '....44444444....',
      '..444444443333..',
      '.4444444333332..',
      '.33444333333222.',
      '3333333333222221',
      '3333332222222211',
      '3333322222222111',
      '2233322222111111',
      '.22222111111111.',
      '..111111111111..',
    ],
  ],
  // Varyant 1: biri küçük iki taş.
  [
    [
      '................',
      '................',
      '....444.........',
      '..4444433.......',
      '.344443332......',
      '.33333332221....',
      '333333222221....',
      '3333222222114443',
      '2332222221144332',
      '2222222111333222',
      '.221111111322221',
      '...........2111.',
    ],
    [
      '................',
      '................',
      '.........444....',
      '.......4444433..',
      '......344443332.',
      '......333333222.',
      '.....3333322221.',
      '.443.3332222221.',
      '4433222222222111',
      '3322221222221111',
      '3222211111111111',
      '.1111...........',
    ],
    [
      '................',
      '................',
      '...........444..',
      '.....444..44332.',
      '...4444433.3322.',
      '..34443333222221',
      '.333333333222211',
      '.333322222221111',
      '3332222222211...',
      '2222222111111...',
      '.22111111111....',
      '................',
    ],
  ],
];

/// Her hâlin yosun yeri.
const _mossAt = [
  [(3, 4), (8, 2), (2, 5)],
  [(2, 3), (10, 5), (5, 4)],
];

Piece rockPiece(int variant, int dir, GardenSeason s) {
  final v = variant % 2;
  // Taş, her hâlde alt satıra oturtulur: ayak satırı yöne göre oynamaz.
  final raw = Art(16, 12)..sprite(0, 0, _rocks[v][dir], _rock);
  final sink = _emptyRows(raw);
  final a = Art(16, 12)..blit(raw, 0, sink);
  // Çatlak: ışık yüzü ile gölge yüzünü ayırır.
  final (mx, my0) = _mossAt[v][dir];
  final my = my0 + sink;
  a
    ..sprite(mx, my, const ['.mm.', 'mmmM', 'M.M.'], _rock)
    ..line(mx + 5, my + 2, mx + 4, my + 4, Tone.stone1);
  switch (s) {
    case GardenSeason.winter:
      frost(a, v == 0 ? 3 : (dir == 0 ? 2 : 4),
          v == 0 ? 12 : (dir == 0 ? 8 : 13));
      if (v == 1) {
        frost(a, dir == 0 ? 12 : 0, dir == 0 ? 15 : 3);
      }
      drift(a, 0, 11, '12');
    case GardenSeason.autumn:
      leaf(a, mx + 3, my);
      leaf(a, 12, 10, red: true);
    case GardenSeason.spring:
      bloom(a, dir == 1 ? 13 : 0, 9);
    case GardenSeason.summer:
      break;
  }
  return Piece(a);
}

int _emptyRows(Art a) {
  var n = 0;
  for (var y = a.h - 1; y >= 0; y--, n++) {
    for (var x = 0; x < a.w; x++) {
      if (a.at(x, y) != Tone.none) return n;
    }
  }
  return n;
}

// ── Kardan adam (20×28) ──

/// Kar topu: sol üst parlak, sağ alt gölgeli.
void _ball(Art a, double cx, double cy, double rx, double ry) {
  for (var y = (cy - ry).floor(); y <= (cy + ry).ceil(); y++) {
    for (var x = (cx - rx).floor(); x <= (cx + rx).ceil(); x++) {
      final dx = (x + .5 - cx) / rx, dy = (y + .5 - cy) / ry;
      final r = dx * dx + dy * dy;
      if (r > 1) continue;
      final side = dx * .6 + dy * .8;
      a.dot(
          x,
          y,
          r > .55 && side > .55
              ? Tone.water3
              : (side > .3 ? Tone.stone4 : Tone.cream));
    }
  }
}

Piece snowmanPiece(int dir, GardenSeason s) {
  final a = Art(20, 28);
  const key = {
    'D': Tone.stone0,
    'd': Tone.stone1,
    'e': Tone.stone2,
    'R': Tone.roof3,
    'r': Tone.roof2,
    'q': Tone.roof1,
    'i': Tone.ink,
    'G': Tone.gold1,
    'g': Tone.gold0,
    'W': Tone.wood2,
  };
  // Dal kollar gövdenin arkasında.
  void arm(int x0, int y0, int x1, int y1) {
    final side = x1 > x0 ? 1 : -1;
    a
      ..line(x0, y0, x1, y1, Tone.wood1)
      ..line(x1 - side, y1, x1 - side, y1 - 3, Tone.wood1)
      ..line(x1 - 2 * side, y1 + 1, x1 + side, y1 + 1, Tone.wood2);
  }

  if (dir == 1) {
    arm(9, 18, 18, 14);
  } else {
    arm(5, 18, 1, 14);
    arm(14, 18, 18, 13);
  }
  _ball(a, 10, 21, 7.6, 7);
  _ball(a, dir == 1 ? 10.5 : 10, 11, 5.6, 5.2);
  switch (dir) {
    case 1:
      // Sağa bakar: tek göz, havuç dışarı taşar, atkının ucu arkada.
      a
        ..sprite(12, 9, const ['ii', 'ii'], key)
        ..sprite(15, 11, const ['GGGg.', '.ggg'], key)
        ..dot(13, 14, Tone.ink)
        ..dot(14, 13, Tone.ink)
        ..dot(14, 19, Tone.ink)
        ..dot(15, 22, Tone.ink)
        ..sprite(
            3,
            15,
            const [
              '..rRRRRRRRRRr',
              '.rrrrrrrrrrr',
              'Rrq...qqqq',
              'Rrq',
              'Rrq',
              '.rq',
              'R.r',
            ],
            key);
    case 2:
      a.sprite(
          4,
          15,
          const [
            'RRRRRRRRRRRR',
            'rrrrrrrrrrrr',
            '.qqqqRrqqqq',
            '.....Rrr',
            '.....Rrr',
            '.....rrq',
            '.....R.r',
          ],
          key);
    default:
      a
        ..sprite(7, 9, const ['ii..ii', 'ii..ii'], key)
        ..sprite(10, 11, const ['GGGg', '.gg'], key)
        ..dot(8, 13, Tone.ink)
        ..dot(10, 14, Tone.ink)
        ..dot(12, 14, Tone.ink)
        ..sprite(
            4,
            15,
            const [
              'RRRRRRRRRRRr',
              'rrrrrrrrrrrr',
              '.qqqqqqqRrq',
              '........Rrr',
              '........Rrr',
              '........rrq',
              '........R.r',
            ],
            key)
        // Düğmeler.
        ..sprite(9, 20, const ['ii', '..', '..', 'ii', '..', '..'], key);
  }
  // Bir yana yatmış şapka.
  a.sprite(
      dir == 2 ? 4 : 5,
      0,
      const [
        '....eeeee...',
        '...edddddD..',
        '...edddddD..',
        '..rRRRRRrD..',
        '.edddddddD..',
        'eeddddddddDD',
        '.DDDDDDDDDD.',
      ],
      key,
      flip: dir == 2);
  return Piece(a);
}

// ── Piknik örtüsü (önden 32×16, yandan 16×34): yere serili. ──

/// Kareli örtü satırı.
void _cloth(Art a, int x0, int x1, int y, int row) {
  for (var x = x0; x <= x1; x++) {
    final gx = ((x + row ~/ 3) ~/ 3).isEven, gy = (row ~/ 3).isEven;
    a.dot(
        x, y, gx && gy ? Tone.roof2 : (gx || gy ? Tone.roof4 : Tone.plaster3));
  }
}

const _picnic = {
  ...kWoodKey,
  'W': Tone.cream,
  'w': Tone.plaster2,
  'R': Tone.roof3,
  'r': Tone.roof2,
  'G': Tone.gold1,
  'g': Tone.gold0,
  'n': Tone.water2,
  'N': Tone.water1,
};

/// Kulplu sepet, örtüsü sarkık (11×10).
const _basket = [
  '...AAAAA...',
  '..B.....C..',
  '.B.......C.',
  '.BWWwRrWwC.',
  'AAAAAAAAAAB',
  'BBCBBBCBBCD',
  'CCCCCCCCCDD',
  'BCBBBCBBBCD',
  '.CCCCCCCDD.',
];

const _bread = ['.GGGG.', 'GGgGGg', 'gggggg'];
const _cup = ['WWWn', 'nNNn', 'nNN.'];

Piece picnicPiece(int dir, GardenSeason s) {
  if (dir == 1) return _picnicSide(s);
  final a = Art(32, 16);
  for (var y = 4; y <= 15; y++) {
    final spread = (y - 4) ~/ 3;
    _cloth(a, 4 - spread, 27 + spread, y, y - 4);
  }
  // Kenar kıvrımı.
  for (var x = 1; x <= 30; x++) {
    a.dot(x, 15, a.at(x, 15).darker());
  }
  final back = dir == 2;
  a
    ..sprite(back ? 17 : 4, 1, _basket, _picnic)
    ..sprite(back ? 6 : 20, 7, _bread, _picnic)
    ..sprite(back ? 12 : 16, 10, _cup, _picnic)
    ..sprite(back ? 4 : 24, 11, _cup, _picnic);
  switch (s) {
    case GardenSeason.winter:
      // Arka kenarı örten tek parça kar; kare kare serpilmez.
      for (var x = 0; x < 32; x++) {
        final edge = 5 + ((x ~/ 5).isEven ? 1 : 0) + (x > 9 && x < 16 ? 1 : 0);
        for (var y = 4; y <= edge; y++) {
          if (a.at(x, y).ramp == 'roof' || a.at(x, y) == Tone.plaster3) {
            a.dot(x, y, y == edge ? Tone.stone4 : Tone.cream);
          }
        }
      }
      drift(a, back ? 18 : 5, 2, '12221');
      drift(a, back ? 8 : 14, 15, '1223221');
    case GardenSeason.autumn:
      leaf(a, back ? 3 : 27, 6);
      leaf(a, 14, 5, red: true);
      leaf(a, back ? 26 : 6, 13);
    case GardenSeason.spring:
      bloom(a, back ? 2 : 27, 5);
      bloom(a, 15, 4, pink: true);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, tall: 0);
}

Piece _picnicSide(GardenSeason s) {
  final a = Art(16, 34);
  for (var y = 5; y <= 33; y++) {
    _cloth(a, y > 30 ? 1 : 2, y > 30 ? 14 : 13, y, y - 5);
  }
  for (var x = 1; x <= 14; x++) {
    a.dot(x, 33, a.at(x, 33).darker());
  }
  a
    ..sprite(2, 2, _basket, _picnic)
    ..sprite(7, 16, _bread, _picnic)
    ..sprite(4, 22, _cup, _picnic)
    ..sprite(8, 27, _cup, _picnic);
  switch (s) {
    case GardenSeason.winter:
      for (var x = 2; x <= 13; x++) {
        final edge = 12 + ((x ~/ 4).isEven ? 2 : 0);
        for (var y = 10; y <= edge; y++) {
          if (a.at(x, y).ramp == 'roof' || a.at(x, y) == Tone.plaster3) {
            a.dot(x, y, y == edge ? Tone.stone4 : Tone.cream);
          }
        }
      }
      drift(a, 4, 3, '1221');
      drift(a, 2, 33, '1232');
    case GardenSeason.autumn:
      leaf(a, 10, 8);
      leaf(a, 3, 29, red: true);
    case GardenSeason.spring:
      bloom(a, 11, 12);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 8, tall: 0);
}
