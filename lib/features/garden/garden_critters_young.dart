import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_px.dart';
import 'garden_time.dart';

/// Aşk Bahçesi'nin mevsimlik yavru ve sonbahar canlıları: ilkbahar ördek
/// yavruları ve sonbahar kirpisi piksel çizimleri.
///
/// Tüm kareler sağa bakar (oyun sola giderken yatay aynalar), üstten-soldan
/// ışıklıdır, `t.soft` gün/mevsim gölgelemesi ve 1 piksellik koyu kahve dış
/// hat (`0xFF3B2416`) kullanır.

// ── Ortak palet ve yardımcılar ──

const _k = Color(0xFF3B2416);
const _eye = Color(0xFF1A100B);

// Yetişkin ördeklerle birebir uyumlu ayak ve su halkası tonları.
const _footHi = Color(0xFFFFA838);
const _foot = Color(0xFFEA761C);
const _footDk = Color(0xFFB8480E);

const _ripHi = Color(0xD8FFFFFF);
const _ripMid = Color(0xA8C8EEFF);
const _ripLo = Color(0x7482C8F0);

// Ördek yavrusu paleti: kabarık güneş sarısı tüyler, yetişkin dişi ördek
// tonlarına yakın yumuşak kahve başlık/sırt işareti ve canlı turuncu gaga.
const _downHi = Color(0xFFFFF7A2);
const _down = Color(0xFFFFE24E);
const _downLo = Color(0xFFF0BE2C);

const _capHi = Color(0xFFD1A068);
const _cap = Color(0xFFB37E48);

const _billHi = Color(0xFFFF982E);
const _bill = Color(0xFFEA761C);

// Sonbahar kirpisi paleti: turuncu sonbahar yapraklarında (`0xFFB9894E`)
// net okunması için zengin koyu kahve dikenler, geriye taranmış açık uçlar,
// sıcak krem yüz, pembe-kahve burun ve parlak kırmızı elma.
const _spineTipHi = Color(0xFFF0DFC2);
const _spineTip = Color(0xFFD2B790);
const _spineHi = Color(0xFF966E50);
const _spineMid = Color(0xFF78533B);
const _spineDark = Color(0xFF5D3E2B);
const _spineDeep = Color(0xFF472E1F);

const _faceHi = Color(0xFFFFF8E8);
const _face = Color(0xFFF3E2C4);
const _faceLo = Color(0xFFD5B890);
const _ear = Color(0xFFE0B49E);

const _nose = Color(0xFFA64D54);
const _noseHi = Color(0xFFCE6A70);

const _paw = Color(0xFF6B4432);
const _pawDk = Color(0xFF4E3022);

const _appleHi = Color(0xFFFF8E96);
const _apple = Color(0xFFDC2834);
const _appleDk = Color(0xFFA21824);
const _appleLeaf = Color(0xFF58C24A);

int _mod(int v, int n) => ((v % n) + n) % n;

/// Renk tonunu [t.soft] ile gün evresine uydururken saydamlığı korur.
void _waterPx(GPx px, GardenTime t, int x, int y, Color col) {
  final tinted = t.soft(col.withValues(alpha: 1.0)).withValues(alpha: col.a);
  px.lit(x, y, 1, 1, tinted);
}

// ── 1. İlkbahar Ördek Yavrusu ──

/// Ördek yavrusu boyutu (7×6), su/zemin temas noktası (3, 5) ve kare sayısı (4).
const int kDucklingW = 7, kDucklingH = 6;
const (int, int) kDucklingAnchor = (3, 5);
const int kDucklingFrames = 4;

/// Sağa bakan sevimli ilkbahar ördek yavrusu 7×6; temas noktası (3, 5).
///
/// Yetişkin yeşilbaş ördekleri takip etmek üzere aynı palet ve ölçekle
/// çizilir: kabarık sarı tüyler, yumuşak kahverengi başlık ve sırt işareti,
/// turuncu gaga ve 1px koyu göz.
///
/// [frame]:
/// - `0`: yüzme A (sakin süzülüş, y = 5'te yarı saydam su halkası)
/// - `1`: yüzme B (kürek hamlesiyle 1px suya batış + kayan geniş su halkası)
/// - `2`: paytak yürüyüş A (y = 5'te açık duran minik turuncu ayaklar)
/// - `3`: paytak yürüyüş B (ortada toplanan adım ve neşeli tüy kıpırdaması)
PixelCanvas paintDuckling(int frame, GardenTime t) {
  final px = GPx.size(kDucklingW, kDucklingH, t.soft);
  final f = _mod(frame, kDucklingFrames);

  switch (f) {
    case 0:
      _drawDucklingSwimA(px, t);
    case 1:
      _drawDucklingSwimB(px, t);
    case 2:
      _drawDucklingWaddle(px, stepB: false);
    default:
      _drawDucklingWaddle(px, stepB: true);
  }

  return px.c;
}

