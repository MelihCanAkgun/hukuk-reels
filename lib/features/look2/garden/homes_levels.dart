// Evin beş seviyesi. Hepsinde aynı kırmızı kiremit, krem sıva, tahta kapı ve
// yeşil kepenk; ev hikâye boyunca büyür.

import '../kit.dart';
import 'homes_parts.dart';

/// Seviye 3 (84×62): çatı pencereli ev, yanında ahşap ek.
Art house3(S s) {
  final a = Art(84, 62);
  const ax = 36;
  const roof = Roof(7, 30, 11, 58, 1, 70, seed: 3);

  plaster(a, 4, 31, 62, 24);
  sunPatch(a, 6, 36);
  sunPatch(a, 45, 40, 1);
  peel(a, 56, 32, 1);
  _annex3(a, s);
  foundation(a, 3, 69, 55, 7);

  // Sol pencere yanıyor, sağdakinde dantel perde.
  window(a, 9, 37, lit: true, s: s);
  windowCat(a, 15, 43);
  a.rect(14, 38, 1, 12, Tone.wood2);
  flowerBox(a, 8, 51, 13, s);
  window(a, 50, 37, lit: false, s: s);
  lace(a, 50, 37, 11, 14);

  door(a, ax - 6, 36);
  step(a, ax - 9, 60, 19, s);
  awning(a, 24, 49, 29, s, braces: false);
  a.line(29, 39, 28, 37, Tone.wood1);
  a.line(43, 39, 44, 37, Tone.wood1);
  lantern(a, 24, 42, s);

  roof.paint(a);
  if (s == S.winter) roof.snow(a, cover: .46, icicles: const [8, 61]);
  chimney(a, 46, 0, 9, 12, s);
  a.rect(46, 17, 10, 1, Tone.roof0);
  a.poly(const [(55, 9), (58, 11), (60, 17), (55, 15)], Tone.roof1);
  _dormer3(a, ax, s);

  vine(
      a,
      const [
        (2, 54),
        (1, 50),
        (3, 46),
        (1, 42),
        (2, 38),
        (1, 34),
        (4, 31),
        (9, 31),
      ],
      s);
  woodpile(a, 70, 61, s);
  drift(a, 3, 9, 61, s);
  drift(a, 62, 70, 61, s);
  litter(a, 48, 61, s);
  return a;
}

void _dormer3(Art a, int cx, S s) {
  // Çatıya düşen gölge.
  a.poly(
      [(cx + 8, 18), (cx + 14, 23), (cx + 11, 26), (cx + 8, 26)], Tone.roof1);
  gable(a, cx, 8, 11, 11, wall: 24, s: s);
  window(a, cx - 4, 15,
      w: 9,
      h: 9,
      lit: false,
      s: s,
      shutters: false,
      lintel: false,
      sill: false);
  a.rect(cx - 5, 24, 11, 1, Tone.stone3);
  a.rect(cx - 9, 25, 19, 1, Tone.roof0);
}

