import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/services/sfx_service.dart';
import 'butterfly_config.dart';
import 'butterfly_flight.dart';
import 'butterfly_sprite.dart';
import 'sparkle_trail.dart';

/// Kelebek katmanının sonucu.
enum ButterflyOutcome {
  /// Kullanıcı kelebeği yakaladı (gereken sayıda dokundu).
  caught,

  /// Dokunulmadan [kButterflyAutoOpen] süresi doldu.
  timedOut,

  /// Katman başlamadı ya da tamamlanmadan ağaçtan düştü.
  cancelled,
}

/// Testlerde kelebeğin dokunma hedefini bulmak için.
@visibleForTesting
const Key kButterflyHitKey = ValueKey('butterfly-hit');

/// Kelebeği kök Overlay'de uçurur. Yakalanınca ([catchTaps] dokunuş) veya
/// [autoOpen] dolunca çıkış animasyonu oynar, katmanı kaldırır ve sonucu döner.
/// [onCaught], SON dokunuşun gesture handler'ı içinde SENKRON çağrılır (web'de
/// ses çalmayı başlatabilmek için kullanıcı etkileşimi şart) — çıkış
/// animasyonundan ÖNCE. Overlay bulunamazsa hemen `cancelled` döner.
///
/// Karartma/diyalog yok: çizim katmanı dokunuşlara kapalıdır, yalnız kelebeğin
/// üstündeki küçük görünmez hedef dokunuş alır; uygulama altta kullanılabilir.
Future<ButterflyOutcome> showButterflyOverlay(
  BuildContext context, {
  VoidCallback? onCaught,
  int catchTaps = kButterflyCatchTaps,
  Duration autoOpen = kButterflyAutoOpen,
  int seed = 7,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return Future.value(ButterflyOutcome.cancelled);

  final completer = Completer<ButterflyOutcome>();
  late final OverlayEntry entry;
  var entryRemoved = false;

  void complete(ButterflyOutcome outcome) {
    if (!completer.isCompleted) completer.complete(outcome);
  }

  entry = OverlayEntry(
    builder: (_) => _ButterflyLayer(
      onCaught: onCaught,
      catchTaps: catchTaps < 1 ? 1 : catchTaps,
      autoOpen: autoOpen,
      seed: seed,
      onFinished: (outcome) {
        complete(outcome);
        if (entryRemoved) return;
        entryRemoved = true;
        entry
          ..remove()
          ..dispose();
      },
      // Katman dışarıdan (overlay/entry kaldırılarak) düştüyse.
      onDisposed: () => complete(ButterflyOutcome.cancelled),
    ),
  );
  overlay.insert(entry);
  return completer.future;
}

// --- Ayarlar -----------------------------------------------------------------

/// Görünmez dokunma hedefinin kenarı (mantıksal px).
const double _kHitSize = 76;

/// Girişte opaklığın 0→1 olduğu süre (sn).
const double _kFadeInSeconds = 0.4;

/// Karede izin verilen en büyük zaman adımı (sn): arka plandan dönünce zaman
/// zıplamasın, sayaç arka planda dolmasın.
const double _kMaxDt = 0.05;

/// Ürküntü: kanat hızı çarpanı süresi, ölçek süresi, kaçış süresi (sn).
const double _kStartleFlapSeconds = 0.6;
const double _kStartleScaleSeconds = 0.25;
const double _kFleeSeconds = 0.8;
const double _kFleeRiseSeconds = 0.15;
const double _kFleeDistance = 45;

/// Çıkış animasyonu süresi ve son solma payı (sn).
const double _kExitSeconds = 0.75;
const double _kExitFadeSeconds = 0.25;
const double _kExitScale = 2.2;

/// Ara dokunuşlarda hale (glow) seviyesi: dokunuş sayısına göre.
double _glowForTaps(int taps) => math.min(0.7, taps * 0.35);

// --- Katman -------------------------------------------------------------------

class _ButterflyLayer extends StatefulWidget {
  const _ButterflyLayer({
    required this.onCaught,
    required this.catchTaps,
    required this.autoOpen,
    required this.seed,
    required this.onFinished,
    required this.onDisposed,
  });

  final VoidCallback? onCaught;
  final int catchTaps;
  final Duration autoOpen;
  final int seed;
  final void Function(ButterflyOutcome outcome) onFinished;
  final VoidCallback onDisposed;

  @override
  State<_ButterflyLayer> createState() => _ButterflyLayerState();
}

/// Painter'ın okuduğu, her karede güncellenen çizim durumu.
class _Scene {
  Offset position = const Offset(-1000, -1000);
  double angle = 0;
  double scale = 1;
  double glow = 0;
  double opacity = 0;
  int frame = 0;
  double now = 0;
  double pixelSize = 3;
}

class _Repaint extends ChangeNotifier {
  void ping() => notifyListeners();
}

class _ButterflyLayerState extends State<_ButterflyLayer>
    with SingleTickerProviderStateMixin {
  final _scene = _Scene();
  final _repaint = _Repaint();
  final _hitPosition = ValueNotifier<Offset>(const Offset(-1000, -1000));
  final _trail = SparkleTrail();
  late final Ticker _ticker;
  late final double _autoOpenSeconds;

  ButterflyFlight? _flight;
  Size _size = Size.zero;

  Duration _lastElapsed = Duration.zero;
  double _clock = 0;
  double _flapPhase = 0;
  double _glow = 0;

  /// Ekrandaki gövde yönü (radyan); rotanın yönüne yumuşakça döner.
  double _heading = double.nan;
  int _taps = 0;

  // Ürküntü durumu.
  double _sinceTap = double.infinity;
  Offset _fleeFrom = Offset.zero;
  Offset _fleeTo = Offset.zero;

  // Çıkış durumu.
  ButterflyOutcome? _exitOutcome;
  double _exitStart = 0;
  Offset _exitFromPosition = Offset.zero;
  double _exitFromScale = 1;
  double _exitFromGlow = 0;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _autoOpenSeconds = widget.autoOpen.inMicroseconds / 1e6;
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    _hitPosition.dispose();
    widget.onDisposed();
    super.dispose();
  }

  double get _pixelSize => _size.shortestSide < 600 ? 3.0 : 4.0;

  Size get _spriteSize => Size(
        kButterflyGridWidth * _pixelSize,
        kButterflyGridHeight * _pixelSize,
      );

  /// Yerleşimden gelen boyutu işler (build içinde çağrılır; setState yok).
  void _syncSize(Size size) {
    if (size == _size) return;
    _size = size;
    final flight = _flight;
    if (flight == null) {
      _flight = ButterflyFlight(area: size, seed: widget.seed);
    } else {
      flight.resize(size);
    }
  }

  void _onTick(Duration elapsed) {
    if (_finished) return;
    final flight = _flight;
    if (flight == null) return;

    final rawDt = (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;
    final dt = math.min(math.max(rawDt, 0.0), _kMaxDt);
    _clock += dt;
    if (_sinceTap.isFinite) _sinceTap += dt;

    // Zaman aşımı: çıkış henüz başlamadıysa birikmiş süreye bakılır.
    if (_exitOutcome == null && _clock >= _autoOpenSeconds) {
      _beginExit(ButterflyOutcome.timedOut);
    }

    final pose = flight.poseAt(_clock);
    final ps = _pixelSize;

    // Ürküntü: ölçek ve kaçış ofseti.
    var scale = _startleScale();
    var position = _withFlee(pose.position);
    var flapMultiplier = _sinceTap < _kStartleFlapSeconds ? 2.0 : 1.0;
    var opacity = math.min(1.0, _clock / _kFadeInSeconds);

    // Hale, dokunuş sayısına doğru yumuşakça yaklaşır.
    final glowTarget = _glowForTaps(_taps);
    _glow += (glowTarget - _glow) * math.min(1.0, dt * 6);
    var glow = _glow;

    var exitDone = false;
    if (_exitOutcome != null) {
      final progress = ((_clock - _exitStart) / _kExitSeconds).clamp(0.0, 1.0);
      final eased = Curves.easeInOutCubic.transform(progress);
      final center = Offset(_size.width / 2, _size.height / 2);
      position = Offset.lerp(_exitFromPosition, center, eased)!;
      scale = _exitFromScale + (_kExitScale - _exitFromScale) * eased;
      glow = _exitFromGlow + (1.0 - _exitFromGlow) * progress;
      flapMultiplier = 2.5;
      final fadeStart = _kExitSeconds - _kExitFadeSeconds;
      final sinceFadeStart = (_clock - _exitStart) - fadeStart;
      if (sinceFadeStart > 0) {
        opacity *= (1.0 - sinceFadeStart / _kExitFadeSeconds).clamp(0.0, 1.0);
      }
      exitDone = progress >= 1.0;
    }

    // Gövde yönü: uçuş yönüne (çıkışta ekran ortasına) yumuşakça döner.
    var targetHeading = pose.angle;
    if (_exitOutcome != null) {
      final center = Offset(_size.width / 2, _size.height / 2);
      final toCenter = center - position;
      targetHeading = toCenter.distance > 4
          ? math.atan2(toCenter.dx, -toCenter.dy)
          : (_heading.isNaN ? 0.0 : _heading);
    }
    if (_heading.isNaN) {
      _heading = targetHeading;
    } else {
      final diff =
          (targetHeading - _heading + math.pi) % (2 * math.pi) - math.pi;
      _heading += diff * math.min(1.0, dt * 7);
    }

    // Kanat fazı integre edilir: hız değişince kare zıplamaz.
    _flapPhase += dt * pose.flapSpeed * flapMultiplier;
    final frame = butterflyFrameAt(_flapPhase);

    // Parıltı gövdenin biraz altından (sprite yüksekliğinin ~%25'i) çıkar.
    final below = _spriteSize.height * 0.25 * scale;
    final source = position +
        Offset(-math.sin(_heading) * below, math.cos(_heading) * below);
    _trail
      ..follow(source, _clock)
      ..update(_clock, dt);

    _scene
      ..position = position
      ..angle = _heading
      ..scale = scale
      ..glow = glow
      ..opacity = opacity
      ..frame = frame
      ..now = _clock
      ..pixelSize = ps;
    _hitPosition.value = position;
    _repaint.ping();

    if (exitDone) _finish(_exitOutcome!);
  }

  /// Ölçek: 0.25 sn'de 1.0 → 1.25 (easeOutBack) → 1.0.
  double _startleScale() {
    if (_sinceTap >= _kStartleScaleSeconds) return 1.0;
    final u = _sinceTap / _kStartleScaleSeconds;
    if (u < 0.5) {
      return 1.0 + 0.25 * Curves.easeOutBack.transform(u * 2);
    }
    return 1.25 - 0.25 * Curves.easeInOut.transform((u - 0.5) * 2);
  }

  /// Dokunma noktasından ters yöne kaçış: hızla çıkar, 0.8 sn'de söner.
  Offset _fleeOffset() {
    if (_sinceTap >= _kFleeSeconds) return Offset.zero;
    if (_sinceTap < _kFleeRiseSeconds) {
      final u = Curves.easeOut.transform(_sinceTap / _kFleeRiseSeconds);
      return Offset.lerp(_fleeFrom, _fleeTo, u)!;
    }
    final u =
        (_sinceTap - _kFleeRiseSeconds) / (_kFleeSeconds - _kFleeRiseSeconds);
    return Offset.lerp(_fleeTo, Offset.zero, Curves.easeInOut.transform(u))!;
  }

  /// Kaçış ofsetini ekler; kelebek kenara yakınken ekran dışına taşırmaz.
  /// Girişte (ekran dışından gelirken) kırpma yapılmaz.
  Offset _withFlee(Offset base) {
    const margin = 24.0;
    final flee = _fleeOffset();
    double axis(double value, double offset, double extent) {
      final moved = value + offset;
      if (extent <= margin * 2 || value < margin || value > extent - margin) {
        return moved;
      }
      return moved.clamp(margin, extent - margin);
    }

    return Offset(
      axis(base.dx, flee.dx, _size.width),
      axis(base.dy, flee.dy, _size.height),
    );
  }

  void _beginExit(ButterflyOutcome outcome) {
    _exitOutcome = outcome;
    _exitStart = _clock;
    _exitFromPosition = _scene.position;
    _exitFromScale = _scene.scale;
    _exitFromGlow = _scene.glow;
  }

  void _finish(ButterflyOutcome outcome) {
    if (_finished) return;
    _finished = true;
    _ticker.stop();
    widget.onFinished(outcome);
  }

  /// [local]: dokunma noktası, hedefin sol-üstüne göre.
  void _handleTap(Offset tapPoint) {
    if (_finished || _exitOutcome != null) return;
    _taps++;
    final position = _scene.position;

    if (_taps >= widget.catchTaps) {
      // Önce senkron geri çağrı: web'de ses için kullanıcı etkileşimi şart.
      try {
        widget.onCaught?.call();
      } catch (error, stack) {
        FlutterError.reportError(FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'butterfly_overlay',
          context: ErrorDescription('onCaught çağrılırken'),
        ));
      }
      _trail.burst(position, _clock, count: 26);
      _sfx(() => SfxService.instance.butterflyCaught());
      _haptic(HapticFeedback.lightImpact);
      _beginExit(ButterflyOutcome.caught);
      return;
    }

    _trail.burst(position, _clock, count: 14);
    _sfx(() => SfxService.instance.butterflyTap(_taps));
    _haptic(HapticFeedback.selectionClick);

    // Ürküntü: dokunma noktasından ters yöne kaç.
    var away = position - tapPoint;
    away = away.distance < 0.5 ? const Offset(0, -1) : away / away.distance;
    _fleeFrom = _fleeOffset();
    _fleeTo = _fleeFrom + away * _kFleeDistance;
    _sinceTap = 0;
  }

  void _sfx(void Function() play) {
    try {
      play();
    } catch (_) {
      // Ses çalınamasa da kelebek akışı bozulmasın.
    }
  }

  void _haptic(Future<void> Function() call) {
    try {
      call().catchError((Object _) {});
    } catch (_) {
      // Titreşim desteklenmeyen platformlarda sessizce geç.
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _syncSize(constraints.biggest);
        return Stack(
          fit: StackFit.expand,
          children: [
            // Çizim katmanı dokunuşlara kapalı: altındaki uygulama kullanılabilir.
            IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ButterflyScenePainter(
                    scene: _scene,
                    trail: _trail,
                    repaint: _repaint,
                  ),
                  size: Size.infinite,
                ),
              ),
            ),
            // Yalnız kelebeğin üstündeki görünmez hedef dokunuş alır.
            CustomSingleChildLayout(
              delegate: _HitLayoutDelegate(_hitPosition),
              child: Semantics(
                button: true,
                label: 'Kelebek — yakalamak için dokun',
                onTap: () => _handleTap(_scene.position),
                child: GestureDetector(
                  key: kButterflyHitKey,
                  behavior: HitTestBehavior.opaque,
                  // Parmak kalkınca: iOS Safari dokunmatik pointerdown'ı
                  // ses için kullanıcı etkinliği saymaz, pointerup'ı sayar.
                  onTapUp: (details) => _handleTap(
                    _scene.position -
                        const Offset(_kHitSize / 2, _kHitSize / 2) +
                        details.localPosition,
                  ),
                  child: const SizedBox.square(dimension: _kHitSize),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Hedefi kelebeğin konumuna taşır; konum değişince yalnız yerleşim yenilenir.
class _HitLayoutDelegate extends SingleChildLayoutDelegate {
  _HitLayoutDelegate(this.position) : super(relayout: position);

  final ValueListenable<Offset> position;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tight(const Size.square(_kHitSize));

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
        position.value.dx - childSize.width / 2,
        position.value.dy - childSize.height / 2,
      );

  @override
  bool shouldRelayout(covariant _HitLayoutDelegate oldDelegate) =>
      oldDelegate.position != position;
}

/// Parıltıları, sonra kelebeği tek canvas'ta çizer.
class _ButterflyScenePainter extends CustomPainter {
  _ButterflyScenePainter({
    required this.scene,
    required this.trail,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final _Scene scene;
  final SparkleTrail trail;

  @override
  void paint(Canvas canvas, Size size) {
    final opacity = scene.opacity.clamp(0.0, 1.0);
    if (opacity <= 0) return;

    final fading = opacity < 1.0;
    if (fading) {
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
    }

    SparkleTrailPainter(
      trail: trail,
      now: scene.now,
      pixelSize: scene.pixelSize,
    ).paint(canvas, size);

    final spriteSize = Size(
      kButterflyGridWidth * scene.pixelSize,
      kButterflyGridHeight * scene.pixelSize,
    );
    canvas
      ..save()
      ..translate(scene.position.dx, scene.position.dy)
      ..rotate(scene.angle)
      ..scale(scene.scale)
      ..translate(-spriteSize.width / 2, -spriteSize.height / 2);
    ButterflyPainter(frame: scene.frame, glow: scene.glow)
        .paint(canvas, spriteSize);
    canvas.restore();

    if (fading) canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ButterflyScenePainter oldDelegate) => true;
}