/// Kabarık sarı ördek yavrusu gövdesi (yumuşak kahve başlık/sırt, kalkık kuyruk).
void _drawDucklingBody(GPx px, {required int dy}) {
  // Yuvarlak baş: üst-arka yumuşak kahve başlık, ön-üst güneş sarısı tüy.
  px.p(3, 1 + dy, _cap);
  px.p(4, 1 + dy, _downHi);
  px.p(3, 2 + dy, _down);
  px.p(4, 2 + dy, _down);

  // Canlı turuncu minik gaga.
  px.p(5, 2 + dy, dy == 0 ? _billHi : _bill);

  // Kalkık kabarık kuyruk ve yumuşak kahve sırt işareti.
  px.p(1, 2 + dy, _downHi);
  px.p(1, 3 + dy, _downLo);
  px.p(2, 3 + dy, _cap);
  px.p(3, 3 + dy, _down);
  px.p(4, 3 + dy, _downLo);
}

/// Kare 0: su üstünde süzülen ördek yavrusu ve y = 5'te yarı saydam su halkası.
void _drawDucklingSwimA(GPx px, GardenTime t) {
  _drawDucklingBody(px, dy: 0);
  px.outline(_k);
  px.p(4, 2, _eye);

  // y = 5: sakin yarı saydam su halkası.
  _waterPx(px, t, 1, 5, _ripLo);
  _waterPx(px, t, 2, 5, _ripHi);
  _waterPx(px, t, 3, 5, _ripMid);
  _waterPx(px, t, 4, 5, _ripHi);
  _waterPx(px, t, 5, 5, _ripLo);
}

/// Kare 1: kürek itişiyle 1px suya gömülen ördek yavrusu + geniş su halkası (y = 5).
void _drawDucklingSwimB(GPx px, GardenTime t) {
  // Su yüzeyi y = 4'te gövdeyi keser; alt sıradaki su halkası temiz kalır.
  final sub = GPx.size(kDucklingW, kDucklingH - 1, t.soft);
  _drawDucklingBody(sub, dy: 1);
  sub.outline(_k);
  sub.p(4, 3, _eye);
  px.blit(sub, 0, 0);

  // y = 5: kürek hamlesiyle iki yana açılan kesintisiz su halkası.
  _waterPx(px, t, 0, 5, _ripLo);
  _waterPx(px, t, 1, 5, _ripHi);
  _waterPx(px, t, 2, 5, _ripMid);
  _waterPx(px, t, 3, 5, _ripHi);
  _waterPx(px, t, 4, 5, _ripHi);
  _waterPx(px, t, 5, 5, _ripMid);
  _waterPx(px, t, 6, 5, _ripLo);
}

/// Kare 2 ve 3: karada minik turuncu ayaklarla paytak yürüyüş (y = 5).
void _drawDucklingWaddle(GPx px, {required bool stepB}) {
  _drawDucklingBody(px, dy: 0);
  if (stepB) {
    // Kare 3'te paytak salınım: minik kanat tüyü hafifçe parlayıp hareket eder.
    px.p(2, 3, _capHi);
    px.p(3, 3, _downHi);
  }
  px.outline(_k);
  px.p(4, 2, _eye);

  // Dış hattan sonra ince minik turuncu ayaklar (y = 5 zemine basar).
  if (!stepB) {
    // Kare 2: açık paytak adım.
    px.p(2, 5, _foot);
    px.p(4, 5, _footHi);
  } else {
    // Kare 3: gövde altında çaprazlaşan toplanmış adım (merkezde (3, 5) önde).
    px.p(2, 5, _footDk);
    px.p(3, 5, _footHi);
  }
}

