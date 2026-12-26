// Tek seviyeli küçük eşyalar: fıçı, sandıklar, saman, el arabası, odunluk
// ve yön tabelası.

import '../../garden/garden_time.dart';
import '../kit.dart';
import '../props.dart' as corner;
import 'things_kit.dart';

// ── Fıçı (13×15) ──

/// Açık ağız: içinde su; kışın buz tutar.
Piece barrelPiece(int variant, int dir, GardenSeason s) {
  final a = Art(13, 15);
  final winter = s == GardenSeason.winter;
  a.blit(corner.barrel().art, 1, 2);
  if (variant == 0) {
    a.sprite(
        1,
        2,
        winter
            ? const [
                '..BAAAAAB..',
                '.BxxzzzzzC.',
                '.CzzzxxzzD.',
              ]
            : const [
                '..BAAAAAB..',
                '.BxxWWWWWC.',
                '.CwwwwxxwD.',
              ],
        const {
          ...kWoodKey,
          'W': Tone.water2,
          'w': Tone.water1,
          'x': Tone.water3,
          'z': Tone.cream,
        });
  } else {
    // Kapakta tutacak.
    a
      ..rect(5, 3, 3, 1, Tone.wood1)
      ..rect(5, 2, 3, 1, Tone.wood4);
  }
  // Musluk: önde ortada, yanda sağa taşar, arkada yok.
  const tap = {
    'G': Tone.gold1,
    'g': Tone.gold0,
    'w': Tone.water2,
  };
  if (dir == 0) a.sprite(5, 9, const ['GGg', '.g.'], tap);
  if (dir == 1) a.sprite(10, 9, const ['.GG', 'GGg', '..g'], tap);
  if (dir == 2) {
    a.rect(6, 7, 1, 6, Tone.wood1);
  }
  switch (s) {
    case GardenSeason.winter:
      if (variant == 1) {
        drift(a, 2, 4, '123333321');
      } else {
        drift(a, 1, 4, '1');
        drift(a, 11, 4, '1');
        drift(a, 3, 2, '11..1');
      }
      drift(a, 0, 14, '122');
      drift(a, 10, 14, '21');
    case GardenSeason.autumn:
      leaf(a, variant == 0 ? 4 : 6, variant == 0 ? 3 : 2);
      leaf(a, 10, 13, red: true);
    case GardenSeason.spring:
      bloom(a, 0, 12);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 6);
}

// ── Sandıklar (önden 20×18, yandan 16×28) ──

/// Tahta sandık: üstte ince üst yüz, önde iki tahta ve köşe dikmeleri.
void _crate(Art a, int x, int y, int w, int h,
    {bool open = false, int brace = 0}) {
  // Üst yüz.
  a
    ..rect(x, y, w, 2, open ? Tone.wood0 : Tone.wood4)
    ..rect(x, y, w, 1, Tone.wood4)
    ..rect(x + w - 1, y, 1, 2, Tone.wood2);
  if (!open) a.rect(x + 1, y + 1, w - 2, 1, Tone.wood3);
  // Ön yüz.
  a
    ..rect(x, y + 2, w, h - 2, Tone.wood2)
    ..rect(x, y + 2, w, 1, Tone.wood3)
    ..rect(x, y + 2 + (h - 2) ~/ 2, w, 1, Tone.wood1)
    ..rect(x, y + 3 + (h - 2) ~/ 2, w, 1, Tone.wood3)
    ..rect(x, y + 2, 2, h - 2, Tone.wood3)
    ..rect(x, y + 2, 1, h - 2, Tone.wood4)
    ..rect(x + w - 2, y + 2, 2, h - 2, Tone.wood2)
    ..rect(x + w - 1, y + 2, 1, h - 2, Tone.wood1)
    ..rect(x, y + h - 1, w, 1, Tone.wood1);
  if (brace != 0) {
    a.line(brace > 0 ? x + 2 : x + w - 3, y + h - 3,
        brace > 0 ? x + w - 3 : x + 2, y + 3, Tone.wood1);
  }
}

