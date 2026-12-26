// Çiftliğin canlılarının çizimleri: sekiz ziyaretçi ve tüccar (yürüyen
// kareler ve portre), tüccarın tezgâhı, inek, koyun, sıcak hava balonu, teslimat kamyoneti ve ufak
// parçalar (konuşma balonu, şemsiye, sandık, süt güğümü, kalp).
//
// Hepsi bahçenin dilinde: üst-sol ışık, tek piksel koyu dış hat, `t.soft`
// gün evresi gölgesi. Davranış: garden_farm_life.dart.

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../core/utils/pixel_canvas.dart';
import '../look2/look.dart' show newLook;
import 'garden_px.dart';
import 'garden_time.dart';

const _k = Color(0xFF3B2416);
const _skinHi = Color(0xFFFFE8D2);
const _skin = Color(0xFFFCD2B0);
const _skinDk = Color(0xFFE0A680);
const _eye = Color(0xFF281810);
const _blush = Color(0xFFF79A92);
const _smile = Color(0xFFC8604E);
const _white = Color(0xFFFFFFFF);
const _paper = Color(0xFFFFF6E3);
const _paperDk = Color(0xFFE6D2B0);
const _gold = Color(0xFFFFD24A), _goldDk = Color(0xFFC98A1E);
const _wood = Color(0xFFB07A4C), _woodLt = Color(0xFFD19A68);
const _woodDk = Color(0xFF7A4A2E);
const _strawHi = Color(0xFFFFF0B8), _straw = Color(0xFFF2D07C);
const _strawDk = Color(0xFFC59A48);
const _red = Color(0xFFE0455A), _redLt = Color(0xFFFF7F8E);
const _redDk = Color(0xFFA82A40);

typedef _C3 = (Color hi, Color mid, Color dk);

// ── Ziyaretçiler ──

/// Bir ziyaretçi karesi. Ayak noktası [kVisitorAnchor].
const int kVisitorW = 18, kVisitorH = 24;
const (int, int) kVisitorAnchor = (9, 23);

/// Kareler: 0-2 öne (duruş, adım, adım), 3-5 arkaya, 6-8 sağa, 9-11 sola,
/// 12-13 sevinç (kollar yukarıda), 14 omuz silkme, 15 göz kırpma,
/// 16-17 el sallama.
const int kVisitorFrames = 18;

/// Yeni görünümde kareler sürer: 18-25 öne yürüyüş (8 kare), 26-33 arkaya,
/// 34-41 sağa, 42-49 sola, 50-53 soluk alıp verme, 54-57 sevinç, 58-61 el
/// sallama.
const int kVisitorFramesNew = 62;

/// Yeni görünümün akıcı karesi; eskisinde [old].
int visitorWalkFrame(int dir, double gone, double stride, int old) =>
    newLook.value
        ? 18 + dir * 8 + (gone / (stride * (stride > 5 ? .42 : .3))).floor() % 8
        : old;
int visitorIdleFrame(double t, int old) =>
    newLook.value && old == 0 ? 50 + (t * 2.2).floor() % 4 : old;
int visitorCheerFrame(double t) =>
    newLook.value ? 54 + (t * 9).floor() % 4 : 12 + (t * 6).floor() % 2;
int visitorWaveFrame(double t) =>
    newLook.value ? 58 + (t * 8).floor() % 4 : 16 + (t * 5).floor() % 2;

/// Ek karelerin duruşu: gövdenin yükselişi, ayaklar ve kollar.
class _Move {
  const _Move(
      {this.walk = -1,
      this.breath = 0,
      this.sink = 0,
      this.half = false,
      this.hand = -1});

  /// Yürüyüşün karesi (0-7); değilse -1.
  final int walk;

  /// Göğüs ve baş kaç piksel kalkar; dizler kaç piksel çöker.
  final int breath, sink;

  /// Kollar yarı açık (sevincin başı ve sonu).
  final bool half;

  /// Sallanan elin yeri (0-2); değilse -1.
  final int hand;

  /// Geçişte beden bir piksel yükselir.
  int get bob => walk >= 0 && (walk % 4 == 2 || walk % 4 == 3) ? 1 : 0;

  /// Yandan ayağın kalçaya göre yeri ve yerden yüksekliği. Yere basan ayak
  /// her karede geri gider, havadaki öne döner.
  (int, int) foot(bool near) => const [
        (3, 0),
        (1, 0),
        (0, 0),
        (-2, 0),
        (-3, 1),
        (-2, 2),
        (1, 1),
        (3, 1)
      ][(walk + (near ? 0 : 4)) % 8];

  /// Yakın kol; aynı yandaki bacağın tersine sallanır.
  int get swing => const [-2, -1, 0, 1, 2, 1, 0, -1][walk % 8];

  /// Önden ve arkadan: [i]. ayak ne kadar kalkık.
  int lift(int i) => const [0, 1, 2, 1, 0, 0, 0, 0][(walk + i * 4) % 8];
}

class _Folk {
  const _Folk(this.hair, this.top, this.pants, this.accent,
      {this.sleeve,
      this.shoe = const Color(0xFF5A3826),
      this.robe = false,
      this.child = false});

  /// Saç, üst, alt ve kişiye özgü vurgu (atkı, şemsiye) renkleri.
  final _C3 hair, top, pants, accent;
  final _C3? sleeve;
  final Color shoe;

  /// Etek/cübbe: bacaklar görünmez.
  final bool robe, child;
}

const _folks = <String, _Folk>{
  // Siyah cübbe, bordo yaka, gümüş topuz, gözlük.
  'hakim': _Folk((
    Color(0xFFD9D6DE),
    Color(0xFFAFAAB8),
    Color(0xFF827C90)
  ), (
    Color(0xFF5A5068),
    Color(0xFF3E364A),
    Color(0xFF2A2434)
  ), (
    Color(0xFF4A4258),
    Color(0xFF362E42),
    Color(0xFF241E2E)
  ), (
    Color(0xFFD85A6E),
    Color(0xFFB02E48),
    Color(0xFF7E1C34)
  ), robe: true),
  // Yeşil siperlik, bıyık, kahve yelek, kolunun altında dosya.
  'katip': _Folk(
      (Color(0xFF7A5236), Color(0xFF573620), Color(0xFF3C2414)),
      (Color(0xFFC79A62), Color(0xFFA0733F), Color(0xFF775026)),
      (Color(0xFF7C8494), Color(0xFF5C6474), Color(0xFF424A5A)),
      (Color(0xFF7ED09A), Color(0xFF3F9E66), Color(0xFF24704A)),
      sleeve: (Color(0xFFFFFFFF), Color(0xFFF0EAE0), Color(0xFFCFC4B4))),
  // Hardal ceket, lacivert kasket, deri çanta, kızıl saç.
  'postaci': _Folk(
      (Color(0xFFE88A4A), Color(0xFFC4632A), Color(0xFF94441A)),
      (Color(0xFFFFDC78), Color(0xFFEDB53C), Color(0xFFBE8420)),
      (Color(0xFF52679A), Color(0xFF3A4C7C), Color(0xFF28365E)),
      (Color(0xFF7490CC), Color(0xFF3F5490), Color(0xFF2A3A68))),
  // Gül desenli yazma, yeşil hırka, mor etek, sepet.
  'teyze': _Folk((
    Color(0xFFE8E4E4),
    Color(0xFFC6C0C2),
    Color(0xFF9A9296)
  ), (
    Color(0xFF9CC480),
    Color(0xFF6F9E58),
    Color(0xFF4E7A40)
  ), (
    Color(0xFFA884C4),
    Color(0xFF805C9E),
    Color(0xFF5E4078)
  ), (
    Color(0xFFFFB4CC),
    Color(0xFFEE7EA4),
    Color(0xFFC05078)
  ), robe: true),
  // İki örgü, kırmızı kurdele, papatya sarısı elbise.
  'cocuk': _Folk((
    Color(0xFFB87A48),
    Color(0xFF8C5630),
    Color(0xFF643A1E)
  ), (
    Color(0xFFBDEBF6),
    Color(0xFF7CCBE4),
    Color(0xFF4C9CBC)
  ), (
    Color(0xFFBDEBF6),
    Color(0xFF7CCBE4),
    Color(0xFF4C9CBC)
  ), (
    Color(0xFFFF8494),
    Color(0xFFE8465C),
    Color(0xFFB02C44)
  ), shoe: Color(0xFFD03A50), child: true),
  // Kabarık aşçı başlığı, kırmızı fular, siyah bıyık.
  'asci': _Folk(
      (Color(0xFF5C4438), Color(0xFF3E2C24), Color(0xFF281A14)),
      (Color(0xFFFFFFFF), Color(0xFFF2EEE8), Color(0xFFCCC6C0)),
      (Color(0xFF8C93A4), Color(0xFF686E80), Color(0xFF4A4F60)),
      (Color(0xFFFF8A7A), Color(0xFFE04A3E), Color(0xFFA83028))),
  // Yana yatık bere, uzun koyu saç, çizgili tişört, turkuaz tulum, palet.
  'ressam': _Folk(
      (Color(0xFF6A4A6A), Color(0xFF47304A), Color(0xFF2E1E32)),
      (Color(0xFF7CDCCB), Color(0xFF40B0A0), Color(0xFF268074)),
      (Color(0xFF58C4B4), Color(0xFF349888), Color(0xFF1F6C60)),
      (Color(0xFFF08A5A), Color(0xFFD45A34), Color(0xFF9C3A20)),
      sleeve: (Color(0xFFFFFFFF), Color(0xFFE8E6F0), Color(0xFFB8B4C8))),
  // Beyaz kaptan şapkası, ak sakal, lacivert ceket, sırma düğme.
  'kaptan': _Folk(
      (Color(0xFFFFFFFF), Color(0xFFE8E8EC), Color(0xFFBCC0CC)),
      (Color(0xFF50689E), Color(0xFF344878), Color(0xFF223258)),
      (Color(0xFFF6F2EA), Color(0xFFDCD4C6), Color(0xFFB0A694)),
      (Color(0xFF8CD0F0), Color(0xFF48A0D0), Color(0xFF2C709C))),
  // Ari: koyu cübbe, yeşil yaka, kahverengi saç.
  'ari': _Folk((
    Color(0xFF7A4E34),
    Color(0xFF55342A),
    Color(0xFF33201A)
  ), (
    Color(0xFF575068),
    Color(0xFF393044),
    Color(0xFF1C1424)
  ), (
    Color(0xFF4A4258),
    Color(0xFF2E2638),
    Color(0xFF1C1424)
  ), (
    Color(0xFF45D6A0),
    Color(0xFF1E8A63),
    Color(0xFF14604A)
  ), robe: true),
  // Tüccar Cavit: kurdeleli hasır şapka, kıvrık bıyık, çizgili önlük.
  kMerchantWho: _Folk(
      (Color(0xFF9A5E34), Color(0xFF6E3E20), Color(0xFF4A2814)),
      (Color(0xFFB6DCF4), Color(0xFF7DB4DE), Color(0xFF4E86B4)),
      (Color(0xFF8E7A6A), Color(0xFF6C5A4C), Color(0xFF4C3E34)),
      (Color(0xFFFFB46A), Color(0xFFF08632), Color(0xFFB85A18))),
};

/// Tüccarın çizim kimliği (ziyaretçi listesinde yoktur).
const String kMerchantWho = 'tuccar';

_Folk _folk(String who) => _folks[who] ?? _folks['katip']!;

enum _Dir { front, back, side }

enum _Arms { down, up, shrug, wave }

/// Ziyaretçinin bütün kareleri yan yana ([kVisitorFrames] × [kVisitorW]).
PixelCanvas paintVisitorSheet(String who, GardenTime t) {
  final n = newLook.value ? kVisitorFramesNew : kVisitorFrames;
  final sheet = PixelCanvas(kVisitorW * n, kVisitorH);
  for (var f = 0; f < n; f++) {
    sheet.blit(paintVisitor(who, f, t), f * kVisitorW, 0);
  }
  return sheet;
}

PixelCanvas paintVisitor(String who, int frame, GardenTime t) {
  if (frame >= 42 && frame < 50) {
    return mirrorPixels(paintVisitor(who, frame - 8, t));
  }
  if (frame >= kVisitorFrames) return _paintMove(who, frame, t);
  if (frame >= 9 && frame <= 11) {
    return mirrorPixels(paintVisitor(who, frame - 3, t));
  }
  final px = GPx.size(kVisitorW, kVisitorH, t.soft);
  final (dir, step, arms) = switch (frame) {
    < 3 => (_Dir.front, frame, _Arms.down),
    < 6 => (_Dir.back, frame - 3, _Arms.down),
    < 9 => (_Dir.side, frame - 6, _Arms.down),
    12 || 13 => (_Dir.front, frame - 12, _Arms.up),
    14 => (_Dir.front, 0, _Arms.shrug),
    16 || 17 => (_Dir.front, 0, _Arms.wave),
    _ => (_Dir.front, 0, _Arms.down),
  };
  _drawFolk(px, who, _folk(who), dir, step, arms,
      closed: frame == 14 || frame == 15,
      happy: arms == _Arms.up,
      waveUp: frame == 17,
      winter: t.winter);
  return px.c;
}

