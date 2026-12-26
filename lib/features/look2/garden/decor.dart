// Yeni görünümde küçük süsler: dağıtıcı. Çizimler `decor_*.dart` içinde.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'decor_cats.dart';
import 'decor_fire.dart';
import 'decor_lantern.dart';
import 'decor_posts.dart';
import 'decor_small.dart';
import 'decor_water.dart';
import 'decor_wood.dart';
import 'decor_yard.dart';

export 'decor_anim.dart' show paintDecor2;

Piece? decorPiece(
        String kind, int variant, int dir, int level, GardenSeason s) =>
    switch (kind) {
      'stoneLantern' => stoneLanternPiece(dir, level, s),
      'catBed' => catBedPiece(dir, s),
      'foodBowl' => foodBowlPiece(dir, s),
      'gnome' => gnomePiece(variant, dir, s),
      'flamingo' => flamingoPiece(dir, s),
      'jackLantern' => jackLanternPiece(dir, s),
      'pinwheel' => pinwheelPiece(dir, s),
      'birdFeeder' => birdFeederPiece(dir, s),
      'sundial' => sundialPiece(dir, s),
      'catStatue' => catStatuePiece(dir, s),
      'snowCat' => snowCatPiece(dir, s),
      'sled' => sledPiece(dir, s),
      'parasol' => parasolPiece(dir, s),
      'bunting' => buntingPiece(dir, s),
      'logBench' => logBenchPiece(dir, s),
      'campTable' => campTablePiece(dir, s),
      'birdBath' => birdBathPiece(dir, level, s),
      'kiddiePool' => kiddiePoolPiece(dir, s),
      'firePit' => firePitPiece(dir, level, s),
      _ => null,
    };
