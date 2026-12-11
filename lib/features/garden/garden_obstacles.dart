// Aşk Bahçesi engelleri (Clash of Clans'taki ağaç ve taşlar gibi): boş
// yerlerde ara sıra ot, taş, dal, köstebek yuvası, mantar halkası çıkar;
// dokunup temizleyen ortak kumbaraya biraz altın kazandırır. Kurallar
// sunucudaki backend/src/obstacles.js ile aynıdır; görseller
// garden_decor_obstacles.dart'ta.

import 'package:flutter/foundation.dart';

/// tür -> temizleme ödülü (altın).
const Map<String, int> kObstacleRewards = {
  'weeds': 2,
  'stones': 4,
  'branch': 3,
  'molehill': 3,
  'mushroomRing': 5,
};

/// Bahçede aynı anda en çok bu kadar engel.
const int kObstacleMax = 5;

/// İki engel arasında en az bu kadar saat (ikiniz ortak).
const int kObstacleEveryHours = 6;

/// Bahçedeki bir engel (sunucudaki garden_obstacles satırı).
@immutable
class GardenObstacle {
  const GardenObstacle(this.id, this.kind, this.variant, this.x, this.y);
  final int id;
  final String kind;
  final int variant;

  /// Ayak noktası (bahçe eşyalarıyla aynı köy koordinatı).
  final int x, y;

  /// Bahçe eşyası kimliği gibi kullanılır (seçim, çakışma).
  String get uid => 'obs-$id';

  static GardenObstacle? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], kind = j['kind'], x = j['x'], y = j['y'];
    if (id is! num || kind is! String || x is! num || y is! num) return null;
    if (!kObstacleRewards.containsKey(kind)) return null;
    return GardenObstacle(id.toInt(), kind, (j['variant'] as num?)?.toInt() ?? 0,
        x.toInt(), y.toInt());
  }

  @override
  bool operator ==(Object o) =>
      o is GardenObstacle &&
      o.id == id &&
      o.kind == kind &&
      o.variant == variant &&
      o.x == x &&
      o.y == y;

  @override
  int get hashCode => Object.hash(id, kind, variant, x, y);
}
