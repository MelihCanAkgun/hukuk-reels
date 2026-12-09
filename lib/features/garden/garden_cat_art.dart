import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Color, Rect;

import '../../core/utils/pixel_canvas.dart';

/// Bahçe kedisinin kareleri: turuncu tekir, beyaz patili ve göğüslü.
///
/// Pozlar elle piksel piksel değil, gövde parçalarından (elips, boru,
/// üçgen) kurulur: yürüyüşte patiler bir yörüngede döner, bu yüzden 8 kare
/// akıcı olur ve yere basan pati kaymaz. Renklendirme kendiliğinden:
/// dış hat, üstten ışık, alt gölge, sırtta tekir çizgileri, uzak bacaklar
/// koyu, öndeki parçanın arkasında ince kıvrım çizgisi.

enum CatPose {
  walk0,
  walk1,
  walk2,
  walk3,
  walk4,
  walk5,
  walk6,
  walk7,
  sit,
  sitBlink,
  sitTail,
  sitLook,
  sitLookBlink,
  groom0,
  groom1,
  meow,
  sleep0,
  sleep1,
  stretch0,
  stretch1,
  up0,
  up1,
  up2,
  up3,
  up4,
  up5,
  up6,
  up7,
  down0,
  down1,
  down2,
  down3,
  down4,
  down5,
  down6,
  down7,
  sitBack,
  sitBackTail,
  loaf,
  loafBlink,
  roll0,
  roll1,
}

/// Kare boyu; ayakların ortası ([kCatFootX], [kCatH] - 1).
const int kCatW = 28, kCatH = 24, kCatFootX = 14, kCatWalkFrames = 8;

/// Bir yürüyüş karesinde alınan yol (birim). Pati, yerdeyken gövdeye göre
/// tam bu kadar geri gider: kedi yürürken ayakları kaymaz.
const double kCatStride = 1.1;

// Parça etiketleri.
const _farLeg = 1, _tail = 2, _torso = 3, _leg = 4, _head = 5, _farEar = 6;
const _white = 7, _farWhite = 8, _pink = 9;

const _ol = Color(0xFF4A2716);
const _fur = Color(0xFFF4A64A), _furHi = Color(0xFFFFCB85);
const _furLo = Color(0xFFD9822E), _stripe = Color(0xFFCB6C24);
const _farFur = Color(0xFFD27F33), _farLo = Color(0xFFB4652A);
const _wht = Color(0xFFFFF7EC), _whtLo = Color(0xFFE6D2BC);
const _farWht = Color(0xFFDCC5AE), _pinkC = Color(0xFFFF9FB2);
const _eye = Color(0xFF2A1A10), _spark = Color(0xFFFFFFFF);
const _lid = Color(0xFF6B3A1E), _nose = Color(0xFFFF7896);
const _mouthIn = Color(0xFF8A2D3B), _mouthLine = Color(0xFFB98468);
const _blush = Color(0xFFFFAE9A), _whisker = Color(0xFFFFF4E4);

enum _Eyes { open, closed, happy, half }

enum _FaceKind { side, front, back, roll }

class _Face {
  const _Face(
    this.cx,
    this.cy, {
    this.eyes = _Eyes.open,
    this.front = false,
    this.mouth = 0,
    this.kind,
    this.topLeft = false,
    this.stripeY = 0,
  });
  final double cx, cy;
  final _Eyes eyes;
  final bool front;
  final _FaceKind? kind;

  /// Yeni önden/arkadan pozlarda sol-üst ışık ve sırt gölgesi.
  final bool topLeft;

  /// Arkadan pozlarda sırt tekir şeritlerinin gövdeye bağlı y tabanı.
  final double stripeY;

  /// 0 kapalı, 1 açık (miyav), 2 dil (yalanma, esneme).
  final int mouth;

  _FaceKind get view => kind ?? (front ? _FaceKind.front : _FaceKind.side);
}

/// Parça ızgarası. Çizim koordinatında zemin y = 21'dir; ızgarada 2 satır
/// aşağı kayar (kulak uçlarına yer).
class _Raster {
  static const _oy = 2.0;
  final tag = Uint8List(kCatW * kCatH);
  final z = Uint16List(kCatW * kCatH);
  int _z = 0;

  int at(int x, int y) =>
      x < 0 || y < 0 || x >= kCatW || y >= kCatH ? 0 : tag[y * kCatW + x];

  int zAt(int x, int y) =>
      x < 0 || y < 0 || x >= kCatW || y >= kCatH ? 0 : z[y * kCatW + x];

  void _fill(int t, bool Function(double x, double y) inside) {
    _z++;
    for (var y = 0; y < kCatH; y++) {
      final py = y + .5 - _oy;
      for (var x = 0; x < kCatW; x++) {
        if (inside(x + .5, py)) {
          tag[y * kCatW + x] = t;
          z[y * kCatW + x] = _z;
        }
      }
    }
  }

  void ellipse(int t, double cx, double cy, double rx, double ry) =>
      _fill(t, (x, y) {
        final dx = (x - cx) / rx, dy = (y - cy) / ry;
        return dx * dx + dy * dy <= 1;
      });

