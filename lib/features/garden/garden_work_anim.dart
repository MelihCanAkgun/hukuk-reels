// SÖZLEŞME: çalışan atölyelerin canlandırması (sprite'ın üstüne çizilir).
//
// Çağıran tuvali AYNALAMAZ: yön 3'te aynalamayı bu dosya kendisi yapar.
// Yel değirmeninin kanatları yalnız buradadır; eşya sahnede göründüğü her
// karede çağrılmalı ([working] false iken kanatlar yavaş döner). Azaltılmış
// harekette sabit bir [time] verilmesi yeter.
import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_facing.dart';
import 'garden_look.dart';
import 'garden_look_art_works.dart';
import 'garden_time.dart';

/// Bu tür çalışırken hareketli bir katman çiziyor mu (yel değirmeni kanatları
/// boşta da çizilir). Ateş çukurunun alevi garden_anim_art.dart'tadır.
bool hasWorkAnim(String kind) => switch (kind) {
      'stoneOven' ||
      'jamPot' ||
      'feedMill' ||
      'dairy' ||
      'loom' ||
      'pastryTable' ||
      'windmill' =>
        true,
      _ => false,
    };

/// ([x], [y]) ayak noktası (dünya). [working]: iş sürüyor; [time] saniye.
void paintWorkAnim(Canvas canvas, String kind,
    {required double x,
    required double y,
    required int level,
    required int dir,
    required bool working,
    required GardenTime t,
    required double time}) {
  if (!hasWorkAnim(kind) || (!working && kind != 'windmill')) return;
  if (!time.isFinite || !x.isFinite || !y.isFinite) return;
  final lv = level < 1 ? 1 : (level > kLookMaxLevel ? kLookMaxLevel : level);
  final box = lookBox(kind, dir);
  final flip = facingMirrored(dir);
  canvas.save();
  canvas.translate(x - box.ax + (flip ? box.w : 0), y - box.ay);
  if (flip) canvas.scale(-1, 1);
  // Aynı türden iki yapı aynı kareyi göstermesin.
  final p = time + (x * .37 + y * .61).abs() % 7;
  switch (kind) {
    case 'windmill':
      _sails(canvas, lv, p, working, t);
    case 'stoneOven':
      final s = _ovens[lv - 1];
      _fire(canvas, s.fx, s.fy, p, 2);
      _smoke(canvas, s.cx, s.cy, p, t);
    case 'jamPot':
      _jam(canvas, lv, p, t);
    case 'feedMill':
      _feed(canvas, lv, p);
    case 'dairy':
      _churn(canvas, lv, p);
    case 'loom':
      _shuttle(canvas, lv, p);
    case 'pastryTable':
      _bake(canvas, lv, p);
  }
  canvas.restore();
}

// ── Sabit boyalar: karede yeni nesne üretilmez ──

Paint _c(int argb) => Paint()
  ..color = Color(argb)
  ..isAntiAlias = false;

final _ink = _c(0xFF2E2018);
final _white = _c(0xFFFFFFFF);
final _fRed = _c(0xFFE0481E);
final _fOrg = _c(0xFFFF8A2A);
final _fYel = _c(0xFFFFD64A);
final _fCore = _c(0xFFFFFBE0);
final _jamHi = _c(0xFFFFB0BC);
final _jamMd = _c(0xFFF0506C);
final _strawHi = _c(0xFFFFEC94);
final _strawMd = _c(0xFFE4B84E);
final _strawDk = _c(0xFFB5822E);
final _woodHi = _c(0xFFE2B07E);
final _woodDk = _c(0xFF7A4A2E);
final _brass = _c(0xFFFFE68A);
final _hollow = _c(0xFF4A3226);
final _yarns = [_c(0xFFFF6E9C), _c(0xFFFFC533), _c(0xFF5F9CC9)];