/// Sağdaki ahşap ek: dik tahtalar, sundurma çatı.
void _annex3(Art a, S s) {
  a.rect(66, 42, 16, 13, Tone.wood2);
  for (final x in const [70, 74, 78]) {
    a.rect(x, 42, 1, 13, Tone.wood1);
    a.rect(x + 1, 43, 1, 12, Tone.wood3);
  }
  a.rect(81, 42, 1, 13, Tone.wood1);
  a.rect(66, 42, 16, 2, Tone.wood1);
  // Küçük pencere.
  a.rect(69, 44, 9, 8, Tone.wood3);
  a.rect(70, 45, 7, 6, Tone.water0);
  a.rect(73, 45, 1, 6, Tone.wood3);
  a.line(71, 48, 72, 46, Tone.water1);
  a.rect(69, 52, 10, 1, Tone.wood1);
  // Temel eke doğru sürer.
  foundation(a, 66, 83, 55, 7, seed: 5);
  // Sundurma çatısı.
  a.poly(const [(66, 33), (78, 33), (84, 42), (66, 42)], Tone.roof2);
  a.rect(66, 33, 13, 2, Tone.roof1);
  tiles(a, 69, 37, 2);
  tiles(a, 73, 41, 2);
  a.line(78, 33, 83, 40, Tone.roof1);
  a.rect(66, 40, 18, 1, Tone.roof3);
  a.rect(66, 41, 18, 1, Tone.roof1);
  a.rect(66, 42, 17, 1, Tone.roof0);
  if (s == S.winter) {
    a.poly(const [(66, 32), (79, 32), (82, 36), (66, 37)], Tone.cream);
    a.rect(67, 36, 10, 1, Tone.stone4);
    a.rect(77, 35, 5, 1, Tone.stone4);
    a.rect(66, 39, 18, 1, Tone.cream);
    a.rect(76, 40, 8, 1, Tone.stone4);
    icicle(a, 80, 41, 4);
  }
}

/// Seviye 1 (58×48): uzun süre boş kalmış, ama içi yaşanabilir kulübe.
Art house1(S s) {
  final a = Art(58, 48);
  const ax = 33;
  const roof = Roof(6, 20, 10, 47, 2, 55, seed: 1);

  plaster(a, 5, 21, 48, 22);
  sunPatch(a, 8, 25);
  peel(a, 43, 25);
  peel(a, 5, 37);
  peel(a, 20, 22, 2);
  peel(a, 40, 36, 2);
  foundation(a, 4, 54, 43, 5, seed: 7);

  // Tek pencere; sol kepengi alt menteşesinden sarkmış.
  window(a, 14, 28, w: 11, h: 11, lit: true, s: s, shutters: false);
  shutter(a, 25, 28, 11);
  _hanging(a, 7, 30);

  door(a, ax - 6, 22, old: true);
  step(a, ax - 7, 46, 14, s);
  roof.paint(a, rafters: false);
  _damage1(a);
  if (s == S.winter) roof.snow(a, cover: .36, icicles: const [11]);
  _sag(a, 2, 55, roof.top - 1, roof.lip - 3);
  // Saçaktan kaymış, düşmek üzere bir kiremit.
  a.sprite(43, 20, const [
    'd333',
    ' d22',
    '  dd',
  ], const {
    'd': Tone.roof1,
    '2': Tone.roof2,
    '3': Tone.roof3
  });

  // Kısa baca.
  chimney(a, 41, 1, 7, 6, s, pot: false);
  a.rect(41, 12, 8, 1, Tone.roof0);

  _rainBarrel(a, 46, 35, s);
  weeds(a, 1, 47, s);
  weeds(a, 6, 47, s, 1);
  weeds(a, 11, 47, s, 2);
  weeds(a, 22, 47, s);
  weeds(a, 40, 47, s, 1);
  weeds(a, 52, 47, s, 2);
  drift(a, 13, 22, 47, s);
  drift(a, 42, 56, 47, s);
  litter(a, 15, 47, s);
  return a;
}

/// Alt menteşesi kopmuş kepenk: öbür kanatla aynı tahta, yalnız eğrilmiş.
void _hanging(Art a, int x, int y) {
  for (var i = 0; i < 11; i++) {
    final dx = x + (10 - i) * 3 ~/ 8;
    a.rect(dx + 4, y + i + 1, 2, 1, Tone.plaster0);
    a.rect(dx, y + i, 4, 1, i == 10 ? Tone.leaf2 : Tone.leaf3);
    a.dot(dx + 3, y + i, Tone.leaf2);
    if (i == 3 || i == 6) a.rect(dx + 1, y + i, 2, 1, Tone.leaf2);
  }
  a.rect(x + 5, y - 1, 2, 2, Tone.stone1);
  // Kepenk eskiden buradaydı.
  a.rect(x + 2, y - 3, 4, 1, Tone.plaster1);
}

