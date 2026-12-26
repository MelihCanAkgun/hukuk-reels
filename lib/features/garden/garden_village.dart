// Köy yerleşim planı: 9 düzenli bölge, hiyerarşik yollar ve kalıcı eşya
// kimlikleri. Herkese açık API (değişmez): [buildVillage].

import 'dart:math';

import 'garden_items.dart';

/// Varsayılan köy planı. [beds]: en az bu kadar ekim yatağı ('bed-0'..);
/// hediye i, 'bed-i' yatağında açar.
GardenVillage buildVillage({required int beds}) {
  // En az 6 yatak, 3'ün katına yuvarlanır; tarlada en az 4 sıra (12 yatak)
  // yer hazırdır, üstü geldikçe alt bölüm aşağı kayarak yeni sıralar açılır.
  final bedCount = max(6, ((max(1, beds) + 2) ~/ 3) * 3);
  final bedRows = bedCount ~/ 3;
  final fieldRows = max(4, bedRows);
  final extraY = (fieldRows - 4) * 36;

  const w = 464;
  final h = 482 + extraY;

  // Ana eksen: ev kapısı (cottageX + 18) köyün tam ortasında.
  const mainX = 232;
  const cottageX = mainX - 18; // 214 (ev: 214..252)
  const titleX = mainX - 31; // 201 (62 birimlik tabela ortalı)

  // Gölet: güneybatıda, tarlanın güneyinde.
  final pond = Point(112, 378 + extraY);
  const pondRx = 26;
  const pondRy = 14;

  final zones = _buildZones(w, h, extraY);
  final paths = _buildPaths(mainX, fieldRows, extraY);
  final items = <GardenItem>[
    ..._buildFrontYard(mainX),
    ..._buildLamps(mainX, extraY),
    ..._buildPlaza(mainX),
    ..._buildMidTransitions(),
    ..._buildWoodshed(),
    ..._buildVegetableField(bedCount, fieldRows, extraY),
    ..._buildOrchard(),
    ..._buildFlowerGarden(),
    ..._buildPondShore(extraY),
    ..._buildPicnicLawn(extraY),
    ..._buildNaturalBorder(extraY),
  ];

  return GardenVillage(
    w: w,
    h: h,
    cottageX: cottageX,
    titleX: titleX,
    pond: pond,
    pondRx: pondRx,
    pondRy: pondRy,
    paths: paths,
    trail: _trail(mainX, h, extraY),
    zones: zones,
    items: items,
  );
}

// ── Zemin bölgeleri ──

List<GardenZone> _buildZones(int w, int h, int extraY) => [
      // Doğal çayır çerçevesi (kenarlar ve alt orman sınırı).
      GardenZone(Rectangle(0, 0, 34, h), GardenZoneStyle.meadow),
      GardenZone(Rectangle(w - 30, 0, 30, h), GardenZoneStyle.meadow),
      GardenZone(Rectangle(0, h - 54, w, 54), GardenZoneStyle.meadow),
      // Gölet kıyısı çayırı.
      GardenZone(Rectangle(34, 316 + extraY, 184, 112), GardenZoneStyle.meadow),
      // Ön bahçe çimi (ev ve büyük çam çevresi).
      const GardenZone(Rectangle(140, 0, 184, 96), GardenZoneStyle.lawn),
      // Meyve bahçesi (kuzeydoğu).
      const GardenZone(Rectangle(314, 8, 120, 170), GardenZoneStyle.orchard),
      // Sebze tarlası (batı orta; 12+ yataklık sürülmüş toprak).
      GardenZone(Rectangle(38, 114, 130, 180 + extraY), GardenZoneStyle.field),
      // Köy meydanı (merkez taş döşeme).
      const GardenZone(Rectangle(176, 174, 112, 86), GardenZoneStyle.plaza),
      // Çiçek bahçesi (doğu orta, biçilmiş çim).
      const GardenZone(Rectangle(298, 198, 136, 114), GardenZoneStyle.lawn),
      // Piknik çimi (güneydoğu).
      GardenZone(Rectangle(256, 320 + extraY, 176, 106), GardenZoneStyle.lawn),
    ];

