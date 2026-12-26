// Bahçe ayarları, özel sipariş, tarif zinciri, el kitabı ve tüccar haberi.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_icon.dart';
import 'package:hukuk_reels/features/farm/farm_orders_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_recipe_chain.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/farm/farm_settings.dart';
import 'package:hukuk_reels/features/farm/farm_settings_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/farm/farm_visitor_sheet.dart';
import 'package:hukuk_reels/features/garden/garden_alerts.dart';
import 'package:hukuk_reels/features/garden/garden_farm_life_art.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/garden/garden_wood.dart';
import 'package:hukuk_reels/features/guide/guide_book.dart';
import 'package:hukuk_reels/features/guide/guide_overlay.dart';
import 'package:hukuk_reels/features/guide/guide_store.dart';
import 'package:hukuk_reels/features/guide/guides.dart';
import 'package:hukuk_reels/features/shop/kind_sprite.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'preview_sheet.dart';

final store = FarmStore.instance;

Future<BuildContext> setup(WidgetTester t, FarmState state,
    {Size size = const Size(375, 667), double scale = 1}) async {
  SharedPreferences.setMockInitialValues({});
  await t.binding.setSurfaceSize(size);
  addTearDown(() => t.binding.setSurfaceSize(null));
  addTearDown(() => store.debugSet(const FarmState()));
  store.debugSet(state);
  await t.pumpWidget(RepaintBoundary(
      child: MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: (c, child) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: const Scaffold(
              backgroundColor: Color(0xFF7FB069), body: SizedBox.expand()))));
  return t.element(find.byType(Scaffold));
}

List<FarmOrder> orders() => [
      FarmOrder(
          slot: 0,
          items: const {'weddingCake': 2, 'cheesecake': 1, 'butterCookie': 4},
          gold: 890,
          charm: 21,
          readyAt: 0,
          theme: kOrderThemeById['wedding']),
      const FarmOrder(
          slot: 1,
          items: {'wheat': 8, 'egg': 3},
          gold: 28,
          charm: 1,
          readyAt: 0),
      const FarmOrder(
          slot: 2,
          items: {'cheesePide': 2, 'wheat': 12, 'flour': 1, 'scarf': 10},
          gold: 750,
          charm: 20,
          readyAt: 0),
      FarmOrder(
          slot: 3,
          items: const {'breakfastPlate': 1, 'bread': 2},
          gold: 240,
          charm: 6,
          readyAt: 0,
          theme: kOrderThemeById['canteen']),
      FarmOrder(
          slot: 4,
          items: const {},
          gold: 0,
          charm: 0,
          readyAt: store.now() + 240000),
    ];