/// Damlalık altında duran yağmur fıçısı (8 × 12).
void _rainBarrel(Art a, int x, int y, S s) {
  a.rect(x, y + 1, 9, 11, Tone.wood2);
  a.rect(x + 1, y, 7, 1, Tone.wood3);
  a.rect(x + 1, y + 1, 7, 1, Tone.water1);
  a.rect(x, y + 2, 2, 9, Tone.wood3);
  a.rect(x + 7, y + 2, 2, 9, Tone.wood1);
  a.rect(x + 4, y + 2, 1, 9, Tone.wood1);
  for (final yy in [y + 3, y + 9]) {
    a.rect(x, yy, 9, 1, Tone.stone1);
    a.rect(x, yy, 3, 1, Tone.stone2);
  }
  a.rect(x + 1, y + 12, 7, 1, Tone.wood1);
  if (s == S.winter) snowCap(a, x, y, 9, thick: false);
}

/// Mahyası yorgun çatı: ortadaki sütunlar bir iki piksel çöker.
void _sag(Art a, int x0, int x1, int top, int bottom) {
  for (var x = x0; x < x1; x++) {
    final k = (x - x0) / (x1 - x0 - 1);
    final d = k > .3 && k < .68 ? (k > .4 && k < .58 ? 2 : 1) : 0;
    if (d == 0) continue;
    for (var y = bottom; y >= top; y--) {
      final t = a.at(x, y - d);
      a.dot(x, y, y - d < top ? Tone.none : t);
    }
  }
}

/// Eski çatının yaraları: düşen kiremit, tahta yama, yosun.
void _damage1(Art a) {
  // Kiremidi dökülmüş yer: alttan latalar görünür.
  a.sprite(29, 10, const [
    '  kkkkk',
    ' kkkkkkkk',
    'wwwwwwwwww',
    'kkkkkkkkk',
    ' wwwwwww',
    '  kkkk',
  ], const {
    'k': Tone.wood0,
    'w': Tone.wood2
  });
  a.rect(30, 9, 6, 1, Tone.roof1);
  // Tahta yama.
  a.rect(11, 10, 11, 6, Tone.wood3);
  a.rect(11, 12, 11, 1, Tone.wood1);
  a.rect(11, 15, 11, 1, Tone.wood1);
  a.rect(11, 10, 11, 1, Tone.wood4);
  a.rect(12, 11, 1, 1, Tone.wood1);
  a.rect(20, 14, 1, 1, Tone.wood1);
  a.rect(22, 11, 1, 5, Tone.roof1);
  // Kaymış kiremitler.
  tiles(a, 24, 17, 1);
  tiles(a, 41, 16, 1);
  // Yosun.
  const moss = {'g': Tone.leaf3, 'G': Tone.leaf2};
  a.sprite(
      4,
      14,
      const [
        '     gg',
        '   ggGGg',
        ' gGGGG gg',
        'gGGg',
      ],
      moss);
  a.sprite(
      37,
      16,
      const [
        '  ggg',
        'ggGGGg',
      ],
      moss);
}

