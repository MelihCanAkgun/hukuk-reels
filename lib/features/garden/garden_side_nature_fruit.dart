// Elma ağacı ve ahududu çalısının yan ve arka görünümleri, beş seviye.
//
// Meyveler paintFruitOverlay ile ön noktalara basılır; bu yüzden her yönün
// tacı o noktaları (ve aynadaki eşlerini) örter: garden_side_nature_test.dart.
// Fırça ve yaprak dokusu garden_look_art_ranch.dart ile aynıdır (orada özel).

import 'dart:math';
import 'dart:ui';

import 'garden_px.dart';
import 'garden_side_nature_kit.dart';
import 'garden_time.dart';

typedef _Blobs = List<(num, num, double, double)>;

// ── Elma ağacı (42×50, ayak 21,49) ──

void paintAppleTreeTurned(GPx px, int lv, int dir, bool rest, GardenTime t) {
  final b = _B(px.c.width, px.c.height, 21, 49, t);
  final side = dir == 1;
  if (lv >= 4) _treeBed(b, lv, side, rest);
  if (!rest) {
    // Öndeki sağ kasa: yanda gövdenin ardında, arkada solda kalır.
    if (side && (lv == 2 || lv == 3)) b.layer((l) => _crate(l, 3, -2));
    // Merdiven arkadan bakınca ağacın öbür yüzüne dayalıdır.
    if (!side && lv == 3) {
      b.layer((l) {
        for (var i = 0; i < 20; i++) {
          l.p(9 - i ~/ 4, -i, _wood.$1);
          l.p(13 - i ~/ 4, -i, _wood.$3);
          if (i % 4 == 2) l.r(10 - i ~/ 4, -i, 3, 1, _wood.$2);
        }
      });
    }
  }
  b.layer((l) {
    final lift = lv >= 4 ? 3 : 0;
    _trunkTurned(l, lv < 3 ? 3 + lv : 7, 16 - lift, -lift, side);
    final _Blobs crown = side
        ? switch (lv) {
            1 => const [(-3, -20, 8.5, 7), (4, -21, 8.5, 7), (1, -26, 8, 7)],
            2 => const [(0, -19, 12, 7), (5, -27, 8, 7), (-4, -28, 8, 7.5)],
            3 => const [
                (-6, -20, 10, 7.5), (7, -21, 9, 7.5), //
                (0, -22, 9, 7), (0, -30, 10, 8.5),
              ],
            4 => const [
                (-8, -22, 11, 8), (8, -23, 11, 8), (0, -30, 13, 8), //
                (-4, -36, 9, 8), (5, -38, 8.5, 7),
              ],
            // Kalp yalnız önden ve arkadan okunur; yandan dolgun bir taç.
            _ => const [
                (0, -20, 9, 6.5), (-6, -26, 9, 7.5), (7, -27, 9, 7.5), //
                (0, -34, 15.5, 8.5), (4, -39, 10, 7), (-5, -38, 9, 7),
              ],
          }
        : switch (lv) {
            1 => const [(5, -19, 8, 6.5), (-3, -21, 9, 7.5), (-1, -26, 8, 7)],
            2 => const [
                (8, -20, 8, 7), (-7, -19, 8.5, 7), (1, -21, 8, 7), //
                (5, -27, 8, 7), (-3, -28, 8.5, 7.5),
              ],
            3 => const [
                (-9, -22, 9, 7.5), (9, -20, 9.5, 7.5), (0, -20, 9, 7), //
                (6, -30, 8.5, 8), (-4, -31, 9, 7.5),
              ],
            4 => const [
                (-11, -24, 9, 8), (10, -22, 10, 8), (0, -22, 10, 7.5), //
                (9, -32, 9, 8.5), (-7, -34, 9.5, 8.5), (2, -39, 9, 7),
              ],
            _ => const [
                (0, -18, 7, 5.5), (6, -24, 8.5, 7), (-6, -22.5, 8, 7), //
                (0, -30, 11, 8), (11, -32, 8.5, 8.5), (-11.5, -30.5, 8.5, 8.5),
                (9, -38, 8.5, 8.5), (-9, -38, 9.5, 8.5),
              ],
          };
    if (rest) _branches(l, -13 - lift, crown);
    if (!rest || !t.winter) _foliage(l, crown, rest: rest, face: dir);
    if (t.season == GardenSeason.spring && !rest) {
      for (var i = 0; i < 6 + lv * 3; i++) {
        final x = (i * i * 5 + i * 7 + dir * 4) % 27 - 13;
        final y = -17 - (i * i * 3 + i * 5 + dir * 6) % (11 + lv * 3);
        if (l.px.c.pixel(x + l.ox, y + l.oy).a == 0) continue;
        if (l.px.c.pixel(x + 1 + l.ox, y + 1 + l.oy).a == 0) continue;
        l.r(x, y, 2, 2, _roseHi);
        l.p(x, y, kWhite);
        l.p(x + 1, y + 1, _rose);
      }
    }
  });
  if (rest) {
    if (lv < 4) _fallen(b, side ? 8 : 11);
  } else if (!side && (lv == 2 || lv == 3)) {
    b.layer((l) => _crate(l, -14, 0));
  } else if (side && lv == 3) {
    // Yanda merdiven bize dönük, dik durur.
    b.layer((l) {
      for (var i = 0; i < 20; i++) {
        l.p(-6 + i ~/ 10, -i, _wood.$1);
        l.p(-1 + i ~/ 14, -i, _wood.$3);
        if (i % 4 == 2) l.r(-5 + i ~/ 10, -i, 4, 1, _wood.$2);
      }
    });
  } else if (lv == 5 && t.dark) {
    for (final (x, y) in side
        ? const [(-12, -33), (-3, -27), (4, -40), (12, -32), (6, -22)]
        : const [(14, -33), (5, -26), (-7, -34), (-15, -28), (1, -31)]) {
      b.lit(x, y, 1, 1, const Color(0xFFFFFBE0));
      b.glow(x, y, 3, 3, _glow, .5);
    }
  }
  px.blit(b.px, 0, 0);
}

