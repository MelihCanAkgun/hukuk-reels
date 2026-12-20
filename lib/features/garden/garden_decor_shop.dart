// Yalnız marketten alınan bahçe eşyalarının piksel çizimleri.
// Herkese açık API: [paintShopDecor]. Her eşyanın mevsime göre görünüşü
// değişir (kışın kar, sonbaharda yaprak, ilkbaharda çiçek); karanlıkta
// fener, ateş ve kabak yüzü kendi ışığıyla yanar.

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_look_art_farm.dart' show kFarmLookKinds, paintFarmBase;
import 'garden_px.dart';
import 'garden_shop_kinds.dart';
import 'garden_time.dart';

const _k = Color(0xFF2E2018);
const _woodDk = Color(0xFF5A3A22),
    _wood = Color(0xFF8A5A34),
    _woodLt = Color(0xFFB07A4C);
const _stoneDk = Color(0xFF6E727A),
    _stone = Color(0xFF9AA0A8),
    _stoneLt = Color(0xFFC4C9CF);
const _snow = Color(0xFFF2F7FD), _snowSh = Color(0xFFC3D3EA);
const _white = Color(0xFFFFFFFF), _cream = Color(0xFFF4E8CC);
const _leafO = Color(0xFFD9822B),
    _leafR = Color(0xFFB8432A),
    _leafY = Color(0xFFE8B83A),
    _leafB = Color(0xFF8A5A2A);
const _green = Color(0xFF4FA040),
    _greenDk = Color(0xFF2F6B2A),
    _greenLt = Color(0xFF7CC860);
const _red = Color(0xFFD9364A), _pink = Color(0xFFF28AB0);
const _water = Color(0xFF4FA8E8),
    _waterLt = Color(0xFF8FD0F6),
    _waterDk = Color(0xFF2F78B8),
    _ice = Color(0xFFD8EEFA);
const _glow = Color(0xFFFFD86A), _glowHot = Color(0xFFFFF2B0);
const _coal = Color(0xFF26222A);

Color _dk(Color c, [double k = .28]) =>
    Color.lerp(c, const Color(0xFF000000), k)!;
Color _lt(Color c, [double k = .35]) =>
    Color.lerp(c, const Color(0xFFFFFFFF), k)!;

/// Market türünün ([kShopOnlyKinds]) çizimi; tam w×h, ayak alt ortada.
PixelCanvas paintShopDecor(String kind, int variant, GardenTime t) {
  if (kFarmLookKinds.contains(kind)) return paintFarmBase(kind, t);
  final k = kShopOnlyKinds[kind]!;
  final px = GPx.size(k.w, k.h, t.soft);
  switch (kind) {
    case 'catTree':
      _catTree(px, t);
    case 'catBed':
      _catBed(px, t);
    case 'foodBowl':
      _foodBowl(px, t);
    case 'gnome':
      _gnome(px, t, variant);
    case 'flamingo':
      _flamingo(px, t);
    case 'birdBath':
      _birdBath(px, t);
    case 'sundial':
      _sundial(px, t);
    case 'stoneLantern':
      _stoneLantern(px, t);
    case 'catStatue':
      _catStatue(px, t);
    case 'pinwheel':
      _pinwheel(px, t);
    case 'birdFeeder':
      _birdFeeder(px, t);
    case 'firePit':
      _firePit(px, t);
    case 'hammock':
      _hammock(px, t);
    case 'windmill':
      _windmill(px, t);
    case 'heartBench':
      _heartBench(px, t);
    case 'heartFlowerBed':
      _heartFlowerBed(px, t);
    case 'bunting':
      _bunting(px, t);
    case 'snowCat':
      _snowCat(px, t);
    case 'sled':
      _sled(px, t);
    case 'jackLantern':
      _jackLantern(px, t);
    case 'leafPile':
      _leafPile(px, t);
    case 'tulipBed':
      _tulipBed(px, t);
    case 'parasol':
      _parasol(px, t);
    case 'kiddiePool':
      _kiddiePool(px, t);
    default:
      px.r(1, 1, k.w - 2, k.h - 2, const Color(0xFFB07AC0));
  }
  px.outline(_k);
  return px.c;
}

bool _is(GardenTime t, GardenSeason s) => t.season == s;

/// Kar örtüsü: [w] genişliğinde beyaz şerit, uçlarında küçük tümsekler.
void _snowCap(GPx px, int x, int y, int w) {
  px.r(x, y, w, 1, _snow);
  if (w >= 4) {
    px.p(x + 1, y - 1, _snow);
    px.p(x + w - 2, y - 1, _white);
  }
}

// ── Kedi köşesi ──