/// Duman ve buhar: yükseldikçe solan üç ton (gündüz açık, gece mavimsi).
final _puffDay = [_c(0xD8FFFFFF), _c(0xA8F0ECE8), _c(0x60E4E0DC)];
final _puffDark = [_c(0xB0B8BED8), _c(0x80989EC0), _c(0x487C82A8)];

void _r(Canvas c, num x, num y, num w, num h, Paint p) => c.drawRect(
    Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()), p);

int _frame(double p, double fps, int n) => (p * fps).floor() % n;

// ── Taş fırın (garden_look_art_farm.dart ölçüleri): ocak ağzı ve baca ──

const _ovens = [
  (fx: 17, fy: 30, cx: 17, cy: 11),
  (fx: 15, fy: 29, cx: 15, cy: 8),
  (fx: 14, fy: 29, cx: 14, cy: 3),
  (fx: 13, fy: 29, cx: 13, cy: 1),
  (fx: 13, fy: 28, cx: 14, cy: 0),
];

/// Üç dilli alev: ([x], [y]) taban ortası, [half] yarım genişlik.
void _fire(Canvas c, int x, int y, double p, int half) {
  final f = _frame(p, 9, 4);
  _r(c, x - half, y, 2 * half + 1, 1, _fRed);
  for (var i = -half; i <= half; i++) {
    final h = 1 + (half - i.abs()) + ((i * 3 + f * 5) % 4 == 0 ? 1 : 0);
    _r(c, x + i, y - h, 1, h, i.abs() == half ? _fRed : _fOrg);
    if (i.abs() < half) _r(c, x + i, y - h + 1, 1, h - 1, _fYel);
  }
  _r(c, x + (f.isEven ? 0 : -1), y - 1, 1, 1, _fCore);
}

void _smoke(Canvas c, int x, int y, double p, GardenTime t) {
  final tone = t.dark ? _puffDark : _puffDay;
  for (var i = 0; i < 3; i++) {
    final k = (p * .45 + i / 3) % 1;
    final sx = x + (sin(p * 1.3 + i * 2.1) * 2 * k + 3 * k).round();
    final sy = y - 1 - (k * 13).floor();
    final w = k < .25 ? 2 : (k < .6 ? 3 : 4);
    final paint = tone[k < .4 ? 0 : (k < .72 ? 1 : 2)];
    _r(c, sx - w ~/ 2, sy, w, w - 1, paint);
    if (w > 2) _r(c, sx - w ~/ 2 + 1, sy - 1, w - 2, 1, paint);
  }
}

// ── Reçel ocağı: ateş, kaynayan reçel, buhar ──

void _jam(Canvas c, int lv, double p, GardenTime t) {
  final s = kJamPotSpots[lv - 1];
  _fire(c, s.fx, lv == 1 ? s.fy - 2 : s.fy, p, 3);
  final w = s.half - 2;
  for (var i = 0; i < 3; i++) {
    final cyc = p * 1.5 + i * .37;
    final k = cyc % 1;
    // Her kabarcık patladıktan sonra başka yerde doğar.
    final bx = s.cx - w + (cyc.floor() * 5 + i * 4) % (2 * w);
    if (k < .35) {
      _r(c, bx, s.y - 1, 2, 1, _jamHi);
    } else if (k < .75) {
      _r(c, bx, s.y - 3, 2, 2, _jamMd);
      _r(c, bx, s.y - 3, 1, 1, _jamHi);
    } else {
      _r(c, bx - 1, s.y - 3, 1, 1, _jamMd);
      _r(c, bx + 2, s.y - 4, 1, 1, _jamMd);
    }
  }
  final tone = t.dark ? _puffDark : _puffDay;
  for (var i = 0; i < 2; i++) {
    final k = (p * .55 + i * .5) % 1;
    _r(c, s.cx - 3 + i * 5 + (sin(p * 2 + i * 3) * 1.4).round(),
        s.y - 5 - (k * 8).floor(), 2, 2, tone[k < .35 ? 0 : (k < .7 ? 1 : 2)]);
  }
}

