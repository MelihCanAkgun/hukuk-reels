// ORTAK SÖZLEŞME (orkestra şefinin dosyası): eşyaların yönü.
// Ajanlar bu dosyayı okur ve kullanır, değiştirmez.
//
// Yön ([GardenItem.dir]) dört değer alır:
//   0 ön  : bugünkü çizim (izleyiciye bakar).
//   1 sağ : yandan görünüm, eşyanın önü SAĞA bakar.
//   2 arka: arkadan görünüm (ön yüz duvara/ufka döner).
//   3 sol : 1'in yatay aynası (ayrı çizim yoktur).
// Döndür düğmesi [facingCycle] sırasıyla dolaşır.
//
// Dünya eğik (yukarıdan-önden) bakışlıdır: köy y'si ekranda 1:1 aşağı iner.
// Bu yüzden derinliğe doğru uzanan bir eşya (yan dönmüş bank, derinlemesine
// çit) ekranda DAR ve UZUN görünür; ayak izi de buna göre (fw dar, fh uzun)
// değişir.

import 'garden_items.dart';
import 'garden_shop_kinds.dart';
import 'garden_side_buildings.dart';
import 'garden_side_decor.dart';
import 'garden_side_nature.dart';

/// Bir türün dönebilme biçimi.
enum FacingMode {
  /// Dönmez (simetrik ya da sabit: çeşme, çardak, ekim yatağı).
  none,

  /// Yalnız aynalanır: yön 0 ↔ 3 (ayrı çizim gerekmez).
  mirror,

  /// Dört yön: 0 ön, 1 sağ yan, 2 arka, 3 sol yan (1'in aynası). Yan ve arka
  /// görünümler ayrıca çizilir (garden_look.dart → çizim dosyaları).
  full,
}

/// Yan görünüm (yön 1 ve 3) ölçüleri. Arka görünüm (yön 2) ön görünümle
/// AYNI ölçüdedir. Ayak noktası (ax, ay) verilmezse alt ortadır.
class FacingSide {
  const FacingSide(this.w, this.h, {required this.fw, required this.fh});

  /// Sprite boyutu (köy birimi = piksel).
  final int w, h;

  /// Ayak izi: ayak noktasında ortalanmış genişlik, yukarı doğru derinlik.
  final int fw, fh;
}

/// Dört yönlü türlerin yan görünüm ölçüleri.
///
/// Derinlemesine uzananlar (bank, çit, hamak...) dar ve uzun; kare tabanlı
/// yapılar (kulübe, kuş evi, posta kutusu) ön görünümle aynı ölçüde kalır:
/// yan dönünce kapı/ön yüz yana geçer, kalkan duvarı izleyiciye bakar.
///
/// Öteki türlerin ölçüleri çizimleriyle aynı dosyadadır (garden_side_*.dart).
const Map<String, FacingSide> kFacingSides = {
  ...kNatureSides,
  ...kDecorSides,
  ...kBuildingSides,
  // ── Oturma / dinlenme ──
  'bench': FacingSide(10, 22, fw: 5, fh: 16),
  'heartBench': FacingSide(10, 23, fw: 5, fh: 16),
  'swing': FacingSide(14, 36, fw: 8, fh: 22),
  'hammock': FacingSide(12, 44, fw: 4, fh: 36),
  'picnic': FacingSide(14, 32, fw: 10, fh: 28),
  // ── Çit ve çalı: derinliğe doğru uzanan sıra ──
  'picketFence': FacingSide(10, 38, fw: 3, fh: 24),
  'hedge': FacingSide(12, 32, fw: 5, fh: 24),
  // ── Taşıtlar ──
  'barrow': FacingSide(12, 24, fw: 6, fh: 16),
  'sled': FacingSide(10, 22, fw: 6, fh: 14),
  // ── Kare tabanlı yapılar (ölçü aynı, kalkan yüzü görünür) ──
  'catHouse': FacingSide(32, 27, fw: 28, fh: 10),
  'toolShed': FacingSide(38, 36, fw: 32, fh: 13),
  'birdhouse': FacingSide(10, 26, fw: 4, fh: 3),
  'mailbox': FacingSide(9, 16, fw: 4, fh: 3),
  'apiary': FacingSide(12, 16, fw: 11, fh: 5),
};

