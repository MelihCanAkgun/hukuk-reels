// Bank: kütüklü tahtadan oymalı köy bankına beş seviye. Önden ve arkadan
// 26×22, yandan (derinliğe uzanır) 14×32. Oturak yerden 8 piksel.

import '../../garden/garden_time.dart';
import '../kit.dart';
import '../props.dart' as corner;
import 'things_kit.dart';

Piece benchPiece(int dir, int level, GardenSeason s) => switch (dir) {
      1 => _side(level, s),
      2 => _back(level, s),
      _ => _front(level, s),
    };

/// İlk seviyenin kalın, kaba tahtası: taş döşemede de seçilir.
const _plank = {
  'a': Tone.wood4,
  'b': Tone.wood3,
  'c': Tone.wood1,
  'd': Tone.wood0,
};

const _cushion = {
  'o': Tone.roof1,
  'R': Tone.roof4,
  'r': Tone.roof3,
  'x': Tone.roof2,
  'c': Tone.cream,
};

// ── Önden ──

Piece _front(int level, GardenSeason s) {
  final a = Art(26, 22);
  switch (level) {
    case 1:
      // İki kütüğe konmuş eğri tahta: sol ucu bir piksel yüksek.
      a.sprite(0, 12, const [
        'aaaaaaaaaaab..............',
        'bbbbbbbbbbbcaaaaaaaaaaaaab',
        'cccdccccccccbbbbbdbbbbbbbc',
        '..AAAAAB....ccccccccccccdd',
        '..BCCCCD.........AAAAAB...',
        '..BCDCCE.........BCCCDE...',
        '..BCDCDE.........BCDCCE...',
        '..BCCCDE.........BCDCDE...',
        '.BBCCDDDE........BCCCDE...',
        '.BCCDDDEE.......BBCCDDDE..',
      ], {
        ...kWoodKey,
        ..._plank
      });
    case 2:
      // Sırtlıksız basit bank: iki tahta oturak, gergi çubuğu.
      a.sprite(
          0,
          12,
          const [
            '.BBBBBBBBBBBBBBBBCBBBBBBB.',
            'AAAAAAAAAAAAAAAAAAAAAAAAAB',
            'BBBBBBBBBBBCBBBBBBBBBBBBBC',
            'DDDDDDDDDDDDDDDDDDDDDDDDDE',
            '..BCD.DD..........DD.BCD..',
            '..BCD.DD..........DD.BCD..',
            '..BCDCCCCCCCCCCCCCCCCBCD..',
            '..BCD.DD..........DD.BCD..',
            '..BCD................BCD..',
            '..CDD................CDD..',
          ],
          kWoodKey);
    case 3:
      a.blit(corner.bench().art, 0, 7);
    case 4:
      // Kolçaklı: kalın ayak, üç sırt tahtası.
      a.sprite(
          0,
          3,
          const [
            '..AAB................AAB..',
            '..BCD................BCD..',
            '..BCDAAAAAAAAAAAAAAAABCD..',
            '..BCDBBBBBBBBCBBBBBBBBCD..',
            '..BCDDDDDDDDDDDDDDDDDBCD..',
            '..BCDAAAAAAAAAAAAAAAABCD..',
            'AAAABDDDDDDDDDDDDDDDAAAABC',
            'BBBBC.BD.BD.BD.BD.BD.BBBCC',
            'DDDDE.BD.BD.BD.BD.BD.DDDDE',
            '.BCD..BD.BD.BD.BD.BD..BCD.',
            '.BCDAAAAAAAAAAAAAAAAAABCD.',
            'AAAAAAAAAAAAAAAAAAAAAAAAAB',
            'BBBBBBBBBBBBBBBCCBBBBBBBBC',
            'DDDDDDDDDDDDDDDDDDDDDDDDDE',
            '.ABCD................ABCD.',
            '.ABCD................ABCD.',
            '.ABCD................ABCD.',
            '.ABCD................ABCD.',
            '.CDDE................CDDE.',
          ],
          kWoodKey);
    default:
      // Oymalı kemerli sırtlık, çıtalar, yuvarlak kolçak ve küçük minder.
      a
        ..sprite(
            0,
            0,
            const [
              '...........AAAB...........',
              '........AAABBBBCCC........',
              '..AB.AAABBDBBBBDBBBCC.AB..',
              '.ABCAABBBDBDBBDBDBBBBABCA.',
              '..CDBBBBDBBBDDBBBDBBCCCD..',
              '..BDDDDDDDDDDDDDDDDDDDBD..',
              '..BD.AC.AC.AC.AC.AC.A.BD..',
              '..BD.BD.BD.BD.BD.BD.B.BD..',
              '..BD.BD.BD.BD.BD.BD.B.BD..',
              '..BDAAAAAAAAAAAAAAAAAABD..',
              'AAAABDDDDDDDDDDDDDDDAAAAB.',
              'BCCBD................BCCBD',
              '.DDB..................BDD.',
              'AAAAAAAAAAAAAAAAAAAAAAAAAB',
              'BBBBBBBBBBBBBBBBBBBBBBBBBC',
              'DDDDDDDDDDDDDDDDDDDDDDDDDE',
              '..ABD................ABD..',
              '.ABCCD..............ABCCD.',
              '..BCD................BCD..',
              '..BCD................BCD..',
              '.ABCCD..............ABCCD.',
              '..CDD................CDD..',
            ],
            kWoodKey)
        ..sprite(
            5,
            10,
            const [
              '.RRRRRRRRo.',
              'RrrcrrrcrrR',
              'xxxcxxxcxxo',
            ],
            _cushion);
  }
  _frontSeason(a, level, s);
  return Piece(a);
}

