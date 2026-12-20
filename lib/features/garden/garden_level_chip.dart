// Bahçe Seviyesi için küçük HUD rozeti: piksel kalp içinde seviye numarası,
// yanında sonraki seviyeye ince ilerleme çubuğu; alınabilir ödül varsa kalbin
// köşesinde atan küçük bir nokta. Saf bileşendir; uygulama durumuna erişmez.

import 'package:flutter/material.dart';

import '../../core/widgets/pressable.dart';
import 'garden_progress_api.dart' show GardenProgress;

const _font = 'PixelifySans';
const _fontFallback = ['Inter'];
const _paper = Color(0xFFFFF4DE);
const _border = Color(0xFF7A4A2E);
const _heart = Color(0xFFE0457B);
const _heartDark = Color(0xFF8E1F45);
const _heartLight = Color(0xFFFF9BBD);
const _barBg = Color(0xFFE7D1A4);
const _barFill = Color(0xFFE0457B);
const _dot = Color(0xFFFFC23D);
const _dotRim = Color(0xFF9A6612);

/// Kalbin piksel deseni (9×8).
const _heartRows = [
  '.XXX.XXX.',
  'XXXXXXXXX',
  'XXXXXXXXX',
  'XXXXXXXXX',
  '.XXXXXXX.',
  '..XXXXX..',
  '...XXX...',
  '....X....',
];

/// Bahçe seviyesini gösteren küçük rozet; dokununca [onTap] (seviye listesi).
class GardenLevelChip extends StatelessWidget {
  const GardenLevelChip({super.key, required this.progress, this.onTap});

  final GardenProgress progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final label = p.maxed
        ? 'Bahçe seviyesi ${p.level}, ${p.title}. En yüksek seviye.'
        : 'Bahçe seviyesi ${p.level}, ${p.title}. Sonraki seviyeye '
            '${p.toNext} aşk puanı.${p.hasClaimable ? ' Alınacak ödül var.' : ''}';
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        height: 26,
        padding: const EdgeInsets.fromLTRB(3, 2, 6, 2),
        decoration: BoxDecoration(
          color: _paper,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _border, width: 1.5),
          boxShadow: const [
            BoxShadow(
                color: Color(0x40000000), blurRadius: 3, offset: Offset(0, 1)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PixelHeartBadge(level: p.level, pulse: p.hasClaimable),
            const SizedBox(width: 4),
            _Bar(fraction: p.fraction),
          ],
        ),
      ),
    );
  }
}

/// Piksel kalp ve içindeki seviye numarası; [pulse] ise köşede atan nokta.
class PixelHeartBadge extends StatelessWidget {
  const PixelHeartBadge(
      {super.key, required this.level, this.pulse = false, this.size = 22});

  final int level;
  final bool pulse;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 8 / 9,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: CustomPaint(painter: _HeartPainter())),
          Positioned.fill(
            bottom: size * 0.12,
            child: Center(
              child: Text(
                '$level',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: _font,
                  fontFamilyFallback: _fontFallback,
                  fontSize: size * (level >= 10 ? 0.42 : 0.5),
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  shadows: const [
                    Shadow(color: _heartDark, offset: Offset(1, 1)),
                  ],
                ),
              ),
            ),
          ),
          if (pulse)
            Positioned(
                right: -3,
                top: -3,
                child: PulsingDot(key: const ValueKey('glevel-dot'))),
        ],
      ),
    );
  }
}

class _HeartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final px = size.width / 9, py = size.height / 8;
    final dark = Paint()..color = _heartDark;
    final fill = Paint()..color = _heart;
    final light = Paint()..color = _heartLight;
    for (var y = 0; y < _heartRows.length; y++) {
      for (var x = 0; x < 9; x++) {
        if (_heartRows[y][x] != 'X') continue;
        final edge = y == _heartRows.length - 1 ||
            x == 0 ||
            x == 8 ||
            _heartRows[y][x - 1] != 'X' ||
            _heartRows[y][x + 1] != 'X' ||
            y + 1 >= _heartRows.length ||
            _heartRows[y + 1][x] != 'X' ||
            y == 0 ||
            _heartRows[y - 1][x] != 'X';
        final shine = !edge && y == 1 && (x == 2 || x == 3);
        canvas.drawRect(
            Rect.fromLTWH(x * px, y * py, px + 0.5, py + 0.5),
            edge
                ? dark
                : shine
                    ? light
                    : fill);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Alınabilir ödülü haber veren, hafifçe atan küçük altın nokta.
class PulsingDot extends StatefulWidget {
  const PulsingDot({super.key, this.size = 8});
  final double size;

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(begin: 0.75, end: 1.15)
          .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: _dot,
          shape: BoxShape.circle,
          border: Border.all(color: _dotRim, width: 1.2),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.fraction});
  final double fraction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 6,
      decoration: BoxDecoration(
        color: _barBg,
        borderRadius: BorderRadius.circular(1),
        border: Border.all(color: _border, width: 1),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        key: const ValueKey('glevel-bar'),
        widthFactor: fraction.clamp(0.0, 1.0),
        heightFactor: 1,
        child: const ColoredBox(color: _barFill),
      ),
    );
  }
}
