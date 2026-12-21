import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_items.dart';
import 'garden_px.dart';
import 'garden_time.dart';

/// Bahçedeki insan yapımı dekoratif eşyalar: çit, güllü kemer, çardak,
/// salıncak, kuş evi, çeşme, posta kutusu, yön tabelası, fıçı, kasalar,
/// saman balyası, korkuluk, piknik örtüsü, alet kulübesi, saksı kasası,
/// arı kutusu ve odun yığını.
///
/// Hepsi üstten-soldan ışıklı, 3-4 tonlu gölgeli ve koyu kahve dış hatlıdır
/// (`0xFF2E2018`). Gölgeleme `t.soft`, yanan pencere ve ışıklar `px.lit` ile
/// çizilir.

/// Bu dosyanın çizdiği türler.
const Set<String> kBuiltKinds = {
  'picketFence',
  'gardenArch',
  'gazebo',
  'swing',
  'birdhouse',
  'fountain',
  'mailbox',
  'signpost',
  'barrel',
  'crates',
  'haystack',
  'scarecrow',
  'picnic',
  'toolShed',
  'planter',
  'apiary',
  'woodpile',
};

// ── Ortak palet (garden_extras.dart ve garden_props.dart ile uyumlu) ──

const _k = Color(0xFF2E2018);

// Sıcak ahşap
const _woodHi = Color(0xFFE2B07E);
const _woodLight = Color(0xFFD19A68);
const _wood = Color(0xFFB07A4C);
const _woodDark = Color(0xFF7A4A2E);
const _woodDeep = Color(0xFF5A3420);

// Koyu rustik ahşap / kabuk
const _barkLight = Color(0xFF8C5B38);
const _bark = Color(0xFF6B4226);
const _barkDark = Color(0xFF4D2D19);

// Boyalı sıcak krem-beyaz ahşap (kış karından ayrılır)
const _creamHi = Color(0xFFFFFCF2);
const _cream = Color(0xFFF3EBDC);
const _creamMid = Color(0xFFDCD0BC);
const _creamDark = Color(0xFFB8A994);
const _creamDeep = Color(0xFF8F806C);

// Taş (gündüz sıcak, kışın serin gri)
const _stoneHi = Color(0xFFDFD8C8);
const _stoneLight = Color(0xFFC8C0B0);
const _stone = Color(0xFFA59C8C);
const _stoneDark = Color(0xFF7D7567);
const _stoneDeep = Color(0xFF595247);

// Demir / metal
const _ironHi = Color(0xFF6E6C7E);
const _iron = Color(0xFF3E3C4A);
const _ironDark = Color(0xFF262430);

// Gül kırmızısı kır evi kiremidi (çardak çatısı)
const _tileHi = Color(0xFFE0707A);
const _tile = Color(0xFFC9505C);
const _tileDark = Color(0xFFA53D4A);
const _tileEdge = Color(0xFF7E2A36);

// Sedir kiremit (kulübe ve odunluk çatısı)
const _shingleHi = Color(0xFFC28254);
const _shingle = Color(0xFF9C5E3A);
const _shingleDark = Color(0xFF703E24);
const _shingleEdge = Color(0xFF502A18);

// Kar ve buz
const _white = Color(0xFFFFFFFF);
const _snow = Color(0xFFF2F7FD);
const _snowShadow = Color(0xFFC3D3EA);
const _snowDeep = Color(0xFF9EB3D0);
const _icicle = Color(0xFFDDEFFF);

// Su ve donmuş buz
const _waterHi = Color(0xFFD8F4FF);
const _waterLight = Color(0xFF84CCF0);
const _water = Color(0xFF4CA0D6);
const _waterDark = Color(0xFF2B6EA0);
const _waterDeep = Color(0xFF1D466E);
const _iceLight = Color(0xFFDDF2FF);
const _ice = Color(0xFFAAD4EC);
const _iceDark = Color(0xFF7CAACA);

// Yaprak, çam ve mevsim tonları
const _stem = Color(0xFF2E7A33);
const _leafHi = Color(0xFF94DC68);
const _leafLight = Color(0xFF7FD15E);
const _leaf = Color(0xFF58B14C);
const _leafDark = Color(0xFF3C8A36);
const _pineLight = Color(0xFF4CA864);
const _pine = Color(0xFF2F7D4A);
const _pineDark = Color(0xFF1F5A34);

const _autHi = Color(0xFFFFD662);
const _autLight = Color(0xFFF4AE36);
const _aut = Color(0xFFE07F28);
const _autDark = Color(0xFFBD531F);
const _autRed = Color(0xFFC43A22);

// Çiçek, kırmızı, altın, saman ve sıcak ışıklar
const _roseHi = Color(0xFFFFC8DC);
const _rose = Color(0xFFFF6E9C);
const _roseDark = Color(0xFFD03E6E);

const _redHi = Color(0xFFFF7A86);
const _red = Color(0xFFE23A4A);
const _redDark = Color(0xFFB02636);
const _redDeep = Color(0xFF7E1A28);

const _goldHi = Color(0xFFFFEC94);
const _gold = Color(0xFFFFD24A);
const _goldDark = Color(0xFFC98E26);

const _strawHi = Color(0xFFFFEC94);
const _strawLight = Color(0xFFF5D36C);
const _straw = Color(0xFFDDB04A);
const _strawDark = Color(0xFFB5822E);
const _strawDeep = Color(0xFF82581E);

const _rope = Color(0xFFD9BC84);
const _ropeDark = Color(0xFFA68652);

const _glowCore = Color(0xFFFFFBE0);
const _glowHi = Color(0xFFFFE9A8);
const _glow = Color(0xFFFFC867);

const _bulbs = [
  Color(0xFFFF4A5A),
  Color(0xFFFFD24A),
  Color(0xFF5ADB7A),
  Color(0xFF5AB8FF),
  Color(0xFFFF8AD8),
];

int _mod(int v, int n) => ((v % n) + n) % n;

/// [t.dark] ise parlayan, gündüz ise gölgelenen minik ampul noktası.
void _bulb(GPx px, int x, int y, Color col, GardenTime t) {
  if (t.dark) {
    px.lit(x, y, 1, 1, col);
  } else {
    px.p(x, y, col);
  }
}

/// [kind] türünün [variant] çizimi; tam [GardenKind.w]×[GardenKind.h] boyutunda,
/// ayak noktası [GardenKind.ax],[GardenKind.ay].
PixelCanvas paintBuiltDecor(String kind, int variant, GardenTime t,
    {int level = 1}) {
  final spec = kGardenKinds[kind];
  if (spec == null || !kBuiltKinds.contains(kind)) {
    throw ArgumentError('Bilinmeyen yapı türü: $kind');
  }
  final v = _mod(variant, spec.variants);
  final px = GPx.size(spec.w, spec.h, t.soft);
  switch (kind) {
    case 'picketFence':
      _paintPicketFence(px, v, t);
    case 'gardenArch':
      _paintGardenArch(px, t);
    case 'gazebo':
      _paintGazebo(px, t);
    case 'swing':
      _paintSwing(px, t);
    case 'birdhouse':
      _paintBirdhouse(px, v, t);
    case 'fountain':
      _paintFountain(px, t);
    case 'mailbox':
      _paintMailbox(px, t);
    case 'signpost':
      _paintSignpost(px, t);
    case 'barrel':
      _paintBarrel(px, v, t);
    case 'crates':
      _paintCrates(px, t);
    case 'haystack':
      _paintHaystack(px, t);
    case 'scarecrow':
      _paintScarecrow(px, t, level);
    case 'picnic':
      _paintPicnic(px, t);
    case 'toolShed':
      _paintToolShed(px, t);
    case 'planter':
      _paintPlanter(px, v, t);
    case 'apiary':
      _paintApiary(px, t);
    case 'woodpile':
      _paintWoodpile(px, t);
  }
  return px.c;
}

// ── 1. Çit (24×12, 2 varyant, kesintisiz yan yana döşenir) ──

void _paintPicketFence(GPx px, int v, GardenTime t) {
  if (v == 0) {
    // v0: Ferah beyaz çıtalı bahçe çiti.
    // İnce yatay kuşaklar (y = 5 ve y = 9) arada yeşil çimin nefes almasını sağlar.
    px.r(0, 5, 24, 1, _creamMid);
    px.r(0, 9, 24, 1, _creamDark);

    // 3 eşit aralıklı beyaz çıta (6px ritim: 5..6, 11..12, 17..18).
    for (final x in const [5, 11, 17]) {
      px.p(x, 2, _creamHi);
      px.p(x + 1, 2, _cream);
      px.r(x, 3, 1, 8, _creamHi);
      px.r(x + 1, 3, 1, 8, _cream);
      px.p(x + 1, 5, _creamMid);
      px.p(x + 1, 9, _creamDark);
      px.p(x + 1, 10, _creamDark);
    }

    // Sol yarım direk (0..1) ve sağ yarım direk (22..23) -> birleşince 4px direk.
    px.r(0, 1, 2, 1, _cream);
    px.p(1, 1, _creamMid);
    px.r(0, 2, 1, 9, _cream);
    px.r(1, 2, 1, 9, _creamDark);
    px.p(1, 10, _creamDeep);

    px.r(22, 1, 2, 1, _creamHi);
    px.r(22, 2, 1, 9, _creamHi);
    px.r(23, 2, 1, 9, _cream);
    px.p(22, 10, _creamMid);
    px.p(23, 10, _creamDark);

    // Kış: direk ve çıta başlarında derli toplu kar şapkaları (aralıklar ferah kalır).
    if (t.winter) {
      px.r(0, 1, 2, 1, _snow);
      px.r(22, 1, 2, 1, _white);
      for (final x in const [5, 11, 17]) {
        px.p(x, 2, _white);
        px.p(x + 1, 2, _snow);
      }
      px.p(2, 4, _snow);
      px.p(8, 4, _white);
      px.p(15, 4, _snow);
      px.p(21, 4, _snowShadow);
    }

    // Noel: üst kuşakta ince çam çelengi.
    if (t.christmas) {
      for (var x = 2; x <= 21; x++) {
        final sag = (x == 8 || x == 9 || x == 14 || x == 15) ? 1 : 0;
        px.p(x, 5 + sag, x.isEven ? _pine : _pineDark);
        if (x % 4 == 1) px.p(x, 4 + sag, _pineLight);
      }
    }

    px.outline(_k);

    if (t.christmas) {
      _bulb(px, 4, 5, _bulbs[0], t);
      _bulb(px, 8, 6, _bulbs[1], t);
      _bulb(px, 15, 6, _bulbs[3], t);
      _bulb(px, 19, 5, _bulbs[0], t);
    }
    return;
  }

  // v1: Rustik ahşap kütük çit (uçlarda yarım direk + ortada destek direği).
  for (final ry in const [4, 8]) {
    for (var x = 0; x < 24; x++) {
      final bend = (x >= 5 && x <= 7) || (x >= 16 && x <= 18) ? 1 : 0;
      px.p(x, ry + bend, (x % 4 == 0) ? _woodHi : _woodLight);
      px.p(x, ry + 1 + bend, (x % 3 == 2) ? _woodDark : _wood);
    }
  }

  // Orta destek direği (zemin teması x = 11..12).
  px.r(11, 2, 2, 9, _bark);
  px.r(11, 2, 1, 9, _wood);
  px.r(12, 2, 1, 9, _barkDark);
  px.p(11, 2, _woodHi);

  // Sol ve sağ yarım direkler (birleşince 4px kalın kütük direk).
  px.r(0, 1, 2, 10, _bark);
  px.r(1, 1, 1, 10, _barkDark);
  px.p(0, 1, _wood);

  px.r(22, 1, 2, 10, _wood);
  px.r(22, 1, 1, 10, _woodLight);
  px.p(22, 1, _woodHi);
  px.r(23, 2, 1, 9, _bark);

  // Ahşap çivi noktaları (tek piksel, dikiş yerinde çakışmaz).
  px.p(11, 4, _woodDeep);
  px.p(11, 8, _woodDeep);
  px.p(23, 4, _woodDeep);
  px.p(23, 8, _woodDeep);

  if (t.winter) {
    px.r(0, 1, 2, 1, _snow);
    px.r(22, 1, 2, 1, _white);
    px.r(11, 2, 2, 1, _white);
    px.r(3, 3, 7, 1, _white);
    px.r(14, 3, 7, 1, _snow);
    px.r(18, 3, 3, 1, _snowShadow);
  } else if (t.season == GardenSeason.autumn) {
    px.p(11, 2, _aut);
    px.p(12, 2, _autLight);
  } else if (t.season == GardenSeason.spring) {
    px.p(10, 9, _leaf);
    px.p(10, 8, _rose);
  }

  if (t.christmas) {
    // Üst sırık boyunca ince çam dalı.
    for (var x = 2; x <= 21; x++) {
      if (x == 11 || x == 12) continue;
      final bend = (x >= 5 && x <= 7) || (x >= 16 && x <= 18) ? 1 : 0;
      px.p(x, 4 + bend, x.isEven ? _pine : _pineDark);
    }
  }

  px.outline(_k);

  if (t.christmas) {
    _bulb(px, 5, 5, _bulbs[1], t);
    _bulb(px, 11, 3, _bulbs[0], t);
    _bulb(px, 18, 5, _bulbs[1], t);
  }
}

