// Kedi ağacı (28 × 46), beş seviye: kütükten ip sarılı kuleye, oradan köy
// marangozunun oymalı kedi köşküne.

import '../kit.dart';
import 'retreat_kit.dart';

const int _w = 28, _h = 46;

/// İp sarılı direk: sıkı halkalar, solu ışıkta.
void _rope(Art a, int x, int top, int bottom) {
  for (var y = top; y <= bottom; y++) {
    final band = y % 3 == 0;
    a.rect(x, y, 4, 1, band ? Tone.plaster0 : Tone.plaster1);
    a.dot(x, y, band ? Tone.plaster1 : Tone.plaster2);
    a.dot(x + 3, y, band ? Tone.wood2 : Tone.plaster0);
  }
}

/// Basamak tahtası; [cushion] üstüne minder.
void _shelf(Art a, int x, int y, int w, S s, {bool cushion = false}) {
  a.rect(x, y, w, 1, Tone.wood4);
  a.rect(x, y + 1, w, 1, Tone.wood3);
  a.rect(x, y + 2, w, 1, Tone.wood1);
  if (cushion) {
    a.rect(x + 1, y - 2, w - 2, 2, Tone.roof2);
    a.rect(x + 2, y - 3, w - 5, 1, Tone.roof3);
    a.rect(x + 1, y - 2, w - 4, 1, Tone.roof3);
    a.dot(x + 1, y - 1, Tone.roof3);
    a.rect(x + w - 2, y - 2, 1, 2, Tone.roof1);
  }
  if (s == S.winter) {
    snowRun(a, x, y - (cushion ? 3 : 1), x + w - 2, y - (cushion ? 3 : 1),
        seed: x + y);
  }
}

/// Sarkan yumak.
void _yarn(Art a, int x, int y, int len) {
  a.rect(x + 1, y, 1, len, Tone.plaster0);
  a.sprite(x, y + len, const ['.hm', 'hmd', 'md.'],
      const {'h': Tone.water3, 'm': Tone.water2, 'd': Tone.water1});
}

/// Küçük ev kutusu: yuvarlak ağızlı.
void _box(Art a, int x, int y, S s, {bool roof = false}) {
  a.rect(x, y, 11, 9, Tone.wood3);
  a.rect(x, y, 3, 9, Tone.wood4);
  a.rect(x + 9, y, 2, 9, Tone.wood2);
  a.rect(x + 3, y, 1, 9, Tone.wood2);
  a.rect(x, y + 8, 11, 1, Tone.wood1);
  a.sprite(x + 3, y + 2, const [
    '.kkk.',
    'kkkkk',
    'kkkkk',
    'kkkkk',
    '.kkk.',
  ], const {
    'k': Tone.wood0
  });
  if (!roof) return;
  for (var i = 0; i < 5; i++) {
    final half = 2 + i;
    a.rect(x + 5 - half, y - 5 + i, half * 2 + 1, 1,
        i == 4 ? Tone.roof0 : Tone.roof2);
    a.rect(x + 5 - half, y - 5 + i, half, 1, i == 4 ? Tone.roof1 : Tone.roof3);
  }
  a.rect(x + 5, y - 7, 1, 2, Tone.wood2);
  if (s == S.winter) {
    for (var i = 0; i < 3; i++) {
      final half = 2 + i;
      a.rect(x + 5 - half, y - 6 + i, half * 2 + 1, 1, Tone.cream);
      a.dot(x + 5 + half, y - 5 + i, Tone.stone4);
    }
  }
}

