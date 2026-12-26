// Yeni görünümde gelip gidenler: kamyon, tüccarın arabası ve tezgâhı, elde
// taşınanlar. Anahtarlar `garden_farm_life.dart` resim tablosunundur.
//
// Tuval, kare dizilimi, tekerlek merkezleri, yere basan satır ve elde tutulan
// yer ilk çizimle aynıdır; oyun resimleri aynı sayılarla yerine koyar.

import 'dart:math' as math;

import '../../garden/garden_time.dart';
import '../kit.dart';

/// [w] × [h] ilk çizimin ölçüsüdür ve aynen korunur; null: ilk çizim kalır.
Art? carryArt(String key, int w, int h, GardenSeason s) {
  final winter = s == GardenSeason.winter;
  if (key.startsWith('u:')) return _umbrella(Art(w, h), key.substring(2));
  return switch (key) {
    'truck1' => _truckSheet(Art(w, h), true, winter),
    'truck0' => _truckSheet(Art(w, h), false, winter),
    'cart' => _cartSheet(Art(w, h), winter),
    'stall' => _stallBase(Art(w, h), winter),
    'awn0' => _stallTop(Art(w, h), 0, s),
    'awn1' => _stallTop(Art(w, h), 1, s),
    'awn2' => _stallTop(Art(w, h), 2, s),
    'env' => _envelope(Art(w, h), winter),
    'basket' => _basket(Art(w, h), winter),
    'crate' => _crate(Art(w, h), winter),
    'bag' => _bag(Art(w, h)),
    'churn' => _churn(Art(w, h)),
    'lantern' => _lantern(Art(w, h)),
    _ => null,
  };
}

// ── Ortak ──

/// Harfler: boya A açık, B orta, C koyu, D en koyu; tahta H, o, n, m; çuval P,
/// Q, q; kiremit kırmızısı L, r; metal S, s, d; lastik t; kar c, k.
const _key = <String, Tone>{
  'A': Tone.water3,
  'B': Tone.water2,
  'C': Tone.water1,
  'D': Tone.water0,
  'G': Tone.water0,
  'g': Tone.water3,
  'H': Tone.wood4,
  'o': Tone.wood3,
  'n': Tone.wood2,
  'm': Tone.wood1,
  'M': Tone.wood0,
  'P': Tone.plaster3,
  'Q': Tone.plaster2,
  'q': Tone.plaster1,
  'R': Tone.roof4,
  'L': Tone.roof3,
  'r': Tone.roof2,
  'S': Tone.stone4,
  's': Tone.stone3,
  'd': Tone.stone1,
  't': Tone.stone0,
  'u': Tone.stone2,
  'y': Tone.glow1,
  'Y': Tone.glow0,
  'E': Tone.gold1,
  'e': Tone.gold0,
  'V': Tone.leaf4,
  'v': Tone.leaf3,
  'w': Tone.leaf2,
  'c': Tone.cream,
  'k': Tone.plaster3,
};

/// Kar: [y] satırında [x]'ten [n] piksel, altında daha kısa gölgesi.
void _snow(Art a, int x, int y, int n) {
  a.rect(x, y, n, 1, Tone.cream);
  if (n > 4) a.rect(x + 2, y + 1, n - 4, 1, Tone.plaster3);
}

// ── Kamyonet ──

/// Kareler yan yana: ön, arka, sağa, sola.
Art _truckSheet(Art out, bool loaded, bool winter) {
  final w = out.w ~/ 4;
  final side = _truckSide(Art(w, out.h), loaded, winter);
  out
    ..blit(_truckFront(Art(w, out.h), loaded, winter), 0, 0)
    ..blit(_truckBack(Art(w, out.h), loaded, winter), w, 0)
    ..blit(side, 2 * w, 0)
    ..blit(side, 3 * w, 0, flip: true);
  return out;
}

/// Tahta sandık, 5×4.
void _box(Art a, int x, int y, {bool winter = false}) {
  a.sprite(
      x,
      y,
      const [
        'HHHHH',
        'oomoo',
        'oomoo',
        'nnnnn',
      ],
      _key);
  if (winter) a.rect(x, y, 4, 1, Tone.cream);
}

