// Dört mevsim: aynı çizim, bitki ve zemin için başka renk tablosu. Biçimi
// değişen tek şey kışın kardır; onu [snowed] hesapla koyar.

import 'dart:ui';

import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'package:hukuk_reels/features/look2/palette.dart';

typedef Season = GardenSeason;

/// Üstü açık her yüzeye kar: sütunun tepesindeki piksel, geniş ve yatık
/// yerlerde iki piksel. Altına kendi gölgesi düşer.
Piece snowed(Piece p) {
  final a = p.art, o = Art(a.w, a.h)..blit(a, 0, 0);
  for (var x = 0; x < a.w; x++) {
    for (var y = 0; y < a.h - 2; y++) {
      if (a.at(x, y) == Tone.none) continue;
      // Tepeden ilk dolu piksel.
      o.dot(x, y, Tone.cream);
      final flat = a.at(x - 1, y - 1) == Tone.none &&
          a.at(x + 1, y - 1) == Tone.none &&
          a.at(x - 1, y) != Tone.none &&
          a.at(x + 1, y) != Tone.none;
      if (flat && a.w > 12) o.dot(x, y + 1, Tone.stone4);
      break;
    }
  }
  return Piece(o, ax: p.ax, ay: p.ay, tall: p.tall);
}

/// Sahneyi [season] renkleriyle pişirir.
PixelCanvas bakeIn(Scene s, Season season) {
  final a = s.paint(), swap = kSeasonTones[season]!;
  final c = PixelCanvas(a.w, a.h);
  for (var y = 0; y < a.h; y++) {
    for (var x = 0; x < a.w; x++) {
      final t = a.at(x, y);
      final v = s.wild[y * a.w + x] == 1 ? swap[t] : null;
      c.fillRect(
          Rect.fromLTWH(x + .0, y + .0, 1, 1), v == null ? t.color : Color(v));
    }
  }
  return c;
}
