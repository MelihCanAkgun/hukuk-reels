import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../game/arcade/arcade_sprites.dart' show kSprFlappyCatMid;

/// Oyun kartlarının arka planındaki sahneler.
enum GameBackdrop { block, flappy, subway, tower, yumak }

/// Oyun kartının renkli zemini üstünde, oyundan bir sahnenin çok saydam
/// beyaz silueti. Dokunuşları almaz; kartın köşelerine göre kırpılır.
class GameCardBackdrop extends StatelessWidget {
  const GameCardBackdrop(this.kind, {super.key, this.opacity = 1});

  final GameBackdrop kind;

  /// Bütün sahnenin saydamlık çarpanı (1 = varsayılan, zaten çok saydam).
  final double opacity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _BackdropPainter(kind, opacity),
            size: Size.infinite,
          ),
        ),
      );
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.kind, this.opacity);

  final GameBackdrop kind;
  final double opacity;

  // Sahnenin iki tonu: dolgu ve çizgi (beyaz, çok saydam) + gölge (siyah).
  Paint _white(double a) =>
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: a * opacity);
  Paint _shade(double a) =>
      Paint()..color = const Color(0xFF000000).withValues(alpha: a * opacity);
  Paint _line(double a, double w) => _white(a)
    ..style = PaintingStyle.stroke
    ..strokeWidth = w;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    switch (kind) {
      case GameBackdrop.block:
        _block(canvas, size);
      case GameBackdrop.flappy:
        _flappy(canvas, size);
      case GameBackdrop.subway:
        _subway(canvas, size);
      case GameBackdrop.tower:
        _tower(canvas, size);
      case GameBackdrop.yumak:
        _yumak(canvas, size);
    }
    canvas.restore();
  }

  /// Block Blast: yarısı dolmuş 8×8 tablo (sağa yaslı) ve üstte bir parça.
  void _block(Canvas canvas, Size s) {
    final cell = s.height / 6.2;
    final grid = cell * 8;
    final origin = Offset(s.width - grid * 0.78, s.height - grid + cell * 0.9);
    // Dolu hücreler: aşağısı daha dolu, oyunun ortası gibi.
    const filled = [
      '........',
      '........',
      '.....##.',
      '..#..##.',
      '..###...',
      '#.####.#',
      '##.#####',
      '########',
    ];
    final grid0 = _line(0.10, 1);
    for (var i = 0; i <= 8; i++) {
      canvas.drawLine(
          origin + Offset(i * cell, 0), origin + Offset(i * cell, grid), grid0);
      canvas.drawLine(
          origin + Offset(0, i * cell), origin + Offset(grid, i * cell), grid0);
    }
    void block(Offset at, double a) {
      final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(at.dx + 1.5, at.dy + 1.5, cell - 3, cell - 3),
          Radius.circular(cell * 0.12));
      canvas.drawRRect(r, _white(a));
      // Işık (üst-sol) ve gölge (alt-sağ) şeritleri: blok kabartması.
      final b = cell * 0.16;
      canvas.drawRect(
          Rect.fromLTWH(at.dx + 2, at.dy + 2, cell - 4, b), _white(a * 0.9));
      canvas.drawRect(
          Rect.fromLTWH(at.dx + 2, at.dy + cell - 2 - b, cell - 4, b),
          _shade(0.10));
    }

    for (var y = 0; y < 8; y++) {
      for (var x = 0; x < 8; x++) {
        if (filled[y][x] == '#') {
          block(origin + Offset(x * cell, y * cell), 0.11);
        }
      }
    }
    // Yerleştirilmeyi bekleyen L parçası (tablonun üstünde, biraz yukarıda).
    final piece = origin + Offset(cell, cell);
    for (final o in const [Offset(0, 0), Offset(0, 1), Offset(1, 1)]) {
      block(piece + o * cell, 0.13);
    }
  }

  /// Flappy: borular, bulutlar, zemin ve kanat çırpan kedi.
  void _flappy(Canvas canvas, Size s) {
    final ground = s.height * 0.86;
    // Bulutlar.
    void cloud(Offset c, double r) {
      final p = _white(0.07);
      canvas.drawCircle(c, r, p);
      canvas.drawCircle(c + Offset(r * 0.9, r * 0.2), r * 0.75, p);
      canvas.drawCircle(c - Offset(r * 0.9, -r * 0.25), r * 0.65, p);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTRB(
                  c.dx - r * 1.5, c.dy, c.dx + r * 1.6, c.dy + r * 0.8),
              Radius.circular(r * 0.4)),
          p);
    }

    cloud(Offset(s.width * 0.55, s.height * 0.16), s.height * 0.07);
    cloud(Offset(s.width * 0.92, s.height * 0.32), s.height * 0.05);
    // Boru çiftleri: [x oranı, boşluğun ortası].
    final w = s.width * 0.15;
    for (final (fx, gap) in const [(0.50, 0.50), (0.86, 0.36)]) {
      final x = s.width * fx;
      final mid = s.height * gap, half = s.height * 0.19;
      void pipe(double top, double bottom, bool capAtBottom) {
        canvas.drawRect(Rect.fromLTRB(x, top, x + w, bottom), _white(0.10));
        // Parlak şerit.
        canvas.drawRect(Rect.fromLTRB(x + w * 0.15, top, x + w * 0.3, bottom),
            _white(0.06));
        final capY = capAtBottom ? bottom - w * 0.45 : top;
        canvas.drawRect(Rect.fromLTWH(x - w * 0.14, capY, w * 1.28, w * 0.45),
            _white(0.13));
      }

      pipe(-2, mid - half, true);
      pipe(mid + half, ground, false);
    }
    // Zemin: şerit ve çapraz çizgiler.
    canvas.drawRect(Rect.fromLTRB(0, ground, s.width, s.height), _white(0.08));
    final hatch = _line(0.07, 3);
    for (var x = -s.height; x < s.width; x += 12) {
      canvas.drawLine(Offset(x, s.height), Offset(x + 10, ground), hatch);
    }
    // Kedi (oyundaki sprite'ın silueti).
    _sprite(canvas, kSprFlappyCatMid, Offset(s.width * 0.66, s.height * 0.44),
        s.height * 0.62, 0.15,
        angle: -0.2);
  }

  /// Subway: ufka koşan üç şerit, raylar, traversler, tren ve paralar.
  void _subway(Canvas canvas, Size s) {
    final vp = Offset(s.width * 0.66, -s.height * 0.12);
    final bottom = s.height;
    // Şerit sınırları altta (oranlar).
    const edges = [-0.25, 0.22, 0.66, 1.1, 1.55];
    Offset along(double fx, double t) {
      final b = Offset(s.width * fx, bottom);
      return Offset.lerp(b, vp, t)!;
    }

    // Raylar (her şeritte iki ray).
    final rail = _line(0.11, 1.6);
    for (var i = 0; i < edges.length - 1; i++) {
      final a = edges[i], b = edges[i + 1];
      for (final f in [a + (b - a) * 0.25, a + (b - a) * 0.75]) {
        canvas.drawLine(along(f, 0), along(f, 1), rail);
      }
    }
    // Traversler: yaklaştıkça seyrelir.
    for (var k = 0; k < 14; k++) {
      final t = 1 - math.pow(0.82, k + 1).toDouble();
      final y = along(0, 1 - t).dy;
      if (y < vp.dy) continue;
      final l = along(edges.first, 1 - t), r = along(edges.last, 1 - t);
      canvas.drawLine(Offset(l.dx, y), Offset(r.dx, y),
          _line(0.05 + 0.05 * t, 1 + 2.5 * t));
    }
    // Ortadaki şeritte tren (önden görünüş).
    final t = 0.42;
    final l = along(edges[2], t), r = along(edges[3], t);
    final w = r.dx - l.dx, h = w * 1.05;
    final train = Rect.fromLTWH(l.dx + w * 0.06, l.dy - h, w * 0.88, h);
    canvas.drawRRect(
        RRect.fromRectAndCorners(train,
            topLeft: Radius.circular(w * 0.22),
            topRight: Radius.circular(w * 0.22)),
        _white(0.12));
    // Camlar ve farlar (gölge ile oyulmuş).
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(train.left + w * 0.12, train.top + h * 0.14, w * 0.64,
                h * 0.30),
            Radius.circular(w * 0.06)),
        _shade(0.14));
    for (final fx in [0.2, 0.68]) {
      canvas.drawCircle(
          Offset(train.left + w * fx + w * 0.05, train.top + h * 0.72),
          w * 0.07,
          _white(0.16));
    }
    // Sol şeritte paralar.
    for (var k = 0; k < 4; k++) {
      final tt = 0.12 + k * 0.17;
      final c = along((edges[1] + edges[2]) / 2, tt);
      final rr = (s.width * 0.05) * (1 - tt * 0.8);
      canvas.drawCircle(c - Offset(0, rr * 2), rr, _white(0.14));
      canvas.drawCircle(c - Offset(0, rr * 2), rr * 0.5, _shade(0.08));
    }
  }

  /// Adliye Kulesi: üst üste binmiş katlar ve vinçte asılı yeni kat.
  void _tower(Canvas canvas, Size s) {
    final floorH = s.height * 0.13;
    final baseW = s.width * 0.44;
    var cx = s.width * 0.70;
    var y = s.height;
    final offsets = [0.0, 0.05, -0.03, 0.07, 0.02, -0.04];
    for (var i = 0; i < offsets.length; i++) {
      cx += offsets[i] * baseW;
      final w = baseW * (1 - i * 0.03);
      final r = Rect.fromLTWH(cx - w / 2, y - floorH, w, floorH - 2);
      canvas.drawRect(r, _white(0.10));
      // Kat çizgisi ve pencereler.
      canvas.drawRect(
          Rect.fromLTWH(r.left, r.top, r.width, floorH * 0.14), _white(0.08));
      final win = floorH * 0.34;
      for (var k = 0; k < 4; k++) {
        canvas.drawRect(
            Rect.fromLTWH(r.left + r.width * (0.1 + k * 0.22),
                r.top + floorH * 0.36, win * 0.8, win),
            _shade(0.12));
      }
      y -= floorH;
    }
    // Vinç: kol, halat ve sallanan kat.
    final armY = s.height * 0.08;
    canvas.drawRect(
        Rect.fromLTWH(s.width * 0.28, armY, s.width, 4), _white(0.10));
    final hookX = s.width * 0.56;
    canvas.drawLine(Offset(hookX, armY + 4),
        Offset(hookX + 6, y - floorH * 1.6), _line(0.12, 1.4));
    final hang = Rect.fromLTWH(
        hookX + 6 - baseW * 0.42, y - floorH * 1.6, baseW * 0.84, floorH - 2);
    canvas.save();
    canvas.translate(hang.center.dx, hang.top);
    canvas.rotate(0.06);
    canvas.translate(-hang.center.dx, -hang.top);
    canvas.drawRect(hang, _white(0.13));
    canvas.restore();
  }

  /// Silly Yumak: kartı boydan boya kaplayan sarmal kule; boşluklu
  /// halkalar, direk ve sıçrayan yumak.
  void _yumak(Canvas canvas, Size s) {
    final cx = s.width * 0.62;
    final pillarW = s.width * 0.14;
    // Direk: halkaların arkasında, aralarından görünür.
    canvas.drawRect(
        Rect.fromLTWH(cx - pillarW / 2, 0, pillarW, s.height), _white(0.08));
    canvas.drawRect(
        Rect.fromLTWH(cx - pillarW / 2, 0, pillarW * 0.28, s.height),
        _white(0.05));
    final ringW = s.width * 0.92, ringH = s.height * 0.17;
    final step = s.height * 0.30;
    // Disk: merkezden yay; boşluk dilimi kesik kalır.
    Path disc(Rect oval, double start, double sweep) => Path()
      ..moveTo(oval.center.dx, oval.center.dy)
      ..arcTo(oval, start, sweep, false)
      ..close();
    var k = 0;
    for (var y = s.height * 0.10; y < s.height + ringH; y += step, k++) {
      final oval =
          Rect.fromCenter(center: Offset(cx, y), width: ringW, height: ringH);
      // Boşluk (yaklaşık 70°) her katta başka yönde; önde ya da yanda.
      final gapAt = [0.9, 2.6, 0.2, 2.1][k % 4];
      const gapSweep = 1.2;
      final start = gapAt + gapSweep / 2, sweep = math.pi * 2 - gapSweep;
      final thick = ringH * 0.24;
      canvas.drawPath(
          disc(oval.shift(Offset(0, thick)), start, sweep), _shade(0.12));
      canvas.drawPath(disc(oval, start, sweep), _white(0.11));
      // Kırmızı (tehlikeli) dilim: daha koyu.
      canvas.drawPath(disc(oval, start + sweep * 0.55, 0.6), _shade(0.10));
    }
    // Yumak ve sıçrama izleri.
    final r = s.height * 0.07;
    final ball =
        Offset(s.width * 0.36, s.height * 0.10 + step - ringH * 0.2 - r * 3.2);
    canvas.drawCircle(ball, r, _white(0.18));
    final yarn = _line(0.12, 1.2);
    canvas.drawArc(
        Rect.fromCircle(center: ball, radius: r * 0.7), 0.4, 2.2, false, yarn);
    canvas.drawArc(
        Rect.fromCircle(center: ball, radius: r * 0.45), 3.4, 2.0, false, yarn);
    for (var i = 1; i <= 2; i++) {
      canvas.drawCircle(ball + Offset(0, r * 1.25 * i + r * 0.4),
          r * (0.30 - i * 0.08), _white(0.09));
    }
  }

  void _sprite(Canvas canvas, List<String> rows, Offset center, double size,
      double alpha,
      {double angle = 0}) {
    final n = rows.length, cols = rows.first.length;
    final px = size / math.max(n, cols);
    // Tek yol: pikseller arasında dikiş ve üst üste binen saydamlık olmaz.
    // Kontur ('k') koyu, gövde açık: siluet bir leke değil, kedi okunur.
    final body = Path(), outline = Path();
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < cols; x++) {
        final ch = rows[y][x];
        if (ch == '.') continue;
        (ch == 'k' ? outline : body)
            .addRect(Rect.fromLTWH(x * px, y * px, px, px));
      }
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.translate(-cols * px / 2, -n * px / 2);
    canvas.drawPath(body, _white(alpha)..isAntiAlias = false);
    canvas.drawPath(outline, _shade(alpha * 0.9)..isAntiAlias = false);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.kind != kind || old.opacity != opacity;
}
