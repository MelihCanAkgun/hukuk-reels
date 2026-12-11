import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_px.dart';
import 'garden_time.dart';

/// Aşk Bahçesi kara canlıları: sevimli tavşan ve kızıl sincap piksel çizimleri.
///
/// Tüm kareler sağa bakar (oyun gerektiğinde yatay aynalar), üstten-soldan
/// ışıklıdır, `t.soft` gün/mevsim gölgelemesi ve 1 piksellik koyu kahve dış
/// hat (`0xFF3B2416`) kullanır.

// ── Ortak palet ──

const _k = Color(0xFF3B2416);
const _eye = Color(0xFF1E120C);

const _acornCap = Color(0xFF6F4424);
const _acornCapHi = Color(0xFF96633A);
const _acornNut = Color(0xFFDEA852);
const _acornHi = Color(0xFFF6CE7A);

int _mod(int v, int n) => ((v % n) + n) % n;

// ── 1. Tavşan ──

/// Tavşan boyutu (12×11), zemin temas noktası (6, 10) ve kare sayısı (6).
const int kBunnyW = 12, kBunnyH = 11;
const (int, int) kBunnyAnchor = (6, 10);
const int kBunnyFrames = 6;

typedef _BunnyPal = ({
  Color hi,
  Color mid,
  Color lo,
  Color dp,
  Color belly,
  Color bellyLo,
  Color tailHi,
  Color tail,
  Color earIn,
  Color earTip,
  Color nose,
  Color cheek,
});

/// İlkbahar/yaz/sonbahar: sıcak gri-kahve kürk, krem karın, pamuk kuyruk.
const _BunnyPal _bunnyWarm = (
  hi: Color(0xFFCBB69C),
  mid: Color(0xFFA28A72),
  lo: Color(0xFF79634F),
  dp: Color(0xFF5A4839),
  belly: Color(0xFFF6ECD8),
  bellyLo: Color(0xFFD8C5A8),
  tailHi: Color(0xFFFFFFFF),
  tail: Color(0xFFE8DFD0),
  earIn: Color(0xFFEBA2AE),
  earTip: Color(0xFF8C745E),
  nose: Color(0xFFF090A4),
  cheek: Color(0xFFF2ADA8),
);

/// Kış: karda okunaklı beyaz kar tavşanı kürkü, açık gri-mavi gölgeleme,
/// koyu kulak uçları ve pembe kulak içi.
const _BunnyPal _bunnyWinter = (
  hi: Color(0xFFFFFFFF),
  mid: Color(0xFFF4F8FD),
  lo: Color(0xFFC0D2EA),
  dp: Color(0xFF93ABC9),
  belly: Color(0xFFFFFFFF),
  bellyLo: Color(0xFFCCDCF0),
  tailHi: Color(0xFFFFFFFF),
  tail: Color(0xFFD2E0F2),
  earIn: Color(0xFFF698B0),
  earTip: Color(0xFF66585A),
  nose: Color(0xFFF48BA4),
  cheek: Color(0xFFF8B0C2),
);

/// Sağa bakan sevimli tavşan (12×11); zemin teması (6, 10).
///
/// [frame]:
/// - 0: oturma (ekmek duruşu, kulaklar dik)
/// - 1: oturma + kulak seyirmesi (bir kulak bükük)
/// - 2: zıplama çömelmesi (sıkışmış yaylı duruş)
/// - 3: havada zıplama (uzun gerili, bacaklar geride; y=10 üstünde)
/// - 4: ot kemirme (baş aşağıda, pembe yanak)
/// - 5: arka ayaklarda tetikte duruş (uzun siluet)
PixelCanvas paintBunny(int frame, GardenTime t) {
  final px = GPx.size(kBunnyW, kBunnyH, t.soft);
  final f = _mod(frame, kBunnyFrames);
  final p = t.winter ? _bunnyWinter : _bunnyWarm;

  switch (f) {
    case 0:
      _bunnySit(px, p, earTwitch: false);
    case 1:
      _bunnySit(px, p, earTwitch: true);
    case 2:
      _bunnyCrouch(px, p);
    case 3:
      _bunnyAirborne(px, p);
    case 4:
      _bunnyNibble(px, p);
    default:
      _bunnyAlert(px, p);
  }

  return px.c;
}

