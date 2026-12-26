import 'dart:ui' as ui;

import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/look2/garden/decor.dart';
import 'package:hukuk_reels/features/look2/garden/decor_fire.dart';
import 'package:hukuk_reels/features/look2/garden/decor_posts.dart';
import 'package:hukuk_reels/features/look2/garden/decor_water.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'package:hukuk_reels/features/look2/look.dart';
import 'package:flutter_test/flutter_test.dart';

import 'check.dart';

/// Tür → (varyant, seviye, önden tuval, yandan tuval).
const _kinds = <String, (int, int, (int, int), (int, int))>{
  'catBed': (1, 1, (18, 11), (18, 11)),
  'foodBowl': (1, 1, (10, 8), (10, 8)),
  'gnome': (2, 1, (11, 15), (11, 15)),
  'flamingo': (1, 1, (12, 21), (12, 21)),
  'jackLantern': (1, 1, (11, 12), (11, 12)),
  'pinwheel': (1, 1, (11, 20), (11, 20)),
  'birdFeeder': (1, 1, (14, 26), (14, 26)),
  'sundial': (1, 1, (16, 17), (16, 17)),
  'stoneLantern': (1, 5, (15, 28), (15, 28)),
  'catStatue': (1, 1, (16, 23), (16, 23)),
  'snowCat': (1, 1, (18, 18), (18, 18)),
  'sled': (1, 1, (20, 11), (12, 23)),
  'parasol': (1, 1, (26, 29), (26, 29)),
  'bunting': (1, 1, (42, 20), (10, 55)),
  'logBench': (1, 1, (26, 15), (12, 24)),
  'campTable': (1, 1, (34, 22), (22, 31)),
  'birdBath': (1, 5, (20, 24), (20, 24)),
  'firePit': (1, 5, (26, 22), (26, 22)),
  'kiddiePool': (1, 1, (30, 16), (30, 16)),
};

const _animated = {'birdBath', 'pinwheel', 'kiddiePool', 'firePit'};

Piece _piece(String kind, int variant, int dir, int level,
        [GardenSeason s = GardenSeason.summer]) =>
    decorPiece(kind, variant, dir, level, s)!;

bool _water(Tone t) => t.ramp == 'water';
bool _glow(Tone t) => t == Tone.glow0 || t == Tone.glow1;