void _catTree(GPx px, GardenTime t) {
  final carpet = switch (t.season) {
    GardenSeason.spring => const Color(0xFF8CC08A),
    GardenSeason.summer => const Color(0xFF6FA8DC),
    GardenSeason.autumn => const Color(0xFFC9783A),
    GardenSeason.winter => const Color(0xFFB84A5A),
  };
  // Taban.
  px.r(2, 29, 16, 4, carpet);
  px.r(2, 29, 16, 1, _lt(carpet));
  px.r(2, 32, 16, 1, _dk(carpet));
  // Sisal direk.
  const rope = Color(0xFFC8A46A), ropeDk = Color(0xFFA07E48);
  px.r(8, 11, 4, 18, rope);
  for (var y = 12; y < 29; y += 2) {
    px.r(8, y, 4, 1, ropeDk);
  }
  px.r(11, 11, 1, 18, ropeDk);
  // Orta raf ve sallanan oyuncak.
  px.r(1, 17, 9, 3, carpet);
  px.r(1, 17, 9, 1, _lt(carpet));
  px.r(1, 19, 9, 1, _dk(carpet));
  px.r(3, 20, 1, 3, _woodDk);
  px.ellipse(3.5, 24, 1.5, 1.2, _pink);
  px.p(3, 23, _lt(_pink));
  // Üstte yuva.
  px.r(5, 4, 11, 8, carpet);
  px.r(5, 4, 11, 1, _lt(carpet));
  px.r(15, 5, 1, 7, _dk(carpet));
  px.ellipse(10.5, 8.5, 2.5, 2, const Color(0xFF3A2A3E));
  px.p(9, 7, const Color(0xFF5A4A5E));

  if (t.winter) {
    _snowCap(px, 5, 3, 11);
    _snowCap(px, 1, 16, 9);
    px.r(2, 28, 5, 1, _snow);
    if (t.christmas) {
      px.r(9, 5, 3, 1, _red);
      px.p(10, 6, _red);
      px.p(10, 5, _glow);
    }
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(7, 3, _leafO);
    px.p(8, 3, _leafR);
    px.p(14, 28, _leafY);
  } else if (_is(t, GardenSeason.spring)) {
    px.p(14, 3, _pink);
    px.p(13, 3, _greenLt);
    px.p(3, 28, _leafY);
  }
}

void _catBed(GPx px, GardenTime t) {
  final main = switch (t.season) {
    GardenSeason.spring => const Color(0xFFE08AA8),
    GardenSeason.summer => const Color(0xFF5A9AD8),
    GardenSeason.autumn => const Color(0xFFC9783A),
    GardenSeason.winter => const Color(0xFFC23A48),
  };
  px.ellipse(8, 4.5, 7, 3.5, _dk(main, .18));
  px.ellipse(8, 4, 7, 3, main);
  px.ellipse(8, 4, 5, 2, const Color(0xFFF4E8D8));
  px.ellipse(8, 4.4, 3.5, 1.2, const Color(0xFFE2D2BE));
  if (_is(t, GardenSeason.autumn)) {
    // Ekose: kenarda koyu çizgiler.
    for (final x in [2, 5, 11, 14]) {
      px.p(x, 6, _dk(main, .4));
    }
  }
  if (t.winter) {
    // Beyaz kürk kenar.
    for (var x = 3; x <= 12; x++) {
      px.p(x, 1, x.isEven ? _white : _snow);
    }
    px.p(2, 2, _white);
    px.p(13, 2, _white);
  } else {
    // Yün yumağı.
    final yarn = _is(t, GardenSeason.summer) ? _red : const Color(0xFF7A9AD8);
    px.ellipse(11, 4, 1.4, 1.1, yarn);
    px.p(10, 3, _lt(yarn));
  }
}

void _foodBowl(GPx px, GardenTime t) {
  const bowl = Color(0xFFD9483B);
  px.r(2, 1, 4, 1, t.winter ? _snow : const Color(0xFF9A6A3A));
  px.p(3, 1, t.winter ? _white : const Color(0xFFC08A50));
  px.r(1, 2, 6, 1, _lt(bowl));
  px.r(1, 3, 6, 1, bowl);
  px.r(2, 4, 4, 1, _dk(bowl));
  px.p(3, 3, _white);
  px.p(4, 3, _white);
}

// ── Süsler ──

void _gnome(GPx px, GardenTime t, int variant) {
  final hat = variant.isOdd ? const Color(0xFF3F6FC8) : const Color(0xFFD9364A);
  final shirt =
      variant.isOdd ? const Color(0xFFD9364A) : const Color(0xFF3F6FC8);
  const skin = Color(0xFFF2C8A0);
  // Gövde, kemer, çizmeler.
  px.r(1, 8, 7, 3, shirt);
  px.r(2, 10, 5, 1, _woodDk);
  px.p(4, 10, _leafY);
  px.r(2, 11, 2, 1, _woodDk);
  px.r(5, 11, 2, 1, _woodDk);
  px.p(1, 9, skin);
  px.p(7, 9, skin);
  // Yüz ve sakal.
  px.r(3, 7, 3, 1, skin);
  px.p(4, 7, const Color(0xFFE0907A));
  px.rows(4, 8, [5, 3], _white);
  px.p(2, 8, _snowSh);
  // Sivri şapka.
  px.rows(4, 1, [1, 1, 3, 3, 5, 7], hat);
  px.p(3, 4, _lt(hat));
  px.r(5, 5, 1, 1, _dk(hat));
  if (t.winter) {
    px.p(4, 1, _snow);
    px.p(1, 6, _snow);
    px.p(7, 6, _white);
    px.r(3, 6, 2, 1, _snow);
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(7, 8, _leafO);
  } else if (_is(t, GardenSeason.spring)) {
    px.p(7, 8, _pink);
  }
}