  /// Kalınlığı boyunca değişen boru (bacak, kuyruk, gövde): [pts] x, y,
  /// yarıçap üçlüleri.
  void tube(int t, List<double> pts) => _fill(t, (x, y) {
        for (var i = 0; i + 5 < pts.length; i += 3) {
          final ax = pts[i], ay = pts[i + 1], ar = pts[i + 2];
          final vx = pts[i + 3] - ax, vy = pts[i + 4] - ay;
          final len2 = vx * vx + vy * vy;
          final k = len2 == 0
              ? 0.0
              : (((x - ax) * vx + (y - ay) * vy) / len2).clamp(0.0, 1.0);
          final qx = ax + vx * k - x, qy = ay + vy * k - y;
          final r = ar + (pts[i + 5] - ar) * k;
          if (qx * qx + qy * qy <= r * r) return true;
        }
        return false;
      });

  void tri(int t, double ax, double ay, double bx, double by, double cx,
          double cy) =>
      _fill(t, (x, y) {
        double s(double x1, double y1, double x2, double y2) =>
            (x - x2) * (y1 - y2) - (x1 - x2) * (y - y2);
        final d1 = s(ax, ay, bx, by), d2 = s(bx, by, cx, cy);
        final d3 = s(cx, cy, ax, ay);
        final neg = d1 < 0 || d2 < 0 || d3 < 0;
        final pos = d1 > 0 || d2 > 0 || d3 > 0;
        return !(neg && pos);
      });

  /// Baş: 3/4 sağa dönük ya da ([front]) izleyiciye bakan.
  void head(double cx, double cy, {bool front = false}) {
    if (front) {
      tri(_head, cx - 4.3, cy - 1.6, cx - 3.6, cy - 6.8, cx - .7, cy - 3.6);
      tri(_head, cx + 4.3, cy - 1.6, cx + 3.6, cy - 6.8, cx + .7, cy - 3.6);
      ellipse(_head, cx, cy, 4.3, 3.6);
      ellipse(_head, cx, cy + 1.2, 4.7, 2.5);
      tri(_pink, cx - 3.5, cy - 3.0, cx - 3.3, cy - 5.6, cx - 1.7, cy - 3.6);
      tri(_pink, cx + 3.5, cy - 3.0, cx + 3.3, cy - 5.6, cx + 1.7, cy - 3.6);
      ellipse(_white, cx, cy + 2.0, 2.2, 1.25);
      return;
    }
    tri(_farEar, cx - 3.5, cy - 2.0, cx - 2.8, cy - 6.7, cx - .5, cy - 3.4);
    ellipse(_head, cx, cy, 4.2, 3.7);
    ellipse(_head, cx + .2, cy + 1.2, 4.5, 2.6);
    tri(_head, cx + .1, cy - 3.6, cx + 2.1, cy - 7.1, cx + 3.5, cy - 2.6);
    tri(_pink, cx + .9, cy - 3.5, cx + 2.0, cy - 5.9, cx + 2.8, cy - 3.2);
    ellipse(_white, cx + 2.4, cy + 1.8, 2.0, 1.25);
  }

  /// Arkadan baş: pembe kulak içi ve yüz yok, iki kulak arkadan görünür.
  void headBack(double cx, double cy) {
    tri(_head, cx - 4.3, cy - 1.6, cx - 3.6, cy - 6.8, cx - .7, cy - 3.6);
    tri(_head, cx + 4.3, cy - 1.6, cx + 3.6, cy - 6.8, cx + .7, cy - 3.6);
    ellipse(_head, cx, cy, 4.3, 3.6);
    ellipse(_head, cx, cy + 1.2, 4.6, 2.4);
  }
}

int _group(int t) => switch (t) {
      _torso || _leg => 1,
      _tail => 2,
      _head => 3,
      _ => 0,
    };

bool _striped(_Raster g, int x, int y, int t) {
  if (t == _tail) return (x + y) % 3 == 0;
  if (t != _torso) return false;
  var d = 0;
  while (d < 4 && _group(g.at(x, y - d - 1)) == 1) {
    d++;
  }
  return d >= 1 && d <= 2 && x % 4 == 1;
}

