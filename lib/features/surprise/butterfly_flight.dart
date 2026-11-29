import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show EdgeInsets;

/// Üstteki başlık ve alttaki gezinme çubuğundan uzak dur.
const EdgeInsets kButterflyFlightPadding =
    EdgeInsets.fromLTRB(36, 120, 36, 150);

/// Kelebeğin bir andaki durumu.
class ButterflyPose {
  const ButterflyPose({
    required this.position,
    required this.angle,
    required this.flapSpeed,
  });

  /// Sprite merkezinin ekran konumu (mantıksal px).
  final Offset position;

  /// Gövdenin baktığı yön (radyan, (-π, π]): 0 = başı yukarı, π/2 = sağa.
  /// Kelebek uçtuğu yöne döner; kanat sekmesi açıyı titretmez.
  final double angle;

  /// Kanat çırpma hız çarpanı ([0.75, 1.6]).
  final double flapSpeed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ButterflyPose &&
          position == other.position &&
          angle == other.angle &&
          flapSpeed == other.flapSpeed;

  @override
  int get hashCode => Object.hash(position, angle, flapSpeed);

  @override
  String toString() =>
      'ButterflyPose(position: $position, angle: $angle, flapSpeed: $flapSpeed)';
}

/// Deterministik uçuş rotası. Zaman saniye (`double`).
class ButterflyFlight {
  ButterflyFlight({
    required Size area,
    EdgeInsets padding = kButterflyFlightPadding,
    int seed = 7,
    this.cruiseSpeed = 1.0,
  })  : _padding = padding,
        _area = area,
        _bounds = Rect.zero {
    final rng = math.Random(seed);
    _phaseX0 = rng.nextDouble() * _twoPi;
    _phaseX1 = rng.nextDouble() * _twoPi;
    _phaseX2 = rng.nextDouble() * _twoPi;
    _phaseY0 = rng.nextDouble() * _twoPi;
    _phaseY1 = rng.nextDouble() * _twoPi;
    _phaseY2 = rng.nextDouble() * _twoPi;
    _phaseZ0 = rng.nextDouble() * _twoPi;
    _phaseZ1 = rng.nextDouble() * _twoPi;
    _phaseZ2 = rng.nextDouble() * _twoPi;
    _phaseZ3 = rng.nextDouble() * _twoPi;
    resize(area);
  }

  static const double _twoPi = 2.0 * math.pi;
  static const double _minBoundSize = 40.0;

  // Giriş süresi ve geometrisi.
  static const double _entryDuration = 1.4;
  static const double _entryStartOffsetX = -30.0;
  static const double _entryStartYRatio = 0.6;
  static const double _entryMaxInsetX = 80.0;
  static const double _entryInsetRatioX = 0.35;
  static const double _entryMaxArcHeight = 28.0;
  static const double _entryArcRatioY = 0.12;
  static const double _blendSpeedPxPerSec = 140.0;

  // Gezinme sinüs parametreleri (birbirinin katı olmayan frekanslar, Hz).
  static const double _fx0 = 0.09;
  static const double _fx1 = 0.17;
  static const double _fx2 = 0.31;
  static const double _ax0 = 0.55;
  static const double _ax1 = 0.28;
  static const double _ax2 = 0.12;

  static const double _fy0 = 0.07;
  static const double _fy1 = 0.13;
  static const double _fy2 = 0.23;
  static const double _ay0 = 0.50;
  static const double _ay1 = 0.30;
  static const double _ay2 = 0.15;

  // Büyük/geniş ekranlarda kelebeğin hızını doğal tutan referans yarı boyutlar.
  static const double _refHalfW = 190.0;
  static const double _refHalfH = 240.0;

  // Zaman bükme (yaklaşık her 11 sn'de bir yavaşlayıp hızlanır).
  static const double _warpFreq = 0.09;
  static const double _warpOmega = _twoPi * _warpFreq;
  static const double _warpAmp = 0.55;

  // Kanat çırpışından gelen hafif dikey sekme (bob).
  static const double _bobAmp = 6.0;
  static const double _bobOmega = _twoPi * 2.6;

  // Gerçek kelebek gibi zikzak: orta frekanslı, ekran boyundan bağımsız (px)
  // küçük salınımlar sık sık yön değiştirtir. Ana genlikler bu pay kadar
  // daraltılır, böylece rota yine bounds içinde kalır.
  static const double _zigAmpX = 16.0;
  static const double _zigAmpY = 12.0;
  static const double _zigFx0 = 0.53;
  static const double _zigFx1 = 0.97;
  static const double _zigFy0 = 0.71;
  static const double _zigFy1 = 1.31;

