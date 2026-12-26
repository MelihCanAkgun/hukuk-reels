import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_items.dart';
import 'garden_px.dart';
import 'garden_time.dart';

/// Aşk Bahçesi'nin doğa dekorları: ağaçlar, çalılar, çit çalısı, çiçek tarhı,
/// güller, ayçiçekleri, lavanta, otlar, sazlar, kütük, devrik ağaç ve
/// balkabakları.
///
/// Hepsi tam [GardenKind.w]×[GardenKind.h] boyutunda, üst-soldan ışıklı,
/// dört mevsime duyarlı ve koyu dış hatlıdır (`0xFF2E2018`).

/// Bu dosyanın çizdiği türler.
const Set<String> kNatureKinds = {
  'oak',
  'birch',
  'cherry',
  'smallPine',
  'bush',
  'hedge',
  'flowerBed',
  'roseBush',
  'sunflowers',
  'lavender',
  'tallGrass',
  'reeds',
  'stump',
  'log',
  'pumpkins',
};

/// [kind] türünün [variant] çizimi; tam [GardenKind.w]×[GardenKind.h] boyutunda,
/// ayak noktası [GardenKind.ax],[GardenKind.ay].
PixelCanvas paintNatureDecor(String kind, int variant, GardenTime t) {
  final spec = kGardenKinds[kind]!;
  final v = _mod(variant, spec.variants);
  final px = GPx.size(spec.w, spec.h, t.soft);
  switch (kind) {
    case 'oak':
      _paintOak(px, v, t);
    case 'birch':
      _paintBirch(px, v, t);
    case 'cherry':
      _paintCherry(px, t);
    case 'smallPine':
      _paintSmallPine(px, v, t);
    case 'bush':
      _paintBush(px, v, t);
    case 'hedge':
      _paintHedge(px, v, t);
    case 'flowerBed':
      _paintFlowerBed(px, v, t);
    case 'roseBush':
      _paintRoseBush(px, v, t);
    case 'sunflowers':
      _paintSunflowers(px, t);
    case 'lavender':
      _paintLavender(px, t);
    case 'tallGrass':
      _paintTallGrass(px, v, t);
    case 'reeds':
      _paintReeds(px, v, t);
    case 'stump':
      _paintStump(px, t);
    case 'log':
      _paintLog(px, t);
    case 'pumpkins':
      _paintPumpkins(px, t);
    default:
      throw ArgumentError.value(kind, 'kind', 'Bilinmeyen doğa türü');
  }
  return px.c;
}

// ── Ortak palet ve yardımcılar ──

const _ol = Color(0xFF2E2018);
const _white = Color(0xFFFFFFFF);

const _snow = Color(0xFFF2F7FD);
const _snowSh = Color(0xFFC3D3EA);
const _snowDp = Color(0xFF9EB3D0);

const _barkDp = Color(0xFF422515);
const _barkDk = Color(0xFF5D3720);
const _barkMd = Color(0xFF7A4B2E);
const _barkLt = Color(0xFF9E6842);
const _barkHi = Color(0xFFBC8458);

const _cherryDp = Color(0xFF3E1E18);
const _cherryDk = Color(0xFF592C23);
const _cherryMd = Color(0xFF763E30);
const _cherryLt = Color(0xFF9A5946);

const _birchMk = Color(0xFF342B28);
const _birchSh = Color(0xFFB5B0A4);
const _birchMd = Color(0xFFDDD8CC);
const _birchLt = Color(0xFFF4F1E8);

const _cutRing = Color(0xFF8E5B32);
const _cutMd = Color(0xFFD2A068);
const _cutLt = Color(0xFFEAC48C);
const _cutHi = Color(0xFFF8E0B4);

const _soilDp = Color(0xFF3C2315);
const _soilDk = Color(0xFF543320);
const _soilMd = Color(0xFF6E452C);
const _soilLt = Color(0xFF88593B);

const _stemDk = Color(0xFF225B28);
const _stemMd = Color(0xFF347C34);
const _stemLt = Color(0xFF56A648);

const _redDp = Color(0xFF8C1426);
const _redMd = Color(0xFFE6324A);
const _redLt = Color(0xFFFF8898);
const _goldDk = Color(0xFFC88A1E);
const _goldMd = Color(0xFFF4BE32);
const _goldLt = Color(0xFFFFE67A);
const _goldHi = Color(0xFFFFF6B8);

int _mod(int v, int n) => n <= 1 ? 0 : ((v % n) + n) % n;

/// Beş tonlu yaprak rampası (en koyu gölgeden parlak üst-sol parıltıya).
class _LeafRamp {
  const _LeafRamp(this.deep, this.dark, this.mid, this.light, this.hi);
  final Color deep, dark, mid, light, hi;
}

const _oakSpring = _LeafRamp(
  Color(0xFF245A26),
  Color(0xFF3B8834),
  Color(0xFF5EB842),
  Color(0xFF8CE05A),
  Color(0xFFC2F680),
);

const _oakSummer = _LeafRamp(
  Color(0xFF153D21),
  Color(0xFF235B2B),
  Color(0xFF398034),
  Color(0xFF5CA642),
  Color(0xFF8AD05C),
);

const _oakAutumn = _LeafRamp(
  Color(0xFF622014),
  Color(0xFF943A1A),
  Color(0xFFC86420),
  Color(0xFFEA9A2E),
  Color(0xFFFBD260),
);

const _birchSpring = _LeafRamp(
  Color(0xFF306A2A),
  Color(0xFF4E9A3A),
  Color(0xFF78C64A),
  Color(0xFFA8E464),
  Color(0xFFD6F88E),
);

const _birchSummer = _LeafRamp(
  Color(0xFF1E5226),
  Color(0xFF327632),
  Color(0xFF50A040),
  Color(0xFF7AC454),
  Color(0xFFAAE474),
);

const _birchAutumn = _LeafRamp(
  Color(0xFF884C14),
  Color(0xFFBC761C),
  Color(0xFFE6AA26),
  Color(0xFFFBD446),
  Color(0xFFFFF28E),
);

const _cherrySpring = _LeafRamp(
  Color(0xFFA24E74),
  Color(0xFFD0749C),
  Color(0xFFF2A4C4),
  Color(0xFFFFCEE2),
  Color(0xFFFFF4F8),
);

const _cherrySummer = _LeafRamp(
  Color(0xFF1C4C24),
  Color(0xFF2E7032),
  Color(0xFF48963E),
  Color(0xFF6EBE54),
  Color(0xFF9CE274),
);

const _cherryAutumn = _LeafRamp(
  Color(0xFF68161E),
  Color(0xFFA42428),
  Color(0xFFDC4826),
  Color(0xFFF47A34),
  Color(0xFFFFB258),
);

const _bushSpring = _LeafRamp(
  Color(0xFF245F28),
  Color(0xFF3B8A36),
  Color(0xFF5AB646),
  Color(0xFF86DA5C),
  Color(0xFFB6F482),
);

const _bushSummer = _LeafRamp(
  Color(0xFF194822),
  Color(0xFF29682E),
  Color(0xFF408C3A),
  Color(0xFF64B44C),
  Color(0xFF90DC6C),
);

const _bushAutumn = _LeafRamp(
  Color(0xFF6E3016),
  Color(0xFFA04C1E),
  Color(0xFFC87428),
  Color(0xFFE6A038),
  Color(0xFFF8CC5C),
);

const _bushWinter = _LeafRamp(
  Color(0xFF143926),
  Color(0xFF205438),
  Color(0xFF2F704A),
  Color(0xFF468E5E),
  Color(0xFF66AC78),
);

const _hedgeSpring = _LeafRamp(
  Color(0xFF1F5826),
  Color(0xFF347E36),
  Color(0xFF52A844),
  Color(0xFF7CCC58),
  Color(0xFFA8EA78),
);

const _hedgeSummer = _LeafRamp(
  Color(0xFF154022),
  Color(0xFF225E2E),
  Color(0xFF36803C),
  Color(0xFF56A64E),
  Color(0xFF80CC6A),
);

const _hedgeAutumn = _LeafRamp(
  Color(0xFF4A4A1C),
  Color(0xFF6C6A26),
  Color(0xFF928834),
  Color(0xFFB8A646),
  Color(0xFFD8C462),
);

const _pineSpring = _LeafRamp(
  Color(0xFF14382E),
  Color(0xFF1F5440),
  Color(0xFF30744E),
  Color(0xFF58A658),
  Color(0xFF8CE274),
);

const _pineSummer = _LeafRamp(
  Color(0xFF123228),
  Color(0xFF1D4D38),
  Color(0xFF2D6E48),
  Color(0xFF448E5B),
  Color(0xFF68B676),
);

const _pineAutumn = _LeafRamp(
  Color(0xFF163226),
  Color(0xFF244C38),
  Color(0xFF376646),
  Color(0xFF528258),
  Color(0xFF72A06C),
);

const _pineWinter = _LeafRamp(
  Color(0xFF122C28),
  Color(0xFF1D443A),
  Color(0xFF2C5E4E),
  Color(0xFF427A66),
  Color(0xFF5E9680),
);

_LeafRamp _bushRamp(GardenSeason s) => switch (s) {
      GardenSeason.spring => _bushSpring,
      GardenSeason.summer => _bushSummer,
      GardenSeason.autumn => _bushAutumn,
      GardenSeason.winter => _bushWinter,
    };

_LeafRamp _mossRamp(GardenSeason s) => switch (s) {
      GardenSeason.spring => _bushSpring,
      GardenSeason.summer => _bushSummer,
      GardenSeason.autumn => const _LeafRamp(
          Color(0xFF4A521E),
          Color(0xFF687228),
          Color(0xFF8A9436),
          Color(0xFFAEB448),
          Color(0xFFCFD064),
        ),
      GardenSeason.winter => _bushWinter,
    };

/// Tek bir yaprak öbeği tanımı: merkez, yarıçap ve katman düzeyi (0 arka/alt,
/// 1 orta, 2 üst/ön).
class _Clump {
  const _Clump(this.cx, this.cy, this.rx, this.ry, {this.tier = 1});
  final double cx, cy, rx, ry;
  final int tier;
}

/// Organik dilimli yaprak öbeklerinden oluşan piksel sanatı tacı.
///
/// Her öbek 2–4px doğal yaprak dilimleriyle çizilir; öndeki öbekler alttakilere
/// net gölge hilali düşürür, güneşlenen üst-sol kubbelerde parlak yaprak
/// parıltıları toplanır (tek piksel gürültü olmadan).
void _drawLeafCanopy(
  GPx px,
  List<_Clump> clumps,
  _LeafRamp ramp, {
  required int seed,
  double scallop = 0.13,
  bool airy = false,
}) {
  if (clumps.isEmpty) return;

  var minX = double.infinity, maxX = -double.infinity;
  var minY = double.infinity, maxY = -double.infinity;
  for (final c in clumps) {
    minX = min(minX, c.cx - c.rx);
    maxX = max(maxX, c.cx + c.rx);
    minY = min(minY, c.cy - c.ry);
    maxY = max(maxY, c.cy + c.ry);
  }
  final spanX = max(1.0, maxX - minX);
  final spanY = max(1.0, maxY - minY);

  final ordered = [...clumps]..sort((a, b) {
      final t = a.tier.compareTo(b.tier);
      if (t != 0) return t;
      return b.cy.compareTo(a.cy);
    });

  // 1. Alt taban gölgesi: taç altını derinleştirir.
  for (var i = 0; i < ordered.length; i++) {
    final c = ordered[i];
    final shift = airy ? 0.35 : 0.65;
    _paintScallopedClump(
      px,
      c.cx + 0.3,
      c.cy + shift,
      c.rx,
      c.ry,
      phase: seed * 0.7 + i * 2.1,
      scallop: scallop,
      colorAt: (_, __, ___, ____) => ramp.deep,
    );
  }

  // 2. Her öbeği arka-alttan ön-üste kendi 3B hacmiyle boya.
  for (var i = 0; i < ordered.length; i++) {
    final c = ordered[i];
    final phase = seed * 0.7 + i * 2.1;
    final nx = (c.cx - minX) / spanX;
    final ny = (c.cy - minY) / spanY;
    final macro = (0.48 - nx) * 0.38 + (0.52 - ny) * 0.54 + (c.tier - 1) * 0.14;

    _paintScallopedClump(
      px,
      c.cx,
      c.cy,
      c.rx,
      c.ry,
      phase: phase,
      scallop: scallop,
      colorAt: (x, y, dx, dy) {
        final rNorm = sqrt(dx * dx + dy * dy);
        // Alt-sağ öbek sınırı: öbekler arası net 1–2px gölge hilali.
        final rimShadow = dx * 0.34 + dy * 0.88;
        if (rNorm > 0.75 && rimShadow > 0.26) {
          return ramp.deep;
        }
        // Yumuşak 3–5px yaprak demeti dalgası (gürültüsüz, temiz kümeler).
        final tuft = sin(x * 0.48 + y * 0.30 + phase) * 0.12 +
            cos(x * 0.28 - y * 0.56 + phase * 0.6) * 0.10;
        final localLit = -dx * 0.56 - dy * 0.78;
        final score = localLit * 0.72 + macro + tuft;

        if (score > 0.62 && ny < 0.66 && nx < 0.78 && rNorm < 0.86) {
          return ramp.hi;
        }
        if (score > 0.24) {
          return ramp.light;
        }
        if (score > -0.18) {
          return ramp.mid;
        }
        if (score > -0.54) {
          return ramp.dark;
        }
        return ramp.deep;
      },
    );
  }
}

