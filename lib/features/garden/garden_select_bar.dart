// Clash of Clans usulü seçim çubuğu: bahçede dokunulan eşyanın adı, düzeyi
// ve eylem düğmeleri ekranın altında belirir.

import 'package:flutter/material.dart';

import '../../core/widgets/pressable.dart';

const _font = 'PixelifySans';
const _paper = Color(0xFFFFF4DE), _ink = Color(0xFF2E2018);

/// Çubuktaki bir düğme.
class GardenSelectAction {
  const GardenSelectAction(this.icon, this.label, this.onTap,
      {this.accent = false, this.enabled = true, this.badge});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Vurgulu (sarı) düğme: yükseltme gibi asıl eylem.
  final bool accent;
  final bool enabled;

  /// Düğmenin altındaki küçük ek yazı (fiyat, süre).
  final String? badge;
}

class GardenSelectBar extends StatelessWidget {
  const GardenSelectBar({
    super.key,
    required this.title,
    this.subtitle,
    this.level,
    this.progress,
    required this.actions,
    required this.onClose,
  });

  final String title;
  final String? subtitle;

  /// 1..3; null ise düzey gösterilmez (yükseltilemeyen eşya).
  final int? level;

  /// Yükseltme sürüyorsa 0..1 ilerleme.
  final double? progress;
  final List<GardenSelectAction> actions;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 10),
      decoration: BoxDecoration(
        color: _paper,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF7A4A2E), width: 2),
        boxShadow: const [
          BoxShadow(
              color: Color(0x66000000), blurRadius: 10, offset: Offset(0, 3))
        ],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: title),
                if (level != null)
                  TextSpan(
                    text: '  ${level!}. düzey',
                    style:
                        const TextStyle(fontSize: 13, color: Color(0xFF8A5A34)),
                  ),
              ]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontFamily: _font, fontSize: 17, color: _ink, height: 1.1),
            ),
          ),
          Semantics(
            button: true,
            label: 'Seçimi kapat',
            child: Pressable(
              onTap: onClose,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 20, color: _ink),
              ),
            ),
          ),
        ]),
        if (subtitle != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Text(subtitle!,
                style: TextStyle(
                    fontFamily: _font,
                    fontSize: 12,
                    color: _ink.withValues(alpha: .65))),
          ),
        if (progress != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: progress!.clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: const Color(0xFFE3CFA8),
                color: const Color(0xFF6BBF4E),
              ),
            ),
          ),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(children: [
            for (final a in actions) ...[
              Expanded(child: _ActionButton(a)),
              const SizedBox(width: 6),
            ],
          ]),
        ],
      ]),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton(this.a);

  final GardenSelectAction a;

  @override
  Widget build(BuildContext context) {
    final bg = a.accent ? const Color(0xFFFFCB45) : const Color(0xFFF0DDB8);
    return Opacity(
      opacity: a.enabled ? 1 : .45,
      child: Semantics(
        button: true,
        enabled: a.enabled,
        label: a.badge == null ? a.label : '${a.label}, ${a.badge}',
        excludeSemantics: true,
        child: Pressable(
          onTap: a.enabled ? a.onTap : null,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: const Color(0xFF7A4A2E), width: 1.5),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(a.icon, size: 20, color: _ink),
              const SizedBox(height: 2),
              Text(a.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontFamily: _font, fontSize: 12, color: _ink)),
              if (a.badge != null)
                Text(a.badge!,
                    maxLines: 1,
                    style: TextStyle(
                        fontFamily: _font,
                        fontSize: 11,
                        color: _ink.withValues(alpha: .7))),
            ]),
          ),
        ),
      ),
    );
  }
}
