// Market süslerinin (kedi köşesi, süsler, mevsimlikler) yan ve arka
// görünümleri. Ön çizimler: garden_decor_shop.dart.

part of 'garden_side_decor.dart';

void _catBed(GPx px, int dir, GardenTime t) {
  final main = switch (t.season) {
    GardenSeason.spring => const Color(0xFFE08AA8),
    GardenSeason.summer => const Color(0xFF5A9AD8),
    GardenSeason.autumn => const Color(0xFFC9783A),
    GardenSeason.winter => const Color(0xFFC23A48),
  };
  const pad = Color(0xFFF4E8D8), padDk = Color(0xFFE2D2BE);
  final yarn = _is(t, GardenSeason.summer) ? _mRed : const Color(0xFF7A9AD8);
  px.ellipse(8, 4.5, 7, 3.5, _dk(main, .18));
  px.ellipse(8, 4, 7, 3, main);
  if (dir == 1) {
    // Yüksek sırt solda, alçak giriş sağda.
    px.ellipse(9.4, 4.2, 4.8, 2, pad);
    px.ellipse(9.8, 4.6, 3.3, 1.2, padDk);
    px.r(1, 2, 3, 4, main);
    px.r(2, 1, 3, 1, _lt(main));
    px.r(1, 2, 1, 3, _lt(main));
    px.r(4, 2, 1, 4, _dk(main));
    px.r(13, 4, 2, 2, _lt(main, .2));
    if (!t.winter) {
      px.r(7, 3, 2, 2, yarn);
      px.p(7, 3, _lt(yarn));
      px.p(9, 5, yarn);
      px.p(10, 5, yarn);
    }
  } else {
    // Sırt izleyiciye döner: minderin yalnız üst kenarı görünür.
    px.ellipse(8, 2.6, 5, 1.4, pad);
    px.r(1, 4, 14, 2, main);
    px.r(2, 3, 12, 1, _lt(main));
    px.r(2, 6, 12, 1, _dk(main, .18));
    px.r(4, 7, 8, 1, _dk(main));
    for (final x in const [4, 8, 11]) {
      px.r(x, 4, 1, 3, _dk(main));
    }
    if (!t.winter) {
      px.r(4, 2, 2, 1, yarn);
      px.p(4, 1, _lt(yarn));
    }
  }
  if (_is(t, GardenSeason.autumn)) {
    for (final x in dir == 1 ? const [3, 7, 12] : const [2, 6, 13]) {
      px.p(x, 6, _dk(main, .4));
    }
  }
  if (t.winter) {
    // Beyaz kürk kenar sırtı izler.
    if (dir == 1) {
      px.r(2, 1, 3, 1, _white);
      px.r(1, 2, 1, 2, _snow);
      for (var x = 5; x <= 12; x++) {
        px.p(x, 1, x.isEven ? _white : _snow);
      }
    } else {
      for (var x = 2; x <= 13; x++) {
        px.p(x, 3, x.isEven ? _white : _snow);
      }
    }
  }
}

void _foodBowl(GPx px, int dir, GardenTime t) {
  const bowl = Color(0xFFD9483B);
  final food = t.winter ? _snow : const Color(0xFF9A6A3A);
  final foodHi = t.winter ? _white : const Color(0xFFC08A50);
  if (dir == 1) {
    // Kabın önü sağda: pati etiketi kenardan görünür, mama sırta yığılı.
    px.r(1, 1, 4, 1, food);
    px.p(2, 1, foodHi);
    px.r(1, 2, 6, 1, _lt(bowl));
    px.r(1, 3, 6, 1, bowl);
    px.r(5, 3, 2, 1, _white);
    px.r(1, 4, 5, 1, _dk(bowl));
  } else {
    // Arkada etiket yok; dökme ağız ve kalın dip halkası.
    px.r(3, 1, 3, 1, food);
    px.p(5, 1, foodHi);
    px.r(1, 2, 6, 1, _lt(bowl));
    px.r(1, 3, 6, 1, _dk(bowl, .12));
    px.p(1, 3, bowl);
    px.r(2, 4, 4, 1, _mCream);
    px.p(5, 4, _dk(_mCream));
  }
}

