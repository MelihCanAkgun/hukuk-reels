import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_px.dart';
import 'garden_time.dart';

/// Aşk Bahçesi'nin ek piksel sprite'ları: meyve ağacı (kovanlı), arı,
/// kızılgerdan kuş, park bankı, taş kuyu, kır çiçekleri, yosunlu kaya,
/// mantarlar, el arabası ve işlenmiş toprak dokusu.
///
/// Hepsi üstten-soldan ışıklı, üç tonlu gölgeli ve koyu kahve dış hatlıdır
/// (`0xFF3B2416`). Ön plan nesneleri `t.soft` gölgelemesi kullanır.

// ── Ortak palet ──

const _k = Color(0xFF3B2416);
const _wood = Color(0xFFB07A4C);
const _woodLight = Color(0xFFD19A68);
const _woodDark = Color(0xFF7A4A2E);
const _woodDeep = Color(0xFF5A3420);

const _trunk = Color(0xFF6B4226);
const _trunkLight = Color(0xFF8C5B38);
const _trunkDark = Color(0xFF4D2D19);

const _stone = Color(0xFFA59C8C);
const _stoneLight = Color(0xFFC8C0B0);
const _stoneHi = Color(0xFFDFD8C8);
const _stoneDark = Color(0xFF7D7567);
const _stoneDeep = Color(0xFF595247);

const _iron = Color(0xFF3E3C4A);
const _ironHi = Color(0xFF6E6C7E);
const _ironDark = Color(0xFF262430);

const _snow = Color(0xFFF2F7FD);
const _snowShadow = Color(0xFFC3D3EA);
const _snowDeep = Color(0xFF9EB3D0);
const _icicle = Color(0xFFDDEFFF);
const _white = Color(0xFFFFFFFF);
const _black = Color(0xFF000000);

const _red = Color(0xFFE23A4A);
const _redLight = Color(0xFFFF7A86);
const _redDark = Color(0xFFB02636);
const _green = Color(0xFF2F7D4A);
const _greenLight = Color(0xFF4CA864);
const _greenDark = Color(0xFF1F5A34);
const _gold = Color(0xFFFFD24A);
const _goldLight = Color(0xFFFFEC94);
const _goldDark = Color(0xFFC98E26);

const _stem = Color(0xFF2E7A33);
const _leaf = Color(0xFF58B14C);
const _leafLight = Color(0xFF7FD15E);
const _leafDark = Color(0xFF3C8A36);

Color _lighter(Color c, double k) => Color.lerp(c, _white, k)!;
Color _darker(Color c, double k) => Color.lerp(c, _black, k)!;

int _mod(int v, int n) => ((v % n) + n) % n;

// ── 1. Meyve ağacı ──

/// Meyve ağacı boyutu (34×46) ve zemin temas noktası (17, 45).
const int kFruitTreeW = 34, kFruitTreeH = 46;
const (int, int) kFruitTreeAnchor = (17, 45);
const int kFruitTreeVariants = 3;

/// Arı kovanının giriş merkezi (sprite koordinatında; arılar buraya uçar).
const (int, int) kHiveSpot = (25, 28);

/// Meyve ağacı 34×46; zemin teması (17, 45).
///
/// 3 varyant (farklı taç silueti ve gövde eğimi):
/// - Kış: yapraksız, zarif dallı siluet ve dallarda yumuşak kar şeritleri.
/// - İlkbahar: beyaz / uçuk pembe bahar çiçekleri.
/// - Yaz: dolgun yeşil yapraklar ve kırmızı elmalar.
/// - Sonbahar: turuncu-kehribar seyrek yaprak öbekleri, arada görünen dallar.
/// [hive] etkinse sağ alt daldan sarkan altın arı kovanı çizilir (kışın
/// girişi kapalı ve üstü karlı).
PixelCanvas paintFruitTree(GardenTime t, {int variant = 0, bool hive = false}) {
  final px = GPx.size(kFruitTreeW, kFruitTreeH, t.soft);
  final v = _mod(variant, kFruitTreeVariants);

  // Gövde ve ana dallar.
  _drawTreeTrunk(px, v, t.winter,
      extendRight: hive || t.winter || t.season == GardenSeason.autumn);

  if (t.winter) {
    _drawWinterBranches(px, v);
  } else if (t.season == GardenSeason.autumn) {
    _drawAutumnTree(px, v);
  } else {
    _drawTreeCanopy(px, v, t);
  }

  // Kovan (dış hattan önce çizilir ki silueti keskin kalsın).
  if (hive) {
    _drawHive(px, t);
  }

  px.outline(_k);

  // Dış hattan sonra 1px ince detaylar.
  if (t.winter) {
    _drawWinterTwigs(px, v);
  }
  if (hive && !t.winter) {
    // Girişin alt kenarından sarkan minik parlak bal damlası.
    px.p(25, 30, _goldLight);
    px.p(25, 31, _gold);
    px.p(26, 30, _goldDark);
  }
  if (t.winter && t.christmas) {
    // Çıplak karlı dalların tam üzerinde duran zarif birkaç küçük Noel ışığı.
    final lights = switch (v) {
      0 => const [
          (8, 17, _gold),
          (11, 11, _red),
          (14, 16, _gold),
          (20, 13, _red),
          (25, 16, _gold),
        ],
      1 => const [
          (9, 18, _red),
          (13, 14, _gold),
          (17, 13, _red),
          (21, 15, _gold),
          (26, 15, _red),
        ],
      _ => const [
          (7, 16, _gold),
          (12, 15, _red),
          (15, 11, _gold),
          (19, 13, _red),
          (24, 17, _gold),
        ],
    };
    for (final (lx, ly, col) in lights) {
      if (t.dark) {
        px.lit(lx, ly, 1, 1, col);
      } else {
        px.p(lx, ly, col);
      }
    }
  }

  return px.c;
}

/// Yumuşak kavisli dal çizer (kalınlıktan inceye daralan).
void _drawCurvedBranch(
  GPx px,
  double x0,
  double y0,
  double cx,
  double cy,
  double x1,
  double y1, {
  required bool thick,
  bool snowTop = false,
}) {
  const steps = 22;
  for (var i = 0; i <= steps; i++) {
    final t = i / steps;
    final omt = 1 - t;
    final x = (omt * omt * x0 + 2 * omt * t * cx + t * t * x1).round();
    final y = (omt * omt * y0 + 2 * omt * t * cy + t * t * y1).round();
    if (thick && t < 0.55) {
      px.p(x, y, _trunk);
      px.p(x - 1, y, _trunkLight);
      px.p(x, y + 1, _trunkDark);
    } else if (thick) {
      px.p(x, y, _trunk);
      px.p(x, y + 1, _trunkDark);
    } else {
      px.p(x, y, t < 0.4 ? _trunk : _trunkDark);
    }
    if (snowTop && i >= 3 && i <= steps - 3) {
      // Yataylaşan bölümlerde üst kenara temiz kar şeridi.
      px.p(x, y - 1, x < 18 ? _white : _snow);
    }
  }
}

void _drawTreeTrunk(GPx px, int v, bool winter, {required bool extendRight}) {
  // Kök tabanı (y = 42..44; dış hat y = 45'te yere oturur).
  final rootShift = v == 1 ? -1 : (v == 2 ? 1 : 0);
  px.r(13 + rootShift, 43, 8, 2, _trunk);
  px.r(13 + rootShift, 43, 2, 2, _trunkLight);
  px.r(19 + rootShift, 43, 2, 2, _trunkDark);
  px.p(12 + rootShift, 44, _trunkLight);
  px.p(21 + rootShift, 44, _trunkDark);

  // Eğimli gövde omurgası (y = 24..43).
  for (var y = 24; y <= 43; y++) {
    final f = (43 - y) / 19.0;
    final cx = switch (v) {
      0 => 17.0 + sin(f * pi) * 0.4,
      1 => 16.5 + f * 1.8,
      _ => 17.2 - f * 1.8,
    };
    final w = y >= 41 ? 5 : (y <= 26 ? 3 : 4);
    final x0 = (cx - w / 2).round();
    px.r(x0, y, w, 1, _trunk);
    px.p(x0, y, _trunkLight);
    px.p(x0 + w - 1, y, _trunkDark);
    if (y % 4 == 1) px.p(x0 + 1, y, _trunkDark);
    if (y % 5 == 3 && w >= 4) px.p(x0 + 2, y, _trunkLight);
  }

  // Kovan veya açık kış/sonbahar dalları için sağ alt ana dal.
  final bx0 = v == 2 ? 16.0 : 18.0;
  final rx1 = extendRight ? 27.0 : 21.5;
  final rcx = extendRight ? 22.0 : 19.5;
  _drawCurvedBranch(px, bx0, 27, rcx, 25, rx1, 23,
      thick: true, snowTop: winter);

  // Sol alt destek dalı.
  final lx0 = v == 1 ? 17.0 : 15.0;
  final lx1 = extendRight ? 8.0 + v : 11.0;
  _drawCurvedBranch(px, lx0, 28, 12, 25, lx1, 21, thick: true, snowTop: winter);

  // Kışın kök diplerinde ufak kar birikintisi.
  if (winter) {
    px.r(12 + rootShift, 43, 3, 1, _snow);
    px.p(13 + rootShift, 42, _white);
    px.r(19 + rootShift, 43, 3, 1, _snowShadow);
  }
}

void _drawWinterBranches(GPx px, int v) {
  // Geniş kadeh biçiminde zarif açılan ana dallar ve yumuşak kar şeritleri.
  // Dış hattan önce yalnız ana gövde çatalı çizilir; ince yayılan üst dallar
  // dış hattan sonra eklenir.
  switch (v) {
    case 0:
      _drawCurvedBranch(px, 17, 25, 12, 22, 8, 17, thick: true, snowTop: true);
      _drawCurvedBranch(px, 17, 25, 22, 21, 26, 16, thick: true, snowTop: true);
      _drawCurvedBranch(px, 17, 24, 16, 20, 14, 16, thick: false);
    case 1:
      _drawCurvedBranch(px, 18, 25, 13, 22, 8, 18, thick: true, snowTop: true);
      _drawCurvedBranch(px, 18, 25, 23, 21, 27, 15, thick: true, snowTop: true);
      _drawCurvedBranch(px, 18, 24, 19, 19, 21, 15, thick: false);
    default:
      _drawCurvedBranch(px, 15, 24, 11, 21, 7, 16, thick: true, snowTop: true);
      _drawCurvedBranch(px, 16, 24, 21, 21, 25, 17, thick: true, snowTop: true);
      _drawCurvedBranch(px, 15, 23, 14, 19, 12, 15, thick: false);
  }

  // Ana çatal oyuğunda yumuşak kar yastığı.
  final forkX = v == 1 ? 17 : (v == 2 ? 15 : 16);
  px.r(forkX, 23, 3, 1, _white);
  px.r(forkX, 24, 3, 1, _snowShadow);
}

