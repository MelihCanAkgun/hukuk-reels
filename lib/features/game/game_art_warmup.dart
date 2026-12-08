import 'package:flutter/foundation.dart';

import 'block_celebration.dart';
import 'flappy_cat_screen.dart';
import 'subway_cat_screen.dart';
import 'tower_screen.dart';
import 'yumak_screen.dart';

Future<void>? _running;

/// Oyunların piksel görüntülerini (sprite'lar, arka plan katmanları, Block
/// Blast ödül yazıları) önceden, GPU'yu bekletmeden hazırlar (yalnız web).
///
/// Bunlar eskiden oyunda ilk göründükleri karede `toImageSync` ile
/// üretiliyordu; CanvasKit'te (iPhone) bu her seferinde GPU'dan piksel geri
/// okumak demek: efektler ve sprite'lar ilk kez çıktığında takılma. Burada
/// her görüntü işlemcide çizilip ayrı bir olay döngüsü adımında görüntüye
/// çevrilir; aradaki kareler etkilenmez. Birden çok kez çağrılabilir.
Future<void> warmGameArt() {
  if (!kIsWeb) return Future.value();
  return _running ??= () async {
    for (final step in const [
      warmCelebrationLetters,
      warmFlappyArt,
      warmSubwayArt,
      warmTowerArt,
      warmYumakArt,
    ]) {
      try {
        await step();
      } catch (error) {
        // Isıtılamayan görüntü oyunda eskisi gibi gerektiğinde üretilir.
        debugPrint('[warmGameArt] $error');
      }
    }
  }();
}
