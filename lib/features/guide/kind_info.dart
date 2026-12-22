import 'package:flutter/material.dart';

import '../farm/farm_rules.dart';
import '../farm/farm_texts.dart';
import '../garden/garden_growth.dart';
import '../garden/garden_lands.dart';
import '../garden/garden_progress.dart';
import '../garden/garden_shop_kinds.dart';
import '../garden/garden_wood.dart';
import '../shop/collectors.dart';
import '../shop/shop_catalog.dart';
import '../shop/upgrades.dart';
import 'guide_overlay.dart';
import 'guides.dart';

Future<void> showKindInfo(BuildContext context, String kind,
        {int level = 1, LandPerk? perk}) =>
    showGuideInfo(context, kindInfo(kind, level: level, perk: perk));

class KindInfoButton extends StatelessWidget {
  const KindInfoButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
      button: true,
      label: 'Ari The Lawyer anlatsın',
      child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox.square(
              dimension: 30,
              child: Center(
                  child: Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFFFE4A8),
                          border: Border.all(
                              color: const Color(0xFF7A4A2E), width: 1.5)),
                      child: const ExcludeSemantics(
                          child: Text('i',
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(
                                  fontFamily: 'PixelifySans',
                                  fontSize: 15,
                                  height: 1,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF402816)))))))));
}

