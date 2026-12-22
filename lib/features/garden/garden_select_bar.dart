// Bahçede dokunulan eşyanın seçenekleri: altta, yüzen küçük bir ad etiketi ve
// yan yana kare kutucuklar. Arkalarında büyük pano yoktur; aradaki boşluktan
// bahçe görünür ve sürüklenir.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../shop/gold_amount.dart';
import '../guide/kind_info.dart';

import '../../core/widgets/pressable.dart';
import 'garden_rise.dart';

const _font = 'PixelifySans';
const _paper = Color(0xFFFFF4DE);
const _ink = Color(0xFF2E2018);
const _border = Color(0xFF7A4A2E);
const _btnBg = Color(0xFFFBEBCB);
const _accentBg = Color(0xFFFFCB45);
const _armedBg = Color(0xFFE8613C);
const _armedBorder = Color(0xFF8C1D0A);
const _armedGlow = Color(0xFFFFDE7A);
const _armedFg = Color(0xFFFFF8EC);
const _chipBg = Color(0xFFEBD4A8);
const _chipBorder = Color(0xFFA67444);
const _chipInk = Color(0xFF5A341A);
const _closeBg = Color(0xFFECD8B2);
const _progressTrack = Color(0xFFE3CFA8);
const _progressFill = Color(0xFF6BBF4E);

/// Çubuktaki bir düğme.
class GardenSelectAction {
  const GardenSelectAction(
    this.icon,
    this.label,
    this.onTap, {
    this.accent = false,
    this.enabled = true,
    this.badge,
    this.armed = false,
    this.glyph,
  });

  final IconData icon;

  /// Verilirse [icon] yerine çizilen piksel simge (25 px).
  final Widget? glyph;
  final String label;
  final VoidCallback onTap;

  /// Vurgulu (sarı) düğme: yükseltme gibi asıl eylem.
  final bool accent;
  final bool enabled;

  /// Düğmenin altındaki küçük ek yazı (fiyat, süre).
  final String? badge;

  /// İkinci onay dokunuşunu bekleyen durum (ör. harcama onayı).
  final bool armed;
}

class GardenSelectBar extends StatelessWidget {
  const GardenSelectBar({
    super.key,
    required this.title,
    this.subtitle,
    this.level,
    this.progress,
    this.onRotate,
    this.onInfo,
    required this.actions,
    this.onClose,
  });

  final String title;
  final String? subtitle;

  /// 1..5; null ise düzey gösterilmez (yükseltilemeyen eşya).
  final int? level;

  /// Yükseltme sürüyorsa 0..1 ilerleme.
  final double? progress;
  final List<GardenSelectAction> actions;

  /// Çarpı düğmesi yalnız yerleştirmede vardır (vazgeç). Seçim, aynı eşyaya
  /// ya da boş yere dokununca kapanır.
  final VoidCallback? onClose;
  final VoidCallback? onRotate;
  final VoidCallback? onInfo;