/// Seviye 2 (68×54): çatısı tamam, iki pencereli, bakımlı ev.
Art house2(S s) {
  final a = Art(68, 54);
  const ax = 34;
  const roof = Roof(8, 26, 12, 55, 1, 67, seed: 8);

  plaster(a, 5, 27, 58, 21);
  sunPatch(a, 7, 32);
  sunPatch(a, 44, 33, 2);
  peel(a, 55, 41, 2);
  foundation(a, 4, 64, 48, 6, seed: 2);

  window(a, 11, 32, h: 12, lit: true, s: s);
  flowerBox(a, 10, 46, 13, s);
  window(a, 46, 32, h: 12, lit: false, s: s);
  lace(a, 46, 32, 11, 12);
  flowerBox(a, 45, 46, 13, s);

  door(a, ax - 6, 28);
  step(a, ax - 8, 52, 17, s);

  roof.paint(a);
  if (s == S.winter) roof.snow(a, cover: .42, icicles: const [9, 58]);
  awning(a, ax - 10, ax + 11, 21, s, braces: false);
  a.line(ax - 8, 31, ax - 9, 29, Tone.wood1);
  a.line(ax + 8, 31, ax + 9, 29, Tone.wood1);

  chimney(a, 45, 1, 8, 10, s);
  a.rect(45, 16, 9, 1, Tone.roof0);
  a.poly(const [(53, 10), (56, 12), (57, 17), (53, 15)], Tone.roof1);

  _pot(a, 61, 48, s);
  // Yeni dikilmiş sarmaşık fidesi.
  vine(a, const [(2, 49), (3, 45), (2, 41)], s);
  drift(a, 3, 10, 53, s);
  drift(a, 55, 66, 53, s);
  litter(a, 46, 53, s);
  return a;
}

/// Kapı yanında toprak saksı.
void _pot(Art a, int x, int y, S s) {
  final top = switch (s) {
    S.spring => Tone.bloom2,
    S.summer => Tone.roof3,
    S.autumn => Tone.gold0,
    S.winter => Tone.cream,
  };
  final green = s == S.winter ? Tone.wood2 : Tone.leaf2;
  a.rect(x + 1, y - 2, 3, 2, green);
  a.rect(x, y - 1, 2, 1, green);
  a.rect(x + 1, y - 3, 2, 2, top);
  a.rect(x + 3, y - 2, 2, 1, top);
  a.rect(x, y, 6, 2, Tone.roof3);
  a.rect(x + 4, y, 2, 2, Tone.roof2);
  a.rect(x + 1, y + 2, 4, 3, Tone.roof2);
  a.rect(x + 1, y + 2, 1, 3, Tone.roof3);
  a.rect(x + 4, y + 2, 1, 3, Tone.roof1);
}

/// Seviye 4 (94×68): iki kat, kapının üstünde balkon, çatıda alınlık.
Art house4(S s) {
  final a = Art(94, 68);
  const ax = 38;
  const roof = Roof(5, 24, 14, 66, 2, 77, seed: 5);

  // Üst kat.
  plaster(a, 6, 25, 67, 16);
  sunPatch(a, 9, 30);
  // Kat kirişi.
  a.rect(5, 40, 69, 3, Tone.wood2);
  a.rect(5, 40, 69, 1, Tone.wood3);
  a.rect(5, 42, 69, 1, Tone.wood1);
  // Zemin kat.
  plaster(a, 6, 43, 67, 18, eave: false);
  a.rect(6, 43, 67, 2, Tone.plaster0);
  sunPatch(a, 44, 48, 1);
  peel(a, 66, 44, 1);
  _annex4(a, s);
  foundation(a, 5, 76, 61, 7, seed: 4);

  // Üst kat pencereleri.
  window(a, 13, 30, w: 9, h: 9, lit: false, s: s, sill: false);
  lace(a, 13, 30, 9, 9);
  window(a, 56, 30, w: 9, h: 9, lit: true, s: s, sill: false);
  a.rect(12, 39, 11, 1, Tone.stone3);
  a.rect(55, 39, 11, 1, Tone.stone3);

  // Zemin kat.
  window(a, 13, 46, h: 12, lit: true, s: s, lintel: false);
  windowCat(a, 19, 50);
  flowerBox(a, 12, 59, 13, s);
  window(a, 53, 46, h: 12, lit: false, s: s, lintel: false);
  lace(a, 53, 46, 11, 12);
  flowerBox(a, 52, 59, 13, s);

  door(a, ax - 6, 42);
  step(a, ax - 9, 66, 19, s);
  lantern(a, 26, 46, s);

  roof.paint(a);
  if (s == S.winter) roof.snow(a, cover: .46, icicles: const [8, 70]);
  chimney(a, 57, 0, 11, 11, s);
  a.rect(57, 16, 12, 1, Tone.roof0);
  a.poly(const [(68, 8), (71, 10), (73, 16), (68, 14)], Tone.roof1);

  // Balkonun açıldığı alınlık.
  a.poly(const [(51, 14), (58, 20), (54, 23), (51, 23)], Tone.roof1);
  gable(a, ax, 3, 15, 13, band: 5, wall: 37, s: s);
  _attic(a, ax, 12);
  _balcony(a, ax, s);

  vine(
      a,
      const [
        (3, 59),
        (4, 55),
        (2, 51),
        (4, 47),
        (3, 43),
        (5, 39),
        (3, 35),
        (5, 31),
        (3, 27),
        (7, 25),
      ],
      s);
  woodpile(a, 80, 67, s);
  drift(a, 4, 12, 67, s);
  drift(a, 66, 78, 67, s);
  litter(a, 52, 67, s);
  return a;
}