const _tips = {
  'bed': 'Üzerinde hediye varsa dokun, sürprizini aç!',
  'lamp': 'Yol kenarına dik, akşamları bahçeniz ışıldasın.',
  'bigPine': 'Bu koca çamın önüne bir bank yakışır.',
  'catHouse': 'Kedinizin yuvası. İçerideyse kapısını tıklat!',
  'snowman': 'Dokun da biraz kar savuralım!',
  'fruitTree': 'Meyveler birikince dokun, altına dönüşsünler!',
  'hiveTree': 'Bal biriktirmeye başlaması için ağacı Çiçekli Yamaç’a taşı.',
  'bench': 'İki kişilik bir mola için ağacın altına koy.',
  'well':
      'Yakınına ektiğin tohumlar kendiliğinden sulanır, sulama görevlerine de sayılır.',
  'barrow': 'Tarlanın yanına koy, hasat köşen tamamlansın.',
  'flowers': 'Yol kenarına renk katmak için yan yana dik.',
  'rock': 'Sazların arasına koyup küçük bir taş bahçesi yap.',
  'mushrooms': 'Ağaç diplerine minik bir orman havası katar.',
  'picketFence': 'Parçaları peş peşe dizip bahçeni çevirebilirsin.',
  'gardenArch': 'Yola yerleştir, bahçenize güllü bir giriş olsun.',
  'gazebo': 'İkinize gölgelik bir buluşma köşesi kur.',
  'swing': 'Ağaçların arasına bir salıncak yakışır.',
  'birdhouse': 'Kuşlara çiçeklerin arasında bir yuva ayır.',
  'fountain': 'Bahçeyi suyla süsler. Tarlaları sulamak için kuyu kurabilirsin.',
  'mailbox': 'Girişe koy, bahçenizin bir adresi olsun.',
  'signpost': 'Yol ayrımını bu tabelayla süsleyebilirsin.',
  'barrel': 'Kuyunun yanında güzel durur.',
  'crates': 'Ambarın önünü süsler. Daha çok yer için ambarı yükselt.',
  'haystack': 'Kümesin yanına biraz köy havası katar.',
  'scarecrow': 'Yükselttikçe daha geniş bir alanı korur.',
  'picnic': 'İkiniz için çimlere bir piknik örtüsü ser.',
  'builderHut':
      'İki ustanız aynı anda iki işi üstlenebilir. Kapıyı tıklat, kim boşta öğren!',
  'toolShed': 'Ekinlerin ve atölye ürünlerin daha çabuk hazır olur.',
  'planter': 'Çiçekleri küçük bir köşeye sığdırmanın tatlı yolu.',
  'apiary':
      'Balı toplayıp altın kazanırsın. Yakındaki çiçekli ekinler bir ürün fazla verir.',
  'woodpile': 'Ateş çukurunun yanını süsler.',
  'oak': 'Bir fidan dik, bahçenizde koca bir meşe büyüsün.',
  'birch': 'Açık renkli gövdesiyle çamların arasına çok yakışır.',
  'cherry': 'Kirazlar birikince dokun, altına dönüşsünler!',
  'smallPine': 'Birkaç fidanla kendi çamlığınızı kurabilirsiniz.',
  'bush': 'Patikanın kenarlarını yeşillendirir.',
  'hedge': 'Yan yana dizerek yemyeşil bir sınır çizebilirsin.',
  'flowerBed': 'Bahçenin girişine topluca renk katar.',
  'roseBush': 'İkinizin bankının yanına bir gül dik.',
  'sunflowers': 'Tarlanın kenarına güneş gibi bir sıra çiçek dik.',
  'lavender': 'Yol kenarını mor çiçeklerle süsler.',
  'tallGrass': 'Ağaç diplerine doğal bir görünüm verir.',
  'reeds': 'Çeşmenin yanına küçük bir sazlık kur.',
  'stump': 'Mantarlarla bir araya getirip orman köşesi yap.',
  'log': 'Çamların arasında doğal bir sınır çizer.',
  'pumpkins': 'Sonbahar süsü. Ürün toplamak için tarlaya balkabağı ek.',
  'catTree': 'Kedi köşenize bir tırmalama ağacı ekler.',
  'catBed': 'Kulübenin yanına yumuşacık bir uyku köşesi kur.',
  'foodBowl': 'Kedi köşesini bu minik kapla tamamla.',
  'gnome': 'Çiçeklerin arasına minik bir bekçi kondur.',
  'flamingo': 'Havuzun kenarına pembe bir konuk yakışır.',
  'birdBath': 'Kuş köşesini küçük bir havuzla süsle.',
  'sundial': 'Bahçenize eski usul bir saat yakışır.',
  'stoneLantern': 'Yolu taş fenerlerle süsleyebilirsin.',
  'catStatue': 'Bahçenizin girişine patili bir nöbetçi koy.',
  'pinwheel': 'Tarlanın kenarına renk katar.',
  'birdFeeder': 'Kuş evinin yanına küçük bir sofra kur.',
  'firePit':
      'Mısır közle, çorba kaynat, menemen yap. Bir iş bitmeden yenisini sıraya koyabilirsin.',
  'hammock': 'İki ağacın arasında tam bir mola yeri!',
  'windmill': 'Buğdayı öğütüp un yap. Pasta, turta ve pide un ister.',
  'cropPlot': 'Tohum ek, sula ve olgunlaşınca hasadını ambara kaldır.',
  'chickenCoop':
      'Tavuklar yemle beslenir. Yemi yem değirmeninde yap, yumurtaları topla.',
  'barn': 'İkinizin hasadı ve hazırladığı ürünler burada birikir.',
  'stoneOven': 'Ambardaki malzemelerle ekmek ve tatlı pişir.',
  'feedMill':
      'Buğday ve mısırdan yem yapar. Bütün hayvanlarınız bu yemle beslenir.',
  'cowShed': 'İneklere yem ver, sütü topla. Mandırada tereyağı ve peynir olur.',
  'sheepPen':
      'Koyunlara yem ver, yünü topla. Dokuma tezgâhında atkı ve kazak olur.',
  'appleTree':
      "İlk seferde Büyüt'e bas, gerisi ağaçta. Elmaları topladıkça yenisi kendiliğinden büyür.",
  'berryBush':
      "İlk seferde Büyüt'e bas. Ahududuları topladıkça yenisi kendiliğinden büyür.",
  'jamPot':
      'Elma ve ahududu burada reçel olur. Tart, kahvaltı ve aşk pastası da reçel ister.',
  'dairy':
      'Sütü tereyağına ve peynire çevirir. Pide, kurabiye ve cheesecake bunlarla olur!',
  'loom':
      'Yünden atkı ve kazak dokur. Kazağın yanına bir de örgü ayıcık yapabilirsin!',
  'pastryTable':
      'Kurabiye, tart ve cheesecake burada olur. Sabırla ilerlersen kat kat aşk pastası bile yaparsın!',
  'heartBench': 'Çiçeklerin arasına ikiniz için kalpli bir bank koy.',
  'heartFlowerBed': 'Çiçeklerle bahçenize bir kalp çiz.',
  'bunting': 'Girişe asılmış renkli bayraklar bahçenize şenlik havası katar.',
  'snowCat': 'Kardan adama minik bir arkadaş getir.',
  'sled': 'Kış köşenizi bir kızakla tamamla.',
  'jackLantern': 'Sonbahar akşamlarına neşeli bir yüz katar.',
  'leafPile': 'Ağaçların altına sonbahar renkleri serper.',
  'tulipBed': 'Bahçenize bahar renkleri getirir.',
  'parasol': 'Piknik köşenize renkli bir gölgelik ekle.',
  'kiddiePool': 'Şemsiyenin yanına bir yaz köşesi kur.',
  // Marangozda yapılanlar
  'logBench': 'Kendi kestiğin odundan, kabuğu üstünde bir mola yeri.',
  'squirrelHouse': 'Bir meşenin yanına koy, sincaplar kiracın olsun.',
  'campTable': 'Ateş çukurunun yanında ikinize bir kır sofrası kur.',
  'flowerCart': 'Çiçek tarhlarının yanına renkli bir araba çek.',
  'pergola': 'Yolun üstüne kur, asmaların gölgesinden geçin.',
  'swingBench': 'Yan yana sallanın diye iki kişilik!',
  'dovecote': 'Güvercinler tebligattan hızlıdır, onlara yüksek bir yuva ver.',
  'treeHouse': 'Bahçenin en yüksek köşesi ikinizin gizli karargâhı olsun.',
  // Kendiliğinden bitenler
  'weeds': 'Çağrılmadan gelmiş bir tutam ot.',
  'stones': 'Yağmurdan sonra topraktan çıkan taşlar.',
  'branch': 'Rüzgârın bıraktığı dal. Kırarsan biraz odun çıkar.',
  'molehill': 'Köstebek burada izinsiz kazı yapmış!',
  'mushroomRing': 'Bir gecede bitiveren mantarlar.',
};

