import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_critters.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

const _spring = GardenTime(GardenSeason.spring, GardenPhase.day, false, .5);
const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _summerNight =
    GardenTime(GardenSeason.summer, GardenPhase.night, false, .5);
const _autumn = GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5);
const _winter = GardenTime(GardenSeason.winter, GardenPhase.day, true, .5);

void main() {
  GardenCritters make(GardenLayout l, {List<String>? sounds}) =>
      GardenCritters(Random(3), (n, x, y, g) => sounds?.add(n))..relayout(l);

  void run(GardenCritters c, GardenTime t, double s,
      {double catX = -500, double catY = -500}) {
    for (var i = 0; i < s * 30; i++) {
      c.update(1 / 30, t, catX, catY);
    }
  }

  test('ilkbaharda üç yavru annenin ardında gölette sıra olur, öter', () {
    final l = GardenLayout(3);
    final sounds = <String>[];
    final c = make(l, sounds: sounds);
    run(c, _spring, .1);
    expect(c.ducklings.length, 3);
    final hen = c.ducks.firstWhere((d) => !d.drake);
    for (var i = 0; i < 60 * 30; i++) {
      c.update(1 / 30, _spring, -500, -500);
      for (final d in c.ducklings) {
        expect(l.inPond(d.x, d.y), isTrue);
        expect(d.frame, inInclusiveRange(0, 1));
      }
    }
    // Sıra kopmaz: her yavru öncekine yakın.
    var lead = hen;
    for (final d in c.ducklings) {
      expect((d.x - lead.x).abs() + (d.y - lead.y).abs(), lessThan(16));
      lead = d;
    }
    expect(sounds, contains('duckling_peep'));
    run(c, _summerDay, .1);
    expect(c.ducklings.length, 2);
    run(c, _winter, .1);
    expect(c.ducklings, isEmpty);
  });

  test('kirpi: sonbaharda gezer, yazın yalnız gece; kış ve ilkbaharda yok',
      () {
    final l = GardenLayout(3);
    final c = make(l);
    bool hog() => c.ground.any((g) => g.kind == CritterKind.hedgehog);
    run(c, _spring, .1);
    expect(hog(), isFalse);
    run(c, _summerDay, .1);
    expect(hog(), isFalse);
    run(c, _summerNight, .1);
    expect(hog(), isTrue);
    run(c, _winter, .1);
    expect(hog(), isFalse);
    run(c, _autumn, .1);
    expect(hog(), isTrue);
    final h = c.ground.firstWhere((g) => g.kind == CritterKind.hedgehog);
    final start = Point(h.x, h.y);
    final frames = <int>{};
    for (var i = 0; i < 120 * 30; i++) {
      c.update(1 / 30, _autumn, -500, -500);
      frames.add(h.frame);
    }
    expect(Point(h.x, h.y).distanceTo(start), greaterThan(4));
    expect(frames.containsAll([0, 1, 2]), isTrue);
    expect(frames.every((f) => f >= 0 && f < 6), isTrue);
  });

  test('kedi yaklaşınca ya da dokununca kirpi top olur, sonra açılır', () {
    final l = GardenLayout(3);
    final sounds = <String>[];
    final c = make(l, sounds: sounds);
    run(c, _autumn, .1);
    final h = c.ground.firstWhere((g) => g.kind == CritterKind.hedgehog);
    run(c, _autumn, .1, catX: h.x + 6, catY: h.y);
    expect(h.frame, 3);
    final at = Point(h.x, h.y);
    run(c, _autumn, 1, catX: h.x + 6, catY: h.y);
    expect(Point(h.x, h.y), at); // top olmuşken kıpırdamaz
    run(c, _autumn, 6);
    expect(h.state, isNot(3));
    expect(c.tap(h.x, h.y - 3), isTrue);
    expect(h.frame, 3);
    expect(sounds, contains('hedgehog_sniff'));
  });
}
