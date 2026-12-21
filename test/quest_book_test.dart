import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/farm/farm_texts.dart';
import 'package:hukuk_reels/features/farm/quest_book.dart';
import 'package:hukuk_reels/features/garden/garden_lands.dart';
import 'package:hukuk_reels/features/garden/garden_level_up.dart';
import 'package:hukuk_reels/features/garden/garden_progress.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';
import 'package:hukuk_reels/features/shop/shop_screen.dart';
import 'package:hukuk_reels/features/shop/wallet_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Önizleme PNG'leri: flutter test --dart-define=PREVIEW=1 test/quest_book_test.dart
const _preview = String.fromEnvironment('PREVIEW') == '1';

InventoryItem _item(int id, String kind, {bool placed = true}) => InventoryItem(
    id: id,
    kind: kind,
    variant: 0,
    price: 10,
    boughtBy: 1,
    at: 1,
    placedUid: placed ? 'shop-$id' : null);

FarmDaily _daily({bool claimed = false, String? day}) => FarmDaily(
        day: day ?? trDayKey(FarmStore.instance.now()),
        chestGold: 48,
        quests: [
          DailyEntry(0, 'harvest', 20, 20, 15, claimed),
          DailyEntry(1, 'order', 3, claimed ? 3 : 1, 25, claimed),
          DailyEntry(2, 'visitor', 2, 2, 20, true),
        ]);

FarmState _state(
        {int story = 3,
        Map<String, int> stats = const {},
        FarmDaily? daily,
        Map<String, int> badges = const {}}) =>
    FarmState(
        loaded: true,
        story: story,
        stats: stats,
        daily: daily ?? _daily(),
        badges: badges);

Future<void> _fonts() async {
  for (final (family, asset) in const [
    ('PixelifySans', 'assets/fonts/PixelifySans.ttf'),
    ('Inter', 'assets/fonts/Inter.ttf'),
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
  ]) {
    await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
  }
}

