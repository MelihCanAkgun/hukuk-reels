import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_cat.dart';
import 'package:hukuk_reels/features/garden/garden_gifts.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_screen.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

/// `--dart-define=PREVIEW=1` veya `--dart-define=GARDEN_PREVIEW=/klasör`
/// verilirse sahnelerin PNG'leri önizleme klasörüne yazılır.
const _previewFlag = String.fromEnvironment('PREVIEW');
const _previewDirArg = String.fromEnvironment('GARDEN_PREVIEW');
const _defaultPreviewDir =
    '/private/tmp/claude-501/s/303793203869/scratchpad/agents/v2/preview/engine';

String get _previewDir => _previewDirArg.isNotEmpty
    ? _previewDirArg
    : (_previewFlag == '1' || _previewFlag == 'true' ? _defaultPreviewDir : '');

class _TestSync implements GardenSyncApi {
  final _moves = <String, GardenMove>{};
  final _changes = ChangeNotifier();

  @override
  Map<String, GardenMove> get moves => Map.unmodifiable(_moves);

  @override
  Listenable get changes => _changes;

  @override
  Future<bool> refresh() async => false;

  @override
  Future<void> save(GardenMove move) async {
    _moves[move.uid] = move;
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    _changes.notifyListeners();
  }

  @override
  void startPolling() {}

  @override
  void stopPolling() {}

