// Taş fırın: kubbeli gövde, kemerli ağız, baca, odun ve ekmek küreği.
// 1 kil sıvalı yamalı ocak, 2 badanalı, 3 tuğla kubbe ve taş kemer, 4 raflı,
// 5 kiremit sundurmalı usta fırını.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'homes_parts.dart' show Roof, chimney, foundation;
import 'works_kit.dart';

const int _w = 36, _h = 40;
const double _cx = 18;

/// Ağzın yeri, seviyeye göre: (taban satırı, yarım en, boy). Hareket de bunu
/// kullanır.
const kOvenMouth = [
  (31, 4.0, 7),
  (31, 4.5, 8),
  (28, 4.5, 8),
  (28, 5.0, 9),
  (28, 5.0, 9),
];

/// Bacanın ağzı (duman buradan çıkar): yön 0, 1, 2.
const kOvenSmoke = [
  [(22, 14), (23, 9), (23, 4), (23, 2), (23, 1)],
  [(12, 14), (12, 9), (12, 4), (12, 2), (12, 1)],
  [(13, 14), (13, 9), (13, 4), (13, 2), (13, 1)],
];

/// Yandan görünen ağzın dibi (alev dili buradan taşar).
const kOvenSideMouth = [(29, 31), (30, 31), (31, 28), (31, 28), (31, 28)];

const _clay = [Tone.earth0, Tone.earth1, Tone.earth2, Tone.earth3];
const _wash = [Tone.plaster0, Tone.plaster1, Tone.plaster2, Tone.plaster3];
const _brick = [Tone.roof0, Tone.roof1, Tone.roof2, Tone.roof3, Tone.roof4];

Piece ovenPiece(int dir, int level, GardenSeason s) {
  final a = Art(_w, _h);
  final lv = level.clamp(1, 5);
  final winter = winterIn(s);
  switch (dir) {
    case 1:
      _side(a, lv, s);
    case 2:
      _back(a, lv, s);
    default:
      _front(a, lv, s);
  }
  if (winter) {
    snowPile(a, 0, _h - 1, 9);
    snowPile(a, 26, _h - 1, 10);
  } else if (lv < 3) {
    tufts(a, 3, _h - 1, s);
    tufts(a, 29, _h - 1, s);
  }
  return Piece(a, ax: 18, ay: _h - 1, tall: tallOf(a));
}

/// Kubbe ve malzemesi: (yarıçaplar, taban satırı).
({double rx, double ry, int base}) _shape(int lv) => switch (lv) {
      1 => (rx: 9.5, ry: 14, base: 31),
      2 => (rx: 10.5, ry: 16, base: 31),
      3 => (rx: 11.5, ry: 17, base: 28),
      4 => (rx: 12, ry: 18, base: 28),
      _ => (rx: 11.5, ry: 16, base: 28),
    };

