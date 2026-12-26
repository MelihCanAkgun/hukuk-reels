// Dikili süsler: fırıldak, kuş yemliği, güneş saati.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'things_kit.dart';

// ── Fırıldak (11×20) ──

/// Kanatlar: dört kol da aynı biçimde, 90° dönünce birbirine oturur; bu
/// yüzden canlı karede renkler kaydığında altta eskisi görünmez. Harf kolun
/// sırası (0 üst, 1 sağ, 2 alt, 3 sol), `o` göbek.
const kPinwheelBlades = [
  '....0....',
  '....00...',
  '..3.000..',
  '.33300...',
  '3333o1111',
  '...22111.',
  '..222.1..',
  '...22....',
  '....2....',
];

/// Kanatların sol üst köşesi, parçanın içinde.
const kPinwheelAt = (1, 0);

/// Yandan bakınca kanatlar iki sütunluk bir çubuktur.
const kPinwheelEdge = (4, 0, 9);

/// Mevsimin dört kanat tonu; her karede sıra bir kol kayar.
List<Tone> pinwheelTones(GardenSeason s) => switch (s) {
      GardenSeason.spring => const [
          Tone.bloom2,
          Tone.cream,
          Tone.bloom1,
          Tone.plaster2
        ],
      GardenSeason.summer => const [
          Tone.roof4,
          Tone.cream,
          Tone.roof3,
          Tone.plaster2
        ],
      GardenSeason.autumn => const [
          Tone.gold1,
          Tone.plaster2,
          Tone.gold0,
          Tone.cream
        ],
      GardenSeason.winter => const [
          Tone.water2,
          Tone.cream,
          Tone.water1,
          Tone.water3
        ],
    };

Piece pinwheelPiece(int dir, GardenSeason s) {
  final a = Art(11, 20);
  final tones = pinwheelTones(s);
  void stick() {
    a
      ..rect(5, 5, 1, 14, Tone.wood3)
      ..rect(6, 9, 1, 10, Tone.wood1)
      ..rect(4, 19, 4, 1, Tone.earth1);
  }

  void blades({bool back = false}) {
    final (ox, oy) = kPinwheelAt;
    for (var y = 0; y < 9; y++) {
      for (var x = 0; x < 9; x++) {
        final c = kPinwheelBlades[y][back ? 8 - x : x];
        if (c == '.' || c == 'o') continue;
        final t = tones[int.parse(c)];
        a.dot(ox + x, oy + y, back ? t.darker() : t);
      }
    }
    a.dot(5, 4, back ? Tone.wood1 : Tone.gold1);
  }

  switch (dir) {
    case 1:
      // Yandan çark incecik görünür.
      stick();
      final (x, y0, h) = kPinwheelEdge;
      for (var y = 0; y < h; y++) {
        final i = (y ~/ 2) % 4;
        a
          ..dot(x + 1, y0 + y, tones[i])
          ..dot(x + 2, y0 + y, tones[i].darker());
      }
      a.dot(4, 4, Tone.wood2);
    case 2:
      blades(back: true);
      stick();
    default:
      stick();
      blades();
  }
  switch (s) {
    case GardenSeason.winter:
      drift(a, 3, 19, '12221');
    case GardenSeason.autumn:
      leaf(a, 0, 18, red: true);
    case GardenSeason.spring:
      bloom(a, 0, 17);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 5);
}

// ── Kuş yemliği (14×26) ──

const _feeder = {
  'R': Tone.roof3,
  'r': Tone.roof2,
  'q': Tone.roof1,
  'h': Tone.roof4,
  'A': Tone.wood4,
  'B': Tone.wood3,
  'C': Tone.wood2,
  'D': Tone.wood1,
  'E': Tone.wood0,
  's': Tone.gold1,
  'S': Tone.gold0,
  'w': Tone.cream,
  'k': Tone.ink,
};

/// Tünemiş serçe (5×4), sağa bakar.
const _sparrow = ['..BB.', '.BBkA', 'DCCw.', '.D.D.'];

