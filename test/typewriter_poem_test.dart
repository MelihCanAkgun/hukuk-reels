import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/surprise/butterfly_poem.dart';
import 'package:hukuk_reels/features/surprise/typewriter_poem.dart';

const List<String> _expectedLines = [
  'Vedalar çok zor oluyor,',
  'Tüm veda saydıklarım seninle olanlar.',
  'Elin elimden çekilince bir mevsim kuruyor,',
  'Ardından sararıp dökülüyor bütün zamanlar.',
  'Sen gidince sesin perdelerde uyuyor,',
  'Geride bir ben kalıyorum, bir de gemisiz limanlar.',
  'Kokun yastığımda hâlâ seni soruyor,',
  'Sensiz, kalabalığında bile ıssız bütün meydanlar.',
  'Bir bakışınla içimde kurumuş bir nehir doluyor,',
  'Senden önce bilmezdim, bir kalbe sığarmış tufanlar.',
  'Adın dilimde bir dua gibi büyüyor,',
  'Dokunuşun yıllardır aradığım dermanlar.',
  'Her vedayı tespih tanesi gibi kalbim tutuyor,',
  'Çekip duruyorum, bitmiyor sensiz geçen anlar.',
  'Çünkü her gidişinde bir yanım da yola koyuluyor,',
  'Sen gidince benden de gidiyor, beni ben yapanlar.',
];

/// Bir koşulun ilk kez sağlandığı anı (1 ms çözünürlükle) ikili aramayla bulur.
Duration _firstTime(Duration hi, bool Function(Duration t) predicate) {
  var loUs = 0;
  var hiUs = hi.inMicroseconds;
  while (loUs < hiUs) {
    final midUs = (loUs + hiUs) >> 1;
    if (predicate(Duration(microseconds: midUs))) {
      hiUs = midUs;
    } else {
      loUs = midUs + 1;
    }
  }
  return Duration(microseconds: loUs);
}

Future<void> _pumpFor(WidgetTester tester, Duration total) async {
  const step = Duration(milliseconds: 100);
  var remaining = total;
  while (remaining > Duration.zero) {
    final dt = remaining < step ? remaining : step;
    await tester.pump(dt);
    remaining -= dt;
  }
}