// ── Yol ağı ──

List<GardenPath> _buildPaths(int mainX, int fieldRows, int extraY) {
  final lastRowY = 156 + (fieldRows - 1) * 36;
  final southJunctionY = 358 + extraY;

  return [
    // Ana cadde (parke taş): evin kapısından merkez meydanın kuzey kenarına.
    GardenPath(
      [Point(mainX, 0), Point(mainX, 176)],
      12,
      GardenPathStyle.cobble,
    ),
    // Kuzeybatı çakıl yolu: ana caddeden odunluk köşesine.
    GardenPath(
      [
        Point(mainX, 106),
        const Point(122, 106),
        const Point(122, 82),
        const Point(80, 82),
      ],
      6,
      GardenPathStyle.gravel,
    ),
    // Kuzeydoğu çakıl yolu: ana caddeden meyve bahçesinin iç yürüyüş koridoruna.
    GardenPath(
      [Point(mainX, 106), const Point(392, 106)],
      6,
      GardenPathStyle.gravel,
    ),
    // Meydan batı çıkışı (çakıl): sebze tarlası ana girişine.
    const GardenPath(
      [Point(176, 216), Point(162, 216)],
      8,
      GardenPathStyle.gravel,
    ),
    // Meydan doğu çıkışı (çakıl): çiçek bahçesinin simetrik yürüyüş eksenine.
    const GardenPath(
      [Point(288, 216), Point(368, 216), Point(368, 300)],
      6,
      GardenPathStyle.gravel,
    ),
    // Meydan güney yolu (çakıl): güney kavşağına ve piknik çimine.
    GardenPath(
      [Point(mainX, 260), Point(mainX, southJunctionY)],
      8,
      GardenPathStyle.gravel,
    ),
    GardenPath(
      [Point(mainX, southJunctionY), Point(288, southJunctionY)],
      6,
      GardenPathStyle.gravel,
    ),
    // Gölet basamak taşları: güney kavşağından kuyunun yanından gölet kıyısına.
    GardenPath(
      [
        Point(mainX, southJunctionY),
        Point(180, southJunctionY),
        Point(150, 374 + extraY),
      ],
      5,
      GardenPathStyle.stepping,
    ),
    // Sebze tarlası ana toprak yolu (kuzey yolundan son sıraya).
    GardenPath(
      [const Point(162, 106), Point(162, lastRowY + 19)],
      6,
      GardenPathStyle.dirt,
    ),
    // Yatak sıraları arasındaki ince toprak patikalar.
    for (var r = 0; r < fieldRows - 1; r++)
      GardenPath(
        [Point(52, 156 + r * 36 + 19), Point(162, 156 + r * 36 + 19)],
        5,
        GardenPathStyle.dirt,
      ),
  ];
}

/// Güney kavşağından çiçeklerin arasından ormana inen patika; ağaçların içinde
/// kaybolur.
List<Point<int>> _trail(int mainX, int h, int extraY) => [
      Point(mainX, 358 + extraY),
      Point(mainX - 2, 392 + extraY),
      Point(mainX + 6, h - 64),
      Point(mainX + 17, h - 36),
      Point(mainX + 17, h - 6),
      Point(mainX + 10, h + 22),
      Point(mainX + 6, h + 48),
      Point(mainX + 22, h + 72),
      Point(mainX + 60, h + 86),
    ];

// ── 1. Ön bahçe (ev, büyük çam, kedi kulübesi, kardan adam, çitler) ──