/// Alınlıktaki küçük yuvarlak pencere (7×7), içeride ışık.
void _attic(Art a, int cx, int y) {
  a.sprite(cx - 3, y, const [
    '  www  ',
    ' wpgkw ',
    'wpggkgw',
    'wkkkkkw',
    'wggkggw',
    ' wgkgw ',
    '  kkk  ',
  ], const {
    'w': Tone.wood3,
    'k': Tone.wood2,
    'g': Tone.glow0,
    'p': Tone.glow1
  });
}

/// Kapının üstünde tahta balkon: camlı kapı, korkuluk, döşeme.
void _balcony(Art a, int cx, S s) {
  // Camlı balkon kapısı.
  a.rect(cx - 6, 21, 13, 17, Tone.wood2);
  a.rect(cx - 6, 21, 12, 1, Tone.wood3);
  a.rect(cx - 5, 23, 11, 15, Tone.wood3);
  for (final x in [cx - 4, cx + 1]) {
    a.rect(x, 24, 4, 13, Tone.water0);
    a.line(x, 28, x + 2, 25, Tone.water1);
  }
  a.rect(cx, 23, 1, 15, Tone.wood1);
  // Döşeme: kapının siperliği de budur.
  a.rect(cx - 13, 38, 27, 2, Tone.wood3);
  a.rect(cx - 13, 38, 27, 1, Tone.wood4);
  a.rect(cx - 13, 40, 27, 1, Tone.wood1);
  for (final x in [cx - 11, cx + 9]) {
    a.rect(x, 41, 2, 3, Tone.wood1);
    a.dot(x + (x < cx ? 2 : -1), 41, Tone.wood1);
  }
  // Korkuluk.
  a.rect(cx - 13, 31, 27, 2, Tone.wood4);
  a.rect(cx - 13, 33, 27, 1, Tone.wood1);
  for (var x = cx - 12; x <= cx + 11; x += 4) {
    a.rect(x, 33, 2, 5, Tone.wood3);
    a.rect(x + 1, 34, 1, 4, Tone.wood2);
  }
  // Korkuluğa asılı saksılar.
  for (final x in [cx - 12, cx + 5]) {
    flowerBox(a, x, 29, 8, s);
  }
  if (s == S.winter) {
    snowCap(a, cx - 6, 20, 13, thick: false);
    a.rect(cx - 5, 30, 11, 2, Tone.cream);
    a.rect(cx - 13, 39, 27, 1, Tone.cream);
    icicle(a, cx + 12, 41, 4);
  }
}