void _gnome(GPx px, int dir, GardenTime t, int variant) {
  const red = Color(0xFFD9364A), blue = Color(0xFF3F6FC8);
  final hat = variant.isOdd ? blue : red, shirt = variant.isOdd ? red : blue;
  final pal = {
    'h': hat,
    'H': _lt(hat),
    'D': _dk(hat),
    'c': shirt,
    'C': _dk(shirt),
    's': const Color(0xFFF2C8A0),
    'n': const Color(0xFFE0907A),
    'w': _white,
    'W': _snowSh,
    'b': _mWoodDk,
    'y': _mLeafY,
    'k': _coal,
  };
  _map(
      px,
      1,
      1,
      dir == 1
          ? const [
              'h......',
              '.hh....',
              '.Hhh...',
              '.Hhhh..',
              '.hhhhD.',
              'hhhhhhD',
              '.Wssksn',
              '.cwwww.',
              '.ccswww',
              '.bbbby.',
              '..bbbb.',
            ]
          : const [
              '...h...',
              '...h...',
              '..Hhh..',
              '..HhD..',
              '.HhhhD.',
              'hhhhhhD',
              '..WwW..',
              '.cWwWc.',
              'sccCccs',
              '.bbbbb.',
              '.bb.bb.',
            ],
      pal);
  if (t.winter) {
    px.p(dir == 1 ? 1 : 4, 1, _snow);
    px.r(1, 6, 3, 1, _snow);
    px.p(7, 6, _white);
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(dir == 1 ? 2 : 6, 8, _mLeafO);
  } else if (_is(t, GardenSeason.spring)) {
    px.p(dir == 1 ? 6 : 1, dir == 1 ? 10 : 8, _mPink);
  }
}

void _flamingo(GPx px, int dir, GardenTime t) {
  const pink = Color(0xFFF28AB0), pinkDk = Color(0xFFD9708A);
  const wing = Color(0xFFE0708F);
  if (dir == 1) {
    // Sağa bakar: bir ayak geride büklü, boyun S çizip öne uzanır.
    px.r(4, 11, 1, 6, pinkDk);
    px.p(5, 16, pinkDk);
    px.p(3, 12, pinkDk);
    px.p(2, 12, pinkDk);
    px.p(2, 13, pinkDk);
    px.ellipse(4, 9.5, 3.4, 2, pink);
    px.r(2, 9, 3, 1, wing);
    px.r(2, 10, 2, 1, wing);
    px.p(1, 8, pinkDk);
    px.p(7, 8, pink);
    px.p(7, 7, pink);
    px.p(6, 6, pink);
    px.p(5, 5, pink);
    px.p(5, 4, pink);
    px.r(5, 2, 2, 2, pink);
    px.p(5, 2, _lt(pink));
    px.p(6, 2, _coal);
    px.p(7, 3, _mCream);
    px.p(8, 4, _coal);
  } else {
    // Sırtından: yuvarlak gövde, ortada kuyruk tüyleri, yüz yok.
    px.r(2, 11, 1, 6, pinkDk);
    px.r(7, 11, 1, 6, pinkDk);
    px.p(5, 7, pink);
    px.p(6, 6, pink);
    px.p(6, 5, pink);
    px.p(5, 4, pink);
    px.r(4, 2, 2, 2, pink);
    px.p(4, 2, _lt(pink));
    px.ellipse(5, 9, 3.8, 2.4, pink);
    px.r(1, 8, 3, 2, wing);
    px.r(6, 8, 3, 2, wing);
    px.r(4, 9, 2, 2, _lt(pink, .5));
    px.p(4, 11, _lt(pink, .5));
    px.p(5, 11, pinkDk);
  }
  final feet = dir == 1 ? 3 : 4;
  if (t.winter) {
    if (dir == 1) {
      px.p(5, 5, _mRed);
      px.p(6, 6, _mRed);
      px.p(4, 6, _dk(_mRed));
    } else {
      px.p(6, 5, _mRed);
      px.p(6, 6, _mRed);
      px.p(7, 7, _dk(_mRed));
    }
    px.r(2, dir == 1 ? 8 : 7, 3, 1, _snow);
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(feet, 16, _mLeafO);
    px.p(feet + 2, 16, _mLeafR);
  } else if (_is(t, GardenSeason.spring)) {
    px.p(feet, 16, _mGreenLt);
    px.p(feet, 15, _mLeafY);
  }
}

