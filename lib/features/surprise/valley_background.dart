import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Şiir sayfasının piksel-art vadi arka planı. Ebeveyninin tüm alanını doldurur.
class ValleyBackground extends StatefulWidget {
  const ValleyBackground({super.key, this.animate = true, this.seed = 11});
  final bool animate;
  final int seed;

  @override
  State<ValleyBackground> createState() => _ValleyBackgroundState();
}

class _ValleyBackgroundState extends State<ValleyBackground>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _elapsed = ValueNotifier<double>(0);
  late final _ValleyScene _scene = _ValleyScene(widget.seed);
  Ticker? _ticker;

  void _onTick(Duration elapsed) {
    _elapsed.value = elapsed.inMicroseconds / 1e6;
  }

  void _syncTicker() {
    final disabled = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final shouldRun = widget.animate && !disabled;
    if (shouldRun) {
      _ticker ??= createTicker(_onTick);
      if (!_ticker!.isActive) {
        _ticker!.start();
      }
    } else {
      if (_ticker != null && _ticker!.isActive) {
        _ticker!.stop();
      }
      if (_elapsed.value != 0) {
        _elapsed.value = 0;
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant ValleyBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seed != widget.seed) {
      _scene.updateSeed(widget.seed);
    }
    if (oldWidget.animate != widget.animate) {
      _syncTicker();
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _elapsed.dispose();
    _scene.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox.expand(
        child: CustomPaint(
          painter: _ValleyPainter(
            scene: _scene,
            seed: widget.seed,
            elapsed: _elapsed,
          ),
        ),
      ),
    );
  }
}

/// Gökyüzü bant renkleri (yukarıdan aşağı, derin lacivert → şeftali ufuk).
const List<Color> _kSkyColors = [
  Color(0xFF141A3A),
  Color(0xFF22255A),
  Color(0xFF2B2D6B),
  Color(0xFF43397A),
  Color(0xFF5B4B8A),
  Color(0xFF8A5F9A),
  Color(0xFFB07AA6),
  Color(0xFFE3A3A6),
  Color(0xFFF2B8A0),
];

/// Gökyüzü bantlarının kümülatif bitiş oranları (ufuk yüksekliğine göre).
const List<double> _kSkyStops = [
  0.17,
  0.32,
  0.46,
  0.59,
  0.71,
  0.81,
  0.89,
  0.95,
  1.00,
];

const List<Color> _kStarColors = [
  Color(0xFFFFFFFF),
  Color(0xFFDFF4FF),
  Color(0xFFFFF1C8),
];

const Color _kMoonColor = Color(0xFFFFF4D6);
const Color _kFarHillColor = Color(0xFF3A2F63);
const Color _kMidHillColor = Color(0xFF2A2450);
const Color _kNearHillColor = Color(0xFF1B1838);
const Color _kGrassColor = Color(0xFF26204A);
const Color _kStemColor = Color(0xFF3F4A6B);
const Color _kFireflyColor = Color(0xFFFFF3A0);

const List<Color> _kFlowerColors = [
  Color(0xFFFFB3D1),
  Color(0xFFA7D8F5),
  Color(0xFFFFFFFF),
];

/// Tohumlu yıldız verisi (normalize konum ve parıltı parametreleri).
class _StarSpec {
  const _StarSpec({
    required this.nx,
    required this.ny,
    required this.color,
    required this.isPlus,
    required this.omega,
    required this.phase,
  });

  final double nx;
  final double ny;
  final Color color;
  final bool isPlus;
  final double omega;
  final double phase;
}

/// Boyuta göre piksel ızgarasına oturtulmuş yıldız.
class _PlacedStar {
  const _PlacedStar({
    required this.gx,
    required this.gy,
    required this.color,
    required this.isPlus,
    required this.omega,
    required this.phase,
  });

  final int gx;
  final int gy;
  final Color color;
  final bool isPlus;
  final double omega;
  final double phase;
}

/// Ateş böceği yörünge ve nefes alma parametreleri.
class _FireflySpec {
  const _FireflySpec({
    required this.nx,
    required this.ny,
    required this.ampX,
    required this.ampY,
    required this.wx,
    required this.wy,
    required this.phaseX,
    required this.phaseY,
    required this.breathOmega,
    required this.breathPhase,
    required this.largeHalo,
  });

