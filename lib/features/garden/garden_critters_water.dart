import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_px.dart';
import 'garden_time.dart';

/// Aşk Bahçesi'nin gölet ve hava canlıları: yeşilbaş ördekler (erkek ve dişi),
/// üç farklı renkte kelebekler ve gece parlayan ateşböcekleri.
///
/// Tüm canlılar sağa bakar (oyun sola giderken yatay aynalar), üstten-soldan
/// ışıklıdır ve bahçenin diğer piksel çizimleriyle uyumlu koyu kahve dış hat
/// (`0xFF3B2416`) ile 3-4 tonlu gölgeleme kullanır.

// ── Ortak palet ve yardımcılar ──

const _k = Color(0xFF3B2416);
const _eye = Color(0xFF1A100B);

// Ördek ayak ve bacak tonları (açık mavi-beyaz kış buzunda da net okunur).
const _footHi = Color(0xFFFFA838);
const _foot = Color(0xFFEA761C);
const _footDk = Color(0xFFB8480E);

// Su halkası (y = 9'da yarı saydam beyaz/mavi).
const _ripHi = Color(0xD8FFFFFF);
const _ripMid = Color(0xA8C8EEFF);
const _ripLo = Color(0x7482C8F0);

// Erkek yeşilbaş (drake) paleti.
const _drakeHeadHi = Color(0xFF42B87A);
const _drakeHead = Color(0xFF218A56);
const _drakeHeadDk = Color(0xFF145E3E);

const _collarHi = Color(0xFFFFFFFF);
const _collar = Color(0xFFE4ECF4);

const _chestHi = Color(0xFFB85C3A);
const _chest = Color(0xFF8F3E24);
const _chestDk = Color(0xFF662916);

const _greyHi = Color(0xFFDCE2E8);
const _grey = Color(0xFFB4BDC8);
const _greyMid = Color(0xFF8B95A3);
const _greyDk = Color(0xFF636C7B);
const _speculum = Color(0xFF3468B4);

const _tailDark = Color(0xFF2B2426);
const _tailMid = Color(0xFF483F44);

const _drakeBillHi = Color(0xFFFFDF54);
const _drakeBill = Color(0xFFF5B426);
const _drakeBillDk = Color(0xFFD28416);

// Dişi ördek (hen) paleti: benekli sıcak kahverengi ve koyu göz şeridi.
const _henHi = Color(0xFFE8C696);
const _henLt = Color(0xFFCC9A64);
const _hen = Color(0xFF9E6B3E);
const _henDk = Color(0xFF6E4526);
const _henStripe = Color(0xFF462714);

const _henBillHi = Color(0xFFF09848);
const _henBill = Color(0xFFD4722A);
const _henBillDk = Color(0xFFA64E18);

int _mod(int v, int n) => ((v % n) + n) % n;

/// Renk tonunu [t.soft] ile gün evresine uydururken saydamlığı korur.
void _waterPx(GPx px, GardenTime t, int x, int y, Color col) {
  final tinted = t.soft(col.withValues(alpha: 1.0)).withValues(alpha: col.a);
  px.lit(x, y, 1, 1, tinted);
}

// ── 1. Gölet ördekleri ──

/// Ördek boyutu (12×10), su/zemin temas noktası (6, 9) ve kare sayısı (6).
const int kDuckW = 12, kDuckH = 10;
const (int, int) kDuckAnchor = (6, 9);
const int kDuckFrames = 6;