/// Kare 0 ve 1: ekmek oturuşu (kulaklar dik veya arka kulak yana bükük).
void _bunnySit(GPx px, _BunnyPal p, {required bool earTwitch}) {
  // Kulaklar.
  if (!earTwitch) {
    // Arka kulak dik.
    px.p(5, 1, p.earTip);
    px.p(5, 2, p.lo);
    px.p(5, 3, p.dp);
    px.p(6, 3, p.lo);
  } else {
    // Arka kulak geriye yatay bükülmüş (temiz kıvrımlı kulak seyirmesi).
    px.p(3, 2, p.earTip);
    px.p(4, 2, p.lo);
    px.p(5, 2, p.lo);
    px.p(5, 3, p.dp);
    px.p(6, 3, p.lo);
  }
  // Ön kulak dik ve pembe içli.
  px.p(7, 1, p.earTip);
  px.p(7, 2, p.hi);
  px.p(8, 2, p.earIn);
  px.p(7, 3, p.mid);
  px.p(8, 3, p.earIn);

  // Baş.
  px.r(6, 4, 2, 1, p.hi);
  px.p(8, 4, p.mid);
  px.r(6, 5, 4, 1, p.mid);
  px.r(6, 6, 3, 1, p.mid);
  px.p(9, 6, p.belly);
  px.p(10, 6, p.nose);
  px.r(7, 7, 2, 1, p.belly);
  px.p(9, 7, p.bellyLo);
  if (earTwitch) {
    px.p(8, 6, p.cheek);
  }

  // Yuvarlak gövde (ekmek duruşu).
  px.r(3, 5, 3, 1, p.hi);
  px.p(3, 6, p.hi);
  px.r(4, 6, 2, 1, p.mid);
  px.p(3, 7, p.lo);
  px.p(4, 7, p.mid);
  px.r(5, 7, 2, 1, p.lo);
  px.p(3, 8, p.lo);
  px.p(4, 8, p.mid);
  px.r(5, 8, 2, 1, p.lo);
  px.p(7, 8, p.belly);
  px.p(8, 8, p.bellyLo);

  // Pamuk kuyruk.
  px.r(1, 6, 2, 1, p.tailHi);
  px.r(1, 7, 2, 1, p.tail);

  // Arka ayak ve ön pati (dış hat y=10 zeminine oturur).
  px.p(3, 9, p.bellyLo);
  px.p(4, 9, p.belly);
  px.p(5, 9, p.lo);
  px.p(7, 9, p.belly);
  px.p(8, 9, p.bellyLo);

  px.outline(_k);
  px.p(8, 5, _eye);
}

/// Kare 2: zıplama öncesi çömelme (alçak, yaylı gövde ve geriye yatık kulaklar).
void _bunnyCrouch(GPx px, _BunnyPal p) {
  // Geriye düzgünce yatık kulaklar.
  px.p(4, 3, p.earTip);
  px.r(5, 3, 2, 1, p.hi);
  px.p(4, 4, p.earTip);
  px.p(5, 4, p.lo);
  px.p(6, 4, p.earIn);
  px.p(7, 4, p.mid);

  // Alçalmış baş.
  px.r(6, 5, 2, 1, p.hi);
  px.r(8, 5, 2, 1, p.mid);
  px.r(6, 6, 4, 1, p.mid);
  px.r(6, 7, 2, 1, p.mid);
  px.r(8, 7, 2, 1, p.belly);
  px.p(10, 7, p.nose);
  px.r(7, 8, 2, 1, p.belly);
  px.p(9, 8, p.bellyLo);

  // Sıkışmış gövde ve dolgun pamuk kuyruk.
  px.r(3, 6, 3, 1, p.hi);
  px.r(1, 7, 2, 1, p.tailHi);
  px.r(3, 7, 2, 1, p.mid);
  px.p(5, 7, p.lo);
  px.r(1, 8, 2, 1, p.tail);
  px.r(3, 8, 2, 1, p.lo);
  px.p(5, 8, p.dp);
  px.p(6, 8, p.lo);

  // Yere basan arka ve ön ayaklar (dış hat y=10).
  px.p(3, 9, p.bellyLo);
  px.p(4, 9, p.belly);
  px.p(5, 9, p.lo);
  px.p(7, 9, p.belly);
  px.r(8, 9, 2, 1, p.bellyLo);

  px.outline(_k);
  px.p(8, 6, _eye);
}