void _paintScallopedClump(
  GPx px,
  double cx,
  double cy,
  double rx,
  double ry, {
  required double phase,
  required double scallop,
  required Color Function(int x, int y, double dx, double dy) colorAt,
}) {
  final pad = (max(rx, ry) * (1 + scallop) + 1.5).ceil();
  final x0 = (cx - pad).floor(), x1 = (cx + pad).ceil();
  final y0 = (cy - pad).floor(), y1 = (cy + pad).ceil();
  for (var y = y0; y <= y1; y++) {
    final dy = (y + 0.5 - cy) / ry;
    for (var x = x0; x <= x1; x++) {
      final dx = (x + 0.5 - cx) / rx;
      final r2 = dx * dx + dy * dy;
      if (r2 > (1 + scallop) * (1 + scallop)) continue;
      final ang = atan2(dy, dx);
      final edge = 1.0 +
          scallop *
              (0.62 * sin(ang * 5.0 + phase) + 0.38 * cos(ang * 3.0 - phase));
      if (r2 <= edge * edge) {
        px.p(x, y, colorAt(x, y, dx / edge, dy / edge));
      }
    }
  }
}

/// Kavisli, uçta incelen ağaç dalı (kışın dolgun, gölgeli kar yastıklı).
void _drawBranch(
  GPx px,
  double x0,
  double y0,
  double cx,
  double cy,
  double x1,
  double y1, {
  required Color mid,
  required Color light,
  required Color dark,
  bool thick = true,
  bool snowTop = false,
  int steps = 26,
}) {
  for (var i = 0; i <= steps; i++) {
    final t = i / steps;
    final omt = 1 - t;
    final x = (omt * omt * x0 + 2 * omt * t * cx + t * t * x1).round();
    final y = (omt * omt * y0 + 2 * omt * t * cy + t * t * y1).round();
    if (thick && t < 0.48) {
      px.p(x, y, mid);
      px.p(x - 1, y, light);
      px.p(x, y + 1, dark);
    } else if (thick) {
      px.p(x, y, mid);
      px.p(x, y + 1, dark);
    } else {
      px.p(x, y, t < 0.45 ? mid : dark);
    }
    if (snowTop && i >= 3 && i <= steps - 3) {
      px.p(x, y - 1, t < 0.5 ? _snow : _snowSh);
      if (thick && i >= 4 && i <= steps - 5) {
        px.p(x, y - 2, _white);
      }
    }
  }
}

/// Dış hattan sonra eklenen ince kavisli kış dalcıkları.
void _drawTwig(
  GPx px,
  double x0,
  double y0,
  double cx,
  double cy,
  double x1,
  double y1, {
  Color base = _barkDk,
  Color tip = _ol,
  bool snow = false,
  int steps = 18,
}) {
  for (var i = 0; i <= steps; i++) {
    final f = i / steps;
    final omf = 1 - f;
    final x = (omf * omf * x0 + 2 * omf * f * cx + f * f * x1).round();
    final y = (omf * omf * y0 + 2 * omf * f * cy + f * f * y1).round();
    px.p(x, y, f < 0.42 ? base : tip);
    if (snow && i >= 3 && i <= steps - 4) {
      px.p(x, y - 1, f < 0.55 ? _white : _snow);
    }
  }
}

/// Küçük 5 piksellik kır çiçeği.
void _drawMiniBloom(GPx px, int cx, int cy, Color petal, Color hi, Color core) {
  px.p(cx, cy - 1, hi);
  px.p(cx - 1, cy, hi);
  px.p(cx + 1, cy, petal);
  px.p(cx, cy + 1, petal);
  px.p(cx, cy, core);
}

/// Küçük 2×2 parlak meyve ya da çiçek düğümü.
void _drawDotCluster(GPx px, int x, int y, Color hi, Color md, Color dk) {
  px.p(x, y, hi);
  px.p(x + 1, y, md);
  px.p(x, y + 1, md);
  px.p(x + 1, y + 1, dk);
}

// ── 1. Meşe ağacı (44×52, 2 varyant) ──

void _paintOak(GPx px, int v, GardenTime t) {
  _drawOakTrunk(px, v, t.winter);

  if (t.winter) {
    _drawOakWinterBoughs(px, v);
  } else {
    final ramp = switch (t.season) {
      GardenSeason.spring => _oakSpring,
      GardenSeason.summer => _oakSummer,
      _ => _oakAutumn,
    };

    if (t.season == GardenSeason.autumn) {
      _drawOakInnerBoughs(px, v);
    }

    final clumps = _oakClumps(v);

    _drawLeafCanopy(
      px,
      clumps,
      ramp,
      seed: 101 + v * 37 + t.season.index * 13,
      scallop: 0.14,
    );

    if (v == 0) {
      px.r(20, 29, 4, 4, _barkDp);
      px.r(21, 30, 2, 3, _barkDk);
      px.line(20, 31, 15, 28, _barkDp);
      px.line(24, 31, 29, 28, _barkDp);
    } else {
      px.r(21, 29, 4, 4, _barkDp);
      px.r(22, 30, 2, 3, _barkDk);
      px.line(20, 31, 13, 28, _barkDp);
      px.line(25, 29, 30, 25, _barkDp);
    }

    if (t.season == GardenSeason.spring) {
      // İlkbahar: güneşli üst kenarlarda taze fıstık yeşili sürgün kümeleri.
      final buds = v == 0
          ? const [(10, 7), (19, 4), (27, 8), (6, 15), (17, 12)]
          : const [(9, 13), (20, 8), (27, 4), (6, 19), (24, 13)];
      for (final (bx, by) in buds) {
        px.r(bx, by, 2, 1, _oakSpring.hi);
      }
    }

    if (t.season == GardenSeason.autumn) {
      px.r(12, 49, 2, 1, _oakAutumn.mid);
      px.p(14, 50, _oakAutumn.light);
      px.r(30, 49, 2, 1, _oakAutumn.dark);
      px.p(31, 50, _oakAutumn.mid);
    }
  }

  px.outline(_ol);

  if (t.winter) {
    _drawOakWinterTwigs(px, v);
  }
}

void _drawOakTrunk(GPx px, int v, bool winter) {
  final shift = v == 0 ? 0 : 1;
  px.r(14 + shift, 48, 16, 2, _barkMd);
  px.r(13 + shift, 49, 18, 2, _barkMd);
  px.r(13 + shift, 49, 4, 2, _barkLt);
  px.p(12 + shift, 50, _barkLt);
  px.r(15 + shift, 47, 3, 2, _barkHi);
  px.r(20 + shift, 48, 4, 3, _barkMd);
  px.r(20 + shift, 48, 2, 2, _barkLt);
  px.p(23 + shift, 49, _barkDp);
  px.r(26 + shift, 48, 4, 3, _barkDk);
  px.r(28 + shift, 49, 3, 2, _barkDp);
  px.p(31 + shift, 50, _barkDp);
  px.r(18 + shift, 48, 1, 3, _barkDp);
  px.r(25 + shift, 48, 1, 3, _barkDp);

  for (var y = 28; y <= 48; y++) {
    final f = (48 - y) / 20.0;
    final cx = v == 0
        ? 22.0 + sin(f * pi) * 0.6
        : 22.8 - sin(f * pi * 0.85) * 1.5 + f * 1.8;
    final halfW = y >= 45
        ? 4.3 + (y - 45) * 0.72
        : (y <= 32 ? 3.3 + (32 - y) * 0.40 : 3.2 + (1 - f) * 0.9);
    final x0 = (cx - halfW).round();
    final x1 = (cx + halfW).round();
    for (var x = x0; x <= x1; x++) {
      final rel = (x - cx) / max(1.0, halfW);
      Color col;
      if (rel < -0.58) {
        col = _barkLt;
      } else if (rel < -0.32) {
        col = (y % 4 == 0) ? _barkHi : _barkLt;
      } else if (rel > 0.50) {
        col = _barkDp;
      } else if (rel > 0.20) {
        col = _barkDk;
      } else {
        col = _barkMd;
      }
      if ((x == x0 + 2 && (y % 4 == 1 || y % 4 == 2)) ||
          (x == x1 - 2 && y % 5 == 2)) {
        col = _barkDp;
      }
      px.p(x, y, col);
    }
  }

  if (v == 1) {
    px.r(21, 39, 2, 3, _barkDp);
    px.p(20, 39, _barkLt);
    px.p(22, 41, _barkDk);
  }

  if (v == 0) {
    _drawBranch(px, 21, 32, 15, 29, 10, 26,
        mid: _barkMd, light: _barkLt, dark: _barkDp, snowTop: winter);
    _drawBranch(px, 23, 31, 29, 28, 34, 25,
        mid: _barkMd, light: _barkLt, dark: _barkDp, snowTop: winter);
  } else {
    _drawBranch(px, 21, 33, 14, 31, 8, 28,
        mid: _barkMd, light: _barkLt, dark: _barkDp, snowTop: winter);
    _drawBranch(px, 24, 30, 30, 26, 35, 22,
        mid: _barkMd, light: _barkLt, dark: _barkDp, snowTop: winter);
  }

  if (winter) {
    px.r(12 + shift, 48, 5, 1, _white);
    px.r(13 + shift, 49, 4, 1, _snow);
    px.r(19 + shift, 47, 4, 1, _white);
    px.r(26 + shift, 48, 5, 1, _snow);
    px.r(27 + shift, 49, 4, 1, _snowSh);
  }
}

void _drawOakInnerBoughs(GPx px, int v) {
  if (v == 0) {
    _drawBranch(px, 21, 29, 16, 22, 12, 15,
        mid: _barkMd, light: _barkLt, dark: _barkDp);
    _drawBranch(px, 23, 29, 28, 22, 32, 15,
        mid: _barkMd, light: _barkLt, dark: _barkDp);
  } else {
    _drawBranch(px, 21, 29, 15, 23, 10, 18,
        mid: _barkMd, light: _barkLt, dark: _barkDp);
    _drawBranch(px, 23, 28, 28, 20, 31, 12,
        mid: _barkMd, light: _barkLt, dark: _barkDp);
  }
}

void _drawOakWinterBoughs(GPx px, int v) {
  if (v == 0) {
    _drawBranch(px, 20, 30, 12, 26, 6, 21,
        mid: _barkMd, light: _barkLt, dark: _barkDp, snowTop: true);
    _drawBranch(px, 24, 30, 32, 26, 38, 21,
        mid: _barkMd, light: _barkLt, dark: _barkDp, snowTop: true);
    _drawBranch(px, 21, 28, 15, 22, 12, 14,
        mid: _barkMd, light: _barkLt, dark: _barkDp, snowTop: true);
    _drawBranch(px, 23, 28, 29, 22, 32, 14,
        mid: _barkMd, light: _barkLt, dark: _barkDp, snowTop: true);
    _drawBranch(px, 22, 27, 21, 20, 19, 13,
        mid: _barkMd,
        light: _barkLt,
        dark: _barkDp,
        thick: false,
        snowTop: true);
    px.r(19, 26, 6, 1, _white);
    px.r(19, 27, 6, 1, _snow);
    px.r(21, 28, 4, 1, _snowSh);
    px.r(9, 23, 5, 1, _white);
    px.r(10, 24, 4, 1, _snowSh);
    px.r(30, 23, 5, 1, _white);
    px.r(30, 24, 4, 1, _snowSh);
  } else {
    _drawBranch(px, 20, 31, 12, 29, 5, 24,
        mid: _barkMd, light: _barkLt, dark: _barkDp, snowTop: true);
    _drawBranch(px, 21, 29, 15, 24, 11, 17,
        mid: _barkMd, light: _barkLt, dark: _barkDp, snowTop: true);
    _drawBranch(px, 24, 29, 32, 25, 38, 19,
        mid: _barkMd, light: _barkLt, dark: _barkDp, snowTop: true);
    _drawBranch(px, 24, 27, 29, 19, 31, 11,
        mid: _barkMd, light: _barkLt, dark: _barkDp, snowTop: true);
    _drawBranch(px, 22, 26, 24, 18, 24, 11,
        mid: _barkMd,
        light: _barkLt,
        dark: _barkDp,
        thick: false,
        snowTop: true);
    px.r(19, 27, 6, 1, _white);
    px.r(20, 28, 5, 1, _snowSh);
    px.r(8, 26, 5, 1, _white);
    px.r(9, 27, 4, 1, _snowSh);
    px.r(31, 22, 5, 1, _white);
    px.r(31, 23, 4, 1, _snowSh);
  }
}

void _drawOakWinterTwigs(GPx px, int v) {
  if (v == 0) {
    _drawTwig(px, 6, 21, 3, 19, 2, 15, snow: true);
    _drawTwig(px, 10, 26, 6, 26, 3, 24, snow: true);
    _drawTwig(px, 12, 14, 8, 11, 6, 7, snow: true);
    _drawTwig(px, 12, 14, 15, 9, 17, 5);
    _drawTwig(px, 19, 13, 18, 8, 22, 4, snow: true);
    _drawTwig(px, 19, 13, 24, 9, 27, 5);
    _drawTwig(px, 32, 14, 35, 11, 38, 7, snow: true);
    _drawTwig(px, 32, 14, 29, 9, 27, 5);
    _drawTwig(px, 38, 21, 40, 18, 41, 14, snow: true);
    _drawTwig(px, 34, 25, 38, 25, 41, 23, snow: true);
  } else {
    _drawTwig(px, 5, 24, 2, 21, 2, 17, snow: true);
    _drawTwig(px, 8, 28, 4, 28, 2, 26, snow: true);
    _drawTwig(px, 11, 17, 7, 14, 5, 11, snow: true);
    _drawTwig(px, 11, 17, 14, 13, 16, 10);
    _drawTwig(px, 24, 11, 21, 7, 19, 4, snow: true);
    _drawTwig(px, 31, 11, 28, 6, 26, 3, snow: true);
    _drawTwig(px, 31, 11, 35, 8, 38, 6, snow: true);
    _drawTwig(px, 38, 19, 40, 15, 41, 12, snow: true);
    _drawTwig(px, 35, 22, 39, 21, 41, 19, snow: true);
  }
}

