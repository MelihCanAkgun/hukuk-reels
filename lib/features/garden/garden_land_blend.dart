// Arazi kenarlarının köy zeminine karışması.
//
// paintTerrain bütün haritaya tek, sürekli bir zemin çizer; araziler onun
// üstündeki yamalardır. Komşusu olan her kenarda yama, gürültüyle kıvrılan
// ve 4×4 Bayer noktalamasıyla seyrelen bir bantta ([kLandBlend] birim) alttaki
// zemine döner. Sınırın iki yanında da aynı zemin göründüğü için hiçbir
// sahiplik ve mevsim birleşiminde dikiş oluşmaz. Desen yalnız koordinata
// bağlıdır: her açılışta aynıdır.

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_lands.dart';

/// Geçiş bandının en geniş yeri: bu kadar içeride arazi tamdır.
const int kLandBlend = 23;

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

/// Geçişteki noktalar: [back] zemine döner, [mid] ikisinin ara rengini alır.
class _Mask {
  _Mask(this.back, this.mid);
  final Int32List back, mid;
}

final Map<int, _Mask> _masks = {};

int _hash(int x, int y) {
  var h = (x * 374761 + y * 668263 + 90001) & 0xFFFFFF;
  h = ((h ^ (h >> 11)) * 7385609) & 0xFFFFFF;
  return (h ^ (h >> 12)) & 0xFF;
}

/// −1..1 yumuşak değer gürültüsü.
double _noise(double x, double y) {
  final ix = x.floor(), iy = y.floor();
  double s(double f) => f * f * (3 - 2 * f);
  final fx = s(x - ix), fy = s(y - iy);
  final a = _hash(ix, iy) * (1 - fx) + _hash(ix + 1, iy) * fx;
  final b = _hash(ix, iy + 1) * (1 - fx) + _hash(ix + 1, iy + 1) * fx;
  return (a * (1 - fy) + b * fy) / 127.5 - 1;
}

/// Noktanın [land]'in komşulu kenarlarına uzaklığı; köşeler yuvarlaktır.
double _edgeDistance(GardenLand land, Rectangle<int> r, int x, int y) {
  const n = kLandBlend;
  final left = x - r.left;
  final right = land.col == 0 ? r.right - 1 - x : n;
  final up = land.row > 0 ? y - r.top : n;
  final down = land.row < 2 ? r.bottom - 1 - y : n;
  final a = n - min(n, min(left, right)), b = n - min(n, min(up, down));
  return n - sqrt(a * a + b * b);
}

_Mask _maskFor(int villageH) => _masks[villageH] ??= () {
      final back = <int>[], mid = <int>[];
      for (final land in kGardenLands) {
        final r = land.rect(villageH);
        for (var y = r.top; y < r.bottom; y++) {
          for (var x = r.left; x < r.right; x++) {
            final d = _edgeDistance(land, r, x, y);
            if (d >= kLandBlend) continue;
            // Kıvrım: büyük koylar ve küçük girinti çıkıntılar.
            final edge = 10.5 +
                5.0 * _noise(x / 17, y / 17) +
                2.0 * _noise(x / 6 + 40, y / 6);
            final dots = (_bayer[((y & 3) << 2) | (x & 3)] - 7.5) / 2;
            final v = d - edge + dots;
            if (d < 1 || v < 0) {
              back.add(y * kLandWorldW + x);
            } else if (v < 4) {
              mid.add(y * kLandWorldW + x);
            }
          }
        }
      }
      return _Mask(Int32List.fromList(back), Int32List.fromList(mid));
    }();

/// Araziler çizilmeden önce kurulur (zemini saklar), çizildikten sonra
/// [apply] ile kenarları karıştırır.
class LandBlend {
  LandBlend(this.canvas, {required this.oy, required int villageH})
      : _mask = _maskFor(villageH) {
    _back = _read(_mask.back);
    _mid = _read(_mask.mid);
  }

  final PixelCanvas canvas;
  final int oy;
  final _Mask _mask;
  late final List<Color> _back, _mid;

  Color _at(int i) => canvas.pixel(i % kLandWorldW, oy + i ~/ kLandWorldW);

  List<Color> _read(Int32List at) => [for (final i in at) _at(i)];

  void apply() {
    final back = _mask.back, mid = _mask.mid;
    // Aynı renkli komşu noktalar tek dikdörtgendir.
    for (var i = 0; i < back.length;) {
      var end = i + 1;
      while (end < back.length &&
          back[end] == back[i] + end - i &&
          _back[end] == _back[i]) {
        end++;
      }
      _put(back[i], end - i, _back[i]);
      i = end;
    }
    for (var i = 0; i < mid.length; i++) {
      final a = _mid[i], b = _at(mid[i]);
      final far =
          max((a.r - b.r).abs(), max((a.g - b.g).abs(), (a.b - b.b).abs()));
      // Çiçek, taş ve su gibi ayrıntılar bulanmaz; yalnız çim tonları karışır.
      if (far == 0 || far > .3) continue;
      _put(mid[i], 1, Color.lerp(a, b, .5)!);
    }
  }

  void _put(int i, int w, Color c) => canvas.fillRect(
      Rect.fromLTWH((i % kLandWorldW).toDouble(),
          (oy + i ~/ kLandWorldW).toDouble(), w.toDouble(), 1),
      c);
}