/// Gövde çevresindeki yatak. Kalp plaketi ön yüzdedir: yanda sağ uçta incecik
/// görünür, arkada yoktur.
void _treeBed(_B b, int lv, bool side, bool rest) => b.layer((l) {
      final m = lv == 5 ? _white : _stoneW;
      l.el(0, -3, 14, 4, m.$1);
      l.el(0, -3, 12, 2.6, const Color(0xFF6B4226));
      l.r(-13, -2, 27, 2, m.$2);
      l.r(-11, 0, 23, 1, m.$3);
      for (var x = side ? -11 : -8; x < 13; x += side ? 4 : 5) {
        l.r(x, -2, 1, 2, m.$4);
      }
      if (lv == 5) {
        l.r(-13, -2, 27, 1, _gold);
        if (side) {
          l.r(12, -2, 2, 2, _red);
          l.p(12, -2, _roseHi);
        }
      }
      if (!l.t.winter && !rest) {
        for (final x
            in side ? const [-11, -8, 5, 10] : const [-10, -5, 7, 10]) {
          l.r(x, -5, 2, 2, x.isEven ? _rose : _gold);
          l.p(x, -5, _white.$1);
        }
      } else if (l.t.winter) {
        l.r(side ? -11 : -9, -5, 5, 1, kSnow);
        l.r(side ? 4 : 6, -5, 6, 1, kSnow);
      }
    });

void _trunkTurned(_B b, int w, int h, int y, bool side) {
  const hi = Color(0xFFB07C50), md = Color(0xFF85573A), dk = Color(0xFF5C3826);
  final x = -(w ~/ 2);
  b.r(x, y - h, w, h + 1, md);
  b.r(x, y - h, 1, h + 1, hi);
  b.r(x + w - 1, y - h, 1, h + 1, dk);
  b.r(x - 1, y - 1, w + 2, 2, md);
  // Yanda öne (sağa) uzanan kök, arkada sola.
  b.r(side ? x - 1 : x - 3, y, side ? 1 : 3, 1, hi);
  b.r(x + w, y, side ? 3 : 1, 1, dk);
  if (side) {
    b.r(x + 1, y - h + 5, 1, 4, dk);
  } else {
    b.r(x + w ~/ 2, y - 7, 2, 2, dk);
    b.p(x + w ~/ 2 - 1, y - 7, hi);
  }
}

void _crate(_B b, int x, int y) {
  b.r(x, y - 4, 8, 5, _wood.$2);
  b.r(x, y - 4, 8, 1, _wood.$1);
  b.r(x, y - 2, 8, 1, _wood.$4);
  b.r(x + 7, y - 4, 1, 5, _wood.$3);
  if (b.t.winter) b.r(x, y - 5, 7, 1, kSnow);
}

// ── Ahududu çalısı (28×22, ayak 14,21) ──

