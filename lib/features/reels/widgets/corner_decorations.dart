import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../../../core/config/app_config.dart';
import '../../../core/services/engine_bridge.dart';
import '../../../core/utils/packed_asset.dart';

/// Soru kartının dört köşesine yerleştirilen dekoratif görseller.
///
/// Kartın İÇİNDE, içeriğin (yazıların) ARKASINDA çizilir; bu yüzden hiçbir
/// yazıyı kapatmaz ama kartın boş köşe alanlarında net görünür.
/// Kart Stack'inin ilk (en alttaki) çocuğu olarak kullanılmalıdır.
class CornerDecorations extends StatelessWidget {
  const CornerDecorations({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.showCornerImages || AppConfig.cornerImages.isEmpty) {
      return const SizedBox.shrink();
    }

    const imgs = AppConfig.cornerImages;
    const s = AppConfig.cornerImageSize;
    const o = AppConfig.cornerImageOpacity;
    const bleed = s * 0.22; // köşeden hafif taşma

    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          children: [
            if (imgs.isNotEmpty)
              _img(imgs[0], s, o, top: -bleed, left: -bleed, angle: -0.12),
            if (imgs.length > 1)
              _img(imgs[1], s, o, top: -bleed, right: -bleed, angle: 0.12),
            if (imgs.length > 2)
              _img(imgs[2], s, o, bottom: -bleed, left: -bleed, angle: 0.12),
            if (imgs.length > 3)
              _img(imgs[3], s, o, bottom: -bleed, right: -bleed, angle: -0.12),
          ],
        ),
      ),
    );
  }

  Widget _img(
    String asset,
    double size,
    double opacity, {
    double? top,
    double? bottom,
    double? left,
    double? right,
    double angle = 0,
  }) {
    // Saydamlık Image'ın kendi boyasıyla verilir: Opacity sarmalayıcısı web'de
    // her köşe için her karede ekran boyutunda ara katman açıyordu (kaydırırken
    // kart başına dört tane).
    final fade = AlwaysStoppedAnimation<double>(opacity);
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Transform.rotate(
        angle: angle,
        child: PackedAsset.isPacked(asset)
            ? FutureBuilder<Uint8List?>(
                future: PackedAsset.load(asset),
                builder: (_, snap) {
                  final bytes = snap.data;
                  if (bytes == null) return SizedBox(width: size, height: size);
                  return Image.memory(
                    bytes,
                    width: size,
                    height: size,
                    fit: BoxFit.contain,
                    opacity: fade,
                    cacheWidth: decodeWidth(360),
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  );
                },
              )
            : Image.asset(
                asset,
                width: size,
                height: size,
                fit: BoxFit.contain,
                opacity: fade,
                // Büyük PNG'ler küçük çözünürlükte decode edilsin (bellek + hız).
                cacheWidth: decodeWidth(360),
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
      ),
    );
  }
}
