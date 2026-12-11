import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_px.dart';
import 'garden_time.dart';

/// Aşk Bahçesi'nin gölet yaşamı sprite'ları: kurbağa, nilüfer yaprakları,
/// koi balıkları ve su sıçraması.
///
/// Tüm canlılar sağa bakar (oyun sola giderken yatay aynalar), üstten-soldan
/// ışıklıdır, gölet suyu (`0xFF4798D2` / `0xFF3A86C4`) ile uyumlu 3-4 tonlu
/// palet ve koyu kahve dış hat (`0xFF3B2416`) kullanır.

// ── Ortak palet ve yardımcılar ──

const _k = Color(0xFF3B2416);
const _eye = Color(0xFF1A100B);

// Kurbağa paleti: nilüfer yaprağı üstünde net okunan canlı sıcak fıstık yeşili,
// koyu sırt benekleri, güneş sarısı-yeşil karın ve krem-beyaz gırtlak kesesi.
const _frogHi = Color(0xFFAEEC5A);
const _frog = Color(0xFF70C93E);
const _frogDk = Color(0xFF449628);
const _frogSpot = Color(0xFF2B6820);
const _frogLid = Color(0xFF28481A);

const _bellyHi = Color(0xFFF4FD9E);
const _belly = Color(0xFFD8EC66);

const _sacHi = Color(0xFFFFFFF0);
const _sac = Color(0xFFFFF2C4);
const _sacDk = Color(0xFFDFC88A);

const _eyeSclera = Color(0xFFFFFFFF);
const _mouthDk = Color(0xFFB83058);
const _tongueHi = Color(0xFFFF98B6);
const _tongue = Color(0xFFEC527C);
const _flyBody = Color(0xFF221612);
const _flyWing = Color(0xE0ECF8FF);
const _flyWingSoft = Color(0x88E8F6FF);

// Su köpüğü ve damlacık tonları (gölet suyuyla uyumlu).
const _splashHi = Color(0xF8FFFFFF);
const _splashMid = Color(0xD8CCF0FF);
const _splashLo = Color(0x9888CEF4);
const _splashFaint = Color(0x5C6CBCEB);

int _mod(int v, int n) => ((v % n) + n) % n;

/// Renk tonunu [t.soft] ile gün evresine uydururken saydamlığı korur.
void _waterPx(GPx px, GardenTime t, int x, int y, Color col) {
  final tinted = t.soft(col.withValues(alpha: 1.0)).withValues(alpha: col.a);
  px.lit(x, y, 1, 1, tinted);
}

// ── 1. Gölet Kurbağası ──

/// Kurbağa boyutu (9×7), ayak temas noktası (4, 6) ve kare sayısı (6).
const int kFrogW = 9, kFrogH = 7;
const (int, int) kFrogAnchor = (4, 6);
const int kFrogFrames = 6;

/// Sağa bakan sevimli gölet kurbağası 9×7; ayaklar y = 6, temas noktası (4, 6).
///
/// Başın tepesinde iri çıkık gözleri, sırtında koyu yeşil benekleri ve
/// sarı-yeşil karnı vardır.
///
/// [frame]:
/// - `0`: oturuş (sakin, iri parlak gözler)
/// - `1`: vıraklama (çene altında yuvarlak soluk şişkin gırtlak kesesi)
/// - `2`: göz kırpma (göz kapakları kapalı)
/// - `3`: zıplama öncesi çömelme (yere basık, gergin arka bacaklar)
/// - `4`: havada sıçrayış (arka bacaklar geriye uzanmış)
/// - `5`: sinek yakalamak için uzanan pembe dil
PixelCanvas paintFrog(int frame, GardenTime t) {
  final px = GPx.size(kFrogW, kFrogH, t.soft);
  final f = _mod(frame, kFrogFrames);

  switch (f) {
    case 0:
      _drawFrogSit(px, blink: false);
    case 1:
      _drawFrogCroak(px);
    case 2:
      _drawFrogSit(px, blink: true);
    case 3:
      _drawFrogCrouch(px);
    case 4:
      _drawFrogJump(px);
    default:
      _drawFrogTongue(px, t);
  }

  return px.c;
}