Art catTree(int dir, int level, S s) {
  final a = Art(_w, _h);
  // Yan ve arka yüzlerde basamaklar öbür yana geçer.
  final flip = dir != 0;
  int fx(int x, int w) => flip ? _w - x - w : x;
  switch (level) {
    case 1:
      // Kütük, üstüne çakılmış eğri tahta ve yamalı bez.
      a.rect(9, 36, 10, 9, Tone.wood2);
      a.rect(9, 36, 2, 9, Tone.wood3);
      a.rect(17, 36, 2, 9, Tone.wood1);
      a.rect(12, 38, 1, 5, Tone.wood1);
      a.rect(15, 39, 1, 4, Tone.wood1);
      a.rect(8, 44, 2, 2, Tone.wood2);
      a.rect(18, 44, 2, 2, Tone.wood1);
      post(a, fx(12, 3), 28, 36, kWorn, 3);
      a.rect(fx(6, 16), 27, 16, 1, Tone.earth3);
      a.rect(fx(6, 16), 28, 9, 2, Tone.earth2);
      a.rect(fx(15, 7), 29, 7, 2, Tone.earth1);
      a.sprite(fx(8, 12), 24, const [
        '..hhhhm.....',
        '.hhmmmmmmm..',
        'hmmmppmmmmmd',
        '.ddmppmmddd.',
      ], const {
        'h': Tone.roof3,
        'm': Tone.roof2,
        'd': Tone.roof1,
        'p': Tone.plaster1
      });
      if (s == S.winter) {
        a.sprite(fx(9, 10), 23, const ['..cccc....', 'ccccccccs.'],
            const {'c': Tone.cream, 's': Tone.stone4});
      }
    case 2:
      a.rect(6, 43, 16, 3, Tone.wood2);
      a.rect(6, 43, 16, 1, Tone.wood4);
      a.rect(6, 45, 16, 1, Tone.wood1);
      _rope(a, 12, 23, 42);
      _shelf(a, fx(6, 15), 22, 15, s, cushion: true);
      _yarn(a, fx(17, 3), 25, 7);
    case 3:
      a.rect(3, 43, 22, 3, Tone.wood2);
      a.rect(3, 43, 22, 1, Tone.wood4);
      a.rect(3, 45, 22, 1, Tone.wood1);
      _rope(a, fx(17, 4), 17, 42);
      _box(a, fx(4, 11), 34, s);
      _shelf(a, fx(4, 11), 31, 11, s);
      _shelf(a, fx(12, 13), 16, 13, s, cushion: true);
      _yarn(a, fx(12, 3), 19, 6);
    case 4:
      a.rect(2, 43, 24, 3, Tone.wood2);
      a.rect(2, 43, 24, 1, Tone.wood4);
      a.rect(2, 45, 24, 1, Tone.wood1);
      _rope(a, fx(18, 4), 12, 42);
      _rope(a, fx(6, 4), 25, 42);
      _shelf(a, fx(2, 12), 24, 12, s, cushion: true);
      _shelf(a, fx(13, 13), 11, 13, s, cushion: true);
      // Alt raftan yere inen eğik rampa.
      for (var k = 0; k < 12; k++) {
        a.rect(fx(10 + k, 2), 31 + k, 2, 2, Tone.wood3);
        if (k % 3 == 0) a.rect(fx(10 + k, 2), 31 + k, 2, 1, Tone.wood4);
      }
      _shelf(a, fx(6, 8), 30, 8, s);
      _yarn(a, fx(14, 3), 14, 6);
    default:
      a.rect(1, 43, 26, 3, Tone.wood2);
      a.rect(1, 43, 26, 1, Tone.wood4);
      a.rect(1, 45, 26, 1, Tone.wood1);
      for (var x = 4; x < 24; x += 5) {
        a.rect(fx(x, 1), 44, 1, 1, Tone.wood1);
      }
      _rope(a, fx(19, 4), 18, 42);
      _rope(a, fx(5, 4), 24, 34);
      _box(a, fx(2, 11), 34, s);
      _shelf(a, fx(2, 12), 23, 12, s, cushion: true);
      _shelf(a, fx(14, 13), 29, 13, s);
      // Tepede kiremit çatılı köşk.
      _shelf(a, fx(12, 15), 17, 15, s);
      _box(a, fx(14, 11), 8, s, roof: true);
      // Oyma dirsekler ve yumak.
      for (var k = 0; k < 4; k++) {
        a.rect(fx(15 - k, 1), 21 + k - 1, 1, 2, Tone.wood3);
      }
      _yarn(a, fx(12, 3), 26, 7);
  }
  if (dir == 2 && level >= 3) {
    // Arkadan bakınca ev kutusunun ağzı görünmez: ek yeri ve çiviler.
    for (var y = 0; y < _h; y++) {
      for (var x = 0; x < _w; x++) {
        if (a.at(x, y) == Tone.wood0 && a.at(x, y - 1) != Tone.none) {
          a.dot(x, y, x % 4 == 0 ? Tone.wood2 : Tone.wood3);
        }
      }
    }
  }
  foot(a, fx(1, 3), _h - 1, s);
  foot(a, fx(23, 3), _h - 1, s, 1);
  return a;
}