/// Lahana, domates ve havuç (8×4).
void _veg(Art a, int x, int y, GardenSeason s) => a.sprite(
        x,
        y,
        s == GardenSeason.winter
            ? const [
                '..zz....',
                '.zzzz.zz',
                'zzzzzzzz',
                'wzzwwzzw',
              ]
            : const [
                '..G...H.',
                '.GGH.TTo',
                'GGHHITUop',
                'HHIIUUVpp',
              ],
        const {
          'G': Tone.leaf4,
          'H': Tone.leaf3,
          'I': Tone.leaf2,
          'T': Tone.roof4,
          'U': Tone.roof3,
          'V': Tone.roof2,
          'o': Tone.gold1,
          'p': Tone.gold0,
          'z': Tone.cream,
          'w': Tone.stone4,
        });

Piece cratesPiece(int dir, GardenSeason s) {
  if (dir == 1) return _cratesSide(s);
  final a = Art(20, 18);
  if (dir == 0) {
    _crate(a, 0, 9, 12, 9, brace: 1);
    _crate(a, 12, 11, 8, 7);
    _crate(a, 2, 3, 9, 6, open: true);
    _veg(a, 2, 1, s);
  } else {
    _crate(a, 8, 9, 12, 9);
    _crate(a, 0, 11, 8, 7, brace: -1);
    _crate(a, 9, 3, 9, 6, open: true);
    _veg(a, 9, 1, s);
  }
  switch (s) {
    case GardenSeason.winter:
      drift(a, dir == 0 ? 13 : 1, 11, '1233321');
      drift(a, dir == 0 ? 0 : 17, 9, dir == 0 ? '22' : '221');
      drift(a, 0, 17, '12');
    case GardenSeason.autumn:
      leaf(a, dir == 0 ? 14 : 3, 11);
      leaf(a, 8, 16, red: true);
    case GardenSeason.spring:
      bloom(a, dir == 0 ? 16 : 2, 15);
    case GardenSeason.summer:
      break;
  }
  return Piece(a);
}

Piece _cratesSide(GardenSeason s) {
  final a = Art(16, 28);
  // Uzakta büyük sandık ve üstünde sebzeli; önde, sağa kaymış küçük sandık.
  _crate(a, 0, 13, 12, 11, brace: 1);
  _crate(a, 1, 9, 9, 5, open: true);
  _veg(a, 1, 7, s);
  _crate(a, 7, 20, 9, 8);
  switch (s) {
    case GardenSeason.winter:
      drift(a, 8, 21, '1233321');
      drift(a, 0, 14, '22');
      drift(a, 2, 27, '12');
    case GardenSeason.autumn:
      leaf(a, 10, 20);
    case GardenSeason.spring:
      bloom(a, 0, 25);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 8);
}

// ── Saman (24×19) ──

const _straw = {
  'a': Tone.gold2,
  'b': Tone.gold1,
  'c': Tone.gold0,
  'd': Tone.earth1,
  's': Tone.wood2,
};

