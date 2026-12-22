// Marangoz yapılarının çizimleri (garden_wood.dart → kWoodKinds).

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_time.dart';
import 'garden_wood.dart';

/// [kind] yapısının önden görünüşü (GardenKind.w × h).
PixelCanvas paintWoodBase(String kind, GardenTime t) {
  final k = kWoodKinds[kind]!;
  final c = PixelCanvas(k.w, k.h);
  c.fillRect(
      Rect.fromLTWH(1, k.h / 2, k.w - 2, k.h / 2 - 1), const Color(0xFF946238));
  return c;
}