// ── 2. Güllü kemer (30×34) ──

void _paintGardenArch(GPx px, GardenTime t) {
  const cx = 15.0;
  const cy = 14.0;

  // İki yan ahşap kafes sütunu (x = 3..7 ve x = 22..26, y = 14..32).
  void drawPillar(int x0, bool leftSide) {
    px.r(x0, 14, 2, 18, _wood);
    px.r(x0, 14, 1, 18, leftSide ? _woodLight : _wood);
    px.r(x0 + 1, 14, 1, 18, _woodDark);

    px.r(x0 + 3, 14, 2, 18, _wood);
    px.r(x0 + 3, 14, 1, 18, _woodLight);
    px.r(x0 + 4, 14, 1, 18, leftSide ? _woodDark : _woodDeep);

    // Kafes ara çıtaları.
    for (var y = 16; y <= 29; y += 4) {
      px.p(x0 + 2, y, _woodLight);
      px.p(x0 + 2, y + 1, _woodDark);
    }

    // Geniş taban kaidesi (y = 31..32, dış hat y = 33).
    px.r(x0 - 1, 31, 7, 2, _woodDark);
    px.r(x0 - 1, 31, 6, 1, leftSide ? _woodLight : _wood);
    px.r(x0 + 4, 31, 2, 2, _woodDeep);
  }

  drawPillar(3, true);
  drawPillar(22, false);

  // Yarım daire ahşap kemer tacı (y = 2..14).
  for (var y = 2; y <= 14; y++) {
    for (var x = 3; x <= 26; x++) {
      final dx = x + 0.5 - cx;
      final dy = y + 0.5 - cy;
      final r = sqrt(dx * dx + dy * dy);
      if (r >= 8.0 && r <= 12.2) {
        final isInner = r < 9.0;
        final isOuter = r > 11.2;
        final angle = atan2(dy, dx);
        final spoke = ((angle + pi) * 4.5).floor().isEven;
        Color col;
        if (isInner) {
          col = dx < 0 ? _woodDark : _woodDeep;
        } else if (isOuter) {
          col = dx < 2 ? _woodLight : _wood;
        } else if (r >= 9.6 && r <= 10.6 && spoke) {
          col = _woodDeep;
        } else {
          col = dx < 0 ? _wood : _woodDark;
        }
        px.p(x, y, col);
      }
    }
  }

  if (t.winter) {
    // Çıplak kıvrımlı sarmaşık dalları (kemer içine hafifçe uzanan filizlerle).
    px.line(3, 27, 7, 23, _barkDark);
    px.line(7, 23, 4, 18, _bark);
    px.line(4, 18, 8, 12, _barkDark);
    px.p(8, 22, _barkDark);
    px.p(8, 15, _bark);
    px.line(26, 27, 22, 23, _barkDark);
    px.line(22, 23, 25, 17, _bark);
    px.line(25, 17, 21, 11, _barkDark);
    px.p(21, 21, _barkDark);
    px.p(21, 14, _bark);

    // Kemer tepesinde organik kar şapkası.
    for (var x = 4; x <= 25; x++) {
      final dx = (x + 0.5 - cx) / 12.2;
      if (dx.abs() >= 1.0) continue;
      final topY = (cy - sqrt(1 - dx * dx) * 12.3).round();
      px.p(x, topY, x < 17 ? _white : _snow);
      px.p(x, topY + 1, x < 18 ? _snow : _snowShadow);
      if (x >= 8 && x <= 21 && (x % 3 != 0)) {
        px.p(x, topY + 2, x < 16 ? _snow : _snowShadow);
      }
    }
    px.r(2, 30, 4, 1, _white);
    px.r(24, 30, 4, 1, _snow);

    if (t.christmas) {
      // Çam çelengi ve tepede kırmızı fiyonk.
      for (var x = 6; x <= 23; x++) {
        final dx = (x + 0.5 - cx) / 10.2;
        if (dx.abs() >= 1.0) continue;
        final ay = (cy - sqrt(1 - dx * dx) * 9.8).round();
        px.p(x, ay, x.isEven ? _pine : _pineDark);
        if (x % 3 == 0) px.p(x, ay - 1, _pineLight);
      }
      px.r(13, 4, 2, 2, _red);
      px.p(13, 4, _redHi);
      px.r(16, 4, 2, 2, _red);
      px.p(17, 5, _redDark);
      px.r(15, 4, 1, 2, _redHi);
      px.p(14, 6, _red);
      px.p(16, 6, _red);
    }
  } else {
    final isAutumn = t.season == GardenSeason.autumn;
    final summer = t.season == GardenSeason.summer;
    final lfHi = isAutumn ? _autHi : (summer ? _leafLight : _leafHi);
    final lfMd = isAutumn ? _aut : (summer ? const Color(0xFF459A3E) : _leaf);
    final lfDk =
        isAutumn ? _autDark : (summer ? const Color(0xFF2D6E2A) : _leafDark);

    // Kemere sarılan yaprak öbekleri (dipten köklü, yazın daha dolgun).
    final clusters = [
      (5.0, 29.0, 2.2, 1.8),
      (5.0, 24.5, 2.6, 2.2),
      (5.5, 19.0, 2.9, 2.4),
      (6.2, 13.0, 3.1, 2.6),
      (9.0, 7.5, 3.3, 2.5),
      (15.0, 4.5, 4.4, 2.6),
      (21.0, 7.5, 3.3, 2.5),
      (23.8, 13.0, 3.1, 2.6),
      (24.5, 19.0, 2.9, 2.4),
      (25.0, 24.5, 2.5, 2.1),
      (25.0, 29.0, 2.2, 1.8),
      if (summer) (12.0, 6.2, 2.2, 1.8),
      if (summer) (18.0, 6.2, 2.2, 1.8),
    ];
    for (final (x, y, rx, ry) in clusters) {
      px.ellipse(x + 0.4, y + 0.5, rx, ry, lfDk);
      px.ellipse(x, y, rx * 0.85, ry * 0.82, lfMd);
      if (y < 22) {
        px.ellipse(x - 0.8, y - 0.8, rx * 0.48, ry * 0.45, lfHi);
      }
    }

    if (isAutumn) {
      for (final (rx, ry) in const [
        (6, 13),
        (10, 7),
        (15, 4),
        (20, 8),
        (24, 14),
        (5, 20),
      ]) {
        px.r(rx, ry, 2, 1, _autRed);
      }
      px.r(3, 32, 2, 1, _aut);
      px.p(25, 32, _autRed);
    } else {
      // İlkbahar: uçuk pastel pembe + beyaz tomurcuk; Yaz: canlı gül pembesi.
      final rMain = summer ? _rose : const Color(0xFFFF96BC);
      final rHi = summer ? _roseHi : const Color(0xFFFFE6F0);
      final rDk = summer ? _roseDark : const Color(0xFFD85E8A);
      const roses = [
        (5, 24),
        (4, 18),
        (6, 12),
        (9, 7),
        (13, 4),
        (17, 4),
        (21, 7),
        (24, 12),
        (25, 18),
        (24, 24),
      ];
      for (var i = 0; i < roses.length; i++) {
        final (rx, ry) = roses[i];
        px.p(rx, ry, rHi);
        px.p(rx + 1, ry, rMain);
        px.p(rx, ry + 1, rMain);
        px.p(rx + 1, ry + 1, rDk);
        if (!summer && i % 3 == 1) {
          px.p(rx, ry, _white);
        } else if (summer && i % 3 == 0) {
          px.p(rx, ry, _redHi);
          px.p(rx + 1, ry + 1, _red);
        }
      }
    }
  }

  px.outline(_k);

  if (t.winter) {
    // Dış hattan sonra ince buz sarkıtları ve sütuna bağlı çıplak dal uçları.
    px.p(8, 17, _barkDark);
    px.p(9, 16, _bark);
    px.p(21, 16, _barkDark);
    px.p(20, 15, _bark);
    for (final (ix, iy, len) in const [
      (9, 9, 2),
      (15, 6, 2),
      (20, 9, 1),
    ]) {
      px.r(ix, iy, 1, len, _icicle);
    }
    if (t.christmas) {
      if (t.dark) {
        px.c.glow(15.0, 9.0, 11.0, 7.0, const Color(0xFFFFCF7A), 0.28,
            steps: 2);
      }
      const lights = [
        (5, 21, 1),
        (6, 15, 0),
        (7, 10, 1),
        (10, 7, 2),
        (15, 6, 1),
        (20, 7, 3),
        (23, 10, 0),
        (24, 15, 1),
        (24, 21, 0),
      ];
      for (final (lx, ly, ci) in lights) {
        _bulb(px, lx, ly, _bulbs[ci], t);
      }
    }
  }
}

// ── 3. Çardak / Gazebo (46×42) ──