// ── 2. Sonbahar Kirpisi ──

/// Kirpi boyutu (13×9), zemin temas noktası (6, 8) ve kare sayısı (6).
const int kHedgehogW = 13, kHedgehogH = 9;
const (int, int) kHedgehogAnchor = (6, 8);
const int kHedgehogFrames = 6;

/// Sağa bakan sevimli sonbahar kirpisi 13×9; zemin teması (6, 8).
///
/// Açık uçlu kahverengi dikenli sırt, krem yüz, pembe-kahve burun ve siyah
/// boncuk gözlüdür; sonbahar yaprak zemininde (`0xFFB9894E`) yüksek kontrastla
/// okunur.
///
/// [frame]:
/// - `0`: yürüyüş A (geniş adım, alçak kavisli dikenler)
/// - `1`: yürüyüş B (toplanan adım, dikenler 1px yukarı zıplar)
/// - `2`: koklama (burun havaya kalkık, seğiren pembe-kahve uç)
/// - `3`: dikenli topa kıvrılma (ürkmüş, yuvarlak, yüz gizli, y = 8'de oturur)
/// - `4`: sırtında kırmızı elma taşıma (yürüyüş duruşu)
/// - `5`: yerden yeme / burnunu yere sokma (baş aşağıda)
PixelCanvas paintHedgehog(int frame, GardenTime t) {
  final px = GPx.size(kHedgehogW, kHedgehogH, t.soft);
  final f = _mod(frame, kHedgehogFrames);

  switch (f) {
    case 0:
      _hedgehogWalk(px, bob: false);
    case 1:
      _hedgehogWalk(px, bob: true);
    case 2:
      _hedgehogSniff(px);
    case 3:
      _hedgehogBall(px);
    case 4:
      _hedgehogApple(px);
    default:
      _hedgehogEat(px);
  }

  return px.c;
}

/// Standart sağa bakan krem kirpi yüzü ve pembe-kahve burnu çizer.
void _drawHedgehogFace(GPx px) {
  // Diken sınırında minik yuvarlak kulak.
  px.p(7, 4, _ear);
  // Alın, krem yüz ve pembe-kahve burun.
  px.p(8, 4, _faceHi);
  px.p(9, 4, _face);
  px.p(8, 5, _faceHi);
  px.p(9, 5, _face);
  px.p(10, 5, _face);
  px.p(11, 5, _nose);
  // Yanak ve çene.
  px.p(7, 6, _faceLo);
  px.p(8, 6, _face);
  px.p(9, 6, _face);
  px.p(10, 6, _faceLo);
}

/// Geriye taranmış, üstten-soldan ışıklı kahverengi diken sırtı çizer.
/// [bob] `false` iken kavisli tepe y = 3'tedir; `true` iken diken uçları 1px
/// yükselip y = 2'ye zıplar.
void _drawHedgehogSpines(GPx px, {required bool bob}) {
  if (!bob) {
    // Yürüyüş A: kavisli alçak diken sırtı (tepe y = 3, üst dış hat y = 2).
    px.p(3, 3, _spineTipHi);
    px.p(4, 3, _spineHi);
    px.p(5, 3, _spineTip);

    px.p(1, 4, _spineTipHi);
    px.p(2, 4, _spineHi);
    px.p(3, 4, _spineMid);
    px.p(4, 4, _spineTip);
    px.p(5, 4, _spineDark);
    px.p(6, 4, _spineMid);

    px.p(1, 5, _spineMid);
    px.p(2, 5, _spineDark);
    px.p(3, 5, _spineTip);
    px.p(4, 5, _spineDark);
    px.p(5, 5, _spineMid);
    px.p(6, 5, _spineDark);
    px.p(7, 5, _spineDeep);

    px.p(2, 6, _spineDeep);
    px.p(3, 6, _spineDark);
    px.p(4, 6, _spineDark);
    px.p(5, 6, _spineDeep);
    px.p(6, 6, _spineDeep);
  } else {
    // Yürüyüş B: diken sırtı 1px yukarı zıplar (tepe uçları y = 2, üst dış hat y = 1).
    px.p(3, 2, _spineTipHi);
    px.p(5, 2, _spineTipHi);

    px.p(2, 3, _spineTipHi);
    px.p(3, 3, _spineHi);
    px.p(4, 3, _spineHi);
    px.p(5, 3, _spineMid);
    px.p(6, 3, _spineTip);

    px.p(1, 4, _spineTipHi);
    px.p(2, 4, _spineMid);
    px.p(3, 4, _spineTip);
    px.p(4, 4, _spineMid);
    px.p(5, 4, _spineDark);
    px.p(6, 4, _spineMid);

    px.p(1, 5, _spineDark);
    px.p(2, 5, _spineMid);
    px.p(3, 5, _spineDark);
    px.p(4, 5, _spineTip);
    px.p(5, 5, _spineDark);
    px.p(6, 5, _spineDark);
    px.p(7, 5, _spineDeep);

    px.p(2, 6, _spineDeep);
    px.p(3, 6, _spineDark);
    px.p(4, 6, _spineDark);
    px.p(5, 6, _spineDeep);
    px.p(6, 6, _spineDeep);
  }
}

