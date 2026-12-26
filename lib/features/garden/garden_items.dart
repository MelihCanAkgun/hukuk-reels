// ORTAK SÖZLEŞME (köy yerleşimi, taşınabilir eşyalar, eşitleme).
// Bu dosyayı yalnız orkestra şefi değiştirir; ajanlar okur ve kullanır.

import 'dart:math';

import 'package:flutter/foundation.dart';

import 'garden_facing.dart';
import 'garden_shop_kinds.dart';

/// Köydeki yerleştirilmiş bir eşya.
///
/// Koordinatlar KÖY koordinatıdır: x 0..[GardenVillage.w], y 0..[GardenVillage.h];
/// y = 0 zemin çizgisidir (ufuktaki çitin dibi), y büyüdükçe izleyiciye yaklaşır.
/// ([x], [y]) eşyanın AYAK noktasıdır: yere değdiği alt orta nokta. Derinlik
/// sırası da bu y'ye göredir (büyük y önde çizilir).
@immutable
class GardenItem {
  const GardenItem(this.uid, this.kind, this.x, this.y,
      {this.variant = 0, this.dir = 0});

  /// Kalıcı kimlik ('tree-3', 'bed-0', 'lamp-2'...). Taşımalar bu kimlikle
  /// kaydedilir; bir sürümden ötekine aynı eşya aynı uid'yi korur.
  final String uid;

  /// [kGardenKinds] anahtarı.
  final String kind;
  final int x, y;

  /// 0..[GardenKind.variants]-1
  final int variant;

  final int dir;
  GardenKind get spec => facedKind(kind, dir);

  GardenItem turned(int dir) =>
      GardenItem(uid, kind, x, y, variant: variant, dir: normFacing(kind, dir));

  GardenItem moved(int nx, int ny) =>
      GardenItem(uid, kind, nx, ny, variant: variant, dir: dir);

  /// Sprite'ın köydeki sol üst köşesi.
  Point<int> get spriteTopLeft => Point(x - spec.ax, y - spec.ay);

  /// Çarpışma ayak izi: ayak noktasında ortalanmış, yukarı doğru [GardenKind.fh].
  Rectangle<int> get footprint =>
      Rectangle(x - spec.fw ~/ 2, y - spec.fh + 1, spec.fw, spec.fh);

  @override
  String toString() => 'GardenItem($uid,$kind,$x,$y,v$variant)';
}

/// Bir eşya türü: sprite boyutu, ayak noktası, ayak izi ve davranış ipuçları.
@immutable
class GardenKind {
  const GardenKind(
    this.id,
    this.w,
    this.h, {
    int? ax,
    int? ay,
    required this.fw,
    required this.fh,
    this.variants = 1,
    this.movable = true,
    this.onPath = false,
    this.sound = 'fence_tap',
    required this.label,
  })  : ax = ax ?? w ~/ 2,
        ay = ay ?? h - 1;

  final String id;

  /// Sprite boyutu (piksel = köy birimi). Ressamlar TAM bu boyutta çizer.
  final int w, h;

  /// Sprite içinde ayak noktası (varsayılan: alt orta).
  final int ax, ay;

  /// Çarpışma ayak izi genişliği/yüksekliği (sprite'tan küçük: yalnız yere
  /// basan kısım; ağaç için gövde, çit için ince şerit).
  final int fw, fh;
  final int variants;

  /// false: düzenleme modunda taşınamaz.
  final bool movable;

  /// true: yolun üstüne konabilir (lamba, tabela). false: yola konamaz.
  final bool onPath;

  /// Dokununca çalan varsayılan ses (assets/sfx/garden/AD.wav).
  final String sound;

  /// Türkçe ad (erişilebilirlik, "taşınıyor" ipucu).
  final String label;
}

