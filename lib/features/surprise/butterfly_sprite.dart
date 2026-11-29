import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Izgara boyutu (tüm karelerde aynı).
const int kButterflyGridWidth = 19;
const int kButterflyGridHeight = 17;

/// Karakter → renk paleti ('.' boş).
const Map<String, Color> kButterflyPalette = {
  'o': Color(0xFF3E6FA8), // dış hat koyu mavi
  'B': Color(0xFFA7D8F5), // ana bebek mavisi
  'L': Color(0xFFCDEBFB), // açık mavi
  'H': Color(0xFFF2FAFF), // parlak vurgu
  'D': Color(0xFF6FB3E3), // koyu benek mavisi
  'W': Color(0xFFFFFFFF), // beyaz benek
  'k': Color(0xFF2E3A5C), // gövde koyu lacivert
  'a': Color(0xFFFFE3F1), // anten ucu açık pembe-beyaz
};

/// Sol yarı + orta sütundan (10 karakter) simetrik 19 karakterlik kare üretir.
List<String> _mirror(List<String> leftHalf) {
  return List<String>.unmodifiable([
    for (final row in leftHalf)
      '$row${String.fromCharCodes(row.codeUnits.sublist(0, row.length - 1).reversed)}',
  ]);
}

/// Kanat çırpma kareleri: kButterflyFrames[i] = 17 satırlık, her satırı 19 karakterlik String listesi.
/// Sıra: 0 (tam açık) → 1 (yarı kapalı, yukarı) → 2 (neredeyse kapalı) → 3 (yarı açık, aşağı).
final List<List<String>> kButterflyFrames = List<List<String>>.unmodifiable([
  // Kare 0: kanatlar tam açık (üst ve alt kanatlarda beyaz/koyu mavi benekler).
  _mirror(const [
    '......a...',
    '.......k..',
    '..oooo..k.',
    '.oHHLBo..k',
    'oHLBBWBo.k',
    'oLWWBBDLok',
    'oBWWBBBLBk',
    'oLBBBDLBBk',
    '.oBWBLBBBk',
    '..oBBBBLBk',
    '...oooooBk',
    '..oHLBBLBk',
    '..oLWBBLBk',
    '..oLBBDBBk',
    '...oBBLBok',
    '....oBLo..',
    '.....oo...',
  ]),
  // Kare 1: kanatlar yarı kapalı (yukarı kalkık, yatayda ~%60 genişlik, benekler seçilir).
  _mirror(const [
    '......a...',
    '....oo.k..',
    '...oHLo.k.',
    '...oLWBo.k',
    '...oLWBLok',
    '...oLBBDok',
    '...oLBBBLk',
    '....oBWBBk',
    '....oBBDBk',
    '.....oooBk',
    '....oHLBBk',
    '....oLWBBk',
    '....oLBDBk',
    '.....oBLok',
    '......oo.k',
    '..........',
    '..........',
  ]),
  // Kare 2: kanatlar neredeyse kapalı (gövdenin iki yanında 1-3 px ince dik kenarlar).
  _mirror(const [
    '......a...',
    '.......k..',
    '......o.k.',
    '......oH.k',
    '......oWok',
    '......oLBk',
    '......oBDk',
    '......oLBk',
    '.......oBk',
    '.......ook',
    '......oLBk',
    '......oWBk',
    '.......oBk',
    '.......ook',
    '.........k',
    '..........',
    '..........',
  ]),
  // Kare 3: kanatlar yeniden açılırken ara kare (kare 1'e benzer, 1 px aşağıda).
  _mirror(const [
    '......a...',
    '.......k..',
    '....oo..k.',
    '...oHLo..k',
    '...oLWBo.k',
    '...oLWBLok',
    '...oLBBDok',
    '...oLBBBLk',
    '....oBWBBk',
    '....oBBDBk',
    '.....oooBk',
    '....oHLBBk',
    '....oLWBBk',
    '....oLBDBk',
    '.....oBLok',
    '......oo..',
    '..........',
  ]),
]);

/// Bir tam kanat çırpma döngüsünün süresi (4 kare).
const Duration kButterflyFlapPeriod = Duration(milliseconds: 360);

/// [seconds] anında gösterilecek kare indeksi (0..3). [speed] çırpma hız çarpanı
/// (1.0 = normal, 2.0 = iki kat hızlı). seconds < 0 için 0 döner. Sıra: 0,1,2,3,0,...
int butterflyFrameAt(double seconds, {double speed = 1.0}) {
  if (seconds < 0 || !seconds.isFinite || speed <= 0 || !speed.isFinite) {
    return 0;
  }
  final periodSeconds = kButterflyFlapPeriod.inMicroseconds / 1e6;
  final frameCount = kButterflyFrames.length;
  final cycle = (seconds * speed) / periodSeconds;
  // Tam sınır katlarında kayan nokta yuvarlama sapmasını önlemek için küçük pay.
  final phase = (cycle + 1e-9) % 1.0;
  return (phase * frameCount).floor() % frameCount;
}

