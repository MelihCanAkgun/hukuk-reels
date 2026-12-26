// Canlı kareler: çeşmenin suyu ve salıncağın sallanışı. 0. kare `thingsPiece`
// ile aynıdır; bir türün bütün kareleri aynı tuvali ve ayağı kullanır.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'things_big.dart';

/// Canlandırılan türlerin bir turdaki kare sayısı.
const kLiveFrames = {'fountain': 6, 'swing': 8};

/// [kind]'in [frame]. karesi. Canlandırılmayan tür ve kışın donan çeşme için
/// null. [dir] `thingsPiece`'teki gibi çizim yönüdür (0–2).
Piece? livePiece(
    String kind, int variant, int dir, int level, GardenSeason s, int frame) {
  final lv = level.clamp(1, 5);
  return switch (kind) {
    'swing' => swingPiece(dir, lv, s, frame: frame),
    'fountain' when s != GardenSeason.winter =>
      fountainPiece(dir, lv, s, frame: frame),
    _ => null,
  };
}
