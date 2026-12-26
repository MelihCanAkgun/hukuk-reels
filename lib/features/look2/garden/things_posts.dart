// Direk üstündekiler ve kovan: posta kutusu (15×24), kuş evi (16×32), arı
// kovanı (18×24). Her biri beş seviye ve üç yön.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'things_kit.dart';

// ── Posta kutusu ──

/// Kırmızı boya A–E, tahta direk P p Q, zarf W w, pirinç G g, teneke 4–0,
/// pas n m.
const _mail = {
  'A': Tone.roof4,
  'B': Tone.roof3,
  'C': Tone.roof2,
  'D': Tone.roof1,
  'E': Tone.roof0,
  'P': Tone.wood3,
  'p': Tone.wood2,
  'Q': Tone.wood1,
  'q': Tone.wood0,
  'W': Tone.cream,
  'w': Tone.plaster2,
  'G': Tone.gold1,
  'g': Tone.gold0,
  'n': Tone.wood3,
  'm': Tone.wood2,
  ...kStoneKey,
};

void _stake(Art a, int x, int from, {int lean = 0}) {
  for (var y = from; y < a.h; y++) {
    a.sprite(x + (y < from + 4 ? lean : 0), y, const ['PpQ'], _mail);
  }
}

/// Direk dibine yığılmış taşlar.
void _stones(Art a, int x, int y) =>
    a.sprite(x, y, const ['.33....', '3322.21', '2211110'], _mail);

Piece mailboxPiece(int dir, int level, GardenSeason s) {
  final a = Art(15, 24);
  switch (level) {
    case 1:
      _tin(a, dir);
    case 2:
      _plankBox(a, dir);
    case 3:
      _redBox(a, dir);
    case 4:
      _bigRed(a, dir);
    default:
      _roofedBox(a, dir);
  }
  calm(a, const {
    Tone.wood0: Tone.wood1,
    Tone.stone0: Tone.stone1,
    Tone.roof0: Tone.roof2,
    Tone.roof4: Tone.roof3,
    Tone.gold0: Tone.gold1,
  });
  _mailSeason(a, dir, level, s);
  return Piece(a, ax: 7);
}

/// Teneke kutu, eğri kazıkta.
void _tin(Art a, int dir) {
  for (var y = 15; y < 24; y++) {
    // Kazık dibe doğru yana kaçar: eğik durur.
    a.sprite(y < 19 ? 7 : 6, y, const ['pQ'], _mail);
  }
  switch (dir) {
    case 1:
      a.sprite(
          1,
          9,
          const [
            '...444443....',
            '.44333333320.',
            '4333333332220',
            '333nm33322210',
            '33nnm33222210',
            '2222222mm1100',
            '.111111111000',
          ],
          _mail);
    case 2:
      a.sprite(
          3,
          8,
          const [
            '..4443...',
            '.4433332.',
            '443333322',
            '433333222',
            '33nm33221',
            '32nnm3221',
            '222222110',
            '111111100',
          ],
          _mail);
    default:
      a.sprite(
          2,
          8,
          const [
            '..44443....',
            '.443333320.',
            '43322222210',
            '43200000210',
            '43233333210',
            '33233nm3210',
            '33222nnm210',
            '.111111110.',
          ],
          _mail);
  }
}

/// Basit tahta kutu, eğik kapaklı.
void _plankBox(Art a, int dir) {
  _stake(a, 6, 16);
  switch (dir) {
    case 1:
      a.sprite(
          2,
          7,
          const [
            'PPPPPPP....',
            'pPPPPPPPPP.',
            'QQQQQQQQQQq',
            '.PPPPPpPPQ.',
            '.PPPPPpPPQ.',
            '.QQQQQQQQQp',
            '.PPPPPpPPQ.',
            '.PPPPPpPPQ.',
            '.QQQQQQQQq.',
          ],
          _mail);
    case 2:
      a.sprite(
          2,
          7,
          const [
            '.PPPPPPPPP.',
            'PPPPPPPPPPp',
            'QQQQQQQQQQq',
            '.PPPpPPPPQ.',
            '.PPPpPPPPQ.',
            '.PPPpPPPPQ.',
            '.PPPpPPPPQ.',
            '.PPPpPPPPQ.',
            '.QQQQQQQQq.',
          ],
          _mail);
    default:
      a.sprite(
          2,
          7,
          const [
            '.PPPPPPPPP.',
            'PPPPPPPPPPp',
            'QQQQQQQQQQq',
            '.PqqqqqqPQ.',
            '.PPPPPPPPQ.',
            '.PPWWWWPPQ.',
            '.PPWwwWPPQ.',
            '.PPPPPPPPQ.',
            '.QQQQQQQQq.',
          ],
          _mail);
  }
}

