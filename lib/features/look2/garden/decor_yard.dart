// Açık alan eşyaları: kızak, sarkık kumaşlı şemsiye, bayrak süsü.

import 'dart:math' as math;

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'things_kit.dart';

// ── Kızak (önden 20×11, derinlemesine 12×23) ──

const _sled = {
  'A': Tone.wood4,
  'B': Tone.wood3,
  'C': Tone.wood2,
  'D': Tone.wood1,
  'R': Tone.roof3,
  'r': Tone.roof1,
  'h': Tone.roof4,
  'i': Tone.earth2,
  'W': Tone.cream,
};

Piece sledPiece(int dir, GardenSeason s) {
  if (dir == 1) {
    // Derinlemesine: boyuna tahtalar, iki yanda taşan kızaklar, önde ip.
    final a = Art(12, 23)
      ..sprite(
          0,
          0,
          const [
            '.h........h.',
            '.R........r.',
            '.R.AAAAAA.r.',
            '.RABDABDABr.',
            '.RABDABDABr.',
            '.RCCCCCCCCr.',
            '.RDDDDDDDDr.',
            '.RABDABDABr.',
            '.RABDABDABr.',
            '.RABDABDABr.',
            '.RABDABDABr.',
            '.RABDABDABr.',
            '.RABDABDABr.',
            '.RCCCCCCCCr.',
            '.RDDDDDDDDr.',
            '.RABDABDABr.',
            '.RABDABDABr.',
            '.R.DDDDDD.r.',
            '.R........r.',
            '.hR......rr.',
            '..hRRRRRRr..',
            '....i..i....',
            '.....ii.....',
          ],
          _sled);
    switch (s) {
      case GardenSeason.winter:
        patch(a, 2, 2, const ['WWWWwwww', 'wWWwww..']);
        patch(a, 2, 10, const ['.WWWWWww', 'WWWww...']);
      case GardenSeason.autumn:
        leaf(a, 6, 7);
      case GardenSeason.spring:
      case GardenSeason.summer:
        break;
    }
    return Piece(a, ax: 6, tall: 0);
  }
  final a = Art(20, 11)
    ..sprite(
        0,
        0,
        const [
          '...............hRR..',
          '..............hR.rR.',
          '..............h...R.',
          '.AAAACAAAACAAAAB..R.',
          '.BBBBCBBBBCBBBBBC.R.',
          '.DDDDDDDDDDDDDDD..R.',
          '...C....C....C....R.',
          '...C....C....C...R..',
          '...D....D....D..R...',
          '.hRRRRRRRRRRRRRRR...',
          '..rrrrrrrrrrrrrr....',
        ],
        _sled)
    // Çekme ipi: uçtan sarkar, yerde kıvrılır.
    ..rect(19, 6, 1, 4, Tone.earth2)
    ..rect(16, 10, 3, 1, Tone.earth2);
  switch (s) {
    case GardenSeason.winter:
      patch(a, 1, 2, const [
        '...WWWW....WWW.',
        'WWWWWWWWwwWWWww',
      ]);
    case GardenSeason.autumn:
      leaf(a, 8, 3, red: true);
    case GardenSeason.spring:
      bloom(a, 0, 8);
    case GardenSeason.summer:
      break;
  }
  return Piece(dir == 2 ? (Art(20, 11)..blit(a, 0, 0, flip: true)) : a,
      ax: 10, tall: 6);
}

// ── Şemsiye (26×29) ──

Piece parasolPiece(int dir, GardenSeason s) {
  final a = Art(26, 29);
  // Direk ve ayak taşı.
  a
    ..rect(12, 8, 1, 18, Tone.wood3)
    ..rect(13, 8, 1, 18, Tone.wood1)
    ..sprite(9, 26, const [
      '.443332.',
      '43333221',
      '.222211.'
    ], const {
      '4': Tone.stone3,
      '3': Tone.stone3,
      '2': Tone.stone2,
      '1': Tone.stone1,
    });
  if (dir == 1) a.rect(14, 17, 2, 1, Tone.wood2);

  // Kubbe: tepeden yayılan solmuş dilimler; etek telleri arasında sarkar.
  final tilt = dir == 1 ? .2 : 0.0;
  final shift = dir == 2 ? .5 : 0.0;
  for (var x = 1; x < 25; x++) {
    final u = (x + .5 - 13) / 12;
    final lean = ((x + .5 - 13) * tilt).round();
    final top = (2 + 6.5 * u * u).round() + lean;
    final sag = const [0, 1, 1, 0][(x + (dir == 2 ? 2 : 0)) % 4];
    final bottom = 10 + sag + lean + (u.abs() > .8 ? 0 : 0);
    for (var y = top; y <= bottom; y++) {
      final k = (x + .5 - 13) / (y - lean + 1.5) + shift;
      final stripe = (k * 1.25 + 8).floor().isEven;
      // Etek gölgede: sarkan uçlar bir basamak koyu.
      final step =
          (u < -.25 ? 0 : (u > .45 ? 2 : 1)) + (y >= bottom - 1 ? 1 : 0);
      final t = stripe
          ? const [Tone.roof4, Tone.roof3, Tone.roof2, Tone.roof2][step]
          : const [
              Tone.plaster3,
              Tone.plaster2,
              Tone.plaster1,
              Tone.plaster1
            ][step];
      a.dot(x, y, t);
    }
  }
  a
    ..dot(12, 1, Tone.wood2)
    ..dot(13, 1, Tone.wood1)
    ..dot(12, 0, Tone.wood3);
  switch (s) {
    case GardenSeason.winter:
      for (var x = 3; x <= 22; x++) {
        final d = const [1, 2, 3, 3, 2, 1, 2, 2][x % 8];
        for (var y = 0; y < 14; y++) {
          final t = a.at(x, y);
          if (t == Tone.none || t.ramp == 'wood') continue;
          for (var k = 0; k < d; k++) {
            a.dot(x, y + k, k == d - 1 && d > 1 ? Tone.stone4 : Tone.cream);
          }
          break;
        }
      }
      drift(a, 6, 28, '12321');
      drift(a, 16, 28, '2321');
    case GardenSeason.autumn:
      leaf(a, 18, 6);
      leaf(a, 2, 27, red: true);
    case GardenSeason.spring:
      bloom(a, 5, 26);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 13);
}