List<GardenItem> _buildFrontYard(int mainX) => [
      // İlk ekranda görünen ana ögeler.
      const GardenItem('cat-house', 'catHouse', 184, 44),
      // Ustaların kulübesi: inşaat yokken ikisi burada dinlenir.
      const GardenItem('builder-hut', 'builderHut', 140, 40),
      const GardenItem('big-pine', 'bigPine', 278, 46),
      const GardenItem('snowman', 'snowman', 264, 74),
      GardenItem('front-arch', 'gardenArch', mainX, 92),
      GardenItem('front-mailbox', 'mailbox', mainX + 18, 96),
      // Evin girişini yumuşatan çiçekler ve kuş evi.
      const GardenItem('front-flowers-l', 'flowers', 206, 22, variant: 0),
      const GardenItem('front-flowers-r', 'flowers', 258, 22, variant: 2),
      const GardenItem('front-birdhouse', 'birdhouse', 310, 34, variant: 0),
      // Kemeri çerçeveleyen uyumlu beyaz çit + gül çalısı + çit çalısı sınırı.
      const GardenItem('front-hedge-l', 'hedge', 154, 92, variant: 0),
      const GardenItem('front-rose-fence-l', 'roseBush', 177, 92, variant: 0),
      const GardenItem('front-fence-l', 'picketFence', 200, 92, variant: 0),
      const GardenItem('front-fence-r', 'picketFence', 264, 92, variant: 0),
      const GardenItem('front-rose-fence-r', 'roseBush', 287, 92, variant: 1),
      const GardenItem('front-hedge-r', 'hedge', 310, 92, variant: 1),
      // Bahçe içi çiçek tarhları ve gül çalıları.
      const GardenItem('front-bed-l1', 'flowerBed', 162, 76, variant: 0),
      const GardenItem('front-bed-l2', 'flowerBed', 196, 76, variant: 1),
      const GardenItem('front-bed-r1', 'flowerBed', 298, 76, variant: 2),
      const GardenItem('front-rose-l1', 'roseBush', 148, 56, variant: 0),
      const GardenItem('front-rose-l2', 'roseBush', 208, 60, variant: 1),
      const GardenItem('front-rose-r1', 'roseBush', 302, 56, variant: 0),
    ];

// ── Sokak lambaları (ana cadde ritmi + meydan köşeleri + bölge girişleri) ──

List<GardenItem> _buildLamps(int mainX, int extraY) => [
      // Ana cadde: sağ-sol dönüşümlü ritim (ev, kemer ve tabela ile örtüşmez).
      GardenItem('street-lamp-1', 'lamp', mainX - 8, 28),
      GardenItem('street-lamp-2', 'lamp', mainX + 8, 62),
      GardenItem('street-lamp-3', 'lamp', mainX - 8, 124),
      GardenItem('street-lamp-4', 'lamp', mainX + 8, 160),
      // Meydanın dört taş köşesi (banklardan temiz uzaklıkta).
      const GardenItem('plaza-lamp-nw', 'lamp', 182, 180),
      const GardenItem('plaza-lamp-ne', 'lamp', 282, 180),
      const GardenItem('plaza-lamp-sw', 'lamp', 182, 256),
      const GardenItem('plaza-lamp-se', 'lamp', 282, 256),
      // Güney ana aks (sağ-sol ritmin devamı).
      GardenItem('south-lamp-1', 'lamp', mainX + 7, 300 + extraY),
      GardenItem('south-lamp-2', 'lamp', mainX - 7, 342 + extraY),
      // Bölge giriş lambaları.
      const GardenItem('woodshed-lamp', 'lamp', 116, 102),
      const GardenItem('orchard-lamp', 'lamp', 352, 110),
      const GardenItem('field-lamp', 'lamp', 168, 210),
      const GardenItem('garden-lamp', 'lamp', 318, 212),
      GardenItem('picnic-lamp', 'lamp', 268, 354 + extraY),
    ];

// ── 7. Köy meydanı (çeşme, banklar, yön tabelası, dış saksılar) ──

