// Ateş çukuru (26×22), beş seviye: taş halka, büyük halka, taş ocak,
// çaydanlık sehpası, oyma taş mangal. Alev ışıktır (`glow`); canlı katman
// (`decor_anim.dart`) onun üstüne dil, kıvılcım ve kıpırtı ekler.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'things_kit.dart';

const kFireW = 26, kFireH = 22;

const _fire = {
  '4': Tone.stone4,
  '3': Tone.stone3,
  '2': Tone.stone2,
  '1': Tone.stone1,
  'k': Tone.stone0,
  'A': Tone.wood4,
  'b': Tone.earth2,
  'c': Tone.earth1,
  'd': Tone.earth0,
  'g': Tone.roof4,
  'G': Tone.glow0,
  'o': Tone.glow1,
  'm': Tone.leaf3,
  'M': Tone.leaf2,
};

/// Alevin ortası, dibi (son satır) ve tepesi; [tip] false ise üstünde
/// çaydanlık vardır, dil yukarı çıkmaz.
typedef Flame = ({int x, int base, int top, bool tip});

/// Alev biçimleri, küçükten büyüğe.
const _flames = <List<String>>[
  ['...g...', '..gg...', '..GGg..', '.gGoGg.', '.gooGg.', '..GGG..'],
  [
    '....g....',
    '...gg....',
    '...GGg...',
    '..gGoGg..',
    '..gooGg..',
    '.ggoooGg.',
    '.gGoooGg.',
    '..gGGGg..',
  ],
];

/// Seviye ve yöne göre alev; arkadan bakınca ocak alevi gizler.
Flame? flameOf(int level, int dir) {
  final side = dir == 1 || dir == 3;
  return switch (level.clamp(1, 5)) {
    1 => (x: 13, base: 17, top: 12, tip: true),
    2 => (x: 13, base: 17, top: 10, tip: true),
    3 => dir == 2 ? null : (x: side ? 15 : 13, base: 17, top: 12, tip: true),
    4 => (x: 13, base: 17, top: 12, tip: false),
    _ => (x: 13, base: 11, top: 4, tip: true),
  };
}

void _flame(Art a, Flame f, int size) {
  final rows = _flames[size];
  a.sprite(
      f.x - (rows.first.length ~/ 2), f.base - rows.length + 1, rows, _fire);
}

const _stone = ['.443.', '43322', '.211.'];
const _rough = ['.43..', '4332.', '32211'];

void _ring(Art a, List<(int, int)> at, {bool rough = false}) {
  for (final (i, (x, y)) in at.indexed) {
    a.sprite(x - 2, y - 1, rough && i.isOdd ? _rough : _stone, _fire);
  }
}

/// Halkanın arka ve ön taşları (alev ikisinin arasında).
const _backStones = [(7, 15), (13, 14), (19, 15), (4, 17), (22, 17)];
const _frontStones = [(6, 19), (20, 19), (10, 20), (16, 20)];

const _logs = [
  'AAb......bAA',
  '.ccbb..bbcc.',
  '...cbbbbc...',
  '..bbbccbbb..',
  'AAbc....cbAA',
];

