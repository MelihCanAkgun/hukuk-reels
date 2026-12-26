// Sokak lambası: ahşap direkteki gemici fenerinden büyük fenerli işlemeli
// direğe beş seviye. Tuval 15×42; fener başı ayaktan 28 piksel yukarıda
// (motorun ışık havuzu orada). Cam `glow`: gece de parlar.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'things_kit.dart';

const _iron = {
  '3': Tone.stone3,
  '2': Tone.stone2,
  '1': Tone.stone1,
  '0': Tone.stone0,
};

/// Demir ve cam: `y` alevin ortası, `g` kenarı.
const _lamp = {..._iron, 'y': Tone.glow1, 'g': Tone.glow0};

const _wooden = {..._iron, ...kWoodKey, 'y': Tone.glow1, 'g': Tone.glow0};

Piece lampPiece(int dir, int level, GardenSeason s) {
  final a = Art(15, 42);
  switch (level) {
    case 1:
      _rustic(a, dir);
    case 2:
      _thin(a);
    case 3:
      _village(a, dir);
    case 4:
      _twin(a, dir);
    default:
      _grand(a);
  }
  _season(a, dir, level, s);
  return Piece(a, ax: 7);
}

/// Gemici feneri (7×9): kanca, kapak, cam, dip.
const _hurricane = [
  '...1...',
  '..1.0..',
  '.22110.',
  '1gyyyg0',
  '1yyyyg0',
  '1yyyyg0',
  '1ggyyg0',
  '.21100.',
  '..100..',
];

/// Eğri ahşap direk, kola asılı gemici feneri.
void _rustic(Art a, int dir) {
  void post(int x) {
    for (var y = 7; y < 40; y++) {
      // Direk ortada bir piksel yana kaçar.
      final dx = y < 24 ? 0 : 1;
      a.sprite(x + dx, y, const ['BCD'], _wooden);
    }
    a
      ..sprite(x, 6, const ['AB.'], _wooden)
      ..dot(x + 1, 17, Tone.wood1)
      ..dot(x + 2, 30, Tone.wood1)
      // Dibine yığılmış taşlar.
      ..sprite(
          x - 1,
          38,
          const [
            '.33...',
            '3322.1',
            '222111',
            '111000',
          ],
          _wooden);
  }

  switch (dir) {
    case 1:
      // Kol öne uzanır: fener direğin önünde sallanır.
      post(6);
      a
        ..sprite(5, 7, const ['AAAAB', 'BCCCD', 'BCCCD'], _wooden)
        ..sprite(4, 10, _hurricane, _wooden);
    case 2:
      post(10);
      a
        ..sprite(2, 7, const ['AAAAAAAAB', 'CCCCCCCCD'], _wooden)
        ..line(9, 14, 7, 9, Tone.wood2)
        ..sprite(1, 9, _hurricane, _wooden);
    default:
      post(2);
      a
        ..sprite(5, 7, const ['AAAAAAAAB', 'CCCCCCCCD'], _wooden)
        ..line(5, 14, 7, 9, Tone.wood2)
        ..sprite(7, 9, _hurricane, _wooden);
  }
}

/// İnce demir direk, küçük kare fener.
void _thin(Art a) {
  a.sprite(
      4,
      8,
      const [
        '...3...',
        '..221..',
        '.32211.',
        '3221100',
        '1gyyyg0',
        '1yyyyg0',
        '1yyyyg0',
        '1gyyyg0',
        '1ggygg0',
        '.21110.',
        '..100..',
      ],
      _lamp);
  for (var y = 19; y < 39; y++) {
    a.sprite(6, y, const ['21'], _lamp);
  }
  a
    ..sprite(5, 27, const ['3210'], _lamp)
    ..sprite(4, 39, const ['..21..', '.3211.', '221100'], _lamp);
}

/// Örnek köşedeki köy lambası.
void _village(Art a, int dir) {
  a.sprite(
      2,
      5,
      [
        '....32.....',
        '....21.....',
        '...3221....',
        '..322211...',
        '.33222211..',
        '.11111111..',
        '.2gyyygg1..',
        '.2yyyygg1..',
        '.2yyyygg1..',
        '..2yyyg1...',
        '..2yyyg1...',
        '..2gggg1...',
        '..322211...',
        '....21.....',
        if (dir == 0 || dir == 2) '.3..21..1..' else '...321.....',
        if (dir == 0 || dir == 2) '.23322111..' else '...221.....',
        for (var i = 0; i < 7; i++) '....21.....',
        '...3211....',
        for (var i = 0; i < 8; i++) '....21.....',
        '...3211....',
        '...3211....',
        '..322211...',
        '.32222211..',
        '.21111111..',
      ],
      _lamp);
}