void _flamingo(GPx px, GardenTime t) {
  const pink = Color(0xFFF28AB0), pinkDk = Color(0xFFD9708A);
  // Tek ayak üstünde, öteki büklü.
  px.r(5, 11, 1, 6, pinkDk);
  px.p(6, 12, pinkDk);
  px.p(7, 12, pinkDk);
  px.p(7, 13, pinkDk);
  // Gövde ve kanat.
  px.ellipse(5, 9, 3.5, 2.2, pink);
  px.r(3, 8, 4, 2, const Color(0xFFE0708F));
  px.p(1, 8, pinkDk);
  // S boyun ve baş.
  px.p(7, 7, pink);
  px.p(8, 6, pink);
  px.p(8, 5, pink);
  px.p(7, 4, pink);
  px.r(6, 2, 2, 2, pink);
  px.p(7, 2, _coal);
  px.p(5, 3, _coal);
  px.p(5, 2, _cream);
  if (t.winter) {
    px.p(7, 6, _red);
    px.p(8, 7, _red);
    px.p(8, 8, _dk(_red));
    px.r(3, 7, 4, 1, _snow);
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(3, 16, _leafO);
    px.p(7, 16, _leafR);
  } else if (_is(t, GardenSeason.spring)) {
    px.p(2, 16, _greenLt);
    px.p(2, 15, _leafY);
  }
}

void _birdBath(GPx px, GardenTime t) {
  // Ayak ve kaide.
  px.r(3, 13, 8, 2, _stone);
  px.r(3, 14, 8, 1, _stoneDk);
  px.r(5, 8, 4, 5, _stone);
  px.r(5, 8, 1, 5, _stoneLt);
  px.r(8, 8, 1, 5, _stoneDk);
  // Çanak.
  px.r(2, 4, 10, 1, _stoneLt);
  px.r(1, 5, 12, 2, _stone);
  px.r(3, 7, 8, 1, _stoneDk);
  final w = t.winter ? _ice : _water;
  px.r(3, 5, 8, 1, w);
  px.p(4, 5, t.winter ? _white : _waterLt);
  if (t.winter) {
    _snowCap(px, 2, 4, 3);
    _snowCap(px, 9, 4, 3);
    px.r(3, 12, 3, 1, _snow);
  } else {
    if (_is(t, GardenSeason.autumn)) px.p(8, 5, _leafO);
    // Kenarda kuş.
    final bird = _is(t, GardenSeason.summer)
        ? const Color(0xFF3F7FD8)
        : const Color(0xFF8A5A3A);
    px.r(9, 3, 2, 1, bird);
    px.p(10, 2, bird);
    px.p(11, 2, _leafY);
    px.p(10, 3, _lt(bird));
    if (_is(t, GardenSeason.spring)) px.p(5, 12, _pink);
  }
}

void _sundial(GPx px, GardenTime t) {
  px.r(3, 11, 8, 2, _stone);
  px.r(3, 12, 8, 1, _stoneDk);
  px.r(5, 7, 4, 4, _stone);
  px.r(5, 7, 1, 4, _stoneLt);
  px.r(8, 7, 1, 4, _stoneDk);
  px.ellipse(7, 5, 5.5, 2, _stoneDk);
  px.ellipse(7, 4.6, 5, 1.6, t.winter ? _snow : _stoneLt);
  if (!t.winter) {
    for (final (x, y) in [(3, 4), (5, 3), (9, 3), (11, 4)]) {
      px.p(x, y, _stoneDk);
    }
    // Gölge çizgisi.
    px.r(8, 5, 3, 1, _stone);
  }
  // Pirinç gösterge.
  const brass = Color(0xFFC89A3A);
  px.r(7, 1, 1, 4, brass);
  px.r(8, 3, 1, 2, _dk(brass));
  px.p(7, 1, _lt(brass));
  if (_is(t, GardenSeason.spring) || _is(t, GardenSeason.summer)) {
    px.p(5, 9, _green);
    px.p(5, 10, _greenDk);
    px.p(9, 8, _greenLt);
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(10, 10, _leafO);
  }
}

void _stoneLantern(GPx px, GardenTime t) {
  // Taban, sütun, platform.
  px.r(1, 17, 8, 2, _stone);
  px.r(1, 18, 8, 1, _stoneDk);
  px.r(2, 16, 6, 1, _stoneLt);
  px.r(4, 11, 2, 5, _stone);
  px.p(4, 11, _stoneLt);
  px.r(2, 10, 6, 1, _stoneLt);
  // Işık kutusu.
  px.r(3, 7, 4, 3, _stone);
  if (t.dark) {
    px.lit(4, 7, 2, 3, _glow);
    px.lit(4, 8, 2, 1, _glowHot);
  } else {
    px.r(4, 7, 2, 3, const Color(0xFF4A3E36));
    px.p(4, 7, const Color(0xFF6A5A4A));
  }
  // Kalkık saçaklı çatı.
  px.r(1, 6, 8, 1, _stoneDk);
  px.r(2, 5, 6, 1, _stone);
  px.p(1, 5, _stoneDk);
  px.p(8, 5, _stoneDk);
  px.r(3, 4, 4, 1, _stone);
  px.r(4, 3, 2, 1, _stoneLt);
  px.r(4, 2, 2, 1, _stone);
  if (t.winter) {
    px.r(3, 3, 4, 1, _snow);
    px.r(4, 2, 2, 1, _white);
    px.p(2, 4, _snow);
    px.p(7, 4, _snow);
    px.r(2, 9, 1, 1, _snow);
  } else {
    px.p(2, 16, _greenDk);
    px.p(7, 17, _green);
    if (_is(t, GardenSeason.autumn)) px.p(6, 16, _leafR);
  }
}