  /// Kutucuk kenarı: sığdıkça büyür, sığmazsa hepsi birlikte daralır.
  static const double _tileMax = 62, _tileMin = 44, _gap = 5;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      ...actions,
      if (onRotate != null)
        GardenSelectAction(Icons.rotate_right_rounded, 'Döndür', onRotate!),
    ];
    return LayoutBuilder(builder: (context, box) {
      final n = tiles.length;
      final w = n == 0
          ? _tileMax
          : ((box.maxWidth - _gap * (n - 1)) / n).clamp(_tileMin, _tileMax);
      return Column(mainAxisSize: MainAxisSize.min, children: [
        GardenRiseItem(child: _pill()),
        if (n > 0) ...[
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final (i, a) in tiles.indexed) ...[
                if (i > 0) const SizedBox(width: _gap),
                GardenRiseItem(index: i, child: _ActionButton(a, w.toDouble())),
              ],
            ]),
          ),
        ],
      ]);
    });
  }

  Widget _pill() => Container(
        padding: EdgeInsets.fromLTRB(11, 2, onClose == null ? 5 : 3, 2),
        constraints: const BoxConstraints(minHeight: 36),
        decoration: BoxDecoration(
          color: _paper,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: _border, width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0x452E2018), offset: Offset(0, 2)),
          ],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: _title()),
          if (onInfo != null)
            KindInfoButton(onTap: onInfo!)
          else
            const SizedBox(width: 6),
          if (onClose case final close?) _CloseButton(onClose: close),
        ]),
      );

  Widget _title() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: _font,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                      height: 1.15,
                    ),
                  ),
                ),
                if (level != null) ...[
                  const SizedBox(width: 5),
                  if (onInfo == null)
                    _LevelChip(level!)
                  else
                    Flexible(
                        child: FittedBox(
                            fit: BoxFit.scaleDown, child: _LevelChip(level!))),
                ],
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 1),
              Text(
                subtitle!,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: _font,
                  fontSize: 10,
                  color: _ink.withValues(alpha: 0.6),
                  height: 1.1,
                ),
              ),
            ],
            if (progress != null) ...[
              SizedBox(height: subtitle != null ? 3 : 4),
              SizedBox(
                width: 110,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(1.5),
                  child: LinearProgressIndicator(
                    value: progress!.clamp(0.0, 1.0),
                    minHeight: 3,
                    backgroundColor: _progressTrack,
                    color: _progressFill,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
}

class _LevelChip extends StatelessWidget {
  const _LevelChip(this.level);

  final int level;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 1.5, 4, 1),
      decoration: BoxDecoration(
        color: _chipBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _chipBorder, width: 1),
      ),
      child: Text(
        'Sv $level',
        maxLines: 1,
        softWrap: false,
        style: const TextStyle(
          fontFamily: _font,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: _chipInk,
          height: 1.05,
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton(this.a, this.width);

  final GardenSelectAction a;
  final double width;

  @override
  Widget build(BuildContext context) {
    final armedActive = a.armed && a.enabled;
    final bg = a.armed
        ? _armedBg
        : a.accent
            ? _accentBg
            : _btnBg;
    final fg = a.armed ? _armedFg : _ink;
    final caption = a.armed ? a.label : (a.badge ?? a.label);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final pulseDuration =
        reduced ? Duration.zero : const Duration(milliseconds: 700);
    final colorDuration =
        reduced ? Duration.zero : const Duration(milliseconds: 140);

    return Opacity(
      opacity: a.enabled ? 1 : 0.45,
      child: Semantics(
        button: true,
        enabled: a.enabled,
        label: a.badge == null ? a.label : '${a.label}, ${a.badge}',
        excludeSemantics: true,
        onTap: a.enabled ? a.onTap : null,
        child: Pressable(
          onTap: a.enabled ? a.onTap : null,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: armedActive ? 1 : 0),
            duration: pulseDuration,
            builder: (context, t, child) {
              final pulse = armedActive
                  ? math.sin(t * math.pi * 3).abs() * (1 - t * 0.45)
                  : 0.0;
              final borderCol = a.armed
                  ? Color.lerp(_armedBorder, _armedGlow, pulse * 0.75)!
                  : _border;
              return Transform.scale(
                scale: 1 + 0.03 * pulse,
                child: AnimatedContainer(
                  duration: colorDuration,
                  width: width,
                  height: 54,
                  padding: const EdgeInsets.fromLTRB(3, 2, 3, 3),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderCol, width: 2),
                    boxShadow: armedActive
                        ? [
                            const BoxShadow(
                              color: Color(0x457D2212),
                              blurRadius: 0,
                              offset: Offset(0, 1),
                            ),
                            BoxShadow(
                              color: _armedBg.withValues(
                                alpha: 0.38 + 0.3 * pulse,
                              ),
                              blurRadius: 3 + 2.5 * pulse,
                              spreadRadius: 0.5 * pulse,
                            ),
                          ]
                        : a.enabled
                            ? const [
                                BoxShadow(
                                  color: Color(0x552E2018),
                                  blurRadius: 0,
                                  offset: Offset(0, 2),
                                ),
                              ]
                            : null,
                  ),
                  child: child,
                ),
              );
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                a.glyph ?? Icon(a.icon, size: 25, color: fg),
                const SizedBox(height: 2),
                SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: GoldText(
                        caption,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: _font,
                          fontSize: 11,
                          fontWeight:
                              a.armed ? FontWeight.w700 : FontWeight.w400,
                          color: fg,
                          height: 1.05,
                        ),
                      )),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Seçimi kapat',
      excludeSemantics: true,
      onTap: onClose,
      child: Pressable(
        onTap: onClose,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: _closeBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _border.withValues(alpha: 0.45),
              width: 1,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x247A4A2E),
                blurRadius: 0,
                offset: Offset(0, 1),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.close_rounded, size: 16, color: _ink),
        ),
      ),
    );
  }
}