/// Sağa bakan gölet ördeği 12×10; temas noktası (6, 9).
///
/// [drake] `true` ise parlak yeşil başlı, beyaz yakalı, kestane göğüslü ve
/// kıvrık koyu kuyruklu erkek yeşilbaş; `false` ise benekli sıcak kahverengi,
/// koyu göz şeritli dişi ördek çizilir.
///
/// [frame]:
/// - `0`: yüzme A (sakin süzülüş)
/// - `1`: yüzme B (kürek çekiş: hafif alçalma ve değişen su halkası)
/// - `2`: suya dalış (baş su altında, kuyruk ve turuncu ayaklar havada)
/// - `3`: paytak yürüyüş A (donmuş gölette turuncu bacaklar üzerinde)
/// - `4`: paytak yürüyüş B (diğer adım)
/// - `5`: buzda kayma (karın üstü, kanatlar hafif açık, neşeli)
PixelCanvas paintDuck(int frame, GardenTime t, {required bool drake}) {
  final px = GPx.size(kDuckW, kDuckH, t.soft);
  final f = _mod(frame, kDuckFrames);

  switch (f) {
    case 0:
      _drawDuckSwim(px, t, drake: drake, bob: false);
    case 1:
      _drawDuckSwim(px, t, drake: drake, bob: true);
    case 2:
      _drawDuckDabble(px, t, drake: drake);
    case 3:
      _drawDuckWaddle(px, drake: drake, stepB: false);
    case 4:
      _drawDuckWaddle(px, drake: drake, stepB: true);
    default:
      _drawDuckSlide(px, drake: drake);
  }

  return px.c;
}

/// Ördek başı ve gagası: ([hx], [hy]) başın sol üst köşesi (3×3), gaga sağda.
void _drawDuckHead(
  GPx px,
  int hx,
  int hy, {
  required bool drake,
  bool billUp = false,
}) {
  if (drake) {
    // Parlak zümrüt yeşil baş (üst-sol parıltılı).
    px.p(hx, hy, _drakeHeadHi);
    px.p(hx + 1, hy, _drakeHeadHi);
    px.p(hx + 2, hy, _drakeHead);
    px.p(hx, hy + 1, _drakeHead);
    px.p(hx + 1, hy + 1, _drakeHead);
    px.p(hx + 2, hy + 1, _drakeHead);
    px.p(hx, hy + 2, _drakeHead);
    px.p(hx + 1, hy + 2, _drakeHeadDk);
    px.p(hx + 2, hy + 2, _drakeHeadDk);
    // Sarı-turuncu geniş ördek gagası.
    px.p(hx + 3, hy + 1, _drakeBillHi);
    px.p(hx + 4, hy + 1, _drakeBill);
    if (billUp) {
      px.p(hx + 4, hy, _drakeBillHi);
    } else {
      px.p(hx + 3, hy + 2, _drakeBillDk);
    }
  } else {
    // Benekli sıcak kahverengi baş ve belirgin koyu göz şeridi.
    px.p(hx, hy, _henHi);
    px.p(hx + 1, hy, _henHi);
    px.p(hx + 2, hy, _henLt);
    px.p(hx, hy + 1, _henStripe);
    px.p(hx + 1, hy + 1, _henStripe);
    px.p(hx + 2, hy + 1, _henDk);
    px.p(hx, hy + 2, _henLt);
    px.p(hx + 1, hy + 2, _henHi);
    px.p(hx + 2, hy + 2, _henLt);
    // Turuncu-kahverengi gaga.
    px.p(hx + 3, hy + 1, _henBillHi);
    px.p(hx + 4, hy + 1, _henBill);
    if (billUp) {
      px.p(hx + 4, hy, _henBillHi);
    } else {
      px.p(hx + 3, hy + 2, _henBillDk);
    }
  }
}

