import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/utils/pixel_canvas.dart';
import '../../core/widgets/pixel_text.dart';

/// Presentation only: ranks never change the scoring or block generator.
class BlockCelebrationData {
  final String title;
  final int combo, points;
  final Color color;
  final bool legendary;
  const BlockCelebrationData(this.title, this.combo, this.points, this.color,
      {this.legendary = false});

  factory BlockCelebrationData.forClear(
      {required int combo,
      required int lines,
      required int points,
      required bool allClear}) {
    if (combo >= 6 || lines >= 4) {
      return BlockCelebrationData('SSS', combo, points, const Color(0xFFFFD568),
          legendary: true);
    }
    if (allClear) {
      return BlockCelebrationData(
          'PERFECT!', combo, points, const Color(0xFF80F8EE));
    }
    if (combo >= 4 || lines >= 3) {
      return BlockCelebrationData(
          'SUPER!', combo, points, const Color(0xFFCFA0FF));
    }
    return BlockCelebrationData(
        'COMBO!', combo, points, const Color(0xFF8CCBFF));
  }
}

/// Paint-only celebration. It never intercepts a drag or locks the game.
class BlockCelebration extends StatefulWidget {
  final BlockCelebrationData data;
  final bool compact;
  const BlockCelebration({super.key, required this.data, this.compact = false});
  @override
  State<BlockCelebration> createState() => _BlockCelebrationState();
}

class _BlockCelebrationState extends State<BlockCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  // Görüntü ~30 kare/sn değişir; ekran 60/120 Hz yenilense de yalnız kare
  // değişince yeniden çizilir.
  final _frame = ValueNotifier<int>(0);
  // Görüntüler (levha, ısıtılmamış harfler) hazır olunca yeniden çizdirir.
  final _ready = ValueNotifier<int>(0);
  bool _finished = false;
  _CelebrationPainter? _painter;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700))
      ..addListener(() => _frame.value =
          _CelebrationPainter.frameAt(_controller.value, _controller.duration!))
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _finished = true);
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _painter?.dispose();
    _frame.dispose();
    _ready.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      _painter?.dispose();
      _painter = null;
      return const SizedBox.shrink();
    }
    final reduced = MediaQuery.disableAnimationsOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    if (_painter == null ||
        _painter!.data != widget.data ||
        _painter!.compact != widget.compact ||
        _painter!.reducedMotion != reduced ||
        _painter!.dpr != dpr) {
      _painter?.dispose();
      _painter = _CelebrationPainter(_controller, _frame, _ready, widget.data,
          reducedMotion: reduced,
          compact: widget.compact,
          dpr: dpr,
          duration: _controller.duration!);
    }
    return IgnorePointer(
        child: Semantics(
      label:
          '${widget.data.title}, kombo ${widget.data.combo}, ${widget.data.points} puan',
      child: RepaintBoundary(
          child: CustomPaint(
        painter: _painter,
        child: const SizedBox.expand(),
      )),
    ));
  }
}

// Ödül yazısı harflerinin görüntüleri (1 kare = 1 piksel), kutlamalar ve
// oyunlar arası paylaşılır: başlıklar az ve sabit (COMBO!, SUPER!,
// PERFECT!, SSS ve gökkuşağı tonları).
final Map<String, ui.Image> _letterImages = {};
final Map<String, Future<void>> _letterBaking = {};

const _rainbow = [
  Color(0xFFFFD568),
  Color(0xFFFF7EB6),
  Color(0xFF80F8EE),
];

PixelTextLayout _titleLayout(BlockCelebrationData data) =>
    PixelTextLayout(data.title, color: data.color);

String _letterKey(BlockCelebrationData data, int letter, int tint) =>
    '${data.title}|${data.color.toARGB32()}|$letter|$tint';

Future<void>? _bakeLetter(
    PixelTextLayout title, String key, int letter, int tint) {
  if (_letterImages.containsKey(key)) return null;
  return _letterBaking[key] ??= title
      .letterPixels(letter, tint: tint < 0 ? null : _rainbow[tint])
      .toImage()
      .then((image) {
    _letterImages[key] = image;
    _letterBaking.remove(key);
  });
}

