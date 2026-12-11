// Aşk Bahçesi minik inşaat ustaları ("ustalar"), çekiç kıvılcımı ve uyku
// "zZ" piksel çizimleri.
//
// Herkese açık API: [kBuilderW], [kBuilderH], [kBuilderAnchor],
// [kBuilderFrames], [paintBuilder], [kSparkW], [kSparkH], [kSparkFrames],
// [paintHammerSpark], [kSleepZW], [kSleepZH], [kSleepZFrames], [paintSleepZ].
//
// Tüm ustalar sağa bakar (oyun gerektiğinde yatay aynalar); üst-sol ışık,
// koyu kahve tek piksel dış hat (`0xFF3B2416`) ve `t.soft` gün evresi
// gölgelemesi kullanılır.

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_px.dart';
import 'garden_time.dart';

/// Usta sprite boyutu (11×15), ayak/tabure temas noktası (5, 14) ve kare sayısı.
const int kBuilderW = 11, kBuilderH = 15;
const (int, int) kBuilderAnchor = (5, 14);
const int kBuilderFrames = 11;

/// Çekiç vuruş kıvılcımı boyutu (7×5) ve kare sayısı.
const int kSparkW = 7, kSparkH = 5;
const int kSparkFrames = 3;

/// Uyku "zZ" işareti boyutu (7×7) ve kare sayısı.
const int kSleepZW = 7, kSleepZH = 7;
const int kSleepZFrames = 2;

// ── Ortak palet (garden_extras.dart ve garden_decor_obstacles.dart ile uyumlu) ──

const _k = Color(0xFF3B2416);

const _skinHi = Color(0xFFFFE8D2);
const _skin = Color(0xFFFCD2B0);
const _skinDk = Color(0xFFE0A680);

const _eye = Color(0xFF281810);
const _lid = Color(0xFF7D4E30);
const _smile = Color(0xFFE4847A);
const _btn = Color(0xFFFFDA66);

const _woodHi = Color(0xFFE8BE8A);
const _woodLt = Color(0xFFC48E58);
const _wood = Color(0xFF946238);
const _woodDk = Color(0xFF6B4226);

const _ironHi = Color(0xFFDCE4F0);
const _ironLt = Color(0xFFA6AEBC);
const _iron = Color(0xFF6A707C);
const _ironDk = Color(0xFF404450);

const _mugHi = Color(0xFFFFFBF2);
const _mug = Color(0xFFEDE0CE);
const _mugDk = Color(0xFFC8B296);
const _tea = Color(0xFFB8521E);

const _steamHi = Color(0xE0FFFFFF);
const _steam = Color(0xB89EB4CC);

// Şemsiye beyaz şeritleri ve koyu sap/tutacak tonları.
const _umbWHi = Color(0xFFFFFFFF);
const _umbW = Color(0xFFF2ECE6);
const _umbWDk = Color(0xFFD6CEC8);
const _umbPole = Color(0xFF464A58);
const _umbGrip = Color(0xFF5A341C);

/// Çiftin iki ustası için kişisel renk paleti (who 0: kadın, who 1: erkek).
class _BuilderPal {
  const _BuilderPal({
    required this.isHer,
    required this.hatHi,
    required this.hatLt,
    required this.hat,
    required this.hatDk,
    required this.ovHi,
    required this.ov,
    required this.ovDk,
    required this.ovDp,
    required this.shirtHi,
    required this.shirt,
    required this.shirtDk,
    required this.hairHi,
    required this.hair,
    required this.hairDk,
    required this.scarfHi,
    required this.scarf,
    required this.scarfDk,
    required this.boot,
    required this.bootDk,
    required this.blush,
  });

  final bool isHer;
  final Color hatHi, hatLt, hat, hatDk;
  final Color ovHi, ov, ovDk, ovDp;
  final Color shirtHi, shirt, shirtDk;
  final Color hairHi, hair, hairDk;
  final Color scarfHi, scarf, scarfDk;
  final Color boot, bootDk;
  final Color blush;
}

// who == 0: Pembe baret + gül kurusu tulum + sıcak bal kestanesi saç.
const _palHer = _BuilderPal(
  isHer: true,
  hatHi: Color(0xFFFFE2F0),
  hatLt: Color(0xFFFF9EC4),
  hat: Color(0xFFF06A9E),
  hatDk: Color(0xFFC04274),
  ovHi: Color(0xFFE47294),
  ov: Color(0xFFC0466E),
  ovDk: Color(0xFF8E2C4E),
  ovDp: Color(0xFF661C38),
  shirtHi: Color(0xFFFFF8EE),
  shirt: Color(0xFFF4E4D0),
  shirtDk: Color(0xFFD8C2A8),
  hairHi: Color(0xFFC27E4C),
  hair: Color(0xFF9E5E34),
  hairDk: Color(0xFF723F20),
  scarfHi: Color(0xFFFFECF4),
  scarf: Color(0xFFFF86B4),
  scarfDk: Color(0xFFD04A80),
  boot: Color(0xFF825232),
  bootDk: Color(0xFF58341E),
  blush: Color(0xFFFF8692),
);

