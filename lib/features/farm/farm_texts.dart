import '../garden/garden_items.dart' show GardenKind;
import '../garden/garden_shop_kinds.dart';
import 'farm_rules.dart';

String _low(String s) => s.replaceAll('İ', 'i').toLowerCase();

/// Ürün adı cümle içinde ("Elma reçeli" -> "elma reçeli").
String goodLower(String id) => _low(kFarmGoodById[id]?.label ?? 'ürün');

/// "ekmek, havuçlu kek ve elmalı turta".
String joinTr(List<String> parts) => parts.length < 2
    ? parts.join()
    : '${parts.sublist(0, parts.length - 1).join(', ')} ve ${parts.last}';

/// Türün adı (tarla, kümes…); bilinmiyorsa "Yapı".
String kindLabel(String kind) {
  final GardenKind? k = gardenKind(kind);
  return k?.label ?? 'Yapı';
}

/// Marketteki "Ne işe yarar?" satırı.
String? farmUseText(String kind) => switch (kind) {
      kCropPlot => 'Ekin ek, hasat et.',
      'well' => 'Yakınına ekilen tohumlar sulanmış başlar.',
      'scarecrow' =>
        'Yakındaki tarlada hasat artar (seviyeyle +${scarecrowBonus(1)}, en çok +${scarecrowBonus(5)}).',
      'apiary' => 'Yakındaki çiçekli ekinlerde hasat +1, bal da üretir.',
      'toolShed' =>
        'Bütün üretim seviye başına %${(kShedPerLevel * 100).round()} hızlı.',
      'barn' =>
        'Ambarı $kStoreBase yerine ${kBarnCapacity.first} ürün alır, yükseldikçe ${kBarnCapacity.last} olur.',
      'chickenCoop' => 'Tavuklara yem ver, yumurta topla.',
      'cowShed' => 'İneklere yem ver, süt topla.',
      'sheepPen' => 'Koyunlara yem ver, yün topla.',
      'appleTree' =>
        'Bir kez büyüt, elmaları topladıkça yenisi kendiliğinden gelir.',
      'berryBush' =>
        'Bir kez büyüt, ahududuları topladıkça yenisi kendiliğinden gelir.',
      _ when kMachines.contains(kind) => '${_cap(joinTr([
              for (final r in recipesOf(kind)) goodLower(r.id)
            ]))} hazırlar.',
      _ => null,
    };

String _cap(String s) =>
    s.isEmpty ? s : (s[0] == 'i' ? 'İ' : s[0].toUpperCase()) + s.substring(1);

/// Yapının [level]. seviyede verdikleri (kurallardan hesaplanır); çiftlik
/// yapısı değilse null.
String? farmLevelText(String kind, int level) {
  final l = level.clamp(1, 5);
  final fast = ((l - 1) * kBuildingPerLevel * 100).round();
  final speed = l > 1 ? ', üretim süresi %$fast kısa' : '';
  if (kMachines.contains(kind)) {
    return 'Seviye $l · Sırada ${queueSlots(l)} iş$speed.';
  }
  if (kAnimalBuildings.contains(kind) || kFruitBuildings.contains(kind)) {
    final r = recipesOf(kind).first;
    return 'Seviye $l · Her seferinde ${jobYield(r, buildingLevel: l)} ${goodLower(r.id)}$speed.';
  }
  return null;
}