/// Kare 3: havada zıplama (uzun gerilmiş gövde, arka bacaklar geriye açık).
void _bunnyAirborne(GPx px, _BunnyPal p) {
  // Rüzgârda geriye uzanan kulaklar.
  px.p(4, 1, p.earTip);
  px.r(5, 1, 2, 1, p.hi);
  px.p(5, 2, p.lo);
  px.p(6, 2, p.earIn);

  // İleri uzanmış baş.
  px.r(7, 2, 2, 1, p.hi);
  px.p(9, 2, p.mid);
  px.r(7, 3, 3, 1, p.mid);
  px.p(7, 4, p.mid);
  px.r(8, 4, 2, 1, p.belly);
  px.p(10, 4, p.nose);

  // Gerili uzun sırt, üstte pamuk kuyruk (arka ayaktan net ayrılmış) ve karın.
  px.r(1, 3, 2, 1, p.tailHi);
  px.r(3, 3, 3, 1, p.hi);
  px.p(6, 3, p.mid);
  px.p(2, 4, p.tail);
  px.r(3, 4, 3, 1, p.mid);
  px.p(6, 4, p.lo);
  px.r(3, 5, 2, 1, p.lo);
  px.r(5, 5, 2, 1, p.belly);
  px.r(7, 5, 2, 1, p.bellyLo);
  px.p(9, 5, p.belly);

  // Geriye tekmeleyen arka bacaklar ve öne uzanan ön patiler (en alt piksel y=8).
  px.p(1, 6, p.belly);
  px.p(2, 6, p.bellyLo);
  px.p(3, 6, p.lo);
  px.p(1, 7, p.bellyLo);
  px.p(8, 6, p.bellyLo);
  px.r(9, 6, 2, 1, p.belly);

  px.outline(_k);
  px.p(8, 3, _eye);
}

/// Kare 4: ot kemirme (baş yere eğik, yuvarlak sırt, tombul pembe yanak).
void _bunnyNibble(GPx px, _BunnyPal p) {
  // İki ayrı öne eğilmiş kulak (arada 1px dış hat ayrımı).
  px.p(5, 2, p.earTip);
  px.p(5, 3, p.lo);
  px.p(5, 4, p.dp);
  px.p(7, 2, p.earTip);
  px.p(7, 3, p.hi);
  px.p(8, 3, p.earIn);
  px.p(7, 4, p.mid);
  px.p(8, 4, p.earIn);

  // Yüksek yuvarlak sırt ve pamuk kuyruk.
  px.r(3, 5, 3, 1, p.hi);
  px.p(6, 5, p.mid);
  px.r(1, 6, 2, 1, p.tailHi);
  px.p(3, 6, p.hi);
  px.r(4, 6, 3, 1, p.mid);
  px.r(1, 7, 2, 1, p.tail);
  px.p(3, 7, p.lo);
  px.p(4, 7, p.mid);
  px.p(5, 7, p.lo);
  px.p(3, 8, p.lo);
  px.p(4, 8, p.mid);
  px.r(5, 8, 2, 1, p.lo);

  // Yere eğilmiş baş, tombul pembe yanak ve ot hizasında burun.
  px.p(7, 6, p.hi);
  px.r(8, 6, 2, 1, p.mid);
  px.r(6, 7, 4, 1, p.mid);
  px.p(7, 8, p.mid);
  px.p(8, 8, p.cheek);
  px.r(9, 8, 2, 1, p.belly);
  px.p(8, 9, p.bellyLo);
  px.p(9, 9, p.belly);
  px.p(10, 9, p.nose);

  // Ayaklar (dış hat y=10).
  px.p(3, 9, p.bellyLo);
  px.p(4, 9, p.belly);
  px.p(5, 9, p.lo);
  px.p(7, 9, p.belly);

  px.outline(_k);
  px.p(8, 7, _eye);
}

