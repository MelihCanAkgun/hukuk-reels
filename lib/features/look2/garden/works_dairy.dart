// Mandıra: serin badanalı küçük yapı, arduvaz çatı, mavi kapı; güğümler,
// peynir rafı ve yayık. 1 tahta kulübe, 2 yarı badanalı, 3 arduvazlı,
// 4 yanında peynir rafı, 5 tabelalı usta mandırası.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'homes_parts.dart' show Roof, foundation, gable;
import 'works_kit.dart';

const int _w = 46, _h = 46, _cx = 23;

/// Yayığın ağzı (tokmak burada iner kalkar): yön 0, 1, 2.
const kChurn = [
  [(8, 37), (8, 37), (8, 37), (8, 37), (7, 37)],
  [(7, 37), (7, 37), (7, 37), (7, 37), (7, 37)],
  [(-1, -1), (-1, -1), (-1, -1), (-1, -1), (-1, -1)],
];

Piece dairyPiece(int dir, int level, GardenSeason s) {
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
    snowPile(a, 0, _h - 1, 8);
    snowPile(a, 37, _h - 1, 9);
  } else {
    tufts(a, 1, _h - 1, s);
    if (lv < 4) tufts(a, 40, _h - 1, s);
  }
  return Piece(a, ax: _cx, ay: _h - 1, tall: tallOf(a));
}

/// Duvar: seviyeye göre tahta ya da serin badana; dipte taş.
void _wall(Art a, int x0, int x1, int top, int lv, GardenSeason s) {
  if (lv == 1) {
    boards(a, x0, top, x1 - x0, _h - top, old: true);
    a
      ..rect(x0, top, x1 - x0, 2, Tone.wood1)
      ..rect(x0, _h - 2, x1 - x0, 2, Tone.stone2);
    return;
  }
  a
    ..rect(x0, top, x1 - x0, _h - top, Tone.stone4)
    ..rect(x0, top, 2, _h - top, Tone.cream)
    ..rect(x1 - 3, top, 2, _h - top, Tone.stone3)
    ..rect(x1 - 1, top, 1, _h - top, Tone.stone2)
    ..rect(x0, top, x1 - x0, 2, Tone.stone2)
    ..rect(x0, top + 2, x1 - x0, 2, Tone.stone3);
  if (lv == 2) {
    // Badanası yarım: altta tahta görünür.
    boards(a, x0, _h - 13, x1 - x0, 13, old: true);
    for (var x = x0; x < x1; x += 3) {
      a.rect(x, _h - 14, 2, 1 + (x % 2), Tone.stone4);
    }
    a.rect(x0, _h - 2, x1 - x0, 2, Tone.stone2);
    return;
  }
  foundation(a, x0, x1, _h - 6, 6, seed: lv);
}

/// Kiremit çatı biçimi, arduvaz tonlarında (1'de eski tahta).
void _slate(Art a, void Function(Art roof) paint, int lv) {
  final roof = Art(_w, _h);
  paint(roof);
  final (hi, mid, low, deep) = lv == 1
      ? (Tone.wood3, Tone.wood2, Tone.wood1, Tone.wood0)
      : (Tone.stone3, Tone.stone2, Tone.stone1, Tone.stone0);
  final (w0, w1, w2, w3) = lv == 1
      ? (Tone.wood1, Tone.wood2, Tone.wood2, Tone.wood3)
      : (Tone.stone2, Tone.stone3, Tone.stone4, Tone.cream);
  final map = {
    Tone.plaster0: w0,
    Tone.plaster1: w1,
    Tone.plaster2: w2,
    Tone.plaster3: w3,
    Tone.roof4: hi,
    Tone.roof3: hi,
    Tone.roof2: mid,
    Tone.roof1: low,
    Tone.roof0: deep,
  };
  for (var y = 0; y < _h; y++) {
    for (var x = 0; x < _w; x++) {
      final t = roof.at(x, y);
      if (t != Tone.none) a.dot(x, y, map[t] ?? t);
    }
  }
}