  final double nx;
  final double ny;
  final double ampX;
  final double ampY;
  final double wx;
  final double wy;
  final double phaseX;
  final double phaseY;
  final double breathOmega;
  final double breathPhase;
  final bool largeHalo;
}

/// Belirli aralıklarla tekrarlanan kayan yıldız slotu.
class _ShootingStarSlot {
  const _ShootingStarSlot({
    required this.offsetSeconds,
    required this.nx,
    required this.ny,
    required this.dirX,
    required this.dirY,
    required this.travelArtPx,
    required this.tailLen,
  });

  final double offsetSeconds;
  final double nx;
  final double ny;
  final double dirX;
  final double dirY;
  final double travelArtPx;
  final int tailLen;
}

/// Statik piksel-art önbelleğini ve animasyon verilerini tutan sahne durumu.
class _ValleyScene {
  _ValleyScene(this._seed) {
    _generateSeedData();
  }

  static const int _starCount = 70;
  static const int _plusStarCount = 8;
  static const int _fireflyCount = 12;
  static const int _shootingSlotCount = 16;
  static const double _shootingDuration = 0.8;

  int _seed;
  Size _cachedSize = Size.zero;
  double _px = 2;
  int _cols = 0;
  int _rows = 0;
  int _moonX = 0;
  int _moonY = 0;

  ui.Picture? _staticPicture;
  List<int> _farHillRows = const [];
  List<_PlacedStar> _placedStars = const [];

  late List<_StarSpec> _starSpecs;
  late List<_FireflySpec> _fireflies;
  late List<_ShootingStarSlot> _shootingSlots;
  late double _firstShootingAt;
  late double _shootingCycleDuration;

  final Paint _paint = Paint()..isAntiAlias = false;

  void updateSeed(int seed) {
    if (_seed == seed) return;
    _seed = seed;
    _invalidateCache();
    _generateSeedData();
  }

  void _invalidateCache() {
    _staticPicture?.dispose();
    _staticPicture = null;
    _cachedSize = Size.zero;
  }

  void dispose() {
    _invalidateCache();
  }

  void _generateSeedData() {
    final rng = Random(_seed * 7919 + 31);

    // Yıldızlar: gökyüzünün üst %60'ı (ufuk ~%70 → ekranın üst ~%42'si).
    _starSpecs = List.generate(_starCount, (i) {
      final isPlus = i < _plusStarCount;
      final period = 2.0 + rng.nextDouble() * 3.0; // 2–5 sn
      // Üst kısımda biraz daha yoğun, ufka doğru seyrekleşen dağılım.
      final nyRaw = rng.nextDouble();
      final ny = 0.02 + pow(nyRaw, 1.15).toDouble() * 0.40;
      return _StarSpec(
        nx: 0.02 + rng.nextDouble() * 0.96,
        ny: ny,
        color: _kStarColors[rng.nextInt(_kStarColors.length)],
        isPlus: isPlus,
        omega: (2 * pi) / period,
        phase: rng.nextDouble() * 2 * pi,
      );
    });

    // Ateş böcekleri: alt yarıda, 8–20 px/sn yavaş sinüs yörüngeleri.
    _fireflies = List.generate(_fireflyCount, (i) {
      final speed = 8.0 + rng.nextDouble() * 12.0; // 8–20 px/sn
      final ampX = 14.0 + rng.nextDouble() * 20.0;
      final ampY = 8.0 + rng.nextDouble() * 12.0;
      final wx = (speed * 0.84) / ampX;
      final wy = (speed * 0.54) / ampY;
      final breathPeriod = 2.0 + rng.nextDouble() * 2.0; // 2–4 sn
      // Yatayda dengeli dağılsın diye dilimli rastgele yerleştirme.
      final slice = (i + 0.15 + rng.nextDouble() * 0.7) / _fireflyCount;
      return _FireflySpec(
        nx: 0.05 + slice * 0.90,
        ny: 0.54 + rng.nextDouble() * 0.37,
        ampX: ampX,
        ampY: ampY,
        wx: wx,
        wy: wy,
        phaseX: rng.nextDouble() * 2 * pi,
        phaseY: rng.nextDouble() * 2 * pi,
        breathOmega: (2 * pi) / breathPeriod,
        breathPhase: rng.nextDouble() * 2 * pi,
        largeHalo: i.isEven,
      );
    });

    // Kayan yıldızlar: her 9–14 sn'de bir, gökyüzünün üst kısmında çapraz.
    _firstShootingAt = 9.0 + rng.nextDouble() * 5.0;
    final slots = <_ShootingStarSlot>[];
    var offset = 0.0;
    for (var i = 0; i < _shootingSlotCount; i++) {
      final leftToRight = rng.nextBool();
      final angle = 0.34 + rng.nextDouble() * 0.28; // hafif aşağı çapraz
      final dx = (leftToRight ? 1.0 : -1.0) * cos(angle);
      final dy = sin(angle);
      // Ayın (x ≈ %78, y ≈ %14) doğrudan üstünden geçmesin.
      final nx = leftToRight
          ? 0.08 + rng.nextDouble() * 0.42
          : 0.36 + rng.nextDouble() * 0.30;
      final ny = 0.05 + rng.nextDouble() * 0.19;
      slots.add(_ShootingStarSlot(
        offsetSeconds: offset,
        nx: nx,
        ny: ny,
        dirX: dx,
        dirY: dy,
        travelArtPx: 26.0 + rng.nextDouble() * 14.0,
        tailLen: 6 + rng.nextInt(3), // 6–8 piksel
      ));
      offset += 9.0 + rng.nextDouble() * 5.0; // 9–14 sn aralık
    }
    _shootingSlots = slots;
    _shootingCycleDuration = offset;
  }