/// Kare 5: arka ayaklar üzerinde tetikte dik duruş (uzun ince siluet).
void _bunnyAlert(GPx px, _BunnyPal p) {
  // İki uzun dik kulak (arada 1px dış hat boşluğu).
  px.p(5, 1, p.earTip);
  px.p(5, 2, p.lo);
  px.p(7, 1, p.earTip);
  px.p(7, 2, p.hi);
  px.p(8, 2, p.earIn);

  // Yüksekte tetikte baş (çene girintisi belirgin).
  px.r(5, 3, 2, 1, p.hi);
  px.r(7, 3, 2, 1, p.mid);
  px.p(5, 4, p.hi);
  px.r(6, 4, 4, 1, p.mid);
  px.r(5, 5, 2, 1, p.mid);
  px.r(7, 5, 2, 1, p.belly);
  px.p(9, 5, p.nose);

  // Dik gövde, açık krem karın ve göğüs önünde kıvrık ön patiler.
  px.p(4, 6, p.hi);
  px.r(5, 6, 2, 1, p.mid);
  px.p(7, 6, p.belly);
  px.r(2, 7, 2, 1, p.tailHi);
  px.r(4, 7, 2, 1, p.mid);
  px.r(6, 7, 2, 1, p.belly);
  px.p(8, 7, p.bellyLo);
  px.r(2, 8, 2, 1, p.tail);
  px.p(4, 8, p.lo);
  px.p(5, 8, p.mid);
  px.p(6, 8, p.lo);
  px.p(7, 8, p.bellyLo);

  // Yere sağlam basan uzun arka ayaklar (dış hat y=10).
  px.p(4, 9, p.lo);
  px.r(5, 9, 3, 1, p.belly);
  px.p(8, 9, p.bellyLo);

  px.outline(_k);
  px.p(8, 4, _eye);
}

// ── 2. Kızıl Sincap ──

/// Sincap boyutu (12×12), zemin temas noktası (6, 11) ve kare sayısı (6).
const int kSquirrelW = 12, kSquirrelH = 12;
const (int, int) kSquirrelAnchor = (6, 11);
const int kSquirrelFrames = 6;

typedef _SquirrelPal = ({
  Color hi,
  Color mid,
  Color lo,
  Color dp,
  Color tuft,
  Color belly,
  Color bellyLo,
  Color cheek,
});

/// İlkbahar/yaz/sonbahar: canlı pas kızılı kürk, krem karın, kulak püskülleri.
const _SquirrelPal _squirrelRed = (
  hi: Color(0xFFF49246),
  mid: Color(0xFFD95E26),
  lo: Color(0xFFA63F18),
  dp: Color(0xFF752810),
  tuft: Color(0xFFC2481B),
  belly: Color(0xFFFFF4DC),
  bellyLo: Color(0xFFE0C8A4),
  cheek: Color(0xFFF6AE78),
);

/// Kış: hafif grileşmiş/koyulaşmış kış kürkü ve daha belirgin büyük kulak püskülleri.
const _SquirrelPal _squirrelWinter = (
  hi: Color(0xFFC89179),
  mid: Color(0xFF9C6655),
  lo: Color(0xFF704A40),
  dp: Color(0xFF52352E),
  tuft: Color(0xFF844B3C),
  belly: Color(0xFFF5F1E8),
  bellyLo: Color(0xFFCBC3B6),
  cheek: Color(0xFFD8A48E),
);

/// Sağa bakan sevimli kızıl sincap (12×12); zemin teması (6, 11).
///
/// [frame]:
/// - 0: dik oturma, palamut tutma (sırta kıvrık kabarık kuyruk)
/// - 1: palamut kemirme (patiler ağızda, şişkin yanak)
/// - 2: koşu A (gövde uzun, kuyruk geriye düz uzanmış)
/// - 3: koşu B (bacaklar toplu, kuyruk dalgalı yukarıda)
/// - 4: tetikte (dik duruş, S biçimli kuyruk sallaması)
/// - 5: kazma/gömme (baş yerde, ön patiler toprakta, kuyruk dik)
PixelCanvas paintSquirrel(int frame, GardenTime t) {
  final px = GPx.size(kSquirrelW, kSquirrelH, t.soft);
  final f = _mod(frame, kSquirrelFrames);
  final winter = t.winter;
  final p = winter ? _squirrelWinter : _squirrelRed;

  switch (f) {
    case 0:
      _squirrelSit(px, p, winter, nibbling: false);
    case 1:
      _squirrelSit(px, p, winter, nibbling: true);
    case 2:
      _squirrelRunA(px, p, winter);
    case 3:
      _squirrelRunB(px, p, winter);
    case 4:
      _squirrelAlert(px, p, winter);
    default:
      _squirrelDig(px, p, winter);
  }

  return px.c;
}