/// Tüm türler. Var olan çizimler (garden_extras.dart / garden_props.dart) ve
/// yeni çizimler (garden_decor_built.dart, garden_decor_nature.dart).
const Map<String, GardenKind> kGardenKinds = {
  // ── Var olanlar (özel çizilenler: bed, lamp, bigPine, catHouse, snowman) ──
  'bed': GardenKind('bed', 28, 12,
      ay: 11, fw: 30, fh: 14, sound: 'soil_dig', label: 'Ekim yatağı'),
  'lamp': GardenKind('lamp', 9, 28,
      fw: 5, fh: 3, onPath: true, sound: 'lamp_tink', label: 'Sokak lambası'),
  'bigPine': GardenKind('bigPine', 48, 72,
      fw: 16, fh: 7, sound: 'pine_rustle', label: 'Büyük çam'),
  'catHouse': GardenKind('catHouse', 32, 27,
      fw: 28, fh: 10, sound: 'knock_house', label: 'Kedi kulübesi'),
  'snowman': GardenKind('snowman', 19, 24,
      fw: 12, fh: 5, sound: 'snow_poof', label: 'Kardan adam'),
  'fruitTree': GardenKind('fruitTree', 34, 46,
      fw: 10, fh: 5, variants: 3, sound: 'tree_rustle', label: 'Meyve ağacı'),
  'hiveTree': GardenKind('hiveTree', 34, 46,
      fw: 10, fh: 5, sound: 'hive_buzz', label: 'Kovanlı ağaç'),
  'bench': GardenKind('bench', 20, 13,
      fw: 18, fh: 5, sound: 'fence_tap', label: 'Bank'),
  'well': GardenKind('well', 24, 30,
      fw: 22, fh: 9, sound: 'well_bucket', label: 'Kuyu'),
  'barrow': GardenKind('barrow', 24, 15,
      fw: 20, fh: 5, sound: 'fence_tap', label: 'El arabası'),
  'flowers': GardenKind('flowers', 12, 10,
      fw: 10, fh: 4, variants: 4, sound: 'bush_rustle', label: 'Çiçekler'),
  'rock': GardenKind('rock', 14, 9,
      fw: 12, fh: 5, variants: 2, sound: 'fence_tap', label: 'Taş'),
  'mushrooms': GardenKind('mushrooms', 11, 8,
      fw: 9, fh: 3, sound: 'snow_poof', label: 'Mantarlar'),

  // ── Yeni yapılar (garden_decor_built.dart → paintBuiltDecor) ──
  'picketFence': GardenKind('picketFence', 24, 12,
      fw: 24, fh: 3, variants: 2, label: 'Çit'),
  'gardenArch': GardenKind('gardenArch', 30, 34,
      fw: 30, fh: 3, onPath: true, sound: 'bush_rustle', label: 'Güllü kemer'),
  'gazebo': GardenKind('gazebo', 46, 42,
      fw: 42, fh: 14, sound: 'bulbs_twinkle', label: 'Çardak'),
  'swing': GardenKind('swing', 30, 30,
      fw: 28, fh: 6, sound: 'sign_creak', label: 'Salıncak'),
  'birdhouse': GardenKind('birdhouse', 10, 26,
      fw: 4, fh: 3, variants: 2, sound: 'bird_chirp', label: 'Kuş evi'),
  'fountain': GardenKind('fountain', 30, 22,
      fw: 28, fh: 10, sound: 'water_plop', label: 'Çeşme'),
  'mailbox': GardenKind('mailbox', 9, 16,
      fw: 4, fh: 3, onPath: true, sound: 'door_bell', label: 'Posta kutusu'),
  'signpost': GardenKind('signpost', 18, 24,
      fw: 4, fh: 3, onPath: true, sound: 'sign_creak', label: 'Yön tabelası'),
  'barrel': GardenKind('barrel', 10, 13,
      fw: 9, fh: 4, variants: 2, sound: 'water_plop', label: 'Fıçı'),
  'crates': GardenKind('crates', 18, 14,
      fw: 17, fh: 5, sound: 'fence_tap', label: 'Kasalar'),
  'haystack': GardenKind('haystack', 22, 16,
      fw: 20, fh: 6, sound: 'bush_rustle', label: 'Saman balyası'),
  'scarecrow': GardenKind('scarecrow', 13, 29,
      ax: 6, fw: 4, fh: 3, sound: 'bush_rustle', label: 'Korkuluk'),
  'picnic': GardenKind('picnic', 30, 14,
      fw: 28, fh: 10, sound: 'heart_pop', label: 'Piknik örtüsü'),
  'builderHut': GardenKind('builderHut', 18, 20,
      fw: 16, fh: 6, sound: 'knock_door', label: 'Usta kulübesi'),
  'toolShed': GardenKind('toolShed', 38, 36,
      fw: 32, fh: 13, sound: 'knock_door', label: 'Alet kulübesi'),
  'planter': GardenKind('planter', 20, 12,
      fw: 20, fh: 5, variants: 3, sound: 'bush_rustle', label: 'Saksı kasası'),
  'apiary': GardenKind('apiary', 12, 16,
      fw: 11, fh: 5, sound: 'hive_buzz', label: 'Arı kutusu'),
  'woodpile': GardenKind('woodpile', 24, 13,
      fw: 22, fh: 6, sound: 'fence_tap', label: 'Odun yığını'),

  // ── Yeni doğa (garden_decor_nature.dart → paintNatureDecor) ──
  'oak': GardenKind('oak', 44, 52,
      fw: 10, fh: 5, variants: 2, sound: 'tree_rustle', label: 'Meşe'),
  'birch': GardenKind('birch', 26, 48,
      fw: 6, fh: 4, variants: 2, sound: 'tree_rustle', label: 'Huş'),
  'cherry': GardenKind('cherry', 38, 44,
      fw: 8, fh: 4, sound: 'tree_rustle', label: 'Kiraz ağacı'),
  'smallPine': GardenKind('smallPine', 20, 34,
      fw: 8, fh: 4, variants: 2, sound: 'pine_rustle', label: 'Çam'),
  'bush': GardenKind('bush', 18, 12,
      fw: 16, fh: 6, variants: 4, sound: 'bush_rustle', label: 'Çalı'),
  'hedge': GardenKind('hedge', 24, 12,
      fw: 24, fh: 5, variants: 2, sound: 'bush_rustle', label: 'Çit çalısı'),
  'flowerBed': GardenKind('flowerBed', 26, 12,
      fw: 26, fh: 8, variants: 3, sound: 'bush_rustle', label: 'Çiçek tarhı'),
  'roseBush': GardenKind('roseBush', 14, 12,
      fw: 12, fh: 5, variants: 2, sound: 'bush_rustle', label: 'Gül'),
  'sunflowers': GardenKind('sunflowers', 14, 22,
      fw: 12, fh: 4, sound: 'bush_rustle', label: 'Ayçiçekleri'),
  'lavender': GardenKind('lavender', 24, 10,
      fw: 24, fh: 5, sound: 'bush_rustle', label: 'Lavanta'),
  'tallGrass': GardenKind('tallGrass', 12, 8,
      fw: 10, fh: 3, variants: 3, sound: 'bush_rustle', label: 'Uzun otlar'),
  'reeds': GardenKind('reeds', 12, 14,
      fw: 10, fh: 3, variants: 2, sound: 'bush_rustle', label: 'Sazlar'),
  'stump': GardenKind('stump', 12, 9,
      fw: 11, fh: 5, sound: 'fence_tap', label: 'Kütük'),
  'log': GardenKind('log', 20, 8,
      fw: 20, fh: 5, sound: 'fence_tap', label: 'Devrik ağaç'),
  'pumpkins': GardenKind('pumpkins', 16, 9,
      fw: 15, fh: 5, sound: 'soil_dig', label: 'Balkabakları'),
};