void _paintGazebo(GPx px, GardenTime t) {
  const cx = 23.0;

  // 1. Arka iç direkler ve arka korkuluk (sekizgen derinlik).
  px.r(13, 18, 2, 16, _creamDeep);
  px.r(31, 18, 2, 16, _creamDeep);
  px.r(14, 28, 18, 1, _creamDark);
  px.r(14, 33, 18, 1, _creamDeep);
  for (var x = 16; x <= 29; x += 3) {
    px.r(x, 29, 1, 4, _creamDeep);
  }
  px.r(8, 34, 30, 2, _creamMid);
  px.r(18, 34, 10, 1, _creamDark);

  // 2. Sekizgen yükseltilmiş platform ve giriş basamakları (y = 34..40).
  px.r(6, 34, 34, 1, _creamMid);
  px.r(4, 35, 38, 1, _cream);
  px.r(4, 35, 14, 1, _creamHi);
  px.r(4, 36, 38, 4, _creamMid);
  px.r(4, 36, 12, 4, _cream);
  px.r(30, 36, 12, 4, _creamDark);
  px.r(4, 39, 3, 1, _creamDeep);
  px.r(39, 39, 3, 1, _creamDeep);
  // Alt taş temel.
  px.r(5, 39, 36, 2, _stone);
  px.r(5, 39, 12, 2, _stoneLight);
  px.r(30, 39, 11, 2, _stoneDark);
  px.r(7, 40, 32, 1, _stoneDark);
  // Ön giriş basamakları (net basamak derinliğiyle).
  px.r(18, 36, 10, 2, _creamHi);
  px.r(18, 37, 10, 1, _creamDark);
  px.r(17, 38, 12, 2, _cream);
  px.r(17, 38, 12, 1, _creamHi);
  px.r(17, 39, 12, 1, _creamDeep);
  px.r(16, 40, 14, 1, _stoneLight);
  px.r(24, 40, 6, 1, _stoneDark);

  // 3. Ön ve yan beyaz korkuluklar.
  void drawRailing(int x0, int x1, bool lit) {
    final top = lit ? _creamHi : _cream;
    final mid = lit ? _cream : _creamMid;
    final dk = lit ? _creamMid : _creamDark;
    px.r(x0, 27, x1 - x0 + 1, 2, top);
    px.r(x0, 28, x1 - x0 + 1, 1, dk);
    px.r(x0, 34, x1 - x0 + 1, 1, dk);
    for (var x = x0 + 1; x < x1; x += 2) {
      px.r(x, 29, 1, 5, mid);
      px.p(x, 33, dk);
    }
  }

  drawRailing(6, 15, true);
  drawRailing(30, 39, false);

  // 4. Dört ön/yan beyaz sütun (sekizgen dizilim).
  void drawColumn(int x, int w, bool lit) {
    px.r(x, 18, w, 18, lit ? _cream : _creamMid);
    px.r(x, 18, 1, 18, lit ? _creamHi : _cream);
    px.r(x + w - 1, 18, 1, 18, lit ? _creamDark : _creamDeep);
    px.r(x - 1, 18, w + 2, 1, lit ? _creamHi : _cream);
    px.r(x, 35, w, 1, _creamDark);
  }

  drawColumn(5, 2, true);
  drawColumn(15, 3, true);
  drawColumn(28, 3, false);
  drawColumn(39, 2, false);

  // Sütun üstü zarif saçak payandaları.
  for (final (x0, x1) in const [(7, 14), (18, 27), (31, 38)]) {
    px.r(x0, 18, x1 - x0 + 1, 1, _creamDark);
    px.p(x0, 19, _creamMid);
    px.p(x1, 19, _creamDark);
  }

  // 5. Sekizgen kiremitli çatı (y = 4..17, sol / orta / sağ yüzeyler).
  for (var y = 4; y <= 17; y++) {
    final f = (y - 4) / 13.0;
    final half = 1.5 + f * 20.5;
    final x0 = (cx - half).round();
    final x1 = (cx + half).round();
    final ridgeL = cx - half * 0.36;
    final ridgeR = cx + half * 0.36;
    final course = (17 - y) ~/ 2;
    final lower = (17 - y).isEven;

    for (var x = x0; x <= x1; x++) {
      final onLeftFacet = x < ridgeL;
      final onRightFacet = x > ridgeR;
      final onRidge = (x - ridgeL).abs() < 0.7 || (x - ridgeR).abs() < 0.7;

      Color col;
      if (x == x0 || x == x1 || y == 17) {
        col = _tileEdge;
      } else if (onRidge) {
        col = x < cx ? _tileHi : _tileEdge;
      } else if (onLeftFacet) {
        col = lower ? _tile : _tileHi;
        if (!lower && (x + course) % 4 == 0) col = _tile;
      } else if (onRightFacet) {
        col = lower ? _tileEdge : _tileDark;
        if (!lower && (x + course) % 4 == 0) col = _tileEdge;
      } else {
        col = lower ? _tileDark : _tile;
        if (!lower && (x + course * 2) % 4 == 0) col = _tileDark;
        if (!lower && x < cx - 1 && (x + course) % 5 == 0) col = _tileHi;
      }

      // Kış: sekizgen sırt çizgileri kar altında da belli olur.
      if (t.winter && y <= 14 + (x ~/ 4) % 2) {
        if (onRidge) {
          col = x < cx ? _white : _snowDeep;
        } else if (onRightFacet) {
          col = y <= 8 ? _snowShadow : _snowDeep;
        } else if (onLeftFacet) {
          col = y <= 10 ? _white : _snow;
        } else {
          col = y <= 7 ? _white : (x > cx + 2 ? _snowShadow : _snow);
        }
      }
      px.p(x, y, col);
    }
  }

  // Beyaz saçak kornişi.
  px.r(3, 17, 40, 1, _cream);
  px.r(3, 17, 16, 1, _creamHi);
  px.r(31, 17, 12, 1, _creamDark);

  // Tepe feneri / altın uçlu alem (y = 1..4).
  px.p(22, 1, _goldHi);
  px.p(23, 1, _gold);
  px.r(21, 2, 4, 2, _cream);
  px.r(21, 2, 2, 2, _creamHi);
  px.r(24, 2, 1, 2, _creamDark);
  px.r(20, 4, 6, 1, t.winter ? _white : _tileEdge);

  // Mevsimsel detaylar.
  if (t.winter) {
    px.r(7, 27, 8, 1, _white);
    px.r(31, 27, 8, 1, _snow);
    px.r(18, 36, 6, 1, _white);
    px.r(24, 36, 4, 1, _snowShadow);
  } else if (t.season == GardenSeason.spring) {
    // Ön sütun başlarında ufak çiçek askıları.
    for (final (fx, fy) in const [(14, 22), (31, 22)]) {
      px.r(fx, fy, 1, 2, _leaf);
      px.p(fx, fy - 1, _rose);
      px.p(fx + (fx < 20 ? -1 : 1), fy, _roseHi);
    }
  } else if (t.season == GardenSeason.summer) {
    px.r(7, 26, 4, 1, _leaf);
    px.p(8, 25, _rose);
    px.p(10, 26, _roseHi);
    px.r(35, 26, 4, 1, _leafDark);
    px.p(37, 25, _rose);
  } else if (t.season == GardenSeason.autumn) {
    px.r(19, 36, 2, 1, _aut);
    px.p(25, 38, _autRed);
    px.p(11, 27, _autLight);
  }

  // Noel: saçak boyunca çam çelengi ve ortada kırmızı fiyonk.
  if (t.christmas) {
    for (var x = 5; x <= 40; x++) {
      final sag = ((x - 5) % 10 >= 3 && (x - 5) % 10 <= 6) ? 1 : 0;
      px.p(x, 18 + sag, x.isEven ? _pine : _pineDark);
      if (x % 4 == 0) px.p(x, 17 + sag, _pineLight);
    }
    px.r(21, 18, 2, 2, _red);
    px.p(21, 18, _redHi);
    px.r(24, 18, 2, 2, _red);
    px.p(25, 19, _redDark);
    px.r(23, 18, 1, 2, _redHi);
  }

  px.outline(_k);

  // Dış hattan SONRA ince zarif ışık teli (kalın kara kütleye dönüşmez!).
  const stringSpans = [(7, 14), (18, 27), (31, 38)];
  for (final (x0, x1) in stringSpans) {
    final len = x1 - x0;
    for (var x = x0; x <= x1; x++) {
      final f = (x - x0) / len;
      final sy = 19 + (sin(pi * f) * 2.1).round();
      px.p(x, sy, _iron);
    }
  }

  // Kışın saçaktan sarkan ince buz sarkıtları.
  if (t.winter) {
    for (final (ix, len) in const [
      (4, 2),
      (11, 1),
      (22, 2),
      (34, 1),
      (41, 2)
    ]) {
      px.r(ix, 18, 1, len, _icicle);
    }
  }

  // Gece ve Noel: tam simetrik sıcak ışık dizisi (`px.lit` + iç mekan sıcak ışık havuzu).
  const bulbPts = [
    (9, 21),
    (11, 22),
    (13, 21),
    (19, 21),
    (21, 22),
    (24, 22),
    (26, 21),
    (32, 21),
    (34, 22),
    (36, 21),
  ];

  if (t.dark) {
    px.c.glow(23.0, 26.0, 18.0, 12.0, const Color(0xFFFFCF7A), 0.46, steps: 3);
  }

  for (var i = 0; i < bulbPts.length; i++) {
    final (bx, by) = bulbPts[i];
    final col = t.christmas
        ? _bulbs[i % _bulbs.length]
        : (t.dark ? (i.isEven ? _glowCore : _glowHi) : _goldHi);
    if (t.dark || t.christmas) {
      px.lit(bx, by, 1, 1, col);
      if (t.dark && (i == 1 || i == 4 || i == 5 || i == 8)) {
        px.lit(bx, by + 1, 1, 1, _glow);
      }
    } else {
      px.p(bx, by, col);
    }
  }
}

// ── 4. Salıncak (30×30) ──

void _paintSwing(GPx px, GardenTime t) {
  // Arka A-ayaklar (koyu ahşap, hafif yukarıda biter -> 3/4 derinlik).
  for (var y = 5; y <= 26; y++) {
    final f = (y - 5) / 21.0;
    final lx = (6.0 + f * 2.6).round();
    final rx = (23.0 - f * 2.6).round();
    px.r(lx, y, 2, 1, _woodDark);
    px.p(lx + 1, y, _woodDeep);
    px.r(rx, y, 2, 1, _woodDark);
    px.p(rx + 1, y, _woodDeep);
  }

  // Ön A-ayaklar (zemin y = 28 -> dış hat y = 29).
  for (var y = 5; y <= 28; y++) {
    final f = (y - 5) / 23.0;
    final lx = (6.0 - f * 3.0).round();
    final rx = (23.0 + f * 3.0).round();
    px.r(lx, y, 2, 1, _wood);
    px.p(lx, y, _woodLight);
    px.p(lx + 1, y, _woodDark);

    px.r(rx, y, 2, 1, _wood);
    px.p(rx, y, _woodLight);
    px.p(rx + 1, y, _woodDark);
  }

  // Yan A-çerçeve yatay destek çubukları.
  px.r(4, 16, 5, 2, _woodDark);
  px.r(4, 16, 5, 1, _wood);
  px.r(21, 16, 5, 2, _woodDark);
  px.r(21, 16, 5, 1, _wood);

  // Üst yatay kiriş (x = 3..26, y = 3..5).
  px.r(3, 3, 24, 3, _wood);
  px.r(3, 3, 24, 1, _woodLight);
  px.r(3, 5, 24, 1, _woodDark);
  px.p(3, 3, _woodHi);
  px.p(26, 4, _woodDeep);
  px.p(26, 5, _woodDeep);
  px.r(6, 3, 2, 3, _iron);
  px.p(6, 3, _ironHi);
  px.r(22, 3, 2, 3, _iron);
  px.p(22, 3, _ironHi);
  px.p(11, 5, _ironHi);
  px.p(18, 5, _ironHi);

  // Ahşap salıncak oturağı (y = 21..23, kedi rahatça oturabilir).
  px.r(10, 21, 10, 3, _wood);
  px.r(10, 21, 10, 1, _woodHi);
  px.r(10, 22, 10, 1, _woodLight);
  px.r(10, 23, 10, 1, _woodDark);
  px.r(19, 21, 1, 3, _woodDeep);

  // Mevsimsel detaylar.
  if (t.winter) {
    px.r(4, 2, 11, 1, _white);
    px.r(17, 2, 9, 1, _snow);
    px.r(3, 3, 24, 1, _snow);
    px.r(18, 3, 9, 1, _snowShadow);
    px.r(4, 15, 3, 1, _snow);
    px.r(23, 15, 3, 1, _snowShadow);
    px.r(11, 20, 8, 1, _white);
    px.r(10, 21, 10, 1, _snow);
    px.r(16, 21, 4, 1, _snowShadow);
  } else if (t.season == GardenSeason.spring) {
    px.p(5, 9, _leaf);
    px.p(6, 8, _leafLight);
    px.p(5, 8, _rose);
    px.p(4, 12, _leafDark);
  } else if (t.season == GardenSeason.autumn) {
    px.r(13, 20, 2, 1, _aut);
    px.p(16, 21, _autRed);
    px.p(20, 2, _autLight);
  }

  if (t.christmas) {
    for (var x = 8; x <= 21; x++) {
      px.p(x, 4, x.isEven ? _pine : _pineDark);
      if (x % 3 == 0) px.p(x, 3, _pineLight);
    }
    px.r(14, 4, 2, 2, _red);
    px.p(14, 4, _redHi);
  }

  px.outline(_k);

  // İnce zarif halatlar dış hattan SONRA çizilir (her zeminde net okunur).
  for (var y = 6; y <= 20; y++) {
    final c = y.isEven ? _strawHi : _rope;
    px.p(11, y, c);
    px.p(18, y, c);
  }
  // Halatların kiriş ve oturak bağ düğümleri.
  px.p(11, 6, _woodDeep);
  px.p(18, 6, _woodDeep);
  px.p(11, 21, _rope);
  px.p(18, 21, _rope);
  px.p(11, 23, _ropeDark);
  px.p(18, 23, _ropeDark);

  if (t.christmas) {
    if (t.dark) {
      px.c.glow(15.0, 5.0, 11.0, 4.0, const Color(0xFFFFCF7A), 0.28, steps: 2);
    }
    _bulb(px, 8, 4, _bulbs[0], t);
    _bulb(px, 11, 4, _bulbs[1], t);
    _bulb(px, 15, 4, _bulbs[2], t);
    _bulb(px, 19, 4, _bulbs[1], t);
    _bulb(px, 22, 4, _bulbs[0], t);
  }
}