Piece haystackPiece(int dir, GardenSeason s) {
  final a = Art(24, 19);
  switch (dir) {
    case 1:
      // Döndürülmüş balya: bir ucu bize, uzun yüzü gölgede sağda.
      a
        ..sprite(
            2,
            7,
            const [
              '.aaaaaaaaaaaaaaaaaab',
              'aaaaaabaaaaaacccbbbc',
              'abbbbbbbbbbbbccsccbc',
              'abbccccccccbbcbsbbcc',
              'abbcaaaaaacbbccscbcc',
              'abbcabbbbccbbcbsbbcc',
              'abbcabccbccbbccsccbc',
              'abbcabbbbccbbcbsbbcc',
              'abbcccccccccbccscbcc',
              'abbbbbbbbbbbbcbsbbcc',
              'bccccccccccccdcscccd',
              '.ddddddddddddddddd..',
            ],
            _straw)
        ..sprite(
            5,
            2,
            const [
              '..aaaaaaaaaab',
              '.aaaaabaaaaacc',
              'abbbbbbbbbbccb',
              'abccccccccbcsb',
              'abcabbbbccbcsc',
              'bccccccccccdsd',
            ],
            _straw);
    case 2:
      a
        ..sprite(
            1,
            7,
            const [
              '.aaaaaaaaaaaaaaaaaaaab',
              'aaaabaaaaaaaaaabaaaabc',
              'abbbbbbbbbbbbbbbbbbbbc',
              'bbbbsbbbbccbbbbbbsbbbc',
              'bccbsbbbbbbbbccbbsbbcc',
              'bbbbsbbccbbbbbbbbsccbc',
              'cbbbsbbbbbbbbbbccsbbcc',
              'bbccsbbbbbccbbbbbsbbbc',
              'cbbbsccbbbbbbbbbbsbbcc',
              'ccccsccccccccccccscccd',
              'bccdsdccccddccccdsdccd',
              '.dd.d.ddddd.dddd.d.dd.',
            ],
            _straw)
        ..sprite(
            3,
            2,
            const [
              '.aaaaaaaaaaaaab',
              'aaabaaaaaaaaabc',
              'abbsbbbbbbbsbbc',
              'bbbsbbccbbbsbcc',
              'ccbsbbbbbccsbbc',
              'dccsccccccdsccd',
            ],
            _straw);
    default:
      a
        ..sprite(
            1,
            7,
            const [
              '.aaaaaaaaaaaaaaaaaaaab',
              'aaaaaaabaaaaaaaaaabaac',
              'abbbbbbbbbbbbbbbbbbbbc',
              'bbccbsbbbbbbbbbbsbbbbc',
              'bbbbbsbbbccbbbbbsbccbc',
              'cbbbbsbbbbbbbccbsbbbcc',
              'bbbccsbbbbbbbbbbsbbbbc',
              'bbbbbsccbbbccbbbsbbccc',
              'ccbbbsbbbbbbbbbbsccbcc',
              'cccccsccccccccccsccccd',
              'bcccdsdccccddcccsdcccd',
              '.dd.d.ddd.ddddd.d.ddd.',
            ],
            _straw)
        ..sprite(
            6,
            2,
            const [
              '.aaaaaaaaaaaaab',
              'aaaaabaaaaaaabc',
              'abbsbbbbbbbsbbc',
              'bccsbbbbccbsbbc',
              'bbbsbccbbbbscbc',
              'cccsccccccdsccd',
            ],
            _straw);
  }
  // Uçlardan fışkıran saplar.
  a
    ..dot(0, 12, Tone.gold1)
    ..dot(1, 11, Tone.gold1)
    ..dot(23, 14, Tone.gold0)
    ..dot(22, 13, Tone.gold0);
  switch (s) {
    case GardenSeason.winter:
      final x = dir == 1 ? 5 : (dir == 2 ? 3 : 6);
      drift(a, x, 3, '12333322233221');
      drift(a, dir == 1 ? 2 : 1, 8, '1221');
      drift(a, dir == 1 ? 18 : 20, 8, '221');
      drift(a, 0, 18, '12');
    case GardenSeason.autumn:
      leaf(a, 14, 2, red: true);
      leaf(a, 3, 16);
    case GardenSeason.spring:
      bloom(a, 0, 16);
      bloom(a, 20, 16, pink: true);
    case GardenSeason.summer:
      break;
  }
  return Piece(a);
}

// ── El arabası (önden 26×17, yandan 14×28) ──

/// Demir çemberli tahta tekerlek (9×9).
void _wheel(Art a, int x, int y) => a.sprite(x, y, const [
      '...111...',
      '.11BBB11.',
      '.1BDCDB1.',
      '1BDDCDDB0',
      '1BCCACCB0',
      '1BDDCDDB0',
      '.1BDCDB0.',
      '.00BBB00.',
      '...000...',
    ], const {
      ...kWoodKey,
      ...kStoneKey
    });

const _grass = {
  'h': Tone.leaf3,
  'H': Tone.leaf2,
  'k': Tone.leaf4,
  'z': Tone.cream,
  'w': Tone.stone4,
};

