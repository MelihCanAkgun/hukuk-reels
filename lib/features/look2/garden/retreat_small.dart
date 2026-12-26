// Küçük yuvalar: güvercinlik (26 × 50) ve sincap yuvası (18 × 34).

import '../kit.dart';
import 'retreat_kit.dart';

/// Ak güvercin (6 × 5), sağa bakar.
const _dove = [
  '...cc.',
  '...ckg',
  'ccccc.',
  '.cccs.',
  '..r...',
];
const _doveKey = {
  'c': Tone.cream,
  's': Tone.stone4,
  'k': Tone.ink,
  'g': Tone.gold0,
  'r': Tone.roof3,
};

/// Kemerli delik: içi karanlık, çevresi gölgeli.
void _hole(Art a, int x, int y) => a.sprite(x, y, const [
      '.dd.',
      'dkkd',
      'dkkd',
      'wwww',
    ], const {
      'd': Tone.plaster0,
      'k': Tone.ink,
      'w': Tone.wood4
    });

/// Sekizgen kat: sol yüz açık, sağ yüz gölgede.
void _tier(Art a, int x, int y, int w, int h) {
  a.rect(x, y, w, h, Tone.plaster2);
  a.rect(x, y, 4, h, Tone.plaster3);
  a.rect(x + w - 4, y, 4, h, Tone.plaster1);
  a.rect(x + 4, y, 1, h, Tone.plaster1);
  a.rect(x + w - 5, y, 1, h, Tone.plaster1);
  a.rect(x, y, w, 1, Tone.plaster0);
}

/// Kat arası saçak ve külah: [rows] tepeden aşağı yarı genişlikler.
void _cone(Art a, int cx, int top, List<int> rows, S s) {
  for (final (i, half) in rows.indexed) {
    final y = top + i;
    a.rect(cx - half, y, half * 2, 1, Tone.roof2);
    a.rect(cx - half, y, half, 1, i % 3 == 2 ? Tone.roof2 : Tone.roof3);
    a.rect(cx + half - 3 > cx ? cx + half - 3 : cx, y, half < 3 ? half : 3, 1,
        Tone.roof1);
    if (i % 3 == 2) {
      for (var x = cx - half + 2; x < cx + half - 1; x += 4) {
        a.dot(x, y, Tone.roof1);
      }
    }
  }
  final last = rows.last, y = top + rows.length;
  a.rect(cx - last, y, last * 2, 1, Tone.roof0);
  if (s == S.winter) {
    for (var i = 0; i < rows.length * 2 ~/ 3 + 1; i++) {
      final half = rows[i];
      a.rect(cx - half, top + i, half * 2, 1, Tone.cream);
      a.dot(cx + half - 1, top + i, Tone.stone4);
    }
    for (var x = cx - last; x < cx + last; x++) {
      if (x % 7 < 4) a.dot(x, y - 1, Tone.cream);
      if (x % 7 == 1) a.dot(x, y, Tone.stone4);
    }
  }
}

Art dovecote(int dir, S s) {
  final a = Art(26, 50);
  final winter = s == S.winter;
  // Dikme, payandalar, taş kaide.
  post(a, 11, 34, 47, kDark, 4);
  for (var k = 0; k < 5; k++) {
    a.rect(6 + k, 34 + k, 1, 2, Tone.wood2);
    a.rect(19 - k, 34 + k, 1, 2, Tone.wood1);
  }
  a.rect(8, 46, 10, 3, Tone.stone3);
  a.rect(8, 46, 9, 1, Tone.stone4);
  a.rect(8, 49, 10, 1, Tone.stone1);
  a.rect(15, 47, 3, 2, Tone.stone2);

  // Alt kat, döşemesi ve üst kat.
  _tier(a, 4, 20, 18, 13);
  a.rect(2, 32, 22, 1, Tone.wood4);
  a.rect(2, 33, 22, 1, Tone.wood2);
  a.rect(3, 34, 20, 1, Tone.wood0);
  _cone(a, 13, 17, const [6, 8, 9, 11], s);
  _tier(a, 8, 12, 10, 6);
  _cone(a, 13, 4, const [1, 2, 3, 4, 5, 6, 7], s);
  // Alem.
  a.rect(12, 1, 2, 3, Tone.wood2);
  a.rect(11, 2, 4, 1, Tone.wood3);
  if (winter) a.rect(11, 0, 4, 2, Tone.cream);

  switch (dir) {
    case 1:
      _hole(a, 6, 23);
      _hole(a, 14, 27);
      _hole(a, 11, 13);
      a.rect(5, 27, 6, 1, Tone.wood2);
      a.sprite(14, 22, _dove, _doveKey, flip: true);
      a.sprite(3, 41 - 14, _dove, _doveKey);
    case 2:
      _hole(a, 7, 24);
      // Temizlik kapağı ve mandalı.
      a.rect(13, 23, 6, 9, Tone.wood3);
      a.rect(13, 23, 6, 1, Tone.wood4);
      a.rect(18, 24, 1, 8, Tone.wood2);
      a.rect(16, 26, 2, 1, Tone.stone1);
      a.sprite(2, 28, _dove, _doveKey);
    default:
      _hole(a, 6, 25);
      _hole(a, 11, 25);
      _hole(a, 16, 25);
      _hole(a, 11, 13);
      a.rect(5, 29, 16, 1, Tone.wood2);
      a.sprite(2, 28, _dove, _doveKey);
      a.sprite(18, 14, _dove, _doveKey, flip: true);
  }
  if (winter) {
    snowRun(a, 2, 31, 7, 31, seed: 1);
    snowRun(a, 19, 31, 23, 31, seed: 2);
    snowRun(a, 8, 45, 17, 45, seed: 3);
  }
  foot(a, 5, 48, s);
  foot(a, 18, 49, s, 1);
  return a;
}