/// Kare 0 (oturuş) ve Kare 2 (göz kırpma): tombul oturan kurbağa, ayaklar y = 6.
void _drawFrogSit(GPx px, {required bool blink}) {
  // İki belirgin göz tümseği: (4, 1) ve (6, 1); (5, 1) dış hattan sonra
  // yeşile boyanır ki (5, 0) çukur silueti korunsun ve iki göz birbirine karışmasın.
  if (!blink) {
    px.p(4, 1, _eyeSclera);
    px.p(6, 1, _eyeSclera);
  } else {
    px.p(4, 1, _frogHi);
    px.p(6, 1, _frogHi);
  }

  // Baş ve sevimli burun ucu (y = 2).
  px.p(3, 2, _frogHi);
  px.p(4, 2, blink ? _frogLid : _eye);
  px.p(5, 2, _frogHi);
  px.p(6, 2, blink ? _frogLid : _eye);
  px.p(7, 2, _frog);

  // Tombul sırt, arkada toplanmış koyu benekler ve sıcak sarı-yeşil göğüs/karın.
  px.p(2, 3, _frogHi);
  px.p(3, 3, _frogSpot);
  px.p(4, 3, _frog);
  px.p(5, 3, _frog);
  px.p(6, 3, _bellyHi);
  px.p(7, 3, _bellyHi);

  px.p(1, 4, _frogHi);
  px.p(2, 4, _frogSpot);
  px.p(3, 4, _frog);
  px.p(4, 4, _frog);
  px.p(5, 4, _bellyHi);
  px.p(6, 4, _belly);
  px.p(7, 4, _belly);

  // Katlı dolgun arka but (sol) ve ön kol (sağ) (y = 5).
  px.p(1, 5, _frogDk);
  px.p(2, 5, _frog);
  px.p(3, 5, _frogDk);
  px.p(4, 5, _frog);
  px.p(5, 5, _belly);
  px.p(6, 5, _frog);

  px.outline(_k);

  // İki göz arasındaki alın köprüsü (göz kırparken kapakları ayrı tutar).
  px.p(5, 1, blink ? _frog : _frogHi);

  // Göz bebekleri veya kapalı huzurlu göz kapağı çizgisi.
  if (blink) {
    px.p(4, 2, _frogLid);
    px.p(6, 2, _frogLid);
  } else {
    px.p(4, 2, _eye);
    px.p(6, 2, _eye);
  }

  // y = 6: arka ayak ve ön el parmakları zemine sağlam oturur.
  px.p(1, 6, _frogDk);
  px.p(2, 6, _frog);
  px.p(3, 6, _frogHi);
  px.p(6, 6, _frog);
  px.p(7, 6, _frogHi);
}

/// Kare 1: çene altında yuvarlak, soluk krem şişkin gırtlak kesesiyle vıraklama.
void _drawFrogCroak(GPx px) {
  // Şişkin keseye yer açmak için baş hafif geride ve gururla kalkık.
  px.p(3, 1, _eyeSclera);
  px.p(5, 1, _eyeSclera);

  px.p(2, 2, _frogHi);
  px.p(3, 2, _eye);
  px.p(4, 2, _frogHi);
  px.p(5, 2, _eye);
  px.p(6, 2, _frog);

  // Sırt + koyu benekler (sol) ve yuvarlak kabarık gırtlak kesesi (sağ, x=5..7).
  px.p(1, 3, _frogHi);
  px.p(2, 3, _frogSpot);
  px.p(3, 3, _frog);
  px.p(4, 3, _frog);
  px.p(5, 3, _sacHi);
  px.p(6, 3, _sacHi);
  px.p(7, 3, _sac);

  px.p(1, 4, _frog);
  px.p(2, 4, _frogSpot);
  px.p(3, 4, _frog);
  px.p(4, 4, _sacHi);
  px.p(5, 4, _sacHi);
  px.p(6, 4, _sac);
  px.p(7, 4, _sacDk);

  px.p(1, 5, _frogDk);
  px.p(2, 5, _frog);
  px.p(3, 5, _frogDk);
  px.p(5, 5, _sac);
  px.p(6, 5, _sacDk);

  px.outline(_k);

  // İki göz arasındaki yeşil alın köprüsü ve keskin göz bebekleri.
  px.p(4, 1, _frogHi);
  px.p(3, 2, _eye);
  px.p(5, 2, _eye);

  // y = 6: sağlam duran arka ve ön ayaklar.
  px.p(1, 6, _frogDk);
  px.p(2, 6, _frog);
  px.p(3, 6, _frogDk);
  px.p(5, 6, _frog);
  px.p(6, 6, _frogHi);
}

