// Atölyelerin yeni görünümdeki canlandırması: kanat, duman, ateş, buhar,
// mekik, yayık, çırpıcı. Yerler çizim dosyalarındaki tablolardan gelir;
// boyalar ve kanat kareleri saklanır, karede yeni nesne üretilmez.

import 'dart:math';
import 'dart:ui';

import '../../garden/garden_facing.dart';
import '../../garden/garden_time.dart';
import '../kit.dart';
import '../look.dart' show look2Box, newLook;
import '../palette.dart' show phaseColor;
import 'works_dairy.dart';
import 'works_feed.dart';
import 'works_jam.dart';
import 'works_loom.dart';
import 'works_oven.dart';
import 'works_pastry.dart';
import 'works_windmill.dart';

const _kinds = {
  'stoneOven',
  'windmill',
  'feedMill',
  'dairy',
  'jamPot',
  'loom',
  'pastryTable',
};

/// `paintWorkAnim` ile aynı parametreler. Yeni görünümde bu türün hareketi
/// buradandır: true dönerse eski canlandırma ÇİZİLMEZ (o anda görünen bir
/// iş olmasa da).
bool paintWorks2(Canvas canvas, String kind,
    {required double x,
    required double y,
    required int level,
    required int dir,
    required bool working,
    required GardenTime t,
    required double time}) {
  if (!newLook.value || !_kinds.contains(kind)) return false;
  if (!working && kind != 'windmill') return true;
  if (!time.isFinite || !x.isFinite || !y.isFinite) return true;
  final box = look2Box(kind, dir);
  if (box == null) return false;
  final lv = level.clamp(1, 5);
  final flip = facingMirrored(dir);
  final ad = facingArtDir(kind, dir);
  canvas.save();
  canvas.translate(x - box.ax + (flip ? box.w : 0), y - box.ay);
  if (flip) canvas.scale(-1, 1);
  // Aynı türden iki yapı aynı kareyi göstermesin.
  final p = time + (x * .37 + y * .61).abs() % 7;
  final ph = t.phase;
  switch (kind) {
    case 'windmill':
      _sails(canvas, lv, ad, p, working, t);
    case 'stoneOven':
      _oven(canvas, lv, ad, p, ph);
    case 'jamPot':
      _jam(canvas, lv, ad, p, ph);
    case 'feedMill':
      _feed(canvas, lv, ad, p, ph);
    case 'dairy':
      _churnAnim(canvas, lv, ad, p, ph);
    case 'loom':
      if (ad == 1) {
        _heddle(canvas, lv, p, ph);
      } else {
        _shuttle(canvas, lv, p, ph);
      }
    case 'pastryTable':
      _whisk(canvas, lv, ad, p, ph);
  }
  canvas.restore();
  return true;
}

// ── Boyalar ──

final _paints = <int, Paint>{};

/// Tonun gün evresindeki boyası; [alpha] yalnız solan duman için.
Paint _p(Tone tone, GardenPhase ph, [int alpha = 255]) =>
    _paints[tone.index << 12 | ph.index << 8 | alpha] ??= Paint()
      ..color = Color(tone == Tone.glow0 || tone == Tone.glow1
              ? tone.argb
              : phaseColor(tone.argb, ph))
          .withAlpha(alpha)
      ..isAntiAlias = false;

void _r(Canvas c, num x, num y, num w, num h, Paint p) => c.drawRect(
    Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()), p);

int _step(double p, double fps, int n) => (p * fps).floor() % n;

/// Bacadan yükselen üç yumak: ağızdan bitişik çıkar, büyür, sağa kayar, solar.
void _smoke(Canvas c, int x, int y, double p, GardenPhase ph) {
  for (var i = 0; i < 3; i++) {
    final k = (p * .4 + i / 3) % 1;
    final sx = x + (sin(p * 1.2 + i * 2.1) * 1.5 * k + 3 * k).round();
    final sy = y - (k * 11).floor();
    final w = k < .3 ? 3 : (k < .65 ? 4 : 5);
    final a = k < .45 ? 232 : (k < .75 ? 170 : 96);
    final lit = _p(Tone.cream, ph, a), body = _p(Tone.stone4, ph, a);
    _r(c, sx - w ~/ 2, sy - 2, w, 2, body);
    _r(c, sx - w ~/ 2 + 1, sy - 3, w - 2, 1, lit);
    _r(c, sx - w ~/ 2, sy - 2, w - 2, 1, lit);
  }
}