// ── Yem değirmeni: titreyen tane, dönen çark, dökülen yem, saman tozu ──

void _feed(Canvas c, int lv, double p) {
  final s = kFeedMillSpots[lv - 1];
  final f = _frame(p, 10, 4);
  for (var i = -s.half + 2; i < s.half - 1; i += 2) {
    if ((i + f).isEven == f < 2) {
      _r(c, s.hx + i, s.hy - 2 - (i + f) % 2, 1, 1,
          i % 3 == 0 ? _strawDk : _strawHi);
    }
  }
  // Çark kolları: artı ve çarpı sırayla.
  final r = s.wr - 1;
  _r(c, s.wx - r, s.wy - r, 2 * r + 1, 2 * r + 1, _hollow);
  if (f.isEven) {
    _r(c, s.wx - r, s.wy, 2 * r + 1, 1, _brass);
    _r(c, s.wx, s.wy - r, 1, 2 * r + 1, _brass);
  } else {
    for (var i = -r; i <= r; i++) {
      _r(c, s.wx + i, s.wy + i, 1, 1, _brass);
      _r(c, s.wx + i, s.wy - i, 1, 1, _brass);
    }
  }
  // Oluktan çuvala dökülen yem.
  for (var i = 0; i < 3; i++) {
    _r(c, s.sx - 1 + i, s.sy + (f + i * 2) % 3, 1, 2,
        i == 1 ? _strawHi : _strawMd);
  }
  // Havada uçuşan saman.
  for (var i = 0; i < 3; i++) {
    final k = (p * .7 + i / 3) % 1;
    final side = i.isEven ? 1 : -1;
    _r(
        c,
        s.sx + side * (4 + (k * 7).floor()),
        s.sy + 4 - (sin(k * pi) * 6).round(),
        i == 1 ? 2 : 1,
        1,
        i == 0 ? _strawHi : _strawMd);
  }
}

// ── Mandıra: inip kalkan yayık tokmağı ve süt damlaları ──

void _churn(Canvas c, int lv, double p) {
  final s = kDairySpots[lv - 1];
  final k = (sin(p * 6) + 1) / 2;
  final up = (k * 4).round();
  // Durağan sapın üstünü kapatan, boyu değişen sap (en az eski boyda).
  final top = s.y - 6 - up;
  _r(c, s.cx - 3, top - 1, 6, 3, _ink);
  _r(c, s.cx - 2, top + 2, 4, s.y - top - 2, _ink);
  _r(c, s.cx - 2, top, 4, 1, _woodHi);
  _r(c, s.cx - 1, top + 1, 1, s.y - top - 1, _woodHi);
  _r(c, s.cx, top + 1, 1, s.y - top - 1, _woodDk);
  if (k < .45) {
    final d = ((.45 - k) * 6).floor();
    _r(c, s.cx - 4 - d ~/ 2, s.y - 2 - d, 1, 1, _white);
    _r(c, s.cx + 3 + d ~/ 2, s.y - 1 - d, 1, 1, _white);
    _r(c, s.cx - 3, s.y - 1, 6, 1, _white);
  }
}

// ── Tezgâh: gidip gelen mekik, arkasında ipi, inen tarak ──