  /// Boyut değiştiğinde statik katmanları tek bir [ui.Picture] içine kaydeder.
  void ensurePrepared(Size size) {
    if (_staticPicture != null && _cachedSize == size) return;
    _staticPicture?.dispose();
    _staticPicture = null;
    _cachedSize = size;

    _px = max(2.0, (size.width / 180.0).ceilToDouble());
    _cols = max(1, (size.width / _px).ceil());
    _rows = max(1, (size.height / _px).ceil());
    final horizonRow = (_rows * 0.70).round().clamp(1, _rows);

    _moonX = (_cols * 0.78).round().clamp(0, _cols - 1);
    _moonY = (_rows * 0.14).round().clamp(0, _rows - 1);

    final rng = Random(_seed * 31337 + 17);
    final p1 = rng.nextDouble() * 2 * pi;
    final p2 = rng.nextDouble() * 2 * pi;
    final p3 = rng.nextDouble() * 2 * pi;
    final p4 = rng.nextDouble() * 2 * pi;
    final p5 = rng.nextDouble() * 2 * pi;
    final p6 = rng.nextDouble() * 2 * pi;
    final p7 = rng.nextDouble() * 2 * pi;
    final p8 = rng.nextDouble() * 2 * pi;

    // Tepe siluetleri: kenarlarda hafif yüksek, ortada vadi çukuru.
    final farRows = List<int>.filled(_cols, horizonRow);
    final midRows = List<int>.filled(_cols, horizonRow);
    final nearRows = List<int>.filled(_cols, horizonRow);

    for (var gx = 0; gx < _cols; gx++) {
      final u = _cols > 1 ? gx / (_cols - 1) : 0.5;
      final valleyDip = sin(pi * u); // 0 kenarlarda, 1 ortada

      final farFrac = 0.625 +
          0.052 * valleyDip +
          0.022 * sin(2 * pi * u * 1.4 + p1) +
          0.013 * sin(2 * pi * u * 3.1 + p2) +
          0.007 * sin(2 * pi * u * 6.2 + p3);
      farRows[gx] = (_rows * farFrac).round().clamp(0, _rows);

      final midFrac = 0.708 +
          0.048 * valleyDip +
          0.019 * sin(2 * pi * u * 1.7 + p4) +
          0.011 * sin(2 * pi * u * 3.8 + p5) +
          0.006 * sin(2 * pi * u * 7.3 + p6);
      midRows[gx] = (_rows * midFrac).round().clamp(0, _rows);

      final nearFrac = 0.766 +
          0.036 * valleyDip +
          0.013 * sin(2 * pi * u * 1.5 + p7) +
          0.007 * sin(2 * pi * u * 4.3 + p8);
      nearRows[gx] = (_rows * nearFrac).round().clamp(0, _rows);
    }
    _farHillRows = farRows;

    // Yıldızları piksel ızgarasına yerleştir; ay ve tepelerin üstüne gelmesin.
    final placed = <_PlacedStar>[];
    for (final s in _starSpecs) {
      var gx = (s.nx * (_cols - 1)).round().clamp(0, _cols - 1);
      final gy = (s.ny * (_rows - 1)).round().clamp(0, _rows - 1);
      if (_inMoonHalo(gx, gy, 10.5)) {
        gx = (gx - 28 + _cols) % _cols;
      }
      if (_inMoonHalo(gx, gy, 10.5)) continue;
      if (gy >= farRows[gx] - 1) continue;
      placed.add(_PlacedStar(
        gx: gx,
        gy: gy,
        color: s.color,
        isPlus: s.isPlus,
        omega: s.omega,
        phase: s.phase,
      ));
    }
    _placedStars = placed;

    // Statik katmanları kaydet: gökyüzü → ay → uzak/orta/yakın tepeler → çimen → çiçekler.
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.clipRect(Offset.zero & size);

    _drawSky(canvas, size, horizonRow);
    _drawMoon(canvas);
    _drawHill(canvas, farRows, _kFarHillColor);
    _drawHill(canvas, midRows, _kMidHillColor);
    _drawHill(canvas, nearRows, _kNearHillColor);
    _drawGrass(canvas, nearRows, rng);
    _drawFlowers(canvas, nearRows, rng);

    _staticPicture = recorder.endRecording();
  }

