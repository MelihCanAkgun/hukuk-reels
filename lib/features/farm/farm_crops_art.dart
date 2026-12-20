// Ekin aşamaları ve tavuklar. GEÇİCİ YER TUTUCU: Neon ajanı gerçek çizimle
// değiştirecek. İmzalar sözleşmedir (değişmez).

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import '../garden/garden_time.dart';
import 'farm_rules.dart';

/// Tarlanın üstüne çizilen ekin katmanı: tam kCropArtW × kCropArtH.
/// [crop] ekin kimliği (wheat, carrot, corn, tomato, strawberry, pumpkin),
/// [stage] 0..3 (cropStage). Alt kenar tarlanın toprağına oturur.
PixelCanvas paintCrop(String crop, int stage, GardenTime t) {
  final c = PixelCanvas(kCropArtW, kCropArtH);
  final h = 4 + stage * 5;
  c.fillRect(
      Rect.fromLTWH(
          4, (kCropArtH - h).toDouble(), kCropArtW - 8.0, h.toDouble()),
      const Color(0xFF5FA83A));
  return c;
}

/// Tavuk boyutu.
const int kChickenW = 10, kChickenH = 9;

/// Tavuk karesi: [frame] 0-1 yürüme, 2-3 gagalama, 4 oturma (yumurtlarken).
/// Sağa bakar; sola bakması için çağıran aynalar. [variant] 0 beyaz,
/// 1 kahverengi, 2 civciv (daha küçük, sarı, aynı tuval).
PixelCanvas paintChicken(int frame, int variant, GardenTime t) {
  final c = PixelCanvas(kChickenW, kChickenH);
  c.fillRect(const Rect.fromLTWH(2, 3, 6, 5), const Color(0xFFF4F1E8));
  return c;
}