void _shuttle(Canvas c, int lv, double p) {
  final s = kLoomSpots[lv - 1];
  final cyc = p * .9;
  final pass = cyc.floor(), k = cyc - pass;
  final right = pass.isEven;
  final span = s.x1 - s.x0 - 4;
  final e = k * k * (3 - 2 * k);
  final sx = s.x0 + ((right ? e : 1 - e) * span).round();
  final yarn = _yarns[(pass ~/ 2) % _yarns.length];
  if (right) {
    _r(c, s.x0, s.y, sx - s.x0, 1, yarn);
  } else {
    _r(c, sx + 5, s.y, s.x1 - sx - 4, 1, yarn);
  }
  _r(c, sx - 1, s.y - 1, 7, 3, _ink);
  _r(c, sx, s.y - 1, 5, 2, _woodHi);
  _r(c, sx, s.y + 1, 5, 1, _woodDk);
  _r(c, sx + 1, s.y, 3, 1, yarn);
  // Tur bitince tarak ipi sıkıştırır.
  final beat = k > .85 || k < .08 ? 1 : 0;
  _r(c, s.x0 - 1, s.y - 4 + beat, s.x1 - s.x0 + 3, 1, _woodHi);
  _r(c, s.x0 - 1, s.y - 3 + beat, s.x1 - s.x0 + 3, 1, _woodDk);
}

// ── Pasta tezgâhı: dönen çırpıcı, kat kat kurulan pasta, krema torbası ──

final _creamMd = _c(0xFFFFFCF2);
final _creamDk = _c(0xFFE2D4C4);
final _spongeHi = _c(0xFFFFDC92);
final _spongeDk = _c(0xFFCF8E42);
final _pink = _c(0xFFFF8FB4);
final _pinkDk = _c(0xFFD64478);
final _cherry = _c(0xFFE0243E);
final _steel = _c(0xFFD6E0EA);

/// Pastanın katları alttan yukarı: (yarım genişlik, boy, açık, koyu).
final _tiers = [
  (4, 3, _spongeHi, _spongeDk),
  (4, 1, _creamMd, _creamDk),
  (3, 3, _pink, _pinkDk),
  (3, 1, _creamMd, _creamDk),
  (2, 2, _spongeHi, _spongeDk),
];

void _bake(Canvas c, int lv, double p) {
  final s = kPastrySpots[lv - 1];
  // Çırpıcı kabın içinde döner; krema sıçrar.
  final f = _frame(p, 10, 4);
  final dx = const [-2, 0, 2, 0][f];
  if (lv < 3) {
    _r(c, s.bx + dx - 1, s.by - 9, 3, 6, _ink);
    _r(c, s.bx + dx, s.by - 9, 1, 5, _woodHi);
    _r(c, s.bx + dx - 2, s.by - 4, 5, 4, _ink);
    _r(c, s.bx + dx - 1, s.by - 4, 3, 4, _steel);
    _r(c, s.bx + dx, s.by - 3, 1, 3, _ink);
  } else {
    final w = f.isEven ? 2 : 1;
    _r(c, s.bx - w - 1, s.by - 5, 2 * w + 3, 5, _ink);
    _r(c, s.bx - w, s.by - 5, 2 * w + 1, 5, _steel);
    _r(c, s.bx - w + (f ~/ 2), s.by - 4, 1, 4, _ink);
  }
  _r(c, s.bx - 4, s.by, 9, 1, _creamMd);
  _r(c, s.bx + (f - 2) * 2, s.by - 1, 2, 1, _creamMd);
  final hop = (p * 1.7) % 1;
  if (hop < .6) {
    final side = (p * 1.7).floor().isEven ? 1 : -1;
    _r(c, s.bx + side * (4 + (hop * 5).floor()),
        s.by - 1 - (sin(hop / .6 * pi) * 4).round(), 1, 1, _white);
  }

  // Pasta: ilk kat hep durur, üstüne kat kat eklenir, sonra kiraz ve parıltı.
  final cyc = 1 + (p * .9) % 7, done = cyc.floor();
  var y = s.cy, top = 4;
  for (var i = 0; i < _tiers.length && i < done; i++) {
    final (half, h, hi, dk) = _tiers[i];
    // Yeni konan kat bir piksel yukarıdan oturur.
    final drop = i > 0 && i == done - 1 && cyc - done < .18 ? 1 : 0;
    y -= h;
    top = half;
    _r(c, s.cx - half - 1, y - drop, 2 * half + 3, h, _ink);
    _r(c, s.cx - half, y - drop, 2 * half + 1, h, hi);
    _r(c, s.cx + half - 1, y - drop, 2, h, dk);
    if (i.isOdd) {
      for (var x = -half; x <= half; x += 3) {
        _r(c, s.cx + x, y + 1, 1, 1, hi);
      }
    }
  }
  _r(c, s.cx - top, y - 1, 2 * top + 1, 1, _ink);
  if (done > _tiers.length) {
    _r(c, s.cx - 1, y - 3, 3, 3, _ink);
    _r(c, s.cx - 1, y - 2, 2, 2, _cherry);
    _r(c, s.cx - 1, y - 2, 1, 1, _white);
    final k = _frame(p, 6, 3);
    _r(c, s.cx + const [-6, 6, -4][k], y - const [1, 3, 5][k], 1, 1, _brass);
    _r(c, s.cx + const [5, -5, 4][k], y + const [3, 1, 5][k], 1, 1, _white);
  } else {
    // Krema torbası katın üstünde gidip gelir.
    final sx = s.cx + (sin(p * 5) * (top - 1)).round();
    _r(c, sx - 2, y - 8, 5, 4, _ink);
    _r(c, sx - 1, y - 7, 3, 3, _creamMd);
    _r(c, sx - 1, y - 7, 3, 1, _pink);
    _r(c, sx - 1, y - 4, 3, 1, _ink);
    _r(c, sx, y - 4, 1, 2, _steel);
    _r(c, sx, y - 2, 1, 1, _creamMd);
  }
}

