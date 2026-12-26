// Sayfa mantığı: sayfa açıkken değişen durum, kapanan sayfaya geç gelen yanıt,
// sessiz kalan hatalar ve oyunla uyuşmayan anlatımlar.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/carpenter_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_building_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_settings.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/farm/farm_texts.dart';
import 'package:hukuk_reels/features/garden/garden_level_sheet.dart';
import 'package:hukuk_reels/features/garden/garden_progress.dart';
import 'package:hukuk_reels/features/garden/garden_progress_api.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/garden/garden_upgrade_groups.dart';
import 'package:hukuk_reels/features/garden/garden_upgrades_panel.dart';
import 'package:hukuk_reels/features/guide/guide_overlay.dart';
import 'package:hukuk_reels/features/guide/guide_store.dart';
import 'package:hukuk_reels/features/guide/guides.dart';
import 'package:hukuk_reels/features/guide/kind_info.dart';
import 'package:hukuk_reels/features/shop/bag_sheet.dart';
import 'package:hukuk_reels/features/shop/gold_coin.dart';
import 'package:hukuk_reels/features/shop/shop_catalog.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';
import 'package:hukuk_reels/features/shop/shop_screen.dart';
import 'package:hukuk_reels/features/shop/wallet_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gold_finder.dart';

final _farm = FarmStore.instance;
final _wallet = WalletStore.instance;
final _inventory = _wallet.inventory as ValueNotifier<List<InventoryItem>>;

InventoryItem _item(int id, String kind,
        {bool placed = false, int level = 1, int? until, int price = 100}) =>
    InventoryItem(
        id: id,
        kind: kind,
        variant: 0,
        price: price,
        boughtBy: 1,
        at: 0,
        level: level,
        upgradeUntil: until,
        placedUid: placed ? 'shop-$id' : null);

Future<BuildContext> _open(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({});
  await t.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => t.binding.setSurfaceSize(null));
  addTearDown(() {
    _farm.debugSet(const FarmState());
    _inventory.value = [];
  });
  await t.pumpWidget(const MaterialApp(home: Scaffold(body: Text('zemin'))));
  // Bahçe gibi: sayfanın altında kapanabilir bir ekran daha var.
  unawaited(Navigator.of(t.element(find.text('zemin'))).push(
      MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('bahçe')))));
  await t.pumpAndSettle();
  return t.element(find.text('bahçe'));
}

Future<void> _pump(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
}

void _sheet(BuildContext c, String kind,
        {int level = 1, bool upgrading = false}) =>
    unawaited(showFarmBuildingSheet(c,
        uid: 'shop-7',
        kind: kind,
        level: level,
        gardenLevel: 12,
        shedLevel: 0,
        near: const [],
        upgrading: upgrading));