  bool _inMoonHalo(int gx, int gy, double radius) {
    final dx = gx - _moonX;
    final dy = gy - _moonY;
    return dx * dx + dy * dy <= radius * radius;
  }

  /// Bantlı gökyüzü ve bant sınırlarında 2×2 Bayer dither geçişleri.
  void _drawSky(Canvas canvas, Size size, int horizonRow) {
    final bandBounds = List<int>.filled(_kSkyColors.length + 1, 0);
    for (var i = 0; i < _kSkyStops.length; i++) {
      bandBounds[i + 1] = (horizonRow * _kSkyStops[i]).round().clamp(0, _rows);
    }

    // Düz bant gövdeleri.
    for (var i = 0; i < _kSkyColors.length; i++) {
      final start = bandBounds[i];
      final end = i == _kSkyColors.length - 1 ? _rows : bandBounds[i + 1];
      if (end <= start) continue;
      _paint.color = _kSkyColors[i];
      canvas.drawRect(
        Rect.fromLTWH(0, start * _px, size.width, (end - start) * _px),
        _paint,
      );
    }

    // Bant sınırlarında 2×2 Bayer ditheri (üst renk A → alt renk B).
    for (var i = 0; i < _kSkyColors.length - 1; i++) {
      final boundary = bandBounds[i + 1];
      final hAbove = boundary - bandBounds[i];
      final hBelow = bandBounds[i + 2] - boundary;
      final halfSpan = min(3, min(hAbove, hBelow) ~/ 2);
      if (halfSpan <= 0) continue;

      final colorA = _kSkyColors[i];
      final colorB = _kSkyColors[i + 1];

      if (halfSpan >= 3) {
        // 6 satırlık tam 2×2 Bayer geçişi: %25 B → %50 B → %75 B.
        _drawDitherRow(canvas, size.width, boundary - 3, colorA, colorB, 1);
        _drawDitherRow(canvas, size.width, boundary - 2, colorA, colorB, 1);
        _drawDitherRow(canvas, size.width, boundary - 1, colorA, colorB, 2);
        _drawDitherRow(canvas, size.width, boundary, colorA, colorB, 2);
        _drawDitherRow(canvas, size.width, boundary + 1, colorA, colorB, 3);
        _drawDitherRow(canvas, size.width, boundary + 2, colorA, colorB, 3);
      } else {
        // Dar bantlarda 2 satırlık dama tahtası (%50 B).
        _drawDitherRow(canvas, size.width, boundary - 1, colorA, colorB, 2);
        _drawDitherRow(canvas, size.width, boundary, colorA, colorB, 2);
      }
    }
  }