/// Kare 0 ve 1: su üstünde yüzen ördek + y = 9'da yarı saydam su halkası.
void _drawDuckSwim(GPx px, GardenTime t,
    {required bool drake, required bool bob}) {
  final dy = bob ? 1 : 0;

  // Baş (kare 1'de kürek hamlesiyle 1px alçalır).
  _drawDuckHead(px, 6, 1 + dy, drake: drake);

  if (drake) {
    // İnce beyaz boyun halkası.
    px.p(6, 4 + dy, _collarHi);
    px.p(7, 4 + dy, _collar);

    // Kuyruk kıvrımı ve su üstü gövde.
    if (!bob) {
      px.p(1, 4, _tailDark);
      px.p(2, 5, _tailMid);
      px.p(3, 5, _greyHi);
      px.p(4, 5, _greyHi);
      px.p(5, 5, _grey);
      px.p(6, 5, _chestHi);
      px.p(7, 5, _chestHi);
      px.p(8, 5, _chest);

      px.p(2, 6, _grey);
      px.p(3, 6, _greyMid);
      px.p(4, 6, _speculum);
      px.p(5, 6, _greyMid);
      px.p(6, 6, _grey);
      px.p(7, 6, _chest);
      px.p(8, 6, _chestDk);

      px.p(3, 7, _greyDk);
      px.p(4, 7, _greyDk);
      px.p(5, 7, _greyMid);
      px.p(6, 7, _greyDk);
      px.p(7, 7, _chestDk);
      px.p(8, 7, _chestDk);
    } else {
      // Hafif suya gömülü, kuyruk kürek itişiyle dengelenir.
      px.p(1, 5, _tailDark);
      px.p(2, 6, _tailMid);
      px.p(3, 6, _greyHi);
      px.p(4, 6, _greyHi);
      px.p(5, 6, _grey);
      px.p(6, 6, _chestHi);
      px.p(7, 6, _chestHi);
      px.p(8, 6, _chest);

      px.p(2, 7, _greyDk);
      px.p(3, 7, _greyMid);
      px.p(4, 7, _speculum);
      px.p(5, 7, _greyDk);
      px.p(6, 7, _greyDk);
      px.p(7, 7, _chest);
      px.p(8, 7, _chestDk);
    }
  } else {
    // Dişi ördek: sıcak kahverengi boyun ve kanat desenli benekli gövde.
    px.p(6, 4 + dy, _henLt);
    px.p(7, 4 + dy, _hen);

    if (!bob) {
      px.p(1, 4, _henDk);
      px.p(2, 5, _hen);
      px.p(3, 5, _henHi);
      px.p(4, 5, _henHi);
      px.p(5, 5, _henLt);
      px.p(6, 5, _henLt);
      px.p(7, 5, _henHi);
      px.p(8, 5, _henLt);

      px.p(2, 6, _henLt);
      px.p(3, 6, _henDk);
      px.p(4, 6, _hen);
      px.p(5, 6, _henDk);
      px.p(6, 6, _hen);
      px.p(7, 6, _henLt);
      px.p(8, 6, _hen);

      px.p(3, 7, _henDk);
      px.p(4, 7, _henDk);
      px.p(5, 7, _hen);
      px.p(6, 7, _henDk);
      px.p(7, 7, _hen);
      px.p(8, 7, _henDk);
    } else {
      px.p(1, 5, _henDk);
      px.p(2, 6, _hen);
      px.p(3, 6, _henHi);
      px.p(4, 6, _henHi);
      px.p(5, 6, _henLt);
      px.p(6, 6, _henLt);
      px.p(7, 6, _henHi);
      px.p(8, 6, _hen);

      px.p(2, 7, _henDk);
      px.p(3, 7, _henDk);
      px.p(4, 7, _hen);
      px.p(5, 7, _henDk);
      px.p(6, 7, _hen);
      px.p(7, 7, _hen);
      px.p(8, 7, _henDk);
    }
  }

  px.outline(_k);

  // Göz (dış hattan sonra keskin nokta).
  px.p(7, 2 + dy, _eye);

  // y = 9: 1px yarı saydam su halkası (kare 0 ve 1 arasında dalga kayar).
  if (!bob) {
    _waterPx(px, t, 2, 9, _ripLo);
    _waterPx(px, t, 3, 9, _ripHi);
    _waterPx(px, t, 4, 9, _ripMid);
    _waterPx(px, t, 5, 9, _ripLo);
    _waterPx(px, t, 6, 9, _ripMid);
    _waterPx(px, t, 7, 9, _ripHi);
    _waterPx(px, t, 8, 9, _ripMid);
    _waterPx(px, t, 9, 9, _ripLo);
  } else {
    _waterPx(px, t, 1, 9, _ripLo);
    _waterPx(px, t, 2, 9, _ripHi);
    _waterPx(px, t, 3, 9, _ripMid);
    _waterPx(px, t, 5, 9, _ripHi);
    _waterPx(px, t, 6, 9, _ripHi);
    _waterPx(px, t, 7, 9, _ripMid);
    _waterPx(px, t, 9, 9, _ripMid);
    _waterPx(px, t, 10, 9, _ripLo);
    // Kürek arkasında minik sıçrama parıltısı.
    _waterPx(px, t, 1, 8, _ripMid);
  }
}