/// Kare 0 ve 1: dik oturup palamut tutma / ağzına götürüp kemirme.
void _squirrelSit(GPx px, _SquirrelPal p, bool winter,
    {required bool nibbling}) {
  // Sırta kıvrılan büyük kabarık kuyruk (x=1..3; kulakla arasında temiz boşluk).
  if (!nibbling) {
    px.r(2, 1, 2, 1, p.hi);
    px.r(1, 2, 2, 1, p.hi);
    px.p(3, 2, p.mid);
    px.p(1, 3, p.hi);
    px.p(2, 3, p.mid);
    px.p(3, 3, p.lo);
    px.p(1, 4, p.hi);
    px.p(2, 4, p.mid);
    px.p(3, 4, p.lo);
    px.r(1, 5, 2, 1, p.mid);
    px.p(3, 5, p.lo);
    px.p(1, 6, p.mid);
    px.r(2, 6, 2, 1, p.lo);
    px.p(1, 7, p.mid);
    px.p(2, 7, p.lo);
    px.p(3, 7, p.dp);
    px.r(2, 8, 2, 1, p.lo);
  } else {
    // Kemirirken kuyruk hafif öne-yukarı canlı kıvrılır.
    px.r(1, 1, 2, 1, p.hi);
    px.r(1, 2, 2, 1, p.hi);
    px.p(3, 2, p.mid);
    px.r(1, 3, 2, 1, p.hi);
    px.p(3, 3, p.mid);
    px.p(1, 4, p.hi);
    px.p(2, 4, p.mid);
    px.p(3, 4, p.lo);
    px.r(1, 5, 2, 1, p.mid);
    px.p(3, 5, p.lo);
    px.p(1, 6, p.mid);
    px.r(2, 6, 2, 1, p.lo);
    px.p(2, 7, p.lo);
    px.p(3, 7, p.dp);
    px.r(2, 8, 2, 1, p.lo);
  }

  // Sivri kulak ve kulak püskülü (kışın 1px daha uzun ve gür).
  px.p(6, 2, winter ? p.mid : p.tuft);
  if (winter) {
    px.p(6, 1, p.tuft);
    px.p(7, 1, p.tuft);
  }

  // Yuvarlak baş ve sevimli burun ucu.
  px.r(6, 3, 2, 1, p.hi);
  px.p(8, 3, p.mid);
  px.p(5, 4, p.hi);
  px.r(6, 4, 3, 1, p.mid);
  px.p(9, 4, p.hi);
  px.r(5, 5, 4, 1, p.mid);
  if (nibbling) {
    // Kemirirken şişkin yanak.
    px.p(7, 5, p.cheek);
    px.p(8, 5, p.cheek);
  }

  // Dik gövde ve krem karın.
  px.r(4, 6, 3, 1, p.mid);
  px.p(7, 6, p.belly);
  px.r(4, 7, 2, 1, p.mid);
  px.r(6, 7, 2, 1, p.belly);
  px.r(4, 8, 2, 1, p.mid);
  px.p(6, 8, p.lo);
  px.p(7, 8, p.belly);
  px.p(4, 9, p.lo);
  px.p(5, 9, p.mid);
  px.p(6, 9, p.lo);
  px.p(7, 9, p.bellyLo);

  // Ön patiler ve palamut.
  if (!nibbling) {
    // Göğüs/karın önünde aşağıda palamut tutuyor.
    px.p(8, 8, p.hi);
    px.p(8, 9, p.mid);
    px.p(9, 7, _acornCapHi);
    px.p(10, 7, _acornCap);
    px.p(9, 8, _acornHi);
    px.p(10, 8, _acornNut);
    px.p(9, 9, _acornNut);
  } else {
    // Patiler ağzına kalkmış, palamutu burnunun altında kemiriyor.
    px.p(8, 6, p.hi);
    px.p(8, 7, p.mid);
    px.p(9, 5, _acornHi);
    px.p(10, 5, _acornCapHi);
    px.p(9, 6, _acornNut);
    px.p(10, 6, _acornCap);
    px.p(9, 7, _acornNut);
  }

  // Yere basan arka ayaklar (dış hat y=11).
  px.r(4, 10, 2, 1, p.lo);
  px.r(6, 10, 2, 1, p.mid);

  px.outline(_k);
  px.p(7, 4, _eye);
}