/// Ağzı bağlı çuval, 5×6.
void _sack(Art a, int x, int y, {bool winter = false}) {
  a.sprite(
      x,
      y,
      const [
        '.PP..',
        '.rr..',
        'PPPQ.',
        'PPQQq',
        'PQQQq',
        'QQqqq',
      ],
      _key);
  if (winter) a.rect(x + 1, y, 2, 1, Tone.cream);
}

/// Domates ve yeşillik yığını, 6×3.
void _greens(Art a, int x, int y, {bool winter = false}) {
  a.sprite(
      x,
      y,
      const [
        '.VV.LL',
        'VVvLLr',
        'vvwvrr',
      ],
      _key);
  if (winter) a.rect(x + 1, y, 2, 1, Tone.cream);
}

/// Yandan teker, 7×7; merkezi ([cx], [cy]).
void _tyre(Art a, int cx, int cy) {
  a.sprite(
      cx - 3,
      cy - 3,
      const [
        '..ttt..',
        '.ttttt.',
        'ttsSstt',
        'ttSSstt',
        'ttsssdt',
        '.ttttt.',
        '..ttt..',
      ],
      _key);
}

Art _truckSide(Art a, bool loaded, bool winter) {
  if (loaded) {
    _box(a, 3, 6, winter: winter);
    _sack(a, 8, 4, winter: winter);
    _greens(a, 11, 7, winter: winter);
  }
  // Ahşap kasa: üç tahta, üç dikme, ortada boyalı kalp.
  a
    ..rect(2, 10, 15, 8, Tone.wood3)
    ..rect(2, 10, 15, 1, Tone.wood4)
    ..rect(2, 13, 15, 1, Tone.wood2)
    ..rect(2, 17, 15, 1, Tone.wood1);
  for (final x in const [2, 9, 16]) {
    a.rect(x, 10, 1, 8, Tone.wood2);
  }
  a.sprite(
      10,
      11,
      const [
        'LL.LL',
        'LLLLL',
        '.LLr.',
        '..r..',
      ],
      _key);
  // Kabin, eğik ön cam ve kaput.
  a.sprite(
      17,
      4,
      const [
        '.AAAAA.....',
        'AAAAAAB....',
        'BDDDDDB....',
        'BDggGGBC...',
        'BDgGGGDB...',
        'BDGGGGGB...',
        'AAAAAAAB...',
        'BBCBBBBBAA.',
        'BBCBBBBBBBB',
        'BBCBSSBBBBB',
        'BBCBBBBBBBB',
        'BBCBBBBBBBB',
        'BBCCCCCCCCC',
        'CCCCCCCCCCC',
      ],
      _key);
  // Eski boyanın dökülen yeri.
  a.rect(21, 12, 3, 1, Tone.wood3);
  a.rect(22, 13, 2, 1, Tone.wood3);
  // Basamak ve şasi.
  a
    ..rect(10, 18, 9, 1, Tone.stone1)
    ..rect(10, 19, 8, 1, Tone.stone0);
  _tyre(a, 6, 19);
  _tyre(a, 22, 19);
  // Yuvarlak çamurluklar.
  a.sprite(
      2,
      15,
      const [
        '..AAAAA..',
        '.AC...CC.',
        'BC.....CC',
      ],
      _key);
  a.sprite(
      18,
      14,
      const [
        '..AAAAA..',
        '.ABBBBBC.',
        'AC.....CC',
        'C.......C',
      ],
      _key);
  // Far ve tampon.
  a
    ..rect(27, 12, 2, 2, Tone.glow1)
    ..rect(27, 14, 2, 1, Tone.glow0)
    ..rect(26, 18, 3, 1, Tone.stone4)
    ..rect(26, 19, 3, 1, Tone.stone1);
  if (winter) {
    _snow(a, 18, 4, 5);
    a.rect(2, 10, 6, 1, Tone.cream);
    a.rect(20, 14, 5, 1, Tone.cream);
    a.rect(25, 11, 2, 1, Tone.cream);
  }
  return a;
}

/// Önden ve arkadan tekerlerin görünen alt kısmı.
void _tyreEnds(Art a) {
  for (final x in const [7, 19]) {
    a.sprite(
        x,
        18,
        const [
          'tttt',
          'tttt',
          'tdtt',
          'tdtt',
          '.tt.',
        ],
        _key);
  }
  a.rect(11, 19, 8, 1, Tone.stone0);
}

