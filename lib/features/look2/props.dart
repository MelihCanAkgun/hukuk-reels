// Bahçe eşyaları. Hepsi önden, hafif üstten; üst yüzey ince ve aydınlık,
// kenar yalnız gölge tarafında kendi rampasının koyusuyla ayrılır.

import 'kit.dart';

/// Ahşap rampası: A en açık, E en koyu.
const _wood = {
  'A': Tone.wood4,
  'B': Tone.wood3,
  'C': Tone.wood2,
  'D': Tone.wood1,
  'E': Tone.wood0,
};

/// Ahşap bank, önden (26x15); oturma yeri yerden 8 piksel.
Piece bench() => Piece(Art(26, 15)
  ..sprite(
      0,
      0,
      const [
        '..AC..................AC..',
        '..BDAAAAAAAAAAAAAAAAAABD..',
        '..BDBBBBBBBBCBBBBBBBBBBD..',
        '..BDDDDDDDDDDDDDDDDDDDBD..',
        'AAAAAAAAAAAAAAAAAAAAAAAAAC',
        '.BD....................BD.',
        'AAAAAAAAAAAAAAAAAAAAAAAAAB',
        'BBBBBBBBBCCBBBBBBBBBBBBBBC',
        'BBBBBBBBBBBBBBBBBBBBCCCCCC',
        'DDDDDDDDDDDDDDDDDDDDDDDDDE',
        '.BCD.D..............D.BCD.',
        '.BCD.D..............D.BCD.',
        '.BCD.E..............E.BCD.',
        '.BCD..................BCD.',
        '.CDD..................CDD.',
      ],
      _wood));

/// Yuvarlak çay masası (20x16): örtü, çaydanlık ve iki ince belli bardak.
Piece teaTable() {
  final a = Art(20, 16)
    // Örtü: masanın üstü ve kıvrımlı etek.
    ..sprite(0, 5, const [
      '...WWWWWWWWWWWWWW...',
      '.WWWWWWWWWWWWWWWWWa.',
      'aWWWWWWWWWWWWWWWaaab',
      'abaadbaaaadbaaadbbdd',
      'abaadbaaaadbaaadbbdd',
      'xxxxyxxxxxyxxxxyxxyy',
      'abaadbaaaadbaaadbbdd',
      '.baad.baaad.baad.bd.',
    ], const {
      'W': Tone.cream,
      'a': Tone.plaster3,
      'b': Tone.plaster2,
      'd': Tone.plaster1,
      'x': Tone.roof2,
      'y': Tone.roof1,
    })
    ..sprite(0, 13, const [
      '....BC...CC...BC....',
      '....BC...CC...BC....',
      '....BC........BC....',
    ], const {
      'B': Tone.wood2,
      'C': Tone.wood1,
    })
    // İki katlı çaydanlık: üstte demlik, altta su kabı.
    ..sprite(0, 0, const [
      '....2.....',
      '...443....',
      '..4433211.',
      '4.111111.1',
      '34443322.1',
      '.44433211.',
      '..332221..',
    ], const {
      '4': Tone.stone4,
      '3': Tone.stone3,
      '2': Tone.stone2,
      '1': Tone.stone1,
    });
  // İki ince belli bardak, tabaklarıyla.
  for (final x in const [9, 15]) {
    a.sprite(x, 1, const [
      '.WWW.',
      '.RrD.',
      '.RrD.',
      '..r..',
      '.GrD.',
      'SSSss',
    ], const {
      'W': Tone.cream,
      'G': Tone.roof4,
      'R': Tone.roof3,
      'r': Tone.roof2,
      'D': Tone.roof1,
      'S': Tone.stone3,
      's': Tone.stone2,
    });
  }
  return Piece(a);
}

/// Sokak lambası (11x38); camı sıcak.
Piece lamp() => Piece(
    Art(11, 38)
      ..sprite(0, 0, const [
        '....21.....',
        '....10.....',
        '...2110....',
        '..211100...',
        '.22111100..',
        '.00000000..',
        '.1GyyyGg0..',
        '.1yycyGg0..',
        '.1yccyGg0..',
        '..1ycyg0...',
        '..1yyGg0...',
        '..1GGgg0...',
        '..211100...',
        '....10.....',
        '.2..10..0..',
        '.12211000..',
        '....10.....',
        '....10.....',
        '....10.....',
        '....10.....',
        '....10.....',
        '....10.....',
        '....10.....',
        '...2100....',
        '....10.....',
        '....10.....',
        '....10.....',
        '....10.....',
        '....10.....',
        '....10.....',
        '....10.....',
        '....10.....',
        '....10.....',
        '...2100....',
        '...2100....',
        '..211100...',
        '.21111100..',
        '.10000000..',
      ], const {
        '2': Tone.stone2,
        '1': Tone.stone1,
        '0': Tone.stone0,
        'g': Tone.gold0,
        'G': Tone.gold1,
        'y': Tone.gold2,
        'c': Tone.cream,
      }),
    ax: 5);

