// Bütün bahçe sayfaları uç verilerle, bütün ekran boylarında ve büyük yazıda:
// taşma, kelimenin ortadan bölünmesi, ekran dışında kalan düğme aranır.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/carpenter_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_building_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_merchant_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_orders_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_recipe_chain.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/farm/farm_settings.dart';
import 'package:hukuk_reels/features/farm/farm_settings_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/farm/farm_store_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_visitor_sheet.dart';
import 'package:hukuk_reels/features/farm/quest_book.dart';
import 'package:hukuk_reels/features/garden/garden_land_sheet.dart';
import 'package:hukuk_reels/features/garden/garden_lands.dart';
import 'package:hukuk_reels/features/garden/garden_level_sheet.dart';
import 'package:hukuk_reels/features/garden/garden_progress.dart';
import 'package:hukuk_reels/features/garden/garden_progress_api.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_upgrade_groups.dart';
import 'package:hukuk_reels/features/garden/garden_upgrades_panel.dart';
import 'package:hukuk_reels/features/garden/garden_wood.dart';
import 'package:hukuk_reels/features/guide/guide_book.dart';
import 'package:hukuk_reels/features/guide/kind_info.dart';
import 'package:hukuk_reels/features/shop/bag_sheet.dart';
import 'package:hukuk_reels/features/shop/shop_catalog.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';
import 'package:hukuk_reels/features/shop/shop_screen.dart';
import 'package:hukuk_reels/features/shop/wallet_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _min = 60000;
final _store = FarmStore.instance;
int get _now => _store.now();
final _wallet = WalletStore.instance;
final _inventory = _wallet.inventory as ValueNotifier<List<InventoryItem>>;
final _progress =
    GardenProgressStore.instance.progress as ValueNotifier<GardenProgress>;

const _long = 'Melihcan Abdurrahman';

FarmState _full(String page) => FarmState(
    loaded: true,
    capacity: 400,
    goods: {for (final g in kFarmGoods) g.id: g.id == kWood ? 12345 : 188},
    goldToday: 1499,
    story: 13,
    stats: {for (final b in kBadges) b.stat: 987654},
    daily: FarmDaily(day: trDayKey(_now), chestGold: 120, quests: const [
      DailyEntry(0, 'harvest', 72, 72, 15, false),
      DailyEntry(1, 'crate', 2, 1, 30, false),
      DailyEntry(2, 'animal', 19, 19, 18, true),
    ]),
    settings: FarmSettings(by: 2, at: _now - 3 * 86400000),
    orders: [
      for (var i = 0; i < 5; i++)
        i == 2
            ? FarmOrder(
                slot: i,
                items: const {},
                gold: 0,
                charm: 0,
                readyAt: _now + 19 * _min)
            : FarmOrder(
                slot: i,
                items: const {
                  'cheesecake': 12,
                  'weddingCake': 12,
                  'breakfastPlate': 12,
                  'raspberryTart': 200
                },
                gold: 14999,
                charm: 1234,
                readyAt: 0,
                theme: i.isEven ? kOrderThemes[i ~/ 2] : null)
    ],
    visitors: [
      FarmVisitor(
          slot: 0,
          who: 'katip',
          good: 'butterCookie',
          qty: page == 'ziyaretçi eksik' ? 200 : 6,
          gold: 1200,
          charm: 110,
          at: 1000,
          until: _now + 479 * _min)
    ],
    balloon: FarmBalloon(
        trip: 3,
        here: page != 'balon yok',
        at: page == 'balon yok' ? _now + 359 * _min : 1000,
        until: _now + 13 * 60 * _min,
        bonusGold: 340,
        bonusCharm: 20,
        crates: [
          for (var i = 0; i < 6; i++)
            BalloonCrate(i, 'weddingCake', i.isEven ? 190 : 12, 12345, 999,
                i < 3 ? 1 + i % 2 : null)
        ]),
    merchant: FarmMerchant(
        trip: 7,
        here: page != 'tüccar yok',
        at: page == 'tüccar yok' ? _now + 539 * _min : 1000,
        until: _now + 179 * _min,
        offers: [
          for (var i = 0; i < 5; i++)
            MerchantOffer(i, 'butterCookie', 10, i == 4 ? 104 : 57,
                needed: true, deal: i.isEven, by: i < 2 ? 1 + i : null)
        ]),
    queues: {
      'a': [
        for (var i = 0; i < 6; i++)
          FarmBatch(
              id: i,
              uid: 'a',
              recipe: 'weddingCake',
              startedAt: _now + (i - 2) * 180 * _min,
              readyAt: _now + (i - 1) * 180 * _min + 1000,
              yieldCount: 1)
      ]
    },
    jobs: {
      if (page.endsWith('sürüyor'))
        'b': FarmJob(
            uid: 'b',
            recipe: 'strawberry',
            startedAt: _now - _min,
            readyAt: _now + 475 * _min,
            watered: false,
            yieldCount: 9)
    });

