import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/game/yumak_rules.dart';
import 'package:hukuk_reels/features/game/yumak_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _run(WidgetTester tester, Duration d,
    {void Function()? each}) async {
  final n = d.inMilliseconds * 60 ~/ 1000;
  for (var i = 0; i < n; i++) {
    each?.call();
    await tester.pump(const Duration(microseconds: 16667));
  }
}

void main() {
  group('kurallar', () {
    test('her halkada boşluk ve en az 3 güvenli keçe var', () {
      for (var seed = 0; seed < 40; seed++) {
        final level = YumakLevel(seed);
        for (var i = 0; i < 300; i++) {
          final r = level.ring(i);
          expect(r.cells.length, kYumakSectors);
          expect(r.cells.contains(YumakCell.gap), isTrue, reason: 's$seed r$i');
          expect(r.cells.where((c) => c == YumakCell.felt).length,
              greaterThanOrEqualTo(3),
              reason: 's$seed r$i');
        }
      }
    });

    test('boşluğun altına (salınım payıyla) salatalık konmaz', () {
      for (var seed = 0; seed < 40; seed++) {
        final level = YumakLevel(seed);
        for (var i = 1; i < 300; i++) {
          final a = level.ring(i - 1), b = level.ring(i);
          final m = 1 + ((a.spinAmp + b.spinAmp) / kYumakSectorAngle).ceil();
          for (var s = 0; s < kYumakSectors; s++) {
            if (a.cells[s] != YumakCell.gap) continue;
            for (var d = -m; d <= m; d++) {
              expect(
                  b.cells[(s + d) % kYumakSectors], isNot(YumakCell.cucumber),
                  reason: 's$seed r$i d$s');
            }
          }
        }
      }
    });

    test('başta salatalık yok, derinde var; zorluk artar', () {
      final level = YumakLevel(7);
      for (var i = 0; i < 3; i++) {
        expect(level.ring(i).cells.contains(YumakCell.cucumber), isFalse);
      }
      int cukes(int from, int to) => [
            for (var i = from; i < to; i++)
              level.ring(i).cells.where((c) => c == YumakCell.cucumber).length
          ].fold(0, (a, b) => a + b);
      expect(cukes(60, 100), greaterThan(cukes(3, 43)));
      expect([for (var i = 0; i < 25; i++) level.ring(i).spinAmp],
          everyElement(0));
    });

    test('boşluklar sık sık hizalı: kombo zincirleri mümkün', () {
      var aligned = 0, total = 0;
      for (var seed = 0; seed < 20; seed++) {
        final lv = YumakLevel(seed);
        for (var n = 1; n < 100; n++) {
          final a = lv.ring(n - 1), b = lv.ring(n);
          if (a.spinAmp != 0 || b.spinAmp != 0) continue;
          total++;
          final overlap = [
            for (var s = 0; s < kYumakSectors; s++)
              a.cells[s] == YumakCell.gap && b.cells[s] == YumakCell.gap
          ].any((x) => x);
          if (overlap) aligned++;
        }
      }
      // Rastgele olsaydı ~%25 civarı; hizalama bunu belirgin artırır.
      expect(aligned / total, greaterThan(0.45));
    });

    test('boşluklar ilerledikçe kademeli daralır', () {
      double avg(int n) =>
          [for (var i = 0; i < 100; i++) yumakGapWidth(n, i / 100)]
              .fold(0, (a, b) => a + b) /
          100;
      expect(avg(0), 3);
      expect(avg(14), 3);
      expect(avg(20), greaterThan(avg(50)));
      expect(avg(50), greaterThanOrEqualTo(2));
      expect(avg(90), 2);
      // 120'den önce tek dilimlik boşluk yok; sonra yavaşça ve en çok %35.
      for (var n = 0; n < 120; n++) {
        for (var i = 0; i < 100; i++) {
          expect(yumakGapWidth(n, i / 100), greaterThanOrEqualTo(2));
        }
      }
      expect(avg(200), greaterThan(avg(2000)));
      expect(avg(5000), closeTo(1.65, 0.01));
    });

    test('aynı tohum aynı kule', () {
      final a = YumakLevel(42), b = YumakLevel(42);
      for (var i = 0; i < 100; i++) {
        expect(a.ring(i).cells, b.ring(i).cells);
      }
    });

    test('öndeki dilim kule dönüşüyle değişir', () {
      final r = YumakRing(1, [
        YumakCell.gap,
        for (var i = 1; i < kYumakSectors; i++) YumakCell.felt,
      ]);
      expect(r.frontCell(-0.2, 0), YumakCell.gap); // açı 0.2 → dilim 0
      expect(r.frontCell(0.2, 0), YumakCell.felt); // açı −0.2 → dilim 11
      expect(r.frontSector(-(kYumakSectorAngle * 5.5), 0), 5);
    });

    test('puan: aşama tabanı × kombo', () {
      expect(yumakPoints(1, 0), 1);
      expect(yumakPoints(3, 0), 3);
      expect(yumakPoints(2, 2), 6);
      expect(yumakPoints(0, 1), 2);
    });

    test('ikinci şans salatalıkları keçeye çevirir', () {
      final r = YumakRing(5, [
        YumakCell.cucumber,
        YumakCell.gap,
        for (var i = 2; i < kYumakSectors; i++) YumakCell.felt,
      ])
        ..defuse();
      expect(r.cells.contains(YumakCell.cucumber), isFalse);
      expect(r.cells[1], YumakCell.gap);
    });

    test('5 tema, aşamalar döner', () {
      expect(kYumakThemes.length, 5);
      expect(yumakTheme(5).name, yumakTheme(0).name);
    });
  });

  group('oyun', () {
    setUpAll(() {
      SharedPreferences.setMockInitialValues({});
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .allMessagesHandler = (channel, handler, message) async {
        if (channel.startsWith('com.ryanheise')) {
          return const StandardMethodCodec()
              .encodeSuccessEnvelope(<String, dynamic>{});
        }
        return handler?.call(message);
      };
    });

    Future<dynamic> open(WidgetTester tester,
        {Size size = const Size(390, 844), double dpr = 3}) async {
      tester.view.devicePixelRatio = dpr;
      tester.view.physicalSize = size * dpr;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: YumakScreen()));
      await _run(tester, const Duration(milliseconds: 200));
      return tester.state(find.byType(YumakScreen));
    }

    testWidgets('hazırda yumak ilk halkada seker, düşmez', (tester) async {
      final state = await open(tester);
      expect(state.phaseName, 'ready');
      await _run(tester, const Duration(seconds: 3));
      expect(state.phaseName, 'ready');
      expect(state.ballY as double, lessThan(1));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('otopilot halkalardan düşer, puan ve kombo toplar',
        (tester) async {
      final state = await open(tester);
      state.debugStart();
      await _run(tester, const Duration(seconds: 25),
          each: () => state.autopilot());
      expect(state.phaseName, 'playing');
      expect(state.rings as int, greaterThanOrEqualTo(20));
      expect(state.score as int, greaterThanOrEqualTo(state.rings as int));
      expect(state.maxCombo as int, greaterThanOrEqualTo(1));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('salatalığa değince ikinci şans, sonra bitiş paneli',
        (tester) async {
      final state = await open(tester);
      state.debugStart();
      // Önce puan topla (ikinci şans skor > 0 ister), sonra salatalık ara.
      await _run(tester, const Duration(seconds: 6),
          each: () => state.autopilot());
      await _run(tester, const Duration(seconds: 30), each: () {
        if (state.phaseName == 'playing') state.autopilot(die: true);
      });
      expect(state.phaseName, 'dying');
      await _run(tester, const Duration(milliseconds: 1200));
      expect(find.text('Bir şansın daha!'), findsOneWidget);
      state.debugRevive();
      await _run(tester, const Duration(milliseconds: 300));
      expect(state.phaseName, 'playing');
      await _run(tester, const Duration(seconds: 30), each: () {
        if (state.phaseName == 'playing') state.autopilot(die: true);
      });
      await _run(tester, const Duration(milliseconds: 1500));
      expect(state.phaseName, 'over');
      expect(find.byKey(const ValueKey('yumak-over')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    for (final size in const [
      Size(320, 568),
      Size(390, 844),
      Size(1280, 800)
    ]) {
      testWidgets('ekran $size taşmadan çizilir', (tester) async {
        final state = await open(tester, size: size, dpr: 2);
        state.debugStart();
        await _run(tester, const Duration(seconds: 4),
            each: () => state.autopilot());
        expect(tester.takeException(), isNull);
        expect((state.px as double), greaterThanOrEqualTo(2));
        await tester.pumpWidget(const SizedBox());
      });
    }
  });
}
