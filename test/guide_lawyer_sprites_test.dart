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
      'tüm kareler 28×32 boyutta ve yalnız kArcadePalette harfleri + "." içerir',
      () {
    expect(kGuideLawyerIdle.length, 32);
    expect(kGuideLawyerIdle.first.length, 28);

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
      expect(frame.length, 32, reason: '${entry.key} satır sayısı');
      for (var y = 0; y < frame.length; y++) {
        final row = frame[y];
        expect(row.length, 28, reason: '${entry.key} satır $y uzunluğu');
        for (var x = 0; x < row.length; x++) {
          final ch = row[x];
          if (ch == '.') continue;
          expect(kArcadePalette.containsKey(ch), isTrue,
              reason: '${entry.key} ($x,$y) palet dışı harf: $ch');
        }
      }
    }
  });

  test('duruş/göz kırpma/konuşma/mutlu karelerinde el ve çanta birebir aynı',
      () {
    final standing = {
      'blink': kGuideLawyerBlink,
      'talk0': kGuideLawyerTalk0,
      'talk1': kGuideLawyerTalk1,
      'talk2': kGuideLawyerTalk2,
      'happy': kGuideLawyerHappy,
    };

    for (final entry in standing.entries) {
      for (var y = 16; y < 32; y++) {
        expect(entry.value[y], kGuideLawyerIdle[y],
            reason: '${entry.key} satır $y Idle ile aynı olmalı');
      }
    }

    // Sağ altta eski sarı C/ters-U şekli (çoklu 'y'/'Y') kalmamış olmalı;
    // yalnız çantanın 1 piksellik altın kilidi ('y') bulunur.
    var goldPixels = 0;
    for (var y = 26; y < 32; y++) {
      for (var x = 16; x < 28; x++) {
        final ch = kGuideLawyerIdle[y][x];
        if (ch == 'y' || ch == 'Y') goldPixels++;
      }
    }
    expect(goldPixels, 1, reason: 'çanta ortasında yalnız 1 altın kilit');

    // Sağ kolda ten rengi el ('S'/'U') ve beyaz manşet ('W') bulunmalı.
    var handPixels = 0;
    var cuffPixels = 0;
    for (var y = 21; y <= 26; y++) {
      for (var x = 19; x <= 24; x++) {
        final ch = kGuideLawyerIdle[y][x];
        if (ch == 'S' || ch == 'U') handPixels++;
        if (ch == 'W' || ch == 'C') cuffPixels++;
      }
    }
    expect(handPixels, greaterThanOrEqualTo(6), reason: 'okunur ten rengi el');
    expect(cuffPixels, greaterThanOrEqualTo(2), reason: 'beyaz manşet');
  });

  test('el sallama karelerinde ten rengi açık avuç ve beyaz manşet bulunur',
      () {
    for (var i = 0; i < kGuideLawyerWave.length; i++) {
      final frame = kGuideLawyerWave[i];
      var palmPixels = 0;
      var cuffPixels = 0;
      for (var y = 5; y <= 13; y++) {
        for (var x = 20; x < 28; x++) {
          final ch = frame[y][x];
          if (ch == 'S' || ch == 'U') palmPixels++;
          if (ch == 'W' || ch == 'C') cuffPixels++;
        }
      }
      expect(palmPixels, greaterThanOrEqualTo(14),
          reason: 'wave$i açık avuç pikselleri');
      expect(cuffPixels, greaterThanOrEqualTo(2), reason: 'wave$i manşet');
    }
  });

  test('Talk1, Talk2 ve PointTalk yalnız yüz bölgesinde farklıdır', () {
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

  testWidgets('önizleme şeridi ve el yakınlaştırma (--dart-define=PREVIEW=1)',
      (tester) async {
    if (!_previewEnabled) return;

    const bg = ui.Color(0xFFCDE8FF);

    Future<void> writeScaled(
      PixelCanvas src,
      int scale,
      String outPath,
    ) async {
      final big = PixelCanvas(src.width * scale, src.height * scale);
      for (var y = 0; y < src.height; y++) {
        for (var x = 0; x < src.width; x++) {
          big.fillRect(
            ui.Rect.fromLTWH(
              (x * scale).toDouble(),
              (y * scale).toDouble(),
              scale.toDouble(),
              scale.toDouble(),
            ),
            src.pixel(x, y),
          );
        }
      }
      final img = await big.toImage();
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      File(outPath)
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    }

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
      const pad = 4;
      final w = pad + baked.length * (fw + pad);
      final h = fh + pad * 2;

      final sheet = PixelCanvas(w, h)
        ..fillRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), bg);
      for (var i = 0; i < baked.length; i++) {
        sheet.blit(baked[i], pad + i * (fw + pad), pad);
      }

      await writeScaled(sheet, 8, 'build/previews/guide/lawyer_frames.png');
      expect(
          File('build/previews/guide/lawyer_frames.png').existsSync(), isTrue);

      // El/çanta + el sallama + işaret yakınlaştırması (4× önizleme kırpımı:
      // Idle, Wave0, Wave1, Point yan yana büyük ölçekte).
      final zoomFrames = [baked[0], baked[5], baked[6], baked[7]];
      const zPad = 2;
      final zw = zPad + zoomFrames.length * (fw + zPad);
      final zh = fh + zPad * 2;
      final zoom = PixelCanvas(zw, zh)
        ..fillRect(ui.Rect.fromLTWH(0, 0, zw.toDouble(), zh.toDouble()), bg);
      for (var i = 0; i < zoomFrames.length; i++) {
        zoom.blit(zoomFrames[i], zPad + i * (fw + zPad), zPad);
      }
      await writeScaled(zoom, 12, 'build/previews/guide/lawyer_hand_zoom.png');
      expect(File('build/previews/guide/lawyer_hand_zoom.png').existsSync(),
          isTrue);
    });
  });
}