Piece birdFeederPiece(int dir, GardenSeason s) {
  final a = Art(14, 26);
  // Direk.
  a
    ..rect(6, 14, 2, 11, Tone.wood2)
    ..rect(6, 14, 1, 11, Tone.wood3)
    ..rect(5, 25, 4, 1, Tone.wood1)
    ..rect(6, 19, 2, 1, Tone.wood1);
  switch (dir) {
    case 1:
      // Yandan: beşik çatının eğimi, altında tek direkli ağız.
      a.sprite(
          0,
          3,
          const [
            '....hhhhhh....',
            '....RRRRRr....',
            '....rrrrrq....',
            '....RRRRRr....',
            '...hRRRRRrr...',
            '...rrrrrrrq...',
            '..qqqqqqqqqq..',
            '...C......D...',
            '...CsSssSsD...',
            '..AsssSsssSB..',
            '.AAAAAAAAAAAB.',
            '..CCCCCCCCCD..',
          ],
          _feeder);
    case 2:
      a.sprite(
          0,
          3,
          const [
            '......hr......',
            '.....hRrr.....',
            '....hRRrrq....',
            '...hRRRRrrq...',
            '..hRRRRRRrrq..',
            '.hRRRRRRRRrrq.',
            '.qqqqqqqqqqqq.',
            '...BCCBCCBCD..',
            '...BCCBCCBCD..',
            '..ABCCBCCBCDB.',
            '.AAAAAAAAAAAB.',
            '..CCCCCCCCCD..',
          ],
          _feeder);
    default:
      a.sprite(
          0,
          3,
          const [
            '......hr......',
            '.....hRrr.....',
            '....hRRrrq....',
            '...hRRRRrrq...',
            '..hRRRRRRrrq..',
            '.hRRRRRRRRrrq.',
            '.qqqqqqqqqqqq.',
            '...CEEEEEED...',
            '...CsSssSsD...',
            '..AsssSsssSB..',
            '.AAAAAAAAAAAB.',
            '..CCCCCCCCCD..',
          ],
          _feeder);
  }
  // Kışın da yemliğin konuğu serçedir; öne ya da yana tünemiş.
  if (dir != 2) a.sprite(dir == 1 ? 1 : 0, 9, _sparrow, _feeder);
  switch (s) {
    case GardenSeason.winter:
      // Yandan basamaklı çatıda elle öbek; ötekilerde eğimi izleyen kar.
      if (dir == 1) {
        patch(a, 4, 3, const ['WWWWWW', 'wwWWww']);
        patch(a, 3, 7, const ['WWWW..', 'wwWWww']);
      } else {
        frost(a, 1, 12);
      }
      drift(a, 4, 25, '123321');
    case GardenSeason.autumn:
      leaf(a, 1, 24, red: true);
      leaf(a, 10, 24);
    case GardenSeason.spring:
      bloom(a, 1, 23);
      bloom(a, 10, 23, pink: true);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 7);
}

// ── Güneş saati (16×17) ──

const _dial = {
  '4': Tone.stone4,
  '3': Tone.stone3,
  '2': Tone.stone2,
  '1': Tone.stone1,
  'G': Tone.gold1,
  'g': Tone.gold0,
  'b': Tone.wood2,
  'm': Tone.leaf3,
  'M': Tone.leaf2,
};

Piece sundialPiece(int dir, GardenSeason s) {
  // Geniş kadran, çentikler ve gnomonun düşürdüğü gölge.
  final a = Art(16, 17)
    ..sprite(
        0,
        3,
        const [
          '....44444444....',
          '..444441444444..',
          '.44333333333332.',
          '4413333333333122',
          '4433333333333322',
          '.44333313333322.',
          '.22222222222221.',
          '...1111111111...',
          '......4321......',
          '......4321......',
          '......4321......',
          '.....443221.....',
          '...4443333222...',
          '...3222222211...',
        ],
        _dial)
    ..sprite(3, 14, const ['mm', 'MM'], _dial)
    ..sprite(12, 5, const ['mm'], _dial);
  // Tunç gnomon ve kadrandaki gölgesi.
  a.sprite(
      0,
      0,
      switch (dir) {
        1 => const [
            '................',
            '.....G..........',
            '.....Gg.........',
            '.....Ggg........',
            '.....Gggg.......',
            '.....Ggggg......',
            '.....bbbbbbb....',
            '.......111111...',
          ],
        2 => const [
            '................',
            '................',
            '.......gb.......',
            '.......gb.......',
            '......gggb......',
            '......gggb......',
            '.....1bbbb......',
            '....11..........',
          ],
        _ => const [
            '.......G........',
            '.......Gg.......',
            '.......Gg.......',
            '.......Ggb......',
            '.......Ggb......',
            '......bbbb......',
            '.........11.....',
            '..........111...',
          ],
      },
      _dial);
  switch (s) {
    case GardenSeason.winter:
      patch(a, 1, 4, const ['...WWW......', 'WWWWWw......', 'www.........']);
      patch(a, 11, 5, const ['WWWW', '.wWw']);
      drift(a, 3, 16, '12');
      drift(a, 11, 16, '21');
    case GardenSeason.autumn:
      leaf(a, 11, 7);
      leaf(a, 0, 15, red: true);
    case GardenSeason.spring:
      bloom(a, 0, 14);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 8);
}
