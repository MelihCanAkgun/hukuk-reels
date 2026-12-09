import 'package:flutter/widgets.dart';

/// 9×9 piksel altın (her yerde aynı simge: oyunlar, kumbara, market).
/// Doğrudan dikdörtgenlerle çizilir; görüntü üretmez, her karede ucuzdur.
const List<String> _coin = [
  '..OOOOO..',
  '.OYYYYYO.',
  'OYWYYYYDO',
  'OYWYDDYDO',
  'OYYYDYYDO',
  'OYYYDDYDO',
  'OYYYYYDDO',
  '.ODDDDDO.',
  '..OOOOO..',
];

const Map<String, Color> _ink = {
  'O': Color(0xFF6B3A10),
  'Y': Color(0xFFFFC93C),
  'W': Color(0xFFFFF4C2),
  'D': Color(0xFFE08A1E),
};

/// [canvas]'a ([x],[y]) sol üstten, piksel başına [px] boyutunda altın çizer.
void paintGoldCoin(Canvas canvas, double x, double y, double px,
    {double squash = 1}) {
  final paint = Paint()..isAntiAlias = false;
  // Dönme etkisi: [squash] < 1 iken yatayda daralır (ortalanır).
  final w = 9 * px * squash, x0 = x + (9 * px - w) / 2;
  for (var r = 0; r < 9; r++) {
    final row = _coin[r];
    for (var c = 0; c < 9; c++) {
      final col = _ink[row[c]];
      if (col == null) continue;
      paint.color = col;
      canvas.drawRect(
          Rect.fromLTWH(
              x0 + c * px * squash, y + r * px, px * squash + .01, px + .01),
          paint);
    }
  }
}

/// Altın simgesi widget'ı.
class GoldCoin extends StatelessWidget {
  const GoldCoin({super.key, this.px = 2, this.squash = 1});
  final double px, squash;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 9 * px,
        height: 9 * px,
        child: CustomPaint(painter: _CoinPainter(px, squash)),
      );
}

class _CoinPainter extends CustomPainter {
  _CoinPainter(this.px, this.squash);
  final double px, squash;
  @override
  void paint(Canvas canvas, Size size) =>
      paintGoldCoin(canvas, 0, 0, px, squash: squash);
  @override
  bool shouldRepaint(_CoinPainter old) => old.px != px || old.squash != squash;
}
