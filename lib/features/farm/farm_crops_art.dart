// Çiftlik ekin aşamaları (buğday, havuç, mısır, domates, çilek, balkabağı)
// ve tavuk animasyon kareleri.
//
// Tüm çizimler üstten-soldan ışıklı, koyu dış hatlı ve `t.soft` gün/mevsim
// gölgelemesine duyarlıdır. İmzalar ve sabitler sözleşmedir.

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import '../garden/garden_px.dart';
import '../garden/garden_time.dart';
import 'farm_rules.dart';

// ── Ortak palet ve yardımcılar ──

const _olPlant = Color(0xFF2E2018);
const _olBird = Color(0xFF3B2416);
const _eye = Color(0xFF1E120C);
const _shadow = Color(0x442E2018);

// Toprak tümsekleri (ekim aşaması 0).
const _soilDp = Color(0xFF3A2114);
const _soilDk = Color(0xFF54321E);
const _soilMd = Color(0xFF70462B);
const _soilLt = Color(0xFF8E5D3B);

// Kış kırağı parıltısı (dış hattı bozmadan üst yaprak/meyve iç kenarına konur).
const _frost = Color(0xFFD6EEFF);
const _frostHi = Color(0xFFF4FAFF);

// Genel yeşil yaprak tonları (filiz ve gövde).
const _leafDp = Color(0xFF184A22);
const _leafDk = Color(0xFF2A6F2E);
const _leafMd = Color(0xFF459E3D);
const _leafLt = Color(0xFF74CC54);
const _leafHi = Color(0xFFA8EE76);

// Buğday tonları.
const _strawDk = Color(0xFF9C7022);
const _strawMd = Color(0xFFC89832);
const _strawLt = Color(0xFFE4BC50);
const _earDp = Color(0xFF9A5F12);
const _earDk = Color(0xFFC4821A);
const _earMd = Color(0xFFEAB02A);
const _earLt = Color(0xFFFAD452);
const _earHi = Color(0xFFFFF094);

// Havuç tonları.
const _carDp = Color(0xFF9C360E);
const _carDk = Color(0xFFCC4E14);
const _carMd = Color(0xFFF2741C);
const _carLt = Color(0xFFFF9E3A);
const _carHi = Color(0xFFFFCC6C);

// Mısır tonları.
const _cobDk = Color(0xFFC48612);
const _cobMd = Color(0xFFF2BE22);
const _cobLt = Color(0xFFFFE24E);
const _cobHi = Color(0xFFFFF8A4);
const _huskDk = Color(0xFF4E7E2A);
const _huskLt = Color(0xFF8EC248);
const _tassel = Color(0xFFF0D478);
const _tasselDk = Color(0xFFBE923E);

// Domates tonları.
const _stakeDk = Color(0xFF644020);
const _stakeMd = Color(0xFF946438);
const _stakeLt = Color(0xFFC28E58);
const _tomDp = Color(0xFF84121C);
const _tomDk = Color(0xFFBC1E2A);
const _tomMd = Color(0xFFE82E3A);
const _tomLt = Color(0xFFFF686E);
const _tomHi = Color(0xFFFFC4C4);
const _tomFlw = Color(0xFFFFDC3C);
const _tomFlwHi = Color(0xFFFFF8A4);
const _tomFlwCtr = Color(0xFFD07C14);

// Çilek tonları.
const _sLeafDp = Color(0xFF144224);
const _sLeafDk = Color(0xFF206430);
const _sLeafMd = Color(0xFF368E3E);
const _sLeafLt = Color(0xFF60BC52);
const _sLeafHi = Color(0xFF90E274);
const _berDp = Color(0xFF820E24);
const _berDk = Color(0xFFBC1832);
const _berMd = Color(0xFFEC2848);
const _berLt = Color(0xFFFF6880);
const _berSeed = Color(0xFFFFEA8A);
const _whitePet = Color(0xFFFFFFFF);
const _whitePetSh = Color(0xFFD8E4F2);
const _whiteCtr = Color(0xFFFFD036);

// Balkabağı tonları.
const _pLeafDp = Color(0xFF16401E);
const _pLeafDk = Color(0xFF25642B);
const _pLeafMd = Color(0xFF3C8A36);
const _pLeafLt = Color(0xFF62B446);
const _pLeafHi = Color(0xFF92DA66);
const _pumpDp = Color(0xFF96340C);
const _pumpDk = Color(0xFFC45214);
const _pumpMd = Color(0xFFEC7C1E);
const _pumpLt = Color(0xFFFFAA38);
const _pumpHi = Color(0xFFFFDA78);
const _pFlwDk = Color(0xFFDC8214);
const _pFlw = Color(0xFFFFC828);
const _pFlwHi = Color(0xFFFFF490);
const _pStemDk = Color(0xFF3E521C);
const _pStemLt = Color(0xFF6A882C);

int _mod(int v, int n) => ((v % n) + n) % n;

// ═══════════════════════════════════════════════════════════════════════════
// 1. EKİNLER (28×24)
// ═══════════════════════════════════════════════════════════════════════════

/// Tarlanın üstüne çizilen ekin katmanı: tam kCropArtW × kCropArtH.
/// [crop] ekin kimliği (wheat, carrot, corn, tomato, strawberry, pumpkin),
/// [stage] 0..3 (cropStage). Alt kenar tarlanın toprağına oturur.
PixelCanvas paintCrop(String crop, int stage, GardenTime t) {
  final s = stage.clamp(0, 3);
  final px = GPx.size(kCropArtW, kCropArtH, t.soft);

  switch (crop) {
    case 'wheat':
      _paintWheat(px, s, t);
    case 'carrot':
      _paintCarrot(px, s, t);
    case 'corn':
      _paintCorn(px, s, t);
    case 'tomato':
      _paintTomato(px, s, t);
    case 'strawberry':
      _paintStrawberry(px, s, t);
    case 'pumpkin':
      _paintPumpkin(px, s, t);
    default:
      _paintGeneric(px, s, t);
  }

  if (t.winter) {
    _addWinterFrost(px, s, t);
  }

  return px.c;
}

/// Bir sırayı ayrı tuvalde çizip koyu dış hatla çevirir, sonra ana tuvale basar.
/// Arka-orta-ön sıralar arasında temiz derinlik ayrımı sağlar.
void _drawRowLayer(GPx dst, GardenTime t, void Function(GPx layer) draw) {
  final layer = GPx.size(kCropArtW, kCropArtH, t.soft);
  draw(layer);
  layer.outline(_olPlant);
  dst.blit(layer, 0, 0);
}

