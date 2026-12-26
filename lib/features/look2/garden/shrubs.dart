// Çalılar, çiçekler, çit çalısı ve otlar.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'shrubs_arch.dart';
import 'shrubs_beds.dart';
import 'shrubs_bush.dart';
import 'shrubs_flowers.dart';
import 'shrubs_hedge.dart';
import 'shrubs_small.dart';
import 'shrubs_tall.dart';

Piece? shrubsPiece(
    String kind, int variant, int dir, int level, GardenSeason s) {
  final art = switch (kind) {
    'bush' => bushArt(variant % 4, dir, s),
    'hedge' => hedgeArt(variant % 2, dir, level.clamp(1, 5), s),
    'flowers' => flowersArt(variant % 4, dir, s),
    'flowerBed' => flowerBedArt(variant % 3, dir, s),
    'planter' => planterArt(variant % 3, dir, s),
    'lavender' => lavenderArt(dir, s),
    'tulipBed' => tulipBedArt(dir, s),
    'heartFlowerBed' => heartBedArt(dir, s),
    'roseBush' => roseBushArt(variant % 2, dir, s),
    'sunflowers' => sunflowersArt(dir, s),
    'tallGrass' => tallGrassArt(variant % 3, dir, s),
    'reeds' => reedsArt(variant % 2, dir, s),
    'mushrooms' => mushroomsArt(dir, s),
    'pumpkins' => pumpkinsArt(dir, s),
    'leafPile' => leafPileArt(dir, s),
    'gardenArch' => archArt(dir, s),
    _ => null,
  };
  if (art == null) return null;
  // Derinliğe uzanan alçak sıralarda gölge çizilmez: motor resmin boyunu
  // yükseklik sayar, derinliği de gölge olarak sağa atardı.
  final flat = dir == 1 && _rows.contains(kind);
  return Piece(art, wild: true, tall: flat ? 0 : null);
}

const _rows = {
  'hedge',
  'flowerBed',
  'planter',
  'lavender',
  'tulipBed',
  'heartFlowerBed',
};