/// Kare 3: zıplama öncesi yere basık çömelme (yay gibi gerilmiş duruş).
void _drawFrogCrouch(GPx px) {
  // Gözler 1px alçalmış (y = 2); üst dış hat y = 1'de kalır.
  px.p(4, 2, _eyeSclera);
  px.p(6, 2, _eyeSclera);

  // Alçak öne uzanan baş ve sırt (y = 3).
  px.p(2, 3, _frogHi);
  px.p(3, 3, _frogHi);
  px.p(4, 3, _eye);
  px.p(5, 3, _frogHi);
  px.p(6, 3, _eye);
  px.p(7, 3, _frog);

  // Yaylanmış geniş gövde ve sarı-yeşil karın (y = 4..5); benekler sırtta toplanır.
  px.p(1, 4, _frogHi);
  px.p(2, 4, _frogSpot);
  px.p(3, 4, _frog);
  px.p(4, 4, _frog);
  px.p(5, 4, _frog);
  px.p(6, 4, _bellyHi);
  px.p(7, 4, _bellyHi);

  px.p(1, 5, _frogDk);
  px.p(2, 5, _frog);
  px.p(3, 5, _frogSpot);
  px.p(4, 5, _frog);
  px.p(5, 5, _belly);
  px.p(6, 5, _belly);
  px.p(7, 5, _frog);

  px.outline(_k);

  px.p(5, 2, _frogHi);
  px.p(4, 3, _eye);
  px.p(6, 3, _eye);

  // y = 6: sıçramaya hazır geniş basan arka ve ön ayaklar.
  px.p(1, 6, _frogDk);
  px.p(2, 6, _frog);
  px.p(3, 6, _frogHi);
  px.p(6, 6, _frog);
  px.p(7, 6, _frogHi);
}

/// Kare 4: havada sıçrayış (dolgun üst gövde, kemerli karın, geriye uzanan arka bacak).
void _drawFrogJump(GPx px) {
  // Sağa-yukarı süzülen baş ve iri çıkık gözler.
  px.p(5, 1, _eyeSclera);
  px.p(7, 1, _eyeSclera);

  px.p(4, 2, _frogHi);
  px.p(5, 2, _eye);
  px.p(6, 2, _frogHi);
  px.p(7, 2, _eye);

  // Dolgun sırt, koyu benek ve altta sarı-yeşil göğüs/karın.
  px.p(3, 3, _frogHi);
  px.p(4, 3, _frogSpot);
  px.p(5, 3, _frog);
  px.p(6, 3, _bellyHi);
  px.p(7, 3, _belly);

  // Kalça (x = 2..3) ve geriye gergin savrulan ince arka bacak (1, 5);
  // (4..5, 4) boş bırakılarak gövde altında havada kavis boşluğu açılır.
  px.p(2, 4, _frog);
  px.p(3, 4, _frogDk);
  px.p(1, 5, _frog);

  px.outline(_k);

  // Gözler arası yeşil alın köprüsü ve keskin göz bebekleri.
  px.p(6, 1, _frogHi);
  px.p(5, 2, _eye);
  px.p(7, 2, _eye);

  // İleri uzanan minik ön ayak ve gerideki perdeli arka ayak parmakları.
  px.p(7, 4, _frogDk);
  px.p(8, 4, _frogHi);
  px.p(0, 6, _frogDk);
  px.p(1, 6, _frog);
}

/// Kare 5: pembe dilini fırlatıp minik sineği yakalayan tombul kurbağa.
void _drawFrogTongue(GPx px, GardenTime t) {
  // İki belirgin göz tümseği; sağda dil ve sinek için yeterli boşluk.
  px.p(2, 1, _eyeSclera);
  px.p(4, 1, _eyeSclera);

  px.p(2, 2, _eye);
  px.p(3, 2, _frogHi);
  px.p(4, 2, _eye);

  // Eğimli tombul sırt (x = 1..4) ve açık ağız.
  px.p(1, 3, _frogHi);
  px.p(2, 3, _frog);
  px.p(3, 3, _frog);
  px.p(4, 3, _mouthDk);

  px.p(1, 4, _frogSpot);
  px.p(2, 4, _frogSpot);
  px.p(3, 4, _frog);
  px.p(4, 4, _bellyHi);

  px.p(1, 5, _frogDk);
  px.p(2, 5, _frog);
  px.p(3, 5, _frogDk);
  px.p(4, 5, _belly);

  px.outline(_k);

  // Gözler arası yeşil alın köprüsü ve göz bebekleri.
  px.p(3, 1, _frogHi);
  px.p(2, 2, _eye);
  px.p(4, 2, _eye);

  // y = 6: sağlam basan ayaklar.
  px.p(1, 6, _frogDk);
  px.p(2, 6, _frog);
  px.p(4, 6, _frog);
  px.p(5, 6, _frogHi);

  // Dış hattan sonra ince canlı pembe dil ve ucunda kanatlı minik sinek.
  px.p(5, 3, _tongue);
  px.p(6, 3, _tongueHi);
  px.p(7, 3, _tongue);
  px.p(8, 3, _flyBody);
  _waterPx(px, t, 8, 2, _flyWing);
  _waterPx(px, t, 7, 2, _flyWingSoft);
}

