import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'butterfly_poem.dart';

/// Buruşuk sarı kâğıda yazılmış şiir.
///
/// Açılışta kâğıt top hâlinde yukarıdan düşer, hafifçe sekip durur, sonra
/// ortadan kenarlara doğru açılarak düzleşir; kırışık izleri kâğıtta kalır.
/// Kâğıt açılınca şiir mürekkep renginde belirir.
class PoemLetter extends StatefulWidget {
  const PoemLetter({
    super.key,
    required this.poem,
    this.lineSize = 19,
    this.maxWidth = 620,
    this.onUnfoldStart,
    this.onOpened,
    this.seed = 5,
  });

  final Poem poem;

  /// Şiir satırlarının yazı boyutu (başlık bunun ~1.4 katı).
  final double lineSize;

  /// Kâğıdın en geniş hali.
  final double maxWidth;

  /// Top açılmaya başladığında bir kez (kâğıt hışırtısı için).
  final VoidCallback? onUnfoldStart;

  /// Kâğıt açılıp şiir tamamen belirdiğinde bir kez.
  final VoidCallback? onOpened;

  /// Kırışık deseninin tohumu.
  final int seed;

  /// Tüm açılış animasyonunun süresi.
  static const Duration duration = Duration(milliseconds: 3200);

  @override
  State<PoemLetter> createState() => _PoemLetterState();
}