void _catStatue(GPx px, GardenTime t) {
  const m = Color(0xFFB8BCC4), mLt = Color(0xFFDDE0E6), mDk = Color(0xFF7E838C);
  // Kaide.
  px.r(1, 17, 12, 4, _stone);
  px.r(1, 17, 12, 1, _stoneLt);
  px.r(1, 20, 12, 1, _stoneDk);
  // Oturan kedi.
  px.ellipse(7, 13, 4, 3.8, m);
  px.r(6, 10, 2, 6, mLt);
  px.ellipse(7, 6, 3.5, 3, m);
  px.p(4, 1, m);
  px.r(4, 2, 2, 1, m);
  px.p(10, 1, m);
  px.r(9, 2, 2, 1, m);
  px.p(4, 2, mDk);
  px.p(10, 2, mDk);
  px.p(5, 6, mDk);
  px.p(9, 6, mDk);
  px.p(7, 7, mDk);
  px.r(5, 16, 2, 1, mLt);
  px.r(8, 16, 2, 1, mLt);
  // Kuyruk patilerin önüne kıvrılır.
  px.r(10, 15, 2, 1, m);
  px.p(12, 14, m);
  px.p(11, 16, mDk);
  px.r(10, 12, 1, 3, mDk);
  if (t.winter) {
    px.r(5, 3, 5, 1, _snow);
    px.p(6, 2, _white);
    _snowCap(px, 1, 17, 4);
    px.r(10, 17, 3, 1, _snow);
    if (t.christmas) {
      px.r(5, 9, 5, 1, _red);
      px.p(8, 10, _red);
    }
  } else if (_is(t, GardenSeason.spring)) {
    px.p(2, 16, _pink);
    px.p(2, 15, _lt(_pink));
    px.p(3, 16, _green);
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(11, 16, _leafO);
    px.p(2, 16, _leafY);
  } else {
    px.p(3, 16, _green);
    px.p(12, 16, _greenDk);
  }
}

void _pinwheel(GPx px, GardenTime t) {
  final (a, b) = t.christmas
      ? (_red, const Color(0xFF2F8A3A))
      : switch (t.season) {
          GardenSeason.spring => (_pink, const Color(0xFFF2D04A)),
          GardenSeason.summer => (
              const Color(0xFFD9483B),
              const Color(0xFF4F8FD8)
            ),
          GardenSeason.autumn => (
              const Color(0xFFE0822A),
              const Color(0xFF9A5A2A)
            ),
          GardenSeason.winter => (const Color(0xFF8FC8F0), _white),
        };
  px.r(3, 7, 1, 8, _woodLt);
  px.r(4, 8, 1, 7, _wood);
  // Dört kanat, kıvrık yüzleri açık tonda.
  px.r(1, 1, 3, 3, a);
  px.r(4, 1, 3, 3, b);
  px.r(4, 4, 3, 3, a);
  px.r(1, 4, 3, 3, b);
  px.p(1, 1, _lt(a));
  px.p(2, 2, _lt(a));
  px.p(6, 1, _lt(b));
  px.p(5, 2, _lt(b));
  px.p(6, 6, _lt(a));
  px.p(5, 5, _lt(a));
  px.p(1, 6, _lt(b));
  px.p(2, 5, _lt(b));
  px.r(3, 3, 2, 2, const Color(0xFFF2D04A));
  px.p(3, 3, _white);
  if (t.winter) {
    px.r(2, 14, 4, 1, _snow);
  } else {
    px.p(2, 14, _green);
    px.p(5, 14, _greenDk);
  }
}

void _birdFeeder(GPx px, GardenTime t) {
  px.r(5, 12, 2, 11, _wood);
  px.r(5, 12, 1, 11, _woodLt);
  px.r(4, 22, 4, 1, _woodDk);
  // Tepsi ve tohum kutusu.
  px.r(2, 11, 8, 1, _woodDk);
  px.r(3, 8, 6, 3, _woodLt);
  px.r(4, 8, 4, 3, const Color(0xFFE8DCB8));
  px.r(4, 9, 4, 2, const Color(0xFFD8B060));
  px.p(5, 10, _leafB);
  px.p(7, 9, _leafB);
  // Çatı.
  const roof = Color(0xFFB8432A);
  px.rows(6, 3, [2, 4, 6, 8, 10], roof);
  px.r(1, 7, 10, 1, _dk(roof));
  px.p(5, 4, _lt(roof));
  // Kuş tepede.
  final (body, breast) = switch (t.season) {
    GardenSeason.winter => (const Color(0xFF8A5A3A), const Color(0xFFD9483B)),
    GardenSeason.spring => (const Color(0xFF3F7FD8), const Color(0xFFF2D04A)),
    GardenSeason.summer => (const Color(0xFFE8C23A), const Color(0xFFF4E08A)),
    GardenSeason.autumn => (const Color(0xFF9A6A3A), const Color(0xFFD8B890)),
  };
  if (t.winter) {
    px.rows(6, 3, [2, 4], _snow);
    px.p(1, 6, _snow);
    px.p(10, 6, _snow);
  }
  px.r(4, 2, 2, 1, body);
  px.p(6, 1, body);
  px.p(5, 2, breast);
  px.p(7, 1, _leafO);
  px.p(3, 2, _dk(body));
}