/// Kazıkların boyu (tepeden eksik piksel), eğimi ve boyasının döküldüğü satır
/// (0: dökülmemiş).
const _pickets = [
  (0, 0, 0),
  (1, 1, 0),
  (0, 0, 7),
  (2, 0, 0),
  (1, -1, 0),
  (0, 0, 0),
  (1, 0, 3),
];

/// Çit parçası, önden: [n] kazık (kazık başına 7 piksel, boy 11).
Piece fence(int n) {
  final a = Art(n * 7, 11);
  // Kuşaklar kazıkların arkasında; altı boyası dökülmüş ahşap.
  for (final y in const [4, 8]) {
    a
      ..rect(0, y, a.w, 1, Tone.plaster0)
      ..rect(0, y + 1, a.w, 1, Tone.wood2);
  }
  final broken = n < 4 ? -1 : (n * 3) ~/ 5;
  for (var i = 0; i < n; i++) {
    final x = i * 7 + 1;
    // Üçer atlayarak yedi çeşit: aynı kazık yan yana gelmez.
    final (top, lean, peel) = _pickets[(i * 3 + n) % _pickets.length];
    if (i == broken) {
      a.sprite(x, 4, const [
        'w...',
        'Ww.w',
        'WWwW',
        'abWc',
        'abbc',
        'abbc',
        'dccd',
      ], const {
        'W': Tone.wood3,
        'w': Tone.wood2,
        'a': Tone.plaster2,
        'b': Tone.plaster1,
        'c': Tone.plaster1,
        'd': Tone.plaster0,
      });
      continue;
    }
    // Sivri uç, düz tahta, dipte çamur sıçramış koyu satır.
    for (var y = top; y < 11; y++) {
      final row = switch (y - top) {
        0 => '.3..',
        1 => '32..',
        2 => '321.',
        _ => y == 10 ? '1000' : '2110',
      };
      a.sprite(x + (y < 6 ? lean : 0), y, [
        row
      ], const {
        '3': Tone.plaster3,
        '2': Tone.plaster2,
        '1': Tone.plaster1,
        '0': Tone.plaster0,
      });
    }
    if (peel > 0) {
      a
        ..rect(x + 1, peel, 2, 1, Tone.wood3)
        ..rect(x + 2, peel + 1, 1, 2, Tone.wood2);
    }
  }
  return Piece(a);
}

/// Çitin yandan, öne doğru gelen hâli: üç kazık (5x34), derinlik okunmalı.
/// [Scene] gölgeyi satır yüksekliğinden hesaplar; derinliğe giden parçada bu
/// yanlış olacağı için gölgesizdir.
Piece fenceSide() {
  final a = Art(5, 34);
  // Sivri uçlu kazık: sol yüz aydınlık, sağ ve dip gölgede.
  for (final y in const [0, 12, 24]) {
    a.sprite(1, y, const [
      '.3..',
      '32..',
      '321.',
      '2110',
      '2110',
      '2110',
      '2110',
      '2110',
      '1100',
      '1000',
    ], const {
      '3': Tone.plaster3,
      '2': Tone.plaster2,
      '1': Tone.plaster1,
      '0': Tone.plaster0,
    });
  }
  // Kuşak arkadan öne iner, kazıkların görünen yanına çakılıdır: derinliği
  // bağlayan odur. Boyası kazıklarla aynı, altı dökülmüş.
  a
    ..rect(0, 4, 1, 27, Tone.plaster0)
    ..rect(1, 5, 1, 27, Tone.wood2);
  // Her kazıkta bir çivi.
  for (final y in const [6, 18, 30]) {
    a.rect(0, y, 2, 1, Tone.wood3);
  }
  return Piece(a, ax: 2, tall: 0);
}

/// Kırmızı posta kutusu (9x15).
Piece mailbox() => Piece(
    Art(9, 15)
      ..sprite(0, 0, const [
        '..AAAB.GG',
        '.AABBBBGG',
        'AABBBBBCG',
        'ABBBBBBCG',
        'BEEEEEECG',
        'BBWwwWBCG',
        'BrWWWWCC.',
        'rrCCCCCC.',
        '.EEEEEEE.',
        '...PpQ...',
        '...PpQ...',
        '...PpQ...',
        '...PpQ...',
        '...PpQ...',
        '...pQQ...',
      ], const {
        'A': Tone.roof4,
        'B': Tone.roof3,
        'C': Tone.roof2,
        'E': Tone.roof0,
        // Sapsarı bayrak: mektup var.
        'G': Tone.gold1,
        // Aralıktan sarkan zarf ve dökülmüş boya.
        'W': Tone.cream,
        'w': Tone.plaster2,
        'r': Tone.wood3,
        'P': Tone.wood3,
        'p': Tone.wood2,
        'Q': Tone.wood1,
      }),
    ax: 4);