Art _truckFront(Art a, bool loaded, bool winter) {
  if (loaded) {
    // Kasadaki yük kabinin ardından görünür.
    _box(a, 9, 2, winter: winter);
    _sack(a, 14, 1, winter: winter);
    _greens(a, 16, 3, winter: winter);
  }
  _tyreEnds(a);
  a.sprite(
      7,
      4,
      const [
        '....AAAAAAAA....',
        '..AAAAAAAAAAAB..',
        '..ABDDDDDDDDBC..',
        '..ABDggGGGGDBC..',
        '..ABDgGGGGGDBC..',
        '.sABDGGGGGGDBCs.',
        '.sABBBBBBBBBBCs.',
        '..AAAAAAAAAAAB..',
        '.AAACAAAAAACAAB.',
        'AyyBCsSSSSsCByyC',
        'AYYBCddddddCBYYC',
        'ABBBCsSSSSsCBBBC',
        'ABBCCddddddCCBBC',
        'SSSSSSSSSSSSSSSS',
        '.uuuuuuuuuuuuuu.',
      ],
      _key);
  // Dökülen boya.
  a.rect(9, 15, 2, 1, Tone.wood3);
  if (winter) {
    _snow(a, 11, 4, 8);
    a.rect(8, 12, 3, 1, Tone.cream);
    a.rect(19, 12, 3, 1, Tone.cream);
  }
  return a;
}

Art _truckBack(Art a, bool loaded, bool winter) {
  _tyreEnds(a);
  a.sprite(
      7,
      4,
      const [
        '....AAAAAAAA....',
        '..AAAAAAAAAAAB..',
        '..ABDDDDDDDDBC..',
        '..ABDgGGGGGDBC..',
        '..ABDDDDDDDDBC..',
        '..ABBBBBBBBBBC..',
        '.HHHHHHHHHHHHHH.',
        '.noooLLoLLoooon.',
        '.noooLLLLLoooon.',
        '.nnnnnLLLnnnnnn.',
        '.noooooroooooon.',
        'AnoooooooooooonC',
        'BnnnnnnnnnnnnnnC',
        'CnLLooooooooLLnC',
        'CmmmmmmmmmmmmmmC',
      ],
      _key);
  if (loaded) {
    _box(a, 9, 6, winter: winter);
    _sack(a, 14, 4, winter: winter);
    _greens(a, 15, 7, winter: winter);
  }
  if (winter) {
    _snow(a, 11, 4, 8);
    if (!loaded) a.rect(8, 10, 9, 1, Tone.cream);
  }
  return a;
}

// ── Tüccarın arabası ──

/// Kareler yan yana: uçtan, sağa çekilen, sola çekilen.
Art _cartSheet(Art out, bool winter) {
  final w = out.w ~/ 3;
  final side = _cartSide(Art(w, out.h), winter);
  out
    ..blit(_cartEnd(Art(w, out.h), winter), 0, 0)
    ..blit(side, w, 0)
    ..blit(side, 2 * w, 0, flip: true);
  return out;
}

/// Parmaklı ahşap teker, 9×9.
void _wheel(Art a, int x, int y) {
  a.sprite(
      x,
      y,
      const [
        '..MMMMM..',
        '.MMmHmMM.',
        'MMmmHmmMM',
        'MmmmHmmmM',
        'MHHHSsHHM',
        'MmmmHmmmM',
        'MMmmHmmMM',
        '.MMmHmMM.',
        '..MMMMM..',
      ],
      _key);
}

/// Araba gövdesi: ahşap çerçeve içinde koyu mavi boyalı tahtalar.
void _cartBody(Art a, int x, int y, int w) {
  a
    ..rect(x, y, w, 8, Tone.water1)
    ..rect(x, y, w, 1, Tone.wood4)
    ..rect(x, y + 1, w, 1, Tone.water2)
    ..rect(x, y + 6, w, 1, Tone.wood2)
    ..rect(x, y + 7, w, 1, Tone.wood1);
  for (var i = x + 7; i < x + w - 3; i += 7) {
    a.rect(i, y + 2, 1, 4, Tone.water0);
  }
  a
    ..rect(x, y, 2, 8, Tone.wood3)
    ..rect(x + w - 2, y, 2, 8, Tone.wood2);
}