void _drawWinterTwigs(GPx px, int v) {
  // Dış hattan sonra çizilen yelpaze gibi açılan doğal kavisli dallar (dik
  // çubuk olmadan, gerçek elma ağacı gibi dışa doğru dallanır).
  void bough(
    double x0,
    double y0,
    double cx,
    double cy,
    double x1,
    double y1, {
    bool snow = false,
  }) {
    const steps = 18;
    for (var i = 0; i <= steps; i++) {
      final f = i / steps;
      final omf = 1 - f;
      final x = (omf * omf * x0 + 2 * omf * f * cx + f * f * x1).round();
      final y = (omf * omf * y0 + 2 * omf * f * cy + f * f * y1).round();
      px.p(x, y, f < 0.4 ? _trunk : _k);
      if (snow && i >= 3 && i <= steps - 4) {
        px.p(x, y - 1, x < 18 ? _white : _snow);
      }
    }
  }

  switch (v) {
    case 0:
      // Sol geniş yayılan bükülü dallar
      bough(8, 17, 5, 15, 2, 11, snow: true);
      bough(10, 18, 8, 13, 5, 8);
      bough(14, 16, 11, 11, 8, 6, snow: true);
      bough(14, 16, 16, 11, 18, 5);
      // Sağ geniş yayılan bükülü dallar
      bough(26, 16, 29, 14, 31, 10, snow: true);
      bough(24, 17, 25, 12, 28, 7);
      bough(21, 19, 20, 13, 23, 6, snow: true);
      bough(21, 19, 17, 14, 14, 8);
      // Alt dış dalcıklar
      bough(8, 21, 5, 20, 3, 18, snow: true);
      bough(27, 23, 29, 21, 31, 19, snow: true);
      // Zarif kısa çatallı uçlar
      px.line(5, 13, 3, 15, _k);
      px.line(11, 9, 13, 5, _k);
      px.line(18, 8, 21, 4, _k);
      px.line(26, 10, 29, 11, _k);
    case 1:
      // Sağa hafif eğimli geniş kış tacı
      bough(8, 18, 5, 16, 2, 12, snow: true);
      bough(11, 19, 9, 14, 6, 9);
      bough(15, 20, 13, 14, 10, 7, snow: true);
      bough(15, 20, 17, 13, 19, 5);
      bough(21, 15, 23, 10, 26, 5, snow: true);
      bough(21, 15, 18, 10, 15, 6);
      bough(27, 15, 30, 13, 32, 9, snow: true);
      bough(26, 16, 28, 12, 30, 7);
      bough(9, 21, 6, 20, 4, 18, snow: true);
      bough(27, 23, 30, 21, 31, 19, snow: true);
      px.line(7, 12, 4, 14, _k);
      px.line(13, 9, 12, 5, _k);
      px.line(23, 9, 21, 5, _k);
      px.line(29, 13, 31, 15, _k);
    default:
      // Sola eğimli, yüksek zarif kış tacı
      bough(7, 16, 4, 14, 2, 10, snow: true);
      bough(9, 17, 7, 12, 5, 7);
      bough(12, 15, 10, 10, 8, 5, snow: true);
      bough(12, 15, 15, 10, 17, 4);
      bough(18, 19, 19, 13, 22, 6, snow: true);
      bough(18, 19, 15, 13, 12, 7);
      bough(25, 17, 28, 14, 31, 10, snow: true);
      bough(23, 17, 25, 12, 27, 8);
      bough(10, 21, 6, 20, 4, 18, snow: true);
      bough(27, 23, 29, 21, 31, 19, snow: true);
      px.line(5, 12, 3, 14, _k);
      px.line(14, 8, 12, 4, _k);
      px.line(21, 9, 24, 5, _k);
      px.line(28, 14, 30, 16, _k);
  }
}

void _drawAutumnTree(GPx px, int v) {
  // Sonbahar: önce iç dallar görünür, üstüne seyrek turuncu-kehribar öbekler.
  _drawCurvedBranch(px, 17, 25, 13, 19, 8, 14, thick: true);
  _drawCurvedBranch(px, 17, 25, 21, 19, 26, 14, thick: true);
  _drawCurvedBranch(px, 16, 22, 15, 15, 14, 9, thick: false);
  _drawCurvedBranch(px, 18, 22, 20, 15, 21, 9, thick: false);

  final clusters = _autumnClusters(v);
  _paintAutumnClusters(px, clusters, 53 + v * 19);

  // Alt çatalda yaprakların arasından görünen küçük gövde çatalı.
  px.r(16, 21, 2, 4, _trunkDark);
  px.p(16, 22, _trunk);

  // Kök dibinde birkaç dökülmüş sonbahar yaprağı.
  px.r(10, 43, 2, 1, const Color(0xFFE07F28));
  px.p(23, 43, const Color(0xFFC43A22));
  px.p(11, 44, const Color(0xFFF4AE36));
}

typedef FruitBlob = (double, double, double, double);

/// Yaprakları dökülmeye başlamış parçalı, havadar sonbahar kümeleri.
List<FruitBlob> _autumnClusters(int v) => switch (v) {
      0 => [
          (10.5, 15.0, 5.8, 4.6),
          (23.5, 15.5, 5.6, 4.4),
          (15.5, 8.5, 6.2, 4.6),
          (21.5, 10.5, 4.8, 3.8),
          (8.5, 20.5, 4.4, 3.4),
          (25.0, 20.0, 4.2, 3.2),
          (16.5, 14.5, 5.2, 4.0),
        ],
      1 => [
          (11.0, 16.0, 5.5, 4.4),
          (25.0, 15.0, 6.0, 4.6),
          (16.0, 9.0, 5.8, 4.2),
          (23.0, 10.0, 5.4, 4.2),
          (9.0, 20.5, 4.2, 3.2),
          (19.0, 16.5, 5.4, 3.8),
        ],
      _ => [
          (9.5, 15.5, 5.6, 4.4),
          (22.5, 16.5, 5.6, 4.2),
          (14.5, 8.0, 6.0, 4.6),
          (20.0, 10.5, 4.8, 3.8),
          (15.5, 16.0, 5.4, 3.8),
          (7.5, 20.0, 3.8, 3.0),
        ],
    };

void _paintAutumnClusters(GPx px, List<FruitBlob> clusters, int seed) {
  const deep = Color(0xFF8C3618);
  const dk = Color(0xFFBD531F);
  const md = Color(0xFFE07F28);
  const lt = Color(0xFFF4AE36);
  const hi = Color(0xFFFFD662);

  for (final (x, y, rx, ry) in clusters) {
    px.ellipse(x + 0.4, y + 0.7, rx, ry, deep);
  }
  for (final (x, y, rx, ry) in clusters) {
    px.ellipse(x, y, rx * 0.92, ry * 0.9, dk);
  }
  for (final (x, y, rx, ry) in clusters) {
    px.ellipse(x - 0.8, y - 0.9, rx * 0.76, ry * 0.72, md);
  }
  for (final (x, y, rx, ry) in clusters) {
    if (y < 19) {
      px.ellipse(x - 1.6, y - 1.6, rx * 0.44, ry * 0.4, lt);
    }
  }
  for (final (x, y, rx, ry) in clusters) {
    if (y < 14 && x < 21) {
      px.ellipse(x - 2.0, y - 2.0, rx * 0.25, ry * 0.24, hi);
    }
  }

  // Yaprak dokusu ve kızıl vurgular.
  final rng = Random(seed);
  for (var i = 0; i < 24; i++) {
    final c = clusters[i % clusters.length];
    final ang = rng.nextDouble() * pi * 2;
    final rad = sqrt(rng.nextDouble()) * 0.75;
    final x = (c.$1 + cos(ang) * c.$3 * rad).round();
    final y = (c.$2 + sin(ang) * c.$4 * rad).round();
    final col =
        i % 5 == 0 ? const Color(0xFFC43A22) : (x < 16 && y < 14 ? hi : dk);
    px.r(x, y, 2, 1, col);
  }
}

void _drawTreeCanopy(GPx px, int v, GardenTime t) {
  _paintFruitCrown(px, _fruitBlobs(v), 31 + v * 17, t);

  if (t.season == GardenSeason.spring) {
    // İlkbahar: belirgin çiçek öbekleri (pembe tomurcuk + beyaz taç + sarı öz)
    // ve gövde dibinde birkaç taze bahar yaprağı.
    final blossoms = switch (v) {
      0 => const [
          (9, 12),
          (15, 7),
          (22, 10),
          (11, 18),
          (18, 14),
          (25, 17),
          (15, 20),
        ],
      1 => const [
          (10, 14),
          (16, 8),
          (24, 10),
          (13, 19),
          (20, 15),
          (26, 17),
          (18, 20),
        ],
      _ => const [
          (9, 16),
          (14, 7),
          (21, 10),
          (12, 19),
          (18, 15),
          (24, 18),
          (15, 12),
        ],
    };
    _paintBlossoms(px, blossoms);
    // Gövdeye bitişik alt kenarda taze yeşil yaprak dokunuşu.
    final gx = v == 1 ? 18 : (v == 2 ? 15 : 17);
    px.r(gx - 3, 24, 2, 1, _leafDark);
    px.p(gx - 2, 23, _leaf);
    px.r(gx + 2, 23, 2, 1, _leafDark);
    px.p(gx + 2, 22, _leaf);
  } else {
    // Yaz: varyanta özel yerleşimli parlak kırmızı elmalar.
    final apples = switch (v) {
      0 => const [
          (10, 13),
          (16, 8),
          (22, 12),
          (13, 18),
          (19, 16),
          (25, 18),
          (8, 18),
        ],
      1 => const [
          (11, 15),
          (16, 9),
          (23, 10),
          (14, 19),
          (21, 16),
          (26, 17),
          (9, 19),
        ],
      _ => const [
          (10, 16),
          (15, 7),
          (21, 11),
          (13, 19),
          (19, 16),
          (24, 19),
          (15, 13),
        ],
    };
    _paintApples(px, apples);
  }
}

