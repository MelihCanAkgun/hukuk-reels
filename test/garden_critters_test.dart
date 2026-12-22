import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_critters.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _summerNight =
    GardenTime(GardenSeason.summer, GardenPhase.night, false, .5);
const _winterDay = GardenTime(GardenSeason.winter, GardenPhase.day, true, .5);

void main() {
  GardenCritters make(GardenLayout l, {List<String>? sounds, int seed = 1}) =>
      GardenCritters(Random(seed), (n, x, y, g) => sounds?.add(n))..relayout(l);

  test('ördekler göletten çıkmaz, buzda da kalır', () {
    final l = GardenLayout(3);
    for (final t in [_summerDay, _winterDay]) {
      final c = make(l);
      expect(c.ducks.where((d) => d.drake).length, 1);
      for (var i = 0; i < 3000; i++) {
        c.update(1 / 30, t, -500, -500);
        for (final d in c.ducks) {
          expect(l.inPond(d.x, d.y), isTrue, reason: '${t.season} $i');
          expect(d.frame, inInclusiveRange(0, 5));
        }
      }
    }
  });

  test('tavşan ve sincap dolaşır; tavşan kediden kaçar', () {
    final l = GardenLayout(3);
    final sounds = <String>[];
    final c = make(l, sounds: sounds);
    final bunny = c.ground.firstWhere((g) => g.kind == CritterKind.bunny);
    final sq = c.ground.firstWhere((g) => g.kind == CritterKind.squirrel);
    final b0 = Point(bunny.x, bunny.y), s0 = Point(sq.x, sq.y);
    for (var i = 0; i < 900; i++) {
      c.update(1 / 30, _summerDay, -500, -500);
    }
    expect(Point(bunny.x, bunny.y) != b0 || Point(sq.x, sq.y) != s0, isTrue);
    // Kedi dibine gelince kaçar.
    c.update(1 / 30, _summerDay, bunny.x + 4, bunny.y);
    expect(bunny.fleeing || bunny.state == 1, isTrue);
    expect(sounds, contains('bunny_hop'),
        reason: 'st=${bunny.state} fl=${bunny.fleeing} $sounds');
    for (var i = 0; i < 300; i++) {
      c.update(1 / 30, _summerDay, -500, -500);
      expect(bunny.frame, inInclusiveRange(0, 5));
      expect(sq.frame, inInclusiveRange(0, 5));
      expect(bunny.alt, greaterThanOrEqualTo(0));
    }
  });

  test('ateş böcekleri uzun gecede bahçenin dışına çıkmaz', () {
    final l = GardenLayout(3);
    for (var seed = 1; seed <= 4; seed++) {
      final c = make(l, seed: seed);
      for (var i = 0; i < 60 * 60 * 10; i++) {
        c.update(.1, _summerNight, -500, -500);
        for (final f in c.flyers) {
          expect(f.x, inInclusiveRange(0, l.w), reason: 'tohum $seed, $i');
        }
      }
    }
  });

  test('kelebek yaz gündüzü, ateş böceği yaz gecesi, kışın hiçbiri', () {
    final l = GardenLayout(3);
    final c = make(l);
    c.update(.1, _summerDay, -500, -500);
    expect(c.flyers.every((f) => f.kind == CritterKind.butterfly), isTrue);
    expect(c.flyers.length, 5);
    c.update(.1, _summerNight, -500, -500);
    expect(c.flyers.every((f) => f.kind == CritterKind.firefly), isTrue);
    expect(c.flyers.length, 8);
    c.update(.1, _winterDay, -500, -500);
    expect(c.flyers, isEmpty);
  });

  test('dokunuş canlıya gelirse tepki verir', () {
    final l = GardenLayout(3);
    final hearts = <Point<double>>[];
    final c = GardenCritters(Random(2), (n, x, y, g) {},
        onHearts: (x, y) => hearts.add(Point(x, y)))
      ..relayout(l);
    final d = c.ducks.first;
    expect(c.tap(d.x, d.y - 4), isTrue);
    expect(hearts, isNotEmpty);
    expect(c.tap(-900, -900), isFalse);
  });
}
