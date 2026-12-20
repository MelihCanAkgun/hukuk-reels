import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_gifts.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_level_chip.dart';
import 'package:hukuk_reels/features/garden/garden_screen.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

/// `--dart-define=PREVIEW=1` veya `--dart-define=GARDEN_PREVIEW=/klasör`
/// verilirse sahnelerin PNG'leri önizleme klasörüne yazılır.
const _previewFlag = String.fromEnvironment('PREVIEW');
const _previewDirArg = String.fromEnvironment('GARDEN_PREVIEW');
const _defaultPreviewDir = 'build/previews/garden';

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
      ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
    ]) {
      await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
    }
  });

  // Döndürülmüş köy eşyaları gerçek ekranda doğru yere oturur, çökme olmaz.
  for (final (name, at) in [
    ('donuk_yaz', DateTime(2027, 7, 3, 11)),
    ('donuk_kis_gece', DateTime(2026, 12, 9, 21)),
  ]) {
    testWidgets('rotated items render in the world ($name)', (tester) async {
      final gifts = [
        for (final g in kGardenGifts)
          GardenGift(
              id: g.id,
              title: g.title,
              date: g.date,
              plant: g.plant,
              open: (_) async {}),
      ];
      final layout = GardenLayout(gifts.length);
      tester.view.physicalSize = Size(layout.w * 3.0, layout.h * 3.0);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final sync = _TestSync();
      var t = 1000;
      for (final (uid, dir) in const [
        ('plaza-bench-nw', 1),
        ('plaza-bench-ne', 3),
        ('plaza-bench-sw', 2),
        ('cat-house', 1),
        ('barrow', 1),
        ('front-fence-r', 1),
      ]) {
        final it = layout.items.firstWhere((i) => i.uid == uid);
        await sync.save(GardenMove(uid, it.x, it.y, t++, dir: dir));
      }
      final key = GlobalKey();
      await tester.pumpWidget(MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: GardenScreen(
              clock: () => at, gifts: gifts, random: Random(7), sync: sync),
        ),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 600)));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
      final c = tester.getCenter(find.byType(GardenScreen));
      final a = await tester.startGesture(c - const Offset(220, 0), pointer: 1);
      final b = await tester.startGesture(c + const Offset(220, 0), pointer: 2);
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
      if (_previewDir.isNotEmpty) {
        await tester.runAsync(() async {
          await Directory(_previewDir).create(recursive: true);
          final rb =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          final img = await rb.toImage(pixelRatio: 1.0);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          await File('$_previewDir/$name.png')
              .writeAsBytes(png!.buffer.asUint8List());
          img.dispose();
        });
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  }

  // Yatay telefonda yükseltme paneli ve bahçe seviyesi paneli.
  testWidgets('landscape upgrades panel and level sheet', (tester) async {
    final gifts = [
      for (final g in kGardenGifts)
        GardenGift(
            id: g.id,
            title: g.title,
            date: g.date,
            plant: g.plant,
            open: (_) async {}),
    ];
    tester.view.physicalSize = const Size(2532, 1170);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      home: RepaintBoundary(
        key: key,
        child: GardenScreen(
            clock: () => DateTime(2027, 7, 3, 11),
            gifts: gifts,
            random: Random(7),
            sync: _TestSync()),
      ),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump(const Duration(seconds: 2));
    Future<void> shot(String name) async {
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      if (_previewDir.isEmpty) return;
      await tester.runAsync(() async {
        await Directory(_previewDir).create(recursive: true);
        final rb =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await rb.toImage(pixelRatio: 1.0);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        await File('$_previewDir/$name.png')
            .writeAsBytes(png!.buffer.asUint8List());
        img.dispose();
      });
    }

    await tester.tap(find.byIcon(Icons.construction_rounded));
    await shot('panel_yukseltme');
    await tester.tap(find.byType(GardenLevelChip));
    await shot('panel_seviye');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
