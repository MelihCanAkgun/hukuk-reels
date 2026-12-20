import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/game/arcade/arcade_kit.dart';
import 'package:hukuk_reels/features/guide/guide_lawyer_sprites.dart';

const _previewEnabled = String.fromEnvironment('PREVIEW') == '1';

void main() {
  final everyFrame = <String, List<String>>{
    'idle': kGuideLawyerIdle,
    'blink': kGuideLawyerBlink,
    'talk0': kGuideLawyerTalk0,
    'talk1': kGuideLawyerTalk1,
    'talk2': kGuideLawyerTalk2,
    'wave0': kGuideLawyerWave[0],
    'wave1': kGuideLawyerWave[1],
    'point': kGuideLawyerPoint,
    'pointTalk': kGuideLawyerPointTalk,
    'happy': kGuideLawyerHappy,
  };

  test(
      'tüm kareler aynı boyutta ve yalnız kArcadePalette harfleri + "." içerir',
      () {
    final expectedH = kGuideLawyerIdle.length;
    final expectedW = kGuideLawyerIdle.first.length;
    expect(expectedH, kTwrLawyerStand.length);
    expect(expectedW, greaterThanOrEqualTo(kTwrLawyerStand.first.length));

    expect(kGuideLawyerTalk, [
      kGuideLawyerTalk0,
      kGuideLawyerTalk1,
      kGuideLawyerTalk2,
      kGuideLawyerTalk1,
    ]);
    expect(kGuideLawyerWave.length, 2);
    expect(kGuideLawyerPointTalkFrames, [
      kGuideLawyerPoint,
      kGuideLawyerPointTalk,
    ]);

    for (final entry in everyFrame.entries) {
      final frame = entry.value;
      expect(frame.length, expectedH, reason: '${entry.key} satır sayısı');
      for (var y = 0; y < frame.length; y++) {
        final row = frame[y];
        expect(row.length, expectedW, reason: '${entry.key} satır $y uzunluğu');
        for (var x = 0; x < row.length; x++) {
          final ch = row[x];
          if (ch == '.') continue;
          expect(kArcadePalette.containsKey(ch), isTrue,
              reason: '${entry.key} ($x,$y) palet dışı harf: $ch');
        }
      }
    }
  });

  test('mevcut kule kareleri aynı sütunlarda korunur (sağa boşluk ekli)', () {
    final baseW = kTwrLawyerStand.first.length;
    final padLen = kGuideLawyerIdle.first.length - baseW;
    final pad = '.' * padLen;

    void checkMatchesBase(List<String> guide, List<String> base, String name) {
      for (var y = 0; y < base.length; y++) {
        expect(guide[y], '${base[y]}$pad', reason: '$name satır $y');
      }
    }

    checkMatchesBase(kGuideLawyerIdle, kTwrLawyerStand, 'idle');
    checkMatchesBase(kGuideLawyerBlink, kTwrLawyerBlink, 'blink');
    checkMatchesBase(kGuideLawyerWave[0], kTwrLawyerWave0, 'wave0');
    checkMatchesBase(kGuideLawyerWave[1], kTwrLawyerWave1, 'wave1');
  });

  test(
      'Talk0 ağız bölgesi dışında Stand ile aynı, Talk1 yalnız yüz bölgesinde farklı',
      () {
    final baseW = kTwrLawyerStand.first.length;
    final pad = '.' * (kGuideLawyerTalk0.first.length - baseW);

    // Talk0 ile Stand ağız satırları (12..13) dışında birebir aynı olmalı.
    for (var y = 0; y < kTwrLawyerStand.length; y++) {
      if (y == 12 || y == 13) continue;
      expect(kGuideLawyerTalk0[y], '${kTwrLawyerStand[y]}$pad',
          reason: 'Talk0 satır $y Stand ile aynı olmalı');
    }

    // Talk1, Talk0'dan yalnız yüz bölgesinde (satır 6..14, sütun 7..16) farklı.
    var diffCount = 0;
    for (var y = 0; y < kGuideLawyerTalk0.length; y++) {
      for (var x = 0; x < kGuideLawyerTalk0[y].length; x++) {
        if (kGuideLawyerTalk1[y][x] != kGuideLawyerTalk0[y][x]) {
          diffCount++;
          expect(y, inInclusiveRange(6, 14),
              reason: 'Talk1 farkı yüz dışında ($x,$y)');
          expect(x, inInclusiveRange(7, 16),
              reason: 'Talk1 farkı yüz dışında ($x,$y)');
        }
      }
    }
    expect(diffCount, greaterThan(0));

    // Talk2 de Talk0'dan yalnız yüz bölgesinde farklı ve Talk1'den ayrı.
    var talk2Diff = 0;
    var talk2Vs1Diff = 0;
    for (var y = 0; y < kGuideLawyerTalk0.length; y++) {
      for (var x = 0; x < kGuideLawyerTalk0[y].length; x++) {
        if (kGuideLawyerTalk2[y][x] != kGuideLawyerTalk0[y][x]) {
          talk2Diff++;
          expect(y, inInclusiveRange(6, 14),
              reason: 'Talk2 farkı yüz dışında ($x,$y)');
          expect(x, inInclusiveRange(7, 16),
              reason: 'Talk2 farkı yüz dışında ($x,$y)');
        }
        if (kGuideLawyerTalk2[y][x] != kGuideLawyerTalk1[y][x]) {
          talk2Vs1Diff++;
        }
      }
    }
    expect(talk2Diff, greaterThan(0));
    expect(talk2Vs1Diff, greaterThan(0));

    // PointTalk, Point'ten yalnız ağız bölgesinde farklı.
    var ptDiff = 0;
    for (var y = 0; y < kGuideLawyerPoint.length; y++) {
      for (var x = 0; x < kGuideLawyerPoint[y].length; x++) {
        if (kGuideLawyerPointTalk[y][x] != kGuideLawyerPoint[y][x]) {
          ptDiff++;
          expect(y, inInclusiveRange(12, 13),
              reason: 'PointTalk farkı ağız dışında ($x,$y)');
          expect(x, inInclusiveRange(10, 14),
              reason: 'PointTalk farkı ağız dışında ($x,$y)');
        }
      }
    }
    expect(ptDiff, greaterThan(0));
  });

  testWidgets('önizleme şeridi (--dart-define=PREVIEW=1)', (tester) async {
    if (!_previewEnabled) return;

    const scale = 8;
    const pad = 4;
    const bg = ui.Color(0xFFCDE8FF);

    final frames = [
      kGuideLawyerIdle,
      kGuideLawyerBlink,
      kGuideLawyerTalk0,
      kGuideLawyerTalk1,
      kGuideLawyerTalk2,
      kGuideLawyerWave[0],
      kGuideLawyerWave[1],
      kGuideLawyerPoint,
      kGuideLawyerPointTalk,
      kGuideLawyerHappy,
    ];

    await tester.runAsync(() async {
      final baked =
          frames.map((f) => SpriteBank.bakeSprite(f, kArcadePalette)).toList();
      final fw = baked.first.width;
      final fh = baked.first.height;
      final w = pad + baked.length * (fw + pad);
      final h = fh + pad * 2;

      final sheet = PixelCanvas(w, h)
        ..fillRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), bg);
      for (var i = 0; i < baked.length; i++) {
        sheet.blit(baked[i], pad + i * (fw + pad), pad);
      }

      final big = PixelCanvas(w * scale, h * scale);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          big.fillRect(
            ui.Rect.fromLTWH(
              (x * scale).toDouble(),
              (y * scale).toDouble(),
              scale.toDouble(),
              scale.toDouble(),
            ),
            sheet.pixel(x, y),
          );
        }
      }

      final img = await big.toImage();
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();

      final file = File('build/previews/guide/lawyer_frames.png');
      file
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
      expect(file.existsSync(), isTrue);
    });
  });
}