void _firePit(GPx px, GardenTime t) {
  // Taş halka ve kül.
  px.ellipse(10, 8, 8.5, 2.5, _stone);
  for (var x = 2; x <= 18; x += 3) {
    px.p(x, 8, _stoneDk);
    px.p(x + 1, 7, _stoneLt);
  }
  px.ellipse(10, 7.5, 6.5, 1.5, const Color(0xFF3A3030));
  // Odunlar.
  px.r(6, 7, 8, 1, _woodDk);
  px.line(7, 6, 12, 8, _wood);
  // Alev (karanlıkta kendi ışığıyla).
  void f(num x, num y, num w, num h, Color c) =>
      t.dark ? px.lit(x, y, w, h, c) : px.r(x, y, w, h, c);
  const o = Color(0xFFE0822A), y = Color(0xFFF2D04A);
  f(10, 1, 1, 1, o);
  f(9, 2, 2, 1, o);
  f(9, 3, 3, 1, o);
  f(8, 4, 5, 1, o);
  f(8, 5, 5, 1, o);
  f(9, 6, 3, 1, o);
  f(10, 3, 1, 1, y);
  f(9, 4, 3, 2, y);
  f(10, 5, 1, 1, _glowHot);
  if (t.dark) px.lit(13, 2, 1, 1, _glow);
  if (t.winter) {
    px.r(2, 7, 3, 1, _snow);
    px.r(16, 7, 2, 1, _snow);
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(2, 10, _leafO);
  }
}

void _hammock(GPx px, GardenTime t) {
  // Direkler.
  for (final x in [2, 36]) {
    px.r(x, 3, 2, 18, _wood);
    px.r(x, 3, 1, 18, _woodLt);
    px.r(x - 1, 20, 4, 1, _woodDk);
    px.r(x, 2, 2, 1, _woodDk);
  }
  // İpler.
  px.line(4, 5, 8, 10, _cream);
  px.line(35, 5, 31, 10, _cream);
  final (a, b) = t.christmas
      ? (_red, const Color(0xFF2F8A3A))
      : switch (t.season) {
          GardenSeason.spring => (const Color(0xFF6FB86A), _cream),
          GardenSeason.summer => (const Color(0xFFD9483B), _white),
          GardenSeason.autumn => (
              const Color(0xFFD9822B),
              const Color(0xFF8A5A2A)
            ),
          GardenSeason.winter => (const Color(0xFF4F8FD8), _white),
        };
  for (var x = 8; x <= 31; x++) {
    final u = (x - 19.5) / 11.5;
    final sag = (4 * (1 - u * u)).round();
    final c = (x ~/ 3).isEven ? a : b;
    px.r(x, 10 + sag, 1, 3, c);
    px.p(x, 12 + sag, _dk(c, .2));
    if (t.winter && x > 9 && x < 30) px.p(x, 9 + sag, _snow);
  }
  if (_is(t, GardenSeason.autumn)) {
    px.p(15, 12, _leafY);
    px.p(22, 13, _leafR);
  } else if (!t.winter) {
    // Yastık.
    px.r(9, 9, 3, 2, _white);
    px.p(9, 10, _snowSh);
  }
}

void _windmill(GPx px, GardenTime t) {
  const body = Color(0xFFF0E2C4), bodyDk = Color(0xFFD8C6A0);
  // Kule (aşağı doğru genişler).
  for (var y = 22; y <= 54; y++) {
    final half = 5 + (y - 22) * 3 ~/ 32;
    px.r(17 - half, y, half * 2, 1, body);
    px.r(17 + half - 2, y, 2, 1, bodyDk);
    if (y % 6 == 0) px.r(17 - half, y, half * 2, 1, bodyDk);
  }
  px.r(9, 50, 16, 5, _stone);
  px.r(9, 50, 16, 1, _stoneLt);
  px.r(9, 54, 16, 1, _stoneDk);
  // Kapı ve pencere.
  px.r(15, 46, 4, 8, _wood);
  px.r(16, 45, 2, 1, _wood);
  px.r(15, 46, 1, 8, _woodLt);
  px.p(18, 50, _leafY);
  if (t.dark) {
    px.lit(16, 32, 2, 4, _glow);
  } else {
    px.r(16, 32, 2, 4, const Color(0xFF3E6A9A));
    px.p(16, 32, const Color(0xFF8FC0E8));
  }
  // Başlık.
  const cap = Color(0xFF8A3A2A);
  px.rows(17, 16, [4, 8, 10, 12, 14, 14], cap);
  px.r(11, 17, 3, 1, _lt(cap));
  // Kanatlar (dönme yönünde birer yelken bezi).
  const cloth = Color(0xFFF4EEDC);
  px.r(17, 2, 1, 15, _woodDk);
  px.r(18, 3, 3, 12, cloth);
  px.r(20, 3, 1, 12, _wood);
  px.r(18, 17, 15, 1, _woodDk);
  px.r(19, 18, 12, 3, cloth);
  px.r(19, 20, 12, 1, _wood);
  px.r(17, 18, 1, 15, _woodDk);
  px.r(14, 19, 3, 12, cloth);
  px.r(14, 19, 1, 12, _wood);
  px.r(2, 17, 15, 1, _woodDk);
  px.r(4, 14, 12, 3, cloth);
  px.r(4, 14, 12, 1, _wood);
  for (var i = 5; i < 15; i += 3) {
    px.r(18, i, 2, 1, _wood);
    px.r(31 - i + 3, 18, 1, 2, _wood);
    px.r(15, 34 - i, 2, 1, _wood);
    px.r(i, 15, 1, 2, _wood);
  }
  px.ellipse(17.5, 17.5, 1.6, 1.6, _woodDk);
  px.p(17, 17, _woodLt);
  // Mevsim.
  if (t.winter) {
    px.rows(17, 16, [4, 8], _snow);
    px.r(7, 54, 4, 1, _snow);
    px.r(23, 54, 4, 1, _snow);
    px.r(10, 49, 5, 1, _snow);
    if (t.christmas) {
      px.ellipse(17, 42, 2, 2, const Color(0xFF2F8A3A));
      px.p(17, 42, body);
      px.p(16, 44, _red);
      px.p(18, 44, _red);
    }
  } else if (_is(t, GardenSeason.spring)) {
    for (final (x, c) in [(6, _pink), (8, _leafY), (26, _pink), (28, _white)]) {
      px.p(x, 54, _green);
      px.p(x, 53, c);
    }
  } else if (_is(t, GardenSeason.summer)) {
    px.ellipse(7, 53, 2.5, 1.6, _green);
    px.ellipse(27, 53, 2.5, 1.6, _greenDk);
    px.p(6, 52, _greenLt);
  } else {
    px.ellipse(27, 53, 2.2, 1.6, const Color(0xFFE0822A));
    px.p(27, 51, _green);
    px.ellipse(6, 53, 2.4, 1.5, const Color(0xFFE0C060));
    px.r(4, 53, 5, 1, const Color(0xFFC0A040));
  }
}

