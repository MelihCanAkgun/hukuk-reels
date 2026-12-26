// Çit: 0 boyalı açık, 1 ham kahverengi. Önden tam 24 piksel; kazık kenara
// gelmez, kuşak iki yandan sürer, yan yana dizilince dikiş kalmaz. Yandan
// derinliğe 24 piksel uzanır: sağda kesintisiz tırabzan, ona takılı kazıklar.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'things_kit.dart';

Piece fencePiece(int variant, int dir, int level, GardenSeason s) => dir == 1
    ? _side(variant, level, s)
    : _front(variant, level, s, back: dir == 2);

/// Kazık tonları: 3 en açık, 0 en koyu; kuşak `r` üstü, `q` altı.
const _paint = {
  '3': Tone.plaster3,
  '2': Tone.plaster2,
  '1': Tone.plaster1,
  '0': Tone.plaster0,
  'r': Tone.plaster0,
  'q': Tone.wood2,
};
const _raw = {
  '3': Tone.wood4,
  '2': Tone.wood3,
  '1': Tone.wood2,
  '0': Tone.wood1,
  'r': Tone.wood3,
  'q': Tone.wood1,
};

/// Sivri uçlu kazık (4 piksel). [lean]: üst yarının yana kayması.
void _picket(Art a, int x, int top, Map<String, Tone> k,
    {int lean = 0, int bottom = 19}) {
  for (var y = top; y <= bottom; y++) {
    final row = switch (y - top) {
      0 => '.3..',
      1 => '32..',
      2 => '321.',
      _ => y == bottom ? '1000' : '2110',
    };
    a.sprite(x + (y < top + 6 ? lean : 0), y, [row], k);
  }
}

/// Kazığın ucuna oturan kar.
void _cap(Art a, int x, int top) => a.sprite(x, top - 1,
    const ['.W..', 'WWW.', 'ww..'], const {'W': Tone.cream, 'w': Tone.stone4});

/// Kalın dikme: sol yüz aydınlık, üstte ince üst yüzü.
void _post(Art a, int x, int top, int w, Map<String, Tone> k) {
  a
    ..rect(x, top + 1, w, 19 - top, k['1']!)
    ..rect(x, top + 1, 2, 19 - top, k['2']!)
    ..rect(x, top + 2, 1, 17 - top, k['3']!)
    ..rect(x + w - 1, top + 1, 1, 19 - top, k['0']!)
    ..rect(x, top, w - 1, 1, k['3']!)
    ..dot(x + w - 1, top, k['1']!)
    ..rect(x, 19, w, 1, k['0']!);
}

