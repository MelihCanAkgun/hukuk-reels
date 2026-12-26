import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/garden/garden_village.dart';
import 'package:hukuk_reels/features/look2/garden/land.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'package:flutter_test/flutter_test.dart';

// Oyundaki ölçüler (garden_world, garden_frame): başka ressamların dosyaları
// bu testi etkilemesin diye burada yinelenir.
const _side = 128, _horizon = 80, _ground = 92, _w = 1040, _below = 128;

LandView _view(GardenSeason season) {
  final village = buildVillage(beds: 6);
  return LandView(village,
      w: _w,
      h: _ground + village.h + _below,
      side: _side,
      horizon: _horizon,
      ground: _ground,
      season: season);
}

const _water = {Tone.water0, Tone.water1, Tone.water2, Tone.water3};
const _made = {
  Tone.earth0,
  Tone.earth1,
  Tone.earth2,
  Tone.earth3,
  Tone.earth4,
  Tone.stone1,
  Tone.stone2,
  Tone.stone3,
  Tone.stone4,
};

void main() {
  test('gökyüzü boş kalır, zeminde delik yoktur, dört mevsim', () {
    for (final s in GardenSeason.values) {
      final v = _view(s);
      final a = paintLand(v);
      final at = s.name;
      expect((a.w, a.h), (v.w, v.h), reason: at);
      var sky = 0, holes = 0;
      for (var y = 0; y < a.h; y++) {
        for (var x = 0; x < a.w; x++) {
          final empty = a.at(x, y) == Tone.none;
          if (y < v.horizon - 34 && !empty) sky++;
          if (y >= v.horizon && empty) holes++;
        }
      }
      expect(sky, 0, reason: '$at gökyüzüne taşmış');
      expect(holes, 0, reason: '$at zeminde delik');
    }
  });

  test('aynı girdi aynı resmi verir ve 400 ms altında çizilir', () {
    for (final s in GardenSeason.values) {
      final v = _view(s);
      final first = paintLand(v);
      var best = 1 << 30;
      for (var i = 0; i < 3; i++) {
        final clock = Stopwatch()..start();
        final again = paintLand(v);
        if (clock.elapsedMilliseconds < best) best = clock.elapsedMilliseconds;
        expect(again.cells, first.cells, reason: s.name);
      }
      // ignore: avoid_print
      print('zemin ${s.name}: $best ms');
      expect(best, lessThan(400), reason: s.name);
    }
  });

  test('çimenin en az yüzde seksen beşi düz tondur', () {
    for (final s in GardenSeason.values) {
      final v = _view(s);
      final a = paintLand(v);
      var grass = 0, flat = 0;
      for (var y = v.ground + 1; y < a.h - 1; y++) {
        for (var x = 1; x < a.w - 1; x++) {
          final t = a.at(x, y);
          if (t != Tone.grass2 && t != Tone.grass3 && t != Tone.grass4) {
            continue;
          }
          grass++;
          if (a.at(x - 1, y) == t &&
              a.at(x + 1, y) == t &&
              a.at(x, y - 1) == t &&
              a.at(x, y + 1) == t) {
            flat++;
          }
        }
      }
      // ignore: avoid_print
      print('düz çimen ${s.name}: ${(100 * flat / grass).toStringAsFixed(1)}%');
      expect(flat / grass, greaterThan(.85), reason: s.name);
    }
  });

  test('su göletin elipsinden taşmaz', () {
    for (final s in GardenSeason.values) {
      final v = _view(s);
      final a = paintLand(v);
      final cx = v.side + v.village.pond.x, cy = v.ground + v.village.pond.y;
      var wet = 0, out = 0;
      for (var y = v.ground; y < a.h; y++) {
        for (var x = 0; x < a.w; x++) {
          if (!_water.contains(a.at(x, y))) continue;
          wet++;
          final dx = (x + .5 - cx) / v.village.pondRx;
          final dy = (y + .5 - cy) / v.village.pondRy;
          if (dx * dx + dy * dy > 1) out++;
        }
      }
      expect(wet, greaterThan(500), reason: s.name);
      expect(out, 0, reason: s.name);
    }
  });

  test('her yol zeminde görünür', () {
    for (final s in GardenSeason.values) {
      final v = _view(s);
      final a = paintLand(v);
      for (final (i, path) in v.village.paths.indexed) {
        if (path.style == GardenPathStyle.stepping) continue;
        var all = 0, seen = 0;
        for (var k = 0; k + 1 < path.points.length; k++) {
          final p = path.points[k], q = path.points[k + 1];
          // Uçlar incelir ve dönüşler yuvarlanır: ortadaki yarıya bak.
          for (var t = .25; t <= .75; t += .05) {
            final x = v.side + (p.x + (q.x - p.x) * t).round();
            final y = v.ground + (p.y + (q.y - p.y) * t).round();
            all++;
            // Yol yerinden birkaç piksel kıvrılabilir.
            var near = false;
            for (var d = -4; d <= 4; d++) {
              if (_made.contains(a.at(x + d, y)) ||
                  _made.contains(a.at(x, y + d))) {
                near = true;
              }
            }
            if (near) seen++;
          }
        }
        expect(seen / all, greaterThan(.9), reason: 'yol $i ${s.name}');
      }
    }
  });

  test('gökyüzü her evre ve mevsimde bütünüyle doludur', () {
    for (final phase in GardenPhase.values) {
      for (final s in GardenSeason.values) {
        for (final sun in [0.0, .5, 1.0]) {
          final a = paintSky(_w, _ground, phase, sun, s);
          expect((a.w, a.h), (_w, _ground));
          expect(a.cells.where((c) => c == 0), isEmpty,
              reason: '${phase.name} ${s.name} $sun');
        }
      }
    }
  });
}
