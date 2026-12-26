// Büyüyen bitkilerin ara aşamaları ve sulama simgesi.
// Herkese açık API: [paintGrowthStage], [paintWaterIcon].

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import '../look2/garden/shrubs_tall.dart';
import '../look2/look.dart';
import 'garden_decor.dart';
import 'garden_growth.dart';
import 'garden_px.dart';
import 'garden_shop_kinds.dart';
import 'garden_time.dart';

const kWaterIconW = 9, kWaterIconH = 11;

const _soilDk = Color(0xFF4A2E1A),
    _soil = Color(0xFF6B4428),
    _soilLt = Color(0xFF8A5C36),
    _stake = Color(0xFFB08850),
    _stakeDk = Color(0xFF7A5A30),
    _twine = Color(0xFFE8D8A8),
    _stem = Color(0xFF4F8A3A),
    _stemDk = Color(0xFF34602A),
    _bark = Color(0xFF6E4A2E);

/// [kind] türünün büyüme aşaması [stage] (0..stages-2; son aşama tam boydur
/// ve paintGardenKind ile çizilir). Tuval TAM türün boyutundadır (w×h) ve
/// küçük bitki aynı ayak noktasına (alt orta) oturur. [wilted]: soluk hâli.
///
/// İlk aşama elle çizilmiş fide/filizdir; aradaki aşamalar tam boy çizimin
/// ayak noktasına göre küçültülmüş hâlidir (mevsim görünüşü korunur).
PixelCanvas paintGrowthStage(String kind, int variant, int stage, GardenTime t,
    {bool wilted = false}) {
  final k = gardenKind(kind)!;
  final sp = kGrowthSpecs[kind]!;
  final tree = sp.stages >= 4;
  final px = GPx.size(k.w, k.h, t.soft);
  final fx = k.ax, fy = k.ay;

  // Toprak tümseği (her ara aşamada).
  final mw = tree ? 9 : 7;
  px.ellipse(fx, fy, mw / 2, 1.6, _soilDk);
  px.r(fx - mw ~/ 2 + 1, fy - 1, mw - 2, 1, _soil);
  px.p(fx - 1, fy - 1, _soilLt);
  px.p(fx + 2, fy, _soilLt);

  if (stage <= 0) {
    if (tree) {
      _sapling(px, kind, fx, fy, t);
    } else {
      _sprout(px, kind, fx, fy, t);
    }
  } else if (kind == 'roseBush' && newLook.value) {
    final young = bakeArt(youngRoseArt(variant % 2, t.season), t, wild: true);
    px.c.blit(young, fx - young.width ~/ 2, fy + 1 - young.height);
  } else {
    final full = paintGardenKind(kind, variant, t);
    final frac = (stage + 1) / sp.stages;
    final scale = tree ? 0.18 + 0.62 * frac : 0.35 + 0.5 * frac;
    _shrinkInto(px.c, full, fx, fy, scale);
    if (tree) {
      _stakeAt(px, fx + 3, fy, (k.h * scale * .45).round().clamp(5, 14));
    }
  }

  if (wilted) _wilt(px.c, fx, fy);
  return px.c;
}

/// Ağaç fidanı: ince gövde, destek kazığı, birkaç yaprak (mevsime göre).
void _sapling(GPx px, String kind, int fx, int fy, GardenTime t) {
  final h = 9;
  _stakeAt(px, fx + 2, fy, h + 1);
  px.r(fx, fy - h, 1, h, _bark);
  px.p(fx, fy - h - 1, _stemDk);
  if (kind == 'smallPine') {
    const g = Color(0xFF2F6B3E), gl = Color(0xFF4E9257);
    px.rows(fx, fy - h - 2, [1, 3, 3, 5, 5, 7], g);
    px.rows(fx, fy - h - 1, [1, 1, 3, 3], gl);
    if (t.winter) {
      px.lit(fx - 1, fy - h - 1, 3, 1, const Color(0xFFF4F8FF));
      px.lit(fx - 3, fy - h + 3, 2, 1, const Color(0xFFF4F8FF));
    }
    return;
  }
  // Yaprak rengi mevsime göre.
  final (leaf, leafLt) = switch (t.season) {
    GardenSeason.winter => (const Color(0xFF7A6A50), const Color(0xFF9A8A6A)),
    GardenSeason.autumn => (const Color(0xFFD9822B), const Color(0xFFF0B050)),
    GardenSeason.spring when kind == 'cherry' || kind == 'fruitTree' => (
        const Color(0xFFF2A6C0),
        const Color(0xFFFFD6E4)
      ),
    _ => (const Color(0xFF4FA040), const Color(0xFF7CC860)),
  };
  // İki yan dal ve yaprak kümeleri.
  px.p(fx - 1, fy - h + 3, _bark);
  px.p(fx - 2, fy - h + 2, _bark);
  px.p(fx + 1, fy - h + 5, _bark);
  if (t.winter) {
    px.p(fx - 3, fy - h + 1, leaf);
    px.p(fx, fy - h - 2, leaf);
    px.lit(fx - 1, fy - h - 2, 3, 1, const Color(0xFFF4F8FF));
    return;
  }
  for (final (x, y) in [
    (fx - 3, fy - h + 1),
    (fx, fy - h - 2),
    (fx + 2, fy - h + 4)
  ]) {
    px.r(x - 1, y, 3, 2, leaf);
    px.p(x, y - 1, leaf);
    px.p(x, y, leafLt);
  }
}

