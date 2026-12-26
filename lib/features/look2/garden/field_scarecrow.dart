// Korkuluk. Üstündeki lacivert ceket elli yıl önceki damadındır: her
// seviyede, her mevsimde aynı ceket, aynı piksel. Yenilenen direk, şapka,
// saman ve dibidir.

import '../../garden/garden_time.dart';
import '../kit.dart';

/// Tuval ve direğin ortası.
const int _w = 25, _h = 38, _cx = 12;

const _coatKey = {
  'H': Tone.water2,
  'B': Tone.water1,
  'D': Tone.water0,
  'C': Tone.cream,
  'R': Tone.roof3,
  'f': Tone.bloom2,
  'g': Tone.gold1,
};

/// Damat ceketi: açık yaka, gömlek, yakada çiçek, arkada iki kuyruk.
const _coatFront = [
  '.......HHCCCBD.......',
  '...HHHHBBDCCCDBBBDD..',
  'HHHBBBHBBDCRCDBBBBBDD',
  'HBBBDDHBBBDCDBBDDBBBD',
  'BBD...HCfBDCDBBD..DBD',
  'DD....HBfBBDBBBD...DD',
  '......HBBBBgDBBD.....',
  '......HBBBBDBBBD.....',
  '......HBBBBgDBBD.....',
  '.....HBBBBDDDBBBD....',
  '.....HBBBD...DBBD....',
  '.....HBBD.....DBD....',
  '.....DDD.......DD....',
];
const _coatBack = [
  '.......HHDDDBD.......',
  '...HHHHBBBBDBBBBBDD..',
  'HHHBBBHBBBBDBBBBBBBDD',
  'HBBBDDHBBBBDBBBDDBBBD',
  'BBD...HBBBBDBBBD..DBD',
  'DD....HBBBBDBBBD...DD',
  '......HBBBBDBBBD.....',
  '......HBgBBDBgBD.....',
  '......HBBBBDBBBD.....',
  '.....HBBBBBDBBBBD....',
  '.....HBBBD...DBBD....',
  '.....HBBD.....DBD....',
  '.....DDD.......DD....',
];

/// Yandan (sağa bakar): yakın yen gövdenin önünde sarkar.
const _coatSide = [
  '...HBBBCC..',
  '..HBBBBDCD.',
  '..HBBBBBDR.',
  '..HBHHBBDC.',
  '..HHBBBDBf.',
  '..HHBBBDBD.',
  '..HHBBDDBg.',
  '..HHBBDBBD.',
  '..HBDDDBD..',
  '.HBBBBBBD..',
  '.HBBD.DBD..',
  'HBBD..DD...',
  'DDD........',
];

/// Saman rengi: seviye 1'de solmuş.
Map<String, Tone> _strawKey(int level) => level == 1
    ? const {'a': Tone.earth4, 'b': Tone.earth3, 'c': Tone.earth2}
    : const {'a': Tone.gold2, 'b': Tone.gold1, 'c': Tone.gold0};

void _post(Art a, int level, int armY, bool side) {
  final base = level == 1 ? -3 : 0;
  for (var y = armY - 6; y < _h; y++) {
    // Eski direk yatmıştır.
    final lean = level == 1 ? (base * (y - armY) / (_h - armY)).round() : 0;
    final x = _cx + lean;
    a
      ..dot(x - 1, y, Tone.wood3)
      ..dot(x, y, Tone.wood2)
      ..dot(x + 1, y, Tone.wood1);
    if (level >= 4) a.dot(x - 2, y, Tone.wood4);
  }
  // Kol sırığı; yandan bakınca ucu bize dönüktür, görünmez.
  if (side) return;
  a
    ..rect(_cx - 9, armY, 19, 1, Tone.wood3)
    ..rect(_cx - 9, armY + 1, 19, 1, Tone.wood1);
}