// ── Bayrak süsü (önden 42×20, derinlemesine 10×55) ──

/// Solmuş bayrak renkleri: (ışık, gölge).
List<(Tone, Tone)> _flags(GardenSeason s) => [
      (Tone.roof4, Tone.roof3),
      (Tone.water3, Tone.water2),
      (Tone.gold1, Tone.gold0),
      (Tone.leaf4, Tone.leaf3),
      (Tone.bloom2, Tone.bloom1),
    ];

/// [x] sütununun altına sarkan üçgen bayrak.
void _pennant(Art a, int x, int y, (Tone, Tone) c) {
  const rows = [
    [0, 1, 2, 3],
    [0, 1, 2, 3],
    [1, 2],
    [1, 2],
  ];
  for (final (dy, row) in rows.indexed) {
    for (final dx in row) {
      a.dot(x + dx, y + dy, dx <= 1 ? c.$1 : c.$2);
    }
  }
}

void _post(Art a, int x, int y0, int y1) {
  a
    ..rect(x, y0, 1, y1 - y0 + 1, Tone.wood3)
    ..rect(x + 1, y0, 1, y1 - y0 + 1, Tone.wood1)
    ..rect(x, y0 - 1, 2, 1, Tone.wood4);
}

Piece buntingPiece(int dir, GardenSeason s) {
  final flags = _flags(s);
  if (dir == 1) {
    // Derinlemesine: uzak direk yukarıda, yakını aşağıda; ip ikisi arasında.
    final a = Art(10, 55);
    _post(a, 1, 1, 18);
    for (var y = 2; y <= 37; y++) {
      final k = (y - 2) / 35;
      final x = 2 + (2.5 * math.sin(math.pi * k)).round();
      a.dot(x, y, Tone.earth2);
    }
    // Derine giden ipte bayraklar öne dönük, ipten aşağı sarkar.
    for (var i = 0; i < 6; i++) {
      final y = 3 + i * 6;
      final x = 2 + (2.5 * math.sin(math.pi * (y - 2) / 35)).round();
      final c = flags[i % 5];
      a.sprite(x - 2, y, const ['aaabb', 'aaabb', '.aab.', '..a..'],
          {'a': c.$1, 'b': c.$2});
    }
    _post(a, 1, 37, 54);
    if (s == GardenSeason.winter) {
      patch(a, 0, 0, const ['.WW.', 'WWWw']);
      patch(a, 0, 36, const ['.WW.', 'WWWw']);
      drift(a, 0, 54, '1221');
    }
    if (s == GardenSeason.autumn) leaf(a, 5, 52, red: true);
    if (s == GardenSeason.spring) bloom(a, 4, 52);
    return Piece(a, ax: 5, tall: 16);
  }
  final a = Art(42, 20);
  _post(a, 0, 2, 19);
  _post(a, 40, 2, 19);
  // İp: iki direğin tepesinden ortaya sarkar.
  int rope(int x) => 3 + (5 * (1 - math.pow((x - 20.5) / 19, 2))).round();
  for (var x = 2; x < 40; x++) {
    a.dot(x, rope(x), Tone.earth2);
  }
  for (var i = 0; i < 6; i++) {
    final x = 4 + i * 6;
    final y = math.max(rope(x), rope(x + 3)) + 1;
    _pennant(a, x, y, flags[(dir == 2 ? 5 - i : i) % 5]);
  }
  switch (s) {
    case GardenSeason.winter:
      patch(a, 0, 0, const ['.W', 'WW']);
      patch(a, 40, 0, const ['W.', 'WW']);
      for (var x = 4; x < 38; x++) {
        if (x % 7 < 3) a.dot(x, rope(x) - 1, Tone.cream);
      }
      drift(a, 2, 19, '21');
      drift(a, 38, 19, '12');
    case GardenSeason.autumn:
      leaf(a, 3, 18, red: true);
      leaf(a, 35, 18);
    case GardenSeason.spring:
      bloom(a, 2, 17);
      bloom(a, 37, 17, pink: true);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 21, tall: 14);
}