void paintBerryBushTurned(GPx px, int lv, int dir, bool rest, GardenTime t) {
  final b = _B(px.c.width, px.c.height, 14, 21, t);
  final side = dir == 1;
  // Destek önde çalının arkasındadır: yanda solda uçtan, arkada en önde.
  if (side && lv >= 2) _trellis(b, lv, true);
  final _Blobs crown = side
      ? switch (lv) {
          1 => const [(0, -5, 7.5, 4.5), (3, -8.5, 5, 4.5), (-2, -8, 5.5, 4.5)],
          2 => const [(0, -6, 9, 5.5), (4, -10.5, 5.5, 4.5), (-3, -10, 6, 5)],
          3 => const [(-4, -7, 7, 5), (5, -7.5, 7, 5), (0, -11, 7.5, 5)],
          4 => const [
              (-5, -8, 7, 5), (5, -8, 7, 5), //
              (0, -12.5, 8.5, 4.5), (1, -16, 5.5, 4),
            ],
          _ => const [(0, -8, 8.5, 4.5), (0, -13, 10, 5.5), (2, -16, 7, 4)],
        }
      : switch (lv) {
          1 => const [(5, -5, 5.5, 4.5), (-4, -5.5, 5.5, 5), (-1, -9, 6, 4.5)],
          2 => const [
              (7, -6, 5, 5), (-5.5, -6, 6.5, 5.5), (1, -7, 5, 5), //
              (4, -10, 4.5, 4), (-2, -10, 6.5, 5),
            ],
          3 => const [
              (-7, -7, 6, 5.5), (7, -7.5, 5.5, 5), (0, -7, 5, 4.5), //
              (2, -11, 6.5, 4.5), (-4, -10.5, 5, 4.5),
            ],
          4 => const [
              (7, -8, 6, 5.5), (-7, -9, 5.5, 5), (0, -9, 6, 5), //
              (5, -13, 6, 4.5), (-4, -13, 6.5, 5), (-1, -16, 5, 3.5),
            ],
          _ => const [
              (0, -7, 5.5, 4), (4.5, -10, 6, 5), (-4, -9.5, 6, 5), //
              (5, -14.5, 5.5, 5), (-5.5, -14, 5.5, 5),
            ],
        };
  b.layer((l) {
    if (rest) _branches(l, -1, crown, thick: 1);
    if (!rest || !t.winter) _foliage(l, crown, rest: rest, face: dir);
  });
  if (!side && lv >= 2) _trellis(b, lv, false);
  if (lv >= 4) {
    b.layer((l) {
      final m = lv == 5 ? _white : _stoneW;
      final x0 = side ? -9 : -11, w = side ? 19 : 23;
      l.r(x0, -4, w, 5, m.$2);
      l.r(x0, -4, w, 1, m.$1);
      l.r(x0, 0, w, 1, m.$3);
      for (var x = side ? -5 : -8; x < x0 + w - 1; x += side ? 6 : 5) {
        l.r(x, -3, 1, 3, m.$3);
      }
      if (lv == 5) {
        l.r(x0, -4, w, 1, _gold);
        l.r(side ? x0 : 3, -4, side ? 6 : 8, 1, _goldHi);
        if (side) {
          l.r(8, -3, 2, 2, _red);
          l.p(8, -3, _roseHi);
        }
      }
      if (t.winter) l.r(x0 + 1, -5, w - 3, 1, kSnow);
    });
  }
  if (rest && lv < 3) _fallen(b, side ? 7 : 9);
  if (lv == 3) {
    b.layer((l) {
      final x0 = side ? -9 : -11, w = side ? 19 : 23;
      l.r(x0, -2, w, 3, _wood.$2);
      l.r(x0, -2, w, 1, _wood.$1);
      l.r(x0, 0, w, 1, _wood.$4);
      l.p(side ? 6 : -6, -1, _wood.$4);
    });
  }
  px.blit(b.px, 0, 0);
}

