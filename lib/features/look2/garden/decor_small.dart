// Küçük biblolar: hasır kedi yatağı, mama kabı, sırlı cüce, solmuş flamingo,
// balkabağı feneri.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'things_kit.dart';

// ── Kedi yatağı (18×10) ──

const _bed = {
  'a': Tone.wood4,
  'b': Tone.wood3,
  'c': Tone.wood2,
  'd': Tone.wood1,
  // Soluk gül kurusu minder, ortasında pati izi.
  'p': Tone.bloom1,
  'q': Tone.bloom0,
  'r': Tone.bloom2,
  'w': Tone.plaster2,
};

Piece catBedPiece(int dir, GardenSeason s) {
  final a = Art(18, 11)
    ..sprite(
        0,
        dir == 2 ? 1 : 0,
        switch (dir) {
          // Arkadan: yüksek örgü sırt bize dönük.
          2 => const [
              '.....aaaaaaaa.....',
              '...aabccbccbcaa...',
              '..abccbccbccbccb..',
              '.abccbccbccbccbcb.',
              '.aaaaaaaaaaaaaaac.',
              '.bccbccbccbccbccc.',
              '.bccbccbccbccbccd.',
              '.aaaaaaaaaaaaaaac.',
              '..cdccdccdccdccd..',
              '....dddddddddd....',
            ],
          // Yandan: sırt solda yüksek, giriş sağda alçak.
          1 => const [
              '....aaaaaaa.......',
              '..aabccbccbaa.....',
              '.abcdcddcddcbaa...',
              '.abdcddcddcddcbaa.',
              '.abrrrpppppppppppq',
              '.acrppwpwpppppppqq',
              '.accpppwwwppppppqq',
              '.aaaaaqqqqqqqqqqq.',
              '.bccbcaaaaaaaaaac.',
              '..cdccdccdccdccd..',
              '...dddddddddddd...',
            ],
          _ => const [
              '....aaaaaaaaaa....',
              '..aabccbccbccbaa..',
              '.abcdcddcddcddcbc.',
              '.abdcddcddcddcdbc.',
              '.abqrrpppppppqqbc.',
              '.abrrpwpwpppppqbc.',
              'aaarppwwwppppqaabc',
              'bcbaappppppqaabccc',
              '.bccbaaaaaaaabccc.',
              '..cdccdccdccdccd..',
              '...dddddddddddd...',
            ],
        },
        _bed);
  switch (s) {
    case GardenSeason.winter:
      patch(a, 4, dir == 2 ? 1 : 0, const ['.WWWWWWWw.', 'WWw.......']);
      patch(a, 8, 5, const ['.WWW.', 'WWWWw', '.www.']);
    case GardenSeason.autumn:
      leaf(a, 9, 6);
    case GardenSeason.spring:
      bloom(a, 0, 8);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 9, tall: 6);
}

// ── Mama kabı (10×8) ──

const _bowlKey = {
  's': Tone.cream,
  't': Tone.stone4,
  'h': Tone.water3,
  'w': Tone.water2,
  'W': Tone.water1,
  'k': Tone.earth1,
  'K': Tone.earth2,
};

Piece foodBowlPiece(int dir, GardenSeason s) {
  final a = Art(10, 8)
    ..sprite(
        0,
        2,
        const [
          '...KKk....',
          '..KKkKKk..',
          '.tsssssst.',
          '.hwwwwwwW.',
          '.hwwwwwwW.',
          '..WWWWWW..',
        ],
        _bowlKey);
  // Pati izi önde; yandan sağa kayar, arkadan görünmez.
  if (dir != 2) {
    a.sprite(dir == 1 ? 5 : 3, 5, const ['s.s', '.s.'], _bowlKey);
  }
  if (s == GardenSeason.winter) {
    patch(a, 2, 2, const ['.WWW..', 'WWWWw.']);
  }
  if (s == GardenSeason.autumn) leaf(a, 0, 0, red: true);
  return Piece(a, ax: 5, tall: 3);
}

// ── Bahçe cücesi (11×15), sırlı seramik ──

Piece gnomePiece(int variant, int dir, GardenSeason s) {
  final blue = variant.isOdd;
  final key = {
    // Şapka rampası (4 açık … 1 koyu).
    '4': blue ? Tone.water2 : Tone.roof4,
    '3': blue ? Tone.water1 : Tone.roof3,
    '2': blue ? Tone.water0 : Tone.roof2,
    '1': blue ? Tone.water0 : Tone.roof1,
    // Önlük.
    'T': blue ? Tone.leaf4 : Tone.water2,
    't': blue ? Tone.leaf3 : Tone.water1,
    'u': blue ? Tone.leaf2 : Tone.water0,
    'w': Tone.cream,
    'v': Tone.stone4,
    'S': Tone.skin2,
    'n': Tone.skin1,
    'k': Tone.ink,
    'b': Tone.wood1,
    'G': Tone.gold1,
  };
  final a = Art(11, 15)
    ..sprite(
        0,
        1,
        switch (dir) {
          1 => const [
              '..3........',
              '..43.......',
              '...433.....',
              '...4332....',
              '...43332...',
              '..4333221..',
              '...wSSSS...',
              '...wwSSkS..',
              '...wwwwSnn.',
              '...wwwwwvv.',
              '...Ttwwwvv.',
              '...TtbbGG..',
              '...Tttttu..',
              '...bb..bb..',
            ],
          2 => const [
              '....3......',
              '....43.....',
              '....433....',
              '...44332...',
              '...433321..',
              '..44333221.',
              '...vvwwvv..',
              '..SSwwwwnn.',
              '...vvwwvv..',
              '..Ttttttu..',
              '..Ttttttuu.',
              '..bbbbbbbb.',
              '...Ttttuu..',
              '...bb..bb..',
            ],
          _ => const [
              '......3....',
              '.....43....',
              '....4332...',
              '....4332...',
              '...433321..',
              '..44333221.',
              '...SSSSnn..',
              '..wSkSSkvv.',
              '..wwSnnSvv.',
              '..wwwwwwvv.',
              '..Ttwwwwtt.',
              '..TtbGGbuu.',
              '..Ttttvvtu.',
              '...bb..bb..',
            ],
        },
        key);
  switch (s) {
    case GardenSeason.winter:
      final x = dir == 1 ? 3 : (dir == 2 ? 3 : 4);
      patch(a, x, dir == 1 ? 3 : 4, const ['WW..', 'WWWW']);
      drift(a, 0, 14, '12');
      drift(a, 8, 14, '21');
    case GardenSeason.autumn:
      leaf(a, 0, 13, red: true);
    case GardenSeason.spring:
      bloom(a, 0, 12, pink: blue);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 5);
}