// ── 2. Huş ağacı (26×48, 2 varyant) ──

void _paintBirch(GPx px, int v, GardenTime t) {
  _drawBirchTrunk(px, v, t.winter);

  if (t.winter) {
    _drawBirchWinterBoughs(px, v);
  } else {
    final ramp = switch (t.season) {
      GardenSeason.spring => _birchSpring,
      GardenSeason.summer => _birchSummer,
      _ => _birchAutumn,
    };

    final clumps = _birchClumps(v);

    _drawLeafCanopy(
      px,
      clumps,
      ramp,
      seed: 211 + v * 29 + t.season.index * 17,
      scallop: 0.16,
      airy: true,
    );

    if (v == 0) {
      px.r(12, 25, 2, 3, _birchMd);
      px.p(12, 25, _birchLt);
      px.p(13, 26, _birchMk);
      px.p(12, 24, _birchSh);
      // Gövdeyi kucaklayan koyu alt yaprak gölgesi.
      px.r(11, 23, 4, 1, ramp.deep);
      px.p(11, 24, ramp.deep);
      px.p(14, 24, ramp.deep);
    } else {
      px.r(8, 25, 2, 3, _birchMd);
      px.p(8, 25, _birchMk);
      px.p(8, 24, _birchSh);
      px.r(7, 23, 3, 1, ramp.deep);
      px.r(16, 22, 2, 4, _birchMd);
      px.p(16, 22, _birchLt);
      px.p(17, 23, _birchMk);
      px.p(16, 21, _birchSh);
      px.r(15, 20, 4, 1, ramp.deep);
    }

    // İlkbahar: narin sarı-yeşil huş kedicikleri (sarkan bahar püskülleri).
    if (t.season == GardenSeason.spring) {
      final catkins = v == 0
          ? const [(7, 27), (18, 26), (11, 14)]
          : const [(6, 28), (19, 25), (15, 13)];
      for (final (cx, cy) in catkins) {
        px.p(cx, cy, _goldLt);
        px.p(cx, cy + 1, _birchSpring.light);
      }
    }

    if (t.season == GardenSeason.autumn) {
      px.r(7, 45, 2, 1, _birchAutumn.light);
      px.p(17, 45, _birchAutumn.mid);
      px.p(18, 46, _birchAutumn.hi);
    }
  }

  px.outline(_ol);

  if (t.winter) {
    _drawBirchWinterTwigs(px, v);
  }
}

void _drawBirchTrunk(GPx px, int v, bool winter) {
  px.r(10, 45, 6, 2, _barkDk);
  px.r(11, 44, 4, 2, _birchSh);
  px.p(11, 44, _birchMd);
  px.p(13, 45, _birchMk);
  px.p(9, 46, _barkDk);
  px.p(16, 46, _barkDp);

  void stem(double xBot, double xTop, int yBot, int yTop, int width, int mark) {
    for (var y = yTop; y <= yBot; y++) {
      final f = (yBot - y) / max(1, yBot - yTop);
      final cx = xBot + (xTop - xBot) * f + sin(f * pi) * 0.45;
      final w = y >= yBot - 2 ? width + 1 : width;
      final x0 = (cx - w / 2).round();
      for (var i = 0; i < w; i++) {
        final col = i == 0 ? _birchLt : (i == w - 1 ? _birchSh : _birchMd);
        px.p(x0 + i, y, col);
      }
      if ((y + mark) % 4 == 0) {
        px.p(x0 + (y.isEven ? 1 : 0), y, _birchMk);
        if (w >= 3 && (y + mark) % 8 == 0) {
          px.p(x0 + 2, y, _birchMk);
        }
      }
    }
  }

  if (v == 0) {
    stem(13.0, 13.4, 45, 25, 3, 1);
  } else {
    stem(13.0, 13.0, 45, 39, 3, 0);
    stem(12.2, 8.2, 40, 24, 2, 2);
    stem(13.8, 16.8, 40, 21, 2, 1);
  }

  if (winter) {
    px.r(9, 45, 3, 1, _white);
    px.r(14, 45, 3, 1, _snowSh);
  }
}

void _drawBirchWinterBoughs(GPx px, int v) {
  if (v == 0) {
    _drawBranch(px, 13, 28, 9, 24, 6, 19,
        mid: _birchMd,
        light: _birchLt,
        dark: _birchSh,
        thick: false,
        snowTop: true);
    _drawBranch(px, 14, 26, 18, 22, 21, 17,
        mid: _birchMd,
        light: _birchLt,
        dark: _birchSh,
        thick: false,
        snowTop: true);
    _drawBranch(px, 13, 25, 12, 18, 11, 11,
        mid: _birchMd, light: _birchLt, dark: _birchSh, thick: false);
    _drawBranch(px, 13, 21, 16, 16, 19, 11,
        mid: _birchMd,
        light: _birchLt,
        dark: _birchSh,
        thick: false,
        snowTop: true);
    px.r(12, 23, 3, 1, _white);
    px.r(12, 24, 3, 1, _snowSh);
  } else {
    _drawBranch(px, 8, 25, 5, 21, 3, 16,
        mid: _birchMd,
        light: _birchLt,
        dark: _birchSh,
        thick: false,
        snowTop: true);
    _drawBranch(px, 9, 24, 10, 19, 11, 14,
        mid: _birchMd, light: _birchLt, dark: _birchSh, thick: false);
    _drawBranch(px, 17, 22, 20, 18, 23, 14,
        mid: _birchMd,
        light: _birchLt,
        dark: _birchSh,
        thick: false,
        snowTop: true);
    _drawBranch(px, 17, 21, 16, 14, 15, 8,
        mid: _birchMd,
        light: _birchLt,
        dark: _birchSh,
        thick: false,
        snowTop: true);
    px.r(11, 38, 4, 1, _white);
    px.r(12, 39, 3, 1, _snowSh);
  }
}

void _drawBirchWinterTwigs(GPx px, int v) {
  if (v == 0) {
    _drawTwig(px, 6, 19, 3, 17, 2, 14, base: _birchMk, snow: true);
    _drawTwig(px, 6, 19, 4, 22, 3, 24, base: _birchMk);
    _drawTwig(px, 11, 11, 8, 7, 6, 5, base: _birchMk, snow: true);
    _drawTwig(px, 11, 11, 13, 7, 14, 4, base: _birchMk);
    _drawTwig(px, 19, 11, 21, 8, 23, 6, base: _birchMk, snow: true);
    _drawTwig(px, 21, 17, 23, 19, 23, 22, base: _birchMk);
  } else {
    _drawTwig(px, 3, 16, 2, 13, 2, 10, base: _birchMk, snow: true);
    _drawTwig(px, 11, 14, 9, 10, 8, 8, base: _birchMk, snow: true);
    _drawTwig(px, 15, 8, 14, 5, 16, 3, base: _birchMk, snow: true);
    _drawTwig(px, 16, 12, 19, 9, 21, 6, base: _birchMk, snow: true);
    _drawTwig(px, 23, 14, 24, 17, 23, 20, base: _birchMk);
  }
}

// ── 3. Kiraz ağacı (38×44, 1 varyant) ──

void _paintCherry(GPx px, GardenTime t) {
  px.r(14, 41, 10, 2, _cherryMd);
  px.r(14, 41, 3, 2, _cherryLt);
  px.r(21, 41, 3, 2, _cherryDk);
  px.p(13, 42, _cherryLt);
  px.p(24, 42, _cherryDp);
  px.p(18, 41, _cherryDp);
  px.p(21, 42, _cherryDp);

  for (var y = 24; y <= 41; y++) {
    final f = (41 - y) / 17.0;
    final cx = 19.0 - sin(f * pi * 0.9) * 1.1 + f * 0.6;
    final w = y >= 39 ? 5 : 4;
    final x0 = (cx - w / 2).round();
    px.r(x0, y, w, 1, _cherryMd);
    px.p(x0, y, _cherryLt);
    px.p(x0 + w - 1, y, _cherryDk);
    if (y % 4 == 1) px.p(x0 + w - 2, y, _cherryDp);
  }

  _drawBranch(px, 18, 27, 11, 26, 5, 23,
      mid: _cherryMd, light: _cherryLt, dark: _cherryDp, snowTop: t.winter);
  _drawBranch(px, 20, 26, 27, 25, 33, 22,
      mid: _cherryMd, light: _cherryLt, dark: _cherryDp, snowTop: t.winter);

  if (t.winter) {
    // Geniş kadeh biçimli, zarif dışa açılan kış kiraz dalları.
    _drawBranch(px, 18, 25, 10, 21, 5, 16,
        mid: _cherryMd, light: _cherryLt, dark: _cherryDp, snowTop: true);
    _drawBranch(px, 20, 25, 28, 21, 33, 15,
        mid: _cherryMd, light: _cherryLt, dark: _cherryDp, snowTop: true);
    _drawBranch(px, 18, 24, 13, 18, 10, 11,
        mid: _cherryMd,
        light: _cherryLt,
        dark: _cherryDp,
        thick: false,
        snowTop: true);
    _drawBranch(px, 20, 24, 25, 18, 29, 12,
        mid: _cherryMd,
        light: _cherryLt,
        dark: _cherryDp,
        thick: false,
        snowTop: true);
    px.r(16, 23, 6, 1, _white);
    px.r(17, 24, 5, 1, _snowSh);
    px.r(7, 22, 4, 1, _white);
    px.r(8, 23, 3, 1, _snowSh);
    px.r(27, 21, 4, 1, _white);
    px.r(27, 22, 3, 1, _snowSh);
    px.r(13, 41, 4, 1, _white);
    px.r(21, 41, 4, 1, _snowSh);
  } else {
    final ramp = switch (t.season) {
      GardenSeason.spring => _cherrySpring,
      GardenSeason.summer => _cherrySummer,
      _ => _cherryAutumn,
    };

    _drawLeafCanopy(
      px,
      _cherryClumps,
      ramp,
      seed: 317 + t.season.index * 23,
      scallop: 0.14,
    );

    px.r(18, 25, 3, 2, _cherryDp);
    px.line(18, 25, 13, 23, _cherryDp);
    px.line(20, 25, 25, 23, _cherryDp);

    if (t.season == GardenSeason.spring) {
      for (final (bx, by) in const [
        (10, 10),
        (17, 6),
        (25, 10),
        (7, 16),
        (15, 15),
        (23, 15),
        (30, 17),
        (19, 19),
      ]) {
        px.p(bx, by, _white);
        px.p(bx + 1, by, const Color(0xFFEA72A4));
      }
      px.r(10, 41, 2, 1, _cherrySpring.light);
      px.p(12, 42, _cherrySpring.mid);
      px.p(26, 41, _cherrySpring.light);
      px.r(27, 42, 2, 1, _cherrySpring.mid);
    } else if (t.season == GardenSeason.summer) {
      for (final (cx, cy) in const [
        (8, 13),
        (17, 8),
        (25, 12),
        (13, 19),
        (22, 18),
        (29, 17),
      ]) {
        px.p(cx + 1, cy - 1, _cherrySummer.hi);
        px.r(cx, cy, 4, 2, _cherrySummer.deep);
        px.p(cx, cy, _redLt);
        px.p(cx, cy + 1, _redMd);
        px.p(cx + 1, cy + 1, _redDp);
        px.p(cx + 2, cy, _redMd);
        px.p(cx + 2, cy + 1, _redMd);
        px.p(cx + 3, cy + 1, _redDp);
      }
    } else {
      px.r(10, 41, 2, 1, _cherryAutumn.mid);
      px.p(12, 42, _cherryAutumn.light);
      px.r(26, 41, 2, 1, _cherryAutumn.dark);
      px.p(28, 42, _cherryAutumn.light);
    }
  }

  px.outline(_ol);

  if (t.winter) {
    // Uçları hafifçe yana-aşağı yayılan zarif sakura kış dalları.
    _drawTwig(px, 5, 23, 2, 22, 2, 19, base: _cherryDk, snow: true);
    _drawTwig(px, 6, 16, 3, 13, 3, 10, base: _cherryDk, snow: true);
    _drawTwig(px, 12, 11, 9, 8, 7, 6, base: _cherryDk, snow: true);
    _drawTwig(px, 15, 14, 17, 9, 19, 5, base: _cherryDk, snow: true);
    _drawTwig(px, 27, 12, 30, 9, 32, 7, base: _cherryDk, snow: true);
    _drawTwig(px, 32, 15, 35, 14, 36, 12, base: _cherryDk, snow: true);
    _drawTwig(px, 33, 22, 35, 21, 36, 18, base: _cherryDk, snow: true);
  }
}

// ── 4. Küçük çam (20×34, 2 varyant — ışıksız, katmanlı orman çamı) ──