PixelCanvas _paintMove(String who, int frame, GardenTime t) {
  final px = GPx.size(kVisitorW, kVisitorH, t.soft);
  final k = frame < 50 ? (frame - 18) % 8 : (frame - 50) % 4;
  final (dir, arms, m) = switch (frame) {
    < 26 => (_Dir.front, _Arms.down, _Move(walk: k)),
    < 34 => (_Dir.back, _Arms.down, _Move(walk: k)),
    < 42 => (_Dir.side, _Arms.down, _Move(walk: k)),
    < 54 => (_Dir.front, _Arms.down, _Move(breath: k == 1 || k == 2 ? 1 : 0)),
    < 58 => (
        _Dir.front,
        _Arms.up,
        _Move(half: k == 0 || k == 3, sink: k == 0 ? 1 : 0)
      ),
    _ => (_Dir.front, _Arms.wave, _Move(hand: const [0, 1, 2, 1][k])),
  };
  _drawFolk(px, who, _folk(who), dir, 0, arms,
      closed: false,
      happy: arms == _Arms.up,
      waveUp: false,
      winter: t.winter,
      m: m);
  return px.c;
}

void _drawFolk(GPx px, String who, _Folk f, _Dir dir, int step, _Arms arms,
    {_Move m = const _Move(),
    required bool closed,
    required bool happy,
    required bool waveUp,
    required bool winter}) {
  final walk = m.walk >= 0;
  final bob = step == 1 && dir == _Dir.side ? 1 : m.bob + m.breath - m.sink;
  final child = f.child;
  // Baş 8×7, gövde 6 geniş; çocukta gövde ve bacak kısalır.
  final hy = (child ? 10 : 7) - bob; // alın satırı
  final ty = hy + 7; // omuz
  final th = (child ? 4 : 5) + m.breath;
  final by = ty + th; // kalça
  const foot = 22; // ayağın son satırı
  final (tHi, tMd, tDk) = f.top;
  final (pHi, pMd, pDk) = f.pants;
  final (sHi, sMd, sDk) = f.sleeve ?? f.top;
  final (aHi, aMd, aDk) = f.accent;
  final side = dir == _Dir.side;

  // ── Bacaklar / etek ──
  if (f.robe) {
    final w = side ? 6 : 8, x = side ? 6 : 5;
    px.r(x, by, w, foot - by, pMd);
    px.r(x, by, 2, foot - by, pHi);
    px.r(x + w - 2, by, 2, foot - by, pDk);
    final a = step == 1 ? 1 : 0, b = step == 2 ? 1 : 0;
    if (side && walk) {
      // Etek öne giden ayağın üstünde açılır, ucu bir yana savrulur.
      for (final near in const [false, true]) {
        final (dx, up) = m.foot(near);
        px.r(8 + (dx * .8).round(), foot - (up > 1 ? 1 : 0), 2, 1, f.shoe);
      }
      final reach = m.foot(true).$1.abs();
      if (reach >= 2) {
        px.r(x - 1, foot - 2, 1, 2, pHi);
        px.r(x + w, foot - 2, 1, 2, pDk);
      }
    } else if (side) {
      px.r(x + 1 - b, foot, 2, 1, f.shoe);
      px.r(x + 3 + a, foot, 2, 1, f.shoe);
    } else {
      px.r(6, foot - (walk ? m.lift(0) ~/ 2 : a), 2, 1, f.shoe);
      px.r(10, foot - (walk ? m.lift(1) ~/ 2 : b), 2, 1, f.shoe);
      if (m.lift(0) == 2 && walk) px.r(x + w, foot - 2, 1, 2, pDk);
      if (m.lift(1) == 2 && walk) px.r(x - 1, foot - 2, 1, 2, pHi);
      if (a == 1) px.r(6, foot, 2, 1, pDk);
      if (b == 1) px.r(10, foot, 2, 1, pDk);
    }
    if (who == 'teyze') {
      px.r(x, foot - 2, w, 1, const Color(0xFFE8C8F0));
      px.p(x + 2, by + 1, const Color(0xFFE8C8F0));
      px.p(x + w - 3, by + 2, const Color(0xFFE8C8F0));
    }
  } else {
    final leg = child ? _skin : pMd, legHi = child ? _skinHi : pHi;
    final legDk = child ? _skinDk : pDk;
    if (side && walk) {
      px.r(7, by, 4, 1, pMd);
      for (final near in const [false, true]) {
        final (dx, up) = m.foot(near);
        final low = foot - up, c = near ? leg : legDk;
        for (var y = by; y < low; y++) {
          final k = (y - by + 1) / (low - by + 1);
          final lx = 8 + (dx * k).round();
          px.r(lx, y, 2, 1, c);
          if (near) px.p(lx, y, legHi);
        }
        px.r(8 + dx, low, dx > 0 && up == 0 ? 3 : 2, 1, f.shoe);
      }
    } else if (side) {
      if (step == 1) {
        // Adım açık.
        px.r(6, by, 6, 1, pMd);
        px.r(10, by + 1, 2, foot - by - 1, legHi);
        px.r(10, foot, 3, 1, f.shoe);
        px.r(6, by + 1, 2, foot - by - 2, legDk);
        px.r(5, foot - 1, 2, 1, f.shoe);
      } else {
        px.r(7, by, 4, foot - by, leg);
        px.r(7, by, 1, foot - by, legHi);
        px.r(10, by, 1, foot - by, legDk);
        px.r(7, foot, 4, 1, f.shoe);
        if (step == 2) px.p(6, foot - 1, f.shoe);
      }
    } else {
      for (final (i, lx) in const [6, 10].indexed) {
        final lift = walk
            ? min(m.lift(i), foot - by - 1)
            : step == i + 1
                ? 1
                : 0;
        px.r(lx, by, 2, foot - by - lift, i == 0 ? leg : legDk);
        px.p(lx, by, i == 0 ? legHi : leg);
        px.r(lx, foot - lift, 2, 1, f.shoe);
      }
      px.r(6, by, 6, 1, pMd);
    }
    if (who == 'asci') {
      for (var y = by; y < foot; y++) {
        px.p(side ? 8 + y % 2 : 6 + y % 2, y, const Color(0xFFC4CAD8));
        if (!side) px.p(10 + y % 2, y, const Color(0xFFC4CAD8));
      }
    }
    if (child) {
      // Elbisenin kloş eteği.
      final x = side ? 6 : 5, w = side ? 6 : 8;
      px.r(x, by, w, 1, tMd);
      px.p(x, by, tHi);
      px.p(x + w - 1, by, tDk);
    }
  }

  // ── Gövde ──
  final bx = side ? 7 : 6, bw = side ? 4 : 6;
  px.r(bx, ty, bw, th, tMd);
  px.r(bx, ty, 1, th, tHi);
  px.r(bx + bw - 1, ty, 1, th, tDk);
  if (dir != _Dir.back) {
    _bodyFront(px, who, f, bx, bw, ty, th, side);
  } else {
    if (who == 'postaci') {
      px.line(6, ty, 11, ty + th - 1, const Color(0xFF7A4A2E));
      px.r(10, ty + 3, 4, 4, const Color(0xFF94603A));
      px.r(10, ty + 3, 4, 1, const Color(0xFFB88050));
    }
    if (who == 'ressam') {
      px.r(6, ty, 6, 2, sMd);
      px.r(6, ty + 1, 6, 1, const Color(0xFF6A6A9A));
      px.p(7, ty, tMd);
      px.p(10, ty, tMd);
    }
  }

  // ── Kollar ──
  if (side && walk) {
    final dx = m.swing;
    for (var i = 0; i < 3; i++) {
      final ax = 8 + (dx * i / 3).round();
      px.r(ax, ty + 1 + i, 2, 1, i == 2 ? sDk : sMd);
      if (i == 0) px.p(ax, ty + 1, sHi);
    }
    px.r(8 + dx, ty + 4 - (dx.abs() == 2 ? 1 : 0), 2, 1, _skin);
  } else if (side) {
    final dx = step == 1 ? 1 : (step == 2 ? -1 : 0);
    px.r(8, ty + 1, 2, 2, sMd);
    px.p(8, ty + 1, sHi);
    px.r(8 + dx, ty + 3, 2, 1, sDk);
    px.r(8 + dx, ty + 4, 2, 1, _skin);
  } else {
    void down(int x, Color c, Color hi, int d) {
      px.r(x, ty + 1 + d, 1, 3, c);
      px.p(x, ty + 1 + d, hi);
      px.p(x, ty + 4 + d, _skin);
    }

    void up(int x, int out, Color c) {
      px.r(x, ty - 1, 1, 3, c);
      px.r(x + out, ty - 5, 1, 4, c);
      px.r(x + out, ty - 7, 1, 2, _skin);
    }

    void out(int x, int to, Color c) {
      px.r(x, ty, 1, 2, c);
      px.r(x + to, ty - 2, 1, 2, c);
      px.r(x + to * 2, ty - 4, 1, 2, _skin);
    }

    switch (arms) {
      case _Arms.down:
        // Kol karşı ayakla kalkar.
        down(
            5,
            sMd,
            sHi,
            walk
                ? -min(1, m.lift(1))
                : step == 1
                    ? -1
                    : 0);
        down(
            12,
            sDk,
            sMd,
            walk
                ? -min(1, m.lift(0))
                : step == 2
                    ? -1
                    : 0);
      case _Arms.up when m.half:
        out(4, -1, sHi);
        out(13, 1, sMd);
      case _Arms.up:
        up(4, -1, sHi);
        up(13, 1, sMd);
      case _Arms.shrug:
        px.r(4, ty + 1, 2, 1, sHi);
        px.r(3, ty + 2, 2, 1, sMd);
        px.r(12, ty + 1, 2, 1, sMd);
        px.r(13, ty + 2, 2, 1, sDk);
        px.r(1, ty + 1, 2, 1, _skin);
        px.r(15, ty + 1, 2, 1, _skin);
      case _Arms.wave:
        down(5, sMd, sHi, 0);
        if (m.hand == 0) {
          px.r(13, ty, 2, 1, sMd);
          px.r(15, ty - 2, 1, 2, sMd);
          px.r(16, ty - 4, 1, 2, _skin);
        } else if (waveUp || m.hand == 2) {
          up(13, 1, sMd);
        } else {
          px.r(13, ty, 1, 2, sMd);
          px.r(14, ty - 2, 1, 2, sMd);
          px.r(15, ty - 4, 1, 2, _skin);
        }
    }
  }

  // Kış: örgü atkı. Ari'ninki hikâyede sonradan örülür.
  if (winter && who != 'ari') {
    px.r(bx, ty, bw, 1, aMd);
    px.p(bx, ty, aHi);
    px.p(bx + bw - 1, ty, aDk);
    if (dir != _Dir.back) px.r(bx + bw - 2, ty + 1, 1, 2, aMd);
  }

  _head(px, who, f, dir, hy, closed: closed, happy: happy);
  px.outline(_k);
  _headGlint(px, who, dir, hy);
}