/// Varyanta göre dengeli, doğal meyve ağacı taç siluetleri.
List<FruitBlob> _fruitBlobs(int v) => switch (v) {
      // 0: Klasik yuvarlak dolgun elma ağacı tacı.
      0 => [
          (17.0, 15.5, 11.4, 8.8),
          (9.5, 19.0, 6.8, 5.6),
          (24.5, 19.0, 6.6, 5.4),
          (12.0, 9.0, 7.2, 5.5),
          (22.0, 9.5, 6.8, 5.3),
          (17.0, 6.5, 6.4, 4.3),
          (17.0, 22.0, 8.0, 4.0),
        ],
      // 1: Sağa yaslanan geniş yayvan taç.
      1 => [
          (18.5, 15.0, 11.0, 8.0),
          (9.5, 18.5, 6.5, 5.1),
          (25.8, 17.0, 6.4, 5.4),
          (14.0, 8.5, 6.8, 4.9),
          (23.5, 9.8, 7.2, 5.4),
          (19.0, 21.5, 8.2, 3.8),
        ],
      // 2: Sola eğimli, iki katlı uzun bahçe ağacı (dengeli üst kubbe).
      _ => [
          (15.5, 17.5, 10.6, 7.0),
          (8.2, 19.5, 5.8, 4.8),
          (23.2, 19.2, 6.2, 4.6),
          (14.0, 8.5, 7.6, 5.6),
          (20.5, 10.5, 6.4, 5.0),
          (16.0, 5.5, 6.2, 3.8),
        ],
    };

void _paintFruitCrown(GPx px, List<FruitBlob> blobs, int seed, GardenTime t) {
  final (deep, dk, md, lt, hi) = switch (t.season) {
    GardenSeason.spring => (
        const Color(0xFFB87F9B),
        const Color(0xFFDDA4BE),
        const Color(0xFFF5D4E3),
        const Color(0xFFFFEDF4),
        _white,
      ),
    _ => (
        const Color(0xFF245920),
        const Color(0xFF37782B),
        const Color(0xFF509E3A),
        const Color(0xFF78C650),
        const Color(0xFF9EE36E),
      ),
  };

  // 1. Alt/sağ derin gölge.
  for (final (x, y, rx, ry) in blobs) {
    px.ellipse(x + 0.5, y + 0.9, rx, ry, deep);
  }
  // 2. Koyu yaprak tabanı.
  for (final (x, y, rx, ry) in blobs) {
    px.ellipse(x, y, rx * 0.94, ry * 0.92, dk);
  }
  // 3. Orta ton (üst-sola kayık, öbek hacmini vurgular).
  for (final (x, y, rx, ry) in blobs) {
    px.ellipse(x - 0.9, y - 1.1, rx * 0.76, ry * 0.72, md);
  }
  // 4. Üst-sol ışık kümeleri.
  for (final (x, y, rx, ry) in blobs) {
    if (y < 20) {
      px.ellipse(x - 2.0, y - 2.1, rx * 0.44, ry * 0.40, lt);
    }
  }
  // 5. Parlak üst-sol parıltı.
  for (final (x, y, rx, ry) in blobs) {
    if (y < 15 && x < 22) {
      px.ellipse(x - 2.5, y - 2.6, rx * 0.25, ry * 0.23, hi);
    }
  }

  // Yaprak dokusu ve öbek arası derinlik benekleri.
  final rng = Random(seed);
  for (var i = 0; i < 36; i++) {
    final b = blobs[i % blobs.length];
    final ang = rng.nextDouble() * pi * 2;
    final rad = sqrt(rng.nextDouble()) * 0.78;
    final x = (b.$1 + cos(ang) * b.$3 * rad).round();
    final y = (b.$2 + sin(ang) * b.$4 * rad).round();
    final col = (x < 16 && y < 15) ? (rng.nextBool() ? hi : lt) : dk;
    px.r(x, y, 2, 1, col);
  }
}

/// Pembe tomurcuk + beyaz taç + sarı öz.
void _paintBlossoms(GPx px, List<(int, int)> blossoms) {
  for (var i = 0; i < blossoms.length; i++) {
    final (bx, by) = blossoms[i];
    px.p(bx, by, const Color(0xFFED84AB));
    px.p(bx - 1, by, _white);
    if (i.isEven) px.p(bx + 1, by, const Color(0xFFFFE588));
  }
}

/// Parlak kırmızı elmalar.
void _paintApples(GPx px, List<(int, int)> apples) {
  for (final (ax, ay) in apples) {
    px.p(ax, ay, _redLight);
    px.p(ax + 1, ay, _red);
    px.p(ax, ay + 1, _red);
    px.p(ax + 1, ay + 1, _redDark);
    px.p(ax + 1, ay - 1, _leafLight); // ufak yaprak parıltısı
  }
}

void _drawHive(GPx px, GardenTime t) {
  // Kovan kHiveSpot = (25, 28) merkezli; y = 24..29, x = 22..28.
  px.p(25, 23, _trunkDark);
  const rows = [
    (24, 24, 3),
    (25, 23, 5),
    (26, 22, 7),
    (27, 22, 7),
    (28, 22, 7),
    (29, 23, 5),
  ];
  for (final (y, x0, w) in rows) {
    final isRib = y.isEven;
    for (var x = x0; x < x0 + w; x++) {
      Color col;
      if (x == x0) {
        col = isRib ? _gold : _goldLight;
      } else if (x == x0 + w - 1) {
        col = _goldDark;
      } else {
        col = isRib ? const Color(0xFFDF9B28) : _gold;
      }
      px.p(x, y, col);
    }
  }
  // Kovan girişi: kHiveSpot = (25, 28).
  if (t.winter) {
    // Kışın balmumuyla kapalı giriş ve üstte yumuşak kar şapkası.
    px.r(25, 28, 1, 2, const Color(0xFF8C5C24));
    px.r(24, 23, 3, 1, _white);
    px.r(23, 24, 5, 1, _white);
    px.r(22, 25, 4, 1, _snow);
    px.r(26, 25, 3, 1, _snowShadow);
  } else {
    px.r(25, 27, 1, 2, const Color(0xFF24130A));
    px.p(24, 28, const Color(0xFF4E2B14));
    px.p(26, 28, const Color(0xFF4E2B14));
  }
}

// ── 2. Arı ──

/// Arı boyutu (7×6) ve merkezi (3, 3).
const int kBeeW = 7, kBeeH = 6;
const (int, int) kBeeAnchor = (3, 3);
const int kBeeFrames = 2;

/// Sağa bakan küçük arı 7×6; merkez (3, 3).
/// [frame]: 0 kanatlar yukarıda, 1 kanatlar aşağıda. Gündüz göründüğü için
/// gölgeleme almaz.
PixelCanvas paintBee(int frame) {
  final px = GPx.size(kBeeW, kBeeH);
  final down = _mod(frame, kBeeFrames) == 1;

  // Gövde: x = 1..5, y = 2..3 (dış hat x = 0..6, y = 1..4'e oturur).
  // Böylece üst ve alt kanatlar sarı-siyah çizgileri bulandırmaz.
  const bodyHi = Color(0xFFFFEE82);
  const body = Color(0xFFFFCC33);
  const bodyLo = Color(0xFFE09A1E);
  const stripe = Color(0xFF3A2212);

  px.p(1, 2, body);
  px.p(1, 3, bodyLo);
  px.p(2, 2, stripe);
  px.p(2, 3, stripe);
  px.p(3, 2, bodyHi);
  px.p(3, 3, body);
  px.p(4, 2, stripe);
  px.p(4, 3, stripe);
  px.p(5, 2, bodyHi);
  px.p(5, 3, bodyLo);

  px.outline(_k);

  // Göz (sağ üst yüzde belirgin koyu nokta).
  px.p(5, 2, const Color(0xFF1E1008));

  // Yarı saydam kanatlar (beyaz zeminde de okunabilmesi için hafif mavi kenar).
  const wingEdge = Color(0xC09CC8EC);
  const wing = Color(0xC0E8F4FF);
  const wingHi = Color(0xE0FFFFFF);
  if (!down) {
    // Kare 0: kanatlar yukarıda.
    px.p(2, 0, wingEdge);
    px.p(3, 0, wingEdge);
    px.p(4, 0, wing);
    px.p(2, 1, wingHi);
    px.p(3, 1, wing);
    px.p(4, 1, wingEdge);
  } else {
    // Kare 1: kanatlar aşağı çırpılmış.
    px.p(2, 4, wingHi);
    px.p(3, 4, wing);
    px.p(4, 4, wingEdge);
    px.p(2, 5, wingEdge);
    px.p(3, 5, wingEdge);
    px.p(1, 4, wing);
  }

  return px.c;
}

// ── 3. Kızılgerdan kuş ──

/// Kızılgerdan kuş boyutu (10×9) ve ayak teması (5, 8).
const int kBirdW = 10, kBirdH = 9;
const (int, int) kBirdAnchor = (5, 8);
const int kBirdFrames = 5;

