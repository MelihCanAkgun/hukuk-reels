import 'dart:io';
import 'dart:ui' as ui;

import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/look2/garden/trees.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'season.dart';
import 'package:flutter_test/flutter_test.dart';

import 'check.dart';

/// Bir satır bir mevsim; sütunlar (tür, varyant, yön, seviye).
Future<void> table(String name, List<(String, int, int, int)> cols,
    {int scale = 4}) async {
  const gap = 8;
  final pieces = [
    for (final s in GardenSeason.values)
      [for (final (k, v, d, lv) in cols) treesPiece(k, v, d, lv, s)!]
  ];
  var width = gap;
  for (final p in pieces.first) {
    width += p.art.w + gap + 24;
  }
  for (final (i, s) in GardenSeason.values.indexed) {
    final row = pieces[i];
    final tall = [for (final p in row) p.art.h].reduce((a, b) => a > b ? a : b);
    final ground = Art(width, tall + 14)
      ..rect(0, 0, width, tall + 14, Tone.grass3);
    final scene = Scene(ground);
    var x = gap;
    for (final p in row) {
      scene.put(p, x + p.ax, tall + 6, plant: p.wild);
      x += p.art.w + gap + 24;
    }
    await writePng(
        'build/previews/yeni/$name-${s.name}.png', bakeIn(scene, s), scale);
  }
}

bool _isApple(Tone t) => t == Tone.roof2 || t == Tone.roof3 || t == Tone.roof4;

Future<void> writePng(String path, PixelCanvas c, int k) async {
  final big = PixelCanvas(c.width * k, c.height * k);
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      big.fillRect(ui.Rect.fromLTWH(x * k + .0, y * k + .0, k + .0, k + .0),
          c.pixel(x, y));
    }
  }
  final data =
      await (await big.toImage()).toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

/// Tür: (varyant sayısı, yön sayısı, seviye sayısı, en, boy).
const _trees = {
  'oak': (2, 3, 1, 56, 62),
  'birch': (2, 3, 1, 30, 54),
  'smallPine': (2, 3, 1, 26, 42),
  'bigPine': (1, 3, 1, 52, 76),
  'kirazTree': (2, 1, 1, 64, 76),
  'fruitTree': (3, 3, 1, 40, 48),
  'hiveTree': (1, 3, 1, 40, 48),
  'cherry': (1, 3, 1, 44, 48),
  'appleTree': (2, 3, 5, 40, 50),
};

/// Kışın yaprağını döken türler.
const _bare = [
  'oak',
  'birch',
  'fruitTree',
  'hiveTree',
  'cherry',
  'kirazTree',
  'appleTree',
];

const _summer = GardenSeason.summer, _winter = GardenSeason.winter;

Piece _tree(String k, int v, int d, int lv, GardenSeason s) =>
    treesPiece(k, v, d, lv, s)!;

String _picture(Piece p) => [
      for (var y = 0; y < p.art.h; y++)
        [for (var x = 0; x < p.art.w; x++) p.art.at(x, y).index].join(','),
    ].join(';');

/// Resmin kapladığı genişlik ve yükseklik.
(int, int) _span(Piece p) {
  var left = p.art.w, right = 0, top = p.art.h;
  for (var y = 0; y < p.art.h; y++) {
    for (var x = 0; x < p.art.w; x++) {
      if (p.art.at(x, y) == Tone.none) continue;
      if (x < left) left = x;
      if (x > right) right = x;
      if (y < top) top = y;
    }
  }
  return (right - left + 1, p.art.h - top);
}

int _count(Piece p, bool Function(Tone) test) {
  var n = 0;
  for (var y = 0; y < p.art.h; y++) {
    for (var x = 0; x < p.art.w; x++) {
      if (test(p.art.at(x, y))) n++;
    }
  }
  return n;
}