// ── Flamingo (12×21) ──

const _pink = {
  '4': Tone.bloom3,
  '3': Tone.bloom2,
  '2': Tone.bloom1,
  '1': Tone.bloom0,
  'k': Tone.ink,
  's': Tone.cream,
  'g': Tone.stone3,
  'G': Tone.stone1,
};

Piece flamingoPiece(int dir, GardenSeason s) {
  final a = Art(12, 21)
    ..sprite(
        0,
        1,
        switch (dir) {
          // Yarım dönük: gövde dar, baş öne.
          1 => const [
              '.....333....',
              '....43k32...',
              '....43..sk..',
              '....43...k..',
              '....43......',
              '.....43.....',
              '.....43.....',
              '....43......',
              '...44332....',
              '..4433332...',
              '..4333322...',
              '..2233322...',
              '...22221....',
              '....g..G....',
              '....g..G....',
              '....g.G.....',
              '....g..G....',
              '....g..G....',
              '....g.......',
              '...gg.......',
            ],
          2 => const [
              '....33......',
              '...4332.....',
              '...432......',
              '...43.......',
              '....43......',
              '....43......',
              '....43......',
              '....43......',
              '...443332...',
              '..44333332..',
              '..43344322..',
              '..23343321..',
              '...224321...',
              '....g21G....',
              '....g..G....',
              '....g..G....',
              '....g..G....',
              '....g..G....',
              '....g..G....',
              '...gg..GG...',
            ],
          _ => const [
              '......333...',
              '.....43k32..',
              '.....43..sk.',
              '.....43...k.',
              '.....43.....',
              '......43....',
              '......43....',
              '.....43.....',
              '..4443332...',
              '.443333322..',
              '44333333221.',
              '1.22332221..',
              '....22211...',
              '.....g..G...',
              '.....g..G...',
              '.....g...G..',
              '.....g..G...',
              '.....g.GG...',
              '.....g......',
              '....ggg.....',
            ],
        },
        _pink);
  switch (s) {
    case GardenSeason.winter:
      final x = dir == 2 ? 3 : (dir == 1 ? 4 : 5);
      patch(a, x, 1, const ['.WWW', 'W...']);
      patch(a, 3, 9, const ['WW..', '.wWw']);
      drift(a, 1, 20, '121');
      drift(a, 8, 20, '21');
    case GardenSeason.autumn:
      leaf(a, 8, 19);
    case GardenSeason.spring:
      bloom(a, 8, 18);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: dir == 1 ? 5 : 6);
}

// ── Balkabağı feneri (11×12) ──

const _pumpkin = {
  '4': Tone.gold1,
  '3': Tone.gold0,
  '2': Tone.wood3,
  '1': Tone.wood2,
  'd': Tone.wood1,
  'g': Tone.glow1,
  'o': Tone.glow0,
  'M': Tone.leaf2,
  'm': Tone.leaf3,
};

Piece jackLanternPiece(int dir, GardenSeason s) {
  final a = Art(11, 12)
    ..sprite(
        0,
        1,
        switch (dir) {
          // Yüz sağa döner: yalnız yarısı görünür.
          1 => const [
              '.....mm....',
              '.....M.....',
              '...44M332..',
              '.443323dd1.',
              '433233dggd1',
              '4332332gg2g',
              '433233dd221',
              '433233gggg1',
              '.33233gogo.',
              '..2212221..',
              '...22111...',
            ],
          2 => const [
              '.....mm....',
              '.....M.....',
              '...4oMo32..',
              '.443323321.',
              '43323332321',
              '43323332321',
              '43323332321',
              '43323332321',
              '.332333232.',
              '..2212221..',
              '...22111...',
            ],
          _ => const [
              '.....mm....',
              '.....M.....',
              '...44M332..',
              '.4dd332dd1.',
              '4dggd3dggd1',
              '4ggg33ggg21',
              '433dddd2321',
              '4ggddgddgg1',
              '.3ggogogg2.',
              '..22oo221..',
              '...22111...',
            ],
        },
        _pumpkin);
  switch (s) {
    case GardenSeason.winter:
      patch(a, 2, 2, const ['.WW...WW', 'WWW.....']);
      drift(a, 0, 11, '12');
      drift(a, 9, 11, '21');
    case GardenSeason.autumn:
      leaf(a, 0, 10);
      leaf(a, 8, 10, red: true);
    case GardenSeason.spring:
      bloom(a, 0, 9);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 5);
}