// ── 5. Kuş evi (10×26, 2 renk varyantı) ──

void _paintBirdhouse(GPx px, int v, GardenTime t) {
  // Ahşap direk (x = 4..5, y = 12..24, dış hat y = 25).
  px.r(4, 12, 2, 13, _wood);
  px.r(4, 12, 1, 13, _woodLight);
  px.r(5, 12, 1, 13, _woodDark);
  // Basamaklı taban kaidesi ve üst destek konsolu.
  px.r(3, 22, 4, 3, _woodDark);
  px.r(3, 22, 2, 3, _wood);
  px.p(3, 22, _woodLight);
  px.r(2, 24, 6, 1, _woodDeep);
  px.r(2, 24, 3, 1, _woodDark);
  px.r(3, 12, 4, 1, _woodDark);
  px.p(3, 12, _woodLight);

  // Varyant renkleri: v0 gök mavisi + gül çatı, v1 sıcak sarı + kır yeşili çatı.
  final (wallHi, wall, wallDk, roofHi, roof, roofDk) = v == 0
      ? (
          const Color(0xFFA2D8F0),
          const Color(0xFF72B4D4),
          const Color(0xFF4B84A4),
          _tileHi,
          _tile,
          _tileDark,
        )
      : (
          const Color(0xFFFFE694),
          const Color(0xFFF2C85B),
          const Color(0xFFC49432),
          const Color(0xFF68B67A),
          const Color(0xFF48945A),
          const Color(0xFF2E6A3E),
        );

  // Kuş evi gövdesi (biraz daha dolgun: x = 2..7, y = 5..11).
  px.r(2, 5, 6, 7, wall);
  px.r(2, 5, 2, 7, wallHi);
  px.r(7, 5, 1, 7, wallDk);
  // Alt krem taban pervazı.
  px.r(2, 11, 6, 1, _cream);
  px.r(2, 11, 3, 1, _creamHi);
  px.r(6, 11, 2, 1, _creamDark);

  // Yuvarlak giriş deliği ve altındaki belirgin ahşap tünek.
  px.r(4, 6, 2, 2, const Color(0xFF24130A));
  px.p(3, 7, wallDk);
  px.r(4, 9, 3, 1, _woodHi);
  px.p(6, 9, _woodDark);

  // Üçgen çıkmalı çatı (y = 1..5).
  px.r(4, 1, 2, 1, roofHi);
  px.r(3, 2, 4, 1, roof);
  px.r(3, 2, 2, 1, roofHi);
  px.r(2, 3, 6, 1, roof);
  px.r(2, 3, 2, 1, roofHi);
  px.r(6, 3, 2, 1, roofDk);
  px.r(1, 4, 8, 1, roof);
  px.r(1, 4, 3, 1, roofHi);
  px.r(6, 4, 3, 1, roofDk);
  px.r(1, 5, 1, 1, roofHi);
  px.r(8, 5, 1, 1, roofDk);

  if (t.winter) {
    px.r(4, 1, 2, 1, _white);
    px.r(3, 2, 4, 1, _white);
    px.r(2, 3, 4, 1, _snow);
    px.r(6, 3, 2, 1, _snowShadow);
    px.r(1, 4, 3, 1, _snow);
    px.r(7, 4, 2, 1, _snowShadow);
    px.r(2, 23, 3, 1, _snow);
  } else if (t.season == GardenSeason.spring) {
    px.p(3, 22, _leaf);
    px.p(2, 23, _rose);
    px.p(6, 22, _leafDark);
  } else if (t.season == GardenSeason.summer) {
    px.p(3, 22, _leaf);
    px.p(6, 22, _leafLight);
    px.p(7, 23, _gold);
  } else if (t.season == GardenSeason.autumn) {
    px.p(6, 2, _aut);
    px.p(7, 3, _autLight);
  }

  if (t.christmas) {
    px.r(3, 5, 4, 1, _pine);
    px.p(4, 5, _red);
    px.p(5, 5, _redHi);
  }

  px.outline(_k);

  if (t.christmas && t.dark) {
    px.lit(4, 4, 1, 1, _glowHi);
    px.lit(6, 4, 1, 1, _bulbs[0]);
  }
}

// ── 6. Taş çeşme (30×22) ──

void _paintFountain(GPx px, GardenTime t) {
  const cx = 15.0;
  final stHi = t.winter ? const Color(0xFFAAB4C4) : _stoneHi;
  final stLt = t.winter ? const Color(0xFF909AAE) : _stoneLight;
  final stMd = t.winter ? const Color(0xFF747E92) : _stone;
  final stDk = t.winter ? const Color(0xFF586274) : _stoneDark;
  final stDp = t.winter ? const Color(0xFF3E4656) : _stoneDeep;

  // 1. Geniş yuvarlak taş havuz gövdesi (y = 11..20, dış hat y = 21).
  px.ellipse(cx, 19.0, 12.2, 2.2, stDk);
  px.r(3, 14, 24, 6, stMd);
  px.r(3, 14, 8, 6, stLt);
  px.r(3, 14, 3, 5, stHi);
  px.r(19, 14, 8, 6, stDk);
  px.r(24, 15, 3, 5, stDp);
  px.r(4, 19, 22, 2, stDk);
  px.r(4, 19, 8, 1, stLt);
  px.r(6, 20, 18, 1, stDp);
  // Taş derz çizgileri.
  px.r(3, 16, 24, 1, stDp);
  for (final jx in const [7, 13, 19, 23]) {
    px.r(jx, 14, 1, 2, stDp);
  }
  for (final jx in const [5, 10, 16, 22]) {
    px.r(jx, 17, 1, 2, stDp);
  }

  // Havuz üst taş kenar halkası.
  px.ellipse(cx, 13.0, 13.0, 3.0, stDk);
  px.ellipse(cx - 0.4, 12.5, 12.6, 2.6, stLt);
  px.ellipse(cx - 2.0, 11.8, 7.0, 1.3, stHi);

  // 2. Havuz içi su (kışın donmuş buz).
  if (t.winter) {
    px.ellipse(cx, 12.8, 10.4, 1.9, _ice);
    px.ellipse(cx - 1.2, 12.5, 7.4, 1.3, _iceLight);
    px.line(8, 12, 11, 13, _white);
    px.line(18, 12, 21, 13, _white);
    px.r(12, 13, 6, 1, _iceDark);
  } else {
    px.ellipse(cx, 12.8, 10.4, 1.9, _waterDeep);
    px.ellipse(cx, 13.0, 9.8, 1.5, _water);
    px.ellipse(cx - 1.5, 12.8, 6.8, 1.0, _waterLight);
    px.r(8, 13, 3, 1, _waterHi);
    px.r(19, 13, 3, 1, _waterHi);
    px.r(12, 14, 6, 1, _waterLight);
    if (t.season == GardenSeason.spring) {
      px.p(9, 12, _roseHi);
      px.p(20, 13, _rose);
    } else if (t.season == GardenSeason.autumn) {
      px.r(8, 12, 2, 1, _aut);
      px.p(21, 13, _autRed);
    }
  }

  // 3. Orta sütun, üst taş çanak ve fıskiye başlığı (y = 3..13).
  px.r(13, 8, 4, 6, stMd);
  px.r(13, 8, 1, 6, stHi);
  px.r(16, 8, 1, 6, stDp);
  px.r(10, 8, 10, 1, stDp);
  px.r(9, 7, 12, 1, stMd);
  px.r(9, 7, 4, 1, stLt);
  px.r(17, 7, 4, 1, stDk);
  px.r(9, 6, 12, 1, stHi);
  px.r(16, 6, 5, 1, stMd);
  px.r(11, 6, 8, 1, t.winter ? _iceLight : _waterLight);
  px.r(14, 3, 2, 4, stLt);
  px.p(14, 3, stHi);
  px.p(15, 4, stDk);

  if (t.winter) {
    // Havuz kenarı ve çanak üstünde kar; fıskiye tepesinde donmuş buz ucu.
    px.r(3, 11, 5, 1, _white);
    px.r(3, 12, 3, 1, _snow);
    px.r(22, 11, 5, 1, _snow);
    px.r(24, 12, 3, 1, _snowShadow);
    px.p(14, 1, _white);
    px.r(14, 2, 2, 1, _iceLight);
    px.r(9, 5, 4, 1, _white);
    px.r(17, 5, 4, 1, _snow);
  }

  if (t.christmas) {
    for (var x = 6; x <= 23; x++) {
      final sag = (x >= 11 && x <= 18) ? 1 : 0;
      px.p(x, 15 + sag, x.isEven ? _pine : _pineDark);
    }
    px.r(14, 16, 2, 2, _red);
    px.p(14, 16, _redHi);
  }

  // Yalnız katı taş yapı dış hat alır; akan su parıltısı dış hattan SONRA!
  px.outline(_k);

  if (t.winter) {
    // Donmuş saydam buz sarkıtları (ağır kahverengi çerçeve olmadan).
    px.r(10, 8, 1, 4, _icicle);
    px.p(10, 11, _ice);
    px.r(12, 8, 1, 2, _iceLight);
    px.r(17, 8, 1, 3, _icicle);
    px.r(19, 8, 1, 4, _iceLight);
    px.p(19, 11, _iceDark);
  } else {
    // Parlak, ferah fışkıran su kemerleri (dış hatsız, parlak mavi-beyaz).
    px.r(14, 1, 2, 2, _white);
    px.p(13, 1, _waterHi);
    px.p(16, 1, _waterLight);
    px.p(12, 2, _waterHi);
    px.p(17, 2, _waterLight);
    px.p(11, 3, _waterLight);
    px.p(12, 3, _waterHi);
    px.p(17, 3, _waterLight);
    px.p(18, 3, _water);
    px.p(11, 4, _water);
    px.p(18, 4, _water);
    px.p(11, 5, _waterHi);
    px.p(18, 5, _waterLight);
    px.p(10, 6, _white);
    px.p(19, 6, _waterHi);
    // Üst çanaktan taşan iki berrak şelale.
    px.r(9, 7, 1, 6, _waterLight);
    px.p(9, 7, _white);
    px.p(9, 9, _waterHi);
    px.p(9, 11, _water);
    px.p(10, 12, _waterHi);
    px.r(20, 7, 1, 6, _water);
    px.p(20, 7, _waterHi);
    px.p(20, 10, _waterLight);
    px.p(19, 12, _waterHi);
    // Havuzda bembeyaz köpük parıltıları.
    px.r(8, 13, 3, 1, _white);
    px.r(19, 13, 3, 1, _waterHi);
  }

  if (t.christmas) {
    _bulb(px, 8, 15, _bulbs[1], t);
    _bulb(px, 15, 16, _bulbs[0], t);
    _bulb(px, 21, 15, _bulbs[1], t);
  }
}

