import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/surprise/butterfly_sprite.dart';

int _countFilled(List<String> frame) {
  var count = 0;
  for (final row in frame) {
    for (var i = 0; i < row.length; i++) {
      if (row[i] != '.') count++;
    }
  }
  return count;
}

int _countChar(List<String> frame, String ch) {
  var count = 0;
  for (final row in frame) {
    for (var i = 0; i < row.length; i++) {
      if (row[i] == ch) count++;
    }
  }
  return count;
}

void main() {
  group('kButterflyFrames ve palet', () {
    test('4 kare bulunur ve tüm kareler 19x17 boyutundadır', () {
      expect(kButterflyGridWidth, 19);
      expect(kButterflyGridHeight, 17);
      expect(kButterflyFrames.length, 4);

      for (var i = 0; i < kButterflyFrames.length; i++) {
        final frame = kButterflyFrames[i];
        expect(frame.length, kButterflyGridHeight,
            reason: 'kare $i satır sayısı');
        for (var r = 0; r < frame.length; r++) {
          expect(
            frame[r].length,
            kButterflyGridWidth,
            reason: 'kare $i satır $r genişliği',
          );
        }
      }
    });

    test('karelerdeki tüm karakterler "." veya kButterflyPalette anahtarıdır',
        () {
      for (var i = 0; i < kButterflyFrames.length; i++) {
        final frame = kButterflyFrames[i];
        for (var r = 0; r < frame.length; r++) {
          final row = frame[r];
          for (var c = 0; c < row.length; c++) {
            final ch = row[c];
            expect(
              ch == '.' || kButterflyPalette.containsKey(ch),
              isTrue,
              reason: 'kare $i ($c,$r) geçersiz karakter: "$ch"',
            );
          }
        }
      }
    });

    test('her karenin her satırı sol-sağ simetriktir', () {
      for (var i = 0; i < kButterflyFrames.length; i++) {
        final frame = kButterflyFrames[i];
        for (var r = 0; r < frame.length; r++) {
          final row = frame[r];
          expect(
            row,
            String.fromCharCodes(row.codeUnits.reversed),
            reason: 'kare $i satır $r simetrik değil: "$row"',
          );
        }
      }
    });

    test('kare 0 benekleri ve gövde sütunu beklentileri karşılar', () {
      final frame0 = kButterflyFrames[0];
      expect(_countChar(frame0, 'W'), greaterThanOrEqualTo(4));
      expect(_countChar(frame0, 'D'), greaterThanOrEqualTo(2));

      var bodyCount = 0;
      for (final row in frame0) {
        if (row[9] == 'k') bodyCount++;
      }
      expect(bodyCount, greaterThanOrEqualTo(6));
    });

    test(
        'kanatlar kapandıkça dolu piksel sayısı azalır (kare 0 > kare 1 > kare 2)',
        () {
      final filled0 = _countFilled(kButterflyFrames[0]);
      final filled1 = _countFilled(kButterflyFrames[1]);
      final filled2 = _countFilled(kButterflyFrames[2]);

      expect(filled0, greaterThan(filled1));
      expect(filled1, greaterThan(filled2));
    });
  });

  group('butterflyFrameAt', () {
    final periodSeconds = kButterflyFlapPeriod.inMicroseconds / 1e6;

    test('zaman ve hız parametrelerine göre doğru kare indeksini döndürür', () {
      expect(butterflyFrameAt(0), 0);
      expect(butterflyFrameAt(periodSeconds / 4), 1);
      expect(butterflyFrameAt(periodSeconds / 2), 2);
      expect(butterflyFrameAt(periodSeconds * 3 / 4), 3);
      expect(butterflyFrameAt(periodSeconds), 0);
      expect(butterflyFrameAt(periodSeconds * 3), 0);
      expect(butterflyFrameAt(periodSeconds / 4, speed: 2.0), 2);
      expect(butterflyFrameAt(-0.1), 0);
      expect(butterflyFrameAt(-5.0), 0);
      expect(butterflyFrameAt(0.1, speed: 0), 0);
    });
  });

  group('ButterflySprite ve ButterflyPainter', () {
    testWidgets('ButterflySprite 57x51 boyutundadır ve hatasız çizilir',
        (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: ButterflySprite(frame: 0, pixelSize: 3),
          ),
        ),
      );

      final size = tester.getSize(find.byType(ButterflySprite));
      expect(size, const Size(57, 51));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: ButterflySprite(frame: 1, pixelSize: 3, glow: 1.0),
          ),
        ),
      );

      expect(tester.getSize(find.byType(ButterflySprite)), const Size(57, 51));
      expect(tester.takeException(), isNull);
    });

    test(
        'ButterflyPainter aralık dışı kareleri sararak PictureRecorder üzerine hatasız çizer',
        () {
      for (final frame in const [0, 1, 2, 3, 5, -1]) {
        for (final glow in const [0.0, 0.5, 1.0]) {
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);
          final painter = ButterflyPainter(frame: frame, glow: glow);
          expect(
            () => painter.paint(canvas, const Size(57, 51)),
            returnsNormally,
          );
          final picture = recorder.endRecording();
          picture.dispose();
        }
      }

      // Sıfır boyut ve shouldRepaint kontrolü.
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const painterA = ButterflyPainter(frame: 0, glow: 0.0);
      const painterB = ButterflyPainter(frame: 0, glow: 0.0);
      const painterC = ButterflyPainter(frame: 1, glow: 0.0);
      const painterD = ButterflyPainter(frame: 0, glow: 0.5);

      expect(() => painterA.paint(canvas, Size.zero), returnsNormally);
      recorder.endRecording().dispose();

      expect(painterA.shouldRepaint(painterB), isFalse);
      expect(painterA.shouldRepaint(painterC), isTrue);
      expect(painterA.shouldRepaint(painterD), isTrue);
    });
  });
}
