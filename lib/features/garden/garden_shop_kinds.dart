// ORTAK SÖZLEŞME: yalnız marketten alınan türler (köy planında yoktur).
// Orkestra şefinin dosyası. Çizimleri: garden_decor_shop.dart.

import 'garden_items.dart';
import 'garden_obstacles.dart';
import 'garden_wood.dart';

const Map<String, GardenKind> kShopOnlyKinds = {
  // ── Kedi köşesi ──
  'catTree': GardenKind('catTree', 20, 34,
      fw: 14, fh: 5, sound: 'fence_tap', label: 'Tırmalama ağacı'),
  'catBed': GardenKind('catBed', 16, 9,
      fw: 15, fh: 6, sound: 'purr', label: 'Kedi yatağı'),
  'foodBowl': GardenKind('foodBowl', 8, 6,
      fw: 8, fh: 4, sound: 'fence_tap', label: 'Mama kabı'),
  // ── Süsler ──
  'gnome': GardenKind('gnome', 9, 13,
      fw: 7, fh: 3, variants: 2, sound: 'fence_tap', label: 'Bahçe cücesi'),
  'flamingo': GardenKind('flamingo', 10, 18,
      fw: 4, fh: 2, sound: 'bird_chirp', label: 'Flamingo'),
  'birdBath': GardenKind('birdBath', 14, 16,
      fw: 8, fh: 4, sound: 'water_plop', label: 'Kuş banyosu'),
  'sundial': GardenKind('sundial', 14, 14,
      fw: 10, fh: 4, sound: 'fence_tap', label: 'Güneş saati'),
  'stoneLantern': GardenKind('stoneLantern', 10, 20,
      fw: 8, fh: 4, onPath: true, sound: 'lamp_tink', label: 'Taş fener'),
  'catStatue': GardenKind('catStatue', 14, 22,
      fw: 12, fh: 5, sound: 'meow1', label: 'Kedi heykeli'),
  'pinwheel': GardenKind('pinwheel', 8, 16,
      fw: 3, fh: 2, sound: 'bulbs_twinkle', label: 'Fırıldak'),
  'birdFeeder': GardenKind('birdFeeder', 12, 24,
      fw: 4, fh: 3, sound: 'bird_chirp', label: 'Kuş yemliği'),
  'firePit': GardenKind('firePit', 20, 12,
      fw: 18, fh: 7, sound: 'chimney_puff', label: 'Ateş çukuru'),
  'hammock': GardenKind('hammock', 40, 22,
      fw: 40, fh: 4, sound: 'sign_creak', label: 'Hamak'),
  'windmill': GardenKind('windmill', 34, 56,
      fw: 22, fh: 10, sound: 'sign_creak', label: 'Yel değirmeni'),
  // ── Çiftlik (lib/features/farm/farm_rules.dart) ──
  'cropPlot': GardenKind('cropPlot', 30, 16,
      fw: 28, fh: 12, sound: 'soil_dig', label: 'Tarla'),
  'chickenCoop': GardenKind('chickenCoop', 36, 34,
      fw: 32, fh: 11, sound: 'knock_house', label: 'Kümes'),
  'barn': GardenKind('barn', 50, 48,
      fw: 44, fh: 14, sound: 'knock_house', label: 'Ambar'),
  'stoneOven': GardenKind('stoneOven', 28, 30,
      fw: 24, fh: 10, sound: 'chimney_puff', label: 'Taş fırın'),
  'feedMill': GardenKind('feedMill', 32, 34,
      fw: 28, fh: 10, sound: 'fence_tap', label: 'Yem değirmeni'),
  'cowShed': GardenKind('cowShed', 60, 48,
      fw: 56, fh: 26, sound: 'knock_house', label: 'Ahır'),
  'sheepPen': GardenKind('sheepPen', 54, 40,
      fw: 50, fh: 24, sound: 'knock_house', label: 'Koyun ağılı'),
  'dairy': GardenKind('dairy', 38, 36,
      fw: 34, fh: 11, sound: 'knock_door', label: 'Mandıra'),
  'jamPot': GardenKind('jamPot', 28, 28,
      fw: 24, fh: 9, sound: 'chimney_puff', label: 'Reçel ocağı'),
  'loom': GardenKind('loom', 30, 28,
      fw: 26, fh: 9, sound: 'fence_tap', label: 'Dokuma tezgâhı'),
  'pastryTable': GardenKind('pastryTable', 36, 34,
      fw: 32, fh: 10, sound: 'knock_door', label: 'Pasta tezgâhı'),
  'appleTree': GardenKind('appleTree', 34, 42,
      fw: 12, fh: 6, sound: 'tree_rustle', label: 'Elma ağacı'),
  'berryBush': GardenKind('berryBush', 22, 16,
      fw: 20, fh: 7, sound: 'bush_rustle', label: 'Ahududu çalısı'),
  'heartBench': GardenKind('heartBench', 20, 14,
      fw: 18, fh: 5, sound: 'heart_pop', label: 'Kalpli bank'),
  'heartFlowerBed': GardenKind('heartFlowerBed', 26, 14,
      fw: 24, fh: 10, sound: 'heart_pop', label: 'Kalp tarhı'),
  'bunting': GardenKind('bunting', 40, 20,
      fw: 40,
      fh: 3,
      onPath: true,
      sound: 'bulbs_twinkle',
      label: 'Bayrak süsü'),
  // ── Mevsimlik ──
  'snowCat': GardenKind('snowCat', 16, 16,
      fw: 12, fh: 5, sound: 'snow_poof', label: 'Kardan kedi'),
  'sled': GardenKind('sled', 18, 10,
      fw: 16, fh: 5, sound: 'snow_poof', label: 'Kızak'),
  'jackLantern': GardenKind('jackLantern', 10, 10,
      fw: 9, fh: 4, sound: 'heart_pop', label: 'Balkabağı feneri'),
  'leafPile': GardenKind('leafPile', 18, 9,
      fw: 16, fh: 5, sound: 'bush_rustle', label: 'Yaprak yığını'),
  'tulipBed': GardenKind('tulipBed', 24, 10,
      fw: 24, fh: 6, sound: 'bush_rustle', label: 'Lale tarhı'),
  'parasol': GardenKind('parasol', 24, 26,
      fw: 6, fh: 3, sound: 'sign_creak', label: 'Şemsiye'),
  'kiddiePool': GardenKind('kiddiePool', 26, 12,
      fw: 26, fh: 9, sound: 'water_plop', label: 'Şişme havuz'),
};

/// Köy kataloğu ya da market türü.
GardenKind? gardenKind(String id) =>
    kGardenKinds[id] ??
    kShopOnlyKinds[id] ??
    kWoodKinds[id] ??
    kObstacleGardenKinds[id];