void _frontSeason(Art a, int level, GardenSeason s) {
  switch (s) {
    case GardenSeason.winter:
      switch (level) {
        case 1:
          drift(a, 0, 12, '12222211....');
          drift(a, 13, 13, '1122333221');
        case 2:
          drift(a, 1, 13, '122332221.....11222221');
        case 3:
          drift(a, 4, 8, '1222211..1122221');
          drift(a, 1, 13, '12333221.......1222221');
        case 4:
          drift(a, 5, 5, '1222111...112221');
          drift(a, 0, 9, '12221');
          drift(a, 20, 9, '122221');
          drift(a, 5, 16, '12332211....1221');
        default:
          drift(a, 8, 1, '1222222221');
          drift(a, 0, 10, '1221');
          drift(a, 21, 10, '1221');
          drift(a, 15, 13, '123221');
      }
    case GardenSeason.autumn:
      leaf(a, level == 5 ? 16 : 7, 12);
      leaf(a, 18, level == 1 ? 19 : 20, red: true);
    case GardenSeason.spring:
      bloom(a, 7, 19);
      bloom(a, 11, 19, pink: true);
    case GardenSeason.summer:
      break;
  }
}

// ── Arkadan: sırtlığın arkası, oturak çıtaların arasından görünür ──

Piece _back(int level, GardenSeason s) {
  final a = Art(26, 22);
  switch (level) {
    case 1:
      a.sprite(0, 12, const [
        '..............baaaaaaaaaaa',
        'baaaaaaaaaaaaacbbbbbbbbbbb',
        'cbbbbbbbdbbbbbcccccccdcccc',
        'ddcccccccccccc....AAAAAB..',
        '...AAAAAB.........BCCCCD..',
        '...BCCCDE.........BCCDCE..',
        '...BCDCCE.........BCDDCE..',
        '...BCDCDE.........BCCCDE..',
        '...BCCCDE........BBCCDDDE.',
        '..BBCCDDDE.......BCCDDDEE.',
      ], {
        ...kWoodKey,
        ..._plank
      });
    case 2:
      a.sprite(
          0,
          12,
          const [
            '.BBBBBBCBBBBBBBBBBBBBBBBB.',
            'AAAAAAAAAAAAAAAAAAAAAAAAAB',
            'BBBBBBBBBBBBBBBCBBBBBBBBBC',
            'DDDDDDDDDDDDDDDDDDDDDDDDDE',
            '..BCD.DD..........DD.BCD..',
            '..BCD.DD..........DD.BCD..',
            '..BCD.DDDDDDDDDDDDDD.BCD..',
            '..BCD.DD..........DD.BCD..',
            '..BCD................BCD..',
            '..CDD................CDD..',
          ],
          kWoodKey);
    case 3:
      a.sprite(
          0,
          7,
          const [
            '..AC..................AC..',
            '..BDAAAAAAAAAAAAAAAAAABD..',
            '..BDBBBBBBBBBBBBBCBBBBBD..',
            '..BDDDDDDDDDDDDDDDDDDDBD..',
            '..BD.BBBBBBBBBBBBBBBB.BD..',
            '..BDAAAAAAAAAAAAAAAAAABD..',
            '..BDBBBBBBCBBBBBBBBBBBBD..',
            '..BDDDDDDDDDDDDDDDDDDDBD..',
            '..BD.................BBD..',
            'CCBDCCCCCCCCCCCCCCCCCCBDCD',
            '.DBDDDDDDDDDDDDDDDDDDDBDD.',
            '..BD.DD............DD.BD..',
            '..BD.DD............DD.BD..',
            '..BD..................BD..',
            '..CD..................CD..',
          ],
          kWoodKey);
    case 4:
      a.sprite(
          0,
          3,
          const [
            '..AAB................AAB..',
            '..BCD................BCD..',
            '..BCDAAAAAAAAAAAAAAAABCD..',
            '..BCDBBBBBBBBBBBBCBBBBCD..',
            '..BCDDDDDDDDDDDDDDDDDBCD..',
            '..BCDAAAAAAAAAAAAAAAABCD..',
            'AABCDBBBBBBCBBBBBBBBBBCDAB',
            'BBBCDDDDDDDDDDDDDDDDDBCDBC',
            'DDBCD.BBBBBBBBBBBBBBBBCDDD',
            '.DBCD.BD.BD.BD.BD.BD.BCDD.',
            '..BCD.BD.BD.BD.BD.BD.BCD..',
            '.BBCD.BD.BD.BD.BD.BD.BCDB.',
            'CCBCDCCCCCCCCCCCCCCCCBCDCD',
            '.DBCDDDDDDDDDDDDDDDDDBCDD.',
            '.ABCD.DD..........DD.ABCD.',
            '.ABCD.DD..........DD.ABCD.',
            '.ABCD.DD..........DD.ABCD.',
            '.ABCD................ABCD.',
            '.CDDE................CDDE.',
          ],
          kWoodKey);
    default:
      a
        ..sprite(
            0,
            0,
            const [
              '...........AAAB...........',
              '........AAABBBBCCC........',
              '..AB.AAABBBBBBBBBBBCC.AB..',
              '.ABCAABBBBBBBBBBBBBBBABCA.',
              '..CDBBBBBBBBBBBBBBBBCCCD..',
              '..BDDDDDDDDDDDDDDDDDDDBD..',
              '..BD.BC.BC.BC.BC.BC.B.BD..',
              '..BD.BC.BC.BC.BC.BC.B.BD..',
              '..BD.BD.BD.BD.BD.BD.B.BD..',
              '..BDAAAAAAAAAAAAAAAAAABD..',
              'AABDBDDDDDDDDDDDDDDDDBBDAB',
              'BBBDC................BBDCC',
              'CCBD..................BDDD',
              '.BBD.BBBBBBBBBBBBBBBB.BDB.',
              'CCBDCCCCCCCCCCCCCCCCCCBDCD',
              'DDBDDDDDDDDDDDDDDDDDDDBDDE',
              '..ABD.DD..........DD.ABD..',
              '.ABCCDDD..........DDABCCD.',
              '..BCD.DD..........DD.BCD..',
              '..BCD................BCD..',
              '.ABCCD..............ABCCD.',
              '..CDD................CDD..',
            ],
            kWoodKey)
        // Çıtaların arasından minderin ucu görünür.
        ..sprite(
            15,
            11,
            const [
              'RRRRR.',
              'xxcxxo',
            ],
            _cushion);
  }
  switch (s) {
    case GardenSeason.winter:
      switch (level) {
        case 1:
          drift(a, 15, 12, '1222221');
          drift(a, 1, 13, '1222332211');
        case 2:
          drift(a, 1, 13, '12222111....1233322');
        case 3:
          drift(a, 4, 8, '12222111.1222221');
          drift(a, 0, 16, '1221');
          drift(a, 21, 16, '1221');
        case 4:
          drift(a, 5, 5, '1222211..1122221');
          drift(a, 0, 9, '122');
          drift(a, 23, 9, '221');
        default:
          drift(a, 8, 1, '1222222221');
          drift(a, 0, 10, '122');
          drift(a, 23, 10, '221');
      }
    case GardenSeason.autumn:
      leaf(a, 16, level == 1 ? 12 : 19);
      if (level > 2) leaf(a, 8, 16, red: true);
    case GardenSeason.spring:
      bloom(a, 10, 19);
    case GardenSeason.summer:
      break;
  }
  return Piece(a);
}