void _foot(Art a, int level, bool winter) {
  final x = level == 1 ? _cx - 2 : _cx;
  const stone = {
    'h': Tone.stone4,
    's': Tone.stone3,
    'm': Tone.stone3,
    'd': Tone.stone1,
  };
  switch (level) {
    case 1 || 2:
      a.sprite(x - 4, _h - 3, const [
        '...ee....',
        '.eeeeede.',
        'eeddddddd',
      ], const {
        'e': Tone.earth1,
        'd': Tone.earth0,
      });
    case 3:
      a.sprite(
          x - 5,
          _h - 4,
          const [
            '.hs.....hs.',
            'hssm.d.hssm',
            'smmd.d.smmd',
            '.ddd...ddd.',
          ],
          stone);
    default:
      a.sprite(
          x - 6,
          _h - 5,
          const [
            '...hhhhhhh...',
            '.hhsssmsssmd.',
            'hssmssmssmssd',
            'smmmdmmmdmmmd',
            '.dddddddddddd',
          ],
          stone);
  }
  if (level >= 5) {
    // Dibine dayanmış bir demet buğday.
    a.sprite(x + 4, _h - 10, const [
      '.a..a..',
      'ab.ab.a',
      'bc.bcab',
      '.b.bbc.',
      '.bcbcc.',
      '..kkk..',
      '..bcb..',
      '.bc.cb.',
    ], const {
      'a': Tone.gold2,
      'b': Tone.gold1,
      'c': Tone.gold0,
      'k': Tone.roof3,
    });
  }
  if (winter) {
    a
      ..rect(x - 5, _h - 4, 3, 1, Tone.cream)
      ..rect(x + 2, _h - 3, 3, 1, Tone.cream);
  }
}

/// Kol uçlarından ve etekten çıkan saman.
void _straw(Art a, int level, int top, bool side) {
  final key = _strawKey(level);
  final full = level >= 3;
  if (side) {
    a.sprite(
        _cx - 2,
        top + 8,
        full
            ? const ['abbc', 'abbc', 'a.bc', '.b..']
            : const ['abc', 'a.c', '.b.'],
        key);
  } else {
    final tuft =
        full ? const ['abb', 'abc', 'a.c', '.b.'] : const ['ab.', 'a.c', '.b.'];
    a.sprite(_cx - 10, top + 6, tuft, key);
    a.sprite(_cx + 8, top + 6, tuft, key, flip: true);
  }
  a.sprite(
      _cx - 3,
      top + 10,
      full
          ? const ['abbabcc', 'a.bab.c', '..b.c..']
          : const ['.b.a.c.', '...b...'],
      key);
}

void _head(Art a, int level, int top, int dir) {
  final y = top - 6;
  const sack = {
    'p': Tone.plaster1,
    'P': Tone.plaster2,
    'q': Tone.plaster0,
    'k': Tone.ink,
    'm': Tone.wood1,
  };
  a.sprite(
      _cx - 4,
      y,
      switch (dir) {
        1 => const [
            '..PPPPp..',
            '.PPPPPPp.',
            '.pPPPPkPq',
            '.pPPPPPPP',
            '.pPPPmmPq',
            '..qppppq.',
            '...sss...',
          ],
        2 => const [
            '..pPPPp..',
            '.pPPPPPq.',
            '.pPPqPPq.',
            '.pPqPPPq.',
            '.pPPqPPq.',
            '..qqqqq..',
            '...sss...',
          ],
        _ => const [
            '..PPPPp..',
            '.PPPPPPp.',
            '.pkPPPkPq',
            '.pPPqPPPq',
            '.pPmpmpPq',
            '..qppppq.',
            '...sss...',
          ],
      },
      {...sack, 's': _strawKey(level)['c']!});
  if (level == 1 && dir == 0) {
    // Yamalı çuval.
    a
      ..rect(_cx + 1, y + 1, 2, 2, Tone.earth2)
      ..dot(_cx + 1, y + 3, Tone.wood1);
  }
}