/// Sağa bakan sevimli kızılgerdan 10×9; ayaklar (5, 8).
/// [frame]: 0 duruş, 1 gagalama, 2 zıplama (çömelmiş), 3 uçuş (kanat yukarı),
/// 4 uçuş (kanat aşağı).
PixelCanvas paintBird(int frame, GardenTime t) {
  final px = GPx.size(kBirdW, kBirdH, t.soft);
  final f = _mod(frame, kBirdFrames);

  const back = Color(0xFF8C6244);
  const backHi = Color(0xFFB38662);
  const backDk = Color(0xFF63422C);
  const breast = Color(0xFFE86234);
  const breastHi = Color(0xFFFF8C58);
  const breastDk = Color(0xFFC0441E);
  const belly = Color(0xFFF3E8D4);
  const beak = Color(0xFFF4BC42);
  const eye = Color(0xFF1C120E);
  const leg = Color(0xFF6B4630);

  switch (f) {
    case 0: // Duruş (ince ayrı bacaklar, y = 8 zemin)
      px.p(1, 2, backDk);
      px.p(2, 3, backDk);
      px.r(3, 3, 4, 3, back);
      px.r(3, 3, 3, 1, backHi);
      px.r(3, 4, 3, 1, backDk);
      px.p(4, 4, backHi);
      px.r(5, 1, 3, 3, back);
      px.r(5, 1, 2, 1, backHi);
      px.r(6, 2, 2, 3, breast);
      px.p(7, 3, breastHi);
      px.p(6, 4, breastDk);
      px.r(4, 5, 3, 1, belly);
      px.p(8, 2, beak);
      px.outline(_k);
      px.p(6, 2, eye);
      // İki ince ayrı bacak (arka bacak hafif koyu, derinlik için).
      px.r(4, 7, 1, 2, const Color(0xFF4F3222));
      px.r(6, 7, 1, 2, leg);
      px.p(7, 8, leg);

    case 1: // Gagalama (öne eğik gövde, baş ve gaga yere dönük)
      px.p(1, 1, backDk);
      px.p(2, 2, back);
      px.r(2, 3, 4, 2, back);
      px.r(3, 2, 2, 1, backHi);
      px.r(3, 4, 2, 1, backDk);
      px.r(4, 5, 2, 1, belly);
      // Aşağı uzanan yuvarlak baş ve turuncu göğüs.
      px.r(6, 4, 2, 2, back);
      px.r(5, 5, 3, 2, breast);
      px.p(6, 6, breastHi);
      // Yere eğilen derli toplu gaga (dış hatla çevrili).
      px.p(8, 6, beak);
      px.p(8, 7, const Color(0xFFD69428));
      px.outline(_k);
      px.p(7, 5, eye);
      // Yere basan ince ayaklar.
      px.r(4, 7, 1, 2, const Color(0xFF4F3222));
      px.r(5, 7, 1, 2, leg);

    case 2: // Zıplama (çömelmiş yaylı duruş)
      px.p(1, 3, backDk);
      px.p(2, 4, backDk);
      px.r(3, 4, 4, 3, back);
      px.r(3, 4, 3, 1, backHi);
      px.r(3, 5, 3, 1, backDk);
      px.r(5, 2, 3, 3, back);
      px.r(5, 2, 2, 1, backHi);
      px.r(6, 3, 2, 3, breast);
      px.p(7, 4, breastHi);
      px.r(4, 6, 3, 1, belly);
      px.p(8, 3, beak);
      px.outline(_k);
      px.p(6, 3, eye);
      // Bükülü ayaklar.
      px.p(4, 8, leg);
      px.p(6, 8, leg);
      px.p(7, 8, leg);

    case 3: // Uçuş: kanat yukarı
      px.r(1, 5, 2, 1, backDk);
      px.r(3, 4, 4, 3, back);
      px.r(4, 6, 3, 1, belly);
      px.r(6, 3, 2, 3, breast);
      px.r(6, 3, 2, 1, backHi);
      px.p(7, 5, breastHi);
      px.p(8, 4, beak);
      // Yukarı açılmış kıvrık kanat.
      px.r(3, 1, 2, 3, backHi);
      px.r(4, 2, 2, 2, back);
      px.p(2, 1, backDk);
      px.outline(_k);
      px.p(7, 4, eye);

    default: // Kare 4: Uçuş, kanat aşağı
      px.r(1, 3, 2, 1, backDk);
      px.r(3, 2, 4, 3, back);
      px.r(3, 2, 3, 1, backHi);
      px.r(5, 4, 2, 1, belly);
      px.r(6, 1, 2, 3, breast);
      px.r(6, 1, 2, 1, backHi);
      px.p(7, 3, breastHi);
      px.p(8, 2, beak);
      // Aşağı geriye süpürülmüş zarif kanat.
      px.r(3, 5, 3, 1, back);
      px.p(4, 5, backHi);
      px.r(2, 6, 3, 1, backDk);
      px.p(2, 7, backDk);
      px.outline(_k);
      px.p(7, 2, eye);
  }

  return px.c;
}

// ── 4. Park bankı ──

/// Park bankı boyutu (26×16) ve zemin teması (13, 15).
const int kBenchW = 26, kBenchH = 16;
const (int, int) kBenchAnchor = (13, 15);

/// Ahşap çıtalı, döküm demir ayaklı park bankı 26×16; zemin teması (13, 15).
/// Kışın oturak ve sırtlıkta yumuşak kar; Noel'de bir uçta katlı kırmızı
/// ekose battaniye.
PixelCanvas paintBench(GardenTime t) {
  final px = GPx.size(kBenchW, kBenchH, t.soft);

  // Arka destek demirleri ve arka ayaklar.
  for (final x in [5, 20]) {
    px.r(x, 2, 1, 7, _ironDark);
    px.r(x, 11, 1, 3, _ironDark);
  }

  // Sırtlık ahşap çıtaları (iki yatay çıta).
  px.r(3, 2, 20, 2, _wood);
  px.r(3, 2, 20, 1, _woodLight);
  px.r(3, 3, 20, 1, _wood);
  px.p(8, 3, _woodDark);
  px.p(16, 2, _wood);

  px.r(3, 5, 20, 2, _wood);
  px.r(3, 5, 20, 1, _woodLight);
  px.r(3, 6, 20, 1, _woodDark);
  px.p(11, 5, _wood);

  // Sırtlık cıvataları.
  for (final x in [5, 20]) {
    px.p(x, 3, _ironHi);
    px.p(x, 6, _ironHi);
  }

  // Oturak: üst-ön çıtalar ve ön kenar gölgesi.
  px.r(2, 8, 22, 3, _wood);
  px.r(2, 8, 22, 1, _woodDark);
  px.r(2, 9, 22, 1, _woodLight);
  px.r(2, 10, 22, 1, _woodDark);
  px.r(2, 10, 1, 1, _wood);
  px.r(23, 9, 1, 2, _woodDeep);

  // Kıvrımlı yan demir kolçaklar ve döküm ayaklar.
  // Sol kolçak + kıvrık ayak
  px.r(2, 7, 3, 1, _ironHi);
  px.p(1, 8, _ironHi);
  px.r(2, 8, 1, 3, _iron);
  px.r(3, 10, 2, 4, _iron);
  px.r(3, 10, 1, 4, _ironHi);
  px.r(2, 14, 2, 1, _ironDark);
  // Sağ kolçak + kıvrık ayak
  px.r(21, 7, 3, 1, _ironHi);
  px.p(24, 8, _iron);
  px.r(23, 8, 1, 3, _iron);
  px.r(21, 10, 2, 4, _iron);
  px.r(22, 10, 1, 4, _ironDark);
  px.r(22, 14, 2, 1, _ironDark);

  // Oturak altı destek çubuğu.
  px.r(5, 11, 16, 1, _ironDark);

  // Kış: sırtlık üstü, kolçaklar ve oturakta dalgalı kar birikimi.
  if (t.winter) {
    // Yumuşak kar yastıkları (düz çubuk yerine hafif tümsekli).
    px.r(4, 1, 7, 1, _white);
    px.r(14, 1, 7, 1, _white);
    px.r(3, 2, 20, 1, _snow);
    px.r(11, 2, 3, 1, _snowShadow);
    px.r(18, 2, 5, 1, _snowShadow);
    px.p(6, 3, _snow);
    px.p(16, 3, _snowShadow);
    // Oturakta yumuşak kar örtüsü.
    px.r(3, 8, 20, 1, _white);
    px.r(3, 9, 20, 1, _snow);
    px.r(14, 9, 9, 1, _snowShadow);
    px.p(7, 10, _snow);
    // Kolçaklarda kar dokunuşu (ahşap sırtlığı bozmadan kolçak üstünde).
    px.r(1, 7, 2, 1, _white);
    px.r(23, 7, 2, 1, _snow);
  }

  // Noel: sağ uçta katlı kırmızı ekose (tartan) battaniye.
  if (t.christmas) {
    // Oturak üstü ve önünden sarkan katlı kumaş (x = 15..20, y = 7..12).
    px.r(15, 7, 6, 3, _red);
    px.r(15, 7, 6, 1, _redLight);
    px.r(15, 10, 6, 2, _red);
    px.r(20, 8, 1, 4, _redDark);
    px.r(15, 10, 6, 1, _redDark);
    // Ekose yeşil ve altın kareler.
    px.r(17, 7, 1, 5, _green);
    px.r(15, 9, 6, 1, _green);
    px.r(15, 11, 6, 1, _greenDark);
    px.p(17, 9, _gold);
    px.p(17, 11, _gold);
    px.p(19, 9, _goldLight);
    // Alt kenarda zarif kısa püskül şeridi (y = 12, ayaklara karışmaz).
    px.r(15, 12, 6, 1, _redDark);
    px.p(15, 12, _goldLight);
    px.p(17, 12, _gold);
    px.p(19, 12, _goldLight);
  }

  px.outline(_k);
  return px.c;
}

// ── 5. Taş kuyu ──

/// Taş kuyu boyutu (24×30) ve zemin teması (12, 29).
const int kWellW = 24, kWellH = 30;
const (int, int) kWellAnchor = (12, 29);