/// Kıyafetin öne bakan ayrıntıları ve elde taşınanlar.
void _bodyFront(
    GPx px, String who, _Folk f, int bx, int bw, int ty, int th, bool side) {
  final (aHi, aMd, aDk) = f.accent;
  final (tHi, tMd, tDk) = f.top;
  final cx = side ? bx + bw - 1 : 8; // düğme/yaka ekseni
  switch (who) {
    case 'hakim':
      // Bordo yaka, yeşil şerit, sırma.
      if (side) {
        px.r(9, ty, 2, 4, aMd);
        px.p(9, ty + 3, const Color(0xFF3FA06A));
      } else {
        px.r(6, ty, 6, 1, aMd);
        px.r(7, ty + 1, 4, 1, aMd);
        px.r(8, ty + 1, 2, 4, aMd);
        px.r(8, ty + 1, 1, 4, aHi);
        px.p(6, ty, aHi);
        px.p(11, ty, aDk);
        px.p(7, ty + 2, const Color(0xFF3FA06A));
        px.p(10, ty + 2, const Color(0xFF3FA06A));
        px.r(8, ty, 2, 1, _paper);
      }
    case 'ari':
      if (side) {
        px.r(9, ty, 2, 4, aMd);
        px.p(9, ty, _white);
      } else {
        px.r(7, ty, 4, 1, aMd);
        px.r(8, ty, 2, 2, _white);
        px.r(7, ty + 1, 1, 4, aMd);
        px.r(10, ty + 1, 1, 4, aDk);
      }
    case 'katip':
      if (side) {
        px.r(9, ty, 2, 2, _white);
        px.r(6, ty + 2, 2, 3, _paper);
      } else {
        px.r(7, ty, 4, 1, _white);
        px.r(8, ty + 1, 2, 1, _white);
        px.r(8, ty, 1, 3, _redDk);
        px.p(9, ty + 1, _red);
        px.p(9, ty + 3, _gold);
        // Kolunun altındaki dosya.
        px.r(12, ty + 2, 3, 4, const Color(0xFFF2C76A));
        px.r(12, ty + 2, 3, 1, _paper);
        px.p(14, ty + 5, _goldDk);
      }
    case 'postaci':
      if (side) {
        px.line(7, ty + 2, 10, ty, _woodDk);
        px.r(5, ty + 3, 3, 3, const Color(0xFF94603A));
        px.r(5, ty + 3, 3, 1, const Color(0xFFB88050));
      } else {
        px.line(6, ty, 11, ty + 4, _woodDk);
        px.p(7, ty + 3, _white);
        px.r(11, ty + 3, 4, 4, const Color(0xFF94603A));
        px.r(11, ty + 3, 4, 1, const Color(0xFFB88050));
        // Çantadan görünen mektup.
        px.r(12, ty + 2, 2, 1, _white);
        px.p(13, ty + 5, _gold);
      }
    case 'teyze':
      if (!side) {
        px.r(8, ty + 1, 2, 4, _paper);
        px.p(8, ty + 2, tDk);
        px.p(8, ty + 4, tDk);
        // Sepet.
        px.r(12, ty + 4, 4, 3, _wood);
        px.r(12, ty + 4, 4, 1, _woodLt);
        px.r(13, ty + 3, 2, 1, const Color(0xFFE05A4A));
      } else {
        px.r(10, ty + 4, 4, 3, _wood);
        px.r(10, ty + 4, 4, 1, _woodLt);
        px.r(11, ty + 3, 2, 1, const Color(0xFFE05A4A));
      }
    case 'cocuk':
      if (!side) {
        px.r(7, ty, 4, 1, _white);
        px.p(8, ty + 2, _gold);
        px.p(9, ty + 2, _white);
      } else {
        px.p(10, ty, _white);
      }
    case 'asci':
      px.r(bx, ty, bw, 1, aMd);
      px.p(bx, ty, aHi);
      if (!side) {
        px.p(9, ty + 1, aDk);
        for (final y in [ty + 2, ty + 4]) {
          px.p(7, y, const Color(0xFF6A6470));
          px.p(10, y, const Color(0xFF6A6470));
        }
      } else {
        px.p(10, ty + 2, const Color(0xFF6A6470));
        px.p(10, ty + 4, const Color(0xFF6A6470));
      }
    case 'ressam':
      const stripe = Color(0xFF6A6A9A);
      px.r(bx, ty, bw, 2, f.sleeve!.$1);
      px.r(bx, ty + 1, bw, 1, stripe);
      if (!side) {
        px.p(7, ty, tMd);
        px.p(10, ty, tDk);
        px.r(7, ty + 2, 4, 1, tHi);
        px.p(7, ty + 4, _gold);
        px.p(9, ty + 3, _redLt);
        // Palet.
        px.r(12, ty + 3, 4, 3, _woodLt);
        px.p(12, ty + 3, _red);
        px.p(14, ty + 3, const Color(0xFF4CA6E8));
        px.p(15, ty + 4, _gold);
        px.p(13, ty + 5, const Color(0xFF58B14C));
      } else {
        px.r(10, ty + 3, 3, 3, _woodLt);
        px.p(11, ty + 3, _red);
        px.p(12, ty + 4, const Color(0xFF4CA6E8));
        px.p(11, ty + 5, _gold);
      }
    case 'kaptan':
      if (!side) {
        px.r(8, ty, 2, 1, _white);
        for (final y in [ty + 1, ty + 3]) {
          px.p(7, y, _gold);
          px.p(10, y, _gold);
        }
        px.p(5, ty + 1, _gold);
        px.p(12, ty + 1, _gold);
      } else {
        px.p(cx, ty + 1, _gold);
        px.p(cx, ty + 3, _gold);
      }
    case kMerchantWho:
      // Krem-turuncu çizgili önlük, yeşil fular, belinde para kesesi.
      if (side) {
        px.r(9, ty + 1, 2, 5, _paper);
        px.p(10, ty + 1, aMd);
        px.p(10, ty + 3, aMd);
        px.p(10, ty + 5, aMd);
        px.r(9, ty, 2, 1, const Color(0xFF4CA858));
      } else {
        px.r(7, ty + 1, 4, 7, _paper);
        px.r(7, ty + 1, 1, 7, aHi);
        px.r(9, ty + 1, 1, 7, aMd);
        px.r(7, ty, 4, 1, const Color(0xFF6CC474));
        px.r(8, ty + 1, 2, 1, const Color(0xFF37864A));
        px.r(11, ty + 4, 2, 3, _woodDk);
        px.p(11, ty + 4, _gold);
      }
  }
}

/// Baş: yüz x 5..12, alın satırı [hy]. Saç, şapka ve yüz ayrıntıları.
void _head(GPx px, String who, _Folk f, _Dir dir, int hy,
    {required bool closed, required bool happy}) {
  final (hHi, hMd, hDk) = f.hair;
  final (aHi, aMd, aDk) = f.accent;
  final front = dir == _Dir.front, back = dir == _Dir.back;
  final side = dir == _Dir.side;

  // Kafa kütlesi: saç rengi, üstüne yüz.
  px.r(6, hy - 1, 6, 1, hHi);
  px.r(5, hy, 8, 6, hMd);
  px.r(5, hy, 2, 3, hHi);
  px.r(11, hy + 1, 2, 5, hDk);
  px.r(6, hy + 6, 6, 1, back ? hDk : _skinDk);
  if (front) {
    px.r(6, hy + 2, 6, 4, _skin);
    px.r(6, hy + 2, 4, 1, _skinHi);
    px.r(5, hy + 3, 1, 2, _skin);
    px.r(12, hy + 3, 1, 2, _skinDk);
    px.r(6, hy + 5, 6, 1, _skin);
    if (closed || happy) {
      px.p(6, hy + 4, _eye);
      px.p(7, hy + (happy ? 3 : 4), _eye);
      px.p(10, hy + (happy ? 3 : 4), _eye);
      px.p(11, hy + 4, _eye);
    } else {
      px.r(7, hy + 3, 1, 2, _eye);
      px.r(10, hy + 3, 1, 2, _eye);
    }
    px.p(6, hy + 5, _blush);
    px.p(11, hy + 5, _blush);
    px.r(8, hy + 5, 2, 1, _smile);
    if (happy) px.r(8, hy + 6, 2, 1, _smile);
  } else if (side) {
    px.r(9, hy + 2, 4, 4, _skin);
    px.r(9, hy + 2, 3, 1, _skinHi);
    px.p(13, hy + 4, _skin);
    px.r(8, hy + 6, 4, 1, _skinDk);
    px.r(6, hy + 6, 2, 1, hDk);
    px.p(8, hy + 4, _skinDk); // kulak
    px.r(11, hy + 3, 1, 2, _eye);
    px.p(10, hy + 5, _blush);
    px.p(12, hy + 5, _smile);
  }

  switch (who) {
    case 'hakim':
      // Topuz.
      final x = side ? 5 : 7;
      px.r(x, hy - 4, 4, 3, hMd);
      px.r(x, hy - 4, 2, 2, hHi);
      px.r(x + 1, hy - 2, 3, 1, hDk);
      px.p(x + 3, hy - 3, _gold);
      if (front) {
        px.r(6, hy + 2, 1, 1, hHi);
        px.p(11, hy + 2, hMd);
      }
    case 'ari':
      // Omza inen düz saç, alnında kahkül.
      px.r(5, hy - 1, 8, 2, hMd);
      px.r(6, hy - 2, 5, 1, hHi);
      px.r(5, hy, 4, 1, hHi);
      if (front) {
        px.r(6, hy + 1, 6, 1, hMd);
        px.p(7, hy + 1, hHi);
        px.p(9, hy + 1, hDk);
        px.r(6, hy + 2, 6, 1, hMd);
        px.p(7, hy + 2, hHi);
        px.p(10, hy + 2, hHi);
        px.p(8, hy + 2, _skinHi); // iki tutamın arası
        px.r(4, hy + 2, 1, 7, hMd);
        px.r(4, hy + 2, 1, 4, hHi);
        px.r(5, hy + 5, 1, 4, hMd);
        px.r(13, hy + 2, 1, 7, hDk);
        px.r(12, hy + 5, 1, 4, hDk);
      } else if (back) {
        px.r(4, hy + 2, 10, 7, hMd);
        px.r(5, hy + 9, 8, 1, hDk);
        px.r(4, hy + 2, 2, 5, hHi);
        px.r(12, hy + 2, 2, 7, hDk);
        px.r(8, hy + 3, 1, 5, hDk);
        px.r(7, hy + 1, 1, 4, hHi);
      } else if (side) {
        // Kahkül alnın önüne taşar.
        px.r(9, hy + 1, 5, 1, hMd);
        px.p(11, hy + 1, hHi);
        px.p(10, hy + 2, hMd);
        px.r(12, hy + 2, 2, 1, hMd);
        px.r(5, hy + 3, 3, 6, hMd);
        px.r(5, hy + 3, 1, 4, hHi);
        px.r(7, hy + 5, 1, 3, hDk);
        px.r(5, hy + 9, 2, 1, hDk);
      }
    case 'katip':
      if (front) {
        px.r(7, hy + 5, 4, 1, hDk); // bıyık
        px.r(8, hy + 6, 2, 1, _smile);
      } else if (side) {
        px.r(11, hy + 5, 2, 1, hDk);
      }
      // Yeşil siperlik ve bandı.
      px.r(5, hy, 8, 1, aDk);
      if (front) {
        px.r(4, hy + 1, 10, 1, aMd);
        px.r(4, hy + 1, 4, 1, aHi);
        px.r(5, hy + 2, 8, 1, aDk);
      } else if (side) {
        px.r(10, hy + 1, 6, 1, aMd);
        px.r(10, hy, 4, 1, aHi);
      }
    case 'postaci':
      final (nHi, nMd, nDk) = f.pants;
      px.r(5, hy - 3, 8, 3, nMd);
      px.r(5, hy - 3, 4, 1, nHi);
      px.r(6, hy - 4, 6, 1, nHi);
      px.r(11, hy - 3, 2, 3, nDk);
      px.r(5, hy, 8, 1, const Color(0xFFFFCB47));
      if (front) {
        px.r(8, hy - 2, 2, 2, _gold); // rozet
        px.r(5, hy + 1, 8, 1, nDk);
      } else if (side) {
        px.r(10, hy + 1, 5, 1, nDk);
      }
    case 'teyze':
      // Yazma: baştan çeneye, güllü.
      px.r(6, hy - 1, 6, 1, aHi);
      if (back) {
        px.r(5, hy, 8, 7, aMd);
        px.r(5, hy, 2, 5, aHi);
        px.r(11, hy, 2, 6, aDk);
        px.r(7, hy + 7, 4, 1, aMd);
        px.r(8, hy + 8, 2, 1, aDk);
      } else {
        px.r(5, hy, 8, 2, aMd);
        px.r(5, hy, 4, 1, aHi);
        px.r(5, hy + 2, 1, 4, aMd);
        if (front) {
          px.r(12, hy + 2, 1, 4, aDk);
          px.r(7, hy + 2, 4, 1, hHi); // kır saç
          px.r(6, hy + 6, 6, 1, aMd);
          px.r(8, hy + 7, 2, 1, aDk); // düğüm
        } else {
          px.r(5, hy + 2, 4, 5, aMd);
          px.r(5, hy + 5, 2, 2, aDk);
          px.r(9, hy + 2, 2, 1, hHi);
          px.r(9, hy + 6, 2, 1, aDk);
        }
      }
      for (final (x, y) in [
        (6, 0),
        (9, 1),
        (11, 0),
        if (back) ...[(8, 3), (6, 5), (10, 5)],
        if (side) (6, 3),
      ]) {
        px.p(x, hy + y, _white);
      }
    case 'cocuk':
      // Örgüler ve kurdeleler.
      if (side) {
        px.r(3, hy + 2, 2, 3, hMd);
        px.p(3, hy + 5, hDk);
        px.r(4, hy + 1, 1, 1, aMd);
        px.r(7, hy - 1, 3, 1, aMd);
      } else {
        for (final (x, c) in [(3, hMd), (13, hDk)]) {
          px.r(x, hy + 2, 2, 3, c);
          px.p(x == 3 ? 3 : 14, hy + 5, hDk);
          px.r(x, hy + 1, 2, 1, aMd);
        }
        px.p(3, hy + 1, aHi);
        if (front) {
          px.r(5, hy + 1, 3, 1, hHi);
          px.p(6, hy + 2, hMd);
          px.p(7, hy + 2, hMd);
          px.p(11, hy + 2, hMd);
        } else {
          px.r(8, hy, 1, 6, hDk); // ayrık
        }
      }
    case 'asci':
      if (front) {
        px.r(6, hy + 5, 6, 1, hMd);
        px.p(5, hy + 4, hMd);
        px.p(12, hy + 4, hMd);
        px.r(8, hy + 5, 2, 1, _skinDk);
        px.r(8, hy + 6, 2, 1, _smile);
      } else if (side) {
        px.r(11, hy + 5, 3, 1, hMd);
      }
      const wh = _white, w = Color(0xFFEDE8E4), wd = Color(0xFFC8C2C4);
      px.r(4, hy - 4, 10, 3, w);
      px.r(5, hy - 5, 3, 1, wh);
      px.r(9, hy - 5, 3, 1, wh);
      px.r(4, hy - 4, 4, 2, wh);
      px.r(9, hy - 4, 2, 1, wh);
      px.r(12, hy - 3, 2, 2, wd);
      px.r(5, hy - 1, 8, 1, w);
      px.r(5, hy - 1, 2, 1, wh);
      px.r(11, hy - 1, 2, 1, wd);
      px.p(8, hy - 2, wd);
      px.r(5, hy, 8, 1, wd);
    case 'ressam':
      // Omza inen dalgalı saç.
      if (!back) {
        px.r(4, hy + 3, side ? 3 : 1, 5, hMd);
        px.p(4, hy + 4, hHi);
        if (front) {
          px.r(13, hy + 3, 1, 5, hDk);
          px.r(5, hy + 6, 1, 2, hMd);
          px.r(12, hy + 6, 1, 2, hDk);
        } else {
          px.r(5, hy + 7, 3, 1, hDk);
        }
      } else {
        px.r(4, hy + 3, 10, 5, hMd);
        px.r(5, hy + 8, 8, 1, hDk);
        px.r(4, hy + 3, 2, 3, hHi);
        px.r(12, hy + 3, 2, 5, hDk);
        px.p(8, hy + 5, hHi);
      }
      px.r(3, hy - 1, 10, 2, aMd);
      px.r(4, hy - 2, 8, 1, aHi);
      px.r(3, hy - 1, 4, 1, aHi);
      px.r(9, hy, 4, 1, aDk);
      px.p(8, hy - 3, aDk);
    case 'kaptan':
      const w = Color(0xFFF2F0F0), wd = Color(0xFFC6CAD8);
      if (front) {
        // Ak sakal.
        px.r(5, hy + 4, 1, 3, hMd);
        px.r(12, hy + 4, 1, 3, hDk);
        px.r(6, hy + 6, 6, 2, hMd);
        px.r(6, hy + 6, 3, 1, hHi);
        px.r(7, hy + 5, 4, 1, hHi);
        px.r(8, hy + 6, 2, 1, _smile);
        px.r(7, hy + 8, 4, 1, hDk);
      } else if (side) {
        px.r(9, hy + 5, 4, 2, hMd);
        px.r(9, hy + 7, 3, 1, hDk);
        px.p(12, hy + 5, hHi);
        px.p(8, hy + 4, hMd);
      }
      px.r(4, hy - 3, 10, 2, w);
      px.r(5, hy - 4, 8, 1, _white);
      px.r(4, hy - 3, 5, 1, _white);
      px.r(12, hy - 3, 2, 2, wd);
      px.r(5, hy - 1, 8, 2, const Color(0xFF2C3C68));
      if (front) {
        px.r(8, hy - 2, 2, 2, _gold);
        px.r(5, hy + 1, 8, 1, const Color(0xFF1C2440));
      } else if (side) {
        px.r(10, hy + 1, 5, 1, const Color(0xFF1C2440));
        px.p(12, hy - 1, _gold);
      }
    case kMerchantWho:
      // Uçları yukarı kıvrık bıyık.
      if (front) {
        px.r(7, hy + 5, 4, 1, hMd);
        px.p(6, hy + 4, hMd);
        px.p(11, hy + 4, hMd);
        px.r(8, hy + 6, 2, 1, _smile);
      } else if (side) {
        px.r(11, hy + 5, 2, 1, hMd);
        px.p(13, hy + 4, hMd);
      }
      // Hasır şapka: düz tepe, geniş kenar, turuncu kurdele, papatya.
      px.r(6, hy - 4, 6, 3, _straw);
      px.r(6, hy - 4, 4, 1, _strawHi);
      px.r(11, hy - 4, 1, 3, _strawDk);
      px.r(6, hy - 1, 6, 1, aMd);
      px.r(6, hy - 1, 2, 1, aHi);
      px.r(3, hy, 12, 1, _straw);
      px.r(3, hy, 6, 1, _strawHi);
      px.r(4, hy + 1, 10, 1, _strawDk);
      if (!back) {
        px.p(side ? 9 : 11, hy - 2, _white);
        px.p(side ? 10 : 12, hy - 1, _white);
        px.p(side ? 8 : 10, hy - 1, _white);
        px.p(side ? 9 : 11, hy - 1, _gold);
      }
  }
}