/// Bir kedi karesi; [tint] gün evresi gölgelemesi.
PixelCanvas paintCat(CatPose pose, Color Function(Color) tint) {
  final g = _Raster();
  final face = switch (pose) {
    CatPose.walk0 ||
    CatPose.walk1 ||
    CatPose.walk2 ||
    CatPose.walk3 ||
    CatPose.walk4 ||
    CatPose.walk5 ||
    CatPose.walk6 ||
    CatPose.walk7 =>
      _walk(g, pose.index - CatPose.walk0.index),
    CatPose.sleep0 || CatPose.sleep1 => _sleep(g, pose == CatPose.sleep1),
    CatPose.stretch0 ||
    CatPose.stretch1 =>
      _stretch(g, pose == CatPose.stretch1),
    CatPose.up0 ||
    CatPose.up1 ||
    CatPose.up2 ||
    CatPose.up3 ||
    CatPose.up4 ||
    CatPose.up5 ||
    CatPose.up6 ||
    CatPose.up7 =>
      _walkUp(g, pose.index - CatPose.up0.index),
    CatPose.down0 ||
    CatPose.down1 ||
    CatPose.down2 ||
    CatPose.down3 ||
    CatPose.down4 ||
    CatPose.down5 ||
    CatPose.down6 ||
    CatPose.down7 =>
      _walkDown(g, pose.index - CatPose.down0.index),
    CatPose.sitBack ||
    CatPose.sitBackTail =>
      _sitBack(g, pose == CatPose.sitBackTail),
    CatPose.loaf || CatPose.loafBlink => _loaf(g, pose == CatPose.loafBlink),
    CatPose.roll0 || CatPose.roll1 => _roll(g, pose == CatPose.roll1),
    _ => _sit(g, pose),
  };
  final c = PixelCanvas(kCatW, kCatH);
  void put(int x, int y, Color col) {
    if (x < 0 || y < 0 || x >= kCatW || y >= kCatH) return;
    c.fillRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), tint(col));
  }

  for (var y = 0; y < kCatH; y++) {
    for (var x = 0; x < kCatW; x++) {
      final t = g.at(x, y);
      if (t == 0) {
        if (g.at(x - 1, y) != 0 ||
            g.at(x + 1, y) != 0 ||
            g.at(x, y - 1) != 0 ||
            g.at(x, y + 1) != 0) {
          put(x, y, _ol);
        }
        continue;
      }
      final up = g.at(x, y - 1), dn = g.at(x, y + 1);
      final Color col;
      switch (t) {
        case _white:
          col = dn == 0 ? _whtLo : _wht;
        case _farWhite:
          col = _farWht;
        case _pink:
          col = _pinkC;
        case _farLeg || _farEar:
          col = dn == 0 || up == 0 ? _farLo : _farFur;
        default:
          final grp = _group(t), ug = _group(up), dg = _group(dn);
          if (up == 0 ||
              (ug != 0 && ug != grp && g.zAt(x, y - 1) < g.zAt(x, y))) {
            col = _furHi;
          } else if (dn == 0 || (dg != 0 && dg != grp)) {
            col = _furLo;
          } else if (_striped(g, x, y, t)) {
            col = _stripe;
          } else {
            col = _fur;
          }
      }
      put(x, y, col);
    }
  }
  if (face.topLeft) {
    _shadeTopLeft(g, face, put);
  }
  _paintFace(g, face, put);
  return c;
}

/// Önden/arkadan pozlarda sol-üst ışığı, kuyruk ayrımını ve sırt çizgilerini
/// işler (mevcut yan pozlara dokunmaz).
void _shadeTopLeft(_Raster g, _Face f, void Function(int, int, Color) put) {
  for (var y = 0; y < kCatH; y++) {
    for (var x = 0; x < kCatW; x++) {
      final t = g.at(x, y);
      if (t == 0) continue;
      final lt = g.at(x - 1, y), rt = g.at(x + 1, y);
      final up = g.at(x, y - 1), dn = g.at(x, y + 1);
      final grp = _group(t);
      if (t == _white) {
        if (rt == 0 && dn != 0) put(x, y, _whtLo);
        continue;
      }
      if (grp == 0) continue;
      final zc = g.zAt(x, y);
      // Öndeki kuyruk gövde üstünden geçerken sıcak koyu kıvrım gölgesi bırakır.
      if (t != _tail &&
          ((lt == _tail && g.zAt(x - 1, y) > zc) ||
              (up == _tail && g.zAt(x, y - 1) > zc))) {
        put(x, y, _farLo);
        continue;
      }
      if (t != _tail &&
          ((rt == _tail && g.zAt(x + 1, y) > zc) ||
              (dn == _tail && g.zAt(x, y + 1) > zc))) {
        put(x, y, _furLo);
        continue;
      }
      if (t == _tail && rt != _tail && rt != 0 && g.zAt(x + 1, y) < zc) {
        put(x, y, _furLo);
        continue;
      }
      if (t == _tail &&
          lt != _tail &&
          lt != 0 &&
          g.zAt(x - 1, y) < zc &&
          dn != 0) {
        put(x, y, _furHi);
        continue;
      }
      // Sağ kenar gölgesi, sol-üst köşe aydınlığı.
      if (rt == 0 && up != 0 && dn != 0) {
        put(x, y, _furLo);
      } else if (lt == 0 &&
          up != 0 &&
          dn != 0 &&
          g.at(x - 1, y - 1) == 0 &&
          t != _tail) {
        put(x, y, _furHi);
      }
    }
  }
  // Arkadan pozlarda organik, sade sırt tekir şeritleri.
  if (f.view == _FaceKind.back && f.stripeY > 0) {
    final sy = (f.stripeY + _Raster._oy).floor();
    final cx = f.cx.floor();
    void band(int y, List<int> dxs) {
      for (final dx in dxs) {
        final x = cx + dx;
        if (g.at(x, y) == _torso &&
            g.at(x, y - 1) == _torso &&
            g.at(x, y + 1) == _torso &&
            g.at(x - 1, y) != _tail &&
            g.at(x + 1, y) != _tail) {
          put(x, y, _stripe);
        }
      }
    }

    band(sy, const [-2, 2]);
    band(sy + 2, const [-3, -2, 2, 3]);
    band(sy + 5, const [-4, -3, 3, 4]);
  }
  // Ekmek pozunda omuz yanlarına hafif tekir çizgileri.
  if (f.view == _FaceKind.front && f.stripeY > 0) {
    final sy = (f.stripeY + _Raster._oy).floor();
    final cx = f.cx.floor();
    for (final (dx, dy) in const [
      (-5, 0),
      (-4, 0),
      (-4, 2),
      (4, 0),
      (5, 0),
      (4, 2),
    ]) {
      final x = cx + dx, y = sy + dy;
      if (g.at(x, y) == _torso &&
          g.at(x, y - 1) == _torso &&
          g.at(x, y + 1) == _torso) {
        put(x, y, _stripe);
      }
    }
  }
  // Sırtüstü pozda alt turuncu sırt kıvrımına ince tekir çizgileri.
  if (f.view == _FaceKind.roll) {
    for (final (x, y) in const [(9, 21), (12, 21), (15, 21)]) {
      if (g.at(x, y) == _torso && g.at(x, y + 1) == _torso) {
        put(x, y, _stripe);
      }
    }
  }
}