void _body(Art a, int lv, double cx, double rx, GardenSeason s) {
  final g = _shape(lv);
  switch (lv) {
    case 1:
      dome(a, cx, g.base, rx, g.ry, _clay);
      // Çatlak ve sonradan sürülmüş yama.
      final x = cx.round();
      a
        ..line(x + 3, g.base - 12, x + 5, g.base - 9, Tone.earth0)
        ..line(x + 5, g.base - 9, x + 4, g.base - 6, Tone.earth0)
        ..sprite(x - 8, g.base - 9, const [
          '.PPP',
          'PPPpm',
          'Pppm',
          '.pm',
        ], const {
          'P': Tone.plaster1,
          'p': Tone.plaster0,
          'm': Tone.earth0,
        });
    case 2:
      dome(a, cx, g.base, rx, g.ry, _wash);
      // Badanası dökülen yerden tuğla görünür.
      final x = cx.round();
      a.sprite(x + 3, g.base - 8, const [
        '.rrr',
        'rRrRr',
        'rrrrr',
        '.rRm',
      ], const {
        'r': Tone.roof2,
        'R': Tone.roof3,
        'm': Tone.plaster0,
      });
      a.sprite(x - 7, g.base - 13, const [
        'mm..',
        '.mmm',
        '...m',
      ], const {
        'm': Tone.plaster0,
      });
    case 3:
    case 4:
      dome(a, cx, g.base, rx, g.ry, _brick);
      courses(a, cx, g.base, rx, g.ry,
          const {Tone.roof1, Tone.roof2, Tone.roof3, Tone.roof4});
      // Güneş alan yanda tek tek açık tuğlalar; kubbe plastik parlamaz.
      final x = cx.round();
      for (final (dx, dy) in const [(-8, 11), (-5, 15), (-3, 7), (-9, 5)]) {
        final at = a.at(x + dx, g.base - dy);
        if (at == Tone.roof3 || at == Tone.roof2) {
          a.rect(x + dx, g.base - dy, 3, 2, Tone.roof4);
        }
      }
    default:
      dome(a, cx, g.base, rx, g.ry, _wash);
      // Dipte tuğla kuşak.
      for (var y = g.base - 3; y < g.base; y++) {
        for (var x = 0; x < a.w; x++) {
          final t = a.at(x, y);
          if (t == Tone.none) continue;
          a.dot(
              x,
              y,
              switch (t) {
                Tone.plaster3 => Tone.roof3,
                Tone.plaster2 => Tone.roof2,
                Tone.plaster1 => Tone.roof1,
                _ => Tone.roof0,
              });
          if ((x + (y == g.base - 2 ? 3 : 0)) % 6 == 0) {
            a.dot(x, y, Tone.plaster0);
          }
        }
      }
  }
}

/// Kubbenin tepesine oturan kar.
void _domeSnow(Art a, int lv, double cx, double rx) {
  final g = _shape(lv);
  cover(a, (cx - rx).round() + 2, (cx + rx).round() - 2,
      deep: 3, maxY: g.base - g.ry ~/ 2);
}

/// Taş kaide: 3 ve üstünde sekili ve odun gözlü.
void _plinth(Art a, int lv, GardenSeason s, {bool niche = false}) {
  final winter = winterIn(s);
  if (lv < 3) {
    final (x0, x1) = lv == 1 ? (8, 28) : (6, 30);
    foundation(a, x0, x1, 31, 9, seed: lv);
    a.rect(x0, 31, x1 - x0, 1, Tone.stone4);
    if (lv == 1) {
      // Gevşemiş taşlar: köşesi düşük.
      a
        ..rect(x0, 31, 2, 2, Tone.none)
        ..rect(x1 - 1, 31, 1, 1, Tone.none);
    }
    if (winter) a.rect(x0 + 1, 31, 4, 1, Tone.cream);
    return;
  }
  foundation(a, 5, 31, 30, 10, seed: lv);
  ledge(a, 4, 28, 28, snow: winter);
  if (!niche) return;
  // Kaidedeki gözde kesilmiş odunlar.
  for (var y = 32; y < 39; y++) {
    for (var x = 11; x < 26; x++) {
      if (inArch(x, y, _cx, 39, 6.5, 7)) a.dot(x, y, Tone.wood0);
    }
  }
  logs(a, 12, 39, 3, 2);
}

/// Ağız: karanlık içi, dibinde kor.
void _mouth(Art a, int lv) {
  final (base, half, h) = kOvenMouth[lv - 1];
  switch (lv) {
    case 1:
      // Kemer yerine ağarmış bir ahşap lento.
      for (var y = base - h; y < base; y++) {
        for (var x = 0; x < a.w; x++) {
          if (inArch(x, y, _cx, base, half, h)) a.dot(x, y, Tone.wood0);
        }
      }
      a
        ..rect(12, base - h - 1, 12, 2, Tone.wood2)
        ..rect(12, base - h - 1, 11, 1, Tone.wood3)
        ..rect(13, base - h + 1, 1, h - 1, Tone.earth3)
        ..rect(22, base - h + 1, 1, h - 1, Tone.earth1);
    case 2:
      arch(a, _cx, base, half, h, 2,
          light: Tone.roof3, mid: Tone.roof2, joint: Tone.roof1);
    default:
      arch(a, _cx, base, half, h, 2, keystone: lv >= 4);
  }
  for (var y = base - h; y < base; y++) {
    for (var x = 0; x < a.w; x++) {
      if (inArch(x, y, _cx, base, half, h)) a.dot(x, y, Tone.wood0);
    }
  }
  // Kemerin iç yüzü ve közler.
  a
    ..rect(16, base - h + 1, 4, 1, Tone.roof0)
    ..rect(15, base - 1, 3, 1, Tone.roof2)
    ..rect(18, base - 1, 2, 1, Tone.gold0)
    ..rect(20, base - 1, 2, 1, Tone.roof1);
}