/// Kare 0 ve 1: yürüyüş A / B (alternatif minik bacaklar ve 1px diken zıplaması).
void _hedgehogWalk(GPx px, {required bool bob}) {
  _drawHedgehogSpines(px, bob: bob);
  _drawHedgehogFace(px);

  px.outline(_k);
  px.p(9, 5, _eye);

  // Minik bacaklar (y = 8 zeminine basar, iki karede belirgin biçimde değişir).
  if (!bob) {
    // Kare 0: geniş adım.
    px.p(2, 8, _pawDk);
    px.p(3, 8, _paw);
    px.p(8, 8, _paw);
    px.p(9, 8, _pawDk);
  } else {
    // Kare 1: toplanmış adım.
    px.p(4, 8, _pawDk);
    px.p(5, 8, _paw);
    px.p(7, 8, _paw);
    px.p(8, 8, _pawDk);
  }
}

/// Kare 2: koklama (burun havaya kalkık, seğiren parlak pembe-kahve uç).
void _hedgehogSniff(GPx px) {
  _drawHedgehogSpines(px, bob: false);

  // Yukarı kalkmış kavisli alın ve havayı koklayan seğiren burun.
  px.p(7, 4, _ear);
  px.p(9, 3, _faceHi);
  px.p(10, 3, _face);
  px.p(11, 3, _noseHi);

  px.p(8, 4, _faceHi);
  px.p(9, 4, _face);
  px.p(10, 4, _face);

  px.p(7, 5, _spineDark);
  px.p(8, 5, _face);
  px.p(9, 5, _face);
  px.p(10, 5, _faceLo);

  px.p(7, 6, _faceLo);
  px.p(8, 6, _face);
  px.p(9, 6, _faceLo);

  px.outline(_k);
  px.p(9, 4, _eye);

  // Sabit duran minik ayaklar (y = 8).
  px.p(3, 8, _pawDk);
  px.p(4, 8, _paw);
  px.p(7, 8, _paw);
  px.p(8, 8, _pawDk);
}

/// Kare 3: ürküp yuvarlak dikenli topa kıvrılmış kirpi (yüz yok, y = 8'de oturur).
void _hedgehogBall(GPx px) {
  // Çevre boyunca dışa açılan beş belirgin diken ucu ile yuvarlak siluet.
  px.p(6, 1, _spineTipHi);

  // Üst kubbe: (3, 2) ve (9, 2) diken uçları arasında belirgin girinti.
  px.p(3, 2, _spineTipHi);
  px.p(5, 2, _spineHi);
  px.p(6, 2, _spineHi);
  px.p(7, 2, _spineMid);
  px.p(9, 2, _spineTip);

  px.p(3, 3, _spineHi);
  px.p(4, 3, _spineHi);
  px.p(5, 3, _spineTipHi);
  px.p(6, 3, _spineMid);
  px.p(7, 3, _spineMid);
  px.p(8, 3, _spineDark);
  px.p(9, 3, _spineMid);

  // En geniş orta hat (yanlardan çıkan diken uçları ve yuvarlak hacim).
  px.p(2, 4, _spineTipHi);
  px.p(3, 4, _spineHi);
  px.p(4, 4, _spineMid);
  px.p(5, 4, _spineDark);
  px.p(6, 4, _spineTip);
  px.p(7, 4, _spineDark);
  px.p(8, 4, _spineMid);
  px.p(9, 4, _spineDark);
  px.p(10, 4, _spineTip);

  px.p(3, 5, _spineMid);
  px.p(4, 5, _spineTip);
  px.p(5, 5, _spineDark);
  px.p(6, 5, _spineMid);
  px.p(7, 5, _spineDark);
  px.p(8, 5, _spineTip);
  px.p(9, 5, _spineDark);

  px.p(3, 6, _spineDark);
  px.p(4, 6, _spineDark);
  px.p(5, 6, _spineMid);
  px.p(6, 6, _spineDark);
  px.p(7, 6, _spineDeep);
  px.p(8, 6, _spineDark);
  px.p(9, 6, _spineDeep);

  // Taban (dış hat y = 8 zeminine sağlam oturur).
  px.p(4, 7, _spineDark);
  px.p(5, 7, _spineDeep);
  px.p(6, 7, _spineDeep);
  px.p(7, 7, _spineDeep);
  px.p(8, 7, _spineDeep);

  px.outline(_k);
}