void main() {
  test('her tür, yön, varyant, seviye ve mevsim kurallara uyar', () {
    for (final MapEntry(key: kind, value: (variants, levels, front, side))
        in _kinds.entries) {
      for (var dir = 0; dir < 3; dir++) {
        final (w, h) = dir == 1 ? side : front;
        for (var v = 0; v < variants; v++) {
          for (var lv = 1; lv <= levels; lv++) {
            for (final s in GardenSeason.values) {
              checkPiece('$kind#$v>$dir@$lv ${s.name}',
                  _piece(kind, v, dir, lv, s), w, h,
                  lone: .12);
            }
          }
        }
      }
    }
  });

  test('seviyeler, varyantlar ve kış birbirinden ayrılır', () {
    for (final MapEntry(key: kind, value: (variants, levels, _, _))
        in _kinds.entries) {
      for (var dir = 0; dir < 3; dir++) {
        for (var lv = 2; lv <= levels; lv++) {
          expect(_piece(kind, 0, dir, lv).art.cells,
              isNot(_piece(kind, 0, dir, lv - 1).art.cells),
              reason: '$kind>$dir seviye $lv');
        }
        for (var v = 1; v < variants; v++) {
          expect(_piece(kind, v, dir, 1).art.cells,
              isNot(_piece(kind, 0, dir, 1).art.cells),
              reason: '$kind>$dir varyant $v');
        }
        expect(_piece(kind, 0, dir, 1, GardenSeason.winter).art.cells,
            isNot(_piece(kind, 0, dir, 1).art.cells),
            reason: '$kind>$dir kış');
      }
    }
  });

  test('fenerler ışık verir', () {
    for (var lv = 1; lv <= 5; lv++) {
      expect(
          _piece('stoneLantern', 0, 0, lv).art.cells.map((i) => Tone.values[i]),
          anyElement(predicate(_glow)));
    }
    expect(_piece('jackLantern', 0, 0, 1).art.cells.map((i) => Tone.values[i]),
        anyElement(predicate(_glow)));
  });

  test('bayrak süsünün direkleri tuvalin iki ucunda: yan yana birleşir', () {
    final a = _piece('bunting', 0, 0, 1).art;
    for (final x in [0, a.w - 1]) {
      expect(a.at(x, 3), isNot(Tone.none), reason: 'sütun $x');
    }
  });

  test('canlı katman çizimdeki suyun ve alevin üstüne oturur', () {
    for (var lv = 1; lv <= 5; lv++) {
      final b = bathOf(lv);
      final top = kBathH - b.rows.length;
      final a = _piece('birdBath', 0, 0, lv).art;
      expect(_water(a.at(b.x0 + 3, top + b.water)), isTrue,
          reason: 'sulak L$lv');
      for (var dir = 0; dir < 3; dir++) {
        final f = flameOf(lv, dir);
        if (f == null) continue;
        expect(_glow(_piece('firePit', 0, dir, lv).art.at(f.x, f.base - 2)),
            isTrue,
            reason: 'ateş L$lv>$dir');
      }
    }
  });

  test('fırıldak kanadı çeyrek dönüşte kendine oturur', () {
    String at(int x, int y) => kPinwheelBlades[y][x];
    for (var y = 0; y < 9; y++) {
      for (var x = 0; x < 9; x++) {
        final c = at(x, y), r = at(8 - y, x);
        final arm = int.tryParse(c);
        expect(r, arm == null ? c : '${(arm + 1) % 4}', reason: '$x,$y');
      }
    }
  });

  test('canlı katman yalnız hareketli türleri ve yalnız yeni görünümü çizer',
      () {
    bool paint(String kind,
        {int level = 1,
        int dir = 0,
        double t = 0,
        GardenSeason season = GardenSeason.summer,
        GardenPhase phase = GardenPhase.day}) {
      final rec = ui.PictureRecorder();
      final drew = paintDecor2(ui.Canvas(rec), kind,
          x: 10,
          y: 10,
          level: level,
          dir: dir,
          variant: 0,
          t: t,
          seed: 7,
          time: GardenTime(season, phase, false, .5));
      rec.endRecording().dispose();
      return drew;
    }

    addTearDown(() => newLook.value = false);
    newLook.value = false;
    expect(paint('firePit'), isFalse);
    newLook.value = true;
    for (final kind in _kinds.keys) {
      expect(paint(kind), _animated.contains(kind), reason: kind);
    }
    for (final kind in _animated) {
      for (var lv = 1; lv <= 5; lv++) {
        for (var dir = 0; dir < 4; dir++) {
          for (var f = 0; f < 8; f++) {
            for (final s in GardenSeason.values) {
              expect(
                  paint(kind,
                      level: lv,
                      dir: dir,
                      t: f / 8,
                      season: s,
                      phase: GardenPhase.night),
                  isTrue);
            }
          }
        }
      }
    }
  });

  test('yaprak: yaz ve kış', () async {
    for (final s in [GardenSeason.summer, GardenSeason.winter]) {
      await sheet(
          'esya_sus_${s.name}',
          [
            for (final MapEntry(key: kind, value: (variants, levels, _, _))
                in _kinds.entries)
              for (var v = 0; v < variants; v++)
                for (var lv = 1; lv <= levels; lv++) _piece(kind, v, 0, lv, s),
            for (final kind in _kinds.keys)
              for (final dir in [1, 2]) _piece(kind, 0, dir, 1, s),
          ],
          width: 260);
    }
  });
}