/// Baca; ([x]) küpün sol kenarı. Kubbenin arkasında kalsın diye önce çizilir.
void _chimney(Art a, int lv, int x, GardenSeason s) {
  final winter = winterIn(s);
  if (lv == 1) {
    // Eğri kil künk.
    a
      ..rect(x + 2, 15, 4, 8, Tone.earth1)
      ..rect(x + 2, 15, 1, 8, Tone.earth2)
      ..rect(x + 5, 15, 1, 8, Tone.earth0)
      ..rect(x + 1, 14, 5, 2, Tone.earth2)
      ..rect(x + 1, 14, 2, 1, Tone.earth3)
      ..rect(x + 5, 15, 1, 1, Tone.earth0);
    if (winter) a.rect(x + 1, 13, 5, 1, Tone.cream);
    return;
  }
  final top = const [0, 9, 4, 2, 1][lv - 1];
  chimney(a, x, top, 7, 22 - top, s, pot: lv >= 3);
}

/// Ekmek küreği: yassı ağız yukarıda, sapı yere dayalı.
void _peel(Art a, int x, int top) {
  a
    ..sprite(x - 2, top, const [
      '.hhh.',
      'hHHHm',
      'hHHHm',
      'hHHHm',
      'hHHHm',
      '.mmm.',
    ], const {
      'h': Tone.wood4,
      'H': Tone.wood3,
      'm': Tone.wood2,
    })
    ..rect(x, top + 6, 1, _h - top - 6, Tone.wood3)
    ..rect(x + 1, top + 6, 1, _h - top - 6, Tone.wood1);
}

/// 5. seviyenin kiremit sundurması: iki dikme, alçak çatı.
void _canopy(Art a, GardenSeason s) {
  post(a, 2, 9, _h - 9);
  post(a, 32, 9, _h - 9, dark: true);
  final roof = Roof(2, 12, 6, 30, 1, 35, seed: 3);
  roof.paint(a, rafters: false);
  if (winterIn(s)) roof.snow(a, cover: .7);
  // Destekler.
  a
    ..line(4, 15, 7, 12, Tone.wood2)
    ..line(31, 15, 28, 12, Tone.wood1);
}

/// Sundurmadan sarkan kurutulmuş otlar.
void _herbs(Art a, int x, GardenSeason s) {
  a.sprite(x, 12, const [
    '.w.',
    'www',
    'hlh',
    'lll',
    '.l.',
  ], {
    'w': Tone.wood2,
    'h': s == GardenSeason.winter ? Tone.wood3 : Tone.leaf3,
    'l': s == GardenSeason.winter ? Tone.wood2 : Tone.leaf2,
  });
}