void _paintFace(_Raster g, _Face f, void Function(int, int, Color) put) {
  final hx = f.cx.floor(), hy = (f.cy + _Raster._oy).floor();
  void fur(int x, int y, Color col) {
    if (g.at(x, y) == _head) put(x, y, col);
  }

  if (f.view == _FaceKind.back) {
    // Baş arkasında tekir şeritleri ve yandan hafifçe seçilen bıyık uçları.
    fur(hx, hy - 3, _stripe);
    fur(hx - 1, hy - 2, _stripe);
    fur(hx + 1, hy - 2, _stripe);
    fur(hx - 2, hy - 1, _stripe);
    fur(hx + 2, hy - 1, _stripe);
    put(hx - 6, hy + 1, _whisker);
    put(hx + 6, hy + 1, _whisker);
    return;
  }

  if (f.view == _FaceKind.roll) {
    // Sırtüstü yuvarlanırken oyuncakçı, canlı yüz.
    for (final ex in [hx - 3, hx + 1]) {
      put(ex, hy - 1, _eye);
      put(ex + 1, hy - 1, _spark);
      put(ex, hy, _eye);
      put(ex + 1, hy, _eye);
    }
    put(hx, hy + 1, _nose);
    put(hx - 1, hy + 2, _mouthLine);
    put(hx + 1, hy + 2, _mouthLine);
    fur(hx - 4, hy + 1, _blush);
    fur(hx + 3, hy + 1, _blush);
    fur(hx, hy - 3, _stripe);
    fur(hx - 1, hy - 2, _stripe);
    fur(hx + 1, hy - 2, _stripe);
    put(hx + 5, hy + 1, _whisker);
    return;
  }

  if (f.view == _FaceKind.front) {
    for (final ex in [hx - 3, hx + 2]) {
      switch (f.eyes) {
        case _Eyes.open:
          put(ex, hy - 1, _eye);
          put(ex + 1, hy - 1, _spark);
          put(ex, hy, _eye);
          put(ex + 1, hy, _eye);
        case _Eyes.closed:
          put(ex, hy, _lid);
          put(ex + 1, hy, _lid);
        case _Eyes.half:
          // Yarı kapalı huzurlu göz kapağı.
          put(ex, hy - 1, _furLo);
          put(ex + 1, hy - 1, _furLo);
          put(ex, hy, _eye);
          put(ex + 1, hy, _eye);
        case _Eyes.happy:
          put(ex, hy, _lid);
          put(ex + 1, hy - 1, _lid);
          put(ex + 2, hy, _lid);
      }
    }
    put(hx, hy + 1, _nose);
    if (f.mouth == 0) {
      put(hx - 1, hy + 2, _mouthLine);
      put(hx + 1, hy + 2, _mouthLine);
    } else {
      put(hx, hy + 2, _mouthIn);
      if (f.mouth == 2) put(hx, hy + 3, _nose);
    }
    fur(hx - 4, hy + 1, _blush);
    fur(hx + 4, hy + 1, _blush);
    fur(hx, hy - 3, _stripe);
    fur(hx - 1, hy - 2, _stripe);
    fur(hx + 1, hy - 2, _stripe);
    put(hx - 6, hy + 1, _whisker);
    put(hx + 6, hy + 1, _whisker);
    return;
  }
  // İki göz de 2×2 ve aynı boyda (3/4 bakışta bile): biri büyük biri küçük
  // görünmesin.
  for (final ex in [hx - 2, hx + 1]) {
    switch (f.eyes) {
      case _Eyes.open:
        put(ex, hy - 1, _eye);
        put(ex + 1, hy - 1, _spark);
        put(ex, hy, _eye);
        put(ex + 1, hy, _eye);
      case _Eyes.closed:
        put(ex, hy, _lid);
        put(ex + 1, hy, _lid);
      case _Eyes.half:
        put(ex, hy - 1, _lid);
        put(ex + 1, hy - 1, _lid);
        put(ex, hy, _eye);
        put(ex + 1, hy, _eye);
      case _Eyes.happy:
        put(ex - 1, hy, _lid);
        put(ex, hy - 1, _lid);
        put(ex + 1, hy - 1, _lid);
        put(ex + 2, hy, _lid);
    }
  }
  put(hx + 3, hy + 1, _nose);
  switch (f.mouth) {
    case 0:
      put(hx + 3, hy + 2, _mouthLine);
    case 1:
      put(hx + 2, hy + 2, _mouthIn);
      put(hx + 3, hy + 2, _mouthIn);
      put(hx + 3, hy + 3, _mouthIn);
    default:
      put(hx + 2, hy + 2, _mouthIn);
      put(hx + 3, hy + 2, _mouthIn);
      put(hx + 3, hy + 3, _nose);
  }
  fur(hx - 3, hy + 1, _blush);
  fur(hx - 1, hy - 3, _stripe);
  fur(hx, hy - 3, _stripe);
  fur(hx, hy - 2, _stripe);
  fur(hx + 1, hy - 3, _stripe);
  put(hx + 5, hy + 1, _whisker);
  put(hx + 6, hy + 1, _whisker);
}

