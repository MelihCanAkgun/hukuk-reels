import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/look2/garden/shrubs.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'package:hukuk_reels/features/look2/look.dart';
import 'season.dart';
import 'package:flutter_test/flutter_test.dart';

import 'check.dart';

/// Tür: varyant sayısı.
const kKinds = {
  'bush': 4,
  'flowers': 4,
  'hedge': 2,
  'gardenArch': 1,
  'flowerBed': 3,
  'planter': 3,
  'lavender': 1,
  'tulipBed': 1,
  'heartFlowerBed': 1,
  'roseBush': 2,
  'sunflowers': 1,
  'tallGrass': 3,
  'reeds': 2,
  'mushrooms': 1,
  'pumpkins': 1,
  'leafPile': 1,
};

/// Ön (ve arka), yan tuval ölçüleri.
const kBoxes = {
  'bush': (22, 16, 22, 16),
  'flowers': (14, 13, 12, 19),
  'hedge': (25, 20, 12, 44),
  'gardenArch': (36, 44, 14, 52),
  'flowerBed': (28, 16, 14, 34),
  'planter': (22, 16, 12, 28),
  'lavender': (26, 14, 12, 32),
  'tulipBed': (26, 12, 12, 30),
  'heartFlowerBed': (28, 16, 14, 30),
  'roseBush': (18, 18, 18, 18),
  'sunflowers': (18, 30, 18, 30),
  'tallGrass': (14, 13, 14, 13),
  'reeds': (14, 20, 14, 20),
  'mushrooms': (13, 9, 13, 9),
  'pumpkins': (18, 11, 18, 11),
  'leafPile': (18, 9, 18, 9),
};

