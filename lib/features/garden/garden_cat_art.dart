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

enum _Eyes { open, closed, happy }

class _Face {
  const _Face(this.cx, this.cy,
      {this.eyes = _Eyes.open, this.front = false, this.mouth = 0});
  final double cx, cy;
  final _Eyes eyes;
  final bool front;

  /// 0 kapalı, 1 açık (miyav), 2 dil (yalanma, esneme).
  final int mouth;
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
  _paintFace(g, face, put);
  return c;
}

void _paintFace(_Raster g, _Face f, void Function(int, int, Color) put) {
  final hx = f.cx.floor(), hy = (f.cy + _Raster._oy).floor();
  void fur(int x, int y, Color col) {
    if (g.at(x, y) == _head) put(x, y, col);
  }

  if (f.front) {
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
  switch (f.eyes) {
    case _Eyes.open:
      put(hx - 1, hy - 1, _eye);
      put(hx - 1, hy, _eye);
      put(hx + 1, hy - 1, _eye);
      put(hx + 2, hy - 1, _spark);
      put(hx + 1, hy, _eye);
      put(hx + 2, hy, _eye);
    case _Eyes.closed:
      put(hx - 1, hy, _lid);
      put(hx + 1, hy, _lid);
      put(hx + 2, hy, _lid);
    case _Eyes.happy:
      put(hx - 2, hy, _lid);
      put(hx - 1, hy - 1, _lid);
      put(hx + 1, hy, _lid);
      put(hx + 2, hy - 1, _lid);
      put(hx + 3, hy, _lid);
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
  fur(hx - 2, hy + 1, _blush);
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