  /// 2×2 Bayer matrisi `[[0, 2], [3, 1]]` kullanarak tek satır dither çizer.
  /// [level]: 1 = %25 B, 2 = %50 B, 3 = %75 B.
  void _drawDitherRow(
    Canvas canvas,
    double width,
    int gy,
    Color colorA,
    Color colorB,
    int level,
  ) {
    if (gy < 0 || gy >= _rows) return;
    final y = gy * _px;
    final oddRow = (gy & 1) == 1;

    if (level == 1) {
      // %25 B: taban A, yalnız (x çift, y çift) konumları B.
      _paint.color = colorA;
      canvas.drawRect(Rect.fromLTWH(0, y, width, _px), _paint);
      if (oddRow) return;
      _paint.color = colorB;
      for (var gx = 0; gx < _cols; gx += 2) {
        canvas.drawRect(Rect.fromLTWH(gx * _px, y, _px, _px), _paint);
      }
    } else if (level == 2) {
      // %50 B: taban A, dama tahtası deseninde B.
      _paint.color = colorA;
      canvas.drawRect(Rect.fromLTWH(0, y, width, _px), _paint);
      _paint.color = colorB;
      final startX = oddRow ? 1 : 0;
      for (var gx = startX; gx < _cols; gx += 2) {
        canvas.drawRect(Rect.fromLTWH(gx * _px, y, _px, _px), _paint);
      }
    } else {
      // %75 B: taban B, yalnız (x çift, y tek) konumları A.
      _paint.color = colorB;
      canvas.drawRect(Rect.fromLTWH(0, y, width, _px), _paint);
      if (!oddRow) return;
      _paint.color = colorA;
      for (var gx = 0; gx < _cols; gx += 2) {
        canvas.drawRect(Rect.fromLTWH(gx * _px, y, _px, _px), _paint);
      }
    }
  }

  /// Sağ üstte ~11 sanat pikseli çapında hilal ay ve 2 halkalık dither'lı hale.
  void _drawMoon(Canvas canvas) {
    const outerHaloR2 = 11.2 * 11.2;
    const innerHaloR2 = 8.2 * 8.2;
    const moonR2 = 5.4 * 5.4;
    const biteR2 = 4.65 * 4.65;

    final haloOuterColor = _kMoonColor.withValues(alpha: 0.06);
    final haloInnerColor = _kMoonColor.withValues(alpha: 0.12);

    for (var dy = -12; dy <= 12; dy++) {
      final gy = _moonY + dy;
      if (gy < 0 || gy >= _rows) continue;
      for (var dx = -12; dx <= 12; dx++) {
        final gx = _moonX + dx;
        if (gx < 0 || gx >= _cols) continue;
        final d2 = dx * dx + dy * dy;
        if (d2 > outerHaloR2) continue;

        if (d2 <= moonR2) {
          final bx = dx - 2.3;
          final by = dy + 1.5;
          if (bx * bx + by * by > biteR2) {
            _paint.color = _kMoonColor;
            canvas.drawRect(
              Rect.fromLTWH(gx * _px, gy * _px, _px, _px),
              _paint,
            );
          } else if (((gx + gy) & 1) == 0) {
            // Hilalin karanlık tarafında hafif iç hale devamı.
            _paint.color = haloInnerColor;
            canvas.drawRect(
              Rect.fromLTWH(gx * _px, gy * _px, _px, _px),
              _paint,
            );
          }
        } else if (d2 <= innerHaloR2) {
          // 1. hale halkası: %50 dama tahtası dither.
          if (((gx + gy) & 1) == 0) {
            _paint.color = haloInnerColor;
            canvas.drawRect(
              Rect.fromLTWH(gx * _px, gy * _px, _px, _px),
              _paint,
            );
          }
        } else {
          // 2. hale halkası: %25 seyrek Bayer dither.
          if ((gx & 1) == 0 && (gy & 1) == 0) {
            _paint.color = haloOuterColor;
            canvas.drawRect(
              Rect.fromLTWH(gx * _px, gy * _px, _px, _px),
              _paint,
            );
          }
        }
      }
    }
  }

  /// Sütun sütun piksel-art tepe silueti.
  void _drawHill(Canvas canvas, List<int> ridgeRows, Color color) {
    _paint.color = color;
    for (var gx = 0; gx < _cols; gx++) {
      final topRow = ridgeRows[gx];
      if (topRow >= _rows) continue;
      canvas.drawRect(
        Rect.fromLTWH(gx * _px, topRow * _px, _px, (_rows - topRow) * _px),
        _paint,
      );
    }
  }