void _frontRoof(Art a, int lv, int top, int x0, int x1, GardenSeason s) {
  final roof = Roof(top, top + 14, x0 + 5, x1 - 5, x0 - 4, x1 + 4, seed: lv);
  // Kar da arduvaza çevrilmeden önce sürülür: altındaki gölgesi kiremit
  // renginde kalmaz.
  _slate(a, (r) {
    roof.paint(r, rafters: false);
    if (lv == 1) {
      // Kaymış tahtalar.
      r
        ..rect(x0 + 6, top + 5, 7, 1, Tone.wood4)
        ..rect(x0 + 6, top + 6, 7, 1, Tone.wood1)
        ..rect(x1 - 9, top + 7, 4, 3, Tone.wood0);
    }
    if (winterIn(s)) roof.snow(r, cover: .6);
  }, lv);
}

/// Güğüm (6 × 11); ([x], [y]) sol alt köşe.
void _can(Art a, int x, int y, GardenSeason s) {
  a.sprite(x, y - 10, const [
    '.hsss.',
    '..ss..',
    '..sd..',
    '.hssd.',
    'hhsssd',
    'kkkkkk',
    'hhsssd',
    'hssssd',
    'kkkkkk',
    'hssssd',
    '.dddd.',
  ], const {
    'h': Tone.stone4,
    's': Tone.stone3,
    'd': Tone.stone2,
    'k': Tone.stone1,
  });
  if (winterIn(s)) a.rect(x + 1, y - 10, 4, 1, Tone.cream);
}

/// Yayık: tabana doğru genişleyen çemberli fıçı ve tokmağın sapı.
void _churn(Art a, int cx, int y, GardenSeason s) {
  a.sprite(cx - 4, y, const [
    '..hhhm..',
    '..kkkk..',
    '.hHHHmm.',
    '.kkkkkk.',
    'hHHHHmmd',
    'hHHHHmmd',
    'hHHHHmmd',
    'kkkkkkkk',
    '.dddddd.',
  ], const {
    'h': Tone.wood4,
    'H': Tone.wood3,
    'm': Tone.wood2,
    'd': Tone.wood1,
    'k': Tone.stone1,
  });
  // Sap ve topuzu sapla aynı ende: hareketteki sap üstünü tam örter.
  a
    ..rect(cx - 1, y - 4, 1, 4, Tone.wood3)
    ..rect(cx, y - 4, 1, 4, Tone.wood1)
    ..rect(cx - 1, y - 4, 1, 1, Tone.wood4)
    ..rect(cx, y - 4, 1, 1, Tone.wood2);
  if (winterIn(s)) a.rect(cx - 1, y - 5, 2, 1, Tone.cream);
}

/// Peynir tekeri (6 × 4); ([x], [y]) sol alt köşe.
void _cheese(Art a, int x, int y, {bool cut = false}) {
  a.sprite(
      x,
      y - 3,
      cut
          ? const ['hhh...', 'yyyh..', 'yoyyh.', 'mmmmm.']
          : const ['.hhhh.', 'hhhyyo', 'yyyyoo', '.mmmm.'],
      const {
        'h': Tone.gold2,
        'y': Tone.gold1,
        'o': Tone.gold0,
        'm': Tone.wood2,
      });
}

/// İki katlı peynir rafı.
void _rack(Art a, int x, GardenSeason s) {
  post(a, x, 27, _h - 27);
  post(a, x + 10, 27, _h - 27, dark: true);
  for (final y in const [33, 40]) {
    a
      ..rect(x, y, 12, 1, Tone.wood4)
      ..rect(x, y + 1, 12, 1, Tone.wood1);
    _cheese(a, x + 2, y - 1, cut: y == 40);
  }
  a
    ..rect(x - 1, 26, 14, 1, Tone.wood4)
    ..rect(x - 1, 27, 14, 1, Tone.wood1);
  if (winterIn(s)) {
    a
      ..rect(x - 1, 25, 14, 1, Tone.cream)
      ..rect(x + 1, 24, 8, 1, Tone.cream);
  }
}