_Face _walk(_Raster g, int k) {
  final ph = 2 * pi * k / kCatWalkFrames;
  // Gövde iki pati yan yana geçerken yükselir, adım açıkken alçalır.
  final by = .55 * (1 - cos(2 * ph)) / 2;
  const a = 2.2;
  (double, double) paw(double base, double phase) {
    final th = ph + phase;
    return (base + a * sin(th), 20.6 - 1.5 * max(0.0, cos(th)));
  }

  void leg(int t, int pawT, double hx, double hy, (double, double) p) {
    g.tube(t, [
      hx, hy, 1.6, //
      (hx + p.$1) / 2, (hy + p.$2) / 2, 1.3,
      p.$1, p.$2, 1.15,
    ]);
    g.ellipse(pawT, p.$1 + .35, p.$2 + .15, 1.45, .85);
  }

  final backNear = paw(7.9, 0), backFar = paw(6.9, pi);
  final frontNear = paw(17.7, pi), frontFar = paw(16.7, 0);
  leg(_farLeg, _farWhite, 7.2, 14 + by, backFar);
  leg(_farLeg, _farWhite, 16.6, 14.2 + by, frontFar);
  final sw = .9 * sin(ph);
  g.tube(_tail, [
    5.8, 11.4 + by, 1.35, //
    3.6, 9.8 + by, 1.25,
    2.5 + sw * .5, 6.8, 1.2,
    3.0 + sw, 3.8, 1.1,
    4.7 + sw, 2.5, 1.0,
  ]);
  g.ellipse(_torso, 7.6, 12.6 + by, 3.7, 3.8);
  g.ellipse(_torso, 12.6, 12.3 + by, 6.6, 3.4);
  g.ellipse(_torso, 17.3, 12.8 + by, 3.3, 3.5);
  g.ellipse(_white, 12.8, 15.2 + by, 4.2, 1.0);
  leg(_leg, _white, 8.3, 14.2 + by, backNear);
  leg(_leg, _white, 17.7, 14.4 + by, frontNear);
  g.ellipse(_white, 19.4, 13.5 + by, 1.5, 1.9);
  final hy = 8.4 + by * .6;
  g.head(21.6, hy);
  return _Face(21.6, hy);
}

_Face _sit(_Raster g, CatPose pose) {
  final look = pose == CatPose.sitLook || pose == CatPose.sitLookBlink;
  final groom = pose == CatPose.groom0 || pose == CatPose.groom1;
  g.ellipse(_torso, 10.4, 17.3, 4.8, 3.9);
  g.ellipse(_white, 13.2, 20.6, 1.8, .9);
  g.tube(
      _tail,
      pose == CatPose.sitTail
          ? [5.2, 19.4, 1.3, 3.0, 18.0, 1.2, 2.2, 15.4, 1.1, 3.2, 13.6, 1.0]
          : [5.6, 19.8, 1.3, 8.8, 20.8, 1.25, 13.0, 21.0, 1.15]);
  g.ellipse(_torso, 13.7, 14.0, 3.8, 4.8);
  g.ellipse(_torso, 15.1, 10.4, 3.2, 3.8);
  g.tube(_farLeg, [15.3, 13.0, 1.35, 15.9, 20.6, 1.1]);
  g.ellipse(_farWhite, 16.2, 20.7, 1.3, .8);
  g.ellipse(_white, 16.6, 12.4, 1.6, 2.6);
  if (groom) {
    final up = pose == CatPose.groom1 ? .8 : 0.0;
    g.tube(_leg, [17.0, 13.2, 1.4, 19.0, 10.6 - up, 1.2, 19.4, 8.9 - up, 1.1]);
    g.ellipse(_white, 19.6, 8.7 - up, 1.35, 1.1);
  } else {
    g.tube(_leg, [17.0, 13.0, 1.4, 17.7, 20.6, 1.15]);
    g.ellipse(_white, 18.1, 20.7, 1.45, .85);
  }
  if (look) {
    g.head(15.5, 6.0, front: true);
    return _Face(15.5, 6.0,
        front: true,
        eyes: pose == CatPose.sitLookBlink ? _Eyes.closed : _Eyes.open);
  }
  if (pose == CatPose.meow) {
    g.head(16.7, 5.4);
    return const _Face(16.7, 5.4, eyes: _Eyes.happy, mouth: 1);
  }
  if (groom) {
    g.head(17.0, 6.8);
    return _Face(17.0, 6.8,
        eyes: _Eyes.closed, mouth: pose == CatPose.groom0 ? 2 : 0);
  }
  g.head(16.4, 6.0);
  return _Face(16.4, 6.0,
      eyes: pose == CatPose.sitBlink ? _Eyes.closed : _Eyes.open);
}