/// 4. seviyenin ek bölümü: üstü kiremitli sundurma, altı tahta.
void _annex4(Art a, S s) {
  a.rect(73, 48, 17, 13, Tone.wood2);
  for (final x in const [77, 81, 85]) {
    a.rect(x, 48, 1, 13, Tone.wood1);
    a.rect(x + 1, 49, 1, 12, Tone.wood3);
  }
  a.rect(89, 48, 1, 13, Tone.wood1);
  a.rect(73, 48, 17, 2, Tone.wood1);
  window(a, 77, 51,
      w: 9, h: 8, lit: true, s: s, shutters: false, lintel: false, sill: false);
  a.rect(76, 59, 11, 1, Tone.wood1);
  foundation(a, 73, 92, 61, 7, seed: 9);
  a.poly(const [(73, 37), (86, 37), (93, 47), (73, 47)], Tone.roof2);
  a.rect(73, 37, 13, 2, Tone.roof1);
  tiles(a, 76, 41, 2);
  tiles(a, 80, 45, 2);
  a.line(86, 37, 92, 46, Tone.roof1);
  a.rect(73, 46, 20, 1, Tone.roof3);
  a.rect(73, 47, 20, 1, Tone.roof1);
  a.rect(73, 48, 19, 1, Tone.roof0);
  if (s == S.winter) {
    a.poly(const [(73, 36), (87, 36), (90, 41), (73, 41)], Tone.cream);
    a.rect(74, 40, 10, 1, Tone.stone4);
    a.rect(85, 39, 5, 2, Tone.stone4);
    a.rect(73, 45, 20, 1, Tone.cream);
    a.rect(84, 46, 9, 1, Tone.stone4);
    icicle(a, 89, 47, 4);
  }
}

/// Seviye 5 (104×74): iki çatı kütlesi, cumba, veranda ve güller.
Art house5(S s) {
  final a = Art(104, 74);
  const ax = 34;
  const roof = Roof(10, 30, 13, 76, 2, 74, seed: 2);

  // Ana gövde.
  plaster(a, 6, 31, 58, 36);
  sunPatch(a, 9, 36);
  _wing5(a, s);
  foundation(a, 4, 99, 67, 7, seed: 1);
  flowerBox(a, 73, 66, 13, s);

  // Üst kat pencereleri.
  window(a, 12, 33, w: 9, h: 9, lit: false, s: s);
  lace(a, 12, 33, 9, 9);
  window(a, 47, 33, w: 9, h: 9, lit: true, s: s);

  roof.paint(a);
  if (s == S.winter) roof.snow(a, cover: .46, icicles: const [7]);
  chimney(a, 44, 1, 10, 12, s);
  a.rect(44, 18, 11, 1, Tone.roof0);
  a.poly(const [(54, 11), (57, 13), (59, 19), (54, 17)], Tone.roof1);
  // Küçük çatı penceresi.
  a.poly(const [(28, 21), (33, 25), (31, 27), (28, 27)], Tone.roof1);
  gable(a, 22, 13, 9, 8, wall: 25, s: s);
  _attic5(a, 22, 19);
  a.rect(15, 26, 15, 1, Tone.roof0);

  // Kanadın çatısı ana çatının önüne biner.
  _wingRoof5(a, s);
  _bay5(a, s);

  // Veranda: döşeme, kapı, pencereler, çatı ve direkler.
  window(a, 12, 55, w: 9, h: 10, lit: true, s: s, lintel: false);
  windowCat(a, 16, 58);
  window(a, 49, 55, w: 9, h: 10, lit: false, s: s, lintel: false);
  lace(a, 49, 55, 9, 10);
  door(a, ax - 6, 48);
  _veranda5(a, ax, s);

  vine(
      a,
      const [
        (2, 68),
        (4, 64),
        (1, 60),
        (3, 56),
        (1, 52),
        (2, 48),
        (4, 44),
        (10, 43),
        (16, 44),
      ],
      s,
      roses: true);
  vine(
      a,
      const [
        (96, 68),
        (97, 64),
        (95, 60),
        (97, 56),
        (95, 52),
        (97, 48),
        (95, 44),
        (97, 40),
      ],
      s);
  drift(a, 3, 12, 73, s);
  drift(a, 90, 102, 73, s);
  litter(a, 86, 73, s);
  return a;
}