/// Kıvrık çift kol, iki fener.
void _twin(Art a, int dir) {
  const lantern = [
    '..1..',
    '.221.',
    '32210',
    '1yyg0',
    '1yyg0',
    '1ygg0',
    '.210.',
    '..0..',
  ];
  void post(int from) {
    for (var y = from; y < 37; y++) {
      a.sprite(6, y, const ['321'], _lamp);
    }
    a
      ..sprite(5, 24, const ['32210'], _lamp)
      ..sprite(5, 37, const ['32211', '32211'], _lamp)
      ..sprite(4, 39, const ['3222110', '2222110', '1111100'], _lamp);
  }

  const finial = ['.3.', '321', '.1.', '321', '.2.'];
  if (dir == 1) {
    // Kollar öne ve arkaya: arkadaki fener yukarıda, direğin ardında.
    a.sprite(5, 6, lantern, _lamp);
    post(14);
    a
      ..sprite(6, 3, const ['.3.', '321'], _lamp)
      ..sprite(5, 14, const ['.321.'], _lamp)
      ..sprite(5, 15, lantern, _lamp);
    return;
  }
  post(8);
  a
    ..sprite(6, 3, finial, _lamp)
    // Kol direkten çıkar, uçta aşağı kıvrılır.
    ..sprite(
        1,
        7,
        const [
          '..3333211333...',
          '.32...210...21.',
          '.2....210....1.',
        ],
        _lamp)
    ..sprite(0, 10, lantern, _lamp)
    ..sprite(10, 10, lantern, _lamp);
}

/// İşlemeli ayak, yivli direk, büyük sivri çatılı fener.
void _grand(Art a) {
  a.sprite(
      2,
      0,
      const [
        '.....3.....',
        '....321....',
        '.....1.....',
        '....321....',
        '...32211...',
        '.332221110.',
        '33222211100',
        '00000000000',
        '.2gyy1yyg1.',
        '.2yyy1yyg1.',
        '.2yyy1yyg1.',
        '.2yyy1yyg1.',
        '.2gyy1ygg1.',
        '.2ggy1ggg1.',
        '.322221110.',
        '..3221110..',
        '2...321...0',
        '12..321..01',
        '.1223211.1.',
        '....321....',
      ],
      _lamp);
  for (var y = 20; y < 34; y++) {
    a.sprite(6, y, const ['321'], _lamp);
  }
  a
    ..sprite(5, 24, const ['32210'], _lamp)
    ..sprite(5, 32, const ['32210'], _lamp)
    ..sprite(
        3,
        34,
        const [
          '...321...',
          '..32211..',
          '..31201..',
          '..31201..',
          '.3222110.',
          '.0000000.',
          '322222110',
          '111111100',
        ],
        _lamp);
}

void _season(Art a, int dir, int level, GardenSeason s) {
  switch (s) {
    case GardenSeason.winter:
      switch (level) {
        case 1:
          final x = switch (dir) { 1 => 5, 2 => 2, _ => 5 };
          drift(a, x, 7, dir == 1 ? '12221' : '122332211');
          drift(a, dir == 0 ? 2 : (dir == 2 ? 10 : 6), 6, dir == 1 ? '' : '22');
          drift(a, dir == 0 ? 9 : (dir == 2 ? 3 : 6), 11, '222');
          drift(a, dir == 0 ? 1 : (dir == 2 ? 9 : 5), 38, '.22');
        case 2:
          drift(a, 5, 10, '12221');
          drift(a, 7, 8, '1');
          drift(a, 4, 40, '22');
        case 3:
          drift(a, 4, 8, '1233211');
          drift(a, 3, 41, '122..11');
        case 4:
          if (dir == 1) {
            drift(a, 5, 8, '12221');
            drift(a, 5, 17, '22.11');
          } else {
            drift(a, 3, 7, '1121..1211');
            drift(a, 0, 12, '12221');
            drift(a, 10, 12, '12221');
          }
          drift(a, 4, 39, '22');
        default:
          drift(a, 2, 6, '12332.33211');
          drift(a, 6, 3, '121');
          drift(a, 3, 40, '22');
      }
    case GardenSeason.autumn:
      leaf(a, 9, 40);
      if (level > 2) leaf(a, 1, 40, red: true);
    case GardenSeason.spring:
      bloom(a, 10, 39, pink: level.isEven);
    case GardenSeason.summer:
      break;
  }
}
