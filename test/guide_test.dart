import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/guide/guide_overlay.dart';
import 'package:hukuk_reels/features/guide/guide_store.dart';
import 'package:hukuk_reels/features/guide/guides.dart';
import 'package:hukuk_reels/features/guide/kind_info.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_lands.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_select_bar.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/garden/garden_wood.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _previewEnabled =
    String.fromEnvironment('PREVIEW') == '1' || bool.fromEnvironment('PREVIEW');

Future<void> _loadFonts() async {
  for (final (family, asset) in const [
    ('PixelifySans', 'assets/fonts/PixelifySans.ttf'),
    ('Inter', 'assets/fonts/Inter.ttf'),
  ]) {
    await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
  }
  await (FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
      .load();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GuideStore.instance.resetSession();
    GuideOverlay.debugEnabled = true;
    GuideOverlay.debugAnimate = false;
    GuideOverlay.pushStateLoader = () async => {'connected': false};
    GuideOverlay.pushSubscriber = () async => {'subscribed': false};
  });

  tearDown(() {
    GuideStore.instance.resetSession();
    GuideOverlay.debugEnabled = null;
    GuideOverlay.debugAnimate = true;
    GuideOverlay.pushStateLoader = () async => {'connected': false};
    GuideOverlay.pushSubscriber = () async => {'subscribed': false};
  });

  Future<BuildContext> pumpHost(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    GlobalKey? repaintKey,
    Widget? body,
  }) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = Size(size.width * 2, size.height * 2);
    addTearDown(tester.view.reset);

    Widget app = MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF7CB855),
        body: body ?? const SizedBox.expand(),
      ),
    );
    if (repaintKey != null) {
      app = RepaintBoundary(key: repaintKey, child: app);
    }
    await tester.pumpWidget(app);
    return tester.element(find.byType(Scaffold));
  }

  test('Her eşyanın kendi anlatımı ve güncel etki yarıçapı var', () {
    final fallback = kindInfo('unknown').pages.first.text;
    for (final kind in [
      ...kGardenKinds.keys,
      ...kShopOnlyKinds.keys,
      ...kWoodKinds.keys,
      ...kCutSpecs.keys
    ]) {
      final pages = kindInfo(kind, level: 3).pages;
      expect(pages.length, inInclusiveRange(1, 2));
      expect(pages.first.text, isNot(fallback), reason: kind);
      for (final page in pages) {
        expect(page.text.trim(), isNotEmpty);
        expect(page.point, isTrue);
      }
      if (kFarmAuras.containsKey(kind)) {
        expect(pages.last.text, contains('${auraRadius(kind, 3)} birim'));
      }
    }
  });

  test('Odun, temizlik ve marangoz bilgisi kural sayılarını izler', () {
    String text(String kind) => kindInfo(kind).pages.last.text;
    for (final e in kCutSpecs.entries) {
      expect(text(e.key), contains('${e.value.xp} aşk puanı'));
      if (e.value.wood > 0) {
        expect(text(e.key), contains('${e.value.wood} odun'));
      }
      if (e.value.cost > 0) {
        expect(text(e.key), contains('${e.value.cost} altına'));
      }
    }
    for (final b in kWoodBuilds) {
      expect(text(b.kind), contains('${b.wood} odun ve ${b.gold} altınla'));
    }
    expect(text('bigPine'), isNot(contains('kesersen')));
  });

  test('Korkuluk bonusu güncel seviyeyi izler', () {
    for (var l = 1; l <= 5; l++) {
      expect(kindInfo('scarecrow', level: l).pages.first.text,
          contains('${scarecrowBonus(l)} ürün'));
    }
  });

  test('Yapı bilgisi kuraldan hesaplanır', () {
    expect(kindInfo('dairy', level: 4).pages.last.text,
        allOf(contains('tereyağı, peynir'), contains('${queueSlots(4)} iş')));
    expect(kindInfo('sheepPen', level: 5).pages.last.text,
        allOf(contains('3 yem'), contains('4 yün'), contains('%32')));
    expect(landBadge(kGardenLandById['meadow'], 'cowShed'), 'Çayır +1 süt');
    expect(landBadge(kGardenLandById['orchard'], 'appleTree'), 'Meyve +1 elma');
  });

  test('Sıfırlama eski kuyruğu ve açık rehberin kaydını iptal eder', () async {
    final store = GuideStore.instance;
    final started = Completer<void>();
    final finish = Completer<bool>();
    final active = store.enqueue('market', () {
      started.complete();
      return finish.future;
    });
    await started.future;
    final queued = store.enqueue('barn', () async => true);
    await store.resetAll();
    finish.complete(true);
    await active;
    expect(await queued, isFalse);
    expect(store.shownThisSession, 0);
    expect(await store.shouldShow('market'), isTrue);
  });

  testWidgets('Seçim çubuğunda i düğmesi Ari çağrısını iletir', (tester) async {
    var count = 0;
    await pumpHost(tester,
        size: const Size(320, 568),
        body: Align(
            alignment: Alignment.bottomCenter,
            child: GardenSelectBar(
                title: 'Korkuluk',
                level: 3,
                onInfo: () => count++,
                subtitle: 'Yükseltiliyor',
                progress: 0.3,
                onRotate: () {},
                actions: [
                  for (int i = 0; i < 3; i++)
                    GardenSelectAction(Icons.add, 'Ekle', () {})
                ],
                onClose: () {})));
    await tester.tap(find.text('i'));
    expect(count, 1);
    expect(tester.getSize(find.byType(GardenSelectBar)).height,
        lessThanOrEqualTo(104));
  });

  for (final size in [const Size(320, 568), const Size(568, 200)]) {
    testWidgets('Ari kota doluyken de tekrar açılır, taşmaz $size',
        (tester) async {
      final ctx = await pumpHost(tester, size: size);
      final store = GuideStore.instance;
      for (final id in ['barn', 'orders']) {
        await store.enqueue(id, () async => true);
      }
      for (final kind in [
        'cropPlot',
        'scarecrow',
        'fountain',
        'apiary',
        'stoneOven',
        'unknown',
        'cropPlot'
      ]) {
        final f = showKindInfo(ctx, kind, level: 3);
        await tester.pumpAndSettle();
        expect(find.text('Ari The Lawyer'), findsOneWidget);
        expect(find.bySemanticsLabel('Rehber Ari The Lawyer'), findsOneWidget);
        for (final label in [
          if (find.text('Devam').evaluate().isNotEmpty) 'Devam',
          'Anladım'
        ]) {
          await tester.ensureVisible(find.text(label));
          await tester.pumpAndSettle();
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        await f;
        expect(find.text('Ari The Lawyer'), findsNothing);
        expect(await store.shouldShow('info.$kind'), isTrue);
      }
      expect(store.shownThisSession, 2);
    });
  }

  test('katalogda 28 rehber var ve sayfalar 1-3 aralığında', () {
    const expectedIds = [
      'clear',
      'wood',
      'carpenter',
      'quickbar',
      'settings',
      'merchant',
      'special_orders',
      'chains',
      'pastry',
      'placement',
      'swipe',
      'queue',
      'animals',
      'visitors',
      'balloon',
      'quests',
      'garden_welcome',
      'lands',
      'lands_bought',
      'market',
      'upgrade',
      'farm_plot',
      'barn',
      'orders',
      'workshop',
      'aura',
      'level_up',
      'notifications',
    ];
    expect(kAllGuides.map((g) => g.id), unorderedEquals(expectedIds));
    for (final g in kAllGuides) {
      expect(g.pages.length, inInclusiveRange(1, 3), reason: g.id);
      expect(guideById(g.id), isNotNull);
    }
  });

  testWidgets('bir kez gösterim, sayfa geçişi ve SharedPreferences kaydı',
      (tester) async {
    final ctx = await pumpHost(tester);

    expect(await GuideStore.instance.shouldShow('garden_welcome'), isTrue);
    final future = showGuide(ctx, 'garden_welcome');
    await tester.pumpAndSettle();

    // İlk sayfa (3 sayfalık rehber): Devam düğmesi görünür.
    expect(find.text('Aşk Bahçesi'), findsOneWidget);
    expect(find.textContaining('Celse açıldı'), findsOneWidget);
    expect(find.text('Devam'), findsOneWidget);
    expect(find.text('Geç'), findsOneWidget);

    // 2. sayfa
    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();
    expect(find.textContaining("Pazar'dan"), findsOneWidget);
    expect(find.text('Devam'), findsOneWidget);

    // 3. (son) sayfa: Anladım düğmesi
    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Üstteki kalp'), findsOneWidget);
    expect(find.text('Anladım'), findsOneWidget);

    // Kapanır ve görüldü olarak kaydedilir.
    await tester.tap(find.text('Anladım'));
    await tester.pumpAndSettle();
    await future;

    expect(find.text('Aşk Bahçesi'), findsNothing);
    expect(await GuideStore.instance.shouldShow('garden_welcome'), isFalse);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('guide.garden_welcome'), isTrue);

    // Aynı rehber bir daha açılmaz.
    await showGuide(ctx, 'garden_welcome');
    await tester.pumpAndSettle();
    expect(find.text('Aşk Bahçesi'), findsNothing);
  });

  testWidgets('Geç düğmesi tüm sayfaları atlar ve görüldü sayar',
      (tester) async {
    final ctx = await pumpHost(tester);
    final future = showGuide(ctx, 'garden_welcome');
    await tester.pumpAndSettle();

    expect(find.text('Geç'), findsOneWidget);
    await tester.tap(find.text('Geç'));
    await tester.pumpAndSettle();
    await future;

    expect(find.text('Aşk Bahçesi'), findsNothing);
    expect(await GuideStore.instance.shouldShow('garden_welcome'), isFalse);
  });

  testWidgets('kuyruk sırayla çalışır ve tek oturumda en çok 2 rehber gösterir',
      (tester) async {
    final ctx = await pumpHost(tester);

    final f1 = showGuide(ctx, 'market');
    final f2 = showGuide(ctx, 'farm_plot');
    final f3 = showGuide(ctx, 'barn');
    await tester.pumpAndSettle();

    // İlk sırada market var; farm_plot henüz açılmadı.
    expect(find.text('Pazar'), findsOneWidget);
    expect(find.text('Tarla'), findsNothing);

    await tester.tap(find.text('Geç'));
    await tester.pumpAndSettle();
    await f1;

    // İkinci sırada farm_plot açıldı.
    expect(find.text('Tarla'), findsOneWidget);
    await tester.tap(find.text('Geç'));
    await tester.pumpAndSettle();
    await f2;
    await f3;

    // Üçüncü rehber (barn) oturum sınırı nedeniyle açılmadı VE görülmedi kaldı!
    expect(find.text('Ambar'), findsNothing);
    expect(await GuideStore.instance.shouldShow('market'), isFalse);
    expect(await GuideStore.instance.shouldShow('farm_plot'), isFalse);
    expect(await GuideStore.instance.shouldShow('barn'), isTrue);
    expect(GuideStore.instance.shownThisSession, 2);

    // Yeni oturumda barn gösterilir.
    GuideStore.instance.resetSession();
    final f4 = showGuide(ctx, 'barn');
    await tester.pumpAndSettle();
    expect(find.text('Ambar'), findsOneWidget);
    await tester.tap(find.text('Geç'));
    await tester.pumpAndSettle();
    await f4;
    expect(await GuideStore.instance.shouldShow('barn'), isFalse);
  });

  testWidgets('resetAll tüm kayıtları ve oturum sayacını sıfırlar',
      (tester) async {
    final ctx = await pumpHost(tester);

    final f1 = showGuide(ctx, 'market');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Geç'));
    await tester.pumpAndSettle();
    await f1;

    final f2 = showGuide(ctx, 'orders');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Geç'));
    await tester.pumpAndSettle();
    await f2;

    expect(await GuideStore.instance.shouldShow('market'), isFalse);
    expect(GuideStore.instance.canShowInSession, isFalse);

    await GuideStore.instance.resetAll();
    expect(await GuideStore.instance.shouldShow('market'), isTrue);
    expect(await GuideStore.instance.shouldShow('orders'), isTrue);
    expect(GuideStore.instance.canShowInSession, isTrue);

    final f3 = showGuide(ctx, 'market');
    await tester.pumpAndSettle();
    expect(find.text('Pazar'), findsOneWidget);
    await tester.tap(find.text('Geç'));
    await tester.pumpAndSettle();
    await f3;
  });

  testWidgets('modal bottom sheet üstünde de görünür ve dokunuşu yutar',
      (tester) async {
    var sheetTapped = false;
    final ctx = await pumpHost(tester);

    unawaited(showModalBottomSheet<void>(
      context: ctx,
      builder: (_) => SizedBox(
        height: 260,
        child: Center(
          child: ElevatedButton(
            onPressed: () => sheetTapped = true,
            child: const Text('Arka Düğme'),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final f = showGuide(ctx, 'farm_plot');
    await tester.pumpAndSettle();

    expect(find.text('Tarla'), findsOneWidget);
    // Arka ekrana dokunmak düğmeyi değil, rehberi ilerletir.
    await tester.tapAt(const Offset(195, 120));
    await tester.pumpAndSettle();
    expect(sheetTapped, isFalse);
    // 2. sayfaya geçti (Anladım).
    expect(find.text('Anladım'), findsOneWidget);
    await tester.tapAt(const Offset(195, 120));
    await tester.pumpAndSettle();
    await f;
    expect(find.text('Tarla'), findsNothing);
  });

  testWidgets(
      'notifications: izin zaten açıksa gösterilmez ama görüldü sayılır',
      (tester) async {
    final ctx = await pumpHost(tester);
    GuideOverlay.pushStateLoader = () async => {
          'connected': true,
          'supported': true,
          'subscribed': true,
          'permission': 'granted',
        };

    await showGuide(ctx, 'notifications');
    await tester.pumpAndSettle();

    expect(find.text('Bildirimler'), findsNothing);
    expect(await GuideStore.instance.shouldShow('notifications'), isFalse);
    expect(GuideStore.instance.shownThisSession, 0);
  });

  testWidgets('notifications: izin kapalıysa Bildirimleri aç düğmesi çalışır',
      (tester) async {
    final ctx = await pumpHost(tester);
    var subscribedCalls = 0;
    GuideOverlay.pushStateLoader = () async => {
          'connected': true,
          'supported': true,
          'subscribed': false,
          'permission': 'default',
        };
    GuideOverlay.pushSubscriber = () async {
      subscribedCalls++;
      return {'subscribed': true, 'permission': 'granted'};
    };

    final f = showGuide(ctx, 'notifications');
    await tester.pumpAndSettle();

    expect(find.text('Bildirimler'), findsOneWidget);
    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();

    expect(find.text('Bildirimleri aç'), findsOneWidget);
    await tester.tap(find.text('Bildirimleri aç'));
    await tester.pumpAndSettle();

    expect(subscribedCalls, 1);
    expect(find.text('Bildirimler açık'), findsOneWidget);

    await tester.tap(find.text('Anladım'));
    await tester.pumpAndSettle();
    await f;
  });

  testWidgets('animasyon açıkken ilk dokunuş yazıyı tamamlar, ikinci ilerletir',
      (tester) async {
    GuideOverlay.debugAnimate = true;
    final ctx = await pumpHost(tester);

    final f = showGuide(ctx, 'upgrade');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    // İlk dokunuş yazıyı hemen tamamlar ama hâlâ 1. sayfada kalır.
    await tester.tapAt(const Offset(195, 200));
    await tester.pump();
    expect(find.text('Devam'), findsOneWidget);

    // İkinci dokunuş 2. sayfaya geçer.
    await tester.tapAt(const Offset(195, 200));
    await tester.pump();
    expect(find.text('Anladım'), findsOneWidget);

    await tester.tap(find.text('Anladım'));
    await tester.pump();
    await f;
  });

  testWidgets('tüm rehber sayfaları 390×844 ekranda taşmadan çizilir',
      (tester) async {
    final ctx = await pumpHost(tester);
    for (final spec in kAllGuides) {
      await GuideStore.instance.resetAll();
      GuideOverlay.pushStateLoader = () async => {
            'connected': true,
            'supported': true,
            'subscribed': false,
            'permission': 'default',
          };
      final f = showGuide(ctx, spec.id);
      await tester.pumpAndSettle();
      for (var i = 0; i < spec.pages.length; i++) {
        expect(tester.takeException(), isNull,
            reason: '${spec.id} sayfa ${i + 1}');
        final label = i == spec.pages.length - 1 ? 'Anladım' : 'Devam';
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      await f;
    }
  });

  testWidgets('PREVIEW=1: build/previews/guide/*.png önizlemelerini üretir',
      (tester) async {
    if (!_previewEnabled) return;
    await _loadFonts();

    Future<void> capture(
      String filename,
      String guideId, {
      int page = 0,
      Widget? backdrop,
    }) async {
      await GuideStore.instance.resetAll();
      GuideOverlay.pushStateLoader = () async => {
            'connected': true,
            'supported': true,
            'subscribed': false,
            'permission': 'default',
          };
      final key = GlobalKey();
      final ctx = await pumpHost(tester, repaintKey: key, body: backdrop);
      final f = filename.startsWith('info_')
          ? showKindInfo(ctx, guideId, level: 3)
          : showGuide(ctx, guideId);
      await tester.pumpAndSettle();
      for (var i = 0; i < page; i++) {
        await tester.tap(find.text('Devam'));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);

      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await boundary.toImage(pixelRatio: 2.0);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        img.dispose();
        final out = File('build/previews/guide/$filename');
        await out.parent.create(recursive: true);
        await out.writeAsBytes(bytes!.buffer.asUint8List());
      });

      await tester.tap(find.text('Geç'));
      await tester.pumpAndSettle();
      await f;
      expect(File('build/previews/guide/$filename').existsSync(), isTrue);
    }

    for (final kind in ['cropPlot', 'scarecrow', 'fountain']) {
      await capture('info_$kind.png', kind);
    }
    await capture(
      'welcome.png',
      'garden_welcome',
      backdrop: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF8CC6E8), Color(0xFF7CB855), Color(0xFF5D963C)],
            stops: [0.0, 0.35, 1.0],
          ),
        ),
        child: const SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'AŞK BAHÇESİ',
                style: TextStyle(
                  fontFamily: 'PixelifySans',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF3A1F12),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await capture(
      'farm_plot.png',
      'farm_plot',
      backdrop: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          height: 440,
          width: double.infinity,
          decoration: const BoxDecoration(
            color: Color(0xFFFFF4DE),
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          padding: const EdgeInsets.all(16),
          child: const Text(
            'Tarla · Sv 1',
            style: TextStyle(
              fontFamily: 'PixelifySans',
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: Color(0xFF402816),
            ),
          ),
        ),
      ),
    );

    for (final id in ['swipe', 'queue', 'animals', 'visitors', 'balloon']) {
      await capture('$id.png', id);
    }
    await capture('quests.png', 'quests', page: 1);
    await capture('info_dairy.png', 'dairy', page: 1);
    await capture('info_cowShed.png', 'cowShed', page: 1);

    await capture(
      'notifications.png',
      'notifications',
      page: 1,
    );
  });
}