/// Harçlı yuvarlak taş kuyu, ahşap çatı, çıkrık, ip ve kova 24×30;
/// zemin teması (12, 29). Kışın çatı ve taşlarda kar; Noel'de çatı
/// kirişinde kırmızı fiyonklu çelenk.
PixelCanvas paintWell(GardenTime t) {
  final px = GPx.size(kWellW, kWellH, t.soft);
  const cx = 12.0;

  // İki ahşap çatı direği (y = 9..20).
  for (final x in [4, 18]) {
    px.r(x, 9, 2, 11, _wood);
    px.r(x, 9, 1, 11, _woodLight);
    px.r(x + 1, 9, 1, 11, _woodDark);
  }

  // Çıkrık mili ve sarılı ip (y = 12..13).
  const rope = Color(0xFFD9BC84), ropeDark = Color(0xFFA68652);
  px.r(6, 12, 12, 2, _wood);
  px.r(6, 12, 12, 1, _woodLight);
  px.r(6, 13, 12, 1, _woodDark);
  px.r(10, 12, 4, 2, rope);
  px.p(11, 12, ropeDark);
  px.p(13, 13, ropeDark);

  // Sağdaki demir çıkrık kolu.
  px.r(20, 12, 2, 1, _ironHi);
  px.r(21, 12, 1, 4, _iron);
  px.r(21, 15, 2, 1, _woodLight);

  // Sarkan ip ve açık boşlukta net okunan daralan ahşap kova (y = 14..18).
  px.r(11, 14, 1, 2, rope);
  px.p(12, 14, ropeDark);
  // Kova demir askısı ve gövdesi (altı daralan ahşap kova).
  px.r(10, 15, 4, 1, _ironHi);
  px.p(11, 15, rope);
  px.r(9, 16, 6, 2, _wood);
  px.r(9, 16, 2, 2, _woodLight);
  px.r(14, 16, 1, 2, _woodDark);
  px.r(10, 16, 4, 1, _woodDeep); // kova içi gölgesi
  px.r(11, 16, 2, 1,
      t.winter ? const Color(0xFFCFE6F5) : const Color(0xFF4CA0D6));
  px.r(9, 17, 6, 1, _iron); // demir çember
  px.r(10, 18, 4, 1, _wood); // daralan alt kısım
  px.p(10, 18, _woodLight);
  px.p(13, 18, _woodDark);

  // Yuvarlak taş kuyu gövdesi (y = 20..28).
  px.ellipse(cx, 21.0, 8.6, 2.0, _stoneDark);
  px.ellipse(cx - 0.3, 20.6, 8.2, 1.7, _stoneLight);
  px.ellipse(cx, 20.7, 5.8, 1.0,
      t.winter ? const Color(0xFFBBD6EA) : const Color(0xFF1D3E5C));
  if (!t.winter) {
    px.r(10, 20, 3, 1, const Color(0xFF4CA0D6));
  }

  // Silindirik taş duvar: harç ve şaşırtmalı taş sıraları.
  for (var y = 22; y <= 28; y++) {
    final inset = y == 28 ? 2 : (y == 27 ? 1 : 0);
    final x0 = 4 + inset, x1 = 19 - inset;
    final mortarRow = y == 24 || y == 27;
    for (var x = x0; x <= x1; x++) {
      if (mortarRow) {
        px.p(x, y, _stoneDeep);
        continue;
      }
      final course = y < 24 ? 0 : (y < 27 ? 1 : 2);
      final joint = (x + course * 2) % 4 == 0;
      if (joint) {
        px.p(x, y, _stoneDeep);
        continue;
      }
      final rel = (x - cx) / 8.0;
      Color col;
      if (rel < -0.35) {
        col = y == 22 || y == 25 || y == 28 ? _stoneHi : _stoneLight;
      } else if (rel > 0.32) {
        col = _stoneDark;
      } else {
        col = _stone;
      }
      px.p(x, y, col);
    }
  }
  // Alt taşlarda hafif yosun (kış dışı).
  if (!t.winter) {
    px.p(6, 27, _leafDark);
    px.p(7, 27, _leaf);
    px.p(15, 26, _leafDark);
  }

  // Kışın kuyu kenarında kar öbekleri.
  if (t.winter) {
    px.r(4, 19, 4, 1, _white);
    px.r(4, 20, 3, 1, _snow);
    px.r(16, 19, 4, 1, _snow);
    px.r(17, 20, 3, 1, _snowShadow);
  }

  // Ahşap kiremitli üçgen çatı (y = 1..9, sivri mahya).
  const shingle = Color(0xFF9C5E3A);
  const shingleHi = Color(0xFFC28254);
  const shingleDk = Color(0xFF703E24);
  const shingleEdge = Color(0xFF502A18);
  for (var y = 1; y <= 9; y++) {
    final half = 1.0 + (y - 1) * 1.18;
    final x0 = (cx - half).round(), x1 = (cx + half).round();
    final lower = y.isOdd;
    for (var x = x0; x < x1; x++) {
      var col = lower ? shingleDk : shingle;
      if (!lower && (x + y) % 3 == 0) col = shingleDk;
      if (x < cx - half * 0.2 && !lower) col = shingleHi;
      if (x == x0 || x == x1 - 1 || y == 9) col = shingleEdge;
      if (t.winter && y <= 7 + (x ~/ 3) % 2) {
        col = x > cx + 2 ? _snowShadow : (y <= 3 ? _white : _snow);
      }
      px.p(x, y, col);
    }
  }
  // Çatı altı yatay kiriş.
  px.r(4, 9, 16, 1, _woodDeep);
  px.r(5, 9, 14, 1, _woodDark);

  // Noel: çatı kirişinde kırmızı fiyonklu çam çelengi.
  if (t.christmas) {
    for (var x = 5; x <= 18; x++) {
      final sag = (x >= 8 && x <= 15) ? 1 : 0;
      px.p(x, 9 + sag, x.isEven ? _green : _greenDark);
      if (x % 3 == 0) px.p(x, 8 + sag, _greenLight);
      if (x == 7 || x == 16) px.p(x, 9 + sag, _gold);
    }
    // Ortada belirgin kırmızı fiyonk (iki kanat + parlak düğüm + iki kurdele).
    px.r(9, 9, 2, 2, _red);
    px.p(9, 9, _redLight);
    px.r(13, 9, 2, 2, _red);
    px.p(14, 10, _redDark);
    px.r(11, 10, 2, 1, _red);
    px.r(11, 9, 2, 1, _redLight);
    px.p(10, 11, _red);
    px.p(13, 11, _red);
  }

  px.outline(_k);

  // Noel gecesi çelenkteki iki minik altın süs hafifçe parlar.
  if (t.christmas && t.dark) {
    px.lit(7, 9, 1, 1, _goldLight);
    px.lit(16, 9, 1, 1, _goldLight);
  }

  // Kışın çatı saçağından sarkan ince buz sarkıtları.
  if (t.winter) {
    for (final (ix, len) in [(3, 2), (7, 1), (16, 2), (20, 2)]) {
      px.r(ix, 10, 1, len, _icicle);
    }
  }

  return px.c;
}

// ── 6. Kır çiçekleri ──

/// Kır çiçeği kümesi boyutu (12×10) ve zemin teması (6, 9).
const int kFlowersW = 12, kFlowersH = 10;
const (int, int) kFlowersAnchor = (6, 9);
const int kFlowersVariants = 4;

/// 4 varyantlı mevsimsel kır çiçeği kümesi 12×10; zemin teması (6, 9).
/// - İlkbahar: laleler ve papatyalar.
/// - Yaz: ayçiçekleri ve peygamberçiçekleri.
/// - Sonbahar: yıldız çiçekleri (aster).
/// - Kış: kardan çıkan kardelenler veya çobanpüskülü dalı.
PixelCanvas paintFlowers(GardenTime t, int variant) {
  final px = GPx.size(kFlowersW, kFlowersH, t.soft);
  final v = _mod(variant, kFlowersVariants);

  if (t.winter) {
    _drawWinterFlowers(px, v, t.christmas);
    px.outline(_k);
    return px.c;
  }

  final lf = t.season == GardenSeason.autumn ? const Color(0xFF7B8C3B) : _leaf;
  final lfLt =
      t.season == GardenSeason.autumn ? const Color(0xFF9EAB4E) : _leafLight;
  final lfDk =
      t.season == GardenSeason.autumn ? const Color(0xFF566628) : _leafDark;

  // Varyanta göre hafif farklı taban yaprak öbeği (y = 6..8).
  if (v.isEven) {
    px.r(3, 7, 6, 2, lfDk);
    px.r(4, 6, 4, 2, lf);
    px.p(2, 8, lf);
    px.p(9, 8, lfDk);
    px.p(4, 6, lfLt);
  } else {
    px.r(2, 7, 8, 2, lfDk);
    px.r(3, 6, 5, 2, lf);
    px.p(3, 6, lfLt);
    px.p(8, 7, lf);
  }

  void bloom(int cx, int cy, Color petal, Color hi, Color center) {
    px.p(cx, cy - 1, hi);
    px.p(cx - 1, cy, hi);
    px.p(cx + 1, cy, petal);
    px.p(cx, cy + 1, petal);
    px.p(cx, cy, center);
  }

  void tulip(int cx, int cy, Color c) {
    px.p(cx - 1, cy, _lighter(c, 0.3));
    px.p(cx + 1, cy, _darker(c, 0.2));
    px.r(cx - 1, cy + 1, 3, 2, c);
    px.p(cx - 1, cy + 1, _lighter(c, 0.45));
    px.p(cx + 1, cy + 2, _darker(c, 0.25));
  }

  switch (t.season) {
    case GardenSeason.spring:
      switch (v) {
        case 0: // Kırmızı-pembe lale öbeği
          px.line(3, 7, 3, 4, _stem);
          px.line(6, 7, 6, 3, _stem);
          px.line(9, 7, 9, 5, _stem);
          tulip(3, 3, const Color(0xFFFF6B96));
          tulip(6, 1, _red);
          tulip(9, 4, const Color(0xFFFF9EC0));
        case 1: // Beyaz-sarı papatyalar
          px.line(3, 7, 3, 5, _stem);
          px.line(6, 7, 6, 3, _stem);
          px.line(9, 7, 9, 5, _stem);
          bloom(3, 4, const Color(0xFFE6ECF2), _white, _gold);
          bloom(6, 2, const Color(0xFFE6ECF2), _white, _gold);
          bloom(9, 4, const Color(0xFFE6ECF2), _white, _gold);
        case 2: // Sarı ve mercan laleler
          px.line(4, 7, 4, 4, _stem);
          px.line(8, 7, 8, 3, _stem);
          tulip(4, 2, _gold);
          tulip(8, 1, const Color(0xFFFF7A52));
        default: // Mavi-lila bahar çiçekleri
          px.line(3, 7, 3, 5, _stem);
          px.line(6, 7, 6, 3, _stem);
          px.line(9, 7, 9, 5, _stem);
          bloom(3, 4, const Color(0xFF8AA8FF), const Color(0xFFC2D6FF), _white);
          bloom(6, 2, const Color(0xFFB492FF), const Color(0xFFDDC8FF), _gold);
          bloom(9, 4, const Color(0xFF8AA8FF), const Color(0xFFC2D6FF), _white);
      }

    case GardenSeason.summer:
      switch (v) {
        case 0: // Küçük ayçiçekleri (dairesel taç + 2×2 koyu çekirdek)
          px.line(4, 7, 4, 5, _stem);
          px.line(9, 7, 9, 5, _stem);
          // Ana ayçiçeği (4×4 merkezli, köşeleri yumuşatılmış)
          px.r(3, 1, 2, 1, _goldLight);
          px.r(2, 2, 4, 2, _gold);
          px.r(3, 4, 2, 1, _goldDark);
          px.p(2, 2, _goldLight);
          px.r(3, 2, 2, 2, _woodDeep);
          px.p(3, 2, _woodDark);
          // İkinci küçük ayçiçeği
          bloom(9, 4, _gold, _goldLight, _woodDeep);
        case 1: // Mavi peygamberçiçekleri
          const blue = Color(0xFF3E7AE0), blueHi = Color(0xFF8EC2FF);
          px.line(3, 7, 3, 5, _stem);
          px.line(6, 7, 6, 3, _stem);
          px.line(9, 7, 9, 4, _stem);
          bloom(3, 4, blue, blueHi, const Color(0xFF1A3678));
          bloom(6, 2, blue, blueHi, const Color(0xFF1A3678));
          bloom(9, 4, blue, blueHi, const Color(0xFF1A3678));
        case 2: // Ayçiçeği + kadife çiçeği
          px.line(4, 7, 4, 4, _stem);
          px.line(8, 7, 8, 5, _stem);
          bloom(4, 2, _gold, _goldLight, _woodDeep);
          bloom(8, 4, const Color(0xFFFF822E), const Color(0xFFFFB85C),
              _woodDark);
        default: // Peygamberçiçeği + gelincik karışımı
          px.line(3, 7, 3, 5, _stem);
          px.line(6, 7, 6, 3, _stem);
          px.line(9, 7, 9, 5, _stem);
          bloom(3, 4, const Color(0xFF4A86E8), const Color(0xFF8EC0FF), _white);
          bloom(6, 2, _red, _redLight, _ironDark);
          bloom(9, 4, _gold, _goldLight, _woodDark);
      }

    case GardenSeason.autumn:
      switch (v) {
        case 0: // Mor asterler
          px.line(3, 7, 3, 5, lfDk);
          px.line(6, 7, 6, 3, lfDk);
          px.line(9, 7, 9, 5, lfDk);
          bloom(3, 4, const Color(0xFF905CD4), const Color(0xFFC29BFF), _gold);
          bloom(6, 2, const Color(0xFF7D48C4), const Color(0xFFB588FF), _gold);
          bloom(9, 4, const Color(0xFF905CD4), const Color(0xFFC29BFF), _gold);
        case 1: // Gül-eflatun asterler (asimetrik yükseklik)
          px.line(3, 7, 3, 4, lfDk);
          px.line(7, 7, 7, 3, lfDk);
          px.line(9, 7, 9, 6, lfDk);
          bloom(3, 3, const Color(0xFFD25288), const Color(0xFFF590B8), _gold);
          bloom(7, 2, const Color(0xFFC23E78), const Color(0xFFEE7AA8), _gold);
          bloom(9, 5, const Color(0xFFD25288), const Color(0xFFF590B8), _gold);
        case 2: // Kehribar krizantem / aster
          px.line(4, 7, 4, 4, lfDk);
          px.line(8, 7, 8, 5, lfDk);
          bloom(4, 2, const Color(0xFFE68C28), const Color(0xFFFFC054),
              _woodDark);
          bloom(8, 4, const Color(0xFFD86C24), const Color(0xFFFFA844),
              _woodDark);
        default: // Karışık lila ve bordo aster
          px.line(3, 7, 3, 5, lfDk);
          px.line(6, 7, 6, 3, lfDk);
          px.line(9, 7, 9, 5, lfDk);
          bloom(3, 4, const Color(0xFFAA7AE8), const Color(0xFFD8B8FF), _gold);
          bloom(6, 2, const Color(0xFFBA3858), const Color(0xFFE86A84), _gold);
          bloom(9, 4, const Color(0xFFE69A32), const Color(0xFFFFCA64),
              _woodDark);
      }

    case GardenSeason.winter:
      break;
  }

  px.outline(_k);
  return px.c;
}

