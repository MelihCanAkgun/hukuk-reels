import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/game/arcade/arcade_kit.dart';

void _checkFrames(List<List<String>> frames, int w, int h,
    List<Map<String, Color>> palettes) {
  for (final f in frames) {
    expect(f.length, h);
    for (final row in f) {
      expect(row.length, w);
      for (final ch in row.split('')) {
        if (ch == '.') continue;
        for (final p in palettes) {
          expect(p.containsKey(ch), isTrue, reason: 'palette eksik: $ch');
        }
      }
    }
  }
}

void main() {
  final ballPals = [kYumakPalette, kYumakWarmPalette, kYumakHotPalette];

  test('top kareleri 17x17 ve üç paletle uyumlu', () {
    expect(kYumakBall.length, 4);
    expect(kYumakBallBlink.length, 4);
    _checkFrames(kYumakBall, 17, 17, ballPals);
    _checkFrames(kYumakBallBlink, 17, 17, ballPals);
    _checkFrames([kYumakBallDizzy, kYumakBallHappy], 17, 17, ballPals);
  });

  test('paletler aynı anahtarları taşır', () {
    expect(kYumakWarmPalette.keys.toSet(), kYumakPalette.keys.toSet());
    expect(kYumakHotPalette.keys.toSet(), kYumakPalette.keys.toSet());
  });

  test('siluet tüm top karelerinde aynı', () {
    final all = [
      ...kYumakBall,
      ...kYumakBallBlink,
      kYumakBallDizzy,
      kYumakBallHappy,
    ];
    for (final f in all) {
      for (var y = 0; y < 17; y++) {
        for (var x = 0; x < 17; x++) {
          expect(f[y][x] == '.', kYumakBall[0][y][x] == '.');
        }
      }
    }
  });

  test('alev 17x26, kıvılcım 3x3, tüy 5x5', () {
    expect(kYumakFlame.length, 4);
    expect(kYumakEmber.length, 2);
    expect(kYumakFluff.length, 2);
    _checkFrames(kYumakFlame, 17, 26, [kYumakFlamePalette]);
    _checkFrames(kYumakEmber, 3, 3, [kYumakFlamePalette]);
    _checkFrames(kYumakFluff, 5, 5, ballPals);
  });

  testWidgets('SpriteBank tüm sprite\'ları hatasız çizer', (tester) async {
    final bank = SpriteBank.instance;
    for (final pal in ballPals) {
      for (final f in [
        ...kYumakBall,
        ...kYumakBallBlink,
        kYumakBallDizzy,
        kYumakBallHappy,
        ...kYumakFluff,
      ]) {
        final img = bank.of(f, palette: pal);
        expect(img.width, f.first.length);
        expect(img.height, f.length);
      }
    }
    for (final f in [...kYumakFlame, ...kYumakEmber]) {
      final img = bank.of(f, palette: kYumakFlamePalette);
      expect(img.width, f.first.length);
      expect(img.height, f.length);
    }
  });
}