void _sundial(GPx px, int dir, GardenTime t) {
  const brass = Color(0xFFC89A3A);
  px.r(3, 11, 8, 2, _mStone);
  px.r(3, 12, 8, 1, _mStoneDk);
  px.r(5, 7, 4, 4, _mStone);
  px.r(5, 7, 1, 4, _mStoneLt);
  px.r(8, 7, 1, 4, _mStoneDk);
  px.ellipse(7, 5, 5.5, 2, _mStoneDk);
  px.ellipse(7, 4.6, 5, 1.6, t.winter ? _snow : _mStoneLt);
  if (dir == 1) {
    // Gösterge yandan: sağa yatan üçgen yelken.
    if (!t.winter) {
      for (final (x, y) in const [(3, 5), (7, 6), (11, 5), (10, 3)]) {
        px.p(x, y, _mStoneDk);
      }
      px.r(9, 5, 2, 1, _mStone);
    }
    px.r(4, 1, 1, 4, _lt(brass));
    px.r(5, 2, 1, 3, brass);
    px.r(6, 3, 1, 2, brass);
    px.r(7, 4, 2, 1, _dk(brass));
    // Kaidenin yanında kabartma halka.
    px.r(6, 9, 2, 1, _mStoneDk);
  } else {
    // Gösterge arkadan: dik sırtı bize dönük, tabla rakamsız kenarıyla.
    if (!t.winter) {
      for (final (x, y) in const [(2, 5), (4, 6), (9, 6), (12, 5)]) {
        px.p(x, y, _mStoneDk);
      }
    }
    px.r(6, 1, 2, 5, brass);
    px.r(6, 1, 1, 5, _lt(brass));
    px.p(6, 6, _dk(brass));
    px.p(7, 6, _dk(brass));
    // Ustanın künyesi.
    px.r(6, 8, 2, 2, brass);
    px.p(7, 9, _dk(brass));
  }
  if (_is(t, GardenSeason.spring) || _is(t, GardenSeason.summer)) {
    if (dir == 1) {
      px.p(4, 10, _mGreen);
      px.p(3, 10, _mGreenDk);
      px.p(8, 10, _mGreenLt);
    } else {
      px.p(9, 10, _mGreen);
      px.p(9, 9, _mGreenLt);
      px.p(10, 10, _mGreenDk);
    }
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(dir == 1 ? 4 : 3, 10, _mLeafO);
  }
}

void _catStatue(GPx px, int dir, GardenTime t) {
  const m = Color(0xFFB8BCC4), mLt = Color(0xFFDDE0E6), mDk = Color(0xFF7E838C);
  px.r(1, 17, 12, 4, _mStone);
  px.r(1, 17, 12, 1, _mStoneLt);
  px.r(1, 20, 12, 1, _mStoneDk);
  if (dir == 1) {
    // Oturan kedi profilden: sırt solda, göğüs ve burun sağda.
    _map(px, 1, 1, const [
      '......l..l..',
      '.....lmm.mm.',
      '.....lmmmmm.',
      '....lmmmmmm.',
      '....lmmmkmmk',
      '....lmmmmmmd',
      '.....dmmmmd.',
      '....lmmmmd..',
      '...lmmmmll..',
      '..lmmmmmll..',
      '..lmmmmmll..',
      '.lmmmddmll..',
      '.lmmdmmdml..',
      '.lmmdmmdml..',
      'l.mmmmmdmll.',
      'lmmmmmmdmmmd',
    ], {
      'l': mLt,
      'm': m,
      'd': mDk,
      'k': mDk
    });
    px.r(5, 18, 4, 2, _mStoneDk);
    px.r(5, 18, 3, 1, _mStoneLt);
  } else {
    // Sırtından: düz kulaklar, omurga çizgisi, kaideden sarkan kuyruk.
    _map(px, 1, 1, const [
      '...l.....m..',
      '...lm...mm..',
      '...lmmmmmm..',
      '..lmmmmmmmd.',
      '..lmmmmmmmd.',
      '..lmmmmmmmd.',
      '...mmmmmmd..',
      '....dmmmd...',
      '...lmmdmmd..',
      '..lmmmdmmmd.',
      '..lmmmdmmmd.',
      '.lmmmmdmmmmd',
      '.lmmmmdmmmmd',
      '.lmmmmmmmmmd',
      '.lmmmmmmmmmd',
      '..dmmmmmmmd.',
    ], {
      'l': mLt,
      'm': m,
      'd': mDk
    });
    px.r(7, 15, 2, 4, mLt);
    px.r(8, 15, 1, 4, mDk);
    px.r(8, 19, 2, 1, m);
    px.p(10, 18, mLt);
  }
  if (t.winter) {
    if (dir == 1) {
      px.r(6, 3, 5, 1, _snow);
      px.p(7, 2, _white);
      px.r(3, 10, 2, 1, _snow);
      px.r(10, 17, 3, 1, _snow);
    } else {
      px.r(5, 3, 5, 1, _snow);
      px.p(8, 2, _white);
      _capM(px, 1, 17, 4);
      px.r(11, 17, 2, 1, _snow);
    }
    if (t.christmas) {
      if (dir == 1) {
        px.r(6, 8, 5, 1, _mRed);
        px.p(10, 9, _mRed);
      } else {
        px.r(5, 8, 5, 1, _mRed);
        px.p(6, 9, _mRed);
        px.p(8, 9, _mRed);
      }
    }
  } else if (_is(t, GardenSeason.spring)) {
    px.p(12, 16, _mPink);
    px.p(12, 15, _lt(_mPink));
    px.p(11, 16, _mGreen);
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(dir == 1 ? 2 : 11, 16, _mLeafO);
    px.p(12, 16, _mLeafY);
  } else {
    px.p(1, 16, _mGreen);
    px.p(12, 16, _mGreenDk);
  }
}