// ── 7. Posta kutusu (9×16) ──

void _paintMailbox(GPx px, GardenTime t) {
  // Ahşap direk (x = 4..5, y = 9..14, dış hat y = 15).
  px.r(4, 9, 2, 6, _wood);
  px.r(4, 9, 1, 6, _woodLight);
  px.r(5, 9, 1, 6, _woodDark);
  px.r(3, 14, 4, 1, _woodDark);
  px.p(3, 14, _wood);
  px.r(2, 9, 6, 1, _woodDark);
  px.r(2, 9, 3, 1, _woodLight);

  // Kırmızı silindirik posta kutusu (y = 4..8, net 3/4 derinlik).
  px.r(2, 4, 5, 1, _redHi);
  px.r(1, 5, 7, 4, _red);
  px.r(1, 5, 6, 1, _redHi);
  px.r(1, 8, 7, 1, _redDark);
  px.r(7, 5, 1, 4, _redDeep);
  // Sol ön kapak (koyu çerçeve + beyaz mektup ucu).
  px.r(1, 5, 2, 4, _redDeep);
  px.r(1, 5, 2, 1, _redDark);
  px.p(1, 6, _white); // kutudan taşan minik mektup
  px.p(2, 6, _creamMid);
  px.p(2, 7, _ironHi); // kulp

  // Yukarı kalkık belirgin bayrak (gümüş kol + parlak altın bayrak ucu).
  px.r(5, 1, 1, 5, _ironHi);
  px.p(5, 1, _white);
  px.p(5, 6, _iron); // yan menteşe perçini
  px.r(6, 1, 2, 2, _gold);
  px.p(6, 1, _goldHi);
  px.p(7, 2, _goldDark);

  if (t.winter) {
    px.r(2, 3, 3, 1, _white);
    px.r(1, 4, 4, 1, _snow);
    px.p(4, 4, _snowShadow);
  }
  if (t.christmas) {
    px.r(3, 10, 3, 2, _pine);
    px.p(4, 10, _red);
    px.p(5, 11, _redHi);
  }

  px.outline(_k);
}

// ── 8. Yön tabelası (18×24) ──

void _paintSignpost(GPx px, GardenTime t) {
  // Ahşap direk (x = 8..9, y = 2..22, dış hat y = 23).
  px.r(8, 2, 2, 21, _bark);
  px.r(8, 2, 1, 21, _barkLight);
  px.r(9, 2, 1, 21, _barkDark);
  px.p(8, 2, _woodLight);
  px.r(7, 21, 4, 2, _stone);
  px.r(7, 21, 2, 1, _stoneLight);
  px.r(9, 22, 2, 1, _stoneDark);

  // 1. Üst ok -> SAĞA (açık bal ahşabı, x = 6..16, y = 3..5).
  px.r(6, 3, 9, 3, _woodLight);
  px.r(6, 3, 9, 1, _woodHi);
  px.r(6, 5, 9, 1, _wood);
  px.p(15, 4, _woodLight);
  px.p(16, 4, _wood);
  px.r(7, 4, 2, 1, _woodDeep);
  px.r(10, 4, 3, 1, _woodDeep);

  // 2. Orta ok -> SOLA (sıcak meşe, x = 1..12, y = 8..10 — arada 2px direk görünür!).
  px.r(3, 8, 10, 3, _wood);
  px.r(3, 8, 10, 1, _woodLight);
  px.r(3, 10, 10, 1, _woodDark);
  px.p(2, 9, _woodHi);
  px.p(1, 9, _woodLight);
  px.r(4, 9, 3, 1, _woodDeep);
  px.r(8, 9, 2, 1, _woodDeep);

  // 3. Alt ok -> SAĞA (koyu rustik tahta, x = 6..15, y = 13..15).
  px.r(6, 13, 8, 3, _wood);
  px.r(6, 13, 8, 1, _woodLight);
  px.r(6, 15, 8, 1, _woodDark);
  px.p(14, 14, _woodLight);
  px.p(15, 14, _woodDark);
  px.r(7, 14, 2, 1, _woodDeep);
  px.r(11, 14, 2, 1, _woodDeep);

  // Çivi başları.
  px.p(8, 4, _ironHi);
  px.p(9, 9, _ironHi);
  px.p(8, 14, _ironHi);

  if (t.winter) {
    px.r(8, 1, 2, 1, _white);
    px.r(6, 2, 8, 1, _white);
    px.r(11, 2, 4, 1, _snowShadow);
    px.r(3, 7, 9, 1, _snow);
    px.r(7, 12, 6, 1, _snow);
  } else if (t.season == GardenSeason.spring) {
    px.p(7, 20, _leaf);
    px.p(6, 19, _rose);
  } else if (t.season == GardenSeason.autumn) {
    px.p(8, 2, _aut);
    px.p(9, 2, _autLight);
  }

  if (t.christmas) {
    px.r(7, 17, 4, 2, _pine);
    px.r(8, 18, 2, 1, _red);
    px.p(7, 19, _red);
  }

  px.outline(_k);

  if (t.christmas && t.dark) {
    px.lit(8, 2, 2, 1, _glowHi);
  }
}

// ── 9. Fıçı (10×13, 2 varyant: meşe fıçı / yağmur fıçısı) ──

void _paintBarrel(GPx px, int v, GardenTime t) {
  for (var y = 3; y <= 11; y++) {
    final inset = (y == 3 || y == 11) ? 2 : 1;
    final x0 = inset;
    final x1 = 9 - inset;
    final isHoop = y == 5 || y == 9;
    for (var x = x0; x <= x1; x++) {
      if (isHoop) {
        final col = x <= x0 + 1 ? _ironHi : (x >= x1 - 1 ? _ironDark : _iron);
        px.p(x, y, col);
      } else {
        final rel = (x - 4.5) / 3.5;
        var col = rel < -0.35 ? _woodLight : (rel > 0.35 ? _woodDark : _wood);
        if (x == 2 && y >= 6 && y <= 8) col = _woodHi;
        if (x == 3 || x == 6) col = _woodDark;
        if (x == x1) col = _woodDeep;
        if (y == 11) col = _woodDeep;
        px.p(x, y, col);
      }
    }
  }

  if (v == 0) {
    // v0: Girintili meşe kapağı.
    px.r(2, 2, 6, 2, _woodLight);
    px.r(2, 2, 3, 1, _woodHi);
    px.r(3, 3, 4, 1, _woodDark);
    px.p(4, 2, _wood);
    px.p(6, 2, _woodDark);
    if (t.winter) {
      px.r(2, 1, 6, 1, _white);
      px.r(2, 2, 4, 1, _snow);
      px.r(6, 2, 2, 1, _snowShadow);
    } else if (t.season == GardenSeason.autumn) {
      px.p(5, 2, _aut);
    }
  } else {
    // v1: Su dolu yağmur fıçısı + pirinç musluk.
    px.r(2, 2, 6, 2, _woodLight);
    px.r(3, 2, 4, 2, t.winter ? _ice : _water);
    if (t.winter) {
      // Kışın arka kenarda yumuşak kar hilali + donmuş mavi buz yüzeyi.
      px.r(3, 2, 4, 1, _iceLight);
      px.p(3, 2, _white);
      px.r(3, 3, 4, 1, _ice);
      px.r(2, 1, 6, 1, _white);
      px.r(6, 1, 2, 1, _snowShadow);
    } else {
      px.r(3, 2, 2, 1, _waterHi);
      px.p(5, 3, _waterLight);
      px.p(6, 2, _waterDark);
      if (t.season == GardenSeason.autumn) {
        px.p(5, 2, _aut);
      } else if (t.season == GardenSeason.spring) {
        px.p(5, 2, _roseHi);
      }
    }
    px.r(4, 10, 2, 1, _gold);
    px.p(4, 10, _goldHi);
    px.p(5, 11, _goldDark);
  }

  px.outline(_k);
}

// ── 10. Sebze kasaları (18×14, mevsimsel içerik) ──

void _paintCrates(GPx px, GardenTime t) {
  void drawCrateBox(int x, int y, int w, int h, {bool shaded = false}) {
    final lt = shaded ? _wood : _woodHi;
    final md = shaded ? _woodDark : _wood;
    final dk = shaded ? _woodDeep : _woodDark;
    px.r(x, y, w, h, md);
    for (var sy = y + 2; sy < y + h - 1; sy += 2) {
      px.r(x + 1, sy, w - 2, 1, dk);
    }
    px.r(x, y, w, 1, lt);
    px.r(x, y + h - 1, w, 1, dk);
    px.r(x, y, 1, h, lt);
    px.r(x + w - 1, y, 1, h, dk);
  }

  // Üst sağ kasa (y = 3..7, sebzeler y = 1..3'ten taşar).
  _drawCrateProduce(px, 8, 1, 7, t, upper: true);
  drawCrateBox(7, 3, 9, 5, shaded: false);

  // Alt sağ destek kasası (y = 8..12, koyu ahşapla net ayrılır).
  drawCrateBox(9, 8, 8, 5, shaded: true);

  // Alt sol ön kasa (y = 7..12, sebzeler y = 4..7'den taşar).
  _drawCrateProduce(px, 2, 4, 6, t, upper: false);
  drawCrateBox(1, 7, 8, 6, shaded: false);

  if (t.winter) {
    px.r(7, 3, 5, 1, _white);
    px.r(12, 3, 4, 1, _snowShadow);
    px.r(1, 7, 4, 1, _snow);
    px.r(14, 8, 3, 1, _white);
  }

  px.outline(_k);
}