/// Ekim aşaması 0: 3 sıra küçük toprak tümseği ve türe özel tohum noktaları.
void _drawSeedMounds(
  GPx px, {
  required List<int> backXs,
  required List<int> midXs,
  required List<int> frontXs,
  required Color seed,
  required Color seedHi,
  bool wideSeed = false,
}) {
  void mound(int cx, int y, {required bool small}) {
    final w = small ? 3 : 4;
    final x0 = cx - w ~/ 2;
    px.r(x0, y, w, 1, _soilDp);
    px.r(x0, y - 1, w, 1, _soilDk);
    if (!small) {
      px.r(x0 + 1, y - 2, w - 2, 1, _soilMd);
      px.p(x0 + 1, y - 1, _soilLt);
    } else {
      px.p(cx, y - 1, _soilMd);
    }
    if (wideSeed) {
      px.p(cx - 1, y - 1, seedHi);
      px.p(cx, y - 1, seed);
    } else {
      px.p(cx, y - 1, seedHi);
      if (!small) px.p(cx + 1, y - 1, seed);
    }
  }

  for (final x in backXs) {
    mound(x, 14, small: true);
  }
  for (final x in midXs) {
    mound(x, 18, small: false);
  }
  for (final x in frontXs) {
    mound(x, 22, small: false);
  }
}

/// Kış mevsiminde koyu dış hattı bozmadan, bitkilerin üst iç kenarlarına
/// küçük buzlu kırağı ışıltısı ekler.
void _addWinterFrost(GPx px, int stage, GardenTime t) {
  final outlineVal = t.soft(_olPlant).toARGB32();
  final frostCol = t.soft(_frost).toARGB32();
  final frostHiCol = t.soft(_frostHi).toARGB32();
  final candidates = <(int, int)>[];

  for (var y = 2; y < kCropArtH - 2; y++) {
    for (var x = 2; x < kCropArtW - 2; x++) {
      final cur = px.c.pixel(x, y);
      if (cur.a == 0) continue;
      final curArgb = cur.toARGB32();
      if (curArgb == outlineVal ||
          curArgb == frostCol ||
          curArgb == frostHiCol) {
        continue;
      }
      if (stage == 0) {
        // Aşama 0'da dış hat yok: toprak tümseğinin üst yüzüne minik kırağı.
        if (px.c.pixel(x, y - 1).a == 0) {
          candidates.add((x, y));
        }
      } else {
        // Üstteki piksel dış hat ve onun üstü boşsa → bitkinin tepe iç kenarı!
        if (px.c.pixel(x, y - 1).toARGB32() == outlineVal &&
            px.c.pixel(x, y - 2).a == 0) {
          candidates.add((x, y));
        }
      }
    }
  }

  if (candidates.isEmpty) return;
  final want = stage == 0 ? 4 : 4 + stage * 2;
  final step = (candidates.length / want).ceil().clamp(1, candidates.length);
  var placed = 0;
  for (var i = 0; i < candidates.length && placed < want; i += step) {
    final (x, y) = candidates[i];
    px.p(x, y, placed.isEven ? _frostHi : _frost);
    placed++;
  }
}

// ── 1. Buğday (wheat) ──

