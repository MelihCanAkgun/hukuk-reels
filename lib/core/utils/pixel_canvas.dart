import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Piksel sanatını GPU'ya uğramadan, işlemcide bir RGBA tamponuna çizer ve
/// ondan [ui.Image] üretir.
///
/// Neden: iPhone/Safari'nin varsayılan motoru CanvasKit'te
/// `Picture.toImageSync`, resmi ayrı bir WebGL bağlamında çizip pikselleri
/// GPU'dan geri okur (readPixels); boyut değişince o tuvali de yeniden kurar.
/// Her çağrı GPU'yu bekletir. Oyunlarda ilk kez görünen sprite, katman ve
/// kutlama yazılarındaki "bir kez takılıp sonra düzelme" bundandı.
/// [toImage] ise pikselleri doğrudan görüntüye çevirir (GPU beklemesi yok).
///
/// Yalnız yumuşatmasız, düz renkli dikdörtgen desteklenir: oyunların
/// sprite/katman pişirme kodu yalnız bunu kullanır. Kurallar GPU'nunkiyle
/// aynıdır: merkezi dikdörtgenin içinde kalan pikseller boyanır, yarı saydam
/// renk alttakinin üstüne karışır (src-over).
class PixelCanvas {
  PixelCanvas(this.width, this.height)
      : assert(width > 0 && height > 0),
        _px = Uint8List(width * height * 4);

  final int width, height;

  /// Önceden çarpılmış (premultiplied) RGBA.
  final Uint8List _px;

  /// `Canvas.drawRect` ile aynı imza: pişirme kodu yalnız tuvali değiştirir.
  /// [paint]'ten yalnız renk okunur (yumuşatmasız sayılır).
  void drawRect(ui.Rect rect, ui.Paint paint) => fillRect(rect, paint.color);

  void fillRect(ui.Rect rect, ui.Color color) {
    final x0 = math.max(0, (rect.left - .5).ceil());
    final x1 = math.min(width, (rect.right - .5).ceil());
    final y0 = math.max(0, (rect.top - .5).ceil());
    final y1 = math.min(height, (rect.bottom - .5).ceil());
    if (x0 >= x1 || y0 >= y1) return;
    final a = (color.a * 255).round().clamp(0, 255);
    if (a == 0) return;
    int pre(double c) => ((c * 255).round().clamp(0, 255) * a + 127) ~/ 255;
    final r = pre(color.r), g = pre(color.g), b = pre(color.b);
    final px = _px;
    if (a == 255) {
      for (var y = y0; y < y1; y++) {
        var i = (y * width + x0) * 4;
        for (var x = x0; x < x1; x++, i += 4) {
          px[i] = r;
          px[i + 1] = g;
          px[i + 2] = b;
          px[i + 3] = 255;
        }
      }
      return;
    }
    final inv = 255 - a;
    for (var y = y0; y < y1; y++) {
      var i = (y * width + x0) * 4;
      for (var x = x0; x < x1; x++, i += 4) {
        px[i] = r + (px[i] * inv + 127) ~/ 255;
        px[i + 1] = g + (px[i + 1] * inv + 127) ~/ 255;
        px[i + 2] = b + (px[i + 2] * inv + 127) ~/ 255;
        px[i + 3] = a + (px[i + 3] * inv + 127) ~/ 255;
      }
    }
  }