/// Ocak alevi: ([x], [y]) taban satırının ortası, [half] yarım en.
void _flame(Canvas c, int x, int y, int half, double p, GardenPhase ph) {
  final f = _step(p, 9, 4);
  final outer = _p(Tone.roof3, ph == GardenPhase.day ? ph : GardenPhase.day);
  final mid = _p(Tone.glow0, ph), core = _p(Tone.glow1, ph);
  for (var i = -half; i <= half; i++) {
    final h = 1 + (half - i.abs()) + ((i * 3 + f * 5) % 4 == 0 ? 1 : 0);
    _r(c, x + i, y - h + 1, 1, h, i.abs() == half ? outer : mid);
  }
  _r(c, x - (f.isEven ? 0 : 1), y - 1, 2, 2, core);
}

// ── Taş fırın ──

void _oven(Canvas c, int lv, int dir, double p, GardenPhase ph) {
  if (dir == 0) {
    final (base, half, _) = kOvenMouth[lv - 1];
    _flame(c, 18, base - 1, half.floor() - 1, p, ph);
  } else if (dir == 1) {
    // Yandan: ağzın yarığından taşan alev dili.
    final (x, y) = kOvenSideMouth[lv - 1];
    final f = _step(p, 9, 4);
    final h = const [4, 5, 3, 5][f];
    _r(c, x, y - h, 2, h, _p(Tone.glow0, ph));
    _r(c, x, y - 2, 2, 2, _p(Tone.glow1, ph));
    if (f.isOdd) _r(c, x + 2, y - 2, 1, 1, _p(Tone.glow0, ph));
  }
  final (sx, sy) = kOvenSmoke[dir.clamp(0, 2)][lv - 1];
  _smoke(c, sx, sy, p, ph);
}

// ── Reçel ocağı ──

void _jam(Canvas c, int lv, int dir, double p, GardenPhase ph) {
  if (dir != 2) {
    final (fx, fy) = kJamFire[dir][lv - 1];
    if (dir == 1 && lv >= 3) {
      // Ağız yanda: yalnız dışarı vuran dil.
      final h = const [3, 4, 2, 4][_step(p, 9, 4)];
      _r(c, fx + 2, fy + 1 - h, 2, h, _p(Tone.glow0, ph));
      _r(c, fx + 2, fy - 1, 2, 2, _p(Tone.glow1, ph));
    } else {
      _flame(c, fx, fy, 3, p, ph);
    }
  }
  final (cx, y, half) = kJamTop[dir.clamp(0, 2)][lv - 1];
  final w = half - 2;
  final hi = _p(Tone.roof4, ph), mid = _p(Tone.roof3, ph);
  for (var i = 0; i < 3; i++) {
    final cyc = p * 1.5 + i * .37;
    final k = cyc % 1;
    // Her kabarcık patladıktan sonra başka yerde doğar.
    final bx = cx - w + (cyc.floor() * 5 + i * 4) % (2 * w);
    if (k < .35) {
      _r(c, bx, y - 1, 2, 1, hi);
    } else if (k < .75) {
      _r(c, bx, y - 3, 2, 2, mid);
      _r(c, bx, y - 3, 1, 1, hi);
    } else {
      _r(c, bx - 1, y - 3, 1, 1, mid);
      _r(c, bx + 2, y - 4, 1, 1, mid);
    }
  }
  for (var i = 0; i < 2; i++) {
    final k = (p * .5 + i * .5) % 1;
    final sx = cx - 3 + i * 5 + (sin(p * 2 + i * 3) * 1.4).round();
    final sy = y - 5 - (k * 8).floor();
    final a = k < .35 ? 200 : (k < .7 ? 140 : 80);
    _r(c, sx, sy, 1, 2, _p(Tone.cream, ph, a));
    _r(c, sx + 1, sy - 1, 1, 2, _p(Tone.cream, ph, a));
  }
}

// ── Yem değirmeni ──

