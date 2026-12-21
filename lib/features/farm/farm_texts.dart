String? farmUseText(String kind) => switch (kind) {
      'cropPlot' => 'Ekin ek, hasat et.',
      'well' => 'Yakındaki tarlaları kendiliğinden sular.',
      'scarecrow' => 'Yakındaki tarlada hasat artar (seviyeyle +1 → +3).',
      'apiary' => 'Yakındaki çiçekli ekinlerde hasat +1, bal üretir.',
      'toolShed' => 'Bütün üretim seviye başına %4 hızlı.',
      'barn' => 'Ambar sınırı 90 → 320.',
      'chickenCoop' => 'Buğdayla tavukları besle, yumurta topla.',
      'windmill' => 'Buğdayı öğütüp un yap.',
      'stoneOven' => 'Ekmek, kek, pasta ve turta pişir.',
      'firePit' => 'Közde mısır ve domates çorbası hazırla.',
      _ => null,
    };