/// Boyalı altın kalp, 5×4.
void _emblem(Art a, int x, int y) {
  a.sprite(
      x,
      y,
      const [
        'EE.EE',
        'EEEEe',
        '.EEe.',
        '..e..',
      ],
      _key);
}

/// Dürülmüş tente: kiremit kırmızısı ve krem şeritli rulo.
void _roll(Art a, int x, int y, int w) {
  for (var i = 0; i < w; i++) {
    final red = (i ~/ 4).isEven;
    final end = i == 0 || i == w - 1;
    if (!end) a.dot(x + i, y, red ? Tone.roof4 : Tone.cream);
    a.rect(x + i, y + 1, 1, 2, red ? Tone.roof3 : Tone.plaster3);
    if (!end) a.dot(x + i, y + 3, red ? Tone.roof2 : Tone.plaster1);
  }
}

/// Reçel (ya da [honey]: bal) kavanozu, bez kapaklı, 5×7.
void _jar(Art a, int x, int y, {bool honey = false}) {
  a.sprite(
      x,
      y,
      const [
        '.PPP.',
        'PPPPQ',
        '.nnn.',
        'RLLLr',
        'RPPLr',
        'RLLLr',
        '.rrr.',
      ],
      honey
          ? const {
              'P': Tone.plaster3,
              'Q': Tone.plaster2,
              'n': Tone.wood2,
              'R': Tone.gold2,
              'L': Tone.gold1,
              'r': Tone.gold0,
            }
          : _key);
}

/// Büyük çuval, 11×10.
void _bigSack(Art a, int x, int y) {
  a.sprite(
      x,
      y,
      const [
        '....PP.....',
        '...PPPQ....',
        '....rr.....',
        '..PPPPQQ...',
        '.PPPPPQQQ..',
        'PPPPPQQQQq.',
        'PPPPQQQQQqq',
        'PPQQQQQQqqq',
        'QQQQQQqqqqq',
        'qqqqqqqqqqq',
      ],
      _key);
}

Art _cartSide(Art a, bool winter) {
  // Yük: çuval, sebze kasası, kavanoz, bakır güğüm.
  _bigSack(a, 7, 6);
  a.sprite(
      19,
      7,
      const [
        '.LL.EE.VV.',
        'LLrEEeVVvv',
        'HHHHHHHHHH',
        'ooomoomooo',
        'ooomoomooo',
        'nnnnnnnnnn',
        'ooomoomooo',
        'ooomoomooo',
      ],
      _key);
  _jar(a, 30, 8);
  _jar(a, 36, 9, honey: true);
  _roll(a, 5, 15, 34);
  _cartBody(a, 4, 19, 36);
  _emblem(a, 19, 21);
  // Ok (çekme kolu).
  a
    ..rect(40, 21, 6, 1, Tone.wood4)
    ..rect(40, 22, 6, 1, Tone.wood2)
    ..rect(45, 19, 2, 2, Tone.wood3)
    ..rect(45, 21, 2, 3, Tone.wood1);
  // Arkaya asılı biber dizisi.
  a.sprite(
      1,
      18,
      const [
        '..m',
        '.wm',
        'LwL',
        'LrL',
        'LwL',
        'LrL',
        '.r.',
      ],
      _key);
  _wheel(a, 7, 24);
  _wheel(a, 29, 24);
  if (winter) {
    a.rect(10, 9, 5, 1, Tone.cream);
    a.rect(19, 9, 9, 1, Tone.cream);
    _snow(a, 6, 15, 12);
    _snow(a, 26, 15, 12);
  }
  return a;
}

Art _cartEnd(Art a, bool winter) {
  // İnce görünen tekerler ve dingil.
  for (final x in const [14, 30]) {
    a.sprite(
        x,
        24,
        const [
          'MMMM',
          'MnHm',
          'MnHm',
          'MnHm',
          'MSSm',
          'MnHm',
          'MnHm',
          'MnHm',
          '.MM.',
        ],
        _key);
  }
  a
    ..rect(18, 28, 12, 1, Tone.wood2)
    ..rect(18, 29, 12, 1, Tone.wood0);
  _bigSack(a, 16, 6);
  _jar(a, 26, 8);
  _roll(a, 16, 14, 16);
  _cartBody(a, 15, 18, 18);
  _emblem(a, 22, 20);
  if (winter) {
    a.rect(19, 8, 4, 1, Tone.cream);
    _snow(a, 17, 14, 14);
  }
  return a;
}