void main() {
  final farm = FarmStore.instance;
  final inventory =
      WalletStore.instance.inventory as ValueNotifier<List<InventoryItem>>;

  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    farm.debugSet(const FarmState());
    inventory.value = [];
  });

  final key = GlobalKey();
  Future<void> pump(WidgetTester t, Widget child,
      {Size size = const Size(375, 720), double scale = 1}) async {
    await t.runAsync(_fonts);
    t.view.devicePixelRatio = 2;
    t.view.physicalSize = size * 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c).copyWith(
                textScaler: TextScaler.linear(scale), disableAnimations: true),
            child: w!),
        home: Scaffold(backgroundColor: const Color(0xFF7CB855), body: child),
      ),
    ));
  }

  /// Sprite'lar gerçek zamanda üretilir; birkaç tur bekle.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)));
      await t.pump(const Duration(milliseconds: 80));
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    await settle(t);
    expect(t.takeException(), isNull, reason: name);
    if (!_preview) return;
    await t.runAsync(() async {
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 2);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      final f = File('build/previews/ciftlik/$name.png');
      await f.parent.create(recursive: true);
      await f.writeAsBytes(data!.buffer.asUint8List());
    });
  }

  Widget book(int tab) => Align(
      alignment: Alignment.bottomCenter,
      child: Material(
          color: const Color(0xFFFFF4DE), child: QuestBook(initialTab: tab)));

  // İlk ve tek test: sprite önbelleği önceki testin zamanına takılmasın.
  testWidgets('Defter, kutlama, şerit ve raf taşmadan çizilir', (t) async {
    for (final (size, scale, tag) in [
      (const Size(375, 720), 1.0, ''),
      (const Size(320, 568), 1.3, '_dar'),
      (const Size(667, 330), 1.0, '_yatay'),
    ]) {
      inventory.value = [_item(1, 'feedMill'), _item(2, 'chickenCoop')];
      final stats = {
        'order': 12,
        'harvest': 1200,
        'water': 14,
        'animal': 31,
        'balloon': 1,
        'visitor': 500,
      };
      farm.debugSet(_state(
          story: 8,
          stats: stats,
          badges: {'harvest': 1, 'visitor': 3, 'balloon': 1}));
      for (final (i, n) in ['dosyalar', 'bugun', 'rozetler'].indexed) {
        await pump(t, book(i), size: size, scale: scale);
        await shot(t, 'defter_$n$tag');
        await t.pumpWidget(const SizedBox());
      }
      farm.debugSet(
          _state(story: 5, stats: stats, daily: _daily(claimed: true)));
      for (final (i, n) in ['dosya_hazir', 'sandik'].indexed) {
        await pump(t, book(i), size: size, scale: scale);
        await shot(t, 'defter_$n$tag');
        await t.pumpWidget(const SizedBox());
      }
      for (final l in [2, 5, 8, 13]) {
        await pump(t, LevelUpCard(key: ValueKey(l), level: l),
            size: size, scale: scale);
        await shot(t, 'seviye_$l$tag');
      }
      await pump(
          t,
          const Padding(
              padding: EdgeInsets.all(8),
              child: Align(alignment: Alignment.topLeft, child: QuestTicker())),
          size: Size(size.width, 60),
          scale: scale);
      await shot(t, 'serit_al$tag');
      farm.debugSet(_state(story: 3, stats: {'harvest': 100}));
      await shot(t, 'serit$tag');
    }

    await t.pumpWidget(const SizedBox());
    await pump(t, const ShopScreen(), size: const Size(375, 1100));
    await t.dragUntilVisible(find.text('Çiftlik'), find.byType(ListView).first,
        const Offset(-120, 0));
    await t.pumpAndSettle();
    await t.tap(find.text('Çiftlik'));
    await shot(t, 'pazar_ciftlik');
  });

  test('Gün İstanbul saatiyle gece yarısı döner', () {
    final t = DateTime.utc(2026, 12, 21, 20, 59).millisecondsSinceEpoch;
    expect(trDayKey(t), '2026-12-21');
    expect(msToNextDay(t), 60000);
    expect(trDayKey(t + 60000), '2026-12-22');
    expect(msToNextDay(t + 60000), 24 * 3600000);
  });

  test('Çantadaki eşya yerleşmiş sayılmaz', () {
    expect(placedKinds([_item(1, 'feedMill'), _item(2, 'loom', placed: false)]),
        {'feedMill'});
  });

  test('Bütün dosya ve rozet metinleri dolu, ipuçları kilidi söyler', () {
    for (final s in kStorySteps) {
      expect(storyHint(s, 30), isNotNull, reason: s.text);
    }
    final cow = kStorySteps.firstWhere((s) => s.own == 'cowShed');
    expect(storyHint(cow, 2), contains('Sv ${kFarmKindUnlock['cowShed']}'));
    for (final b in kBadges) {
      expect(badgeText(b, 7).length, greaterThan(6), reason: b.id);
    }
  });

  test('Açılanlar kurallarla aynı', () {
    for (var l = 2; l <= kGardenMaxLevel; l++) {
      final u = levelUnlocks(l);
      expect(u, isNotEmpty);
      final ids = u.where((x) => x.note == 'Yeni yapı').map((x) => x.id);
      expect(
          ids,
          unorderedEquals([
            for (final e in kFarmKindUnlock.entries)
              if (e.value == l) e.key
          ]));
      expect(u.where((x) => x.id == 'land').length,
          kGardenLands.where((g) => g.minLevel == l).length);
    }
    expect(levelUnlocks(kBalloonLevel).first.id, 'balloon');
    expect(levelUnlocks(5).any((u) => u.title == '${orderSlots(5)} sipariş'),
        isTrue);
    expect(levelUnlocks(4).any((u) => u.title == '2 ziyaretçi'), isTrue);
  });

  test('Çiftlik metinleri kural sayılarını izler', () {
    for (final kind in kFarmBuildings) {
      expect(farmUseText(kind), isNotNull, reason: kind);
      if (kind != kCropPlot) {
        expect(farmLevelText(kind, 3), contains('%16'), reason: kind);
      }
    }
    expect(farmLevelText('loom', 3), contains('Sırada ${queueSlots(3)} iş'));
    expect(farmLevelText('cowShed', 4), contains('4 süt'));
    expect(farmUseText('barn'), contains('${kBarnCapacity.last}'));
  });

  testWidgets('Şerit: ilerleme, Al ve boş hal', (t) async {
    const ticker = Center(child: QuestTicker());
    await pump(t, ticker);
    expect(find.byType(Text), findsNothing);
    farm.debugSet(_state());
    await t.pump();
    expect(find.text('Bir sipariş teslim et'), findsOneWidget);
    expect(find.text('0/1'), findsOneWidget);
    expect(t.getSize(find.byType(QuestTicker)).height, lessThanOrEqualTo(34));
    farm.debugSet(_state(stats: {'order': 1}));
    await t.pump();
    expect(find.text('Al'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
    // Yapı dosyası ancak yapı bahçedeyken biter.
    farm.debugSet(_state(story: 5));
    inventory.value = [_item(1, 'feedMill', placed: false)];
    await t.pump();
    expect(find.text('Al'), findsNothing);
    inventory.value = [_item(1, 'feedMill')];
    await t.pump();
    expect(find.text('Al'), findsOneWidget);
    // Dosyalar bitti: günlük görev; dünden kalan liste gösterilmez.
    farm.debugSet(_state(story: kStorySteps.length));
    await t.pump();
    expect(find.text('20 ekin hasat edin'), findsOneWidget);
    farm.debugSet(
        _state(story: kStorySteps.length, daily: _daily(day: '2020-01-01')));
    await t.pump();
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('Defter açılır, bölümler ve düğmeler doğru', (t) async {
    farm.debugSet(_state(stats: {'order': 1, 'harvest': 120}));
    await pump(
        t, const Align(alignment: Alignment.topLeft, child: QuestTicker()));
    await t.tap(find.text('Bir sipariş teslim et'));
    await settle(t);
    expect(find.text("Ari'nin dosyaları"), findsOneWidget);
    expect(find.text('3/${kStorySteps.length}'), findsOneWidget);
    expect(find.text('Al').hitTestable(), findsOneWidget);
    await t.tap(find.text('Bugün'));
    await settle(t);
    expect(find.text('Al'), findsNWidgets(2)); // şerit + hasat görevi
    expect(find.text('Alındı'), findsOneWidget);
    await t.tap(find.text('Rozetler').first);
    await settle(t);
    expect(find.text('Bereketli eller'), findsOneWidget);
    await t.tap(find.byTooltip('Kapat'));
    await settle(t);
    expect(find.byType(QuestBook), findsNothing);
  });

  testWidgets('Seviye kutlaması kapanınca biter, hareket kısılıysa durağan',
      (t) async {
    late BuildContext ctx;
    await pump(t, Builder(builder: (c) {
      ctx = c;
      return const SizedBox.expand();
    }));
    var closed = false;
    showLevelUp(ctx, 5).then((_) => closed = true);
    await t.pumpAndSettle();
    expect(find.text('5. seviye!'), findsOneWidget);
    expect(find.text('Balon'), findsOneWidget);
    expect(find.textContaining('daha'), findsOneWidget);
    // Bağlantı yok: ödül alınamaz, kutlama yine kapatılabilir.
    await t.tap(find.text('Ödülü al'));
    await t.pumpAndSettle();
    expect(find.textContaining('kalpte'), findsOneWidget);
    await t.tap(find.text('Devam'));
    await t.pumpAndSettle();
    expect(closed, isTrue);
  });
}