List<GardenItem> _buildPlaza(int mainX) => [
      GardenItem('plaza-fountain', 'fountain', mainX, 220),
      const GardenItem('plaza-bench-nw', 'bench', 201, 194),
      const GardenItem('plaza-bench-ne', 'bench', 263, 194),
      const GardenItem('plaza-bench-sw', 'bench', 201, 246),
      const GardenItem('plaza-bench-se', 'bench', 263, 246),
      // Güney çıkışında banklardan tamamen ayrı duran yön tabelası.
      GardenItem('plaza-signpost', 'signpost', mainX + 9, 256),
      // Meydanın kuzey girişini çerçeveleyen saksı kasaları.
      const GardenItem('plaza-planter-w', 'planter', 204, 168, variant: 0),
      const GardenItem('plaza-planter-e', 'planter', 260, 168, variant: 2),
    ];

// ── Orta cadde geçiş köşeleri (ana cadde ↔ tarla & meyve bahçesi dengesi) ──

List<GardenItem> _buildMidTransitions() => const [
      // Batı: ahşap tarla çiti ve hasat fıçısı.
      GardenItem('field-rail-fence', 'picketFence', 194, 118, variant: 1),
      GardenItem('field-barrel', 'barrel', 204, 148, variant: 1),
      GardenItem('mid-bush-w', 'bush', 184, 164, variant: 1),
      // Doğu: ahşap meyve bahçesi çiti ve yanında çiçekli kiraz ağacı.
      GardenItem('orchard-rail-fence', 'picketFence', 262, 118, variant: 1),
      GardenItem('mid-cherry', 'cherry', 292, 158),
      GardenItem('mid-flowers-e', 'flowers', 256, 144, variant: 0),
      GardenItem('mid-bush-e', 'bush', 306, 174, variant: 3),
    ];

// ── 8. Odunluk köşesi (alet kulübesi, odun, fıçılar, kütük) ──

List<GardenItem> _buildWoodshed() => const [
      GardenItem('woodshed-shed', 'toolShed', 68, 52),
      GardenItem('woodshed-woodpile', 'woodpile', 102, 56),
      GardenItem('woodshed-barrel-1', 'barrel', 46, 56, variant: 0),
      GardenItem('woodshed-barrel-2', 'barrel', 46, 68, variant: 1),
      GardenItem('woodshed-crates', 'crates', 66, 68),
      GardenItem('woodshed-stump', 'stump', 104, 72),
      GardenItem('woodshed-fence', 'picketFence', 92, 96, variant: 1),
      GardenItem('woodshed-bush', 'bush', 114, 32, variant: 1),
      GardenItem('woodshed-rock', 'rock', 48, 94, variant: 0),
      GardenItem('woodshed-mushrooms', 'mushrooms', 64, 96),
    ];

// ── 2. Sebze tarlası (3'lü sıralar, çit çalıları, korkuluk, el arabası) ──

List<GardenItem> _buildVegetableField(int bedCount, int fieldRows, int extraY) {
  final southHedgeY = 294 + extraY;
  return [
    // Ekim yatakları: okuma sırasında ('bed-0'..), 36×36 adımla.
    for (var i = 0; i < bedCount; i++)
      GardenItem(
        'bed-$i',
        'bed',
        66 + (i % 3) * 36,
        156 + (i ~/ 3) * 36,
      ),
    // Kuzey çit çalısı (ilk yatak sırasının bitki alanı için 29 br üstte).
    const GardenItem('field-hedge-n1', 'hedge', 52, 118, variant: 0),
    const GardenItem('field-hedge-n2', 'hedge', 77, 118, variant: 1),
    const GardenItem('field-hedge-n3', 'hedge', 102, 118, variant: 0),
    const GardenItem('field-hedge-n4', 'hedge', 127, 118, variant: 1),
    // Güney çit çalısı (son yatak sırasının tabela boşluğu altında).
    GardenItem('field-hedge-s1', 'hedge', 52, southHedgeY, variant: 1),
    GardenItem('field-hedge-s2', 'hedge', 77, southHedgeY, variant: 0),
    GardenItem('field-hedge-s3', 'hedge', 102, southHedgeY, variant: 1),
    GardenItem('field-hedge-s4', 'hedge', 127, southHedgeY, variant: 0),
    // Tarla yardımcıları: korkuluk, el arabası, kasalar.
    const GardenItem('field-scarecrow', 'scarecrow', 42, 192),
    GardenItem('barrow', 'barrow', 184, 278 + extraY),
    const GardenItem('field-crates', 'crates', 184, 146),
  ];
}

