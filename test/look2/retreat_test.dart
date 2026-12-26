import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/look2/garden/retreat.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'package:hukuk_reels/features/look2/look.dart';
import 'package:hukuk_reels/features/look2/palette.dart';
import 'package:flutter_test/flutter_test.dart';

import 'check.dart';

/// Tür: önden/arkadan ölçü, yandan ölçü, en çok ton, en çok benek oranı.
const _kinds = {
  'gazebo': ((56, 64), (56, 64), 22, .07),
  'pergola': ((46, 44), (24, 60), 22, .07),
  'treeHouse': ((68, 80), (68, 80), 24, .07),
  'dovecote': ((26, 50), (26, 50), 24, .07),
  'squirrelHouse': ((18, 34), (18, 34), 14, .07),
  'flowerCart': ((36, 32), (22, 38), 28, .09),
  'hammock': ((48, 36), (18, 56), 29, .07),
  'swingBench': ((38, 40), (26, 48), 20, .07),
  'heartBench': ((28, 26), (16, 32), 22, .08),
  'catTree': ((28, 46), (28, 46), 20, .07),
};

/// Beş seviyesi olan türler.
const _tiered = ['gazebo', 'hammock', 'heartBench', 'catTree'];

List<Tone> _cells(Piece p) => [
      for (var y = 0; y < p.art.h; y++)
        for (var x = 0; x < p.art.w; x++) p.art.at(x, y)
    ];

Piece _of(String kind, int dir, [int level = 1, GardenSeason? s]) =>
    retreatPiece(kind, 0, dir, level, s ?? GardenSeason.summer)!;

void main() {
  test('her yön, seviye ve mevsim: ölçü, ayak, ton ve benek', () {
    for (final MapEntry(key: k, value: (front, side, tones, lone))
        in _kinds.entries) {
      for (final dir in [0, 1, 2]) {
        final (w, h) = dir == 1 ? side : front;
        final first = _of(k, dir);
        for (var lv = 1; lv <= 5; lv++) {
          for (final s in GardenSeason.values) {
            final p = _of(k, dir, lv, s);
            final at = '$k yön $dir seviye $lv ${s.name}';
            checkPiece(at, p, w, h, tones: tones, lone: lone);
            expect((p.ax, p.ay, p.wild), (first.ax, first.ay, first.wild),
                reason: at);
            expect(p.ay, p.art.h - 1, reason: at);
          }
        }
      }
    }
  });

  test('seviyesi olan türde her seviye ayrı görünür', () {
    for (final k in _tiered) {
      for (final dir in [0, 1, 2]) {
        final seen = {
          for (var lv = 1; lv <= 5; lv++) _cells(_of(k, dir, lv)).join(',')
        };
        expect(seen.length, 5, reason: '$k yön $dir');
      }
    }
  });

  test('kış yazdan, arka yüz önden ayrıdır', () {
    for (final k in _kinds.keys) {
      for (final dir in [0, 1, 2]) {
        expect(_cells(_of(k, dir, 3, GardenSeason.winter)),
            isNot(_cells(_of(k, dir, 3))),
            reason: '$k yön $dir');
      }
      expect(_cells(_of(k, 0, 3)), isNot(_cells(_of(k, 2, 3))), reason: k);
    }
  });

  test('bahçe motoru dört yönde de bu çizimleri verir', () {
    for (final k in _kinds.keys) {
      for (final dir in [0, 1, 2, 3]) {
        expect(look2(k, 0, dir, 1, GardenSeason.summer), isNotNull,
            reason: '$k yön $dir');
      }
    }
    expect(retreatPiece('builderHut', 0, 0, 1, GardenSeason.summer), isNull);
  });

  test('mevsimle boyanan parçada ahşap ve kiremit renk değiştirmez', () {
    // Bahar tablosu roof3/roof4'ü çiçek pembesine çevirir.
    for (final k in _kinds.keys) {
      for (final dir in [0, 1, 2]) {
        for (final s in GardenSeason.values) {
          final p = _of(k, dir, 1, s);
          if (!p.wild) continue;
          expect(_cells(p), isNot(contains(Tone.roof3)), reason: '$k $dir');
          expect(_cells(p), isNot(contains(Tone.roof4)), reason: '$k $dir');
        }
      }
    }
  });

  test('önizleme', () async {
    const all = [
      [
        ('gazebo', 0, 3),
        ('gazebo', 1, 3),
        ('pergola', 0, 1),
        ('pergola', 1, 1),
        ('treeHouse', 0, 1),
        ('treeHouse', 1, 1),
        ('treeHouse', 2, 1),
      ],
      [
        ('dovecote', 0, 1),
        ('squirrelHouse', 0, 1),
        ('catTree', 0, 3),
        ('flowerCart', 0, 1),
        ('flowerCart', 1, 1),
        ('hammock', 0, 3),
        ('hammock', 1, 3),
        ('swingBench', 0, 1),
        ('swingBench', 1, 1),
        ('heartBench', 0, 3),
        ('heartBench', 1, 3),
      ],
    ];
    final levels = [
      for (final k in _tiered)
        [
          for (var lv = 1; lv <= 5; lv++) (k, 0, lv),
          for (var lv = 1; lv <= 5; lv += 2) (k, 1, lv),
        ]
    ];
    for (final s in GardenSeason.values) {
      await _board('agac_hepsi', all, s);
      await _board('agac_seviye', levels, s);
    }
    for (final s in [GardenSeason.summer, GardenSeason.winter]) {
      await _board('agac_hepsi', all, s, phase: GardenPhase.night);
    }
  });
}

/// Satırları çimen üstünde, gölgeleriyle, bahçenin renkleriyle 4 kat büyütüp
/// yazar. Her parça (tür, yön, seviye).
Future<void> _board(
    String name, List<List<(String, int, int)>> rows, GardenSeason season,
    {GardenPhase phase = GardenPhase.day}) async {
  const gap = 10;
  final pieces = [
    for (final row in rows)
      [for (final (k, d, lv) in row) _of(k, d, lv, season)]
  ];
  var width = gap, height = gap;
  final tall = <int>[];
  for (final row in pieces) {
    var w = gap, h = 0;
    for (final p in row) {
      w += p.art.w + gap + 14;
      if (p.art.h > h) h = p.art.h;
    }
    if (w > width) width = w;
    tall.add(h);
    height += h + gap;
  }
  final scene =
      Scene(Art(width, height)..rect(0, 0, width, height, Tone.grass3));
  var y = 0;
  for (final (i, row) in pieces.indexed) {
    y += tall[i] + (i == 0 ? gap ~/ 2 : gap);
    var x = gap;
    for (final p in row) {
      scene.put(p, x + p.ax, y, plant: p.wild);
      x += p.art.w + gap + 14;
    }
  }
  final art = scene.paint();
  final cells = Uint8List.fromList(art.cells);
  for (var i = 0; i < cells.length; i++) {
    if (cells[i] != 0 && scene.wild[i] == 1) cells[i] |= kWildBit;
  }
  final canvas = PixelCanvas(art.w, art.h)
    ..paintCells(
        cells, art.w, art.h, toneTable(GardenTime(season, phase, false, .5)));
  await _png(
      'build/previews/yeni/$name-${season.name}'
      '${phase == GardenPhase.day ? '' : '-${phase.name}'}.png',
      canvas,
      4);
}

Future<void> _png(String path, PixelCanvas c, int k) async {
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