/// Bütün ödül yazılarının harflerini önceden hazırlar (bkz. `warmGameArt`):
/// ilk kutlama da takılmadan oynar.
Future<void> warmCelebrationLetters() async {
  for (final data in [
    BlockCelebrationData.forClear(
        combo: 6, lines: 4, points: 0, allClear: false),
    BlockCelebrationData.forClear(
        combo: 1, lines: 1, points: 0, allClear: true),
    BlockCelebrationData.forClear(
        combo: 4, lines: 1, points: 0, allClear: false),
    BlockCelebrationData.forClear(
        combo: 1, lines: 1, points: 0, allClear: false),
  ]) {
    final title = _titleLayout(data);
    for (var i = 0; i < title.letterCount; i++) {
      for (final tint in data.legendary ? const [-1, 0, 1, 2] : const [-1]) {
        await _bakeLetter(title, _letterKey(data, i, tint), i, tint);
      }
    }
  }
}

/// Piksel-art ödül yazısı. Hareket 30 kare/sn adımlarla ilerler (retro
/// his): basamaklı büyüme, harf dalgası, kare parçacıklar, kırpışan
/// yıldızlar ve sonunda yanıp sönerek kaybolma.
class _CelebrationPainter extends CustomPainter {
  final Animation<double> animation;
  final ValueListenable<int> frames;
  final ValueNotifier<int> ready;
  final BlockCelebrationData data;
  final bool reducedMotion, compact;
  final double dpr;
  final Duration duration;
  late final PixelTextLayout _title, _combo, _points;
  late final bool _perfect = data.title == 'PERFECT!';
  late final bool _wave = data.legendary || data.title == 'SUPER!';
  _CelebrationPainter(this.animation, this.frames, this.ready, this.data,
      {required this.reducedMotion,
      required this.compact,
      required this.dpr,
      required this.duration})
      : super(
            repaint:
                reducedMotion ? ready : Listenable.merge([frames, ready])) {
    _title = _titleLayout(data);
    _combo = PixelTextLayout('KOMBO ×${data.combo}', color: data.color);
    _points = PixelTextLayout('+${data.points}', color: _gold);
    // Levha (kombo ve puan her seferinde farklı) işlemcide üretilir; ilk
    // kare(ler)de görünmez, hazır olunca [ready] yeniden çizdirir.
    _platePixels().toImage().then((image) {
      if (_disposed) {
        image.dispose();
      } else {
        _plateImage = image;
        ready.value++;
      }
    });
  }

  static const _gold = Color(0xFFFFD568);
  static const _plate = Color(0xFF162645);
  // Basamaklı giriş: küçük → taşkın → yerine otur (kare kare).
  static const _pop = [0.6, 1.1, 1.0];

  static int frameAt(double t, Duration duration) =>
      (t * duration.inMilliseconds / 33).floor(); // ~30 kare/sn

  // Yazı ve levha bir kez 1 kare = 1 piksel görüntüye çizilir; her karede
  // yalnız bu görüntüler en-yakın-komşu büyütülerek kopyalanır (yüzlerce
  // küçük karelik yolu yeniden çizmek iPhone'da sarsıntıyla birlikte
  // takılmaya yol açıyordu). Görüntüler işlemcide üretilir: toImageSync
  // CanvasKit'te her çağrıda GPU'yu bekletiyordu (ilk kutlamada takılma).
  ui.Image? _plateImage;
  bool _disposed = false;
  final _imagePaint = Paint()..filterQuality = FilterQuality.none;

  void dispose() {
    _disposed = true;
    _plateImage?.dispose();
    _plateImage = null;
  }

  /// [tint] -1: harfin kendi rengi, 0..2: SSS'in gökkuşağı renkleri.
  /// Isıtılmamışsa null döner ve arkada hazırlanır.
  ui.Image? _letter(int i, int tint) {
    final key = _letterKey(data, i, tint);
    final image = _letterImages[key];
    if (image != null) return image;
    _bakeLetter(_title, key, i, tint)?.then((_) {
      if (!_disposed) ready.value++;
    });
    return null;
  }