// ── 2. Nilüfer Yaprakları ──

/// Nilüfer yaprağı boyutu (11×5) ve çeşit sayısı (3).
const int kLilyW = 11, kLilyH = 5;
const int kLilyVariants = 3;

/// Su üstünde yüzen yassı yuvarlak çentikli nilüfer yaprağı 11×5.
///
/// [variant]:
/// - `0`: sade yeşil nilüfer yaprağı
/// - `1`: üstünde küçük pembe nilüfer çiçeği
/// - `2`: üstünde kapalı pembe tomurcuk
///
/// Mevsimler:
/// - İlkbahar: taze parlak bahar yeşili
/// - Yaz: canlı derin gölet yeşili
/// - Sonbahar: sıcak sarı-kahve sonbahar tonları
/// - Kış: ince buz altında donmuş soluk, mat görünüm
PixelCanvas paintLilyPad(int variant, GardenTime t) {
  final px = GPx.size(kLilyW, kLilyH, t.soft);
  final v = _mod(variant, kLilyVariants);

  // Mevsime göre yaprak 4 tonu: parlak üst-sol, ana, koyu damar/alt, kenar.
  final (Color hi, Color mid, Color dk, Color edge, Color? spot) =
      switch (t.season) {
    GardenSeason.spring => (
        const Color(0xFF90E266),
        const Color(0xFF5DC04C),
        const Color(0xFF3E943A),
        const Color(0xFF266630),
        null,
      ),
    GardenSeason.summer => (
        const Color(0xFF74CA56),
        const Color(0xFF4CA244),
        const Color(0xFF307A34),
        const Color(0xFF1F542A),
        null,
      ),
    GardenSeason.autumn => (
        const Color(0xFFE0C258),
        const Color(0xFFB89038),
        const Color(0xFF886426),
        const Color(0xFF563B18),
        const Color(0xFFA25A26),
      ),
    GardenSeason.winter => (
        const Color(0xFFC4DEE2),
        const Color(0xFF96B9BE),
        const Color(0xFF7298A4),
        const Color(0xFF54788E),
        null,
      ),
  };

  // Yassı yuvarlak yaprak diski (y = 0..4, sağ ortada belirgin V çentiği).
  // Üst kavis (y = 0)
  px.p(3, 0, edge);
  px.p(4, 0, hi);
  px.p(5, 0, hi);
  px.p(6, 0, mid);
  px.p(7, 0, edge);

  // Üst yarı (y = 1) — sağ üst lob x = 9'a kadar uzanır.
  px.p(1, 1, edge);
  px.p(2, 1, hi);
  px.p(3, 1, hi);
  px.p(4, 1, hi);
  px.p(5, 1, mid);
  px.p(6, 1, mid);
  px.p(7, 1, mid);
  px.p(8, 1, mid);
  px.p(9, 1, edge);

  // Orta şerit (y = 2) — x = 8..10 boş kalarak belirgin V çentik oluşturur.
  px.p(0, 2, edge);
  px.p(1, 2, hi);
  px.p(2, 2, mid);
  px.p(3, 2, mid);
  px.p(4, 2, hi); // merkez yaprak damar parıltısı
  px.p(5, 2, mid);
  px.p(6, 2, dk);
  px.p(7, 2, edge);

  // Alt yarı (y = 3) — sağ alt lob x = 10'a kadar uzanarak çentiği keskinleştirir.
  px.p(1, 3, edge);
  px.p(2, 3, mid);
  px.p(3, 3, mid);
  px.p(4, 3, dk);
  px.p(5, 3, mid);
  px.p(6, 3, dk);
  px.p(7, 3, mid);
  px.p(8, 3, mid);
  px.p(9, 3, dk);
  px.p(10, 3, edge);

  // Alt yumuşak oval kenar ve su teması gölgesi (y = 4).
  px.p(2, 4, edge);
  px.p(3, 4, edge);
  px.p(4, 4, dk);
  px.p(5, 4, dk);
  px.p(6, 4, dk);
  px.p(7, 4, edge);
  px.p(8, 4, edge);

  // Sonbahar yaprağında pas rengi hafif kuruma benekleri.
  if (spot != null) {
    px.p(3, 2, spot);
    px.p(7, 3, spot);
  }

  // Çiçek / tomurcuk renkleri (mevsime uyumlu).
  final (Color petalHi, Color petal, Color petalDk, Color stamen) =
      switch (t.season) {
    GardenSeason.winter => (
        const Color(0xFFECE6F0),
        const Color(0xFFC4B6C4),
        const Color(0xFF988CA2),
        const Color(0xFFD6D2B0),
      ),
    GardenSeason.autumn => (
        const Color(0xFFF6C6C8),
        const Color(0xFFD48892),
        const Color(0xFF9E5864),
        const Color(0xFFE6C258),
      ),
    _ => (
        const Color(0xFFFFDCEB),
        const Color(0xFFFF88B4),
        const Color(0xFFC83E78),
        const Color(0xFFFFE450),
      ),
  };

  if (v == 1) {
    // Çeşit 1: yaprağın sol-orta kubbesine oturan küçük açmış pembe nilüfer çiçeği.
    px.p(3, 0, petalHi);
    px.p(4, 0, petal);
    px.p(5, 0, petalHi);
    px.p(2, 1, petalHi);
    px.p(3, 1, petal);
    px.p(4, 1, stamen);
    px.p(5, 1, petal);
    px.p(6, 1, petalDk);
    px.p(3, 2, petalDk);
    px.p(4, 2, petal);
    px.p(5, 2, petalDk);
  } else if (v == 2) {
    // Çeşit 2: kapalı sivri pembe tomurcuk ve yeşil çanak yaprakları.
    px.p(4, 0, petalHi);
    px.p(3, 1, petalHi);
    px.p(4, 1, petal);
    px.p(5, 1, petalDk);
    px.p(3, 2, edge);
    px.p(4, 2, petalDk);
    px.p(5, 2, edge);
  }

  // Kış: ince saydam buz tabakası altında donmuş çapraz parlama şeridi.
  if (t.winter) {
    const iceSheen = Color(0x98ECFAFF);
    const iceGlint = Color(0xD8FFFFFF);
    _waterPx(px, t, 2, 1, iceGlint);
    _waterPx(px, t, 3, 1, iceSheen);
    _waterPx(px, t, 2, 2, iceSheen);
    _waterPx(px, t, 6, 3, iceSheen);
    _waterPx(px, t, 7, 3, iceGlint);
  }

  return px.c;
}