// ── Yandan: önü sağa bakar; sırtlık solda, oturak derinliğe iner ──
//
// Ayak satırı 31 (yakın uç), uzak uç 16 satır yukarıda. En çok okunan şey
// yakın uçtaki profildir: yüksek arka dikme, düz oturak, kısa ön ayak.

Piece _side(int level, GardenSeason s) {
  final a = Art(16, 32);
  switch (level) {
    case 1:
      // Uzak kütük tahtanın iki yanından taşar.
      a
        ..sprite(
            2,
            11,
            const [
              'AB........CE',
              'BC........DE',
              'BC........DE',
              'BD........DE',
              'CD........EE',
            ],
            kWoodKey)
        ..sprite(
            4,
            9,
            const [
              'aaaaaaab',
              'abbbbbbc',
              'abbbbbbc',
              'abbdbbbc',
              'abbbbbbc',
              'abbbbbbc',
              'abbbbbbc',
              'abbbbbbc',
              'abbbbdbc',
              'abbbbbbc',
              'abbbbbbc',
              'abbbbbbc',
              'abdbbbbc',
              'abbbbbbc',
              'aaaaaaab',
              'ccccccdd',
              'cccccddd',
            ],
            _plank)
        ..sprite(
            3,
            26,
            const [
              'BAAAAABBCD',
              'BCCDCCCDDE',
              'BCCDCCCDCE',
              'BCCCCDCDDE',
              'BBCCCDCDEE',
              'CCDDDDDEEE',
            ],
            kWoodKey);
    case 2:
      _seat(a, 4, 9, 8, 24);
      a.sprite(
          4,
          24,
          const [
            'BBBBBBBBC',
            'DDDDDDDDE',
            'BC.....CD',
            'BC.....CD',
            'BCDDDDDCD',
            'BC.....CD',
            'BC.....CD',
            'CD.....DE',
          ],
          kWoodKey);
    default:
      // Sırtlık: geniş üst tahta, altında ince kuşak, arada gölge.
      a
        ..rect(1, 3, 1, 15, Tone.wood4)
        ..rect(2, 3, 2, 15, Tone.wood3)
        ..rect(4, 3, 1, 16, Tone.wood1)
        ..rect(5, 8, 1, 14, Tone.wood0);
      _seat(a, 6, 8, 8, 24);
      // Uzak dikmenin başı.
      a.sprite(1, 0, const ['.AB.', 'ABCD', 'BBCD'], kWoodKey);
      // Yakın uç: arkaya yatan yüksek dikme, oturak kalınlığı, ön ayak.
      a.sprite(
          1,
          16,
          const [
            '.AB..........',
            'ABCD.........',
            'ABCD.........',
            'BBCD.........',
            '.BCD.........',
            '.BCD.........',
            '..BCD........',
            '..BCD........',
            '..BCDAAAAAAAB',
            '..BCDBBBBBBBC',
            '..BCDDDDDDDDE',
            '..BCD.....BCD',
            '..BCD.....BCD',
            '..BCDCCCCCBCD',
            '..BCD.....BCD',
            '..CDE.....CDE',
          ],
          kWoodKey);
      if (level >= 4) {
        // İki uçtaki kolçak: arka dikmeden öne uzanır, ucunda destek.
        for (final y in const [4, 19]) {
          a.sprite(
              4,
              y,
              const [
                'AAAAAAAAAAB',
                'CCCCCCCCBCD',
                '........BD.',
                '........BD.',
                '........BD.',
              ],
              kWoodKey);
        }
      }
      if (level == 5) {
        a
          // Kolçak uçlarında top, dikme başında oyma.
          ..sprite(13, 3, const ['AB', 'BD'], kWoodKey)
          ..sprite(13, 18, const ['AB', 'BD'], kWoodKey)
          ..sprite(
              0, 6, const ['A', 'B', 'D', '.', '.', 'A', 'B', 'D'], kWoodKey)
          // Minder.
          ..sprite(
              7,
              11,
              const [
                'RRRRRo',
                'Rrrrrx',
                'cccccc',
                'Rrrrrx',
                'Rrrrrx',
                'cccccc',
                'xxxxxo',
              ],
              _cushion);
      }
  }
  switch (s) {
    case GardenSeason.winter:
      if (level == 1) {
        patch(a, 4, 10, const [
          '.WWW....',
          'WWWWWw..',
          'wWWWWWw.',
          '.wwWWw..',
          '...ww...',
        ]);
        patch(a, 6, 20, const ['.WWW..', 'WWWWw.', '.www..']);
      } else {
        final x = level == 2 ? 5 : 7;
        patch(a, x, 9, const ['.WWW...', 'WWWWW..', 'wWWWWw.', '.wwww..']);
        patch(a, x, 18, const ['...WW..', '.WWWWW.', 'WWWWww.', '.ww....']);
        if (level > 2) {
          patch(a, 1, 0, const ['.WW', 'WWw']);
          patch(a, 1, 3, const ['WW', 'WW', 'Ww']);
          patch(a, 1, 16, const ['.W', 'WW', 'ww']);
        }
      }
    case GardenSeason.autumn:
      leaf(a, 8, 19);
      if (level > 1) leaf(a, 9, 10, red: true);
    case GardenSeason.spring:
      bloom(a, level == 1 ? 12 : 9, 28);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 8, tall: 0);
}

/// Yandan oturak: derinliğe iki tahta, sağ kenarında kalınlık, altta gölge.
void _seat(Art a, int x, int w, int y0, int y1) {
  final h = y1 - y0, mid = x + w ~/ 2;
  a
    ..rect(x, y0, w, h, Tone.wood3)
    ..rect(x, y0, w, 1, Tone.wood4)
    ..rect(x, y0 + 1, 1, h - 1, Tone.wood4)
    ..rect(mid - 1, y0 + 1, 1, h - 1, Tone.wood2)
    ..rect(mid, y0 + 1, 1, h - 1, Tone.wood1)
    ..rect(mid + 1, y0 + 1, 1, h - 1, Tone.wood4)
    ..rect(x + w - 1, y0 + 1, 1, h - 1, Tone.wood2)
    ..rect(x + w, y0 + 2, 1, h - 1, Tone.wood1);
}