Piece _front(int variant, int level, GardenSeason s, {required bool back}) {
  final a = Art(24, 20);
  final k = variant == 0 ? _paint : _raw;

  // Kuşaklar kazıkların arkasında; arkadan bakınca önünde.
  void rail(int y, {int x = 0, int w = 24, bool thick = false}) {
    a
      ..rect(x, y, w, 1, k['r']!)
      ..rect(x, y + 1, w, 1, k['q']!);
    if (thick) {
      a
        ..rect(x, y, w, 1, k['2']!)
        ..rect(x, y + 1, w, 1, k['1']!)
        ..rect(x, y + 2, w, 1, k['q']!);
    }
  }

  switch (level) {
    case 1:
      // Sarkmış üst kuşak, eğri kazıklar; biri kırık, iple bağlanmış.
      if (!back) {
        rail(11, w: 11);
        rail(12, x: 11, w: 13);
        rail(15);
      }
      _picket(a, 1, 9, k, lean: 1);
      a.sprite(
          7,
          12,
          const [
            '2...',
            '21.1',
            '2111',
            '2110',
            '2110',
            '2110',
            '2110',
            '1000',
          ],
          k);
      _picket(a, 13, 8, k, lean: -1);
      _picket(a, 19, 10, k);
      if (back) {
        rail(11, w: 11);
        rail(12, x: 11, w: 13);
        rail(15);
      }
      // Kırık kazığı komşusuna bağlayan ip.
      a
        ..rect(6, 13, 9, 1, Tone.earth3)
        ..rect(6, 14, 9, 1, Tone.earth1)
        ..rect(9, 15, 1, 2, Tone.earth2);
    case 2:
      // Onarılmış: kırık kazığın yerine taze tahta, çapraz destek.
      if (!back) {
        rail(11);
        rail(15);
      }
      _picket(a, 1, 9, k);
      _picket(a, 13, 8, k);
      _picket(a, 19, 9, k, lean: 1);
      a.sprite(
          7,
          10,
          const [
            'AAAB',
            'ABBC',
            'ABBC',
            'ABBC',
            'ACBC',
            'ABBC',
            'ABBC',
            'ABCC',
            'ABBC',
            'CCCD',
          ],
          kWoodKey);
      if (back) {
        rail(11);
        rail(15);
      }
      a
        ..line(13, 17, 22, 12, Tone.wood3)
        ..line(13, 18, 22, 13, Tone.wood2)
        ..dot(8, 11, Tone.stone1)
        ..dot(8, 15, Tone.stone1);
    case 3:
      if (!back) {
        rail(11);
        rail(15);
      }
      for (final x in const [1, 7, 13, 19]) {
        _picket(a, x, 8, k);
      }
      if (back) {
        rail(11);
        rail(15);
      } else {
        for (final x in const [2, 8, 14, 20]) {
          a
            ..dot(x, 11, k['0']!)
            ..dot(x, 15, k['0']!);
        }
      }
    case 4:
      // Kalın dikme ve iki kalın kuşak.
      if (!back) {
        rail(10, thick: true);
        rail(15, thick: true);
      }
      _picket(a, 2, 8, k);
      _picket(a, 18, 8, k);
      if (back) {
        rail(10, thick: true);
        rail(15, thick: true);
      }
      _post(a, 9, 5, 6, k);
      a
        ..rect(10, 8, 4, 1, k['0']!)
        ..dot(11, 11, Tone.stone1)
        ..dot(11, 16, Tone.stone1);
    default:
      // Dikmede oyma başlık, ince sarmaşık.
      if (!back) {
        rail(10, thick: true);
        rail(15, thick: true);
      }
      for (final x in const [2, 18]) {
        a.sprite(
            x,
            8,
            const [
              '.32.',
              '3221',
              '3210',
              '.10.',
              '3211',
            ],
            k);
        for (var y = 13; y <= 19; y++) {
          a.sprite(x, y, [y == 19 ? '1000' : '2110'], k);
        }
      }
      if (back) {
        rail(10, thick: true);
        rail(15, thick: true);
      }
      _post(a, 9, 6, 6, k);
      a
        ..sprite(
            9,
            1,
            const [
              '..32..',
              '.3221.',
              '.2210.',
              '..10..',
              '322110',
            ],
            k)
        ..rect(10, 9, 4, 1, k['0']!)
        ..rect(10, 10, 4, 1, k['3']!);
      _vine(a, s);
  }
  _frontSeason(a, level, s);
  return Piece(a);
}

void _vine(Art a, GardenSeason s) {
  // Sap dipten dikmeye dolanır, kuşak boyunca iki yana yürür.
  a
    ..line(13, 19, 10, 15, Tone.leaf1)
    ..line(10, 15, 14, 11, Tone.leaf1)
    ..line(14, 11, 11, 7, Tone.leaf1)
    ..line(9, 16, 4, 15, Tone.leaf1)
    ..line(14, 11, 20, 10, Tone.leaf1);
  if (s == GardenSeason.winter) {
    // Çıplak sap.
    for (var y = 0; y < a.h; y++) {
      for (var x = 0; x < a.w; x++) {
        if (a.at(x, y) == Tone.leaf1) a.dot(x, y, Tone.wood1);
      }
    }
    return;
  }
  final key = switch (s) {
    GardenSeason.autumn => const {'H': Tone.gold1, 'h': Tone.roof3},
    GardenSeason.spring => const {'H': Tone.leaf4, 'h': Tone.leaf3},
    _ => const {'H': Tone.leaf3, 'h': Tone.leaf2},
  };
  for (final (x, y) in const [(3, 14), (9, 17), (13, 10), (19, 9), (10, 6)]) {
    a.sprite(x, y, const ['HH.', 'hhH'], key);
  }
  if (s != GardenSeason.autumn) {
    final petal = s == GardenSeason.spring ? Tone.bloom3 : Tone.bloom2;
    for (final (x, y) in const [(5, 13), (13, 13), (21, 9)]) {
      a
        ..rect(x, y, 2, 2, petal)
        ..dot(x + 1, y + 1, Tone.bloom1);
    }
  }
}