/// Taş kuyu, çatılı (26x30).
Piece well() => Piece(Art(26, 30)
  // Direkler.
  ..sprite(
      3,
      10,
      [
        'DDD..............DDD',
        for (var i = 0; i < 11; i++) 'BCD..............BCD',
      ],
      _wood)
  // Tahta çatı.
  ..sprite(
      0,
      0,
      const [
        '......AAAAAAAAAAAAAB......',
        '.....ABBBBBBBBBBBBBBC.....',
        '....ABBBCBBBBBCBBBBBCC....',
        '...DCCCDCCCCCDCCCCCDCDD...',
        '..ABBBBBBCBBBBBCBBBBBCCC..',
        '..DCCCCCDCCCCCDCCCCCDDDD..',
        '.ABBCBBBBBCBBBBBCBBBBBCCD.',
        'ABBBCBBBBBCBBBBBCBBBBBCCCD',
        'DDDDDDDDDDDDDDDDDDDDDDDDDE',
        '.EEEEEEEEEEEEEEEEEEEEEEEE.',
      ],
      _wood)
  // Makara ve kol.
  ..sprite(6, 11, const [
    'AAAAArrrAAAAAA....',
    'CCCCCRRRCCCCCCuuu.',
    'EEEEErrrEEEEEE..u.',
    '......r.........u.',
    '................uu',
  ], const {
    ..._wood,
    'r': Tone.earth3,
    'R': Tone.earth2,
    'u': Tone.stone1,
  })
  // Ağız: yuvarlak bilezik ve su; altında silindir gibi dönen taşlar.
  ..sprite(1, 19, const [
    '....SSSSSSSSSSSSSSSS....',
    '.SSSwwwwwwwwwwwwwwwwsss.',
    'SSwwWWWWWwwwwwwwwwwwwsst',
    'sSSSwwwwwwwwwwwwwwwwsstt',
    '.sSSSSSSSSSSSSSSSSSsstu.',
    '.sssstttttttttttttttuuv.',
    '.sstuSsssttuSsssttuSttv.',
    '.sttustttttusttttuvstuv.',
    '.uuuuuuuuuuuuuuuuuvvvvv.',
    '..ssssttuSsssttuSstuvv..',
    '....ttttuuttttuuttvv....',
  ], const {
    'S': Tone.stone4,
    's': Tone.stone3,
    't': Tone.stone2,
    'u': Tone.stone1,
    'v': Tone.stone0,
    'w': Tone.water0,
    'W': Tone.water1,
  })
  // Kova: ipin ucunda, ağzın üstünde.
  ..sprite(10, 15, const [
    '.EEEE.',
    'AAAABC',
    'BBCBCD',
    'uuuuvv',
    'BBCCDD',
    '.CCDD.',
  ], const {
    ..._wood,
    'u': Tone.stone1,
    'v': Tone.stone0,
  }));

/// Fıçı (11x13).
Piece barrel() => Piece(Art(11, 13)
  ..sprite(0, 0, const [
    '..BAAAAAB..',
    '.BAAAAAAAC.',
    '.CBBBBBBBD.',
    '.stttuuuvv.',
    'ABBCBBCCCDE',
    'ABBCBBCCCDE',
    'ABBCBBCCCDE',
    'ABBCBBCCCDE',
    'ABBCBBCCCDE',
    'sttttuuuuvv',
    '.BBBBCCCDD.',
    '.stttuuuvv.',
    '..CCCDDDD..',
  ], const {
    ..._wood,
    's': Tone.stone3,
    't': Tone.stone2,
    'u': Tone.stone1,
    'v': Tone.stone0,
  }));

/// Sebze sepeti (13x9): lahana, domates, havuç.
Piece basket() => Piece(Art(13, 9)
  ..sprite(0, 0, const [
    '...G.....H.H.',
    '..GGH..TT.H..',
    '.GGHHITTUUop.',
    '.GHHIITUUVop.',
    'AAAAAAAAAAAAB',
    'BBBDBBBDBBCDD',
    '.CCDCCCDCCDD.',
    '.BBDBBBDBCDD.',
    '..CCCCCCCDD..',
  ], const {
    ..._wood,
    'G': Tone.leaf4,
    'H': Tone.leaf3,
    'I': Tone.leaf2,
    'T': Tone.roof4,
    'U': Tone.roof3,
    'V': Tone.roof2,
    'o': Tone.gold1,
    'p': Tone.gold0,
  }));