/// Kare 2: suya dalmış ördek (baş su altında, kuyruk ve turuncu ayaklar yukarıda).
void _drawDuckDabble(GPx px, GardenTime t, {required bool drake}) {
  // Yukarı dikilmiş kuyruk ve öne eğilip suya dalan tombul gövde.
  if (drake) {
    // Koyu kıvrık kuyruk en üstte; hemen altında beyaz kuyruk altı tüyleriyle net kontrast.
    px.p(5, 1, _tailDark);
    px.p(6, 1, _tailMid);
    px.p(5, 2, _collarHi);
    px.p(6, 2, _collar);

    px.p(5, 3, _greyHi);
    px.p(6, 3, _greyHi);
    px.p(7, 3, _grey);

    px.p(4, 4, _greyHi);
    px.p(5, 4, _grey);
    px.p(6, 4, _greyMid);
    px.p(7, 4, _grey);
    px.p(8, 4, _greyDk);

    px.p(4, 5, _grey);
    px.p(5, 5, _greyMid);
    px.p(6, 5, _speculum);
    px.p(7, 5, _greyMid);
    px.p(8, 5, _chestHi);

    px.p(5, 6, _greyDk);
    px.p(6, 6, _greyDk);
    px.p(7, 6, _chest);
    px.p(8, 6, _chest);

    px.p(6, 7, _chest);
    px.p(7, 7, _chestDk);
    px.p(8, 7, _chestDk);
  } else {
    // Dişi ördek: sıcak kahverengi kuyruk ucu ve açık krem sağrı vurgusu.
    px.p(5, 1, _henStripe);
    px.p(6, 1, _henDk);
    px.p(5, 2, _henHi);
    px.p(6, 2, _henLt);

    px.p(5, 3, _henHi);
    px.p(6, 3, _henLt);
    px.p(7, 3, _hen);

    px.p(4, 4, _henHi);
    px.p(5, 4, _henLt);
    px.p(6, 4, _henDk);
    px.p(7, 4, _henLt);
    px.p(8, 4, _hen);

    px.p(4, 5, _henLt);
    px.p(5, 5, _henDk);
    px.p(6, 5, _henHi);
    px.p(7, 5, _hen);
    px.p(8, 5, _henLt);

    px.p(5, 6, _henDk);
    px.p(6, 6, _hen);
    px.p(7, 6, _henDk);
    px.p(8, 6, _hen);

    px.p(6, 7, _henDk);
    px.p(7, 7, _hen);
    px.p(8, 7, _henDk);
  }

  px.outline(_k);

  // Havada çırpınan iki ayrı turuncu perdeli ayak (dış hattan sonra: ince ve net).
  // Üst ayak
  px.p(1, 2, _footHi);
  px.p(2, 2, _footHi);
  px.p(2, 3, _foot);
  px.p(3, 3, _footDk);
  // Alt ayak (arada 1px boşlukla iki ayrı ayak okunur)
  px.p(1, 5, _foot);
  px.p(2, 5, _footHi);
  px.p(2, 6, _footDk);
  px.p(3, 6, _footDk);

  // Dalış çevresinde hareketli yarı saydam su halkası (y = 9).
  _waterPx(px, t, 3, 9, _ripLo);
  _waterPx(px, t, 4, 9, _ripHi);
  _waterPx(px, t, 5, 9, _ripMid);
  _waterPx(px, t, 6, 9, _ripHi);
  _waterPx(px, t, 7, 9, _ripHi);
  _waterPx(px, t, 8, 9, _ripMid);
  _waterPx(px, t, 9, 9, _ripHi);
  _waterPx(px, t, 10, 9, _ripLo);
  _waterPx(px, t, 9, 8, _ripMid);
}

