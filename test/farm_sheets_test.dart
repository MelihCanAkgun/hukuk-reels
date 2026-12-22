import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_building_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_icon.dart';
import 'package:hukuk_reels/features/farm/farm_orders_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/farm/farm_store_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_visitor_sheet.dart';
import 'package:hukuk_reels/features/garden/garden_wood.dart';
import 'package:hukuk_reels/features/garden/garden_farm_life_art.dart'
    show visitorPortrait;
import 'package:shared_preferences/shared_preferences.dart';

import 'preview_sheet.dart';

import 'gold_finder.dart';

final store = FarmStore.instance;
int get now => store.now();
const _min = 60000;

Future<BuildContext> setup(WidgetTester t, FarmState state,
    {Size size = const Size(375, 667),
    double scale = 1,
    bool still = false}) async {
  SharedPreferences.setMockInitialValues({});
  await t.binding.setSurfaceSize(size);
  addTearDown(() => t.binding.setSurfaceSize(null));
  addTearDown(() => store.debugSet(const FarmState()));
  store.debugSet(state);
  await t.pumpWidget(RepaintBoundary(
      child: MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: (c, child) => MediaQuery(
              data: MediaQuery.of(c).copyWith(
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: still),
              child: child!),
          home: const Scaffold(
              backgroundColor: Color(0xFF7FB069), body: SizedBox.expand()))));
  return t.element(find.byType(Scaffold));
}

/// Bildirimin zamanlayıcısı biter.
Future<void> settle(WidgetTester t) async {
  await t.pump(const Duration(seconds: 5));
  await t.pump();
}

void building(BuildContext c, String kind,
        {int level = 2, int gardenLevel = 3, bool upgrading = false}) =>
    unawaited(showFarmBuildingSheet(c,
        uid: 'a',
        kind: kind,
        level: level,
        gardenLevel: gardenLevel,
        shedLevel: 2,
        near: const ['well', 'scarecrow', 'apiary'],
        upgrading: upgrading));

FarmBatch batch(int id, String recipe, int start, int end) => FarmBatch(
    id: id,
    uid: 'a',
    recipe: recipe,
    startedAt: start,
    readyAt: end,
    yieldCount: 1);

List<FarmBatch> sampleQueue() => [
      batch(1, 'bread', now - 60 * _min, now - 30 * _min),
      batch(2, 'carrotCake', now - 30 * _min, now + 9 * _min + 500),
      batch(3, 'bread', now + 9 * _min, now + 29 * _min),
    ];

FarmVisitor visitor(
        {int qty = 2, int slot = 0, int? at, String good = 'egg'}) =>
    FarmVisitor(
        slot: slot,
        who: 'teyze',
        good: good,
        qty: qty,
        gold: 12,
        charm: 1,
        at: at ?? 1000,
        until: now + 125 * _min);

FarmBalloon balloon({int filled = 2}) => FarmBalloon(
        trip: 3,
        here: true,
        at: 1000,
        until: now + 312 * _min,
        bonusGold: 110,
        bonusCharm: 8,
        crates: [
          for (final (i, g) in const [
            ('milk', 3, 41),
            ('bread', 2, 22),
            ('appleJam', 2, 80),
            ('tomato', 8, 67),
            ('egg', 5, 27),
            ('cheese', 1, 51)
          ].indexed)
            BalloonCrate(
                i, g.$1, g.$2, g.$3, 2 + i % 3, i < filled ? 1 + i % 2 : null)
        ]);

List<FarmOrder> sampleOrders() => [
      const FarmOrder(
          slot: 0, items: {'egg': 2}, gold: 14, charm: 1, readyAt: 0),
      const FarmOrder(
          slot: 1,
          items: {'cheesePide': 2, 'wheat': 12, 'flour': 1, 'scarf': 10},
          gold: 250,
          charm: 12,
          readyAt: 0),
      FarmOrder(
          slot: 2, items: const {}, gold: 0, charm: 0, readyAt: now + 4 * _min),
      const FarmOrder(
          slot: 3,
          items: {'bread': 1, 'wheat': 3},
          gold: 20,
          charm: 1,
          readyAt: 0),
    ];

