import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_critters.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

const _summer = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _summerNight =
    GardenTime(GardenSeason.summer, GardenPhase.night, false, .5);
const _autumn = GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5);
const _winter = GardenTime(GardenSeason.winter, GardenPhase.day, true, .5);

void main() {
  test('yapraklar gölette; kurbağa yazın var, kışın yok; koi kış dışında', () {
    final l = GardenLayout(3);
    final c = GardenCritters(Random(2), (_, __, ___, ____) {})..relayout(l);
    expect(c.pads, hasLength(3));
    for (final p in c.pads) {
      expect(l.inPond(p.$1, p.$2), isTrue);
    }
    c.update(1 / 30, _summer, -500, -500);
    expect(c.frogs, hasLength(1));
    expect(c.koi, hasLength(2));
    c.update(1 / 30, _autumn, -500, -500);
    expect(c.frogs, isEmpty);
    expect(c.koi, hasLength(2));
    c.update(1 / 30, _winter, -500, -500);
    expect(c.koi, isEmpty);
  });

  test('kurbağa yapraktan yaprağa zıplar, vıraklar; koi gölde kalır ve sıçrar',
      () {
    final l = GardenLayout(3);
    final sounds = <String>[];
    var ripples = 0;
    final c = GardenCritters(Random(5), (n, _, __, ___) => sounds.add(n),
        onRipple: (_, __) => ripples++)
      ..relayout(l);
    final spots = <int>{}, frames = <int>{}, koiFrames = <int>{};
    for (var i = 0; i < 240 * 30; i++) {
      c.update(1 / 30, i < 120 * 30 ? _summer : _summerNight, -500, -500);
      final f = c.frogs.single;
      spots.add(f.spot);
      frames.add(f.frame);
      if (f.state != 4) {
        final p = c.pads[f.spot];
        expect((f.x, f.y), (p.$1, p.$2));
      }
      for (final k in c.koi) {
        expect(l.inWater(k.x, k.y), isTrue);
        koiFrames.add(k.frame);
      }
      for (final d in [...c.ducks, ...c.ducklings]) {
        expect(l.inWater(d.x, d.y), isTrue, reason: '${d.kind} ${d.x},${d.y}');
      }
    }
    expect(spots.length, greaterThan(1));
    expect(frames.containsAll([0, 1, 3, 4]), isTrue);
    expect(koiFrames.containsAll([0, 1, 2, 3]), isTrue);
    expect(sounds, containsAll(['frog_croak', 'fish_splash']));
    expect(ripples, greaterThan(2));
  });

  test('kurbağaya dokununca vıraklayıp zıplar', () {
    final l = GardenLayout(3);
    final sounds = <String>[];
    final c = GardenCritters(Random(1), (n, _, __, ___) => sounds.add(n))
      ..relayout(l);
    c.update(1 / 30, _summer, -500, -500);
    final f = c.frogs.single;
    expect(c.tap(f.x, f.y - 3), isTrue);
    expect(sounds.last, 'frog_croak');
    expect(f.state, 3);
  });

  test('gölet taşınınca kurbağa yaprağıyla, ördekler suyla gider', () {
    final l = GardenLayout(3);
    final c = GardenCritters(Random(3), (_, __, ___, ____) {})..relayout(l);
    c.update(1 / 30, _summer, -500, -500);
    final moved = GardenLayout(15);
    expect(moved.pond, isNot(l.pond));
    c.updateLayout(moved);
    final f = c.frogs.single;
    expect((f.x, f.y), (c.pads[f.spot].$1, c.pads[f.spot].$2));
    for (final d in [...c.ducks, ...c.ducklings, ...c.koi]) {
      expect(moved.inWater(d.x, d.y), isTrue);
    }
  });
}