/// Kare 2: koşu A (gövde uzun gerilmiş, kabarık kuyruk geriye akıyor, adımlar geniş).
void _squirrelRunA(GPx px, _SquirrelPal p, bool winter) {
  // Geriye uzun ve yatay akan kabarık kuyruk.
  px.r(1, 5, 3, 1, p.hi);
  px.p(1, 6, p.hi);
  px.r(2, 6, 3, 1, p.mid);
  px.r(1, 7, 3, 1, p.lo);

  // Kulak ve püskül (kışın daha büyük).
  px.p(7, 4, winter ? p.mid : p.tuft);
  if (winter) {
    px.p(7, 3, p.tuft);
    px.p(6, 3, p.tuft);
  }

  // Uzun alçak sırt ve ileri uzanan sivri burunlu baş.
  px.r(7, 5, 2, 1, p.hi);
  px.r(4, 6, 3, 1, p.hi);
  px.r(7, 6, 3, 1, p.mid);
  px.p(10, 6, p.hi);
  px.r(4, 7, 5, 1, p.mid);
  px.p(9, 7, p.belly);

  // Krem karın.
  px.p(4, 8, p.mid);
  px.r(5, 8, 4, 1, p.belly);

  // Geniş adım: arka bacak geriye, ön bacak ileriye tam açık (dış hat y=11).
  px.p(3, 8, p.lo);
  px.p(2, 9, p.lo);
  px.p(3, 9, p.mid);
  px.p(8, 9, p.mid);
  px.p(9, 9, p.hi);
  px.r(2, 10, 2, 1, p.lo);
  px.r(9, 10, 2, 1, p.mid);

  px.outline(_k);
  px.p(8, 6, _eye);
}

/// Kare 3: koşu B (yaylı kambur sıçrayış, bacaklar altta toplu, kuyruk dalgalı yukarıda).
void _squirrelRunB(GPx px, _SquirrelPal p, bool winter) {
  // Yukarı dalgalanan büyük kabarık kuyruk.
  px.r(1, 2, 3, 1, p.hi);
  px.r(1, 3, 2, 1, p.hi);
  px.p(3, 3, p.mid);
  px.p(1, 4, p.hi);
  px.p(2, 4, p.mid);
  px.p(3, 4, p.lo);
  px.p(2, 5, p.mid);
  px.p(3, 5, p.lo);
  px.p(3, 6, p.lo);

  // Kulak ve püskül (kışın daha uzun).
  px.p(7, 3, winter ? p.mid : p.tuft);
  if (winter) {
    px.p(7, 2, p.tuft);
    px.p(6, 2, p.tuft);
  }

  // Kamburumsu yaylı sırt ve öne bakan sivri burunlu baş.
  px.r(7, 4, 2, 1, p.hi);
  px.r(4, 5, 3, 1, p.hi);
  px.r(7, 5, 3, 1, p.mid);
  px.p(10, 5, p.hi);
  px.r(4, 6, 5, 1, p.mid);
  px.p(9, 6, p.belly);

  // Toplanmış gövde ve krem karın.
  px.r(4, 7, 2, 1, p.mid);
  px.r(6, 7, 3, 1, p.belly);
  px.p(4, 8, p.lo);
  px.p(5, 8, p.mid);
  px.r(6, 8, 2, 1, p.bellyLo);
  px.p(8, 8, p.mid);

  // Karın altında sıkıca toplanan arka ve ön patiler (dış hat y=11).
  px.p(4, 9, p.lo);
  px.p(5, 9, p.mid);
  px.p(7, 9, p.mid);
  px.p(8, 9, p.lo);
  px.p(5, 10, p.lo);
  px.p(7, 10, p.mid);

  px.outline(_k);
  px.p(8, 5, _eye);
}