// ── 3. Meyve bahçesi (düzenli 3×3 ızgara, kovanlı ağaç, arı kutuları, saman) ──

List<GardenItem> _buildOrchard() {
  const cols = [332, 372, 412];
  const rows = [50, 90, 136];
  final items = <GardenItem>[];
  for (var r = 0; r < rows.length; r++) {
    for (var c = 0; c < cols.length; c++) {
      if (r == 2 && c == 2) {
        items.add(GardenItem('hive-tree', 'hiveTree', cols[c], rows[r]));
      } else {
        items.add(GardenItem(
          'orchard-tree-r${r}c$c',
          'fruitTree',
          cols[c],
          rows[r],
          variant: (r + c) % 3,
        ));
      }
    }
  }
  items.addAll(const [
    GardenItem('orchard-apiary-1', 'apiary', 382, 166),
    GardenItem('orchard-apiary-2', 'apiary', 398, 166),
    GardenItem('orchard-apiary-3', 'apiary', 414, 166),
    GardenItem('orchard-haystack', 'haystack', 336, 166),
    GardenItem('orchard-flowers', 'flowers', 360, 168, variant: 1),
  ]);
  return items;
}

// ── 5. Çiçek bahçesi (x = 368 ekseninde tam simetrik düzen) ──

List<GardenItem> _buildFlowerGarden() => const [
      GardenItem('garden-arch', 'gardenArch', 368, 228),
      GardenItem('garden-planter-l', 'planter', 338, 206, variant: 1),
      GardenItem('garden-planter-r', 'planter', 398, 206, variant: 2),
      // Simetrik lavanta sıraları.
      GardenItem('garden-lavender-l1', 'lavender', 336, 238),
      GardenItem('garden-lavender-r1', 'lavender', 400, 238),
      GardenItem('garden-lavender-l2', 'lavender', 336, 296),
      GardenItem('garden-lavender-r2', 'lavender', 400, 296),
      // Simetrik çiçek tarhları (alternatif çeşitler).
      GardenItem('garden-bed-l1', 'flowerBed', 336, 256, variant: 0),
      GardenItem('garden-bed-r1', 'flowerBed', 400, 256, variant: 1),
      GardenItem('garden-bed-l2', 'flowerBed', 336, 276, variant: 2),
      GardenItem('garden-bed-r2', 'flowerBed', 400, 276, variant: 0),
      // Köşelerde gül çalıları ve yanlarda ayçiçekleri (çakışmasız dikey ritim).
      GardenItem('garden-rose-l1', 'roseBush', 310, 236, variant: 0),
      GardenItem('garden-rose-r1', 'roseBush', 426, 236, variant: 1),
      GardenItem('garden-rose-l2', 'roseBush', 310, 298, variant: 1),
      GardenItem('garden-rose-r2', 'roseBush', 426, 298, variant: 0),
      GardenItem('garden-sunflowers-l1', 'sunflowers', 310, 256),
      GardenItem('garden-sunflowers-r1', 'sunflowers', 426, 256),
      GardenItem('garden-sunflowers-l2', 'sunflowers', 310, 280),
      GardenItem('garden-sunflowers-r2', 'sunflowers', 426, 280),
      // Yürüyüş yolunun ucunda kuş evi.
      GardenItem('garden-birdhouse', 'birdhouse', 368, 309, variant: 1),
    ];

// ── 4. Gölet kıyısı (kuyu, suya bakan bank, sazlar, kayalar, kütük) ──

