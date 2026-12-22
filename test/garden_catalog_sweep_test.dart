// Katalog ve çizim taraması: her tür × yön × seviye × mevsim × evre
// çizilebilmeli, boş kalmamalı ve seviye atlayınca görünüşü değişmeli.
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_decor.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_farm.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_houses.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_ranch.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_seats.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_works.dart';
import 'package:hukuk_reels/features/garden/garden_obstacles.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/garden/garden_wood.dart';
import 'package:hukuk_reels/features/shop/shop_catalog.dart';
import 'package:hukuk_reels/features/shop/shop_categories.dart';
import 'package:hukuk_reels/features/shop/upgrades.dart';

void main() {
  final kinds = {
    ...kGardenKinds,
    ...kShopOnlyKinds,
    ...kWoodKinds,
    ...kObstacleGardenKinds,
  };

  test('Her görünüş çizilir: hatasız, dolu ve kendi kutusunda', () {
    final bad = <String>{};
    for (final MapEntry(key: kind, value: spec) in kinds.entries) {
      final tiered = kUpgradableKinds.contains(kind);
      if (tiered && !kTieredKinds.contains(kind)) bad.add('$kind: payı yok');
      for (final season in GardenSeason.values) {
        for (final phase in GardenPhase.values) {
          final t = GardenTime(season, phase, season == GardenSeason.winter,
              phase == GardenPhase.night ? 0 : .5);
          for (final dir in facingCycle(kind)) {
            for (var v = 0; v < spec.variants; v++) {
              Object? before;
              for (var lv = 1; lv <= (tiered ? kMaxItemLevel : 1); lv++) {
                final at = '$kind#$v>$dir@$lv ${season.name} ${phase.name}';
                try {
                  final box = lookBox(kind, dir);
                  final ad = facingArtDir(kind, dir);
                  for (final (name, paint) in [
                    ('ranch', paintRanchLook),
                    ('works', paintWorksLook),
                    ('seats', paintSeatsLook),
                    ('houses', paintHousesLook),
                    ('decor', paintDecorLook),
                    ('farm', paintFarmLook),
                  ]) {
                    final own = paint(kind, v, ad, lv, t);
                    if (own != null &&
                        (own.width != box.w || own.height != box.h)) {
                      bad.add('$kind>$dir@$lv: $name çizimi '
                          '${own.width}×${own.height}, kutu ${box.w}×${box.h}');
                    }
                  }
                  final c = paintLookStill(kind, v, dir, lv, t);
                  if (kind != 'windmill' &&
                      (c.width != box.w || c.height != box.h)) {
                    bad.add('$at: boyut');
                  }
                  var n = 0, hash = 0;
                  for (var y = 0; y < c.height; y++) {
                    for (var x = 0; x < c.width; x++) {
                      final p = c.pixel(x, y);
                      hash = Object.hash(hash, p);
                      if (p.a == 0) continue;
                      n++;
                    }
                  }
                  if (n < 8) bad.add('$at: boş ($n nokta)');
                  if (hash == before) {
                    bad.add('$kind>$dir@$lv: önceki seviyeyle aynı');
                  }
                  before = hash;
                } catch (e) {
                  bad.add('$at: $e');
                }
              }
            }
          }
        }
      }
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('Pazar kataloğu tutarlı', () {
    final bad = <String>[];
    final seen = <String>{};
    final wood = {for (final b in kWoodBuilds) b.kind};
    for (final i in kShopItems) {
      final k = i.kind;
      if (!seen.add('$k#${i.variant}')) bad.add('$k iki kez satılıyor');
      final spec = gardenKind(k);
      if (spec == null) {
        bad.add('$k türü yok');
        continue;
      }
      if ((i.variant ?? 0) >= spec.variants) bad.add('$k çeşidi yok');
      if (i.price <= 0) bad.add('$k fiyatı ${i.price}');
      if (wood.contains(k)) bad.add('$k marangoz işi ama pazarda');
      if (kObstacleGardenKinds.containsKey(k)) bad.add('$k engel ama pazarda');
      if (kindPurpose(k).trim().isEmpty) bad.add('$k açıklaması yok');
      if (spec.label == k || spec.label.trim().isEmpty) bad.add('$k adı yok');
      if (i.seasons != null && i.seasons!.any((s) => s < 0 || s > 3)) {
        bad.add('$k mevsimi');
      }
    }
    for (final b in kWoodBuilds) {
      if (gardenKind(b.kind) == null) bad.add('${b.kind} türü yok');
      if (kindPurpose(b.kind).trim().isEmpty) bad.add('${b.kind} açıklaması');
    }
    for (final k in kUpgradableKinds) {
      if (gardenKind(k) == null) bad.add('$k yükselir ama türü yok');
    }
    for (final k in kFarmKindUnlock.keys) {
      if (!seen.contains('$k#null')) bad.add('$k kilitli ama pazarda yok');
    }
    expect(bad, isEmpty);
  });
}