const _heart = [
  '.XX..XX.',
  'XXXXXXXX',
  'XXXXXXXX',
  '.XXXXXX.',
  '..XXXX..',
  '...XX...',
];

void _heartBench(GPx px, GardenTime t) {
  const paint = Color(0xFFF4E8D8);
  final heart = _is(t, GardenSeason.spring) ? _pink : _red;
  // Ayaklar ve oturak.
  for (final x in [3, 21]) {
    px.r(x, 12, 2, 5, _woodDk);
  }
  px.r(1, 11, 24, 2, _wood);
  px.r(1, 11, 24, 1, _woodLt);
  // Sırtlık.
  px.r(3, 2, 2, 9, _wood);
  px.r(21, 2, 2, 9, _wood);
  px.r(3, 2, 20, 1, _woodLt);
  px.r(5, 3, 16, 7, paint);
  px.r(5, 9, 16, 1, _dk(paint, .12));
  for (var y = 0; y < _heart.length; y++) {
    for (var x = 0; x < 8; x++) {
      if (_heart[y][x] == 'X') px.p(9 + x, 3 + y, heart);
    }
  }
  px.p(10, 4, _lt(heart));
  if (t.winter) {
    _snowCap(px, 3, 1, 20);
    px.r(2, 10, 9, 1, _snow);
    px.r(16, 10, 7, 1, _snow);
    if (t.christmas) {
      for (var x = 4; x < 22; x += 2) {
        px.p(x, 2, x % 4 == 0 ? const Color(0xFF2F8A3A) : _red);
      }
    }
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(6, 10, _leafO);
    px.p(18, 10, _leafR);
    px.p(14, 16, _leafY);
  }
}

void _heartFlowerBed(GPx px, GardenTime t) {
  final (a, b) = switch (t.season) {
    GardenSeason.spring => (_pink, _white),
    GardenSeason.summer => (_red, const Color(0xFFF28AA0)),
    GardenSeason.autumn => (const Color(0xFFE0822A), _leafY),
    GardenSeason.winter => (_red, _red),
  };
  bool inHeart(double x, double y) {
    final u = (x - 12.5) / 10.5, v = -(y - 7.6) / 5.3;
    final q = u * u + v * v - 1;
    return q * q * q - u * u * v * v * v <= 0;
  }

  for (var y = 1; y <= 12; y++) {
    for (var x = 1; x <= 24; x++) {
      if (!inHeart(x + .5, y + .5)) continue;
      final edge = !inHeart(x - .5, y + .5) ||
          !inHeart(x + 1.5, y + .5) ||
          !inHeart(x + .5, y - .5) ||
          !inHeart(x + .5, y + 1.5);
      if (edge) {
        px.p(x, y, (x + y).isEven ? _stoneLt : _stone);
        continue;
      }
      if (t.winter) {
        px.p(x, y, (x * 3 + y) % 7 == 0 ? _snowSh : _snow);
        if ((x * 5 + y * 3) % 11 == 0) {
          px.p(x, y, b);
          px.p(x - 1, y, _greenDk);
        }
        continue;
      }
      px.p(x, y, (x + y * 2) % 4 == 0 ? _greenDk : _green);
      if ((x + y * 2) % 3 == 0) {
        px.p(x, y, (x ~/ 2 + y).isEven ? a : b);
      }
    }
  }
  if (!t.winter) {
    px.p(8, 4, _lt(a));
    px.p(16, 4, _lt(a));
  }
}