/// Dış hattan sonra ince ayrıntılar (gözlük camı).
void _headGlint(GPx px, String who, _Dir dir, int hy) {
  if (who != 'hakim' || dir == _Dir.back) return;
  const rim = Color(0xFFB02E48);
  if (dir == _Dir.front) {
    px.r(8, hy + 3, 2, 1, rim);
  } else {
    px.r(9, hy + 3, 2, 1, rim);
  }
}

/// Yatay ayna.
PixelCanvas mirrorPixels(PixelCanvas src) {
  final out = PixelCanvas(src.width, src.height);
  for (var y = 0; y < src.height; y++) {
    for (var x = 0; x < src.width; x++) {
      final p = src.pixel(x, y);
      if (p.a > 0) {
        out.fillRect(
            Rect.fromLTWH((src.width - 1 - x).toDouble(), y.toDouble(), 1, 1),
            p);
      }
    }
  }
  return out;
}

// ── Ziyaretçinin yanındakiler ──

/// Şemsiye: kubbe başın üstünde, sapı sağ elde. (0..18, ayak (9, 29)).
const int kUmbrellaW = 21, kUmbrellaH = 30;
PixelCanvas paintUmbrella(String who, GardenTime t) {
  final px = GPx.size(kUmbrellaW, kUmbrellaH, t.soft);
  final (hi, md, dk) = _folk(who).accent;
  px.r(15, 6, 1, 17, const Color(0xFF565A68));
  px.r(14, 22, 2, 1, const Color(0xFF5A341C));
  const half = [3, 6, 8, 9, 9];
  for (var i = 0; i < half.length; i++) {
    final h = half[i];
    for (var x = -h; x <= h; x++) {
      final gore = ((x / h) * 2.4 + 3).floor();
      px.p(10 + x, 1 + i,
          gore.isEven ? (x < 0 ? hi : md) : (x < 2 ? _white : _paperDk));
    }
  }
  for (final x in [2, 6, 10, 14, 18]) {
    px.p(x, 6, dk);
  }
  px.outline(_k);
  return px.c;
}

/// Gece elde taşınan küçük fener.
const int kLanternW = 7, kLanternH = 9;
PixelCanvas paintLantern(GardenTime t) {
  final px = GPx.size(kLanternW, kLanternH, t.soft);
  px.r(2, 2, 3, 1, _woodDk);
  px.r(3, 1, 1, 1, _woodDk);
  px.r(2, 6, 3, 2, _woodDk);
  px.outline(_k);
  px.lit(2, 3, 3, 4, const Color(0xFFFFD36A));
  px.lit(3, 4, 1, 2, const Color(0xFFFFF7D0));
  return px.c;
}

/// Uğurlanan ziyaretçinin kese kâğıdı (içinden ürün taşar).
const int kBagW = 10, kBagH = 8;
PixelCanvas paintBag(GardenTime t) {
  final px = GPx.size(kBagW, kBagH, t.soft);
  px.r(1, 1, 8, 6, const Color(0xFFD8AE78));
  px.r(1, 1, 2, 6, const Color(0xFFEDCB9A));
  px.r(7, 1, 2, 6, const Color(0xFFB4854E));
  px.p(4, 3, _red);
  px.p(6, 3, _red);
  px.r(4, 4, 3, 1, _red);
  px.p(5, 5, _red);
  px.outline(_k);
  return px.c;
}

/// Baş üstündeki konuşma balonu; 12×12 ürün simgesi (3, 2)'ye oturur.
const int kBubbleW = 18, kBubbleH = 20;
PixelCanvas paintBubble() {
  final px = GPx.size(kBubbleW, kBubbleH);
  px.r(2, 1, 14, 14, _paper);
  px.r(1, 2, 16, 12, _paper);
  px.r(2, 14, 14, 1, _paperDk);
  px.r(16, 3, 1, 11, _paperDk);
  px.r(7, 15, 4, 1, _paper);
  px.r(8, 16, 2, 2, _paper);
  px.outline(const Color(0xFF7A4A2E));
  return px.c;
}

/// Dokununca uçuşan kalp.
const int kHeartW = 7, kHeartH = 6;
PixelCanvas paintTinyHeart() {
  final px = GPx.size(kHeartW, kHeartH);
  px.r(1, 1, 2, 2, _redLt);
  px.r(4, 1, 2, 2, _red);
  px.r(1, 2, 5, 1, _red);
  px.r(2, 3, 3, 1, _red);
  px.p(3, 4, _redDk);
  px.p(1, 1, const Color(0xFFFFC2CC));
  px.outline(const Color(0xFF7E1C34));
  return px.c;
}

// ── İnek ve koyun ──

/// Hayvan kareleri: 0 duruş, 1-2 yürüyüş, 3-4 otlama, 5 oturma, 6 uyku,
/// 7 başını kaldırma. Sayfada önce sağa, sonra sola bakanlar.
const int kAnimalFrames = 8;
const int kCowW = 23, kCowH = 17, kCowCoats = 3;
const (int, int) kCowAnchor = (10, 16);
const int kSheepW = 19, kSheepH = 15, kSheepCoats = 3;
const (int, int) kSheepAnchor = (8, 14);

PixelCanvas _animalSheet(int w, int h, PixelCanvas Function(int f) paint) {
  final s = PixelCanvas(w * kAnimalFrames * 2, h);
  for (var f = 0; f < kAnimalFrames; f++) {
    final c = paint(f);
    s.blit(c, f * w, 0);
    s.blit(mirrorPixels(c), (kAnimalFrames + f) * w, 0);
  }
  return s;
}

PixelCanvas paintCowSheet(int coat, bool milk, GardenTime t) =>
    _animalSheet(kCowW, kCowH, (f) => paintCow(f, coat, t, milk: milk));

PixelCanvas paintSheepSheet(int coat, int wool, GardenTime t) =>
    _animalSheet(kSheepW, kSheepH, (f) => paintSheep(f, coat, wool, t));