void _paintWheat(GPx px, int stage, GardenTime t) {
  const backXs = [5, 10, 16, 21];
  const midXs = [4, 9, 14, 19, 24];
  const frontXs = [5, 11, 17, 23];

  if (stage == 0) {
    _drawSeedMounds(
      px,
      backXs: const [5, 11, 17, 22],
      midXs: const [4, 10, 16, 23],
      frontXs: const [5, 11, 17, 23],
      seed: const Color(0xFFE0BA58),
      seedHi: const Color(0xFFFFEA98),
    );
    return;
  }

  if (stage == 1) {
    void sprout(GPx g, int cx, int y, int h) {
      g.r(cx, y - h + 1, 1, h, _leafDk);
      g.p(cx - 1, y - h + 1, _leafMd);
      g.p(cx - 1, y - h, _leafLt);
      g.p(cx + 1, y - h + 2, _leafMd);
      g.p(cx, y - h, _leafHi);
    }

    _drawRowLayer(px, t, (g) {
      for (final x in const [5, 11, 17, 22]) {
        sprout(g, x, 14, 3);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in const [4, 10, 16, 23]) {
        sprout(g, x, 18, 4);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in const [5, 11, 17, 23]) {
        sprout(g, x, 22, 4);
      }
    });
    return;
  }

  if (stage == 2) {
    void clump(GPx g, int cx, int y, int h, int lean) {
      g.r(cx - 1, y - h + 2, 1, h - 1, _leafDk);
      g.r(cx, y - h + 1, 1, h, _leafMd);
      g.r(cx + 1, y - h + 3, 1, h - 2, _leafDp);
      g.p(cx - 2, y - h + 3, _leafMd);
      g.p(cx - 2, y - h + 2, _leafLt);
      g.p(cx + 2, y - h + 4, _leafDk);
      g.p(cx + 2, y - h + 3, _leafMd);
      g.p(cx + lean, y - h, _leafLt);
      g.p(cx + lean, y - h - 1, _leafHi);
    }

    _drawRowLayer(px, t, (g) {
      for (var i = 0; i < backXs.length; i++) {
        clump(g, backXs[i], 14, 6, i.isEven ? -1 : 0);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (var i = 0; i < midXs.length; i++) {
        clump(g, midXs[i], 18, 7, i.isEven ? 0 : 1);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (var i = 0; i < frontXs.length; i++) {
        clump(g, frontXs[i], 22, 7, i.isEven ? -1 : 1);
      }
    });
    return;
  }

  // Aşama 3 (OLGUN): Dolgun altın başaklar ve zengin saman demetleri!
  void stalk(GPx g, int cx, int y, int stemH, int tilt) {
    // Altın sap ve dipte dolgun saman yaprakları.
    g.r(cx, y - stemH, 1, stemH + 1, _strawMd);
    g.p(cx - 1, y, _strawDk);
    g.p(cx + 1, y, _strawDk);
    g.p(cx - 1, y - 1, _strawMd);
    g.p(cx - 2, y - 2, _strawLt);
    g.p(cx + 1, y - 2, _strawMd);
    g.p(cx - 1, y - 3, _strawLt);
    if (stemH >= 5) {
      g.p(cx + 1, y - 4, _strawMd);
      g.p(cx + 2, y - 3, _strawDk);
    }
    // Dolgun, hafif eğik altın buğday başağı.
    final ex = cx + tilt;
    final ey = y - stemH;
    g.p(ex, ey, _earDk);
    g.p(ex + 1, ey, _earDp);
    g.p(ex - 1, ey - 1, _earMd);
    g.p(ex, ey - 1, _earLt);
    g.p(ex + 1, ey - 1, _earDk);
    g.p(ex - 1, ey - 2, _earLt);
    g.p(ex, ey - 2, _earMd);
    g.p(ex + 1, ey - 2, _earDk);
    g.p(ex - 1, ey - 3, _earHi);
    g.p(ex, ey - 3, _earLt);
    g.p(ex + 1, ey - 3, _earMd);
    g.p(ex, ey - 4, _earHi);
    g.p(ex + tilt, ey - 5, _earLt);
  }

  _drawRowLayer(px, t, (g) {
    for (var i = 0; i < backXs.length; i++) {
      stalk(g, backXs[i], 14, 5, i.isEven ? 0 : 1);
    }
  });
  _drawRowLayer(px, t, (g) {
    for (var i = 0; i < midXs.length; i++) {
      stalk(g, midXs[i], 18, 6, i.isOdd ? 1 : 0);
    }
  });
  _drawRowLayer(px, t, (g) {
    for (var i = 0; i < frontXs.length; i++) {
      stalk(g, frontXs[i], 22, 6, i.isEven ? 0 : 1);
    }
  });
}

// ── 2. Havuç (carrot) ──

void _paintCarrot(GPx px, int stage, GardenTime t) {
  const backXs = [5, 11, 17, 23];
  const midXs = [8, 14, 20];
  const frontXs = [5, 11, 17, 23];

  if (stage == 0) {
    _drawSeedMounds(
      px,
      backXs: backXs,
      midXs: midXs,
      frontXs: frontXs,
      seed: const Color(0xFFC8A67A),
      seedHi: const Color(0xFFECD2AA),
    );
    return;
  }

  if (stage == 1) {
    void sprout(GPx g, int cx, int y, int h) {
      g.r(cx, y - h + 1, 1, h, _leafDk);
      g.p(cx - 1, y - h + 1, _leafLt);
      g.p(cx + 1, y - h + 1, _leafMd);
      g.p(cx - 1, y - h, _leafHi);
    }

    _drawRowLayer(px, t, (g) {
      for (final x in backXs) {
        sprout(g, x, 14, 3);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in midXs) {
        sprout(g, x, 18, 3);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in frontXs) {
        sprout(g, x, 22, 4);
      }
    });
    return;
  }

  if (stage == 2) {
    void plume(GPx g, int cx, int y, bool big) {
      final h = big ? 5 : 4;
      g.r(cx, y - h + 1, 1, h, _leafDk);
      g.p(cx - 1, y - 1, _leafMd);
      g.p(cx + 1, y - 1, _leafDk);
      g.r(cx - 2, y - h + 2, 2, 1, _leafMd);
      g.p(cx - 2, y - h + 1, _leafLt);
      g.r(cx + 1, y - h + 2, 2, 1, _leafDk);
      g.p(cx + 2, y - h + 1, _leafMd);
      g.p(cx - 1, y - h, _leafHi);
      g.p(cx, y - h, _leafLt);
      g.p(cx + 1, y - h, _leafMd);
    }

    _drawRowLayer(px, t, (g) {
      for (final x in backXs) {
        plume(g, x, 14, false);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in midXs) {
        plume(g, x, 18, true);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in frontXs) {
        plume(g, x, 22, true);
      }
    });
    return;
  }

  // Aşama 3 (OLGUN): Çapraz dizilimli 3 sırada topraktan taşan parlak turuncu
  // havuç başları + gür, tüylü yeşil yaprak demetleri!
  void ripeCarrot(GPx g, int cx, int y, {required bool small}) {
    if (small) {
      // Arka sıra: 3×3 turuncu havuç başı (ön yaprakların arasından net görünür).
      g.r(cx - 1, y - 3, 3, 2, _carMd);
      g.p(cx - 1, y - 3, _carHi);
      g.p(cx, y - 3, _carLt);
      g.p(cx + 1, y - 2, _carDk);
      g.p(cx, y - 1, _carDp);
    } else {
      // Orta & ön sıra: 4×3 tombul, parlak turuncu havuç omuzu.
      g.r(cx - 2, y - 2, 4, 2, _carMd);
      g.r(cx - 1, y, 2, 1, _carDk);
      g.p(cx - 2, y - 2, _carLt);
      g.p(cx - 1, y - 2, _carHi);
      g.p(cx, y - 2, _carLt);
      g.p(cx + 1, y - 2, _carDk);
      g.p(cx + 1, y - 1, _carDp);
      g.p(cx - 1, y - 1, _carLt);
      g.p(cx, y - 1, _carDk);
    }

    // Gür yeşil havuç yaprakları (dar sap tabanı → üstte yelpaze, böylece arka
    // sıradaki turuncu havuçları kapatmaz!).
    final top = small ? y - 4 : y - 3;
    g.p(cx, top, _leafDk);
    g.p(cx - 1, top - 1, _leafLt);
    g.p(cx, top - 1, _leafMd);
    g.p(cx + 1, top - 1, _leafDk);
    g.p(cx - 2, top - 2, _leafHi);
    g.p(cx - 1, top - 2, _leafLt);
    g.p(cx, top - 2, _leafMd);
    g.p(cx + 1, top - 2, _leafLt);
    g.p(cx + 2, top - 2, _leafDk);
    if (!small) {
      g.p(cx - 1, top - 3, _leafHi);
      g.p(cx + 1, top - 3, _leafMd);
    }
  }

  _drawRowLayer(px, t, (g) {
    for (final x in backXs) {
      ripeCarrot(g, x, 14, small: true);
    }
  });
  _drawRowLayer(px, t, (g) {
    for (final x in midXs) {
      ripeCarrot(g, x, 18, small: false);
    }
  });
  _drawRowLayer(px, t, (g) {
    for (final x in frontXs) {
      ripeCarrot(g, x, 22, small: false);
    }
  });
}

// ── 3. Mısır (corn) ──

void _paintCorn(GPx px, int stage, GardenTime t) {
  const backXs = [6, 14, 22];
  const midXs = [10, 18];
  const frontXs = [5, 13, 21];

  if (stage == 0) {
    _drawSeedMounds(
      px,
      backXs: backXs,
      midXs: const [5, 11, 17, 23],
      frontXs: frontXs,
      seed: _cobMd,
      seedHi: _cobHi,
    );
    return;
  }

  if (stage == 1) {
    // Temiz V biçimli dik mısır filizleri.
    void shoot(GPx g, int cx, int y, int h) {
      g.r(cx, y - h + 1, 1, h, _leafDk);
      g.p(cx, y - h, _leafHi);
      g.p(cx - 1, y - h + 2, _leafLt);
      g.p(cx - 1, y - h + 1, _leafHi);
      g.p(cx + 1, y - h + 2, _leafMd);
    }

    _drawRowLayer(px, t, (g) {
      for (final x in backXs) {
        shoot(g, x, 14, 4);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in const [5, 11, 17, 23]) {
        shoot(g, x, 18, 4);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in frontXs) {
        shoot(g, x, 22, 5);
      }
    });
    return;
  }

  if (stage == 2) {
    void stalk(GPx g, int cx, int y, int h) {
      g.r(cx, y - h, 2, h + 1, _leafDk);
      g.r(cx, y - h, 1, h + 1, _leafMd);
      g.r(cx - 2, y - h + 3, 2, 1, _leafLt);
      g.p(cx - 3, y - h + 4, _leafMd);
      g.r(cx + 2, y - h + 2, 2, 1, _leafMd);
      g.p(cx + 4, y - h + 3, _leafDk);
      g.r(cx - 2, y - 2, 2, 1, _leafMd);
      g.r(cx + 2, y - 3, 2, 1, _leafDk);
      g.p(cx, y - h - 1, _leafHi);
      g.p(cx + 1, y - h - 1, _leafLt);
    }

    _drawRowLayer(px, t, (g) {
      for (final x in backXs) {
        stalk(g, x, 14, 7);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in midXs) {
        stalk(g, x, 18, 8);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in frontXs) {
        stalk(g, x, 22, 9);
      }
    });
    return;
  }

  // Aşama 3 (OLGUN): Uzun mısır sapları, ince püsküller ve parlak sarı koçanlar!
  void ripeCorn(GPx g, int cx, int y, int h, bool cobLeft) {
    // Kalın yeşil sap.
    g.r(cx, y - h, 2, h + 1, _leafDk);
    g.r(cx, y - h, 1, h + 1, _leafMd);
    // Zarif, ince tepeli mısır püskülü (mantar şapkası olmadan).
    g.p(cx, y - h - 2, _tassel);
    g.p(cx, y - h - 1, _tassel);
    g.p(cx + 1, y - h - 1, _tasselDk);
    g.p(cx - 1, y - h - 1, _tassel);
    // Kemerli mısır yaprakları.
    g.r(cx - 2, y - h + 2, 2, 1, _leafLt);
    g.p(cx - 3, y - h + 3, _leafMd);
    g.r(cx + 2, y - h + 1, 2, 1, _leafMd);
    g.p(cx + 4, y - h + 2, _leafDk);
    g.p(cx - 2, y - 2, _leafMd);
    g.p(cx + 2, y - 2, _leafDk);

    // Ana büyük sarı mısır koçanı (gövdenin üst-ortasında, net görünür).
    final kx = cobLeft ? cx - 2 : cx + 2;
    final ky = y - h + 3;
    g.r(kx, ky, 2, 4, _cobMd);
    g.p(kx, ky, _cobHi);
    g.p(kx + 1, ky, _cobLt);
    g.p(kx, ky + 1, _cobLt);
    g.p(kx + 1, ky + 1, _cobDk);
    g.p(kx, ky + 2, _cobHi);
    g.p(kx + 1, ky + 2, _cobMd);
    g.p(kx, ky + 3, _huskLt);
    g.p(kx + 1, ky + 3, _huskDk);

    // Karşı yanda ikinci dolgun sarı koçan.
    final ox = cobLeft ? cx + 2 : cx - 2;
    final oy = y - h + 5;
    g.r(ox, oy, 2, 3, _cobMd);
    g.p(ox, oy, _cobHi);
    g.p(ox + 1, oy + 1, _cobDk);
    g.p(ox, oy + 2, _huskLt);
    g.p(ox + 1, oy + 2, _huskDk);
  }

  _drawRowLayer(px, t, (g) {
    for (var i = 0; i < backXs.length; i++) {
      ripeCorn(g, backXs[i], 14, 9, i.isEven);
    }
  });
  _drawRowLayer(px, t, (g) {
    for (var i = 0; i < midXs.length; i++) {
      ripeCorn(g, midXs[i], 18, 10, i.isOdd);
    }
  });
  _drawRowLayer(px, t, (g) {
    for (var i = 0; i < frontXs.length; i++) {
      ripeCorn(g, frontXs[i], 22, 10, i.isEven);
    }
  });
}

// ── 4. Domates (tomato — çiçek açar!) ──

void _paintTomato(GPx px, int stage, GardenTime t) {
  const backXs = [6, 14, 22];
  const midXs = [10, 18];
  const frontXs = [5, 13, 21];

  if (stage == 0) {
    _drawSeedMounds(
      px,
      backXs: backXs,
      midXs: const [10, 18],
      frontXs: frontXs,
      seed: const Color(0xFFE0CCA2),
      seedHi: const Color(0xFFFFF0CE),
    );
    return;
  }

  if (stage == 1) {
    // Dik, sevimli, yapraklı bebek domates fideleri.
    void seedling(GPx g, int cx, int y, int h) {
      g.r(cx, y - h + 1, 1, h, _leafDk);
      g.r(cx - 1, y - h, 3, 2, _leafMd);
      g.p(cx - 1, y - h, _leafHi);
      g.p(cx, y - h - 1, _leafLt);
      g.p(cx + 1, y - h + 1, _leafDk);
      if (h >= 4) {
        g.p(cx - 2, y - h + 1, _leafLt);
        g.p(cx + 2, y - h + 1, _leafMd);
      }
    }

    _drawRowLayer(px, t, (g) {
      for (final x in backXs) {
        seedling(g, x, 14, 3);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in midXs) {
        seedling(g, x, 18, 4);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in frontXs) {
        seedling(g, x, 22, 4);
      }
    });
    return;
  }

  if (stage == 2) {
    // Kazıklı domates asmaları + parlak küçük sarı domates çiçekleri!
    void floweringVine(GPx g, int cx, int y, int h) {
      g.r(cx, y - h - 2, 1, h + 3, _stakeMd);
      g.p(cx, y - h - 2, _stakeLt);
      g.p(cx, y - h - 1, _stakeDk);
      g.r(cx - 2, y - h + 2, 5, h - 2, _leafDk);
      g.r(cx - 1, y - h, 3, h - 1, _leafMd);
      g.p(cx - 2, y - h + 2, _leafLt);
      g.p(cx - 1, y - h, _leafHi);
      g.p(cx + 2, y - h + 3, _leafDp);
      g.p(cx - 2, y - 1, _leafDp);
      // 3 küçük sarı yıldız domates çiçeği.
      g.p(cx - 2, y - h + 1, _tomFlwHi);
      g.p(cx - 1, y - h + 1, _tomFlw);
      g.p(cx - 2, y - h + 2, _tomFlw);
      g.p(cx + 1, y - h + 3, _tomFlwHi);
      g.p(cx + 2, y - h + 3, _tomFlw);
      g.p(cx + 1, y - h + 4, _tomFlwCtr);
      g.p(cx - 1, y - 2, _tomFlw);
      g.p(cx, y - 2, _tomFlwHi);
    }

    _drawRowLayer(px, t, (g) {
      for (final x in backXs) {
        floweringVine(g, x, 14, 7);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in midXs) {
        floweringVine(g, x, 18, 7);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in frontXs) {
        floweringVine(g, x, 22, 8);
      }
    });
    return;
  }

  // Aşama 3 (OLGUN): Kazıklı gür asmalar + yuvarlak parlak kırmızı domatesler!
  void ripeTomato(GPx g, int cx, int y, int h, bool mirror) {
    // Destek kazığı tepede net görünür.
    g.r(cx, y - h - 2, 1, h + 3, _stakeMd);
    g.p(cx, y - h - 2, _stakeLt);
    // Gür, organik asma yaprakları.
    g.r(cx - 3, y - h + 2, 7, h - 2, _leafDk);
    g.r(cx - 2, y - h, 5, h, _leafMd);
    g.p(cx - 2, y - h, _leafLt);
    g.p(cx - 1, y - h - 1, _leafHi);
    g.p(cx + 1, y - h, _leafLt);
    g.p(cx - 3, y - h + 3, _leafLt);
    g.p(cx + 3, y - h + 3, _leafDp);
    g.p(cx + 2, y - 1, _leafDp);

    // Yuvarlak parlak kırmızı domates (2×2 veya 3×2 küre + yeşil çanak).
    void orb(int fx, int fy, bool big) {
      if (big) {
        g.r(fx, fy, 3, 2, _tomMd);
        g.p(fx, fy, _tomHi);
        g.p(fx + 1, fy, _tomLt);
        g.p(fx + 2, fy, _tomDk);
        g.p(fx, fy + 1, _tomMd);
        g.p(fx + 1, fy + 1, _tomDk);
        g.p(fx + 2, fy + 1, _tomDp);
        g.p(fx + 1, fy - 1, _leafHi);
      } else {
        g.p(fx, fy, _tomHi);
        g.p(fx + 1, fy, _tomMd);
        g.p(fx, fy + 1, _tomDk);
        g.p(fx + 1, fy + 1, _tomDp);
      }
    }

    if (!mirror) {
      orb(cx - 3, y - h + 3, true);
      orb(cx + 1, y - h + 1, false);
      orb(cx, y - 3, true);
    } else {
      orb(cx, y - h + 3, true);
      orb(cx - 2, y - h + 1, false);
      orb(cx - 2, y - 3, true);
    }
  }

  _drawRowLayer(px, t, (g) {
    for (var i = 0; i < backXs.length; i++) {
      ripeTomato(g, backXs[i], 14, 8, i.isOdd);
    }
  });
  _drawRowLayer(px, t, (g) {
    for (var i = 0; i < midXs.length; i++) {
      ripeTomato(g, midXs[i], 18, 8, i.isEven);
    }
  });
  _drawRowLayer(px, t, (g) {
    for (var i = 0; i < frontXs.length; i++) {
      ripeTomato(g, frontXs[i], 22, 8, i.isOdd);
    }
  });
}

// ── 5. Çilek (strawberry — çiçek açar!) ──

void _paintStrawberry(GPx px, int stage, GardenTime t) {
  const backXs = [6, 14, 22];
  const midXs = [9, 18];
  const frontXs = [6, 14, 22];

  if (stage == 0) {
    _drawSeedMounds(
      px,
      backXs: backXs,
      midXs: const [5, 11, 17, 23],
      frontXs: frontXs,
      seed: const Color(0xFFDAB868),
      seedHi: const Color(0xFFFFE69A),
    );
    return;
  }

  if (stage == 1) {
    void rosette(GPx g, int cx, int y, bool big) {
      g.r(cx - 1, y - 1, 3, 2, _sLeafDk);
      g.p(cx - 1, y - 2, _sLeafLt);
      g.p(cx, y - 2, _sLeafHi);
      g.p(cx + 1, y - 2, _sLeafMd);
      if (big) {
        g.p(cx - 2, y - 1, _sLeafMd);
        g.p(cx + 2, y - 1, _sLeafDp);
      }
    }

    _drawRowLayer(px, t, (g) {
      for (final x in backXs) {
        rosette(g, x, 14, false);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in const [5, 11, 17, 23]) {
        rosette(g, x, 18, true);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in frontXs) {
        rosette(g, x, 22, true);
      }
    });
    return;
  }

  // Yuvarlatılmış, organik kubbeli çilek çalısı (düz dikdörtgen değil!).
  void roundBush(GPx g, int cx, int y, int rx, int h) {
    g.r(cx - rx, y - h + 2, rx * 2 + 1, h - 2, _sLeafDk);
    g.r(cx - rx + 1, y - h + 1, rx * 2 - 1, h - 1, _sLeafMd);
    g.r(cx - rx + 2, y - h, rx * 2 - 3, 1, _sLeafLt);
    g.p(cx - rx + 2, y - h, _sLeafHi);
    g.p(cx - rx + 1, y - h + 1, _sLeafLt);
    g.p(cx + rx, y - 1, _sLeafDp);
    g.p(cx + rx - 1, y, _sLeafDp);
    g.r(cx - rx + 1, y, rx * 2 - 1, 1, _sLeafDp);
  }

  void whiteFlower(GPx g, int x, int y) {
    g.p(x, y - 1, _whitePet);
    g.p(x - 1, y, _whitePet);
    g.p(x + 1, y, _whitePetSh);
    g.p(x, y + 1, _whitePetSh);
    g.p(x, y, _whiteCtr);
  }

  if (stage == 2) {
    // Ayrı yuvarlak çilek çalıları + sarı özlü beyaz çiçekler!
    _drawRowLayer(px, t, (g) {
      for (final x in backXs) {
        roundBush(g, x, 14, 2, 4);
        whiteFlower(g, x, 12);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in const [9, 18]) {
        roundBush(g, x, 18, 3, 4);
        whiteFlower(g, x - 1, 16);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in frontXs) {
        roundBush(g, x, 22, 2, 4);
        whiteFlower(g, x, 19);
      }
    });
    return;
  }

  // Aşama 3 (OLGUN): Kubbeli koyu yeşil çalılar, iri sulu kırmızı çilekler VE beyaz çiçekler!
  void berry(GPx g, int x, int y, {required bool big}) {
    if (big) {
      g.p(x - 1, y, _berLt);
      g.p(x, y, _berMd);
      g.p(x + 1, y, _berDk);
      g.p(x - 1, y + 1, _berMd);
      g.p(x, y + 1, _berSeed);
      g.p(x + 1, y + 1, _berDp);
      g.p(x, y + 2, _berDk);
      g.p(x, y - 1, _sLeafHi);
    } else {
      g.p(x, y, _berLt);
      g.p(x + 1, y, _berMd);
      g.p(x, y + 1, _berSeed);
      g.p(x + 1, y + 1, _berDp);
    }
  }

  _drawRowLayer(px, t, (g) {
    for (var i = 0; i < backXs.length; i++) {
      final x = backXs[i];
      roundBush(g, x, 14, 3, 5);
      berry(g, x - 1, 11, big: true);
      if (i == 1) {
        whiteFlower(g, x + 2, 11);
      } else {
        berry(g, x + 1, 12, big: false);
      }
    }
  });
  _drawRowLayer(px, t, (g) {
    for (var i = 0; i < midXs.length; i++) {
      final x = midXs[i];
      roundBush(g, x, 18, 4, 5);
      berry(g, x - 2, 15, big: true);
      berry(g, x + 2, 16, big: true);
      whiteFlower(g, x, 15);
    }
  });
  _drawRowLayer(px, t, (g) {
    for (var i = 0; i < frontXs.length; i++) {
      final x = frontXs[i];
      roundBush(g, x, 22, 3, 5);
      berry(g, x - 1, 19, big: true);
      berry(g, x + 2, 20, big: false);
      whiteFlower(g, x + 1, 18);
    }
  });
}

// ── 6. Balkabağı (pumpkin — çiçek açar!) ──

void _paintPumpkin(GPx px, int stage, GardenTime t) {
  if (stage == 0) {
    _drawSeedMounds(
      px,
      backXs: const [7, 14, 21],
      midXs: const [6, 14, 22],
      frontXs: const [7, 14, 21],
      seed: const Color(0xFFE2CFA2),
      seedHi: const Color(0xFFFFF4D2),
      wideSeed: true,
    );
    return;
  }

  if (stage == 1) {
    void cotyledon(GPx g, int cx, int y, bool big) {
      g.r(cx, y - 1, 1, 2, _pLeafDk);
      g.r(cx - 2, y - 2, 2, 2, _pLeafMd);
      g.p(cx - 2, y - 2, _pLeafHi);
      g.r(cx + 1, y - 2, 2, 2, _pLeafDk);
      g.p(cx + 1, y - 2, _pLeafLt);
      if (big) {
        g.p(cx, y - 3, _pLeafLt);
      }
    }

    _drawRowLayer(px, t, (g) {
      for (final x in const [7, 14, 21]) {
        cotyledon(g, x, 14, false);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in const [6, 14, 22]) {
        cotyledon(g, x, 18, true);
      }
    });
    _drawRowLayer(px, t, (g) {
      for (final x in const [7, 14, 21]) {
        cotyledon(g, x, 22, true);
      }
    });
    return;
  }

  void broadLeaf(GPx g, int cx, int cy) {
    g.r(cx - 2, cy, 5, 2, _pLeafDk);
    g.r(cx - 1, cy - 1, 3, 2, _pLeafMd);
    g.p(cx - 1, cy - 1, _pLeafHi);
    g.p(cx - 2, cy, _pLeafLt);
    g.p(cx + 2, cy + 1, _pLeafDp);
  }

  void wavyVine(GPx g, int x0, int x1, int baseY) {
    for (var x = x0; x <= x1; x++) {
      final dy = ((x ~/ 4) % 2 == 0) ? 0 : 1;
      g.p(x, baseY + dy, _pLeafDp);
    }
  }

  void pumpkinFlower(GPx g, int x, int y) {
    g.p(x, y, _pFlwHi);
    g.p(x + 1, y, _pFlw);
    g.p(x, y + 1, _pFlw);
    g.p(x + 1, y + 1, _pFlwDk);
    g.p(x - 1, y, _pFlw);
  }

  if (stage == 2) {
    // Dalgalı sarmaşıklar, iri kabak yaprakları ve altın kabak çiçekleri!
    _drawRowLayer(px, t, (g) {
      wavyVine(g, 4, 23, 13);
      broadLeaf(g, 6, 12);
      broadLeaf(g, 14, 11);
      broadLeaf(g, 22, 12);
      pumpkinFlower(g, 10, 12);
      pumpkinFlower(g, 18, 12);
    });
    _drawRowLayer(px, t, (g) {
      wavyVine(g, 3, 24, 17);
      broadLeaf(g, 5, 16);
      broadLeaf(g, 12, 15);
      broadLeaf(g, 20, 16);
      pumpkinFlower(g, 8, 16);
      pumpkinFlower(g, 16, 16);
      pumpkinFlower(g, 23, 16);
    });
    _drawRowLayer(px, t, (g) {
      wavyVine(g, 4, 23, 21);
      broadLeaf(g, 7, 20);
      broadLeaf(g, 15, 19);
      broadLeaf(g, 21, 20);
      pumpkinFlower(g, 11, 20);
      pumpkinFlower(g, 19, 20);
    });
    return;
  }

  // Aşama 3 (OLGUN): Sarmaşıklar arasında iri, yuvarlak dilimli turuncu balkabakları!
  void drawPumpkinFruit(GPx g, double cx, double cy, double rx, double ry) {
    g.ellipse(cx, cy, rx, ry, _pumpMd);
    final ix = cx.round(), iy = cy.round();
    final irx = rx.round(), iry = ry.round();
    // Dilim gölgelendirmesi (köşeler yuvarlak kalır!).
    g.r(ix - irx + 1, iy - iry + 1, 1, iry * 2 - 2, _pumpLt);
    g.p(ix - irx + 1, iy - iry + 1, _pumpHi);
    g.p(ix - 1, iy - iry + 1, _pumpHi);
    g.r(ix, iy - iry + 1, 1, iry * 2 - 1, _pumpDk);
    g.r(ix + irx - 1, iy - iry + 1, 1, iry * 2 - 2, _pumpDp);
    g.r(ix - irx + 2, iy + iry - 1, irx * 2 - 3, 1, _pumpDp);
    // Kıvrık yeşil-kahve balkabağı sapı.
    g.r(ix, iy - iry - 2, 1, 2, _pStemDk);
    g.p(ix + 1, iy - iry - 2, _pStemLt);
  }

  // Arka sıra: 2 orta boy balkabağı + yapraklı sarmaşık.
  _drawRowLayer(px, t, (g) {
    wavyVine(g, 3, 24, 13);
    broadLeaf(g, 4, 12);
    broadLeaf(g, 14, 12);
    broadLeaf(g, 24, 12);
    drawPumpkinFruit(g, 8.5, 12.2, 3.0, 2.2);
    drawPumpkinFruit(g, 19.5, 12.2, 3.0, 2.2);
  });

  // Orta sıra: merkezde iri balkabağı + yan yapraklar ve kıvrık filizler.
  _drawRowLayer(px, t, (g) {
    wavyVine(g, 3, 24, 17);
    broadLeaf(g, 5, 16);
    broadLeaf(g, 23, 16);
    drawPumpkinFruit(g, 14.0, 16.0, 3.6, 2.6);
    g.p(9, 17, _pLeafHi);
    g.p(19, 17, _pLeafLt);
  });

  // Ön sıra: iki iri yuvarlak kahraman balkabağı!
  _drawRowLayer(px, t, (g) {
    wavyVine(g, 3, 24, 21);
    broadLeaf(g, 14, 20);
    g.p(2, 20, _pLeafLt);
    g.p(25, 20, _pLeafMd);
    drawPumpkinFruit(g, 7.8, 19.5, 3.8, 2.8);
    drawPumpkinFruit(g, 20.2, 19.5, 3.8, 2.8);
  });
}

// ── Bilinmeyen ekin yedeği (asla hata atmaz) ──

void _paintGeneric(GPx px, int stage, GardenTime t) {
  const backXs = [6, 14, 22];
  const midXs = [5, 11, 17, 23];
  const frontXs = [6, 14, 22];

  if (stage == 0) {
    _drawSeedMounds(
      px,
      backXs: backXs,
      midXs: midXs,
      frontXs: frontXs,
      seed: const Color(0xFFD0C498),
      seedHi: const Color(0xFFF2E8C2),
    );
    return;
  }

  void tuft(GPx g, int cx, int y, int size) {
    g.r(cx, y - size, 1, size + 1, _leafDk);
    g.p(cx - 1, y - size, _leafLt);
    g.p(cx + 1, y - size + 1, _leafMd);
    g.p(cx, y - size - 1, _leafHi);
    if (size >= 3) {
      g.p(cx - 2, y - size + 1, _leafMd);
      g.p(cx + 2, y - size + 1, _leafDk);
    }
    if (size >= 4) {
      g.r(cx - 1, y - size - 1, 2, 1, _leafHi);
      g.p(cx - 2, y - size, _leafLt);
      g.p(cx + 2, y - size, _leafMd);
    }
  }

  final sz = stage + 1; // 2, 3, 4
  _drawRowLayer(px, t, (g) {
    for (final x in backXs) {
      tuft(g, x, 14, sz - 1);
    }
  });
  _drawRowLayer(px, t, (g) {
    for (final x in midXs) {
      tuft(g, x, 18, sz);
    }
  });
  _drawRowLayer(px, t, (g) {
    for (final x in frontXs) {
      tuft(g, x, 22, sz);
    }
  });
}

// ═══════════════════════════════════════════════════════════════════════════
// 2. TAVUKLAR VE CİVCİV (10×9)
// ═══════════════════════════════════════════════════════════════════════════

/// Tavuk boyutu.
const int kChickenW = 10, kChickenH = 9;

typedef _HenPal = ({
  Color hi,
  Color mid,
  Color lo,
  Color dp,
  Color wingHi,
  Color wingMd,
  Color wingDk,
  Color combHi,
  Color comb,
  Color beakHi,
  Color beak,
  Color legHi,
  Color leg,
  Color legDk,
});

/// Varyant 0: Beyaz tavuk (kırmızı ibik, sarı gaga, sıcak krem gölgeler).
const _HenPal _whiteHen = (
  hi: Color(0xFFFFFFFF),
  mid: Color(0xFFF6F0E4),
  lo: Color(0xFFDED4C2),
  dp: Color(0xFFB8AA96),
  wingHi: Color(0xFFFFFCF6),
  wingMd: Color(0xFFE6DDD0),
  wingDk: Color(0xFFC2B5A2),
  combHi: Color(0xFFFF6468),
  comb: Color(0xFFE22C34),
  beakHi: Color(0xFFFFD84C),
  beak: Color(0xFFF0A620),
  legHi: Color(0xFFF6B838),
  leg: Color(0xFFDC8C1E),
  legDk: Color(0xFFA86214),
);

/// Varyant 1: Kahverengi tavuk (tarçın-kızıl tüyler, açık kanat vurgusu).
const _HenPal _brownHen = (
  hi: Color(0xFFE8A464),
  mid: Color(0xFFC6763C),
  lo: Color(0xFF985226),
  dp: Color(0xFF6E3818),
  wingHi: Color(0xFFF2BE82),
  wingMd: Color(0xFFB06230),
  wingDk: Color(0xFF7E3E1C),
  combHi: Color(0xFFFF6468),
  comb: Color(0xFFE02A32),
  beakHi: Color(0xFFFFD84C),
  beak: Color(0xFFEEA220),
  legHi: Color(0xFFF2B236),
  leg: Color(0xFFD6861C),
  legDk: Color(0xFFA05C12),
);

// Varyant 2: Sarı civciv paleti.
const _chickHi = Color(0xFFFFFA9E);
const _chickMd = Color(0xFFFFDF44);
const _chickLo = Color(0xFFF0B420);
const _chickDp = Color(0xFFCC8614);
const _chickBeak = Color(0xFFF2821E);
const _chickFoot = Color(0xFFEA8A20);
const _chickFootDk = Color(0xFFB85E12);

/// Tavuk karesi: [frame] 0-1 yürüme, 2-3 gagalama, 4 oturma (yumurtlarken).
/// Sağa bakar; sola bakması için çağıran aynalar. [variant] 0 beyaz,
/// 1 kahverengi, 2 civciv (daha küçük, sarı, aynı tuval).
PixelCanvas paintChicken(int frame, int variant, GardenTime t) {
  final px = GPx.size(kChickenW, kChickenH, t.soft);
  final f = _mod(frame, 5);
  final v = _mod(variant, 3);

  if (v == 2) {
    _paintChick(px, f);
  } else {
    _paintHen(px, f, v == 0 ? _whiteHen : _brownHen);
  }

  return px.c;
}

void _paintHen(GPx px, int f, _HenPal p) {
  switch (f) {
    case 0: // Yürüyüş A: geniş adım, gövde alçak.
      px.p(6, 2, p.combHi);
      px.p(7, 2, p.comb);
      px.p(6, 3, p.hi);
      px.p(7, 3, p.mid);
      px.p(8, 3, p.beakHi);
      px.p(6, 4, p.mid);
      px.p(7, 4, p.mid);
      px.p(8, 4, p.comb); // kırmızı sakal
      // Kalkık kuyruk ve dolgun gövde.
      px.p(1, 3, p.hi);
      px.p(1, 4, p.mid);
      px.p(2, 4, p.hi);
      px.p(3, 4, p.hi);
      px.p(4, 4, p.mid);
      px.p(5, 4, p.mid);
      px.p(2, 5, p.lo);
      px.p(3, 5, p.wingHi);
      px.p(4, 5, p.wingMd);
      px.p(5, 5, p.wingDk);
      px.p(6, 5, p.mid);
      px.p(7, 5, p.lo);
      px.p(3, 6, p.lo);
      px.p(4, 6, p.dp);
      px.p(5, 6, p.dp);
      px.p(6, 6, p.lo);

      px.outline(_olBird);
      px.p(7, 3, _eye);
      px.p(3, 8, p.legDk);
      px.p(4, 8, p.leg);
      px.p(5, 8, _shadow);
      px.p(6, 8, p.leg);
      px.p(7, 8, p.legHi);

    case 1: // Yürüyüş B: gövde 1px yukarı zıplar, bacaklar toplanır.
      px.p(6, 1, p.combHi);
      px.p(7, 1, p.comb);
      px.p(6, 2, p.hi);
      px.p(7, 2, p.mid);
      px.p(8, 2, p.beakHi);
      px.p(6, 3, p.mid);
      px.p(7, 3, p.mid);
      px.p(8, 3, p.comb);
      px.p(1, 2, p.hi);
      px.p(1, 3, p.mid);
      px.p(2, 3, p.hi);
      px.p(3, 3, p.hi);
      px.p(4, 3, p.mid);
      px.p(5, 3, p.mid);
      px.p(2, 4, p.lo);
      px.p(3, 4, p.wingHi);
      px.p(4, 4, p.wingHi);
      px.p(5, 4, p.wingMd);
      px.p(6, 4, p.mid);
      px.p(7, 4, p.lo);
      px.p(3, 5, p.lo);
      px.p(4, 5, p.dp);
      px.p(5, 5, p.dp);
      px.p(6, 5, p.lo);

      px.outline(_olBird);
      px.p(7, 2, _eye);
      px.p(4, 7, p.legDk);
      px.p(4, 8, p.leg);
      px.p(5, 8, p.legHi);
      px.p(6, 7, p.legHi);
      px.p(3, 8, _shadow);

    case 2: // Gagalama A: gövde öne eğilir, baş yarı iner, minik derli toplu gaga.
      px.p(1, 2, p.hi);
      px.p(1, 3, p.mid);
      px.p(2, 3, p.hi);
      px.p(2, 4, p.mid);
      px.p(3, 4, p.hi);
      px.p(4, 4, p.hi);
      px.p(5, 4, p.mid);
      px.p(2, 5, p.lo);
      px.p(3, 5, p.wingHi);
      px.p(4, 5, p.wingMd);
      px.p(5, 5, p.wingDk);
      px.p(3, 6, p.lo);
      px.p(4, 6, p.dp);
      px.p(5, 6, p.lo);
      // Eğilmiş baş, kırmızı ibik, zarif 1px gaga + küçük sakal.
      px.p(6, 3, p.combHi);
      px.p(7, 3, p.comb);
      px.p(6, 4, p.hi);
      px.p(7, 4, p.mid);
      px.p(6, 5, p.mid);
      px.p(7, 5, p.mid);
      px.p(8, 5, p.beakHi);
      px.p(7, 6, p.comb);

      px.outline(_olBird);
      px.p(7, 4, _eye);
      px.p(3, 8, p.legDk);
      px.p(4, 8, p.leg);
      px.p(5, 8, p.legHi);
      px.p(6, 8, _shadow);

    case 3: // Gagalama B: dolgun yuvarlak gövde öne eğik, baş ve gaga yerde!
      // Kabarık kalkık kuyruk.
      px.p(1, 2, p.hi);
      px.p(2, 2, p.hi);
      px.p(1, 3, p.mid);
      px.p(2, 3, p.mid);
      // Yuvarlak öne eğilmiş sırt ve kanat.
      px.p(3, 3, p.hi);
      px.p(4, 3, p.hi);
      px.p(2, 4, p.lo);
      px.p(3, 4, p.wingHi);
      px.p(4, 4, p.wingMd);
      px.p(5, 4, p.mid);
      px.p(2, 5, p.lo);
      px.p(3, 5, p.lo);
      px.p(4, 5, p.dp);
      px.p(5, 5, p.lo);
      // Yere inen baş, ibik ve toprağa değen sivri sarı gaga.
      px.p(6, 4, p.combHi);
      px.p(7, 4, p.comb);
      px.p(6, 5, p.hi);
      px.p(7, 5, p.mid);
      px.p(6, 6, p.mid);
      px.p(7, 6, p.mid);
      px.p(8, 7, p.beak);

      px.outline(_olBird);
      px.p(7, 5, _eye);
      // Geride destekleyen bacaklar (y=7..8).
      px.p(3, 7, p.legDk);
      px.p(3, 8, p.legDk);
      px.p(4, 8, p.leg);
      px.p(5, 7, p.leg);
      px.p(5, 8, p.legHi);

    default: // Kare 4: Oturma (yumurtlarken gövde alçak, bacaklar gizli).
      px.p(6, 2, p.combHi);
      px.p(7, 2, p.comb);
      px.p(6, 3, p.hi);
      px.p(7, 3, p.mid);
      px.p(8, 3, p.beakHi);
      px.p(6, 4, p.mid);
      px.p(7, 4, p.mid);
      px.p(8, 4, p.comb);
      // Yere iyice yerleşmiş geniş tombul gövde (alt dış hat y=8, bacak yok!).
      px.p(1, 4, p.hi);
      px.p(2, 4, p.hi);
      px.p(3, 5, p.hi);
      px.p(4, 5, p.hi);
      px.p(5, 5, p.mid);
      px.p(1, 5, p.mid);
      px.p(2, 5, p.mid);
      px.p(6, 5, p.mid);
      px.p(7, 5, p.lo);
      px.p(1, 6, p.lo);
      px.p(2, 6, p.lo);
      px.p(3, 6, p.wingHi);
      px.p(4, 6, p.wingMd);
      px.p(5, 6, p.wingDk);
      px.p(6, 6, p.lo);
      px.p(7, 6, p.lo);
      px.p(2, 7, p.lo);
      px.p(3, 7, p.dp);
      px.p(4, 7, p.dp);
      px.p(5, 7, p.dp);
      px.p(6, 7, p.dp);
      px.p(7, 7, p.lo);

      px.outline(_olBird);
      px.p(7, 3, _eye);
      px.p(1, 8, _shadow);
      px.p(8, 8, _shadow);
  }
}

void _paintChick(GPx px, int f) {
  switch (f) {
    case 0: // Civciv yürüyüş A: yuvarlak kabarık kafa ve tombul minik gövde.
      px.p(4, 4, _chickHi);
      px.p(5, 4, _chickHi);
      px.p(6, 4, _chickMd);
      px.p(3, 5, _chickHi);
      px.p(4, 5, _chickMd);
      px.p(5, 5, _chickMd);
      px.p(6, 5, _chickMd);
      px.p(7, 5, _chickBeak);
      px.p(3, 6, _chickLo);
      px.p(4, 6, _chickHi); // minik kanat
      px.p(5, 6, _chickLo);
      px.p(6, 6, _chickDp);

      px.outline(_olBird);
      px.p(6, 4, _eye);
      px.p(4, 8, _chickFootDk);
      px.p(5, 8, _shadow);
      px.p(6, 8, _chickFoot);

    case 1: // Civciv yürüyüş B: neşeli 1px yukarı sıçrama!
      px.p(4, 3, _chickHi);
      px.p(5, 3, _chickHi);
      px.p(6, 3, _chickMd);
      px.p(3, 4, _chickHi);
      px.p(4, 4, _chickMd);
      px.p(5, 4, _chickMd);
      px.p(6, 4, _chickMd);
      px.p(7, 4, _chickBeak);
      px.p(3, 5, _chickLo);
      px.p(4, 5, _chickHi);
      px.p(5, 5, _chickLo);
      px.p(6, 5, _chickDp);

      px.outline(_olBird);
      px.p(6, 3, _eye);
      px.p(4, 7, _chickFootDk);
      px.p(4, 8, _chickFoot);
      px.p(5, 8, _chickFoot);
      px.p(6, 7, _chickFoot);

    case 2: // Civciv gagalama A (öne eğilmiş).
      px.p(3, 4, _chickHi);
      px.p(4, 4, _chickHi);
      px.p(5, 4, _chickMd);
      px.p(3, 5, _chickMd);
      px.p(4, 5, _chickHi);
      px.p(5, 5, _chickMd);
      px.p(6, 5, _chickMd);
      px.p(4, 6, _chickLo);
      px.p(5, 6, _chickLo);
      px.p(6, 6, _chickMd);
      px.p(7, 6, _chickBeak);

      px.outline(_olBird);
      px.p(6, 5, _eye);
      px.p(4, 8, _chickFootDk);
      px.p(5, 8, _chickFoot);

    case 3: // Civciv gagalama B (baş aşağıda, gaga toprakta, kuyruk hafif kalkık).
      px.p(2, 4, _chickHi);
      px.p(3, 4, _chickHi);
      px.p(4, 4, _chickMd);
      px.p(3, 5, _chickMd);
      px.p(4, 5, _chickHi);
      px.p(5, 5, _chickMd);
      px.p(6, 5, _chickMd);
      px.p(4, 6, _chickLo);
      px.p(5, 6, _chickMd);
      px.p(6, 6, _chickMd);
      px.p(7, 6, _chickMd);
      px.p(7, 7, _chickBeak);

      px.outline(_olBird);
      px.p(6, 6, _eye);
      px.p(3, 8, _chickFootDk);
      px.p(4, 8, _chickFoot);
      px.p(5, 8, _chickFoot);

    default: // Kare 4: Oturan yuvarlak sarı yumak (bacaklar gizli, y=8).
      px.p(4, 5, _chickHi);
      px.p(5, 5, _chickHi);
      px.p(6, 5, _chickMd);
      px.p(3, 6, _chickHi);
      px.p(4, 6, _chickMd);
      px.p(5, 6, _chickMd);
      px.p(6, 6, _chickMd);
      px.p(7, 6, _chickBeak);
      px.p(3, 7, _chickLo);
      px.p(4, 7, _chickHi);
      px.p(5, 7, _chickLo);
      px.p(6, 7, _chickDp);

      px.outline(_olBird);
      px.p(6, 5, _eye);
      px.p(2, 8, _shadow);
      px.p(7, 8, _shadow);
  }
}
