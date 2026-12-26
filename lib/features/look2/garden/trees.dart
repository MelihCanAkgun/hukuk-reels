// Ağaçlar.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'trees_birch.dart';
import 'trees_broad.dart';
import 'trees_fruit.dart';
import 'trees_kiraz.dart';
import 'trees_pine.dart';

Piece? treesPiece(
        String kind, int variant, int dir, int level, GardenSeason s) =>
    switch (kind) {
      'oak' => oak(variant, dir, s),
      'birch' => birch(variant, dir, s),
      'smallPine' => smallPine(variant, dir, s),
      'bigPine' => bigPine(dir, s),
      'kirazTree' => kirazTree(variant, s),
      'fruitTree' => fruitTree(variant, dir, s),
      'hiveTree' => hiveTree(dir, s),
      'cherry' => cherry(dir, s),
      'appleTree' => appleTree(variant, dir, level, s),
      _ => null,
    };
