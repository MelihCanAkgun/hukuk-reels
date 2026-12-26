// Ufuk: iki kat puslu tepe, ağaç hattı ve köyün arkasındaki bahçe çiti.

import 'dart:math' as math;

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'land.dart';
import 'land_kit.dart';

void paintHorizon(Art a, LandView v) {
  _hills(a, v);
  _treeLine(a, v);
  _fence(a, v);
}

/// Aralıkları ve boyları hiç yinelenmeyen sırt: tepe ve çukur sırayla.
List<(int, int)> _crest(
    int w, int peak, int dip, int spread, int seed, int gap) {
  final out = <(int, int)>[];
  var x = -30;
  for (var i = 0; x < w + 60; i++) {
    final base = i.isEven ? dip : peak;
    out.add((x, base + roll(i, 3, seed, spread) - spread ~/ 2));
    x += gap + roll(i, 7, seed, gap);
  }
  return out;
}

/// Denetim noktaları arasından yumuşak geçen sırtın [x] sütunundaki satırı.
int _ridge(List<(int, int)> p, int x) {
  var i = 0;
  while (i < p.length - 2 && x > p[i + 1].$1) {
    i++;
  }
  final (x0, y0) = p[i];
  final (x1, y1) = p[i + 1];
  final k = ((x - x0) / (x1 - x0)).clamp(0.0, 1.0);
  final s = (1 - math.cos(k * math.pi)) / 2;
  return (y0 + (y1 - y0) * (s * .7 + k * .3)).round();
}

void _hills(Art a, LandView v) {
  final hz = v.horizon;
  final far = _crest(a.w, hz - 24, hz - 13, 11, 71, 34);
  final near = _crest(a.w, hz - 13, hz - 4, 7, 89, 30);
  for (var x = 0; x < a.w; x++) {
    final f = _ridge(far, x), n = _ridge(near, x);
    a.rect(x, f, 1, hz - f, Tone.mist1);
    a.rect(x, n, 1, hz - n, Tone.mist0);
  }
  // Doruklardan inen gölge yamaç: ışık soldan geldiği için sağda.
  for (var i = 1; i < far.length; i += 2) {
    final (px, _) = far[i];
    final top = _ridge(far, px);
    final len = 8 + roll(i, 1, 33, 7);
    for (var k = 1; k < len; k++) {
      final from = px + (k * .5).round() + wave(k * 2.1, i).round();
      for (var x = from; x < from + k + 2; x++) {
        if (a.at(x, top + k) == Tone.mist1) a.dot(x, top + k, Tone.mist0);
      }
    }
    if (!v.winter || top > hz - 20) continue;
    // Yüksek doruğun karı: aşağı doğru dişli.
    for (var x = px - 14; x <= px + 14; x++) {
      final y0 = _ridge(far, x);
      final deep = top + 4 + wave(x * 1.9, i + 3).round() - (x - px).abs() ~/ 5;
      for (var y = y0; y <= deep; y++) {
        final t = a.at(x, y);
        if (t != Tone.mist1 && t != Tone.mist0) continue;
        a.dot(x, y, x > px + 2 ? Tone.water3 : Tone.stone4);
      }
    }
  }
}