/// Kare 3 ve 4: donmuş gölette turuncu bacaklar üzerinde paytak yürüyüş.
void _drawDuckWaddle(GPx px, {required bool drake, required bool stepB}) {
  final tailY = stepB ? 3 : 4;

  _drawDuckHead(px, 6, 1, drake: drake);

  if (drake) {
    // İnce beyaz yaka.
    px.p(6, 4, _collarHi);
    px.p(7, 4, _collar);

    // Kuyruk kıvrımı ve ayakta gövde (y = 4..6; dış hat y = 7).
    px.p(1, tailY, _tailDark);
    px.p(2, 4, _tailMid);
    px.p(3, 4, _greyHi);
    px.p(4, 4, _greyHi);
    px.p(5, 4, _grey);

    px.p(2, 5, _grey);
    px.p(3, 5, _greyMid);
    px.p(4, 5, _speculum);
    px.p(5, 5, _greyMid);
    px.p(6, 5, _chestHi);
    px.p(7, 5, _chestHi);
    px.p(8, 5, _chest);

    px.p(3, 6, _greyDk);
    px.p(4, 6, _greyDk);
    px.p(5, 6, _greyMid);
    px.p(6, 6, _chest);
    px.p(7, 6, _chestDk);
    px.p(8, 6, _chestDk);
  } else {
    // Benekli sıcak kahverengi gövde.
    px.p(6, 4, _henLt);
    px.p(7, 4, _hen);

    px.p(1, tailY, _henDk);
    px.p(2, 4, _hen);
    px.p(3, 4, _henHi);
    px.p(4, 4, _henHi);
    px.p(5, 4, _henLt);

    px.p(2, 5, _henLt);
    px.p(3, 5, _henDk);
    px.p(4, 5, _hen);
    px.p(5, 5, _henDk);
    px.p(6, 5, _henLt);
    px.p(7, 5, _henHi);
    px.p(8, 5, _hen);

    px.p(3, 6, _henDk);
    px.p(4, 6, _henDk);
    px.p(5, 6, _hen);
    px.p(6, 6, _hen);
    px.p(7, 6, _henDk);
    px.p(8, 6, _henDk);
  }

  px.outline(_k);

  // Göz.
  px.p(7, 2, _eye);

  // Turuncu bacaklar ve perdeli ayaklar (y = 9 zemine basar).
  if (!stepB) {
    // Geniş paytak adım: arka bacak geride, ön bacak önde yere basar.
    px.p(4, 8, _footDk);
    px.p(3, 9, _footDk);
    px.p(4, 9, _foot);
    px.p(7, 8, _footHi);
    px.p(7, 9, _foot);
    px.p(8, 9, _footHi);
  } else {
    // Geçiş adımı: orta bacak sağlam basar, diğer ayak adım için kalkar.
    px.p(5, 8, _footHi);
    px.p(5, 9, _foot);
    px.p(6, 9, _footHi);
    px.p(3, 8, _footDk);
    px.p(4, 8, _footDk);
  }
}