void _feed(Canvas c, int lv, int dir, double p, GardenPhase ph) {
  final (gx, gy, half) = feedGrain(lv);
  final f = _step(p, 10, 4);
  final hi = _p(Tone.gold2, ph), mid = _p(Tone.gold1, ph);
  // Yığının tepesinde kayan iki tane.
  _r(c, gx - half + 5 + f, gy - 3, 2, 1, hi);
  _r(c, gx + half - 6 - f, gy - 2 + f % 2, 2, 1, _p(Tone.gold0, ph));
  // Çarkın dönen olukları.
  final wheel = kFeedWheel[lv - 1];
  final spoke = _p(Tone.stone0, ph), hub = _p(Tone.wood3, ph);
  if (dir == 0) {
    final (wx, wy, wr) = wheel;
    final r = wr - 2;
    // Durağan resmin oluklarını yüzle kapatır, sonra döndürerek çizer.
    final face = wr - 1.3;
    for (var dy = -face.floor(); dy <= face.floor(); dy++) {
      final h = sqrt(face * face - dy * dy).floor();
      final cut = (-dy).clamp(-h, h + 1);
      _r(c, wx - h, wy + dy, cut + h, 1, _p(Tone.stone3, ph));
      _r(c, wx + cut, wy + dy, h - cut + 1, 1, _p(Tone.stone2, ph));
    }
    final q = _step(p, 8, 4);
    final a = q * pi / 8;
    for (var k = 0; k < 4; k++) {
      final th = a + k * pi / 2;
      for (var d = 2; d <= r; d++) {
        _r(c, wx + (cos(th) * d).round(), wy + (sin(th) * d).round(), 1, 1,
            spoke);
      }
    }
    _r(c, wx - 1, wy - 1, 3, 3, hub);
  } else if (dir == 1) {
    final (wx, wy) = kFeedWheelSide[lv - 1];
    final r = wheel.$3;
    // Kenardan bakınca: yüzeyde aşağı kayan çentikler.
    for (var i = 0; i < 3; i++) {
      final dy = (i * (2 * r - 1) ~/ 3 + _step(p, 8, 8)) % (2 * r - 1) - r + 1;
      _r(c, wx + 2, wy + dy, 3, 1, spoke);
    }
  }
  final (sx, sy) = kFeedChute[dir.clamp(0, 2)][lv - 1];
  if (sx < 0) return;
  // Oluktan çuvala dökülen yem.
  for (var i = 0; i < 3; i++) {
    _r(c, sx - 1 + i, sy + 3 + (f + i * 2) % 3, 1, 2, i == 1 ? hi : mid);
  }
  for (var i = 0; i < 3; i++) {
    final k = (p * .7 + i / 3) % 1;
    final side = i.isEven ? 1 : -1;
    _r(c, sx + side * (3 + (k * 6).floor()), sy + 8 - (sin(k * pi) * 5).round(),
        i == 1 ? 2 : 1, 1, i == 0 ? hi : mid);
  }
}

// ── Mandıra: inip kalkan yayık tokmağı ──

void _churnAnim(Canvas c, int lv, int dir, double p, GardenPhase ph) {
  final (cx, y) = kChurn[dir.clamp(0, 2)][lv - 1];
  if (cx < 0) return;
  final k = (sin(p * 6) + 1) / 2;
  final up = (k * 3).round();
  // Sap tutamağı, durağan resimdekinin yerinden [up] kadar yukarı.
  final top = y - 4 - up;
  _r(c, cx - 1, top + 2, 1, y - top - 2, _p(Tone.wood3, ph));
  _r(c, cx, top + 2, 1, y - top - 2, _p(Tone.wood1, ph));
  _r(c, cx - 2, top, 4, 2, _p(Tone.wood2, ph));
  _r(c, cx - 2, top, 3, 1, _p(Tone.wood4, ph));
  if (k < .45) {
    final d = ((.45 - k) * 6).floor();
    final milk = _p(Tone.cream, ph);
    _r(c, cx - 4 - d ~/ 2, y - d, 1, 1, milk);
    _r(c, cx + 3 + d ~/ 2, y + 1 - d, 1, 1, milk);
    _r(c, cx - 2, y, 4, 1, milk);
  }
}

// ── Dokuma ──

const _yarns = [
  (Tone.bloom2, Tone.bloom1),
  (Tone.gold2, Tone.gold0),
  (Tone.water3, Tone.water2),
];

void _shuttle(Canvas c, int lv, double p, GardenPhase ph) {
  final (x0, x1, y) = kLoomShuttle[lv - 1];
  final cyc = p * .9;
  final pass = cyc.floor(), k = cyc - pass;
  final right = pass.isEven;
  final span = x1 - x0 - 5;
  final e = k * k * (3 - 2 * k);
  final sx = x0 + ((right ? e : 1 - e) * span).round();
  final (light, mid) = _yarns[(pass ~/ 2) % _yarns.length];
  // Arkasında bıraktığı ip.
  if (right) {
    _r(c, x0, y - 1, sx - x0, 1, _p(mid, ph));
  } else {
    _r(c, sx + 5, y - 1, x1 - sx - 5, 1, _p(mid, ph));
  }
  _r(c, sx, y - 2, 5, 1, _p(Tone.wood4, ph));
  _r(c, sx - 1, y - 1, 7, 1, _p(Tone.wood2, ph));
  _r(c, sx + 1, y - 1, 3, 1, _p(light, ph));
  _r(c, sx, y, 5, 1, _p(Tone.wood0, ph));
  // Tur bitince tarak ipi sıkıştırır.
  if (k > .85 || k < .08) {
    _r(c, x0 - 1, y + 1, x1 - x0 + 2, 1, _p(Tone.wood4, ph));
  }
}