/// Kümeler hâlinde ağaçlar, aralarında açıklık; tek tük kavak, ulu taç ve çam.
void _treeLine(Art a, LandView v) {
  final hz = v.horizon, base = hz + 3;
  final autumn = v.season == GardenSeason.autumn;
  // Uzak çayır: pusla yakın çimen arasında dalgalı, açık bir şerit.
  for (var x = 0; x < a.w; x++) {
    final top = hz - 1 - (wave(x * .35, 8) * 1.3).round();
    a.rect(x, top, 1, hz + 3 - top, Tone.grass4);
  }
  // (orta, tepe, yarı genişlik, öbek)
  final crowns = <(int, int, int, int)>[];
  final pines = <(int, int)>[];
  var x = 2, group = 0;
  while (x < a.w) {
    final n = 1 + roll(group, 0, 5, 5);
    // Her üç öbekte birinde arkadan yükselen ulu bir taç.
    if (roll(group, 2, 6, 3) == 0) {
      final r = 7 + roll(group, 3, 7, 3);
      crowns.add((x + r + 3, hz - 12 - roll(group, 4, 8, 5), r, group));
    }
    for (var i = 0; i < n; i++) {
      final kind = roll(group, i, 9, 11);
      final poplar = kind == 0;
      final r = poplar ? 2 : 3 + roll(group, i, 16, 4);
      final top = poplar
          ? hz - 14 - roll(group, i, 17, 4)
          : hz - 4 - r - roll(group, i, 18, 5);
      // Sonbaharda bütün yapraklar döner; çam sararmasın diye o zaman çizilmez.
      if (kind == 1 && !autumn) {
        pines.add((x + r, hz - 12 - roll(group, i, 19, 5)));
      } else {
        crowns.add((x + r, top, r, group));
      }
      x += r + 2 + roll(group, i, 10, 4);
    }
    // Öbeklerin arasını yer yer alçak çalı bağlar.
    final gap = 7 + roll(group, 1, 11, 24);
    if (gap > 14 && roll(group, 5, 27, 3) < 2) {
      final r = 3 + roll(group, 6, 28, 3);
      crowns.add((x + gap ~/ 2, hz - 5 - roll(group, 7, 29, 3), r, group));
    }
    x += gap;
    group++;
  }
  // Ulu taçlar arkada; ötekiler sağdan sola çizilir ki her tacın gölgeli sağ
  // yanı komşusunun önünde kalıp onu ayırsın.
  final order = [
    ...crowns.where((c) => c.$3 >= 7),
    ...crowns.where((c) => c.$3 < 7).toList().reversed,
  ];
  for (final (cx, top, r, g) in order) {
    // Sonbaharda her ağaç kızıla, turuncuya ya da sarıya döner; kışın gövde
    // koyu kalır.
    final turn = autumn ? roll(cx, g, 12, 4) : -1;
    final (body, shade, lit) = v.winter || turn == 0
        ? (Tone.leaf2, Tone.leaf1, Tone.leaf3)
        : turn == 1
            ? (Tone.leaf4, Tone.leaf3, Tone.gold2)
            : (Tone.leaf3, Tone.leaf2, Tone.leaf4);
    _crown(a, cx, top, r, base, body: body, shade: shade, lit: lit);
  }
  for (final (cx, top) in pines) {
    for (var y = top; y <= base; y++) {
      // Kat kat genişleyen sivri taç: sol yüz aydınlık.
      final d = y - top;
      final half = math.min(5, d < 2 ? 0 : d ~/ 4 + d % 4);
      a
        ..rect(cx - half, y, half + 1, 1, v.winter ? Tone.leaf2 : Tone.leaf3)
        ..rect(cx + 1, y, half, 1, v.winter ? Tone.leaf1 : Tone.leaf2);
      if (d % 4 == 0 && d > 3) a.rect(cx - 1, y, 3, 1, Tone.leaf1);
    }
  }
  if (v.winter) {
    // Kar, ağaç hattının üst çizgisini izler: ortada kalın, eteklerde ince.
    bool leafy(int x, int y) {
      final t = a.at(x, y);
      return t == Tone.leaf1 || t == Tone.leaf2 || t == Tone.leaf3;
    }

    final caps = <(int, int, int)>[];
    for (var i = 0; i < a.w; i++) {
      for (var y = hz - 20; y < base; y++) {
        if (!leafy(i, y) || leafy(i, y - 1)) continue;
        final flat = leafy(i - 2, y) && leafy(i + 2, y);
        caps.add((i, y, flat ? 2 : 1));
      }
    }
    for (final (i, y, deep) in caps) {
      a.rect(i, y, 1, deep, Tone.grass4);
    }
  }
  // Gölge yalnız kümelerin dibinde ve uçları dalgalı.
  for (final (cx, _, r, _) in crowns) {
    for (var i = cx - r - 2; i <= cx + r + 3; i++) {
      final d = (wave(i * 1.3, 5) + 1.1).round();
      a.rect(i, base, 1, d, v.winter ? Tone.grass3 : Tone.grass2);
    }
  }
  if (v.season == GardenSeason.spring) {
    // Bazı taçlar çiçekte.
    for (final (cx, top, r, _) in crowns) {
      if (r < 3 || roll(cx, r, 26, 4) != 0) continue;
      for (final (dx, dy) in [(-2, 3), (2, 2), (0, 6)]) {
        a
          ..rect(cx + dx, top + dy, 2, 1, Tone.cream)
          ..rect(cx + dx, top + dy + 1, 2, 1, Tone.bloom3);
      }
    }
  }
  if (!autumn) return;
  // Ağaçların dibine ve çitin eteğine dökülen yapraklar.
  for (var i = 0; i * 10 < a.w; i++) {
    final lx = i * 10 + roll(i, 0, 14, 6), ly = base + 2 + roll(i, 1, 15, 5);
    a.sprite(lx, ly, const ['.hh..a', 'ahb...'],
        const {'h': Tone.leaf4, 'a': Tone.leaf2, 'b': Tone.leaf3},
        flip: i.isOdd);
  }
}

