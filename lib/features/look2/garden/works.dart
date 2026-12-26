// Yeni görünümde atölyeler ve değirmenler.
//
// Her türün tuvali eski `lookBox` kutusunun boyundadır (paylar
// garden_look.dart `kTierHeadroom`): ekrandaki yer ve dokunma alanı değişmez.
// Çalışırken üstlerine binen hareket works_anim.dart'ta ([paintWorks2]).

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'works_dairy.dart';
import 'works_feed.dart';
import 'works_jam.dart';
import 'works_loom.dart';
import 'works_oven.dart';
import 'works_pastry.dart';
import 'works_windmill.dart';

export 'works_anim.dart' show paintWorks2;

Piece? worksPiece(
        String kind, int variant, int dir, int level, GardenSeason s) =>
    switch (kind) {
      'stoneOven' => ovenPiece(dir, level, s),
      'windmill' => windmillPiece(dir, level, s),
      'feedMill' => feedMillPiece(dir, level, s),
      'dairy' => dairyPiece(dir, level, s),
      'jamPot' => jamPotPiece(dir, level, s),
      'loom' => loomPiece(dir, level, s),
      'pastryTable' => pastryPiece(dir, level, s),
      _ => null,
    };