void _trellis(_B b, int lv, bool side) => b.layer((l) {
      final m =
          switch (lv) { 2 => _oldWood, 3 => _wood, 4 => _blue, _ => _white };
      final top = switch (lv) { 2 => -14, 3 => -17, 4 => -19, _ => -18 };
      if (side) {
        // Uçtan: tek direk, telleri kısacık çıkar.
        l.r(-11, top, 2, -top, m.$1);
        l.r(-9, top, 1, -top, m.$3);
        if (lv >= 3) {
          for (var y = top + 2; y < -4; y += 5) {
            l.r(-12, y, 5, 1, m.$1);
            l.r(-12, y + 1, 5, 1, m.$3);
          }
        }
        if (l.t.winter) l.r(-11, top, 3, 1, kSnow);
        if (lv == 5) {
          l.r(-12, top - 1, 5, 2, _gold);
          l.p(-12, top - 1, _goldHi);
        }
        return;
      }
      for (final x in lv == 2 ? const [-8, 7] : const [-11, 10]) {
        l.r(x, top, 1, -top, m.$1);
        l.r(x + 1, top, 1, -top, m.$3);
      }
      if (lv >= 3) {
        // Çalının önünden geçen tek tel, üstte sıra.
        for (final y in [top + 2, -7]) {
          l.r(-12, y, 25, 1, m.$1);
          l.r(-12, y + 1, 25, 1, m.$3);
        }
        if (l.t.winter) l.r(-12, top + 1, 25, 1, kSnow);
      }
      if (lv == 5) {
        l.r(-12, top - 1, 4, 2, _gold);
        l.r(9, top - 1, 4, 2, _gold);
        l.p(-12, top - 1, _goldHi);
        l.p(9, top - 1, _goldHi);
      }
    });

// ── Yaprak ve dal ──

(Color hi, Color lt, Color md, Color dk, Color dp) _leaves(GardenTime t) =>
    switch (t.season) {
      GardenSeason.spring => (
          const Color(0xFFC6F088),
          const Color(0xFF90D860),
          const Color(0xFF5CB64A),
          const Color(0xFF3C8E40),
          const Color(0xFF28683A)
        ),
      GardenSeason.summer => (
          const Color(0xFFA0E068),
          const Color(0xFF68C04C),
          const Color(0xFF449C40),
          const Color(0xFF2E7638),
          const Color(0xFF1E5430)
        ),
      GardenSeason.autumn => (
          const Color(0xFFFFE07A),
          const Color(0xFFF8B848),
          const Color(0xFFE08A30),
          const Color(0xFFB45E28),
          const Color(0xFF7E3E22)
        ),
      GardenSeason.winter => (
          const Color(0xFFBCD8C4),
          const Color(0xFF7CAC90),
          const Color(0xFF568A72),
          const Color(0xFF3C6A5A),
          const Color(0xFF284A44)
        ),
    };

/// Yaprak kümeleri: her küme gölgeden ışığa dört kat, kenarı tırtıklı.
void _foliage(_B b, List<(num, num, double, double)> blobs,
    {bool rest = false, int face = 0}) {
  if (rest) {
    // Yaprak kümeleri küçülür; aralarından dallar görünür.
    blobs = [
      for (final (x, y, rx, ry) in blobs) (x, y, rx * .78, ry * .74),
    ];
  }
  var (hi, lt, md, dk, dp) = _leaves(b.t);
  if (rest) {
    Color dull(Color c) => Color.lerp(c, const Color(0xFF9A8C5C), .42)!;
    (hi, lt, md, dk, dp) = (lt, dull(lt), dull(md), dull(dk), dull(dp));
  }
  for (final (x, y, rx, ry) in blobs) {
    b.el(x, y, rx, ry, dp);
  }
  for (final (x, y, rx, ry) in blobs) {
    b.el(x - .3, y - .8, rx - .8, ry - .8, dk);
    b.el(x - 1, y - 1.6, rx * .78, ry * .74, md);
    b.el(x - rx * .28, y - ry * .38, rx * .46, ry * .4, lt);
    // Yaprak dokusu.
    for (var yy = (y - ry).round(); yy <= y + ry; yy++) {
      for (var xx = (x - rx).round(); xx <= x + rx; xx++) {
        final u = (xx - x) / rx, v = (yy - y) / ry, q = u * u + v * v;
        if (q > .62) continue;
        final n = _hash(xx + face * 23, yy);
        final up = -u * .6 - v; // sol üst ışık
        if (n < 11 && up > .1) b.r(xx, yy, 2, 1, up > .5 ? hi : lt);
        if (n > 88 && up < .3) b.r(xx, yy, 2, 1, dk);
      }
    }
    if (b.t.winter) {
      // Kümenin tepesinde kar.
      for (var xx = (x - rx * .75).round(); xx <= x + rx * .7; xx++) {
        final u = (xx - x) / rx;
        final top = (y - ry * sqrt(1 - u * u) + .6).round();
        final h = 2 + (xx + 60) ~/ 2 % 2;
        b.r(xx, top, 1, h, u > .35 ? kSnowSh : kSnow);
      }
    }
  }
}