/// Kabarık kuyruklu küçük sincap (9 × 9), sağa bakar.
const _squirrel = [
  '.hhh.....',
  'hhmmm....',
  'hmmdm.h.h',
  'mmd...mm.',
  'mm...mmkm',
  'mmd.mmmmo',
  '.mmdmmcm.',
  '..ddmmcm.',
  '....dd.dd',
];
const _squirrelKey = {
  'h': Tone.roof4,
  'm': Tone.roof3,
  'd': Tone.roof2,
  'k': Tone.ink,
  'c': Tone.plaster2,
  'o': Tone.wood1,
};

const _acorn = ['.k.', 'kkk', 'ggd', '.d.'];
const _acornKey = {'k': Tone.wood1, 'g': Tone.wood4, 'd': Tone.wood2};

Art squirrelHouse(int dir, S s) {
  final a = Art(18, 34);
  final winter = s == S.winter;
  // Kabuklu dikme: bir yanında budak.
  post(a, 7, 22, 33, kDark, 4);
  a.rect(8, 25, 1, 4, Tone.wood1);
  a.rect(9, 29, 1, 3, Tone.wood3);
  a.rect(6, 32, 1, 2, Tone.wood2);
  a.rect(11, 32, 1, 2, Tone.wood1);
  // Oyuk kütükten ev: yatay kütük katları.
  for (var y = 11; y < 21; y++) {
    final course = (y - 11) % 4;
    a.rect(3, y, 12, 1, course == 3 ? Tone.wood1 : Tone.wood3);
    if (course == 0) a.rect(3, y, 12, 1, Tone.wood4);
    a.rect(3, y, 2, 1, course == 3 ? Tone.wood1 : Tone.wood4);
    a.rect(13, y, 2, 1, course == 3 ? Tone.wood0 : Tone.wood2);
  }
  // Konma tahtası.
  a.rect(1, 21, 16, 1, Tone.wood4);
  a.rect(1, 22, 16, 1, Tone.wood1);
  // Kabuk padavra çatı.
  const half = [2, 4, 5, 6, 7, 8, 9];
  for (final (i, h) in half.indexed) {
    final y = 4 + i;
    a.rect(9 - h, y, h * 2, 1, i % 3 == 2 ? Tone.wood0 : Tone.wood2);
    if (i % 3 != 2) a.rect(9 - h, y, h, 1, Tone.wood3);
    a.dot(9 - h, y, Tone.wood4);
  }
  a.rect(0, 11, 18, 1, Tone.wood0);
  // Sincap dikmenin dibinde: çimende rengi ve kuyruğu seçilir.
  switch (dir) {
    case 1:
      // Yandan: delik yanda.
      a.sprite(
          9, 13, const ['.kk.', 'kkkk', 'kkkk', '.kk.'], const {'k': Tone.ink});
      a.sprite(0, 25, _squirrel, _squirrelKey);
      a.sprite(12, 17, _acorn, _acornKey);
    case 2:
      // Arkadan: kapaklı delik, sincap öbür yanda.
      a.rect(6, 13, 6, 6, Tone.wood2);
      a.rect(6, 13, 6, 1, Tone.wood1);
      a.rect(10, 15, 1, 2, Tone.wood4);
      a.sprite(9, 25, _squirrel, _squirrelKey, flip: true);
      a.sprite(2, 17, _acorn, _acornKey);
    default:
      a.sprite(6, 12, const [
        '..kkk..',
        '.kkkkk.',
        'kkkkkkk',
        'kkkkkkk',
        '.kkkkk.',
      ], const {
        'k': Tone.ink
      });
      a.sprite(9, 25, _squirrel, _squirrelKey);
      a.sprite(2, 17, _acorn, _acornKey);
  }
  if (winter) {
    for (var i = 0; i < 5; i++) {
      final h = half[i];
      a.rect(9 - h, 4 + i - 1, h * 2, 1, Tone.cream);
      a.dot(9 + h - 1, 4 + i, Tone.stone4);
    }
    snowRun(a, 1, 20, 5, 20, seed: 1);
    snowRun(a, 14, 20, 16, 20, seed: 2);
  }
  foot(a, 2, 32, s);
  foot(a, 12, 33, s, 1);
  return a;
}
