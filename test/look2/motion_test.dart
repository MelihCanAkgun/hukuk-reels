// Yeni görünümde hareket eden eşya bahçede gerçekten hareket eder: motorun
// kapısı (garden_screen `_farmLayer`, paintDecor2) kapalı kalırsa düşer.
//   PNG=1 flutter test test/look2/motion_test.dart  → build/previews/yeni/hareket.png
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/garden/garden_farm_tools.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_screen.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';
import 'package:hukuk_reels/features/look2/look.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Sync extends ChangeNotifier implements GardenSyncApi {
  @override
  final Map<String, GardenMove> moves = {};
  @override
  Listenable get changes => this;
  @override
  Future<bool> refresh() async => false;
  @override
  Future<void> save(GardenMove move) async => moves[move.uid] = move;
  @override
  void startPolling() {}
  @override
  void stopPolling() {}
  @override
  Future<void> resetAll() async {}
}

const _items = [
  ('windmill', 40, 70), ('stoneOven', 95, 70), ('feedMill', 150, 70), //
  ('dairy', 205, 70), ('jamPot', 260, 70), ('loom', 40, 130),
  ('pastryTable', 95, 130), ('birdBath', 150, 130), ('pinwheel', 205, 130),
  ('kiddiePool', 260, 130), ('firePit', 40, 180),
];

void main() {
  for (final dir in const [0, 1, 3]) {
    testWidgets('yön $dir: atölye ve süsler kımıldar', (tester) async {
      newLook.value = true;
      debugGardenCull = false;
      addTearDown(() {
        newLook.value = false;
        debugGardenCull = true;
      });
      final sync = _Sync(), layout = GardenLayout(0);
      for (final it in layout.items) {
        sync.moves[it.uid] = GardenMove(it.uid, 0, 0, 1, kind: kGoneKind);
      }
      final farm = FarmStore.instance, saved = farm.state.value;
      addTearDown(() => farm.debugSet(saved));
      final now = farm.now(), jobs = <String, FarmJob>{};
      for (final (kind, x, y) in _items) {
        sync.moves['shop-$kind'] =
            GardenMove('shop-$kind', x, y, 1, kind: kind, dir: dir);
        jobs['shop-$kind'] = FarmJob(
            uid: 'shop-$kind',
            recipe: 'bread',
            startedAt: now - 1000,
            readyAt: now + 900000,
            watered: false,
            yieldCount: 1);
      }
      farm.debugSet(FarmState(loaded: true, jobs: jobs));
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(844, 390);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
          home: GardenScreen(
              clock: () => DateTime(2027, 7, 3, 11),
              gifts: const [],
              random: Random(7),
              sync: sync)));
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 300)));
        await tester.pump(const Duration(milliseconds: 400));
      }
      final world = find.byKey(const ValueKey('garden-world'));
      final size = tester.renderObject<RenderBox>(world).size;
      const w = 310, h = 200;
      Future<Uint32List> shot(String? name) async {
        final rec = ui.PictureRecorder();
        tester
            .widget<CustomPaint>(world)
            .painter!
            .paint(Canvas(rec)..translate(0, -layout.ground + .0), size);
        final pic = rec.endRecording();
        return (await tester.runAsync(() async {
          final img = await pic.toImage(w, h);
          final raw = await img.toByteData();
          if (name != null && Platform.environment['PNG'] != null) {
            final png = await img.toByteData(format: ui.ImageByteFormat.png);
            File('build/previews/yeni/$name.png')
              ..createSync(recursive: true)
              ..writeAsBytesSync(png!.buffer.asUint8List());
          }
          return raw!.buffer.asUint32List();
        }))!;
      }

      final frames = [await shot('hareket$dir')];
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 230));
        frames.add(await shot(null));
      }
      final still = <String>[];
      for (final (kind, x, y) in _items) {
        final box = look2Box(kind, dir)!;
        var moved = 0;
        for (var yy = max(0, y - box.h); yy < y; yy++) {
          for (var xx = max(0, x - box.w ~/ 2); xx < x + box.w ~/ 2; xx++) {
            final i = yy * w + xx;
            if (frames.any((f) => f[i] != frames.first[i])) moved++;
          }
        }
        if (moved < 3) still.add('$kind: $moved');
      }
      expect(still, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  }
}