/// Kare 4: sırtındaki dikenlerde parlak kırmızı elma taşıyan yürüyüş duruşu.
void _hedgehogApple(GPx px) {
  _drawHedgehogSpines(px, bob: false);
  // Elmayı kavrayan yan diken uçları (sol ve sağ omuzda).
  px.p(2, 3, _spineTipHi);
  px.p(6, 3, _spineMid);
  _drawHedgehogFace(px);

  // Dikenlere saplı dolgun kırmızı elma (tek parlama noktası + yeşil yaprak).
  px.p(3, 1, _appleHi);
  px.p(4, 1, _apple);
  px.p(5, 1, _appleLeaf);
  px.p(2, 2, _apple);
  px.p(3, 2, _apple);
  px.p(4, 2, _apple);
  px.p(5, 2, _appleDk);
  px.p(3, 3, _apple);
  px.p(4, 3, _appleDk);

  px.outline(_k);
  px.p(9, 5, _eye);

  // Yürüyüş adımı (y = 8).
  px.p(2, 8, _pawDk);
  px.p(3, 8, _paw);
  px.p(8, 8, _paw);
  px.p(9, 8, _pawDk);
}

/// Kare 5: başı yere eğik, toprağı eşeleyip yeme/koklama duruşu.
void _hedgehogEat(GPx px) {
  // Öne doğru hafif kamburlaşmış kahverengi diken sırtı.
  px.p(3, 2, _spineTipHi);
  px.p(5, 2, _spineTip);

  px.p(2, 3, _spineTipHi);
  px.p(3, 3, _spineHi);
  px.p(4, 3, _spineHi);
  px.p(5, 3, _spineMid);
  px.p(6, 3, _spineTip);

  px.p(1, 4, _spineTipHi);
  px.p(2, 4, _spineHi);
  px.p(3, 4, _spineMid);
  px.p(4, 4, _spineTip);
  px.p(5, 4, _spineDark);
  px.p(6, 4, _spineMid);
  px.p(7, 4, _ear);

  px.p(1, 5, _spineMid);
  px.p(2, 5, _spineDark);
  px.p(3, 5, _spineTip);
  px.p(4, 5, _spineDark);
  px.p(5, 5, _spineMid);
  px.p(6, 5, _spineDark);
  px.p(7, 5, _spineDeep);

  px.p(2, 6, _spineDeep);
  px.p(3, 6, _spineDark);
  px.p(4, 6, _spineDark);
  px.p(5, 6, _spineDeep);
  px.p(6, 6, _spineDeep);

  // Yere eğilmiş krem baş ve toprağa değen burun.
  px.p(8, 4, _faceHi);
  px.p(8, 5, _faceHi);
  px.p(9, 5, _face);
  px.p(7, 6, _faceLo);
  px.p(8, 6, _face);
  px.p(9, 6, _face);
  px.p(10, 6, _face);
  px.p(8, 7, _faceLo);
  px.p(9, 7, _faceLo);
  px.p(10, 7, _face);
  px.p(11, 7, _nose);

  px.outline(_k);
  px.p(9, 6, _eye);

  // Yerde sabit duran ayaklar (y = 8).
  px.p(3, 8, _pawDk);
  px.p(4, 8, _paw);
  px.p(7, 8, _paw);
}