// ── Tüccarın tezgâhı ──

/// Önde kalan katman: tekerler, gövde, tezgâh tahtası ve üstündekiler.
/// Ortası boştur; satıcı orada durur.
Art _stallBase(Art a, bool winter) {
  _cartBody(a, 4, 33, 40);
  _wheel(a, 6, 38);
  _wheel(a, 34, 38);
  // Tezgâh tahtası.
  a
    ..rect(2, 30, 44, 1, Tone.wood4)
    ..rect(2, 31, 44, 1, Tone.wood3)
    ..rect(2, 32, 44, 1, Tone.wood1);
  // Kenarı dalgalı örtü, ortasında kalp.
  a
    ..rect(15, 31, 18, 1, Tone.cream)
    ..rect(15, 32, 18, 3, Tone.plaster3)
    ..rect(15, 34, 18, 1, Tone.plaster2);
  for (var x = 15; x < 33; x += 4) {
    a.rect(x, 35, 2, 1, Tone.plaster2);
  }
  a.sprite(
      22,
      32,
      const [
        'L.L',
        'LLr',
        '.r.',
      ],
      _key);
  // Solda sebze kasası.
  a.sprite(
      3,
      21,
      const [
        '.V...w..VV..',
        '.LL.EEw.VVv.',
        'RLLrEEEeVvvw',
        'LLrrEEeevvww',
        'HHHHHHHHHHHH',
        'oooooooooooo',
        'nnnnnnnnnnnn',
        'oooomooomooo',
        'nnnnnnnnnnnn',
      ],
      _key);
  // Sağda kavanoz ve pirinç terazi.
  _jar(a, 33, 23);
  a.sprite(
      38,
      21,
      const [
        '....E....',
        'EEEEEEEEe',
        'e...e...e',
        'e...e...e',
        'LL..e...e',
        'EEe.e.EEe',
        '....e....',
        '...Eee...',
        '..nnnnn..',
      ],
      _key);
  // Fiyat etiketi.
  a
    ..rect(8, 26, 3, 2, Tone.cream)
    ..rect(9, 27, 1, 1, Tone.roof3);
  if (winter) {
    a.rect(2, 30, 10, 1, Tone.cream);
    a.rect(33, 30, 6, 1, Tone.cream);
    a.rect(5, 22, 2, 1, Tone.cream);
    a.rect(11, 22, 2, 1, Tone.cream);
  }
  return a;
}