// who == 1: Gökyüzü mavisi baret + lacivert tulum + koyu kestane saç.
const _palHim = _BuilderPal(
  isHer: false,
  hatHi: Color(0xFFDCF4FF),
  hatLt: Color(0xFF8CD2FF),
  hat: Color(0xFF4CA6E8),
  hatDk: Color(0xFF2C74B4),
  ovHi: Color(0xFF567AB0),
  ov: Color(0xFF345084),
  ovDk: Color(0xFF223660),
  ovDp: Color(0xFF162442),
  shirtHi: Color(0xFFFFF6E6),
  shirt: Color(0xFFEEE0C6),
  shirtDk: Color(0xFFD0BC9E),
  hairHi: Color(0xFF7A5036),
  hair: Color(0xFF5E3C26),
  hairDk: Color(0xFF422818),
  scarfHi: Color(0xFFD8F2FF),
  scarf: Color(0xFF66BCF4),
  scarfDk: Color(0xFF327EB8),
  boot: Color(0xFF6E4428),
  bootDk: Color(0xFF4A2E1A),
  blush: Color(0xFFF6948A),
);

enum _FaceMood { normal, cheer, sleep }

int _mod(int n, int m) => ((n % m) + m) % m;

/// Sağa bakan 11×15 sevimli chibi usta çizer; ayaklar/tabure y=14'e basar.
///
/// [who]: 0 = pembe baretli usta, 1 = gökyüzü mavisi baretli usta.
/// [frame]:
/// - 0: ayakta bekleme (çekiç omuzda)
/// - 1: yürüyüş A (1px yukarı yaylanma, adım önde)
/// - 2: yürüyüş B (bacak değişimi, adım değişmiş)
/// - 3: çekiç yukarı kalkmış (vuruş hazırlığı)
/// - 4: çekiç aşağı vuruş (gövde öne eğik)
/// - 5: minik taburede oturarak dumanı tüten çay kupası tutma
/// - 6: kutlama / sevinç (iki kol havada, bir elde çekiç)
/// - 7: taburede oturarak başı düşmüş uyuklama (gözler kapalı)
/// - 8: yağmurda açık şemsiye tutarak ayakta bekleme
/// - 9: şemsiyeli yürüyüş A (1px yukarı yaylanma, adım önde)
/// - 10: şemsiyeli yürüyüş B (bacak değişimi, adım değişmiş)
///
/// Kışın ([GardenTime.winter]) baret rengiyle uyumlu 1px örgü atkı eklenir.
PixelCanvas paintBuilder(int frame, int who, GardenTime t) {
  final px = GPx.size(kBuilderW, kBuilderH, t.soft);
  final f = _mod(frame, kBuilderFrames);
  final pal = (who & 1) == 0 ? _palHer : _palHim;
  final winter = t.winter;

  switch (f) {
    case 0:
      _paintIdle(px, pal, winter);
    case 1:
      _paintWalkA(px, pal, winter);
    case 2:
      _paintWalkB(px, pal, winter);
    case 3:
      _paintSwingUp(px, pal, winter);
    case 4:
      _paintSwingDown(px, pal, winter);
    case 5:
      _paintSitTea(px, pal, winter);
    case 6:
      _paintCheer(px, pal, winter);
    case 7:
      _paintSleep(px, pal, winter);
    case 8:
      _paintUmbrellaStand(px, pal, winter);
    case 9:
      _paintUmbrellaWalkA(px, pal, winter);
    default:
      _paintUmbrellaWalkB(px, pal, winter);
  }

  return px.c;
}