void _frontSeason(Art a, int level, GardenSeason s) {
  switch (s) {
    case GardenSeason.winter:
      switch (level) {
        case 1:
          _cap(a, 2, 9);
          _cap(a, 12, 8);
          _cap(a, 19, 10);
          a
            ..rect(7, 11, 2, 2, Tone.cream)
            ..dot(8, 13, Tone.stone4);
          drift(a, 4, 11, '121');
          drift(a, 17, 12, '12');
        case 2:
          _cap(a, 1, 9);
          _cap(a, 13, 8);
          _cap(a, 20, 9);
          drift(a, 7, 10, '2332');
          drift(a, 5, 11, '11');
          drift(a, 17, 11, '12');
        case 3:
          for (final x in const [1, 7, 13, 19]) {
            _cap(a, x, 8);
          }
          drift(a, 5, 11, '12');
          drift(a, 17, 11, '21');
          drift(a, 22, 11, '11');
          drift(a, 0, 11, '11');
        case 4:
          _cap(a, 2, 8);
          _cap(a, 18, 8);
          drift(a, 9, 5, '23332');
          drift(a, 6, 10, '121');
          drift(a, 15, 10, '121');
          drift(a, 22, 10, '11');
          drift(a, 0, 10, '11');
        default:
          a
            ..sprite(10, 0, const ['.WW.', 'WWWw'],
                const {'W': Tone.cream, 'w': Tone.stone4})
            ..dot(2, 8, Tone.cream)
            ..rect(3, 7, 2, 2, Tone.cream)
            ..rect(19, 7, 2, 2, Tone.cream)
            ..dot(18, 8, Tone.cream);
          drift(a, 9, 6, '22..22');
          drift(a, 6, 10, '121');
          drift(a, 15, 10, '1221');
          drift(a, 22, 10, '11');
          drift(a, 0, 10, '11');
      }
    case GardenSeason.autumn:
      leaf(a, 4, 18);
      leaf(a, 16, 18, red: true);
    case GardenSeason.spring:
      if (level < 5) {
        bloom(a, 4, 17);
        bloom(a, 16, 17, pink: true);
      }
    case GardenSeason.summer:
      break;
  }
}

// ── Yandan ──
//
// Derinliğe giden tırabzan sağda kesintisiz 2 piksellik bir şerittir; kazıklar
// ona 6 piksel arayla takılıdır. Her kazığın yalnız sivri ucu ve üst gövdesi
// görünür, sıradakinin ucu 1 piksel sağa sola oynar: kenar testere dişi olur.
// Yakın uç satır 35'te; sonraki parça 24 satır yukarıda başlar.

/// Ayak satırı.
const _sideBase = 35;

/// Kazığın yandan hâli (4 piksel). [h] görünen boy; [foot] yere basan en
/// öndeki, diğerlerinin alt satırı öndekinin ucuyla arasındaki koyu aralıktır.
/// [lean]: üst yarının sola yatması.
void _slat(Art a, int x, int base, Map<String, Tone> k,
    {int h = 5, bool foot = false, int lean = 0, bool fresh = false}) {
  final top = base - h + 1;
  // Kazıklar arasındaki koyu aralık: ham çitte en koyu tahta, boyalıda gölge.
  final dark = identical(k, _raw) ? Tone.wood0 : Tone.wood2;
  for (var i = 0; i < h; i++) {
    final dx = x - (i < 3 ? lean : 0);
    if (i == h - 1 && !foot) {
      a.rect(dx, top + i, 4, 1, dark);
      continue;
    }
    // Uç ön çitin kazığıyla aynıdır; yeni tahtanın ucu düz kesiktir.
    final row = i == h - 1
        ? '1100'
        : switch (i) {
            0 => fresh ? '3332' : '.3..',
            1 => fresh ? '2110' : '32..',
            2 => fresh ? '2110' : '321.',
            _ => '2110',
          };
    a.sprite(dx, top + i, [row], k);
  }
}

/// Parça uçlarındaki kalın dikme: aydınlık üst yüz, koyu ön yüz. [cap]
/// oymalı başlık.
void _sidePost(Art a, int base, Map<String, Tone> k, {bool cap = false}) {
  // Alçak tutulur: aradaki kazıklar görünmezse çit sütun gibi okunur.
  a.sprite(
      0,
      base - 7,
      const [
        '.3333.',
        '333332',
        '333332',
        '000000',
        '322110',
        '322110',
        '322110',
        '100000',
      ],
      k);
  if (cap) a.sprite(1, base - 9, const ['.32.', '3221', '.10.'], k);
}