/// Kare 5: buzda karın üstü neşeli kayış (kanatlar hafif açık, ayaklar y = 9).
void _drawDuckSlide(GPx px, {required bool drake}) {
  // Öne ve hafif yukarı uzanmış neşeli baş (gülümseyen kalkık gaga).
  _drawDuckHead(px, 6, 3, drake: drake, billUp: true);

  if (drake) {
    // Geriye doğru zarifçe açılmış kanat (baş ile arada nefes payı var).
    px.p(2, 4, _greyHi);
    px.p(3, 4, _greyHi);
    px.p(3, 5, _grey);
    px.p(4, 5, _greyMid);

    // Kuyruk, beyaz yaka ve buza yaslı kayan gövde (alt dış hat y = 9).
    px.p(1, 6, _tailDark);
    px.p(2, 6, _tailMid);
    px.p(3, 6, _greyHi);
    px.p(4, 6, _grey);
    px.p(5, 6, _grey);
    px.p(6, 6, _collarHi);
    px.p(7, 6, _collar);
    px.p(8, 6, _chestHi);

    px.p(2, 7, _grey);
    px.p(3, 7, _greyMid);
    px.p(4, 7, _speculum);
    px.p(5, 7, _greyMid);
    px.p(6, 7, _chestHi);
    px.p(7, 7, _chest);
    px.p(8, 7, _chest);
    px.p(9, 7, _chestHi);

    px.p(3, 8, _greyDk);
    px.p(4, 8, _greyDk);
    px.p(5, 8, _greyDk);
    px.p(6, 8, _chestDk);
    px.p(7, 8, _chestDk);
    px.p(8, 8, _chestDk);
  } else {
    // Dişi ördek: geriye açılmış benekli kanat ve kayan gövde.
    px.p(2, 4, _henHi);
    px.p(3, 4, _henHi);
    px.p(3, 5, _henLt);
    px.p(4, 5, _henDk);

    px.p(1, 6, _henDk);
    px.p(2, 6, _hen);
    px.p(3, 6, _henHi);
    px.p(4, 6, _henLt);
    px.p(5, 6, _hen);
    px.p(6, 6, _henLt);
    px.p(7, 6, _henHi);
    px.p(8, 6, _henLt);

    px.p(2, 7, _henLt);
    px.p(3, 7, _henDk);
    px.p(4, 7, _henHi);
    px.p(5, 7, _henDk);
    px.p(6, 7, _henLt);
    px.p(7, 7, _hen);
    px.p(8, 7, _hen);
    px.p(9, 7, _henLt);

    px.p(3, 8, _henDk);
    px.p(4, 8, _henDk);
    px.p(5, 8, _hen);
    px.p(6, 8, _henDk);
    px.p(7, 8, _henDk);
    px.p(8, 8, _henDk);
  }

  px.outline(_k);

  // Neşeli göz ve arkaya uzanıp y = 9'da buza değen ince turuncu perdeli ayak.
  px.p(7, 4, _eye);
  px.p(1, 8, _footHi);
  px.p(0, 9, _foot);
  px.p(1, 9, _footHi);
  px.p(2, 9, _footDk);
}

// ── 2. Kelebekler ──

/// Kelebek boyutu (7×6), kare sayısı (2) ve renk çeşidi sayısı (3).
const int kButterflyW = 7, kButterflyH = 6;
const int kButterflyFrames = 2;
const int kButterflyVariants = 3;

