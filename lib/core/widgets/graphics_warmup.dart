import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../utils/pixel_canvas.dart';

/// GPU ısıtması (yalnız web).
///
/// Flutter web'in çizim motoru (iPhone'da CanvasKit/WebGL) bir çizim türünü
/// (bulanık gölge, degrade, yumuşatılmış daire, saydam katman, büyütülmüş
/// piksel görüntü, yazı gölgesi…) ilk kez gördüğünde onun GPU programını
/// derler. Safari'de bu derleme o kareyi belirgin biçimde uzatır: oyunlarda
/// efektlerin "ilk seferde bir takılıp sonra düzelmesi" büyük ölçüde budur.
///
/// Bu sarmalayıcı açılıştan kısa süre sonra, uygulamada kullanılan çizim
/// türlerinin örneklerini birkaç karede bir kez çizer: ekranın sol alt
/// köşesindeki 1×1 noktalık alana kırpılmış (iPhone'da yuvarlak ekran
/// köşesinin altında kalır) ve en sonda zemin rengiyle örtülmüş olarak.
/// Programlar ana çizim bağlamında derlendiği için oyunlarda yeniden
/// derlenmez.
class GraphicsWarmup extends StatefulWidget {
  const GraphicsWarmup({
    super.key,
    required this.child,
    this.enabled = kIsWeb,
    this.delay = const Duration(milliseconds: 1500),
  });

  final Widget child;
  final bool enabled;

  /// İlk kare ve yazı tiplerinin ısıtılmasından sonra başlar.
  final Duration delay;

  @override
  State<GraphicsWarmup> createState() => _GraphicsWarmupState();
}

class _GraphicsWarmupState extends State<GraphicsWarmup> {
  /// -1: bekliyor; 0.._WarmupPainter.stages-1: çiziliyor; sonra bitti.
  int _stage = -1;
  Timer? _timer;
  ui.Image? _sprite;

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _timer = Timer(widget.delay, _begin);
  }

  Future<void> _begin() async {
    // Piksel sprite'lar gibi en-yakın-komşu büyütülecek küçük bir görüntü.
    final canvas = PixelCanvas(8, 8);
    for (var i = 0; i < 8; i++) {
      canvas.fillRect(Rect.fromLTWH(i.toDouble(), 0, 1, 8),
          i.isEven ? const Color(0xFFFF80AB) : const Color(0x80FFFFFF));
    }
    _sprite = await canvas.toImage();
    if (mounted) _next();
  }

  void _next() {
    if (!mounted) return;
    setState(() => _stage++);
    if (_stage >= _WarmupPainter.stages) {
      _sprite?.dispose();
      _sprite = null;
      return;
    }
    // Aşamalar arka arkaya iki ağır kare olmasın diye aralıklı.
    _timer = Timer(const Duration(milliseconds: 90), _next);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sprite?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sprite = _sprite;
    final active =
        sprite != null && _stage >= 0 && _stage < _WarmupPainter.stages;
    return Stack(
      fit: StackFit.passthrough,
      alignment: Alignment.topLeft,
      textDirection: TextDirection.ltr,
      children: [
        widget.child,
        if (active)
          Positioned(
            left: 0,
            bottom: 0,
            width: 1,
            height: 1,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: CustomPaint(painter: _WarmupPainter(_stage, sprite)),
              ),
            ),
          ),
      ],
    );
  }
}

class _WarmupPainter extends CustomPainter {
  _WarmupPainter(this.stage, this.sprite);

  static const stages = 6;
  static const _cover = Color(0xFF170B12); // AppTheme.bg

  final int stage;
  final ui.Image sprite;