// ── 3. Koi Balıkları ──

/// Koi balığı boyutu (10×5), kare sayısı (4) ve çeşit sayısı (2).
const int kKoiW = 10, kKoiH = 5;
const int kKoiFrames = 4;
const int kKoiVariants = 2;

/// Üst-yandan görünen, sağa yüzen koi balığı 10×5.
///
/// [frame]:
/// - `0`: su altında yüzme — kuyruk yukarı savruk (yarı saydam/bulanık)
/// - `1`: su altında yüzme — kuyruk aşağı savruk (yarı saydam/bulanık)
/// - `2`: sudan dışarı sıçrayış (tam opak, kavisli gövde ve koyu dış hat)
/// - `3`: su sıçrama halkası (küçük beyaz damlacıklar + halka, balık yok)
///
/// [variant]:
/// - `0`: turuncu-beyaz koi
/// - `1`: beyaz-kırmızı-siyah (kohaku / sanke benzeri)
PixelCanvas paintKoi(int frame, int variant, GardenTime t) {
  final px = GPx.size(kKoiW, kKoiH, t.soft);
  final f = _mod(frame, kKoiFrames);
  final v = _mod(variant, kKoiVariants);

  switch (f) {
    case 0:
      _drawKoiUnderwater(px, t, variant: v, tailDown: false);
    case 1:
      _drawKoiUnderwater(px, t, variant: v, tailDown: true);
    case 2:
      _drawKoiLeap(px, t, variant: v);
    default:
      _drawKoiSplashRing(px, t, variant: v);
  }

  return px.c;
}

/// Kış buzunun altında koi renklerine hafif soğuk donukluk ekler.
Color _koiColor(Color c, GardenTime t) =>
    t.winter ? Color.lerp(c, const Color(0xFFB8DAF2), 0.24)! : c;