/// Kırmızı köy kutusu (örnek köşedeki).
void _redBox(Art a, int dir) {
  _stake(a, 6, 17);
  switch (dir) {
    case 1:
      // Yandan: kapak sağda, bayrak bize bakan yüzde.
      a.sprite(
          2,
          8,
          const [
            '..AAAAAAA..',
            '.AABBBBBBD.',
            'AABBBGGBBCD',
            'ABBBBGGBBCD',
            'BBBBBgBBBCD',
            'BBBBBgBBBCD',
            'BBBBBgBBCCD',
            'CCCCCCCCCDE',
            '.EEEEEEEEE.',
          ],
          _mail);
    case 2:
      a.sprite(
          2,
          8,
          const [
            '.GG.AAAB..',
            '.GGAABBBB.',
            '.gAABBBBBC',
            '.gABBBBBBC',
            '.gBBBDBBBC',
            '.gBBBBBBBC',
            '.gBBBBBBCC',
            '..CCCCCCCC',
            '...EEEEEE.',
          ],
          _mail);
    default:
      a.sprite(
          3,
          9,
          const [
            '..AAAB.GG',
            '.AABBBBGG',
            'AABBBBBCg',
            'ABBBBBBCg',
            'BEEEEEECg',
            'BBWwwWBCg',
            'BnWWWWCC.',
            'nnCCCCCC.',
            '.EEEEEEE.',
          ],
          _mail);
  }
}

/// Büyük kırmızı kutu: pirinç levha, payandalı direk, taş dip.
void _bigRed(Art a, int dir) {
  _stake(a, 6, 15);
  a
    ..line(3, 16, 6, 20, Tone.wood2)
    ..line(11, 16, 8, 20, Tone.wood1);
  _stones(a, 4, 21);
  switch (dir) {
    case 1:
      a.sprite(
          1,
          5,
          const [
            '...AAAAAAA...',
            '.AAABBBBBBBD.',
            'AABBBBGGBBBCD',
            'ABBBBBGGBBBCD',
            'ABBBBBgBBBBCD',
            'BBBBBBgBBBBCG',
            'BBBBBBgBBBCCG',
            'CCCCCCCCCCCDE',
            'CCCCCCCCCCDDE',
            '.EEEEEEEEEEE.',
          ],
          _mail);
    case 2:
      a.sprite(
          1,
          5,
          const [
            '.GG.AAAAA....',
            '.GGAABBBBBB..',
            '.gAABBBBBBBC.',
            '.gABBBBBBBBC.',
            '.gBBBBDBBBBC.',
            '.gBBBBBBBBBC.',
            '..BBBBBBBBCC.',
            '..CCCCCCCCCC.',
            '..CCCCCCCCDD.',
            '..EEEEEEEEEE.',
          ],
          _mail);
    default:
      a.sprite(
          1,
          5,
          const [
            '...AAAAA...GG',
            '.AAABBBBBB.GG',
            'AABBBBBBBBCg.',
            'ABBBBBBBBBCg.',
            'BBEEEEEEBBCg.',
            'BBGGGGGGBBCg.',
            'BBggggggBBC..',
            'BBBBBBBBBCC..',
            'CCCCCCCCCCC..',
            'EEEEEEEEEEE..',
          ],
          _mail);
  }
}