void _drawWinterFlowers(GPx px, int v, bool christmas) {
  // Altta kenarları yuvarlatılmış küçük kar tümseği (y = 7..8).
  px.r(3, 7, 6, 1, _white);
  px.r(2, 8, 8, 1, _snow);
  px.r(6, 8, 4, 1, _snowShadow);

  if (v.isEven) {
    // Varyant 0 & 2: Kardan açıkça yükselen zarif başı eğik kardelenler.
    const frostStem = Color(0xFF3E8454);
    const frostHi = Color(0xFF62AD74);
    px.r(4, 3, 1, 4, frostStem);
    px.p(5, 2, frostHi);
    px.p(6, 2, frostStem); // çanak yaprak
    px.p(6, 3, _white);
    px.p(7, 3, _snow);
    px.p(6, 4, _snowShadow);
    px.p(7, 4, _snowShadow);
    px.line(3, 7, 2, 5, frostStem);
    if (v == 2) {
      px.r(8, 4, 1, 3, frostStem);
      px.p(9, 3, frostHi);
      px.p(9, 4, _white);
      px.p(10, 4, _snowShadow);
    } else {
      px.p(5, 6, frostHi);
    }
  } else {
    // Varyant 1 & 3: Kardan çıkan dikenli çobanpüskülü yaprakları ve kırmızı meyveler.
    // Dikenli yıldız/yaprak silueti (düz yarım daire yerine).
    px.line(5, 6, 2, 4, _green);
    px.line(5, 6, 3, 6, _greenDark);
    px.p(2, 4, _greenLight);
    px.line(6, 6, 9, 4, _green);
    px.line(6, 6, 8, 6, _greenDark);
    px.p(9, 4, _greenLight);
    px.r(5, 3, 2, 3, _green);
    px.p(5, 2, _greenLight);
    if (v == 3) {
      px.p(3, 3, _greenLight);
      px.p(8, 3, _green);
    }
    // Merkezde parlak kırmızı çobanpüskülü meyveleri.
    px.p(5, 5, _redLight);
    px.p(6, 5, _red);
    px.p(6, 6, _redDark);
    if (christmas || v == 3) {
      px.p(4, 5, _red);
      px.p(7, 4, _redLight);
    }
  }
}

// ── 7. Yosunlu kaya ──

/// Kaya boyutu (14×9) ve zemin teması (7, 8).
const int kRockW = 14, kRockH = 9;
const (int, int) kRockAnchor = (7, 8);
const int kRockVariants = 2;

/// 2 varyantlı yosunlu bahçe kayası 14×9; zemin teması (7, 8).
/// Kışın taş gövde üzerinde belirgin beyaz kar şapkası.
PixelCanvas paintRock(GardenTime t, int variant) {
  final px = GPx.size(kRockW, kRockH, t.soft);
  final v = _mod(variant, kRockVariants);

  // Kışın taş gövdesi koyu-serin gri kalır ki üstteki beyaz kar net okunsun.
  final stHi = t.winter ? const Color(0xFF9EA6B5) : _stoneHi;
  final stLt = t.winter ? const Color(0xFF8890A0) : _stoneLight;
  final stMd = t.winter ? const Color(0xFF6F7788) : _stone;
  final stDk = t.winter ? const Color(0xFF555D6E) : _stoneDark;
  final stDp = t.winter ? const Color(0xFF3E4554) : _stoneDeep;

  if (v == 0) {
    // Varyant 0: Geniş yuvarlak bahçe kayası + sağda küçük yavru taş.
    px.ellipse(6.5, 5.2, 5.2, 3.1, stMd);
    px.ellipse(5.6, 4.6, 4.0, 2.2, stLt);
    px.ellipse(4.5, 3.8, 2.2, 1.2, stHi);
    px.r(8, 5, 4, 3, stDk);
    px.r(3, 7, 8, 1, stDk);
    px.r(7, 7, 4, 1, stDp);
    px.p(7, 5, stDp);
    px.p(6, 6, stDp);
    px.p(4, 5, stHi);
    // Küçük yavru taş.
    px.r(10, 6, 3, 2, stDk);
    px.p(10, 6, stLt);
    px.p(12, 7, stDp);
  } else {
    // Varyant 1: Sol-merkez zirveli köşeli basamaklı kaya (yumuşak sağ basamak).
    px.r(2, 4, 9, 4, stMd);
    px.r(3, 2, 6, 3, stLt);
    px.r(4, 1, 4, 2, stHi);
    px.r(8, 3, 3, 5, stDk);
    px.r(10, 5, 2, 3, stDk);
    px.r(11, 6, 2, 2, stDk);
    px.p(10, 5, stLt);
    px.r(2, 7, 11, 1, stDp);
    px.r(2, 4, 2, 3, stLt);
    px.p(7, 4, stDp);
    px.p(8, 5, stDp);
    px.p(5, 5, stHi);
  }

  // Mevsimsel kaplama: kışın belirgin kar şapkası + altında gölge çizgisi.
  if (t.winter) {
    if (v == 0) {
      px.r(3, 2, 6, 1, _white);
      px.r(2, 3, 8, 1, _snow);
      px.r(7, 3, 3, 1, _snowShadow);
      px.p(4, 4, _snow);
      px.p(8, 4, _snowShadow);
      // Kar kenarı altındaki ince gölge.
      px.r(3, 4, 1, 1, stDp);
      px.r(5, 4, 3, 1, stDp);
      px.r(10, 5, 2, 1, _white);
    } else {
      px.r(4, 1, 4, 1, _white);
      px.r(3, 2, 6, 1, _snow);
      px.r(7, 2, 2, 1, _snowShadow);
      px.p(3, 3, _snow);
      px.p(6, 3, _snowShadow);
      px.r(4, 3, 2, 1, stDp);
      px.r(7, 3, 2, 1, stDp);
      px.r(10, 4, 2, 1, _white);
    }
  } else {
    final moss =
        t.season == GardenSeason.autumn ? const Color(0xFF8A9438) : _leaf;
    final mossHi =
        t.season == GardenSeason.autumn ? const Color(0xFFAAB44A) : _leafLight;
    final mossDk =
        t.season == GardenSeason.autumn ? const Color(0xFF606824) : _leafDark;
    if (v == 0) {
      px.r(3, 2, 4, 1, mossHi);
      px.r(2, 3, 3, 1, moss);
      px.p(5, 3, mossDk);
      px.p(4, 4, mossDk);
      px.p(2, 6, mossDk);
      if (t.season == GardenSeason.autumn) {
        px.r(8, 3, 2, 1, const Color(0xFFE0812B));
      }
    } else {
      px.r(3, 2, 3, 1, mossHi);
      px.r(2, 3, 2, 1, moss);
      px.p(4, 3, mossDk);
      px.p(9, 4, moss);
      px.p(10, 4, mossDk);
      if (t.season == GardenSeason.autumn) {
        px.p(6, 2, const Color(0xFFC93C24));
      }
    }
  }

  px.outline(_k);
  return px.c;
}

