import 'package:flutter/widgets.dart';

import '../../core/services/progress_service.dart';
import '../home/home_store.dart';
import '../surprise/butterfly_poem.dart';
import '../surprise/butterfly_surprise_flow.dart';
import '../surprise/flower_surprise_flow.dart';
import 'garden_world.dart';

/// Bahçeye ekilmiş bir hediye: tarladaki bitkisi, tabelası ve dokununca
/// açılan sayfası.
class GardenGift {
  const GardenGift({
    required this.id,
    required this.title,
    required this.date,
    required this.plant,
    required this.open,
    this.visible,
  });

  final String id, title, date;
  final GardenPlant plant;

  /// Dokunuşun içinden çağrılır (web'de şarkı ancak böyle başlar).
  final Future<void> Function(BuildContext context) open;

  /// Bahçede görünsün mü (ör. sürprizi henüz görülmediyse gizli kalır).
  final bool Function()? visible;
}

/// Bahçedeki hediyeler, ekilme sırasıyla. Yeni hediye: sona bir kayıt.
final List<GardenGift> kGardenGifts = [
  GardenGift(
    id: 'buket',
    title: 'BUKET',
    date: '14.10.2026',
    plant: GardenPlant.tulipBush,
    open: openFlower,
    visible: () =>
        !HomeStore.instance.isAri ||
        ProgressService.instance.flowerSurpriseSeen,
  ),
  GardenGift(
    id: 'bir-veda-bin-omur',
    title: kButterflyPoem.title,
    date: kButterflyPoem.date ?? '',
    plant: GardenPlant.poemFlower,
    open: openButterflyPoem,
    visible: () => ProgressService.instance.butterflySurpriseSeen,
  ),
];

List<GardenGift> visibleGardenGifts() => [
      for (final g in kGardenGifts)
        if (g.visible?.call() ?? true) g
    ];
