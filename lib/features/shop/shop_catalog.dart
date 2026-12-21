// Market rafları ve fiyatlar (orkestra şefinin dosyası). Ekonomi: bir oyuncu
// günde en çok 2000 altın kazanır; olağan oyunla ikiniz günde ~150-300.
// Küçük süsler bir iki oyun, büyük yapılar birkaç günlük birikim.
//
// kGrowthSpecs'teki türler (ağaçlar, çiçekler) FİDAN/TOHUM olarak satılır:
// küçük dikilir, sulandıkça günler içinde büyür (garden_growth.dart).

import 'shop_contract.dart';

const List<ShopItem> kShopItems = [
  // Çitler
  ShopItem('picketFence', 12, ShopCategory.fences, variant: 0),
  ShopItem('picketFence', 12, ShopCategory.fences, variant: 1),
  ShopItem('hedge', 18, ShopCategory.fences, variant: 0),
  ShopItem('hedge', 22, ShopCategory.fences, variant: 1),
  ShopItem('gardenArch', 280, ShopCategory.fences),
  // Bitkiler
  ShopItem('tallGrass', 8, ShopCategory.plants),
  ShopItem('flowers', 15, ShopCategory.plants),
  ShopItem('reeds', 12, ShopCategory.plants),
  ShopItem('bush', 20, ShopCategory.plants),
  ShopItem('roseBush', 25, ShopCategory.plants),
  ShopItem('lavender', 30, ShopCategory.plants),
  ShopItem('sunflowers', 35, ShopCategory.plants),
  ShopItem('flowerBed', 45, ShopCategory.plants),
  ShopItem('planter', 40, ShopCategory.plants),
  ShopItem('mushrooms', 10, ShopCategory.plants),
  // Ağaçlar
  ShopItem('smallPine', 90, ShopCategory.trees),
  ShopItem('birch', 120, ShopCategory.trees),
  ShopItem('fruitTree', 140, ShopCategory.trees),
  ShopItem('cherry', 180, ShopCategory.trees),
  ShopItem('oak', 200, ShopCategory.trees),
  // Bahçe eşyası
  ShopItem('rock', 10, ShopCategory.furniture),
  ShopItem('stump', 15, ShopCategory.furniture),
  ShopItem('log', 20, ShopCategory.furniture),
  ShopItem('barrel', 30, ShopCategory.furniture),
  ShopItem('crates', 35, ShopCategory.furniture),
  ShopItem('haystack', 40, ShopCategory.furniture),
  ShopItem('mailbox', 50, ShopCategory.furniture),
  ShopItem('signpost', 45, ShopCategory.furniture),
  ShopItem('birdhouse', 60, ShopCategory.furniture),
  ShopItem('woodpile', 60, ShopCategory.furniture),
  ShopItem('barrow', 70, ShopCategory.furniture),
  ShopItem('bench', 80, ShopCategory.furniture),
  ShopItem('scarecrow', 100, ShopCategory.furniture),
  ShopItem('picnic', 110, ShopCategory.furniture),
  ShopItem('apiary', 120, ShopCategory.furniture),
  ShopItem('swing', 250, ShopCategory.furniture),
  // Işıklar
  ShopItem('lamp', 90, ShopCategory.lights),
  // Yapılar
  ShopItem('well', 300, ShopCategory.buildings),
  ShopItem('fountain', 450, ShopCategory.buildings),
  ShopItem('toolShed', 500, ShopCategory.buildings),
  ShopItem('gazebo', 750, ShopCategory.buildings),
  // Kedi köşesi
  ShopItem('catHouse', 320, ShopCategory.cat),
  ShopItem('catTree', 220, ShopCategory.cat, isNew: true),
  ShopItem('catBed', 90, ShopCategory.cat, isNew: true),
  ShopItem('foodBowl', 25, ShopCategory.cat, isNew: true),
  // Süsler (market özel)
  ShopItem('gnome', 40, ShopCategory.furniture, isNew: true),
  ShopItem('flamingo', 55, ShopCategory.furniture, isNew: true),
  ShopItem('pinwheel', 30, ShopCategory.furniture, isNew: true),
  ShopItem('birdFeeder', 70, ShopCategory.furniture, isNew: true),
  ShopItem('birdBath', 110, ShopCategory.furniture, isNew: true),
  ShopItem('sundial', 130, ShopCategory.furniture, isNew: true),
  ShopItem('catStatue', 350, ShopCategory.furniture, isNew: true),
  ShopItem('heartBench', 160, ShopCategory.furniture, isNew: true),
  ShopItem('hammock', 280, ShopCategory.furniture, isNew: true),
  ShopItem('heartFlowerBed', 120, ShopCategory.plants, isNew: true),
  ShopItem('stoneLantern', 140, ShopCategory.lights, isNew: true),
  ShopItem('firePit', 200, ShopCategory.lights, isNew: true),
  ShopItem('bunting', 90, ShopCategory.lights, isNew: true),
  // Çiftlik (farm_rules.dart: açılma seviyesi ve adet sınırı)
  ShopItem('cropPlot', 25, ShopCategory.farm, isNew: true),
  ShopItem('barn', 180, ShopCategory.farm, isNew: true),
  ShopItem('chickenCoop', 150, ShopCategory.farm, isNew: true),
  ShopItem('stoneOven', 260, ShopCategory.farm, isNew: true),
  ShopItem('windmill', 1200, ShopCategory.farm),
  ShopItem('feedMill', 80, ShopCategory.farm, isNew: true),
  ShopItem('berryBush', 45, ShopCategory.farm, isNew: true),
  ShopItem('appleTree', 60, ShopCategory.farm, isNew: true),
  ShopItem('jamPot', 240, ShopCategory.farm, isNew: true),
  ShopItem('cowShed', 320, ShopCategory.farm, isNew: true),
  ShopItem('dairy', 380, ShopCategory.farm, isNew: true),
  ShopItem('sheepPen', 480, ShopCategory.farm, isNew: true),
  ShopItem('loom', 600, ShopCategory.farm, isNew: true),
  ShopItem('pastryTable', 700, ShopCategory.farm, isNew: true),
  // Mevsimlik
  ShopItem('tulipBed', 45, ShopCategory.seasonal, seasons: {0}, isNew: true),
  ShopItem('parasol', 90, ShopCategory.seasonal, seasons: {1}, isNew: true),
  ShopItem('kiddiePool', 150, ShopCategory.seasonal, seasons: {1}, isNew: true),
  ShopItem('jackLantern', 35, ShopCategory.seasonal, seasons: {2}, isNew: true),
  ShopItem('leafPile', 15, ShopCategory.seasonal, seasons: {2}, isNew: true),
  ShopItem('snowCat', 70, ShopCategory.seasonal, seasons: {3}, isNew: true),
  ShopItem('sled', 80, ShopCategory.seasonal, seasons: {3}, isNew: true),
  ShopItem('snowman', 60, ShopCategory.seasonal, seasons: {3}),
  ShopItem('bigPine', 900, ShopCategory.seasonal, seasons: {3}),
];