class _PoemLetterState extends State<PoemLetter>
    with SingleTickerProviderStateMixin {
  // Zaman çizelgesi (toplam sürenin oranı olarak).
  static const _dropEnd = 0.2; // top düşer
  static const _unfoldStart = 0.27; // kısa duraklama, sonra açılır
  static const _unfoldEnd = 0.8;
  static const _inkStart = 0.74; // mürekkep belirir

  late final AnimationController _c =
      AnimationController(vsync: this, duration: PoemLetter.duration)
        ..addListener(_onTick)
        ..addStatusListener(_onStatus);
  late final PaperMesh _mesh = PaperMesh(seed: widget.seed);
  bool _unfoldNotified = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  void _onTick() {
    if (!_unfoldNotified && _c.value >= _unfoldStart) {
      _unfoldNotified = true;
      widget.onUnfoldStart?.call();
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) widget.onOpened?.call();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static double _interval(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  String get _semanticsLabel => [
        widget.poem.title,
        widget.poem.lines.join(' '),
        if (widget.poem.date != null) widget.poem.date!,
      ].join('. ');

  static const _ink = Color(0xFF3B2414);

  Widget _text() {
    final size = widget.lineSize;
    final title = TextStyle(
      fontFamily: 'PixelifySans',
      fontSize: (size * 1.4).clamp(24.0, 36.0),
      letterSpacing: 2,
      color: _ink,
      shadows: const [Shadow(color: Color(0x33000000), blurRadius: 0.6)],
    );
    final line = TextStyle(
      fontFamily: 'PixelifySans',
      fontSize: size,
      height: 1.5,
      color: _ink.withValues(alpha: 0.92),
      shadows: const [Shadow(color: Color(0x22000000), blurRadius: 0.6)],
    );
    final children = <Widget>[
      Text(widget.poem.title, textAlign: TextAlign.center, style: title),
      SizedBox(height: size * 1.3),
    ];
    for (var i = 0; i < widget.poem.stanzas.length; i++) {
      if (i > 0) children.add(SizedBox(height: size * 1.1));
      for (final l in widget.poem.stanzas[i]) {
        children.add(Text(l, style: line));
      }
    }
    final date = widget.poem.date;
    if (date != null) {
      children
        ..add(SizedBox(height: size * 1.2))
        ..add(Text(
          date,
          textAlign: TextAlign.right,
          style: line.copyWith(
            fontSize: size * 0.9,
            color: _ink.withValues(alpha: 0.78),
            letterSpacing: 1,
          ),
        ));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final narrow = MediaQuery.sizeOf(context).width < 420;
    final text = Padding(
      padding: EdgeInsets.fromLTRB(
          narrow ? 24 : 40, narrow ? 30 : 40, narrow ? 22 : 38, 36),
      child: _text(),
    );

    return Semantics(
      label: _semanticsLabel,
      child: ExcludeSemantics(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: widget.maxWidth),
            child: AnimatedBuilder(
              animation: _c,
              child: text,
              builder: (context, child) {
                final t = _c.value;
                // Düşüş: yukarıdan gelir, iner ve hafifçe seker.
                final drop = _interval(t, 0, _dropEnd);
                final fall = Curves.bounceOut.transform(drop);
                final dy = -(screenH * 0.75) * (1 - fall);
                // Top düşerken döner; açılırken hafif bir eğikliğe yerleşir.
                final unfold = Curves.easeInOutCubic
                    .transform(_interval(t, _unfoldStart, _unfoldEnd));
                final spin = -2.4 * (1 - drop);
                final angle = spin + (-0.35 + 0.335 * unfold) * (drop);
                final ink =
                    Curves.easeOut.transform(_interval(t, _inkStart, 1.0));
                return Transform.translate(
                  offset: Offset(0, dy),
                  child: Transform.rotate(
                    angle: angle,
                    child: CustomPaint(
                      painter:
                          CrumpledPaperPainter(mesh: _mesh, unfold: unfold),
                      child: Opacity(
                        opacity: ink,
                        child: Transform.translate(
                          offset: Offset(0, 6 * (1 - ink)),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Kâğıdın kırışık ağı: düz konumlar, top hâlindeki konumlar, yüz gölgeleri
/// ve kırışık çizgileri. Tohum aynı kaldıkça aynı desen üretilir.
class PaperMesh {
  PaperMesh({int seed = 5, this.cols = 8, this.rows = 11}) {
    final rng = math.Random(seed);
    final n = (cols + 1) * (rows + 1);
    _ballDir = List.generate(n, (_) {
      final a = rng.nextDouble() * math.pi * 2;
      final r = math.sqrt(rng.nextDouble());
      return Offset(math.cos(a) * r, math.sin(a) * r);
    });
    _flatJitter = List.generate(n, (i) {
      final border = _isBorder(i);
      final amp = border ? 1.8 : 0.9;
      return Offset(
          (rng.nextDouble() * 2 - 1) * amp, (rng.nextDouble() * 2 - 1) * amp);
    });
    final triCount = cols * rows * 2;
    _shade = List.generate(triCount, (_) => rng.nextDouble() * 2 - 1);
    _flatShade = List.generate(triCount, (_) => rng.nextDouble() * 2 - 1);
    _creaseWeight = List.generate(_edges.length, (_) => rng.nextDouble());
    _stains = List.generate(
        3,
        (_) => (
              Offset(
                  0.15 + rng.nextDouble() * 0.7, 0.1 + rng.nextDouble() * 0.8),
              0.08 + rng.nextDouble() * 0.12,
            ));
  }

  final int cols;
  final int rows;

  late final List<Offset> _ballDir;
  late final List<Offset> _flatJitter;
  late final List<double> _shade;
  late final List<double> _flatShade;
  late final List<double> _creaseWeight;
  late final List<(Offset, double)> _stains;

  int _vi(int i, int j) => j * (cols + 1) + i;

  bool _isBorder(int v) {
    final i = v % (cols + 1);
    final j = v ~/ (cols + 1);
    return i == 0 || j == 0 || i == cols || j == rows;
  }

  /// Hücre başına iki üçgen; köşegen yönü hücreye göre değişir (daha doğal
  /// kırışık deseni).
  late final List<(int, int, int)> _tris = () {
    final out = <(int, int, int)>[];
    for (var j = 0; j < rows; j++) {
      for (var i = 0; i < cols; i++) {
        final a = _vi(i, j), b = _vi(i + 1, j);
        final c = _vi(i, j + 1), d = _vi(i + 1, j + 1);
        if ((i + j).isEven) {
          out
            ..add((a, b, d))
            ..add((a, d, c));
        } else {
          out
            ..add((a, b, c))
            ..add((b, d, c));
        }
      }
    }
    return out;
  }();

  /// İç kenarlar (kırışık çizgileri bunlar boyunca çizilir).
  late final List<(int, int)> _edges = () {
    final seen = <int>{};
    final out = <(int, int)>[];
    for (final (a, b, c) in _tris) {
      for (final (p, q) in [(a, b), (b, c), (c, a)]) {
        final lo = math.min(p, q), hi = math.max(p, q);
        if (_isBorder(lo) && _isBorder(hi)) {
          // İki ucu da kenarda olan kenar dış çizgidir; atla.
          final li = lo % (cols + 1), lj = lo ~/ (cols + 1);
          final hi2 = hi % (cols + 1), hj = hi ~/ (cols + 1);
          if (li == hi2 || lj == hj) continue;
        }
        if (seen.add(lo * 100000 + hi)) out.add((lo, hi));
      }
    }
    return out;
  }();

  /// Dış çizgi köşe sırası (saat yönünde).
  late final List<int> _outline = [
    for (var i = 0; i <= cols; i++) _vi(i, 0),
    for (var j = 1; j <= rows; j++) _vi(cols, j),
    for (var i = cols - 1; i >= 0; i--) _vi(i, rows),
    for (var j = rows - 1; j >= 1; j--) _vi(0, j),
  ];

  /// [unfold] (0 = top, 1 = açık) anında [size] alanındaki köşe konumları.
  List<Offset> positions(Size size, double unfold) {
    final w = size.width, h = size.height;
    final center = Offset(w / 2, h / 2);
    final halfDiag = math.sqrt(w * w + h * h) / 2;
    final ball = math.min(w, h) * 0.2;
    final out = List<Offset>.filled((cols + 1) * (rows + 1), Offset.zero);
    for (var j = 0; j <= rows; j++) {
      for (var i = 0; i <= cols; i++) {
        final v = _vi(i, j);
        final flat = Offset(w * i / cols, h * j / rows) + _flatJitter[v];
        final rel = flat - center;
        final d = (rel.distance / halfDiag).clamp(0.0, 1.0);
        // Top yuvarlak olsun: kâğıdın en-boy oranından bağımsız yön; kenar
        // noktaları top yüzeyine, içtekiler içe düşer.
        final n = Offset(rel.dx / (w / 2), rel.dy / (h / 2));
        final nd = n.distance;
        final dir = nd < 1e-6 ? Offset.zero : n / nd;
        final r = math.pow((nd / math.sqrt2).clamp(0.0, 1.0), 0.6).toDouble();
        final crumpled =
            center + dir * ball * (0.4 + 0.6 * r) + _ballDir[v] * ball * 0.22;
        // Ortadaki kıvrımlar önce açılır, kenarlar biraz sonra.
        final delay = 0.35 * d;
        final p = ((unfold - delay) / (1 - 0.35)).clamp(0.0, 1.0);
        final e = Curves.easeOutCubic.transform(p);
        out[v] = Offset.lerp(crumpled, flat, e)!;
      }
    }
    return out;
  }

  static const _base = Color(0xFFEFD48E);
  static const _light = Color(0xFFFFF3C9);
  static const _dark = Color(0xFFB98F4A);

  Color _faceColor(int t, double unfold) {
    final amount = _shade[t] * 0.5 * (1 - unfold) + _flatShade[t] * 0.07;
    return amount >= 0
        ? Color.lerp(_base, _light, amount)!
        : Color.lerp(_base, _dark, -amount)!;
  }
}

/// [PaperMesh]'i çizer: gölge, yüzler (drawVertices), kırışık çizgileri,
/// yaşlanma lekeleri ve kenar koyuluğu.
class CrumpledPaperPainter extends CustomPainter {
  CrumpledPaperPainter({required this.mesh, required this.unfold});

  final PaperMesh mesh;
  final double unfold;

  static final Paint _shadow = Paint()
    ..color = const Color(0x73000000)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
  static final Paint _faces = Paint();
  static final Paint _crease = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1;
  static final Paint _creaseLight = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1;
  static final Paint _edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5;
  static final Paint _stain = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final pos = mesh.positions(size, unfold);

    final outline = Path()
      ..addPolygon([for (final v in mesh._outline) pos[v]], true);

    // Yere düşen gölge (top hâlinde daha küçük ve koyu).
    canvas.drawPath(outline.shift(Offset(0, 4 + 4 * unfold)), _shadow);

    // Yüzler: her üçgenin kendi düz rengi (köşeler çoğaltılır).
    final tris = mesh._tris;
    final positions = Float32List(tris.length * 6);
    final colors = Int32List(tris.length * 3);
    for (var t = 0; t < tris.length; t++) {
      final (a, b, c) = tris[t];
      final col = mesh._faceColor(t, unfold).toARGB32();
      var k = t * 6;
      for (final v in [a, b, c]) {
        positions[k++] = pos[v].dx;
        positions[k++] = pos[v].dy;
      }
      colors[t * 3] = col;
      colors[t * 3 + 1] = col;
      colors[t * 3 + 2] = col;
    }
    canvas.drawVertices(
      ui.Vertices.raw(ui.VertexMode.triangles, positions, colors: colors),
      BlendMode.dst,
      _faces,
    );

    // Yaşlanma lekeleri ve kenar koyuluğu açıldıkça belirir.
    if (unfold > 0.3) {
      final k = ((unfold - 0.3) / 0.7).clamp(0.0, 1.0);
      canvas.save();
      canvas.clipPath(outline);
      for (final (c, r) in mesh._stains) {
        final center = Offset(c.dx * size.width, c.dy * size.height);
        final radius = r * size.shortestSide;
        _stain.shader = ui.Gradient.radial(center, radius, [
          Color.fromRGBO(150, 105, 40, 0.10 * k),
          const Color(0x00966928),
        ]);
        canvas.drawCircle(center, radius, _stain);
      }
      _edge.color = Color.fromRGBO(160, 115, 50, 0.45 * k);
      canvas.drawPath(outline, _edge);
      canvas.restore();
    }

    // Kırışık çizgileri: top hâlinde belirgin, açılınca soluk izler kalır.
    final strength = 0.12 + 0.5 * (1 - unfold);
    for (var e = 0; e < mesh._edges.length; e++) {
      final w = mesh._creaseWeight[e];
      if (w < 0.45) continue;
      final (p, q) = mesh._edges[e];
      final alpha = strength * (w - 0.45) / 0.55;
      _crease.color = Color.fromRGBO(120, 85, 35, alpha);
      canvas.drawLine(pos[p], pos[q], _crease);
      _creaseLight.color = Color.fromRGBO(255, 248, 220, alpha * 0.8);
      canvas.drawLine(pos[p] + const Offset(0.8, 0.8),
          pos[q] + const Offset(0.8, 0.8), _creaseLight);
    }
  }

  @override
  bool shouldRepaint(CrumpledPaperPainter old) =>
      old.unfold != unfold || old.mesh != mesh;
}
