// Ürün ve çiftlik arayüz simgeleri (12×12). GEÇİCİ YER TUTUCU: Neon ajanı
// gerçek çizimle değiştirecek. İmzalar sözleşmedir (değişmez).

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';

const int kGoodIconSize = 12;

/// kFarmGoods'taki her ürünün simgesi (bilinmeyen kimlikte soru işaretli
/// kutu). Saydam zemin, koyu dış çizgi.
PixelCanvas paintGoodIcon(String good) {
  final c = PixelCanvas(kGoodIconSize, kGoodIconSize);
  c.fillRect(const Rect.fromLTWH(2, 2, 8, 8), const Color(0xFFE0B04A));
  return c;
}

/// Arayüz simgeleri: 'barn' (ambar), 'orders' (sipariş panosu), 'water'
/// (sulama damlası), 'seed' (tohum kesesi), 'sickle' (orak/hasat),
/// 'clock' (saat), 'lock' (kilit), 'heart' (aşk puanı), 'coin' (altın).
PixelCanvas paintFarmUiIcon(String id) {
  final c = PixelCanvas(kGoodIconSize, kGoodIconSize);
  c.fillRect(const Rect.fromLTWH(3, 3, 6, 6), const Color(0xFF8FB8DE));
  return c;
}
