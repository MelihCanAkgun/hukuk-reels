import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_icon.dart';
import 'package:hukuk_reels/features/farm/farm_merchant_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/farm/farm_settings.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/farm/farm_visitor_sheet.dart';
import 'package:hukuk_reels/features/garden/garden_farm_life_art.dart';
import 'package:hukuk_reels/features/shop/wallet_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gold_finder.dart';
import 'preview_sheet.dart';

final store = FarmStore.instance;
const _min = 60000;

FarmMerchant _merchant({bool here = true, int? at, int? until, int sold = 1}) =>
    FarmMerchant(
        trip: 7,
        here: here,
        at: at ?? store.now() - 20 * _min,
        until: until ?? store.now() + 125 * _min,
        offers: [
          for (final (i, g, q, p) in const [
            ('raspberry', 4, 38),
            ('butter', 2, 64),
            ('flour', 5, 30),
            ('wool', 3, 90),
            ('cheese', 2, 480),
          ].indexed.map((e) => (e.$1, e.$2.$1, e.$2.$2, e.$2.$3)))
            MerchantOffer(i, g, q, p,
                needed: i == 1,
                deal: i == 1 || i == 2,
                by: i < sold ? 2 : null),
        ]);

Future<BuildContext> _setup(WidgetTester t, FarmState s,
    {Size size = const Size(390, 844), double scale = 1}) async {
  SharedPreferences.setMockInitialValues({});
  farmPlayersLoader = () async => {
        'me': 1,
        'players': [
          {'id': 1, 'name': 'Deniz'},
          {'id': 2, 'name': 'Ece'}
        ]
      };
  await t.binding.setSurfaceSize(size);
  addTearDown(() => t.binding.setSurfaceSize(null));
  addTearDown(() => store.debugSet(const FarmState()));
  store.debugSet(s);
  WalletStore.instance.noteServerGold({'gold': 100});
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

FarmState _farm(FarmMerchant? m,
        {int capacity = 60, FarmSettings settings = const FarmSettings()}) =>
    FarmState(
        loaded: true,
        goods: const {'butter': 1, 'flour': 8, 'egg': 20},
        capacity: capacity,
        settings: settings,
        merchant: m);

Future<void> _open(WidgetTester t, BuildContext c) async {
  unawaited(showMerchantSheet(c));
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
}

bool _enabled(WidgetTester t, String price) =>
    t
        .widget<FilledButton>(find.ancestor(
            of: findGold(price), matching: find.byType(FilledButton)))
        .onPressed !=
    null;

void main() {
  if (previewEnabled) {
    testWidgets('ikonlar pişer', (t) async {
      final c = await _setup(t, const FarmState());
      await t.runAsync(() async {
        await _loadFonts();
        for (final w in <Widget>[
          for (final g in kFarmGoods) FarmIcon(g.id).build(c),
          for (final id in const ['barn', 'clock', 'merchant', 'coin'])
            FarmUiIcon(id).build(c),
          visitorPortrait(kMerchantWho),
        ]) {
          await (w as FutureBuilder<ui.Image>).future;
        }
      });
    });
  }

  testWidgets('tezgâh: satılan, işe yarayan, fırsat, yetmeyen altın',
      (t) async {
    final c = await _setup(t, _farm(_merchant()));
    await _open(t, c);
    expect(find.text('Tüccar Cavit'), findsOneWidget);
    expect(find.text('Ece aldı ✓'), findsOneWidget);
    expect(find.text('İhtiyacın var'), findsOneWidget);
    expect(find.text('Günün fırsatı'), findsNWidgets(2));
    expect(_enabled(t, '64 altın'), isTrue);
    expect(_enabled(t, '480 altın'), isFalse);
    expect(findGold('380 altın eksik'), findsOneWidget);
    expect(find.text('Ambarda 8'), findsOneWidget);
    expect(find.textContaining('daha burada'), findsOneWidget);
  });

  testWidgets('ambar doluysa alınmaz', (t) async {
    // 29 ürün var, 32'lik ambarda 3 yer: 2 tereyağı sığar, 5 un sığmaz.
    final c = await _setup(t, _farm(_merchant(), capacity: 32));
    await _open(t, c);
    expect(_enabled(t, '64 altın'), isTrue);
    expect(_enabled(t, '30 altın'), isFalse);
    expect(find.text('Ambarda yer yok'), findsOneWidget);
  });

  testWidgets('yokken: dönüş süresi, kapalı ayar, düşük seviye', (t) async {
    final c = await _setup(
        t, _farm(_merchant(here: false, at: store.now() + 130 * _min)));
    await _open(t, c);
    expect(find.textContaining(RegExp('Cavit 2 sa .*sonra uğrar')),
        findsOneWidget);
    store.debugSet(_farm(null));
    await t.pump();
    expect(find.textContaining('Sv $kMerchantLevel'), findsOneWidget);
    store.debugSet(_farm(null, settings: const FarmSettings(merchant: false)));
    await t.pump();
    expect(find.text('Cavit şimdilik uğramıyor'), findsOneWidget);
  });

  for (final (name, size, scale) in const [
    ('telefon', Size(390, 844), 1.0),
    ('dar_buyuk_yazi', Size(360, 667), 1.3),
    ('yatay', Size(844, 390), 1.0),
    ('ipad', Size(820, 1180), 1.0),
  ]) {
    for (final here in [true, false]) {
      testWidgets('$name ${here ? 'açık' : 'yok'} taşmaz', (t) async {
        final c = await _setup(
            t,
            _farm(here
                ? _merchant()
                : _merchant(here: false, at: store.now() + 130 * _min)),
            size: size,
            scale: scale);
        await _open(t, c);
        expect(t.takeException(), isNull);
        if (!previewEnabled) return;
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
          File('build/previews/ciftlik/'
              'tuccar_sayfasi_$name${here ? '' : '_yok'}.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(data!.buffer.asUint8List());
        });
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