/// Malzemesi başka atölyelerden gelen, birkaç aşamalı ürünler.
const _staged = {
  'pastryTable':
      'Malzemeleri öteki atölyelerden gelir. Cheesecake için önce kurabiye, aşk pastası için önce çilekli pasta yap. Köy kahvaltısı menemen, ekmek, peynir ve elma reçeli ister.',
  'loom': 'Ayıcık için önce bir atkı doku, sonra üç yün daha ekle.',
};

GuideSpec kindInfo(String kind, {int level = 1, LandPerk? perk}) {
  final l = level.clamp(1, kMaxItemLevel);
  final tip = kind == 'scarecrow'
      ? '${_tips[kind]} $l. seviyede koruduğu her tarladan ${scarecrowBonus(l)} ürün fazla toplarsın.'
      : _tips[kind];
  final details = <String>[];
  if (kFarmAuras.containsKey(kind)) {
    details.add('Seviye $l · Etki yarıçapı ${auraRadius(kind, l)} birim.');
  }
  if (kProducers.containsKey(kind)) {
    final rate = produceRate(kind, l, perk: perk)
        .toString()
        .replaceFirst(RegExp(r'\.0$'), '')
        .replaceAll('.', ',');
    details.add(
        'Saatte $rate altın birikir, depoda en çok ${storeCap(kind, l, perk: perk)} altın tutulur.');
  }
  if (kind == 'barn') {
    details.add(level <= 0
        ? 'Ambar kurmadan $kStoreBase ürün saklayabilirsiniz.'
        : 'Seviye $l · ${storeCapacity(l)} ürün saklayabilirsiniz.');
  } else if (kind == 'toolShed') {
    details.add(
        'Seviye $l · Üretim süresi %${(100 * l * kShedPerLevel).round()} kısalır.');
  } else if (kind == kCropPlot) {
    final r = recipesOf(kind).first;
    details.add(
        'Seviye $l · Bir ekimde ${jobYield(r, buildingLevel: l)} ${kFarmGoodById[r.output]!.label.toLowerCase()} toplarsın.');
  } else if (kFarmBuildings.contains(kind)) {
    for (final r in recipesOf(kind)) {
      if (kAnimalBuildings.contains(kind)) {
        details.add('Her seferinde ${r.inputs['feed']} yem ister.');
      }
    }
    if (kMachines.contains(kind)) {
      details.add(
          'Tarifler: ${recipesOf(kind).map((r) => goodLower(r.id)).join(', ')}.');
      if (_staged[kind] case final how?) details.add(how);
    }
    details.add(farmLevelText(kind, l)!);
  } else if (details.isEmpty) {
    final growth = kGrowthSpecs[kind];
    if (growth != null) {
      details.add('Her gün sula, ${growth.days.round()} günde büyüsün.');
    }
    // Renklerin fiyatı değişebilir. Başlangıç eşyaları bedelsizdir.
    final points = {
      for (final i in kShopItems)
        if (i.kind == kind) charmOf(i.price, l)
    };
    if (points.isNotEmpty) {
      final range = points.toList()..sort();
      final value =
          range.length == 1 ? '${range.first}' : '${range.first}-${range.last}';
      details.add(
          "Pazar'dan alıp bahçeye koyduğunda${l > 1 ? ' $l. seviyede' : ''} $value aşk puanı verir.");
    }
  }
  if (woodBuild(kind) case final b?) {
    details.add('Marangozda ${b.wood} odun ve ${b.gold} altınla yapılır. '
        'Bahçede ${charmOf(b.price, 1)} aşk puanı verir.');
  }
  if (kCutSpecs[kind] case final cut?) details.add(_cutText(kind, cut));
  return GuideSpec(
      id: 'info.$kind',
      title: gardenKind(kind)?.label ?? 'Bahçe eşyası',
      pages: [
        GuidePage(
            tip ?? 'Bu eşyayla bahçenizde güzel bir köşe oluşturabilirsin.',
            point: true),
        if (details.isNotEmpty) GuidePage(details.join(' '), point: true),
      ]);
}

