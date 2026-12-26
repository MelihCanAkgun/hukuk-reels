// Atölyelerin ortak parçaları: kubbe, tahta, taş, çuval, kavanoz, kar. Sıva,
// kiremit, temel ve baca evin parçalarından (homes_parts.dart) alınır; ışık
// burada da sol üstten gelir.

import 'dart:math' as math;

import '../../garden/garden_time.dart';
import '../kit.dart';

bool winterIn(GardenSeason s) => s == GardenSeason.winter;

/// Parçanın gölge boyu: en üstteki dolu satırdan ayağa kadar.
int tallOf(Art a) {
  for (var y = 0; y < a.h; y++) {
    for (var x = 0; x < a.w; x++) {
      if (a.at(x, y) != Tone.none) return a.h - y;
    }
  }
  return 0;
}

/// Tabanı [base] satırında duran yarım kubbe. [ramp] koyudan açığa dört ya da
/// beş tondur; geçişler düz kuşaktır (damalı geçiş yok).
void dome(Art a, double cx, int base, double rx, double ry, List<Tone> ramp) {
  final n = ramp.length;
  for (var y = (base - ry).floor(); y < base; y++) {
    for (var x = (cx - rx).floor(); x <= (cx + rx).ceil(); x++) {
      final nx = (x + .5 - cx) / rx, ny = (y + .5 - base) / ry;
      final q = nx * nx + ny * ny;
      if (q > 1) continue;
      final nz = math.sqrt(1 - q);
      final d = -.55 * nx - .55 * ny + .62 * nz;
      final i = d > .95
          ? n - 1
          : d > .66
              ? n - 2
              : d > .2
                  ? n - 3
                  : d > -.12
                      ? 1
                      : 0;
      a.dot(x, y, ramp[i.clamp(0, n - 1)]);
    }
  }
}

/// Kubbedeki örgü: yatay derz sıraları ve sırayla kayan kısa düşey derzler.
void courses(Art a, double cx, int base, double rx, double ry, Set<Tone> of,
    {int step = 4, int joint = 6}) {
  for (var k = 1; k * step < ry; k++) {
    final y = base - k * step;
    final half = rx * math.sqrt(1 - math.pow((base - y - .5) / ry, 2));
    for (var x = (cx - half).round() + 1; x < (cx + half).round() - 1; x++) {
      if (of.contains(a.at(x, y))) a.dot(x, y, a.at(x, y).darker());
    }
    for (var x = (cx - half).round() + 3 + (k.isEven ? joint ~/ 2 : 0);
        x < (cx + half).round() - 2;
        x += joint) {
      for (var j = 1; j < step; j++) {
        if (of.contains(a.at(x, y + j))) {
          a.dot(x, y + j, a.at(x, y + j).darker());
        }
      }
    }
  }
}

/// Kemerli ağzın içi: ([cx], [base]) taban ortası, [half] yarım en, [h] boy.
bool inArch(int x, int y, double cx, int base, double half, int h) {
  if (y >= base || y < base - h) return false;
  final dx = (x + .5 - cx).abs();
  if (dx > half) return false;
  final top = base - h + half;
  if (y + .5 >= top) return true;
  final dy = top - (y + .5);
  return dx * dx + dy * dy <= half * half;
}

/// Taş ya da tuğla kemer: [t] kalınlığında halka, ışınsal derzli.
void arch(Art a, double cx, int base, double half, int h, int t,
    {Tone light = Tone.stone4,
    Tone mid = Tone.stone3,
    Tone joint = Tone.stone1,
    bool keystone = false}) {
  for (var y = base - h - t; y < base; y++) {
    for (var x = (cx - half - t).floor(); x <= (cx + half + t).ceil(); x++) {
      if (inArch(x, y, cx, base, half, h)) continue;
      if (!inArch(x, y, cx, base, half + t, h + t)) continue;
      a.dot(x, y, x + .5 < cx + half * .4 ? light : mid);
    }
  }
  // Derzler: yanlarda yatay, tepede ışınsal.
  final spring = base - h + half;
  for (var y = base - 3; y > spring; y -= 3) {
    a.rect((cx - half - t).round(), y, t, 1, joint);
    a.rect((cx + half).round(), y, t, 1, joint);
  }
  for (final angle in const [.0, .75, 2.39, math.pi]) {
    for (var r = half; r < half + t; r += .5) {
      final x = (cx + math.cos(angle) * (r + .5) - .5).round();
      final y = (spring - math.sin(angle) * (r + .5)).round();
      if (a.at(x, y) == light || a.at(x, y) == mid) a.dot(x, y, joint);
    }
  }
  if (keystone) {
    final x = (cx - 1.5).round(), y = base - h - t;
    a
      ..rect(x, y - 1, 3, t + 1, light)
      ..rect(x + 2, y, 1, t, mid);
  }
}