void _front(Art a, int lv, GardenSeason s) {
  final winter = winterIn(s);
  final g = _shape(lv);
  if (lv == 5) _canopy(a, s);
  _chimney(a, lv, lv == 1 ? 19 : 20, s);
  _body(a, lv, _cx, g.rx, s);
  if (winter && lv < 5) _domeSnow(a, lv, _cx, g.rx);
  _plinth(a, lv, s, niche: lv >= 3);
  _mouth(a, lv);
  switch (lv) {
    case 1:
      // Kaideye dayalı çalı çırpı.
      a
        ..line(1, 39, 7, 31, Tone.wood2)
        ..line(3, 39, 8, 33, Tone.wood3)
        ..line(5, 39, 9, 30, Tone.wood1)
        ..line(2, 36, 4, 34, Tone.wood2);
    case 2:
      logs(a, 0, 39, 2, 2, winter: winter);
      _peel(a, 31, 17);
    case 3:
      _peel(a, 33, 13);
      loaf(a, 5, 27);
    case 4:
      // Yan rafta iki sıra somun.
      a
        ..rect(28, 18, 7, 1, Tone.wood4)
        ..rect(28, 19, 7, 1, Tone.wood1)
        ..rect(33, 13, 2, 15, Tone.wood2)
        ..line(29, 20, 32, 23, Tone.wood2);
      loaf(a, 28, 17);
      loaf(a, 29, 27);
      _peel(a, 3, 12);
      loaf(a, 6, 27);
    default:
      loaf(a, 5, 27);
      loaf(a, 26, 27);
      _herbs(a, 5, s);
      _herbs(a, 28, s);
  }
}

void _side(Art a, int lv, GardenSeason s) {
  final winter = winterIn(s);
  final g = _shape(lv);
  final rx = g.rx - 1;
  if (lv == 5) _canopy(a, s);
  // Yandan bakınca ağız sağda, baca solda (fırının arkasında).
  _chimney(a, lv, lv == 1 ? 9 : 9, s);
  _body(a, lv, _cx, rx, s);
  if (winter && lv < 5) _domeSnow(a, lv, _cx, rx);
  _plinth(a, lv, s);
  // Öne taşan ağız: başı yuvarlak bir kemer kesiti, ucunda karanlık yarık.
  final (base, _, h) = kOvenMouth[lv - 1];
  final x = (_cx + rx).round() - 3;
  final (light, mid, dark) = switch (lv) {
    1 => (Tone.wood3, Tone.wood2, Tone.wood1),
    2 => (Tone.roof3, Tone.roof2, Tone.roof1),
    _ => (Tone.stone4, Tone.stone3, Tone.stone1),
  };
  final top = base - h - 2;
  a
    ..rect(x + 1, top, 3, 1, light)
    ..rect(x, top + 1, 5, 1, light)
    ..rect(x, top + 2, 6, base - top - 2, mid)
    ..rect(x, top + 2, 2, base - top - 2, light)
    ..rect(x + 4, top + 3, 2, base - top - 3, Tone.wood0)
    ..rect(x + 4, base - 2, 2, 2, Tone.roof1)
    ..rect(x + 2, top + 2, 2, 1, dark)
    ..rect(x, base - 4, 4, 1, dark);
  // Arkaya dayalı odunlar.
  if (lv >= 2) {
    logs(a, 0, 39, 2, lv >= 4 ? 3 : 2, winter: winter);
  } else {
    a
      ..line(1, 39, 8, 30, Tone.wood2)
      ..line(3, 39, 9, 33, Tone.wood3);
  }
  if (lv >= 2) _peel(a, 33, const [0, 18, 15, 13, 13][lv - 1]);
  if (lv >= 4) loaf(a, 24, 27);
}

void _back(Art a, int lv, GardenSeason s) {
  final winter = winterIn(s);
  final g = _shape(lv);
  if (lv == 5) _canopy(a, s);
  _chimney(a, lv, lv == 1 ? 9 : 10, s);
  _body(a, lv, _cx, g.rx, s);
  if (winter && lv < 5) _domeSnow(a, lv, _cx, g.rx);
  _plinth(a, lv, s);
  // Arka duvara istiflenmiş odun.
  final cols = const [2, 3, 4, 5, 5][lv - 1];
  final rows = lv >= 4 ? 3 : 2;
  logs(a, 18 - cols * 2, 39, cols, rows, winter: winter);
  if (lv >= 4) _peel(a, 31, 17);
  if (lv == 5) _herbs(a, 28, s);
}