/// Arkada kalan katman: direkler, tente ve asılanlar; [frame] esinti.
Art _stallTop(Art a, int frame, GardenSeason s) {
  // Direkler.
  for (final x in const [4, 42]) {
    a
      ..rect(x - 1, 12, 1, 23, Tone.wood4)
      ..rect(x, 12, 1, 23, Tone.wood3)
      ..rect(x + 1, 12, 1, 23, Tone.wood1);
  }
  // Asılı biber dizisi ve fener; satıcının iki yanında kalır.
  a.sprite(
      7,
      14,
      const [
        '..m..',
        '.wmw.',
        'LLmLr',
        'LrmLr',
        '.rwr.',
        'LLmLr',
        'LrmLr',
        '.r.r.',
        '..L..',
        '..r..',
      ],
      _key);
  a.sprite(
      37,
      14,
      const [
        '..m..',
        '..m..',
        '.mmm.',
        'mYyYm',
        'mYyYm',
        'mYYYm',
        '.mmm.',
      ],
      _key);
  // Tente: öne inen, kiremit kırmızısı ve krem şeritli.
  for (var y = 3; y < 12; y++) {
    final inset = (11 - y) * 5 ~/ 9;
    for (var x = 1 + inset; x < 47 - inset; x++) {
      final u = ((x - 24) / (23 - inset) * 4 + 4).floor().clamp(0, 7);
      final red = u.isEven;
      final Tone t;
      if (y == 3) {
        t = red ? Tone.roof4 : Tone.cream;
      } else if (y > 9) {
        t = red ? Tone.roof2 : Tone.plaster2;
      } else if (x < 24) {
        t = red ? Tone.roof3 : Tone.cream;
      } else {
        t = red ? Tone.roof3 : Tone.plaster3;
      }
      a.dot(x, y, t);
    }
  }
  // Etek dilimleri; esintiyle bir dilim uzar, dalga soldan sağa geçer.
  for (var i = 0; i < 8; i++) {
    final x = 1 + (i * 5.75).round(), w = i % 4 == 3 ? 5 : 6;
    final drop = (i + frame) % 3 == 0 ? 3 : 2;
    final red = i.isEven;
    a.rect(x, 12, w, drop, red ? Tone.roof3 : Tone.plaster3);
    a.rect(x + 1, 12 + drop, w - 2, 1, red ? Tone.roof2 : Tone.plaster2);
  }
  // Tepedeki küçük tabela.
  a
    ..rect(19, 1, 10, 4, Tone.water1)
    ..rect(19, 1, 10, 1, Tone.water2);
  a.sprite(
      22,
      0,
      const [
        '.EE.',
        'EccE',
        'EccE',
        '.ee.',
      ],
      _key);
  switch (s) {
    case GardenSeason.spring:
      for (final (x, y, c) in const [
        (6, 8, Tone.bloom2),
        (11, 6, Tone.bloom3),
        (35, 6, Tone.bloom2),
        (40, 8, Tone.bloom3),
      ]) {
        a
          ..rect(x, y, 2, 2, c)
          ..rect(x - 2, y + 1, 2, 1, Tone.leaf4);
      }
    case GardenSeason.autumn:
      for (final (x, y, c) in const [
        (7, 6, Tone.gold0),
        (14, 4, Tone.gold1),
        (33, 8, Tone.gold1),
        (39, 5, Tone.gold0),
      ]) {
        a
          ..rect(x, y, 2, 1, c)
          ..rect(x + 1, y + 1, 2, 1, c);
      }
    case GardenSeason.winter:
      _snow(a, 6, 3, 13);
      _snow(a, 29, 3, 13);
      a
        ..rect(4, 5, 7, 1, Tone.cream)
        ..rect(36, 5, 6, 1, Tone.cream)
        ..rect(19, 1, 3, 1, Tone.cream)
        ..rect(26, 1, 3, 1, Tone.cream);
    case GardenSeason.summer:
      break;
  }
  return a;
}

// ── Balon ──
//
// Ara sahnedeki balonun (`scene/props_things.dart`) küçüğü: aynı pembe-krem
// dilimler, bordo etek, iki yama, büyük kalp ve hasır sepet.

/// Dikişli, çizgili bez yama.
void _patch(Art a, int x, int y, int w, int h, Tone t, Tone s) {
  a
    ..rect(x, y, w, h, t)
    ..rect(x + w - 1, y, 1, h, s)
    ..rect(x, y + h - 1, w, 1, s)
    ..rect(x + 2, y, 1, h - 1, s);
  for (var i = x; i < x + w; i += 2) {
    a
      ..dot(i, y - 1, Tone.wood2)
      ..dot(i + 1, y + h, Tone.wood2);
  }
  for (var j = y + 1; j < y + h; j += 2) {
    a
      ..dot(x - 1, j, Tone.wood2)
      ..dot(x + w, j, Tone.wood2);
  }
}

