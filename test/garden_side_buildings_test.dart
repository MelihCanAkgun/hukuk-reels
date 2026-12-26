// Çiftlik yapıları, atölyeler ve ahşapların dört yönü (garden_side_buildings.dart).
import 'dart:ui' as ui;

import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_wood.dart';
import 'package:hukuk_reels/features/garden/garden_side_buildings.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/garden/garden_wood.dart';
import 'package:hukuk_reels/features/garden/garden_work_anim.dart';
import 'package:flutter_test/flutter_test.dart';

const _tiered = [
  'chickenCoop', 'barn', 'stoneOven', 'cowShed', 'sheepPen', 'dairy', //
  'jamPot', 'loom', 'pastryTable', 'feedMill', 'windmill',
];
const _plain = [
  'logBench', 'squirrelHouse', 'campTable', 'flowerCart', 'pergola', //
  'swingBench', 'dovecote', 'treeHouse', 'builderHut',
];

const _summer = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _winter = GardenTime(GardenSeason.winter, GardenPhase.day, true, .5);
const _night = GardenTime(GardenSeason.summer, GardenPhase.night, false, .5);

String _sig(PixelCanvas c, {bool mirror = false}) => [
      for (var y = 0; y < c.height; y++)
        for (var x = 0; x < c.width; x++)
          c.pixel(mirror ? c.width - 1 - x : x, y).toARGB32()
    ].join(',');

int _filled(PixelCanvas c) {
  var n = 0;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a > 0) n++;
    }
  }
  return n;
}

/// Canlandırmanın 120×120 tuvale bıraktığı pikseller (ayak noktası 60, 100).
Future<List<int>> _anim(String kind, int dir, int level) async {
  final rec = ui.PictureRecorder();
  paintWorkAnim(ui.Canvas(rec), kind,
      x: 60,
      y: 100,
      level: level,
      dir: dir,
      working: true,
      t: _summer,
      time: 2.3);
  final img = await rec.endRecording().toImage(120, 120);
  final data = await img.toByteData();
  return data!.buffer.asUint32List().toList();
}

void main() {
  test('bütün türler tabloda ve dört yöne döner', () {
    expect(kBuildingSides.keys.toSet(), {..._tiered, ..._plain});
    for (final k in kBuildingSides.keys) {
      expect(facingMode(k), FacingMode.full, reason: k);
      expect(facingCycle(k), [0, 1, 2, 3], reason: k);
    }
  });

  test('yan ve arka çizim her seviyede tam kutu boyunda ve yere basar', () {
    for (final k in kBuildingSides.keys) {
      for (final dir in const [1, 2]) {
        for (var lv = 1; lv <= (_tiered.contains(k) ? 5 : 1); lv++) {
          for (final t in const [_summer, _winter, _night]) {
            final why = '$k yön $dir seviye $lv';
            final c = paintBuildingSide(k, 0, dir, lv, t);
            final box = lookBox(k, dir);
            expect(c, isNotNull, reason: why);
            expect((c!.width, c.height), (box.w, box.h), reason: why);
            expect(_filled(c), greaterThan(60), reason: why);
            var ground = 0;
            for (var x = 0; x < c.width; x++) {
              if (c.pixel(x, c.height - 1).a > 0) ground++;
            }
            expect(ground, greaterThan(1), reason: '$why havada');
          }
        }
      }
    }
  });

  test('dört yön birbirinden farklı; yalnız yön 3 aynadır', () {
    for (final k in kBuildingSides.keys) {
      for (var lv = 1; lv <= (_tiered.contains(k) ? 5 : 1); lv++) {
        final why = '$k seviye $lv';
        final c = [for (var d = 0; d < 4; d++) paintLook(k, 0, d, lv, _summer)];
        expect({for (final x in c) _sig(x)}, hasLength(4), reason: why);
        expect(_sig(c[3]), _sig(c[1], mirror: true), reason: why);
        expect(_sig(c[2]), isNot(_sig(c[0], mirror: true)), reason: why);
        expect(_sig(c[1]), isNot(_sig(c[0], mirror: true)), reason: why);
      }
    }
  });

  test('seviyeler, mevsim ve gece yan ve arkada da ayrılır', () {
    for (final k in kBuildingSides.keys) {
      for (final d in const [1, 2]) {
        if (_tiered.contains(k)) {
          expect({
            for (var lv = 1; lv <= 5; lv++)
              _sig(paintLook(k, 0, d, lv, _summer))
          }, hasLength(5), reason: '$k yön $d');
        }
        expect({
          for (final t in const [_summer, _winter, _night])
            _sig(paintLook(k, 0, d, 1, t))
        }, hasLength(3), reason: '$k yön $d');
      }
    }
  });

  test('ahşap kareleri yönün kutusunda; yön 3 aynadır, kare 0 durağandır', () {
    for (final k in kWoodKinds.keys) {
      for (var f = 0; f < (kWoodFrames[k] ?? 1); f++) {
        for (var d = 0; d < 4; d++) {
          final c = paintWoodFrame(k, f, _summer, dir: d);
          final box = lookBox(k, d);
          expect((c.width, c.height), (box.w, box.h), reason: '$k $f $d');
          if (f == 0) {
            expect(_sig(c), _sig(paintLook(k, 0, d, 1, _summer)),
                reason: '$k yön $d');
          }
        }
        expect(_sig(paintWoodFrame(k, f, _summer, dir: 3)),
            _sig(paintWoodFrame(k, f, _summer, dir: 1), mirror: true),
            reason: '$k kare $f');
      }
    }
    // Yanda her kare kımıldar; sincap arkadan görünmez.
    for (final e in kWoodFrames.entries) {
      expect({
        for (var f = 0; f < e.value; f++)
          _sig(paintWoodFrame(e.key, f, _summer, dir: 1))
      }, hasLength(e.value), reason: e.key);
    }
    expect({
      for (var f = 0; f < 4; f++)
        _sig(paintWoodFrame('squirrelHouse', f, _summer, dir: 2))
    }, hasLength(1));
  });

  test('çalışma canlandırması yöne uyar', () async {
    // Mandıranın yayığı kapı önündedir: arkadan görünmez.
    expect((await _anim('dairy', 2, 3)).toSet(), {0});
    expect((await _anim('dairy', 1, 3)).toSet().length, greaterThan(1));
    for (final k in const ['stoneOven', 'jamPot', 'feedMill', 'windmill']) {
      final a = [for (var d = 0; d < 4; d++) await _anim(k, d, 3)];
      expect(a[1], isNot(a[0]), reason: k);
      expect(a[2], isNot(a[0]), reason: k);
      expect(a[3], isNot(a[1]), reason: k);
    }
  });
}
