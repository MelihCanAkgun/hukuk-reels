import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:hukuk_reels/core/utils/pixel_canvas.dart';

/// `--dart-define=PREVIEW=1` verilirse testler önizleme PNG'leri yazar.
const previewEnabled = String.fromEnvironment('PREVIEW') == '1';

/// Satır satır sprite'ları (alt hizalı) gri zemine dizip [scale] kat büyütür.
Future<void> writeSheet(String path, List<List<PixelCanvas>> rows,
    {int scale = 5,
    int pad = 3,
    ui.Color bg = const ui.Color(0xFF7FB069)}) async {
  var w = 0, h = pad;
  final rh = <int>[];
  for (final row in rows) {
    var rw = pad, hh = 0;
    for (final s in row) {
      rw += s.width + pad;
      hh = max(hh, s.height);
    }
    w = max(w, rw);
    rh.add(hh);
    h += hh + pad;
  }
  final sheet = PixelCanvas(w, h)
    ..fillRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), bg);
  var y = pad;
  for (var r = 0; r < rows.length; r++) {
    var x = pad;
    for (final s in rows[r]) {
      sheet.blit(s, x, y + rh[r] - s.height);
      x += s.width + pad;
    }
    y += rh[r] + pad;
  }
  final big = PixelCanvas(w * scale, h * scale);
  for (var yy = 0; yy < h; yy++) {
    for (var xx = 0; xx < w; xx++) {
      big.fillRect(
          ui.Rect.fromLTWH((xx * scale).toDouble(), (yy * scale).toDouble(),
              scale.toDouble(), scale.toDouble()),
          sheet.pixel(xx, yy));
    }
  }
  final img = await big.toImage();
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}