Art _envelope(Art a, bool winter) {
  const cx = 22.0, r = 20.0;
  double half(int y) {
    if (y <= 21) {
      final d = 21.5 - y;
      return r * math.sqrt(math.max(0, 1 - d * d / (r * r)));
    }
    final k = (y - 21) / 22; // 21..43: yumuşak daralma
    return r - (r - 6.5) * (k * k * .45 + k * .55);
  }

  const pink = [Tone.bloom3, Tone.bloom2, Tone.bloom1, Tone.bloom0];
  const cream = [Tone.cream, Tone.plaster3, Tone.plaster2, Tone.plaster1];
  for (var y = 2; y <= 42; y++) {
    final h = half(y);
    for (var x = (cx - h).round(); x < (cx + h).round(); x++) {
      final u = ((x + .5 - cx) / math.max(1, h)).clamp(-1.0, 1.0);
      final gore = ((math.asin(u) / math.pi + .5) * 7).floor().clamp(0, 6);
      final c = gore.isEven ? pink : cream;
      // Işık sol üstten.
      final l = u * .75 + (y - 18) / 42;
      a.dot(x, y, c[l < -.55 ? 0 : (l > .95 ? 3 : (l > .5 ? 2 : 1))]);
      // Bordo etek bandı, sırma şerit.
      if (y >= 34 && y <= 37 && !(y == 37 && x % 4 < 2)) {
        a.dot(
            x,
            y,
            y == 34
                ? Tone.gold1
                : (u < -.5 ? Tone.roof3 : (u > .5 ? Tone.roof1 : Tone.roof2)));
      }
    }
  }
  _patch(a, 9, 25, 5, 5, Tone.water3, Tone.water2);
  _patch(a, 31, 10, 5, 6, Tone.gold2, Tone.gold1);
  // Büyük kalp.
  a.sprite(16, 14, const [
    '..NNN...RRR..',
    '.NNNNN.RRRRR.',
    'NFFNNNRRRRRRr',
    'NFNNNRRRRRRRr',
    'NNNNRRRRRRRrr',
    '.NNRRRRRRRrr.',
    '..NRRRRRRrr..',
    '...RRRRRrr...',
    '....RRRrr....',
    '.....Rrr.....',
    '......r......',
  ], const {
    'N': Tone.roof4,
    'R': Tone.roof3,
    'r': Tone.roof2,
    'F': Tone.bloom3,
  });
  rim(a);
  // Tepe düğmesi ve ağız çemberi.
  a
    ..rect(19, 1, 6, 1, Tone.gold0)
    ..rect(16, 43, 12, 1, Tone.wood1);
  // Halatlar; uçları sepetin ağzına iner.
  for (final (x0, x1) in const [(16, 14), (20, 19), (23, 24), (27, 29)]) {
    a.line(x0, 44, x1, a.h - 1, Tone.wood1);
  }
  // Ocak; alevi oyun ayrıca çizer.
  a
    ..rect(20, 49, 4, 2, Tone.stone3)
    ..rect(20, 51, 4, 1, Tone.stone1);
  if (winter) {
    a
      ..rect(17, 2, 10, 1, Tone.cream)
      ..rect(13, 3, 17, 1, Tone.cream)
      ..rect(11, 4, 8, 1, Tone.cream)
      ..rect(24, 4, 8, 1, Tone.plaster3)
      ..rect(9, 5, 4, 1, Tone.cream);
  }
  return a;
}

Art _basket(Art a, bool winter) {
  // Hasır örgü: solu aydınlık, sağı gölgede.
  for (var y = 4; y < 13; y++) {
    final inset = y > 10 ? 1 : 0;
    for (var x = 2 + inset; x < 18 - inset; x++) {
      final weave = ((x + (y ~/ 2) * 2) ~/ 2).isEven;
      final side = x < 5 ? 0 : (x > 14 ? 2 : 1);
      a.dot(
          x,
          y,
          (weave
              ? const [Tone.wood4, Tone.wood4, Tone.wood3]
              : const [Tone.wood3, Tone.wood3, Tone.wood2])[side]);
    }
  }
  a
    ..rect(1, 2, 18, 2, Tone.wood2)
    ..rect(1, 2, 9, 1, Tone.wood4);
  // Kum torbaları.
  for (final (x, t) in const [(3, Tone.earth4), (14, Tone.earth3)]) {
    a
      ..rect(x, 6, 3, 4, t)
      ..dot(x + 1, 5, Tone.wood1);
  }
  rim(a);
  if (winter) {
    a.rect(2, 1, 8, 1, Tone.cream);
    a.rect(1, 2, 6, 1, Tone.cream);
  }
  return a;
}

/// Doldurulmuş sandık: kurdeleli, kalp mühürlü.
Art _crate(Art a, bool winter) {
  a.sprite(0, 0, const [
    'HHHHHXxHHHHo',
    'oooooXxooooo',
    'nnnnnXxnnnnn',
    'HoooLXxLooon',
    'HoooLLLrooon',
    'nnnnnLrnnnnn',
    'HooooXxooooo',
    'HooooXxooooo',
    'HooooXxooooo',
    'mmmmmmmmmmmm',
  ], const {
    ..._key,
    'X': Tone.bloom2,
    'x': Tone.bloom1,
  });
  if (winter) {
    a.rect(0, 0, 5, 1, Tone.cream);
    a.rect(7, 0, 4, 1, Tone.cream);
  }
  return a;
}