List<GardenItem> _buildPondShore(int extraY) => [
      GardenItem('well', 'well', 178, 344 + extraY),
      GardenItem('pond-bench', 'bench', 112, 348 + extraY),
      GardenItem('pond-reeds-nw', 'reeds', 74, 366 + extraY, variant: 0),
      GardenItem('pond-reeds-ne', 'reeds', 152, 358 + extraY, variant: 1),
      GardenItem('pond-reeds-sw', 'reeds', 76, 398 + extraY, variant: 1),
      GardenItem('pond-reeds-se', 'reeds', 150, 398 + extraY, variant: 0),
      GardenItem('pond-rock-w', 'rock', 72, 382 + extraY, variant: 0),
      GardenItem('pond-rock-s', 'rock', 126, 406 + extraY, variant: 1),
      GardenItem('pond-rock-ne', 'rock', 154, 342 + extraY, variant: 0),
      GardenItem('pond-log', 'log', 94, 406 + extraY),
      GardenItem('pond-grass-1', 'tallGrass', 58, 354 + extraY, variant: 0),
      GardenItem('pond-grass-2', 'tallGrass', 58, 394 + extraY, variant: 1),
      GardenItem('pond-grass-3', 'tallGrass', 110, 414 + extraY, variant: 2),
      GardenItem('pond-flowers-1', 'flowers', 84, 348 + extraY, variant: 2),
      GardenItem('pond-mushrooms', 'mushrooms', 70, 412 + extraY),
    ];

// ── 6. Piknik çimi (meşe gölgesinde piknik örtüsü, salıncak, çardak) ──

List<GardenItem> _buildPicnicLawn(int extraY) => [
      GardenItem('picnic-oak', 'oak', 318, 348 + extraY, variant: 0),
      GardenItem('picnic-blanket', 'picnic', 318, 372 + extraY),
      GardenItem('picnic-gazebo', 'gazebo', 392, 366 + extraY),
      GardenItem('picnic-swing', 'swing', 286, 398 + extraY),
      GardenItem('picnic-bench', 'bench', 362, 398 + extraY),
      GardenItem('picnic-birdhouse', 'birdhouse', 348, 342 + extraY,
          variant: 0),
      GardenItem('picnic-bush', 'bush', 284, 334 + extraY, variant: 2),
      GardenItem('picnic-flowers-1', 'flowers', 260, 392 + extraY, variant: 0),
      GardenItem('picnic-rose', 'roseBush', 418, 394 + extraY, variant: 0),
      // Güney cadde geçişini yumuşatan çiçek ve çalı.
      GardenItem('south-flowers-w', 'flowers', 206, 318 + extraY, variant: 1),
      GardenItem('south-flowers-e', 'flowers', 266, 298 + extraY, variant: 3),
      GardenItem('south-bush-e', 'bush', 280, 310 + extraY, variant: 0),
    ];

// ── 9. Doğal orman kenarı (3-5'li doğal kümeler; sol, sağ ve güney) ──