void _drawCrateProduce(GPx px, int x0, int y0, int w, GardenTime t,
    {required bool upper}) {
  switch (t.season) {
    case GardenSeason.spring:
      // İlkbahar: dolgun yeşil lahanalar + parlak turuncu havuçlar & turplar.
      if (upper) {
        px.r(x0, y0 + 1, 3, 2, _leaf);
        px.p(x0, y0 + 1, _leafHi);
        px.p(x0 + 1, y0, _leafLight);
        px.r(x0 + 3, y0 + 1, 3, 2, _leafDark);
        px.p(x0 + 4, y0, _leafHi);
      } else {
        px.r(x0, y0 + 1, 2, 2, const Color(0xFFFF9028));
        px.p(x0, y0 + 1, const Color(0xFFFFCA68));
        px.p(x0, y0, _leafLight);
        px.r(x0 + 2, y0 + 1, 2, 2, const Color(0xFFF07420));
        px.p(x0 + 2, y0, _leaf);
        px.r(x0 + 4, y0 + 1, 2, 2, _rose);
        px.p(x0 + 4, y0 + 1, _roseHi);
        px.p(x0 + 5, y0, _leafLight);
      }
    case GardenSeason.summer:
      // Yaz: altın mısır koçanları + parlak kırmızı domatesler.
      if (upper) {
        px.r(x0, y0 + 1, 3, 2, _gold);
        px.p(x0, y0 + 1, _goldHi);
        px.p(x0 + 1, y0, _goldHi);
        px.p(x0 + 2, y0 + 2, _leafLight);
        px.r(x0 + 3, y0 + 1, 3, 2, _gold);
        px.p(x0 + 4, y0, _goldHi);
        px.p(x0 + 5, y0 + 2, _leaf);
      } else {
        for (final dx in const [0, 2, 4]) {
          px.r(x0 + dx, y0 + 1, 2, 2, _red);
          px.p(x0 + dx, y0 + 1, _redHi);
          px.p(x0 + dx + 1, y0 + 2, _redDark);
        }
        px.p(x0 + 1, y0, _leafHi);
        px.p(x0 + 3, y0, _leafLight);
        px.p(x0 + 5, y0, _leaf);
      }
    case GardenSeason.autumn:
      // Sonbahar: mor patlıcanlar + dolgun turuncu balkabakları.
      if (upper) {
        px.r(x0, y0 + 1, 3, 2, const Color(0xFF7A3E98));
        px.p(x0, y0 + 1, const Color(0xFFB474D8));
        px.p(x0 + 1, y0, _stem);
        px.r(x0 + 3, y0 + 1, 3, 2, _aut);
        px.p(x0 + 3, y0 + 1, _autHi);
        px.p(x0 + 4, y0, _stem);
      } else {
        px.r(x0, y0 + 1, 3, 2, const Color(0xFFE87822));
        px.p(x0, y0 + 1, const Color(0xFFFFB84C));
        px.p(x0 + 1, y0, _stem);
        px.r(x0 + 3, y0 + 1, 3, 2, _aut);
        px.p(x0 + 4, y0 + 1, _autHi);
        px.p(x0 + 4, y0, _stem);
      }
    case GardenSeason.winter:
      if (t.christmas) {
        px.r(x0, y0 + 1, 3, 2, _pine);
        px.p(x0 + 1, y0, _redHi);
        px.r(x0 + 3, y0 + 1, 3, 2, _red);
        px.p(x0 + 3, y0 + 1, _redHi);
        px.p(x0 + 5, y0, _pineLight);
      } else {
        // Kış sebzeleri: mor tepeli şalgamlar + karlı kış lahanası.
        px.r(x0, y0 + 1, 3, 2, _cream);
        px.p(x0, y0 + 1, const Color(0xFFB478C4));
        px.p(x0 + 1, y0 + 1, const Color(0xFFA060B2));
        px.p(x0 + 1, y0, _white);
        px.r(x0 + 3, y0 + 1, 3, 2, _pine);
        px.p(x0 + 4, y0, _white);
        px.p(x0 + 3, y0 + 1, _pineLight);
        px.p(x0 + 5, y0 + 1, _snow);
      }
  }
}

// ── 11. Saman balyası (22×16) ──

void _paintHaystack(GPx px, GardenTime t) {
  final hi =
      t.season == GardenSeason.autumn ? const Color(0xFFF6D474) : _strawHi;
  final lt =
      t.season == GardenSeason.autumn ? const Color(0xFFE6B64E) : _strawLight;
  final md = t.season == GardenSeason.autumn ? const Color(0xFFCA9436) : _straw;
  final dk = _strawDark;
  final dp = _strawDeep;

  // Silindirik rulo gövdesi (x = 7..19, y = 4..14).
  for (var y = 4; y <= 14; y++) {
    final dy = (y - 9.0) / 5.2;
    final ext = (sqrt(max(0.0, 1 - dy * dy)) * 3.0).round();
    final x1 = 17 + ext;
    for (var x = 7; x <= x1; x++) {
      Color col;
      if (y <= 5) {
        col = hi;
      } else if (y <= 7) {
        col = lt;
      } else if (y <= 11) {
        col = md;
      } else if (y <= 13) {
        col = dk;
      } else {
        col = dp;
      }
      if ((x * 3 + y * 5) % 7 == 0 && y > 4 && y < 14) {
        col = y < 9 ? hi : dk;
      }
      if (x == x1 && y >= 7) col = dp;
      px.p(x, y, col);
    }
  }

  // İki bağlama sicimi.
  for (final bx in const [12, 16]) {
    for (var y = 4; y <= 14; y++) {
      final curve = (y < 6 || y > 12) ? -1 : 0;
      px.p(bx + curve, y, y < 9 ? _wood : _woodDeep);
    }
  }

  // Sol ön sarmal yüz (temiz helezon halka).
  px.ellipse(7.0, 9.2, 4.6, 5.2, dk);
  px.ellipse(6.8, 9.0, 4.0, 4.5, md);
  px.ellipse(6.6, 8.8, 3.2, 3.5, lt);
  px.ellipse(6.5, 8.7, 2.0, 2.2, hi);
  // Kesintisiz akıcı helezon çizgisi.
  for (final (sx, sy) in const [
    (7, 9),
    (6, 9),
    (6, 8),
    (7, 7),
    (8, 7),
    (9, 8),
    (9, 9),
    (9, 10),
    (8, 11),
    (7, 11),
    (6, 11),
    (5, 10),
    (4, 9),
    (4, 8),
    (5, 6),
    (6, 5),
    (8, 5),
    (9, 6),
    (10, 7),
    (10, 10),
    (9, 12),
    (7, 13),
    (5, 13),
  ]) {
    px.p(sx, sy, dk);
  }
  px.p(7, 9, dp);

  // Sıkı, derli toplu birkaç saman sapı (kopuk nokta yok).
  px.r(2, 13, 2, 1, md);
  px.r(3, 14, 2, 1, dk);
  px.p(19, 13, dk);
  px.p(18, 14, dp);
  if (!t.winter) {
    px.p(10, 3, hi);
    px.p(14, 3, lt);
  }

  if (t.winter) {
    px.r(6, 2, 11, 1, _white);
    px.r(4, 3, 14, 2, _white);
    px.r(3, 5, 16, 1, _snow);
    px.r(13, 4, 5, 2, _snowShadow);
    px.r(15, 6, 4, 1, _snowShadow);
    px.p(5, 6, _snow);
    px.p(10, 6, _snow);
    // Kar şapkası altındaki ince gölge çizgisi.
    px.r(11, 6, 4, 1, dk);
  } else if (t.season == GardenSeason.autumn) {
    px.r(13, 4, 2, 1, _autRed);
    px.p(15, 5, _aut);
  }

  px.outline(_k);
}

// ── 12. Korkuluk (13×29) ──

void _paintScarecrow(GPx px, GardenTime t, int level) {
  // Ahşap dikey kazık (x = 6, y = 19..27, dış hat y = 28).
  px.r(6, 19, 1, 9, _bark);
  for (var y = 19; y <= 26; y += 2) {
    px.p(6, y, _barkLight);
  }
  px.r(5, 26, 3, 2, _barkDark);
  px.p(5, 26, _barkLight);
  px.p(6, 26, _bark);

  // Kısa yatay kol sopası (x = 2..10, y = 13).
  px.r(2, 13, 9, 1, _barkDark);

  // Kollardan çıkan saman püskülleri (ince, taşmayan).
  for (final (sx, sy) in const [
    (1, 12),
    (1, 13),
    (1, 14),
    (11, 12),
    (11, 13),
    (11, 14),
  ]) {
    px.p(sx, sy, sy <= 13 ? _strawHi : _strawDark);
  }

  // Etek altından sarkan samanlar.
  for (final sx in const [4, 5, 7, 8]) {
    px.p(sx, 20, sx < 6 ? _strawLight : _strawDark);
  }
  px.p(5, 21, _straw);
  px.p(7, 21, _strawDark);

  // İnce yamalı gömlek + kısa kollar (x = 2..10, gövde x = 4..8).
  const shirtHi = Color(0xFF82ACE0);
  const shirt = Color(0xFF5A82B8);
  const shirtDk = Color(0xFF3E5E8A);
  px.r(2, 12, 9, 3, shirt);
  px.r(2, 12, 4, 1, shirtHi);
  px.r(9, 13, 2, 2, shirtDk);
  px.r(4, 11, 5, 9, shirt);
  px.r(4, 11, 1, 9, shirtHi);
  px.r(8, 11, 1, 9, shirtDk);
  // Göğüste küçük kiremit dikişli yama.
  px.r(5, 14, 2, 2, const Color(0xFFD97848));
  px.p(5, 14, const Color(0xFFF2A46C));
  px.p(6, 15, _creamHi);
  // Bel ipi.
  px.r(4, 17, 5, 1, _ropeDark);
  px.p(6, 17, _rope);
  px.p(6, 18, _ropeDark);
  // Etek uçları.
  px.p(4, 19, shirtHi);
  px.p(6, 19, shirtDk);
  px.p(8, 19, shirtDk);

  // Boyun kırmızı fuları (sağdan kısa sarkan uç).
  px.r(4, 10, 5, 1, _red);
  px.r(4, 10, 2, 1, _redHi);
  px.p(7, 11, _redDark);
  px.p(7, 12, _red);

  // İnce, güler yüzlü çuval kafa (x = 4..8, y = 6..9).
  const sackHi = Color(0xFFF5E6C4);
  const sack = Color(0xFFE6CFA0);
  const sackDk = Color(0xFFBE9E6E);
  px.r(4, 6, 5, 4, sack);
  px.r(4, 6, 1, 4, sackHi);
  px.r(8, 6, 1, 4, sackDk);
  px.p(3, 7, _strawLight);
  px.p(9, 7, _strawDark);
  // Düğme gözler, minik burun, sıcak gülümseme.
  px.p(5, 7, _k);
  px.p(7, 7, _k);
  px.p(6, 8, const Color(0xFFE87822));
  px.r(5, 9, 3, 1, _barkDark);
  px.p(6, 9, _bark);

  // Dar, sevimli çiftçi şapkası (x = 2..10, y = 1..5).
  px.r(2, 5, 9, 1, _straw);
  px.r(2, 5, 4, 1, _strawHi);
  px.r(9, 5, 2, 1, _strawDark);
  px.r(3, 4, 7, 1, _straw);
  px.r(3, 4, 3, 1, _strawHi);
  px.r(8, 4, 2, 1, _strawDark);
  px.r(4, 2, 5, 2, _straw);
  px.r(4, 2, 2, 2, _strawHi);
  px.r(8, 2, 1, 2, _strawDark);
  px.r(5, 1, 3, 1, _strawHi); // hafif eğimli tepe
  px.r(4, 4, 5, 1, t.christmas ? _red : _barkDark);
  if (t.season == GardenSeason.spring) {
    px.p(8, 4, _rose);
    px.p(9, 4, _leafLight);
  } else if (t.season == GardenSeason.summer) {
    px.p(8, 4, _gold);
    px.p(9, 4, _leaf);
  } else if (t.season == GardenSeason.autumn) {
    px.p(8, 4, _autRed);
    px.p(9, 4, _autLight);
  }

  if (t.winter) {
    px.r(5, 1, 3, 1, _white);
    px.r(4, 2, 4, 1, _snow);
    px.r(2, 5, 4, 1, _white);
    px.r(8, 5, 3, 1, _snowShadow);
    px.r(2, 12, 2, 1, _white);
    px.r(9, 12, 2, 1, _snow);
  }
  if (t.christmas) {
    px.p(8, 4, _pine);
    px.p(9, 4, _redHi);
  }

  // Yükseldikçe kemer, pelerin, altın şapka ve ışıklı düğmeler.
  if (level >= 2) {
    px.r(4, 17, 5, 2, _barkDark);
    px.r(5, 17, 3, 2, _gold);
    px.p(5, 17, _creamHi);
  }
  if (level >= 3) {
    for (final x in const [3, 9]) {
      px.r(x, 15, 1, 5, _redDark);
      px.r(x, 15, 1, 3, _red);
      px.p(x, 19, _gold);
    }
    px.r(4, 11, 5, 1, _redDark);
  }
  if (level >= 4) {
    px.r(3, 3, 7, 1, _gold);
    px.r(5, 2, 3, 3, _gold);
    px.p(6, 3, _redHi);
    px.p(5, 2, _creamHi);
  }
  if (level >= 5) {
    px.r(4, 13, 5, 4, _pine);
    for (final x in const [2, 5, 7, 10]) {
      _bulb(px, x, 13, _glowHi, t);
      px.p(x, 14, _gold);
    }
    _bulb(px, 6, 15, _glowHi, t);
    px.r(5, 23, 3, 2, _gold);
    px.p(6, 23, _creamHi);
  }

  px.outline(_k);

  if (t.christmas && t.dark) {
    px.lit(8, 4, 1, 1, _glowHi);
  }
}