_Face _sleep(_Raster g, bool breath) {
  final b = breath ? .45 : 0.0;
  g.ellipse(_torso, 7.0, 16.6 - b * .5, 4.8, 4.6 + b);
  g.ellipse(_torso, 12.0, 17.0 - b * .5, 8.4, 4.2 + b * .6);
  g.tube(_tail, [
    3.2, 18.4, 1.3, //
    5.4, 20.5, 1.3,
    11.0, 21.0, 1.25,
    16.6, 20.7, 1.1,
  ]);
  g.head(19.2, 16.4);
  g.ellipse(_white, 21.6, 20.4, 1.9, 1.0);
  return const _Face(19.2, 16.4, eyes: _Eyes.closed);
}

_Face _stretch(_Raster g, bool deep) {
  final d = deep ? 1.0 : 0.0;
  g.tube(_farLeg, [7.0, 11.5, 1.5, 6.6, 20.6, 1.15]);
  g.ellipse(_farWhite, 6.9, 20.7, 1.4, .8);
  g.tube(_farLeg, [16.4, 18.0, 1.3, 22.4 + d, 20.4, 1.1]);
  g.ellipse(_farWhite, 22.8 + d, 20.6, 1.4, .8);
  g.tube(_tail, [
    5.6, 8.6, 1.35, //
    3.6, 5.6, 1.25,
    3.4 + d * .4, 2.2, 1.15,
    4.6 + d * .6, -.2, 1.05,
  ]);
  g.ellipse(_torso, 8.0, 9.8, 3.9, 3.8);
  g.tube(_torso, [
    8.2, 10.2, 3.6, //
    13.0, 13.4 + d * .3, 3.3,
    16.8, 16.0 + d * .4, 3.0,
  ]);
  g.tube(_leg, [8.8, 11.8, 1.5, 9.4, 20.6, 1.15]);
  g.ellipse(_white, 9.8, 20.7, 1.45, .85);
  g.tube(_leg, [17.6, 18.6, 1.3, 24.2 + d, 20.5, 1.1]);
  g.ellipse(_white, 24.6 + d, 20.6, 1.45, .85);
  final hx = 21.0 + d * .3, hy = 14.8 + d * .5;
  g.head(hx, hy);
  return _Face(hx, hy,
      eyes: deep ? _Eyes.closed : _Eyes.open, mouth: deep ? 2 : 0);
}

/// Arkadan yürüyüş (yukarı doğru uzaklaşma, 8 kare).
_Face _walkUp(_Raster g, int k) {
  final ph = 2 * pi * k / kCatWalkFrames;
  // Temas karelerinde (k = 2, 6) gövde 1 piksel çöker.
  final by = .95 * (1 - cos(2 * ph)) / 2;
  // Basılı arka bacağa doğru kalça ağırlık aktarımı (k=0 sağ, k=4 sol).
  final sway = .55 * cos(ph);
  const cx = 14.5;

  double stepY(double phase) {
    final c = cos(ph + phase);
    return c > 0 ? 20.6 - 2.5 * c : 20.65 + .15 * (-c);
  }

  // Uzaktaki ön patiler: çapraz adımda kalça yanından yumuşakça görünüp gizlenir.
  final lfLift = max(0.0, cos(ph + pi));
  final rfLift = max(0.0, cos(ph));
  final lfX = cx - 4.4 + lfLift * .9;
  final lfY = 19.0 - lfLift * 1.6;
  g.tube(_farLeg, [cx - 3.6 + sway * .3, 14.2 + by, 1.05, lfX, lfY, .9]);
  g.ellipse(_farWhite, lfX, lfY + .15, 1.0, .6);
  final rfX = cx + 4.4 - rfLift * .9;
  final rfY = 19.0 - rfLift * 1.6;
  g.tube(_farLeg, [cx + 3.6 + sway * .3, 14.2 + by, 1.05, rfX, rfY, .9]);
  g.ellipse(_farWhite, rfX, rfY + .15, 1.0, .6);

  // Arkadan baş (omuzların gerisinde, tamamen açık ve okunaklı).
  final hy = 7.4 + by * .8;
  g.headBack(cx, hy);

  // Dar boyun/omuz -> yuvarlak kalça (armut siluet).
  g.ellipse(_torso, cx + sway * .3, 11.3 + by, 3.5, 2.4);
  g.ellipse(_torso, cx + sway * .9, 14.6 + by, 5.2, 3.2);

  // Arka bacaklar: ortada net boşluk, dönüşümlü belirgin kalkış.
  final lhY = stepY(0);
  final rhY = stepY(pi);
  g.tube(_leg, [
    cx - 3.1 + sway * .7,
    15.4 + by,
    1.4,
    cx - 2.9 + sway * .3,
    lhY,
    1.1,
  ]);
  g.ellipse(_white, cx - 2.9 + sway * .3, lhY + .15, 1.3, .85);
  g.tube(_leg, [
    cx + 3.1 + sway * .7,
    15.4 + by,
    1.4,
    cx + 2.9 + sway * .3,
    rhY,
    1.1,
  ]);
  g.ellipse(_white, cx + 2.9 + sway * .3, rhY + .15, 1.3, .85);

  // Kalkık kuyruk: kalçadan yana açılıp ucu yukarı kıvrılan akıcı J/S salınımı.
  final s1 = sin(ph);
  final s2 = sin(ph - .25);
  final s3 = sin(ph - .45);
  g.tube(_tail, [
    cx + sway * .85,
    15.4 + by,
    1.35,
    cx + 2.7 * s1,
    13.7 + by * .7,
    1.25,
    cx + 5.4 * s2,
    11.7 + by * .45,
    1.15,
    cx + 6.1 * s3,
    8.9 + by * .3,
    1.05,
  ]);

  return _Face(
    cx,
    hy,
    kind: _FaceKind.back,
    topLeft: true,
    stripeY: 10.7 + by,
  );
}

