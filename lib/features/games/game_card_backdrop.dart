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

  /// Subway: ufka koşan üç şerit; raylar ve traversler trenlerin ARKASINDA
  /// kalır (tren gövdesi raylardan oyulur). Yakında bir tren (ön + yan yüz,
  /// tavan, camlar, farlar), uzakta ikinci tren, kenarda direkler ve paralar.
  void _subway(Canvas canvas, Size s) {
    final vp = Offset(s.width * 0.62, -s.height * 0.10);
    const edges = [-0.30, 0.18, 0.62, 1.06, 1.50];
    Offset along(double fx, double t) =>
        Offset.lerp(Offset(s.width * fx, s.height), vp, t)!;
    // Perspektif: t'de ölçek (1 = en ön).
    double scale(double t) => 1 - t;

    // Bir şeritteki trenin parçaları: ön yüz, yan yüz (ufka doğru), tavan.
    ({Path body, Rect front, Path side, Path roof}) train(
        int lane, double t, double length) {
      final l = along(edges[lane], t), r = along(edges[lane + 1], t);
      final w = (r.dx - l.dx) * 0.86, h = w * 1.08;
      final front = Rect.fromLTWH(l.dx + (r.dx - l.dx) * 0.07, l.dy - h, w, h);
      // Arka uç: aynı şeridin daha uzak noktası.
      final t2 = t + length * (1 - t);
      final k = scale(t2) / scale(t);
      Offset back(Offset p) => vp + (p - vp) * k;
      final side = front.center.dx < vp.dx
          ? (Path()
            ..moveTo(front.right, front.bottom)
            ..lineTo(front.right, front.top + h * 0.12)
            ..lineTo(back(Offset(front.right, front.top + h * 0.12)).dx,
                back(Offset(front.right, front.top + h * 0.12)).dy)
            ..lineTo(back(front.bottomRight).dx, back(front.bottomRight).dy)
            ..close())
          : (Path()
            ..moveTo(front.left, front.bottom)
            ..lineTo(front.left, front.top + h * 0.12)
            ..lineTo(back(Offset(front.left, front.top + h * 0.12)).dx,
                back(Offset(front.left, front.top + h * 0.12)).dy)
            ..lineTo(back(front.bottomLeft).dx, back(front.bottomLeft).dy)
            ..close());
      final roof = Path()
        ..moveTo(front.left + w * 0.08, front.top + h * 0.04)
        ..lineTo(front.right - w * 0.08, front.top + h * 0.04)
        ..lineTo(back(Offset(front.right - w * 0.08, front.top)).dx,
            back(Offset(front.right - w * 0.08, front.top)).dy)
        ..lineTo(back(Offset(front.left + w * 0.08, front.top)).dx,
            back(Offset(front.left + w * 0.08, front.top)).dy)
        ..close();
      final body = Path()
        ..addRRect(RRect.fromRectAndCorners(front,
            topLeft: Radius.circular(w * 0.2),
            topRight: Radius.circular(w * 0.2)))
        ..addPath(side, Offset.zero)
        ..addPath(roof, Offset.zero);
      return (body: body, front: front, side: side, roof: roof);
    }

    final near = train(2, 0.34, 0.55);
    final far = train(1, 0.66, 0.5);

    // 1) Zemin çizgileri: trenlerin kapladığı yer oyulur (raylar arkada kalır).
    canvas.save();
    canvas.clipPath(Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & s),
        Path.combine(PathOperation.union, near.body, far.body)));
    // Şerit aralarındaki taş zemin (çok hafif).
    for (var i = 0; i < edges.length - 1; i++) {
      final a = edges[i], b = edges[i + 1];
      final bed = Path()
        ..moveTo(along(a + (b - a) * 0.12, 0).dx, s.height)
        ..lineTo(along(b - (b - a) * 0.12, 0).dx, s.height)
        ..lineTo(vp.dx, vp.dy)
        ..close();
      canvas.drawPath(bed, _shade(0.06));
    }
    // Traversler: ufka yaklaştıkça sıklaşır ve incelir.
    for (var k = 0; k < 16; k++) {
      final t = 1 - math.pow(0.86, k).toDouble();
      final y = along(0, t).dy;
      if (y <= 0) break;
      for (var i = 0; i < edges.length - 1; i++) {
        final a = edges[i], b = edges[i + 1];
        final l = along(a + (b - a) * 0.16, t),
            r = along(b - (b - a) * 0.16, t);
        canvas.drawLine(l, r, _line(0.09 * (1 - t * 0.6), 4.5 * scale(t)));
      }
    }
    // Raylar: her şeritte iki ray; önde kalın.
    for (var i = 0; i < edges.length - 1; i++) {
      final a = edges[i], b = edges[i + 1];
      for (final f in [a + (b - a) * 0.28, a + (b - a) * 0.72]) {
        final rail = Path()
          ..moveTo(along(f, 0).dx - 1.6, s.height)
          ..lineTo(along(f, 0).dx + 1.6, s.height)
          ..lineTo(vp.dx, vp.dy)
          ..close();
        canvas.drawPath(rail, _white(0.13));
      }
    }
    // Yol kenarı direkleri (sağda, ufka doğru).
    for (var k = 0; k < 5; k++) {
      final t = 0.08 + k * 0.17;
      final base = along(edges.last - 0.08, t);
      final h = s.height * 0.62 * scale(t);
      canvas.drawLine(
          base, base - Offset(0, h), _line(0.10, 3 * scale(t) + 0.6));
      canvas.drawLine(base - Offset(0, h), base - Offset(h * 0.35, h),
          _line(0.08, 2 * scale(t) + 0.5));
    }
    canvas.restore();

    // 2) Trenler: önce uzaktaki.
    void drawTrain(
        ({Path body, Rect front, Path side, Path roof}) tr, double a) {
      final f = tr.front, w = f.width, h = f.height;
      canvas.drawPath(tr.side, _white(a * 0.65));
      canvas.drawPath(tr.roof, _white(a * 0.9));
      final face = RRect.fromRectAndCorners(f,
          topLeft: Radius.circular(w * 0.2),
          topRight: Radius.circular(w * 0.2));
      canvas.drawRRect(face, _white(a));
      // Ön cam (iki parça) ve orta kolon.
      final glass =
          Rect.fromLTWH(f.left + w * 0.1, f.top + h * 0.13, w * 0.8, h * 0.30);
      canvas.drawRRect(
          RRect.fromRectAndRadius(glass, Radius.circular(w * 0.08)),
          _shade(0.16));
      canvas.drawRect(
          Rect.fromCenter(
              center: glass.center, width: w * 0.06, height: glass.height),
          _white(a * 0.8));
      // Cam parlaması.
      canvas.drawLine(glass.topLeft + Offset(w * 0.08, h * 0.22),
          glass.topLeft + Offset(w * 0.2, h * 0.04), _line(a * 0.8, w * 0.03));
      // Hat tabelası, farlar, tampon.
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(
                  f.left + w * 0.3, f.top + h * 0.03, w * 0.4, h * 0.07),
              Radius.circular(w * 0.03)),
          _shade(0.12));
      for (final fx in [0.2, 0.8]) {
        final c = Offset(f.left + w * fx, f.top + h * 0.62);
        canvas.drawCircle(c, w * 0.08, _shade(0.10));
        canvas.drawCircle(c, w * 0.05, _white(a * 1.4));
      }
      canvas.drawRect(
          Rect.fromLTWH(f.left + w * 0.05, f.top + h * 0.78, w * 0.9, h * 0.06),
          _shade(0.12));
      canvas.drawRect(
          Rect.fromLTWH(
              f.left - w * 0.02, f.bottom - h * 0.08, w * 1.04, h * 0.08),
          _shade(0.16));
    }

    drawTrain(far, 0.09);
    drawTrain(near, 0.12);

    // 3) Sol şeritte paralar (en önde).
    for (var k = 0; k < 3; k++) {
      final t = 0.10 + k * 0.17;
      final c = along((edges[1] + edges[2]) / 2, t) -
          Offset(0, s.height * 0.10 * scale(t));
      final rr = s.width * 0.045 * scale(t) + 1;
      canvas.drawCircle(c, rr, _white(0.15));
      canvas.drawCircle(c, rr * 0.55, _shade(0.08));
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
    final cx = s.width * 0.60;
    final pillarW = s.width * 0.10;
    final ringW = s.width * 0.54, ringH = s.width * 0.15;
    final step = s.height * 0.27;
    // Disk: merkezden yay; boşluk dilimi kesik kalır.
    Path disc(Rect oval, double start, double sweep) => Path()
      ..moveTo(oval.center.dx, oval.center.dy)
      ..arcTo(oval, start, sweep, false)
      ..close();
    // Direk diskin ön yarısının arkasında kalır (önden görünmez), arka
    // yarısının önünde durur: diskler çizildikten sonra, ön yarılar oyularak.
    final hidden = Path();
    var k = 0;
    for (var y = s.height * 0.10; y < s.height + ringH; y += step, k++) {
      hidden.addRect(Rect.fromLTRB(
          cx - pillarW, y, cx + pillarW, y + ringH / 2 + ringH * 0.24));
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
    canvas.save();
    canvas.clipPath(Path.combine(
        PathOperation.difference, Path()..addRect(Offset.zero & s), hidden));
    canvas.drawRect(
        Rect.fromLTWH(cx - pillarW / 2, 0, pillarW, s.height), _white(0.09));
    canvas.drawRect(Rect.fromLTWH(cx - pillarW / 2, 0, pillarW * 0.3, s.height),
        _white(0.06));
    canvas.restore();
    // Yumak ve sıçrama izleri.
    final r = s.height * 0.07;
    final ball = Offset(
        cx - ringW * 0.26, s.height * 0.10 + step - ringH * 0.2 - r * 2.6);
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