/// Yandan: gücü çıtası çözgünün arasında iner kalkar.
void _heddle(Canvas c, int lv, double p, GardenPhase ph) {
  final (x, y) = kLoomHeddle[lv - 1];
  final up = const [0, 1, 2, 1][_step(p, 5, 4)];
  _r(c, x, y - 3 + up, 1, 10, _p(Tone.wood3, ph));
  _r(c, x + 1, y - 3 + up, 1, 10, _p(Tone.wood1, ph));
  _r(c, x - 1, y - 4 + up, 4, 1, _p(Tone.wood4, ph));
  final f = _step(p, 3, 4);
  final (_, mid) = _yarns[(p * .4).floor() % _yarns.length];
  _r(c, x + 3 + const [0, 1, 0, -1][f], y + 1 + const [-1, 0, 1, 0][f], 2, 2,
      _p(mid, ph));
}

// ── Pasta tezgâhı: kâsede dönen çırpıcı ──

void _whisk(Canvas c, int lv, int dir, double p, GardenPhase ph) {
  // Arkadan kâse görünmez.
  if (dir > 1) return;
  final (x, y) = kPastryBowl[dir][lv - 1];
  final f = _step(p, 10, 4);
  final bx = x + const [-2, 0, 2, 0][f];
  // Sap ve tel başlık.
  _r(c, bx, y - 8, 1, 4, _p(Tone.wood3, ph));
  _r(c, bx + 1, y - 8, 1, 4, _p(Tone.wood1, ph));
  _r(c, bx - 1, y - 4, 4, 1, _p(Tone.stone3, ph));
  _r(c, bx - 1, y - 3, 1, 3, _p(Tone.stone2, ph));
  _r(c, bx + 2, y - 3, 1, 3, _p(Tone.stone2, ph));
  _r(c, bx + (f.isEven ? 0 : 1), y - 3, 1, 3, _p(Tone.stone4, ph));
  // Krema yüzü ve sıçrayan damla.
  _r(c, x - 2 + (f ~/ 2), y, 5, 1, _p(Tone.cream, ph));
  final hop = (p * 1.7) % 1;
  if (hop < .6) {
    final side = (p * 1.7).floor().isEven ? 1 : -1;
    _r(c, x + side * (4 + (hop * 4).floor()),
        y - 1 - (sin(hop / .6 * pi) * 4).round(), 1, 1, _p(Tone.cream, ph));
  }
}

// ── Yel değirmeni kanatları ──

/// Çeyrek turdaki kare sayısı.
const kWorksSailFrames = 12;

final _sailCache = <int, Picture>{};
GardenPhase? _sailPhase;
GardenSeason? _sailSeason;

void _sails(Canvas c, int lv, int dir, double p, bool working, GardenTime t) {
  // Renk gün evresine, arkadaki örtme biçimi mevsime bağlı.
  if (_sailPhase != t.phase || _sailSeason != t.season) {
    for (final s in _sailCache.values) {
      s.dispose();
    }
    _sailCache.clear();
    _sailPhase = t.phase;
    _sailSeason = t.season;
  }
  // Boşta 20 saniyede, çalışırken 4 saniyede bir tur.
  final f = _step(p, working ? 12 : 2.4, kWorksSailFrames);
  c.drawPicture(
      _sailCache[dir * 1000 + lv * 100 + f] ??= _recordSail(lv, dir, f, t));
}

/// Yön [dir] için kanat karesi; arkadan bakınca kulenin örttüğü yer silinir
/// ve dönüş tersine görünür.
Art worksSail(int lv, int dir, int frame, GardenSeason s) {
  final (hx, _, _) = kMillHub[lv - 1];
  final art = sailArt(
      lv, dir == 2 ? kWorksSailFrames - frame : frame, kWorksSailFrames,
      cx: dir == 1 ? kMillSideX[lv - 1] : hx, squash: dir == 1 ? .34 : 1);
  if (dir == 2) {
    final tower = windmillPiece(2, lv, s).art;
    for (var y = 0; y < art.h; y++) {
      for (var x = 0; x < art.w; x++) {
        if (tower.at(x, y) != Tone.none) art.dot(x, y, Tone.none);
      }
    }
  }
  return art;
}

Picture _recordSail(int lv, int dir, int frame, GardenTime t) {
  final art = worksSail(lv, dir, frame, t.season);
  final rec = PictureRecorder();
  final c = Canvas(rec);
  for (var y = 0; y < art.h; y++) {
    for (var x = 0; x < art.w;) {
      final tone = art.at(x, y);
      var e = x + 1;
      while (e < art.w && art.at(e, y) == tone) {
        e++;
      }
      if (tone != Tone.none) _r(c, x, y, e - x, 1, _p(tone, t.phase));
      x = e;
    }
  }
  return rec.endRecording();
}