class _PixelCell {
  const _PixelCell(this.x, this.y, this.color);

  final int x;
  final int y;
  final Color color;
}

/// Çizim sırasında string bölme/harita araması yapmamak için önceden derlenmiş piksel listeleri.
final List<List<_PixelCell>> _compiledFrames =
    List<List<_PixelCell>>.unmodifiable([
  for (final frame in kButterflyFrames)
    List<_PixelCell>.unmodifiable([
      for (var y = 0; y < frame.length; y++)
        for (var x = 0; x < frame[y].length; x++)
          if (frame[y][x] != '.')
            _PixelCell(x, y, kButterflyPalette[frame[y][x]]!),
    ]),
]);

/// Piksel tarzı hale katmanları: (renk, taban alfa, çakışmayan yatay bantlar).
/// Her bant: (sol sütun, genişlik, üst satır, yükseklik) — 19x17 ızgarası içinde.
const List<(Color, double, List<(int, int, int, int)>)> _glowRings = [
  (
    Color(0xFFA7D8F5),
    0.12,
    [
      (5, 9, 1, 1),
      (3, 13, 2, 2),
      (1, 17, 4, 2),
      (0, 19, 6, 5),
      (1, 17, 11, 2),
      (3, 13, 13, 2),
      (5, 9, 15, 1),
    ],
  ),
  (
    Color(0xFFCDEBFB),
    0.18,
    [
      (6, 7, 3, 1),
      (4, 11, 4, 2),
      (2, 15, 6, 5),
      (4, 11, 11, 2),
      (6, 7, 13, 1),
    ],
  ),
  (
    Color(0xFFF2FAFF),
    0.24,
    [
      (7, 5, 5, 1),
      (5, 9, 6, 5),
      (7, 5, 11, 1),
    ],
  ),
];

/// Bir kareyi verilen alana ortalayarak, tam sayı piksel boyutuyla çizer.
class ButterflyPainter extends CustomPainter {
  const ButterflyPainter({required this.frame, this.glow = 0.0});

  /// Çizilecek kare indeksi (0..3; aralık dışıysa % 4 ile sarılır).
  final int frame;

  /// 0..1: kelebeğin arkasında yumuşak, piksel tarzı açık mavi hale (0 = yok).
  final double glow;

  static final Paint _paint = Paint()..isAntiAlias = false;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final pixel = math.max(
      1.0,
      math
          .min(
            size.width / kButterflyGridWidth,
            size.height / kButterflyGridHeight,
          )
          .floorToDouble(),
    );

    final spriteWidth = kButterflyGridWidth * pixel;
    final spriteHeight = kButterflyGridHeight * pixel;
    final originX = ((size.width - spriteWidth) / 2).floorToDouble();
    final originY = ((size.height - spriteHeight) / 2).floorToDouble();

    final clampedGlow = glow.clamp(0.0, 1.0);
    if (clampedGlow > 0) {
      for (final (color, baseAlpha, bands) in _glowRings) {
        _paint.color = color.withValues(alpha: baseAlpha * clampedGlow);
        for (final (x, w, y, h) in bands) {
          canvas.drawRect(
            Rect.fromLTWH(
              originX + x * pixel,
              originY + y * pixel,
              w * pixel,
              h * pixel,
            ),
            _paint,
          );
        }
      }
    }

    final frameIndex = frame % _compiledFrames.length;
    final cells = _compiledFrames[frameIndex];
    for (final cell in cells) {
      _paint.color = cell.color;
      canvas.drawRect(
        Rect.fromLTWH(
          originX + cell.x * pixel,
          originY + cell.y * pixel,
          pixel,
          pixel,
        ),
        _paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant ButterflyPainter oldDelegate) =>
      oldDelegate.frame != frame || oldDelegate.glow != glow;
}

/// Hazır widget: boyutu gridWidth*pixelSize x gridHeight*pixelSize.
class ButterflySprite extends StatelessWidget {
  const ButterflySprite({
    super.key,
    required this.frame,
    this.pixelSize = 3.0,
    this.glow = 0.0,
  });

  final int frame;
  final double pixelSize;
  final double glow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: kButterflyGridWidth * pixelSize,
      height: kButterflyGridHeight * pixelSize,
      child: CustomPaint(
        painter: ButterflyPainter(frame: frame, glow: glow),
      ),
    );
  }
}
