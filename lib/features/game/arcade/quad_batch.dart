import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// Dörtgenleri renkleriyle biriktirip tek `drawVertices` ile çizer.
/// Tamponlar tiplidir ve yeniden kullanılır: kare başına liste ayırmaz.
class QuadBatch {
  Float32List _pos = Float32List(12 * 512);
  Int32List _col = Int32List(6 * 512);
  int _n = 0;

  void quad(Offset a, Offset b, Offset c, Offset d, Color color) {
    if ((_n + 1) * 12 > _pos.length) {
      _pos = Float32List(_pos.length * 2)..setAll(0, _pos);
      _col = Int32List(_col.length * 2)..setAll(0, _col);
    }
    final p = _pos, i = _n * 12;
    p[i] = a.dx;
    p[i + 1] = a.dy;
    p[i + 2] = b.dx;
    p[i + 3] = b.dy;
    p[i + 4] = c.dx;
    p[i + 5] = c.dy;
    p[i + 6] = a.dx;
    p[i + 7] = a.dy;
    p[i + 8] = c.dx;
    p[i + 9] = c.dy;
    p[i + 10] = d.dx;
    p[i + 11] = d.dy;
    final v = color.toARGB32(), j = _n * 6;
    _col.fillRange(j, j + 6, v);
    _n++;
  }

  /// [quad] ile aynı, ama `Offset` ayırmadan ham koordinatlarla (sıcak
  /// döngüler için). Renk ARGB tamsayısıdır.
  void quadXY(double ax, double ay, double bx, double by, double cx, double cy,
      double dx, double dy, int argb) {
    if ((_n + 1) * 12 > _pos.length) {
      _pos = Float32List(_pos.length * 2)..setAll(0, _pos);
      _col = Int32List(_col.length * 2)..setAll(0, _col);
    }
    final p = _pos, i = _n * 12;
    p[i] = ax;
    p[i + 1] = ay;
    p[i + 2] = bx;
    p[i + 3] = by;
    p[i + 4] = cx;
    p[i + 5] = cy;
    p[i + 6] = ax;
    p[i + 7] = ay;
    p[i + 8] = cx;
    p[i + 9] = cy;
    p[i + 10] = dx;
    p[i + 11] = dy;
    final j = _n * 6;
    _col.fillRange(j, j + 6, argb);
    _n++;
  }

  /// Eksene hizalı dikdörtgen.
  void rect(double x, double y, double w, double h, int argb) =>
      quadXY(x, y, x + w, y, x + w, y + h, x, y + h, argb);

  bool get isEmpty => _n == 0;

  void flush(Canvas canvas, Paint paint) {
    if (_n == 0) return;
    // Köşe renkleri boya alfasıyla çarpılır: önceki çizimden kalan yarı
    // saydam renk sahneyi titretmesin.
    paint
      ..color = const Color(0xFFFFFFFF)
      ..shader = null
      ..colorFilter = null;
    final v = ui.Vertices.raw(
      ui.VertexMode.triangles,
      Float32List.sublistView(_pos, 0, _n * 12),
      colors: Int32List.sublistView(_col, 0, _n * 6),
    );
    canvas.drawVertices(v, BlendMode.dst, paint);
    v.dispose();
    _n = 0;
  }
}