void _paintSmallPine(GPx px, int v, GardenTime t) {
  final ramp = switch (t.season) {
    GardenSeason.spring => _pineSpring,
    GardenSeason.summer => _pineSummer,
    GardenSeason.autumn => _pineAutumn,
    GardenSeason.winter => _pineWinter,
  };

  final trunkTop = v == 0 ? 27 : 26;
  px.r(8, trunkTop, 4, 33 - trunkTop, _barkMd);
  px.r(8, trunkTop, 1, 33 - trunkTop, _barkLt);
  px.r(11, trunkTop, 1, 33 - trunkTop, _barkDp);
  px.p(7, 32, _barkLt);
  px.p(12, 32, _barkDp);

  final tiers = v == 0
      ? const [
          (2, 9, 4),
          (7, 15, 6),
          (13, 22, 8),
          (19, 28, 9),
        ]
      : const [
          (1, 7, 3),
          (5, 12, 4),
          (10, 17, 5),
          (15, 22, 6),
          (20, 27, 7),
        ];

  const cx = 10;
  for (var ti = tiers.length - 1; ti >= 0; ti--) {
    final (top, bot, maxHalf) = tiers[ti];
    final h = bot - top;

    if (ti < tiers.length - 1) {
      final shadowHalf = max(2, maxHalf - 1);
      px.r(cx - shadowHalf, bot + 1, shadowHalf * 2 + 1, 1, ramp.deep);
    }

    for (var y = top; y <= bot; y++) {
      final f = h == 0 ? 1.0 : (y - top) / h;
      final hw = (0.6 + (maxHalf - 0.6) * f).round();
      final x0 = cx - hw;
      final x1 = cx + hw;
      for (var x = x0; x <= x1; x++) {
        if (y == bot) {
          final d = (x - cx).abs();
          if (d % 2 == 1 && d < hw) continue;
        }
        final rel = hw == 0 ? 0.0 : (x - cx) / hw;
        final rib = ((x - cx).abs() % 3 == 0) ? 0.12 : 0.0;
        Color col;
        if (y == bot) {
          col = rel < -0.25 ? ramp.mid : ramp.deep;
        } else if (rel - rib < -0.42) {
          col = (f > 0.55 || y <= top + 2) ? ramp.light : ramp.mid;
        } else if (rel < 0.12) {
          col = (f < 0.4 && rel < 0) ? ramp.light : ramp.mid;
        } else if (rel < 0.55) {
          col = ramp.dark;
        } else {
          col = ramp.deep;
        }
        // İlkbahar: güneşli sol eğimde ve dış dal uçlarında taze bahar sürgünleri.
        if (t.season == GardenSeason.spring) {
          if (x == x0 && y >= top + 2) {
            col = ramp.hi;
          } else if (x == x0 + 1 && y >= bot - 2) {
            col = ramp.light;
          } else if (x == x1 && y == bot - 1) {
            col = ramp.light;
          } else if (y == bot && rel < 0.15 && (x - cx).abs().isEven) {
            col = ramp.light;
          }
        }
        px.p(x, y, col);
      }
    }
    if (t.season == GardenSeason.spring && ti == 0) {
      px.p(cx, top, ramp.hi);
      px.p(cx - 1, top + 1, ramp.hi);
    }

    // Kış: üst-sol rüzgâr yönlü, zebra çizgisi yapmayan doğal sarkık kar yastıkları!
    if (t.winter) {
      if (ti == 0) {
        px.p(cx, top, _white);
        px.r(cx - 1, top + 1, 3, 1, _white);
        px.r(cx - 2, top + 2, 3, 1, _snow);
        px.p(cx + 1, top + 2, _snowSh);
      }
      if (v == 0) {
        // v0 (geniş 4 katlı): her katın omuzlarında dolgun kar yastıkları.
        final yS1 = max(top + 1, bot - 2);
        final f1 = h == 0 ? 1.0 : (yS1 - top) / h;
        final hw1 = (0.6 + (maxHalf - 0.6) * f1).round();
        for (var x = cx - hw1; x <= cx + hw1; x++) {
          final rel = hw1 == 0 ? 0.0 : (x - cx) / hw1;
          if (rel > 0.55 && ti.isOdd) continue;
          px.p(x, yS1, rel < 0.15 ? _white : _snow);
        }
        final yS2 = bot - 1;
        final f2 = h == 0 ? 1.0 : (yS2 - top) / h;
        final hw2 = (0.6 + (maxHalf - 0.6) * f2).round();
        for (var x = cx - hw2; x <= cx + hw2; x++) {
          final rel = hw2 == 0 ? 0.0 : (x - cx) / hw2;
          if (rel > 0.25 && rel < 0.65) continue;
          px.p(x, yS2, rel < -0.2 ? _white : (rel > 0.2 ? _snowSh : _snow));
        }
        px.p(cx - maxHalf, bot, _snow);
      } else {
        // v1 (ince 5 katlı): daha zarif, soldan sağa incelen doğal kar etekleri
        // (zebra çizgisi yapmadan koyu yeşil çam gövdesini korur).
        final yS = bot - 1;
        final fS = h == 0 ? 1.0 : (yS - top) / h;
        final hwS = (0.6 + (maxHalf - 0.6) * fS).round();
        for (var x = cx - hwS; x <= cx + hwS; x++) {
          final rel = hwS == 0 ? 0.0 : (x - cx) / hwS;
          if (rel > 0.35 && ti != tiers.length - 1) continue;
          px.p(x, yS, rel < -0.15 ? _white : (rel > 0.15 ? _snowSh : _snow));
        }
        if (ti > 0) {
          final yUp = bot - 2;
          final fUp = h == 0 ? 1.0 : (yUp - top) / h;
          final hwUp = (0.6 + (maxHalf - 0.6) * fUp).round();
          for (var x = cx - hwUp; x <= cx + 1; x++) {
            px.p(x, yUp, x < cx ? _white : _snow);
          }
        }
        px.p(cx - maxHalf, bot, _snow);
      }
    }
  }

  if (t.season == GardenSeason.summer || t.season == GardenSeason.autumn) {
    final cones =
        v == 0 ? const [(7, 19), (12, 23), (8, 25)] : const [(8, 15), (12, 20)];
    for (final (kx, ky) in cones) {
      px.p(kx, ky, _barkLt);
      px.p(kx, ky + 1, _barkDp);
    }
  }

  if (t.season == GardenSeason.autumn) {
    px.p(6, 25, _oakAutumn.light);
    px.p(14, 24, _oakAutumn.mid);
    px.r(5, 32, 2, 1, _oakAutumn.mid);
  }

  if (t.winter) {
    px.r(6, 31, 3, 1, _white);
    px.r(11, 31, 3, 1, _snowSh);
  }

  px.outline(_ol);
}

// ── 5. Çalı (18×12, 4 varyant: düz yeşil, çiçekli, meyveli, budanmış topiary) ──

void _paintBush(GPx px, int v, GardenTime t) {
  final ramp = _bushRamp(t.season);

  if (v == 3) {
    // Varyant 3: Budanmış topiary küresi.
    px.r(8, 8, 2, 3, _barkMd);
    px.p(8, 8, _barkLt);
    px.p(9, 10, _barkDp);
    px.r(6, 10, 6, 1, t.winter ? _snow : ramp.dark);
    if (t.winter) {
      px.r(6, 10, 3, 1, _white);
      px.r(10, 10, 2, 1, _snowSh);
    } else {
      px.r(7, 10, 2, 1, ramp.mid);
    }

    _paintScallopedClump(
      px,
      9.0,
      5.0,
      4.9,
      3.9,
      phase: 1.4,
      scallop: 0.08,
      colorAt: (x, y, dx, dy) {
        final rNorm = sqrt(dx * dx + dy * dy);
        if (rNorm > 0.78 && dy > 0.25) return ramp.deep;
        final tuft =
            sin(x * 0.75 + y * 0.45) * 0.14 + cos(x * 0.45 - y * 0.75) * 0.12;
        final score = -dx * 0.58 - dy * 0.76 + tuft;
        if (score > 0.62) return ramp.hi;
        if (score > 0.24) return ramp.light;
        if (score > -0.18) return ramp.mid;
        if (score > -0.55) return ramp.dark;
        return ramp.deep;
      },
    );

    if (t.winter) {
      px.r(6, 1, 6, 1, _white);
      px.r(5, 2, 8, 1, _white);
      px.r(10, 2, 3, 1, _snow);
      px.r(5, 3, 3, 1, _snow);
      px.r(8, 3, 5, 1, _snowSh);
      px.r(6, 4, 2, 1, _snowSh);
    }
    px.outline(_ol);
    return;
  }

  final clumps = switch (v) {
    0 => const [
        _Clump(5.0, 7.6, 4.0, 2.8, tier: 0),
        _Clump(13.0, 7.6, 4.0, 2.8, tier: 0),
        _Clump(9.0, 8.2, 5.2, 2.4, tier: 0),
        _Clump(6.5, 5.4, 3.8, 2.8, tier: 1),
        _Clump(11.8, 5.6, 3.6, 2.6, tier: 1),
        _Clump(9.0, 4.2, 4.0, 2.7, tier: 2),
      ],
    1 => const [
        _Clump(4.6, 7.8, 3.8, 2.6, tier: 0),
        _Clump(13.4, 7.8, 3.8, 2.6, tier: 0),
        _Clump(9.0, 8.2, 5.4, 2.4, tier: 0),
        _Clump(7.0, 5.2, 4.0, 2.8, tier: 1),
        _Clump(11.5, 5.2, 4.0, 2.8, tier: 1),
        _Clump(9.2, 4.0, 3.8, 2.6, tier: 2),
      ],
    _ => const [
        _Clump(5.2, 7.6, 4.1, 2.8, tier: 0),
        _Clump(12.8, 7.6, 4.1, 2.8, tier: 0),
        _Clump(9.0, 8.0, 5.2, 2.5, tier: 0),
        _Clump(6.2, 4.8, 3.8, 2.9, tier: 1),
        _Clump(12.0, 5.4, 3.8, 2.7, tier: 1),
        _Clump(9.2, 3.8, 4.0, 2.7, tier: 2),
      ],
  };

  _drawLeafCanopy(
    px,
    clumps,
    ramp,
    seed: 409 + v * 41 + t.season.index * 11,
    scallop: 0.14,
  );

  if (t.winter) {
    px.r(6, 1, 6, 1, _white);
    px.r(4, 2, 10, 1, _white);
    px.r(11, 2, 3, 1, _snow);
    px.r(3, 3, 12, 1, _snow);
    px.r(4, 3, 5, 1, _white);
    px.r(11, 3, 4, 1, _snowSh);
    px.r(3, 4, 2, 1, _snow);
    px.r(7, 4, 3, 1, _snow);
    px.r(12, 4, 3, 1, _snowSh);
    px.p(8, 5, _snowSh);
    px.p(14, 5, _snowSh);
  }

  if (v == 1) {
    if (t.winter) {
      for (final (fx, fy) in const [(4, 7), (9, 6), (13, 7)]) {
        px.p(fx, fy, _white);
        px.p(fx + 1, fy, const Color(0xFFFFD0E2));
      }
    } else {
      final (hi, md, dk) = switch (t.season) {
        GardenSeason.spring => (
            const Color(0xFFFFEAF2),
            const Color(0xFFFF88B4),
            const Color(0xFFD65486),
          ),
        GardenSeason.summer => (
            const Color(0xFFFFF8B8),
            const Color(0xFFFFD848),
            const Color(0xFFD9981E),
          ),
        _ => (
            const Color(0xFFFFC6DA),
            const Color(0xFFD85E90),
            const Color(0xFFA23864),
          ),
      };
      for (final (fx, fy) in const [(5, 5), (9, 3), (12, 6), (7, 7), (14, 7)]) {
        _drawDotCluster(px, fx, fy, hi, md, dk);
      }
    }
  } else if (v == 2) {
    if (t.season == GardenSeason.spring) {
      for (final (bx, by) in const [(5, 5), (9, 4), (13, 6), (7, 7)]) {
        px.p(bx, by, _white);
        px.p(bx + 1, by, const Color(0xFFD8F0C4));
      }
    } else if (t.season == GardenSeason.summer) {
      // Parlak yakut kırmızı sulu meyveler (çiçeklerden net ayrılır).
      const berrySpots = [(4, 6), (8, 4), (12, 5), (6, 8), (11, 8)];
      for (var i = 0; i < berrySpots.length; i++) {
        final (bx, by) = berrySpots[i];
        px.p(bx, by, i == 1 ? const Color(0xFFFFB8C2) : _redLt);
        px.p(bx + 1, by, _redMd);
        px.p(bx, by + 1, _redMd);
        px.p(bx + 1, by + 1, _redDp);
      }
    } else if (t.season == GardenSeason.autumn) {
      const bHi = Color(0xFFD8A0FF);
      const bMd = Color(0xFF7B32A8);
      const bDk = Color(0xFF4B186E);
      for (final (bx, by) in const [(4, 6), (9, 4), (13, 6), (7, 8), (11, 8)]) {
        _drawDotCluster(px, bx, by, bHi, bMd, bDk);
      }
    } else {
      for (final (bx, by) in const [(4, 7), (8, 7), (12, 7), (10, 8)]) {
        px.p(bx, by, _redLt);
        px.p(bx + 1, by, _redMd);
      }
    }
  }

  px.outline(_ol);
}

// ── 6. Çit çalısı (24×12, 2 varyant — YAN YANA KESİNTİSİZ DÖŞENİR!) ──