/// Kare 0 ve 1: su altında yarı saydam, kenarları yumuşak koi balığı.
void _drawKoiUnderwater(
  GPx px,
  GardenTime t, {
  required int variant,
  required bool tailDown,
}) {
  // Çeşit 0: canlı turuncu-beyaz; Çeşit 1: beyaz-kırmızı-siyah (sanke).
  final Color cA, cB, cC, cTail, cFin;
  if (variant == 0) {
    cA = _koiColor(const Color(0xFFFF9818), t); // parlak koi turuncusu
    cB = _koiColor(const Color(0xFFFFFFFF), t); // ışıklı krem-beyaz
    cC = _koiColor(const Color(0xFFFF620C), t); // doygun mandalina gölge
    cTail = _koiColor(const Color(0xFFFFBE58), t);
    cFin = _koiColor(const Color(0xFFFFEAD0), t);
  } else {
    cA = t.winter
        ? const Color(0xFF9EBCD4)
        : const Color(0xFFFFFFFF); // kar beyazı (kış buzunda siluetli buz-gümüş)
    cB = _koiColor(const Color(0xFFFF2A2A), t); // canlı kohaku kırmızısı
    cC = _koiColor(const Color(0xFF1E1822), t); // sumi siyah benek
    cTail = t.winter ? const Color(0xFF84A8C6) : const Color(0xFFF0F6FC);
    cFin = t.winter ? const Color(0xFF8AAEC8) : const Color(0xFFEAF4FC);
  }

  void sub(int x, int y, Color c, double alpha) {
    _waterPx(px, t, x, y, c.withValues(alpha: alpha));
  }

  // Su altında katmanlı saydamlık: gövde ortası ~0.84, kenarlar ~0.50, yüzgeçler ~0.36.
  const core = 0.84;
  const edge = 0.50;
  const fin = 0.36;
  const tailMid = 0.64;
  const tailTip = 0.36;

  // Göğüs yüzgeçleri (y = 0 ve y = 4'te yumuşak bulanık).
  final fx = tailDown ? 4 : 5;
  sub(fx, 0, cFin, fin);
  sub(fx + 1, 0, cFin, fin * 0.8);
  sub(fx, 4, cFin, fin);
  sub(fx + 1, 4, cFin, fin * 0.8);

  // Gövde omurgası (y = 2) ve dolgun yanlar (y = 1 ve y = 3).
  if (variant == 0) {
    // Turuncu-beyaz: parlak turuncu baş & ön sırt, beyaz orta kuşak, turuncu arka.
    sub(3, 1, cC, edge);
    sub(4, 1, cB, edge + 0.16);
    sub(5, 1, cB, edge + 0.16);
    sub(6, 1, cA, edge + 0.18);
    sub(7, 1, cA, edge + 0.16);

    sub(2, 2, cTail, tailMid);
    sub(3, 2, cA, core);
    sub(4, 2, cB, core);
    sub(5, 2, cB, core);
    sub(6, 2, cA, core);
    sub(7, 2, cA, core);
    sub(8, 2, cA, edge + 0.22);
    sub(9, 2, cTail, tailTip); // burun önü yumuşak su kırılması

    sub(3, 3, cC, edge);
    sub(4, 3, cB, edge + 0.14);
    sub(5, 3, cA, edge + 0.14);
    sub(6, 3, cC, edge + 0.12);
    sub(7, 3, cC, edge);
  } else {
    // Sanke: beyaz gövde, belirgin kırmızı kohaku yamaları ve siyah sumi benekler.
    sub(3, 1, cA, edge + 0.14);
    sub(4, 1, cC, edge + 0.18);
    sub(5, 1, cB, edge + 0.22);
    sub(6, 1, cB, edge + 0.18);
    sub(7, 1, cA, edge + 0.16);

    sub(2, 2, cTail, tailMid);
    sub(3, 2, cA, core);
    sub(4, 2, cA, core);
    sub(5, 2, cB, core);
    sub(6, 2, cA, core);
    sub(7, 2, cB, core);
    sub(8, 2, cA, edge + 0.22);
    sub(9, 2, cTail, tailTip);

    sub(3, 3, cC, edge + 0.16);
    sub(4, 3, cA, edge + 0.16);
    sub(5, 3, cA, edge + 0.16);
    sub(6, 3, cC, edge + 0.16);
    sub(7, 3, cA, edge + 0.12);
  }

  // Su altında belli belirsiz koyu göz noktası (baş yönünü sağa netleştirir).
  sub(7, 1, _eye, 0.34);

  // Kuyruk savruluşu: Kare 0 yukarı kıvrık, Kare 1 aşağı kıvrık.
  if (!tailDown) {
    sub(0, 0, cTail, tailTip);
    sub(1, 0, cTail, tailMid);
    sub(1, 1, cTail, tailMid + 0.08);
    sub(2, 1, cA, tailMid);
    sub(0, 1, cTail, tailTip);
    sub(1, 2, cTail, tailTip);
  } else {
    sub(1, 2, cTail, tailTip);
    sub(2, 3, cA, tailMid);
    sub(1, 3, cTail, tailMid + 0.08);
    sub(0, 3, cTail, tailTip);
    sub(1, 4, cTail, tailMid);
    sub(0, 4, cTail, tailTip);
  }
}