/// Yol döşemesi.
enum GardenPathStyle {
  /// Ana cadde: düzgün parke taşı.
  cobble,

  /// Toprak patika (tarla arası).
  dirt,

  /// Çakıl (bahçe içi yürüyüş yolu).
  gravel,

  /// Seyrek basamak taşları (çimde).
  stepping,
}

/// Bir yol: köy koordinatlarında kırık çizgi, [width] birim genişliğinde.
@immutable
class GardenPath {
  const GardenPath(this.points, this.width, this.style);
  final List<Point<int>> points;
  final int width;
  final GardenPathStyle style;
}

/// Zemin bölgesi (dokuya ipucu; çim türü, meydan taşı...).
enum GardenZoneStyle {
  /// Kısa biçilmiş çim (ev önü, piknik alanı).
  lawn,

  /// Kır çiçekli çayır (kenarlar).
  meadow,

  /// Taş döşeli meydan (köy ortası).
  plaza,

  /// Sürülmüş tarla toprağı (sebze bahçesi zemini; yataklar bunun üstünde).
  field,

  /// Meyve bahçesi çimi (daha koyu, yaprak gölgeli).
  orchard,
}

@immutable
class GardenZone {
  const GardenZone(this.rect, this.style);
  final Rectangle<int> rect;
  final GardenZoneStyle style;
}