void _paintHedge(GPx px, int v, GardenTime t) {
  final ramp = switch (t.season) {
    GardenSeason.spring => _hedgeSpring,
    GardenSeason.summer => _hedgeSummer,
    GardenSeason.autumn => _hedgeAutumn,
    GardenSeason.winter => _bushWinter,
  };

  // Tam 24px yatay saran (modulo 24) yuvarlak şimşir yaprak yastığı yardımcısı.
  void wrapTuft(int cx, int cy, int w, int h, Color col) {
    for (var dy = 0; dy < h; dy++) {
      final y = cy + dy;
      if (y < 1 || y > 10) continue;
      for (var dx = 0; dx < w; dx++) {
        px.p((cx + dx) % 24, y, col);
      }
    }
  }

  // 1. Temel 3B kütle: güneşli üst düzlem (y = 1..3), gölgeli ön yüz (y = 4..10).
  for (var x = 0; x < 24; x++) {
    final topY = (x == 0 || x == 8 || x == 16) ? 2 : 1;
    for (var y = topY; y <= 10; y++) {
      Color col;
      if (y <= 2) {
        col = ramp.light;
      } else if (y == 3) {
        col = ramp.mid;
      } else if (y <= 7) {
        col = ramp.dark;
      } else if (y == 8) {
        col = ramp.dark;
      } else {
        col = ramp.deep;
      }
      px.p(x, y, col);
    }
  }

  // 2. Üst düzlemde şaşırtmalı aydınlık şimşir öbekleri (çapraz çizgisiz!).
  for (final cx in const [1, 9, 17]) {
    wrapTuft(cx, 1, 5, 1, ramp.hi);
    wrapTuft(cx + 1, 2, 5, 1, ramp.light);
    wrapTuft(cx + 5, 3, 2, 1, ramp.dark); // küçük budama çukuru
  }

  // 3. Ön yüzde tuğla gibi şaşırtmalı yuvarlak yaprak yastıkları (dikişsiz!).
  // Üst sıra (y = 4..6).
  for (final cx in const [0, 6, 12, 18]) {
    wrapTuft(cx + 1, 4, 4, 2, ramp.mid);
    wrapTuft(cx + 1, 4, 2, 1, ramp.light);
    wrapTuft(cx + 3, 6, 2, 1, ramp.deep);
  }
  // Alt sıra (y = 6..9, 3px kaydırılmış).
  for (final cx in const [3, 9, 15, 21]) {
    wrapTuft(cx + 1, 6, 4, 2, ramp.mid);
    wrapTuft(cx + 1, 6, 2, 1, ramp.light);
    wrapTuft(cx + 2, 8, 3, 1, ramp.deep);
  }

  // Sonbahar: üst düzlemde birkaç dökülmüş yaprak.
  if (t.season == GardenSeason.autumn) {
    px.r(4, 2, 2, 1, _oakAutumn.light);
    px.r(13, 2, 2, 1, _oakAutumn.mid);
    px.p(20, 3, _oakAutumn.light);
  }

  // Kış: üst düzlemi kesintisiz saran yumuşak dalgalı kar örtüsü.
  if (t.winter) {
    for (var x = 0; x < 24; x++) {
      final topY = (x == 0 || x == 8 || x == 16) ? 2 : 1;
      final a = 2 * pi * x / 24.0;
      final drop = sin(a * 3.0 + 0.6) > 0.25 ? 4 : 3;
      for (var y = topY; y <= drop; y++) {
        final col = y == topY
            ? _white
            : (y == drop ? _snowSh : (y == topY + 1 ? _white : _snow));
        px.p(x, y, col);
      }
      if (drop + 1 <= 10) px.p(x, drop + 1, ramp.deep);
    }
  }

  // Varyant 1: Çiçekli çit çalısı (belirgin, dolgun çift renkli çiçek öbekleri).
  if (v == 1) {
    if (t.winter) {
      for (final (fx, fy) in const [
        (3, 6),
        (9, 8),
        (15, 6),
        (21, 7),
        (12, 7)
      ]) {
        px.p(fx, fy, _white);
        px.p((fx + 1) % 24, fy, _redMd);
        px.p(fx, fy + 1, _redDp);
      }
    } else {
      final (hi1, md1, hi2, md2) = switch (t.season) {
        GardenSeason.spring => (
            _white,
            const Color(0xFFFF78AA),
            const Color(0xFFFFE6F0),
            const Color(0xFFFFB2CE),
          ),
        GardenSeason.summer => (
            _goldHi,
            _goldMd,
            const Color(0xFFFFB4C4),
            const Color(0xFFFF5E88),
          ),
        _ => (
            const Color(0xFFE6C2FF),
            const Color(0xFF9C5CD4),
            _goldHi,
            _goldMd,
          ),
      };
      const spots = [
        (2, 2),
        (7, 5),
        (11, 2),
        (15, 6),
        (20, 4),
        (4, 7),
        (19, 8),
      ];
      for (var i = 0; i < spots.length; i++) {
        final (fx, fy) = spots[i];
        final hi = i.isEven ? hi1 : hi2;
        final md = i.isEven ? md1 : md2;
        px.p(fx, fy, hi);
        px.p((fx + 1) % 24, fy, md);
        if (fy + 1 <= 9) px.p(fx, fy + 1, md);
      }
    }
  }

  px.outline(_ol);
}

// ── 7. Çiçek tarhı (26×12, 3 varyant — taş/tuğla kenarlı oval yatak) ──

void _paintFlowerBed(GPx px, int v, GardenTime t) {
  final (rimHi, rimLt, rimMd, rimDk, rimDp) = _flowerBedRim(v, t);

  px.ellipse(13.0, 7.9, 11.8, 3.1, rimDk);
  px.ellipse(13.0, 7.2, 11.6, 2.8, rimMd);
  for (var x = 2; x <= 23; x++) {
    final dx = (x - 13.0) / 11.5;
    if (dx.abs() > 0.96) continue;
    final yBot = (7.9 + 2.8 * sqrt(max(0.0, 1 - dx * dx))).round().clamp(7, 10);
    final isJoint = (x + v * 2) % 4 == 0;
    for (var y = yBot - 2; y <= yBot; y++) {
      if (y < 6) continue;
      if (isJoint && y >= yBot - 1) {
        px.p(x, y, rimDp);
      } else if (y == yBot) {
        px.p(x, y, dx > 0.25 ? rimDp : rimDk);
      } else if (y == yBot - 2) {
        px.p(x, y, dx < 0.15 ? rimHi : rimLt);
      } else {
        px.p(x, y, dx < -0.25 ? rimLt : (dx > 0.35 ? rimDk : rimMd));
      }
    }
  }

  px.ellipse(13.0, 6.4, 9.4, 1.9, t.winter ? _soilDk : _soilMd);
  if (!t.winter) {
    px.ellipse(13.0, 6.1, 8.6, 1.3, _soilDp);
    for (final (sx, sy) in const [(7, 6), (11, 7), (16, 6), (19, 7)]) {
      px.p(sx, sy, _soilLt);
    }
  }

  if (t.winter) {
    px.ellipse(12.2, 5.4, 8.8, 2.0, _snow);
    px.ellipse(10.0, 4.4, 5.2, 1.3, _white);
    px.ellipse(16.8, 5.6, 4.6, 1.5, _snowSh);
    px.r(15, 5, 4, 1, _snow);
    px.r(3, 6, 3, 1, _white);
    px.r(19, 6, 3, 1, _snowSh);
    px.r(12, 7, 2, 1, _soilDk);

    if (v == 0) {
      px.r(7, 3, 4, 3, _bushWinter.dark);
      px.r(8, 3, 2, 2, _bushWinter.mid);
      px.p(8, 3, _bushWinter.light);
      px.p(9, 4, _redLt);
      px.p(10, 4, _redMd);
      px.r(15, 4, 4, 2, _bushWinter.dark);
      px.p(16, 4, _bushWinter.light);
      px.p(17, 4, _redMd);
    } else if (v == 1) {
      for (final (gx, gy) in const [(7, 3), (12, 2), (17, 3)]) {
        px.r(gx, gy, 1, 3, _bushWinter.light);
        px.p(gx + 1, gy, _white);
        px.p(gx + 1, gy + 1, _snowSh);
      }
    } else {
      // Karda yayılan alçak, doğal çam/şimşir dalları (dik mumlar yerine!).
      px.ellipse(9.5, 4.4, 3.0, 1.5, _bushWinter.dark);
      px.r(8, 3, 3, 1, _bushWinter.light);
      px.r(9, 4, 2, 1, _bushWinter.mid);
      px.ellipse(16.5, 4.8, 2.8, 1.3, _bushWinter.dark);
      px.r(15, 4, 3, 1, _bushWinter.mid);
      px.p(15, 4, _bushWinter.light);
      px.r(8, 2, 2, 1, _white); // dallarda hafif kar
    }
    px.outline(_ol);
    return;
  }

  final leaf = _bushRamp(t.season);
  px.ellipse(13.0, 5.5, 8.8, 1.9, leaf.deep);
  px.ellipse(12.2, 5.0, 7.6, 1.5, leaf.mid);
  for (final lx in const [6, 10, 14, 18]) {
    px.p(lx, 4, leaf.light);
  }

  final palette = _flowerBedPalette(v, t);

  final spots = switch (v) {
    0 => const [(6, 4), (9, 2), (13, 3), (17, 2), (20, 4), (11, 5), (16, 5)],
    1 => const [(6, 4), (9, 3), (13, 2), (17, 3), (20, 4), (10, 5), (16, 5)],
    _ => const [(6, 3), (10, 2), (14, 4), (18, 2), (20, 4), (9, 5), (16, 5)],
  };
  for (var i = 0; i < spots.length; i++) {
    final (fx, fy) = spots[i];
    final (hi, md, core) = palette[i % palette.length];
    if (fy <= 3) {
      px.p(fx, fy + 2, _stemDk);
      _drawMiniBloom(px, fx, fy, md, hi, core);
    } else {
      _drawDotCluster(px, fx, fy, hi, md, core);
    }
  }
  // Taş kenardan taşan 1-2 ufak yaprak dokunuşu.
  px.p(5, 6, leaf.mid);
  px.p(20, 6, leaf.dark);

  px.outline(_ol);
}

// ── 8. Gül çalısı (14×12, 2 varyant: kırmızı ve beyaz güller) ──

void _paintRoseBush(GPx px, int v, GardenTime t) {
  if (t.winter) {
    // Kış: kar yastığı, 3 açık ayrık dikenli dal ve dış hatlı kar şapkaları
    // (karlı zeminde de net okunur!).
    px.ellipse(7.0, 9.2, 4.8, 1.8, _snow);
    px.r(4, 8, 5, 1, _white);
    px.r(8, 9, 4, 1, _snowSh);
    px.r(6, 7, 2, 3, _barkMd);
    px.p(6, 7, _barkLt);

    // Aralarında boşluk bırakılmış 3 ayrık gül dalı (topak olmaz).
    px.line(6, 7, 3, 4, _barkDk);
    px.p(3, 4, _barkMd);
    px.r(7, 3, 1, 4, _barkMd);
    px.line(8, 7, 10, 4, _barkDk);
    px.p(10, 4, _barkMd);

    // Dal tepelerinde dış hatla belirginleşen minik kar yastıkları.
    px.r(2, 3, 2, 1, _white);
    px.p(3, 3, _snow);
    px.r(6, 2, 2, 1, _white);
    px.p(7, 2, _snowSh);
    px.r(10, 3, 2, 1, _white);
    px.p(11, 3, _snowSh);

    // Kırmızı gülde asimetrik iki parlak kuşburnu; beyaz gülde buzlu tomurcuk.
    if (v == 0) {
      px.p(4, 5, _redMd);
      px.p(10, 5, _redLt);
    } else {
      px.p(4, 5, _snowSh);
      px.p(10, 5, _white);
    }
    px.outline(_ol);
    return;
  }

  px.r(6, 9, 2, 2, _barkDk);
  px.p(6, 9, _barkMd);

  final leaf = switch (t.season) {
    GardenSeason.spring => _bushSpring,
    GardenSeason.summer => const _LeafRamp(
        Color(0xFF143C20),
        Color(0xFF215A2A),
        Color(0xFF367E38),
        Color(0xFF58A64C),
        Color(0xFF84CE68),
      ),
    _ => const _LeafRamp(
        Color(0xFF4D3E1C),
        Color(0xFF6E5826),
        Color(0xFF947432),
        Color(0xFFB89444),
        Color(0xFFD6B45A),
      ),
  };

  final clumps = v == 0
      ? const [
          _Clump(4.5, 7.2, 3.2, 2.5, tier: 0),
          _Clump(9.5, 7.2, 3.2, 2.5, tier: 0),
          _Clump(7.0, 5.2, 4.1, 3.1, tier: 1),
          _Clump(5.8, 3.6, 2.7, 2.1, tier: 2),
          _Clump(8.8, 4.2, 2.7, 2.1, tier: 2),
        ]
      : const [
          _Clump(4.6, 7.4, 3.2, 2.4, tier: 0),
          _Clump(9.4, 7.0, 3.2, 2.6, tier: 0),
          _Clump(7.0, 5.2, 4.1, 3.1, tier: 1),
          _Clump(8.2, 3.5, 2.7, 2.1, tier: 2),
          _Clump(5.2, 4.4, 2.6, 2.1, tier: 2),
        ];

  _drawLeafCanopy(px, clumps, leaf, seed: 503 + v * 19, scallop: 0.14);

  final (hi, md, dk) = v == 0
      ? (_redLt, _redMd, _redDp)
      : (_white, const Color(0xFFEDF0F6), const Color(0xFFB2BCCB));

  if (t.season == GardenSeason.spring) {
    px.r(5, 3, 3, 2, leaf.deep);
    _drawDotCluster(px, 6, 3, hi, md, dk);
    for (final (rx, ry) in const [(4, 6), (9, 5), (7, 7)]) {
      px.p(rx, ry, hi);
      px.p(rx + 1, ry, md);
    }
  } else if (t.season == GardenSeason.summer) {
    final roses = v == 0
        ? const [(5, 2), (9, 4), (3, 6), (7, 5), (9, 7)]
        : const [(7, 2), (4, 4), (9, 5), (5, 7), (8, 7)];
    for (final (rx, ry) in roses) {
      px.p(rx, ry + 2, leaf.deep);
      _drawDotCluster(px, rx, ry, hi, md, dk);
    }
  } else {
    _drawDotCluster(px, 6, 3, hi, md, dk);
    _drawDotCluster(px, 9, 6, hi, md, dk);
    for (final (hx, hy) in const [(4, 6), (8, 7), (4, 4)]) {
      px.p(hx, hy, const Color(0xFFFF7A32));
      px.p(hx, hy + 1, const Color(0xFFC4381E));
    }
  }

  px.outline(_ol);
}