/// Çiçek/çalı filizi: kısa sap, iki yaprak, türüne göre küçük bir ipucu.
void _sprout(GPx px, String kind, int fx, int fy, GardenTime t) {
  final h = switch (kind) {
    'sunflowers' => 6,
    'pumpkins' || 'tallGrass' => 3,
    _ => 4,
  };
  if (t.winter) {
    // Kışın filiz karın altından başını uzatır.
    px.r(fx, fy - h + 1, 1, h - 1, _stemDk);
    px.p(fx - 1, fy - h + 2, _stem);
    px.lit(fx - 2, fy - 1, 5, 1, const Color(0xFFF4F8FF));
    return;
  }
  px.r(fx, fy - h, 1, h, _stem);
  // Yapraklar.
  px.r(fx - 2, fy - h + 1, 2, 1, _stem);
  px.p(fx - 2, fy - h, _stemDk);
  px.r(fx + 1, fy - h + 2, 2, 1, _stem);
  px.p(fx + 2, fy - h + 1, _stemDk);
  final bud = switch (kind) {
    'roseBush' => const Color(0xFFD9364A),
    'lavender' => const Color(0xFF9A7AD8),
    'sunflowers' => const Color(0xFFF2C23A),
    'flowers' => const Color(0xFFF28AB0),
    'pumpkins' => const Color(0xFFE0822A),
    _ => null,
  };
  if (bud != null) px.p(fx, fy - h - 1, bud);
  if (kind == 'tallGrass' || kind == 'bush') {
    px.p(fx - 1, fy - h - 1, _stem);
    px.p(fx + 1, fy - h - 1, _stemDk);
  }
}

void _stakeAt(GPx px, int x, int fy, int h) {
  px.r(x, fy - h, 1, h, _stake);
  px.p(x, fy - h, _stakeDk);
  px.p(x - 1, fy - h * 2 ~/ 3, _twine);
}

/// [src]'yi ayak noktası ([fx], [fy]) sabit kalacak şekilde [scale] oranında
/// en-yakın-komşu küçültüp [dst]'ye src-over çizer.
void _shrinkInto(
    PixelCanvas dst, PixelCanvas src, int fx, int fy, double scale) {
  final w = dst.width, h = dst.height;
  for (var y = 0; y < h; y++) {
    final sy = (fy - (fy - y) / scale).round();
    if (sy < 0 || sy >= src.height) continue;
    for (var x = 0; x < w; x++) {
      final sx = (fx + (x - fx) / scale).round();
      if (sx < 0 || sx >= src.width) continue;
      final c = src.pixel(sx, sy);
      if (c.a == 0) continue;
      dst.fillRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), c);
    }
  }
}

/// Susuz kalmış hâl: renkler sararıp solar, dibine iki kuru yaprak düşer.
void _wilt(PixelCanvas c, int fx, int fy) {
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      final p = c.pixel(x, y);
      if (p.a == 0) continue;
      final r = p.r, g = p.g, b = p.b;
      final lum = .3 * r + .55 * g + .15 * b;
      // Yalnız yeşilimsi (yaprak) pikselleri soldur; toprak ve kazık kalsın.
      if (g <= r || g <= b) continue;
      final nr = (r * .35 + (lum * .95 + .12) * .65).clamp(0.0, 1.0);
      final ng = (g * .35 + (lum * .82 + .08) * .65).clamp(0.0, 1.0);
      final nb = (b * .35 + (lum * .45) * .65).clamp(0.0, 1.0);
      c.fillRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
          Color.from(alpha: p.a, red: nr, green: ng, blue: nb));
    }
  }
  const dry = Color(0xFFA8823E);
  if (fx - 4 >= 0) {
    c.fillRect(Rect.fromLTWH(fx - 4.0, fy.toDouble(), 2, 1), dry);
  }
  if (fx + 4 < c.width) {
    c.fillRect(Rect.fromLTWH(fx + 3.0, fy - 1.0, 2, 1), dry);
  }
}

/// Susamış bitkinin üstünde süzülen su damlası (9×11). [frame] 0/1: parıltı.
PixelCanvas paintWaterIcon(int frame) {
  final px = GPx.size(kWaterIconW, kWaterIconH);
  const dk = Color(0xFF1B4F80), md = Color(0xFF3F96DE), lt = Color(0xFF8FD0F6);
  const shape = [1, 1, 3, 3, 5, 7, 7, 7, 7, 5, 3];
  for (var y = 0; y < shape.length; y++) {
    final w = shape[y];
    px.r(4 - w ~/ 2, y, w, 1, dk);
  }
  for (var y = 2; y < shape.length - 1; y++) {
    final w = shape[y] - 2;
    if (w > 0) px.r(4 - w ~/ 2, y, w, 1, md);
  }
  px.r(5, 7, 1, 2, lt);
  if (frame.isEven) {
    px.r(3, 4, 1, 2, const Color(0xFFFFFFFF));
  } else {
    px.r(3, 5, 1, 2, const Color(0xFFFFFFFF));
    px.p(4, 3, lt);
  }
  return px.c;
}
