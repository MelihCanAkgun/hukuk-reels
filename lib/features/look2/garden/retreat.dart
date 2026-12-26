// Yeni görünümde çardaklar, dinlenme yerleri, kuş ve kedi yapıları.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'retreat_bench.dart';
import 'retreat_cart.dart';
import 'retreat_cat.dart';
import 'retreat_gazebo.dart';
import 'retreat_hammock.dart';
import 'retreat_pergola.dart';
import 'retreat_small.dart';
import 'retreat_treehouse.dart';

Piece? retreatPiece(
        String kind, int variant, int dir, int level, GardenSeason s) =>
    switch (kind) {
      'gazebo' => Piece(gazebo(dir, level, s), ax: 28),
      'pergola' => dir == 1
          ? Piece(pergolaSide(s), ax: 12, wild: true)
          : Piece(pergolaFront(dir, s), ax: 23, wild: true),
      'treeHouse' => Piece(treeHouse(dir, s), ax: 34, wild: true),
      'dovecote' => Piece(dovecote(dir, s), ax: 13),
      'squirrelHouse' => Piece(squirrelHouse(dir, s), ax: 9),
      'catTree' => Piece(catTree(dir, level, s), ax: 14),
      'hammock' => dir == 1
          ? Piece(hammockSide(level, s), ax: 9)
          : Piece(hammockFront(dir, level, s), ax: 24),
      'swingBench' => dir == 1
          ? Piece(swingBenchSide(s), ax: 13)
          : Piece(swingBenchFront(dir, s), ax: 19),
      'heartBench' => dir == 1
          ? Piece(heartBenchSide(level, s), ax: 8)
          : Piece(heartBenchFront(dir, level, s), ax: 14),
      'flowerCart' => dir == 1
          ? Piece(flowerCartSide(s), ax: 11)
          : Piece(flowerCartFront(dir, s), ax: 17),
      _ => null,
    };
