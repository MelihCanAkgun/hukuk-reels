import 'dart:math' show min;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../farm/farm_state.dart';
import '../garden/garden_decor_any.dart';
import '../garden/garden_time.dart';
import '../garden/garden_look.dart';

/// Market ve çanta için gündüz ışığında, bahçenin görünen mevsimine uygun
/// saat (mevsim ayarlardan seçilmiş olabilir).
GardenTime shopTime([DateTime? now]) {
  final t =
      FarmStore.instance.state.value.settings.timeAt(now ?? DateTime.now());
  return GardenTime(t.season, GardenPhase.day, t.christmas, .5);
}

/// Bahçe türünün piksel çizimi (işlemcide üretilir, önbelleğe alınır),
/// en-yakın-komşu ile [scale] kat büyütülmüş. [fill] açıkken kat, verilen
/// alana sığan en büyük tam sayı olur (en çok [maxScale]).
class KindSprite extends StatelessWidget {
  const KindSprite(this.kind,
      {super.key,
      this.variant = 0,
      this.stage,
      this.level = 1,
      this.dir = 0,
      this.scale = 3,
      this.time,
      this.fill = false,
      this.maxScale = 8});
  final String kind;
  final int variant, level, dir;
  final int? stage;
  final double scale;
  final GardenTime? time;
  final bool fill;
  final double maxScale;

  static final _cache = <String, Future<ui.Image>>{};

  Future<ui.Image> _image(GardenTime t) {
    final key =
        '$kind#$variant#$dir#$level#${stage ?? -1}#${t.season.index}#${t.christmas}';
    return _cache[key] ??= (stage == null
            ? paintLookStill(kind, variant, dir, level, t)
            : paintAnyKind(kind, variant, t, stage: stage))
        .toImage();
  }

  @override
  Widget build(BuildContext context) {
    final t = time ?? shopTime();
    return FutureBuilder<ui.Image>(
      future: _image(t),
      builder: (context, snap) {
        final img = snap.data;
        if (img == null) return const SizedBox.shrink();
        if (!fill) return _raw(img, scale);
        return LayoutBuilder(builder: (context, box) {
          final s = min(box.maxWidth / img.width, box.maxHeight / img.height);
          return _raw(img, s >= 1 ? min(maxScale, s.floorToDouble()) : s);
        });
      },
    );
  }

  static Widget _raw(ui.Image img, double k) => RawImage(
        image: img,
        width: img.width * k,
        height: img.height * k,
        // fit olmadan RawImage pikselleri büyütmez, kutunun ortasına çizer.
        fit: BoxFit.fill,
        filterQuality: FilterQuality.none,
      );
}