/// Çekiç vuruş kıvılcımı (7×5):
/// - 0: küçük 3 piksellik parlak yıldız
/// - 1: daha geniş patlama + ayrık uçuşan 2 kıvılcım parçası
/// - 2: dağılan yumuşak toz bulutu
PixelCanvas paintHammerSpark(int frame) {
  final px = GPx.size(kSparkW, kSparkH);
  final f = _mod(frame, kSparkFrames);

  const hot = Color(0xFFFFFFFF);
  const yel = Color(0xFFFFEE7A);
  const gold = Color(0xFFFFBE2E);
  const amber = Color(0xFFEC8C20);

  switch (f) {
    case 0:
      // Küçük 3×3 parlak yıldız (çimde ve karda okunaklı sıcak altın uçlu).
      px.p(3, 2, hot);
      px.p(3, 1, yel);
      px.p(2, 2, yel);
      px.p(4, 2, gold);
      px.p(3, 3, gold);

    case 1:
      // Merkez patlama + boşlukla ayrılmış 2 uçuşan kıvılcım parçacığı.
      px.p(3, 2, hot);
      px.p(3, 1, yel);
      px.p(2, 2, yel);
      px.p(4, 2, yel);
      px.p(3, 3, gold);
      px.p(2, 1, const Color(0xD8FFBE2E));
      px.p(4, 3, const Color(0xD8EC8C20));
      // 2 ayrık uçuşan kıvılcım parçası (sol-üst ve sağ-üst).
      px.p(0, 1, amber);
      px.p(6, 0, gold);
      px.p(6, 1, const Color(0x90FFEE7A));

    default:
      // Sönen yumuşak 3 öbekli sıcak toz bulutu.
      px.p(1, 2, const Color(0xB8FFF2CC));
      px.p(1, 1, const Color(0x88E2C282));
      px.p(3, 1, const Color(0xC8FFF8DC));
      px.p(4, 1, const Color(0x9CE8CA8E));
      px.p(3, 0, const Color(0x80DEC084));
      px.p(5, 2, const Color(0xB0FFF2CC));
      px.p(6, 2, const Color(0x78D8B87A));
      px.p(2, 3, const Color(0x88E2C282));
      px.p(4, 3, const Color(0x88E2C282));
  }

  return px.c;
}

/// Uyku "zZ" işareti (7×7):
/// - 0: küçük "z" (alt-sol konumda)
/// - 1: büyüyüp sağ-yukarı süzülen "Z"
/// Yumuşak beyaz-mavi tonlarda, koyu dış hatlı.
PixelCanvas paintSleepZ(int frame) {
  final px = GPx.size(kSleepZW, kSleepZH);
  final f = _mod(frame, kSleepZFrames);

  const hi = Color(0xFFF6FBFF);
  const mid = Color(0xFFC4E2FC);
  const lo = Color(0xFF92BBE4);
  const ol = Color(0xFF2A324C);

  if (f == 0) {
    // Küçük 4×4 "z" (x=1..4, y=2..5; dış hat 0..5, 1..6).
    px.p(1, 2, hi);
    px.p(2, 2, hi);
    px.p(3, 2, hi);
    px.p(4, 2, mid);
    px.p(3, 3, mid);
    px.p(2, 4, mid);
    px.p(1, 5, mid);
    px.p(2, 5, lo);
    px.p(3, 5, lo);
    px.p(4, 5, lo);
  } else {
    // Daha büyük, sağ-yukarı süzülmüş 5×5 "Z" (x=1..5, y=1..5; dış hat 0..6).
    px.p(1, 1, hi);
    px.p(2, 1, hi);
    px.p(3, 1, hi);
    px.p(4, 1, hi);
    px.p(5, 1, mid);
    px.p(4, 2, mid);
    px.p(3, 3, mid);
    px.p(2, 4, lo);
    px.p(1, 5, mid);
    px.p(2, 5, lo);
    px.p(3, 5, lo);
    px.p(4, 5, lo);
    px.p(5, 5, lo);
  }

  px.outline(ol);
  return px.c;
}

// ── Yardımcı parça çizimleri ──