/// Bahçe kelebeği 7×6.
///
/// [frame]: `0` kanatlar geniş açık, `1` kanatlar yukarı dar katlı.
/// [variant]:
/// - `0`: limon sarısı
/// - `1`: siyah damarlı ve beyaz benekli turuncu (kral kelebeği)
/// - `2`: gök mavisi
PixelCanvas paintButterfly(int frame, int variant) {
  final px = GPx.size(kButterflyW, kButterflyH);
  final folded = _mod(frame, kButterflyFrames) == 1;
  final v = _mod(variant, kButterflyVariants);

  const body = Color(0xFF2A1C14);
  const bodyHi = Color(0xFF4A3426);

  if (!folded) {
    // Kare 0: kanatlar geniş açık.
    switch (v) {
      case 0: // Limon sarısı
        const hi = Color(0xFFFFFA9E);
        const lt = Color(0xFFFFE844);
        const md = Color(0xFFF0C220);
        const dk = Color(0xFFC99016);
        // Sol kanat (üst-sol ışıklı)
        px.p(1, 0, hi);
        px.p(2, 0, lt);
        px.p(0, 1, hi);
        px.p(1, 1, hi);
        px.p(2, 1, lt);
        px.p(0, 2, lt);
        px.p(1, 2, lt);
        px.p(2, 2, md);
        px.p(1, 3, md);
        px.p(2, 3, lt);
        px.p(1, 4, dk);
        px.p(2, 4, md);
        px.p(2, 5, dk);
        // Sağ kanat (hafif daha sıcak gölgeli)
        px.p(4, 0, lt);
        px.p(5, 0, lt);
        px.p(4, 1, lt);
        px.p(5, 1, hi);
        px.p(6, 1, md);
        px.p(4, 2, md);
        px.p(5, 2, lt);
        px.p(6, 2, dk);
        px.p(4, 3, md);
        px.p(5, 3, md);
        px.p(4, 4, md);
        px.p(5, 4, dk);
        px.p(4, 5, dk);

      case 1: // Siyah damarlı ve beyaz benekli turuncu
        const hi = Color(0xFFFFAF38);
        const md = Color(0xFFF07416);
        const dk = Color(0xFFC44B10);
        const vein = Color(0xFF281912);
        const dot = Color(0xFFFFFBF0);
        // Sol kanat
        px.p(1, 0, vein);
        px.p(2, 0, hi);
        px.p(0, 1, vein);
        px.p(1, 1, dot);
        px.p(2, 1, hi);
        px.p(0, 2, vein);
        px.p(1, 2, hi);
        px.p(2, 2, vein);
        px.p(1, 3, md);
        px.p(2, 3, md);
        px.p(1, 4, vein);
        px.p(2, 4, dk);
        px.p(2, 5, vein);
        // Sağ kanat
        px.p(4, 0, hi);
        px.p(5, 0, vein);
        px.p(4, 1, hi);
        px.p(5, 1, dot);
        px.p(6, 1, vein);
        px.p(4, 2, vein);
        px.p(5, 2, md);
        px.p(6, 2, vein);
        px.p(4, 3, md);
        px.p(5, 3, dk);
        px.p(4, 4, dk);
        px.p(5, 4, vein);
        px.p(4, 5, vein);

      default: // Gök mavisi
        const hi = Color(0xFFB8ECFF);
        const lt = Color(0xFF66C8FF);
        const md = Color(0xFF389AE6);
        const dk = Color(0xFF225FA8);
        // Sol kanat
        px.p(1, 0, hi);
        px.p(2, 0, lt);
        px.p(0, 1, lt);
        px.p(1, 1, hi);
        px.p(2, 1, lt);
        px.p(0, 2, md);
        px.p(1, 2, lt);
        px.p(2, 2, md);
        px.p(1, 3, md);
        px.p(2, 3, lt);
        px.p(1, 4, dk);
        px.p(2, 4, md);
        px.p(2, 5, dk);
        // Sağ kanat
        px.p(4, 0, lt);
        px.p(5, 0, md);
        px.p(4, 1, lt);
        px.p(5, 1, hi);
        px.p(6, 1, md);
        px.p(4, 2, md);
        px.p(5, 2, lt);
        px.p(6, 2, dk);
        px.p(4, 3, md);
        px.p(5, 3, md);
        px.p(4, 4, md);
        px.p(5, 4, dk);
        px.p(4, 5, dk);
    }

    // Ortada ince koyu gövde.
    px.p(3, 1, body);
    px.p(3, 2, bodyHi);
    px.p(3, 3, body);
    px.p(3, 4, body);
  } else {
    // Kare 1: kanatlar yukarı doğru dar katlı.
    switch (v) {
      case 0: // Limon sarısı
        const hi = Color(0xFFFFFA9E);
        const lt = Color(0xFFFFE844);
        const md = Color(0xFFF0C220);
        const dk = Color(0xFFC99016);
        px.p(2, 0, hi);
        px.p(4, 0, lt);
        px.p(1, 1, hi);
        px.p(2, 1, lt);
        px.p(4, 1, lt);
        px.p(5, 1, md);
        px.p(2, 2, md);
        px.p(4, 2, md);
        px.p(2, 3, dk);
        px.p(4, 3, dk);

      case 1: // Siyah damarlı ve beyaz benekli turuncu
        const hi = Color(0xFFFFAF38);
        const md = Color(0xFFF07416);
        const vein = Color(0xFF281912);
        const dot = Color(0xFFFFFBF0);
        px.p(2, 0, vein);
        px.p(4, 0, vein);
        px.p(1, 1, dot);
        px.p(2, 1, hi);
        px.p(4, 1, hi);
        px.p(5, 1, dot);
        px.p(2, 2, md);
        px.p(4, 2, md);
        px.p(2, 3, vein);
        px.p(4, 3, vein);

      default: // Gök mavisi
        const hi = Color(0xFFB8ECFF);
        const lt = Color(0xFF66C8FF);
        const md = Color(0xFF389AE6);
        const dk = Color(0xFF225FA8);
        px.p(2, 0, hi);
        px.p(4, 0, lt);
        px.p(1, 1, lt);
        px.p(2, 1, hi);
        px.p(4, 1, lt);
        px.p(5, 1, md);
        px.p(2, 2, md);
        px.p(4, 2, md);
        px.p(2, 3, dk);
        px.p(4, 3, dk);
    }

    // Ortada ince koyu gövde.
    px.p(3, 2, bodyHi);
    px.p(3, 3, body);
    px.p(3, 4, body);
  }

  return px.c;
}