/// Önden yürüyüş (izleyiciye doğru geliş, 8 kare).
_Face _walkDown(_Raster g, int k) {
  final ph = 2 * pi * k / kCatWalkFrames;
  final by = .95 * (1 - cos(2 * ph)) / 2;
  // Basılı ön bacağa doğru omuz ağırlık aktarımı.
  final sway = .5 * cos(ph);
  const cx = 14.5;

  double stepY(double phase) {
    final c = cos(ph + phase);
    return c > 0 ? 20.6 - 2.4 * c : 20.65 + .15 * (-c);
  }

  // Kuyruk gövdenin sağ arkasından yükselir, başın yanında sallanır (başın
  // üstüne çıkmaz; önden bakınca kulak gibi görünmesin).
  final sw = 1.0 * sin(ph);
  final swTip = 1.9 * sin(ph - .55);
  g.tube(_tail, [
    cx + 3.0 - sway * .4,
    12.2 + by,
    1.2,
    cx + 5.9 + sw * .3,
    10.4 + by,
    1.1,
    cx + 6.7 + swTip * .6,
    7.3 + by * .8,
    1.0,
  ]);

  // Uzaktaki arka bacaklar (çapraz çift: sol arka = sağ ön).
  final lhLift = max(0.0, cos(ph + pi));
  final rhLift = max(0.0, cos(ph));
  final lhX = cx - 4.2 + lhLift * .5;
  final lhY = 19.3 - lhLift * 1.6;
  g.tube(_farLeg, [cx - 3.7 - sway * .4, 13.8 + by, 1.15, lhX, lhY, .9]);
  g.ellipse(_farWhite, lhX, lhY + .15, 1.0, .65);
  final rhX = cx + 4.2 - rhLift * .5;
  final rhY = 19.3 - rhLift * 1.6;
  g.tube(_farLeg, [cx + 3.7 - sway * .4, 13.8 + by, 1.15, rhX, rhY, .9]);
  g.ellipse(_farWhite, rhX, rhY + .15, 1.0, .65);

  // Başın arkasında perspektifle kısalmış yuvarlak sırt ve omuzlar.
  g.ellipse(_torso, cx - sway * .6, 11.2 + by, 5.2, 3.6);
  g.ellipse(_torso, cx + sway * .3, 14.0 + by, 4.2, 2.5);

  // Beyaz göğüs önlüğü (çeneden hafif ayrık).
  g.ellipse(_white, cx + sway * .3, 14.8 + by, 1.9, 1.6);

  // Öndeki bacaklar: arada ferah boşlukla dönüşümlü adım.
  final lfY = stepY(0);
  final rfY = stepY(pi);
  g.tube(_leg, [
    cx - 2.9 + sway * .4,
    15.0 + by,
    1.35,
    cx - 2.9 + sway * .2,
    lfY,
    1.1,
  ]);
  g.ellipse(_white, cx - 2.9 + sway * .2, lfY + .15, 1.3, .85);
  g.tube(_leg, [
    cx + 2.9 + sway * .4,
    15.0 + by,
    1.35,
    cx + 2.9 + sway * .2,
    rfY,
    1.1,
  ]);
  g.ellipse(_white, cx + 2.9 + sway * .2, rfY + .15, 1.3, .85);

  // Önden baş: perspektif gereği hafif aşağıda, gövdeyle doğal oranlı.
  final hy = 9.7 + by * 1.08;
  g.head(cx, hy, front: true);
  return _Face(cx, hy, front: true, topLeft: true);
}

/// Arkadan oturma (bahçeye bakış); [flick] kuyruk ucu oynatması.
_Face _sitBack(_Raster g, bool flick) {
  const cx = 14.5;
  // Baş arkadan (sit ile aynı yükseklikte).
  g.headBack(cx, 6.2);
  // Dar boyun -> tombul oturan kalça.
  g.ellipse(_torso, cx, 11.2, 3.3, 3.1);
  g.ellipse(_torso, cx, 16.4, 5.5, 4.6);
  // Sağ yana kıvrılmış kuyruk.
  g.tube(
    _tail,
    flick
        ? [
            cx + 1.4,
            19.2,
            1.35,
            cx + 5.2,
            19.2,
            1.25,
            cx + 7.8,
            16.8,
            1.15,
            cx + 8.6,
            13.6,
            1.05,
          ]
        : [
            cx + 1.4,
            19.8,
            1.35,
            cx + 5.0,
            20.6,
            1.25,
            cx + 7.6,
            19.6,
            1.15,
            cx + 7.2,
            17.6,
            1.05,
          ],
  );
  return const _Face(
    cx,
    6.2,
    kind: _FaceKind.back,
    topLeft: true,
    stripeY: 11.0,
  );
}