/// Büyük chibi baş + baret çizer (sol-üst köşe [hx], [hy]; toplam 5×6 + siper).
void _drawHead(
  GPx px,
  _BuilderPal pal,
  int hx,
  int hy, {
  _FaceMood mood = _FaceMood.normal,
  bool droopBrim = false,
}) {
  // Baret kubbesi üst (3px).
  px.p(hx + 1, hy, pal.hatHi);
  px.p(hx + 2, hy, pal.hatLt);
  px.p(hx + 3, hy, pal.hat);

  // Baret kubbesi orta (5px).
  px.p(hx, hy + 1, pal.hatHi);
  px.p(hx + 1, hy + 1, pal.hatLt);
  px.p(hx + 2, hy + 1, pal.hat);
  px.p(hx + 3, hy + 1, pal.hat);
  px.p(hx + 4, hy + 1, pal.hatDk);

  // Baret siperliği (sağa uzanan vizör, 6px).
  px.p(hx, hy + 2, pal.hatLt);
  px.p(hx + 1, hy + 2, pal.hatHi);
  px.p(hx + 2, hy + 2, pal.hat);
  px.p(hx + 3, hy + 2, pal.hat);
  px.p(hx + 4, hy + 2, pal.hatDk);
  px.p(hx + 5, hy + 2, pal.hatDk);
  if (droopBrim) {
    // Uyuklarken baret siperi hafif öne düşer.
    px.p(hx + 5, hy + 3, pal.hatDk);
  }

  // Alın ve saç satırı.
  final sleepy = mood == _FaceMood.sleep;
  px.p(hx, hy + 3, pal.hairHi);
  px.p(hx + 1, hy + 3, _skinHi);
  px.p(hx + 2, hy + 3, _skinHi);
  px.p(hx + 3, hy + 3, _skin);
  px.p(hx + 4, hy + 3, _skin);

  // Göz satırı (3/4 sağa bakış: açık gözler hx+2 ve hx+4; uykuda yatay kapalı).
  if (sleepy) {
    // Saç açık tonda tutulur ki yatay kapalı kirpik çizgisi net ayrılsın.
    px.p(hx, hy + 4, pal.hairHi);
    px.p(hx + 1, hy + 4, _lid);
    px.p(hx + 2, hy + 4, _eye);
    px.p(hx + 3, hy + 4, _skin);
    px.p(hx + 4, hy + 4, _eye);
  } else {
    px.p(hx, hy + 4, pal.hair);
    px.p(hx + 1, hy + 4, _skin);
    px.p(hx + 2, hy + 4, _eye);
    px.p(hx + 3, hy + 4, _skin);
    px.p(hx + 4, hy + 4, _eye);
  }

  // Yanak ve çene satırı (pembe yanak pikseli hx+1).
  px.p(hx, hy + 5, pal.isHer ? pal.hairDk : _skinDk);
  px.p(hx + 1, hy + 5, pal.blush);
  px.p(hx + 2, hy + 5, _skin);
  px.p(hx + 3, hy + 5, mood == _FaceMood.cheer ? _smile : _skin);
  px.p(hx + 4, hy + 5, _skinDk);
}

/// Standart 3×3 tulumlu gövde çizer ([tx], [ty] sol-üst).
void _drawTorso(GPx px, _BuilderPal pal, int tx, int ty) {
  // Üst sıra: tulum askıları + krem gömlek yakası.
  px.p(tx, ty, pal.ovHi);
  px.p(tx + 1, ty, pal.shirtHi);
  px.p(tx + 2, ty, pal.ov);

  // Orta sıra: tulum göğsü + minik altın düğme.
  px.p(tx, ty + 1, pal.ovHi);
  px.p(tx + 1, ty + 1, _btn);
  px.p(tx + 2, ty + 1, pal.ovDk);

  // Alt sıra: bel/kalça.
  px.p(tx, ty + 2, pal.ov);
  px.p(tx + 1, ty + 2, pal.ov);
  px.p(tx + 2, ty + 2, pal.ovDk);
}

/// Kışlık 1px örgü atkı çizer; baret rengi ailesinden iki tonlu örgü deseni.
void _drawScarf(
  GPx px,
  _BuilderPal pal,
  int x0,
  int y,
  int len, {
  int? tailX,
  int? tailY,
}) {
  for (var i = 0; i < len; i++) {
    final col = i == len - 1
        ? pal.scarfDk
        : (i.isEven ? pal.scarfHi : pal.scarf);
    px.p(x0 + i, y, col);
  }
  if (tailX != null && tailY != null) {
    px.p(tailX, tailY, pal.scarf);
  }
}

/// Minik ahşap tabure oturağı (dış hattan önce çizilir).
void _drawStoolSeat(GPx px) {
  px.p(1, 11, _woodHi);
  px.p(2, 11, _woodHi);
  px.p(3, 11, _woodLt);
  px.p(4, 11, _wood);
  px.p(5, 11, _woodDk);
}

/// Minik ahşap tabure ayakları (dış hattan sonra çizilir ki aradaki boşluk
/// net okunsun; taban y=14'e basar).
void _drawStoolLegs(GPx px) {
  // Sol ayak (x=1, y=12..14).
  px.p(1, 12, _woodLt);
  px.p(1, 13, _wood);
  px.p(1, 14, _k);
  // Sağ ayak (x=4, y=12..14) — x=2..3 arası tamamen açık hava!
  px.p(4, 12, _wood);
  px.p(4, 13, _woodDk);
  px.p(4, 14, _k);
}

// ── 8 usta karesi ──