void main() {
  test('her ağaç her hâlinde çizim kurallarına uyar', () {
    for (final MapEntry(key: k, value: (vs, dirs, levels, w, h))
        in _trees.entries) {
      for (var v = 0; v < vs; v++) {
        for (var d = 0; d < dirs; d++) {
          for (var lv = 1; lv <= levels; lv++) {
            for (final s in GardenSeason.values) {
              final p = _tree(k, v, d, lv, s);
              final at = '$k varyant $v yön $d seviye $lv ${s.name}';
              expect((p.ax, p.ay), (w ~/ 2, h - 1), reason: at);
              checkPiece(at, p, w, h, tones: 14);
            }
          }
        }
      }
    }
    expect(treesPiece('lamp', 0, 0, 1, _summer), isNull);
  });

  test('dört yönlü ağacın yan yüzleri başka resimdir', () {
    for (final MapEntry(key: k, value: (_, dirs, _, _, _)) in _trees.entries) {
      if (dirs == 1) continue;
      for (final s in [_summer, _winter]) {
        final faces = {
          for (var d = 0; d < dirs; d++) _picture(_tree(k, 0, d, 3, s))
        };
        expect(faces.length, dirs, reason: '$k ${s.name}');
      }
    }
  });

  test('iki meşe ve iki huş birbirinin aynası değildir', () {
    for (final k in ['oak', 'birch', 'smallPine']) {
      final a = _tree(k, 0, 0, 1, _summer), b = _tree(k, 1, 0, 1, _summer);
      expect(_picture(b), isNot(_picture(a)), reason: k);
      expect(_picture(b), isNot(_picture(a.mirrored)), reason: k);
    }
  });

  test('kışın yaprak kalmaz ama orman boşalmaz', () {
    for (final k in _bare) {
      final (vs, _, _, _, _) = _trees[k]!;
      for (var v = 0; v < vs; v++) {
        final w = _tree(k, v, 0, 3, _winter), s = _tree(k, v, 0, 3, _summer);
        expect(_count(w, (t) => t.ramp == 'leaf'), 0, reason: '$k $v');
        final (ww, wh) = _span(w);
        final (sw, sh) = _span(s);
        expect(ww, greaterThanOrEqualTo(sw * .8), reason: '$k $v dar kaldı');
        expect(wh, greaterThanOrEqualTo(sh * .8), reason: '$k $v kısa kaldı');
      }
    }
    for (final k in ['smallPine', 'bigPine']) {
      final p = _tree(k, 0, 0, 1, _winter);
      expect(_count(p, (t) => t.ramp == 'leaf'), greaterThan(0), reason: k);
      expect(_count(p, (t) => t == Tone.cream), greaterThan(0), reason: k);
    }
  });

  test('elma her mevsim dalda görünür, dinlenen ağaçta yoktur', () {
    // İlkbahar tablosu kiremit 3–4'ü pembeye çevirir; elma ona güvenmez.
    const spring = {Tone.roof1, Tone.roof2, Tone.skin1};
    for (var lv = 1; lv <= 5; lv++) {
      for (final s in GardenSeason.values) {
        final ripe = _tree('appleTree', 0, 0, lv, s);
        final rest = _tree('appleTree', 1, 0, lv, s);
        final red = s == GardenSeason.spring ? spring.contains : _isApple;
        expect(_count(ripe, red), greaterThan(_count(rest, red)),
            reason: 'seviye $lv ${s.name}');
      }
    }
  });

  test('elmanın beş seviyesi ayrı resimdir ve büyür', () {
    for (final s in [_summer, _winter]) {
      final all = [
        for (var lv = 1; lv <= 5; lv++) _tree('appleTree', 0, 0, lv, s)
      ];
      expect({for (final p in all) _picture(p)}.length, 5);
      int size(Piece p) => _count(p, (t) => t != Tone.none);
      for (var i = 1; i < all.length; i++) {
        expect(size(all[i]), greaterThan(size(all[i - 1])),
            reason: '${s.name} seviye ${i + 1}');
      }
    }
  });

  test('hikâyenin kirazı açsa da aynı ağaçtır', () {
    for (final s in GardenSeason.values) {
      final old = _tree('kirazTree', 0, 0, 1, s);
      final bloom = _tree('kirazTree', 1, 0, 1, s);
      // Gövdenin orta bandı iki hâlde de aynıdır.
      for (var y = 56; y < 68; y++) {
        for (var x = 24; x < 40; x++) {
          if (old.art.at(x, y).ramp != 'wood') continue;
          expect(bloom.art.at(x, y), old.art.at(x, y),
              reason: '${s.name} $x,$y');
        }
      }
      int pink(Piece p) => _count(p, (t) => t.ramp == 'bloom');
      expect(pink(bloom), greaterThan(200), reason: s.name);
      expect(pink(old), 0, reason: s.name);
    }
  });

  // Gözle bakmak için: build/previews/yeni/agac-*.png
  test('tablo', () async {
    await table(
        'agac-tablo1',
        const [
          ('oak', 0, 0, 1),
          ('oak', 1, 0, 1),
          ('birch', 0, 0, 1),
          ('birch', 1, 0, 1),
          ('smallPine', 0, 0, 1),
          ('smallPine', 1, 0, 1),
          ('bigPine', 0, 0, 1),
          ('kirazTree', 0, 0, 1),
          ('kirazTree', 1, 0, 1),
        ],
        scale: 3);
    await table(
        'agac-tablo2',
        const [
          ('fruitTree', 0, 0, 1),
          ('fruitTree', 1, 0, 1),
          ('fruitTree', 2, 0, 1),
          ('hiveTree', 0, 0, 1),
          ('cherry', 0, 0, 1),
          ('appleTree', 0, 0, 1),
          ('appleTree', 0, 0, 3),
          ('appleTree', 0, 0, 5),
          ('appleTree', 1, 0, 3),
        ],
        scale: 3);
    await table(
        'agac-yonler',
        const [
          ('oak', 0, 1, 1),
          ('birch', 0, 1, 1),
          ('smallPine', 0, 2, 1),
          ('bigPine', 0, 2, 1),
          ('fruitTree', 0, 1, 1),
          ('hiveTree', 0, 2, 1),
          ('cherry', 0, 1, 1),
          ('cherry', 0, 2, 1),
          ('appleTree', 0, 2, 5),
        ],
        scale: 3);
  });
}