/// Sağa bakan inek; [coat] 0 alaca, 1 kızıl, 2 krem benekli. [milk]: memesi
/// dolu (sağıma hazır).
PixelCanvas paintCow(int frame, int coat, GardenTime t, {bool milk = false}) {
  final px = GPx.size(kCowW, kCowH, t.soft);
  final ((hi, md, dk), (ph, pm)) = switch (coat % kCowCoats) {
    0 => (
        (_white, const Color(0xFFF3EEE8), const Color(0xFFCDC2BC)),
        (const Color(0xFF6A5A5E), const Color(0xFF463A40))
      ),
    1 => (
        (
          const Color(0xFFD98A56),
          const Color(0xFFB9683A),
          const Color(0xFF8E4A28)
        ),
        (const Color(0xFFFFF2DE), const Color(0xFFF0D8B8))
      ),
    _ => (
        (
          const Color(0xFFFFF0D0),
          const Color(0xFFF2D9AC),
          const Color(0xFFCDAA7A)
        ),
        (const Color(0xFFC98C5A), const Color(0xFFA66C40))
      ),
  };
  const hoof = Color(0xFF5A4038), pink = Color(0xFFFFB2B4);
  const pinkDk = Color(0xFFE08690);
  final lie = frame == 5 || frame == 6;
  final y0 = lie ? 8 : 5; // sırt
  // Kuyruk.
  px.r(1, y0 + 1, 1, lie ? 4 : 5, dk);
  px.r(1, y0 + (lie ? 4 : 6), 1, 2, coat == 0 ? pm : hoof);
  // Bacaklar.
  if (!lie) {
    void leg(int x, int len, Color c) {
      px.r(x, 12, 2, len - 1, c);
      px.r(x, 12 + len - 1, 2, 1, hoof);
    }

    final a = frame == 1, b = frame == 2;
    leg(6, a ? 3 : 4, dk);
    leg(10, b ? 3 : 4, dk);
    leg(3 + (b ? -1 : 0), b ? 3 : 4, md);
    leg(13 + (a ? 1 : 0), a ? 3 : 4, md);
    // Meme.
    if (milk) {
      px.r(5, 12, 5, 2, pink);
      px.p(5, 14, pinkDk);
      px.p(8, 14, pinkDk);
    } else {
      px.r(6, 12, 3, 1, pinkDk);
    }
  }
  // Gövde.
  px.r(3, y0, 12, 7, md);
  px.r(2, y0 + 1, 14, 5, md);
  px.r(3, y0, 11, 1, hi);
  px.r(2, y0 + 1, 4, 1, hi);
  px.r(3, y0 + 6, 12, 1, dk);
  px.r(14, y0 + 4, 2, 2, dk);
  if (lie) {
    px.r(4, y0 + 7, 4, 1, md);
    px.r(12, y0 + 7, 5, 1, md);
    px.r(16, y0 + 7, 1, 1, hoof);
    px.r(8, y0 + 7, 1, 1, hoof);
  }
  // Benekler.
  px.r(4, y0, 4, 3, pm);
  px.r(5, y0 + 3, 3, 1, pm);
  px.r(4, y0, 3, 1, ph);
  px.r(10, y0 + 2, 4, 3, pm);
  px.r(11, y0 + 1, 2, 1, ph);
  px.p(3, y0 + 4, pm);
  // Baş.
  final graze = frame == 3 || frame == 4;
  final hx = graze ? 15 : 14;
  final hy = switch (frame) {
    3 => 8,
    4 => 9,
    5 => 5,
    6 => 8,
    7 => 1,
    _ => 2,
  };
  if (graze) px.r(13, 7, 4, 4, md);
  if (frame == 7) px.r(13, 4, 3, 3, md);
  const horn = Color(0xFFF2E2B8);
  px.p(hx + 1, hy - 1, horn);
  px.p(hx + 5, hy - 1, horn);
  px.r(hx, hy + 1, 7, 1, pm); // kulaklar
  px.p(hx, hy + 1, pink);
  px.r(hx + 1, hy, 5, 6, md);
  px.r(hx + 1, hy, 1, 4, pm);
  px.p(hx + 1, hy, ph);
  px.r(hx + 3, hy, 2, 3, hi);
  px.r(hx + 1, hy + 4, 6, 2, pink);
  px.r(hx + 1, hy + 5, 6, 1, pinkDk);
  px.p(hx + 2, hy + 4, const Color(0xFFA85060));
  px.p(hx + 5, hy + 4, const Color(0xFFA85060));
  if (frame == 6) {
    px.r(hx + 1, hy + 3, 2, 1, _eye);
    px.r(hx + 4, hy + 3, 2, 1, _eye);
  } else {
    px.r(hx + 2, hy + 2, 1, 2, _eye);
    px.r(hx + 5, hy + 2, 1, 2, _eye);
  }
  if (frame == 7) px.r(hx + 3, hy + 5, 2, 1, const Color(0xFF8A3A48));
  // Çıngırak.
  if (!graze) {
    px.p(hx + 1, hy + 6, _red);
    px.p(hx + 2, hy + 6, _red);
    px.p(hx + 2, hy + 7, _gold);
  }
  if (graze && frame == 4) {
    px.p(hx + 6, hy + 6, const Color(0xFF6CBF4A));
  }
  px.outline(_k);
  return px.c;
}

/// Sağa bakan koyun; [wool] 0 kırkılmış, 1 orta, 2 kabarık (kırkıma hazır).
PixelCanvas paintSheep(int frame, int coat, int wool, GardenTime t) {
  final px = GPx.size(kSheepW, kSheepH, t.soft);
  final ((hi, md, dk), (fh, fm, fd)) = switch (coat % kSheepCoats) {
    0 => (
        (_white, const Color(0xFFF6EFE2), const Color(0xFFD3C6B4)),
        (
          const Color(0xFF7A6660),
          const Color(0xFF54444A),
          const Color(0xFF3A2E34)
        )
      ),
    1 => (
        (
          const Color(0xFFFFF4DC),
          const Color(0xFFF0DCB6),
          const Color(0xFFC8A980)
        ),
        (
          const Color(0xFFFFE4CC),
          const Color(0xFFF4C8A8),
          const Color(0xFFD09C7C)
        )
      ),
    _ => (
        (
          const Color(0xFFC9AE98),
          const Color(0xFFA98A74),
          const Color(0xFF7E6250)
        ),
        (
          const Color(0xFFFFF2E2),
          const Color(0xFFEAD6C0),
          const Color(0xFFBFA68E)
        )
      ),
  };
  final lie = frame == 5 || frame == 6;
  final y0 = lie ? 3 : 0;
  // Bacaklar.
  if (!lie) {
    final a = frame == 1 ? 1 : 0, b = frame == 2 ? 1 : 0;
    final near = coat % kSheepCoats == 0 ? fh : fm;
    px.r(4 - b, 10, 1, 4 - b, near);
    px.r(6, 10, 1, 4 - a, fd);
    px.r(9, 10, 1, 4 - b, fd);
    px.r(11 + a, 10, 1, 4 - a, near);
  }
  // Gövde: kırkılmışta ince ve düz, yünlendikçe kabarık tutamlar.
  if (wool <= 0) {
    px.r(3, y0 + 5, 10, 5, md);
    px.r(4, y0 + 5, 8, 1, hi);
    px.r(3, y0 + 9, 10, 1, dk);
    for (final x in [5, 8, 11]) {
      px.p(x, y0 + 7, dk);
    }
    px.p(2, y0 + 6, md);
  } else {
    final g = wool == 1 ? 0 : 1;
    px.ellipse(8, y0 + 7, 6 + g, 3.6 + g * .9, dk);
    px.ellipse(7.8, y0 + 6.4, 5.7 + g, 3.2 + g * .8, md);
    // Tutamlar: kenarda çıkıntı, içte kıvrımlar.
    for (final (x, y) in [
      (3, 4),
      (6, 3),
      (9, 3),
      (12, 4),
      if (g == 1) ...[(5, 2), (8, 1), (11, 2), (2, 6), (2, 8)],
    ]) {
      px.r(x - 1, y0 + y, 3, 2, md);
      px.r(x - 1, y0 + y, 2, 1, hi);
    }
    for (final (x, y) in [
      (4, 7),
      (7, 6),
      (10, 7),
      (6, 9),
      (9, 9),
      if (g == 1) ...[(3, 9), (12, 9)],
    ]) {
      px.p(x, y0 + y, dk);
      px.p(x + 1, y0 + y - 1, hi);
    }
    px.r(4, y0 + 5, 3, 1, hi);
  }
  if (lie) {
    px.r(4, 13, 2, 1, fd);
    px.r(10, 13, 3, 1, fm);
  }
  // Baş.
  final graze = frame == 3 || frame == 4;
  final hx = graze ? 13 : 12;
  final hy = switch (frame) {
    3 => 7,
    4 => 8,
    5 => 5,
    6 => 7,
    7 => 1,
    _ => 3,
  };
  if (frame == 7 || graze) px.r(11, frame == 7 ? 5 : 7, 3, 3, md);
  px.r(hx - 1, hy + 2, 7, 1, fd); // kulaklar
  px.r(hx, hy + 1, 5, 5, fm);
  px.r(hx, hy + 1, 2, 3, fh);
  px.r(hx + 1, hy + 6, 3, 0, fm);
  px.r(hx + 1, hy + 5, 3, 1, fd);
  px.r(hx, hy, 5, 1, hi); // perçem
  px.p(hx + 1, hy + 1, hi);
  px.p(hx + 3, hy + 1, md);
  final eye = coat % kSheepCoats == 0 ? _white : _eye;
  if (frame == 6) {
    px.p(hx + 1, hy + 4, _k);
    px.p(hx + 3, hy + 4, _k);
  } else {
    px.p(hx + 1, hy + 3, eye);
    px.p(hx + 3, hy + 3, eye);
    if (coat % kSheepCoats == 0) {
      px.p(hx + 1, hy + 4, _eye);
      px.p(hx + 3, hy + 4, _eye);
    }
  }
  if (frame == 7) px.p(hx + 2, hy + 5, _blush);
  if (frame == 4) px.p(hx + 4, hy + 6, const Color(0xFF6CBF4A));
  px.outline(_k);
  return px.c;
}

/// Süt güğümü (sağılmaya hazır ahırda).
const int kChurnW = 8, kChurnH = 10;
PixelCanvas paintChurn(GardenTime t) {
  final px = GPx.size(kChurnW, kChurnH, t.soft);
  px.r(1, 4, 6, 5, const Color(0xFFA6AEBC));
  px.r(1, 4, 2, 5, const Color(0xFFDCE4F0));
  px.r(6, 4, 1, 5, const Color(0xFF6A707C));
  px.r(2, 2, 4, 2, const Color(0xFFA6AEBC));
  px.r(2, 1, 4, 1, _white);
  px.r(3, 6, 2, 1, _red);
  px.outline(_k);
  return px.c;
}

// ── Sıcak hava balonu ──

/// Kumaş + halatlar; sepetin üst kenarı alt orta noktaya bağlanır.
const int kEnvelopeW = 44, kEnvelopeH = 54;
const int kBasketW = 20, kBasketH = 13;

PixelCanvas paintEnvelope(GardenTime t) {
  final px = GPx.size(kEnvelopeW, kEnvelopeH, t.soft);
  const cx = 21.5, r = 19.5;
  const cream = (Color(0xFFFFFDF4), Color(0xFFFFEFD6), Color(0xFFE6C6A6));
  const pink = (Color(0xFFFFC6D6), Color(0xFFF792B0), Color(0xFFCC6088));
  double half(int y) {
    if (y <= 21) {
      final d = 21 - y.toDouble();
      return min(19, sqrt(max(0, r * r - d * d)));
    }
    final k = (y - 21) / 22; // 21..43: yumuşak daralma
    return 19 - (19 - 6) * (k * k * .45 + k * .55);
  }

  for (var y = 2; y <= 43; y++) {
    final h = half(y);
    for (var x = (cx - h).ceil(); x <= (cx + h).floor(); x++) {
      final u = ((x - cx) / h).clamp(-1.0, 1.0);
      final gore = ((asin(u) / pi + .5) * 7).floor().clamp(0, 6);
      final c = gore.isEven ? pink : cream;
      // Işık üst soldan: sol üstte parlak, sağ altta koyu.
      final l = u * .75 + (y - 18) / 40;
      final dither = (x + y).isEven ? .06 : 0;
      px.p(
          x,
          y,
          l < -.62 + dither
              ? c.$1
              : l > .62 + dither
                  ? c.$3
                  : c.$2);
    }
  }
  // Etek bandı: bordo şerit ve sırma püsküller.
  for (var y = 33; y <= 36; y++) {
    final h = half(y);
    for (var x = (cx - h).ceil(); x <= (cx + h).floor(); x++) {
      final scallop = y == 36 && x % 4 < 2;
      if (scallop) continue;
      px.p(
          x, y, y == 33 ? _gold : (x < 14 ? _redLt : (x > 29 ? _redDk : _red)));
    }
  }
  // Kalp.
  const rows = [
    '..aaa...bbb..',
    '.aaaaa.bbbbb.',
    'aahaabbbbbbbc',
    'aahabbbbbbbbc',
    'aabbbbbbbbbbc',
    '.abbbbbbbbbc.',
    '..bbbbbbbbc..',
    '...bbbbbbc...',
    '....bbbbc....',
    '.....bbc.....',
    '......c......',
  ];
  for (var y = 0; y < rows.length; y++) {
    for (var x = 0; x < rows[y].length; x++) {
      final c = switch (rows[y][x]) {
        'a' => _redLt,
        'b' => _red,
        'c' => _redDk,
        'h' => const Color(0xFFFFE0E4),
        _ => null,
      };
      if (c != null) px.p(15 + x, 14 + y, c);
    }
  }
  // Tepe ve ağız çemberi.
  px.r(19, 1, 6, 1, _goldDk);
  px.r(19, 2, 5, 1, _gold);
  px.r(16, 43, 12, 1, _woodDk);
  if (t.winter) {
    px.r(17, 1, 10, 1, _white);
    px.r(14, 2, 15, 1, _white);
    px.r(12, 3, 6, 1, _white);
    px.r(22, 3, 8, 1, const Color(0xFFDDE8F6));
    px.r(11, 4, 3, 1, const Color(0xFFDDE8F6));
  }
  px.outline(_k);
  // Halatlar.
  for (final (x0, x1) in [(16, 14), (20, 19), (23, 24), (27, 29)]) {
    px.line(x0, 44, x1, kEnvelopeH - 1, const Color(0xFF6E4A2E));
  }
  if (t.dark) {
    // Ateşin kumaşı içeriden aydınlatması.
    px.c.glow(cx, 38, 17, 17, const Color(0xFFFFD48A), t.night ? .5 : .35,
        steps: 4);
  }
  return px.c;
}

