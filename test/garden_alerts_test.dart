import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/garden/garden_alerts.dart'
    show GardenAlertHistory, GardenAlerts;
import 'package:hukuk_reels/features/garden/garden_alerts.dart'
    if (dart.library.js_interop) 'package:hukuk_reels/features/garden/garden_alert_banner.dart'
    as garden;
import 'package:hukuk_reels/features/shop/shop_contract.dart';

void main() {
  late GardenAlertHistory alerts;
  setUp(() => alerts = GardenAlertHistory());
  String? check(int now, List<String> recipes,
      {int ready = 100,
      bool enabled = true,
      bool garden = false,
      List<InventoryItem> items = const []}) {
    final farm = FarmState(loaded: true, jobs: {
      for (final (i, id) in recipes.indexed)
        '$i': FarmJob(
            uid: '$i',
            recipe: id,
            startedAt: 0,
            readyAt: ready,
            watered: false,
            yieldCount: 1)
    });
    return alerts.check(farm, items, now, inGarden: garden, enabled: enabled);
  }

  test('İlk yüklü yanıtta bekleyen hasadı bir kez özetler', () {
    alerts.check(const FarmState(), [], 0, inGarden: false, enabled: true);
    expect(check(110, ['corn', 'wheat']), 'Tarlada hasat bekleyen ekin var');
    expect(check(120, ['corn', 'wheat']), isNull);
    expect(check(150, ['corn'], ready: 150), 'Mısırlar oldu! 🌽');
  });
  test('Aynı anda olgunlaşanları ürün adına göre toplar', () {
    const ids = ['corn', 'corn', 'wheat'];
    expect(check(99, ids), isNull);
    expect(check(100, ids), 'Ekinler hazır: mısır, buğday');
    expect(check(101, ids), isNull);
    expect(check(101, [...ids, 'corn']), 'Mısırlar oldu! 🌽');
  });
  for (final e in {
    'wheat': 'Buğdaylar oldu!',
    'carrot': 'Havuçlar oldu!',
    'strawberry': 'Çilekler oldu!',
    'tomatoSoup': 'Domates çorbası hazır!'
  }.entries) {
    test(e.value, () {
      check(0, [e.key]);
      expect(check(100, [e.key]), e.value);
    });
  }
  test('Atölye kuyruğu ancak sonuncu iş bitince tek kez haber verir', () {
    FarmBatch batch(int id, String recipe, int ready) => FarmBatch(
        id: id,
        uid: 'oven',
        recipe: recipe,
        startedAt: ready - 50,
        readyAt: ready,
        yieldCount: 1);
    String? at(int now, List<FarmBatch> q) =>
        alerts.check(FarmState(loaded: true, queues: {'oven': q}), [], now,
            inGarden: false, enabled: true);
    final a = batch(1, 'bread', 100), b = batch(2, 'carrotCake', 150);
    expect(at(10, [a, b]), isNull);
    expect(at(110, [a, b]), isNull);
    expect(at(150, [a, b]), 'Ürünler hazır: ekmek, havuçlu kek');
    expect(at(160, [a, b]), isNull);
    expect(at(170, [a, b, batch(3, 'bread', 220)]), isNull);
    // Biten ikisi toplandı, yenisi bitince ayrı haber.
    expect(at(220, [batch(3, 'bread', 220)]), 'Ekmek hazır!');
  });
  test('Kapalı tercih şeridi susturur, bahçedeki mesajı korur', () {
    expect(check(100, ['corn'], enabled: false), isNull);
    expect(check(101, ['corn']), isNull);
    expect(check(120, ['corn'], ready: 120, enabled: false, garden: true),
        'Mısırlar oldu! 🌽');
  });
  const coop = InventoryItem(
      id: 1,
      kind: 'chickenCoop',
      variant: 0,
      price: 5,
      boughtBy: 1,
      at: 1,
      placedUid: 'shop-1');
  test('Hedef seviye inşaat bitmeden bildirilmez', () {
    check(1, [], items: [coop]);
    final items = [coop.copyWith(level: 2, upgradeUntil: 100)];
    expect(check(50, [], items: items), isNull);
    expect(check(100, [], items: items), 'Kümes 2. seviyeye yükseldi!');
    expect(check(101, [], items: items), isNull);
    expect(
        check(102, [], items: [coop.copyWith(level: 3)], garden: true), isNull);
    expect(check(103, [], items: [coop.copyWith(level: 3)]), isNull);
  });
  test('Birlikte biten inşaat ve hasat tek mesaj verir', () {
    check(0, ['corn'], items: [coop]);
    expect(check(100, ['corn'], items: [coop.copyWith(level: 2)]),
        'Ürünler hazır, inşaat bitti!');
  });

  testWidgets(
      'Şerit dokununca açar, yukarı kayınca veya süresi dolunca kapanır',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    var opens = 0;
    final unlocked = ValueNotifier(true);
    final state = FarmStore.instance.state as ValueNotifier<FarmState>;
    final original = state.value;
    await tester.pumpWidget(MaterialApp(
        home: garden.GardenAlertBanner(
            unlocked: unlocked,
            open: () => opens++,
            child: const SizedBox.expand())));
    await tester.pumpAndSettle();
    final text = find.text('Mısırlar oldu! 🌽');
    Future<void> show(int at) async {
      state.value = FarmState(loaded: true, jobs: {
        'a': FarmJob(
            uid: 'a',
            recipe: 'corn',
            startedAt: 0,
            readyAt: at,
            watered: false,
            yieldCount: 1)
      });
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(text, findsOneWidget);
    }

    state.value = const FarmState(loaded: true);
    await tester.pump(const Duration(milliseconds: 250));
    await show(1);
    await tester.tap(text);
    await tester.pumpAndSettle();
    expect(opens, 1);
    expect(text, findsNothing);
    await show(2);
    await tester.drag(text, const Offset(0, -80));
    await tester.pumpAndSettle();
    expect(text, findsNothing);
    await show(3);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(text, findsNothing);
    expect(opens, 1);
    await GardenAlerts.instance.setEnabled(false);
    expect(
        (await SharedPreferences.getInstance()).getBool('garden.push'), false);
    await tester.pumpWidget(const SizedBox());
    state.value = original;
    unlocked.dispose();
  });
}