void _hat(Art a, int level, int top, int dir, bool winter) {
  final key = {
    // Eski şapka güneşten kararmıştır; solgun yüzden ayrılır.
    ...level == 1
        ? const {'a': Tone.earth2, 'b': Tone.earth1, 'c': Tone.wood2}
        : _strawKey(level),
    'r': level >= 4 ? Tone.roof3 : (level == 1 ? Tone.wood1 : Tone.wood2),
    'R': Tone.wood1,
  };
  final rows = switch (level) {
    // Tepesi çökük, kenarı yırtık.
    1 => const [
        '....aab..bb....',
        '....abbbbbc....',
        '....rrrrrRR....',
        '.aabbbbb..bbcc.',
        '..b.c.....c....',
      ],
    2 => const [
        '.....aaab......',
        '....aabbbc.....',
        '....abbbbc.....',
        '....rrrrrR.....',
        '.aaaabbbbbbccc.',
        '..b.c.....c.b..',
      ],
    3 || 4 => const [
        '.....aaab......',
        '....aabbbbc....',
        '....aabbbbc....',
        '....rrrrrRR....',
        'aaaaaabbbbbbccc',
        '.bbbccccccccc..',
      ],
    _ => const [
        '......aab......',
        '....aaaabbc....',
        '....aabbbbc....',
        '....aabbbbc....',
        '....rrrrrRR....',
        'aaaaaabbbbbbccc',
        '.bbbccccccccc..',
      ],
  };
  final x = _cx - 7 + (dir == 1 ? 1 : 0);
  final y = top - 6 - rows.length + 2;
  a.sprite(x, y, rows, key);
  if (level >= 4 && dir != 2) {
    a.sprite(x + 9, y + rows.length - 4, const [
      'fF.',
      'ffl',
    ], const {
      'f': Tone.bloom2,
      'F': Tone.cream,
      'l': Tone.leaf3,
    });
  }
  if (winter) {
    // Tepede ve kenarda kar.
    for (var cx = x; cx < x + 15; cx++) {
      for (var cy = y; cy < y + rows.length; cy++) {
        if (a.at(cx, cy) == Tone.none) continue;
        a.dot(cx, cy, Tone.cream);
        if (cy > y && cy < y + 3) a.dot(cx, cy + 1, Tone.stone4);
        break;
      }
    }
  }
}

Piece scarecrowPiece(int dir, int level, GardenSeason s) {
  final a = Art(_w, _h), winter = s == GardenSeason.winter;
  // Ceketin omuz satırı: seviye arttıkça direk uzar.
  final top = 40 - const [0, 20, 21, 22, 23, 24][level] - 3;
  _post(a, level, top + 2, dir == 1);
  _straw(a, level, top, dir == 1);
  switch (dir) {
    case 1:
      a.sprite(_cx - 5, top, _coatSide, _coatKey);
      // Bize uzanan kol: yenin ağzı ve içinden fışkıran saman.
      a.sprite(_cx - 3, top + 3, const [
        '.DDD.',
        'DabcD',
        'DbacD',
        '.acc.',
        '.a.b.',
        '.a...',
      ], {
        ..._coatKey,
        ..._strawKey(level),
      });
    case 2:
      a.sprite(_cx - 10, top, _coatBack, _coatKey);
    default:
      a.sprite(_cx - 10, top, _coatFront, _coatKey);
  }
  // Ceketin altından görünen direk.
  _head(a, level, top, dir);
  _hat(a, level, top, dir, winter);
  _foot(a, level, winter);
  if (winter) {
    final spans = dir == 1 ? const [(-3, 2)] : const [(-7, 3), (4, 3)];
    for (final (x, w) in spans) {
      a.rect(_cx + x, top + 1, w, 1, Tone.cream);
    }
  }
  return Piece(a, ax: _cx, ay: _h - 1);
}