/// Bütün köy planı: boyut, sabit yapılar, yollar, bölgeler, eşyalar.
@immutable
class GardenVillage {
  const GardenVillage({
    required this.w,
    required this.h,
    required this.cottageX,
    required this.titleX,
    required this.pond,
    required this.pondRx,
    required this.pondRy,
    required this.paths,
    required this.zones,
    required this.items,
    this.trail = const [],
  });

  /// Zemin bölgesinin boyutu (köy birimi).
  final int w, h;

  /// Ana evin (38×34) sol kenarı; ev arka çite dayanır (ayakları y = 0..1).
  /// Sabittir, taşınamaz.
  final int cottageX;

  /// Gökte asılı "Aşk Bahçesi" tabelasının (62×17) sol kenarı. Sabit.
  final int titleX;

  /// Gölet merkezi ve yarıçapları. Sabit.
  final Point<int> pond;
  final int pondRx, pondRy;

  final List<GardenPath> paths;

  /// Güneydeki ormana giren patika. İlk noktaları köyün içindedir: orada
  /// yalnız zemine çizilir, [paths]'e girmediği için eşya koymayı etkilemez.
  /// Bugün bir yere çıkmaz, ileride açılacak yerin kapısıdır.
  final List<Point<int>> trail;
  final List<GardenZone> zones;

  /// Varsayılan yerleşim (taşımalar bunun üstüne uygulanır).
  final List<GardenItem> items;

  /// Çizilecek yollar; orman patikası en sondadır.
  List<GardenPath> get roads => trail.isEmpty
      ? paths
      : [...paths, GardenPath(trail, 6, GardenPathStyle.dirt)];

  /// Noktanın orman patikasının çizgisine uzaklığı; patika yoksa sonsuz.
  double trailDistance(num x, num y) {
    if (trail.isEmpty) return double.infinity;
    final line = trail;
    var best = double.infinity;
    for (var i = 0; i + 1 < line.length; i++) {
      final a = line[i], b = line[i + 1];
      final dx = b.x - a.x, dy = b.y - a.y;
      final t = (((x - a.x) * dx + (y - a.y) * dy) / (dx * dx + dy * dy))
          .clamp(0.0, 1.0);
      final ex = x - a.x - dx * t, ey = y - a.y - dy * t;
      best = min(best, sqrt(ex * ex + ey * ey));
    }
    return best;
  }

  /// Ana evin ayak izi (çarpışma).
  Rectangle<int> get cottageRect => Rectangle(cottageX, 0, 38, 4);

  /// Göletin çarpışma kutusu (kıyı taşlarıyla).
  Rectangle<int> get pondRect => Rectangle(
      pond.x - pondRx - 3, pond.y - pondRy - 3, 2 * pondRx + 7, 2 * pondRy + 7);
}

