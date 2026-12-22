// Bahçedeki seçim arayüzünün giriş ve çıkışı: aşağıdan hızlıca gelir, aşağıya
// doğru gider. Kutucuklar soldan sağa çok küçük gecikmelerle yetişir (dalga).
// Hareket sırasında da dokunulabilir; oynanış hiç beklemez.

import 'dart:math';

import 'package:flutter/material.dart';

/// Açılış, son kutucuk yerine oturana kadar; kapanış, hepsi gidene kadar.
const kRiseIn = Duration(milliseconds: 250);
const kRiseOut = Duration(milliseconds: 130);

// Bir kutucuğun kendi yolu ve komşular arası gecikme (ms).
const _inMs = 170.0, _inStep = 14.0;
const _outMs = 100.0, _outStep = 5.0;

/// Yerine otururken bir iki piksel taşan yumuşak varış.
const _arrive = Cubic(.2, 1.14, .4, 1);

/// [child] görünürken onu tutar; `null` olunca son halini aşağı kaydırıp
/// bırakır. [id] değişince (başka eşya seçilince) giriş yeniden oynar.
class GardenRise extends StatefulWidget {
  const GardenRise({super.key, required this.id, required this.child});

  final Object? id;
  final Widget? child;

  @override
  State<GardenRise> createState() => _GardenRiseState();
}

class _GardenRiseState extends State<GardenRise>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed && _closing) {
        setState(() => _last = null);
      }
    });
  Widget? _last;
  Object? _id;
  bool _closing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(GardenRise old) {
    super.didUpdateWidget(old);
    _follow();
  }

  void _follow() {
    final still = MediaQuery.disableAnimationsOf(context);
    final child = widget.child;
    if (child != null) {
      final fresh = _last == null || _closing || _id != widget.id;
      _last = child;
      _id = widget.id;
      _closing = false;
      if (!fresh) return;
      _c.duration = kRiseIn;
      if (still) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    } else if (_last != null && !_closing) {
      if (still) {
        _last = null;
        return;
      }
      _closing = true;
      _c.duration = kRiseOut;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _RiseScope(
        motion: _c,
        closing: _closing,
        child: IgnorePointer(
          ignoring: _closing,
          child: ExcludeSemantics(
            excluding: _closing,
            child: _last ?? const SizedBox.shrink(),
          ),
        ),
      );
}

class _RiseScope extends InheritedWidget {
  const _RiseScope(
      {required this.motion, required this.closing, required super.child});

  final Animation<double> motion;
  final bool closing;

  @override
  bool updateShouldNotify(_RiseScope old) =>
      old.motion != motion || old.closing != closing;
}

/// Dalganın bir parçası: soldan [index]. kutucuk. [travel] kadar aşağıdan
/// gelir; [fade] ise ekran kenarından değil havadan belirir. [GardenRise]
/// dışında duruyorsa olduğu gibi çizilir.
class GardenRiseItem extends StatelessWidget {
  const GardenRiseItem({
    super.key,
    this.index = 0,
    this.travel = 170,
    this.fade = false,
    required this.child,
  });

  final int index;
  final double travel;
  final bool fade;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_RiseScope>();
    if (scope == null) return child;
    final closing = scope.closing;
    return AnimatedBuilder(
      animation: scope.motion,
      child: child,
      builder: (_, child) {
        final total = (closing ? kRiseOut : kRiseIn).inMilliseconds;
        final run = closing ? _outMs : _inMs;
        final wait = min(index * (closing ? _outStep : _inStep), total - run);
        final t = ((scope.motion.value * total - wait) / run).clamp(0.0, 1.0);
        final dy = closing
            ? Curves.easeInQuad.transform(t) * travel
            : (1 - _arrive.transform(t)) * travel;
        final moved = Transform.translate(offset: Offset(0, dy), child: child);
        if (!fade) return moved;
        return Opacity(
            opacity: closing ? 1 - t : min(1, t * 2.2), child: moved);
      },
    );
  }
}
