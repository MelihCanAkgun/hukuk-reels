// Ev ve kulübeler.

import 'dart:math';

import '../../garden/garden_house_art.dart' show HouseLook;
import '../../garden/garden_time.dart';
import '../kit.dart';
import 'homes_huts.dart';
import 'homes_levels.dart';

/// Her seviyenin ölçüsü ve resimdeki yerleri: baca ağzı, ışık veren zemin kat
/// pencerelerinin ortası, saçak ampullerinin çizgisi.
const List<HouseLook> _looks = [
  (
    w: 58,
    h: 48,
    door: 33,
    chimney: Point(44, 3),
    windows: [19],
    eave: (3, 54, 27)
  ),
  (
    w: 68,
    h: 54,
    door: 34,
    chimney: Point(48, 1),
    windows: [16],
    eave: (2, 66, 27)
  ),
  (
    w: 84,
    h: 62,
    door: 36,
    chimney: Point(50, 0),
    windows: [14],
    eave: (2, 69, 31)
  ),
  (
    w: 94,
    h: 68,
    door: 38,
    chimney: Point(62, 0),
    windows: [18, 81],
    eave: (3, 76, 43)
  ),
  (
    w: 104,
    h: 74,
    door: 34,
    chimney: Point(48, 1),
    windows: [16, 79],
    eave: (3, 60, 43)
  ),
];

const _levels = [house1, house2, house3, house4, house5];

final _homes = <(int, GardenSeason), Piece>{};

/// Evin [level] seviyesi (1–5). [Piece.ax] kapının ortasıdır.
Piece homePiece(int level, GardenSeason s) {
  final i = level.clamp(1, 5) - 1;
  return _homes[(i, s)] ??= Piece(_levels[i](s), ax: _looks[i].door);
}

HouseLook homeLook(int level) => _looks[level.clamp(1, 5) - 1];

/// Kulübeler. Ustaların kulübesi tek seviyedir.
Piece? homesPiece(
    String kind, int variant, int dir, int level, GardenSeason s) {
  final lv = level.clamp(1, 5);
  switch (kind) {
    case 'catHouse':
      return Piece(catHouseArt(lv, dir, s), ax: catBox.ax, tall: 22);
    case 'toolShed':
      return Piece(toolShedArt(lv, dir, s), ax: shedBox.ax, tall: 34);
    case 'builderHut':
      return Piece(builderHutArt(dir, s), ax: hutBox.ax, tall: 28);
  }
  return null;
}
