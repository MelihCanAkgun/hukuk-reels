// SÖZLEŞME: çalışan atölyelerin canlandırması (sprite'ın üstüne çizilir).
import 'dart:ui';

import 'garden_time.dart';

/// Bu tür çalışırken hareketli bir katman çiziyor mu (yel değirmeni kanatları
/// boşta da çizilir).
bool hasWorkAnim(String kind) => false;

/// ([x], [y]) ayak noktası (dünya). [working]: iş sürüyor; [time] saniye.
void paintWorkAnim(Canvas canvas, String kind,
    {required double x,
    required double y,
    required int level,
    required int dir,
    required bool working,
    required GardenTime t,
    required double time}) {}