PixelCanvas paintBasket(GardenTime t) {
  final px = GPx.size(kBasketW, kBasketH, t.soft);
  const hi = Color(0xFFEBC287), md = Color(0xFFC8935A), dk = Color(0xFF94623A);
  px.r(3, 3, 14, 9, md);
  for (var y = 3; y < 12; y++) {
    for (var x = 3; x < 17; x++) {
      final weave = ((x ~/ 2) + y).isEven;
      px.p(x, y, x > 14 ? dk : (weave ? (x < 8 ? hi : md) : dk));
    }
  }
  px.r(2, 2, 16, 2, _woodDk);
  px.r(2, 2, 16, 1, _woodLt);
  px.r(3, 11, 14, 1, _woodDk);
  // Kum torbaları ve fiyonk.
  for (final x in [4, 14]) {
    px.r(x, 5, 2, 3, const Color(0xFFF792B0));
    px.p(x, 5, const Color(0xFFFFC6D6));
  }
  px.p(9, 5, _red);
  px.p(11, 5, _red);
  px.r(9, 6, 3, 1, _red);
  px.p(10, 7, _redDk);
  if (t.winter) px.r(2, 1, 16, 1, _white);
  px.outline(_k);
  return px.c;
}

/// Brülör alevi (2 kare).
const int kFlameW = 6, kFlameH = 9;
PixelCanvas paintFlame(int frame) {
  final px = GPx.size(kFlameW, kFlameH);
  final h = frame == 0 ? 6 : 7;
  px.r(1, 8 - h + 2, 4, h - 2, const Color(0xFFFF9A3A));
  px.r(2, 8 - h, 2, h, const Color(0xFFFFC24A));
  px.r(2, 5, 2, 3, const Color(0xFFFFF4B8));
  px.r(1, 8, 4, 1, _woodDk);
  return px.c;
}

/// Doldurulmuş sandık: kurdeleli, kalp mühürlü.
const int kCrateW = 12, kCrateH = 10;
PixelCanvas paintCrate(GardenTime t) {
  final px = GPx.size(kCrateW, kCrateH, t.soft);
  px.r(1, 1, 10, 8, _wood);
  px.r(1, 1, 10, 2, _woodLt);
  px.r(1, 5, 10, 1, _woodDk);
  px.r(1, 1, 1, 8, const Color(0xFFE8BE8A));
  px.r(10, 1, 1, 8, _woodDk);
  px.r(5, 1, 2, 8, const Color(0xFFF792B0));
  px.r(4, 3, 1, 2, _red);
  px.r(7, 3, 1, 2, _red);
  px.r(4, 4, 4, 1, _red);
  px.r(5, 5, 2, 1, _redDk);
  px.outline(_k);
  return px.c;
}

// ── Teslimat kamyoneti ──

/// Kareler: 0 ön, 1 arka, 2 sağ, 3 sol; dolu ve boş ayrı.
const int kTruckW = 30, kTruckH = 24;
const (int, int) kTruckAnchor = (15, 23);

PixelCanvas paintTruckSheet(bool loaded, GardenTime t) {
  final s = PixelCanvas(kTruckW * 4, kTruckH);
  final side = _truckSide(loaded, t);
  s.blit(_truckEnd(true, loaded, t), 0, 0);
  s.blit(_truckEnd(false, loaded, t), kTruckW, 0);
  s.blit(side, 2 * kTruckW, 0);
  s.blit(mirrorPixels(side), 3 * kTruckW, 0);
  return s;
}

const _mintHi = Color(0xFFC4F0DE), _mint = Color(0xFF86CDB4);
const _mintDk = Color(0xFF529A84);
const _tire = Color(0xFF3C363C), _tireHi = Color(0xFF6A626A);
const _glass = Color(0xFFBCE6F6), _glassDk = Color(0xFF7CB4D0);

/// Kasadaki ürünler: x..x+w aralığında, tabanı [y].
void _cargo(GPx px, int x, int w, int y) {
  const heads = [
    (Color(0xFFFFA24A), Color(0xFFDB6A22)),
    (Color(0xFF8AD668), Color(0xFF4F9A36)),
    (Color(0xFFFF7A6A), Color(0xFFC83A3A)),
  ];
  for (var i = 0; i * 4 + 3 < w + 1; i++) {
    final (a, b) = heads[i % 3];
    px.r(x + i * 4, y - 3, 4, 3, b);
    px.r(x + i * 4, y - 4, 3, 2, a);
    px.p(x + i * 4 + 1, y - 5, const Color(0xFF58B14C));
  }
}

PixelCanvas _truckSide(bool loaded, GardenTime t) {
  final px = GPx.size(kTruckW, kTruckH, t.soft);
  if (loaded) _cargo(px, 3, 13, 10);
  // Ahşap kasa.
  px.r(2, 10, 15, 8, _wood);
  px.r(2, 10, 15, 1, _woodLt);
  px.r(2, 13, 15, 1, _woodDk);
  px.r(2, 16, 15, 1, _woodDk);
  for (final x in [2, 9, 16]) {
    px.r(x, 10, 1, 8, _woodDk);
  }
  px.r(6, 11, 2, 1, _red);
  px.r(9, 11, 2, 1, _red);
  px.r(6, 12, 5, 1, _red);
  px.r(7, 13, 3, 1, _red);
  px.p(8, 14, _redDk);
  // Kabin ve kaput.
  px.r(17, 5, 7, 13, _mint);
  px.r(18, 4, 6, 1, _mintHi);
  px.r(17, 5, 1, 13, _mintHi);
  px.r(24, 11, 4, 7, _mint);
  px.r(24, 11, 4, 1, _mintHi);
  px.r(19, 6, 5, 5, _glass);
  px.r(19, 6, 2, 3, _white);
  px.r(23, 8, 1, 3, _glassDk);
  px.r(17, 14, 11, 1, _paper);
  px.r(17, 17, 11, 1, _mintDk);
  px.p(19, 13, _gold);
  px.lit(27, 12, 1, 2, const Color(0xFFFFF0A0));
  // Tekerlekler.
  for (final x in [4, 20]) {
    px.r(x, 17, 5, 5, _tire);
    px.r(x + 1, 17, 2, 1, _tireHi);
    px.p(x, 21, _k);
    px.p(x + 4, 21, _k);
    px.r(x + 2, 19, 1, 1, _paper);
  }
  px.outline(_k);
  return px.c;
}

PixelCanvas _truckEnd(bool front, bool loaded, GardenTime t) {
  final px = GPx.size(kTruckW, kTruckH, t.soft);
  // Tekerlekler.
  for (final x in [8, 19]) {
    px.r(x, 18, 3, 4, _tire);
    px.p(x, 18, _tireHi);
  }
  if (front) {
    if (loaded) _cargo(px, 9, 11, 6);
    px.r(9, 5, 12, 6, _mint);
    px.r(10, 4, 10, 1, _mintHi);
    px.r(10, 6, 10, 5, _glass);
    px.r(10, 6, 4, 2, _white);
    px.r(17, 9, 3, 2, _glassDk);
    px.r(8, 11, 14, 8, _mint);
    px.r(8, 11, 14, 1, _mintHi);
    px.r(8, 11, 1, 8, _mintHi);
    px.r(21, 12, 1, 7, _mintDk);
    px.r(12, 13, 6, 3, _mintDk);
    px.r(12, 14, 6, 1, _paper);
    px.r(8, 17, 14, 2, _paper);
    px.r(8, 18, 14, 1, _paperDk);
    for (final x in [9, 19]) {
      px.lit(x, 13, 2, 2, const Color(0xFFFFF0A0));
    }
    px.p(14, 17, _red);
    px.p(16, 17, _red);
    px.r(14, 18, 3, 1, _red);
  } else {
    px.r(9, 4, 12, 6, _mint);
    px.r(9, 4, 12, 1, _mintHi);
    px.r(11, 5, 8, 3, _glassDk);
    px.r(11, 5, 4, 1, _glass);
    if (loaded) _cargo(px, 9, 11, 11);
    px.r(8, 10, 14, 9, _wood);
    px.r(8, 10, 14, 1, _woodLt);
    px.r(8, 13, 14, 1, _woodDk);
    px.r(8, 16, 14, 1, _woodDk);
    px.r(8, 10, 1, 9, _woodLt);
    px.r(21, 10, 1, 9, _woodDk);
    for (final x in [9, 19]) {
      px.lit(x, 17, 2, 1, const Color(0xFFFF6A5A));
    }
    px.r(12, 11, 2, 1, _red);
    px.r(15, 11, 2, 1, _red);
    px.r(12, 12, 5, 1, _red);
    px.r(13, 13, 3, 1, _red);
    px.p(14, 14, _redDk);
  }
  px.outline(_k);
  return px.c;
}

// ── Tüccarın tezgâhı ──

/// Açık tezgâh iki katman: arkada direkler ve tente ([paintStallTop], 3 kare
/// esinti), önde tezgâh ve tekerlekler ([paintStallBase]). Tüccar ikisinin
/// arasında, [kStallStand] kadar yukarıda durur.
const int kStallW = 48, kStallH = 48;
const (int, int) kStallAnchor = (24, 46);
const int kStallTopFrames = 3, kStallStand = 10;

const _tealHi = Color(0xFF9CE0D2), _teal = Color(0xFF58B4A6);
const _tealDk = Color(0xFF35827A);
const _orHi = Color(0xFFFFB46A), _or = Color(0xFFF08632);
const _orDk = Color(0xFFB85A18);

void _spokeWheel(GPx px, int x, int y) {
  px.ellipse(x + 4, y + 4, 4, 4, _woodDk);
  px.ellipse(x + 4, y + 4, 2.6, 2.6, _woodLt);
  px.r(x + 3, y + 1, 2, 6, _wood);
  px.r(x + 1, y + 3, 6, 2, _wood);
  px.r(x + 3, y + 3, 2, 2, _gold);
}

/// Arabanın gövdesi: turkuaz tahta, ortasında kalpli para levhası.
void _cartBody(GPx px, int x, int y, int w) {
  px.r(x, y, w, 8, _teal);
  px.r(x, y, w, 1, _tealHi);
  px.r(x, y, 1, 8, _tealHi);
  px.r(x, y + 7, w, 1, _tealDk);
  px.r(x + w - 1, y, 1, 8, _tealDk);
  for (var i = x + 6; i < x + w - 2; i += 6) {
    px.r(i, y + 1, 1, 6, _tealDk);
  }
}