const _goods = {
  'wheat': 14,
  'carrot': 5,
  'corn': 3,
  'tomato': 9,
  'egg': 4,
  'milk': 3,
  'apple': 6,
  'wool': 2,
  'flour': 2,
  'bread': 3,
  'cheese': 1,
  'feed': 6,
};

VoidCallback? pressed(WidgetTester t, String label) => t
    .widget<ButtonStyleButton>(find
        .ancestor(
            of: find.text(label),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton))
        .first)
    .onPressed;

void main() {
  // Önizlemede ikonlar en başta, gerçek zamanda pişer (önbellek ortak).
  if (previewEnabled) {
    testWidgets('ikonlar pişer', (t) async {
      final c = await setup(t, const FarmState());
      await t.runAsync(() async {
        await _loadFonts();
        for (final w in <Widget>[
          for (final g in kFarmGoods) FarmIcon(g.id).build(c),
          for (final id in const [
            'barn', 'orders', 'clock', 'seed', 'lock', 'coin', 'heart', //
            'water', 'balloon'
          ])
            FarmUiIcon(id).build(c),
          for (final v in kVisitors) visitorPortrait(v.id),
        ]) {
          await (w as FutureBuilder<ui.Image>).future;
        }
      });
    });
  }
  testWidgets('Tarla: ekim listesi, sulama, hasat', (t) async {
    building(await setup(t, const FarmState(loaded: true)), 'cropPlot');
    await t.pumpAndSettle();
    expect(find.text('Domates ×6'), findsOneWidget);
    expect(find.text('Sv 6'), findsOneWidget);
    expect(find.text('Kulübe %8'), findsOneWidget);
    void job(bool watered, int end) =>
        store.debugSet(FarmState(loaded: true, jobs: {
          'a': FarmJob(
              uid: 'a',
              recipe: 'wheat',
              startedAt: now - 5000,
              readyAt: end,
              watered: watered,
              yieldCount: 5)
        }));
    job(false, now + 50000);
    await t.pumpAndSettle();
    expect(find.text('Sula'), findsOneWidget);
    expect(findGold('Bitir 1 altın'), findsOneWidget);
    job(true, now + 40000);
    await t.pumpAndSettle();
    expect(find.text('Sulandı ✓'), findsOneWidget);
    expect(find.text('Sula'), findsNothing);
    job(true, now - 1);
    await t.pumpAndSettle();
    expect(find.text('Hasat'), findsOneWidget);
    expect(find.textContaining('Bitir'), findsNothing);
  });

  testWidgets('Atölye: kuyruk yuvaları, toplama ve iki dokunuşla bitirme',
      (t) async {
    final c = await setup(
        t,
        FarmState(
            loaded: true,
            goods: const {'wheat': 3},
            queues: {'a': sampleQueue()}));
    building(c, 'stoneOven', level: 3);
    await t.pumpAndSettle();
    expect(find.text('hazır ✓'), findsOneWidget);
    expect(find.text('sırada'), findsOneWidget);
    expect(find.text('boş'), findsOneWidget);
    expect(find.text('Topla ×1'), findsOneWidget);
    await t.tap(findGold('Bitir 1 altın'));
    await t.pump();
    expect(findGold('Emin misin? 1 altın'), findsOneWidget);
    // Onaylanmazsa soru kendiliğinden geri alınır.
    await t.pump(const Duration(seconds: 5));
    expect(findGold('Bitir 1 altın'), findsOneWidget);
    // İş değişirse eski onay yeni işe geçmez.
    await t.tap(findGold('Bitir 1 altın'));
    await t.pump();
    store.debugSet(FarmState(loaded: true, queues: {
      'a': [batch(9, 'bread', now - 1000, now + 5 * _min)]
    }));
    await t.pump();
    expect(findGold('Emin misin? 1 altın'), findsNothing);
    expect(findGold('Bitir 1 altın'), findsOneWidget);
  });

  testWidgets('Atölye: eksik malzeme, kilit ve dolu kuyruk nedeni söylenir',
      (t) async {
    final c = await setup(
        t, const FarmState(loaded: true, goods: {'wheat': 3, 'carrot': 3}));
    building(c, 'stoneOven');
    await t.pumpAndSettle();
    await t.tap(find.text('Havuçlu kek'));
    await t.pump();
    expect(find.text('Yumurta: kümeste'), findsOneWidget);
    await settle(t);
    await t.ensureVisible(find.text('Peynirli pide'));
    await t.tap(find.text('Peynirli pide'));
    await t.pump();
    expect(find.text('Bahçe Sv 7 olunca açılır'), findsOneWidget);
    await settle(t);
    store.debugSet(FarmState(
        loaded: true, goods: const {'wheat': 9}, queues: {'a': sampleQueue()}));
    await t.pump();
    await t.ensureVisible(find.text('Ekmek'));
    await t.tap(find.text('Ekmek'));
    await t.pump();
    expect(find.text('Kuyruk dolu, önce hazırları topla'), findsOneWidget);
    await settle(t);
  });

  testWidgets('Yükseltme sürerken üretim başlamaz', (t) async {
    final c =
        await setup(t, const FarmState(loaded: true, goods: {'wheat': 9}));
    building(c, 'stoneOven', upgrading: true);
    await t.pumpAndSettle();
    expect(find.textContaining('Yükseltme sürüyor'), findsOneWidget);
    await t.tap(find.text('Ekmek'));
    await t.pump();
    expect(find.text('Yükseltme sürüyor'), findsOneWidget);
    await settle(t);
  });

  testWidgets('Hayvan: yem yoksa nereden geldiği yazar', (t) async {
    building(await setup(t, const FarmState(loaded: true)), 'chickenCoop');
    await t.pumpAndSettle();
    expect(pressed(t, 'Yem ver'), isNull);
    expect(find.text('Yem: yem değirmeninde'), findsOneWidget);
    store.debugSet(const FarmState(loaded: true, goods: {'feed': 1}));
    await t.pump();
    expect(pressed(t, 'Yem ver'), isNotNull);
  });

  testWidgets('Ambar: adet, hepsi, sipariş uyarısı ve yükseltme yolu',
      (t) async {
    var upgrades = 0;
    final c = await setup(
        t,
        const FarmState(loaded: true, goods: {
          'wheat': 4
        }, orders: [
          FarmOrder(slot: 0, items: {'wheat': 3}, gold: 5, charm: 1, readyAt: 0)
        ]));
    unawaited(showFarmStoreSheet(c, onUpgrade: () => upgrades++));
    await t.pumpAndSettle();
    expect(find.text('Dolu: 4/$kStoreBase'), findsOneWidget);
    await t.tap(find.byType(FarmIcon));
    await t.pumpAndSettle();
    expect(find.text('Siparişlerde 3 tane isteniyor'), findsOneWidget);
    await t.tap(find.byTooltip('Artır'));
    await t.pump();
    expect(findGold('Sat: 2 altın'), findsOneWidget);
    await t.tap(find.text('Hepsi'));
    await t.pump();
    expect(findGold('Sat: 4 altın'), findsOneWidget);
    // Eşi aynı anda sattıysa adet kendini düzeltir.
    store.debugSet(const FarmState(loaded: true, goods: {'wheat': 1}));
    await t.pump();
    expect(findGold('Sat: 1 altın'), findsOneWidget);
    await t.tap(find.text('Ambar kur: $kStoreBase → ${kBarnCapacity[0]}'));
    await t.pumpAndSettle();
    expect(upgrades, 1);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('Ambar: odun yer kaplamaz, satılır, marangoza götürür',
      (t) async {
    var visits = 0;
    final c = await setup(
        t, const FarmState(loaded: true, goods: {'wheat': 4, kWood: 1200}));
    unawaited(showFarmStoreSheet(c, onCarpenter: () => visits++));
    await t.pumpAndSettle();
    expect(find.text('Dolu: 4/$kStoreBase'), findsOneWidget);
    expect(find.text('1200 odun'), findsOneWidget);
    expect(find.text('Yer kaplamaz'), findsOneWidget);
    await t.tap(find.text('1200 odun'));
    await t.pumpAndSettle();
    await t.tap(find.text('Hepsi'));
    await t.pump();
    expect(find.text('999'), findsOneWidget); // tek satışın sunucu sınırı
    await t.ensureVisible(find.text('Marangoz'));
    await t.tap(find.text('Marangoz'));
    await t.pumpAndSettle();
    expect(visits, 1);
    expect(find.byType(BottomSheet), findsNothing);

    // Yalnız odun varken ambar boş sayılır; geçiş verilmezse düğme yoktur.
    store.debugSet(const FarmState(loaded: true, goods: {kWood: 3}));
    unawaited(showFarmStoreSheet(c));
    await t.pumpAndSettle();
    expect(find.textContaining('Ambar boş'), findsOneWidget);
    expect(find.text('3 odun'), findsOneWidget);
    expect(find.text('Marangoz'), findsNothing);
  });

  testWidgets('Siparişler: hazır olan, eksik yapı, sayaç, geri çevirme',
      (t) async {
    final c = await setup(
        t,
        FarmState(
            loaded: true,
            goods: const {'egg': 2},
            goldToday: kFarmGoldDailyCap,
            orders: sampleOrders().take(3).toList()));
    unawaited(showFarmOrdersSheet(c));
    await t.pumpAndSettle();
    expect(find.text('Taş fırın gerekiyor'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    expect(find.textContaining('sınırı doldu'), findsOneWidget);
    expect(find.text(' +0'), findsNWidgets(2));
    final buttons = t.widgetList<FilledButton>(find.byType(FilledButton));
    expect(buttons.first.onPressed, isNotNull);
    expect(buttons.last.onPressed, isNull);
    await t.tap(find.byTooltip('Geri çevir').first);
    await t.pump();
    expect(find.text('Geri çevirelim mi?'), findsOneWidget);
    await t.tap(find.text('Kalsın'));
    await t.pump();
    expect(find.text('Geri çevirelim mi?'), findsNothing);
  });

  testWidgets('Ziyaretçi: eldeki yetince verilir, ayrılınca kart düzelir',
      (t) async {
    final c = await setup(
        t,
        FarmState(
            loaded: true, goods: const {'egg': 1}, visitors: [visitor()]));
    unawaited(showVisitorCard(c, 0));
    await t.pumpAndSettle();
    expect(find.text('Nermin Teyze'), findsOneWidget);
    expect(find.text('Ambarda 1'), findsOneWidget);
    expect(find.text('Nasıl yapılır?'), findsOneWidget);
    expect(pressed(t, 'Ver'), isNull);
    store.debugSet(FarmState(
        loaded: true, goods: const {'egg': 2}, visitors: [visitor()]));
    await t.pump();
    expect(pressed(t, 'Ver'), isNotNull);
    expect(find.text('Nasıl yapılır?'), findsNothing);
    // Eşi uğurladı, yuvaya yenisi geldi: eski karttan verilemez.
    store.debugSet(FarmState(
        loaded: true, goods: const {'egg': 2}, visitors: [visitor(at: 2000)]));
    await t.pump();
    expect(find.text('Az önce ayrıldı.'), findsOneWidget);
    expect(find.text('Ver'), findsNothing);
    await t.tap(find.text('Tamam'));
    await t.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('Balon: sandıklar, dolduran, yokken sayaç', (t) async {
    farmPlayersLoader = () async => {
          'me': 1,
          'players': [
            {'id': 1, 'name': 'Deniz'},
            {'id': 2, 'name': 'Ada'}
          ]
        };
    final c = await setup(t,
        FarmState(loaded: true, goods: const {'egg': 5}, balloon: balloon()));
    unawaited(showBalloonSheet(c));
    await t.pumpAndSettle();
    expect(find.text('2/6 sandık dolu'), findsOneWidget);
    expect(find.text('Sen'), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Koy'), findsNWidgets(4));
    // Eşi bir sandık doldurunca kart kendini düzeltir.
    store.debugSet(FarmState(loaded: true, balloon: balloon(filled: 3)));
    await t.pump();
    expect(find.text('Koy'), findsNWidgets(3));
    store.debugSet(FarmState(
        loaded: true,
        balloon:
            FarmBalloon(trip: 4, here: false, at: now + 90 * _min, until: 0)));
    await t.pump();
    expect(find.textContaining('Balon 1 sa'), findsOneWidget);
    store.debugSet(const FarmState(loaded: true));
    await t.pump();
    expect(find.textContaining('Sv $kBalloonLevel'), findsOneWidget);
  });

  testWidgets('Kutlama biter ve kalkar; hareket kısılıysa bildirim', (t) async {
    final c = await setup(t, const FarmState(loaded: true));
    farmCelebrate(c, 'Teslim edildi!', big: true);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Teslim edildi!'), findsOneWidget);
    await t.pumpAndSettle();
    expect(find.text('Teslim edildi!'), findsNothing);
    final quiet = await setup(t, const FarmState(loaded: true), still: true);
    farmCelebrate(quiet, 'Sakin');
    await t.pump();
    expect(find.byType(Flow), findsNothing);
    expect(find.text('Sakin'), findsOneWidget);
    await settle(t);
  });

  test('Süre ve kaynak metinleri', () {
    expect(farmTime(125 * _min), '2 sa 5 dk');
    expect(farmTime(35000), '35 sn');
    expect(farmClock(80 * _min + 5000), '1:20:05');
    expect(farmClock(9000), '00:09');
    for (final g in kFarmGoods) {
      if (g.id == kWood) continue; // ağaçtan gelir, tarifi yok
      expect(farmGoodSource(g.id), startsWith('${g.label}: '));
    }
  });

  // Her sayfa dar ve geniş telefonda, büyük yazıda taşmadan açılır; PREVIEW=1
  // ile PNG'si de yazılır.
  final pages = <String, void Function(BuildContext)>{
    'firin': (c) => building(c, 'stoneOven', level: 3, gardenLevel: 5),
    'firin_sv5': (c) => building(c, 'stoneOven', level: 5, gardenLevel: 12),
    'yem': (c) => building(c, 'feedMill', gardenLevel: 5),
    'kumes': (c) => building(c, 'chickenCoop'),
    'tarla': (c) => building(c, 'cropPlot'),
    'siparis': showFarmOrdersSheet,
    'ambar': showFarmStoreSheet,
    'ziyaretci': (c) => showVisitorCard(c, 0),
    'balon': showBalloonSheet,
    'balon_yok': showBalloonSheet,
    'kutlama': (c) =>
        farmCelebrate(c, 'Teslim edildi!\n+14 altın, +1 aşk puanı'),
  };
  for (final (size, scale) in const [
    (Size(375, 667), 1.0),
    (Size(375, 667), 1.3),
    (Size(430, 932), 1.0),
    (Size(430, 932), 1.3),
    (Size(844, 390), 1.0),
  ]) {
    for (final page in pages.entries) {
      testWidgets('${page.key} ${size.width.toInt()} ×$scale taşmaz',
          (t) async {
        farmPlayersLoader = () async => const {};
        final c = await setup(
            t,
            FarmState(
                loaded: true,
                goods: _goods,
                capacity: 120,
                goldToday: 320,
                orders: sampleOrders(),
                visitors: [visitor()],
                balloon: page.key == 'balon_yok'
                    ? FarmBalloon(
                        trip: 4, here: false, at: now + 90 * _min, until: 0)
                    : balloon(),
                queues: {
                  if (page.key != 'yem') 'a': sampleQueue(),
                }),
            size: size,
            scale: scale);
        page.value(c);
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        if (page.key == 'ambar') {
          await t.tap(find.byType(FarmIcon).first);
          await t.pump(const Duration(milliseconds: 300));
        }
        if (previewEnabled) {
          // İkonlar gerçek zamanda pişer.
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
            File('build/previews/ciftlik/sayfa_${page.key}_'
                '${size.width.toInt()}_${(scale * 10).toInt()}.png')
              ..createSync(recursive: true)
              ..writeAsBytesSync(data!.buffer.asUint8List());
          });
        }
        expect(t.takeException(), isNull);
        await settle(t);
      });
    }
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