Piece barrowPiece(int dir, GardenSeason s) {
  if (dir == 1) return _barrowSide(s);
  final a = Art(26, 17);
  // Ot yığını; kışın kar.
  a.sprite(
      5,
      0,
      s == GardenSeason.winter
          ? const [
              '.......zz.......',
              '....zzzzzzz.....',
              '..zzzzzzzzzzzz..',
              '.zzzzzzzzzzzzzz.',
              'wzzzzzwzzzzzzzzw',
            ]
          : const [
              '.......k........',
              '..k..kkhh..k....',
              '.khhkhhhhhhhk...',
              'khhhhhhhHhhhhhk.',
              'HHhhHHHhHHHhhHH.',
            ],
      _grass);
  // Tekne: öne ve arkaya eğimli ağız.
  a.sprite(
      3,
      5,
      const [
        'AAAAAAAAAAAAAAAAAAAAB',
        '.BBBBBBBBCBBBBBBBBBC.',
        '..BBBBBBBCBBBBBBBBC..',
        '...CCCCCCCCCCCCCCC...',
        '....DDDDDDDDDDDDD....',
      ],
      kWoodKey);
  // Tutamak, ayak ve dingil.
  a
    ..sprite(
        0,
        8,
        const [
          'AAA.....',
          '.CBBBB..',
          '....CCBB',
          '......CC',
        ],
        kWoodKey)
    ..rect(7, 10, 2, 7, Tone.wood2)
    ..rect(9, 10, 1, 6, Tone.wood1)
    ..line(12, 10, 17, 12, Tone.wood1);
  _wheel(a, 15, 8);
  if (s == GardenSeason.winter) {
    drift(a, 17, 9, '1221');
    drift(a, 0, 8, '22');
  }
  if (s == GardenSeason.autumn) {
    leaf(a, 8, 2);
    leaf(a, 15, 3, red: true);
  }
  if (s == GardenSeason.spring) bloom(a, 0, 14);
  return dir == 2 ? Piece(a).mirrored.litAgain() : Piece(a);
}

/// Yandan (tekerlek bize dönük): arkada iki tutamak, ortada otlu tekne,
/// önde tek tekerlek.
Piece _barrowSide(GardenSeason s) {
  final a = Art(14, 28)
    // Tutamaklar.
    ..rect(2, 4, 2, 7, Tone.wood2)
    ..rect(2, 4, 1, 7, Tone.wood3)
    ..rect(10, 4, 2, 7, Tone.wood2)
    ..rect(10, 4, 1, 7, Tone.wood3)
    ..rect(2, 3, 2, 1, Tone.wood4)
    ..rect(10, 3, 2, 1, Tone.wood4);
  // Tekne: ağzı geniş, tekerleğe doğru daralır; ön dudağı kalın.
  a.sprite(
      0,
      10,
      const [
        'AAAAAAAAAAAAAB',
        'ADDDDDDDDDDDDD',
        'ADDDDDDDDDDDDD',
        'BADDDDDDDDDDCD',
        '.ADDDDDDDDDDC.',
        '.ADDDDDDDDDDC.',
        '.BADDDDDDDDCD.',
        '..AAAAAAAAAB..',
        '..BBBBBBBBBC..',
        '..CCCCCCCCCD..',
        '...DDDDDDDD...',
      ],
      kWoodKey);
  a.sprite(
      2,
      9,
      s == GardenSeason.winter
          ? const [
              '...zzz....',
              '.zzzzzzz..',
              'zzzzzzzzz.',
              'zzzzzzzzzz',
              'wzzzzzzzzz',
              'zzzzzzzzzw',
              '.wzzwwzww.',
            ]
          : const [
              '...kk.....',
              '.khhhhk...',
              'khhhhhhhk.',
              'hhHhhhhhhk',
              'khhhhHhhhh',
              'HhhhhhhHhH',
              '.HHhHHhHH.',
            ],
      _grass);
  // Tek tekerlek: koyu lastik, ortasında parıltı; iki yanında çatal.
  a
    ..rect(3, 20, 1, 4, Tone.wood2)
    ..rect(10, 20, 1, 4, Tone.wood1)
    ..sprite(
        4,
        20,
        const [
          '.1111.',
          '113200',
          '113200',
          '113200',
          '113200',
          '113200',
          '113200',
          '.0000.',
        ],
        kStoneKey);
  if (s == GardenSeason.autumn) leaf(a, 6, 11, red: true);
  if (s == GardenSeason.spring) bloom(a, 11, 25);
  return Piece(a, ax: 7);
}

// ── Odun istifi (önden 26×18, yandan 18×32) ──