  // Sayısal türev ve poz türetme sabitleri.
  static const double _diffStep = 1.0 / 120.0;
  // Yön, ±0.08 sn'lik pencerede (sekmesiz) hızdan hesaplanır: dönüşler
  // akıcı, ama zikzaklar görünür.
  static const double _headingStep = 0.08;
  static const double _minFlapSpeed = 0.75;
  static const double _maxFlapSpeed = 1.6;
  static const double _flapVelScale = 180.0;

  /// Tüm gezinme frekanslarını çarpan hız ölçeği (`1.0` = normal).
  final double cruiseSpeed;

  final EdgeInsets _padding;
  late final double _phaseX0;
  late final double _phaseX1;
  late final double _phaseX2;
  late final double _phaseY0;
  late final double _phaseY1;
  late final double _phaseY2;
  late final double _phaseZ0;
  late final double _phaseZ1;
  late final double _phaseZ2;
  late final double _phaseZ3;

  Size _area;
  Rect _bounds;
  double _centerX = 0.0;
  double _centerY = 0.0;
  double _halfW = 0.0;
  double _halfH = 0.0;
  double _freqScaleX = 1.0;
  double _freqScaleY = 1.0;
  double _mainScaleX = 1.0;
  double _mainScaleY = 1.0;
  double _entryStartX = _entryStartOffsetX;
  double _entryStartY = 0.0;
  double _entryEndX = 0.0;
  double _entryArcHeight = 0.0;
  double _blendDuration = _entryDuration;

  /// Tüm ekran alanı.
  Size get area => _area;

  /// Kelebeğin gezinebileceği dikdörtgen (`area - padding`).
  /// Çok küçük ekranda en az 40x40 olacak şekilde merkeze daraltılır.
  Rect get bounds => _bounds;

  /// Ekran boyutu değişince çağrılır (döndürme, pencere boyutu).
  /// Rota yeni alana ölçeklenir.
  void resize(Size area) {
    _area = area;
    _bounds = _computeBounds(area, _padding);
    _halfW = _bounds.width * 0.5;
    _halfH = _bounds.height * 0.5;
    _centerX = _bounds.left + _halfW;
    _centerY = _bounds.top + _halfH;

    // Geniş masaüstü veya çok uzun ekranlarda piksel hızının aşırı artmasını önle.
    _freqScaleX = math.min(1.0, _refHalfW / math.max(1.0, _halfW));
    _freqScaleY = math.min(1.0, _refHalfH / math.max(1.0, _halfH));
    _mainScaleX = math.max(0.5, 1.0 - _zigAmpX / math.max(1.0, _halfW));
    _mainScaleY = math.max(0.5, 1.0 - _zigAmpY / math.max(1.0, _halfH));

    _entryStartX = math.min(_entryStartOffsetX, _bounds.left - 30.0);
    _entryStartY = _bounds.top + _bounds.height * _entryStartYRatio;
    _entryEndX = _bounds.left +
        math.min(_bounds.width * _entryInsetRatioX, _entryMaxInsetX);
    _entryArcHeight =
        math.min(_entryMaxArcHeight, _bounds.height * _entryArcRatioY);

    // Giriş noktası ile gezinme noktası arasındaki mesafeye göre yumuşak geçiş
    // süresini belirle; t >= 1.4'ten itibaren her iki uç da bounds içindedir.
    final cruiseAtEntryEnd = _cruiseAt(_entryDuration);
    final dx = cruiseAtEntryEnd.dx - _entryEndX;
    final dy = cruiseAtEntryEnd.dy - _entryStartY;
    final dist = math.sqrt(dx * dx + dy * dy);
    _blendDuration = math.max(_entryDuration, dist / _blendSpeedPxPerSec);
  }