/// Kare 4: tetikte dik duruş ve belirgin S biçimli kuyruk sallaması.
void _squirrelAlert(GPx px, _SquirrelPal p, bool winter) {
  // Belirgin S biçimli kuyruk: tepe sola kıvrık -> içe kavis -> alta dışa -> sağrı.
  px.r(1, 1, 2, 1, p.hi);
  px.p(2, 2, p.hi);
  px.p(3, 2, p.mid);
  px.p(3, 3, p.hi);
  px.p(4, 3, p.mid);
  px.p(2, 4, p.hi);
  px.p(3, 4, p.mid);
  px.p(4, 4, p.lo);
  px.p(1, 5, p.hi);
  px.p(2, 5, p.mid);
  px.p(3, 5, p.lo);
  px.p(1, 6, p.mid);
  px.p(2, 6, p.lo);
  px.r(2, 7, 2, 1, p.lo);
  px.p(4, 7, p.dp);

  // Dik kulak ve püskül (kışın daha belirgin ve büyük).
  px.p(7, 2, winter ? p.mid : p.tuft);
  if (winter) {
    px.p(7, 1, p.tuft);
    px.p(6, 1, p.tuft);
  }

  // Yüksekte tetikte baş (sivri sevimli burun, temiz çene girintisi).
  px.r(7, 3, 2, 1, p.hi);
  px.p(6, 4, p.hi);
  px.r(7, 4, 2, 1, p.mid);
  px.p(9, 4, p.hi);
  px.r(6, 5, 3, 1, p.mid);

  // Dik ince gövde, açık krem karın, göğüste kıvrık patiler.
  px.r(5, 6, 2, 1, p.mid);
  px.r(7, 6, 2, 1, p.belly);
  px.p(9, 6, p.hi);
  px.r(5, 7, 2, 1, p.mid);
  px.r(7, 7, 2, 1, p.belly);
  px.p(4, 8, p.lo);
  px.r(5, 8, 2, 1, p.mid);
  px.p(7, 8, p.lo);
  px.p(8, 8, p.bellyLo);
  px.p(4, 9, p.lo);
  px.p(5, 9, p.mid);
  px.r(6, 9, 2, 1, p.lo);

  // Sağlam basan arka ayaklar (dış hat y=11).
  px.r(4, 10, 2, 1, p.lo);
  px.r(6, 10, 2, 1, p.mid);

  px.outline(_k);
  px.p(8, 4, _eye);
}

/// Kare 5: kazma/gömme (baş yere eğik, ön patiler toprakta, kuyruk havada dik).
void _squirrelDig(GPx px, _SquirrelPal p, bool winter) {
  // Dengede tutan dik kabarık kuyruk.
  px.r(2, 1, 2, 1, p.hi);
  px.r(1, 2, 2, 1, p.hi);
  px.p(3, 2, p.mid);
  px.p(1, 3, p.hi);
  px.r(2, 3, 2, 1, p.mid);
  px.p(1, 4, p.hi);
  px.p(2, 4, p.mid);
  px.p(3, 4, p.lo);
  px.p(2, 5, p.mid);
  px.p(3, 5, p.lo);

  // Eğik baş üstündeki sivri kulak ve püskül (kışın 1px daha dik).
  px.p(7, 6, winter ? p.mid : p.tuft);
  if (winter) {
    px.p(7, 5, p.tuft);
  }

  // Kalkık sağrı ve yere eğilen gövde.
  px.p(4, 5, p.hi);
  px.p(3, 6, p.lo);
  px.p(4, 6, p.mid);
  px.p(5, 6, p.hi);
  px.p(4, 7, p.lo);
  px.r(5, 7, 2, 1, p.mid);
  px.p(7, 7, p.hi);
  px.p(8, 7, p.mid);

  // Yere eğilmiş baş ve burun.
  px.p(4, 8, p.lo);
  px.r(5, 8, 5, 1, p.mid);
  px.p(4, 9, p.lo);
  px.p(5, 9, p.mid);
  px.p(6, 9, p.belly);
  px.r(7, 9, 3, 1, p.mid);
  px.p(10, 9, p.hi);

  // Arka ayaklar geride destek, ön patiler toprakta kazıyor (dış hat y=11).
  px.r(4, 10, 2, 1, p.lo);
  px.p(8, 10, p.mid);
  px.p(9, 10, p.hi);

  px.outline(_k);
  px.p(8, 8, _eye);
}