/// Hiç dönmeyen türler (simetrik ya da sabit, ya da üstüne ayrıca çizilen
/// ışık/efekt konumları aynalamayı kaldırmayan).
const Set<String> kNoFacingKinds = {
  'bed',
  'builderHut',
  'bigPine',
  'cropPlot',
  'lamp',
  'fountain',
  'gazebo',
  'firePit',
  'stoneLantern',
  'birdBath',
  'sundial',
  'heartFlowerBed',
  'kiddiePool',
  'well',
  'appleTree',
  'berryBush',
};

FacingMode facingMode(String kind) {
  if (kFacingSides.containsKey(kind)) return FacingMode.full;
  if (kNoFacingKinds.contains(kind)) return FacingMode.none;
  final k = gardenKind(kind);
  if (k == null || !k.movable) return FacingMode.none;
  return FacingMode.mirror;
}

/// Döndür düğmesinin sırası: full → 0,1,2,3; mirror → 0,3; none → 0.
List<int> facingCycle(String kind) => switch (facingMode(kind)) {
      FacingMode.full => const [0, 1, 2, 3],
      FacingMode.mirror => const [0, 3],
      FacingMode.none => const [0],
    };

/// [dir]'den sonraki yön (döndür düğmesi).
int nextFacing(String kind, int dir) {
  final c = facingCycle(kind);
  final i = c.indexOf(dir);
  return c[(i < 0 ? 0 : i + 1) % c.length];
}

/// Geçersiz yönü 0'a çeker (eski kayıtlar, tür değişikliği).
int normFacing(String kind, int dir) =>
    facingCycle(kind).contains(dir) ? dir : 0;

/// Dört yönün geldiği an (ms). Daha önce yalnız aynalanan ya da hiç dönmeyen
/// türlerin eski kaydındaki yön yok sayılır: o yapılar bugünkü yerinde, aynı
/// ayak iziyle ve önü dönük kalsın.
const int kFourSidesSince = 1798302600000;

/// Kayıtlı yön; kayıtta yoksa null.
int? savedFacing(String kind, int? dir, int at) => dir == null
    ? null
    : at < kFourSidesSince && _lateSides(kind)
        ? 0
        : normFacing(kind, dir);

bool _lateSides(String kind) =>
    kNatureSides.containsKey(kind) ||
    kDecorSides.containsKey(kind) ||
    kBuildingSides.containsKey(kind);

/// Bu yön aynalanarak mı çizilir (yön 3 ve mirror türlerde 3)?
bool facingMirrored(int dir) => dir == 3;

/// Çizim yönü: 3 → 1 (ayna), mirror türünde 3 → 0 (ayna). Çizim dosyaları
/// yalnız 0, 1, 2 alır.
int facingArtDir(String kind, int dir) {
  if (dir != 3) return dir;
  return facingMode(kind) == FacingMode.full ? 1 : 0;
}

final Map<String, GardenKind> _faced = {};

/// [kind]'ın [dir] yönündeki ölçüleri. Yön 0 ve 2 temel türün aynısıdır;
/// full türlerde 1 ve 3 [kFacingSides]'tan gelir. Ses, etiket, onPath gibi
/// özellikler korunur.
GardenKind facedKind(String kind, int dir) {
  final base = gardenKind(kind)!;
  final side = kFacingSides[kind];
  if (side == null || (dir != 1 && dir != 3)) return base;
  return _faced[kind] ??= GardenKind(
    base.id,
    side.w,
    side.h,
    fw: side.fw,
    fh: side.fh,
    variants: base.variants,
    movable: base.movable,
    onPath: base.onPath,
    sound: base.sound,
    label: base.label,
  );
}