/// Uğurlanan ziyaretçinin kese kâğıdı; üstünden ürün görünür.
Art _bag(Art a) {
  a.sprite(0, 0, const [
    'KK KK KK j',
    'KKKKKKKKjj',
    'iiiiiiiiii',
    'Kjjjjjjjii',
    'Kjjjjjjjii',
    'Kjjjjjjjii',
    'Kjjjjjjjii',
    ' iiiiiiii ',
  ], const {
    'K': Tone.earth4,
    'j': Tone.earth3,
    'i': Tone.earth2
  });
  // Ortadaki kalp.
  a.sprite(
      3,
      3,
      const [
        'L.L',
        'LLr',
        '.r.',
      ],
      _key);
  return a;
}

/// Süt güğümü.
Art _churn(Art a) {
  a.sprite(
      0,
      0,
      const [
        '..SSss..',
        '.SSSsuu.',
        '..dddd..',
        '..Ssud..',
        '.SSssud.',
        'dSssssud',
        'dSssssud',
        'dddddddd',
        'dSssssud',
        ' dddddd ',
      ],
      _key);
  return a;
}

/// Gece elde taşınan küçük fener.
Art _lantern(Art a) {
  a.sprite(
      1,
      0,
      const [
        '.mm..',
        '..m..',
        'mnnnm',
        'mYyYm',
        'mYyYm',
        'mYyYm',
        'mYYYm',
        'nnnnn',
        '.mmm.',
      ],
      _key);
  return a;
}

// ── Şemsiyeler ──

/// Kişinin vurgu rengi: açık ve koyu yüz.
const _umbrellas = <String, (Tone, Tone)>{
  'hakim': (Tone.roof2, Tone.roof1),
  'katip': (Tone.leaf3, Tone.leaf2),
  'postaci': (Tone.water1, Tone.water0),
  'teyze': (Tone.bloom2, Tone.bloom1),
  'cocuk': (Tone.roof3, Tone.roof2),
  'asci': (Tone.roof4, Tone.roof3),
  'ressam': (Tone.gold0, Tone.roof2),
  'kaptan': (Tone.water3, Tone.water2),
  'ari': (Tone.leaf2, Tone.leaf1),
  'tuccar': (Tone.gold1, Tone.gold0),
};

/// Kubbe başın üstünde, sapı sağ elde.
Art _umbrella(Art a, String who) {
  final (hi, lo) = _umbrellas[who] ?? _umbrellas['katip']!;
  // Sap ve tutacak.
  a
    ..rect(15, 6, 1, 17, Tone.stone1)
    ..rect(15, 18, 1, 5, Tone.wood2)
    ..rect(14, 23, 2, 1, Tone.wood1)
    ..rect(13, 22, 1, 1, Tone.wood1);
  const half = [3, 6, 8, 9, 9];
  for (var i = 0; i < half.length; i++) {
    final h = half[i];
    for (var x = -h; x <= h; x++) {
      final accent = ((x / h) * 2.4 + 3).floor().isEven;
      final edge = i == half.length - 1;
      a.dot(
          10 + x,
          1 + i,
          accent
              ? (x < 2 && !edge ? hi : lo)
              : edge
                  ? Tone.plaster1
                  : (x < 2
                      ? (i < 2 ? Tone.cream : Tone.plaster3)
                      : Tone.plaster2));
    }
  }
  // Tel uçları.
  for (final x in const [1, 6, 10, 14, 19]) {
    a.dot(x, 6, lo);
  }
  a.rect(10, 0, 1, 1, Tone.stone1);
  return a;
}

/// Dış hat yerine: alt ve sağ kenardaki pikseller [n] ton koyulaşır.
void rim(Art a, [int n = 1]) {
  final hits = <(int, int, Tone)>[];
  for (var y = 0; y < a.h; y++) {
    for (var x = 0; x < a.w; x++) {
      final t = a.at(x, y);
      if (t == Tone.none) continue;
      if (a.at(x + 1, y) == Tone.none || a.at(x, y + 1) == Tone.none) {
        hits.add((x, y, t.darker(n)));
      }
    }
  }
  for (final (x, y, t) in hits) {
    a.dot(x, y, t);
  }
}