// ── 3. Ateşböceği ──

/// Ateşböceği boyutu (5×5) ve kare sayısı (3); ışık merkezi (2, 2).
const int kFireflyW = 5, kFireflyH = 5;
const int kFireflyFrames = 3;

/// Gece parlayan ateşböceği 5×5; merkez (2, 2).
///
/// [frame]:
/// - `0`: sönük (minik koyu gövde, soluk sarı ışık)
/// - `1`: orta parlaklık
/// - `2`: parlak (sarı-yeşil çekirdek ve yumuşak yarı saydam hale pikselleri)
PixelCanvas paintFirefly(int frame) {
  final px = GPx.size(kFireflyW, kFireflyH);
  final f = _mod(frame, kFireflyFrames);

  const body = Color(0xFF443428);
  const wing = Color(0x9882786C);

  switch (f) {
    case 0: // Sönük
      px.p(3, 2, body);
      px.p(2, 1, wing);
      px.p(2, 2, const Color(0xD8C6CE52));
      px.p(1, 2, const Color(0x40A4B838));

    case 1: // Orta parlaklık
      // Yumuşak dış hale (köşeler)
      const outer = Color(0x40A2E43E);
      px.p(1, 1, outer);
      px.p(3, 1, outer);
      px.p(1, 3, outer);
      px.p(3, 3, outer);
      // İç hale (dört yön)
      const inner = Color(0xA0CEFA50);
      px.p(2, 1, inner);
      px.p(1, 2, inner);
      px.p(3, 2, const Color(0xFF4A4224)); // ışığın önündeki minik gövde
      px.p(3, 2, inner);
      px.p(2, 3, inner);
      // Sarı-yeşil merkez
      px.p(2, 2, const Color(0xFFF2FF80));

    default: // Kare 2: parlak sarı-yeşil çekirdek ve geniş yumuşak hale
      const farHalo = Color(0x4296E63A);
      const diagHalo = Color(0x82B8F446);
      const nearHalo = Color(0xDCDEFF62);
      const core = Color(0xFFFFFFC0);

      // En dış uç hale pikselleri
      px.p(2, 0, farHalo);
      px.p(0, 2, farHalo);
      px.p(4, 2, farHalo);
      px.p(2, 4, farHalo);
      // Çapraz orta hale
      px.p(1, 1, diagHalo);
      px.p(3, 1, diagHalo);
      px.p(1, 3, diagHalo);
      px.p(3, 3, diagHalo);
      // İç parlak sarı-yeşil halka
      px.p(2, 1, nearHalo);
      px.p(1, 2, nearHalo);
      px.p(3, 2, nearHalo);
      px.p(2, 3, nearHalo);
      // Parlak çekirdek (2, 2)
      px.p(2, 2, core);
  }

  return px.c;
}