Piece firePitPiece(int dir, int level, GardenSeason s) {
  final lv = level.clamp(1, 5);
  final a = Art(kFireW, kFireH);
  final side = dir == 1;
  final f = flameOf(lv, dir);
  // Taş halkanın içi: kül.
  void ash() => a
    ..ellipse(13, 17.5, 8, 3, Tone.stone1)
    ..ellipse(13, 17.5, 5.5, 2, Tone.stone0);

  switch (lv) {
    case 1:
      ash();
      _ring(a, const [(7, 15), (14, 14), (20, 16), (5, 18)], rough: true);
      a.sprite(7, 15, _logs.sublist(1), _fire);
      _flame(a, f!, 0);
      _ring(a, const [(8, 20), (13, 20), (19, 19)], rough: true);
    case 2:
      ash();
      _ring(a, _backStones);
      // Çatma odunlar: tepede birbirine yaslanır.
      a.sprite(
          7,
          11,
          const [
            '....bb.cc...',
            '....bb.cc...',
            '...bb...cc..',
            '..bbb...ccc.',
            '.bbb.....ccc',
            'AAb......cAA',
          ],
          _fire);
      _flame(a, f!, 1);
      a.sprite(7, 17, const ['.cbb....bbc.', 'AAbc....cbAA'], _fire);
      _ring(a, _frontStones);
    case 3:
      // Taş ocak: arkada kemerli duvar ve baca.
      const wall = [
        '.....4433.....',
        '.....3322.....',
        '...44433322...',
        '..4332kk4332..',
        '.43kkkkkkkk32.',
        '.32kkkkkkkk21.',
        '433kkkkkkkk332',
        '322kkkkkkkk221',
        '433kkkkkkkk332',
        '322kkkkkkkk221',
      ];
      ash();
      if (dir == 2) {
        _ring(a, _backStones);
        // Ocağın sırtı bize dönük; ağzın ışığı yalnız bacadan sızar.
        a.sprite(
            6,
            7,
            const [
              '.....4433.....',
              '.....3Go2.....',
              '...44433322...',
              '..4332224332..',
              '.433222433222.',
              '.322433222432.',
              '43343322243322',
              '32224332224221',
              '43322243322332',
              '32221111111221',
            ],
            _fire);
        _ring(a, _frontStones);
      } else if (side) {
        // Yandan: duvar solda, ağzı sağa açık.
        a.sprite(
            5,
            7,
            const [
              '.4433...',
              '.3322...',
              '.433322.',
              '43322kk.',
              '3322kkkk',
              '4332kkkk',
              '3322kkkk',
              '4332kkkk',
              '3322kkkk',
              '4332kkkk',
              '3221kkkk',
            ],
            _fire);
        a.sprite(10, 15, _logs.sublist(2), _fire);
        _flame(a, f!, 0);
        _ring(a,
            const [(18, 15), (22, 17), (7, 19), (11, 20), (16, 20), (20, 19)]);
      } else {
        a.sprite(6, 7, wall, _fire);
        a.sprite(7, 15, _logs.sublist(2), _fire);
        _flame(a, f!, 0);
        _ring(a, const [(4, 17), (22, 17), ..._frontStones]);
      }
    case 4:
      // Demir sehpa ve asılı çaydanlık.
      ash();
      _ring(a, _backStones);
      a.sprite(7, 15, _logs.sublist(2), _fire);
      _flame(a, f!, 0);
      _ring(a, _frontStones);
      a
        ..line(13, 1, 4, 18, Tone.stone1)
        ..line(14, 1, 22, 18, Tone.stone0)
        ..rect(12, 1, 4, 1, Tone.stone2)
        ..rect(13, 2, 1, 2, Tone.stone1);
      a.sprite(
          9,
          4,
          switch (dir) {
            1 => const [
                '...1111...',
                '..1....1..',
                '..333322..',
                '.433332213',
                '.43333221.',
                '.33332221.',
                '..222211..',
              ],
            2 => const [
                '...1111...',
                '..1....1..',
                '..333322..',
                '1433332221',
                '1.3333221.',
                '..3332221.',
                '..222211..',
              ],
            _ => const [
                '...1111...',
                '..1....1..',
                '..333322..',
                '.433332221',
                '.4433332.1',
                '.33332221.',
                '..222211..',
              ],
          },
          _fire);
    default:
      // Oyma taş mangal: ayaklı çanak, önünde kalp biçimli ışık gözü.
      _flame(a, f!, 1);
      a.sprite(
          5,
          11,
          const [
            '4444444444444443',
            '.43333333333322.',
            '.43333333333321.',
            '..433333333221..',
            '...2222222211...',
            '......4321......',
            '.....443221.....',
            '.....434321.....',
            '...4443333222...',
            '..434343433221..',
            '..322222222211..',
          ],
          _fire);
      if (dir != 2) {
        a.sprite(
            side ? 16 : 10,
            12,
            side
                ? const ['G.', 'oG', 'G.']
                : const ['.G..G.', 'GooooG', '.GooG.', '..GG..'],
            _fire);
      }
      a.sprite(6, 19, const ['mm', 'MM'], _fire);
  }
  switch (s) {
    case GardenSeason.winter:
      // Ateşin yakını erimiş; kar taşların dışında.
      if (lv == 3) {
        patch(a, 11, 7, const ['.WWWw', 'W....']);
        if (!side) patch(a, 6, 10, const ['.W', 'WW']);
      }
      if (lv == 5) {
        patch(a, 5, 11, const ['WW']);
        patch(a, 18, 11, const ['WWw']);
      }
      // Dıştaki taşların tepesi beyaz, diplerinde incecik birikinti.
      for (final (x, y) in const [(3, 16), (21, 16)]) {
        patch(a, x, y, const ['WW']);
      }
      if (lv == 2 || lv == 4) patch(a, 6, 14, const ['WW']);
      // Mangalın dibi dar: birikinti ayağa yanaşır.
      drift(a, lv == 5 ? 5 : 1, 21, '1221');
      drift(a, lv == 5 ? 17 : 21, 21, '1221');
    case GardenSeason.autumn:
      leaf(a, 0, 20, red: true);
      leaf(a, 23, 19);
    case GardenSeason.spring:
      bloom(a, 0, 19);
      bloom(a, 23, 19, pink: true);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 13, tall: lv == 3 || lv == 4 ? 8 : 4);
}