/// Kare 0: Ayakta bekleme, çekiç sol omuzda yaslı.
void _paintIdle(GPx px, _BuilderPal pal, bool winter) {
  // Uzak kol (sağ yanda sakin).
  px.p(7, 9, pal.shirtDk);
  px.p(7, 10, _skin);

  // Bacaklar ve botlar (y=12..13 -> dış hat y=14).
  px.p(4, 12, pal.ovDk);
  px.p(4, 13, pal.bootDk);
  px.p(6, 12, pal.ov);
  px.p(6, 13, pal.boot);
  px.p(7, 13, pal.bootDk);

  _drawTorso(px, pal, 4, 9);
  if (winter) {
    _drawScarf(px, pal, 4, 9, 4, tailX: 7, tailY: 10);
  }

  _drawHead(px, pal, 3, 3);

  // Yakın kol ve omuza yaslı belirgin minik çekiç (y=6'da başla ayrım net).
  px.p(3, 10, pal.shirtHi);
  px.p(3, 9, _skin);
  px.p(2, 8, _woodHi);
  px.p(1, 7, _woodLt);
  px.p(1, 5, _ironHi);
  px.p(2, 5, _ironHi);
  px.p(1, 6, _ironLt);

  px.outline(_k);
}

/// Kare 1: Yürüyüş A — gövde 1px yukarıda, çekiçli kol önde, arka ayak yerde.
void _paintWalkA(GPx px, _BuilderPal pal, bool winter) {
  // Uzak kol geriye salınmış.
  px.p(3, 9, pal.shirtDk);
  px.p(2, 10, _skinDk);

  // Adım atan bacaklar (gövde y=8..10'da 1px yukarıda).
  // Arka (yakın/parlak) bacak yere basar (y=13 -> dış hat y=14).
  px.p(3, 11, pal.ovHi);
  px.p(3, 12, pal.ov);
  px.p(3, 13, pal.boot);
  px.p(4, 13, pal.bootDk);
  // Ön (uzak/koyu) bacak öne adım atıyor (havada).
  px.p(6, 11, pal.ovDk);
  px.p(7, 11, pal.ovDp);
  px.p(7, 12, pal.bootDk);
  px.p(8, 12, pal.bootDk);

  _drawTorso(px, pal, 4, 8);
  if (winter) {
    _drawScarf(px, pal, 3, 8, 5, tailX: 2, tailY: 9);
  }

  _drawHead(px, pal, 3, 2);

  // Yakın kol öne salınmış; çekiç yüzden temiz bir dış hat boşluğuyla ayrı.
  px.p(6, 9, pal.shirtHi);
  px.p(7, 10, _skin);
  px.p(8, 9, _woodHi);
  px.p(8, 8, _ironHi);
  px.p(9, 8, _ironHi);
  px.p(9, 9, _ironDk);

  px.outline(_k);
}

/// Kare 2: Yürüyüş B — gövde tabanda, bacaklar ve kollar ters değişmiş.
void _paintWalkB(GPx px, _BuilderPal pal, bool winter) {
  // Uzak kol öne salınmış.
  px.p(7, 9, pal.shirtDk);
  px.p(8, 10, _skin);

  // Bacak değişimi: arka (uzak/koyu) ayak havada geride, ön (yakın) ayak yerde.
  px.p(3, 12, pal.ovDk);
  px.p(2, 12, pal.bootDk);
  px.p(6, 12, pal.ovHi);
  px.p(6, 13, pal.boot);
  px.p(7, 13, pal.bootDk);

  _drawTorso(px, pal, 4, 9);
  if (winter) {
    _drawScarf(px, pal, 3, 9, 5, tailX: 3, tailY: 10);
  }

  _drawHead(px, pal, 3, 3);

  // Yakın kol geriye salınmış; çekiç arka ayaktan temiz boşlukla ayrı.
  px.p(3, 10, pal.shirtHi);
  px.p(2, 10, _skin);
  px.p(1, 9, _woodHi);
  px.p(1, 7, _ironHi);
  px.p(1, 8, _ironLt);
  px.p(2, 8, _ironDk);

  px.outline(_k);
}

/// Kare 3: Çekiç başın üstüne yüksek kaldırılmış (vuruşa hazırlık).
void _paintSwingUp(GPx px, _BuilderPal pal, bool winter) {
  // Denge için öne uzanan uzak kol.
  px.p(7, 9, pal.shirtDk);
  px.p(8, 9, _skin);

  // Geniş dengeli duruş (y=12..13 -> dış hat y=14).
  px.p(3, 12, pal.ovDk);
  px.p(3, 13, pal.bootDk);
  px.p(6, 12, pal.ovHi);
  px.p(6, 13, pal.boot);
  px.p(7, 13, pal.bootDk);

  _drawTorso(px, pal, 4, 9);
  if (winter) {
    _drawScarf(px, pal, 4, 9, 4, tailX: 3, tailY: 10);
  }

  _drawHead(px, pal, 3, 3);

  // Yakın kol ve yukarı gerilmiş çekiç (y=1..2'ye kadar kalkar).
  px.p(3, 9, pal.shirtHi);
  px.p(2, 8, pal.shirtHi);
  px.p(2, 7, pal.shirt);
  px.p(1, 6, _skinHi);
  px.p(1, 5, _woodHi);
  px.p(1, 4, _woodHi);
  px.p(2, 3, _woodLt);
  px.p(1, 1, _ironHi);
  px.p(2, 1, _ironHi);
  px.p(3, 1, _ironLt);
  px.p(1, 2, _iron);
  px.p(2, 2, _ironDk);
  px.p(3, 2, _ironDk);

  px.outline(_k);
}