/// Küçük çatılı ahşap kutu, bayraklı.
void _roofedBox(Art a, int dir) {
  _stake(a, 6, 15);
  a
    ..sprite(5, 15, const ['PPPpQ', '.PpQ.'], _mail)
    ..sprite(5, 20, const ['PPPpQ'], _mail);
  _stones(a, 4, 21);
  switch (dir) {
    case 1:
      // Yandan çatı yamacı görünür; ön yüz sağ kenarda.
      a.sprite(
          0,
          3,
          const [
            '...AAAAAAAA....',
            '..ABBBBBBBBC...',
            '.ABBBBCBBBBBC..',
            'ABBBBBBBBCBBBC.',
            'CCCCCCCCCCCCCD.',
            '.EEEEEEEEEEEE..',
            '.PPPPPPpPPPPQ..',
            '.PPPPPPpPPPPQG.',
            '.PPPPPPpPPPPQg.',
            '.PPPPPPpPPPPQg.',
            '.PPPPPPpPPPPQ..',
            '.QQQQQQQQQQQq..',
          ],
          _mail);
    case 2:
      a.sprite(
          0,
          2,
          const [
            '.......C.......',
            '.....AABBC.....',
            '...AABBBBBBC...',
            '.AABBBBBBBBBBC.',
            'ABBBBBBBBBBBBBC',
            'EEEEEEEEEEEEEEE',
            'G..PPPPpPPPPQ..',
            'g..PPPPpPPPPQ..',
            'g..PPPPpPPPPQ..',
            'g..PPPPpPPPPQ..',
            '...PPPPpPPPPQ..',
            '...PPPPpPPPPQ..',
            '...QQQQQQQQQq..',
          ],
          _mail);
    default:
      a.sprite(
          0,
          2,
          const [
            '.......C.......',
            '.....AABBC.....',
            '...AABBBBBBC...',
            '.AABBBBBBBBBBC.',
            'ABBBBBBBBBBBBBC',
            'EEEEEEEEEEEEEEE',
            '..PPPPPPPPPQ.GG',
            '..PqqqqqqqPQ.GG',
            '..PGGGGGGGPQ.g.',
            '..PPWWWWPPPQ.g.',
            '..PPWwwWPPPQ.g.',
            '..PPPPPPPPPQ...',
            '..QQQQQQQQQq...',
          ],
          _mail);
  }
}

void _mailSeason(Art a, int dir, int level, GardenSeason s) {
  switch (s) {
    case GardenSeason.winter:
      switch (level) {
        case 1:
          drift(a, dir == 1 ? 3 : 3, 9, dir == 1 ? '122333321' : '1233321');
          if (dir == 0) drift(a, 9, 10, '11');
        case 2:
          drift(a, 3, 8, '122333221');
        case 3:
          drift(a, 3, dir == 0 ? 10 : 9, dir == 0 ? '12332.1' : '1233321');
        case 4:
          drift(a, 2, 7, dir == 2 ? '..12333321' : '123333211');
        default:
          frost(a, 0, 14);
      }
      drift(a, 2, 23, '122');
      drift(a, 9, 23, '121');
    case GardenSeason.autumn:
      leaf(a, 10, 22);
      leaf(a, 1, 22, red: true);
    case GardenSeason.spring:
      bloom(a, 10, 21, pink: true);
      bloom(a, 2, 21);
    case GardenSeason.summer:
      break;
  }
}

// ── Kuş evi ──

/// Çatı: kırmızı ya da mavi.
const _roofs = [
  {
    'a': Tone.roof4,
    'R': Tone.roof3,
    'r': Tone.roof2,
    's': Tone.roof1,
  },
  {
    'a': Tone.water3,
    'R': Tone.water2,
    'r': Tone.water1,
    's': Tone.water0,
  },
];

const _bird = {
  ...kWoodKey,
  'W': Tone.cream,
  'w': Tone.plaster2,
  'v': Tone.plaster1,
  'G': Tone.gold1,
};