// ── 13. Piknik örtüsü (30×14) ──

void _paintPicnic(GPx px, GardenTime t) {
  if (t.winter) {
    // Kış: karla kaplı, iki katlı düzgün katlanmış kırmızı ekose piknik örtüsü.
    px.r(6, 10, 18, 3, _redDark);
    px.r(6, 10, 18, 1, _creamMid); // üst ve alt katman arası net kıvrım
    px.r(6, 12, 18, 1, _redDeep);
    px.p(5, 12, _cream); // sol yandan taşan püskül
    px.p(24, 12, _creamMid);
    // Üst katman (yumuşak köşeli pötikare).
    for (var y = 6; y <= 9; y++) {
      final inset = y == 6 ? 2 : (y == 7 ? 1 : 0);
      for (var x = 7 + inset; x <= 22 - inset; x++) {
        final gx = (x ~/ 2).isEven;
        final gy = (y - 6).isEven;
        final col = (gx && gy)
            ? _red
            : ((gx || gy) ? const Color(0xFFFF9AA6) : _creamHi);
        px.p(x, y, col);
      }
    }
    // Sol-üstten yumuşakça sarkan kar yastığı (sağ altta ekose desen seçilir).
    px.r(9, 4, 8, 1, _white);
    px.r(8, 5, 11, 2, _snow);
    px.r(8, 5, 6, 1, _white);
    px.r(14, 6, 5, 1, _snowShadow);
    px.r(8, 7, 4, 1, _snow);
    if (t.christmas) {
      px.r(19, 7, 3, 2, _pine);
      px.p(20, 7, _red);
      px.p(21, 8, _redHi);
    }
    px.outline(_k);
    return;
  }

  // İlkbahar / Yaz / Sonbahar: 3/4 perspektifte kırmızı-beyaz pötikare örtü.
  for (var y = 5; y <= 12; y++) {
    final f = (y - 5) / 7.0;
    final x0 = (6.0 - f * 4.0).round();
    final x1 = (23.0 + f * 4.0).round();
    for (var x = x0; x <= x1; x++) {
      final gx = ((x - 2) ~/ 2).isEven;
      final gy = ((y - 5) ~/ 2).isEven;
      Color col;
      if (gx && gy) {
        col = y == 12 ? _redDark : _red;
      } else if (gx || gy) {
        col = y == 12 ? _red : const Color(0xFFFF9AA6);
      } else {
        col = y == 12 ? _creamMid : _creamHi;
      }
      if (x == x1) col = _redDark;
      px.p(x, y, col);
    }
  }
  for (var y = 6; y <= 11; y += 2) {
    final f = (y - 5) / 7.0;
    px.p((6.0 - f * 4.0).round() - 1, y, _cream);
    px.p((23.0 + f * 4.0).round() + 1, y, _creamMid);
  }

  // Sol arkada hasır piknik sepeti (x = 5..13, y = 1..8).
  px.r(7, 1, 5, 1, _woodLight);
  px.p(6, 2, _wood);
  px.p(12, 2, _woodDark);
  px.p(6, 3, _woodDark);
  px.p(12, 3, _woodDark);
  px.r(5, 3, 9, 2, _strawLight);
  px.r(5, 3, 5, 1, _strawHi);
  px.r(11, 3, 3, 2, _wood);
  px.r(8, 4, 3, 2, _creamHi);
  px.p(9, 5, _creamMid);
  for (var y = 5; y <= 8; y++) {
    for (var x = 5; x <= 13; x++) {
      if (y == 5 && x >= 8 && x <= 10) continue;
      final weave = (x + y).isEven;
      var col = weave ? _straw : _wood;
      if (x <= 6 && weave) col = _strawLight;
      if (x >= 12) col = _woodDark;
      if (y == 8) col = _woodDeep;
      px.p(x, y, col);
    }
  }

  // Sağ önde koyu mavi-gri kenarlı porselen tabak (örtüden net ayrılır!).
  px.ellipse(19.0, 9.2, 3.6, 2.0, const Color(0xFF6B809A));
  px.ellipse(18.9, 8.9, 3.0, 1.5, _white);
  px.p(17, 9, const Color(0xFFC8D8E8));
  switch (t.season) {
    case GardenSeason.spring:
      px.r(18, 8, 2, 1, _red);
      px.p(18, 7, _redHi);
      px.p(20, 8, _leafLight);
    case GardenSeason.summer:
      px.r(17, 9, 4, 1, _leafDark);
      px.r(18, 8, 2, 1, _red);
      px.p(18, 7, _redHi);
    case GardenSeason.autumn:
      px.r(17, 8, 4, 1, _strawDark);
      px.r(18, 7, 2, 1, _autLight);
      px.p(19, 8, _woodDark);
    case GardenSeason.winter:
      break;
  }

  // Minik seramik fincan.
  px.r(23, 8, 2, 2, const Color(0xFF8AA8C8));
  px.p(23, 8, _white);
  px.p(24, 9, const Color(0xFF5A7290));

  px.outline(_k);
}

// ── 14. Alet kulübesi (38×36) ──

void _paintToolShed(GPx px, GardenTime t) {
  // 1. Ahşap duvarlar (x = 5..30, y = 15..34).
  px.r(5, 15, 26, 19, _wood);
  for (var x = 5; x <= 30; x++) {
    if (x % 3 == 2) px.r(x, 15, 1, 19, _woodDark);
    if (x == 5 || x == 6) px.r(x, 15, 1, 19, _woodLight);
    if (x == 29 || x == 30) px.r(x, 15, 1, 19, _woodDark);
  }
  px.r(5, 15, 26, 2, _woodDeep);
  px.r(5, 15, 2, 19, _woodDark);
  px.r(5, 15, 1, 19, _woodLight);
  px.r(29, 15, 2, 19, _woodDeep);

  // Taş temel sırası (y = 33..34, dış hat y = 35).
  px.r(4, 33, 28, 2, _stone);
  px.r(4, 33, 12, 1, _stoneLight);
  px.r(4, 34, 28, 1, _stoneDark);
  for (var x = 6; x < 31; x += 5) {
    px.r(x, 33, 1, 2, _stoneDeep);
  }

  // 2. Z-çıtalarla güçlendirilmiş tahta kapı (x = 8..16, y = 19..33).
  px.r(8, 19, 9, 15, _woodDeep);
  px.r(9, 20, 7, 14, _bark);
  px.r(9, 20, 1, 14, _barkLight);
  px.r(11, 20, 1, 14, _barkDark);
  px.r(13, 20, 1, 14, _barkDark);
  px.r(15, 20, 1, 14, _barkDark);
  px.r(9, 21, 7, 1, _barkLight);
  px.r(9, 31, 7, 1, _barkDark);
  px.line(9, 30, 15, 22, _barkDark);
  px.r(9, 22, 2, 1, _iron);
  px.r(9, 30, 2, 1, _iron);
  px.p(15, 27, _gold);
  px.r(8, 34, 9, 1, _stoneLight);

  // 3. Küçük kare pencere: dört cam gözü (x = 19..27, y = 20..26).
  px.r(19, 20, 9, 7, _woodDeep);
  px.r(18, 27, 11, 1, _woodLight);
  px.r(19, 28, 9, 1, _woodDark);
  if (!t.dark) {
    px.r(20, 21, 7, 5, const Color(0xFF9FD3E6));
    px.p(20, 21, _white);
    px.p(24, 24, const Color(0xFFD2EEF8));
  }
  px.r(23, 21, 1, 5, _woodDeep);
  px.r(20, 23, 7, 1, _woodDeep);

  // 4. Sağ duvara yaslı iki ayrı bahçe aleti (tırmık + kürek).
  px.line(33, 19, 32, 33, _wood);
  px.r(32, 18, 4, 1, _ironHi);
  px.p(32, 17, _iron);
  px.p(34, 17, _ironHi);
  px.p(35, 17, _ironDark);
  px.line(33, 24, 35, 29, _woodLight);
  px.r(32, 23, 3, 1, _iron);
  px.r(34, 29, 3, 5, _iron);
  px.r(34, 29, 1, 4, _ironHi);
  px.r(36, 30, 1, 4, _ironDark);
  px.p(35, 34, _ironDark);

  // 5. Kiremitli beşik çatı (y = 2..15).
  const roofCx = 17.5;
  for (var y = 2; y <= 15; y++) {
    final half = 1.8 + (y - 2) * 1.12;
    final x0 = (roofCx - half).round().clamp(2, 33);
    final x1 = (roofCx + half).round().clamp(2, 33);
    final lower = (15 - y).isEven;
    for (var x = x0; x <= x1; x++) {
      var col = lower ? _shingleDark : _shingle;
      if (!lower && (x + y) % 4 == 0) col = _shingleDark;
      if (!lower && x < roofCx - 1) col = _shingleHi;
      if (x == x0 || x == x1 || y == 15) col = _shingleEdge;
      if (t.winter && y <= 10 + (x ~/ 3) % 2) {
        col = x > roofCx + 3 ? _snowShadow : (y <= 6 ? _white : _snow);
      }
      px.p(x, y, col);
    }
  }
  px.r(16, 2, 4, 1, t.winter ? _white : _shingleEdge);

  if (t.winter) {
    px.r(18, 26, 11, 1, _snow);
    px.r(34, 29, 3, 1, _white);
  } else if (t.season == GardenSeason.spring) {
    px.r(19, 26, 9, 1, _leaf);
    px.p(20, 26, _rose);
    px.p(25, 26, _gold);
  } else if (t.season == GardenSeason.autumn) {
    px.r(21, 10, 2, 1, _aut);
    px.p(11, 33, _autRed);
  }

  if (t.christmas) {
    px.ellipse(12.5, 25.0, 2.2, 2.2, _pine);
    px.ellipse(12.5, 25.0, 1.0, 1.0, _bark);
    px.p(11, 24, _pineLight);
    px.p(12, 27, _red);
    px.p(11, 28, _red);
    px.p(13, 28, _red);
  }

  px.outline(_k);

  if (t.dark) {
    px.lit(20, 21, 7, 5, _glowHi);
    px.lit(20, 24, 7, 2, _glow);
    px.lit(23, 21, 1, 5, _woodDeep);
    px.lit(20, 23, 7, 1, _woodDeep);
    px.c.glow(23.5, 23.5, 6.5, 5.5, const Color(0xFFFFD27A), 0.38, steps: 2);
  }

  if (t.winter) {
    for (final (ix, len) in const [
      (4, 2),
      (10, 1),
      (18, 2),
      (26, 1),
      (32, 2)
    ]) {
      px.r(ix, 16, 1, len, _icicle);
    }
  }
  if (t.christmas) {
    for (var i = 0; i < 7; i++) {
      final lx = 5 + i * 4;
      _bulb(px, lx, 15, _bulbs[i % _bulbs.length], t);
    }
  }
}

// ── 15. Saksı kasası (20×12, 3 varyant, mevsimsel) ──