PixelCanvas paintStallTop(int frame, GardenTime t) {
  final px = GPx.size(kStallW, kStallH, t.soft);
  // Direkler.
  for (final x in [4, 42]) {
    px.r(x, 12, 2, 22, _wood);
    px.r(x, 12, 1, 22, _woodLt);
  }
  // Tente: öne inen çatı, turuncu-krem çizgili, ucu dalgalı.
  for (var y = 3; y < 12; y++) {
    final inset = (11 - y) * 5 ~/ 9;
    for (var x = 1 + inset; x < 47 - inset; x++) {
      final u = ((x - 24) / (23 - inset) * 4 + 4).floor().clamp(0, 7);
      final or = u.isEven;
      px.p(
          x,
          y,
          y == 3
              ? (or ? _orHi : _white)
              : y > 9
                  ? (or ? _orDk : _paperDk)
                  : x < 24
                      ? (or ? _orHi : _white)
                      : (or ? _or : _paper));
    }
  }
  for (var i = 0; i < 8; i++) {
    final x = 1 + (i * 5.75).round(), w = 6 - (i % 4 == 3 ? 1 : 0);
    // Esinti: dalga soldan sağa geçer.
    final drop = 2 + ((i + frame) % 3 == 0 ? 1 : 0);
    final or = i.isEven;
    px.r(x, 12, w, drop, or ? _or : _paper);
    px.r(x + 1, 12 + drop, w - 2, 1, or ? _orDk : _paperDk);
  }
  // Tepede papatyalı alınlık.
  px.r(19, 1, 10, 4, _tealDk);
  px.r(19, 1, 10, 1, _tealHi);
  px.r(20, 2, 8, 2, _teal);
  px.r(23, 1, 2, 4, _gold);
  px.r(22, 2, 4, 2, _gold);
  px.p(23, 2, _white);
  switch (t.season) {
    case GardenSeason.spring:
      for (final (x, y, c) in [
        (6, 9, const Color(0xFFFF9CC0)),
        (10, 7, _white),
        (37, 7, const Color(0xFFFF9CC0)),
        (41, 9, _gold),
      ]) {
        px.r(x, y, 2, 2, c);
        px.p(x - 1, y + 1, const Color(0xFF6CC45C));
      }
    case GardenSeason.autumn:
      for (final (x, y, c) in [
        (7, 6, const Color(0xFFD8482C)),
        (14, 4, _gold),
        (34, 8, const Color(0xFFC8641E)),
        (39, 6, _gold),
      ]) {
        px.r(x, y, 2, 1, c);
        px.p(x + 1, y + 1, c);
      }
    case GardenSeason.winter:
      px.r(5, 3, 14, 2, _white);
      px.r(29, 3, 14, 2, const Color(0xFFE4EEFA));
      px.r(4, 5, 7, 1, _white);
      px.r(16, 5, 4, 1, _white);
      px.r(33, 5, 6, 1, const Color(0xFFE4EEFA));
      px.r(19, 0, 10, 1, _white);
    case GardenSeason.summer:
      break;
  }
  px.outline(_k);
  // Sol ve sağ direkte fener; akşam yanar.
  for (final x in [7, 38]) {
    px.r(x + 1, 15, 1, 2, _woodDk);
    px.r(x, 17, 3, 1, _woodDk);
    if (t.dark) {
      px.lit(x, 18, 3, 3, const Color(0xFFFFD36A));
      px.lit(x + 1, 19, 1, 1, const Color(0xFFFFF7D0));
    } else {
      px.r(x, 18, 3, 3, const Color(0xFFE8F4F4));
    }
    px.r(x, 21, 3, 1, _woodDk);
  }
  if (t.dark) {
    for (final x in [8.5, 39.5]) {
      px.c.glow(x, 19.5, 9, 9, const Color(0xFFFFD48A), t.night ? .5 : .35,
          steps: 4);
    }
  }
  return px.c;
}

PixelCanvas paintStallBase(GardenTime t) {
  final px = GPx.size(kStallW, kStallH, t.soft);
  _spokeWheel(px, 6, 38);
  _spokeWheel(px, 34, 38);
  _cartBody(px, 4, 33, 40);
  // Tezgâh tahtası ve dantel örtü.
  px.r(2, 30, 44, 2, _woodLt);
  px.r(2, 32, 44, 1, _woodDk);
  for (var x = 14; x < 34; x++) {
    px.r(x, 31, 1, x % 4 < 2 ? 4 : 3, x < 24 ? _white : _paper);
  }
  // Örtüde kalp.
  px.p(22, 32, _red);
  px.p(24, 32, _red);
  px.r(22, 33, 3, 1, _red);
  px.p(23, 34, _red);
  // Solda sebze kasası.
  px.r(4, 26, 11, 4, _wood);
  px.r(4, 26, 11, 1, _woodLt);
  px.r(4, 28, 11, 1, _woodDk);
  for (final (x, a, b) in const [
    (4, Color(0xFFFF7A6A), Color(0xFFD03A3A)),
    (8, Color(0xFFFFC04A), Color(0xFFE07A22)),
    (12, Color(0xFF9ADE72), Color(0xFF58A63E)),
  ]) {
    px.r(x, 23, 3, 3, b);
    px.r(x, 23, 2, 2, a);
    px.p(x + 1, 22, const Color(0xFF4C9A40));
  }
  // Sağda kavanozlar ve ekmek.
  px.r(33, 24, 4, 6, const Color(0xFFE0508C));
  px.r(33, 24, 1, 6, const Color(0xFFFF9AC4));
  px.r(33, 23, 4, 1, _white);
  px.r(38, 25, 6, 3, const Color(0xFFE2A050));
  px.r(38, 25, 4, 1, const Color(0xFFFFD48C));
  px.r(37, 28, 8, 2, _white);
  if (t.winter) px.r(2, 30, 11, 1, _white);
  px.outline(_k);
  // Fiyat etiketleri.
  px.r(8, 27, 3, 2, _paper);
  px.p(9, 28, _red);
  px.r(34, 26, 2, 2, _paper);
  return px.c;
}

/// Yoldaki kapalı araba. Kareler: 0 uçtan (öne/arkaya), 1 sağa çekilen,
/// 2 sola çekilen.
const int kCartW = 48, kCartH = 34;
const (int, int) kCartAnchor = (24, 32);

PixelCanvas paintCartSheet(GardenTime t) {
  final s = PixelCanvas(kCartW * 3, kCartH);
  final side = _cartSide(t);
  s.blit(_cartEnd(t), 0, 0);
  s.blit(side, kCartW, 0);
  s.blit(mirrorPixels(side), 2 * kCartW, 0);
  return s;
}

/// Dürülmüş tente: turuncu-krem rulo.
void _awningRoll(GPx px, int x, int y, int w) {
  for (var i = 0; i < w; i++) {
    final or = (i ~/ 4).isEven;
    px.r(x + i, y, 1, 4, or ? _or : _paper);
    px.p(x + i, y, or ? _orHi : _white);
    px.p(x + i, y + 3, or ? _orDk : _paperDk);
  }
}

PixelCanvas _cartSide(GardenTime t) {
  final px = GPx.size(kCartW, kCartH, t.soft);
  // Ok (çekme kolu).
  px.r(40, 20, 7, 1, _wood);
  px.r(46, 18, 1, 3, _woodDk);
  // Yük: çuval, kasa ve üstte tente rulosu.
  px.ellipse(13, 13, 6, 5, const Color(0xFFD8AE78));
  px.ellipse(11.5, 12, 3.5, 3, const Color(0xFFEDCB9A));
  px.r(12, 7, 2, 2, _red);
  px.r(20, 10, 9, 7, _wood);
  px.r(20, 10, 9, 1, _woodLt);
  px.r(20, 13, 9, 1, _woodDk);
  for (final (x, c) in const [
    (20, Color(0xFFE85A4A)),
    (23, Color(0xFFF6A43A)),
    (26, Color(0xFF7CC858)),
  ]) {
    px.r(x, 8, 3, 2, c);
  }
  px.r(31, 11, 5, 6, const Color(0xFFE0508C));
  px.r(31, 11, 1, 6, const Color(0xFFFF9AC4));
  px.r(31, 10, 5, 1, _white);
  _awningRoll(px, 5, 15, 34);
  _spokeWheel(px, 7, 24);
  _spokeWheel(px, 29, 24);
  _cartBody(px, 4, 19, 36);
  px.p(21, 21, _gold);
  px.p(23, 21, _gold);
  px.r(21, 22, 3, 1, _gold);
  px.p(22, 23, _goldDk);
  if (t.winter) {
    px.r(9, 8, 6, 1, _white);
    px.r(6, 14, 10, 1, _white);
    px.r(24, 14, 12, 1, _white);
  }
  px.outline(_k);
  return px.c;
}

PixelCanvas _cartEnd(GardenTime t) {
  final px = GPx.size(kCartW, kCartH, t.soft);
  for (final x in [15, 30]) {
    px.r(x, 24, 3, 8, _woodDk);
    px.r(x, 25, 1, 6, _wood);
    px.r(x + 1, 27, 1, 2, _gold);
  }
  px.ellipse(21, 12, 5, 5, const Color(0xFFD8AE78));
  px.ellipse(20, 11, 3, 3, const Color(0xFFEDCB9A));
  px.r(25, 9, 5, 6, const Color(0xFFE0508C));
  px.r(25, 8, 5, 1, _white);
  _awningRoll(px, 16, 14, 16);
  px.r(18, 27, 12, 1, _woodDk); // dingil
  _cartBody(px, 15, 18, 18);
  px.p(23, 20, _gold);
  px.p(25, 20, _gold);
  px.r(23, 21, 3, 1, _gold);
  px.p(24, 22, _goldDk);
  if (t.winter) px.r(17, 13, 13, 1, _white);
  px.outline(_k);
  return px.c;
}

// ── Portre ──

const int kPortraitSize = 32;

