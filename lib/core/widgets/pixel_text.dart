import 'dart:math';

import 'package:flutter/widgets.dart';

import '../utils/pixel_canvas.dart';

/// 5×7 piksel yazı tipi: oyun içi ödül yazıları (COMBO!, SSS…) ve küçük
/// piksel rozetleri için. Yalnız gereken büyük harfler, rakamlar ve birkaç
/// işaret var; tanımsız karakter boşluk sayılır.
/// Çengeli taban çizgisinin altına inen harfler.
const _descenders = {'Ç', 'Ş'};

const Map<String, List<String>> _glyphs = {
  'A': ['.###.', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'],
  'B': ['####.', '#...#', '#...#', '####.', '#...#', '#...#', '####.'],
  'C': ['.###.', '#...#', '#....', '#....', '#....', '#...#', '.###.'],
  'D': ['####.', '#...#', '#...#', '#...#', '#...#', '#...#', '####.'],
  'E': ['#####', '#....', '#....', '####.', '#....', '#....', '#####'],
  'F': ['#####', '#....', '#....', '####.', '#....', '#....', '#....'],
  'G': ['.###.', '#...#', '#....', '#.###', '#...#', '#...#', '.###.'],
  'H': ['#...#', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'],
  'I': ['###', '.#.', '.#.', '.#.', '.#.', '.#.', '###'],
  'J': ['..###', '...#.', '...#.', '...#.', '#..#.', '#..#.', '.##..'],
  'K': ['#...#', '#..#.', '#.#..', '##...', '#.#..', '#..#.', '#...#'],
  'L': ['#....', '#....', '#....', '#....', '#....', '#....', '#####'],
  'M': ['#...#', '##.##', '#.#.#', '#.#.#', '#...#', '#...#', '#...#'],
  'N': ['#...#', '##..#', '#.#.#', '#..##', '#...#', '#...#', '#...#'],
  'O': ['.###.', '#...#', '#...#', '#...#', '#...#', '#...#', '.###.'],
  'P': ['####.', '#...#', '#...#', '####.', '#....', '#....', '#....'],
  'R': ['####.', '#...#', '#...#', '####.', '#.#..', '#..#.', '#...#'],
  'S': ['.####', '#....', '#....', '.###.', '....#', '....#', '####.'],
  'T': ['#####', '..#..', '..#..', '..#..', '..#..', '..#..', '..#..'],
  'U': ['#...#', '#...#', '#...#', '#...#', '#...#', '#...#', '.###.'],
  'V': ['#...#', '#...#', '#...#', '#...#', '#...#', '.#.#.', '..#..'],
  'W': ['#...#', '#...#', '#...#', '#.#.#', '#.#.#', '##.##', '#...#'],
  'X': ['#...#', '#...#', '.#.#.', '..#..', '.#.#.', '#...#', '#...#'],
  'Y': ['#...#', '#...#', '.#.#.', '..#..', '..#..', '..#..', '..#..'],
  'Z': ['#####', '....#', '...#.', '..#..', '.#...', '#....', '#####'],
  // Türkçe harfler tam boy büyük harftir (9 satır). İ Ö Ü Ğ: nokta/şapka
  // gövdenin üstünde bir boş satırla; Ç Ş: çengel taban çizgisinin altında.
  'Ç': [
    '.###.',
    '#...#',
    '#....',
    '#....',
    '#....',
    '#...#',
    '.###.',
    '..#..',
    '.##..'
  ],
  'Ğ': [
    '.###.',
    '.....',
    '.###.',
    '#...#',
    '#....',
    '#.###',
    '#...#',
    '#...#',
    '.###.'
  ],
  'İ': ['.#.', '...', '###', '.#.', '.#.', '.#.', '.#.', '.#.', '###'],
  'Ö': [
    '.#.#.',
    '.....',
    '.###.',
    '#...#',
    '#...#',
    '#...#',
    '#...#',
    '#...#',
    '.###.'
  ],
  'Ş': [
    '.####',
    '#....',
    '#....',
    '.###.',
    '....#',
    '....#',
    '####.',
    '..#..',
    '.##..'
  ],
  'Ü': [
    '.#.#.',
    '.....',
    '#...#',
    '#...#',
    '#...#',
    '#...#',
    '#...#',
    '#...#',
    '.###.'
  ],
  '0': ['.###.', '#...#', '#..##', '#.#.#', '##..#', '#...#', '.###.'],
  '1': ['..#..', '.##..', '..#..', '..#..', '..#..', '..#..', '.###.'],
  '2': ['.###.', '#...#', '....#', '...#.', '..#..', '.#...', '#####'],
  '3': ['####.', '....#', '....#', '.###.', '....#', '....#', '####.'],
  '4': ['...#.', '..##.', '.#.#.', '#..#.', '#####', '...#.', '...#.'],
  '5': ['#####', '#....', '####.', '....#', '....#', '#...#', '.###.'],
  '6': ['.###.', '#....', '#....', '####.', '#...#', '#...#', '.###.'],
  '7': ['#####', '....#', '...#.', '..#..', '.#...', '.#...', '.#...'],
  '8': ['.###.', '#...#', '#...#', '.###.', '#...#', '#...#', '.###.'],
  '9': ['.###.', '#...#', '#...#', '.####', '....#', '....#', '.###.'],
  '!': ['##', '##', '##', '##', '##', '..', '##'],
  '+': ['.....', '..#..', '..#..', '#####', '..#..', '..#..', '.....'],
  '×': ['.....', '#...#', '.#.#.', '..#..', '.#.#.', '#...#', '.....'],
  '·': ['..', '..', '..', '##', '##', '..', '..'],
  '-': ['...', '...', '...', '###', '...', '...', '...'],
  ':': ['.', '.', '#', '.', '.', '#', '.'],
  '.': ['.', '.', '.', '.', '.', '.', '#'],
  ',': ['..', '..', '..', '..', '..', '.#', '#.'],
  '%': ['##..#', '##.#.', '...#.', '..#..', '.#...', '.#.##', '#..##'],
  '/': ['....#', '...#.', '...#.', '..#..', '.#...', '.#...', '#....'],
  ' ': ['..', '..', '..', '..', '..', '..', '..'],
};

/// Bir yazının piksel katmanları (gölge, kontur, üç tonlu dolgu), harf
/// harf. Birimler piksel karesidir; [paint] her kareyi [px] boyunda çizer.
/// Kontur her harfin çevresine 1 kare taşar, gölge 1 kare aşağıdadır.
class PixelTextLayout {
  PixelTextLayout(
    String text, {
    required Color color,
    Color? light,
    Color? dark,
    this.outline = const Color(0xFF141B33),
    this.shadow = const Color(0xFF070B18),
  })  : light = light ?? Color.lerp(color, const Color(0xFFFFFFFF), .55)!,
        dark = dark ?? Color.lerp(color, const Color(0xFF000000), .28)!,
        fill = color {
    var x = 1;
    final chars = [
      for (final rune in text.toUpperCase().runes) String.fromCharCode(rune)
    ];
    final glyphs = [for (final c in chars) _glyphs[c] ?? _glyphs[' ']!];
    // Noktalı / şapkalı harf varsa yazı o kadar aşağı iner, çengelli harf
    // varsa alta yer açılır; ikisi de yoksa yükseklik değişmez.
    var up = 0, down = 0;
    for (var i = 0; i < chars.length; i++) {
      final extra = glyphs[i].length - 7;
      if (_descenders.contains(chars[i])) {
        down = max(down, extra);
      } else {
        up = max(up, extra);
      }
    }
    top = up;
    bottom = down;
    for (var i = 0; i < glyphs.length; i++) {
      final rows = glyphs[i];
      final g = _Glyph(x, rows.first.length);
      final accent = _descenders.contains(chars[i]) ? 0 : rows.length - 7;
      for (var y = 0; y < rows.length; y++) {
        final body = y - accent; // gövde satırı; üstündeki işaretler < 0
        for (var cx = 0; cx < rows[y].length; cx++) {
          if (rows[y][cx] != '#') continue;
          final ux = (x + cx).toDouble(), uy = body + 1.0 + top;
          g.outline.addRect(Rect.fromLTWH(ux - 1, uy - 1, 3, 3));
          final band = body < 2 ? 0 : (body < 5 ? 1 : 2);
          [g.light, g.fill, g.dark][band].addRect(Rect.fromLTWH(ux, uy, 1, 1));
          g.cells.add((x + cx, body + 1 + top, band));
        }
      }
      g.shadow = g.outline.shift(const Offset(1, 1));
      _letters.add(g);
      x += rows.first.length + 1;
    }
    width = x + 1; // son harften sonraki boşluk yerine sağ kontur + gölge
  }

  final Color fill, light, dark, outline, shadow;
  final List<_Glyph> _letters = [];

  /// Kontur ve gölge dahil kare cinsinden boyut.
  late final int width;

  /// İşaretsiz yazının yüksekliği; [extent] işaretli harflerle birlikte.
  static const int height = 10;
  late final int top, bottom;
  int get extent => height + top + bottom;
  int get letterCount => _letters.length;

  /// [origin] sol üst köşedir. [lift] harf başına yukarı kayma (kare
  /// cinsinden; dalga/zıplama). [tint] verilirse harf başına dolgu rengi.
  void paint(Canvas canvas, Offset origin, double px,
      {double Function(int letter)? lift, Color Function(int letter)? tint}) {
    final paint = Paint()..isAntiAlias = false;
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(px);
    // Gölgeler önce: komşu harfin konturu üstüne binmesin.
    for (var pass = 0; pass < 3; pass++) {
      for (var i = 0; i < _letters.length; i++) {
        final dy = (lift?.call(i) ?? 0).roundToDouble();
        canvas.save();
        canvas.translate(0, -dy);
        _pass(canvas, _letters[i], pass, paint, tint?.call(i));
        canvas.restore();
      }
    }
    canvas.restore();
  }

  /// Dolgunun üç tonu (açık, ana, koyu); [tint] verilirse ondan türetilir.
  (Color, Color, Color) _tones(Color? tint) {
    final base = tint ?? fill;
    return (
      tint == null ? light : Color.lerp(base, const Color(0xFFFFFFFF), .55)!,
      base,
      tint == null ? dark : Color.lerp(base, const Color(0xFF000000), .28)!,
    );
  }

  void _pass(Canvas canvas, _Glyph g, int pass, Paint paint, Color? tint) {
    switch (pass) {
      case 0:
        canvas.drawPath(g.shadow, paint..color = shadow);
      case 1:
        canvas.drawPath(g.outline, paint..color = outline);
      default:
        final (up, base, down) = _tones(tint);
        canvas.drawPath(g.light, paint..color = up);
        canvas.drawPath(g.fill, paint..color = base);
        canvas.drawPath(g.dark, paint..color = down);
    }
  }

  /// [letter] harfini tek başına (gölge, kontur, dolgu) çizer; [origin]
  /// harf kutusunun ([letterBox]) sol üst köşesidir.
  void paintLetter(Canvas canvas, int letter, Offset origin, double px,
      {Color? tint}) {
    final paint = Paint()..isAntiAlias = false;
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(px);
    canvas.translate(-letterBox(letter).left, 0);
    for (var pass = 0; pass < 3; pass++) {
      _pass(canvas, _letters[letter], pass, paint, tint);
    }
    canvas.restore();
  }

  /// Yazıyı 1 kare = 1 piksel olarak işlemci tuvaline çizer (sol üst köşe
  /// [dx], [dy] karede). [only] verilirse yalnız o harf.
  void paintPixels(PixelCanvas canvas, int dx, int dy,
      {int? only, Color? tint}) {
    final (up, base, down) = _tones(tint);
    final bands = [up, base, down];
    for (var pass = 0; pass < 3; pass++) {
      for (var i = 0; i < _letters.length; i++) {
        if (only != null && i != only) continue;
        for (final (x, y, band) in _letters[i].cells) {
          final (l, t) = (x + dx, y + dy);
          switch (pass) {
            case 0:
              canvas.fillRect(Rect.fromLTWH(l.toDouble(), t.toDouble(), 3, 3),
                  shadow); // kontur kutusu 1 kare aşağı-sağda
            case 1:
              canvas.fillRect(Rect.fromLTWH(l - 1.0, t - 1.0, 3, 3), outline);
            default:
              canvas.fillRect(
                  Rect.fromLTWH(l.toDouble(), t.toDouble(), 1, 1), bands[band]);
          }
        }
      }
    }
  }

  /// [letter] harfinin kontur ve gölge dahil kutusu (kare cinsinden; x
  /// yazının solundan).
  Rect letterBox(int letter) {
    final g = _letters[letter];
    return Rect.fromLTWH(g.x - 1.0, 0, g.w + 3.0, extent.toDouble());
  }

  /// [letter] harfinin 1 kare = 1 piksel görüntüsü ([letterBox] boyunda).
  /// Animasyonda her karede yüzlerce kareden oluşan yolu yeniden çizmek
  /// yerine bu görüntü en-yakın-komşu büyütülerek çizilir (iPhone'da
  /// akıcılık); işlemcide üretildiği için GPU'yu da bekletmez.
  PixelCanvas letterPixels(int letter, {Color? tint}) {
    final box = letterBox(letter);
    final canvas = PixelCanvas(box.width.round(), box.height.round());
    paintPixels(canvas, -box.left.round(), 0, only: letter, tint: tint);
    return canvas;
  }
}

class _Glyph {
  _Glyph(this.x, this.w);
  final int x, w;
  final outline = Path(), light = Path(), fill = Path(), dark = Path();
  late final Path shadow;

  /// Dolgu kareleri: (x, y, ton) — ton 0 açık, 1 ana, 2 koyu.
  final cells = <(int, int, int)>[];
}

/// Arayüzde küçük piksel yazı (rozet, başlık).
class PixelText extends StatelessWidget {
  const PixelText(
    this.text, {
    super.key,
    this.color = const Color(0xFFFFD568),
    this.px = 2,
  });

  final String text;
  final Color color;
  final double px;

  @override
  Widget build(BuildContext context) {
    final layout = PixelTextLayout(text, color: color);
    return Semantics(
      label: text,
      child: SizedBox(
        width: layout.width * px,
        height: layout.extent * px,
        child: CustomPaint(painter: _PixelTextPainter(layout, px)),
      ),
    );
  }
}

class _PixelTextPainter extends CustomPainter {
  _PixelTextPainter(this.layout, this.px);
  final PixelTextLayout layout;
  final double px;

  @override
  void paint(Canvas canvas, Size size) => layout.paint(canvas, Offset.zero, px);

  @override
  bool shouldRepaint(_PixelTextPainter old) =>
      old.layout != layout || old.px != px;
}
