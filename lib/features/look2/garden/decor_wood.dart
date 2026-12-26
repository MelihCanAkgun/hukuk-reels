// Ahşap oturma yerleri: kaba yontulmuş tomruk bank ve örtülü piknik masası.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'things_kit.dart';

// ── Tomruk bank (önden 26×14, derinlemesine 12×24) ──

/// `A B C` kesik yüz (açıktan koyuya), `a b c d` kabuk.
const _log = {
  'A': Tone.wood4,
  'B': Tone.wood3,
  'C': Tone.wood2,
  'a': Tone.earth3,
  'b': Tone.earth2,
  'c': Tone.earth1,
  'd': Tone.earth0,
};

/// Arkalığın ve oturağın kesit yüzleri.
const _knot = ['.bb.', 'bAAc', '.dd.'];
const _ring = ['.bbb.', 'bAAAc', 'bACAc', 'bAAAc', '.ddd.'];

Piece logBenchPiece(int dir, GardenSeason s) {
  if (dir == 1) {
    // Yandan: solda arkalık tomruğu, yanında geniş yarma oturak derine
    // uzanır; yakın uçta yaş halkaları, dikme ve ayaklar.
    final a = Art(12, 24)
      ..sprite(
          0,
          0,
          const [
            '.AB.........',
            'abbc........',
            'abbc........',
            'abbc........',
            'abbc........',
            'abbc........',
            'abbc..bbbb..',
            'abbcaaAAAAcd',
            'abbcaaABBAcd',
            'abbcaaAAAAcd',
            'abbcbbAAAAdd',
            'abbcaaBBAAcd',
            'abbcaaAAAAcd',
            'abbcaaAAAAcd',
            'abbcbbAABBdd',
            'abbcaaAAAAcd',
            'AABcaaAAAAcd',
            '.BBCabbbbbbd',
            '.bc.bAAAAAAd',
            '.bc.bACCCCAd',
            '.bc.bACAACAd',
            '.bc..cCCCCd.',
            '.bc..bd..bd.',
            '.cd..cd..cd.',
          ],
          _log);
    switch (s) {
      case GardenSeason.winter:
        patch(a, 6, 7, const ['WWWW', 'WWww', '.ww.']);
        patch(a, 0, 1, const ['WW', 'WWw']);
        patch(a, 5, 13, const ['..WWW', 'WWWWw', 'www..']);
      case GardenSeason.autumn:
        leaf(a, 7, 10, red: true);
      case GardenSeason.spring:
        bloom(a, 0, 21);
      case GardenSeason.summer:
        break;
    }
    return Piece(a, ax: 6, tall: 5);
  }
  final a = Art(26, 15);
  void legs() {
    for (final x in const [5, 17]) {
      a.sprite(x, 11, const ['bBcd', 'bbcd', 'bbcd', 'cccd'], _log);
    }
  }

  void back() {
    a
      ..sprite(
          3,
          0,
          const [
            'aaaaaaaaaaaaaaaaaaaa',
            'bbbbbccbbbbbbbbbbbbb',
            'cccccccccccccbcccccc',
          ],
          _log)
      ..sprite(1, 0, _knot, _log)
      ..sprite(21, 0, _knot, _log);
  }

  void posts(int rows) {
    for (final x in const [6, 18]) {
      a.sprite(x, 3, List.filled(rows, 'bc'), _log);
    }
  }

  void seat() {
    a
      ..sprite(
          4,
          5,
          const [
            'AAAAAAAAAAAAAAAAAA',
            'BBBBBBCBBBBBBBBBBB',
            'aaaaaaaaaaaaaaaaaa',
            'bbbcbbbbbbbbcbbbbb',
            'cccccccccccccccccc',
            'dddddddddddddddddd',
          ],
          _log)
      ..sprite(0, 5, _ring, _log)
      ..sprite(21, 5, _ring, _log);
  }

  if (dir == 2) {
    // Arkadan: arkalığın direkleri oturağın önünden yere iner.
    legs();
    seat();
    posts(11);
    back();
  } else {
    posts(2);
    back();
    seat();
    legs();
  }
  switch (s) {
    case GardenSeason.winter:
      patch(a, 4, 0, const [
        'WWWWWWWw....WWWWw.',
        'wwWWw........Ww...',
      ]);
      if (dir != 2) {
        patch(a, 4, 5, const ['.WWWW...', 'wWWWWWw.']);
        patch(a, 16, 5, const ['WWWW.', 'wwww.']);
      }
    case GardenSeason.autumn:
      leaf(a, 10, 5, red: true);
      leaf(a, 14, 6);
    case GardenSeason.spring:
      bloom(a, 0, 12);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 13, tall: 6);
}

// ── Piknik masası (önden 34×22, derinlemesine 22×31) ──

const _set = {
  'R': Tone.roof3,
  'r': Tone.roof2,
  'g': Tone.roof4,
  'w': Tone.cream,
  'v': Tone.plaster2,
  'h': Tone.water2,
  'j': Tone.water2,
  'J': Tone.water1,
  'B': Tone.gold0,
  'b': Tone.gold1,
  'n': Tone.wood2,
};