/// Fırıldağın mevsimlik kanat renkleri (garden_anim_art.dart ile aynı).
(Color, Color) _pinwheelCols(GardenTime t) => t.christmas
    ? (_mRed, const Color(0xFF2F8A3A))
    : switch (t.season) {
        GardenSeason.spring => (_mPink, const Color(0xFFF2D04A)),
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

void _pinwheel(GPx px, int dir, GardenTime t) {
  final (a, b) = _pinwheelCols(t);
  if (dir == 1) {
    // Çark yandan ince bir şerit; göbek pimi sağa çıkar.
    px.r(3, 3, 1, 12, _mWoodLt);
    px.r(2, 5, 1, 10, _mWood);
    px.r(4, 1, 2, 3, a);
    px.r(4, 4, 2, 3, b);
    px.p(4, 1, _lt(a));
    px.p(4, 6, _lt(b));
    px.p(5, 2, _dk(a));
    px.p(5, 5, _dk(b));
    px.r(4, 3, 3, 1, const Color(0xFFF2D04A));
    px.p(6, 3, _white);
  } else {
    // Arkadan: kanatların koyu sırtı, çubuk göbeğe kadar önde.
    px.r(1, 1, 3, 3, _dk(b, .16));
    px.r(4, 1, 3, 3, _dk(a, .16));
    px.r(4, 4, 3, 3, _dk(b, .16));
    px.r(1, 4, 3, 3, _dk(a, .16));
    px.p(3, 1, b);
    px.p(6, 3, a);
    px.p(4, 6, b);
    px.p(1, 4, a);
    px.r(3, 3, 1, 12, _mWoodLt);
    px.r(4, 3, 1, 12, _mWood);
    px.r(3, 3, 2, 1, _mWoodDk);
  }
  if (t.winter) {
    px.r(dir == 1 ? 1 : 2, 14, 4, 1, _snow);
  } else {
    px.p(dir == 1 ? 1 : 2, 14, dir == 1 ? _mGreenDk : _mGreenLt);
    px.p(dir == 1 ? 4 : 5, 14, _mGreen);
    if (dir == 2) px.p(5, 13, _mGreenLt);
  }
}

void _birdFeeder(GPx px, int dir, GardenTime t) {
  const roof = Color(0xFFB8432A);
  final (body, breast) = switch (t.season) {
    GardenSeason.winter => (const Color(0xFF8A5A3A), const Color(0xFFD9483B)),
    GardenSeason.spring => (const Color(0xFF3F7FD8), const Color(0xFFF2D04A)),
    GardenSeason.summer => (const Color(0xFFE8C23A), const Color(0xFFF4E08A)),
    GardenSeason.autumn => (const Color(0xFF9A6A3A), const Color(0xFFD8B890)),
  };
  px.r(5, 12, 2, 11, _mWood);
  px.r(5, 12, 1, 11, _mWoodLt);
  px.r(4, 22, 4, 1, _mWoodDk);
  if (dir == 1) {
    // Tepsi sağa (öne) uzanır, kapalı ahşap yanak ve düz mahyalı çatı.
    px.r(2, 11, 9, 1, _mWoodDk);
    px.r(3, 7, 5, 4, _mWood);
    px.r(3, 7, 1, 4, _mWoodLt);
    px.r(3, 9, 5, 1, _mWoodDk);
    px.p(8, 10, const Color(0xFFD8B060));
    px.r(1, 3, 9, 1, _lt(roof));
    px.r(1, 4, 9, 3, roof);
    px.r(1, 5, 9, 1, _dk(roof, .16));
    px.r(1, 7, 9, 1, _dk(roof));
    for (final (x, y) in const [(3, 4), (7, 4), (5, 6), (9, 6)]) {
      px.p(x, y, _dk(roof));
    }
    if (t.winter) {
      px.r(1, 3, 9, 1, _snow);
      px.r(1, 4, 5, 1, _white);
      px.p(8, 4, _snowSh);
    }
    // Tepsinin ucunda yemlenen kuş.
    px.r(9, 9, 2, 2, body);
    px.p(9, 10, breast);
    px.p(10, 8, _dk(body));
    px.p(8, 10, _mLeafO);
  } else {
    // Arka tahtası kapalı; havalandırma deliği ve kuşun sırtı.
    px.r(2, 11, 8, 1, _mWoodDk);
    px.r(3, 8, 6, 3, _mWood);
    px.r(3, 8, 1, 3, _mWoodLt);
    px.r(6, 8, 1, 3, _mWoodDk);
    px.p(8, 9, _mWoodDk);
    px.r(2, 11, 3, 1, _mWoodLt);
    px.rows(6, 3, const [2, 4, 6, 8, 10], roof);
    px.r(1, 7, 10, 1, _dk(roof));
    px.r(5, 5, 1, 2, _dk(roof, .16));
    px.r(7, 6, 1, 1, _dk(roof, .16));
    px.p(5, 4, _lt(roof));
    if (t.winter) {
      px.rows(6, 3, const [2, 4], _snow);
      px.p(1, 6, _snow);
      px.p(10, 6, _snow);
    }
    px.r(5, 1, 2, 2, body);
    px.p(6, 1, _lt(body));
    px.r(5, 3, 1, 2, _dk(body));
  }
}

void _snowCat(GPx px, int dir, GardenTime t) {
  const scarf = Color(0xFFD9364A);
  if (!t.winter) {
    // Erimiş hâli: atkı ve kömürler başka yana dağılır.
    if (dir == 1) {
      px.ellipse(8, 13, 5.5, 1.3, _mWaterLt);
      px.r(9, 13, 3, 1, _mWater);
      px.ellipse(7, 11, 3, 2.4, _snowSh);
      px.r(5, 9, 3, 1, _snow);
      px.r(4, 11, 6, 1, scarf);
      px.p(4, 12, _dk(scarf));
      px.p(3, 12, scarf);
      px.p(12, 12, _coal);
      px.p(9, 10, _mPink);
    } else {
      px.ellipse(8, 13, 6.5, 1.3, _mWaterLt);
      px.r(8, 13, 4, 1, _mWater);
      px.ellipse(8, 11.2, 3.8, 2.2, _snowSh);
      px.r(6, 9, 4, 1, _snow);
      px.p(6, 8, _snow);
      px.p(9, 8, _snow);
      px.r(5, 11, 6, 1, scarf);
      px.r(7, 12, 1, 2, scarf);
      px.p(9, 12, _dk(scarf));
    }
    return;
  }
  if (dir == 1) {
    // Profilden: burun sağda, kuyruk solda kalkık.
    px.r(1, 9, 1, 3, _snow);
    px.p(2, 8, _white);
    px.r(1, 12, 3, 1, _snow);
    px.ellipse(7, 11, 5, 3.5, _snow);
    px.r(8, 12, 3, 2, _snowSh);
    px.r(11, 13, 2, 1, _snow);
    px.ellipse(9, 6, 3.8, 3, _snow);
    px.r(11, 7, 1, 1, _snowSh);
    px.p(7, 2, _snow);
    px.r(6, 3, 3, 1, _snow);
    px.p(11, 2, _snow);
    px.r(10, 3, 2, 1, _snowSh);
    px.p(7, 3, _mPink);
    px.p(10, 6, _coal);
    px.p(12, 6, _snow);
    px.p(13, 6, _mPink);
    px.r(12, 7, 3, 1, _mWoodDk);
    px.r(5, 9, 7, 1, scarf);
    px.r(4, 10, 1, 2, scarf);
    px.p(3, 11, _dk(scarf));
  } else {
    // Sırtından: yüz yok, atkı düğümü ve kuyruk ortada.
    px.ellipse(8, 11, 5.5, 3.5, _snow);
    px.r(10, 12, 3, 2, _snowSh);
    px.ellipse(8, 6, 4, 3, _snow);
    px.r(10, 6, 2, 2, _snowSh);
    px.p(5, 2, _snow);
    px.r(5, 3, 2, 1, _snow);
    px.p(11, 2, _snow);
    px.r(10, 3, 2, 1, _snow);
    px.p(3, 7, _mWoodDk);
    px.p(13, 7, _mWoodDk);
    px.r(5, 9, 7, 1, scarf);
    px.p(7, 10, scarf);
    px.p(9, 10, scarf);
    px.p(6, 11, _dk(scarf));
    px.p(10, 11, _dk(scarf));
    px.r(8, 11, 1, 3, _snowSh);
    px.r(7, 11, 1, 2, _white);
    px.r(9, 13, 2, 1, _white);
    px.p(11, 12, _white);
  }
}

void _jackLantern(GPx px, int dir, GardenTime t) {
  const o = Color(0xFFE0822A), rib = Color(0xFFB85A1A);
  const stem = Color(0xFF5A7A2A);
  px.ellipse(5, 5.5, 4, 3, o);
  px.p(2, 4, _lt(o));
  final face = t.dark ? _mGlow : const Color(0xFF4A2A10);
  if (dir == 1) {
    // Yüz sağa bakar: göz ve ağız yalnız kenardan.
    px.r(2, 4, 1, 4, rib);
    px.r(4, 3, 1, 6, rib);
    px.r(3, 2, 2, 1, stem);
    px.p(5, 1, _mWoodDk);
    px.p(4, 1, stem);
    _f(px, t, 7, 4, 1, 2, face);
    _f(px, t, 6, 5, 1, 1, face);
    _f(px, t, 6, 7, 2, 1, face);
    if (t.dark) px.lit(8, 5, 1, 1, _mGlowHot);
  } else {
    // Sırt: oyuk yok, tam dilimler ve kıvrık sap.
    px.r(2, 4, 1, 4, rib);
    px.r(4, 3, 1, 6, rib);
    px.r(5, 3, 1, 6, _lt(o, .15));
    px.r(7, 4, 1, 4, rib);
    px.r(5, 1, 2, 2, stem);
    px.p(4, 1, _mWoodDk);
    px.p(7, 2, stem);
    px.p(3, 3, stem);
    // Kapağın aralığından sızan ışık.
    if (t.dark) px.lit(4, 3, 3, 1, _mGlow);
  }
  if (t.winter) {
    px.p(3, 3, _snow);
    px.p(dir == 1 ? 6 : 7, 3, _snow);
    px.r(4, 2, 2, 1, _snow);
  }
}

void _parasol(GPx px, int dir, GardenTime t) {
  final (a, b) = t.christmas
      ? (_mRed, _white)
      : switch (t.season) {
          GardenSeason.spring => (const Color(0xFF6FC8A8), _white),
          GardenSeason.summer => (const Color(0xFFD9483B), _white),
          GardenSeason.autumn => (const Color(0xFFD9822B), _mCream),
          GardenSeason.winter => (const Color(0xFF4F8FD8), _white),
        };
  const pole = Color(0xFFD8D8D8), poleDk = Color(0xFF9A9AA0);
  px.r(9, 23, 6, 2, _mStoneDk);
  px.r(9, 23, 6, 1, _mStone);
  px.r(11, 8, 2, 15, pole);
  px.r(12, 8, 1, 15, poleDk);
  if (dir == 1) {
    // Şemsiye öne, sağa eğik; açma kolu direğin önünde.
    px.r(13, 16, 2, 1, poleDk);
    px.p(14, 17, _mWoodDk);
    const spans = [
      (8, 4),
      (5, 10),
      (4, 14),
      (2, 18),
      (2, 20),
      (1, 21),
      (1, 22)
    ];
    for (var r = 0; r < spans.length; r++) {
      final (x0, w) = spans[r];
      for (var x = x0; x < x0 + w; x++) {
        // Sağa doğru aşağı kayan kubbe.
        final dy = x >= 17 ? 2 : (x >= 9 ? 1 : 0);
        final c = ((x + r ~/ 3) ~/ 5).isEven ? a : b;
        px.p(x, 1 + r + dy, r == 0 ? _lt(c) : c);
      }
    }
    for (var x = 2; x < 23; x += 5) {
      final dy = x >= 17 ? 2 : (x >= 9 ? 1 : 0);
      px.r(x, 8 + dy, 2, 1, _dk((x ~/ 5).isEven ? a : b, .15));
    }
    px.r(9, 1, 2, 1, _mWoodDk);
    if (t.winter) {
      px.r(6, 2, 7, 1, _snow);
      px.r(5, 3, 7, 1, _snow);
      px.p(12, 4, _snowSh);
    }
  } else {
    // Arkadan: kubbenin sırtı daha yüksek, dilimler tepede birleşir.
    const widths = [4, 10, 14, 18, 20, 22, 22, 22, 20];
    for (var r = 0; r < widths.length; r++) {
      final w = widths[r], x0 = 12 - w ~/ 2;
      for (var x = x0; x < x0 + w; x++) {
        final u = (x + .5 - 12) / (w / 2);
        final slice = ((u + 1) * 3.5).floor();
        final c = slice.isOdd ? a : b;
        px.p(x, 2 + r, r == 0 ? _lt(c) : (r == 8 ? _dk(c, .15) : c));
      }
    }
    // Bağlama kurdelesi.
    px.r(11, 11, 2, 1, _dk(a));
    px.p(10, 12, a);
    px.p(13, 12, a);
    px.r(11, 1, 2, 1, _mWoodDk);
    if (t.winter) {
      px.rows(12, 2, const [4, 10, 14, 10], _snow);
      px.p(18, 4, _snowSh);
    }
  }
  if (_is(t, GardenSeason.autumn)) {
    px.p(dir == 1 ? 7 : 15, 4, _mLeafR);
    px.p(dir == 1 ? 13 : 8, 5, _mLeafY);
  }
}

void _kiddiePool(GPx px, int dir, GardenTime t) {
  const ring = Color(0xFF4F8FD8), duck = Color(0xFFF2D04A);
  px.ellipse(13, 6.5, 11.5, 4, _dk(ring, .25));
  for (var y = 1; y <= 10; y++) {
    for (var x = 1; x <= 24; x++) {
      final u = (x + .5 - 13) / 11.5, v = (y + .5 - 6) / 4;
      if (u * u + v * v > 1) continue;
      px.p(x, y, ((x + (dir == 1 ? 1 : 2)) ~/ 3).isOdd ? ring : _white);
    }
  }
  px.ellipse(13, 5.6, 8.8, 2.6, t.winter ? _mIce : _mWater);
  if (t.winter) {
    px.line(8, 5, 10, 6, _white);
    px.line(17, 6, 19, 5, _white);
    px.r(dir == 1 ? 17 : 5, 2, 4, 1, _snow);
  } else {
    px.r(dir == 1 ? 6 : 15, 5, 3, 1, _mWaterLt);
    px.r(dir == 1 ? 16 : 12, 6, 4, 1, _mWaterLt);
    px.p(dir == 1 ? 18 : 17, 7, _mWaterDk);
    if (_is(t, GardenSeason.autumn)) {
      px.p(dir == 1 ? 17 : 14, 4, _mLeafO);
      px.p(dir == 1 ? 8 : 18, 6, _mLeafR);
    }
  }
  if (dir == 1) {
    // Ördek uzakta, sırtı dönük; şişirme sibobu solda.
    px.r(12, 3, 2, 1, duck);
    px.r(11, 4, 4, 2, duck);
    px.p(11, 4, _lt(duck));
    px.r(12, 5, 2, 1, _dk(duck, .2));
    px.r(2, 6, 2, 2, _mLeafO);
    px.p(2, 6, _lt(_mLeafO));
  } else {
    // Ördek sola yüzer; sibop ve yama önde.
    px.r(8, 5, 3, 1, duck);
    px.r(8, 4, 2, 1, duck);
    px.p(7, 4, _mLeafO);
    px.p(8, 4, _coal);
    px.p(10, 4, _dk(duck, .2));
    px.p(10, 6, _dk(duck, .2));
    px.r(12, 8, 2, 2, _mLeafO);
    px.p(12, 8, _lt(_mLeafO));
    px.r(18, 8, 2, 1, _mRed);
  }
}