  @override
  Future<void> resetAll() async {
    _moves.clear();
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    _changes.notifyListeners();
  }
}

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

  test('layout builds data-driven village, applies moves and derives spots',
      () {
    final base = GardenLayout(2);
    expect(base.w, 784);
    expect(base.village.w, 464);
    expect(base.h, base.ground + base.village.h);
    expect(base.beds.length, greaterThanOrEqualTo(6));
    expect(base.wander, isNotEmpty);
    expect(base.birdSpots, isNotEmpty);
    expect(base.waterEmitters, contains(base.pond));

    // Daha çok hediyede yatak sayısı 3'ün katına yuvarlanır.
    final big = GardenLayout(7);
    expect(big.beds.length, greaterThanOrEqualTo(9));

    // applyMoves eşya konumunu günceller.
    final target = base.items.firstWhere((it) => it.spec.movable);
    final moved = base.withMoves({
      target.uid: GardenMove(target.uid, target.x + 12, target.y + 8, 1000),
    });
    final updated = moved.itemByUid(target.uid)!;
    expect(updated.x, target.x + 12);
    expect(updated.y, target.y + 8);
  });

  test('cat wanders, naps, hides in its house, hops aside and answers taps',
      () {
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
      cat.pose;
    }
    expect(seen, containsAll([CatState.walk, CatState.sit, CatState.sleep]));
    expect(poses.any((p) => p.name.startsWith('up')), isTrue);
    expect(poses.any((p) => p.name.startsWith('down')), isTrue);
    expect(poses.any((p) => p.name.startsWith('walk')), isTrue);
    if (layout.catHouse != null) {
      expect(seen, contains(CatState.inside));
      while (cat.state != CatState.inside) {
        cat.update(1 / 30, cozy: true);
      }
      expect(cat.visible, isFalse);
      expect(cat.knock(), isTrue);
      expect(cat.state, CatState.stretch);
      expect(cat.visible, isTrue);
    }
    cat.update(2, cozy: false);
    cat.tap();
    expect(
      cat.state == CatState.meow ||
          cat.state == CatState.stretch ||
          cat.state == CatState.roll,
      isTrue,
    );
    expect(cat.hits(cat.x, cat.y - 4), isTrue);

    // Üstüne eşya bırakılınca kedi kenara zıplar.
    final beforeX = cat.x, beforeY = cat.y;
    final dropped = Rectangle<int>(
      beforeX.round() - 6,
      beforeY.round() - 4,
      12,
      8,
    );
    expect(cat.hopAside(dropped), isTrue);
    cat.update(0.15, cozy: false);
    expect(cat.hopOffset, greaterThan(0));
    cat.update(0.25, cozy: false);
    expect(cat.hopOffset, 0);
    expect((cat.x - beforeX).abs() + (cat.y - beforeY).abs(), greaterThan(2));
  });

  for (final (name, at, wide) in [
    ('kis_gece', DateTime(2026, 12, 9, 22, 10), false),
    ('kis_gunduz', DateTime(2026, 12, 9, 13), false),
    ('ilkbahar', DateTime(2027, 4, 12, 10), false),
    ('sonbahar_aksam', DateTime(2027, 10, 3, 18, 40), false),
    ('yaz_yatay', DateTime(2027, 7, 3, 11), true),
    ('ilkbahar_yagmur', DateTime(2027, 4, 10, 12, 45), false),
    ('ilkbahar_gokkusagi', DateTime(2027, 4, 10, 13, 35), false),
    ('sonbahar_yagmur', DateTime(2027, 10, 4, 10), false),
    ('kis_tipi', DateTime(2026, 12, 10, 15, 55), false),
    ('yaz_golet', DateTime(2027, 7, 3, 18), false),
    ('kis_gece_yatay', DateTime(2026, 12, 9, 22, 10), true),
    ('dunya_yaz', DateTime(2027, 7, 3, 11), null),
    ('dunya_kis', DateTime(2026, 12, 9, 17, 30), null),
    ('dunya_ilkbahar', DateTime(2027, 4, 12, 10), null),
    ('dunya_sonbahar', DateTime(2027, 10, 3, 16), null),
  ]) {
    testWidgets('garden renders and opens gifts ($name)', (tester) async {
      final opened = <String>[];
      final gifts = [
        for (final g in kGardenGifts)
          GardenGift(
            id: g.id,
            title: g.title,
            date: g.date,
            plant: g.plant,
            open: (_) async => opened.add(g.id),
          ),
      ];
      final sampleLayout = GardenLayout(gifts.length);
      if (wide == null) {
        // ignore: avoid_print
        print(
          '[$name] world size: ${sampleLayout.w}x${sampleLayout.h} '
          '(village: ${sampleLayout.village.w}x${sampleLayout.village.h}, '
          'items: ${sampleLayout.items.length})',
        );
      }

      // wide == null: bütün dünya tek ekranda (genel bakış önizlemesi).
      tester.view.physicalSize = switch (wide) {
        true => const Size(2796, 1290),
        false => const Size(1290, 2796),
        null => Size(sampleLayout.w * 3.0, sampleLayout.h * 3.0),
      };
      tester.view.devicePixelRatio = wide == null ? 1 : 3;
      tester.view.padding = wide == false
          ? const FakeViewPadding(top: 177)
          : FakeViewPadding.zero;
      addTearDown(tester.view.reset);

      final sync = _TestSync();
      final key = GlobalKey();
      await tester.pumpWidget(MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: GardenScreen(
            clock: () => at,
            gifts: gifts,
            random: Random(7),
            sync: sync,
          ),
        ),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);

      if (wide == null) {
        // İki parmakla uzaklaştır: bütün dünya görünür.
        final c = tester.getCenter(find.byType(GardenScreen));
        final a =
            await tester.startGesture(c - const Offset(220, 0), pointer: 1);
        final b =
            await tester.startGesture(c + const Offset(220, 0), pointer: 2);
        await tester.pump();
        for (var k = 1; k <= 12; k++) {
          await a.moveTo(c - Offset(220 - k * 16.0, 0));
          await b.moveTo(c + Offset(220 - k * 16.0, 0));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await a.up();
        await b.up();
        for (var k = 0; k < 20; k++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(tester.takeException(), isNull);
      }

      final previewDir = _previewDir;
      if (previewDir.isNotEmpty) {
        await tester.runAsync(() async {
          await Directory(previewDir).create(recursive: true);
          final b =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          final img = await b.toImage(pixelRatio: wide == null ? 1.0 : 1.2);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          await File('$previewDir/$name.png')
              .writeAsBytes(png!.buffer.asUint8List());
          img.dispose();
        });
      }

      // Bitkiye dokun: hediye açılır.
      final plaque = tester.getRect(find.bySemanticsLabel('BUKET hediyesi'));
      await tester.tapAt(plaque.center - Offset(0, plaque.height * 2.5));
      await tester.pump(const Duration(milliseconds: 50));
      expect(opened, ['buket']);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  }
}