/// Tek taç: üstte yaprak yumruları, sağ altta gölge, sol üstte ışık.
void _crown(Art a, int cx, int top, int r, int base,
    {required Tone body, required Tone shade, required Tone lit}) {
  final high = (base + 1 - top).toDouble();
  final mx = cx + .5, my = top + high / 2;
  if (r <= 2) {
    // Kavak: ince uzun.
    a.ellipse(mx, my, r + .5, high / 2, body);
    a.rect(cx + 1, top + 3, 2, high.round() - 4, shade);
    return;
  }
  final bumps = [
    (mx, my, r + .5, high / 2),
    (mx - r * .65, top + high * .34, r * .5, r * .48),
    (mx + r * .7, top + high * .42, r * .48, r * .45),
    (mx + r * .1, top + r * .36, r * .52, r * .46),
  ];
  for (var y = top - 1; y <= base; y++) {
    for (var x = cx - r - 2; x <= cx + r + 2; x++) {
      var inside = false;
      for (final (bx, by, rx, ry) in bumps) {
        final dx = (x + .5 - bx) / rx, dy = (y + .5 - by) / ry;
        if (dx * dx + dy * dy <= 1) inside = true;
      }
      if (!inside) continue;
      final side = (x + .5 - mx) / r + (y + .5 - my) / (high / 2) * .6;
      a.dot(x, y, side > .62 + wave(x + y * 2.0, 31) * .22 ? shade : body);
    }
  }
  a.ellipse(mx - r * .35, top + 2.6, r * .55, r > 4 ? 2 : 1.4, lit);
  if (r > 4) a.ellipse(mx + r * .25, top + 1.8, r * .3, 1.1, lit);
  if (r > 6) a.ellipse(mx - r * .55, top + high * .48, r * .28, 1.1, lit);
}

/// Kazıkların boyu (tepeden eksik piksel), eğimi ve boyasının döküldüğü satır.
const _pickets = [
  (0, 0, 0),
  (1, 1, 0),
  (0, 0, 6),
  (2, 0, 0),
  (1, -1, 0),
  (0, 0, 0),
  (1, 0, 3),
  (0, 1, 0),
];

/// Açık boyalı ahşap çit: ufuk+2 ile zemin−1 arası, boydan boya.
void _fence(Art a, LandView v) {
  final top = v.horizon + 2, foot = v.ground - 1;
  // Kuşaklar kazıkların arkasında; altı boyası dökülmüş ahşap.
  final rails = [top + 3, foot - 3];
  for (var x = 0; x < a.w; x++) {
    final sag = wave(x * .11, 6) > .55 ? 1 : 0;
    for (final y in rails) {
      a
        ..dot(x, y + sag, Tone.plaster1)
        ..dot(x, y + sag + 1, Tone.wood2);
      if (v.winter && wave(x * .8, y) > -.35) a.dot(x, y + sag - 1, Tone.cream);
    }
  }
  var x = 3;
  for (var i = 0; x < a.w - 4; i++) {
    final (cut, lean, peel) = _pickets[roll(i, 0, 21, _pickets.length)];
    final short = roll(i, 1, 22, 17) == 0;
    // Arada bir kazık düşmüş: kuşaklar boş kalır.
    if (i > 2 && roll(i, 4, 25, 31) == 0) {
      x += 8;
      continue;
    }
    final y0 = top + (short ? 4 : cut);
    for (var y = y0; y <= foot; y++) {
      final row = switch (y - y0) {
        0 => '.3..',
        1 => '32..',
        2 => '321.',
        _ => y == foot ? '1000' : '2110',
      };
      a.sprite(x + (y < top + 5 && !short ? lean : 0), y, [
        row
      ], const {
        '3': Tone.plaster3,
        '2': Tone.plaster2,
        '1': Tone.plaster1,
        '0': Tone.plaster0,
      });
    }
    if (peel > 0 && !short) {
      a
        ..rect(x + 1, top + peel, 2, 1, Tone.wood3)
        ..rect(x + 2, top + peel + 1, 1, 2, Tone.wood2);
    }
    if (v.winter) {
      final cap = x + (short ? 0 : lean);
      a
        ..rect(cap + 1, y0 - 1, 1, 1, Tone.cream)
        ..rect(cap, y0, 2, 1, Tone.cream)
        ..dot(cap, y0 + 1, Tone.cream)
        ..dot(cap + 2, y0 + 1, Tone.stone4);
    }
    // Ayağın sağında gölge, yer yer dipte ot.
    a.rect(x + 4, foot, 1, 2, Tone.grass2);
    a.rect(x + 1, foot + 1, 3, 1, Tone.grass2);
    if (roll(i, 2, 23, 5) == 0) {
      if (v.winter) {
        a
          ..rect(x - 1, foot, 7, 2, Tone.grass4)
          ..rect(x + 1, foot - 1, 3, 1, Tone.grass4);
      } else {
        edgeGrass(a, x + 2, foot, flip: i.isOdd);
      }
    }
    x += 7 + (roll(i, 3, 24, 5) + 1) ~/ 2;
  }
}
