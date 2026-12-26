// ORTAK SÖZLEŞME (orkestra şefinin dosyası, çizimi Neon doldurur):
// her karede eşyanın sabit resminin ÜSTÜNE çizilen canlı animasyonlar
// (çeşmenin fıskiyesi ve akan suyu, kuş banyosundaki halkalar, fırıldak,
// şişme havuz, ateş çukuru).
//
// Bahçe çizici (garden_screen.dart) her eşyanın resmini çizdikten hemen
// sonra, eşya [hasKindAnim] ise [paintKindAnim]'i çağırır. Aynalanan
// (yön 3) eşyada çağrı aynalanmış tuvalde yapılır; bu dosya aynalamayı
// düşünmez, yön 3 burada yan (1) görünümün aynısıdır. Yan ve arka
// koordinatlar garden_side_decor*.dart çizimlerinden türetildi.
//
// Kurallar: her karede çağrılır, bu yüzden karede yeni nesne/Paint
// oluşturma (static final Paint kullan), yalnız piksel hizalı
// drawRect (1×1 ya da küçük dikdörtgenler) çiz. Köy birimi = 1 piksel.

import 'dart:ui';

import 'garden_time.dart';

/// Bu tür için canlı animasyon var mı (yoksa çizici hiç çağırmaz).
bool hasKindAnim(String kind) => switch (kind) {
      'fountain' ||
      'birdBath' ||
      'pinwheel' ||
      'kiddiePool' ||
      'firePit' =>
        true,
      _ => false,
    };

/// [kind] türündeki eşyanın animasyon katmanını çizer.
///
/// [x], [y]: eşya resminin (o seviyedeki görünüşün) sol üst köşesi, dünya
/// pikseli. [level] 1..5 (görünüş seviyesi), [dir] 0..3, [variant] çeşit.
/// [t]: saniye (sürekli artar). [seed]: eşyaya özgü sabit sayı (aynı türden
/// iki çeşme aynı anda aynı kareyi göstermesin). [time]: gece/kış bilgisi
/// (kışın çeşme donuk durur, su akmaz).
void paintKindAnim(
  Canvas canvas,
  String kind, {
  required double x,
  required double y,
  required int level,
  required int dir,
  required int variant,
  required double t,
  required int seed,
  required GardenTime time,
}) {
  if (!t.isFinite || !x.isFinite || !y.isFinite) return;
  final lv = level < 1 ? 1 : (level > 5 ? 5 : level);
  final phase = t + ((seed * 37) & 0xFF) * 0.017;
  // Çizim yönü: 0 ön, 1 yan (3 onun aynası), 2 arka.
  final ad = dir == 3 ? 1 : (dir == 1 || dir == 2 ? dir : 0);

  switch (kind) {
    case 'fountain':
      _paintFountainAnim(canvas, x, y, lv, ad, phase, time);
    case 'birdBath':
      _paintBirdBathAnim(canvas, x, y, lv, ad, phase, time);
    case 'pinwheel':
      _paintPinwheelAnim(canvas, x, y, ad, phase, time);
    case 'kiddiePool':
      _paintKiddiePoolAnim(canvas, x, y, ad, phase, time);
    case 'firePit':
      _paintFirePitAnim(canvas, x, y, lv, ad, phase, time);
  }
}

// ── Sabit Paint havuzu (karede sıfır tahsis) ──

Paint _pxPaint(Color c) => Paint()
  ..color = c
  ..isAntiAlias = false;

// Gündüz su tonları
final Paint _wWhite = _pxPaint(const Color(0xFFFFFFFF));
final Paint _wHi = _pxPaint(const Color(0xFFD8F4FF));
final Paint _wLt = _pxPaint(const Color(0xFF84CCF0));
final Paint _wMd = _pxPaint(const Color(0xFF4CA0D6));

// Gece / akşam koyu su tonları
final Paint _wDarkCore = _pxPaint(const Color(0xFFC8E4F8));
final Paint _wDarkHi = _pxPaint(const Color(0xFF88BCE4));
final Paint _wDarkLt = _pxPaint(const Color(0xFF4C88BE));
final Paint _wDarkMd = _pxPaint(const Color(0xFF2E5E92));

// Seviye 5 gece parlayan büyülü su tonları
final Paint _mCore = _pxPaint(const Color(0xFFE8FFFF));
final Paint _mHi = _pxPaint(const Color(0xFF98F6FF));
final Paint _mLt = _pxPaint(const Color(0xFF4CDCF2));

// Ateş tonları
final Paint _fCore = _pxPaint(const Color(0xFFFFFBE0));
final Paint _fYellow = _pxPaint(const Color(0xFFF6C840));
final Paint _fOrange = _pxPaint(const Color(0xFFE87826));
final Paint _fEmber = _pxPaint(const Color(0xFFFFC867));
final Paint _fRoseSpark = _pxPaint(const Color(0xFFFF82B2));

// Fırıldak için tek yeniden kullanılan Paint
final Paint _pinPaint = Paint()..isAntiAlias = false;