  // Örnekler gerçek boyutlarında çizilir ama 1×1 alana kırpılır: GPU aynı
  // programı kullanır, yalnız birkaç piksel boyanır.
  static const _box = Rect.fromLTWH(-60, -60, 120, 120);

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.save();
    canvas.clipRect(area);
    switch (stage) {
      case 0:
        _shapes(canvas);
      case 1:
        _gradients(canvas);
      case 2:
        _shadows(canvas);
      case 3:
        _images(canvas);
      case 4:
        _layers(canvas);
      default:
        _text(canvas);
    }
    canvas.restore();
    canvas.drawRect(area, Paint()..color = _cover);
  }

  /// Dolgu/kenar, yumuşatılmış ve yumuşatılmamış temel şekiller; oyun
  /// efektlerindeki ölçekli dikdörtgenler ve renkli köşe dizileri.
  void _shapes(Canvas canvas) {
    final pixel = Paint()..isAntiAlias = false;
    canvas.drawRect(_box, pixel..color = const Color(0xFF1C3153));
    canvas.drawRect(_box, pixel..color = const Color(0x80FFE5A0));
    final smooth = Paint()..color = const Color(0x66C9E2FF);
    canvas.save();
    canvas.scale(1.05, .935);
    canvas.drawRect(_box.deflate(3.5), smooth);
    canvas.drawRect(
        _box.deflate(1.2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = const Color(0x88FFFFFF));
    canvas.restore();
    canvas.drawCircle(Offset.zero, 30, smooth);
    canvas.drawCircle(
        Offset.zero,
        30,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0x99C9E2FF));
    canvas.drawOval(Rect.fromLTWH(-30, -20, 60, 40), smooth);
    final rrect = RRect.fromRectAndRadius(_box, const Radius.circular(12));
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF291521));
    canvas.drawDRRect(
        rrect, rrect.deflate(1.5), Paint()..color = const Color(0xFF48293C));
    canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFFFF80AB));
    final curve = Path()
      ..moveTo(-40, -40)
      ..quadraticBezierTo(30, -50, 40, 10)
      ..cubicTo(20, 40, -20, 40, -40, 10)
      ..close();
    canvas.drawPath(curve, smooth);
    canvas.drawPath(
        curve,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFF2B1220));
    final cells = Path();
    for (var i = -6; i < 6; i++) {
      cells.addRect(Rect.fromLTWH(i * 3.0, i * 2.0, 3, 3));
    }
    canvas.drawPath(cells, pixel..color = const Color(0xFF141B33));
    // Silly Yumak ve Subway'in toplu çizimi (QuadBatch).
    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      Float32List.fromList(
          [-20, -20, 20, -20, 20, 20, -20, -20, 20, 20, -20, 20]),
      colors: Int32List.fromList([
        0xFFE0353F, 0xFFD9B27A, 0xFF2B1220, //
        0xFFE0353F, 0xFF2B1220, 0x80FFFFFF,
      ]),
    );
    canvas.drawVertices(vertices, BlendMode.dst, Paint());
    vertices.dispose();
    // Aşk Bahçesi'nin parçacıkları (kar, ateş böceği, ışıklar): kare noktalar.
    canvas.drawRawPoints(
        ui.PointMode.points,
        Float32List.fromList([-10.5, -10.5, 3.5, 4.5, 12.5, -6.5]),
        Paint()
          ..isAntiAlias = false
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.square
          ..color = const Color(0xFFFFF3A0));
  }

  void _gradients(Canvas canvas) {
    final rrect = RRect.fromRectAndRadius(_box, const Radius.circular(6));
    canvas.drawRRect(
        rrect,
        Paint()
          ..shader = const LinearGradient(
                  colors: [Color(0xFFFF8FB6), Color(0xFFFF5C95)])
              .createShader(_box));
    canvas.drawRect(
        _box,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1E0F18), Color(0xFF12080F)],
          ).createShader(_box));
    canvas.drawRect(
        _box,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.center,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Color(0x99000000)],
          ).createShader(_box));
    canvas.drawRect(
        _box,
        Paint()
          ..shader =
              ui.Gradient.linear(_box.topCenter, _box.bottomCenter, const [
            Color(0xFF2A1430),
            Color(0xFF6E2C5C),
            Color(0xFFB5577E),
            Color(0xFFFFC2D8),
          ], const [
            0,
            .4,
            .8,
            1
          ]));
    canvas.drawCircle(
        Offset.zero,
        50,
        Paint()
          ..shader = const RadialGradient(
                  colors: [Color(0x66FFD568), Color(0x00FFD568)])
              .createShader(_box));
    canvas.drawRect(
        _box,
        Paint()
          ..shader = const RadialGradient(colors: [
            Color(0xFFFFF4C2),
            Color(0x88FF80AB),
            Color(0x00FF80AB),
          ], stops: [
            0,
            .5,
            1
          ]).createShader(_box));
  }

  /// Bulanık gölgeler (BoxShadow), maske bulanıklığı (Block Blast silme
  /// parlaması) ve bulanık yazı gölgesi.
  void _shadows(Canvas canvas) {
    for (final (radius, blur) in const [
      (20.0, 15.0), // kombo rozeti
      (26.0, 28.0), // oyun sonu kartı
      (6.0, 13.0), // joker parlaması
      (18.0, 22.0),
      (12.0, 10.0),
    ]) {
      BoxDecoration(
        color: const Color(0xFF15102E),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(color: const Color(0x66050B16), blurRadius: blur),
        ],
      )
          .createBoxPainter(() {})
          .paint(canvas, _box.topLeft, ImageConfiguration(size: _box.size));
    }
    const BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: Color(0x55FF80AB), blurRadius: 18)],
    )
        .createBoxPainter(() {})
        .paint(canvas, _box.topLeft, ImageConfiguration(size: _box.size));
    final glow = Path()
      ..addRect(const Rect.fromLTWH(-30, -8, 60, 16))
      ..addRect(const Rect.fromLTWH(-8, -30, 16, 60));
    canvas.drawPath(
        glow,
        Paint()
          ..color = const Color(0x6BFFE26A)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    final shadowed = TextPainter(
      text: const TextSpan(
        text: '1513',
        style: TextStyle(
          fontFamily: 'PixelifySans',
          fontSize: 42,
          fontWeight: FontWeight.w900,
          color: Colors.white,
          shadows: [
            Shadow(color: Color(0x40FFD568), blurRadius: 18),
            Shadow(color: Color(0xFF2B1220), blurRadius: 4),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    shadowed.paint(canvas, const Offset(-20, -20));
    shadowed.dispose();
  }

  /// Büyütülmüş piksel görüntüler (yumuşatmasız; saydam, renk filtreli,
  /// aynalı), yumuşak büyütülen fotoğraflar ve yuvarlak kırpılmış resimler.
  void _images(Canvas canvas) {
    final src =
        Rect.fromLTWH(0, 0, sprite.width.toDouble(), sprite.height.toDouble());
    final pixel = Paint()
      ..filterQuality = FilterQuality.none
      ..isAntiAlias = false;
    canvas.drawImageRect(sprite, src, _box, pixel);
    canvas.drawImageRect(
        sprite, src, _box, pixel..color = const Color(0x80FFFFFF));
    canvas.drawImageRect(
        sprite,
        src,
        _box,
        pixel
          ..color = const Color(0xFFFFFFFF)
          ..colorFilter =
              const ColorFilter.mode(Color(0x66B5577E), BlendMode.srcATop));
    canvas.save();
    canvas.scale(-1, 1);
    canvas.drawImageRect(
        sprite, src, _box, Paint()..filterQuality = FilterQuality.none);
    canvas.restore();
    canvas.save();
    canvas.translate(.3, .2);
    canvas.scale(1.7, 1.3);
    canvas.drawImageRect(
        sprite, src, _box, Paint()..filterQuality = FilterQuality.none);
    canvas.restore();
    for (final quality in const [FilterQuality.low, FilterQuality.medium]) {
      canvas.drawImageRect(sprite, src, _box, Paint()..filterQuality = quality);
    }
    // Afiş kartı (köşesi yuvarlak kırpma) ve profil fotoğrafı (daire).
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(_box, const Radius.circular(6)));
    canvas.drawImageRect(
        sprite, src, _box, Paint()..filterQuality = FilterQuality.medium);
    canvas.restore();
    canvas.save();
    canvas.clipPath(Path()..addOval(_box));
    canvas.drawImageRect(
        sprite, src, _box, Paint()..filterQuality = FilterQuality.medium);
    canvas.restore();
  }

  /// Saydam katmanlar (Opacity, solan yazılar) ve renk süzgeçli katman.
  void _layers(Canvas canvas) {
    canvas.saveLayer(_box, Paint()..color = const Color(0x80FFFFFF));
    canvas.drawRRect(
        RRect.fromRectAndRadius(_box, const Radius.circular(4)),
        Paint()
          ..shader = const LinearGradient(
                  colors: [Color(0xFFFF8FB6), Color(0xFFFF5C95)])
              .createShader(_box));
    canvas.drawRect(_box.deflate(20), Paint()..color = const Color(0xFF8CCBFF));
    canvas.restore();
    canvas.saveLayer(
        _box,
        Paint()
          ..colorFilter = const ColorFilter.matrix([
            .33, .59, .11, 0, 0, //
            .33, .59, .11, 0, 0,
            .33, .59, .11, 0, 0,
            0, 0, 0, 1, 0,
          ]));
    canvas.drawCircle(
        Offset.zero, 40, Paint()..color = const Color(0xFFFFD568));
    canvas.restore();
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(_box, const Radius.circular(20)));
    canvas.drawRect(_box, Paint()..color = const Color(0xFF0D1F38));
    canvas.drawCircle(
        Offset.zero, 30, Paint()..color = const Color(0x55FFFFFF));
    canvas.restore();
  }

  /// Uygulamanın yazı tipleri, konturlu oyun yazısı ve emoji.
  void _text(Canvas canvas) {
    for (final span in const [
      TextSpan(
          text: 'İzleme Listemiz 1.513 ×',
          style: TextStyle(fontSize: 14, color: Color(0xFFF8EBF2))),
      TextSpan(
          text: 'KOMBO SÜPER',
          style: TextStyle(
              fontFamily: 'PixelifySans',
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Color(0xFFFFD568))),
      TextSpan(text: '🎬🍿🔥', style: TextStyle(fontSize: 22)),
    ]) {
      final painter = TextPainter(text: span, textDirection: TextDirection.ltr)
        ..layout();
      painter.paint(canvas, const Offset(-8, -8));
      painter.dispose();
    }
    final outlined = TextPainter(
      text: TextSpan(
        text: 'PUAN',
        style: TextStyle(
          fontFamily: 'PixelifySans',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.6
            ..strokeJoin = StrokeJoin.round
            ..color = const Color(0xFF2B1220),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    outlined.paint(canvas, const Offset(-8, -8));
    outlined.dispose();
  }

  @override
  bool shouldRepaint(_WarmupPainter old) =>
      old.stage != stage || old.sprite != sprite;
}