/// Kare 4: Çekiç aşağı iniş / vuruş anı — gövde öne eğik ve hamlede.
void _paintSwingDown(GPx px, _BuilderPal pal, bool winter) {
  // Geniş hamle bacakları (arka ayak geride, ön ayak ileride; dış hat y=14).
  px.p(2, 12, pal.ovDk);
  px.p(2, 13, pal.bootDk);
  px.p(5, 12, pal.ovHi);
  px.p(5, 13, pal.boot);
  px.p(6, 13, pal.bootDk);

  // Öne eğilmiş kompakt gövde (x=3..5, y=10..11).
  px.p(3, 10, pal.ovHi);
  px.p(4, 10, _btn);
  px.p(5, 10, pal.ovDk);
  px.p(3, 11, pal.ov);
  px.p(4, 11, pal.ov);
  px.p(5, 11, pal.ovDk);
  if (winter) {
    _drawScarf(px, pal, 3, 10, 4, tailX: 2, tailY: 11);
  }

  // Baş 1px ileri (+1x) ve 1px aşağı (+1y) hamle yapmış.
  _drawHead(px, pal, 4, 4);

  // Aşağı-ileri savrulan kol, 2px ahşap sap ve sert vuran dikey çekiç başı.
  px.p(4, 10, pal.shirtHi);
  px.p(5, 10, _skin);
  px.p(6, 11, _woodHi);
  px.p(7, 11, _woodLt);
  px.p(9, 10, _ironHi);
  px.p(8, 11, _ironHi);
  px.p(9, 11, _ironLt);
  px.p(8, 12, _iron);
  px.p(9, 12, _ironDk);

  px.outline(_k);
}

/// Kare 5: Minik taburede oturarak dumanı tüten çay kupası tutma.
void _paintSitTea(GPx px, _BuilderPal pal, bool winter) {
  _drawStoolSeat(px);

  // Oturan gövde ve kıvrık bacaklar (minik botlar tabureden sarkar).
  px.p(2, 9, pal.ovHi);
  px.p(3, 9, pal.shirtHi);
  px.p(4, 9, pal.ov);
  px.p(2, 10, pal.ovHi);
  px.p(3, 10, _btn);
  px.p(4, 10, pal.ov);
  px.p(5, 10, pal.ovDk);
  px.p(6, 11, pal.ov);
  px.p(6, 12, pal.boot);
  px.p(7, 12, pal.bootDk);

  if (winter) {
    _drawScarf(px, pal, 2, 9, 4, tailX: 1, tailY: 10);
  }

  _drawHead(px, pal, 2, 3);

  // Kupa tutan kol + yüzden ve bacaklardan net ayrılmış seramik çay kupası.
  px.p(5, 10, pal.shirtHi);
  px.p(6, 10, _skin);
  px.p(7, 9, _mugHi);
  px.p(8, 9, _tea);
  px.p(7, 10, _mugHi);
  px.p(8, 10, _mug);
  px.p(9, 10, _mugDk);

  px.outline(_k);
  _drawStoolLegs(px);

  // Dış hattan sonra çimde ve karda okunaklı kıvrılan çay buharı.
  px.p(8, 7, _steamHi);
  px.p(9, 7, _steam);
  px.p(9, 6, _steamHi);
  px.p(8, 5, _steam);
  px.p(9, 4, _steam);
}

/// Kare 6: Yükseltme tamamlandı sevinci — iki kol havada, sağ elde çekiç.
void _paintCheer(GPx px, _BuilderPal pal, bool winter) {
  // Neşeli duruş bacakları (dış hat y=14).
  px.p(3, 12, pal.ovDk);
  px.p(3, 13, pal.bootDk);
  px.p(5, 12, pal.ovHi);
  px.p(5, 13, pal.boot);
  px.p(6, 13, pal.bootDk);

  _drawTorso(px, pal, 3, 9);
  if (winter) {
    _drawScarf(px, pal, 2, 9, 5, tailX: 2, tailY: 10);
  }

  // İki kol V şeklinde havada.
  px.p(2, 9, pal.shirtHi);
  px.p(1, 8, pal.shirtHi);
  px.p(1, 7, _skinHi);

  px.p(6, 9, pal.shirt);
  px.p(7, 8, pal.shirtHi);
  px.p(8, 7, _skinHi);

  // Zaferle havaya kaldırılmış çekiç.
  px.p(8, 6, _woodHi);
  px.p(8, 5, _woodHi);
  px.p(8, 4, _woodLt);
  px.p(7, 2, _ironHi);
  px.p(8, 2, _ironHi);
  px.p(9, 2, _ironLt);
  px.p(7, 3, _iron);
  px.p(8, 3, _iron);
  px.p(9, 3, _ironDk);

  _drawHead(px, pal, 2, 3, mood: _FaceMood.cheer);

  px.outline(_k);
}