/// Ekmek pozu (loaf): patiler alta kıvrılmış, önden sakin bakış.
_Face _loaf(_Raster g, bool blink) {
  const cx = 14.5;
  // Yanlara hafifçe taşan tombul ekmek gövdesi.
  g.ellipse(_torso, cx, 15.8, 7.2, 5.1);
  // Sağ yanda gövdeye sokulmuş kuyruk ucu.
  g.tube(_tail, [
    cx + 5.7,
    19.6,
    1.25,
    cx + 7.6,
    19.8,
    1.15,
    cx + 8.4,
    18.2,
    1.0,
  ]);
  // Beyaz göğüs.
  g.ellipse(_white, cx, 16.8, 2.3, 1.8);
  // İki kıvrık ön pati (ortada ince turuncu/gölge ayrımıyla).
  g.ellipse(_torso, cx, 19.3, 4.4, 1.3);
  g.ellipse(_white, cx - 2.6, 20.3, 1.65, .95);
  g.ellipse(_white, cx + 2.6, 20.3, 1.65, .95);
  // Önden baş.
  g.head(cx, 11.5, front: true);
  return _Face(
    cx,
    11.5,
    front: true,
    eyes: blink ? _Eyes.half : _Eyes.open,
    topLeft: true,
    stripeY: 14.4,
  );
}

/// Sırtüstü oyun yuvarlanması (patiler havada iki karelik kıpırdanma).
_Face _roll(_Raster g, bool alt) {
  final w = alt ? 1.0 : 0.0;
  // Sol yanda alçaktan kıvrılan kuyruk (arka patilerin altında, açık siluet).
  g.tube(_tail, [
    6.4,
    19.2,
    1.25,
    3.6,
    19.2 - w * .5,
    1.2,
    2.2,
    17.4 - w * 1.4,
    1.1,
    2.5 + w * .4,
    15.8 - w * 1.8,
    1.0,
  ]);
  // Uzaktaki arka ve ön patiler (yakındakilerle ters fazda inip kalkar).
  g.tube(_farLeg, [
    7.8,
    16.4,
    1.15,
    6.2 + w * .3,
    13.0 - w * 2.5,
    .95,
  ]);
  g.ellipse(_farWhite, 6.0 + w * .3, 12.6 - w * 2.6, 1.15, .8);
  g.tube(_farLeg, [
    15.2,
    16.4,
    1.15,
    14.8 - w * .3,
    12.8 - w * 2.2,
    .95,
  ]);
  g.ellipse(_farWhite, 14.6 - w * .3, 12.4 - w * 2.2, 1.15, .8);

  // Zemine yaslı kavisli sırt ve ortada kesintisiz yumuşak beyaz karın.
  g.ellipse(_torso, 12.3, 18.6, 6.3, 2.65);
  g.ellipse(_white, 12.3, 16.8 - w * .15, 4.1, 1.9);

  // Yakındaki patiler: beyaz karnın iki yanından havaya kıvrılır, ortada
  // geniş açık gökyüzü boşluğu kalır.
  g.tube(_leg, [
    8.5,
    17.2,
    1.25,
    8.6 - w * .7,
    11.4 + w * 1.6,
    1.0,
    9.2 - w * .6,
    10.3 + w * 1.6,
    .95,
  ]);
  g.ellipse(_white, 9.4 - w * .6, 10.0 + w * 1.6, 1.2, .85);
  g.tube(_leg, [
    16.6,
    17.0,
    1.25,
    16.9 + w * .2,
    11.4 + w * 1.8,
    1.0,
    16.2 + w * .2,
    10.5 + w * 1.8,
    .95,
  ]);
  g.ellipse(_white, 16.0 + w * .2, 10.2 + w * 1.8, 1.2, .85);

  // Sağda çime yaslı mutlu baş (ön patilerden net boşlukla ayrık).
  final hx = 21.4, hy = 16.4 + w * .3;
  g.tri(_head, hx - 3.3, hy - 1.5, hx - 2.1, hy - 6.1, hx - .3, hy - 3.3);
  g.tri(_head, hx + 3.8, hy - 1.2, hx + 4.4, hy - 5.8, hx + .9, hy - 3.4);
  g.ellipse(_head, hx, hy, 4.0, 3.45);
  g.ellipse(_head, hx + .1, hy + 1.1, 4.2, 2.35);
  g.tri(_pink, hx - 2.6, hy - 2.8, hx - 1.9, hy - 5.0, hx - 1.1, hy - 3.4);
  g.tri(_pink, hx + 3.1, hy - 2.5, hx + 3.6, hy - 4.8, hx + 1.7, hy - 3.4);
  g.ellipse(_white, hx + .3, hy + 1.9, 1.9, 1.15);
  return _Face(hx, hy, kind: _FaceKind.roll, topLeft: true);
}
