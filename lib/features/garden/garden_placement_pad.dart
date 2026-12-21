// Yerleştirme okları: elde tutulan eşyayı ızgara adımlarıyla kaydırır.
// Basılı tutunca yürümeye devam eder.
import 'dart:async';

import 'package:flutter/material.dart';

const _wood = Color(0xFF7A4A2E);
const _paper = Color(0xFFFFF4DE);
const _ink = Color(0xFF2E2018);

class GardenPlacementPad extends StatelessWidget {
  const GardenPlacementPad({super.key, required this.onNudge, this.cell = 42});

  /// Birim yön: (−1, 0) sol, (0, −1) yukarı…
  final void Function(int dx, int dy) onNudge;
  final double cell;

  @override
  Widget build(BuildContext context) {
    Widget key(String label, IconData icon, int dx, int dy) => Positioned(
          left: cell * (1 + dx),
          top: cell * (1 + dy),
          child: _PadKey(
              label: label,
              icon: icon,
              size: cell,
              onStep: () => onNudge(dx, dy)),
        );
    return SizedBox(
      width: cell * 3,
      height: cell * 3,
      child: Stack(children: [
        key('Yukarı kaydır', Icons.keyboard_arrow_up_rounded, 0, -1),
        key('Sola kaydır', Icons.keyboard_arrow_left_rounded, -1, 0),
        key('Sağa kaydır', Icons.keyboard_arrow_right_rounded, 1, 0),
        key('Aşağı kaydır', Icons.keyboard_arrow_down_rounded, 0, 1),
      ]),
    );
  }
}

class _PadKey extends StatefulWidget {
  const _PadKey(
      {required this.label,
      required this.icon,
      required this.size,
      required this.onStep});
  final String label;
  final IconData icon;
  final double size;
  final VoidCallback onStep;

  @override
  State<_PadKey> createState() => _PadKeyState();
}

class _PadKeyState extends State<_PadKey> {
  Timer? _timer;
  bool _down = false;

  void _press(PointerDownEvent _) {
    setState(() => _down = true);
    widget.onStep();
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 350), () {
      _timer = Timer.periodic(
          const Duration(milliseconds: 90), (_) => widget.onStep());
    });
  }

  void _release([PointerEvent? _]) {
    _timer?.cancel();
    if (_down) setState(() => _down = false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.label,
        excludeSemantics: true,
        onTap: widget.onStep,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _press,
          onPointerUp: _release,
          onPointerCancel: _release,
          child: SizedBox.square(
            dimension: widget.size,
            child: Padding(
              padding: const EdgeInsets.all(1.5),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _down ? const Color(0xFFFFCB45) : _paper,
                  border: Border.all(color: _wood, width: 2),
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: const [
                    BoxShadow(color: Color(0x40000000), offset: Offset(0, 2)),
                  ],
                ),
                child: Icon(widget.icon, color: _ink, size: widget.size * .66),
              ),
            ),
          ),
        ),
      );
}
