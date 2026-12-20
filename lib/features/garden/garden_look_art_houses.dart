// Görünüş çizimleri (houses). Sözleşme: garden_look.dart, garden_facing.dart.
// (Henüz boş: çizim ajanı dolduracak.)

import '../../core/utils/pixel_canvas.dart';
import 'garden_time.dart';

/// Bu dosyanın türleri için [kind]'ın [variant] varyantını [dir] (0 ön,
/// 1 sağ yan, 2 arka) yönünde, [level] (1..5) seviyesinde çizer; tam
/// `lookBox(kind, dir)` boyutunda. Bu dosyanın türü değilse null.
PixelCanvas? paintHousesLook(
        String kind, int variant, int dir, int level, GardenTime t) =>
    null;