/// Kesik yüz (6×6): kabuk, açık odun, halka.
void _logEnd(Art a, int x, int y, {bool shade = false}) => a.sprite(
    x,
    y,
    const [
      '.DDDD.',
      'DAAAAD',
      'DABBAE',
      'DABBAE',
      'DAAAAE',
      '.EEEE.',
    ],
    shade
        ? const {
            'A': Tone.wood3,
            'B': Tone.wood2,
            'D': Tone.wood1,
            'E': Tone.wood0,
          }
        : kWoodKey);

Piece woodpilePiece(int dir, GardenSeason s) {
  if (dir == 1) return _woodpileSide(s);
  final a = Art(26, 18);
  // Uçlardaki kazıklar.
  for (final x in const [0, 24]) {
    a
      ..rect(x, 4, 2, 14, Tone.wood2)
      ..rect(x, 4, 1, 14, Tone.wood3)
      ..rect(x, 4, 2, 1, Tone.wood4);
  }
  // Alt sıra dört, üstü üç, tepede iki; her kütük biraz kaymış.
  for (final x in const [1, 7, 13, 19]) {
    _logEnd(a, x, 12, shade: x == 19);
  }
  for (final x in const [4, 10, 16]) {
    _logEnd(a, x + (dir == 2 ? 1 : 0), 7, shade: x == 16);
  }
  for (final x in const [7, 13]) {
    _logEnd(a, x + (dir == 2 ? -1 : 1), 2);
  }
  switch (s) {
    case GardenSeason.winter:
      drift(a, dir == 2 ? 6 : 8, 3, '1233321233321');
      drift(a, 3, 9, '221');
      drift(a, 20, 9, '122');
      drift(a, 0, 5, '22');
      drift(a, 24, 5, '22');
    case GardenSeason.autumn:
      leaf(a, 9, 1);
      leaf(a, 19, 11, red: true);
    case GardenSeason.spring:
      bloom(a, dir == 2 ? 22 : 2, 15);
    case GardenSeason.summer:
      break;
  }
  return Piece(a);
}

/// Yandan: kütükler boylu boyunca, kesik uçları sağda; derinliğe dizilir.
Piece _woodpileSide(GardenSeason s) {
  final a = Art(18, 32);
  void log(int x, int y) {
    a
      ..rect(x, y, 11, 1, Tone.wood3)
      ..rect(x, y + 1, 11, 1, Tone.wood2)
      ..rect(x, y + 2, 11, 2, Tone.wood1)
      ..rect(x, y + 4, 11, 1, Tone.wood0)
      // Kesik uç.
      ..sprite(
          x + 10,
          y,
          const [
            '.DD.',
            'DAAD',
            'DABE',
            'DAAE',
            '.EE.',
          ],
          kWoodKey);
    // Kabukta budak.
    a.rect(x + 2 + (y % 5), y + 2, 2, 1, Tone.wood2);
  }

  // Arkadaki kazık.
  a
    ..rect(1, 2, 2, 8, Tone.wood2)
    ..rect(1, 2, 2, 1, Tone.wood4);
  // Üst sıra (arkadan öne), sonra yakın uçta alt sıranın yüzü.
  for (var i = 0; i < 4; i++) {
    log(2 + i % 2, 4 + i * 5);
  }
  log(1, 22);
  log(2, 27);
  a
    ..rect(0, 17, 2, 15, Tone.wood2)
    ..rect(0, 17, 1, 15, Tone.wood3)
    ..rect(0, 17, 2, 1, Tone.wood4);
  switch (s) {
    case GardenSeason.winter:
      drift(a, 3, 5, '123333321');
      drift(a, 4, 15, '122');
      drift(a, 6, 23, '1221');
      drift(a, 0, 18, '22');
    case GardenSeason.autumn:
      leaf(a, 6, 4);
      leaf(a, 8, 27, red: true);
    case GardenSeason.spring:
      bloom(a, 15, 29);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 8, tall: 0);
}

// ── Yön tabelası (önden 22×30, yandan 16×30) ──

