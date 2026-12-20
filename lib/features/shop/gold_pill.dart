import 'package:flutter/material.dart';

import '../../core/widgets/pixel_text.dart';
import 'gold_coin.dart';
import 'wallet_store.dart';

/// "1.250" biçimi.
String formatGold(int v) {
  final s = v.abs().toString();
  final b = StringBuffer(v < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// Kumbaradaki altın: sayaç değişince yumuşakça sayar, artışta parlar,
/// harcamada kızarır.
class GoldPill extends StatefulWidget {
  const GoldPill({super.key, this.onTap, this.px = 2});
  final VoidCallback? onTap;
  final double px;

  @override
  State<GoldPill> createState() => _GoldPillState();
}

class _GoldPillState extends State<GoldPill> {
  late int _from = WalletStore.instance.gold.value;
  late int _to = _from;

  @override
  void initState() {
    super.initState();
    WalletStore.instance.gold.addListener(_changed);
  }

  @override
  void dispose() {
    WalletStore.instance.gold.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {
        _from = _to;
        _to = WalletStore.instance.gold.value;
      });

  @override
  Widget build(BuildContext context) {
    final gain = _to >= _from;
    return Semantics(
      button: widget.onTap != null,
      label: 'Kumbara: ${formatGold(_to)} altın',
      child: GestureDetector(
        onTap: widget.onTap,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(_to),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, k, _) {
            final v = (_from + (_to - _from) * k).round();
            final flash = _from == _to ? 0.0 : (1 - k);
            return Container(
              padding: EdgeInsets.fromLTRB(
                  5 * widget.px, 3 * widget.px, 6 * widget.px, 3 * widget.px),
              decoration: BoxDecoration(
                color: Color.lerp(
                    const Color(0xFF2B1A0E),
                    gain ? const Color(0xFF6B4A10) : const Color(0xFF7A1E1E),
                    flash),
                borderRadius: BorderRadius.circular(12 * widget.px),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0xFF482715),
                      offset: Offset(0, 2),
                      spreadRadius: 1)
                ],
                border: Border.all(
                    color: const Color(0xFFFFC93C), width: widget.px * .75),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Transform.scale(
                  scale: 1 + (gain ? .3 : 0) * flash,
                  child: GoldCoin(px: widget.px),
                ),
                SizedBox(width: 4 * widget.px),
                PixelText(formatGold(v),
                    px: widget.px, color: const Color(0xFFFFE294)),
              ]),
            );
          },
        ),
      ),
    );
  }
}
