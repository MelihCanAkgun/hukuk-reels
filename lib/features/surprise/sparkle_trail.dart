import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';

/// Parıltı renk paleti: ağırlıklı beyaz ve mavi tonları, az altın ve pembe.
const Color _kColorWhite = Color(0xFFFFFFFF);
const Color _kColorIceBlue = Color(0xFFDFF4FF);
const Color _kColorBabyBlue = Color(0xFFA7D8F5);
const Color _kColorPaleGold = Color(0xFFFFF1A8);
const Color _kColorSoftPink = Color(0xFFFFD1E8);

/// Tek bir parıltı parçacığı.
class Sparkle {
  Sparkle({
    required this.position,
    required this.velocity,
    required this.born,
    required this.life,
    required this.color,
    required this.shape,
    required this.twinklePhase,
  });

  /// Mantıksal piksel cinsinden ekran koordinatı.
  Offset position;

  /// Saniyede piksel cinsinden hız (px/sn).
  Offset velocity;

  /// Doğduğu an (sn).
  final double born;

  /// Toplam ömür (sn).
  final double life;

  /// Parıltı rengi.
  final Color color;

  /// Parıltı şekli: `0` nokta, `1` artı, `2` yıldız.
  final int shape;

  /// Göz kırpma fazı (`0..1`).
  final double twinklePhase;
}

/// Parıltı izi modeli. Zaman her yerde saniye (`double`).
class SparkleTrail {
  SparkleTrail({
    math.Random? random,
    this.maxSparkles = 90,
    this.emitInterval = 0.035,
  }) : _random = random ?? math.Random();

  static const double _minMoveDistanceSq = 1.5 * 1.5;
  static const double _idleEmitInterval = 0.12;
  static const double _spawnJitter = 6.0;
  static const double _initialSpeedRange = 20.0;
  static const double _gravity = 14.0;
  static const double _dragPerSecond = 0.65;

  final math.Random _random;
  final List<Sparkle> _sparkles = <Sparkle>[];
  late final UnmodifiableListView<Sparkle> _sparklesView =
      UnmodifiableListView<Sparkle>(_sparkles);

  double? _lastEmitTime;
  Offset? _lastEmitSource;

  /// En fazla tutulacak parıltı sayısı; dolunca en eskiler silinir.
  final int maxSparkles;

  /// İki doğum arasındaki en kısa süre (sn).
  final double emitInterval;

  /// Değiştirilemez görünüm.
  List<Sparkle> get sparkles => _sparklesView;

  /// Her karede kelebeğin konumuyla çağrılır. Son doğumdan bu yana en az
  /// [emitInterval] geçtiyse VE kaynak son doğum noktasından > 1.5 px
  /// uzaklaştıysa 1 parıltı doğurur. Kaynak hareketsizse (havada asılı
  /// kalıyorsa) bile en az her 0.12 sn'de bir parıltı doğurur.
  void follow(Offset source, double now) {
    if (_lastEmitTime == null) {
      _emitTrailSparkle(source, now);
      return;
    }

    final elapsed = now - _lastEmitTime!;
    final movedEnough =
        (source - _lastEmitSource!).distanceSquared > _minMoveDistanceSq;
    final idleInterval = math.max(emitInterval, _idleEmitInterval);

    if ((elapsed >= emitInterval && movedEnough) || elapsed >= idleInterval) {
      _emitTrailSparkle(source, now);
    }
  }

  /// Dokunma geri bildirimi: [at] noktasından dışa doğru, eşit açılı (+ küçük
  /// rastgele sapma) [count] parıltı; hız 60–140 px/sn, ömür 0.5–0.9 sn,
  /// ağırlıklı yıldız/artı şekli.
  void burst(Offset at, double now, {int count = 14}) {
    if (count <= 0 || maxSparkles <= 0) return;

    final step = (2 * math.pi) / count;
    final baseAngle = _random.nextDouble() * step;
    final maxJitter = step * 0.25;

    for (var i = 0; i < count; i++) {
      final angle = baseAngle + i * step + _signedRandom() * maxJitter;
      final speed = 60.0 + _random.nextDouble() * 80.0;
      _sparkles.add(
        Sparkle(
          position: at,
          velocity: Offset(math.cos(angle) * speed, math.sin(angle) * speed),
          born: now,
          life: 0.5 + _random.nextDouble() * 0.4,
          color: _pickColor(),
          shape: _pickBurstShape(),
          twinklePhase: _random.nextDouble(),
        ),
      );
    }
    _trimToMax();
  }

  /// Fizik adımı: konum += hız*dt, yerçekimi, sürtünme; ömrü dolanları sil.
  void update(double now, double dt) {
    final step = dt > 0 ? dt : 0.0;
    final drag = step > 0 ? math.pow(_dragPerSecond, step).toDouble() : 1.0;
    final gravityDelta = _gravity * step;

    var write = 0;
    for (var i = 0; i < _sparkles.length; i++) {
      final s = _sparkles[i];
      if (now - s.born >= s.life) continue;

      if (step > 0) {
        final vx = s.velocity.dx * drag;
        final vy = (s.velocity.dy + gravityDelta) * drag;
        s.velocity = Offset(vx, vy);
        s.position = Offset(
          s.position.dx + vx * step,
          s.position.dy + vy * step,
        );
      }

      if (write != i) {
        _sparkles[write] = s;
      }
      write++;
    }
    if (write < _sparkles.length) {
      _sparkles.length = write;
    }
  }

  /// Tüm parıltıları ve doğum geçmişini temizler.
  void clear() {
    _sparkles.clear();
    _lastEmitTime = null;
    _lastEmitSource = null;
  }