// ── 9. Ayçiçekleri (14×22, 1 varyant — 4 mevsimlik yaşam döngüsü) ──

void _paintSunflowers(GPx px, GardenTime t) {
  switch (t.season) {
    case GardenSeason.spring:
      px.ellipse(7.0, 19.6, 4.8, 1.4, _soilMd);
      px.r(3, 20, 8, 1, _soilDp);
      px.p(5, 19, _soilLt);
      px.p(8, 19, _soilLt);

      px.r(4, 15, 1, 5, _stemMd);
      px.r(2, 16, 2, 1, _bushSpring.light);
      px.p(3, 17, _bushSpring.mid);
      px.r(5, 15, 2, 1, _bushSpring.hi);
      px.p(4, 14, _bushSpring.hi);

      px.r(7, 12, 1, 8, _stemDk);
      px.r(7, 12, 1, 5, _stemMd);
      px.r(5, 14, 2, 2, _bushSpring.light);
      px.p(5, 14, _bushSpring.hi);
      px.r(8, 15, 2, 2, _bushSpring.mid);
      px.p(9, 16, _bushSpring.dark);
      px.r(6, 11, 3, 1, _bushSpring.mid);
      px.p(7, 10, _goldLt);

      px.r(10, 16, 1, 4, _stemMd);
      px.r(9, 16, 1, 1, _bushSpring.light);
      px.r(11, 16, 2, 1, _bushSpring.mid);
      px.p(10, 15, _bushSpring.hi);

    case GardenSeason.summer:
      px.r(4, 19, 7, 2, _bushSummer.dark);
      px.r(5, 18, 5, 2, _bushSummer.mid);
      px.r(5, 8, 2, 13, _stemMd);
      px.r(5, 8, 1, 13, _stemLt);
      px.r(6, 13, 1, 8, _stemDk);
      px.r(9, 12, 2, 9, _stemDk);
      px.r(9, 12, 1, 9, _stemMd);

      px.r(2, 13, 3, 2, _bushSummer.light);
      px.p(2, 13, _bushSummer.hi);
      px.p(4, 15, _bushSummer.dark);
      px.r(7, 15, 2, 2, _bushSummer.mid);
      px.r(11, 15, 2, 2, _bushSummer.mid);
      px.p(12, 16, _bushSummer.dark);
      px.r(3, 17, 2, 2, _bushSummer.mid);

      // Büyük ana ayçiçeği başı: sıcak altın taç + turuncu iç halka + dokulu göbek.
      px.r(4, 1, 3, 1, _goldHi);
      px.r(3, 2, 5, 1, _goldLt);
      px.r(2, 3, 7, 3, _goldMd);
      px.r(3, 6, 5, 1, _goldMd);
      px.r(4, 7, 3, 1, _goldDk);
      px.p(2, 3, _goldHi);
      px.p(3, 2, _goldHi);
      px.p(5, 1, _goldHi);
      px.p(8, 3, _goldLt);
      px.p(8, 5, _goldDk);
      px.p(7, 6, _goldDk);
      px.p(2, 5, _goldLt);
      // Göbek çevresinde hafif sıcak kehribar halka.
      px.p(5, 2, const Color(0xFFE8961E));
      px.p(3, 4, const Color(0xFFE8961E));
      px.p(7, 4, _goldDk);
      px.p(5, 6, _goldDk);
      // 3×3 çekirdek göbeği.
      px.r(4, 3, 3, 3, _barkDp);
      px.p(4, 3, _barkLt);
      px.p(5, 4, _barkMd);
      px.p(6, 3, _barkDk);
      px.p(4, 5, _barkDk);

      // İkinci sağ ayçiçeği.
      px.r(9, 7, 2, 1, _goldHi);
      px.r(8, 8, 4, 2, _goldMd);
      px.p(8, 8, _goldLt);
      px.r(9, 10, 2, 1, _goldDk);
      px.p(11, 9, _goldDk);
      px.r(9, 8, 2, 2, _barkDp);
      px.p(9, 8, _barkMd);

    case GardenSeason.autumn:
      // Sonbahar: olgun çekirdeklerin ağırlığıyla belirgin biçimde boynu bükük ayçiçekleri.
      const dryDk = Color(0xFF665826);
      const dryMd = Color(0xFF8C7A34);
      const dryLt = Color(0xFFB8A04A);

      px.r(4, 19, 7, 2, dryDk);
      px.r(5, 18, 4, 2, dryMd);
      // Çoban asası gibi kıvrılan ana sap.
      px.r(6, 8, 1, 13, dryMd);
      px.r(5, 11, 1, 10, dryLt);
      px.p(5, 7, dryLt);
      px.p(4, 6, dryLt);
      px.p(3, 7, dryMd);
      // Sağ sap.
      px.r(9, 11, 1, 10, dryDk);
      px.p(10, 10, dryMd);
      px.p(11, 11, dryDk);
      // Kurumuş sarkan yapraklar.
      px.r(3, 15, 2, 1, dryMd);
      px.p(2, 16, dryDk);
      px.r(7, 15, 2, 1, dryLt);
      px.p(8, 16, dryDk);

      // Büyük öne sarkmış tohum başı (üstte koyu çanak, altta sarkan altın yapraklar).
      px.r(2, 8, 4, 2, _barkDk);
      px.r(2, 9, 3, 2, _barkDp);
      px.p(3, 9, _barkMd);
      px.p(1, 9, _goldMd);
      px.p(1, 10, _goldDk);
      px.p(2, 11, _goldMd);
      px.p(3, 11, _goldDk);
      px.p(4, 11, _goldMd);
      px.p(5, 10, _goldDk);

      // İkinci eğik sağ baş.
      px.r(9, 12, 3, 2, _barkDp);
      px.p(10, 12, _barkMd);
      px.p(9, 14, _goldDk);
      px.p(10, 14, _goldMd);
      px.p(11, 14, _goldDk);
      px.p(12, 13, _goldMd);

    case GardenSeason.winter:
      // Kış: kar yığınından çıkan soluk kuru saplar ve tepelerinde kar şapkaları.
      const stalkDk = Color(0xFF6B5B4A);
      const stalkMd = Color(0xFF8E7B64);
      const stalkLt = Color(0xFFB8A48A);

      px.ellipse(7.0, 19.4, 5.2, 1.8, _snow);
      px.r(3, 18, 6, 1, _white);
      px.r(8, 19, 4, 1, _snowSh);

      px.r(6, 10, 1, 9, stalkMd);
      px.p(6, 11, stalkLt);
      px.p(6, 14, stalkLt);
      px.p(5, 9, stalkLt);
      px.p(4, 9, stalkDk);
      px.r(9, 13, 1, 6, stalkMd);
      px.p(9, 14, stalkLt);
      px.p(10, 12, stalkLt);
      px.p(7, 15, stalkDk);

      px.r(2, 10, 3, 2, stalkDk);
      px.r(2, 9, 4, 1, _snow);
      px.r(3, 8, 2, 1, _white);
      px.r(9, 13, 3, 2, stalkDk);
      px.r(9, 12, 3, 1, _white);
      px.p(11, 13, _snowSh);
  }

  px.outline(_ol);
}

// ── 10. Lavanta sırası (24×10, 1 varyant — yazın mor çiçek başakları) ──

void _paintLavender(GPx px, GardenTime t) {
  const sageDp = Color(0xFF284838);
  const sageDk = Color(0xFF3E6A52);
  const sageMd = Color(0xFF5D8F70);
  const sageLt = Color(0xFF86B896);

  if (t.winter) {
    // 4 belirgin kavisli kar öbeği (aralarında hafif gölge girintisi).
    for (final cx in const [4.5, 9.5, 14.5, 19.5]) {
      px.ellipse(cx, 7.2, 3.0, 1.8, sageDp);
      px.ellipse(cx - 0.3, 6.7, 2.3, 1.3, sageDk);
      px.ellipse(cx, 5.3, 2.6, 1.5, _snow);
      px.r(cx.round() - 1, 4, 2, 1, _white);
      px.p(cx.round() + 2, 5, _snowSh);
    }
    // Öbek aralarında ince kar çukuru gölgesi.
    for (final vx in const [7, 12, 17]) {
      px.p(vx, 5, _snowSh);
    }
    // Kardan çıkan donmuş gümüşi-eflatun lavanta uçları.
    for (final (sx, sy) in const [(4, 3), (10, 2), (15, 3), (20, 3)]) {
      px.p(sx, sy, const Color(0xFFA89EB8));
      px.p(sx, sy + 1, sageMd);
    }
    px.outline(_ol);
    return;
  }

  final leafDk =
      t.season == GardenSeason.autumn ? const Color(0xFF5A6242) : sageDk;
  final leafMd =
      t.season == GardenSeason.autumn ? const Color(0xFF7B845A) : sageMd;
  final leafLt =
      t.season == GardenSeason.autumn ? const Color(0xFFA0A876) : sageLt;

  for (final cx in const [4.5, 9.5, 14.5, 19.5]) {
    px.ellipse(cx, 7.2, 3.2, 1.9, sageDp);
    px.ellipse(cx - 0.3, 6.6, 2.8, 1.6, leafDk);
    px.ellipse(cx - 0.6, 6.1, 2.0, 1.2, leafMd);
    px.p(cx.round() - 1, 5, leafLt);
  }

  const spikes = [
    (3, 2),
    (5, 1),
    (6, 3),
    (9, 1),
    (11, 2),
    (13, 3),
    (14, 1),
    (16, 2),
    (19, 1),
    (21, 2),
  ];

  switch (t.season) {
    case GardenSeason.spring:
      for (final (sx, topY) in spikes) {
        final sy = topY + 2;
        px.r(sx, sy, 1, 6 - sy, leafMd);
        px.p(sx, sy, const Color(0xFFCBB4F4));
        if (topY == 1) px.p(sx, sy - 1, const Color(0xFFE8DCFF));
      }
    case GardenSeason.summer:
      const lavDp = Color(0xFF422086);
      const lavMd = Color(0xFF885CE0);
      const lavLt = Color(0xFFBC96FF);
      const lavHi = Color(0xFFE8D8FF);
      for (final (sx, topY) in spikes) {
        px.r(sx, topY + 3, 1, 4 - topY, leafDk);
        px.p(sx, topY, topY == 1 ? lavHi : lavLt);
        px.p(sx, topY + 1, lavLt);
        px.p(sx, topY + 2, lavMd);
        px.p(sx, topY + 3, lavDp);
      }
    case GardenSeason.autumn:
      const dryLav = Color(0xFF826890);
      const dryLavHi = Color(0xFFA890B6);
      const dryLavDk = Color(0xFF5E4A68);
      for (final (sx, topY) in spikes) {
        final sy = topY + 1;
        px.r(sx, sy + 2, 1, 5 - sy, leafDk);
        px.p(sx, sy, topY == 1 ? dryLavHi : dryLav);
        px.p(sx, sy + 1, dryLav);
        px.p(sx, sy + 2, dryLavDk);
      }
    case GardenSeason.winter:
      break;
  }

  px.outline(_ol);
}

// ── 11. Uzun otlar (12×8, 3 varyant — sivri, doğal kır otu demetleri) ──