/// Düz taş sekisi: üstü açık, yüzü orta, altı gölgeli.
void ledge(Art a, int x, int y, int w, {bool snow = false}) {
  a
    ..rect(x, y, w, 1, Tone.stone4)
    ..rect(x, y + 1, w, 1, Tone.stone3)
    ..rect(x + w - 3, y + 1, 3, 1, Tone.stone2)
    ..rect(x + 1, y + 2, w - 2, 1, Tone.stone1);
  if (snow) {
    a
      ..rect(x, y - 1, w, 1, Tone.cream)
      ..rect(x, y, 4, 1, Tone.cream)
      ..rect(x + w - 6, y, 6, 1, Tone.cream);
  }
}

/// Düşey tahta kaplama: [plank] eninde tahtalar, solda ışık, sağda derz.
void boards(Art a, int x, int y, int w, int h,
    {int plank = 4, bool old = false}) {
  final (hi, mid, gap) = old
      ? (Tone.wood3, Tone.wood2, Tone.wood1)
      : (Tone.wood4, Tone.wood3, Tone.wood1);
  a.rect(x, y, w, h, mid);
  for (var px = x; px < x + w; px += plank) {
    final i = (px - x) ~/ plank;
    a.rect(px, y, 1, h, i.isOdd && old ? mid : hi);
    a.rect(px + plank - 1, y, 1, h, gap);
    // Eski tahta: boyu kısa kalan, koyulaşan yerler.
    if (old && i % 3 == 1) a.rect(px, y + h - 5, plank - 1, 5, Tone.wood1);
    if (!old && i % 4 == 2) a.rect(px + 1, y + 2, 1, 2, gap);
  }
  a.rect(x + w - 2, y, 2, h, gap);
}

/// Kalın dikme: 2 piksel, solu ışıklı; [h] boy.
void post(Art a, int x, int y, int h, {bool dark = false}) {
  a
    ..rect(x, y, 1, h, dark ? Tone.wood2 : Tone.wood3)
    ..rect(x + 1, y, 1, h, dark ? Tone.wood0 : Tone.wood1);
}

/// Yatay kiriş: üstü ışıklı iki satır.
void beam(Art a, int x, int y, int w) {
  a
    ..rect(x, y, w, 1, Tone.wood4)
    ..rect(x, y + 1, w, 1, Tone.wood2)
    ..rect(x + w - 2, y, 2, 2, Tone.wood1);
}

/// Ağzı bağlı çuval (9 × 10); ([x], [y]) sol alt köşe. [open]: ağzı açık, un.
void sack(Art a, int x, int y, {bool open = false, bool winter = false}) {
  a.sprite(
      x,
      y - 9,
      open
          ? const [
              '.........',
              '.........',
              '..cccc...',
              '.pccccmm.',
              '.Pmmmmmm.',
              '.PPpppmm.',
              'PPpppppm.',
              'Ppppmppmm',
              'Ppppppmmm',
              '.mmmmmmm.',
            ]
          : const [
              '.P...p...',
              '.PP.pp...',
              '..PPpm...',
              '..tttt...',
              '.PPPppm..',
              'PPpppppm.',
              'PPppmppmm',
              'Pppppmpmm',
              'ppppppmmm',
              '.mmmmmmm.',
            ],
      const {
        'P': Tone.plaster2,
        'p': Tone.plaster1,
        'm': Tone.plaster0,
        'c': Tone.cream,
        't': Tone.wood2,
      });
  if (winter) a.rect(x + 2, y - 8 + (open ? 1 : 0), 4, 1, Tone.cream);
}

/// Bez kapaklı reçel kavanozu (4 × 6); ([x], [y]) sol alt köşe.
void jar(Art a, int x, int y, {Tone body = Tone.roof2}) {
  a
    ..rect(x + 1, y - 5, 2, 1, Tone.cream)
    ..rect(x, y - 4, 4, 1, Tone.cream)
    ..rect(x + 3, y - 4, 1, 1, Tone.plaster1)
    ..rect(x + 1, y - 3, 2, 1, Tone.wood1)
    ..rect(x, y - 2, 4, 2, body)
    ..rect(x + 1, y, 2, 1, body)
    ..rect(x, y - 2, 1, 1, Tone.roof4)
    ..rect(x + 3, y - 2, 1, 2, body.darker());
}