// ── 8. Mantarlar ──

/// Mantar kümesi boyutu (11×8) ve zemin teması (5, 7).
const int kMushroomsW = 11, kMushroomsH = 8;
const (int, int) kMushroomsAnchor = (5, 7);

/// Kırmızı benekli mantarlar 11×8; zemin teması (5, 7).
/// Sonbaharda dolgun 3'lü küme, ilkbahar/yazda minik ikili, kışın yalnızca
/// karla örtülü ufak başlıklar.
PixelCanvas paintMushrooms(GardenTime t) {
  final px = GPx.size(kMushroomsW, kMushroomsH, t.soft);
  const stalk = Color(0xFFF3E6CE);
  const stalkDk = Color(0xFFD2BE9C);
  const spot = Color(0xFFFFF8EC);

  if (t.winter) {
    // Kış: yumuşak kar yastığından çıkan iki ayrı karlı mantar başlığı.
    px.r(2, 6, 7, 1, _snowShadow);
    px.r(3, 5, 5, 1, _snow);
    // Sol başlık (altında kırmızı-benekli kenar + üstte kar kubbesi).
    px.r(2, 4, 4, 1, _red);
    px.p(3, 4, spot);
    px.p(5, 4, _redDark);
    px.r(2, 3, 4, 1, _snow);
    px.r(3, 2, 2, 1, _white);
    // Sağ küçük başlık (ayrı ikinci kubbe).
    px.r(7, 5, 3, 1, _red);
    px.p(9, 5, _redDark);
    px.r(7, 4, 3, 1, _white);
    px.p(8, 3, _white);
    px.outline(_k);
    return px.c;
  }

  if (t.season == GardenSeason.autumn) {
    // Sonbahar: zengin 3'lü mantar öbeği.
    // Ana büyük mantar (sol-merkez).
    px.r(4, 4, 2, 3, stalk);
    px.p(5, 4, stalkDk);
    px.p(5, 6, stalkDk);
    px.r(2, 2, 6, 2, _red);
    px.r(3, 1, 4, 1, _redLight);
    px.r(6, 3, 2, 1, _redDark);
    px.p(3, 2, spot);
    px.p(6, 2, spot);
    px.p(4, 1, spot);

    // Sağ orta mantar.
    px.r(8, 5, 1, 2, stalk);
    px.r(7, 3, 3, 2, _red);
    px.p(7, 3, _redLight);
    px.p(9, 4, _redDark);
    px.p(8, 3, spot);

    // Sol önde sevimli bebek mantar.
    px.p(2, 6, stalk);
    px.r(1, 5, 3, 1, _red);
    px.p(2, 4, _redLight);
    px.p(2, 5, spot);

    // Dipte ufak sonbahar yosunu.
    px.p(6, 6, const Color(0xFF7B8C3B));
    px.p(3, 6, const Color(0xFF566628));
  } else {
    // İlkbahar / yaz: daha küçük, mütevazı dik ikili.
    px.r(4, 5, 2, 2, stalk);
    px.p(5, 6, stalkDk);
    px.r(3, 3, 4, 2, _red);
    px.r(4, 3, 2, 1, _redLight);
    px.p(6, 4, _redDark);
    px.p(4, 3, spot);
    px.p(6, 3, spot);

    // Yanında minik dik tomurcuk mantar.
    px.p(8, 6, stalk);
    px.r(7, 5, 3, 1, _red);
    px.p(8, 4, _redLight);
    px.p(8, 5, spot);

    // Dipte taze çim.
    px.p(3, 6, _leafDark);
    px.p(6, 6, _leaf);
  }

  px.outline(_k);
  return px.c;
}

// ── 9. El arabası ──

/// El arabası boyutu (24×15) ve zemin teması (12, 14).
const int kWheelbarrowW = 24, kWheelbarrowH = 15;
const (int, int) kWheelbarrowAnchor = (12, 14);

/// Ahşap el arabası 24×15; zemin teması (12, 14).
/// İçerik mevsime göre değişir: ilkbahar tohum çuvalları + filizler,
/// yaz karpuzlar, sonbahar balkabakları, kış kar yığını (+ Noel'de iki
/// küçük paketli hediye).
PixelCanvas paintWheelbarrow(GardenTime t) {
  final px = GPx.size(kWheelbarrowW, kWheelbarrowH, t.soft);

  // Önce içerik (teknenin içinden yükselir).
  _drawBarrowCargo(px, t);

  // İnce zarif tutma kolu ve alt şasi kirişi.
  px.r(1, 7, 5, 1, _woodLight);
  px.p(1, 7, _wood); // tutamak ucu
  px.r(4, 8, 3, 1, _woodDark);
  px.line(7, 10, 19, 11, _woodDark);
  px.line(7, 9, 18, 10, _wood);

  // Arka destek ayağı (y = 10..13, dış hat y = 14).
  px.r(7, 10, 2, 4, _woodDark);
  px.r(7, 10, 1, 4, _wood);

  // Ahşap tekne gövdesi (eğimli ön yüz).
  for (var y = 6; y <= 10; y++) {
    final x0 = 6 + (y >= 9 ? 1 : 0);
    final x1 = 19 - (y - 6) ~/ 2;
    for (var x = x0; x <= x1; x++) {
      var col = _wood;
      if (y == 6) {
        col = _woodLight;
      } else if (y == 8) {
        col = _woodDark;
      } else if (y == 10) {
        col = _woodDeep;
      } else if (x == x0) {
        col = _woodLight;
      } else if (x == x1) {
        col = _woodDark;
      }
      px.p(x, y, col);
    }
  }
  px.p(7, 7, _ironHi);
  px.p(17, 7, _iron);

  // Ön tekerlek: merkez (20, 11), çap 5 (x = 18..22, y = 9..13).
  px.ellipse(20.5, 11.5, 2.5, 2.5, _iron);
  px.p(19, 9, _ironHi);
  px.p(18, 10, _ironHi);
  px.r(19, 10, 3, 3, _woodDark);
  px.p(20, 10, _woodLight);
  px.p(19, 11, _woodLight);
  px.p(21, 11, _wood);
  px.p(20, 12, _wood);
  px.p(20, 11, _ironHi);

  // Kışın tutamak ve tekerlek üstünde zarif kar dokunuşu.
  if (t.winter) {
    px.r(2, 6, 2, 1, _snow);
    px.r(19, 8, 2, 1, _snow);
  }

  px.outline(_k);
  return px.c;
}

void _drawBarrowCargo(GPx px, GardenTime t) {
  switch (t.season) {
    case GardenSeason.spring:
      // İki boğumlu çuval (arada belirgin gölge) + sağda taze yeşil filizler.
      const sack = Color(0xFFD9BE8C);
      const sackHi = Color(0xFFF2E0B6);
      const sackDk = Color(0xFFA28252);
      // Sol çuval (boğumlu ağız)
      px.r(7, 3, 4, 3, sack);
      px.r(7, 3, 2, 3, sackHi);
      px.p(8, 2, sackHi);
      px.p(10, 2, sack);
      px.r(8, 3, 3, 1, _woodDark); // ip bağı
      px.r(10, 4, 1, 2, sackDk);
      // Sağ çuval
      px.r(11, 4, 4, 2, sack);
      px.r(11, 4, 1, 2, sackDk); // iki çuval arası gölge
      px.r(12, 3, 3, 1, sackHi);
      px.r(12, 4, 3, 1, _woodDark);
      px.p(14, 5, sackDk);
      // Sağda taze yeşil filizler.
      px.r(16, 4, 1, 2, _stem);
      px.p(15, 3, _leafLight);
      px.p(17, 3, _leaf);
      px.p(16, 2, _leafLight);
      px.p(18, 4, _leafDark);

    case GardenSeason.summer:
      // İki farklı yükseklikte çizgili yuvarlak karpuz.
      const rind = Color(0xFF4CA844);
      const rindHi = Color(0xFF8CE070);
      const stripe = Color(0xFF1F5E28);
      // Sol büyük karpuz (biraz daha yüksek, tepesinde minik sap)
      px.ellipse(10.0, 4.3, 3.0, 2.5, rind);
      px.p(8, 3, rindHi);
      px.p(9, 2, rindHi);
      px.p(10, 2, stripe);
      px.p(10, 3, stripe);
      px.p(11, 4, stripe);
      px.p(8, 4, stripe);
      px.p(12, 3, stripe);
      px.p(10, 1, _stem); // minik sap
      // Sağ karpuz (hafif alçak, arada net koyu ayrım)
      px.ellipse(15.5, 4.9, 2.6, 2.0, rind);
      px.p(14, 3, rindHi);
      px.p(15, 3, stripe);
      px.p(16, 4, stripe);
      px.p(17, 4, stripe);
      px.r(13, 3, 1, 3, stripe); // iki karpuz arası gölge ayrımı

    case GardenSeason.autumn:
      // Dilimli turuncu balkabakları.
      const pump = Color(0xFFE87822);
      const pumpHi = Color(0xFFFFB044);
      const pumpDk = Color(0xFFB24A12);
      // Büyük balkabağı
      px.ellipse(10.2, 4.6, 3.1, 2.4, pump);
      px.r(8, 3, 1, 3, pumpHi);
      px.r(10, 2, 1, 4, pumpDk);
      px.r(12, 3, 1, 3, pumpDk);
      px.r(10, 1, 1, 2, _stem);
      px.p(11, 1, _leafDark);
      // İkinci altın-turuncu balkabağı
      px.ellipse(15.2, 5.0, 2.6, 2.0, const Color(0xFFF0902A));
      px.r(14, 4, 1, 2, pumpHi);
      px.r(16, 3, 1, 3, pumpDk);
      px.p(15, 2, _stem);

    case GardenSeason.winter:
      // Doğal asimetrik kabarık kar yığını (düz tavanlı değil).
      px.ellipse(11.0, 4.5, 3.8, 2.6, _snow);
      px.ellipse(15.0, 5.1, 3.2, 1.8, _snow);
      px.ellipse(10.2, 3.4, 2.4, 1.4, _white);
      px.r(13, 5, 5, 1, _snowShadow);
      px.r(15, 4, 2, 1, _snowShadow);
      if (t.christmas) {
        // Karın üstünde iki küçük paketli Noel hediyesi.
        px.r(8, 2, 5, 4, _red);
        px.r(8, 2, 5, 1, _redLight);
        px.r(12, 2, 1, 4, _redDark);
        px.r(10, 2, 1, 4, _gold);
        px.r(8, 4, 5, 1, _gold);
        px.p(9, 1, _goldLight);
        px.p(11, 1, _gold);

        px.r(14, 3, 4, 3, _green);
        px.r(14, 3, 4, 1, _greenLight);
        px.r(17, 3, 1, 3, _greenDark);
        px.r(15, 3, 1, 3, _red);
        px.r(14, 4, 4, 1, _red);
        px.p(15, 2, _redLight);
      }
  }
}