/// Sağ kanadın gövdesi.
void _wing5(Art a, S s) {
  plaster(a, 62, 26, 36, 41, eave: false);
  // Kanat ana gövdeden bir adım öndedir.
  a.rect(62, 26, 2, 41, Tone.plaster3);
  a.rect(60, 31, 2, 36, Tone.plaster0);
  // Alt katta ahşap çatkı.
  a.rect(62, 53, 36, 2, Tone.wood2);
  a.rect(62, 53, 36, 1, Tone.wood3);
  peel(a, 88, 58, 1);
  window(a, 74, 56, w: 11, h: 9, lit: true, s: s, lintel: false, sill: false);
  a.rect(73, 65, 13, 1, Tone.stone3);
  lantern(a, 64, 56, s);
}

/// Kanadın cephesi bize bakan çatısı.
void _wingRoof5(Art a, S s) {
  gable(a, 80, 4, 21, 25, band: 9, wall: 36, s: s);
  _attic(a, 80, 20);
  a.rect(75, 27, 11, 1, Tone.stone3);
  if (s == S.winter) a.rect(75, 26, 11, 1, Tone.cream);
}

/// Cumba: üç yüzlü, ışıklı, altında payandalar.
void _bay5(Art a, S s) {
  // Siperliği.
  a.poly(const [(72, 31), (88, 31), (93, 36), (67, 36)], Tone.roof2);
  a.rect(72, 31, 16, 1, Tone.roof3);
  tiles(a, 73, 35, 3);
  a.line(71, 32, 68, 35, Tone.roof3);
  a.line(88, 32, 92, 35, Tone.roof1);
  a.rect(67, 36, 26, 1, Tone.roof3);
  a.rect(67, 37, 26, 1, Tone.roof0);
  // Gövde.
  a.rect(69, 38, 22, 12, Tone.wood3);
  a.rect(69, 38, 22, 1, Tone.wood1);
  a.rect(69, 38, 4, 12, Tone.wood4);
  a.rect(87, 38, 4, 12, Tone.wood2);
  // Yan yüzlerin dar camları, ortada geniş cam.
  a.rect(70, 40, 2, 9, Tone.glow1);
  a.rect(88, 40, 2, 9, Tone.glow0);
  a.rect(74, 39, 12, 10, Tone.glow0);
  a.rect(74, 39, 4, 3, Tone.glow1);
  a.rect(77, 39, 1, 10, Tone.wood2);
  a.rect(82, 39, 1, 10, Tone.wood2);
  a.rect(74, 43, 12, 1, Tone.wood2);
  // Denizlik, çiçekler ve payandalar.
  flowerBox(a, 70, 47, 20, s);
  a.rect(69, 52, 22, 1, Tone.wood1);
  for (final x in const [71, 87]) {
    a.rect(x, 53, 2, 3, Tone.wood1);
  }
  a.dot(73, 53, Tone.wood1);
  a.dot(86, 53, Tone.wood1);
  if (s == S.winter) {
    a.rect(72, 30, 16, 2, Tone.cream);
    a.poly(const [(71, 32), (89, 32), (91, 34), (69, 34)], Tone.cream);
    a.rect(70, 33, 7, 1, Tone.stone4);
    a.rect(84, 33, 7, 1, Tone.stone4);
    a.rect(67, 35, 26, 1, Tone.cream);
    a.rect(84, 36, 9, 1, Tone.stone4);
    icicle(a, 68, 37, 4);
  }
}

/// Alınlıktaki küçük kare pencere.
void _attic5(Art a, int cx, int y) {
  a.sprite(cx - 3, y, const [
    'wwwwwww',
    'wppkggw',
    'wpgkggw',
    'wggkggw',
    'wwwwwww',
    'sssssss',
  ], const {
    'w': Tone.wood3,
    'k': Tone.wood2,
    'g': Tone.glow0,
    'p': Tone.glow1,
    's': Tone.stone3
  });
}

