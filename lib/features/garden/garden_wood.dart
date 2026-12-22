// ORTAK SÖZLEŞME: ağaç kesme, temizlik ve marangoz (odunla yapılan yapılar).
// Orkestra şefinin dosyası; ajanlar okur, DEĞİŞTİRMEZ. Sunucudaki
// backend/src/wood.js ile birebir aynı sayılar (test/wood_parity_test.dart).
//
// TEMİZLİK: taş, mantar, ot gibi fazlalıklar istenince kaldırılır. Bedeli
// ortak kumbaradan ödenir, aşk puanı (farm_meta.xp) kazandırır.
// AĞAÇ KESME: meyve vermeyen TAM BOY ağaç kesilir; bedelsizdir, odun ve aşk
// puanı verir. Yerine çantaya bir FİDAN gelir (inventory.free = 2; parayla
// alınmış ağaçta 0): dikilince sulanıp büyür, tam boy olunca yeniden
// kesilebilir. Odun böyle tükenmez.
// ODUN: `wood` ürünü. Ambarda tutulur ama kapasiteden yer YEMEZ ([kNoRoom]).
// MARANGOZ: odun + altınla, PAZARDA SATILMAYAN yapılar yapılır; yapılan eşya
// çantaya girer ve hemen yerleştirilir. Yükseltilmezler.
//
// SUNUCU:
//   POST /garden/cut {uid}   uid: köy eşyası, `shop-N` ya da `obs-N`
//     -> {gold, spent, xp, wood, kind, sapling: eşya|null, rev}
//     Köy eşyası garden_adopted'a inv_id = 0 ile yazılır (GET /garden
//     `adopted` listesi onu gizler; bahçe sıfırlansa da geri gelmez).
//   POST /shop/craft {kind}
//     -> {gold, spent, wood (harcanan), item: eşya}
// Pazardan parayla alınan taş, mantar vb. (free = 0) temizlenmez: çantaya
// alınır ya da satılır. Pazardan alınıp büyütülen ağaç kesilebilir.

import 'package:flutter/foundation.dart';

import 'garden_items.dart';

/// Kesme/temizleme aleti: animasyonu ve sesi seçer.
enum CutTool {
  /// Balta: ağaç, kütük, dal.
  axe,

  /// Kazma: taş, köstebek yuvası.
  pick,

  /// Elle koparma: ot, mantar.
  hand,
}

/// Bir türün temizlenme kuralı.
@immutable
class CutSpec {
  const CutSpec(this.tool, {this.cost = 0, required this.xp, this.wood = 0});
  final CutTool tool;

  /// Altın bedeli (ortak kumbaradan).
  final int cost;

  /// Kazandırdığı aşk puanı.
  final int xp;

  /// Çıkan odun.
  final int wood;
}

/// Kesilebilen ağaçlar (meyve vermeyenler; büyük çam köyün simgesidir).
const Set<String> kCutTrees = {'smallPine', 'birch', 'oak'};

/// Temizlenebilen her tür.
const Map<String, CutSpec> kCutSpecs = {
  // Ara sıra çıkan engeller (garden_obstacles.dart)
  'weeds': CutSpec(CutTool.hand, cost: 2, xp: 1),
  'stones': CutSpec(CutTool.pick, cost: 4, xp: 2),
  'branch': CutSpec(CutTool.axe, cost: 2, xp: 1, wood: 2),
  'molehill': CutSpec(CutTool.pick, cost: 3, xp: 1),
  'mushroomRing': CutSpec(CutTool.hand, cost: 3, xp: 2),
  // Köyle gelen fazlalıklar
  'rock': CutSpec(CutTool.pick, cost: 5, xp: 2),
  'mushrooms': CutSpec(CutTool.hand, cost: 3, xp: 1),
  'tallGrass': CutSpec(CutTool.hand, cost: 2, xp: 1),
  'reeds': CutSpec(CutTool.hand, cost: 3, xp: 1),
  'bush': CutSpec(CutTool.axe, cost: 5, xp: 2, wood: 1),
  'stump': CutSpec(CutTool.axe, cost: 4, xp: 2, wood: 3),
  'log': CutSpec(CutTool.axe, cost: 4, xp: 2, wood: 4),
  // Ağaçlar
  'smallPine': CutSpec(CutTool.axe, xp: 2, wood: 5),
  'birch': CutSpec(CutTool.axe, xp: 2, wood: 6),
  'oak': CutSpec(CutTool.axe, xp: 3, wood: 9),
};

/// Odun ürününün kimliği (farm_rules.dart → kFarmGoods).
const String kWood = 'wood';

/// Ambarda yer kaplamayan ürünler.
const Set<String> kNoRoom = {kWood};

/// Bir odunun eşya değerindeki payı.
const int kWoodWorth = 10;

/// Marangozda yapılan bir yapı. [price]: aşk puanı için değeri (pazar fiyatı
/// gibi davranır; ödenen bedel [wood] + [gold]). Geri satışta odunun payı
/// dönmez, yalnız altının yarısı döner.
@immutable
class WoodBuild {
  const WoodBuild(this.kind, this.wood, this.gold, this.unlock, this.limit);
  final String kind;
  final int wood, gold;

  /// Gereken bahçe seviyesi.
  final int unlock;

  /// Bahçe + çanta toplamı en çok.
  final int limit;

  int get price => gold + kWoodWorth * wood;
}

/// Marangoz listesi, açılış sırasıyla.
const List<WoodBuild> kWoodBuilds = [
  WoodBuild('logBench', 8, 10, 1, 6),
  WoodBuild('squirrelHouse', 10, 20, 2, 3),
  WoodBuild('campTable', 14, 25, 2, 3),
  WoodBuild('flowerCart', 16, 40, 3, 3),
  WoodBuild('pergola', 24, 60, 4, 3),
  WoodBuild('swingBench', 30, 90, 5, 2),
  WoodBuild('dovecote', 40, 140, 6, 2),
  WoodBuild('treeHouse', 60, 250, 7, 1),
];

WoodBuild? woodBuild(String kind) {
  for (final b in kWoodBuilds) {
    if (b.kind == kind) return b;
  }
  return null;
}

/// Marangoz yapılarının bahçe türleri (çizimleri garden_look_art_wood.dart).
const Map<String, GardenKind> kWoodKinds = {
  'logBench': GardenKind('logBench', 24, 13,
      fw: 22, fh: 5, sound: 'fence_tap', label: 'Kütük bank'),
  'squirrelHouse': GardenKind('squirrelHouse', 14, 28,
      fw: 6, fh: 4, sound: 'fence_tap', label: 'Sincap yuvası'),
  'campTable': GardenKind('campTable', 32, 18,
      fw: 30, fh: 9, sound: 'fence_tap', label: 'Kır masası'),
  'flowerCart': GardenKind('flowerCart', 28, 22,
      fw: 24, fh: 7, sound: 'sign_creak', label: 'Çiçek arabası'),
  'pergola': GardenKind('pergola', 40, 38,
      fw: 38, fh: 10, sound: 'bush_rustle', label: 'Asma çardağı'),
  'swingBench': GardenKind('swingBench', 34, 32,
      fw: 32, fh: 8, sound: 'sign_creak', label: 'Çifte salıncak'),
  'dovecote': GardenKind('dovecote', 22, 44,
      fw: 14, fh: 6, sound: 'bird_chirp', label: 'Güvercinlik'),
  'treeHouse': GardenKind('treeHouse', 56, 68,
      fw: 28, fh: 10, sound: 'knock_house', label: 'Ağaç ev'),
};