/// Meyve sepeti (11 × 8); ([x], [y]) sol alt köşe.
void basket(Art a, int x, int y, {bool winter = false}) {
  a.sprite(x, y - 7, const [
    '...........',
    '..Rr.Rr....',
    '.RrrRrrRr..',
    'hHHHHHHHHm.',
    'wwhwwhwwhm.',
    'hwwhwwhwwm.',
    '.wwwwwwwm..',
    '..mmmmmm...',
  ], const {
    'R': Tone.roof3,
    'r': Tone.roof2,
    'H': Tone.wood4,
    'h': Tone.wood4,
    'w': Tone.wood3,
    'm': Tone.wood1,
  });
  if (winter) a.rect(x + 1, y - 6, 5, 1, Tone.cream);
}

/// Somun ekmek (6 × 4); ([x], [y]) sol alt köşe.
void loaf(Art a, int x, int y) {
  a.sprite(x, y - 3, const [
    '.hhh..',
    'hhghgm',
    'ggggmm',
    '.mmmm.',
  ], const {
    'h': Tone.gold1,
    'g': Tone.gold0,
    'm': Tone.wood2,
  });
}

/// Kütük ucu istifi: [cols] × [rows] yuvarlak; ([x], [y]) sol alt köşe.
void logs(Art a, int x, int y, int cols, int rows, {bool winter = false}) {
  const log = ['.kk.', 'kppk', 'kpfk', '.kk.'];
  const key = {'k': Tone.wood1, 'p': Tone.plaster1, 'f': Tone.wood3};
  for (var r = 0; r < rows; r++) {
    final inset = r * 2;
    for (var c = 0; c < cols - r; c++) {
      a.rect(x + inset + c * 4 + 1, y - r * 3 - 2, 2, 2, Tone.wood1);
      a.sprite(x + inset + c * 4, y - 3 - r * 3, log, key);
    }
  }
  if (winter) {
    final top = y - 3 - (rows - 1) * 3;
    a.rect(x + (rows - 1) * 2, top - 1, (cols - rows + 1) * 4, 2, Tone.cream);
    for (var r = 0; r < rows - 1; r++) {
      a.rect(x + r * 2, y - 4 - r * 3, 3, 1, Tone.cream);
      a.rect(x + cols * 4 - r * 2 - 3, y - 4 - r * 3, 3, 1, Tone.cream);
    }
  }
}

/// Zemine yatan alçak kar öbeği (duvar dibi).
void snowPile(Art a, int x, int y, int w) {
  a
    ..rect(x + 2, y - 2, w - 5, 1, Tone.cream)
    ..rect(x + 1, y - 1, w - 2, 1, Tone.cream)
    ..rect(x, y, w, 1, Tone.cream)
    ..rect(x + w * 2 ~/ 3, y, w - w * 2 ~/ 3, 1, Tone.stone4)
    ..rect(x + w - 3, y - 1, 2, 1, Tone.stone4);
}

/// Dipte bir iki ot; sonbaharda sararır, kışın kuru.
void tufts(Art a, int x, int y, GardenSeason s) {
  final (hi, lo) = switch (s) {
    GardenSeason.autumn => (Tone.gold0, Tone.wood3),
    GardenSeason.winter => (Tone.wood3, Tone.wood2),
    _ => (Tone.leaf3, Tone.leaf2),
  };
  a.sprite(
      x, y - 3, const ['h..h.', 'h.hl.', 'lhlhh', 'lllll'], {'h': hi, 'l': lo});
}

/// Yatık yüzeyin üstüne kar: her sütunda en üstteki dolu piksele, [from]–[to]
/// arasında, düzensiz kalınlıkta. [only] doluysa yalnız o tonların üstüne.
void cover(Art a, int from, int to,
    {int deep = 2, int maxY = 999, Set<Tone>? only}) {
  const bumps = [0, 0, 1, 1, 1, 0, 0, -1, 0, 1, 0, 0, 0, -1, -1, 0];
  for (var x = from; x <= to; x++) {
    var y = 0;
    while (y < a.h && a.at(x, y) == Tone.none) {
      y++;
    }
    if (y >= a.h || y > maxY) continue;
    if (only != null && !only.contains(a.at(x, y))) continue;
    final d = math.max(1, deep + bumps[x % bumps.length]);
    for (var i = 0; i < d; i++) {
      a.dot(x, y + i, i == d - 1 && d > 1 ? Tone.stone4 : Tone.cream);
    }
  }
}