int _frame(double phase, double fps, int count) {
  final i = (phase * fps).floor();
  return ((i % count) + count) % count;
}

void _px(Canvas canvas, double ox, double oy, int dx, int dy, Paint p,
    [int w = 1, int h = 1]) {
  canvas.drawRect(
    Rect.fromLTWH(ox + dx, oy + dy, w.toDouble(), h.toDouble()),
    p,
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// 1. ÇEŞME (fountain) — 38×32, seviye 1..5
// ═══════════════════════════════════════════════════════════════════════════

class _StreamSpec {
  const _StreamSpec(this.x, this.topY, this.len);
  final int x, topY, len;
}

class _FountainSpec {
  const _FountainSpec({
    required this.jetTopY,
    required this.jetBotY,
    required this.jetSpread,
    required this.plumeY,
    required this.plumeTall,
    required this.avoidCatHead,
    required this.swanArcs,
    required this.streams,
    required this.splashes,
    required this.poolY,
    required this.poolLeftMin,
    required this.poolLeftMax,
    required this.poolRightMin,
    required this.poolRightMax,
    required this.frontY,
    required this.frontMin,
    required this.frontMax,
  });

  final int jetTopY;
  final int jetBotY;
  final int jetSpread;
  final int plumeY;
  final int plumeTall;
  final bool avoidCatHead;
  final bool swanArcs;
  final List<_StreamSpec> streams;
  final List<(int, int)> splashes;
  final int poolY;
  final int poolLeftMin, poolLeftMax;
  final int poolRightMin, poolRightMax;
  final int frontY, frontMin, frontMax;
}

// garden_look_art_decor.dart _paintFountain (38×32) koordinatlarından türetildi.
const List<_FountainSpec> _fountainSpecs = [
  // L1: Tek katlı taş çeşme (ağız y=13, yay y=11..16, dökülme x=13/24 y=17..22)
  _FountainSpec(
    jetTopY: 11,
    jetBotY: 16,
    jetSpread: 4,
    plumeY: 11,
    plumeTall: 2,
    avoidCatHead: false,
    swanArcs: false,
    streams: [_StreamSpec(13, 17, 6), _StreamSpec(24, 17, 6)],
    splashes: [(13, 23), (24, 23)],
    poolY: 22,
    poolLeftMin: 10,
    poolLeftMax: 15,
    poolRightMin: 22,
    poolRightMax: 27,
    frontY: 23,
    frontMin: 15,
    frontMax: 22,
  ),
  // L2: İki katlı yontma taş çeşme (pirinç ağız y=7, yay y=6..10)
  _FountainSpec(
    jetTopY: 6,
    jetBotY: 10,
    jetSpread: 4,
    plumeY: 6,
    plumeTall: 2,
    avoidCatHead: false,
    swanArcs: false,
    streams: [
      _StreamSpec(14, 11, 5),
      _StreamSpec(23, 11, 5),
      _StreamSpec(11, 17, 6),
      _StreamSpec(26, 17, 6),
    ],
    splashes: [(11, 22), (26, 22)],
    poolY: 22,
    poolLeftMin: 10,
    poolLeftMax: 14,
    poolRightMin: 23,
    poolRightMax: 27,
    frontY: 23,
    frontMin: 15,
    frontMax: 22,
  ),
  // L3: Üç katlı çeşme + kedi heykeli (kedi başı x=17..20, y=5..8 korunur)
  _FountainSpec(
    jetTopY: 6,
    jetBotY: 11,
    jetSpread: 5,
    plumeY: 4,
    plumeTall: 1,
    avoidCatHead: true,
    swanArcs: false,
    streams: [
      _StreamSpec(13, 12, 4),
      _StreamSpec(24, 12, 4),
      _StreamSpec(10, 17, 5),
      _StreamSpec(27, 17, 5),
    ],
    splashes: [(10, 22), (27, 22)],
    poolY: 22,
    poolLeftMin: 10,
    poolLeftMax: 14,
    poolRightMin: 23,
    poolRightMax: 27,
    frontY: 23,
    frontMin: 15,
    frontMax: 22,
  ),
  // L4: Mermer çeşme + iki kuğu (tepe yay y=2..7, kuğu gagaları 12..14 / 23..25)
  _FountainSpec(
    jetTopY: 2,
    jetBotY: 7,
    jetSpread: 4,
    plumeY: 2,
    plumeTall: 2,
    avoidCatHead: false,
    swanArcs: true,
    streams: [_StreamSpec(12, 14, 6), _StreamSpec(25, 14, 6)],
    splashes: [(12, 21), (25, 21)],
    poolY: 21,
    poolLeftMin: 11,
    poolLeftMax: 15,
    poolRightMin: 22,
    poolRightMax: 26,
    frontY: 22,
    frontMin: 14,
    frontMax: 23,
  ),
  // L5: Altın kalpli çeşme + büyülü su (yakut kalp y=5..7 korunur, yay y=9..13)
  _FountainSpec(
    jetTopY: 9,
    jetBotY: 13,
    jetSpread: 5,
    plumeY: 9,
    plumeTall: 1,
    avoidCatHead: false,
    swanArcs: false,
    streams: [
      _StreamSpec(12, 14, 7),
      _StreamSpec(25, 14, 7),
      _StreamSpec(10, 15, 5),
      _StreamSpec(27, 15, 5),
    ],
    splashes: [(11, 21), (26, 21)],
    poolY: 21,
    poolLeftMin: 10,
    poolLeftMax: 15,
    poolRightMin: 22,
    poolRightMax: 27,
    frontY: 22,
    frontMin: 13,
    frontMax: 24,
  ),
];

// Yan: sular bize bakan yüzde ortadan iner; yakın kuğu, fener ve meşale
// önde durduğundan 4 ve 5. seviyede su onların arkasında biter.
const List<_FountainSpec> _fountainSideSpecs = [
  _FountainSpec(
    jetTopY: 11,
    jetBotY: 16,
    jetSpread: 4,
    plumeY: 11,
    plumeTall: 2,
    avoidCatHead: false,
    swanArcs: false,
    streams: [_StreamSpec(18, 17, 6), _StreamSpec(19, 17, 6)],
    splashes: [(18, 23)],
    poolY: 22,
    poolLeftMin: 10,
    poolLeftMax: 15,
    poolRightMin: 22,
    poolRightMax: 27,
    frontY: 23,
    frontMin: 21,
    frontMax: 27,
  ),
  _FountainSpec(
    jetTopY: 6,
    jetBotY: 10,
    jetSpread: 4,
    plumeY: 6,
    plumeTall: 2,
    avoidCatHead: false,
    swanArcs: false,
    streams: [
      _StreamSpec(18, 11, 5),
      _StreamSpec(19, 11, 5),
      _StreamSpec(18, 17, 6),
      _StreamSpec(19, 17, 6)
    ],
    splashes: [(18, 23)],
    poolY: 22,
    poolLeftMin: 10,
    poolLeftMax: 14,
    poolRightMin: 23,
    poolRightMax: 27,
    frontY: 23,
    frontMin: 21,
    frontMax: 27,
  ),
  _FountainSpec(
    jetTopY: 6,
    jetBotY: 11,
    jetSpread: 5,
    plumeY: 4,
    plumeTall: 1,
    avoidCatHead: true,
    swanArcs: false,
    streams: [
      _StreamSpec(18, 12, 4),
      _StreamSpec(19, 12, 4),
      _StreamSpec(18, 17, 5),
      _StreamSpec(19, 17, 5)
    ],
    splashes: [(18, 22)],
    poolY: 22,
    poolLeftMin: 10,
    poolLeftMax: 14,
    poolRightMin: 23,
    poolRightMax: 27,
    frontY: 23,
    frontMin: 21,
    frontMax: 27,
  ),
  _FountainSpec(
    jetTopY: 2,
    jetBotY: 7,
    jetSpread: 4,
    plumeY: 2,
    plumeTall: 2,
    avoidCatHead: false,
    swanArcs: false,
    streams: [_StreamSpec(18, 14, 3)],
    splashes: [],
    poolY: 21,
    poolLeftMin: 9,
    poolLeftMax: 13,
    poolRightMin: 28,
    poolRightMax: 30,
    frontY: 22,
    frontMin: 9,
    frontMax: 13,
  ),
  _FountainSpec(
    jetTopY: 9,
    jetBotY: 13,
    jetSpread: 5,
    plumeY: 9,
    plumeTall: 1,
    avoidCatHead: false,
    swanArcs: false,
    streams: [_StreamSpec(18, 14, 4), _StreamSpec(19, 14, 4)],
    splashes: [],
    poolY: 21,
    poolLeftMin: 10,
    poolLeftMax: 15,
    poolRightMin: 23,
    poolRightMax: 27,
    frontY: 22,
    frontMin: 23,
    frontMax: 27,
  ),
];

// Arka: 1-3 önle aynı yerden akar; 4 ve 5. seviyede kuğular sırtını
// döndüğü için gagalardan su gelmez.
const _fountainBack4 = _FountainSpec(
  jetTopY: 2,
  jetBotY: 7,
  jetSpread: 4,
  plumeY: 2,
  plumeTall: 2,
  avoidCatHead: false,
  swanArcs: false,
  streams: [_StreamSpec(12, 14, 6), _StreamSpec(25, 14, 6)],
  splashes: [(12, 21), (25, 21)],
  poolY: 21,
  poolLeftMin: 11,
  poolLeftMax: 15,
  poolRightMin: 22,
  poolRightMax: 26,
  frontY: 22,
  frontMin: 14,
  frontMax: 23,
);
const _fountainBack5 = _FountainSpec(
  jetTopY: 9,
  jetBotY: 13,
  jetSpread: 5,
  plumeY: 9,
  plumeTall: 1,
  avoidCatHead: false,
  swanArcs: false,
  streams: [_StreamSpec(12, 14, 7), _StreamSpec(25, 14, 7)],
  splashes: [(12, 21), (25, 21)],
  poolY: 21,
  poolLeftMin: 10,
  poolLeftMax: 15,
  poolRightMin: 22,
  poolRightMax: 27,
  frontY: 22,
  frontMin: 13,
  frontMax: 24,
);

_FountainSpec _fountainSpec(int lv, int dir) {
  if (dir == 1) return _fountainSideSpecs[lv - 1];
  if (dir == 2 && lv == 4) return _fountainBack4;
  if (dir == 2 && lv == 5) return _fountainBack5;
  return _fountainSpecs[lv - 1];
}

const List<(int, int)> _swanArcLeft = [(12, 15), (13, 16), (14, 18)];
const List<(int, int)> _swanArcRight = [(25, 15), (24, 16), (23, 18)];

void _paintFountainAnim(
  Canvas canvas,
  double x,
  double y,
  int lv,
  int dir,
  double phase,
  GardenTime time,
) {
  // Kışın çeşme donuk durur, su akmaz.
  if (time.winter) return;

  final sp = _fountainSpec(lv, dir);
  final magic = lv == 5 && time.dark;
  final pCore = magic ? _mCore : (time.dark ? _wDarkCore : _wWhite);
  final pHi = magic ? _mHi : (time.dark ? _wDarkHi : _wHi);
  final pLt = magic ? _mLt : (time.dark ? _wDarkLt : _wLt);
  final pMd = magic ? _mLt : (time.dark ? _wDarkMd : _wMd);

  // 6 karelik sakin döngü (~7.5 kare/sn).
  final f = _frame(phase, 7.5, 6);

  // 1) Fıskiyeden yukarı yükselen su sütunu (2 piksel genişlik, titreşen tepe).
  final rise = (f == 1 || f == 2)
      ? sp.plumeTall
      : (f == 0 || f == 3)
          ? (sp.plumeTall > 1 ? 1 : 0)
          : 0;
  final tipY = sp.plumeY - rise;
  if (!sp.avoidCatHead) {
    // Yükselen gövde + parlak köpük ucu
    if (rise > 0 && tipY >= 0) {
      _px(canvas, x, y, 18, tipY, f.isEven ? pCore : pHi, 2, 1);
      if (rise >= 2) {
        _px(canvas, x, y, 18, tipY + 1, pHi, 2, 1);
      }
    }
    _px(canvas, x, y, 18, sp.plumeY, f.isEven ? pHi : pCore, 2, 1);
    // Tepe sıçrama damlacıkları (1'er piksel yanlara açılır)
    if (tipY >= 0) {
      final dropOff = (f % 3 == 0) ? 1 : 2;
      _px(canvas, x, y, 18 - dropOff, tipY + 1, pCore);
      _px(canvas, x, y, 19 + dropOff, tipY + 1, pHi);
    }
  } else {
    // L3: Kedi başının üstünden hafif fıskiye tepesi (yüzünü kapatmadan)
    if (f % 3 != 2) {
      _px(canvas, x, y, 18, sp.plumeY - (f % 2), pCore, 2, 1);
    }
  }

  // 2) Parabolik yay boyunca yanlara düşen damlalar.
  for (var k = 0; k < 2; k++) {
    final step = ((f + k * 3) % sp.jetSpread) + 1;
    // L3'te step==1 kedi kulağının yanına denk gelir; step>=2 dışarıda temizdir.
    if (sp.avoidCatHead && step == 1) continue;
    final frac = step / sp.jetSpread;
    final dy = sp.jetTopY + (frac * frac * (sp.jetBotY - sp.jetTopY)).round();
    final colL = step == 1 ? pCore : (step < sp.jetSpread ? pHi : pLt);
    final colR = step == 1 ? pHi : pLt;
    _px(canvas, x, y, 18 - step, dy, colL);
    _px(canvas, x, y, 19 + step, dy, colR);
  }
  // Üst çanağa düşüş köpüğü (yay uçlarında)
  if (f == 2 || f == 5) {
    _px(canvas, x, y, 18 - sp.jetSpread, sp.jetBotY, pCore);
    _px(canvas, x, y, 19 + sp.jetSpread, sp.jetBotY, pHi);
  }

  // 3) L4: Kuğu gagalarından akan parıltılı damlalar.
  if (sp.swanArcs) {
    final idxL = f % _swanArcLeft.length;
    final idxR = (f + 1) % _swanArcRight.length;
    final (lx, ly) = _swanArcLeft[idxL];
    final (rx, ry) = _swanArcRight[idxR];
    _px(canvas, x, y, lx, ly, pCore);
    _px(canvas, x, y, rx, ry, pHi);
  }

  // 4) Kat çanaklarından aşağı akan ince su perdeleri (1 px kayan parlak çizgiler).
  for (var i = 0; i < sp.streams.length; i++) {
    final st = sp.streams[i];
    final off0 = (f + i * 2) % st.len;
    final off1 = (f + i * 2 + (st.len ~/ 2)) % st.len;
    _px(canvas, x, y, st.x, st.topY + off0, pCore);
    if (st.len >= 4) {
      _px(canvas, x, y, st.x, st.topY + off1, pHi);
    }
    // Aralarda koyu akış dokusu (hareket hissini güçlendirir)
    final gap = (off0 + 1) % st.len;
    _px(canvas, x, y, st.x, st.topY + gap, pMd);
  }

  // 5) Su düşüş yerlerinde sıçrama ve küçük halka.
  for (var i = 0; i < sp.splashes.length; i++) {
    final (sx, sy) = sp.splashes[i];
    final phaseHit = (f + i * 3) % 6;
    if (phaseHit == 0 || phaseHit == 1) {
      _px(canvas, x, y, sx - 1, sy, pCore, 3, 1);
    } else if (phaseHit == 2 || phaseHit == 3) {
      // Genişleyen minik halka uçları
      _px(canvas, x, y, sx - 2, sy, pHi);
      _px(canvas, x, y, sx, sy, pLt);
      _px(canvas, x, y, sx + 2, sy, pHi);
    } else {
      _px(canvas, x, y, sx, sy - 1, pCore);
    }
  }

  // 6) Havuz yüzeyinde yavaşça kayan parıltı pikselleri (havuz içinde kalır).
  final slowF = _frame(phase, 3.0, 6);
  final leftSpan = sp.poolLeftMax - sp.poolLeftMin;
  final rightSpan = sp.poolRightMax - sp.poolRightMin;
  final frontSpan = sp.frontMax - sp.frontMin;
  if (leftSpan > 0) {
    final lx = sp.poolLeftMin + (slowF % leftSpan);
    _px(canvas, x, y, lx, sp.poolY, pHi, 2, 1);
  }
  if (rightSpan > 0) {
    final rx = sp.poolRightMax - 1 - ((slowF + 2) % rightSpan);
    _px(canvas, x, y, rx, sp.poolY, pCore);
  }
  if (frontSpan > 1) {
    final fx = sp.frontMin + ((slowF + 4) % (frontSpan - 1));
    _px(canvas, x, y, fx, sp.frontY, slowF.isEven ? pHi : pLt, 2, 1);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 2. KUŞ BANYOSU (birdBath) — 20×24, seviye 1..5
// ═══════════════════════════════════════════════════════════════════════════

class _BirdBathSpec {
  const _BirdBathSpec({
    required this.waterY,
    required this.waterMinX,
    required this.waterMaxX,
    this.upperY,
    this.upperMinX,
    this.upperMaxX,
    this.streams = const [],
  });

  final int waterY, waterMinX, waterMaxX;
  final int? upperY, upperMinX, upperMaxX;
  final List<_StreamSpec> streams;
}

// garden_look_art_decor.dart _paintBirdBath (20×24) koordinatlarından türetildi.
const List<_BirdBathSpec> _birdBathSpecs = [
  // L1: x=6..13, y=13
  _BirdBathSpec(waterY: 13, waterMinX: 6, waterMaxX: 13),
  // L2: alt x=5..14 y=13, üst x=8..11 y=8, akış x=7/12 y=9..12
  _BirdBathSpec(
    waterY: 13,
    waterMinX: 5,
    waterMaxX: 14,
    upperY: 8,
    upperMinX: 8,
    upperMaxX: 11,
    streams: [_StreamSpec(7, 9, 4), _StreamSpec(12, 9, 4)],
  ),
  // L3: x=4..15, y=12
  _BirdBathSpec(waterY: 12, waterMinX: 4, waterMaxX: 15),
  // L4: alt x=4..15 y=12, üst x=7..12 y=7, akış x=6/13 y=8..11
  _BirdBathSpec(
    waterY: 12,
    waterMinX: 4,
    waterMaxX: 15,
    upperY: 7,
    upperMinX: 7,
    upperMaxX: 12,
    streams: [_StreamSpec(6, 8, 4), _StreamSpec(13, 8, 4)],
  ),
  // L5: x=3..16, y=12 (gece parlayan büyülü su)
  _BirdBathSpec(waterY: 12, waterMinX: 3, waterMaxX: 16),
];

// Yan: akış ortada; kemer direği ve yakın kuşlar suyun önünde kalır. Arka
// görünümde su önle aynı yerdedir.
const List<_BirdBathSpec> _birdBathSideSpecs = [
  _BirdBathSpec(waterY: 13, waterMinX: 6, waterMaxX: 13),
  _BirdBathSpec(
    waterY: 13,
    waterMinX: 5,
    waterMaxX: 14,
    upperY: 8,
    upperMinX: 8,
    upperMaxX: 11,
    streams: [_StreamSpec(9, 9, 4), _StreamSpec(10, 9, 4)],
  ),
  _BirdBathSpec(waterY: 12, waterMinX: 12, waterMaxX: 15),
  _BirdBathSpec(
    waterY: 12,
    waterMinX: 9,
    waterMaxX: 15,
    upperY: 7,
    upperMinX: 7,
    upperMaxX: 12,
    streams: [_StreamSpec(9, 8, 4), _StreamSpec(10, 8, 4)],
  ),
  _BirdBathSpec(waterY: 12, waterMinX: 9, waterMaxX: 16),
];

void _paintBirdBathAnim(
  Canvas canvas,
  double x,
  double y,
  int lv,
  int dir,
  double phase,
  GardenTime time,
) {
  if (time.winter) return;

  final sp = (dir == 1 ? _birdBathSideSpecs : _birdBathSpecs)[lv - 1];
  final magic = lv == 5 && time.dark;
  final pCore = magic ? _mCore : (time.dark ? _wDarkCore : _wWhite);
  final pHi = magic ? _mHi : (time.dark ? _wDarkHi : _wHi);
  final pLt = magic ? _mLt : (time.dark ? _wDarkLt : _wLt);

  // Sakin 8 karelik halka/parıltı döngüsü (~5 kare/sn).
  final f = _frame(phase, 5.0, 8);
  final cx = (sp.waterMinX + sp.waterMaxX) ~/ 2;

  // Ara sıra açılan küçük su halkası (kare 0..3) ve kayan parıltı (kare 4..7).
  switch (f) {
    case 0:
      _px(canvas, x, y, cx, sp.waterY, pCore);
    case 1:
      _px(canvas, x, y, cx - 1, sp.waterY, pCore);
      _px(canvas, x, y, cx + 1, sp.waterY, pHi);
    case 2:
      if (cx - 2 >= sp.waterMinX) _px(canvas, x, y, cx - 2, sp.waterY, pHi);
      if (cx + 2 <= sp.waterMaxX) _px(canvas, x, y, cx + 2, sp.waterY, pLt);
    case 3:
      if (cx - 3 >= sp.waterMinX) _px(canvas, x, y, cx - 3, sp.waterY, pLt);
      if (cx + 3 <= sp.waterMaxX) _px(canvas, x, y, cx + 3, sp.waterY, pLt);
    case 4 || 5:
      final gx = sp.waterMinX + 1 + (f - 4);
      if (gx + 1 <= sp.waterMaxX) _px(canvas, x, y, gx, sp.waterY, pHi, 2, 1);
    case 6:
      final gx = sp.waterMaxX - 2;
      if (gx >= sp.waterMinX) _px(canvas, x, y, gx, sp.waterY, pCore);
    default:
      break;
  }

  // İki katlı kuş banyolarında (L2, L4) üst çanaktan damlayan ince su.
  if (sp.streams.isNotEmpty) {
    final sf = _frame(phase, 6.0, 4);
    for (var i = 0; i < sp.streams.length; i++) {
      final st = sp.streams[i];
      final dy = (sf + i * 2) % st.len;
      _px(canvas, x, y, st.x, st.topY + dy, pCore);
    }
    if (sp.upperY != null && sp.upperMinX != null && sp.upperMaxX != null) {
      final ux = sp.upperMinX! + (sf % (sp.upperMaxX! - sp.upperMinX! + 1));
      _px(canvas, x, y, ux, sp.upperY!, pCore);
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 3. FIRILDAK (pinwheel) — 8×16, kanat alanı x=1..6, y=1..6, göbek 3..4, 3..4
// ═══════════════════════════════════════════════════════════════════════════

// Mevsimlik (a, b) çifti — garden_decor_shop.dart _pinwheel ile birebir aynı.
(Color, Color) _pinwheelColors(GardenTime t) {
  if (t.christmas) {
    return (const Color(0xFFD9364A), const Color(0xFF2F8A3A));
  }
  return switch (t.season) {
    GardenSeason.spring => (const Color(0xFFF28AB0), const Color(0xFFF2D04A)),
    GardenSeason.summer => (const Color(0xFFD9483B), const Color(0xFF4F8FD8)),
    GardenSeason.autumn => (const Color(0xFFE0822A), const Color(0xFF9A5A2A)),
    GardenSeason.winter => (const Color(0xFF8FC8F0), const Color(0xFFFFFFFF)),
  };
}

// 4 karelik 6×6 kanat haritası ('.'=göbek/atla, 'a'=renk A, 'A'=açık A,
// 'b'=renk B, 'B'=açık B). Sabit x=1..6, y=1..6 karesinden asla taşmaz.
const List<List<String>> _pinwheelFrames = [
  // Kare 0: 0°
  [
    'AaaBbb',
    'aAabBb',
    'aa..bb',
    'bb..aa',
    'bBbaAa',
    'bbBaaA',
  ],
  // Kare 1: 45° saat yönünde
  [
    'bAAabb',
    'bbAaaB',
    'aB..ba',
    'ab..Ba',
    'BaaAbb',
    'bbaAAb',
  ],
  // Kare 2: 90°
  [
    'BbbAaa',
    'bBbaAa',
    'bb..aa',
    'aa..bb',
    'aAabBb',
    'aaAbbB',
  ],
  // Kare 3: 135° saat yönünde
  [
    'aBBbaa',
    'aaBbbA',
    'bA..ab',
    'ba..Ab',
    'AbbBaa',
    'aabBBa',
  ],
];

const List<(int, int)> _pinwheelHubGlint = [
  (3, 3),
  (4, 3),
  (4, 4),
  (3, 4),
];

// Renkler yalnız mevsim ve gün evresi değiştiğinde yenilenir.
final _bladePalette = <Color>[];
int _bladeKey = -1;

void _paintPinwheelAnim(
  Canvas canvas,
  double x,
  double y,
  int dir,
  double phase,
  GardenTime time,
) {
  final f = _frame(phase, 8.0, 4);
  final key =
      (time.christmas ? GardenSeason.values.length : time.season.index) *
              GardenPhase.values.length +
          time.phase.index;
  if (_bladeKey != key) {
    final (a, b) = _pinwheelColors(time);
    const white = Color(0xFFFFFFFF), black = Color(0xFF000000);
    _bladePalette
      ..clear()
      ..add(time.soft(a))
      ..add(time.soft(Color.lerp(a, white, 0.35)!))
      ..add(time.soft(b))
      ..add(time.soft(Color.lerp(b, white, 0.35)!))
      ..add(time.soft(const Color(0xFFF2D04A)))
      ..add(time.soft(white))
      ..add(time.soft(Color.lerp(a, black, 0.16)!))
      ..add(time.soft(Color.lerp(b, black, 0.16)!));
    _bladeKey = key;
  }

  if (dir == 1) {
    // Kenardan ince çark (x=4..5): kanatlar aşağı kayar, göbek pimi durur.
    for (var dy = 0; dy < 6; dy++) {
      if (dy == 2) continue;
      final isA = ((dy - f + 4) ~/ 2).isEven;
      _pinPaint.color = _bladePalette[isA ? 1 : 3];
      _px(canvas, x, y, 4, 1 + dy, _pinPaint);
      _pinPaint.color = _bladePalette[isA ? 6 : 7];
      _px(canvas, x, y, 5, 1 + dy, _pinPaint);
    }
    return;
  }
  if (dir == 2) {
    // Arkadan ters döner; kanatların koyu sırtı, çubuk (x=3..4) önde.
    final back = _pinwheelFrames[3 - f];
    for (var dy = 0; dy < 6; dy++) {
      for (var dx = 0; dx < 6; dx++) {
        if (dy >= 2 && (dx == 2 || dx == 3)) continue;
        _pinPaint.color = _bladePalette[switch (back[dy].codeUnitAt(dx)) {
          97 => 6, // a
          65 => 0, // A
          98 => 7, // b
          _ => 2, // B
        }];
        _px(canvas, x, y, 1 + dx, 1 + dy, _pinPaint);
      }
    }
    return;
  }

  final grid = _pinwheelFrames[f];
  for (var dy = 0; dy < 6; dy++) {
    final row = grid[dy];
    for (var dx = 0; dx < 6; dx++) {
      final ch = row.codeUnitAt(dx);
      if (ch == 46) continue; // .
      _pinPaint.color = _bladePalette[switch (ch) {
        97 => 0, // a
        65 => 1, // A
        98 => 2, // b
        _ => 3, // B
      }];
      _px(canvas, x, y, 1 + dx, 1 + dy, _pinPaint);
    }
  }

  // Göbek (3..4, 3..4) ve dönen beyaz parıltı noktası.
  _pinPaint.color = _bladePalette[4];
  _px(canvas, x, y, 3, 3, _pinPaint, 2, 2);
  final (hx, hy) = _pinwheelHubGlint[f];
  _pinPaint.color = _bladePalette[5];
  _px(canvas, x, y, hx, hy, _pinPaint);
}

// ═══════════════════════════════════════════════════════════════════════════
// 4. ŞİŞME HAVUZ (kiddiePool) — 26×12, su elipsi ~(13, 5.6, rx=8.8, ry=2.6)
//    Ördek: x=16..19, y=4..6 (asla üstüne çizilmez!)
// ═══════════════════════════════════════════════════════════════════════════

// (dx, dy, genişlik) — ördeğin solundaki/altındaki güvenli su yüzeyi
const List<(int, int, int)> _poolShimmerA = [
  (7, 4, 2),
  (8, 4, 3),
  (9, 4, 2),
  (10, 4, 2),
  (9, 4, 3),
  (8, 4, 2),
];

const List<(int, int, int)> _poolShimmerB = [
  (11, 6, 2),
  (10, 6, 3),
  (9, 6, 2),
  (8, 6, 2),
  (9, 6, 3),
  (10, 6, 2),
];

const List<(int, int)> _poolDuckRipple = [
  (13, 7),
  (14, 7),
  (15, 7),
  (16, 7),
  (15, 7),
  (14, 7),
];

void _paintKiddiePoolAnim(
  Canvas canvas,
  double x,
  double y,
  int dir,
  double phase,
  GardenTime time,
) {
  if (time.winter) return;

  final pCore = time.dark ? _wDarkCore : _wWhite;
  final pHi = time.dark ? _wDarkHi : _wHi;
  final pLt = time.dark ? _wDarkLt : _wLt;

  final f = _frame(phase, 4.0, 6);
  final (ax, ay, aw) = _poolShimmerA[f];
  final (bx, by, bw) = _poolShimmerB[f];
  final (rx, ry) = _poolDuckRipple[f];

  // Ördek yanda ortada (x=11..14), arkada solda (x=7..10): parıltılar
  // onun dışında kalan suya kayar.
  final sa = dir == 1 ? -2 : (dir == 2 ? 7 : 0), sb = dir == 2 ? 5 : 0;
  _px(canvas, x, y, ax + sa, ay, pHi, aw, 1);
  _px(canvas, x, y, bx + sb, by, pLt, bw, 1);
  _px(canvas, x, y, rx, ry, f.isEven ? pCore : pHi, 2, 1);
  if (f == 1 || f == 4) {
    _px(canvas, x, y, 20, 5, pHi);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 5. ATEŞ ÇUKURU (firePit) — 26×22, seviye 1..5
//    Alev titreşimi ve yukarı yükselen minik kıvılcımlar (kışın da yanar).
// ═══════════════════════════════════════════════════════════════════════════

class _FireSpec {
  const _FireSpec(this.baseY, this.topY, this.minSparkY, this.sparkSideOnly);
  final int baseY, topY, minSparkY;
  final bool sparkSideOnly;
}

// garden_look_art_decor.dart _paintFirePit (26×22) koordinatlarından türetildi.
const List<_FireSpec> _fireSpecs = [
  _FireSpec(16, 11, 7, false), // L1: drawFlame(13, 16, 6, 2)
  _FireSpec(15, 9, 5, false), // L2: drawFlame(13, 15, 7, 3)
  _FireSpec(15, 10, 9, false), // L3: taş kemer içi (y>=9, kemer üstüne taşmaz)
  _FireSpec(12, 7, 4, false), // L4: demir çubuk altı, marshmallow arası
  _FireSpec(11, 6, 3, true), // L5: üstte kalp kıvılcımları, yanlarda ışıltı
];

// Yan L3: alev ocağın sağdaki ağzında (kayma +3), kemerin altında kalır.
const _fireSide3 = _FireSpec(15, 11, 11, false);
// Arka L4: çaydanlığın altında, kıvılcım ona değmez.
const _fireBack4 = _FireSpec(12, 8, 8, false);

void _paintFirePitAnim(
  Canvas canvas,
  double x,
  double y,
  int lv,
  int dir,
  double phase,
  GardenTime time,
) {
  final f = _frame(phase, 8.0, 6);
  if (lv == 3 && dir == 2) {
    // Arkadan alev görünmez; baca ağzında yalnız kor ışığı oynar.
    _px(canvas, x, y, 12 + (f % 2), 5, f.isEven ? _fOrange : _fEmber);
    return;
  }
  final sp = lv == 3 && dir == 1
      ? _fireSide3
      : (lv == 4 && dir == 2 ? _fireBack4 : _fireSpecs[lv - 1]);
  if (lv == 3 && dir == 1) x += 3;

  // Alev ucunun sağa/sola hafif titreşimi
  final sway = switch (f) {
    0 || 3 => 0,
    1 || 2 => -1,
    _ => 1,
  };
  final midY = (sp.baseY + sp.topY) ~/ 2;

  // Parlak çekirdek titreşimi
  _px(canvas, x, y, 13, sp.baseY - 1 - (f % 2), _fCore);
  _px(canvas, x, y, 12 + (f % 2), midY, _fYellow, 2, 1);

  // Alev dilinin üst ucu
  final tipY = sp.topY - (f % 2 == 0 ? 1 : 0);
  if (tipY >= sp.minSparkY && !sp.sparkSideOnly) {
    _px(canvas, x, y, 13 + sway, tipY, f.isEven ? _fOrange : _fYellow);
  } else if (sp.sparkSideOnly) {
    _px(canvas, x, y, 12 + sway, sp.topY, _fYellow, 2, 1);
  }

  // Yükselen minik kıvılcımlar (L3'te kemer içinde kalır, L4'te marshmallow
  // arasında, L5'te kalp kıvılcımlarının iki yanında pembe/altın ışıltı).
  if (sp.sparkSideOnly) {
    final sy1 = 7 - (f % 4);
    final sy2 = 6 - ((f + 2) % 4);
    _px(canvas, x, y, 8 + (f % 2), sy1, time.dark ? _fRoseSpark : _fEmber);
    _px(canvas, x, y, 18 - (f % 2), sy2, _fEmber);
  } else {
    final span = sp.topY - sp.minSparkY;
    final sparkY = span <= 1 ? sp.minSparkY : sp.topY - 1 - (f % span);
    if (sparkY >= sp.minSparkY) {
      final sparkX = lv == 4 ? 13 + (f.isEven ? 0 : -1) : 12 + (f % 3);
      _px(canvas, x, y, sparkX, sparkY, time.dark ? _fCore : _fEmber);
    }
  }
}