  void _image(Canvas canvas, ui.Image image, Offset at, double unit) {
    canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        at & Size(image.width * unit, image.height * unit),
        _imagePaint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = reducedMotion ? 1.0 : animation.value;
    final frame = reducedMotion ? 999 : frameAt(t, duration);
    // Son %30'da yanıp sönerek çıkar; piksel oyunlarında solma olmaz.
    if (!reducedMotion && t >= 1) return;
    if (!reducedMotion && t > .7 && frame.isOdd) return;

    final titlePx = max(
        2.0,
        min(size.width * .55 / _title.width, data.legendary ? 6.0 : 4.0)
                .floorToDouble() *
            (compact ? 1 : 1.5));
    final plateUnits = _combo.width + 3 + _points.width + 4;
    final detailPx =
        max(1.0, min(2.0, (size.width * .82 / plateUnits).floorToDouble()));
    final titleW = _title.width * titlePx,
        titleH = PixelTextLayout.height * titlePx;
    final plateW = plateUnits * detailPx, plateH = 14 * detailPx;
    final badgeH = titleH + 2 * detailPx + plateH;
    final rise = reducedMotion ? 0.0 : min(frame ~/ 5, 3) * titlePx * .5;
    final cy = (size.height * (compact ? .2 : .42) - rise)
        .clamp(badgeH / 2 + 4, max(badgeH / 2 + 4, size.height - badgeH / 2));
    final center = Offset((size.width / 2).roundToDouble(), cy.roundToDouble());

    if (!reducedMotion) {
      _flash(canvas, size, frame);
      _burst(canvas, center, size, t, titlePx);
    }

    final scale = reducedMotion ? 1.0 : _pop[min(frame, _pop.length - 1)];
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    final top = (-badgeH / 2).roundToDouble();
    final left = (-titleW / 2).roundToDouble();
    for (var i = 0; i < _title.letterCount; i++) {
      final lift = _wave && !reducedMotion && sin(frame * .7 - i * 1.3) > .2;
      final tint = data.legendary && !reducedMotion
          ? (i + frame ~/ 4) % _rainbow.length
          : -1;
      final at = Offset(left + _title.letterBox(i).left * titlePx,
          top - (lift ? titlePx : 0));
      final image = _letter(i, tint);
      if (image != null) {
        _image(canvas, image, at, titlePx);
      } else {
        _title.paintLetter(canvas, i, at, titlePx,
            tint: tint < 0 ? null : _rainbow[tint]);
      }
    }
    final plateAt =
        Offset((-plateW / 2).roundToDouble(), top + titleH + 2 * detailPx);
    final plate = _plateImage;
    if (plate != null) {
      _image(canvas, plate, plateAt, detailPx);
    } else {
      // Görüntü bir-iki kare sonra hazır olur; o arada levha doğrudan çizilir.
      _paintPlate(canvas, plateAt, detailPx);
    }
    canvas.restore();

    if (!reducedMotion) {
      _sparkles(canvas, center, max(titleW, plateW) + titlePx * 2, badgeH,
          frame, max(2, titlePx * .5));
    }
  }

  /// Çentikli köşeli piksel levha: "KOMBO ×N  +puan" (1 kare = 1 piksel;
  /// sağ ve altta 1 karelik gölge).
  PixelCanvas _platePixels() {
    final c = PixelCanvas(_combo.width + 3 + _points.width + 4 + 1, 15);
    _plateShapes(c.fillRect);
    _combo.paintPixels(c, 2, 2);
    _points.paintPixels(c, 2 + _combo.width + 3, 2);
    return c;
  }

  /// [_platePixels] ile aynı levha, doğrudan tuvale ([at] sol üst köşe).
  void _paintPlate(Canvas canvas, Offset at, double unit) {
    final paint = Paint()..isAntiAlias = false;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(unit);
    _plateShapes((r, color) => canvas.drawRect(r, paint..color = color));
    canvas.restore();
    _combo.paint(canvas, at + Offset(2 * unit, 2 * unit), unit);
    _points.paint(
        canvas, at + Offset((2 + _combo.width + 3) * unit, 2 * unit), unit);
  }

  /// Levhanın gövdesi (yazısız), 1 kare = 1 birim.
  void _plateShapes(void Function(Rect rect, Color color) fill) {
    final w = _combo.width + 3 + _points.width + 4;
    void notched(Rect r, Color color) {
      fill(Rect.fromLTRB(r.left + 1, r.top, r.right - 1, r.bottom), color);
      fill(Rect.fromLTRB(r.left, r.top + 1, r.right, r.bottom - 1), color);
    }

    final outer = Rect.fromLTWH(0, 0, w.toDouble(), 14);
    notched(outer.shift(const Offset(1, 1)), const Color(0xFF070B18));
    notched(outer, Color.lerp(data.color, const Color(0xFF000000), .35)!);
    final inner = outer.deflate(1);
    notched(inner, _plate);
    fill(Rect.fromLTWH(inner.left + 1, inner.top, inner.width - 2, 1),
        Color.lerp(_plate, data.color, .22)!);
  }