void _building(BuildContext c, String kind, {String uid = 'z', int gl = 30}) =>
    unawaited(showFarmBuildingSheet(c,
        uid: uid,
        kind: kind,
        level: 5,
        gardenLevel: gl,
        shedLevel: 5,
        near: const ['well', 'scarecrow', 'apiary'],
        scarecrowLevel: 5,
        land: kGardenLandById['sunny']));

final _pages = <String, void Function(BuildContext)>{
  for (final k in kFarmBuildings) k: (c) => _building(c, k),
  'pasta kuyruk': (c) => _building(c, 'pastryTable', uid: 'a'),
  'pasta kilitli': (c) => _building(c, 'pastryTable', gl: 1),
  'tarla sürüyor': (c) => _building(c, kCropPlot, uid: 'b'),
  'siparişler': showFarmOrdersSheet,
  'ambar': (c) => showFarmStoreSheet(c, onCarpenter: () {}, onUpgrade: () {}),
  'boş ambar': (c) => showFarmStoreSheet(c, onCarpenter: () {}),
  'ziyaretçi': (c) => showVisitorCard(c, 0),
  'ziyaretçi eksik': (c) => showVisitorCard(c, 0),
  'balon': showBalloonSheet,
  'balon yok': showBalloonSheet,
  'tüccar': showMerchantSheet,
  'tüccar yok': showMerchantSheet,
  'marangoz': (c) =>
      showCarpenterSheet(c, gardenLevel: 5, owned: (k) => k.length % 4),
  'ayarlar': showFarmSettings,
  'el kitabı': showGuideBook,
  'defter': showQuestBook,
  for (final (i, n) in const ['günlük', 'rozet'].indexed)
    'defter $n': (c) => showModalBottomSheet<void>(
        context: c,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => QuestBook(initialTab: i + 1)),
  'zincir': (c) => showRecipeChain(c, 'weddingCake', 12),
  for (final l in kGardenLands)
    'arazi ${l.id}': (c) => showLandSheet(c, l, () {}),
  'pazar': (c) => showShop(c, onPlace: (_) {}),
  for (final k in const ['cropPlot', 'pastryTable', 'cherry', 'hedge', 'sled'])
    'ürün $k': (c) => showModalBottomSheet<void>(
        context: c,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) =>
            ShopDetail(item: kShopItems.firstWhere((i) => i.kind == k))),
  'çanta': (c) => showBag(c, onPlace: (_) {}),
  for (final k in const ['pastryTable', 'apiary', 'scarecrow', 'treeHouse'])
    'bilgi $k': (c) => showKindInfo(c, k, level: 5),
  'seviye': (c) => _panel(
      c,
      GardenLevelSheet(
          progress: const GardenProgress(charm: 1830, claimed: {2, 3, 4, 5}),
          onClaim: (_) {},
          onClose: () {})),
  'yükseltmeler': (c) => _panel(
      c,
      GardenUpgradesPanel(
          groups: groupUpgrades([
            for (final (i, k) in const [
              'pastryTable', 'cropPlot', 'cropPlot', 'stoneLantern', //
              'berryBush', 'windmill'
            ].indexed)
              UpgradeCandidate(
                  uid: '$i',
                  kind: k,
                  label: gardenKind(k)!.label,
                  level: 4,
                  price: 1200,
                  upgradeUntil: i == 0 ? _now + 1439 * _min : null)
          ], gold: 987654, freeBuilders: 2, now: _now),
          onUpgradeGroup: (_) {},
          onRush: (_) {},
          gold: 987654,
          freeBuilders: 1,
          onPick: (_) {},
          onClose: () {})),
};

/// Bahçe ekranının sağ üstünde açılan küçük panel.
void _panel(BuildContext c, Widget child) => showDialog<void>(
    context: c,
    builder: (_) => Align(
        alignment: Alignment.topRight,
        child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 52, 10, 60),
            child: Material(type: MaterialType.transparency, child: child))));

InventoryItem _item(int id, String kind,
        {bool placed = false, int level = 1}) =>
    InventoryItem(
        id: id,
        kind: kind,
        variant: 0,
        price: 45000,
        boughtBy: 1,
        at: 0,
        level: level,
        placedUid: placed ? 'shop-$id' : null);

