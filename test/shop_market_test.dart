import 'dart:io';
import 'dart:ui' as ui;

import 'package:hukuk_reels/features/farm/farm_icon.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/farm/farm_settings.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/garden/garden_wood.dart';
import 'package:hukuk_reels/features/garden/garden_progress_api.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/shop/shop_catalog.dart';
import 'package:hukuk_reels/features/shop/shop_categories.dart';
import 'package:hukuk_reels/features/shop/shop_screen.dart';
import 'package:hukuk_reels/features/shop/kind_sprite.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gold_finder.dart';
import 'preview_sheet.dart';

void main() {
  // Önizlemede resimler en başta, gerçek zamanda pişer (önbellek ortak).
  if (previewEnabled) {
    testWidgets('resimler pişer', (t) async {
      late BuildContext c;
      await t.pumpWidget(Builder(builder: (x) {
        c = x;
        return const SizedBox();
      }));
      await t.runAsync(() async {
        for (final w in <Widget>[
          const FarmUiIcon('lock').build(c),
          for (final i in kShopItems)
            KindSprite(i.kind, variant: i.variant ?? 0).build(c),
        ]) {
          await (w as FutureBuilder<ui.Image>).future;
        }
      });
    });
  }
  test('Her ürün tek bir rafta', () {
    final shelves = [
      for (final s in ShopShelf.values)
        shelfItems(kShopItems, s, ShopSort.newest)
    ];
    expect(
        shelfItems(kShopItems, ShopShelf.farm, ShopSort.newest)
            .map((i) => i.kind),
        unorderedEquals([...kFarmBuildings, 'barn']));
    // Okunur sıra: tarla ve ambar, hayvanlar, meyveler, atölyeler.
    expect(
        shelfItems(kShopItems, ShopShelf.farm, ShopSort.ascending)
            .map((i) => i.kind),
        [
          'cropPlot',
          'barn',
          'chickenCoop',
          'cowShed',
          'sheepPen',
          'berryBush',
          'appleTree',
          'feedMill',
          'firePit',
          'jamPot',
          'stoneOven',
          'dairy',
          'loom',
          'pastryTable',
          'windmill',
        ]);
    expect(shelves.every((s) => s.isNotEmpty), isTrue);
    expect(shelves.expand((s) => s), unorderedEquals(kShopItems));
    expect(shelfItems(kShopItems, null, ShopSort.newest).first.isNew, isTrue);
  });

  test('Bölümler: her ürün bir bölümde, kısa amacı var, sıralama içeride', () {
    final all = shopSections(kShopItems, null, ShopSort.descending);
    expect(all.expand((s) => s.items), unorderedEquals(kShopItems));
    for (final s in all) {
      expect(s.items, isNotEmpty);
      final prices = [for (final i in s.items) i.price];
      expect(prices, [...prices]..sort((a, b) => b - a), reason: s.group.label);
      for (final i in s.items) {
        expect(groupOf(i), s.group);
        final p = kindPurpose(i.kind);
        expect(p.length, inInclusiveRange(5, kPurposeMax),
            reason: '${i.kind} $p');
        expect(p, isNot('Bahçeye süs'), reason: i.kind);
      }
    }
    expect([
      for (final s in shopSections(kShopItems, ShopShelf.farm, ShopSort.newest))
        s.group.label
    ], [
      'Tarla ve ambar',
      'Hayvanlar',
      'Meyveler',
      'Atölyeler'
    ]);
    expect([
      for (final s in shopSections(
          kShopItems, ShopShelf.seasonal, ShopSort.newest,
          season: 2))
        s.group
    ], [
      ShopGroup.autumn,
      ShopGroup.winter,
      ShopGroup.spring,
      ShopGroup.summer
    ]);
  });
  test('İşe yarayan ile süs ayrılır', () {
    for (final k in [
      'well', 'scarecrow', 'toolShed', 'apiary', 'barn', //
      'cropPlot', 'pastryTable', 'cherry', 'fruitTree'
    ]) {
      expect(isUseful(k), isTrue, reason: k);
    }
    for (final k in ['gnome', 'fountain', 'haystack', 'oak', 'bench']) {
      expect(isUseful(k), isFalse, reason: k);
    }
  });
  test('Mevsim ayarı satışı ve görünüşü belirler', () {
    final farm = FarmStore.instance;
    addTearDown(() => farm.debugSet(const FarmState()));
    final snowman = kShopItems.firstWhere((i) => i.kind == 'snowman');
    final july = DateTime(2026, 7, 1);
    expect(onSale(snowman, july), isFalse);
    farm.debugSet(const FarmState(
        loaded: true, settings: FarmSettings(season: GardenSeason.winter)));
    expect(onSale(snowman, july), isTrue);
    expect(shopTime(july).season, GardenSeason.winter);
  });

  Future<void> open(WidgetTester t, Widget body) async {
    SharedPreferences.setMockInitialValues({
      'wallet_v1':
          '{"gold":65,"inventory":[{"id":3,"kind":"barn","variant":0},{"id":4,"kind":"cropPlot","variant":0,"placed_uid":"shop-4"},{"id":5,"kind":"cropPlot","variant":0},{"id":1,"kind":"picketFence","variant":0},{"id":2,"kind":"picketFence","variant":0,"placed_uid":"shop-2"}]}'
    });
    await t.binding.setSurfaceSize(const Size(640, 320));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(MaterialApp(home: Scaffold(body: body)));
    await t.pumpAndSettle();
  }

  testWidgets('Raf, stok, sıralama ve altın bilgisi', (t) async {
    await open(t, const ShopScreen());
    expect(find.byKey(const ValueKey('cropPlot')), findsOneWidget);
    expect(find.textContaining('Tarla ve ambar', findRichText: true),
        findsOneWidget);
    await t.tap(find.text('Çitler'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('cropPlot')), findsNothing);
    expect(find.text('Çantada 1'), findsOneWidget);
    expect(find.text('Bahçede 1'), findsOneWidget);
    await t.tap(find.text('Fiyat ↑'));
    await t.pumpAndSettle();
    expect(find.text('Fiyat ↓'), findsOneWidget);
    await t.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await t.pumpAndSettle();
    expect(find.textContaining('215 eksik'), findsOneWidget);
    await t.tap(find.text('?'));
    await t.pumpAndSettle();
    expect(find.textContaining('Bal ve meyve'), findsOneWidget);
  });
  testWidgets('Çiftlik kilidi ve çanta dahil sınırlar', (t) async {
    Widget item(String kind) => ShopDetail(
        key: ValueKey(kind),
        item: kShopItems.firstWhere((i) => i.kind == kind));
    await open(t, item('chickenCoop'));
    expect(find.text('Bahçe Sv 2'), findsOneWidget);
    expect(find.textContaining('Satın al'), findsNothing);
    final farm = FarmStore.instance;
    final progress = GardenProgressStore.instance;
    final previous = farm.state.value;
    progress.start(inventory: ValueNotifier<List<InventoryItem>>([]));
    addTearDown(() {
      farm.debugSet(previous);
      progress.stop();
    });
    farm.debugSet(const FarmState(loaded: true, xp: 35));
    await t.pumpAndSettle();
    expect(find.text('Bahçe Sv 2'), findsNothing);
    expect(find.textContaining('Satın al'), findsOneWidget);
    farm.debugSet(previous);
    await open(t, item('barn'));
    expect(find.text('En çok 1'), findsOneWidget);
    await open(t, item('cropPlot'));
    expect(find.textContaining('Ekin ek'), findsOneWidget);
    expect(find.text('×${farmKindLimit(kCropPlot, 1) - 2}'), findsOneWidget);
    expect(find.text('×5'), findsNothing);
  });
  testWidgets('Seviye, süre, depo ve yön önizlemesi', (t) async {
    await open(
        t, ShopDetail(item: kShopItems.firstWhere((i) => i.kind == 'apiary')));
    expect(findGold('Toplam 120 altın · anında'), findsOneWidget);
    await t.tap(find.text('5'));
    await t.pump();
    expect(findGold('Toplam 1.800 altın · 20 sa'), findsOneWidget);
    expect(findGold('Saatte 6 altın · Depo 48 altın'), findsOneWidget);
    expect(find.text('×5'), findsNothing);
    await t.tap(find.byTooltip('Sağa döndür'));
    await t.pump();
    final sprite = t.widget<KindSprite>(find.byType(KindSprite));
    expect(sprite.level, 5);
    expect(sprite.dir, 1);
  });
  testWidgets('Adet toplamı ve yetersiz altın', (t) async {
    await open(t, const ShopScreen());
    await t.tap(find.text('Çitler'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('picketFence#0')));
    await t.pumpAndSettle();
    for (final n in [5, 10, 1]) {
      await t.tap(find.text('×$n'));
      await t.pump();
      expect(find.text('Sv 1 · Satın al · ${12 * n}').hitTestable(),
          findsOneWidget);
      expect(
          findGold('55 altın eksik'), n == 10 ? findsOneWidget : findsNothing);
    }
  });

  test('marangoz yapıları pazarda satılmaz', () {
    for (final i in kShopItems) {
      expect(kWoodKinds, isNot(contains(i.kind)));
    }
  });

  for (final (name, size, shelf) in const [
    ('telefon', Size(390, 844), null),
    ('telefon_ciftlik', Size(390, 844), 'Çiftlik'),
    ('telefon_doga', Size(390, 844), 'Doğa'),
    ('dar', Size(320, 568), null),
    ('yatay', Size(844, 390), null),
    ('ipad', Size(1180, 820), 'Süsler'),
    ('ipad_dik', Size(820, 1180), 'Mevsimlik'),
  ]) {
    testWidgets('pazar $name taşmaz', (t) async {
      if (previewEnabled) await t.runAsync(_loadFonts);
      SharedPreferences.setMockInitialValues({
        'wallet_v1':
            '{"gold":165,"inventory":[{"id":3,"kind":"barn","variant":0},{"id":4,"kind":"cropPlot","variant":0,"placed_uid":"shop-4"},{"id":5,"kind":"cropPlot","variant":0},{"id":2,"kind":"bench","variant":0,"placed_uid":"shop-2"}]}'
      });
      await t.binding.setSurfaceSize(size);
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(const RepaintBoundary(
          child: MaterialApp(
              debugShowCheckedModeBanner: false, home: ShopScreen())));
      await t.pumpAndSettle();
      if (shelf != null) {
        final wide = size.width >= 600;
        if (!wide) {
          await t.dragUntilVisible(find.text(shelf),
              find.byType(ListView).first, const Offset(-80, 0));
          await t.pumpAndSettle();
        }
        await t.tap(find.text(shelf));
        await t.pumpAndSettle();
      }
      expect(t.takeException(), isNull);
      if (!previewEnabled) return;
      for (var i = 0; i < 12; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)));
        await t.pump();
      }
      final box = t.renderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary).first);
      await t.runAsync(() async {
        final img = await box.toImage(pixelRatio: 1.5);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File('build/previews/pazar/$name.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(data!.buffer.asUint8List());
      });
    });
  }
}

Future<void> _loadFonts() async {
  Future<void> load(String family, File file) async => (FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(await file.readAsBytes()))))
      .load();
  await load('PixelifySans', File('assets/fonts/PixelifySans.ttf'));
  await load('Inter', File('assets/fonts/Inter.ttf'));
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++, dir = dir.parent) {
    final f = File('${dir.path}/cache/artifacts/material_fonts/'
        'MaterialIcons-Regular.otf');
    if (f.existsSync()) return load('MaterialIcons', f);
  }
}
