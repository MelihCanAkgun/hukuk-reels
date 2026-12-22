// Her tür için tek çizim kapısı (orkestra şefinin dosyası): köy türleri,
// market türleri ve büyüme aşamaları.

import '../../core/utils/pixel_canvas.dart';
import 'garden_decor.dart';
import 'garden_decor_obstacles.dart';
import 'garden_decor_growth.dart';
import 'garden_decor_shop.dart';
import 'garden_growth.dart';
import 'garden_look_art_farm.dart' show kFarmLookKinds, paintFarmBase;
import 'garden_look_art_ranch.dart' show kRanchKinds, paintRanchBase;
import 'garden_look_art_wood.dart' show paintWoodBase;
import 'garden_look_art_works.dart' show kWorksKinds, paintWorksBase;
import 'garden_obstacles.dart';
import 'garden_shop_kinds.dart';
import 'garden_time.dart';
import 'garden_wood.dart';

/// [stage] verilirse ve tür büyüyorsa, son aşamadan önceki aşamalar fide/filiz
/// olarak çizilir; aksi hâlde tam boy.
PixelCanvas paintAnyKind(String kind, int variant, GardenTime t,
    {int? stage, bool wilted = false}) {
  final sp = kGrowthSpecs[kind];
  if (stage != null && sp != null && stage < sp.stages - 1) {
    return paintGrowthStage(kind, variant, stage, t, wilted: wilted);
  }
  if (kind == 'builderHut') return paintBuilderHut(t);
  if (kObstacleGardenKinds.containsKey(kind)) {
    return paintObstacle(kind, variant % kObstacleVariants, t);
  }
  if (kFarmLookKinds.contains(kind)) return paintFarmBase(kind, t);
  if (kRanchKinds.contains(kind)) return paintRanchBase(kind, t);
  if (kWorksKinds.contains(kind)) return paintWorksBase(kind, t);
  if (kWoodKinds.containsKey(kind)) return paintWoodBase(kind, t);
  if (kShopOnlyKinds.containsKey(kind)) {
    return paintShopDecor(kind, variant % kShopOnlyKinds[kind]!.variants, t);
  }
  return paintGardenKind(kind, variant, t);
}