/// Kare 2: sudan zarif kavis çizerek sağa sıçrayan tam opak koi balığı.
void _drawKoiLeap(GPx px, GardenTime t, {required int variant}) {
  if (variant == 0) {
    // Turuncu-beyaz sıçrayan koi: solda çatal kuyruk, ortada yüksek açık kemer, sağda baş.
    final hi = _koiColor(const Color(0xFFFFC456), t);
    final mid = _koiColor(const Color(0xFFFF7A1A), t);
    final dk = _koiColor(const Color(0xFFD04A10), t);
    final white = _koiColor(const Color(0xFFFFFBF4), t);
    final whiteDk = _koiColor(const Color(0xFFD8E4EE), t);

    // Kuyruk üst çatal ucu + yüksek kavisli sırt (y = 1).
    px.p(1, 1, white);
    px.p(4, 1, white);
    px.p(5, 1, hi);
    px.p(6, 1, hi);
    px.p(7, 1, mid);

    // İnce kuyruk sapı (2,2), dolgun gövde ve öne dalan baş (y = 2).
    px.p(2, 2, hi);
    px.p(3, 2, mid);
    px.p(4, 2, white);
    px.p(5, 2, mid);
    px.p(6, 2, hi);
    px.p(7, 2, hi);
    px.p(8, 2, mid);

    // Alt kuyruk çatal ucu (1,3) ve dalış yapan baş (7..8,3); ortada geniş açık kemer.
    px.p(1, 3, mid);
    px.p(7, 3, whiteDk);
    px.p(8, 3, dk);
  } else {
    // Beyaz-kırmızı-siyah (sanke) sıçrayan koi.
    final white = _koiColor(const Color(0xFFFFFFFF), t);
    final whiteDk = _koiColor(const Color(0xFFD2DFEC), t);
    final redHi = _koiColor(const Color(0xFFFF584E), t);
    final red = _koiColor(const Color(0xFFE22024), t);
    final sumi = _koiColor(const Color(0xFF221C26), t);

    // Çatal kuyruk ucu + yüksek kavisli sırt (y = 1).
    px.p(1, 1, white);
    px.p(4, 1, sumi);
    px.p(5, 1, redHi);
    px.p(6, 1, white);
    px.p(7, 1, redHi);

    // İnce kuyruk sapı, gövde ve baş (y = 2).
    px.p(2, 2, whiteDk);
    px.p(3, 2, white);
    px.p(4, 2, red);
    px.p(5, 2, red);
    px.p(6, 2, sumi);
    px.p(7, 2, white);
    px.p(8, 2, red);

    // Alt kuyruk ucu ve baş/çene (y = 3); ortada açık kemer.
    px.p(1, 3, whiteDk);
    px.p(7, 3, whiteDk);
    px.p(8, 3, whiteDk);
  }

  px.outline(_k);

  // Parlak koyu göz (başın sağında, öne bakan).
  px.p(7, 2, _eye);
}