/// Yakın plan yüz (32×32, saydam zemin), her zaman gün ışığında.
PixelCanvas paintVisitorPortrait(String who) {
  final px = GPx.size(kPortraitSize, kPortraitSize);
  final f = _folk(who);
  final (hHi, hMd, hDk) = f.hair;
  final (aHi, aMd, aDk) = f.accent;
  final (tHi, tMd, tDk) = f.top;

  // Arkadaki saç.
  if (who == 'ari') {
    px.r(6, 12, 20, 15, hMd);
    px.r(6, 12, 3, 13, hHi);
    px.r(23, 13, 3, 14, hDk);
  }
  if (who == 'ressam') {
    px.r(5, 12, 22, 14, hMd);
    px.r(5, 12, 3, 11, hHi);
    px.r(24, 13, 3, 13, hDk);
  }
  if (who == 'cocuk') {
    for (final (x, c) in [(2, hMd), (25, hDk)]) {
      px.r(x, 15, 5, 8, c);
      px.r(x + 1, 23, 3, 2, hDk);
      px.r(x + 1, 15, 2, 5, x == 2 ? hHi : hMd);
      px.r(x, 12, 5, 3, aMd);
      px.r(x, 12, 2, 1, aHi);
      px.p(x + 2, 13, aDk);
    }
  }
  // Omuzlar.
  px.r(5, 27, 22, 4, tMd);
  px.r(7, 26, 18, 1, tMd);
  px.r(5, 27, 4, 4, tHi);
  px.r(23, 27, 4, 4, tDk);
  px.r(13, 24, 6, 3, _skinDk);
  switch (who) {
    case 'ari':
      px.r(12, 26, 8, 2, _white);
      px.r(10, 26, 2, 5, aMd);
      px.r(20, 26, 2, 5, aDk);
      px.r(14, 28, 4, 2, _white);
    case 'hakim':
      px.r(9, 26, 14, 2, aMd);
      px.r(9, 26, 5, 1, aHi);
      px.r(13, 28, 6, 3, aMd);
      px.r(18, 26, 5, 2, aDk);
      px.r(11, 28, 2, 1, const Color(0xFF3FA06A));
      px.r(19, 28, 2, 1, const Color(0xFF3FA06A));
      px.r(14, 26, 4, 2, _paper);
    case 'katip':
      px.r(11, 26, 10, 2, _white);
      px.r(12, 28, 8, 3, const Color(0xFFF0EAE0));
      px.r(15, 27, 2, 4, _red);
      px.r(16, 27, 1, 4, _redDk);
    case 'postaci':
      px.line(8, 26, 20, 30, _woodDk);
      px.line(8, 27, 19, 30, _woodDk);
      px.r(11, 26, 3, 2, tHi);
      px.r(18, 26, 3, 2, tDk);
    case 'teyze':
      px.r(13, 27, 6, 4, _paper);
      px.p(15, 28, tDk);
      px.p(15, 30, tDk);
    case 'cocuk':
      px.r(10, 26, 12, 2, _white);
      px.p(15, 29, _gold);
      px.r(14, 30, 3, 1, _white);
    case 'asci':
      px.r(10, 26, 12, 2, aMd);
      px.r(10, 26, 5, 1, aHi);
      px.r(15, 28, 3, 2, aDk);
      px.p(11, 29, const Color(0xFF6A6470));
      px.p(20, 29, const Color(0xFF6A6470));
    case 'ressam':
      for (final y in [27, 29]) {
        px.r(9, y - 1, 14, 1, _white);
        px.r(9, y, 14, 1, const Color(0xFF6A6A9A));
      }
      px.r(8, 26, 3, 5, tMd);
      px.r(21, 26, 3, 5, tDk);
    case 'kaptan':
      px.r(9, 28, 1, 1, _gold);
      px.r(11, 29, 2, 2, _gold);
      px.r(19, 29, 2, 2, _gold);
      px.r(5, 27, 4, 1, _gold);
      px.r(23, 27, 4, 1, _gold);
    case kMerchantWho:
      px.r(11, 28, 10, 3, _paper);
      px.r(13, 28, 1, 3, aMd);
      px.r(16, 28, 1, 3, aMd);
      px.r(19, 28, 1, 3, aMd);
      px.r(9, 26, 3, 5, _paper);
      px.r(20, 26, 3, 5, _paperDk);
      px.r(12, 26, 8, 2, const Color(0xFF4CA858));
      px.r(12, 26, 4, 1, const Color(0xFF8CD890));
      px.r(15, 28, 3, 1, const Color(0xFF37864A));
  }
  // Baş.
  px.ellipse(16, 16, 9.6, 9.4, hMd);
  px.ellipse(14.5, 13, 7.5, 6, hHi);
  px.ellipse(16, 17.6, 8.6, 7.6, _skin);
  px.r(7, 17, 1, 3, _skin); // kulaklar
  px.r(24, 17, 1, 3, _skinDk);
  px.ellipse(14.5, 16, 6, 4.4, _skinHi);
  px.r(12, 24, 8, 1, _skinDk);
  // Yüz.
  const ey = 17;
  for (final x in [11, 19]) {
    px.r(x, ey, 2, 3, _eye);
    px.p(x, ey, _white);
  }
  px.r(9, 21, 3, 1, _blush);
  px.r(20, 21, 3, 1, _blush);
  px.p(16, 20, _skinDk);
  px.r(14, 22, 4, 1, _smile);
  px.p(13, 21, _smile);
  px.p(18, 21, _smile);
  final brow = who == 'kaptan' ? hMd : hDk;
  px.r(10, 15, 3, 1, brow);
  px.r(19, 15, 3, 1, brow);

  void band(int y, int x, int w, _C3 c) {
    px.r(x, y, w, 1, c.$2);
    px.r(x, y, w ~/ 3, 1, c.$1);
    px.r(x + w - w ~/ 4, y, w ~/ 4, 1, c.$3);
  }

  switch (who) {
    case 'ari':
      // Kahkül: tutam tutam, gözün üstünde biter.
      px.r(8, 10, 16, 4, hMd);
      for (final (x, h, c) in [
        (7, 6, hHi), (9, 2, hHi), (10, 1, hMd), (12, 2, hMd), (13, 1, hHi), //
        (15, 2, hMd), (16, 1, hDk), (18, 2, hHi), (19, 1, hMd),
        (21, 2, hMd), (22, 2, hDk), (24, 6, hDk),
      ]) {
        px.r(x, 12, 1, h + 2, c);
      }
      px.r(11, 9, 1, 5, hHi);
      px.r(17, 9, 1, 5, hDk);
      // Yüzün iki yanından inen saç.
      px.r(6, 16, 2, 13, hMd);
      px.r(6, 16, 1, 12, hHi);
      px.r(24, 16, 2, 13, hDk);
    case 'hakim':
      // Topuz, ayrık saç, bordo gözlük.
      px.ellipse(16, 4.5, 4.2, 3.4, hMd);
      px.ellipse(15, 3.8, 2.6, 1.8, hHi);
      px.r(13, 7, 7, 1, hDk);
      px.r(18, 2, 1, 4, _gold);
      for (final (y, x, w) in [(9, 9, 14), (10, 8, 16), (11, 7, 18)]) {
        band(y, x, w, f.hair);
      }
      band(12, 7, 7, f.hair);
      px.r(19, 12, 6, 1, hDk);
      px.r(7, 13, 3, 3, hMd);
      px.r(22, 13, 3, 3, hDk);
      for (final x in [9, 18]) {
        px.r(x, 16, 5, 1, aMd);
        px.r(x, 20, 5, 1, aMd);
        px.r(x, 16, 1, 5, aMd);
        px.r(x + 4, 16, 1, 5, aMd);
      }
      px.r(14, 17, 4, 1, aMd);
    case 'katip':
      px.r(12, 21, 8, 1, hMd);
      px.r(11, 22, 4, 1, hMd);
      px.r(17, 22, 4, 1, hDk);
      px.r(15, 22, 2, 1, _smile);
      for (final (y, x, w) in [(8, 10, 12), (9, 8, 16), (10, 7, 18)]) {
        band(y, x, w, f.hair);
      }
      band(11, 6, 20, (aDk, aDk, aDk));
      band(12, 5, 22, f.accent);
      band(13, 5, 22, f.accent);
      px.r(7, 14, 18, 1, aDk);
      // Kulağının arkasındaki kalem.
      px.r(24, 14, 3, 1, _gold);
      px.r(26, 15, 2, 1, _goldDk);
    case 'postaci':
      final c = f.pants;
      px.ellipse(16, 8, 10, 5.4, c.$2);
      px.ellipse(14, 6.4, 6.5, 2.8, c.$1);
      px.r(22, 7, 4, 4, c.$3);
      band(11, 6, 20, (_gold, const Color(0xFFFFCB47), _goldDk));
      band(12, 6, 20, (_gold, const Color(0xFFFFCB47), _goldDk));
      px.r(6, 13, 20, 1, c.$3);
      px.r(8, 14, 16, 1, c.$3);
      px.r(14, 7, 4, 3, _gold);
      px.r(15, 8, 2, 1, _white);
      px.r(7, 15, 2, 3, hMd);
      px.r(23, 15, 2, 3, hDk);
      for (final (x, y) in [(10, 20), (12, 21), (20, 20), (22, 20)]) {
        px.p(x, y, const Color(0xFFE09A6C)); // çiller
      }
    case 'teyze':
      // Yazma yüzü çerçeveler.
      for (var y = 5; y <= 26; y++) {
        final d = (y - 16) / 11.2;
        final h = 11.4 * sqrt(max(0, 1 - d * d));
        final di = (y - 18.2) / 7.4;
        final inner = di.abs() >= 1 ? 0.0 : 7.8 * sqrt(1 - di * di);
        for (var x = (16 - h).ceil(); x < 16 + h; x++) {
          final dx = x + .5 - 16;
          if (dx.abs() < inner) continue;
          px.p(x, y, dx < -5 || (y < 9 && dx < 1) ? aHi : (dx > 6 ? aDk : aMd));
        }
      }
      px.r(11, 11, 10, 1, hHi);
      px.r(10, 12, 4, 1, hHi);
      px.r(18, 12, 4, 1, hMd);
      px.r(14, 26, 4, 2, aDk);
      px.r(12, 27, 2, 3, aMd);
      px.r(18, 27, 2, 3, aDk);
      for (final (x, y) in [(10, 8), (16, 6), (22, 9), (6, 15), (25, 17)]) {
        px.p(x, y - 1, _white);
        px.p(x - 1, y, _white);
        px.p(x + 1, y, _white);
        px.p(x, y + 1, _white);
        px.p(x, y, _gold);
      }
      px.p(9, 18, _skinDk);
      px.p(23, 18, _skinDk);
    case 'cocuk':
      for (final (y, x, w) in [
        (7, 11, 10),
        (8, 9, 14),
        (9, 8, 16),
        (10, 7, 18),
        (11, 7, 18)
      ]) {
        band(y, x, w, f.hair);
      }
      px.r(7, 12, 5, 2, hMd);
      px.r(13, 12, 4, 1, hMd);
      px.r(18, 12, 3, 1, hMd);
      px.r(22, 12, 3, 2, hDk);
      px.r(16, 6, 1, 4, hDk);
      px.r(15, 23, 2, 1, _white); // eksik dişli gülüş
      px.r(14, 22, 4, 1, _smile);
    case 'asci':
      const c = (_white, Color(0xFFF2EDE8), Color(0xFFC8C2C4));
      px.ellipse(9.5, 5.6, 4.8, 4.2, c.$2);
      px.ellipse(22.5, 5.6, 4.8, 4.2, c.$3);
      px.ellipse(16, 4.8, 6, 4.2, c.$2);
      px.ellipse(9, 4.6, 3.4, 2.6, c.$1);
      px.ellipse(15, 3.6, 4, 2.4, c.$1);
      px.ellipse(21.5, 5, 3.2, 2.8, c.$2);
      for (var y = 8; y <= 12; y++) {
        band(y, 8, 16, c);
      }
      px.r(8, 13, 16, 1, c.$3);
      px.r(13, 9, 1, 3, c.$3);
      px.r(18, 9, 1, 3, c.$3);
      px.r(7, 14, 2, 3, hMd);
      px.r(23, 14, 2, 3, hDk);
      px.r(11, 21, 10, 2, hMd);
      px.r(10, 20, 2, 2, hMd);
      px.r(20, 20, 2, 2, hMd);
      px.r(9, 19, 1, 2, hDk);
      px.r(22, 19, 1, 2, hDk);
      px.r(15, 21, 2, 1, _skinDk);
      px.r(14, 23, 4, 1, _smile);
    case 'ressam':
      px.r(7, 12, 3, 6, hMd);
      px.r(22, 12, 3, 7, hDk);
      px.r(9, 12, 8, 1, hMd);
      px.r(8, 13, 3, 1, hHi);
      px.ellipse(14, 8, 11, 4.6, aMd);
      px.ellipse(11.5, 6.4, 7.5, 2.6, aHi);
      px.r(16, 10, 9, 2, aDk);
      px.r(8, 11, 16, 1, aDk);
      px.r(14, 2, 2, 2, aDk);
      px.r(21, 22, 2, 1, const Color(0xFF4CA6E8)); // yanakta boya
      px.p(22, 21, const Color(0xFF4CA6E8));
    case 'kaptan':
      // Ak sakal ve bıyık.
      px.r(7, 18, 2, 4, hMd);
      px.r(23, 18, 2, 4, hDk);
      px.ellipse(16, 24, 8.2, 4, hMd);
      px.ellipse(14, 23.4, 5, 2.6, hHi);
      px.r(12, 28, 8, 1, hDk);
      px.r(11, 21, 10, 1, hHi);
      px.r(10, 22, 4, 1, hHi);
      px.r(18, 22, 4, 1, hMd);
      px.r(14, 23, 4, 1, _smile);
      const c = (_white, Color(0xFFF2F0F0), Color(0xFFC6CAD8));
      px.ellipse(16, 6, 11.5, 4.4, c.$2);
      px.ellipse(13, 4.8, 7.5, 2.6, c.$1);
      px.r(23, 6, 4, 2, c.$3);
      const navy = (Color(0xFF4A5E94), Color(0xFF2C3C68), Color(0xFF1C2848));
      for (final y in [9, 10, 11]) {
        band(y, 7, 18, navy);
      }
      px.r(7, 12, 18, 1, _gold);
      px.r(6, 13, 20, 1, const Color(0xFF1C2440));
      px.r(9, 14, 14, 1, const Color(0xFF1C2440));
      // Çapa.
      px.r(15, 5, 2, 6, _gold);
      px.r(13, 8, 1, 2, _gold);
      px.r(18, 8, 1, 2, _gold);
      px.r(13, 10, 6, 1, _goldDk);
    case kMerchantWho:
      px.r(7, 14, 2, 4, hMd);
      px.r(23, 14, 2, 4, hDk);
      // Kıvrık bıyık: ortada dolgun, uçları yukarıda.
      px.r(12, 21, 8, 2, hMd);
      px.r(12, 21, 4, 1, hHi);
      px.r(10, 21, 2, 1, hMd);
      px.r(20, 21, 2, 1, hDk);
      px.p(9, 20, hMd);
      px.p(9, 19, hMd);
      px.p(22, 20, hDk);
      px.p(22, 19, hDk);
      px.p(10, 18, hMd);
      px.p(21, 18, hDk);
      px.r(15, 20, 2, 1, _blush);
      px.r(14, 23, 4, 1, _smile);
      const c = (_strawHi, _straw, _strawDk);
      px.r(9, 2, 14, 6, _straw);
      px.r(9, 2, 9, 2, _strawHi);
      px.r(20, 3, 3, 5, _strawDk);
      for (final (x, y) in [(11, 5), (14, 6), (17, 5), (12, 7), (18, 7)]) {
        px.p(x, y, _strawDk);
      }
      band(8, 9, 14, f.accent);
      band(9, 9, 14, f.accent);
      band(10, 3, 26, c);
      band(11, 2, 28, c);
      px.r(4, 12, 24, 1, _strawDk);
      // Kurdeledeki papatya.
      px.r(20, 6, 2, 5, _white);
      px.r(18, 7, 6, 3, _white);
      px.r(20, 8, 2, 1, _gold);
      px.p(21, 8, _goldDk);
  }
  px.outline(_k);
  return px.c;
}

final _portraits = <String, Future<ui.Image>>{};

/// Ziyaretçinin yakın plan yüzü (kart ve sayfalar için), [size] kare.
Widget visitorPortrait(String who, {double size = 48}) =>
    FutureBuilder<ui.Image>(
      key: ValueKey(('visitor', who)),
      future: _portraits[who] ??= paintVisitorPortrait(who).toImage(),
      builder: (_, s) => RawImage(
          image: s.data,
          width: size,
          height: size,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.none),
    );
