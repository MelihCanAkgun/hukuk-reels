// Güneydeki ormana inen patika ve eski yön kayıtları: hiçbir yapının yeri,
// ayak izi ve koyma kuralı değişmez.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_frame.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_cat.dart';
import 'package:hukuk_reels/features/garden/garden_lands.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_village.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';
import 'package:hukuk_reels/features/look2/look.dart';

void main() {
  for (final beds in [0, 6, 14]) {
    test('patika ormana girer, eşyaların ayağına basmaz ($beds yatak)', () {
      final v = buildVillage(beds: beds);
      expect(v.trail.last.y, greaterThan(v.h + 40));
      expect(v.roads.length, v.paths.length + 1);
      for (final it in v.items.where((i) => i.y > v.h - 110)) {
        expect(v.trailDistance(it.x, it.y), greaterThan(8), reason: it.uid);
      }
      final mouth = v.trail.firstWhere((p) => p.y > v.h);
      expect(onTrail(v.trailDistance, mouth.x, mouth.y, 20), isTrue);
      expect(onTrail(v.trailDistance, mouth.x - 60, mouth.y, 20), isFalse);
    });

    test('patika koyma kurallarına girmez ($beds yatak)', () {
      final v = buildVillage(beds: beds);
      expect(v.paths.any((p) => p.style == v.roads.last.style && p.width == 6),
          isTrue);
      expect(v.paths, isNot(contains(v.roads.last)));
    });
  }

  test('dört yön gelmeden dönmüş yapı aynı yerde ve aynı ölçüde kalır', () {
    const uid = 'shop-79';
    GardenItem at(int when) => applyMoves(const [],
        {uid: GardenMove(uid, 513, 84, when, kind: 'cowShed', dir: 3)}).single;
    final old = at(kFourSidesSince - 1), fresh = at(kFourSidesSince);
    expect((old.x, old.y, old.dir), (513, 84, 0));
    expect((old.spec.fw, old.spec.fh),
        (gardenKind('cowShed')!.fw, gardenKind('cowShed')!.fh));
    expect(fresh.dir, 3);
    // Baştan beri dört yönlü olanlar kayıtlı yönünde kalır.
    expect(savedFacing('bench', 2, 1), 2);
    expect(savedFacing('barrow', 1, 1), 1);
    expect(savedFacing('barrow', null, 1), isNull);
  });

  test('yeni görünümde kimse satılmamış arazinin ağaçlarında gezmez', () {
    addTearDown(() => newLook.value = false);
    newLook.value = true;
    final l = GardenLayout(3, owned: const {'meadow'});
    for (final p in [...l.wander, ...l.birdSpots]) {
      final land = landAt(p.x, p.y - l.ground);
      expect(land == null || land.id == 'meadow', isTrue, reason: '$p');
    }
    expect(l.wander.any((p) => p.x > kLandBaseW), isTrue);
    final cat = GardenCat(l, rng: Random(4));
    for (var i = 0; i < 40000; i++) {
      cat.update(.1, cozy: false);
      expect(l.inForest(cat.x, cat.y - l.ground), isFalse,
          reason: '$i: ${cat.x}, ${cat.y}');
    }
    // İlk görünümde araziler açık çimdir, eskisi gibi gezilir.
    newLook.value = false;
    expect(GardenLayout(3).wander.any((p) => p.x > kLandBaseW), isTrue);
  });
}
