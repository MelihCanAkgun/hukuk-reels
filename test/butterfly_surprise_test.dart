import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hukuk_reels/main.dart';
import 'package:hukuk_reels/core/services/progress_service.dart';
import 'package:hukuk_reels/features/home/home_store.dart';
import 'package:hukuk_reels/features/intro/confidence_gate_screen.dart';
import 'package:hukuk_reels/features/shell/home_shell.dart';
import 'package:hukuk_reels/features/surprise/butterfly_overlay.dart';
import 'package:hukuk_reels/features/surprise/butterfly_poem_screen.dart';
import 'package:hukuk_reels/features/surprise/butterfly_surprise_flow.dart';

/// Katman kare başına en çok 50 ms ilerler (dt sınırı); bu yüzden 50 ms'lik
/// adımlarla pump edilir, böylece geçen süre = katmanın gördüğü süre.
Future<void> _play(WidgetTester tester, double seconds) async {
  for (var i = 0; i < seconds * 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Sahte sunucu: oyuncu kimliği [m] (null → gruba bağlı değil).
void _setMe(int? m) {
  HomeStore.instance
    ..me = m
    ..call = (action, [data = const {}]) async =>
        m == null ? {'connected': false} : {'connected': true, 'me': m};
}

/// Uygulamayı açar ve açılış denetimlerinin bitmesini bekler.
Future<void> _launch(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(393, 852);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const HukukReelsApp());
  await tester.pump();
  await _play(tester, 1);
}

void main() {
  final progress = ProgressService.instance;
  final hit = find.byKey(kButterflyHitKey);

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await progress.init();
  });

  // Her test temiz başlar: sıra bağımsız, oyuncu henüz bilinmiyor.
  setUp(() async {
    _setMe(null);
    await progress.setFlowerSurpriseSeen(false);
    await progress.setButterflySurpriseSeen(false);
  });

  testWidgets('mqcan (player 1) sees the butterfly but never the flower',
      (tester) async {
    _setMe(1);
    await progress.setFlowerSurpriseSeen(false);
    await _launch(tester);
    expect(find.byType(ConfidenceGateScreen), findsNothing);
    expect(hit, findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.tap(hit);
      await _play(tester, 0.3);
    }
    await _play(tester, 1.5);
    expect(find.byType(ButterflyPoemScreen), findsOneWidget);
    expect(progress.butterflySurpriseSeen, isTrue);
    expect(progress.flowerSurpriseSeen, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final me in const [null]) {
    testWidgets('player $me never sees the butterfly or its button',
        (tester) async {
      _setMe(me);
      await progress.setFlowerSurpriseSeen(true);
      await _launch(tester);
      await _play(tester, 12);
      expect(find.byType(HomeShell), findsOneWidget);
      expect(hit, findsNothing);
      expect(find.byType(ButterflyPoemScreen), findsNothing);
      expect(progress.butterflySurpriseSeen, isFalse);

      // Bayrak true olsa da 🦋 düğmesi gizli kalır.
      await progress.setButterflySurpriseSeen(true);
      HomeStore.instance.changes.value++;
      await tester.pump();
      expect(find.bySemanticsLabel('Kelebeğin şiiri'), findsNothing);
      expect(find.text('🦋'), findsNothing);

      // Doğrudan açma denemesi de bir şey göstermez.
      final ctx = tester.element(find.byType(HomeShell));
      unawaited(openButterflyPoem(ctx));
      unawaited(showButterflySurprise(ctx));
      await _play(tester, 1);
      expect(hit, findsNothing);
      expect(find.byType(ButterflyPoemScreen), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('ari: catching the butterfly with 3 taps opens the poem',
      (tester) async {
    _setMe(2);
    await progress.setFlowerSurpriseSeen(true);
    await _launch(tester);
    expect(hit, findsOneWidget);
    expect(find.byType(ConfidenceGateScreen), findsNothing);
    expect(progress.butterflySurpriseSeen, isFalse);
    expect(
        find.bySemanticsLabel('Kelebeğin şiiri'), findsNothing); // spoiler yok

    for (var i = 0; i < 3; i++) {
      await tester.tap(hit);
      await _play(tester, 0.3);
    }
    await _play(tester, 1.5);
    expect(find.byType(ButterflyPoemScreen), findsOneWidget);
    expect(hit, findsNothing);
    expect(progress.butterflySurpriseSeen, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('ari: untouched butterfly times out into the poem',
      (tester) async {
    _setMe(2);
    await progress.setFlowerSurpriseSeen(true);
    await _launch(tester);
    expect(hit, findsOneWidget);

    await _play(tester, 9);
    expect(find.byType(ButterflyPoemScreen), findsNothing);
    expect(progress.butterflySurpriseSeen, isFalse);
    await _play(tester, 1.5 + 1.5);
    expect(find.byType(ButterflyPoemScreen), findsOneWidget);
    expect(progress.butterflySurpriseSeen, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('seen butterfly does not return; the button reopens the poem',
      (tester) async {
    _setMe(2);
    await progress.setFlowerSurpriseSeen(true);
    await progress.setButterflySurpriseSeen(true);
    await _launch(tester);
    await _play(tester, 12);
    expect(hit, findsNothing);
    expect(find.byType(ButterflyPoemScreen), findsNothing);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.text('🦋'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Kelebeğin şiiri'));
    await _play(tester, 1);
    expect(find.byType(ButterflyPoemScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('long press on the butterfly button resets the surprise',
      (tester) async {
    _setMe(2);
    await progress.setFlowerSurpriseSeen(true);
    await progress.setButterflySurpriseSeen(true);
    await _launch(tester);

    await tester.longPress(find.bySemanticsLabel('Kelebeğin şiiri'));
    await _play(tester, 0.5);
    expect(progress.butterflySurpriseSeen, isFalse);
    expect(
        find.text(
            'Kelebek sıfırlandı: uygulama yeniden açılınca gösterilecek.'),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('unseen flower comes first; the butterfly never joins it',
      (tester) async {
    _setMe(2);
    await _launch(tester);
    expect(find.byType(ConfidenceGateScreen), findsOneWidget);
    expect(hit, findsNothing);

    await _play(tester, 12);
    expect(find.byType(ConfidenceGateScreen), findsOneWidget);
    expect(hit, findsNothing);
    expect(find.byType(ButterflyPoemScreen), findsNothing);
    expect(progress.flowerSurpriseSeen, isFalse);
    expect(progress.butterflySurpriseSeen, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('surprise waits until the player is known to be ari',
      (tester) async {
    await progress.setFlowerSurpriseSeen(true);
    await _launch(tester);
    expect(hit, findsNothing);

    // /home yanıtı sonradan geldi: me == 2.
    _setMe(2);
    HomeStore.instance.changes.value++;
    await tester.pump();
    await _play(tester, 1);
    expect(hit, findsOneWidget);

    // Sonraki güncellemeler kelebeği ikinci kez başlatmaz.
    HomeStore.instance.changes.value++;
    await tester.pump();
    await _play(tester, 1);
    expect(hit, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a cancelled butterfly is not counted as seen', (tester) async {
    _setMe(2);
    await progress.setFlowerSurpriseSeen(true);
    await _launch(tester);
    expect(hit, findsOneWidget);
    await tester.tap(hit);
    await _play(tester, 0.3);

    // Uygulama kapanır: katman ağaçtan düşer.
    await tester.pumpWidget(const SizedBox());
    await _play(tester, 1);
    expect(hit, findsNothing);
    expect(find.byType(ButterflyPoemScreen), findsNothing);
    expect(progress.butterflySurpriseSeen, isFalse);
    expect(tester.takeException(), isNull);
  });
}