void _bunting(GPx px, GardenTime t) {
  for (final x in [2, 36]) {
    px.r(x, 2, 2, 17, _wood);
    px.r(x, 2, 1, 17, _woodLt);
    px.r(x, 1, 2, 1, _leafY);
    if (t.winter) px.r(x, 1, 2, 1, _snow);
  }
  final colors = t.christmas
      ? const [Color(0xFFD9364A), Color(0xFF2F8A3A), Color(0xFFE8C23A)]
      : switch (t.season) {
          GardenSeason.spring => const [
              Color(0xFFF28AB0),
              Color(0xFFF2D04A),
              Color(0xFF8CD0A8),
              Color(0xFFB89AE0),
            ],
          GardenSeason.summer => const [
              Color(0xFFD9483B),
              Color(0xFF4F8FD8),
              Color(0xFFF2D04A),
              Color(0xFF4FA040),
            ],
          GardenSeason.autumn => const [
              Color(0xFFD9822B),
              Color(0xFF8A5A2A),
              Color(0xFFE8B83A),
              Color(0xFFB8432A),
            ],
          GardenSeason.winter => const [
              Color(0xFF8FC8F0),
              Color(0xFFFFFFFF),
              Color(0xFF4F8FD8),
            ],
        };
  int sagAt(int x) {
    final u = (x - 19.5) / 15.5;
    return 4 + (4 * (1 - u * u)).round();
  }

  for (var x = 4; x <= 35; x++) {
    px.p(x, sagAt(x), _cream);
  }
  var i = 0;
  for (var x = 6; x <= 32; x += 4, i++) {
    final y = sagAt(x + 1);
    final c = colors[i % colors.length];
    px.r(x, y + 1, 3, 2, c);
    px.p(x + 1, y + 3, c);
    px.p(x + 1, y + 4, _dk(c, .15));
    px.p(x, y + 1, _lt(c));
  }
}

// ── Mevsimlik ──

void _snowCat(GPx px, GardenTime t) {
  const scarf = Color(0xFFD9364A);
  if (!t.winter) {
    // Kış dışında eriyip su birikintisine döner.
    px.ellipse(8, 13, 6.5, 1.3, _waterLt);
    px.r(4, 13, 3, 1, _water);
    px.ellipse(8, 11.5, 3.5, 1.8, _snowSh);
    px.r(6, 10, 3, 1, _snow);
    px.r(5, 11, 6, 1, scarf);
    px.p(10, 12, _dk(scarf));
    px.p(3, 13, _coal);
    px.p(12, 12, _coal);
    return;
  }
  px.ellipse(8, 11, 5.5, 3.5, _snow);
  px.r(9, 12, 4, 2, _snowSh);
  px.ellipse(8, 6, 4, 3, _snow);
  px.r(10, 7, 2, 1, _snowSh);
  px.p(5, 2, _snow);
  px.r(5, 3, 2, 1, _snow);
  px.p(11, 2, _snow);
  px.r(10, 3, 2, 1, _snow);
  px.p(5, 3, _pink);
  px.p(11, 3, _pink);
  px.p(6, 6, _coal);
  px.p(10, 6, _coal);
  px.p(8, 7, _pink);
  px.r(2, 7, 3, 1, _woodDk);
  px.r(12, 7, 3, 1, _woodDk);
  px.r(5, 9, 7, 1, scarf);
  px.r(10, 10, 1, 2, scarf);
  px.p(10, 11, _dk(scarf));
  // Kuyruk.
  px.r(13, 12, 2, 1, _snow);
  px.p(14, 11, _snow);
  px.p(8, 12, _coal);
}

void _sled(GPx px, GardenTime t) {
  const runner = Color(0xFFB83A3A);
  px.r(2, 8, 13, 1, runner);
  px.p(15, 7, runner);
  px.p(16, 6, runner);
  px.p(16, 5, runner);
  px.p(15, 4, _dk(runner));
  for (final x in [4, 8, 12]) {
    px.p(x, 7, _woodDk);
  }
  px.r(2, 5, 13, 2, _wood);
  px.r(2, 5, 13, 1, _woodLt);
  for (final x in [5, 9, 13]) {
    px.p(x, 5, _woodDk);
  }
  if (t.winter) {
    _snowCap(px, 3, 4, 9);
    if (t.christmas) {
      px.r(6, 2, 4, 2, _red);
      px.r(7, 2, 1, 2, _leafY);
      px.p(7, 1, _leafY);
      px.p(8, 1, _leafY);
    }
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(6, 4, _leafO);
    px.p(10, 4, _leafR);
  }
}

void _jackLantern(GPx px, GardenTime t) {
  const o = Color(0xFFE0822A), rib = Color(0xFFB85A1A);
  px.ellipse(5, 5.5, 4, 3, o);
  px.r(3, 3, 1, 6, rib);
  px.r(6, 3, 1, 6, rib);
  px.p(2, 4, _lt(o));
  px.r(4, 1, 2, 2, const Color(0xFF5A7A2A));
  px.p(5, 1, _woodDk);
  final face = t.dark ? _glow : const Color(0xFF4A2A10);
  void f(num x, num y, num w, num h) =>
      t.dark ? px.lit(x, y, w, h, face) : px.r(x, y, w, h, face);
  f(2, 5, 2, 1);
  f(3, 4, 1, 1);
  f(6, 5, 2, 1);
  f(6, 4, 1, 1);
  f(3, 7, 4, 1);
  if (t.dark) px.lit(4, 6, 2, 1, _glowHot);
  px.p(4, 7, o);
  if (t.winter) {
    px.r(3, 3, 1, 1, _snow);
    px.r(6, 3, 1, 1, _snow);
    px.r(4, 2, 2, 1, _snow);
  }
}

