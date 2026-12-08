import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../features/surprise/pixel_sprites.dart';
import 'pixel_logo_data.dart';

export 'pixel_logo_data.dart';

/// Piksel-art logo. Sprite [size]×[size] kutuya en-boy oranı korunarak
/// sığdırılır; her boyut için bir kez [ui.Picture]'a kaydedilip tekrar çizilir.
///
/// [opacity] ve [colorFilter], logoyu `Opacity`/`ColorFiltered` ile sarmak
/// yerine kullanılır: web motoru o sarmalayıcılar için her karede ekran
/// boyutunda ara katman açar; burada katman yalnız logonun kutusu kadardır.
class PixelLogo extends StatelessWidget {
  const PixelLogo(
    this.rows, {
    super.key,
    this.size = 24,
    this.palette = kLogoPalette,
    this.opacity = 1,
    this.colorFilter,
  });

  final List<String> rows;
  final double size;
  final Map<String, Color> palette;
  final double opacity;
  final ColorFilter? colorFilter;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: opacity <= 0
            ? null
            : CustomPaint(
                painter:
                    _PixelLogoPainter(rows, palette, opacity, colorFilter)),
      );
}

/// Beat modunun piksel sopası, çapraz duruşlu küçük ikon olarak.
class PixelBatIcon extends StatelessWidget {
  const PixelBatIcon({super.key, this.size = 22});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _BatIconPainter()),
      );
}

final Map<String, ui.Picture> _cache = {};

ui.Picture _picture(List<String> rows, Map<String, Color> palette, double px) {
  final key = '${identityHashCode(rows)}:${identityHashCode(palette)}@$px';
  return _cache.putIfAbsent(key, () {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0; y < rows.length; y++) {
      final row = rows[y];
      for (var x = 0; x < row.length; x++) {
        final ch = row[x];
        if (ch == '.') continue;
        paint.color = palette[ch]!;
        // Komşu karelerin arasında ince boşluk kalmasın diye hafif taşır.
        c.drawRect(Rect.fromLTWH(x * px, y * px, px + 0.35, px + 0.35), paint);
      }
    }
    return rec.endRecording();
  });
}

class _PixelLogoPainter extends CustomPainter {
  _PixelLogoPainter(this.rows, this.palette,
      [this.opacity = 1, this.colorFilter]);
  final List<String> rows;
  final Map<String, Color> palette;
  final double opacity;
  final ColorFilter? colorFilter;

  @override
  void paint(Canvas canvas, Size size) {
    final cols = rows.first.length;
    final px = (size.width / cols < size.height / rows.length
            ? size.width / cols
            : size.height / rows.length)
        .toDouble();
    canvas.translate(
        (size.width - cols * px) / 2, (size.height - rows.length * px) / 2);
    final layered = opacity < 1 || colorFilter != null;
    if (layered) {
      // Kareler hafif taştığı için katman kutusu 1 px geniş tutulur.
      canvas.saveLayer(
          Rect.fromLTWH(-1, -1, cols * px + 2, rows.length * px + 2),
          Paint()
            ..color = Color.fromRGBO(0, 0, 0, opacity.clamp(0.0, 1.0))
            ..colorFilter = colorFilter);
    }
    canvas.drawPicture(_picture(rows, palette, px));
    if (layered) canvas.restore();
  }

  @override
  bool shouldRepaint(_PixelLogoPainter old) =>
      old.rows != rows ||
      old.palette != palette ||
      old.opacity != opacity ||
      old.colorFilter != colorFilter;
}

class _BatIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final px = size.height / kBatSprite.length * 1.25;
    final w = kBatSprite.first.length * px, h = kBatSprite.length * px;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(0.75);
    canvas.translate(-w / 2, -h / 2);
    canvas.drawPicture(_picture(kBatSprite, kSpritePalette, px));
  }

  @override
  bool shouldRepaint(_BatIconPainter old) => false;
}