void main() {
  group('kButterflyPoem', () {
    test('başlık, kıta yapısı, tüm satırlar ve UTF-8 karakterler birebir doğru',
        () {
      expect(kButterflyPoem.title, 'bir veda bin ömür');
      expect(kButterflyPoem.stanzas.length, 4);
      for (final stanza in kButterflyPoem.stanzas) {
        expect(stanza.length, 4);
      }
      expect(kButterflyPoem.lines.length, 16);
      expect(kButterflyPoem.lines[0], 'Vedalar çok zor oluyor,');
      expect(kButterflyPoem.lines[6], 'Kokun yastığımda hâlâ seni soruyor,');
      expect(
        kButterflyPoem.lines[15],
        'Sen gidince benden de gidiyor, beni ben yapanlar.',
      );
      expect(kButterflyPoem.lines, equals(_expectedLines));

      // 'hâlâ' içindeki şapkalı â karakterleri tek kod noktası (U+00E2) olmalı.
      final line6 = kButterflyPoem.lines[6];
      expect(
        line6.runes.where((r) => r == 0x00E2).length,
        2,
      );
      expect(line6.runes.contains(0x0302), isFalse);
    });
  });

  group('TypewriterSchedule', () {
    test('stateAt başlangıçta boş, totalDuration anında tamamen bitmiş olur',
        () {
      final schedule = TypewriterSchedule(kButterflyPoem);

      final start = schedule.stateAt(Duration.zero);
      expect(start.titleChars, 0);
      expect(start.lineChars, List<int>.filled(16, 0));
      expect(start.activeLine, -1);
      expect(start.typing, isFalse);
      expect(start.finished, isFalse);

      final end = schedule.stateAt(schedule.totalDuration);
      expect(end.titleChars, kButterflyPoem.title.characters.length);
      expect(
        end.lineChars,
        [for (final l in kButterflyPoem.lines) l.characters.length],
      );
      expect(end.activeLine, 15);
      expect(end.typing, isFalse);
      expect(end.finished, isTrue);
    });

    test('50 ms adımlarla toplam görünen karakter sayısı hiç azalmaz', () {
      final schedule = TypewriterSchedule(kButterflyPoem);
      var prevTotal = 0;
      const step = Duration(milliseconds: 50);
      final limit = schedule.totalDuration + const Duration(milliseconds: 200);

      for (var t = Duration.zero; t <= limit; t += step) {
        final s = schedule.stateAt(t);
        final total = s.titleChars + s.lineChars.fold<int>(0, (a, b) => a + b);
        expect(total, greaterThanOrEqualTo(prevTotal));
        prevTotal = total;
      }
    });

    test('başlık bitmeden ilk satır başlamaz ve arada en az titlePause bulunur',
        () {
      final schedule = TypewriterSchedule(kButterflyPoem);
      final titleLen = kButterflyPoem.title.characters.length;
      final titleEnd = _firstTime(
        schedule.totalDuration,
        (t) => schedule.stateAt(t).titleChars == titleLen,
      );

      // Başlık bitmeden önce hiçbir satır başlamamış olmalı.
      final beforeTitleEnd = schedule.stateAt(
        titleEnd - const Duration(milliseconds: 1),
      );
      expect(beforeTitleEnd.titleChars, lessThan(titleLen));
      expect(beforeTitleEnd.lineChars.every((c) => c == 0), isTrue);

      final firstLineStart = schedule.lineStartsAt(0);
      expect(
        firstLineStart - titleEnd,
        greaterThanOrEqualTo(schedule.titlePause),
      );

      // Başlık bittikten hemen sonra duraklama aşamasındayız.
      final duringTitlePause = schedule.stateAt(
        titleEnd + const Duration(milliseconds: 100),
      );
      expect(duringTitlePause.titleChars, titleLen);
      expect(duringTitlePause.lineChars[0], 0);
      expect(duringTitlePause.activeLine, -1);
      expect(duringTitlePause.typing, isFalse);
    });

    test('kıta arası duraklama >= stanzaPause, kıta içi fark < stanzaPause',
        () {
      final schedule = TypewriterSchedule(kButterflyPoem);
      final lines = kButterflyPoem.lines;

      Duration lineEnd(int idx) {
        final len = lines[idx].characters.length;
        return _firstTime(
          schedule.totalDuration,
          (t) => schedule.stateAt(t).lineChars[idx] == len,
        );
      }

      // 3. indeksli satır (1. kıtanın son satırı) → 4. indeksli satır (2. kıta).
      final line3End = lineEnd(3);
      final stanzaGap = schedule.lineStartsAt(4) - line3End;
      expect(stanzaGap, greaterThanOrEqualTo(schedule.stanzaPause));

      // Aynı kıtadaki satır geçişleri kıta duraklamasından kısa olmalı.
      for (final i in const [0, 1, 2, 4, 5, 6, 8, 9, 10, 12, 13, 14]) {
        final intraGap = schedule.lineStartsAt(i + 1) - lineEnd(i);
        expect(
          intraGap,
          lessThan(schedule.stanzaPause),
          reason: 'Satır $i -> ${i + 1} geçişi kıta içi olmalı',
        );
      }
    });

    test('varsayılan ayarlarla totalDuration 25–45 saniye arasındadır', () {
      final schedule = TypewriterSchedule(kButterflyPoem);
      expect(
        schedule.totalDuration,
        greaterThanOrEqualTo(const Duration(seconds: 25)),
      );
      expect(
        schedule.totalDuration,
        lessThanOrEqualTo(const Duration(seconds: 45)),
      );
    });
  });

  group('TypewriterPoem widget', () {
    testWidgets(
        '390x844 ekranda baştan sona yazar, onFinished 1 kez çağrılır ve tüm metin görünür',
        (tester) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(390, 844) * 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final schedule = TypewriterSchedule(kButterflyPoem);
      var finishCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TypewriterPoem(
              poem: kButterflyPoem,
              schedule: schedule,
              onFinished: () => finishCount++,
            ),
          ),
        ),
      );

      // Başlangıç gecikmesi öncesinde henüz satırlar ağaçta olmamalı.
      expect(find.byWidgetPredicate((w) => w is RichText), findsNothing);

      await _pumpFor(
        tester,
        schedule.totalDuration + const Duration(seconds: 3),
      );

      expect(finishCount, 1);
      expect(tester.takeException(), isNull);

      final richTexts = tester.widgetList<RichText>(
        find.byWidgetPredicate((w) => w is RichText),
      );
      final combined = richTexts.map((r) => r.text.toPlainText()).join('\n');

      expect(combined, contains(kButterflyPoem.title));
      for (final line in kButterflyPoem.lines) {
        expect(combined, contains(line));
      }

      // Erişilebilirlik etiketi başlık ve tüm şiiri barındırır.
      final semantics = tester.widget<Semantics>(
        find.descendant(
          of: find.byType(TypewriterPoem),
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.label != null,
          ),
        ),
      );
      expect(semantics.properties.label, contains(kButterflyPoem.title));
      expect(semantics.properties.label, contains(kButterflyPoem.lines.last));

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('autoStart: false iken 2 sn bekler, start() sonrası ilerler',
        (tester) async {
      final key = GlobalKey<TypewriterPoemState>();
      final schedule = TypewriterSchedule(kButterflyPoem);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TypewriterPoem(
              key: key,
              poem: kButterflyPoem,
              schedule: schedule,
              autoStart: false,
            ),
          ),
        ),
      );

      expect(key.currentState!.started, isFalse);

      // 2 saniye geçmesine rağmen hâlâ hiçbir satır/başlık yazılmamış olmalı.
      await _pumpFor(tester, const Duration(seconds: 2));
      expect(find.byWidgetPredicate((w) => w is RichText), findsNothing);
      expect(key.currentState!.started, isFalse);

      // start() çağrıldıktan sonra ilerlemeye başlar.
      key.currentState!.start();
      expect(key.currentState!.started, isTrue);

      await _pumpFor(
        tester,
        schedule.lineStartsAt(0) + const Duration(milliseconds: 500),
      );

      final richTexts = tester.widgetList<RichText>(
        find.byWidgetPredicate((w) => w is RichText),
      );
      expect(richTexts, isNotEmpty);
      final combinedWithCursor =
          richTexts.map((r) => r.text.toPlainText()).join('\n');
      final combinedPlain = richTexts
          .map((r) => r.text.toPlainText(includePlaceholders: false))
          .join('\n');
      expect(combinedWithCursor, contains('\uFFFC'));
      expect(combinedPlain, contains(kButterflyPoem.title));
      expect(combinedPlain, contains(kButterflyPoem.lines.first));
      // Henüz başlamamış kıtalar ağaçta olmamalı.
      expect(combinedPlain, isNot(contains(kButterflyPoem.lines[4])));

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets(
        'içerik uzadıkça otomatik kaydırır ve bitiş sonrası imleç silinir',
        (tester) async {
      // Küçük yükseklik: şiir kesinlikle dikey kaydırma gerektirir.
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const Size(320, 360) * 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final schedule = TypewriterSchedule(kButterflyPoem);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TypewriterPoem(
              poem: kButterflyPoem,
              schedule: schedule,
            ),
          ),
        ),
      );

      await _pumpFor(
        tester,
        schedule.totalDuration + const Duration(seconds: 3),
      );

      final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(scrollable.position.maxScrollExtent, greaterThan(0));
      expect(
        scrollable.position.pixels,
        closeTo(scrollable.position.maxScrollExtent, 1.0),
      );

      // Bitişten 2+ sn sonra imleç tamamen kalkmış olmalı.
      final richTexts = tester.widgetList<RichText>(
        find.byWidgetPredicate((w) => w is RichText),
      );
      final combined = richTexts.map((r) => r.text.toPlainText()).join('\n');
      expect(combined, isNot(contains('\uFFFC')));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
    });
  });
}