List<GardenItem> _buildNaturalBorder(int extraY) => [
      // Batı kenarı: 4 doğal küme.
      const GardenItem('border-oak-1', 'oak', 22, 42, variant: 1),
      const GardenItem('border-birch-1', 'birch', 16, 74, variant: 0),
      const GardenItem('border-bush-1', 'bush', 24, 92, variant: 0),
      const GardenItem('border-mushrooms-1', 'mushrooms', 14, 102),

      const GardenItem('border-pine-1', 'smallPine', 18, 144, variant: 0),
      const GardenItem('border-cherry-1', 'cherry', 20, 168),
      const GardenItem('border-bush-2', 'bush', 18, 198, variant: 2),
      const GardenItem('border-rock-1', 'rock', 22, 212, variant: 1),

      const GardenItem('border-birch-2', 'birch', 16, 246, variant: 1),
      const GardenItem('border-pine-2', 'smallPine', 24, 274, variant: 1),
      const GardenItem('border-stump-1', 'stump', 18, 290),

      GardenItem('border-oak-2', 'oak', 22, 346 + extraY, variant: 0),
      GardenItem('border-birch-3', 'birch', 18, 378 + extraY, variant: 0),
      GardenItem('border-bush-3', 'bush', 24, 400 + extraY, variant: 3),
      GardenItem('border-rock-2', 'rock', 18, 416 + extraY, variant: 0),

      // Doğu kenarı: 3 doğal küme (meyve bahçesi batıya çekildiği için ferah).
      const GardenItem('border-birch-4', 'birch', 448, 46, variant: 1),
      const GardenItem('border-pine-3', 'smallPine', 444, 82, variant: 0),
      const GardenItem('border-bush-4', 'bush', 448, 110, variant: 1),

      const GardenItem('border-cherry-2', 'cherry', 444, 186),
      const GardenItem('border-pine-4', 'smallPine', 450, 214, variant: 1),
      const GardenItem('border-grass-2', 'tallGrass', 446, 234, variant: 0),

      GardenItem('border-oak-3', 'oak', 444, 336 + extraY, variant: 1),
      GardenItem('border-birch-5', 'birch', 450, 368 + extraY, variant: 0),
      GardenItem('border-bush-5', 'bush', 446, 392 + extraY, variant: 0),
      GardenItem('border-stump-2', 'stump', 448, 410 + extraY),

      // Güney orman sınırı: 5 doğal küme (üstteki gölet ve piknikten temiz boşlukla).
      // S1 (güneybatı korusu).
      GardenItem('border-pine-5', 'smallPine', 34, 454 + extraY, variant: 1),
      GardenItem('border-oak-4', 'oak', 64, 466 + extraY, variant: 0),
      GardenItem('border-bush-6', 'bush', 44, 474 + extraY, variant: 2),
      GardenItem('border-stump-3', 'stump', 92, 462 + extraY),
      GardenItem('border-grass-3', 'tallGrass', 86, 474 + extraY, variant: 1),

      // S2 (gölet güneyi).
      GardenItem('border-cherry-3', 'cherry', 138, 462 + extraY),
      GardenItem('border-birch-6', 'birch', 168, 468 + extraY, variant: 1),
      GardenItem('border-bush-7', 'bush', 152, 475 + extraY, variant: 0),
      GardenItem('border-mushrooms-4', 'mushrooms', 186, 460 + extraY),
      GardenItem('border-rock-3', 'rock', 198, 472 + extraY, variant: 1),

      // S3 (güney orta çayır geçişi).
      GardenItem('border-flowers-2', 'flowers', 218, 448 + extraY, variant: 0),
      GardenItem('border-pine-6', 'smallPine', 238, 466 + extraY, variant: 0),
      GardenItem('border-flowers-3', 'flowers', 258, 450 + extraY, variant: 2),
      GardenItem('border-grass-4', 'tallGrass', 226, 474 + extraY, variant: 2),

      // S4 (piknik güneyi).
      GardenItem('border-birch-7', 'birch', 298, 464 + extraY, variant: 0),
      GardenItem('border-cherry-4', 'cherry', 330, 468 + extraY),
      GardenItem('border-bush-8', 'bush', 314, 475 + extraY, variant: 3),
      GardenItem('border-mushrooms-5', 'mushrooms', 358, 472 + extraY),

      // S5 (güneydoğu korusu).
      GardenItem('border-oak-5', 'oak', 394, 464 + extraY, variant: 1),
      GardenItem('border-pine-7', 'smallPine', 428, 464 + extraY, variant: 1),
      GardenItem('border-bush-9', 'bush', 412, 474 + extraY, variant: 1),
      GardenItem('border-stump-4', 'stump', 378, 472 + extraY),
      GardenItem('border-rock-5', 'rock', 446, 470 + extraY, variant: 0),
    ];
