// Marangoz sayfası: kilit, eksik, sınır, tek istek ve dönen eşya.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/carpenter_sheet.dart';
import 'package:hukuk_reels/features/farm/farm_icon.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/farm/farm_store_sheet.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_wood.dart';
import 'package:hukuk_reels/features/guide/guide_store.dart';
import 'package:hukuk_reels/features/shop/kind_sprite.dart';
import 'package:hukuk_reels/features/shop/shop_contract.dart';
import 'package:hukuk_reels/features/shop/wallet_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'preview_sheet.dart';

final farm = FarmStore.instance;

Future<BuildContext> setup(WidgetTester t, int wood,
    {Size size = const Size(375, 667), double scale = 1}) async {
  await t.binding.setSurfaceSize(size);
  addTearDown(() => t.binding.setSurfaceSize(null));
  farm.debugSet(
      FarmState(loaded: true, goods: {'wheat': 6, 'egg': 2, kWood: wood}));
  addTearDown(() => farm.debugSet(const FarmState()));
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

FilledButton button(WidgetTester t, String kind) =>
    t.widget<FilledButton>(find.byKey(ValueKey('craft-$kind')));
Finder inTile(String kind, String text) => find.descendant(
    of: find.byKey(ValueKey('craft-$kind')), matching: find.text(text));

const item = InventoryItem(
    id: 7, kind: 'logBench', variant: 0, price: 90, boughtBy: 1, at: 1);

void main() {
  setUpAll(() async {
    await _loadFonts();
    // Cüzdan tekildir; altını ilk açılıştaki önbellekten gelir.
    SharedPreferences.setMockInitialValues({
      'wallet_v1': jsonEncode({'gold': 100})
    });
    WalletStore.instance.gold;
    await Future<void>.delayed(Duration.zero);
    while (WalletStore.instance.gold.value != 100) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  });
  setUp(() async {
    for (final id in const ['carpenter', 'barn']) {
      await GuideStore.instance.markSeen(id);
    }
  });
  tearDown(() => carpenterCraft = WalletStore.instance.craft);

  if (previewEnabled) {
    testWidgets('ikonlar pişer', (t) async {
      final c = await setup(t, 0);
      await t.runAsync(() async {
        for (final w in <Widget>[
          for (final id in const [kWood, 'wheat', 'egg']) FarmIcon(id).build(c),
          for (final id in const ['carpenter', 'heart', 'barn', 'seed'])
            FarmUiIcon(id).build(c),
          for (final b in kWoodBuilds) KindSprite(b.kind).build(c),
        ]) {
          await (w as FutureBuilder<ui.Image>).future;
        }
      });
    });
  }

  testWidgets('kilit, eksik odun, eksik altın ve sınır ayrı görünür',
      (t) async {
    final c = await setup(t, 38);
    unawaited(showCarpenterSheet(c,
        gardenLevel: 6, owned: (k) => k == 'squirrelHouse' ? 3 : 1));
    await t.pumpAndSettle();
    for (final b in kWoodBuilds) {
      expect(find.text(gardenKind(b.kind)!.label), findsOneWidget);
    }
    expect(button(t, 'logBench').onPressed, isNotNull);
    expect(button(t, 'swingBench').onPressed, isNotNull); // 90 altın, 30 odun
    expect(button(t, 'dovecote').onPressed, isNull); // odun ve altın az
    expect(inTile('dovecote', 'Yap'), findsOneWidget);
    expect(find.text(' 38/40'), findsOneWidget);
    expect(inTile('squirrelHouse', 'Hepsi yapıldı'), findsOneWidget);
    expect(button(t, 'squirrelHouse').onPressed, isNull);
    expect(inTile('treeHouse', 'Bahçe Sv 7'), findsOneWidget);
    expect(button(t, 'treeHouse').onPressed, isNull);
    // Odun azalınca düğme hemen kapanır.
    farm.debugSet(const FarmState(loaded: true, goods: {kWood: 7}));
    await t.pump();
    expect(button(t, 'logBench').onPressed, isNull);
  });

  testWidgets('çift dokunuş tek istek; eşya döner ve sayfa kapanır', (t) async {
    final reply = Completer<(InventoryItem?, String?)>(), asked = <String>[];
    carpenterCraft = (kind) {
      asked.add(kind);
      return reply.future;
    };
    final c = await setup(t, 38);
    InventoryItem? made;
    var closed = false;
    unawaited(showCarpenterSheet(c, gardenLevel: 6, owned: (_) => 0).then((i) {
      made = i;
      closed = true;
    }));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('craft-logBench')));
    await t.tap(find.byKey(const ValueKey('craft-logBench')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('craft-campTable')),
        warnIfMissed: false);
    expect(asked, ['logBench']);
    expect(inTile('logBench', 'Yapılıyor…'), findsOneWidget);
    reply.complete((item, null));
    await t.pumpAndSettle();
    expect(closed, isTrue);
    expect(made, same(item));
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('hata söylenir, sayfa açık kalır; kapatınca null', (t) async {
    carpenterCraft = (_) async => (null, 'Odun yetmiyor.');
    final c = await setup(t, 38);
    Object? made = 'bekliyor';
    unawaited(showCarpenterSheet(c, gardenLevel: 6, owned: (_) => 0)
        .then((i) => made = i));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('craft-logBench')));
    await t.pump();
    await t.pump();
    expect(find.text('Odun yetmiyor.'), findsOneWidget);
    expect(button(t, 'logBench').onPressed, isNotNull);
    await t.tap(find.byTooltip('Kapat'));
    await t.pumpAndSettle(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 5));
    expect(made, isNull);
  });

  for (final (size, scale) in const [
    (Size(320, 568), 1.0),
    (Size(375, 667), 1.0),
    (Size(375, 667), 1.3),
    (Size(844, 390), 1.0),
    (Size(820, 1180), 1.0),
  ]) {
    for (final (name, open) in <(String, void Function(BuildContext))>[
      (
        'marangoz',
        (c) => showCarpenterSheet(c,
            gardenLevel: 5, owned: (k) => k == 'squirrelHouse' ? 3 : 1)
      ),
      ('ambar', (c) => showFarmStoreSheet(c, onCarpenter: () {})),
    ]) {
      testWidgets('$name ${size.width.toInt()} ×$scale taşmaz', (t) async {
        final c = await setup(t, 28, size: size, scale: scale);
        open(c);
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        if (previewEnabled) {
          for (var i = 0; i < 4; i++) {
            await t.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 40)));
            await t.pump();
          }
          final box = t.renderObject<RenderRepaintBoundary>(
              find.byType(RepaintBoundary).first);
          await t.runAsync(() async {
            final img = await box.toImage(pixelRatio: 1.5);
            final data = await img.toByteData(format: ui.ImageByteFormat.png);
            File('build/previews/marangoz/${name}_${size.width.toInt()}_'
                '${(scale * 10).toInt()}.png')
              ..createSync(recursive: true)
              ..writeAsBytesSync(data!.buffer.asUint8List());
          });
        }
        expect(t.takeException(), isNull);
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