  /// [t] anındaki poz. `t < 0` → `t = 0` gibi davranır.
  ButterflyPose poseAt(double t) {
    final time = t < 0.0 || t.isNaN ? 0.0 : t;
    final pos = _positionAt(time);

    // Merkezi fark (h = 1/120 sn); t = 0 yakınında ileri farka geçer.
    final t0 = time > _diffStep ? time - _diffStep : 0.0;
    final t1 = time + _diffStep;
    final dt = t1 - t0;
    final p0 = _positionAt(t0);
    final p1 = _positionAt(t1);
    final vx = (p1.dx - p0.dx) / dt;
    final vy = (p1.dy - p0.dy) / dt;
    final speed = math.sqrt(vx * vx + vy * vy);

    // Yön: sekmesiz rotanın hızı (daha geniş pencere) → başı uçtuğu yöne.
    final h0 = time > _headingStep ? time - _headingStep : 0.0;
    final h1 = time + _headingStep;
    final a = _pathAt(h0);
    final b = _pathAt(h1);
    final hx = b.dx - a.dx;
    final hy = b.dy - a.dy;
    final angle = (hx == 0.0 && hy == 0.0) ? 0.0 : math.atan2(hx, -hy);
    final flapSpeed = (_minFlapSpeed + speed / _flapVelScale)
        .clamp(_minFlapSpeed, _maxFlapSpeed);

    return ButterflyPose(position: pos, angle: angle, flapSpeed: flapSpeed);
  }

  /// Kanat sekmesi dahil [t] anındaki ekran konumu.
  Offset _positionAt(double t) {
    final p = _pathAt(t);
    return Offset(p.dx, p.dy + _bobAmp * math.sin(_bobOmega * t));
  }

  /// Sekmesiz rota (giriş + gezinme).
  Offset _pathAt(double t) {
    final cruise = _cruiseAt(t);
    final double x;
    final double y;

    if (t < _blendDuration) {
      final u = t < _entryDuration ? t / _entryDuration : 1.0;
      final inv = 1.0 - u;
      final eased = 1.0 - inv * inv * inv; // easeOutCubic
      final ex = _entryStartX + (_entryEndX - _entryStartX) * eased;
      final ey = _entryStartY - _entryArcHeight * math.sin(math.pi * u);

      final blend = _smoothstep(t / _blendDuration);
      x = ex + (cruise.dx - ex) * blend;
      y = ey + (cruise.dy - ey) * blend;
    } else {
      x = cruise.dx;
      y = cruise.dy;
    }

    return Offset(x, y);
  }

  /// Zaman bükülmüş 3'lü sinüs toplamı ile saf gezinme konumu (`bounds` içinde).
  Offset _cruiseAt(double t) {
    final scaledT = t * cruiseSpeed;
    final s = scaledT - _warpAmp * math.sin(_warpOmega * scaledT) / _warpOmega;
    final sx = _twoPi * _freqScaleX * s;
    final sy = _twoPi * _freqScaleY * s;

    final nx = _ax0 * math.sin(_fx0 * sx + _phaseX0) +
        _ax1 * math.sin(_fx1 * sx + _phaseX1) +
        _ax2 * math.sin(_fx2 * sx + _phaseX2);
    final ny = _ay0 * math.sin(_fy0 * sy + _phaseY0) +
        _ay1 * math.sin(_fy1 * sy + _phaseY1) +
        _ay2 * math.sin(_fy2 * sy + _phaseY2);

    // Zikzak gerçek zamana bağlı (zaman bükmesinden bağımsız): kelebek
    // yavaşladığında da kıpır kıpırdır.
    final zt = _twoPi * t;
    final zx = 0.6 * math.sin(_zigFx0 * zt + _phaseZ0) +
        0.4 * math.sin(_zigFx1 * zt + _phaseZ1);
    final zy = 0.6 * math.sin(_zigFy0 * zt + _phaseZ2) +
        0.4 * math.sin(_zigFy1 * zt + _phaseZ3);

    return Offset(
      _centerX + _halfW * _mainScaleX * nx + _zigAmpX * zx,
      _centerY + _halfH * _mainScaleY * ny + _zigAmpY * zy,
    );
  }

  static double _smoothstep(double x) {
    final t = x.clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  static Rect _computeBounds(Size area, EdgeInsets padding) {
    final safeW = area.width.isFinite ? math.max(0.0, area.width) : 0.0;
    final safeH = area.height.isFinite ? math.max(0.0, area.height) : 0.0;
    final rawW = safeW - padding.horizontal;
    final rawH = safeH - padding.vertical;

    final double left;
    final double width;
    if (rawW >= _minBoundSize) {
      left = padding.left;
      width = rawW;
    } else {
      width = _minBoundSize;
      left = (safeW - width) * 0.5;
    }

    final double top;
    final double height;
    if (rawH >= _minBoundSize) {
      top = padding.top;
      height = rawH;
    } else {
      height = _minBoundSize;
      top = (safeH - height) * 0.5;
    }

    return Rect.fromLTWH(left, top, width, height);
  }
}
