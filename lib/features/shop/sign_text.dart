import 'package:flutter/widgets.dart';

/// Bahçenin tabela ve başlık yazısı (oyunların harfleri `PixelText`): Alagard, bir yazı karesi
/// kalınlığında koyu kontur ve altında gölge.
///
/// Alagard 16 kareye çizilmiştir; [size] 16'nın katı olunca kareler ekranda
/// tam piksele oturur.
class SignText extends StatelessWidget {
  const SignText(
    this.text, {
    super.key,
    this.color = const Color(0xFFFFD568),
    this.size = 32,
  });

  final String text;
  final Color color;
  final double size;

  static const _outline = Color(0xFF2B1509);

  /// Kontur (sekiz yön) ve bir kare aşağı uzayan gölgesi. Bulanıklık yok:
  /// kenarlar yazının kendi kareleri gibi keskin kalır.
  static List<Shadow> outline(double size) {
    final k = size / 16;
    return [
      for (var y = -1; y <= 2; y++)
        for (var x = -1; x <= 1; x++)
          if (x != 0 || y != 0)
            Shadow(color: _outline, offset: Offset(x * k, y * k)),
    ];
  }

  @override
  Widget build(BuildContext context) => Padding(
        // Kontur yazının kutusundan yana taşar.
        padding: EdgeInsets.symmetric(horizontal: size / 16),
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: 'Alagard',
            fontSize: size,
            height: 1,
            color: color,
            letterSpacing: 0,
            decoration: TextDecoration.none,
            shadows: outline(size),
          ),
        ),
      );
}