/// Gövdeden küme ortalarına uzanan çıplak dallar; kışın üstleri karlı.
/// Dallar (0, [from]) noktasından çıkar.
void _branches(_B b, int from, List<(num, num, double, double)> blobs,
    {int thick = 2}) {
  const hi = Color(0xFFB07C50), md = Color(0xFF85573A), dk = Color(0xFF5C3826);
  void limb(num x0, num y0, num x1, num y1, int w) {
    final n = max((x1 - x0).abs(), (y1 - y0).abs()).ceil();
    for (var i = 0; i <= n; i++) {
      final k = n == 0 ? 0.0 : i / n;
      final x = (x0 + (x1 - x0) * k).round();
      // Dal ucuna doğru yukarı kıvrılır.
      final y = (y0 + (y1 - y0) * k * k * .4 + (y1 - y0) * k * .6).round();
      b.r(x, y, w, 1, md);
      b.p(x, y, hi);
      if (w > 1) b.p(x + w - 1, y, dk);
      if (b.t.winter && i > n * .35 && i.isOdd) b.p(x, y - 1, kSnow);
    }
  }

  for (final (x, y, rx, ry) in blobs) {
    limb(0, from, x, y, thick);
    limb(x, y, x - rx * .55, y - ry * .7, 1);
    limb(x, y, x + rx * .6, y - ry * .55, 1);
    limb(x, y, x + (x < 0 ? -1 : 1) * rx * .1, y - ry * .95, 1);
  }
}

/// Dipteki birkaç dökük yaprak.
void _fallen(_B b, int half) {
  if (b.t.winter) return;
  for (final (k, c) in const [
    (-1.0, Color(0xFFC08A3C)),
    (-.45, Color(0xFFA8683A)),
    (.5, Color(0xFFD0A04C)),
    (.95, Color(0xFFA8683A)),
  ]) {
    final x = (half * k).round();
    b.r(x, k.abs() > .9 ? -1 : 0, 2, 1, c);
  }
}

// ── Fırça ve palet ──

/// Ayak noktasına göre çizen fırça.
class _B {
  _B(this.w, this.h, this.ox, this.oy, this.t) : px = GPx.size(w, h, t.soft);
  final int w, h, ox, oy;
  final GardenTime t;
  final GPx px;

  void r(num x, num y, num w, num h, Color c) => px.r(x + ox, y + oy, w, h, c);
  void p(num x, num y, Color c) => px.r(x + ox, y + oy, 1, 1, c);
  void lit(num x, num y, num w, num h, Color c) =>
      px.lit(x + ox, y + oy, w, h, c);
  void el(num cx, num cy, num rx, num ry, Color c) =>
      px.ellipse(cx + ox + .5, cy + oy + .5, rx, ry, c);

  /// Ayrı katman: çizilir, koyu hatla çevrilir, üste basılır.
  void layer(void Function(_B b) draw, {Color ol = kInk}) {
    final l = _B(w, h, ox, oy, t);
    draw(l);
    l.px.outline(ol);
    px.blit(l.px, 0, 0);
  }

  void glow(num cx, num cy, num rx, num ry, Color c, double s) => px.c.glow(
      (cx + ox).toDouble(),
      (cy + oy).toDouble(),
      rx.toDouble(),
      ry.toDouble(),
      c,
      s,
      steps: 2);
}

int _hash(int x, int y) => ((x * 73 + 911) ^ (y * 151 + 377)) * 31 % 97;

const _gold = Color(0xFFFFC533), _goldHi = Color(0xFFFFF0A0);
const _red = Color(0xFFE23A4A), _rose = Color(0xFFFF6E9C);
const _roseHi = Color(0xFFFFCCE0), _glow = Color(0xFFFFC867);

/// Dört tonlu malzeme: ışık, açık, gölge, derz.
typedef _Mat = (Color hi, Color md, Color dk, Color dp);

const _Mat _oldWood = (
  Color(0xFFB99872),
  Color(0xFF927253),
  Color(0xFF6B503A),
  Color(0xFF4A3526)
);

const _Mat _wood = (
  Color(0xFFE2B07E),
  Color(0xFFB9804F),
  Color(0xFF84532F),
  Color(0xFF5A3420)
);

const _Mat _white = (
  Color(0xFFFFFFFF),
  Color(0xFFF3EDE2),
  Color(0xFFCFC5B6),
  Color(0xFFA79C8C)
);

const _Mat _stoneW = (
  Color(0xFFDFD8C8),
  Color(0xFFB9B0A0),
  Color(0xFF8B8375),
  Color(0xFF625A4E)
);

const _Mat _blue = (
  Color(0xFFA6CDE8),
  Color(0xFF6A9CC6),
  Color(0xFF47729E),
  Color(0xFF2F4E72)
);