// ── 10. İşlenmiş toprak dokusu ──

/// İşlenmiş toprak parçasının önerilen en büyük boyutu (24×8; yatak içi).
const int kSoilPatchMaxW = 24, kSoilPatchMaxH = 8;

/// Yükseltilmiş çiçek yataklarının içi için gerçekçi işlenmiş toprak dokusu
/// (`w`×`h`, deterministik [seed]). Çapa sırtları, karık gölgeleri, irili
/// ufaklı kesekler, minik taşlar, saman/kök kırıntıları ve hafif nem farkı
/// içerir. Kışın çoğunlukla karla örtülü, yer yer organik toprak delikleri
/// görünür.
PixelCanvas paintSoilPatch(GardenTime t, int w, int h, int seed) {
  final pw = max(1, w), ph = max(1, h);
  final px = GPx.size(pw, ph, t.soft);
  final rng = Random(seed * 977 + 13);

  const loamDeep = Color(0xFF3A2114);
  const loamWet = Color(0xFF4B2B1A);
  const loamDark = Color(0xFF5A3622);
  const loamMid = Color(0xFF6E442B);
  const loamWarm = Color(0xFF845538);
  const loamRidge = Color(0xFF9A6846);
  const pebbleLt = Color(0xFFB2A896);
  const pebbleDk = Color(0xFF7D7466);
  const straw = Color(0xFFC8A468);
  const root = Color(0xFF9E784A);

  if (t.winter) {
    _drawWinterSoil(
      px,
      pw,
      ph,
      rng,
      loamDeep: loamDeep,
      loamDark: loamDark,
      loamMid: loamMid,
      pebbleDk: pebbleDk,
    );
    return px.c;
  }

  final wetBias = t.season == GardenSeason.spring ? 0.14 : 0.0;
  final dryBias = t.season == GardenSeason.summer ? 0.12 : 0.0;

  final moistX = pw * (0.25 + rng.nextDouble() * 0.50);
  final moistY = ph * (0.35 + rng.nextDouble() * 0.35);
  final moistRx = max(2.5, pw * 0.28);
  final moistRy = max(1.8, ph * 0.38);
  final wavePhase = rng.nextDouble() * pi * 2;
  final wavePhase2 = rng.nextDouble() * pi * 2;

  // 1. Organik dalgalı çapa sırtları ve karık gölgeleri.
  for (var y = 0; y < ph; y++) {
    for (var x = 0; x < pw; x++) {
      final warp =
          sin(x * 0.42 + wavePhase) * 0.55 + cos(x * 0.85 + wavePhase2) * 0.28;
      final rowPos = (y + warp) * (2 * pi / 3.2);
      // Sırtları hafifçe kesintiye uğratan enine pürüz.
      final clump = sin(x * 1.15 + y * 2.1 + wavePhase) * 0.24;
      var hVal = sin(rowPos) * 0.88 + clump;

      hVal += (rng.nextDouble() - 0.5) * 0.56 + dryBias - wetBias;

      // Nemli leke koyulaştırması.
      final dx = (x + 0.5 - moistX) / moistRx;
      final dy = (y + 0.5 - moistY) / moistRy;
      final dist2 = dx * dx + dy * dy;
      final moist = dist2 < 1.0 ? (1.0 - dist2) * 0.46 : 0.0;
      hVal -= moist;

      // Yatak ahşap kenarından düşen yumuşak üst-sol gölge.
      final rimShade = (y == 0 ? 0.32 : 0.0) + (x == 0 ? 0.26 : 0.0);
      hVal -= rimShade;

      Color col;
      if (hVal < -0.58) {
        col = loamDeep;
      } else if (hVal < -0.22) {
        col = moist > 0.18 ? loamWet : loamDark;
      } else if (hVal < 0.20) {
        col = loamMid;
      } else if (hVal < 0.58) {
        col = loamWarm;
      } else {
        col = loamRidge;
      }
      px.p(x, y, col);
    }
  }

  // 2. Üç boyutlu küçük toprak kesekleri (üst-sol aydınlık + altta koyu gölge).
  final clodCount = max(3, (pw * ph) ~/ 15);
  for (var i = 0; i < clodCount; i++) {
    final cx = 1 + rng.nextInt(max(1, pw - 2));
    final cy = 1 + rng.nextInt(max(1, ph - 2));
    px.p(cx, cy, rng.nextBool() ? loamRidge : loamWarm);
    if (cx + 1 < pw && rng.nextBool()) {
      px.p(cx + 1, cy, loamWarm);
    }
    if (cy + 1 < ph) {
      px.p(cx, cy + 1, loamDeep);
    }
  }

  // 3. Minik mineral çakıl taşları.
  final stoneCount = max(1, (pw * ph) ~/ 48);
  for (var i = 0; i < stoneCount; i++) {
    final sx = 1 + rng.nextInt(max(1, pw - 2));
    final sy = 1 + rng.nextInt(max(1, ph - 1));
    px.p(sx, sy, rng.nextBool() ? pebbleLt : pebbleDk);
    if (sy + 1 < ph) px.p(sx, sy + 1, loamDeep);
  }

  // 4. İnce saman / kök parçacıkları (sonbaharda ufak kuru yaprak kırıntısı).
  final bitCount = max(1, (pw * ph) ~/ 60);
  for (var i = 0; i < bitCount; i++) {
    final rx = 1 + rng.nextInt(max(1, pw - 3));
    final ry = 1 + rng.nextInt(max(1, ph - 2));
    final col = (t.season == GardenSeason.autumn && i == 0)
        ? const Color(0xFFB85A26)
        : (rng.nextBool() ? straw : root);
    px.p(rx, ry, col);
    if (rx + 1 < pw && rng.nextBool()) {
      px.p(rx + 1, ry + (ry + 1 < ph && rng.nextBool() ? 1 : 0), root);
    }
  }

  return px.c;
}

void _drawWinterSoil(
  GPx px,
  int pw,
  int ph,
  Random rng, {
  required Color loamDeep,
  required Color loamDark,
  required Color loamMid,
  required Color pebbleDk,
}) {
  final phase = rng.nextDouble() * pi * 2;
  final phase2 = rng.nextDouble() * pi * 2;

  // Yatay tümsekli yumuşak kar örtüsü (altındaki çapa sırtlarını hafifçe izler).
  for (var y = 0; y < ph; y++) {
    for (var x = 0; x < pw; x++) {
      final mound = sin(x * 0.35 + phase) * 0.55 +
          cos(y * 1.15 + sin(x * 0.25 + phase2) * 0.8) * 0.55 +
          (rng.nextDouble() - 0.5) * 0.28;
      Color col;
      if (y == 0 && x == 0) {
        col = _snowDeep;
      } else if (y == 0 || x == 0) {
        col = mound > 0.3 ? _snow : _snowShadow;
      } else if (mound > 0.32) {
        col = _white;
      } else if (mound < -0.42) {
        col = _snowShadow;
      } else {
        col = _snow;
      }
      px.p(x, y, col);
    }
  }

  // Karın arasından görünen 2-3 organik erimiş toprak deliği (düz dikdörtgen değil).
  final holeCount = max(2, (pw * ph) ~/ 64);
  for (var i = 0; i < holeCount; i++) {
    // Delikleri yatay olarak dağıt ki üst üste binmesin.
    final slotW = max(3, pw ~/ holeCount);
    final hx = (i * slotW + 2 + rng.nextInt(max(1, slotW - 3)))
        .clamp(1, max(1, pw - 4))
        .toInt();
    final hy = 1 + rng.nextInt(max(1, ph - 3));

    // Çeşitli organik çukur biçimleri (tek tip T yerine 4 doğal kalıp).
    final shape = (i + rng.nextInt(4)) % 4;
    final rawPts = switch (shape) {
      0 => [
          (hx, hy),
          (hx + 1, hy),
          (hx + 2, hy),
          (hx, hy + 1),
          (hx + 1, hy + 1)
        ],
      1 => [(hx + 1, hy), (hx + 2, hy), (hx, hy + 1), (hx + 1, hy + 1)],
      2 => [(hx, hy), (hx + 1, hy), (hx + 1, hy + 1), (hx + 2, hy + 1)],
      _ => [(hx, hy), (hx + 1, hy), (hx, hy + 1)],
    };
    final pts = [
      for (final (ox, oy) in rawPts)
        if (ox >= 1 && ox < pw - 1 && oy >= 1 && oy < ph - 1) (ox, oy),
    ];

    // Önce delik kenarlarında kar gölgesi ve alt kenarda güneş ışığı.
    for (final (ox, oy) in pts) {
      if (oy - 1 >= 0) px.p(ox, oy - 1, _snowShadow);
      if (ox - 1 >= 0) px.p(ox - 1, oy, _snowShadow);
      if (oy + 1 < ph) px.p(ox, oy + 1, _white);
    }
    // Açıkta kalan koyu donuk toprak (sağ-alt köşede hafif gün ışığı dokunuşu).
    for (var k = 0; k < pts.length; k++) {
      final (ox, oy) = pts[k];
      final col = k == 0
          ? loamDeep
          : (k == pts.length - 1
              ? (rng.nextInt(3) == 0 ? pebbleDk : loamMid)
              : (k.isEven ? loamDark : loamMid));
      px.p(ox, oy, col);
    }
  }
}

// ── Yan ve arka görünümlerin kullandığı kapı (garden_side_nature_*.dart) ──

const fruitCrownBlobs = _fruitBlobs;
const fruitAutumnBlobs = _autumnClusters;
const paintFruitCrown = _paintFruitCrown;
const paintFruitAutumn = _paintAutumnClusters;
const paintFruitBlossoms = _paintBlossoms;
const paintFruitApples = _paintApples;
const paintFruitBranch = _drawCurvedBranch;