Piece _side(int variant, int level, GardenSeason s) {
  final a = Art(6, 36);
  final k = variant == 0 ? _paint : _raw;
  const b = _sideBase;

  // Tırabzan: solu açık, sağı koyu. Ayak izinden (24) uzundur: bahçede 28
  // piksele kadar aralıkla dizilen parçalar arasında ek yeri kalmaz.
  a
    ..rect(4, b - 27, 1, 28, k['2']!)
    ..rect(5, b - 27, 1, 28, k['0']!);

  // Kazıkların sol sütunu ve ayak satırı, uzaktan yakına.
  const spots = [(0, b - 18), (1, b - 12), (0, b - 6), (1, b)];
  switch (level) {
    case 1:
      // Biri dibinden kırık, biri yana yatık. Kırığın dibi durur: büsbütün
      // boş kalırsa motorun gölgesi orada koyu bir kare yapar.
      _slat(a, 0, b - 18, k);
      a.sprite(1, b - 15, const ['3..1', '32.1', '2110'], k);
      _slat(a, 1, b - 6, k, lean: 1);
      _slat(a, 1, b, k, foot: true);
    case 2:
      // Biri yeni tahtadan.
      for (final (x, y) in spots) {
        if (y == b - 12) {
          _slat(a, x, y, _raw, fresh: true);
        } else {
          _slat(a, x, y, k, h: y == b ? 6 : 5, foot: y == b);
        }
      }
    case 3:
      for (final (x, y) in spots) {
        _slat(a, x, y, k, h: y == b ? 6 : 5, foot: y == b);
      }
    default:
      // İki uçta kalın dikme; uzaktaki, sonraki parçanın yakın dikmesiyle
      // aynı yere düşer.
      _sidePost(a, b - 24, k, cap: level == 5);
      for (final (x, y) in spots.take(3)) {
        _slat(a, x, y, k);
      }
      _sidePost(a, b, k, cap: level == 5);
      if (level == 5) _sideVine(a, s);
  }

  switch (s) {
    case GardenSeason.winter:
      void cap(int x, int y) =>
          a.sprite(x, y, const ['.W..', '.WW.'], const {'W': Tone.cream});
      final posts = level >= 4;
      for (final (x, y) in spots) {
        if (level == 1 && y == b - 12) continue;
        if (posts && y == b) continue;
        final h = y == b ? 6 : 5;
        cap(x - (level == 1 && y == b - 6 ? 1 : 0), y - h + 1);
      }
      if (posts) {
        for (final y in const [b - 24, b]) {
          patch(a, 0, y - (level == 5 ? 9 : 7),
              level == 5 ? const ['.WW.', '.WWw'] : const ['.WWWW.', 'WWWWWw']);
        }
      }
    case GardenSeason.autumn:
      leaf(a, 3, b - 1, red: true);
      leaf(a, 0, b - 13);
    case GardenSeason.spring:
      if (level < 5) bloom(a, 3, b - 2);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 3, tall: 0);
}

/// Sarmaşık dikmeden tırabzana tırmanır.
void _sideVine(Art a, GardenSeason s) {
  const b = _sideBase;
  final stem = s == GardenSeason.winter ? Tone.wood1 : Tone.leaf1;
  a
    ..line(4, b - 2, 2, b - 8, stem)
    ..line(2, b - 8, 4, b - 14, stem)
    ..line(4, b - 14, 2, b - 20, stem)
    ..line(2, b - 20, 4, b - 26, stem);
  if (s == GardenSeason.winter) return;
  final key = switch (s) {
    GardenSeason.autumn => const {'H': Tone.gold1, 'h': Tone.roof3},
    GardenSeason.spring => const {'H': Tone.leaf4, 'h': Tone.leaf3},
    _ => const {'H': Tone.leaf3, 'h': Tone.leaf2},
  };
  for (final (x, y) in const [(2, 5), (0, 17)]) {
    a.sprite(x, b - y, const ['HH.', 'hhH'], key);
  }
  if (s != GardenSeason.autumn) {
    final petal = s == GardenSeason.spring ? Tone.bloom3 : Tone.bloom2;
    for (final (x, y) in const [(3, 11)]) {
      a
        ..rect(x, b - y, 2, 2, petal)
        ..dot(x + 1, b - y + 1, Tone.bloom1);
    }
  }
}