/// Sivri uçlu yön tahtası; [right] ucu sağa bakar. Yazı yok, çentik var.
void _sign(Art a, int x, int y, int w, {required bool right, int tilt = 0}) {
  for (var i = 0; i < w; i++) {
    final px = right ? x + i : x + w - 1 - i;
    final dy = tilt * i ~/ w;
    final tip = i - (w - 4);
    final top = tip > 0 ? tip - 1 : 0, bottom = tip > 0 ? 5 - (tip - 1) : 5;
    for (var k = top; k < bottom; k++) {
      a.dot(px, y + dy + k,
          k == top ? Tone.wood4 : (k >= bottom - 1 ? Tone.wood1 : Tone.wood3));
    }
  }
  final nail = right ? x + 2 : x + w - 3;
  a.dot(nail, y + 2, Tone.stone1);
  // Oyulmuş çizik.
  final m = right ? x + 5 : x + 3;
  a.rect(m, y + 2 + tilt * 5 ~/ w, w - 9, 1, Tone.wood1);
}

void _signPost(Art a, int x, int from) {
  for (var y = from; y < a.h; y++) {
    final dx = y < from + 10 ? 0 : (y < from + 20 ? 1 : 0);
    a.sprite(x + dx, y, const ['BCD'], kWoodKey);
  }
  a.sprite(x, from - 1, const ['AAB'], kWoodKey);
}

Piece signpostPiece(int dir, GardenSeason s) {
  if (dir == 1) {
    final a = Art(16, 30);
    _signPost(a, 7, 4);
    // Tahtaların biri bize, biri geriye bakar: kısa görünür.
    a.sprite(5, 6, const [
      'AAAAAB',
      'ABBBBC',
      'ABsBBC',
      'ABBBBC',
      'CBBBCD',
      '.CCCD.',
    ], const {
      ...kWoodKey,
      's': Tone.stone1
    });
    _sign(a, 6, 14, 10, right: true, tilt: 1);
    // Üçüncüsü direğin ardından sola uzanır.
    a.sprite(
        2,
        22,
        const [
          'AAAAA',
          'BBBBB',
          'CCCCD',
        ],
        kWoodKey);
    _signSeason(a, s, 5, 6, 6, 14);
    return Piece(a, ax: 8);
  }
  final a = Art(22, 30);
  _signPost(a, 9, 4);
  final flip = dir == 2;
  _sign(a, flip ? 2 : 7, 5, 13, right: !flip, tilt: flip ? -1 : 1);
  _sign(a, flip ? 8 : 1, 12, 13, right: flip, tilt: flip ? 1 : -1);
  _sign(a, flip ? 4 : 8, 19, 10, right: !flip);
  // Dipte taş.
  a.sprite(6, 27, const ['.33.....', '3322.22.', '22211110'], kStoneKey);
  _signSeason(a, s, flip ? 3 : 8, 5, flip ? 9 : 2, 12);
  return Piece(a);
}

void _signSeason(Art a, GardenSeason s, int x1, int y1, int x2, int y2) {
  switch (s) {
    case GardenSeason.winter:
      drift(a, x1, y1 + 1, '122221');
      drift(a, x2 + 2, y2, '12221');
      drift(a, a.w ~/ 2 - 2, 3, '232');
      drift(a, a.w ~/ 2 - 4, 29, '12');
    case GardenSeason.autumn:
      leaf(a, x1 + 2, y1 - 1);
      leaf(a, a.w ~/ 2 + 3, 28, red: true);
    case GardenSeason.spring:
      bloom(a, a.w ~/ 2 + 3, 27, pink: true);
    case GardenSeason.summer:
      break;
  }
}

extension on Piece {
  /// Aynalanınca ışık sağdan gelmiş olur: tahtanın açık ve koyu basamağını
  /// yer değiştirmeden, sol kenarı aydınlatıp sağı koyultarak geri çevirir.
  Piece litAgain() {
    final out = Art(art.w, art.h)..blit(art, 0, 0);
    for (var y = 0; y < art.h; y++) {
      for (var x = 0; x < art.w; x++) {
        final t = art.at(x, y);
        if (t.ramp != 'wood') continue;
        final left = art.at(x - 1, y) == Tone.none;
        final right = art.at(x + 1, y) == Tone.none;
        if (left && !right && t.step < 4) {
          out.dot(x, y, Tone.values[t.index + 1]);
        } else if (right && !left && t.step > 0) {
          out.dot(x, y, t.darker());
        }
      }
    }
    return Piece(out, ax: ax, ay: ay, tall: tall, wild: wild);
  }
}
