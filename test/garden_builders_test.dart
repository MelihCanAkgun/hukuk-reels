import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_builders.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

void main() {
  final day = GardenTime.at(DateTime(2027, 5, 10, 13));
  final night = GardenTime.at(DateTime(2027, 5, 10, 23, 30));

  GardenBuilders make() {
    final g = GardenBuilders(Random(1));
    g.relayout(GardenLayout(3), reset: true);
    return g;
  }

  void run(GardenBuilders g, GardenTime t, List<BuilderJob> jobs, double s) {
    for (var k = 0; k < s * 30; k++) {
      g.update(1 / 30, t, jobs);
    }
  }

  test('boştayken kulübenin önünde; gündüz çay, gece uyku', () {
    final g = make();
    run(g, day, const [], 1);
    for (final b in g.builders) {
      expect(b.state, BuilderState.home);
      expect((b.x - g.hut.x).abs(), lessThan(17));
      expect(b.frame, anyOf(5, 0));
    }
    run(g, night, const [], .1);
    expect(g.builders.every((b) => b.sleeping), isTrue);
  });

  test('işi başlatanın ustası iskeleye yürür, çekiç sallar, bitince sevinir',
      () {
    final g = make();
    var hits = 0, cheers = 0;
    g.onHammer = (_, __, ___) => hits++;
    g.onCheer = (_) => cheers++;
    const job = (uid: 'shop-1', x: 260, y: 140, width: 16, player: 2);
    run(g, day, [job], 15);
    final b = g.builders[1];
    expect(b.site, 'shop-1');
    expect(b.state, BuilderState.work);
    expect((b.x - 260).abs(), closeTo(13, 1));
    expect(g.builders[0].state, BuilderState.home);
    expect(hits, greaterThan(5));
    g.finish('shop-1');
    expect(cheers, 1);
    expect(b.state, BuilderState.cheer);
    run(g, day, const [], 3);
    expect(b.state, BuilderState.walk);
    run(g, day, const [], 20);
    expect(b.state, BuilderState.home);
  });

  test('aynı oyuncunun iki inşaatı: ikinci işe öteki usta gider', () {
    final g = make();
    const a = (uid: 'shop-1', x: 200, y: 140, width: 16, player: 1);
    const c = (uid: 'shop-2', x: 320, y: 160, width: 20, player: 1);
    run(g, day, [a, c], 20);
    expect(g.builders[0].site, 'shop-1');
    expect(g.builders[1].site, 'shop-2');
    expect(g.builders.every((b) => b.state == BuilderState.work), isTrue);
  });

  test('eşya kaldırılınca usta eve döner; dokununca sevinip işine döner', () {
    final g = make();
    const a = (uid: 'shop-1', x: 200, y: 140, width: 16, player: 1);
    run(g, day, [a], 15);
    final b = g.builders[0];
    g.poke(b);
    expect(b.state, BuilderState.cheer);
    run(g, day, [a], 2);
    expect(b.state, BuilderState.work);
    run(g, day, const [], .1);
    expect(b.state, BuilderState.walk);
    expect(b.site, isNull);
  });

  test('yağmurda ve tipide evdekiler kulübeye girer; yağmurda şemsiyeyle yürür',
      () {
    final g = make();
    g.rain = .8;
    run(g, day, const [], .5);
    expect(g.builders.every((b) => b.inside), isTrue);
    expect(g.at(g.builders[0].x, g.builders[0].y - 5), isNull);
    const job = (uid: 'shop-1', x: 260, y: 140, width: 16, player: 1);
    final frames = <int>{};
    for (var k = 0; k < 90; k++) {
      g.update(1 / 30, day, [job]);
      frames.add(g.builders[0].frame);
    }
    expect(g.builders[0].inside, isFalse);
    expect(frames.intersection({9, 10}), isNotEmpty);
    expect(frames.intersection({1, 2}), isEmpty);
    g
      ..rain = 0
      ..storm = .7;
    run(g, day, const [], 30);
    expect(g.builders.every((b) => b.inside), isTrue);
    g.storm = 0;
    run(g, day, const [], .2);
    expect(g.builders.every((b) => !b.inside), isTrue);
  });

  test('eve yürürken kulübe taşınırsa usta yeni yere döner', () {
    final g = make();
    const job = (uid: 'shop-1', x: 300, y: 200, width: 16, player: 1);
    run(g, day, [job], 20); // işe varır
    run(g, day, const [], .1); // iş bitti, eve yürüyor
    final b = g.builders[0];
    expect(b.state, BuilderState.walk);
    final l = GardenLayout(3);
    final moved = l.withMoves({
      for (final it in l.items)
        if (it.kind == 'builderHut')
          it.uid: GardenMove(it.uid, it.x + 60, it.y + 40, 1)
    });
    g.relayout(moved);
    run(g, day, const [], 30);
    expect(b.state, BuilderState.home);
    expect((b.x - (g.hut.x - 15)).abs(), lessThan(1));
    expect((b.y - g.hut.y).abs(), lessThan(1));
  });
}
