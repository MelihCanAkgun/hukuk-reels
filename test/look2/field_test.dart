import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/look2/garden/field.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'package:hukuk_reels/features/look2/look.dart';
import 'package:hukuk_reels/features/look2/palette.dart';
import 'package:flutter_test/flutter_test.dart';

import 'check.dart';

Piece _plot(int mask, int level, GardenSeason s, {int dir = 0, int seed = 0}) =>
    fieldPiece('cropPlot', mask | seed << 4, dir, level, s)!;

const kCrops = [
  'wheat',
  'carrot',
  'corn',
  'tomato',
  'strawberry',
  'pumpkin',
];

/// [draw] ile dizilen sahneyi mevsim renkleriyle pişirip yazar.
Future<void> _shot(String name, int w, int h, GardenSeason s,
    void Function(Scene scene) draw) async {
  final scene = Scene(Art(w, h)..rect(0, 0, w, h, Tone.grass3));
  draw(scene);
  final art = scene.paint(), swap = kSeasonTones[s]!;
  final big = PixelCanvas(w * 5, h * 5);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final t = art.at(x, y);
      final v = scene.wild[y * w + x] == 1 ? swap[t] : null;
      big.fillRect(ui.Rect.fromLTWH(x * 5, y * 5, 5, 5),
          v == null ? t.color : ui.Color(v));
    }
  }
  final data =
      await (await big.toImage()).toByteData(format: ui.ImageByteFormat.png);
  File('build/previews/kose/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

Set<Tone> _used(Art a) => {
      for (var y = 0; y < a.h; y++)
        for (var x = 0; x < a.w; x++)
          if (a.at(x, y) != Tone.none) a.at(x, y),
    };

void main() {
  test('tarla kurallara uyar: boy, ton, benek', () {
    for (final s in GardenSeason.values) {
      for (var lv = 1; lv <= 5; lv++) {
        final at = '$lv ${s.name}';
        checkPiece('tarla $at', _plot(0, lv, s), 34, 18, lone: .12);
        checkPiece('yan tarla $at', _plot(0, lv, s, dir: 1), 18, 34, lone: .12);
        for (var dir = 0; dir < 3; dir++) {
          // Ceket, saman, çuval, tahta ve taş bir arada: ton sınırı geniştir.
          checkPiece('korkuluk $dir $at',
              fieldPiece('scarecrow', 0, dir, lv, s)!, 25, 38,
              tones: 22, lone: .12);
        }
        for (var v = 0; v < 2; v++) {
          checkPiece(
              'çalı $v $at', fieldPiece('berryBush', v, 0, lv, s)!, 28, 22,
              lone: .15);
        }
      }
      checkPiece('yatak ${s.name}', fieldPiece('bed', 0, 0, 1, s)!, 30, 14);
      checkPiece('yan yatak ${s.name}', fieldPiece('bed', 0, 1, 1, s)!, 16, 30);
      for (var v = 0; v < 3; v++) {
        void one(String kind, int w, int h) => checkPiece(
            '$kind $v ${s.name}', fieldPiece(kind, v, 0, 1, s)!, w, h,
            lone: .2);
        one('weeds', 16, 13);
        one('stones', 16, 11);
        one('branch', 22, 11);
        one('molehill', 14, 10);
        one('mushroomRing', 18, 11);
        checkPiece(
            'yan dal $v ${s.name}', fieldPiece('branch', v, 1, 1, s)!, 12, 23,
            lone: .2);
      }
    }
  });

  test('komşu tarlalar boşluksuz ve dikişsiz birleşir', () {
    final all = _plot(15, 3, GardenSeason.summer).art;
    // Desen 28 × 12'de yinelenir: komşunun aynı pikseli aynı tondur.
    for (var y = 0; y < all.h; y++) {
      for (var x = 0; x + 28 < all.w; x++) {
        expect(all.at(x, y), all.at(x + 28, y), reason: 'sütun $x,$y');
      }
    }
    for (var y = 0; y + 12 < all.h; y++) {
      for (var x = 0; x < all.w; x++) {
        expect(all.at(x, y), all.at(x, y + 12), reason: 'satır $x,$y');
      }
    }
    // Komşu olan yanda toprak tuvalin sonuna sürer, olmayan yanda dağılır.
    final alone = _plot(0, 3, GardenSeason.summer).art;
    int column(Art a, int x) => [
          for (var y = 0; y < a.h; y++)
            if (a.at(x, y) != Tone.none) y
        ].length;
    expect(column(all, 0), all.h);
    expect(column(all, all.w - 1), all.h);
    expect(column(alone, 0), lessThan(all.h ~/ 2));
    expect(column(alone, alone.w - 1), lessThan(all.h ~/ 2));
  });

  test('ekinler 28 × 24, altı ekin dört aşama; olgun buğday altındır', () {
    for (final crop in kCrops) {
      for (var st = 0; st < 4; st++) {
        for (final s in GardenSeason.values) {
          final a = cropArt(crop, st, s)!;
          expect((a.w, a.h), (28, 24));
          expect(_used(a), isNotEmpty, reason: '$crop $st');
          expect(_used(a).contains(Tone.ink), isFalse);
        }
      }
    }
    Set<Tone> wheat(int st) =>
        _used(cropArt('wheat', st, GardenSeason.summer)!);
    expect(wheat(3), contains(Tone.gold1));
    expect(wheat(2).map((t) => t.ramp), isNot(contains('gold')));
    expect(cropArt('yok', 1, GardenSeason.summer), isNull);
  });

  test('korkuluğun ceketi her seviyede aynıdır', () {
    for (var dir = 0; dir < 3; dir++) {
      Map<(int, int), Tone> coat(int lv) {
        final a = fieldPiece('scarecrow', 0, dir, lv, GardenSeason.summer)!.art;
        // Ceketin lacivert pikselleri, omuz satırından sayılarak.
        final at = {
          for (var y = 0; y < a.h; y++)
            for (var x = 0; x < a.w; x++)
              if (a.at(x, y).ramp == 'water') (x, y): a.at(x, y),
        };
        final top = at.keys.map((k) => k.$2).reduce(math.min);
        return {
          for (final e in at.entries) (e.key.$1, e.key.$2 - top): e.value
        };
      }

      for (var lv = 2; lv <= 5; lv++) {
        expect(coat(lv), coat(1), reason: 'yön $dir seviye $lv');
      }
    }
  });

  test('her türün bütün hâlleri aynı tuvali kullanır ve yere basar', () {
    for (final (kind, variants) in const [
      ('cropPlot', 32),
      ('bed', 1),
      ('scarecrow', 1),
      ('weeds', 3),
      ('stones', 3),
      ('branch', 3),
      ('molehill', 3),
      ('mushroomRing', 3),
      ('berryBush', 2),
    ]) {
      for (var dir = 0; dir < 3; dir++) {
        final first = fieldPiece(kind, 0, dir, 1, GardenSeason.summer)!;
        for (var v = 0; v < variants; v++) {
          for (var lv = 1; lv <= 5; lv++) {
            for (final s in GardenSeason.values) {
              final p = fieldPiece(kind, v, dir, lv, s)!;
              final at = '$kind yön $dir varyant $v seviye $lv ${s.name}';
              expect((
                p.art.w,
                p.art.h,
                p.ax,
                p.ay
              ), (
                first.art.w,
                first.art.h,
                first.ax,
                first.ay
              ), reason: at);
              expect([
                for (var x = 0; x < p.art.w; x++)
                  if (p.art.at(x, p.ay) != Tone.none) x
              ], isNotEmpty, reason: '$at yere basmıyor');
            }
          }
        }
      }
    }
  });

  test('tarla önizlemesi', () async {
    for (final s in [GardenSeason.summer, GardenSeason.winter]) {
      await _shot('tarla_toprak_${s.name}', 250, 150, s, (scene) {
        // Dört bitişik tarla tek tarla olur.
        for (final (x, y, mask, seed) in const [
          (30, 30, 2 | 4, 0),
          (58, 30, 8 | 4, 1),
          (30, 42, 2 | 1, 1),
          (58, 42, 8 | 1, 0),
        ]) {
          scene.put(_plot(mask, 1, s, seed: seed), x, y, plant: true);
        }
        for (var lv = 1; lv <= 5; lv++) {
          scene.put(_plot(0, lv, s), 100 + (lv - 1) * 0, 14 + lv * 24,
              plant: true);
          // Aynı seviyeden yan yana iki tarla.
          scene.put(_plot(2, lv, s), 148, 14 + lv * 24, plant: true);
          scene.put(_plot(8, lv, s, seed: 1), 176, 14 + lv * 24, plant: true);
        }
        scene.put(_plot(0, 1, s, dir: 1), 210, 40, plant: true);
        scene.put(_plot(4, 3, s, dir: 1), 232, 40, plant: true);
        scene.put(_plot(1, 3, s, dir: 1), 232, 68, plant: true);
        scene.put(_plot(0, 5, s, dir: 1), 210, 110, plant: true);
        for (var i = 0; i < 2; i++) {
          scene.put(fieldPiece('bed', 0, 0, 1, s)!, 26 + i * 36, 90,
              plant: true);
          scene.put(fieldPiece('bed', 0, 0, 1, s)!, 26 + i * 36, 112,
              plant: true);
        }
        scene.put(fieldPiece('bed', 0, 1, 1, s)!, 20, 148, plant: true);
      });
    }
  });

  test('ekin tablosu', () async {
    for (final s in [GardenSeason.summer, GardenSeason.winter]) {
      await _shot('tarla_ekin_${s.name}', 190, 232, s, (scene) {
        for (final (row, crop) in kCrops.indexed) {
          for (var st = 0; st < 4; st++) {
            final x = 24 + st * 44, y = 32 + row * 37;
            // Toprak bir sıra yukarıdan konur ki sıralamada altta kalsın.
            final soil = _plot(0, 3, s);
            scene.put(Piece(soil.art, ax: soil.ax, ay: soil.ay - 1, tall: 0), x,
                y - 1,
                plant: true);
            // Oyundaki yeri: alt satır ayağın iki piksel üstünde.
            scene.put(
                Piece(cropArt(crop, st, s)!, ax: 14, ay: 25, tall: 0), x, y);
          }
        }
      });
    }
  });

  test('korkuluk', () async {
    for (final s in [GardenSeason.summer, GardenSeason.winter]) {
      await _shot('tarla_korkuluk_${s.name}', 190, 130, s, (scene) {
        for (var dir = 0; dir < 3; dir++) {
          for (var lv = 1; lv <= 5; lv++) {
            scene.put(fieldPiece('scarecrow', 0, dir, lv, s)!, lv * 34 - 14,
                40 + dir * 42);
          }
        }
      });
    }
  });

  test('fazlalıklar ve çalı', () async {
    for (final s in [GardenSeason.summer, GardenSeason.winter]) {
      await _shot('tarla_fazlalik_${s.name}', 200, 172, s, (scene) {
        void put(String kind, int v, int dir, int lv, int x, int y) =>
            scene.put(fieldPiece(kind, v, dir, lv, s)!, x, y, plant: true);
        for (var v = 0; v < 3; v++) {
          final x = 18 + v * 28;
          put('weeds', v, 0, 1, x, 20);
          put('stones', v, 0, 1, x, 40);
          put('branch', v, 0, 1, x, 60);
          put('molehill', v, 0, 1, x, 80);
          put('mushroomRing', v, 0, 1, x, 102);
        }
        for (var v = 0; v < 3; v++) {
          put('branch', v, 1, 1, 108 + v * 22, 40);
        }
        for (var lv = 1; lv <= 5; lv++) {
          put('berryBush', 0, 0, lv, lv * 34 - 14, 138);
          put('berryBush', 1, 0, lv, lv * 34 - 14, 166);
        }
      });
    }
  });

  test('yan tarlada ekin ikiye bölünür (oyundaki gibi)', () async {
    await _shot('tarla_yan', 190, 100, GardenSeason.summer, (scene) {
      for (final (i, crop) in kCrops.indexed) {
        final x = 18 + i * 30, y = 80;
        final soil = _plot(0, 3, GardenSeason.summer, dir: 1);
        scene.put(
            Piece(soil.art, ax: soil.ax, ay: soil.ay - 1, tall: 0), x, y - 1,
            plant: true);
        final whole = cropArt(crop, 3, GardenSeason.summer)!;
        Art half(int from) => Art(14, 24)..blit(whole, -from, 0);
        // Sol yarı arkada (14 piksel yukarıda), sağ yarı önde.
        scene
          ..put(Piece(half(0), ax: 7, ay: 39, tall: 0), x, y)
          ..put(Piece(half(14), ax: 7, ay: 25, tall: 0), x, y);
      }
    });
  });

  // Oyunun sulanan tarlaya çizdiği şeritler (garden_screen.dart `_crop`):
  // sol sütun kuru, ortadaki bugünkü şeritler, sağdaki önerilen.
  test('ıslak toprak şeritleri', () async {
    const w = 132, h = 112, k = 6;
    for (final s in [GardenSeason.summer, GardenSeason.winter]) {
      final scene = Scene(Art(w, h)..rect(0, 0, w, h, Tone.grass3));
      final spots = <(int, int, int, int)>[];
      for (var col = 0; col < 3; col++) {
        for (var row = 0; row < 4; row++) {
          final x = 22 + col * 44, y = 24 + row * 27;
          final soil = _plot(0, row == 3 ? 5 : 3, s);
          scene.put(
              Piece(soil.art,
                  ax: soil.ax, ay: soil.ay, tall: 0, wild: soil.wild),
              x,
              y,
              plant: true);
          spots.add((col, row, x, y));
        }
      }
      final art = scene.paint(), swap = kSeasonTones[s]!;
      final big = PixelCanvas(w * k, h * k);
      void cell(num x, num y, num cw, num ch, ui.Color c) => big.fillRect(
          ui.Rect.fromLTWH(
              x * k + 0.0, y * k + 0.0, cw * k + 0.0, ch * k + 0.0),
          c);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final t = art.at(x, y);
          final v = scene.wild[y * w + x] == 1 ? swap[t] : null;
          cell(x, y, 1, 1, v == null ? t.color : ui.Color(v));
        }
      }
      for (final (col, row, footX, footY) in spots) {
        // Oyundaki sol üst köşe: spec 30 × 16, ayak (15, 15).
        final left = footX - 15, top = footY - 15;
        if (col == 1) {
          for (var r = 2; r <= 16 - 6; r += 4) {
            cell(left + 2 + (r & 4) / 4, top + r, 30 - 5, 2,
                const ui.Color(0x661e1827));
          }
        } else if (col == 2) {
          for (final (r, from) in const [(6, 3), (11, 4)]) {
            cell(left + from, top + r, 23, 2, const ui.Color(0x732b3f5c));
          }
          for (final (x, r) in const [(7, 6), (19, 6), (12, 11), (23, 11)]) {
            cell(left + x, top + r, 3, 1, const ui.Color(0xb36c9daa));
          }
        }
        final stage = const [null, 0, 1, 3][row];
        if (stage == null) continue;
        final crop = cropArt('wheat', stage, s)!;
        // Alt satır ayağın iki piksel üstünde.
        for (var y = 0; y < crop.h; y++) {
          for (var x = 0; x < crop.w; x++) {
            final t = crop.at(x, y);
            if (t == Tone.none) continue;
            cell(footX - 14 + x, footY - 2 - 24 + y, 1, 1, t.color);
          }
        }
      }
      final data = await (await big.toImage())
          .toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/kose/tarla_islak_${s.name}.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    }
  });

  test('rüzgârda ekin dağılmaz', () async {
    newLook.value = true;
    addTearDown(() => newLook.value = false);
    const t = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
    final rows = [
      for (final crop in kCrops)
        paintCropSway2(crop, 3, t, frames: 8, gust: true)!,
    ];
    final big = PixelCanvas(rows.first.width * 4, rows.length * 24 * 4)
      ..fillRect(
          ui.Rect.fromLTWH(
              0, 0, rows.first.width * 4.0, rows.length * 24 * 4.0),
          Tone.earth1.color);
    for (final (i, c) in rows.indexed) {
      for (var y = 0; y < c.height; y++) {
        for (var x = 0; x < c.width; x++) {
          final p = c.pixel(x, y);
          if (p.a == 0) continue;
          big.fillRect(ui.Rect.fromLTWH(x * 4.0, (i * 24 + y) * 4.0, 4, 4), p);
        }
      }
    }
    final data =
        await (await big.toImage()).toByteData(format: ui.ImageByteFormat.png);
    File('build/previews/kose/tarla_ruzgar.png')
        .writeAsBytesSync(data!.buffer.asUint8List());
  });
}