/// Kapının önünü saran veranda: padavra çatı, dört direk, korkuluk, döşeme.
void _veranda5(Art a, int ax, S s) {
  // Döşeme.
  a.rect(5, 70, 60, 2, Tone.wood3);
  a.rect(5, 70, 60, 1, Tone.wood4);
  a.rect(5, 72, 60, 1, Tone.wood1);
  for (var x = 13; x < 62; x += 9) {
    a.rect(x, 71, 1, 1, Tone.wood1);
  }
  step(a, ax - 8, 72, 17, s);
  _porchRoof5(a, s);
  // Direkler.
  for (final x in [6, ax - 10, ax + 8, 61]) {
    a.rect(x, 50, 3, 20, Tone.wood3);
    a.rect(x, 50, 1, 20, Tone.wood4);
    a.rect(x + 2, 50, 1, 20, Tone.wood1);
    a.rect(x - 1, 50, 5, 1, Tone.wood1);
    a.rect(x - 1, 69, 5, 2, Tone.wood2);
  }
  // Payandalar.
  for (final (x, d) in [(9, 1), (ax - 11, -1), (ax + 11, 1), (60, -1)]) {
    a.line(x, 53, x + d * 2, 51, Tone.wood2);
  }
  // Korkuluk: kapının iki yanında.
  for (final (x0, x1) in [(9, ax - 10), (ax + 11, 61)]) {
    a.rect(x0, 65, x1 - x0, 1, Tone.wood4);
    a.rect(x0, 66, x1 - x0, 1, Tone.wood1);
    for (var x = x0 + 2; x < x1 - 2; x += 5) {
      a.rect(x, 66, 2, 4, Tone.wood3);
      a.rect(x + 1, 67, 1, 3, Tone.wood2);
    }
    if (s == S.winter) a.rect(x0, 64, x1 - x0, 1, Tone.cream);
  }
}

/// Verandanın padavra çatısı: kapının tepesini örtmeyecek kadar ince.
void _porchRoof5(Art a, S s) {
  a.poly(const [(8, 43), (62, 43), (67, 48), (3, 48)], Tone.wood2);
  a.rect(8, 43, 54, 1, Tone.wood1);
  for (var x = 11; x < 59; x += 5) {
    a.rect(x, 44, 1, 2, Tone.wood1);
    a.rect(x + 1, 44, 2, 1, Tone.wood3);
  }
  for (var x = 8; x < 62; x += 5) {
    a.rect(x, 46, 1, 2, Tone.wood1);
    a.rect(x + 1, 46, 2, 1, Tone.wood3);
  }
  a.line(7, 44, 3, 47, Tone.wood3);
  a.line(62, 44, 66, 47, Tone.wood1);
  a.rect(3, 48, 64, 1, Tone.wood3);
  a.rect(3, 48, 20, 1, Tone.plaster1);
  a.rect(3, 49, 64, 1, Tone.wood1);
  a.rect(4, 50, 62, 1, Tone.roof0);
  // Kapıya düşen gölge.
  for (var y = 51; y <= 52; y++) {
    for (var x = 9; x < 61; x++) {
      final d = a.at(x, y).darker();
      a.dot(x, y, d == Tone.wood0 ? Tone.roof0 : d);
    }
  }
  if (s != S.winter) return;
  for (var x = 6; x < 64; x++) {
    final d = (x % 11) < 6 ? 1 : 0;
    a.rect(x, 42, 1, 3 + d, Tone.cream);
    a.dot(x, 45 + d, Tone.stone4);
  }
  a.rect(3, 47, 64, 1, Tone.cream);
  a.rect(44, 47, 23, 1, Tone.stone4);
  icicle(a, 63, 49, 4);
}
