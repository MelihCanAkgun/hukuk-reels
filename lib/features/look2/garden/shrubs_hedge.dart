// Biçilmiş çit çalısı (25x20; yanda 12x44). Yan yana dizilir: doku yatayda
// 24, derinlikte 24 pikselde bir yinelenir, kenarda gölge ve yuvarlama
// yoktur. 1 bakımsız ve delikli, 3 düzgün biçilmiş, 5 iki kademeli.
//
// Tuvalin 25. sütunu ilkinin aynısıdır: parçalar 24 aralıkla dizilince aynı
// piksel üst üste biner, bahçedeki 25 aralıklı dizilerde de boşluk kalmaz.

import '../../garden/garden_time.dart';
import '../kit.dart';

const _w = 24, _h = 20;
const _sideW = 12, _sideH = 44;

/// Seviyenin yüksekliği.
const _high = [12, 13, 14, 15, 19];

/// Üst çizginin sütun sütun inişi; bakımsızda engebeli, biçilmişte düz.
const _rough = [
  [2, 1, 1, 1, 1, 2, 2, 2, 1, 2, 2, 1, 1, 0, 0, 1, 1, 2, 2, 1, 1, 2, 2, 2],
  [1, 0, 0, 0, 0, 1, 1, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 1, 1, 0, 1, 1],
  [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
];

/// Üst kademenin yuvarlak tümseği: sütun sütun inişi (x 3'ten 20'ye).
const _dome = [6, 4, 3, 2, 1, 1, 0, 0, 0, 0, 0, 0, 1, 1, 2, 3, 4, 6];

/// Ön yüzdeki yaprak kümeleri: (x, yukarıdan satır). İki sıra kaydırılmış.
const _scales = [
  (1, 1), (7, 0), (13, 2), (19, 0), //
  (4, 5), (10, 4), (16, 6), (22, 5), //
  (0, 9), (7, 8), (13, 10), (19, 9), //
];

/// Küçük çiçekler (yalnız varyant 1); kenarlardan uzak.
const _blooms = [(3, 3), (10, 7), (16, 2), (20, 8), (6, 10)];

Art hedgeArt(int v, int dir, int level, GardenSeason s) {
  if (dir == 1) return _side(v, level, s);
  final tile = _front(v, level, s, dir == 2);
  final a = Art(_w + 1, _h)..blit(tile, 0, 0);
  for (var y = 0; y < _h; y++) {
    a.dot(_w, y, tile.at(0, y));
  }
  return a;
}

/// Kışta yeşil bir basamak koyulur.
Tone _season(Tone t, GardenSeason s) =>
    s == GardenSeason.winter && t != Tone.leaf0 ? t.darker() : t;

void _scale(void Function(int x, int y, Tone t) put, int x, int y) {
  put(x + 1, y, Tone.leaf3);
  put(x + 2, y, Tone.leaf3);
  put(x, y + 1, Tone.leaf3);
  put(x + 1, y + 1, Tone.leaf3);
  put(x + 3, y + 2, Tone.leaf1);
  put(x + 2, y + 3, Tone.leaf1);
  put(x + 1, y + 3, Tone.leaf1);
}

Art _front(int v, int level, GardenSeason s, bool back) {
  final a = Art(_w, _h);
  final high = _high[level - 1], two = level == 5;
  // Alt kademenin (5. seviyede) ya da bütün gövdenin tepesi.
  final body = two ? _h - 11 : _h - high;
  final rough = two ? _rough[2] : _rough[(level - 1).clamp(0, 2)];
  // Arkadan bakınca engebe ve çiçekler yer değiştirir; ek yeri yine tutar.
  final shift = back ? 12 : 0;
  int top(int x) => body + rough[(x + shift) % _w];
  void put(int x, int y, Tone t) {
    final xx = x % _w;
    if (y >= top(xx) && y < _h) a.dot(xx, y, _season(t, s));
  }

  for (var x = 0; x < _w; x++) {
    for (var y = top(x); y < _h; y++) {
      put(x, y, Tone.leaf2);
    }
  }
  for (final (x, y) in _scales) {
    _scale(put, x + shift, body + 4 + y);
  }
  // Üst yüz: dört piksellik aydınlık şerit, ucunda ışık tutamları.
  for (var x = 0; x < _w; x++) {
    final band = level == 1 ? 2 : 3;
    for (var y = top(x); y < top(x) + band; y++) {
      put(x, y, Tone.leaf3);
    }
    if ((x + shift) % 6 < 3) put(x, top(x) + band, Tone.leaf3);
  }
  for (final (x, y, n) in const [
    (2, 0, 3),
    (8, 1, 2),
    (13, 0, 2),
    (19, 1, 3)
  ]) {
    for (var i = 0; i < n; i++) {
      put(x + shift + i, top((x + i + shift) % _w) + y, Tone.leaf4);
    }
  }
  if (level >= 4) {
    for (final (x, y) in const [(5, 5), (17, 4), (11, 9)]) {
      put(x + shift, body + y, Tone.leaf4);
      put(x + shift + 1, body + y, Tone.leaf4);
    }
  }
  // Etek: toprağa doğru kararır.
  for (var x = 0; x < _w; x++) {
    for (var y = _h - 3; y < _h - 1; y++) {
      a.dot(x, y, a.at(x, y).darker());
    }
    a.dot(x, _h - 1, Tone.leaf0);
  }
  if (level <= 2) _gaps(a, level, shift, body);
  if (two) _crown(a, s);
  if (v == 1) _flowers(a, s, shift, body);
  if (s == GardenSeason.winter) {
    for (var x = 0; x < _w; x++) {
      final k = (x - 3) % _w;
      if (two && k < _dome.length) {
        _snow(a, x, 1 + _dome[k], x + shift);
      } else {
        _snow(a, x, top(x), x + shift);
      }
    }
  }
  return a;
}

/// 3 piksellik yumuşak kar; alt kenarı dalgalı.
void _snow(Art a, int x, int y, int phase) {
  const drip = [3, 3, 4, 3, 3, 3, 2, 3, 3, 4, 4, 3];
  final d = drip[phase % 12];
  for (var i = 0; i < d; i++) {
    a.dot(x, y + i, Tone.cream);
  }
  a.dot(x, y + d - 1, Tone.stone4);
  a.dot(x, y + d, Tone.water3);
}

/// Bakımsız çitte dalların göründüğü boşluklar ve uzamış sürgünler.
void _gaps(Art a, int level, int shift, int body) {
  void hole(int x, int y, List<String> rows) {
    for (final (dy, row) in rows.indexed) {
      for (var dx = 0; dx < row.length; dx++) {
        final t = switch (row[dx]) {
          '0' => Tone.leaf0,
          't' => Tone.wood2,
          'u' => Tone.wood1,
          _ => null,
        };
        if (t != null) a.dot((x + dx + shift) % _w, y + dy, t);
      }
    }
  }

  hole(4, body + 6, const ['.00', '0t0', '.u.']);
  if (level == 1) {
    hole(15, body + 5, const ['.00.', '00t0', '.u..']);
    hole(10, _h - 3, const ['u.', 'u0']);
    // Biçilmeyi unutmuş iki sürgün.
    for (final (x, y) in const [(5, 0), (17, -1)]) {
      final xx = (x + shift) % _w, yy = body + y;
      a
        ..dot(xx, yy + 1, Tone.leaf2)
        ..dot(xx, yy, Tone.leaf3)
        ..dot((xx + 1) % _w, yy, Tone.leaf3)
        ..dot(xx, yy + 2, Tone.leaf2);
    }
  }
}

/// 5. seviyenin üst kademesi: her parçada bir yuvarlak tümsek.
void _crown(Art a, GardenSeason s) {
  int at(int x) => x % _w;
  for (var i = 0; i < _dome.length; i++) {
    final top = 1 + _dome[i];
    for (var y = top; y < 11; y++) {
      var t = Tone.leaf2;
      if (y < top + 3 && i < 13) t = Tone.leaf3;
      if (i >= 15 || y >= 10) t = Tone.leaf1;
      a.dot(at(3 + i), y, _season(t, s));
    }
    // Tümseğin alt kademeye düşürdüğü gölge.
    a.dot(at(3 + i), 11, _season(i > 1 ? Tone.leaf1 : Tone.leaf2, s));
  }
  void put(int x, int y, Tone t) {
    if (a.at(at(x), y) != Tone.none) a.dot(at(x), y, _season(t, s));
  }

  for (final (x, y) in const [(6, 4), (13, 3), (9, 7), (16, 6)]) {
    _scale(put, x, y);
  }
  for (final (x, y) in const [(8, 2), (9, 2), (10, 2), (6, 4), (13, 1)]) {
    put(x, y, Tone.leaf4);
  }
}

void _flowers(Art a, GardenSeason s, int shift, int body) {
  if (s == GardenSeason.winter) return;
  for (final (i, (x, y)) in _blooms.indexed) {
    if (s == GardenSeason.autumn && i.isOdd) continue;
    final xx = x + shift, yy = body + y;
    a
      ..dot(xx % _w, yy, Tone.cream)
      ..dot((xx + 1) % _w, yy, Tone.bloom2)
      ..dot(xx % _w, yy + 1, Tone.bloom2)
      ..dot((xx + 1) % _w, yy + 1, Tone.bloom1);
  }
}

/// Yan görünümde üst yüzün kenarı: derinlikte 12'de bir yinelenen girinti.
const _nickL = [0, 0, 1, 0, 0, 0, 0, 0, 1, 1, 0, 0];
const _nickR = [0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1, 0];

/// Derinliğe uzanan sıra: üstte 24 satırlık üst yüz, altta kesik uç.
Art _side(int v, int level, GardenSeason s) {
  final a = Art(_sideW, _sideH);
  final high = _high[level - 1], two = level == 5;
  final face = two ? 10 : high; // ön uç yüksekliği
  final first = _sideH - face - 24; // üst yüzün ilk satırı
  const left = 1, right = 10;
  final ragged = level == 1 ? 2 : 1; // kenar girintisinin derinliği
  void put(int x, int y, Tone t) => a.dot(x, y, _season(t, s));

  // Üst yüz: solu ışıklı, sağı gölgede; doku derinlikte yinelenir.
  for (var d = 0; d < 24; d++) {
    final y = first + d;
    final inL = left + _nickL[d % 12] * ragged;
    final inR = right - _nickR[(d + (level == 1 ? 5 : 0)) % 12] * ragged;
    for (var x = inL; x <= inR; x++) {
      var t = x < 7 ? Tone.leaf3 : Tone.leaf2;
      if (x == inR) t = Tone.leaf1;
      put(x, y, t);
    }
  }
  // Ön yüzdekiyle aynı yaprak kümeleri.
  for (final (x, d) in const [
    (2, 1),
    (6, 5),
    (1, 8),
    (5, 12),
    (2, 16),
    (6, 20)
  ]) {
    _scale((px, py, t) {
      final y = first + (py % 24);
      if (px < right && a.at(px, y) != Tone.none) put(px, y, t);
    }, x, d);
  }
  for (final (x, d) in const [(3, 2), (2, 10), (4, 14), (3, 18)]) {
    put(x, first + d, Tone.leaf4);
    put(x + 1, first + d, Tone.leaf4);
  }
  // Ön uç. İlk satırı üst yüzün tonundadır: 25 aralıkta ek görünmez.
  final end = _sideH - face;
  for (var y = end; y < _sideH; y++) {
    for (var x = left; x <= right; x++) {
      var t = Tone.leaf2;
      if (y < end + 2) t = x >= 7 ? Tone.leaf2 : Tone.leaf3;
      if (x == right || y >= _sideH - 3) t = Tone.leaf1;
      if (y == _sideH - 1) t = Tone.leaf0;
      put(x, y, t);
    }
  }
  void clump(int x, int y) => _scale((px, py, t) {
        if (px >= left && px < right && py < _sideH - 1) put(px, py, t);
      }, x, y);
  clump(2, end + 3);
  clump(6, end + 5);
  if (face > 12) clump(2, end + 8);
  if (level <= 2) {
    a.sprite(4, end + 4, const [
      '.00.',
      '0t00',
      '.u0.'
    ], const {
      '0': Tone.leaf0,
      't': Tone.wood2,
      'u': Tone.wood1,
    });
    if (level == 1) {
      a.sprite(3, first + 13, const ['.00', '0t0', '.0.'],
          const {'0': Tone.leaf1, 't': Tone.wood2});
    }
  }
  final lift = two ? high - face : 0;
  if (two) {
    // Üst kademe: derinlikte bir yuvarlak tümsek.
    const inset = [3, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 2, 3];
    for (var i = 0; i < inset.length; i++) {
      final y = first + 2 + i - lift + 3;
      for (var x = 2 + inset[i]; x <= 9 - inset[i]; x++) {
        var t = x < 6 ? Tone.leaf3 : Tone.leaf2;
        if (x == 9 - inset[i]) t = Tone.leaf1;
        put(x, y, t);
      }
    }
    // Tümseğin kesik ucu ve düşürdüğü gölge.
    for (var y = first + 23 - lift; y < first + 23; y++) {
      for (var x = 4; x <= 7; x++) {
        put(x, y, y >= first + 22 ? Tone.leaf1 : Tone.leaf2);
      }
    }
    _scale(put, 3, first + 6 - lift);
    _scale(put, 4, first + 13 - lift);
    for (var x = 3; x <= 8; x++) {
      put(x, first + 23, Tone.leaf1);
    }
    put(3, first + 7 - lift, Tone.leaf4);
    put(3, first + 8 - lift, Tone.leaf4);
  }
  if (v == 1 && s != GardenSeason.winter) {
    for (final (i, (x, d))
        in const [(3, 6), (6, 15), (2, 22), (7, 2)].indexed) {
      if (s == GardenSeason.autumn && i.isOdd) continue;
      final y = first + d;
      a
        ..dot(x, y, Tone.cream)
        ..dot(x + 1, y, Tone.bloom2)
        ..dot(x, y + 1, Tone.bloom2)
        ..dot(x + 1, y + 1, Tone.bloom1);
    }
  }
  if (s == GardenSeason.winter) {
    // Kesintisiz, dalgalı kenarlı kar; arada yumuşak tümsek gölgeleri.
    const l = [
      0,
      0,
      1,
      1,
      0,
      0,
      0,
      0,
      1,
      2,
      1,
      0,
      0,
      0,
      1,
      0,
      0,
      0,
      1,
      1,
      0,
      0,
      0,
      0
    ];
    const r = [
      0,
      1,
      1,
      0,
      0,
      0,
      1,
      2,
      1,
      0,
      0,
      0,
      0,
      1,
      1,
      0,
      0,
      0,
      0,
      1,
      2,
      1,
      0,
      0
    ];
    for (var d = 0; d < 24; d++) {
      final y = first - (two && d > 4 && d < 20 ? lift : 0) + d;
      final from = 2 + l[d], to = (two ? 8 : 9) - r[d];
      for (var x = from; x <= to; x++) {
        a.dot(x, y, x >= to - 1 ? Tone.stone4 : Tone.cream);
      }
      if (d % 12 == 7) a.rect(from + 1, y, 3, 1, Tone.stone4);
      if (d % 12 == 8) a.rect(from + 3, y, 3, 1, Tone.stone4);
    }
    // Uçtan sarkan kar.
    for (var x = 2; x <= 9; x++) {
      final d = const [2, 3, 3, 2, 4, 3, 2, 3][x - 2];
      for (var i = 0; i < d; i++) {
        a.dot(x, first + 24 + i, x >= 8 ? Tone.stone4 : Tone.cream);
      }
      a.dot(x, first + 24 + d, Tone.water3);
    }
  }
  return a;
}