/// Mavi boyalı kapı (9 × 15), tepesi yuvarlak.
void _door(Art a, int x, int lv, GardenSeason s) {
  const top = _h - 17;
  final frame = lv >= 3 ? Tone.stone3 : Tone.wood1;
  a
    ..rect(x - 1, top, 11, _h - top, frame)
    ..rect(x, top + 1, 9, _h - top - 1, lv >= 3 ? Tone.water1 : Tone.wood2);
  for (final dx in const [0, 3, 6]) {
    a
      ..rect(x + dx, top + 1, 1, 16, lv >= 3 ? Tone.water2 : Tone.wood3)
      ..rect(x + dx + 2, top + 1, 1, 16, lv >= 3 ? Tone.water0 : Tone.wood1);
  }
  if (lv >= 3) {
    a
      ..rect(x, top + 1, 2, 1, frame)
      ..rect(x + 7, top + 1, 2, 1, frame)
      ..dot(x - 1, top, Tone.none)
      ..dot(x + 9, top, Tone.none);
  }
  a
    ..rect(x + 6, top + 9, 2, 2, lv >= 4 ? Tone.gold1 : Tone.stone1)
    ..rect(x - 1, _h - 1, 11, 1, Tone.stone2);
}

/// Peynirli vitrin penceresi.
void _shopWindow(Art a, int x, int y, int lv, GardenSeason s) {
  a
    ..rect(x, y, 11, 10, Tone.wood3)
    ..rect(x + 10, y, 1, 10, Tone.wood1)
    ..rect(x + 1, y + 1, 9, 8, Tone.wood0)
    ..rect(x + 1, y + 1, 9, 1, Tone.stone1);
  _cheese(a, x + 2, y + 8);
  if (lv >= 4) {
    _cheese(a, x + 5, y + 5, cut: true);
  } else {
    a.rect(x + 7, y + 5, 2, 4, Tone.cream);
    a.rect(x + 7, y + 4, 2, 1, Tone.plaster1);
  }
  a
    ..rect(x - 1, y + 10, 13, 1, Tone.stone3)
    ..rect(x, y + 11, 12, 1, Tone.stone2);
  if (lv >= 5) {
    for (final dx in const [-4, 11]) {
      a
        ..rect(x + dx, y, 4, 10, Tone.water2)
        ..rect(x + dx + 3, y, 1, 10, Tone.water1)
        ..rect(x + dx + 1, y + 3, 2, 1, Tone.water1)
        ..rect(x + dx + 1, y + 6, 2, 1, Tone.water1);
    }
  }
  if (winterIn(s)) a.rect(x - 1, y + 9, 13, 1, Tone.cream);
}

/// Saçağa asılı peynir tabelası.
void _sign(Art a, int x, int y) {
  a
    ..rect(x + 1, y, 1, 3, Tone.stone1)
    ..rect(x + 8, y, 1, 3, Tone.stone1)
    ..rect(x, y + 3, 10, 7, Tone.wood2)
    ..rect(x, y + 3, 10, 1, Tone.wood4)
    ..rect(x + 1, y + 4, 8, 5, Tone.plaster3)
    ..sprite(x + 2, y + 5, const [
      'hhh...',
      'yyyhh.',
      'yoyyoh',
    ], const {
      'h': Tone.gold2,
      'y': Tone.gold1,
      'o': Tone.gold0,
    });
}