/// Kare 7: Taburede oturarak uyuklama — baş öne düşmüş, gözler kapalı.
void _paintSleep(GPx px, _BuilderPal pal, bool winter) {
  _drawStoolSeat(px);

  // Rahat oturuş, kucakta dinlenen eller ve sarkan minik botlar.
  px.p(2, 10, pal.ovHi);
  px.p(3, 10, pal.ov);
  px.p(4, 10, pal.ov);
  px.p(5, 10, pal.ovHi);
  px.p(6, 10, _skin);
  px.p(6, 11, pal.ov);
  px.p(6, 12, pal.boot);
  px.p(7, 12, pal.bootDk);

  if (winter) {
    // Başın hemen altında atkı + sol arkadan sarkan atkı ucu (tulum hâlâ görünür).
    _drawScarf(px, pal, 2, 10, 3, tailX: 1, tailY: 10);
  }

  // Başı 1px aşağı ve 1px öne eğik, baret siperi hafif öne düşmüş, gözler kapalı.
  _drawHead(px, pal, 3, 4, mood: _FaceMood.sleep, droopBrim: true);

  px.outline(_k);
  _drawStoolLegs(px);
}

// ── Şemsiyeli 3 usta karesi (8..10) ──

/// Baret rengiyle uyumlu, beyaz şeritli 9px (dış hatla 11px) kubbeli şemsiye
/// tentesi çizer ([topY] ilk dolu satır; üst dış hat `topY - 1`, alt dış hat
/// `topY + 3` satırına düşer).
void _drawUmbrellaCanopy(GPx px, _BuilderPal pal, int topY) {
  // Yuvarlak üst kubbe tepesi (3px: x=4..6 -> kavisli şemsiye silueti).
  px.p(4, topY, _umbWHi);
  px.p(5, topY, pal.hatLt);
  px.p(6, topY, _umbW);

  // Orta kubbe satırı (7px: x=2..8).
  px.p(2, topY + 1, pal.hatHi);
  px.p(3, topY + 1, pal.hatLt);
  px.p(4, topY + 1, _umbWHi);
  px.p(5, topY + 1, pal.hat);
  px.p(6, topY + 1, _umbW);
  px.p(7, topY + 1, pal.hat);
  px.p(8, topY + 1, pal.hatDk);

  // Geniş alt etek satırı (9px: x=1..9; şeritler dışa doğru açılarak iner).
  px.p(1, topY + 2, pal.hatLt);
  px.p(2, topY + 2, pal.hat);
  px.p(3, topY + 2, _umbW);
  px.p(4, topY + 2, pal.hat);
  px.p(5, topY + 2, pal.hat);
  px.p(6, topY + 2, pal.hatDk);
  px.p(7, topY + 2, _umbWDk);
  px.p(8, topY + 2, pal.hatDk);
  px.p(9, topY + 2, pal.hatDk);
}

/// Şemsiye altına sığan kompakt chibi baş + baret (5×4: [hx]..[hx+4], [hy]..[hy+3]).
void _drawCompactHead(GPx px, _BuilderPal pal, int hx, int hy) {
  // Baret kubbesi (3px).
  px.p(hx + 1, hy, pal.hatHi);
  px.p(hx + 2, hy, pal.hatLt);
  px.p(hx + 3, hy, pal.hat);

  // Baret siperi (5px).
  px.p(hx, hy + 1, pal.hatLt);
  px.p(hx + 1, hy + 1, pal.hatHi);
  px.p(hx + 2, hy + 1, pal.hat);
  px.p(hx + 3, hy + 1, pal.hat);
  px.p(hx + 4, hy + 1, pal.hatDk);

  // Göz satırı (3/4 sağa bakış).
  px.p(hx, hy + 2, pal.hair);
  px.p(hx + 1, hy + 2, _skinHi);
  px.p(hx + 2, hy + 2, _eye);
  px.p(hx + 3, hy + 2, _skin);
  px.p(hx + 4, hy + 2, _eye);

  // Yanak ve çene satırı.
  px.p(hx, hy + 3, pal.isHer ? pal.hairDk : _skinDk);
  px.p(hx + 1, hy + 3, pal.blush);
  px.p(hx + 2, hy + 3, _skin);
  px.p(hx + 3, hy + 3, _skin);
  px.p(hx + 4, hy + 3, _skinDk);
}