void _leafPile(GPx px, GardenTime t) {
  final cols = switch (t.season) {
    GardenSeason.autumn => const [_leafO, _leafR, _leafY, _leafB],
    GardenSeason.winter => const [_leafB, _leafO, _leafB, _leafR],
    _ => const [_leafB, _leafO, Color(0xFF6A7A3A), _leafB],
  };
  for (var y = 1; y <= 8; y++) {
    for (var x = 1; x <= 16; x++) {
      final u = (x + .5 - 9) / 7.5, v = (y + .5 - 4.8) / 3.2;
      if (u * u + v * v > 1) continue;
      px.p(x, y, cols[(x * 7 + y * 13) % 4]);
    }
  }
  px.p(6, 3, _lt(cols[0]));
  px.p(11, 4, _lt(cols[2]));
  if (t.winter) {
    for (var y = 2; y <= 4; y++) {
      for (var x = 3; x <= 14; x++) {
        final u = (x + .5 - 9) / 7.5, v = (y + .5 - 4.8) / 3.2;
        if (u * u + v * v > 1) continue;
        px.p(x, y, (x + y) % 5 == 0 ? _snowSh : _snow);
      }
    }
  } else if (_is(t, GardenSeason.autumn)) {
    // Sapı yukarı bakan yaprak.
    px.p(9, 1, _leafR);
    px.p(9, 0, _woodDk);
  }
}

void _tulipBed(GPx px, GardenTime t) {
  // Ahşap çerçeveli toprak.
  px.r(1, 7, 22, 1, const Color(0xFF6B4428));
  px.r(1, 8, 22, 1, _woodDk);
  px.r(1, 6, 1, 3, _wood);
  px.r(22, 6, 1, 3, _wood);
  if (t.winter) {
    px.r(2, 6, 20, 2, _snow);
    px.r(4, 7, 5, 1, _snowSh);
    px.p(9, 5, _snow);
    px.p(15, 5, _white);
    return;
  }
  const tulips = [
    Color(0xFFD9364A),
    Color(0xFFF2C23A),
    Color(0xFFF28AB0),
    Color(0xFF9A6AD8),
  ];
  var i = 0;
  for (var x = 3; x <= 21; x += 3, i++) {
    if (_is(t, GardenSeason.autumn)) {
      px.r(x, 5, 1, 2, _leafB);
      px.p(x - 1, 6, _leafO);
      continue;
    }
    px.r(x, 4, 1, 3, _green);
    px.p(x - 1, 6, _greenDk);
    px.p(x + 1, 5, _greenLt);
    final c = tulips[i % 4];
    px.r(x - 1, 3, 3, 1, c);
    px.p(x - 1, 2, c);
    px.p(x + 1, 2, c);
    px.p(x, 2, _dk(c, .15));
    px.p(x - 1, 3, _lt(c));
  }
}

void _parasol(GPx px, GardenTime t) {
  final (a, b) = t.christmas
      ? (_red, _white)
      : switch (t.season) {
          GardenSeason.spring => (const Color(0xFF6FC8A8), _white),
          GardenSeason.summer => (const Color(0xFFD9483B), _white),
          GardenSeason.autumn => (const Color(0xFFD9822B), _cream),
          GardenSeason.winter => (const Color(0xFF4F8FD8), _white),
        };
  // Ayak ve direk.
  px.r(9, 23, 6, 2, _stoneDk);
  px.r(9, 23, 6, 1, _stone);
  px.r(11, 8, 2, 15, const Color(0xFFD8D8D8));
  px.r(12, 8, 1, 15, const Color(0xFF9A9AA0));
  // Çizgili kubbe ve dalgalı saçak.
  const widths = [4, 10, 14, 18, 20, 22, 22];
  for (var r = 0; r < widths.length; r++) {
    final w = widths[r], x0 = 12 - w ~/ 2;
    for (var x = x0; x < x0 + w; x++) {
      final c = ((x - 1) ~/ 4).isEven ? a : b;
      px.p(x, 2 + r, r == 0 ? _lt(c) : c);
    }
  }
  for (var x = 1; x < 23; x += 4) {
    final c = ((x - 1) ~/ 4).isEven ? a : b;
    px.r(x + 1, 9, 2, 1, _dk(c, .15));
  }
  px.r(11, 1, 2, 1, _woodDk);
  if (t.winter) {
    px.rows(12, 2, [4, 10, 14], _snow);
    px.p(5, 4, _snowSh);
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(8, 3, _leafR);
    px.p(15, 4, _leafY);
  }
}

void _kiddiePool(GPx px, GardenTime t) {
  const ring = Color(0xFF4F8FD8);
  px.ellipse(13, 6.5, 11.5, 4, _dk(ring, .25));
  for (var y = 1; y <= 10; y++) {
    for (var x = 1; x <= 24; x++) {
      final u = (x + .5 - 13) / 11.5, v = (y + .5 - 6) / 4;
      if (u * u + v * v > 1) continue;
      px.p(x, y, (x ~/ 3).isEven ? ring : _white);
    }
  }
  final w = t.winter ? _ice : _water;
  px.ellipse(13, 5.6, 8.8, 2.6, w);
  if (t.winter) {
    px.line(8, 5, 11, 6, _white);
    px.line(15, 4, 17, 5, _white);
    px.r(4, 3, 4, 1, _snow);
    px.r(17, 2, 5, 1, _snow);
  } else {
    px.r(7, 4, 3, 1, _waterLt);
    px.r(14, 6, 4, 1, _waterLt);
    px.p(11, 7, _waterDk);
    if (_is(t, GardenSeason.autumn)) {
      px.p(9, 6, _leafO);
      px.p(15, 4, _leafR);
    }
  }
  // Lastik ördek.
  const duck = Color(0xFFF2D04A);
  px.r(16, 5, 3, 1, duck);
  px.r(17, 4, 2, 1, duck);
  px.p(19, 4, _leafO);
  px.p(18, 4, _coal);
  px.p(16, 6, _dk(duck, .2));
}
