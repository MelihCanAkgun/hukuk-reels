import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/services/progress_service.dart';
import 'package:hukuk_reels/features/reels/widgets/music_button.dart';
import 'package:hukuk_reels/features/surprise/butterfly_poem.dart';
import 'package:hukuk_reels/features/surprise/butterfly_poem_screen.dart';
import 'package:hukuk_reels/features/surprise/typewriter_poem.dart';
import 'package:hukuk_reels/features/surprise/valley_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _chipText = '🎵 Şarkı için ekrana dokun';
const _lastLine = 'Sen gidince benden de gidiyor, beni ben yapanlar.';

Future<void> _play(WidgetTester tester, Duration d) async {
  final steps = d.inMilliseconds ~/ 100;
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Ana sayfadan şiir sayfasını route olarak açar.
Future<void> _open(WidgetTester tester, {bool musicFallback = true}) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ButterflyPoemScreen(musicFallback: musicFallback),
            )),
            child: const Text('ana sayfa'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('ana sayfa'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

bool _hasText(WidgetTester tester, String s) => tester
    .widgetList<RichText>(find.byType(RichText))
    .any((r) => r.text.toPlainText().contains(s));

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await ProgressService.instance.init();
  });

  void setPhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('açılınca vadi, daktilo şiir ve müzik düğmesi var',
      (tester) async {
    setPhone(tester);
    await _open(tester);
    expect(find.byType(ValleyBackground), findsOneWidget);
    expect(find.byType(TypewriterPoem), findsOneWidget);
    expect(find.byType(MusicButton), findsOneWidget);
    expect(find.byTooltip('Kapat'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('şiir sonuna kadar yazılır', (tester) async {
    setPhone(tester);
    await _open(tester);
    final total = TypewriterSchedule(kButterflyPoem).totalDuration;
    await _play(tester, total + const Duration(seconds: 3));
    expect(_hasText(tester, _lastLine), isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('müzik çalmıyorsa yedek çip çıkar, dokununca kaybolur',
      (tester) async {
    setPhone(tester);
    await _open(tester);
    expect(find.text(_chipText), findsNothing);
    await _play(tester, const Duration(milliseconds: 1200));
    expect(find.text(_chipText), findsOneWidget);

    await tester.tapAt(const Offset(200, 300));
    await tester.pump();
    await _play(tester, const Duration(milliseconds: 300));
    expect(find.text(_chipText), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('musicFallback false ise çip hiç görünmez', (tester) async {
    setPhone(tester);
    await _open(tester, musicFallback: false);
    await _play(tester, const Duration(seconds: 3));
    expect(find.text(_chipText), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('kapat düğmesi sayfayı kapatır', (tester) async {
    setPhone(tester);
    await _open(tester);
    await _play(tester, const Duration(milliseconds: 1500));
    expect(find.text(_chipText), findsOneWidget);
    await tester.tap(find.byTooltip('Kapat'));
    await tester.pump();
    await _play(tester, const Duration(milliseconds: 600));
    expect(find.byType(ButterflyPoemScreen), findsNothing);
    expect(find.text('ana sayfa'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