/// Ekrandaki bütün yazıları ve düğmeleri denetler.
Future<void> _audit(
    WidgetTester t, String at, double scale, Set<String> bad) async {
  final screen = Offset.zero & t.view.physicalSize / t.view.devicePixelRatio;
  void text(RenderObject o) {
    if (o is RenderParagraph && o.hasSize && o.softWrap) {
      final word = o.getMinIntrinsicWidth(double.infinity);
      if (word > o.size.width + 1 && o.text.toPlainText().length > 1) {
        // Üç noktayla kısalan tek satır yalnız büyük yazıda hoş görülür.
        final cut = o.maxLines != null;
        final name = o.text.toPlainText() == _long; // oyuncu adı kısalabilir
        if (!cut || scale == 1 && !name) {
          bad.add('$at: ${cut ? 'yazı kesiliyor' : 'kelime bölünüyor'} '
              '"${o.text.toPlainText()}" ${word.round()}>${o.size.width.round()}');
        }
      }
    }
    o.visitChildrenForSemantics(text);
  }

  text(t.binding.rootElement!.renderObject!);
  for (final e in find
      .byWidgetPredicate((w) =>
          w is ButtonStyleButton && w.onPressed != null ||
          w is IconButton && w.onPressed != null ||
          w is Switch)
      .evaluate()
      .toList()) {
    if (!e.mounted || ModalRoute.of(e)?.isCurrent == false) continue;
    final box = e.renderObject! as RenderBox;
    await Scrollable.ensureVisible(e, alignment: .5);
    await t.pump();
    final r = box.localToGlobal(Offset.zero) & box.size;
    if (r.left < screen.left - 1 ||
        r.right > screen.right + 1 ||
        r.top < screen.top - 1 ||
        r.bottom > screen.bottom + 1) {
      bad.add('$at: düğme ekran dışında ${e.widget.runtimeType} $r');
    }
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  for (final size in const [
    Size(320, 568),
    Size(375, 667),
    Size(393, 852),
    Size(852, 393),
    Size(667, 375),
    Size(820, 1180),
    Size(1180, 820),
  ]) {
    for (final scale in const [1.0, 1.35]) {
      testWidgets(
          'sayfalar ${size.width.toInt()}×${size.height.toInt()} '
          'yazı ×$scale', (t) async {
        SharedPreferences.setMockInitialValues({});
        farmPlayersLoader = () async => {
              'me': 1,
              'players': [
                {'id': 1, 'name': 'Deniz'},
                {'id': 2, 'name': _long}
              ]
            };
        t.view.devicePixelRatio = 2;
        t.view.physicalSize = size * 2;
        addTearDown(t.view.reset);
        addTearDown(() {
          _store.debugSet(const FarmState());
          _inventory.value = [];
          _progress.value = const GardenProgress();
        });
        _wallet.noteServerGold({'gold': 987654});
        _progress.value = GardenProgress(charm: kGardenLevelThresholds.last);
        _inventory.value = [
          _item(1, 'berryBush'),
          _item(2, 'pastryTable', level: 5),
          _item(3, 'heartFlowerBed'),
          _item(4, 'flowers'),
          for (var i = 10; i < 32; i++) _item(i, 'jackLantern'),
          _item(50, 'sunflowers', placed: true),
        ];
        final bad = <String>{};
        final old = FlutterError.onError;
        var at = '';
        FlutterError.onError =
            (d) => bad.add('$at: ${d.exceptionAsString().split('\n').first}');
        for (final p in _pages.entries) {
          at = p.key;
          if (const bool.fromEnvironment('TRACE')) debugPrint('» $at');
          _wallet.noteServerGold({'gold': at == 'tüccar' ? 3 : 987654});
          _store.debugSet(
              at == 'boş ambar' ? const FarmState(loaded: true) : _full(at));
          await t.pumpWidget(MaterialApp(
              key: ValueKey(at),
              builder: (c, w) => MediaQuery(
                  data: MediaQuery.of(c).copyWith(
                      textScaler: TextScaler.linear(scale),
                      disableAnimations: true),
                  child: w!),
              home: const Scaffold(body: SizedBox.expand())));
          p.value(t.element(find.byType(Scaffold)));
          await t.pump();
          await t.pump(const Duration(milliseconds: 700));
          if (at == 'ambar') {
            await t.tap(find.text('188').first, warnIfMissed: false);
            await t.pump(const Duration(milliseconds: 300));
          }
          if (at == 'siparişler') {
            await t.tap(find.byTooltip('Geri çevir').first,
                warnIfMissed: false);
            await t.pump(const Duration(milliseconds: 300));
          }
          await _audit(t, at, scale, bad);
        }
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 5));
        FlutterError.onError = old;
        expect(bad, isEmpty, reason: bad.join('\n'));
      });
    }
  }
}

Future<void> _loadFonts() async {
  Future<void> load(String family, File file) async => (FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync()))))
      .load();
  await load('PixelifySans', File('assets/fonts/PixelifySans.ttf'));
  await load('Inter', File('assets/fonts/Inter.ttf'));
}
