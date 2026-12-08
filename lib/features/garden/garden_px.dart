import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';

/// Bahçe çizimleri için küçük piksel fırçası. Her renk [tint]'ten geçer
/// (gün evresine göre gölgeleme); [lit] ile çizilenler gölgelenmez (yanan
/// pencere, lamba camı, ay).
class GPx {
  GPx(this.c, [this.tint = _same]);
  GPx.size(int w, int h, [Color Function(Color) tint = _same])
      : this(PixelCanvas(w, h), tint);

  static Color _same(Color c) => c;

  final PixelCanvas c;
  final Color Function(Color) tint;

  void r(num x, num y, num w, num h, Color col) => c.fillRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      tint(col));

  void lit(num x, num y, num w, num h, Color col) => c.fillRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      col);

  void p(num x, num y, Color col) => r(x, y, 1, 1, col);

  /// Dolu elips (piksel merkezi elipsin içindeyse boyanır).
  void ellipse(num cx, num cy, num rx, num ry, Color col, {bool glow = false}) {
    for (var y = (cy - ry - 1).floor(); y <= (cy + ry).ceil(); y++) {
      final dy = (y + .5 - cy) / ry;
      if (dy.abs() > 1) continue;
      final half = rx * sqrt(1 - dy * dy);
      final x0 = (cx - half - .5).ceil(), x1 = (cx + half - .5).floor();
      if (x1 >= x0) (glow ? lit : r)(x0, y, x1 - x0 + 1, 1, col);
    }
  }

  /// Ortalanmış satırlar: [widths][i], [top] + i satırına.
  void rows(num cx, num top, List<int> widths, Color col) {
    for (var i = 0; i < widths.length; i++) {
      r(cx - widths[i] ~/ 2, top + i, widths[i], 1, col);
    }
  }

  void line(int x0, int y0, int x1, int y1, Color col) {
    final dx = (x1 - x0).abs(), dy = -(y1 - y0).abs();
    final sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
    var err = dx + dy, x = x0, y = y0;
    while (true) {
      p(x, y, col);
      if (x == x1 && y == y1) return;
      final e2 = 2 * err;
      if (e2 >= dy) {
        err += dy;
        x += sx;
      }
      if (e2 <= dx) {
        err += dx;
        y += sy;
      }
    }
  }

  void outline(Color col) => c.outline(tint(col));

  void blit(GPx src, int x, int y) => c.blit(src.c, x, y);
}
