// Yükseltme önizlemesi: "Yükselt"e ilk basışta seçim çubuğunun üstünde
// açılır; eşyanın şimdiki ve yükseltilmiş görünümünü yan yana, artan
// özellikleri, süreyi ve bedeli gösterir. İkinci basış ("Onayla") yükseltir.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

const _font = 'PixelifySans';
const _ink = Color(0xFF3A2416);
const _soft = Color(0xFF7A5A40);
const _up = Color(0xFF2F8A3A);

/// Önizlemede bir satır: "Saatte altın 2 → 3".
class UpgradeStat {
  const UpgradeStat(this.label, this.from, this.to);
  final String label, from, to;
}

class GardenUpgradePreview extends StatelessWidget {
  const GardenUpgradePreview({
    super.key,
    required this.name,
    required this.base,
    required this.overlayNow,
    required this.overlayNext,
    required this.from,
    required this.to,
    required this.stats,
    required this.cost,
    required this.duration,
    this.count = 1,
    this.blocker,
  });

  /// Şimdi onaylanamıyorsa nedeni ("Ustalar meşgul", "Altın yetmiyor").
  final String? blocker;

  final String name;

  /// Eşyanın temel resmi; seviye süsleri üstüne aynı köşeden çizilir.
  final ui.Image? base;
  final ui.Image? overlayNow, overlayNext;
  final int from, to;
  final List<UpgradeStat> stats;
  final int cost;

  /// Boşsa "Anında".
  final String duration;

  /// Sıra yükseltiliyorsa parça sayısı.
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$name seviye $from yerine $to olacak',
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4DE),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF7A4A2E), width: 2),
          boxShadow: const [
            BoxShadow(
                color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _Thumb(base, overlayNow, label: 'Seviye $from'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Icon(Icons.arrow_forward_rounded, size: 16, color: _up),
          ),
          _Thumb(base, overlayNext, label: 'Seviye $to', glow: true),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(count > 1 ? '$name ×$count' : name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontFamily: _font,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _ink)),
                const SizedBox(height: 3),
                for (final s in stats) _statRow(s),
                if (stats.isEmpty)
                  const Text('Yeni görünüm',
                      style: TextStyle(
                          fontFamily: _font, fontSize: 10.5, color: _up)),
                const SizedBox(height: 3),
                Text('${duration.isEmpty ? 'Anında' : duration} · $cost altın',
                    style: const TextStyle(
                        fontFamily: _font, fontSize: 10, color: _soft)),
                if (blocker != null)
                  Text(blocker!,
                      style: const TextStyle(
                          fontFamily: _font,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFC0392B))),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _statRow(UpgradeStat s) => Text.rich(
        TextSpan(children: [
          TextSpan(text: '${s.label} ', style: const TextStyle(color: _soft)),
          TextSpan(text: s.from, style: const TextStyle(color: _ink)),
          const TextSpan(text: ' → ', style: TextStyle(color: _soft)),
          TextSpan(
              text: s.to,
              style: const TextStyle(color: _up, fontWeight: FontWeight.w700)),
        ]),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontFamily: _font, fontSize: 10.5, height: 1.3),
      );
}

class _Thumb extends StatelessWidget {
  const _Thumb(this.base, this.overlay,
      {required this.label, this.glow = false});
  final ui.Image? base, overlay;
  final String label;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: glow ? const Color(0xFFE3F5D2) : const Color(0xFFF0E2C4),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
              color: glow ? const Color(0xFF7CC05A) : const Color(0xFFCDB48C)),
        ),
        padding: const EdgeInsets.all(3),
        child: CustomPaint(painter: _SpritePainter(base, overlay)),
      ),
      const SizedBox(height: 2),
      Text(label,
          style: TextStyle(
              fontFamily: _font,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: glow ? _up : _soft)),
    ]);
  }
}

/// Temel resim ve seviye süsü, tam sayı büyütmeyle (pikseller keskin)
/// kutunun altına ortalanır.
class _SpritePainter extends CustomPainter {
  _SpritePainter(this.base, this.overlay);
  final ui.Image? base, overlay;

  @override
  void paint(Canvas canvas, Size size) {
    final b = base;
    if (b == null) return;
    final fit = (size.width / b.width).clamp(0.0, size.height / b.height);
    // 2 kattan büyükse tam sayı (keskin), küçükse kutuyu doldursun.
    final s = fit >= 2 ? fit.floorToDouble() : fit;
    final w = b.width * s, h = b.height * s;
    final dst = Rect.fromLTWH((size.width - w) / 2, size.height - h, w, h);
    final p = Paint()..filterQuality = FilterQuality.none;
    canvas.drawImageRect(
        b, Rect.fromLTWH(0, 0, b.width * 1.0, b.height * 1.0), dst, p);
    final o = overlay;
    if (o != null) {
      canvas.drawImageRect(
          o,
          Rect.fromLTWH(0, 0, o.width * 1.0, o.height * 1.0),
          Rect.fromLTWH(dst.left, dst.top, o.width * s, o.height * s),
          p);
    }
  }

  @override
  bool shouldRepaint(_SpritePainter old) =>
      old.base != base || old.overlay != overlay;
}
