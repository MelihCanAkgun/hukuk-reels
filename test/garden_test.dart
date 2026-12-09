import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_cat.dart';
import 'package:hukuk_reels/features/garden/garden_gifts.dart';
import 'package:hukuk_reels/features/garden/garden_screen.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

/// `--dart-define=GARDEN_PREVIEW=/klasör` verilirse sahnelerin PNG'leri
/// oraya yazılır (görsel kontrol için).
const _preview = String.fromEnvironment('GARDEN_PREVIEW');

void main() {
  setUpAll(() async {
    for (final (family, asset) in [
      ('PixelifySans', 'assets/fonts/PixelifySans.ttf'),
      ('Inter', 'assets/fonts/Inter.ttf'),
    ]) {
      await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
    }
  });

  test('season, phase and christmas follow the device clock', () {
    final xmasNight = GardenTime.at(DateTime(2026, 12, 9, 22));
    expect(xmasNight.season, GardenSeason.winter);
    expect(xmasNight.phase, GardenPhase.night);
    expect(xmasNight.christmas, isTrue);
    final summer = GardenTime.at(DateTime(2026, 7, 1, 12));
    expect(summer.season, GardenSeason.summer);
    expect(summer.phase, GardenPhase.day);
    expect(summer.christmas, isFalse);
    expect(GardenTime.at(DateTime(2026, 1, 7, 19)).christmas, isFalse);
    expect(GardenTime.at(DateTime(2026, 4, 1, 6)).phase, GardenPhase.dawn);
    expect(GardenTime.at(DateTime(2026, 10, 1, 19)).phase, GardenPhase.dusk);
  });

  test('cat wanders, naps, hides in its house and answers taps', () {
    final layout = GardenLayout(2);
    final cat = GardenCat(layout, rng: Random(3));
    final seen = <CatState>{};
    final poses = <CatPose>{};
    for (var i = 0; i < 30 * 600; i++) {
      cat.update(1 / 30, cozy: true);
      seen.add(cat.state);
      poses.add(cat.pose);
      expect(cat.x, inInclusiveRange(0, layout.w));
      expect(cat.y, inInclusiveRange(0, layout.h));
      cat.pose; // her durumda bir kare olmalı
    }
    expect(seen, containsAll([CatState.walk, CatState.sit, CatState.sleep]));
    // Yukarı yürürken arkadan, aşağı yürürken önden görünür.
    expect(poses.any((p) => p.name.startsWith('up')), isTrue);
    expect(poses.any((p) => p.name.startsWith('down')), isTrue);
    expect(poses.any((p) => p.name.startsWith('walk')), isTrue);
    expect(seen, contains(CatState.inside));
    // Kulübede: vurunca çıkar ve gerinir.
    while (cat.state != CatState.inside) {
      cat.update(1 / 30, cozy: true);
    }
    expect(cat.visible, isFalse);
    expect(cat.knock(), isTrue);
    expect(cat.state, CatState.stretch);
    expect(cat.visible, isTrue);
    // Dokununca miyavlar.
    cat.update(2, cozy: false);
    cat.tap();
    expect(cat.state == CatState.meow || cat.state == CatState.stretch, isTrue);
    expect(cat.hits(cat.x, cat.y - 4), isTrue);
  });

  for (final (name, at, wide) in [
    ('kis_gece', DateTime(2026, 12, 9, 22, 10), false),
    ('kis_gunduz', DateTime(2026, 12, 9, 13), false),
    ('ilkbahar', DateTime(2027, 4, 12, 10), false),
    ('sonbahar_aksam', DateTime(2027, 10, 3, 18, 40), false),
    ('yaz_yatay', DateTime(2027, 7, 3, 11), true),
    ('kis_gece_yatay', DateTime(2026, 12, 9, 22, 10), true),
    ('dunya_yaz', DateTime(2027, 7, 3, 11), null),
    ('dunya_kis', DateTime(2026, 12, 9, 17, 30), null),
  ]) {
    testWidgets('garden renders and opens gifts ($name)', (tester) async {
      // wide == null: bütün dünya tek ekranda (genel bakış önizlemesi).
      tester.view.physicalSize = switch (wide) {
        true => const Size(2796, 1290),
        false => const Size(1290, 2796),
        null => const Size(960, 1264),
      };
      tester.view.devicePixelRatio = wide == null ? 1 : 3;
      tester.view.padding = wide == false
          ? const FakeViewPadding(top: 177)
          : FakeViewPadding.zero;
      addTearDown(tester.view.reset);
      final opened = <String>[];
      final gifts = [
        for (final g in kGardenGifts)
          GardenGift(
              id: g.id,
              title: g.title,
              date: g.date,
              plant: g.plant,
              open: (_) async => opened.add(g.id)),
      ];
      final key = GlobalKey();
      await tester.pumpWidget(MaterialApp(
          home: RepaintBoundary(
              key: key,
              child: GardenScreen(
                  clock: () => at, gifts: gifts, random: Random(7)))));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);

      if (wide == null) {
        // İki parmakla uzaklaştır: bütün dünya görünür.
        final c = tester.getCenter(find.byType(GardenScreen));
        final a =
            await tester.startGesture(c - const Offset(200, 0), pointer: 1);
        final b =
            await tester.startGesture(c + const Offset(200, 0), pointer: 2);
        await tester.pump();
        for (var k = 1; k <= 10; k++) {
          await a.moveTo(c - Offset(200 - k * 15.0, 0));
          await b.moveTo(c + Offset(200 - k * 15.0, 0));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await a.up();
        await b.up();
        for (var k = 0; k < 20; k++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(tester.takeException(), isNull);
      }

      if (_preview.isNotEmpty) {
        await tester.runAsync(() async {
          final b =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          final img = await b.toImage(pixelRatio: 1.2);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          await File('$_preview/$name.png')
              .writeAsBytes(png!.buffer.asUint8List());
          img.dispose();
        });
      }

      // Bitkiye dokun (tabelanın önünde kedi oturuyor olabilir; bitki
      // kedinin üstünde kalır).
      final plaque = tester.getRect(find.bySemanticsLabel('BUKET hediyesi'));
      await tester.tapAt(plaque.center - Offset(0, plaque.height * 2.5));
      await tester.pump(const Duration(milliseconds: 50));
      expect(opened, ['buket']);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
