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
    final layout = GardenLayout(129, 280, 18, 2);
    final cat = GardenCat(layout, rng: Random(3));
    final seen = <CatState>{};
    for (var i = 0; i < 30 * 600; i++) {
      cat.update(1 / 30, cozy: true);
      seen.add(cat.state);
      expect(cat.x, inInclusiveRange(0, layout.w));
      expect(cat.y, inInclusiveRange(0, layout.h));
      cat.pose; // her durumda bir kare olmalı
    }
    expect(seen, containsAll([CatState.walk, CatState.sit, CatState.sleep]));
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

  for (final (name, at) in [
    ('kis_gece', DateTime(2026, 12, 9, 22, 10)),
    ('kis_gunduz', DateTime(2026, 12, 9, 13)),
    ('ilkbahar', DateTime(2027, 4, 12, 10)),
    ('sonbahar_aksam', DateTime(2027, 10, 3, 18, 40)),
  ]) {
    testWidgets('garden renders and opens gifts ($name)', (tester) async {
      tester.view.physicalSize = const Size(1290, 2796);
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(top: 177);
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

      await tester.tap(find.bySemanticsLabel('BUKET hediyesi'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(opened, ['buket']);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
