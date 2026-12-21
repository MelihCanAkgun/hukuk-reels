import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_building_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_icon.dart';
import 'package:hukuk_reels/features/farm/farm_orders_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/farm/farm_store_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final store = FarmStore.instance;
  for (final size in [const Size(390, 844), const Size(844, 390)]) {
    Future<BuildContext> setup(WidgetTester t, FarmState state) async {
      SharedPreferences.setMockInitialValues({});
      await t.binding.setSurfaceSize(size);
      addTearDown(() => t.binding.setSurfaceSize(null));
      final previous = store.state.value;
      addTearDown(() => store.debugSet(previous));
      store.debugSet(state);
      await t.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox())));
      return t.element(find.byType(Scaffold));
    }

    void building(BuildContext c, String kind, {bool upgrading = false}) =>
        showFarmBuildingSheet(c,
            uid: 'a',
            kind: kind,
            level: 2,
            gardenLevel: 3,
            shedLevel: 2,
            near: ['well', 'scarecrow', 'apiary'],
            upgrading: upgrading);
    testWidgets('Tarla $size', (t) async {
      building(await setup(t, const FarmState(loaded: true)), 'cropPlot');
      await t.pumpAndSettle();
      expect(find.text('Domates ×6'), findsOneWidget);
      expect(find.text('Sv 6'), findsOneWidget);
      expect(find.text('Kulübe %8'), findsOneWidget);
      final now = store.now();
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
      job(true, now + 40000);
      await t.pumpAndSettle();
      expect(find.text('Sulandı ✓'), findsOneWidget);
      expect(find.text('Sula'), findsNothing);
      job(true, now - 1);
      await t.pumpAndSettle();
      expect(find.text('Hasat'), findsOneWidget);
    });
    testWidgets('Fırın $size', (t) async {
      final c =
          await setup(t, const FarmState(loaded: true, goods: {'wheat': 3}));
      building(c, 'stoneOven');
      await t.pumpAndSettle();
      expect(find.text('Başlat'), findsOneWidget);
      expect(find.text('Malzeme yok'), findsOneWidget);
      expect(find.text('Sv 4'), findsOneWidget);
      Navigator.pop(c);
      await t.pumpAndSettle();
      building(c, 'stoneOven', upgrading: true);
      await t.pumpAndSettle();
      expect(find.text('Yükseltme sürüyor'), findsNWidgets(4));
    });
    testWidgets('Ambar $size', (t) async {
      final c =
          await setup(t, const FarmState(loaded: true, goods: {'wheat': 2}));
      showFarmStoreSheet(c);
      await t.pumpAndSettle();
      expect(find.text('Ambar 2/40'), findsOneWidget);
      expect(find.textContaining('Ambar alırsan'), findsOneWidget);
      await t.tap(find.byType(FarmIcon));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Artır'));
      await t.pumpAndSettle();
      expect(find.text('Sat: 2 altın'), findsOneWidget);
      Navigator.pop(c);
      await t.pumpAndSettle();
      showFarmStoreSheet(c);
      await t.pumpAndSettle();
      expect(find.textContaining('Ambar alırsan'), findsNothing);
    });
    testWidgets('Siparişler $size', (t) async {
      final c = await setup(
          t,
          FarmState(
              loaded: true,
              goods: const {'egg': 2},
              goldToday: 1000,
              orders: [
                const FarmOrder(
                    slot: 0, items: {'egg': 2}, gold: 14, charm: 1, readyAt: 0),
                const FarmOrder(
                    slot: 1,
                    items: {'egg': 3, 'wheat': 2, 'flour': 1},
                    gold: 150,
                    charm: 2,
                    readyAt: 0),
                FarmOrder(
                    slot: 2,
                    items: const {},
                    gold: 0,
                    charm: 0,
                    readyAt: store.now() + 240000)
              ]));
      showFarmOrdersSheet(c);
      await t.pumpAndSettle();
      expect(find.text('Kümes gerekiyor'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      expect(find.textContaining('Yeni sipariş 4 dk'), findsOneWidget);
      expect(find.textContaining('sınırı doldu'), findsOneWidget);
      final buttons = t.widgetList<FilledButton>(find.byType(FilledButton));
      expect(buttons.first.onPressed, isNotNull);
      expect(buttons.last.onPressed, isNull);
      await t.tap(find.text('Vazgeç').first);
      await t.pumpAndSettle();
      expect(find.text('Kalsın'), findsOneWidget);
    });
  }
}