void _paintPlanter(GPx px, int v, GardenTime t) {
  // Ahşap saksı sandığı (y = 7..10 -> üstte çiçeklere 6px ferah alan!).
  px.r(1, 7, 18, 4, _wood);
  px.r(1, 7, 18, 1, _woodHi);
  px.r(1, 9, 18, 1, _woodDark);
  px.r(1, 10, 18, 1, _woodDeep);
  px.r(1, 6, 2, 5, _woodLight);
  px.r(17, 6, 2, 5, _woodDark);
  px.p(2, 7, _ironHi);
  px.p(17, 7, _iron);
  px.p(2, 10, _ironDark);
  px.p(17, 10, _ironDark);

  px.r(3, 6, 14, 1, t.winter ? _snow : const Color(0xFF5A3622));

  void bloom(int cx, int cy, Color petal, Color hi, Color center) {
    px.p(cx, cy - 1, hi);
    px.p(cx - 1, cy, hi);
    px.p(cx + 1, cy, petal);
    px.p(cx, cy + 1, petal);
    px.p(cx, cy, center);
  }

  if (t.winter) {
    px.r(3, 5, 14, 2, _snow);
    px.r(4, 5, 9, 1, _white);
    px.r(13, 6, 4, 1, _snowShadow);
    if (v == 0) {
      // Mini karlı çam fideleri.
      for (final (cx, h) in const [(5, 3), (10, 4), (15, 3)]) {
        px.r(cx - 1, 5 - h + 1, 3, h, _pine);
        px.p(cx, 5 - h, _white);
        px.p(cx, 4, _red);
      }
    } else if (v == 1) {
      // Kırağılı lavanta / biberiye sapları.
      for (final (cx, h) in const [(4, 3), (7, 4), (10, 4), (13, 3), (16, 3)]) {
        px.r(cx, 6 - h, 1, h, const Color(0xFF588A6A));
        px.p(cx, 6 - h, _white);
      }
    } else {
      // Dikenli çobanpüskülü ve kırmızı meyveler.
      for (final cx in const [5, 10, 15]) {
        px.r(cx - 1, 3, 3, 3, _pineDark);
        px.p(cx - 1, 3, _pineLight);
        px.p(cx, 3, _redHi);
        px.p(cx + 1, 4, _red);
      }
    }
    px.outline(_k);
    if (t.christmas) {
      _bulb(px, 6, 3, _bulbs[1], t);
      _bulb(px, 10, 2, _bulbs[0], t);
      _bulb(px, 14, 3, _bulbs[1], t);
    }
    return;
  }

  final isAut = t.season == GardenSeason.autumn;
  final lf = isAut ? const Color(0xFF7B8C3B) : _leaf;
  final lfLt = isAut ? const Color(0xFF9EAB4E) : _leafLight;
  final lfDk = isAut ? const Color(0xFF566628) : _leafDark;
  px.r(3, 4, 14, 3, lfDk);
  px.r(4, 4, 12, 2, lf);
  px.r(4, 4, 5, 1, lfLt);

  switch (v) {
    case 0:
      // v0: Uzun saplı renkli laleler / kadife / krizantem (farklı boylar!).
      if (t.season == GardenSeason.spring) {
        for (final (cx, cy, c) in const [
          (5, 2, _rose),
          (10, 1, _red),
          (15, 3, Color(0xFFFF8A5C)),
        ]) {
          px.r(cx, cy + 2, 1, 3, _stem);
          px.r(cx - 1, cy + 1, 3, 2, c);
          px.p(cx - 1, cy, _roseHi);
          px.p(cx + 1, cy, c);
        }
      } else if (t.season == GardenSeason.summer) {
        bloom(5, 3, _red, _redHi, _gold);
        bloom(10, 2, _gold, _goldHi, _woodDark);
        bloom(15, 3, const Color(0xFFFF822E), _goldHi, _woodDark);
      } else {
        bloom(5, 3, _aut, _autHi, _woodDark);
        bloom(10, 2, _autRed, _autLight, _gold);
        bloom(15, 3, _aut, _autLight, _woodDark);
      }
    case 1:
      // v1: Sivri dik lavanta / sümbül başakları (kemerli siluet).
      final (spMain, spHi) = switch (t.season) {
        GardenSeason.spring => (
            const Color(0xFF7098F0),
            const Color(0xFFB8D0FF),
          ),
        GardenSeason.summer => (
            const Color(0xFF8B62D8),
            const Color(0xFFC4A6FF),
          ),
        _ => (
            const Color(0xFF9C4EB8),
            const Color(0xFFDCA6F0),
          ),
      };
      for (final (cx, h) in const [(4, 3), (7, 4), (10, 5), (13, 4), (16, 3)]) {
        px.r(cx, 6 - h, 1, h, spMain);
        px.p(cx, 6 - h, spHi);
        if (h >= 4) px.p(cx + 1, 6 - h + 1, spMain);
      }
    default:
      // v2: Sarkan mutfak otları + papatya / mini ayçiçeği.
      px.r(4, 7, 2, 2, lf);
      px.p(4, 7, lfLt);
      px.r(12, 7, 2, 1, lfLt);
      px.p(15, 7, lfDk);
      if (t.season == GardenSeason.spring) {
        bloom(5, 3, _cream, _white, _gold);
        bloom(10, 2, _cream, _white, _gold);
        bloom(15, 3, _cream, _white, _gold);
      } else if (t.season == GardenSeason.summer) {
        bloom(5, 3, _gold, _goldHi, _woodDeep);
        bloom(10, 2, _gold, _goldHi, _woodDeep);
        bloom(15, 3, _gold, _goldHi, _woodDeep);
      } else {
        bloom(5, 2, _autLight, _autHi, _woodDeep);
        bloom(10, 2, _autRed, _autLight, _gold);
        bloom(15, 2, _aut, _autHi, _woodDeep);
      }
  }

  px.outline(_k);
}

// ── 16. Arı kutusu / Langstroth kovan (12×16) ──

void _paintApiary(GPx px, GardenTime t) {
  // Ahşap ayaklar ve sehpa (y = 12..14, dış hat y = 15).
  px.r(2, 12, 2, 3, _wood);
  px.r(2, 12, 1, 3, _woodLight);
  px.r(3, 12, 1, 3, _woodDark);
  px.r(8, 12, 2, 3, _wood);
  px.r(8, 12, 1, 3, _woodLight);
  px.r(9, 12, 1, 3, _woodDark);
  px.r(2, 12, 8, 1, _woodDark);

  // Üst üste iki beyaz kovan katı (x = 2..9, y = 5..11).
  px.r(2, 5, 8, 7, _cream);
  px.r(2, 5, 2, 7, _creamHi);
  px.r(8, 5, 2, 7, _creamMid);
  px.r(9, 5, 1, 7, _creamDark);
  // İki kat ayrım gölgesi + tutamak oyukları.
  px.r(2, 8, 8, 1, _creamDeep);
  px.r(5, 6, 2, 1, _creamDark);
  px.r(5, 9, 2, 1, _creamDark);

  // Kovan giriş yarığı ve öne uzanan belirgin uçuş tahtası.
  px.r(4, 10, 4, 1, t.winter ? _creamMid : const Color(0xFF24130A));
  px.r(2, 11, 8, 1, _wood);
  px.r(7, 11, 3, 1, _woodDark);
  if (!t.winter) {
    // Uçuş tahtasında net okunan minik sarı-siyah arı.
    px.p(4, 11, _goldHi);
    px.p(5, 11, _k);
    px.p(7, 11, _goldHi);
  }

  // Çıkıntılı sedir ahşap çatı (kışın alt saçak çizgisi görünür kalır).
  px.r(2, 2, 8, 1, _shingleHi);
  px.r(1, 3, 10, 2, _shingle);
  px.r(1, 3, 4, 1, _shingleHi);
  px.r(7, 3, 4, 2, _shingleDark);
  px.r(1, 4, 10, 1, _shingleEdge);

  if (t.winter) {
    px.r(2, 1, 8, 1, _white);
    px.r(1, 2, 10, 2, _snow);
    px.r(1, 2, 5, 1, _white);
    px.r(7, 3, 4, 1, _snowShadow);
  } else if (t.season == GardenSeason.autumn) {
    px.p(8, 2, _aut);
    px.p(9, 2, _autLight);
  }

  if (t.christmas) {
    px.r(4, 4, 4, 1, _pine);
    px.p(5, 4, _red);
    px.p(6, 5, _red);
  }

  px.outline(_k);
}

// ── 17. Odun yığını (24×13) ──

void _paintWoodpile(GPx px, GardenTime t) {
  // Arka gölge boşluğu.
  px.r(3, 5, 18, 6, _barkDark);

  // Sundurma yan direkleri ve alt taban kirişi (y = 4..11, dış hat y = 12).
  px.r(2, 4, 2, 8, _bark);
  px.r(2, 4, 1, 8, _barkLight);
  px.r(20, 4, 2, 8, _barkDark);
  px.r(20, 4, 1, 8, _bark);
  px.r(2, 11, 20, 1, _woodDark);
  px.r(2, 11, 10, 1, _wood);

  // Yuvarlatılmış kesik kütük yüzleri (köşeler kabuk, iç halka açık öz + orta nokta).
  void drawLog(int cx, int cy, {bool pale = true}) {
    final ring = pale ? const Color(0xFFEAC896) : const Color(0xFFD8AE76);
    final hi = pale ? const Color(0xFFFFE6BA) : const Color(0xFFEAC896);
    px.r(cx - 1, cy - 1, 3, 3, _barkDark);
    px.p(cx, cy - 1, hi);
    px.p(cx - 1, cy, hi);
    px.p(cx + 1, cy, ring);
    px.p(cx, cy + 1, _woodLight);
    px.p(cx, cy, _woodDark); // merkez büyüme halkası
  }

  // Alt sıra: 5 sıkı dizili yuvarlak kütük (ortadaki iri kütük doğal çeşitlilik verir).
  drawLog(5, 9, pale: true);
  drawLog(8, 9, pale: false);
  drawLog(11, 9, pale: true);
  px.p(12, 9, const Color(0xFFEAC896)); // iri orta kütük uzantısı
  px.p(12, 8, const Color(0xFFFFE6BA));
  px.p(12, 10, _wood);
  drawLog(15, 9, pale: false);
  drawLog(18, 9, pale: true);

  // Üst sıra: 4 şaşırtmalı yuvarlak kütük (y = 5..7).
  drawLog(6, 6, pale: false);
  drawLog(10, 6, pale: true);
  drawLog(14, 6, pale: false);
  drawLog(17, 6, pale: true);

  // Arkadan öne eğimli tam genişlikli sundurma çatısı (çentiksiz temiz mahya).
  px.r(2, 1, 20, 1, _shingle);
  px.r(2, 1, 11, 1, _shingleHi);
  px.r(1, 2, 22, 2, _shingle);
  px.r(1, 2, 12, 1, _shingleHi);
  px.r(14, 2, 9, 2, _shingleDark);
  px.r(1, 3, 22, 1, _shingleDark);
  px.r(1, 4, 22, 1, _shingleEdge);
  for (var x = 5; x <= 19; x += 4) {
    px.r(x, 2, 1, 2, _shingleEdge);
  }

  if (t.winter) {
    px.r(2, 1, 13, 1, _white);
    px.r(15, 1, 7, 1, _snow);
    px.r(1, 2, 14, 1, _snow);
    px.r(15, 2, 8, 1, _snowShadow);
    px.r(2, 3, 7, 1, _snow);
    px.r(15, 3, 7, 1, _snowShadow);
  } else if (t.season == GardenSeason.autumn) {
    px.r(6, 2, 2, 1, _aut);
    px.p(16, 2, _autRed);
    px.p(18, 11, _autLight);
  }

  if (t.christmas) {
    px.r(18, 4, 3, 1, _pine);
    px.p(19, 4, _redHi);
  }

  px.outline(_k);

  if (t.winter) {
    for (final (ix, len) in const [(3, 2), (11, 1), (19, 2)]) {
      px.r(ix, 5, 1, len, _icicle);
    }
  }
}