/// Şemsiye altında kompakt 3×2 tulumlu gövde ve kışlık atkı.
void _drawCompactTorso(GPx px, _BuilderPal pal, int tx, int ty, bool winter) {
  px.p(tx, ty, pal.ovHi);
  px.p(tx + 1, ty, _btn);
  px.p(tx + 2, ty, pal.ovDk);
  px.p(tx, ty + 1, pal.ov);
  px.p(tx + 1, ty + 1, pal.ov);
  px.p(tx + 2, ty + 1, pal.ovDk);

  if (winter) {
    _drawScarf(px, pal, tx, ty, 4, tailX: tx - 1, tailY: ty + 1);
  }
}

/// Dış hattan sonra çizilen ince 1px koyu şemsiye sapı ve kıvrık J tutacağı.
void _drawUmbrellaHandle(GPx px, int shaftX, int topY, int handY) {
  for (var y = topY; y <= handY; y++) {
    px.p(shaftX, y, _umbPole);
  }
  px.p(shaftX, handY + 1, _umbGrip);
  px.p(shaftX, handY + 2, _k);
  px.p(shaftX + 1, handY + 2, _umbGrip);
}

/// Kare 8: Yağmurda başın üstünde açık şemsiye tutarak ayakta bekleme.
void _paintUmbrellaStand(GPx px, _BuilderPal pal, bool winter) {
  // Serbest sol kol gövde yanında sakin.
  px.p(2, 10, pal.shirtHi);
  px.p(2, 11, _skin);

  // Ayakta duruş bacakları (x=3 ve x=5..6; dış hat y=14).
  px.p(3, 12, pal.ovDk);
  px.p(3, 13, pal.bootDk);
  px.p(5, 12, pal.ov);
  px.p(5, 13, pal.boot);
  px.p(6, 13, pal.bootDk);

  // Şemsiye sapını kavrayan ön kol.
  px.p(6, 10, pal.shirtHi);
  px.p(7, 10, _skin);

  _drawCompactTorso(px, pal, 3, 10, winter);
  _drawCompactHead(px, pal, 2, 6);
  _drawUmbrellaCanopy(px, pal, 2);

  px.outline(_k);
  _drawUmbrellaHandle(px, 8, 6, 10);
}

/// Kare 9: Şemsiyeli yürüyüş A — 1px yukarı yaylanma, arka ayak yerde, ön adım havada.
void _paintUmbrellaWalkA(GPx px, _BuilderPal pal, bool winter) {
  // Serbest kol geriye salınmış.
  px.p(2, 9, pal.shirtDk);
  px.p(1, 10, _skinDk);

  // Arka (yakın/parlak) bacak yere basar (y=11..13 -> dış hat y=14).
  px.p(2, 11, pal.ovHi);
  px.p(2, 12, pal.ov);
  px.p(2, 13, pal.boot);
  px.p(3, 13, pal.bootDk);
  // Ön (uzak/koyu) bacak öne adım atıyor (havada, dış hat y=13; sap tutacağından temiz ayrılır).
  px.p(5, 11, pal.ovDk);
  px.p(6, 11, pal.ovDp);
  px.p(6, 12, pal.bootDk);

  // Şemsiye tutan ön kol (1px yukarıda).
  px.p(6, 9, pal.shirtHi);
  px.p(7, 9, _skin);

  _drawCompactTorso(px, pal, 3, 9, winter);
  _drawCompactHead(px, pal, 2, 5);
  _drawUmbrellaCanopy(px, pal, 1);

  px.outline(_k);
  _drawUmbrellaHandle(px, 8, 5, 9);
}

/// Kare 10: Şemsiyeli yürüyüş B — gövde tabanda, bacaklar ters değişmiş.
void _paintUmbrellaWalkB(GPx px, _BuilderPal pal, bool winter) {
  // Serbest kol hafif öne salınmış.
  px.p(2, 10, pal.shirtHi);

  // Bacak değişimi: arka (uzak/koyu) ayak havada geride, ön (yakın) ayak yerde.
  px.p(2, 12, pal.ovDk);
  px.p(1, 12, pal.bootDk);
  px.p(5, 12, pal.ovHi);
  px.p(5, 13, pal.boot);
  px.p(6, 13, pal.bootDk);

  // Şemsiye tutan ön kol.
  px.p(6, 10, pal.shirtHi);
  px.p(7, 10, _skin);

  _drawCompactTorso(px, pal, 3, 10, winter);
  _drawCompactHead(px, pal, 2, 6);
  _drawUmbrellaCanopy(px, pal, 2);

  px.outline(_k);
  _drawUmbrellaHandle(px, 8, 6, 10);
}