// ── Yel değirmeni kanatları: önceden pişmiş kareler ──

class _Sail {
  _Sail(PixelCanvas px)
      : size = px.width,
        picture = _record(px) {
    px.toImage().then((i) {
      if (_dead) {
        i.dispose();
      } else {
        image = i;
      }
    });
  }

  final int size;

  /// Resim çözülene kadarki yedek (yalnız ilk birkaç kare).
  final Picture picture;
  Image? image;
  bool _dead = false;

  void dispose() {
    _dead = true;
    picture.dispose();
    image?.dispose();
  }

  static Picture _record(PixelCanvas px) {
    final rec = PictureRecorder();
    final c = Canvas(rec);
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0; y < px.height; y++) {
      for (var x = 0; x < px.width;) {
        final col = px.pixel(x, y);
        var e = x + 1;
        while (e < px.width && px.pixel(e, y) == col) {
          e++;
        }
        if (col.a > 0) _r(c, x, y, e - x, 1, paint..color = col);
        x = e;
      }
    }
    return rec.endRecording();
  }
}

final Map<int, _Sail> _sailCache = {};
GardenPhase? _sailPhase;
final _imgPaint = Paint()
  ..isAntiAlias = false
  ..filterQuality = FilterQuality.none;

void _sails(Canvas c, int lv, double p, bool working, GardenTime t) {
  // Renk yalnız gün evresine bağlı: evre değişince kareler yeniden pişer.
  if (_sailPhase != t.phase) {
    for (final s in _sailCache.values) {
      s.dispose();
    }
    _sailCache.clear();
    _sailPhase = t.phase;
  }
  // Boşta 20 saniyede, çalışırken yaklaşık 4 saniyede bir tur.
  final f = _frame(p, working ? 12 : 2.4, kSailFrames);
  final s = _sailCache[lv * 100 + f] ??= _Sail(paintWindmillSails(lv, f, t));
  final hub = kWindmillHubs[lv - 1];
  final dx = (hub.x - s.size ~/ 2).toDouble();
  final dy = (hub.y - s.size ~/ 2).toDouble();
  final img = s.image;
  if (img != null) {
    c.drawImage(img, Offset(dx, dy), _imgPaint);
  } else {
    c.save();
    c.translate(dx, dy);
    c.drawPicture(s.picture);
    c.restore();
  }
}