void _paintTallGrass(GPx px, int v, GardenTime t) {
  if (t.winter) {
    px.r(2, 5, 8, 2, _snow);
    px.r(3, 5, 4, 1, _white);
    px.r(6, 6, 4, 1, _snowSh);
    px.outline(_ol);

    const frostDk = Color(0xFF7A7062);
    const frostLt = Color(0xFFB4AA98);
    final blades = switch (v) {
      0 => const [(3, 3, 4, 5), (6, 2, 6, 5), (9, 3, 8, 5)],
      1 => const [(4, 3, 4, 5), (7, 2, 6, 5), (10, 3, 8, 5)],
      _ => const [(3, 2, 3, 5), (6, 4, 6, 5), (9, 3, 8, 5)],
    };
    for (final (x1, y1, x0, y0) in blades) {
      px.line(x0, y0, x1, y1, frostDk);
      px.p(x1, y1, frostLt);
    }
    return;
  }

  final (dk, md, lt, hi) = switch (t.season) {
    GardenSeason.spring => (
        const Color(0xFF225C24),
        const Color(0xFF42983A),
        const Color(0xFF78CE54),
        const Color(0xFFB8F682),
      ),
    GardenSeason.summer => (
        const Color(0xFF1A4E22),
        const Color(0xFF347C32),
        const Color(0xFF5CA844),
        const Color(0xFF8ED664),
      ),
    _ => (
        const Color(0xFF705020),
        const Color(0xFFA67E32),
        const Color(0xFFD4AA4A),
        const Color(0xFFF4DC82),
      ),
  };

  // Sivri uçlu, tabanda daralmadan köklenen kır otu silueti (çim üzerinde de
  // net okunur; düz dikdörtgen değil, havada uçuşan başak yok!).
  switch (v) {
    case 0: // 3 sivri kavisli yapraklı yelpaze küme.
      px.r(3, 5, 6, 2, dk);
      px.r(2, 4, 2, 2, md);
      px.p(2, 3, hi);
      px.r(5, 3, 2, 3, md);
      px.p(5, 2, lt);
      px.p(5, 1, hi);
      px.p(6, 3, lt);
      px.r(8, 4, 2, 2, dk);
      px.p(9, 3, lt);
      px.p(4, 5, lt);
    case 1: // Rüzgârla sağa eğilen asimetrik uzun demet.
      px.r(3, 5, 6, 2, dk);
      px.r(3, 4, 2, 2, lt);
      px.p(3, 3, hi);
      px.r(5, 3, 2, 3, md);
      px.p(6, 2, lt);
      px.p(7, 1, hi);
      px.r(8, 3, 2, 3, dk);
      px.p(9, 2, lt);
      px.p(10, 4, md);
    default: // Biri uzun biri kısa doğal ikili çayır kümesi.
      px.r(2, 5, 4, 2, dk);
      px.r(7, 5, 3, 2, dk);
      px.r(5, 6, 3, 1, dk);
      // Sol uzun küme.
      px.r(3, 3, 2, 3, md);
      px.p(3, 2, hi);
      px.p(2, 4, lt);
      // Sağ alçak küme.
      px.r(8, 4, 2, 2, md);
      px.p(8, 3, lt);
      px.p(9, 3, hi);
  }

  // Yaz ve sonbahar: doğrudan en uzun yaprakların ucuna oturan altın başaklar.
  if (t.season == GardenSeason.summer || t.season == GardenSeason.autumn) {
    final seedHi =
        t.season == GardenSeason.autumn ? const Color(0xFFFFF2BC) : _goldHi;
    final seedMd =
        t.season == GardenSeason.autumn ? const Color(0xFFE4BC62) : _goldMd;
    final heads = switch (v) {
      0 => const [(5, 1), (9, 3)],
      1 => const [(7, 1), (9, 2)],
      _ => const [(3, 2), (9, 3)],
    };
    for (final (hx, hy) in heads) {
      px.p(hx, hy, seedHi);
      px.p(hx, hy + 1, seedMd);
    }
  }

  px.outline(_ol);
}

// ── 12. Sazlar (12×14, 2 varyant — gölet kıyısı kamış ve sazlar) ──

void _paintReeds(GPx px, int v, GardenTime t) {
  final (bladeDp, bladeDk, bladeMd, bladeLt) = switch (t.season) {
    GardenSeason.spring => (
        const Color(0xFF1E542E),
        const Color(0xFF327C42),
        const Color(0xFF54A654),
        const Color(0xFF84CE72),
      ),
    GardenSeason.summer => (
        const Color(0xFF164228),
        const Color(0xFF28683C),
        const Color(0xFF428E4E),
        const Color(0xFF6AB668),
      ),
    GardenSeason.autumn => (
        const Color(0xFF5E481E),
        const Color(0xFF866A2E),
        const Color(0xFFB49244),
        const Color(0xFFDABC66),
      ),
    GardenSeason.winter => (
        const Color(0xFF746654),
        const Color(0xFF988A74),
        const Color(0xFFBCAE98),
        const Color(0xFFDCD0BA),
      ),
  };

  if (t.winter) {
    // Kış: temiz kar tabanı, ayrık iki soluk sap ve belirgin kar şapkalı kamışlar.
    px.r(2, 11, 8, 2, _snow);
    px.r(3, 11, 4, 1, _white);
    px.r(6, 12, 4, 1, _snowSh);

    void winterCattail(int x, int topY) {
      px.r(x, topY + 2, 1, 10 - topY, bladeMd);
      px.p(x, topY + 5, bladeLt);
      px.r(x, topY + 2, 2, 3, const Color(0xFF5C3620));
      px.p(x, topY + 2, const Color(0xFF865436));
      px.r(x, topY, 2, 2, _snow);
      px.r(x, topY, 2, 1, _white);
      px.p(x + 1, topY + 1, _snowSh);
    }

    if (v == 0) {
      winterCattail(3, 2);
      winterCattail(8, 4);
    } else {
      winterCattail(7, 2);
      px.line(4, 11, 2, 5, bladeMd);
      px.p(2, 5, bladeLt);
    }
    px.outline(_ol);
    // Dış hattan sonra 1-2 ince kırık kuru saz yaprağı (bloklaşmadan!).
    if (v == 0) {
      px.line(3, 10, 1, 7, bladeMd);
      px.line(9, 10, 10, 7, bladeDk);
    } else {
      px.line(2, 5, 1, 7, bladeLt);
      px.line(8, 10, 10, 7, bladeDk);
    }
    return;
  }

  px.r(3, 11, 6, 2, bladeDp);
  px.r(4, 10, 4, 2, bladeDk);

  if (v == 0) {
    px.line(4, 11, 1, 6, bladeMd);
    px.p(1, 6, bladeLt);
    px.line(8, 11, 10, 7, bladeDk);
    px.p(10, 7, bladeMd);
  } else {
    px.line(4, 11, 2, 4, bladeLt);
    px.line(2, 4, 1, 6, bladeMd);
    px.line(5, 11, 5, 3, bladeMd);
    px.p(5, 3, bladeLt);
    px.line(8, 11, 10, 6, bladeDk);
  }

  void cattail(int x, int topY) {
    px.r(x, topY, 1, 12 - topY, bladeDk);
    px.p(x, topY - 1, bladeLt);
    if (t.season == GardenSeason.spring) {
      px.r(x, topY + 1, 2, 3, const Color(0xFF547E3A));
      px.p(x, topY + 1, const Color(0xFF7CA856));
    } else if (t.season == GardenSeason.summer) {
      px.r(x, topY + 1, 2, 4, const Color(0xFF6B381E));
      px.r(x, topY + 1, 1, 3, const Color(0xFF985632));
      px.p(x + 1, topY + 4, const Color(0xFF422010));
    } else {
      px.r(x, topY + 1, 2, 4, const Color(0xFF5A301A));
      px.r(x - 1, topY + 1, 2, 2, const Color(0xFFF6ECD4));
      px.p(x - 1, topY + 1, _white);
      px.p(x + 1, topY + 2, const Color(0xFFDCCCAE));
      px.p(x, topY + 4, const Color(0xFF7E4626));
    }
  }

  if (v == 0) {
    cattail(4, 2);
    cattail(8, 4);
  } else {
    cattail(7, 2);
  }

  px.outline(_ol);
}

// ── 13. Kütük (12×9, 1 varyant — yaş halkaları ve yosunlu) ──

void _paintStump(GPx px, GardenTime t) {
  px.r(1, 6, 10, 2, _barkMd);
  px.r(1, 6, 3, 2, _barkLt);
  px.r(8, 6, 3, 2, _barkDk);
  px.p(10, 7, _barkDp);
  px.p(4, 7, _barkDp);
  px.p(7, 7, _barkDp);

  px.r(2, 3, 8, 4, _barkMd);
  px.r(2, 3, 2, 4, _barkLt);
  px.r(8, 3, 2, 4, _barkDk);
  px.r(9, 4, 1, 3, _barkDp);
  px.r(5, 4, 1, 3, _barkDk);
  px.p(3, 5, _barkHi);

  // Kesik üst yüzey ve net eş merkezli yaş halkası.
  px.ellipse(6.0, 2.8, 4.0, 1.7, _cutMd);
  px.ellipse(5.8, 2.6, 3.2, 1.3, _cutHi);
  px.r(4, 2, 4, 1, _cutRing);
  px.p(4, 3, _cutRing);
  px.p(7, 3, _cutRing);
  px.r(5, 2, 2, 1, _cutLt);
  px.p(5, 3, _cutHi);
  px.p(6, 3, _cutRing);

  if (t.winter) {
    px.ellipse(5.6, 2.3, 3.8, 1.4, _snow);
    px.r(3, 1, 5, 1, _white);
    px.r(6, 3, 3, 1, _snowSh);
    px.p(9, 3, _cutMd);
    px.r(1, 6, 2, 1, _white);
    px.r(9, 6, 2, 1, _snowSh);
  } else {
    final moss = _mossRamp(t.season);
    px.r(2, 4, 2, 2, moss.mid);
    px.p(2, 4, moss.light);
    px.p(1, 6, moss.dark);
    px.p(3, 6, moss.mid);

    if (t.season == GardenSeason.spring) {
      px.p(9, 4, _stemMd);
      px.p(10, 3, moss.hi);
      px.p(9, 3, moss.light);
    } else if (t.season == GardenSeason.summer) {
      px.p(9, 6, moss.mid);
      px.p(10, 5, _goldLt);
    } else {
      px.p(9, 6, const Color(0xFFF3E6CE));
      px.r(8, 5, 3, 1, _redMd);
      px.p(9, 4, _redLt);
      px.p(9, 5, _white);
      px.r(6, 2, 2, 1, _oakAutumn.mid);
    }
  }

  px.outline(_ol);
}

// ── 14. Devrik ağaç (20×8, 1 varyant — kabuk, yosun, mantar) ──

void _paintLog(GPx px, GardenTime t) {
  px.r(3, 2, 14, 5, _barkMd);
  px.r(3, 2, 14, 1, _barkLt);
  px.r(4, 2, 8, 1, _barkHi);
  px.r(3, 5, 14, 1, _barkDk);
  px.r(3, 6, 14, 1, _barkDp);
  px.r(17, 3, 2, 3, _barkDk);
  px.p(18, 4, _barkDp);
  px.p(17, 3, _barkMd);
  px.p(16, 1, _barkLt);
  px.p(17, 2, _barkMd);

  for (final (bx, by, len) in const [
    (6, 3, 3),
    (11, 4, 4),
    (7, 5, 3),
    (14, 3, 2),
  ]) {
    px.r(bx, by, len, 1, _barkDp);
  }

  px.r(1, 3, 3, 3, _cutMd);
  px.r(2, 2, 2, 5, _cutLt);
  px.p(2, 3, _cutHi);
  px.p(2, 4, _cutRing);
  px.p(3, 4, _cutRing);
  px.p(3, 5, _cutMd);

  if (t.winter) {
    px.r(3, 1, 11, 1, _white);
    px.r(2, 2, 14, 1, _snow);
    px.r(11, 2, 6, 1, _snowSh);
    px.p(6, 3, _snow);
    px.p(12, 3, _snowSh);
    px.p(16, 1, _white);
  } else {
    final moss = _mossRamp(t.season);
    px.r(6, 2, 5, 1, moss.light);
    px.r(7, 3, 4, 1, moss.mid);
    px.p(8, 4, moss.dark);
    px.p(6, 2, moss.hi);
    px.r(14, 5, 3, 1, moss.dark);
    px.p(15, 5, moss.mid);

    if (t.season == GardenSeason.spring) {
      px.p(11, 1, moss.hi);
      px.p(12, 2, moss.light);
      px.p(13, 1, moss.mid);
    } else if (t.season == GardenSeason.summer) {
      px.p(12, 2, const Color(0xFFF3E6CE));
      px.r(11, 1, 3, 1, _redMd);
      px.p(12, 1, _white);
    } else {
      // Sonbahar: iki sevimli benekli mantar + dökülmüş yapraklar.
      px.r(11, 2, 1, 2, const Color(0xFFF3E6CE));
      px.r(10, 1, 3, 1, _redMd);
      px.p(10, 1, _redLt);
      px.p(12, 1, _white);
      px.p(14, 2, const Color(0xFFF3E6CE));
      px.r(13, 1, 2, 1, _redMd);
      px.p(14, 1, _redLt);
      px.p(5, 6, _oakAutumn.light);
      px.r(10, 6, 2, 1, _oakAutumn.mid);
    }
  }

  px.outline(_ol);
}

// ── 15. Balkabakları (16×9, 1 varyant — 4 mevsimlik hasat öyküsü) ──