  /// Yakın tepelerin üst kenarında 1–3 piksellik dikey çimen tutamları.
  void _drawGrass(Canvas canvas, List<int> nearRows, Random rng) {
    _paint.color = _kGrassColor;
    for (var gx = 0; gx < _cols; gx++) {
      final ridge = nearRows[gx];
      if (ridge <= 0 || ridge >= _rows) continue;
      if (rng.nextDouble() < 0.48) {
        final h = 1 + rng.nextInt(3); // 1–3 sanat pikseli
        final top = max(0, ridge - h);
        canvas.drawRect(
          Rect.fromLTWH(gx * _px, top * _px, _px, (ridge - top) * _px),
          _paint,
        );
      }
      // Tepe kenarının hemen altında hafif doku benekleri.
      if (rng.nextDouble() < 0.14 && ridge + 2 < _rows) {
        final offset = 1 + rng.nextInt(3);
        if (ridge + offset < _rows) {
          canvas.drawRect(
            Rect.fromLTWH(gx * _px, (ridge + offset) * _px, _px, _px),
            _paint,
          );
        }
      }
    }
  }

  /// Yakın tepelerin üst kenarı boyunca ~40 küçük kır çiçeği ve sapları.
  void _drawFlowers(Canvas canvas, List<int> nearRows, Random rng) {
    if (_cols < 3 || _rows < 5) return;
    const flowerCount = 40;
    for (var i = 0; i < flowerCount; i++) {
      final u = (i + 0.15 + rng.nextDouble() * 0.7) / flowerCount;
      final gx = (u * (_cols - 1)).round().clamp(1, _cols - 2);
      final ridge = nearRows[gx];
      if (ridge <= 2 || ridge >= _rows - 2) continue;

      // Çiçek ya sırtın 1–2 piksel üstünde (sapla bağlı) ya da 0–4 piksel altında.
      final hasStem = rng.nextDouble() < 0.65;
      final gy = hasStem
          ? (ridge - 1 - rng.nextInt(2)).clamp(1, _rows - 2)
          : (ridge + rng.nextInt(5)).clamp(1, _rows - 2);

      if (hasStem) {
        _paint.color = _kStemColor;
        final stemBottom = min(_rows - 1, max(gy + 1, ridge));
        canvas.drawRect(
          Rect.fromLTWH(
            gx * _px,
            (gy + 1) * _px,
            _px,
            max(1, stemBottom - gy) * _px,
          ),
          _paint,
        );
      }

      // Renk seçimi: pembe, bebek mavisi, beyaz.
      final roll = rng.nextDouble();
      final color = roll < 0.40
          ? _kFlowerColors[0]
          : roll < 0.76
              ? _kFlowerColors[1]
              : _kFlowerColors[2];
      _paint.color = color;
      canvas.drawRect(Rect.fromLTWH(gx * _px, gy * _px, _px, _px), _paint);

      // Bazı çiçekler 2 piksel genişliğinde.
      if (rng.nextDouble() < 0.42 && gx + 1 < _cols) {
        canvas.drawRect(
          Rect.fromLTWH((gx + 1) * _px, gy * _px, _px, _px),
          _paint,
        );
      }
    }
  }

  /// Her karede statik resmi ve animasyonlu katmanları çizer.
  void paint(Canvas canvas, Size size, double t) {
    if (size.width <= 0 || size.height <= 0) return;
    ensurePrepared(size);

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final pic = _staticPicture;
    if (pic != null) {
      canvas.drawPicture(pic);
    }

    _drawStars(canvas, t);
    _drawShootingStar(canvas, t);
    _drawFireflies(canvas, size, t);

    canvas.restore();
  }

  /// Göz kırpan yıldızlar (çoğu 1 px, ~8 parlak + yıldızı).
  void _drawStars(Canvas canvas, double t) {
    for (final s in _placedStars) {
      final wave = 0.5 + 0.5 * sin(t * s.omega + s.phase);
      final alpha = 0.35 + 0.65 * wave;
      final x = s.gx * _px;
      final y = s.gy * _px;

      _paint.color = s.color.withValues(alpha: alpha);
      canvas.drawRect(Rect.fromLTWH(x, y, _px, _px), _paint);

      if (s.isPlus) {
        _paint.color = s.color.withValues(alpha: alpha * 0.52);
        if (s.gx > 0) {
          canvas.drawRect(Rect.fromLTWH(x - _px, y, _px, _px), _paint);
        }
        if (s.gx + 1 < _cols) {
          canvas.drawRect(Rect.fromLTWH(x + _px, y, _px, _px), _paint);
        }
        if (s.gy > 0) {
          canvas.drawRect(Rect.fromLTWH(x, y - _px, _px, _px), _paint);
        }
        if (s.gy + 1 < _rows) {
          canvas.drawRect(Rect.fromLTWH(x, y + _px, _px, _px), _paint);
        }
      }
    }
  }