Piece birdhousePiece(int variant, int dir, int level, GardenSeason s) {
  final a = Art(16, 32);
  final key = {..._bird, ..._roofs[variant % 2]};
  void pole(int from, {int x = 7}) {
    for (var y = from; y < 32; y++) {
      a.sprite(x, y, const ['BD'], key);
    }
  }

  void draw(int x, int y, List<String> rows) => a.sprite(x, y, rows, key);

  switch (level) {
    case 1:
      // Tek tahta kutu, eğri sırık, boyalı tek tahta çatı.
      for (var y = 17; y < 32; y++) {
        a.sprite(y < 24 ? 7 : 6, y, const ['BD'], key);
      }
      switch (dir) {
        case 1:
          draw(3, 7, const [
            'aaaRR.....',
            'aRRRRRRrr.',
            'ssssrrrrss',
            '.CBBBBBBCs',
            '.BBBBCBBC.',
            '.BBBBCBBCA',
            '.BBBBCBBCD',
            '.BBBBCBBC.',
            '.BBBBCBBC.',
            '.CCCCCCCD.',
          ]);
        case 2:
          draw(3, 7, const [
            '.......RRa',
            '..rRRRRRRa',
            'ssrrrrssss',
            '.CBBBBBBC.',
            '.BBBCBBBC.',
            '.BBBCBBBC.',
            '.BBBCBBBC.',
            '.BBBCBBBC.',
            '.BBBCBBBC.',
            '.CCCCCCCD.',
          ]);
        default:
          draw(3, 7, const [
            'aaaRR.....',
            'aRRRRRRRr.',
            'ssssrrrrss',
            '.CBBBBBBC.',
            '.BBBEEBBC.',
            '.BBEEEEBC.',
            '.BBBEEBBC.',
            '.BBBAABBC.',
            '.BBBBCBBC.',
            '.CCCCCCCD.',
          ]);
      }
    case 2:
      pole(18);
      if (dir == 1) {
        draw(2, 7, const [
          '..aaaaaaaa..',
          '.aRRRRRRRRr.',
          'aRRRRRRRRrrs',
          'ssssssssssss',
          '.BBBBBBBBBC.',
          '.BBBBCBBBBC.',
          '.BBBBCBBBBCA',
          '.BBBBCBBBBCD',
          '.BBBBCBBBBC.',
          '.BBBBCBBBBC.',
          '.CCCCCCCCCD.',
        ]);
      } else {
        draw(2, 6, [
          '.....aR.....',
          '....aRRr....',
          '..aaRRRrrs..',
          '.aRRRBBrrrs.',
          'aRRBBBBBBrrs',
          '.ssBBBBBBss.',
          if (dir == 0) '..BBBEEBBC..' else '..BBBBBCBC..',
          if (dir == 0) '..BBEEEEBC..' else '..BBBBBCBC..',
          if (dir == 0) '..BBBEEBBC..' else '..BBBBBCBC..',
          if (dir == 0) '..BBBAABBC..' else '..BBBBBCBC..',
          '..BBBBBBBC..',
          '.CCCCCCCCCD.',
        ]);
      }
    case 3:
      // Boyalı duvar, kiremitli çatı.
      pole(19);
      if (dir == 1) {
        draw(1, 6, const [
          '...aaaaaaaa...',
          '..aRRRRRRRRr..',
          '.aRRrRRRrRRrs.',
          'aRRRRRRRRRRrrs',
          'ssssssssssssss',
          '..WWWWWWWWwv..',
          '..WWwwwWWWwv..',
          '..WWwEwWWWwvB.',
          '..WWwwwWWWwvD.',
          '..WWWWWWWWwv..',
          '..WWWWWWWWwv..',
          '..vvvvvvvvvv..',
          '.BBBBBBBBBBBC.',
        ]);
      } else {
        draw(1, 5, [
          '......aR......',
          '.....aRRr.....',
          '...aaRRRrrs...',
          '..aRRRrrrrrs..',
          '.aRRRrrrrrrrs.',
          'aRRRrrrrrrrrrs',
          'ssssssssssssss',
          '..WWWWWWWWwv..',
          if (dir == 0) '..WWBEEBWWwv..' else '..WWWWWWWWwv..',
          if (dir == 0) '..WWEEEEWWwv..' else '..WWWwwWWWwv..',
          if (dir == 0) '..WWBEEBWWwv..' else '..WWWWWWWWwv..',
          if (dir == 0) '..WWWAAWWWwv..' else '..WWWWWWWWwv..',
          '..vvvvvvvvvv..',
          '.BBBBBBBBBBBC.',
        ]);
      }
    case 4:
      // Sundurmalı: dikmeli küçük balkon.
      pole(19);
      a
        ..line(4, 19, 7, 23, Tone.wood2)
        ..line(11, 19, 8, 23, Tone.wood1);
      if (dir == 1) {
        draw(0, 3, const [
          '....aaaaaaaaa...',
          '...aRRRRRRRRRr..',
          '..aRRrRRRrRRRrs.',
          '.aRRRRRRRRRRRrrs',
          'aRRrRRRrRRRrRrrs',
          'ssssssssssssssss',
          '...WWWWWWWWwv...',
          '...WWwwwWWWwv...',
          '...WWwEwWWWwv...',
          '...WWwEwWWWwvC.C',
          '...WWwwwWWWwvC.C',
          '...WWWWWWWWwvBBC',
          '...WWWWWWWWwvC.C',
          '...vvvvvvvvvvC.C',
          '..AAAAAAAAAAAAAB',
          '..CCCCCCCCCCCCCD',
        ]);
      } else {
        draw(0, 2, [
          '.......aR.......',
          '......aRRr......',
          '....aaRRRrrs....',
          '...aRRRrrrrrs...',
          '..aRRRrrrrrrrs..',
          '.aRRRrrrrrrrrrs.',
          'aRRRrrrrrrrrrrrs',
          'ssssssssssssssss',
          '..WWWWWWWWWWwv..',
          if (dir == 0) '..WWWBEEBWWWwv..' else '..WWWWWWWWWWwv..',
          if (dir == 0) '..WWWEEEEWWWwv..' else '..WWWWwwwWWWwv..',
          if (dir == 0) '..WWWBEEBWWWwv..' else '..WWWWwwwWWWwv..',
          if (dir == 0) '..C.WWAAWW.CwC..' else '..WWWWWWWWWWwv..',
          if (dir == 0) '..CBBBBBBBBBBC..' else '..WWWWWWWWWWwv..',
          '..CvvvvvvvvvvC..',
          '.AAAAAAAAAAAAAB.',
          '.CCCCCCCCCCCCCD.',
        ]);
      }
    default:
      // İki katlı: bacalı, iki delikli, tepe süslü.
      pole(22);
      a
        ..line(4, 22, 7, 26, Tone.wood2)
        ..line(11, 22, 8, 26, Tone.wood1);
      if (dir == 1) {
        draw(0, 1, const [
          '...........BC...',
          '....aaaaaaaBCa..',
          '...aRRRRRRRBCRr.',
          '..aRRrRRRrRRRrrs',
          '.aRRRRRRRRRRRRrs',
          'ssssssssssssssss',
          '...WWWWWWWWWwv..',
          '...WWwEwWWWWwvB.',
          '...WWwwwWWWWwvD.',
          '...WWWWWWWWWwv..',
          '..aRRRRRRRRRRRs.',
          '.ssssssssssssss.',
          '...WWWWWWWWWwv..',
          '...WWwEwWWWWwv..',
          '...WWwEwWWWWwvB.',
          '...WWwwwWWWWwvD.',
          '...WWWWWWWWWwv..',
          '...vvvvvvvvvvv..',
          '.AAAAAAAAAAAAAAB',
          '.CCCCCCCCCCCCCCD',
        ]);
      } else {
        draw(0, 0, [
          '.......G........',
          '.......a...BC...',
          '......aRr..BC...',
          '....aaRRRrsBC...',
          '...aRRRrrrrrs...',
          '..aRRRrrrrrrrs..',
          '.ssssssssssssss.',
          '....WWWWWWwv....',
          if (dir == 0) '....WWEEWWwv....' else '....WWWWWWwv....',
          if (dir == 0) '....WWEEWWwv....' else '....WWwwWWwv....',
          '....WWWWWWwv....',
          '..aRRRRRRRRRRs..',
          '.ssssssssssssss.',
          '..WWWWWWWWWWwv..',
          if (dir == 0) '..WWWBEEBWWWwv..' else '..WWWWWWWWWWwv..',
          if (dir == 0) '..WWWEEEEWWWwv..' else '..WWWWwwwWWWwv..',
          if (dir == 0) '..WWWBEEBWWWwv..' else '..WWWWwwwWWWwv..',
          if (dir == 0) '..WWWWAAWWWWwv..' else '..WWWWWWWWWWwv..',
          '..vvvvvvvvvvvv..',
          '.AAAAAAAAAAAAAB.',
          '.CCCCCCCCCCCCCD.',
        ]);
      }
  }
  _birdSeason(a, dir, level, s);
  return Piece(a, ax: 8);
}