void main() {
  testWidgets('Marangoz: sayfa kapanırken gelen yanıt bahçeyi kapatmaz',
      (t) async {
    final c = await _open(t);
    final reply = Completer<(InventoryItem?, String?)>();
    final old = carpenterCraft;
    carpenterCraft = (_) => reply.future;
    addTearDown(() => carpenterCraft = old);
    _wallet.noteServerGold({'gold': 500});
    _farm.debugSet(const FarmState(loaded: true, goods: {'wood': 99}));
    unawaited(showCarpenterSheet(c, gardenLevel: 9, owned: (_) => 0));
    await _pump(t);
    await t.tap(find.byKey(const ValueKey('craft-logBench')));
    await t.pump();
    await t.tap(find.byTooltip('Kapat'));
    await t.pump(const Duration(milliseconds: 60)); // sayfa hâlâ kayıyor
    reply.complete((_item(1, 'logBench'), null));
    await t.pumpAndSettle();
    expect(find.text('bahçe'), findsOneWidget);
  });

  testWidgets('Yükseltme sayfa açıkken biterse üretim açılır', (t) async {
    final c = await _open(t);
    final until = DateTime.now().millisecondsSinceEpoch + 400;
    _inventory.value = [
      _item(7, 'chickenCoop', placed: true, level: 2, until: until)
    ];
    _farm.debugSet(const FarmState(loaded: true, goods: {'feed': 5}));
    _sheet(c, 'chickenCoop', upgrading: true);
    await _pump(t);
    expect(find.textContaining('Yükseltme sürüyor'), findsOneWidget);
    expect(find.text('Yumurta ×2'), findsOneWidget);
    await t.runAsync(() => Future<void>.delayed(
        const Duration(milliseconds: 500))); // gerçek saat ilerler
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('Yükseltme sürüyor'), findsNothing);
    expect(find.text('Yumurta ×3'), findsOneWidget); // 2. seviye
    expect(
        t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNotNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Mevsimi olmayan meyve büyütülmeye çalışılmaz', (t) async {
    final c = await _open(t);
    _farm.debugSet(const FarmState(
        loaded: true,
        settings: FarmSettings(
            season: GardenSeason.winter, fruit: FarmFruitRule.season)));
    _sheet(c, 'appleTree');
    await _pump(t);
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    expect(find.textContaining('dinleniyor'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  for (final (kind, title) in const [
    ('chickenCoop', 'Yem ve hayvanlar'),
    ('appleTree', null),
    ('stoneOven', 'Üretim'),
  ]) {
    testWidgets('$kind sayfası kendi rehberini açar', (t) async {
      GuideOverlay.debugEnabled = true;
      GuideOverlay.debugAnimate = false;
      GuideStore.instance.resetSession();
      addTearDown(() {
        GuideOverlay.debugEnabled = null;
        GuideOverlay.debugAnimate = true;
        GuideStore.instance.resetSession();
      });
      final c = await _open(t);
      _farm.debugSet(const FarmState(loaded: true));
      _sheet(c, kind);
      await _pump(t);
      await t.pump();
      if (title == null) {
        expect(find.text('Ari The Lawyer'), findsNothing);
      } else {
        expect(find.text(title), findsOneWidget);
        await t.tap(find.text('Geç'));
      }
      await t.pump();
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Pazar: alış düşünce altın da yetmiyorsa asıl neden yazar',
      (t) async {
    await _open(t);
    await t.pumpWidget(const SizedBox()); // eski sayfalar kalksın
    final gate = kShopItems.firstWhere((i) => i.kind == 'flowers');
    _wallet.noteServerGold({'gold': 100});
    await t
        .pumpWidget(MaterialApp(home: Scaffold(body: ShopDetail(item: gate))));
    await t.tap(find.textContaining('Satın al'));
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pump();
    expect(find.textContaining('Tekrar dene'), findsOneWidget);
    _wallet.noteServerGold({'gold': 5});
    await t.pump();
    expect(find.textContaining('Tekrar dene'), findsNothing);
    expect(findGold('10 altın eksik'), findsOneWidget);
  });

  testWidgets('Pazar: ürün açıkken mevsim değişirse satış da değişir',
      (t) async {
    await _open(t);
    await t.pumpWidget(const SizedBox()); // eski sayfalar kalksın
    final sled = kShopItems.firstWhere((i) => i.kind == 'sled');
    _wallet.noteServerGold({'gold': 500});
    _farm.debugSet(const FarmState(
        loaded: true, settings: FarmSettings(season: GardenSeason.winter)));
    await t
        .pumpWidget(MaterialApp(home: Scaffold(body: ShopDetail(item: sled))));
    expect(find.textContaining('satışta'), findsNothing);
    _farm.debugSet(const FarmState(
        loaded: true, settings: FarmSettings(season: GardenSeason.summer)));
    await t.pump();
    expect(find.text('Kışın satışta'), findsOneWidget);
  });

  testWidgets('Çanta: satış olmazsa söylenir', (t) async {
    final c = await _open(t);
    _inventory.value = [_item(3, 'bench')];
    unawaited(showBag(c));
    await _pump(t);
    await t.tap(find.textContaining('Sat '));
    await _pump(t);
    await t.tap(find.text('Sat'));
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await _pump(t);
    expect(findGold('Satılamadı. Tekrar dene.'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('Panellerdeki altın tutarlarının yanında altın simgesi var',
      (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: GardenLevelSheet(
                progress: const GardenProgress(charm: 35, claimed: {2}),
                onClaim: (_) {},
                onClose: () {}))));
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('glevel-claim-3')),
            matching: find.byType(GoldCoin)),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('glevel-locked-4')),
            matching: find.byType(GoldCoin)),
        findsOneWidget);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: GardenUpgradesPanel(
                groups: groupUpgrades(const [
                  UpgradeCandidate(
                      uid: 'a',
                      kind: 'well',
                      label: 'Kuyu',
                      level: 2,
                      price: 300,
                      upgradeUntil: 3600000)
                ], gold: 100, freeBuilders: 1, now: 0),
                gold: 100,
                freeBuilders: 1,
                onRush: (_) {},
                onPick: (_) {},
                onClose: () {}))));
    expect(
        find.descendant(
            of: find.ancestor(
                of: find.textContaining('⚡'), matching: find.byType(FittedBox)),
            matching: find.byType(GoldCoin)),
        findsOneWidget);
  });

  testWidgets('Yüksek seviyede ödül listesi sonundan taşmadan açılır',
      (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: GardenLevelSheet(
                progress: GardenProgress(
                    charm: gardenThresholdOf(30),
                    claimed: {for (var i = 2; i < 30; i++) i}),
                onClaim: (_) {},
                onClose: () {}))));
    final at = t.state<ScrollableState>(find.byType(Scrollable).last).position;
    expect(at.pixels, lessThanOrEqualTo(at.maxScrollExtent));
    expect(find.byKey(const ValueKey('glevel-claim-30')).hitTestable(),
        findsOneWidget);
    expect(find.byKey(const ValueKey('glevel-done-22')).hitTestable(),
        findsOneWidget); // boşluk değil, önceki satırlar
  });

  test('Anlatımlar bugünkü oyunla uyuşur', () {
    String guide(String id) =>
        guideById(id)!.pages.map((p) => p.text).join(' ');
    // Kutucuklar yapının yanındaki baloncukta, "Ayrıntı" alttaki çubukta.
    expect(guide('quickbar'), isNot(contains('alttaki kutucuk')));
    expect(guide('quickbar'), isNot(contains('baloncuktaki "Ayrıntı"')));
    // Yatayda ve tablette raflar üstte değil solda.
    expect(guide('market'), isNot(contains('Üstteki raflar')));
    // Meyve kendiliğinden başlar; "Büyüt"e basmak gerekmez.
    for (final kind in const ['appleTree', 'berryBush']) {
      expect(kindInfo(kind).pages.first.text, isNot(contains('Büyüt')));
      expect(farmUseText(kind), isNot(contains('Bir kez büyüt')));
    }
  });
}