  /// Alt yarıda yavaş sinüs yollarında süzülen ateş böcekleri.
  void _drawFireflies(Canvas canvas, Size size, double t) {
    for (final f in _fireflies) {
      final x = f.nx * size.width + f.ampX * sin(t * f.wx + f.phaseX);
      final y = f.ny * size.height + f.ampY * sin(t * f.wy + f.phaseY);
      final gx = (x / _px).round();
      final gy = (y / _px).round();
      if (gx < -1 || gx > _cols || gy < -1 || gy > _rows) continue;

      final breath = 0.5 + 0.5 * sin(t * f.breathOmega + f.breathPhase);
      final haloAlpha = 0.06 + 0.14 * breath;
      final coreAlpha = 0.25 + 0.75 * breath;

      // Düşük alfa 2×2 veya 3×3 piksel hale.
      _paint.color = _kFireflyColor.withValues(alpha: haloAlpha);
      if (f.largeHalo) {
        canvas.drawRect(
          Rect.fromLTWH((gx - 1) * _px, (gy - 1) * _px, 3 * _px, 3 * _px),
          _paint,
        );
      } else {
        canvas.drawRect(
          Rect.fromLTWH(gx * _px, gy * _px, 2 * _px, 2 * _px),
          _paint,
        );
      }

      // 1 piksellik parlak çekirdek.
      _paint.color = _kFireflyColor.withValues(alpha: coreAlpha);
      canvas.drawRect(Rect.fromLTWH(gx * _px, gy * _px, _px, _px), _paint);
    }
  }

  /// Nadir kayan yıldız (her 9–14 sn'de bir, 0.8 sn, 6–8 piksellik solan kuyruk).
  void _drawShootingStar(Canvas canvas, double t) {
    if (t < _firstShootingAt || _shootingCycleDuration <= 0) return;

    final localT = (t - _firstShootingAt) % _shootingCycleDuration;
    _ShootingStarSlot? active;
    double age = 0;
    for (final slot in _shootingSlots) {
      final d = localT - slot.offsetSeconds;
      if (d >= 0 && d <= _shootingDuration) {
        active = slot;
        age = d;
        break;
      }
    }
    if (active == null) return;

    final progress = (age / _shootingDuration).clamp(0.0, 1.0);
    // Yumuşak belirip solma zarfı.
    final env = progress < 0.15
        ? progress / 0.15
        : progress > 0.70
            ? (1.0 - progress) / 0.30
            : 1.0;
    if (env <= 0) return;

    final startGx = active.nx * (_cols - 1);
    final startGy = active.ny * (_rows - 1);
    final headGx = startGx + active.dirX * active.travelArtPx * progress;
    final headGy = startGy + active.dirY * active.travelArtPx * progress;

    var prevGx = -9999;
    var prevGy = -9999;
    for (var step = 0; step < active.tailLen; step++) {
      final gx = (headGx - active.dirX * step).round();
      final gy = (headGy - active.dirY * step).round();
      if (gx == prevGx && gy == prevGy) continue;
      prevGx = gx;
      prevGy = gy;

      if (gx < 0 || gx >= _cols || gy < 0 || gy >= _rows) continue;
      if (gy >= _farHillRows[gx]) continue;
      if (_inMoonHalo(gx, gy, 5.6)) continue;

      final k = 1.0 - (step / active.tailLen);
      final alpha = (env * k * k).clamp(0.0, 1.0);
      final color = step == 0
          ? const Color(0xFFFFFFFF)
          : step <= 2
              ? const Color(0xFFDFF4FF)
              : const Color(0xFFB8D4FF);
      _paint.color = color.withValues(alpha: alpha);
      canvas.drawRect(Rect.fromLTWH(gx * _px, gy * _px, _px, _px), _paint);
    }
  }
}

class _ValleyPainter extends CustomPainter {
  _ValleyPainter({
    required this.scene,
    required this.seed,
    required this.elapsed,
  }) : super(repaint: elapsed);

  final _ValleyScene scene;
  final int seed;
  final ValueNotifier<double> elapsed;

  @override
  void paint(Canvas canvas, Size size) {
    scene.paint(canvas, size, elapsed.value);
  }

  @override
  bool shouldRepaint(covariant _ValleyPainter oldDelegate) {
    return oldDelegate.scene != scene ||
        oldDelegate.seed != seed ||
        oldDelegate.elapsed != elapsed;
  }
}