void _birdSeason(Art a, int dir, int level, GardenSeason s) {
  switch (s) {
    case GardenSeason.winter:
      final (x0, x1) = switch (level) {
        1 => (3, 13),
        2 => (2, 13),
        3 => (1, 14),
        4 => (0, 15),
        _ => (1, 14),
      };
      frost(a, x0, x1, thin: true);
      if (level == 5) {
        // Alt katın saçağında da biraz birikir.
        drift(a, 2, dir == 1 ? 11 : 12, '122');
        drift(a, 11, dir == 1 ? 11 : 12, '221');
      }
      drift(a, 4, 31, '12');
      drift(a, 9, 31, '21');
    case GardenSeason.autumn:
      leaf(a, 9, 30, red: true);
      leaf(a, 2, 30);
    case GardenSeason.spring:
      bloom(a, 9, 29);
      bloom(a, 3, 29, pink: true);
    case GardenSeason.summer:
      break;
  }
}

// ── Arı kovanı ──

const _hive = {
  ...kWoodKey,
  'a': Tone.gold2,
  'b': Tone.gold1,
  'c': Tone.gold0,
  'd': Tone.earth1,
  'W': Tone.cream,
  'w': Tone.plaster3,
  'v': Tone.plaster2,
  'u': Tone.plaster1,
  'M': Tone.water3,
  'N': Tone.water2,
  'n': Tone.water1,
  'R': Tone.roof3,
  'r': Tone.roof2,
  's': Tone.roof1,
  '4': Tone.stone4,
  '3': Tone.stone3,
  '2': Tone.stone2,
  '1': Tone.stone1,
  'G': Tone.gold1,
};

