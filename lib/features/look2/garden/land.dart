// Gökyüzü, tepeler, çimen, yollar, meydan ve gölet.
//
// Sıra: çimen ve lekeleri → sürülmüş tarla → yollar → meydan → gölet → otlar
// ve çiçekler (yalnız boş çimene) → ufuk (tepeler, ağaç hattı, çit). Her şey
// [GardenVillage] verisinden çizilir; koordinat elle yazılmaz.

import '../../garden/garden_items.dart';
import '../../garden/garden_time.dart';
import '../kit.dart';
import 'land_field.dart';
import 'land_grass.dart';
import 'land_horizon.dart';
import 'land_roads.dart';
import 'land_water.dart';

export 'land_sky.dart' show paintSky;

/// Zeminin ölçüsü. Resmin sütunu x, dünyada x − [side]'dır; satırı dünya
/// y'sidir. Köyün y sıfırı [ground] satırıdır.
class LandView {
  const LandView(this.village,
      {required this.w,
      required this.h,
      required this.side,
      required this.horizon,
      required this.ground,
      required this.season});
  final GardenVillage village;
  final int w, h, side, horizon, ground;
  final GardenSeason season;

  bool get winter => season == GardenSeason.winter;
}

/// Ufuktan aşağısı: tepeler, ağaç hattı, çimen, bölgeler, yollar, gölet.
/// Gökyüzü pikselleri boş kalır.
Art paintLand(LandView v) {
  final a = Art(v.w, v.h)
    ..rect(0, v.horizon, v.w, v.h - v.horizon, Tone.grass3);
  paintPatches(a, v);
  paintFields(a, v);
  final roads = paintRoads(a, v);
  paintPlaza(a, v);
  paintPond(a, v);
  paintGrowth(a, v, roads);
  paintHorizon(a, v);
  return a;
}