void main() {
  setUpAll(_loadFonts);
  setUp(() {
    GuideStore.instance.resetSession();
    farmPlayersLoader = () async => {
          'me': 1,
          'players': [
            {'id': 1, 'name': 'Deniz'},
            {'id': 2, 'name': 'Ada'}
          ]
        };
  });

  if (previewEnabled) {
    // İkonlar gerçek zamanda, sahte saatli testlerden önce pişer.
    testWidgets('ikonlar pişer', (t) async {
      final c = await setup(t, const FarmState());
      await t.runAsync(() async {
        for (final w in <Widget>[
          for (final g in kFarmGoods) FarmIcon(g.id).build(c),
          for (final id in const [
            'settings', 'merchant', 'guide', 'orders', 'coin', 'heart', //
            'clock', 'hammer', 'seedBag', 'chest', 'water', 'balloon',
            'barn', //
            'axe'
          ])
            FarmUiIcon(id).build(c),
          for (final kind in kFarmBuildings) KindSprite(kind).build(c),
          for (final v in kVisitors) visitorPortrait(v.id),
        ]) {
          await (w as FutureBuilder<ui.Image>).future;
        }
      });
    });
  }

  group('tarif zinciri', () {
    int none(String _) => 0;

    test('her ürünün zinciri kapanır ve sonuncu adım üründür', () {
      expect(recipeChain(kWood, 2, none), isEmpty); // tarifi yok
      for (final g in kFarmGoods) {
        if (g.id == kWood) continue;
        final steps = recipeChain(g.id, 2, none);
        expect(steps.last.recipe.output, g.id);
        final done = <String>{};
        for (final s in steps) {
          expect(done.containsAll(s.recipe.inputs.keys), isTrue, reason: g.id);
          expect(done.add(s.recipe.output), isTrue);
        }
      }
    });

    test('ortak malzemenin ihtiyacı toplanır, elde olan düşülür', () {
      final steps = recipeChain('weddingCake', 1, none);
      ChainStep of(String id) => steps.firstWhere((s) => s.recipe.output == id);
      // 2 un çilekli pastaya, 2 un son kata.
      expect(of('flour').need, 4);
      expect(of('milk').need, 4);
      expect(steps.any((s) => s.recipe.output == 'cheese'), isFalse);
      final some = recipeChain('weddingCake', 1,
          (id) => const {'butter': 2, 'flour': 1, 'berryJam': 1}[id] ?? 0);
      final ids = [for (final s in some) s.recipe.output];
      expect(ids, isNot(contains('butter')));
      expect(ids, isNot(contains('milk')));
      expect(ids, isNot(contains('raspberry')));
      expect(some.firstWhere((s) => s.recipe.output == 'flour').missing, 3);
    });

    test('ürün hazırsa yalnız kendi tarifi görünür', () {
      final steps = recipeChain('cheesePide', 2, (_) => 5);
      expect(steps.single.recipe.output, 'cheesePide');
      expect(steps.single.runs, 2);
    });
  });

  testWidgets('özel sipariş kurdelesi ve ürüne dokununca zincir', (t) async {
    final c = await setup(
        t, FarmState(loaded: true, goods: const {'egg': 9}, orders: orders()));
    unawaited(showFarmOrdersSheet(c));
    await t.pumpAndSettle();
    expect(find.text('Özel sipariş'), findsNWidgets(2));
    expect(find.text('Nikâh masası'), findsOneWidget);
    await t.tap(find.text('0/2').first);
    await t.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.textContaining('Pasta tezgâhı  henüz yok'), findsOneWidget);
    expect(find.textContaining('Yetiştir ve topla'), findsOneWidget);
    await t.tap(find.byTooltip('Kapat').last);
    await t.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('özel ve çok aşamalı sipariş rehberleri panoda sırayla gelir',
      (t) async {
    GuideOverlay.debugEnabled = true;
    GuideOverlay.debugAnimate = false;
    addTearDown(() {
      GuideOverlay.debugEnabled = null;
      GuideOverlay.debugAnimate = true;
    });
    final c = await setup(t, FarmState(loaded: true, orders: orders()));
    await GuideStore.instance.markSeen('orders');
    unawaited(showFarmOrdersSheet(c));
    await t.pumpAndSettle();
    expect(find.text('Özel siparişler'), findsOneWidget);
    await t.tap(find.text('Geç'));
    await t.pumpAndSettle();
    expect(find.text('Çok aşamalı ürünler'), findsOneWidget);
    await t.tap(find.text('Geç'));
    await t.pumpAndSettle();
    expect(await GuideStore.instance.shouldShow('chains'), isFalse);
  });

  testWidgets('ayarlar: ortaklık, son değiştiren ve seçili seçenek', (t) async {
    final semantics = t.ensureSemantics();
    final c = await setup(
        t,
        FarmState(
            loaded: true,
            settings: FarmSettings(
                season: GardenSeason.autumn,
                by: 2,
                at: store.now() - 3 * 60000)));
    unawaited(showFarmSettings(c));
    await t.pumpAndSettle();
    expect(find.text('Aşağıdaki ayarlar ikinizi de etkiler.'), findsOneWidget);
    expect(find.text('Son değiştiren: Ada, 3 dk önce'), findsOneWidget);
    // Görünüm, mevsim, hava ve sipariş zorluğu.
    expect(find.byIcon(Icons.check), findsNWidgets(4));
    // Sunucuya ulaşılamazsa eski seçim geri gelir ve nedeni söylenir.
    await t.tap(find.text('Yaz'));
    await t.pump();
    await t.pumpAndSettle();
    expect(find.text('Bağlantı yok.'), findsOneWidget);
    expect(store.state.value.settings.season, GardenSeason.autumn);
    expect(find.byIcon(Icons.check), findsNWidgets(4));
    await t.pump(const Duration(seconds: 3));
    semantics.dispose();
  });

  testWidgets('el kitabı: her rehber bir kez listede, okumak iz bırakmaz',
      (t) async {
    final ids = [for (final (_, _, ids) in kGuideChapters) ...ids];
    expect(ids, unorderedEquals([for (final g in kAllGuides) g.id]));
    GuideOverlay.debugAnimate = false;
    addTearDown(() => GuideOverlay.debugAnimate = true);
    final c = await setup(t, const FarmState(loaded: true));
    unawaited(showGuideBook(c));
    await t.pumpAndSettle();
    for (final id in ['settings', 'merchant', 'placement']) {
      final title = find.text(guideById(id)!.title);
      await t.ensureVisible(title);
      await t.pumpAndSettle();
      await t.tap(title);
      await t.pumpAndSettle();
      expect(find.text('Ari The Lawyer'), findsOneWidget);
      await t.tap(find.text('Geç'));
      await t.pumpAndSettle();
      expect(await GuideStore.instance.shouldShow(id), isTrue);
    }
    expect(GuideStore.instance.shownThisSession, 0);
  });

  test('tüccar haberi: uğrayış başına bir kez, açılışta eskisini tekrarlamaz',
      () {
    FarmState at(int trip, int from, {bool here = true}) => FarmState(
        loaded: true,
        merchant: FarmMerchant(
            trip: trip, here: here, at: from, until: from + 900000));
    String? check(GardenAlertHistory a, FarmState s, int now) =>
        a.check(s, const [], now, inGarden: false, enabled: true);
    final a = GardenAlertHistory();
    expect(check(a, at(1, 0), 500000), isNull);
    expect(check(a, at(2, 2000000, here: false), 1000000), isNull);
    expect(check(a, at(2, 2000000), 2000000), 'Tüccar geldi!');
    expect(check(a, at(2, 2000000), 2100000), isNull);
    // Uygulama açılınca yeni gelen tüccar.
    expect(check(GardenAlertHistory(), at(3, 100), 200), 'Tüccar geldi!');
  });

  final pages = <String, void Function(BuildContext)>{
    'ayarlar': showFarmSettings,
    'siparis': showFarmOrdersSheet,
    'kitap': showGuideBook,
    'zincir': (c) => showRecipeChain(c, 'weddingCake', 2),
    'zincir_kahvalti': (c) => showRecipeChain(c, 'breakfastPlate', 1),
    'ziyaretci': (c) => showVisitorCard(c, 0),
  };
  for (final (size, scale) in const [
    (Size(320, 568), 1.0),
    (Size(375, 667), 1.0),
    (Size(375, 667), 1.3),
    (Size(844, 390), 1.0),
    (Size(820, 1180), 1.0),
  ]) {
    for (final page in pages.entries) {
      testWidgets('${page.key} ${size.width.toInt()} ×$scale taşmaz',
          (t) async {
        final c = await setup(
            t,
            FarmState(
                loaded: true,
                goods: const {
                  'wheat': 14,
                  'egg': 3,
                  'bread': 2,
                  'butterCookie': 4,
                  'flour': 1,
                  'cheese': 1
                },
                capacity: 120,
                orders: orders(),
                visitors: [
                  FarmVisitor(
                      slot: 0,
                      who: 'hakim',
                      good: 'cheesecake',
                      qty: 1,
                      gold: 156,
                      charm: 5,
                      at: 1000,
                      until: store.now() + 9000000)
                ],
                settings: FarmSettings(
                    season: GardenSeason.spring,
                    by: 1,
                    at: store.now() - 7200000)),
            size: size,
            scale: scale);
        page.value(c);
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        Future<void> shot(String suffix) async {
          for (var i = 0; i < 4; i++) {
            await t.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 60)));
            await t.pump();
          }
          final box = t.renderObject<RenderRepaintBoundary>(
              find.byType(RepaintBoundary).first);
          await t.runAsync(() async {
            final img = await box.toImage(pixelRatio: 1.5);
            final data = await img.toByteData(format: ui.ImageByteFormat.png);
            File('build/previews/ayarlar/${page.key}_'
                '${size.width.toInt()}_${(scale * 10).toInt()}$suffix.png')
              ..createSync(recursive: true)
              ..writeAsBytesSync(data!.buffer.asUint8List());
          });
        }

        if (previewEnabled) {
          await shot('');
          final scroll = find.byType(SingleChildScrollView);
          final position = t
              .state<ScrollableState>(find.descendant(
                  of: scroll.first, matching: find.byType(Scrollable)))
              .position;
          if (position.maxScrollExtent > 0) {
            position.jumpTo(position.maxScrollExtent);
            await t.pump();
            await shot('_alt');
          }
        }
        expect(t.takeException(), isNull);
        await t.pump(const Duration(seconds: 5));
      });
    }
  }
}

Future<void> _loadFonts() async {
  Future<void> load(String family, File file) async => (FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(await file.readAsBytes()))))
      .load();
  await load('Alagard', File('assets/fonts/Alagard.ttf'));
  await load('Inter', File('assets/fonts/Inter.ttf'));
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++, dir = dir.parent) {
    final f = File('${dir.path}/cache/artifacts/material_fonts/'
        'MaterialIcons-Regular.otf');
    if (f.existsSync()) return load('MaterialIcons', f);
  }
}