/// Uçuş ağzı ayaktan 7 piksel yukarıda (arılar oradan çıkar).
Piece apiaryPiece(int dir, int level, GardenSeason s) {
  final a = Art(18, 24);
  void draw(int x, int y, List<String> rows) => a.sprite(x, y, rows, _hive);

  /// Kutunun ayakları.
  void legs() => draw(3, 20, const [
        'CD........CD',
        'CD........CD',
        'BD........BD',
        'CE........CE',
      ]);

  /// Bir kat: 12 geniş, 5 yüksek. [light] yüz, [shade] gölge yanı.
  void box(int y, String l, String m, String d) {
    draw(3, y, [
      '$l$l$l$l$l$l$l$l$l$l$m$m',
      '$m$m$m$m$m$m$m$m$m$m$d$d',
      if (dir == 2) '$m$m$m$m$m$m$m$m$m$m$d$d' else '$m$m$m${d}EE$d$m$m$m$d$d',
      '$m$m$m$m$m$m$m$m$m$m$d$d',
      '$d$d$d$d$d$d$d$d$d$d$d$d',
    ]);
  }

  /// Uçuş ağzı ve konma tahtası.
  void door(int y) {
    switch (dir) {
      case 0:
        draw(5, y, const ['EEEEEEEE']);
        draw(4, y + 1, const ['AAAAAAAAAB', 'CCCCCCCCCD']);
      case 1:
        draw(12, y - 1, const ['EE', 'EE']);
        draw(13, y + 1, const ['AAAB', 'CCCD']);
    }
  }

  switch (level) {
    case 1:
      // Hasır sepet kovan, tabure üstünde.
      draw(2, 7, const [
        '......cc......',
        '....aaaabc....',
        '...abbbbbbc...',
        '..cccccccccd..',
        '..abbbbbbbbc..',
        '.abbbbbbbbbbc.',
        '.cccccccccccd.',
        '.abbbbbbbbbbc.',
        'abbbbbbbbbbbbc',
        'ccccccccccccdd',
        'abbbbbbbbbbbbc',
        'cccccccccccccd',
      ]);
      if (dir == 0) draw(7, 15, const ['.EE.', 'EEEE', 'EEEE']);
      if (dir == 1) draw(13, 15, const ['EE', 'EE', 'EE']);
      draw(1, 19, const [
        'AAAAAAAAAAAAAAAB',
        'BCCCCCCCCCCCCCCD',
      ]);
      draw(3, 21, const ['CD........CD', 'BD........BD', 'CE........CE']);
    case 2:
      // Tek katlı ahşap kovan.
      legs();
      draw(1, 9, const [
        '.AAAAAAAAAAAAAB.',
        'ABBBBBBBBBBBBBBC',
        'DDDDDDDDDDDDDDDE',
      ]);
      box(12, 'A', 'B', 'D');
      draw(3, 17, const ['BBBBBBBBBBCC', 'CCCCCCCCCCDD', 'DDDDDDDDDDEE']);
      door(17);
    case 3:
      // İki katlı beyaz kovan, kiremit rengi kapak.
      legs();
      draw(1, 4, const [
        '.RRRRRRRRRRRRRr.',
        'RRRRRRRRRRRRRRrs',
        'ssssssssssssssss',
      ]);
      box(7, 'W', 'w', 'u');
      box(12, 'W', 'w', 'u');
      draw(3, 17, const ['wwwwwwwwwwvv', 'vvvvvvvvvvuu', 'uuuuuuuuuuuu']);
      door(17);
    case 4:
      // Mavi alt kat, teneke kapak, taş dayanak.
      draw(2, 20, const [
        '.33......33...',
        '3322....3322..',
        '2211....2211..',
        '2111....2111..',
      ]);
      draw(1, 3, const [
        '...4444444444...',
        '.44333333333322.',
        '4333333333333221',
        '1111111111111111',
      ]);
      box(7, 'W', 'w', 'u');
      box(12, 'M', 'N', 'n');
      draw(3, 17, const ['NNNNNNNNNNnn', 'nnnnnnnnnnnn', 'DDDDDDDDDDDD']);
      door(17);
    default:
      // Üç katlı, beşik çatılı.
      draw(3, 21, const ['CD........CD', 'BD........BD', 'CE........CE']);
      draw(1, 0, const [
        '.......RR.......',
        '.....RRRRrr.....',
        '...RRRRRrrrrr...',
        '.RRRRRrrrrrrrrr.',
        'RRRrrrrrrrrrrrrs',
        'ssssssssssssssss',
      ]);
      box(6, 'W', 'w', 'u');
      box(11, 'M', 'N', 'n');
      box(16, 'W', 'w', 'u');
      door(18);
      if (dir == 0) draw(7, 3, const ['GG', 'GG']);
      a
        ..rect(8, 3, 2, 2, Tone.wood0)
        ..dot(8, 3, Tone.wood1);
  }
  calm(a, const {
    Tone.wood0: Tone.wood1,
    Tone.wood4: Tone.wood3,
    Tone.stone1: Tone.stone2,
  });
  _hiveSeason(a, level, s);
  return Piece(a, ax: 9);
}

void _hiveSeason(Art a, int level, GardenSeason s) {
  switch (s) {
    case GardenSeason.winter:
      switch (level) {
        case 1:
          drift(a, 6, 9, '123321');
          drift(a, 4, 11, '12');
          drift(a, 12, 11, '21');
          drift(a, 2, 19, '22');
          drift(a, 14, 19, '22');
        case 2:
          drift(a, 1, 10, '12333333332221');
        case 3:
          drift(a, 1, 5, '12333333332221');
        case 4:
          drift(a, 2, 5, '123333333321');
        default:
          frost(a, 1, 16);
      }
      drift(a, 1, 23, '22');
      drift(a, 15, 23, '22');
    case GardenSeason.autumn:
      leaf(a, 14, 22);
      leaf(a, 0, 22, red: true);
    case GardenSeason.spring:
      bloom(a, 14, 21);
      bloom(a, 0, 21, pink: true);
    case GardenSeason.summer:
      break;
  }
}