void _paintPumpkins(GPx px, GardenTime t) {
  switch (t.season) {
    case GardenSeason.spring:
      px.ellipse(8.0, 6.6, 6.2, 1.6, _soilMd);
      px.r(3, 7, 10, 1, _soilDp);
      px.p(5, 6, _soilLt);
      px.p(10, 6, _soilLt);
      for (final (fx, fy) in const [(4, 4), (8, 3), (12, 4)]) {
        px.r(fx, fy + 1, 1, 2, _stemDk);
        px.p(fx - 1, fy, _bushSpring.hi);
        px.p(fx, fy, _bushSpring.light);
        px.p(fx + 1, fy, _bushSpring.mid);
      }
      px.p(6, 5, _bushSpring.mid);
      px.p(10, 5, _bushSpring.light);

    case GardenSeason.summer:
      // Yaz: koyu sarmaşık üstünde parlak limon-yeşil dilimli yaz kabakları ve
      // canlı sarı-turuncu kabak çiçeği (çimden net ayrışır!).
      px.r(2, 6, 12, 2, _bushSummer.deep);
      px.p(2, 5, _bushSummer.dark);
      px.p(13, 5, _bushSummer.dark);

      const sqDp = Color(0xFF1A4E24);
      const sqDk = Color(0xFF2E7834);
      const sqMd = Color(0xFF68BE46);
      const sqLt = Color(0xFFA2E666);
      const sqHi = Color(0xFFD6FA96);

      // Sol iri dilimli yeşil yaz kabağı.
      px.ellipse(6.4, 5.2, 3.4, 2.5, sqMd);
      px.r(4, 3, 2, 4, sqLt);
      px.p(4, 3, sqHi);
      px.r(6, 3, 1, 5, sqDk);
      px.r(8, 4, 1, 4, sqDp);
      px.r(4, 7, 5, 1, sqDp);
      px.r(6, 1, 1, 2, _barkDk);
      px.p(7, 1, _stemLt);

      // Sağ küçük yeşil kabak.
      px.ellipse(11.6, 5.7, 2.5, 2.0, sqMd);
      px.r(10, 4, 1, 3, sqLt);
      px.p(10, 4, sqHi);
      px.r(12, 4, 1, 3, sqDp);
      px.p(11, 3, _barkDk);

      // Parlak altın-sarı kabak çiçeği (sol önde).
      px.p(2, 4, _goldHi);
      px.p(3, 4, _goldLt);
      px.p(2, 5, _goldMd);
      px.p(3, 5, const Color(0xFFE8861E));

    case GardenSeason.autumn:
      const pDp = Color(0xFF9C3C10);
      const pDk = Color(0xFFC45616);
      const pMd = Color(0xFFEA7C20);
      const pLt = Color(0xFFFFAA3C);
      const pHi = Color(0xFFFFD878);
      const vineDk = Color(0xFF4A5C22);
      const vineLt = Color(0xFF728A32);

      px.r(2, 6, 12, 2, vineDk);
      px.p(2, 5, vineLt);
      px.p(13, 5, vineLt);
      px.p(14, 6, vineDk);

      px.ellipse(6.2, 5.2, 3.6, 2.6, pMd);
      px.r(4, 3, 1, 4, pLt);
      px.p(4, 3, pHi);
      px.p(5, 3, pLt);
      px.r(6, 3, 1, 5, pDk);
      px.r(8, 4, 1, 4, pDp);
      px.r(4, 7, 5, 1, pDp);
      px.r(6, 1, 1, 2, vineDk);
      px.p(7, 1, vineLt);

      px.ellipse(11.4, 5.7, 2.7, 2.1, const Color(0xFFF2922A));
      px.r(10, 4, 1, 3, pLt);
      px.p(10, 4, pHi);
      px.r(12, 4, 1, 3, pDk);
      px.p(13, 6, pDp);
      px.p(11, 3, vineDk);

    case GardenSeason.winter:
      // Kış: donuk toprak kenarlı yumuşak çift tümsekli kar yığını + tepede minik
      // donmuş sap (çaydanlık/fare kuyruğu olmadan!).
      px.r(2, 7, 12, 1, _soilDk);
      px.ellipse(6.2, 5.6, 4.8, 2.3, _snow);
      px.ellipse(11.0, 6.0, 3.6, 1.9, _snow);
      px.ellipse(5.8, 4.5, 3.2, 1.3, _white);
      px.r(10, 5, 2, 1, _white);
      px.r(8, 6, 6, 1, _snowSh);
      px.r(3, 7, 10, 1, _snowSh);
      px.r(10, 7, 4, 1, _snowDp);
      // Kar tümseğinin tepesinden çıkan minik kuru balkabağı sapı.
      px.r(6, 2, 1, 2, _barkDk);
      px.p(7, 2, _barkMd);
  }

  px.outline(_ol);
}

// ── Yan ve arka görünümlerin kullandığı kapı (garden_side_nature_*.dart) ──

typedef NatureClump = _Clump;
typedef NatureRamp = _LeafRamp;

const natureCanopy = _drawLeafCanopy;
const natureScallop = _paintScallopedClump;
const natureBranch = _drawBranch;
const natureTwig = _drawTwig;
const natureBloom = _drawMiniBloom;
const natureDots = _drawDotCluster;
const natureBushRamp = _bushRamp;
const natureMossRamp = _mossRamp;
const natureFlowerBedRim = _flowerBedRim;
const natureFlowerBedPalette = _flowerBedPalette;

/// Yapraklı mevsimlerin taç kümeleri; kışın kullanılmaz.
List<NatureClump> natureCrown(String kind, int v) => switch (kind) {
      'oak' => _oakClumps(v),
      'birch' => _birchClumps(v),
      _ => _cherryClumps,
    };

/// Ağacın mevsim yaprağı. Çam dışındakiler kışın yapraksızdır.
NatureRamp natureTreeRamp(String kind, GardenSeason s) => switch ((kind, s)) {
      ('oak', GardenSeason.spring) => _oakSpring,
      ('oak', GardenSeason.summer) => _oakSummer,
      ('oak', _) => _oakAutumn,
      ('birch', GardenSeason.spring) => _birchSpring,
      ('birch', GardenSeason.summer) => _birchSummer,
      ('birch', _) => _birchAutumn,
      ('cherry', GardenSeason.spring) => _cherrySpring,
      ('cherry', GardenSeason.summer) => _cherrySummer,
      ('cherry', _) => _cherryAutumn,
      (_, GardenSeason.spring) => _pineSpring,
      (_, GardenSeason.summer) => _pineSummer,
      (_, GardenSeason.autumn) => _pineAutumn,
      (_, GardenSeason.winter) => _pineWinter,
    };

/// Meşenin taç kümeleri.
List<_Clump> _oakClumps(int v) => v == 0
    ? const [
        _Clump(9.5, 24.5, 7.2, 5.2, tier: 0),
        _Clump(34.5, 24.5, 7.2, 5.2, tier: 0),
        _Clump(22.0, 26.2, 9.2, 4.6, tier: 0),
        _Clump(7.8, 17.2, 6.2, 5.2, tier: 1),
        _Clump(36.0, 17.8, 6.0, 5.0, tier: 1),
        _Clump(15.5, 20.8, 7.2, 5.2, tier: 1),
        _Clump(28.5, 20.8, 7.2, 5.2, tier: 1),
        _Clump(12.2, 10.8, 6.8, 5.2, tier: 2),
        _Clump(30.4, 11.2, 6.8, 5.2, tier: 2),
        _Clump(21.5, 6.8, 7.2, 5.0, tier: 2),
        _Clump(22.0, 14.8, 7.6, 5.4, tier: 2),
      ]
    : const [
        _Clump(8.5, 26.8, 7.0, 4.8, tier: 0),
        _Clump(18.5, 26.2, 7.4, 4.6, tier: 0),
        _Clump(34.5, 21.8, 7.2, 5.4, tier: 0),
        _Clump(7.2, 20.8, 5.8, 4.8, tier: 1),
        _Clump(15.0, 20.2, 6.4, 5.0, tier: 1),
        _Clump(25.5, 19.2, 7.2, 5.2, tier: 1),
        _Clump(35.8, 15.2, 6.0, 5.0, tier: 1),
        _Clump(12.2, 14.6, 5.4, 4.2, tier: 2),
        _Clump(23.5, 11.2, 7.4, 5.6, tier: 2),
        _Clump(31.2, 9.6, 7.0, 5.4, tier: 2),
        _Clump(27.2, 5.8, 6.2, 4.2, tier: 2),
      ];

/// Huşun taç kümeleri.
List<_Clump> _birchClumps(int v) => v == 0
    ? const [
        _Clump(7.8, 24.5, 4.4, 3.6, tier: 0),
        _Clump(18.2, 23.2, 4.4, 3.6, tier: 0),
        _Clump(13.0, 26.2, 4.6, 2.8, tier: 0),
        _Clump(7.4, 17.4, 4.5, 3.9, tier: 1),
        _Clump(18.6, 16.8, 4.5, 3.9, tier: 1),
        _Clump(13.0, 19.2, 4.8, 3.6, tier: 1),
        _Clump(9.4, 10.6, 4.6, 4.0, tier: 2),
        _Clump(16.6, 11.4, 4.5, 3.8, tier: 2),
        _Clump(13.0, 5.8, 4.8, 3.8, tier: 2),
      ]
    : const [
        _Clump(6.8, 25.0, 4.4, 3.6, tier: 0),
        _Clump(18.4, 22.0, 4.6, 3.6, tier: 0),
        _Clump(6.2, 18.6, 4.5, 4.0, tier: 1),
        _Clump(10.6, 20.6, 3.6, 3.0, tier: 1),
        _Clump(18.6, 15.2, 4.9, 4.2, tier: 1),
        _Clump(7.6, 12.8, 4.2, 3.6, tier: 2),
        _Clump(16.4, 9.2, 5.0, 4.2, tier: 2),
        _Clump(18.0, 5.2, 4.2, 3.4, tier: 2),
      ];

/// Kirazın taç kümeleri.
const _cherryClumps = [
  _Clump(8.0, 20.8, 6.2, 4.2, tier: 0),
  _Clump(30.0, 21.2, 6.2, 4.4, tier: 0),
  _Clump(19.0, 22.4, 8.0, 3.8, tier: 0),
  _Clump(7.2, 15.2, 5.8, 4.5, tier: 1),
  _Clump(30.4, 15.8, 5.8, 4.5, tier: 1),
  _Clump(14.2, 17.6, 6.6, 4.6, tier: 1),
  _Clump(24.2, 17.8, 6.6, 4.6, tier: 1),
  _Clump(11.8, 9.8, 6.2, 4.6, tier: 2),
  _Clump(25.4, 10.4, 6.4, 4.6, tier: 2),
  _Clump(18.6, 7.0, 6.8, 4.6, tier: 2),
  _Clump(19.0, 13.4, 7.0, 4.6, tier: 2),
];

/// Çiçek tarhının kenar taşı: ışıktan derze beş ton.
(Color, Color, Color, Color, Color) _flowerBedRim(int v, GardenTime t) =>
    switch (v) {
      0 => t.winter
          ? (
              const Color(0xFFB4BDCB),
              const Color(0xFF9AA4B4),
              const Color(0xFF7E8898),
              const Color(0xFF606A7A),
              const Color(0xFF464E5C),
            )
          : (
              const Color(0xFFE2DAC8),
              const Color(0xFFC8BFAE),
              const Color(0xFFA59C8C),
              const Color(0xFF7C7466),
              const Color(0xFF585147),
            ),
      1 => (
          const Color(0xFFE09274),
          const Color(0xFFC47054),
          const Color(0xFFA4523C),
          const Color(0xFF7C3828),
          const Color(0xFF56241A),
        ),
      _ => t.winter
          ? (
              const Color(0xFFC4CCD8),
              const Color(0xFFAAB4C4),
              const Color(0xFF8C96A8),
              const Color(0xFF6C7688),
              const Color(0xFF4E5666),
            )
          : (
              const Color(0xFFF2EAD8),
              const Color(0xFFDCD3BE),
              const Color(0xFFBDB39E),
              const Color(0xFF948A78),
              const Color(0xFF6C6456),
            ),
    };

/// Çiçek tarhının üç çiçeği (kış dışında): ışık, taç, göbek.
List<(Color hi, Color md, Color core)> _flowerBedPalette(int v, GardenTime t) =>
    switch ((v, t.season)) {
      (0, GardenSeason.spring) => const [
          (Color(0xFFFFB8D4), Color(0xFFFF6898), _goldLt),
          (_white, Color(0xFFE6ECF2), _goldMd),
          (_redLt, _redMd, _goldHi),
        ],
      (0, GardenSeason.summer) => const [
          (_redLt, _redMd, _goldHi),
          (Color(0xFFFFA8B8), Color(0xFFFF5C8A), _goldLt),
          (Color(0xFFFFF4C4), Color(0xFFFFCE54), _barkMd),
        ],
      (0, _) => const [
          (Color(0xFFE86884), Color(0xFFA82848), _goldMd),
          (Color(0xFFFFB44E), Color(0xFFE07622), _barkDk),
          (Color(0xFFF6D48E), Color(0xFFD69A3A), _barkMd),
        ],
      (1, GardenSeason.spring) => const [
          (Color(0xFFC2DCFF), Color(0xFF6A9EFF), _white),
          (Color(0xFFE4CCFF), Color(0xFFA878F0), _goldLt),
          (_white, Color(0xFFDCE8F6), _goldMd),
        ],
      (1, GardenSeason.summer) => const [
          (Color(0xFF94C4FF), Color(0xFF3E78E0), _white),
          (Color(0xFFC8A4FF), Color(0xFF8250D8), _goldHi),
          (_white, Color(0xFFDCE6F4), _goldMd),
        ],
      (1, _) => const [
          (Color(0xFFC89EFF), Color(0xFF7D48C4), _goldMd),
          (Color(0xFFEE96BC), Color(0xFFB84880), _goldLt),
          (Color(0xFFE2D4F4), Color(0xFFA692C8), _goldMd),
        ],
      (_, GardenSeason.spring) => const [
          (_goldHi, _goldMd, Color(0xFFE67E22)),
          (Color(0xFFFFD6B4), Color(0xFFFF9A68), _goldHi),
          (_white, Color(0xFFF4EED4), _goldMd),
        ],
      (_, GardenSeason.summer) => const [
          (_goldHi, _goldMd, _barkDk),
          (Color(0xFFFFB25A), Color(0xFFFF7228), _goldHi),
          (Color(0xFFFFD884), Color(0xFFF0982E), _barkMd),
        ],
      _ => const [
          (Color(0xFFFFC258), Color(0xFFDF7A20), _barkDp),
          (Color(0xFFF28848), Color(0xFFC4461E), _goldLt),
          (_goldLt, _goldDk, _barkDk),
        ],
    };
