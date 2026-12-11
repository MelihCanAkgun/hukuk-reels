// Aşk Bahçesi yükseltme rozetleri: yükseltilebilir eşyaların üstünde zıplayan
// yeşil yükseltme oku ve en yüksek düzey eşyalar için minik altın yıldız.
//
// Herkese açık API: [kUpArrowW], [kUpArrowH], [kUpArrowFrames], [paintUpArrow],
// [kMaxStarW], [kMaxStarH], [paintMaxStar].

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_px.dart';

/// Yeşil yükseltme oku piksel boyutları ve kare sayısı.
const int kUpArrowW = 7;
const int kUpArrowH = 8;
const int kUpArrowFrames = 2;

/// En yüksek düzey altın yıldızı piksel boyutları.
const int kMaxStarW = 7;
const int kMaxStarH = 7;

// ── Yükseltme oku paleti (kar beyazı ve yeşil çim üstünde seçilir) ──

const _arrowOut = Color(0xFF1F3A14);
const _arrowDk = Color(0xFF3E9E29);
const _arrow = Color(0xFF7CDB4F);
const _arrowBr = Color(0xFF98EE6B);
const _arrowLt = Color(0xFFBEF98A);
const _arrowHi = Color(0xFFEBFFC0);
const _arrowGlint = Color(0xFFF9FFEE);

// ── Altın yıldız paleti ──

const _starOut = Color(0xFF3B2416);
const _starDk = Color(0xFFE09D1E);
const _star = Color(0xFFFFD238);
const _starHi = Color(0xFFFFF6B0);
const _starGlint = Color(0xFFFFFFFF);

int _mod(int n, int m) => ((n % m) + m) % m;

/// 7×8 yeşil yükseltme oku (Clash of Clans esintili).
///
/// [frame] 0..1 iki karelik zıplama ve parlama verir:
/// - Kare 0: alt konumda (y=1..7), canlı yeşil başlık, keskin kanat çentiği ve
///   düz tabanlı gövde.
/// - Kare 1: 1 piksel yukarı sıçrar (y=0..6) ve tepeden gövdeye doğru parıldar.
PixelCanvas paintUpArrow(int frame) {
  final px = GPx.size(kUpArrowW, kUpArrowH);
  final f = _mod(frame, kUpArrowFrames);
  final dy = f == 0 ? 1 : 0;

  if (f == 0) {
    // Sivri ok başlığı (genişlik 1, 3, 5).
    px.p(3, dy + 1, _arrowHi);
    px.p(2, dy + 2, _arrowLt);
    px.p(3, dy + 2, _arrow);
    px.p(4, dy + 2, _arrowDk);
    px.p(1, dy + 3, _arrowLt);
    px.r(2, dy + 3, 3, 1, _arrow);
    px.p(5, dy + 3, _arrowDk);

    // İnce dikey sap (keskin kanat çentiği ve canlı gövde parlaklığı).
    px.p(3, dy + 4, _arrowBr);
    px.p(3, dy + 5, _arrow);
  } else {
    // Kare 1: 1 piksel yukarıda ve daha parlak ışıltıyla.
    px.p(3, dy + 1, _arrowGlint);
    px.p(2, dy + 2, _arrowHi);
    px.p(3, dy + 2, _arrowLt);
    px.p(4, dy + 2, _arrow);
    px.p(1, dy + 3, _arrowHi);
    px.p(2, dy + 3, _arrowLt);
    px.r(3, dy + 3, 2, 1, _arrowBr);
    px.p(5, dy + 3, _arrow);

    px.p(3, dy + 4, _arrowHi);
    px.p(3, dy + 5, _arrowBr);
  }

  px.outline(_arrowOut);
  // Sap tabanını düzleştir (elmas değil, net ok silueti).
  px.p(2, dy + 6, _arrowOut);
  px.p(4, dy + 6, _arrowOut);
  return px.c;
}

/// 7×7 en yüksek düzey altın yıldızı.
///
/// Koyu dış hatla hem kar beyazında hem yeşil çimde net görünür; dört köşe
/// saydamdır.
PixelCanvas paintMaxStar() {
  final px = GPx.size(kMaxStarW, kMaxStarH);

  // 5 köşeli altın yıldız dolgusu (dış hatla y=1..6; tabana yakın ve dengeli).
  // Üst uç.
  px.p(3, 2, _starHi);
  // Yatay kollar.
  px.p(1, 3, _starHi);
  px.p(2, 3, _starGlint);
  px.p(3, 3, _starHi);
  px.p(4, 3, _star);
  px.p(5, 3, _starDk);
  // Orta gövde.
  px.p(2, 4, _star);
  px.p(3, 4, _star);
  px.p(4, 4, _star);
  // İki alt bacak (kollardan dar, ortada çentik; ikisi de altın okunur).
  px.p(2, 5, _star);
  px.p(4, 5, _starDk);

  px.outline(_starOut);
  return px.c;
}
