import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_progress_api.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';
import 'package:hukuk_reels/features/shop/wallet_store.dart';
import 'package:hukuk_reels/features/garden/garden_edit.dart';
import 'package:hukuk_reels/features/garden/garden_lands.dart';
import 'package:hukuk_reels/features/garden/garden_land_sheet.dart';
import 'package:hukuk_reels/features/garden/garden_land_store.dart';
import 'package:hukuk_reels/features/guide/guides.dart';
import 'package:hukuk_reels/features/guide/kind_info.dart';
import 'package:hukuk_reels/features/garden/garden_gifts.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_screen.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

import 'gold_finder.dart';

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

  test('Kilit, ortak sınır ve dünyanın doğu ucu', () {
    final l = GardenLayout(6);
    expect(l.w, 784);
    expect(l.wander.any((p) => p.x > kLandBaseW + kLandColW), isTrue);
    expect(l.birdSpots.any((p) => p.x > kLandBaseW + kLandColW), isTrue);
    final item = l.items.firstWhere((i) => i.kind == 'bench');
    bool fits(int x, Set<String> owned) =>
        canPlaceGardenItem(item, x, 80, l.village, l.items, owned: owned);
    expect(fits(544, {}), isFalse);
    expect(fits(544, {'meadow'}), isTrue);
    expect(fits(622, {'meadow'}), isFalse);
    expect(fits(622, {'meadow', 'sunny'}), isTrue);
    expect(fits(760, {'meadow', 'sunny'}), isTrue);
    expect(fits(784, {'meadow', 'sunny'}), isFalse);
    final edit = GardenEditController()..owned = {'meadow'};
    final lead = item.moved(544, 80);
    edit.startDrag(lead, const Offset(544, 80), l.village, [],
        followers: [const GardenItem('b', 'bench', 650, 80)]);
    expect(edit.ghostValid, isFalse);
  });
  test('Ari altı araziyi anlatıyor', () {
    for (final id in ['lands', 'lands_bought']) {
      expect(guideById(id), isNotNull);
    }
    for (final land in kGardenLands) {
      expect(landInfo(land).pages.first.text, land.blurb);
    }
    expect(landBadge(kGardenLandById['fertile'], 'cropPlot'), 'Ova +%20');
  });
  for (final size in [const Size(320, 568), const Size(568, 200)]) {
    testWidgets('Satın alma sayfası $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
          home: Builder(
              builder: (ctx) => Scaffold(
                  body: TextButton(
                      onPressed: () =>
                          showLandSheet(ctx, kGardenLands.last, () {}),
                      child: const Text('Aç'))))));
      await tester.tap(find.text('Aç'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      expect(find.textContaining('Önce Dere Kenarı'), findsOneWidget);
      expect(
          tester
              .widget<FilledButton>(
                  find.widgetWithText(FilledButton, 'Satın al'))
              .onPressed,
          isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
  testWidgets('İlk dokunuş onay ister, ortak satın alırsa düğme kapanır',
      (tester) async {
    final inventory = ValueNotifier<List<InventoryItem>>([
      const InventoryItem(
          id: 1,
          kind: 'bench',
          variant: 0,
          price: 100,
          boughtBy: 1,
          at: 1,
          placedUid: 'bench')
    ]);
    final progress = GardenProgressStore.instance..start(inventory: inventory);
    final wallet = WalletStore.instance;
    final oldGold = wallet.gold.value;
    wallet.noteServerGold({'gold': 400});
    addTearDown(() {
      inventory.value = [];
      progress.stop();
      inventory.dispose();
      wallet.noteServerGold({'gold': oldGold});
      LandStore.instance.debugSet({});
    });
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (ctx) => Scaffold(
                body: TextButton(
                    onPressed: () => showLandSheet(
                        ctx, kGardenLands.first, () => fail('Onaysız alım')),
                    child: const Text('Aç'))))));
    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Satın al'));
    await tester.pump();
    expect(findGold('400 altına onayla'), findsOneWidget);
    expect(wallet.gold.value, 400);
    LandStore.instance.debugSet({'meadow'});
    await tester.pump();
    expect(find.text('Bu arazi zaten sizin.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });
  const preview = bool.fromEnvironment('LAND_PREVIEW');
  for (final (name, month) in [
    ('ilkbahar', 4),
    if (preview) ...[('yaz', 7), ('sonbahar', 10), ('kis', 12)]
  ]) {
    testWidgets('Tabela dokunuşu ve sahiplik $name', (tester) async {
      final at = DateTime(2027, month, 12, 11);
      final lands = LandStore.instance;
      addTearDown(() => lands.debugSet({}));
      final sampleLayout = GardenLayout(kGardenGifts.length);
      tester.view.physicalSize =
          Size(sampleLayout.w * 3.0, sampleLayout.h * 3.0);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(MaterialApp(
          home: RepaintBoundary(
              key: key,
              child: GardenScreen(
                  clock: () => at,
                  gifts: kGardenGifts,
                  random: Random(7),
                  sync: _TestSync()))));
      Future<void> bake() async {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 400)));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(seconds: 3));
      }

      await bake();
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

      Future<void> save(String state) async {
        if (!preview) return;
        await tester.runAsync(() async {
          final dir =
              await Directory('build/previews/lands').create(recursive: true);
          final b =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          final img = await b.toImage();
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          await File('${dir.path}/${state}_$name.png')
              .writeAsBytes(png!.buffer.asUint8List());
          img.dispose();
        });
      }

      await save('kilitli');
      final land = kGardenLands.first;
      final point = sampleLayout.signRect(land).center * 3;
      await tester.tapAt(point);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(land.label), findsOneWidget);
      await tester.tap(find.byTooltip('Kapat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      lands.debugSet({for (final l in kGardenLands) l.id});
      await bake();
      await save('acik');
      await tester.tapAt(point);
      await tester.pump();
      expect(find.text(land.label), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  }
}