/// Bir eşyanın kayıtlı yeni yeri (varsayılan yerleşimin üstüne yazılır).
@immutable
class GardenMove {
  const GardenMove(this.uid, this.x, this.y, this.at,
      {this.kind, this.variant, this.dir});
  final String uid;
  final int x, y;

  /// Marketten alınıp yerleştirilen eşyalarda (uid 'shop-…') türü ve
  /// varyantı: varsayılan köyde olmayan bu eşyalar taşımalardan doğar.
  final String? kind;
  final int? variant, dir;

  /// Taşımanın zamanı (ms, epoch). Aynı uid için büyük olan kazanır.
  final int at;

  Map<String, Object> toJson() => {
        'uid': uid,
        'x': x,
        'y': y,
        'at': at,
        if (dir != null) 'dir': dir!,
        if (kind != null) 'kind': kind!,
        if (variant != null) 'variant': variant!,
      };

  static GardenMove? fromJson(Object? j) {
    if (j is! Map) return null;
    final uid = j['uid'], x = j['x'], y = j['y'], at = j['at'];
    if (uid is! String || x is! num || y is! num || at is! num) return null;
    final kind = j['kind'], variant = j['variant'];
    return GardenMove(uid, x.toInt(), y.toInt(), at.toInt(),
        dir: j['dir'] is int ? j['dir'] as int : null,
        kind: kind is String ? kind : null,
        variant: variant is num ? variant.toInt() : null);
  }
}

/// Varsayılan yerleşime taşımaları uygular. Köyde olmayan uid'ler, türü
/// biliniyorsa (marketten yerleştirilenler) yeni eşya olarak eklenir; öteki
/// bilinmeyenler yok sayılır.
/// Taşıma kaydında bu tür: köy eşyası envantere sahiplenildi, köyde
/// görünmez (yerinde aynı türden bir market eşyası durur).
const kGoneKind = '_gone';

List<GardenItem> applyMoves(
    List<GardenItem> items, Map<String, GardenMove> moves) {
  final known = {for (final it in items) it.uid};
  return [
    for (final it in items)
      if (moves[it.uid] case final m?)
        if (m.kind != kGoneKind)
          it.moved(m.x, m.y).turned(savedFacing(it.kind, m.dir, m.at) ?? it.dir)
        else
          ...const []
      else
        it,
    for (final m in moves.values)
      // Kaldırılan köy dekorunu eski konum kaydından yeniden yaratma.
      if (!m.uid.startsWith('field-pumpkins-') &&
          !known.contains(m.uid) &&
          m.kind != null &&
          gardenKind(m.kind!) != null)
        GardenItem(m.uid, m.kind!, m.x, m.y,
            variant: m.variant ?? 0,
            dir: savedFacing(m.kind!, m.dir, m.at) ?? 0),
  ];
}

/// İki oyuncunun ortak bahçe düzeni. Uygulaması: garden_sync.dart
/// ([GardenSync.instance]).
abstract class GardenSyncApi {
  /// Son bilinen taşımalar (yerel önbellek; ağ beklemeden).
  Map<String, GardenMove> get moves;

  /// Taşımalar değişince (bu ya da öteki oyuncudan) haber verir.
  Listenable get changes;

  /// Sunucudan çeker; bir şey değiştiyse true. Hata fırlatmaz.
  Future<bool> refresh();

  /// Bir taşımayı kaydeder: önce yerelde (anında [changes]), sonra sunucuda.
  /// Çevrimdışıysa sıraya alır ve sonra gönderir. Hata fırlatmaz.
  Future<void> save(GardenMove move);

  /// Bahçe ekranı açıkken arka planda düzenli çeker (öteki oyuncunun
  /// değişikliği birkaç saniyede görünsün).
  void startPolling();
  void stopPolling();

  /// Bütün taşımaları siler (varsayılan düzene dönüş), iki oyuncu için.
  Future<void> resetAll();
}