/// Dizi resmi: [spots] (parça, ayak x, ayak y).
Future<void> rows(String name, int w, int h, GardenSeason season,
    List<(Piece, int, int)> spots) async {
  final scene = Scene(Art(w, h)..rect(0, 0, w, h, Tone.grass3));
  for (final (p, x, y) in spots) {
    scene.put(p, x, y, plant: p.wild);
  }
  final c = bakeIn(scene, season);
  final out = PixelCanvas(w * 5, h * 5);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      out.fillRect(ui.Rect.fromLTWH(x * 5.0, y * 5.0, 5, 5), c.pixel(x, y));
    }
  }
  final data =
      await (await out.toImage()).toByteData(format: ui.ImageByteFormat.png);
  File('build/previews/kose/cali_$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

/// Bir türün tablosu: sütunlar mevsim, satırlar (yön, varyant, seviye).
Future<void> table(String name, List<String> kinds,
    {List<int> levels = const [1], int scale = 5}) async {
  final rows = <List<Piece>>[];
  for (final kind in kinds) {
    for (var dir = 0; dir < 3; dir++) {
      for (final lv in levels) {
        rows.add([
          for (final s in GardenSeason.values)
            for (var v = 0; v < kKinds[kind]!; v++)
              shrubsPiece(kind, v, dir, lv, s)!,
        ]);
      }
    }
  }
  final strips = <PixelCanvas>[];
  var width = 0, height = 0;
  for (final row in rows) {
    final n = row.length ~/ 4;
    var cell = 0, tall = 0;
    for (final p in row) {
      cell = math.max(cell, p.art.w + 6);
      tall = math.max(tall, p.art.h + 8);
    }
    for (final (i, s) in GardenSeason.values.indexed) {
      final w = cell * n + 8;
      final scene = Scene(Art(w, tall)..rect(0, 0, w, tall, Tone.grass2));
      for (var v = 0; v < n; v++) {
        final p = row[i * n + v];
        scene.put(p, 4 + cell * v + p.ax, tall - 4, plant: p.wild);
      }
      strips.add(bakeIn(scene, s));
    }
    width = math.max(width, (cell * n + 8) * 4);
    height += tall;
  }
  final out = PixelCanvas(width * scale, height * scale);
  var y = 0;
  for (var r = 0; r < rows.length; r++) {
    var x = 0;
    var tall = 0;
    for (var i = 0; i < 4; i++) {
      final c = strips[r * 4 + i];
      for (var cy = 0; cy < c.height; cy++) {
        for (var cx = 0; cx < c.width; cx++) {
          out.fillRect(
              ui.Rect.fromLTWH((x + cx) * scale + .0, (y + cy) * scale + .0,
                  scale + .0, scale + .0),
              c.pixel(cx, cy));
        }
      }
      x += c.width;
      tall = c.height;
    }
    y += tall;
  }
  final data =
      await (await out.toImage()).toByteData(format: ui.ImageByteFormat.png);
  File('build/previews/kose/cali_$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  test('kemerin içinden insan rahat geçer', () {
    for (var dir = 0; dir <= 2; dir += 2) {
      for (final s in GardenSeason.values) {
        final a = shrubsPiece('gardenArch', 0, dir, 1, s)!.art;
        for (var y = a.h - 30; y < a.h - 3; y++) {
          for (var x = a.w ~/ 2 - 9; x < a.w ~/ 2 + 9; x++) {
            expect(a.at(x, y), Tone.none, reason: 'yön $dir ${s.name} $x,$y');
          }
        }
      }
    }
  });

  test('ölçü, ayak, ton ve benek kuralları', () {
    for (final e in kKinds.entries) {
      final (fw, fh, sw, sh) = kBoxes[e.key]!;
      for (final dir in facingCycle(e.key)) {
        for (var v = 0; v < e.value; v++) {
          for (var lv = 1; lv <= 5; lv++) {
            for (final s in GardenSeason.values) {
              final p = look2(e.key, v, dir, lv, s)!;
              final at = '${e.key} yön $dir varyant $v seviye $lv ${s.name}';
              final side = dir == 1 || dir == 3;
              // İnce sap ve dal çizgilerinde tek pikseller kaçınılmazdır.
              checkPiece(at, p, side ? sw : fw, side ? sh : fh, lone: .12);
              expect(p.wild, isTrue, reason: at);
            }
          }
        }
      }
    }
  });

  test('çit çalısı 24 ve 25 aralıkta ek vermez', () {
    for (final dir in const [0, 2]) {
      for (var v = 0; v < 2; v++) {
        for (var lv = 1; lv <= 5; lv++) {
          for (final s in GardenSeason.values) {
            final a = shrubsPiece('hedge', v, dir, lv, s)!.art;
            for (var y = 0; y < a.h; y++) {
              expect(a.at(24, y), a.at(0, y), reason: '$dir $v $lv ${s.name}');
            }
          }
        }
      }
    }
  });

  test('diziler', () async {
    Piece p(String k, int v, int dir, int lv, [GardenSeason? s]) =>
        shrubsPiece(k, v, dir, lv, s ?? GardenSeason.summer)!;
    for (final s in [GardenSeason.summer, GardenSeason.winter]) {
      await rows('dizi_${s.name}', 200, 150, s, [
        for (var i = 0; i < 4; i++) ...[
          (p('hedge', i % 2, 0, 3, s), 16 + i * 24, 24),
          (p('hedge', i % 2, 0, 5, s), 118 + i * 25 - 8, 24),
          (p('hedge', i % 2, 0, 1, s), 16 + i * 25, 46),
          (p('hedge', 0, 2, 4, s), 118 + i * 24 - 8, 46),
        ],
        for (var i = 0; i < 3; i++) ...[
          (p('hedge', i % 2, 1, 3, s), 12, 86 + i * 24),
          (p('hedge', i % 2, 1, 5, s), 30, 86 + i * 25),
          (p('hedge', i % 2, 1, 1, s), 48, 86 + i * 25),
        ],
        (p('flowerBed', 0, 1, 1, s), 68, 100),
        (p('planter', 1, 1, 1, s), 68, 134),
        (p('lavender', 0, 1, 1, s), 86, 100),
        (p('tulipBed', 0, 1, 1, s), 86, 134),
        (p('flowers', 1, 1, 1, s), 102, 98),
        (p('heartFlowerBed', 0, 1, 1, s), 102, 134),
        (p('gardenArch', 0, 0, 1, s), 132, 122),
        (p('gardenArch', 0, 1, 1, s), 168, 134),
        (p('gardenArch', 0, 3, 1, s).mirrored, 188, 134),
      ]);
    }
  });

  test('tablo', () async {
    await table('cali', ['bush'], scale: 4);
    await table('cicek', ['flowers'], scale: 5);
    await table('kemer', ['gardenArch'], scale: 6);
    await table('tarh', ['flowerBed', 'planter']);
    await table('serit', ['lavender', 'tulipBed', 'heartFlowerBed']);
    await table('dik', ['roseBush', 'sunflowers']);
    await table('ot', ['tallGrass', 'reeds']);
    await table('yer', ['mushrooms', 'pumpkins', 'leafPile']);
    await table('cit', ['hedge'], levels: [1, 2, 3, 4, 5], scale: 3);
  });
}