/// Kare 3: koi sıçradıktan/daldıktan sonra kalan su sıçrama halkası (balık yok).
void _drawKoiSplashRing(GPx px, GardenTime t, {required int variant}) {
  // Küçük beyaz damlacıklar (çeşide göre minik doğal konum farkı).
  if (variant == 0) {
    _waterPx(px, t, 3, 0, _splashHi);
    _waterPx(px, t, 6, 0, _splashMid);
    _waterPx(px, t, 1, 1, _splashMid);
    _waterPx(px, t, 8, 1, _splashHi);
  } else {
    _waterPx(px, t, 2, 0, _splashMid);
    _waterPx(px, t, 5, 0, _splashHi);
    _waterPx(px, t, 8, 1, _splashMid);
    _waterPx(px, t, 1, 1, _splashHi);
  }

  // Su yüzeyinde ortası boş eliptik beyaz-mavi halka (y = 2..4).
  _waterPx(px, t, 2, 2, _splashLo);
  _waterPx(px, t, 3, 2, _splashMid);
  _waterPx(px, t, 4, 2, _splashHi);
  _waterPx(px, t, 5, 2, _splashHi);
  _waterPx(px, t, 6, 2, _splashMid);
  _waterPx(px, t, 7, 2, _splashLo);

  _waterPx(px, t, 0, 3, _splashFaint);
  _waterPx(px, t, 1, 3, _splashMid);
  _waterPx(px, t, 2, 3, _splashHi);
  _waterPx(px, t, 7, 3, _splashHi);
  _waterPx(px, t, 8, 3, _splashMid);
  _waterPx(px, t, 9, 3, _splashFaint);

  _waterPx(px, t, 2, 4, _splashLo);
  _waterPx(px, t, 3, 4, _splashHi);
  _waterPx(px, t, 4, 4, _splashMid);
  _waterPx(px, t, 5, 4, _splashMid);
  _waterPx(px, t, 6, 4, _splashHi);
  _waterPx(px, t, 7, 4, _splashLo);
}

// ── 4. Gölet Su Sıçraması ──

/// Su sıçraması boyutu (9×6) ve kare sayısı (3).
const int kSplashW = 9, kSplashH = 6;
const int kSplashFrames = 3;

/// Gölet su sıçraması 9×6 (kurbağa atlayışı veya koi dalışı için).
///
/// [frame]:
/// - `0`: yükselen damlacıklar (dar, enerjik çıkış)
/// - `1`: tepe noktası (en yüksek ve en parlak taç)
/// - `2`: düşen damlacıklar ve genişleyen su halkası
PixelCanvas paintPondSplash(int frame) {
  final px = GPx.size(kSplashW, kSplashH);
  final f = _mod(frame, kSplashFrames);

  switch (f) {
    case 0: // Yükselen damlacıklar (iki yana açılan enerjik çıkış)
      px.p(4, 1, _splashHi);
      px.p(2, 2, _splashMid);
      px.p(4, 2, _splashMid);
      px.p(6, 2, _splashHi);
      px.p(3, 3, _splashHi);
      px.p(4, 3, _splashHi);
      px.p(5, 3, _splashMid);
      px.p(2, 4, _splashLo);
      px.p(3, 4, _splashHi);
      px.p(4, 4, _splashMid);
      px.p(5, 4, _splashHi);
      px.p(6, 4, _splashLo);
      px.p(2, 5, _splashFaint);
      px.p(3, 5, _splashMid);
      px.p(4, 5, _splashHi);
      px.p(5, 5, _splashMid);
      px.p(6, 5, _splashFaint);

    case 1: // Tepe noktası (organik fıskiye yayı ve köpük halkası)
      px.p(2, 0, _splashMid);
      px.p(4, 0, _splashHi);
      px.p(6, 0, _splashLo);
      px.p(1, 1, _splashHi);
      px.p(4, 1, _splashMid);
      px.p(6, 1, _splashHi);
      px.p(7, 1, _splashMid);
      px.p(2, 2, _splashMid);
      px.p(6, 2, _splashMid);
      px.p(3, 3, _splashLo);
      px.p(5, 3, _splashLo);
      px.p(1, 4, _splashLo);
      px.p(2, 4, _splashHi);
      px.p(6, 4, _splashHi);
      px.p(7, 4, _splashLo);
      px.p(2, 5, _splashLo);
      px.p(3, 5, _splashMid);
      px.p(4, 5, _splashHi);
      px.p(5, 5, _splashMid);
      px.p(6, 5, _splashLo);

    default: // Düşen damlacıklar ve genişleyen dış halka
      px.p(1, 2, _splashMid);
      px.p(7, 2, _splashHi);
      px.p(0, 3, _splashHi);
      px.p(8, 3, _splashMid);
      px.p(0, 4, _splashFaint);
      px.p(1, 4, _splashHi);
      px.p(2, 4, _splashFaint);
      px.p(6, 4, _splashFaint);
      px.p(7, 4, _splashHi);
      px.p(8, 4, _splashFaint);
      px.p(1, 5, _splashLo);
      px.p(2, 5, _splashHi);
      px.p(3, 5, _splashMid);
      px.p(4, 5, _splashFaint);
      px.p(5, 5, _splashMid);
      px.p(6, 5, _splashHi);
      px.p(7, 5, _splashLo);
  }

  return px.c;
}
