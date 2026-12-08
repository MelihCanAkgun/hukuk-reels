import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hukuk_reels/main.dart';
import 'package:hukuk_reels/core/config/app_config.dart';
import 'package:hukuk_reels/core/services/progress_service.dart';
import 'package:hukuk_reels/features/garden/garden_gifts.dart';
import 'package:hukuk_reels/features/home/home_store.dart';
import 'package:hukuk_reels/features/intro/confidence_gate_screen.dart';
import 'package:hukuk_reels/features/surprise/bouquet_sprite.dart';
import 'package:hukuk_reels/features/surprise/flower_surprise_flow.dart';
import 'package:hukuk_reels/features/surprise/flower_surprise_screen.dart';
import 'package:hukuk_reels/features/surprise/pixel_font.dart';
import 'package:hukuk_reels/features/shell/home_shell.dart';

Future<void> _play(WidgetTester tester, double seconds) async {
  for (var i = 0; i < seconds * 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Sahte sunucu: oyuncu kimliği [m] (null → gruba bağlı değil).
/// Ana sayfadan Aşk Bahçesi'ni açıp [label] hediyesine dokunur.
Future<void> _openGardenGift(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel('Aşk Bahçesi'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester
      .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
  await tester.pump();
  final gift = find.bySemanticsLabel('$label hediyesi');
  await tester.ensureVisible(gift);
  await tester.pump();
  // Tabelanın erişilebilirlik dokunuşu: kedi o an tabelanın önünde dursa
  // da (dokunuş kediye gider) hediye açılır.
  final node = tester.getSemantics(gift);
  node.owner!.performAction(node.id, SemanticsAction.tap);
}

void _setMe(int? m) {
  HomeStore.instance
    ..me = m
    ..call = (action, [data = const {}]) async =>
        m == null ? {'connected': false} : {'connected': true, 'me': m};
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await ProgressService.instance.init();
  });

  // Oyuncu kimliği (testlerde sahte sunucu kimlik döndürmez).
  setUp(() => _setMe(null));

  test('message, glyphs, song and sprite data are consistent', () {
    expect(kFlowerMessageLines.join(' '), kFlowerMessage);
    expect(kFlowerMessage, 'Seni Seviyorum Ve Seni Çok Özledim Güzel Sevgilim');
    for (final ch in '$kFlowerMessage♥'.split('')) {
      expect(kPixelGlyphs.containsKey(ch), isTrue, reason: 'glyph "$ch"');
    }
    for (final g in kPixelGlyphs.values) {
      expect(g.length, kGlyphRows);
      expect(g.every((r) => r.length == g.first.length), isTrue);
    }
    expect(AppConfig.musicTracks, contains(kFlowerSong));
    expect(kBouquetLayers.length, greaterThan(20));
    for (final l in kBouquetLayers) {
      expect(l.left >= 0 && l.top >= 0, isTrue);
      expect(l.top + l.rows.length <= kBouquetH, isTrue);
      for (final row in l.rows) {
        expect(row.length, l.rows.first.length);
        expect(l.left + row.length <= kBouquetW, isTrue);
        for (final ch in row.split('')) {
          expect(ch == '.' || kBouquetPalette.containsKey(ch), isTrue);
        }
      }
    }
  });

  for (final size in const [Size(393, 852), Size(375, 667), Size(320, 568)]) {
    testWidgets('flower plays through on $size and reacts to taps',
        (tester) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = size * 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: FlowerSurpriseScreen()));
      await _play(tester, 6);
      await tester.tapAt(Offset(size.width / 2, size.height * 0.3));
      await _play(tester, 7.5);
      await tester.tapAt(Offset(size.width / 2, size.height * 0.3));
      await tester.tapAt(const Offset(30, 300));
      await _play(tester, 2);
      expect(find.text('bukete dokun 💗'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Kapat'));
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('first launch after update shows the surprise once (ari)',
      (tester) async {
    _setMe(2);
    await ProgressService.instance.setFlowerSurpriseSeen(false);
    await tester.pumpWidget(const HukukReelsApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(ConfidenceGateScreen), findsOneWidget);
    expect(find.textContaining('Sana bir sürprizim var'), findsOneWidget);
    expect(ProgressService.instance.flowerSurpriseSeen, isFalse);
    // Spoiler yok: buket görülmeden bahçede de çıkmaz.
    expect(visibleGardenGifts().any((g) => g.id == 'buket'), isFalse);
    expect(find.textContaining('çiçek'), findsNothing);

    await tester.tap(find.text('Evet 🥰'));
    await _play(tester, 1);
    expect(find.byType(FlowerSurpriseScreen), findsOneWidget);
    expect(ProgressService.instance.flowerSurpriseSeen, isTrue);

    await tester.tap(find.byTooltip('Kapat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(FlowerSurpriseScreen), findsNothing);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.text('Hukuk Reels'), findsOneWidget);
    // Ana menü kök rotadır: sürpriz kapanınca işe yaramaz geri oku kalmasın.
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);

    // Bahçedeki lale buketine dokununca çiçek yeniden açılır.
    await _openGardenGift(tester, 'BUKET');
    await _play(tester, 1);
    expect(find.byType(FlowerSurpriseScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final me in const [1, null]) {
    testWidgets('player $me never sees the surprise gate', (tester) async {
      _setMe(me);
      await ProgressService.instance.setFlowerSurpriseSeen(false);
      await tester.pumpWidget(const HukukReelsApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byType(ConfidenceGateScreen), findsNothing);
      expect(find.textContaining('Sana bir sürprizim var'), findsNothing);
      expect(find.byType(HomeShell), findsOneWidget);
      expect(ProgressService.instance.flowerSurpriseSeen, isFalse);

      // Bahçe yalnız mqcan'a (hediyeleri hazırlayan) görünür.
      await ProgressService.instance.setFlowerSurpriseSeen(true);
      HomeStore.instance.changes.value++;
      await tester.pump();
      expect(find.bySemanticsLabel('Aşk Bahçesi'),
          me == 1 ? findsOneWidget : findsNothing);

      // Sürpriz kapısı kimseye açılmaz; buketi yalnız mqcan açabilir.
      final ctx = tester.element(find.byType(HomeShell));
      if (me == null) unawaited(openFlower(ctx));
      unawaited(showFlowerSurpriseGate(ctx));
      await _play(tester, 1);
      expect(find.byType(FlowerSurpriseScreen), findsNothing);
      expect(find.byType(ConfidenceGateScreen), findsNothing);
      expect(ProgressService.instance.flowerSurpriseSeen, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('surprise waits until the player is known to be ari',
      (tester) async {
    await ProgressService.instance.setFlowerSurpriseSeen(false);
    await tester.pumpWidget(const HukukReelsApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(ConfidenceGateScreen), findsNothing);

    // /home yanıtı sonradan geldi: me == 2.
    _setMe(2);
    HomeStore.instance.changes.value++;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(ConfidenceGateScreen), findsOneWidget);

    // Sonraki güncellemeler sürprizi ikinci kez açmaz.
    HomeStore.instance.changes.value++;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(ConfidenceGateScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