/// Kesme ya da temizlemenin bedeli ve kazancı. Pazardan parayla alınan
/// fazlalık temizlenmez, bu yüzden cümle köydekileri anlatır.
String _cutText(String kind, CutSpec cut) {
  final gain = [
    if (cut.wood > 0) '${cut.wood} odun',
    '${cut.xp} aşk puanı',
  ].join(' ve ');
  return kCutTrees.contains(kind)
      ? 'Tam boyken kesersen $gain verir.'
      : 'Bahçede kendiliğinden duranı ${cut.cost} altına temizle, $gain kazan.';
}

GuideSpec landInfo(GardenLand land) {
  final tip = switch (land.perk) {
    LandPerk.meadow =>
      'Kümesini, ahırını ve ağılını buraya taşı. Her seferinde bir ürün fazla toplarsın.',
    LandPerk.fertile =>
      'Tarlalarını Verimli Ova’ya taşı. Uzun süren ekinlerde daha çok zaman kazanırsın.',
    LandPerk.creek =>
      'Tarlalarını dereye taşı. Buraya ektiklerin sulama görevlerine de sayılır.',
    LandPerk.sunny =>
      'Atölyelerini ve hayvanlarını tepeye taşı. Taş fırınla başlayabilirsin.',
    LandPerk.orchard =>
      'Elma ağaçlarını ve ahududu çalılarını buraya dik. Süs meyve ağaçları da daha çok altın biriktirir.',
    LandPerk.blossom =>
      'Tarlalarda çiçekli ekinler yetiştir. Arı kutularını ve kovanlı ağaçları da buraya taşı.',
  };
  return GuideSpec(
      id: 'land_${land.id}',
      title: land.label,
      pages: [GuidePage(land.blurb), GuidePage(tip, point: true)]);
}

Future<void> showLandInfo(BuildContext context, GardenLand land) =>
    showGuideInfo(context, landInfo(land));

String? landBadge(GardenLand? land, String kind) => switch (land?.perk) {
      LandPerk.meadow when kAnimalBuildings.contains(kind) =>
        'Çayır +1 ${goodLower(recipesOf(kind).first.id)}',
      LandPerk.orchard when kFruitBuildings.contains(kind) =>
        'Meyve +1 ${goodLower(recipesOf(kind).first.id)}',
      LandPerk.creek when kind == kCropPlot => 'Dere · Sulu',
      LandPerk.fertile when kind == kCropPlot => 'Ova +%20',
      LandPerk.sunny when kLandSunnyKinds.contains(kind) => 'Tepe +%15',
      LandPerk.blossom when kind == kCropPlot => 'Yamaç · Çiçek +1',
      LandPerk.blossom when kLandBlossomKinds.contains(kind) => 'Bal +%25',
      LandPerk.orchard when kLandOrchardKinds.contains(kind) => 'Altın +%25',
      _ => land?.label,
    };