/// Ekose örtü: 3 piksellik karolar.
void _gingham(Art a, int x0, int y0, int w, int h, {bool shade = false}) {
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = (x ~/ 3).isEven, j = (y ~/ 2).isEven;
      var t = i && j ? Tone.roof3 : (i || j ? Tone.roof4 : Tone.plaster3);
      if (shade) {
        t = i && j ? Tone.roof2 : (i || j ? Tone.roof3 : Tone.plaster2);
      }
      a.dot(x0 + x, y0 + y, t);
    }
  }
}

/// Testi ve sepette ekmek: masanın tek süsü.
void _jug(Art a, int x, int y) =>
    a.sprite(x, y, const ['.ww.', 'hjjJ', 'hjjJ', '.JJ.'], _set);

void _bread(Art a, int x, int y) =>
    a.sprite(x, y, const ['.bbbb.', 'bBBBBB', 'nnnnnn'], _set);

Piece campTablePiece(int dir, GardenSeason s) {
  if (dir == 1) {
    final a = Art(22, 31);
    // İki yandaki oturaklar ve ayakları.
    for (final x in const [1, 18]) {
      a
        ..rect(x, 5, 3, 19, Tone.wood3)
        ..rect(x, 5, 1, 19, Tone.wood4)
        ..rect(x, 24, 3, 1, Tone.wood1)
        ..rect(x, 25, 1, 3, Tone.wood1)
        ..rect(x + 2, 25, 1, 3, Tone.wood1);
    }
    // Masa ayakları yakın uçta.
    a
      ..rect(7, 26, 2, 5, Tone.wood2)
      ..rect(13, 26, 2, 5, Tone.wood1);
    _gingham(a, 5, 2, 12, 21);
    _gingham(a, 5, 23, 12, 3, shade: true);
    a.rect(17, 3, 1, 22, Tone.roof2);
    _jug(a, 9, 5);
    _bread(a, 8, 15);
    switch (s) {
      case GardenSeason.winter:
        patch(a, 5, 2, const ['WWWWWWwwWWWW', 'WWwWw...wWWW', '.ww.......ww']);
        patch(a, 1, 5, const ['WWW', 'WWw', 'Ww.']);
        patch(a, 18, 14, const ['.WW', 'WWW', 'WWw', '.w.']);
      case GardenSeason.autumn:
        leaf(a, 12, 20);
        leaf(a, 1, 19, red: true);
      case GardenSeason.spring:
        bloom(a, 12, 21, pink: true);
      case GardenSeason.summer:
        break;
    }
    return Piece(a, ax: 11, tall: 9);
  }
  final a = Art(34, 22);
  // Arka oturak: masadan bir sıra çimenle ayrılır.
  a
    ..rect(3, 2, 28, 1, Tone.wood4)
    ..rect(3, 3, 28, 2, Tone.wood2)
    ..rect(3, 5, 1, 4, Tone.wood1)
    ..rect(30, 5, 1, 4, Tone.wood1);
  // Masa ayakları: örtüyle ön oturak arasında görünür.
  for (final x in const [8, 24]) {
    a
      ..rect(x, 13, 1, 7, Tone.wood2)
      ..rect(x + 1, 13, 1, 7, Tone.wood1);
  }
  // Masanın üstü ışıkta, sarkan etek ve iki yan gölgede.
  _gingham(a, 5, 6, 24, 6);
  _gingham(a, 5, 12, 24, 2, shade: true);
  a
    ..rect(4, 7, 1, 8, Tone.roof2)
    ..rect(29, 7, 1, 8, Tone.roof2);
  for (var x = 5; x < 29; x += 6) {
    a.rect(x, 14, 3, 1, Tone.roof2);
  }
  final left = dir != 2;
  _jug(a, left ? 9 : 21, 5);
  _bread(a, left ? 19 : 8, 7);
  // Ön oturak.
  a
    ..rect(1, 16, 32, 1, Tone.wood4)
    ..rect(1, 17, 32, 1, Tone.wood3)
    ..rect(1, 18, 32, 1, Tone.wood1);
  for (final x in const [3, 29]) {
    a
      ..rect(x, 19, 1, 3, Tone.wood2)
      ..rect(x + 1, 19, 1, 3, Tone.wood1);
  }
  switch (s) {
    case GardenSeason.winter:
      patch(a, 4, 2, const ['WWWWWw......WWWw', 'ww..........ww']);
      patch(a, 2, 16, const ['WWWWWWWWw', 'wWWw']);
      patch(a, 22, 16, const ['.WWWWWW', 'WWWWwww']);
      patch(a, 14, 6, const ['.WWWW', 'WWWWw']);
    case GardenSeason.autumn:
      leaf(a, 15, 8);
      leaf(a, 25, 16, red: true);
    case GardenSeason.spring:
      bloom(a, 14, 9, pink: true);
      bloom(a, 0, 19);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 17, tall: 9);
}