  void _emitTrailSparkle(Offset source, double now) {
    _lastEmitTime = now;
    _lastEmitSource = source;
    if (maxSparkles <= 0) return;

    _sparkles.add(
      Sparkle(
        position: Offset(
          source.dx + _signedRandom() * _spawnJitter,
          source.dy + _signedRandom() * _spawnJitter,
        ),
        velocity: Offset(
          _signedRandom() * _initialSpeedRange,
          _signedRandom() * _initialSpeedRange,
        ),
        born: now,
        life: 0.7 + _random.nextDouble() * 0.6,
        color: _pickColor(),
        shape: _pickTrailShape(),
        twinklePhase: _random.nextDouble(),
      ),
    );
    _trimToMax();
  }

  void _trimToMax() {
    if (_sparkles.length > maxSparkles) {
      _sparkles.removeRange(0, _sparkles.length - maxSparkles);
    }
  }

  /// `-1..1` aralığında rastgele değer üretir.
  double _signedRandom() => _random.nextDouble() * 2.0 - 1.0;

  /// Ağırlıklı dağılımla renk seçer: beyaz %35, buz mavisi %25, bebek mavisi
  /// %20, soluk altın %12, yumuşak pembe %8.
  Color _pickColor() {
    final r = _random.nextDouble();
    if (r < 0.35) return _kColorWhite;
    if (r < 0.60) return _kColorIceBlue;
    if (r < 0.80) return _kColorBabyBlue;
    if (r < 0.92) return _kColorPaleGold;
    return _kColorSoftPink;
  }

  /// İz parıltısı şekli: nokta %50, artı %35, yıldız %15.
  int _pickTrailShape() {
    final r = _random.nextDouble();
    if (r < 0.50) return 0;
    if (r < 0.85) return 1;
    return 2;
  }

  /// Patlama parıltısı şekli: ağırlıklı yıldız (%45) ve artı (%40), az nokta (%15).
  int _pickBurstShape() {
    final r = _random.nextDouble();
    if (r < 0.45) return 2;
    if (r < 0.85) return 1;
    return 0;
  }
}

/// Parıltıları çizer. Genelde `repaint:` ile bir [Listenable]'a (ör. Ticker'ı
/// süren bir ValueNotifier) bağlanır; [shouldRepaint] her zaman `true` döner.
class SparkleTrailPainter extends CustomPainter {
  SparkleTrailPainter({
    required this.trail,
    required this.now,
    this.pixelSize = 3.0,
    super.repaint,
  });

  /// Çizilecek parıltı izi modeli.
  final SparkleTrail trail;

  /// Çizim anındaki zaman (sn) — yaş ve alfa hesabı için.
  final double now;

  /// Tek piksel karenin mantıksal kenar uzunluğu.
  final double pixelSize;

  static const double _minAlpha = 0.02;
  static const double _twoPi = 2.0 * math.pi;

  // Her karede yeni Paint üretmemek için paylaşılan piksel fırçası.
  static final Paint _paint = Paint()..isAntiAlias = false;

  @override
  void paint(Canvas canvas, Size size) {
    final ps = pixelSize;
    if (ps <= 0) return;

    final sparkles = trail.sparkles;
    for (var i = 0; i < sparkles.length; i++) {
      final s = sparkles[i];
      final age = now - s.born;
      if (age < 0 || s.life <= 0 || age >= s.life) continue;

      final t = age / s.life;
      final remaining = 1.0 - t;
      // (1 - t)^1.5 sönme eğrisi.
      final fade = remaining * math.sqrt(remaining);
      final twinkle =
          0.65 + 0.35 * math.sin(_twoPi * (age * 6.0 + s.twinklePhase));
      final alpha = (twinkle * fade).clamp(0.0, 1.0);
      if (alpha < _minAlpha) continue;

      // Ömrün son %40'ında şekli bir kademe küçült (yıldız -> artı -> nokta).
      final shape = (t >= 0.6 && s.shape > 0) ? s.shape - 1 : s.shape;

      // Piksel ızgarasına yuvarlanmış merkez karesi.
      final x = (s.position.dx / ps).floorToDouble() * ps;
      final y = (s.position.dy / ps).floorToDouble() * ps;

      _paint.color = s.color.withValues(alpha: alpha);
      if (shape <= 0) {
        canvas.drawRect(Rect.fromLTWH(x, y, ps, ps), _paint);
      } else {
        // Artı (ve yıldızın iç kısmı): üst üste binmeyen 3 dikdörtgen.
        canvas.drawRect(Rect.fromLTWH(x - ps, y, ps * 3, ps), _paint);
        canvas.drawRect(Rect.fromLTWH(x, y - ps, ps, ps), _paint);
        canvas.drawRect(Rect.fromLTWH(x, y + ps, ps, ps), _paint);

        if (shape >= 2) {
          // Yıldızın dış uçları yarı saydam çizilir.
          final tipAlpha = alpha * 0.5;
          if (tipAlpha >= _minAlpha) {
            _paint.color = s.color.withValues(alpha: tipAlpha);
            canvas.drawRect(Rect.fromLTWH(x - 2 * ps, y, ps, ps), _paint);
            canvas.drawRect(Rect.fromLTWH(x + 2 * ps, y, ps, ps), _paint);
            canvas.drawRect(Rect.fromLTWH(x, y - 2 * ps, ps, ps), _paint);
            canvas.drawRect(Rect.fromLTWH(x, y + 2 * ps, ps, ps), _paint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant SparkleTrailPainter oldDelegate) => true;
}
