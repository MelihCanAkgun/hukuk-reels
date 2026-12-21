// SÖZLEŞME: çiftliğin canlıları: ağıldaki inek ve koyunlar, bahçeye yürüyen
// ziyaretçiler, sıcak hava balonu, teslimat arabası.
import 'dart:math';
import 'dart:ui';

import '../farm/farm_state.dart';
import 'garden_time.dart';
import 'garden_world.dart' show GardenLayout;

/// Dokunulan canlı.
sealed class FarmLifeHit {
  const FarmLifeHit();
}

class VisitorHit extends FarmLifeHit {
  const VisitorHit(this.slot);
  final int slot;
}

class BalloonHit extends FarmLifeHit {
  const BalloonHit();
}

/// Hayvana dokunuldu: ait olduğu yapının uid'si (ses ve kalp içeride).
class AnimalHit extends FarmLifeHit {
  const AnimalHit(this.uid);
  final String uid;
}

typedef FarmLifeSound = void Function(
    String name, double x, double y, double gain);

class GardenFarmLife {
  GardenFarmLife(this.rng, this.onSound);
  final Random rng;
  final FarmLifeSound onSound;

  /// Sprite'ları arka planda pişirir; mevsim/gün evresi değişince yeniden.
  Future<void> load(GardenTime t) async {}

  /// Her karede: [now] sunucu saati (FarmStore.now()).
  void update(double dt, GardenLayout layout, FarmState farm, int now) {}

  /// Derinlik sırasına katılacak çizimler: (dünya y'si, çizim).
  Iterable<(double, void Function(Canvas))> drawables(GardenTime t) => const [];

  /// Her şeyin üstünde (havadaki balon).
  void paintSky(Canvas canvas, GardenTime t) {}

  /// Dünya noktasında ne var (öndeki kazanır); yoksa null.
  FarmLifeHit? hit(Offset p) => null;

  /// Sipariş teslim edildi: yüklü araba yola çıkar, sonra döner.
  void sendCart(GardenLayout layout) {}

  void dispose() {}
}