void _front(Art a, int lv, GardenSeason s) {
  final (x0, x1, top) = switch (lv) {
    1 => (12, 34, 27),
    2 => (11, 35, 25),
    3 => (9, 36, 23),
    4 => (7, 32, 22),
    _ => (7, 39, 20),
  };
  _wall(a, x0, x1, top, lv, s);
  _door(a, x0 + 3, lv, s);
  if (lv >= 3) {
    _shopWindow(a, x1 - (lv >= 5 ? 16 : 13), 28, lv, s);
  } else if (lv == 2) {
    a
      ..rect(x1 - 9, 29, 7, 6, Tone.wood3)
      ..rect(x1 - 8, 30, 5, 4, Tone.water0)
      ..rect(x1 - 6, 30, 1, 4, Tone.wood3);
  }
  _frontRoof(a, lv, top - 11, x0, x1, s);
  if (lv >= 5) _sign(a, x0 + 2, top + 1);
  switch (lv) {
    case 1:
      _can(a, 35, _h - 1, s);
    case 2:
      _can(a, 34, _h - 1, s);
      _cheese(a, 27, _h - 1);
    case 3:
      _can(a, 37, _h - 1, s);
      _can(a, 31, _h - 1, s);
    case 4:
      _rack(a, 32, s);
      _can(a, 26, _h - 1, s);
    default:
      _can(a, 39, _h - 1, s);
      _can(a, 33, _h - 1, s);
  }
  final (cx, cy) = kChurn[0][lv - 1];
  _churn(a, cx, cy, s);
}

/// Yandan: alınlık bize bakar, raf duvar boyunca, güğümler önde.
void _side(Art a, int lv, GardenSeason s) {
  final (x0, x1, top) = switch (lv) {
    1 => (13, 33, 27),
    2 => (12, 34, 25),
    3 => (10, 36, 23),
    4 => (10, 36, 22),
    _ => (9, 37, 21),
  };
  _wall(a, x0, x1, top, lv, s);
  final cx = (x0 + x1) ~/ 2, half = (x1 - x0) ~/ 2 + 3;
  final rise = lv >= 3 ? 13 : 11;
  // Alınlık: kanatların altı duvarla dolar; renkleri arduvaza döner.
  _slate(
      a,
      (r) => gable(r, cx, top - rise + 1, half, rise,
          wall: top + 1, s: s, snow: false),
      lv);
  if (winterIn(s)) cover(a, x0 - 3, x1 + 3, deep: 3, maxY: top + 1);
  // Havalandırma penceresi.
  a
    ..rect(cx - 3, top - 4, 7, 6, Tone.wood3)
    ..rect(cx - 2, top - 3, 5, 4, Tone.wood0)
    ..rect(cx, top - 3, 1, 4, Tone.wood3);
  if (lv >= 4) {
    _rack(a, x1 - 4, s);
  } else if (lv >= 2) {
    _cheese(a, x1 - 8, _h - 1);
  }
  if (lv >= 3) _shopWindow(a, cx - 4, 30, lv, s);
  _can(a, lv >= 4 ? x1 - 13 : x1 - 1, _h - 1, s);
  if (lv >= 5) _can(a, x1 - 19, _h - 1, s);
  final (ux, uy) = kChurn[1][lv - 1];
  _churn(a, ux, uy, s);
}

void _back(Art a, int lv, GardenSeason s) {
  final (x0, x1, top) = switch (lv) {
    1 => (12, 34, 27),
    2 => (11, 35, 25),
    3 => (9, 36, 23),
    4 => (8, 37, 22),
    _ => (7, 39, 20),
  };
  _wall(a, x0, x1, top, lv, s);
  // Arka duvarda tek küçük pencere.
  a
    ..rect(_cx - 4, 29, 8, 7, Tone.wood3)
    ..rect(_cx - 3, 30, 6, 5, Tone.water0)
    ..rect(_cx, 30, 1, 5, Tone.wood3)
    ..rect(_cx - 5, 36, 10, 1, Tone.stone3);
  _frontRoof(a, lv, top - 11, x0, x1, s);
  _can(a, x1 - 6, _h - 1, s);
  if (lv >= 3) _can(a, x1 - 12, _h - 1, s);
  if (lv >= 2) logs(a, x0 + 1, _h - 1, 3, 2, winter: winterIn(s));
}
