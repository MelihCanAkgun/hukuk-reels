// Yeni görünümde ahır, ağıl, ambar, kümes.
//
// Tuval ve ayak eski çizimin kutusuyla aynıdır: hayvanları motor, ahır ile
// ağılın avlusuna eski yerlerine göre çizer.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'barns_barn.dart';
import 'barns_coop.dart';
import 'barns_pens.dart';

Piece? barnsPiece(
    String kind, int variant, int dir, int level, GardenSeason s) {
  switch (kind) {
    case 'barn':
      return Piece(barnArt(level, dir, s),
          ax: barnBox.ax, ay: barnBox.ay, tall: 40);
    case 'chickenCoop':
      return Piece(coopArt(level, dir, s),
          ax: coopBox.ax, ay: coopBox.ay, tall: 30);
    case 'cowShed':
      // Gölge yok sayılır: avlu dolu çizilir, motor yalnız yanda ince bir
      // gölge ekler.
      return Piece(cowShedArt(level, dir, s),
          ax: cowBox.ax, ay: cowBox.ay, tall: 0, wild: true);
    case 'sheepPen':
      return Piece(sheepPenArt(level, dir, s),
          ax: sheepBox.ax, ay: sheepBox.ay, tall: 0, wild: true);
    default:
      return null;
  }
}