  /// Işık: merkezi ([cx], [cy]) olan elipsin içindeki dolu pikselleri
  /// [color]'a doğru karıştırır. Oran dışa doğru [steps] basamakta azalır;
  /// basamak sınırları satranç deseniyle geçer (piksel sanatı ışık havuzu).
  void glow(double cx, double cy, double rx, double ry, ui.Color color,
      double strength,
      {int steps = 3}) {
    final x0 = math.max(0, (cx - rx).floor());
    final x1 = math.min(width - 1, (cx + rx).ceil());
    final y0 = math.max(0, (cy - ry).floor());
    final y1 = math.min(height - 1, (cy + ry).ceil());
    final lr = color.r * 255, lg = color.g * 255, lb = color.b * 255;
    final px = _px;
    for (var y = y0; y <= y1; y++) {
      final dy = (y + .5 - cy) / ry;
      for (var x = x0; x <= x1; x++) {
        final dx = (x + .5 - cx) / rx;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d >= 1) continue;
        final v = (1 - d) * steps;
        var band = v.ceil();
        if (v - v.floor() < .35 && (x + y).isEven) band--;
        if (band <= 0) continue;
        final k = band / steps * strength;
        final i = (y * width + x) * 4;
        final a = px[i + 3];
        if (a == 0) continue;
        final m = a / 255;
        px[i] = (px[i] + (lr * m - px[i]) * k).round().clamp(0, a);
        px[i + 1] = (px[i + 1] + (lg * m - px[i + 1]) * k).round().clamp(0, a);
        px[i + 2] = (px[i + 2] + (lb * m - px[i + 2]) * k).round().clamp(0, a);
      }
    }
  }

  /// Dış hat: dört komşusundan biri dolu olan boş pikselleri [color] ile
  /// boyar (sprite'ın çevresine tek piksellik çizgi).
  void outline(ui.Color color) {
    final px = _px, row = width * 4;
    final hits = <int>[];
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final i = (y * width + x) * 4;
        if (px[i + 3] != 0) continue;
        if ((x > 0 && px[i - 1] != 0) ||
            (x < width - 1 && px[i + 7] != 0) ||
            (y > 0 && px[i - row + 3] != 0) ||
            (y < height - 1 && px[i + row + 3] != 0)) {
          hits.add(i);
        }
      }
    }
    final a = (color.a * 255).round().clamp(0, 255);
    int pre(double c) => ((c * 255).round().clamp(0, 255) * a + 127) ~/ 255;
    final r = pre(color.r), g = pre(color.g), b = pre(color.b);
    for (final i in hits) {
      px[i] = r;
      px[i + 1] = g;
      px[i + 2] = b;
      px[i + 3] = a;
    }
  }

  /// [src]'yi ([dx], [dy]) konumuna src-over ile kopyalar.
  void blit(PixelCanvas src, int dx, int dy) {
    final s = src._px, d = _px;
    for (var sy = 0; sy < src.height; sy++) {
      final y = dy + sy;
      if (y < 0 || y >= height) continue;
      for (var sx = 0; sx < src.width; sx++) {
        final x = dx + sx;
        if (x < 0 || x >= width) continue;
        final si = (sy * src.width + sx) * 4, di = (y * width + x) * 4;
        final sa = s[si + 3];
        if (sa == 0) continue;
        if (sa == 255) {
          d[di] = s[si];
          d[di + 1] = s[si + 1];
          d[di + 2] = s[si + 2];
          d[di + 3] = 255;
          continue;
        }
        final inv = 255 - sa;
        for (var k = 0; k < 4; k++) {
          d[di + k] = s[si + k] + (d[di + k] * inv + 127) ~/ 255;
        }
      }
    }
  }

  /// [x], [y] pikselinin rengi (testler için; önceden çarpılmamış).
  ui.Color pixel(int x, int y) {
    final i = (y * width + x) * 4;
    final a = _px[i + 3];
    if (a == 0) return const ui.Color(0x00000000);
    int un(int c) => (c * 255 + a ~/ 2) ~/ a;
    return ui.Color.fromARGB(a, un(_px[i]), un(_px[i + 1]), un(_px[i + 2]));
  }

  /// GPU beklemesiz görüntü (bir sonraki olay döngüsünde hazır olur).
  Future<ui.Image> toImage() {
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
        _px, width, height, ui.PixelFormat.rgba8888, done.complete);
    return done.future;
  }

  /// Hemen gereken (önceden hazırlanmamış) görüntü için yedek yol: aynı
  /// pikseller, satır satır birleştirilmiş dikdörtgenlerle `toImageSync`
  /// üzerinden. GPU'yu bekletir; yalnız ısıtma yetişmediğinde kullanılır.
  ui.Image toImageSync() {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final paint = ui.Paint()
      ..isAntiAlias = false
      ..blendMode = ui.BlendMode.src;
    final words = _px.buffer.asUint32List(_px.offsetInBytes, width * height);
    for (var y = 0; y < height; y++) {
      final row = y * width;
      var x = 0;
      while (x < width) {
        final v = words[row + x];
        var end = x + 1;
        while (end < width && words[row + end] == v) {
          end++;
        }
        if (_px[(row + x) * 4 + 3] != 0) {
          paint.color = pixel(x, y);
          canvas.drawRect(
              ui.Rect.fromLTWH(
                  x.toDouble(), y.toDouble(), (end - x).toDouble(), 1),
              paint);
        }
        x = end;
      }
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();
    return image;
  }
}
