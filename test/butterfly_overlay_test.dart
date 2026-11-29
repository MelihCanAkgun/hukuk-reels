import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/surprise/butterfly_overlay.dart';

void main() {
  late int buttonPresses;
  late int caughtCalls;
  ButterflyOutcome? result;

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    buttonPresses = 0;
    caughtCalls = 0;
    result = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => buttonPresses++,
              child: const Text('altta'),
            ),
          ),
        ),
      ),
    );
  }

  void startOverlay(WidgetTester tester, {int catchTaps = 3}) {
    showButterflyOverlay(
      tester.element(find.byType(Scaffold)),
      onCaught: () => caughtCalls++,
      catchTaps: catchTaps,
    ).then((value) => result = value);
  }

  // Katman kare başına en çok 50 ms ilerler (dt sınırı); bu yüzden 50 ms'lik
  // adımlarla pump edilir, böylece geçen süre = katmanın gördüğü süre.
  Future<void> advance(WidgetTester tester, double seconds) async {
    final steps = (seconds * 20).round();
    for (var i = 0; i < steps; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  final hit = find.byKey(kButterflyHitKey);

  testWidgets('3 dokunuşta yakalanır, onCaught tam 1 kez çağrılır',
      (tester) async {
    await pumpApp(tester);
    startOverlay(tester);
    await advance(tester, 2);
    expect(hit, findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await tester.tap(hit);
      expect(caughtCalls, i == 2 ? 1 : 0);
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(caughtCalls, 1);

    await advance(tester, 1.2);
    expect(result, ButterflyOutcome.caught);
    expect(hit, findsNothing);
    expect(caughtCalls, 1);
  });

  testWidgets('dokunulmazsa 10 sn sonra timedOut, onCaught çağrılmaz',
      (tester) async {
    await pumpApp(tester);
    startOverlay(tester);
    await advance(tester, 10);
    await advance(tester, 1.2);
    expect(result, ButterflyOutcome.timedOut);
    expect(caughtCalls, 0);
    expect(hit, findsNothing);
  });

  testWidgets('katman dokunuşları yutmaz: alttaki buton çalışır',
      (tester) async {
    await pumpApp(tester);
    startOverlay(tester);
    await advance(tester, 1.5);

    final buttonCenter = tester.getCenter(find.byType(ElevatedButton));
    // Kelebek butondan uzaklaşana dek ilerle (hedef butonu örtmesin).
    for (var i = 0;
        i < 60 && (tester.getCenter(hit) - buttonCenter).distance < 120;
        i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect((tester.getCenter(hit) - buttonCenter).distance, greaterThan(120));

    await tester.tap(find.byType(ElevatedButton));
    expect(buttonPresses, 1);
    expect(result, isNull);

    await advance(tester, 10);
    await advance(tester, 1.2);
    expect(result, ButterflyOutcome.timedOut);
  });

  testWidgets('çıkış animasyonunda ek dokunuş onCaught sayısını artırmaz',
      (tester) async {
    await pumpApp(tester);
    startOverlay(tester, catchTaps: 2);
    await advance(tester, 2);

    await tester.tap(hit);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(hit);
    expect(caughtCalls, 1);

    // Çıkış sürerken (0.75 sn) yeniden dokun.
    await tester.pump(const Duration(milliseconds: 200));
    expect(hit, findsOneWidget);
    await tester.tap(hit);
    await tester.tap(hit);
    expect(caughtCalls, 1);

    await advance(tester, 1.2);
    expect(result, ButterflyOutcome.caught);
    expect(caughtCalls, 1);
  });

  testWidgets('arka plandan dönüş (büyük dt) zamanı zıplatmaz', (tester) async {
    await pumpApp(tester);
    startOverlay(tester);
    await advance(tester, 1);

    await tester.pump(const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 100));
    expect(result, isNull);
    expect(hit, findsOneWidget);

    // Kalan ~9 sn normal ilerleyince zaman aşımı olur.
    await advance(tester, 9.2);
    await advance(tester, 1.2);
    expect(result, ButterflyOutcome.timedOut);
    expect(hit, findsNothing);
  });

  testWidgets('katman dışarıdan düşerse cancelled döner', (tester) async {
    await pumpApp(tester);
    startOverlay(tester);
    await advance(tester, 1);
    expect(result, isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(result, ButterflyOutcome.cancelled);
    expect(caughtCalls, 0);
  });

  testWidgets('Overlay yoksa hemen cancelled döner', (tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      Builder(builder: (context) {
        captured = context;
        return const SizedBox();
      }),
    );
    expect(await showButterflyOverlay(captured), ButterflyOutcome.cancelled);
  });
}
