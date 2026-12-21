import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/garden/garden_progress_api.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/shop/shop_catalog.dart';
import 'package:hukuk_reels/features/shop/shop_categories.dart';
import 'package:hukuk_reels/features/shop/shop_screen.dart';
import 'package:hukuk_reels/features/shop/kind_sprite.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Her ürün tek bir rafta', () {
    final shelves = [
      for (final s in ShopShelf.values)
        shelfItems(kShopItems, s, ShopSort.newest)
    ];
    expect(
        shelfItems(kShopItems, ShopShelf.farm, ShopSort.newest)
            .map((i) => i.kind),
        unorderedEquals([...kFarmBuildings, 'barn']));
    // Okunur sıra: tarla, ambar, hayvanlar, meyveler, atölyeler.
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
          'windmill',
        ]);
    expect(shelves.every((s) => s.isNotEmpty), isTrue);
    expect(shelves.expand((s) => s), unorderedEquals(kShopItems));
    expect(shelfItems(kShopItems, null, ShopSort.newest).first.isNew, isTrue);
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
    expect(find.byKey(const ValueKey('tallGrass')), findsOneWidget);
    await t.tap(find.text('Çit & Çalı'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('tallGrass')), findsNothing);
    expect(find.text('Çantada 1'), findsOneWidget);
    expect(find.text('Bahçede 1'), findsOneWidget);
    await t.tap(find.text('Fiyat ↑'));
    await t.pumpAndSettle();
    expect(find.text('Fiyat ↓'), findsOneWidget);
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
    expect(find.text('Toplam 120 altın · anında'), findsOneWidget);
    await t.tap(find.text('5'));
    await t.pump();
    expect(find.text('Toplam 1.800 altın · 20 sa'), findsOneWidget);
    expect(find.text('Saatte 6 altın · Depo 48 altın'), findsOneWidget);
    expect(find.text('×5'), findsNothing);
    await t.tap(find.byTooltip('Sağa döndür'));
    await t.pump();
    final sprite = t.widget<KindSprite>(find.byType(KindSprite));
    expect(sprite.level, 5);
    expect(sprite.dir, 1);
  });
  testWidgets('Adet toplamı ve yetersiz altın', (t) async {
    await open(t, const ShopScreen());
    await t.tap(find.byKey(const ValueKey('picketFence#0')));
    await t.pumpAndSettle();
    for (final n in [5, 10, 1]) {
      await t.tap(find.text('×$n'));
      await t.pump();
      expect(find.text('Sv 1 · Satın al · ${12 * n}').hitTestable(),
          findsOneWidget);
      expect(
          find.text('55 altın eksik'), n == 10 ? findsOneWidget : findsNothing);
    }
  });
}