  /// Büyük anlarda tahtayı bir an renge boyar (2-3 kare).
  void _flash(Canvas canvas, Size size, int frame) {
    if (!(data.legendary || _perfect) || frame > 1) return;
    final alpha = const [.26, .14, .05][frame];
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..color = Color.lerp(data.color, const Color(0xFFFFFFFF), .5)!
              .withValues(alpha: alpha));
  }

  /// Merkezden saçılan kare parçacıklar + genişleyen piksel elmas halka.
  void _burst(Canvas canvas, Offset c, Size size, double t, double titlePx) {
    final cell = max(2.0, (titlePx * .6).roundToDouble());
    final reach = size.width * (compact ? .3 : .36);
    final paint = Paint()..isAntiAlias = false;
    Offset snap(Offset p) => Offset((p.dx / cell).roundToDouble() * cell,
        (p.dy / cell).roundToDouble() * cell);

    // Halka: elmasın kenarları boyunca aralıklı kareler.
    final ringT = (t / .35).clamp(0.0, 1.0);
    if (ringT < 1) {
      final r = reach * .3 + reach * .7 * Curves.easeOut.transform(ringT);
      final steps = max(8, (r / cell / 1.5).floor());
      paint.color = data.color.withValues(alpha: 1 - ringT * .6);
      for (var side = 0; side < 4; side++) {
        final a = side * pi / 2, b = a + pi / 2;
        for (var k = 0; k < steps; k += 2) {
          final f = k / steps;
          final p = c +
              Offset(cos(a) * (1 - f) + cos(b) * f,
                      sin(a) * (1 - f) + sin(b) * f) *
                  r;
          canvas.drawRect(snap(p) & Size(cell, cell), paint);
        }
      }
    }

    final count = data.legendary ? 18 : (_perfect ? 14 : 10);
    for (var i = 0; i < count; i++) {
      final life = .5 + (i % 4) * .1;
      final lt = t / life;
      if (lt >= 1 || (lt > .75 && (t * 60).floor().isOdd)) continue;
      final angle = i * 2 * pi / count + (i * 0.37) % .5;
      final dist =
          reach * (.45 + (i * 7 % 5) * .12) * Curves.easeOutCubic.transform(lt);
      final p = c +
          Offset(cos(angle) * dist, sin(angle) * dist + reach * .35 * lt * lt);
      final s = cell * (i % 3 == 0 ? 2 : 1);
      paint.color = switch (i % 3) {
        0 => const Color(0xFFFFFFFF),
        1 => data.color,
        _ => data.legendary ? _gold : Color.lerp(data.color, _plate, .3)!,
      };
      canvas.drawRect(snap(p) & Size(s, s), paint);
    }
  }

  /// Yazının çevresinde sırayla kırpışan artı biçimli yıldızlar.
  void _sparkles(
      Canvas canvas, Offset c, double w, double h, int frame, double u) {
    final paint = Paint()
      ..isAntiAlias = false
      ..color = const Color(0xFFFFFFFF);
    final count = data.legendary ? 6 : 4;
    for (var i = 0; i < count; i++) {
      final phase = (frame + i * 3) % 8;
      if (phase >= 5) continue;
      final arm = const [0, 1, 2, 1, 0][phase].toDouble();
      final side = i.isEven ? -1 : 1;
      final p = c +
          Offset(side * (w / 2 + u * (2 + (i * 5) % 4)),
              -h / 2 + (i * 0.37 % 1) * h);
      final o = Offset(
          (p.dx / u).roundToDouble() * u, (p.dy / u).roundToDouble() * u);
      canvas.drawRect(o & Size(u, u), paint);
      for (var k = 1; k <= arm; k++) {
        for (final d in const [
          Offset(1, 0),
          Offset(-1, 0),
          Offset(0, 1),
          Offset(0, -1)
        ]) {
          canvas.drawRect((o + d * (k * u)) & Size(u, u), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_CelebrationPainter old) =>
      old.data != data ||
      old.reducedMotion != reducedMotion ||
      old.compact != compact ||
      old.dpr != dpr;
}
