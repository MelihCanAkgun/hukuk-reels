import 'package:flutter/material.dart';

import '../../core/widgets/pixel_text.dart';
import '../farm/farm_sheet_kit.dart' show farmToast;
import '../garden/garden_growth.dart';
import '../garden/garden_shop_kinds.dart';
import 'gold_amount.dart';
import 'gold_coin.dart';
import 'gold_pill.dart';
import 'kind_sprite.dart';
import 'shop_contract.dart';
import 'shop_screen.dart';
import 'wallet_store.dart';

const _paper = Color(0xFFFFF4DE), _ink = Color(0xFF2E2018);
const _font = 'PixelifySans';

/// Çanta: satın alınıp henüz bahçeye konmamış eşyalar. [onPlace] verilirse
/// "Bahçeye koy" görünür (çağrılınca çanta ve pazar kapanır, bahçe
/// yerleştirme kipine geçer).
Future<void> showBag(BuildContext outer,
    {void Function(InventoryItem item)? onPlace}) {
  return showModalBottomSheet<void>(
    context: outer,
    isScrollControlled: true,
    backgroundColor: _paper,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
    builder: (sheet) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .6,
      maxChildSize: .92,
      builder: (context, scroll) => ValueListenableBuilder<List<InventoryItem>>(
        valueListenable: WalletStore.instance.inventory,
        builder: (context, inv, _) {
          final bag = [
            for (final i in inv)
              if (!i.placed) i
          ];
          // Aynı tür, görünüm, düzey ve satış değeri tek satırda: "Çit ×4"
          // (KOY/SAT birini işler).
          final groups =
              <(String, int, int, bool, bool, int), List<InventoryItem>>{};
          for (final i in bag) {
            (groups[(
              i.kind,
              i.variant,
              i.level,
              i.free,
              i.sapling,
              i.stashDir
            )] ??= [])
                .add(i);
          }
          final placed = [
            for (final i in inv)
              if (i.placed) i
          ];
          return ListView(
            controller: scroll,
            padding: EdgeInsets.fromLTRB(
                14, 14, 14, 14 + MediaQuery.paddingOf(context).bottom),
            children: [
              const Center(child: PixelText('ÇANTA', px: 3)),
              const SizedBox(height: 12),
              if (bag.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Column(children: [
                    GoldCoin(px: 4),
                    SizedBox(height: 10),
                    Text('Çantan boş. Pazardan bir şey al!',
                        style: TextStyle(
                            fontFamily: _font,
                            fontFamilyFallback: ['Inter'],
                            fontSize: 16,
                            color: _ink)),
                  ]),
                ),
              for (final g in groups.values)
                _BagRow(
                  item: g.first,
                  count: g.length,
                  onPlace: onPlace == null
                      ? null
                      : () {
                          final nav = Navigator.of(outer);
                          Navigator.of(sheet).pop();
                          // Pazar açıksa onu da kapat: bahçe görünsün.
                          nav.popUntil((r) => r.settings.name != 'shop');
                          onPlace(g.first);
                        },
                ),
              if (placed.isNotEmpty)
                ExpansionTile(
                  title: Text('Bahçede (${placed.length})',
                      style: const TextStyle(
                          fontFamily: _font,
                          fontFamilyFallback: ['Inter'],
                          fontSize: 16,
                          color: _ink)),
                  children: [
                    for (final g in {
                      for (final i in placed)
                        (i.kind, i.variant, i.level): [
                          for (final j in placed)
                            if (j.kind == i.kind &&
                                j.variant == i.variant &&
                                j.level == i.level)
                              j
                        ]
                    }.values)
                      ListTile(
                        leading: SizedBox(
                            width: 56,
                            height: 56,
                            child: Center(
                                child: KindSprite(g.first.kind,
                                    variant: g.first.variant,
                                    level: g.first.shownLevel(
                                        DateTime.now().millisecondsSinceEpoch),
                                    fill: true))),
                        title: Text(
                            '${gardenKind(g.first.kind)?.label ?? g.first.kind}'
                            '${g.length > 1 ? ' ×${g.length}' : ''}',
                            style: const TextStyle(
                                fontFamily: _font,
                                fontFamilyFallback: ['Inter'],
                                color: _ink)),
                        subtitle: Text(
                            'Bahçede dokunup sürükleyerek taşıyabilirsin',
                            style: TextStyle(
                                fontFamily: _font,
                                fontFamilyFallback: const ['Inter'],
                                color: _ink.withValues(alpha: .6))),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _BagRow extends StatelessWidget {
  const _BagRow({required this.item, this.count = 1, this.onPlace});
  final InventoryItem item;
  final int count;
  final VoidCallback? onPlace;

  @override
  Widget build(BuildContext context) {
    final back = item.sellBack;
    // Köyden alınan ağaç zaten büyümüştür; kesilen ağacın yerine gelen ise
    // fidandır.
    final growth = kGrowthSpecs[item.kind];
    final grows = growth != null && (!item.free || item.sapling);
    final name = Text(
        grows
            ? '${gardenKind(item.kind)?.label ?? item.kind} '
                '${growth.stages >= 4 ? 'fidanı' : 'tohumu'}'
            : gardenKind(item.kind)?.label ?? item.kind,
        style: const TextStyle(
            fontFamily: _font,
            fontFamilyFallback: ['Inter'],
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _ink));
    final place =
        onPlace == null ? null : woodButton('KOY', onPlace!, primary: true);
    final sell =
        woodButton(back > 0 ? 'SAT ${formatGold(back)}' : 'KALDIR', () async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          title: Text(back > 0 ? 'Satılsın mı?' : 'Kaldırılsın mı?'),
          content: GoldText(back > 0
              ? '${formatGold(back)} altın geri alırsın.'
              : 'Altın vermez, geri gelmez.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(d, false),
                child: const Text('Vazgeç')),
            FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: Text(back > 0 ? 'Sat' : 'Kaldır')),
          ],
        ),
      );
      if (ok != true) return;
      final sold = await WalletStore.instance.sell(item.id);
      if (!sold && context.mounted) {
        farmToast(
            context,
            back > 0
                ? 'Satılamadı. Tekrar dene.'
                : 'Kaldırılamadı. Tekrar dene.');
      }
    }, coin: back > 0);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFF3E4C6),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _ink, width: 2),
      ),
      child: Row(children: [
        Stack(clipBehavior: Clip.none, children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
                color: const Color(0xFFBFE3A0),
                borderRadius: BorderRadius.circular(4)),
            alignment: Alignment.bottomCenter,
            padding: const EdgeInsets.all(4),
            child: KindSprite(item.kind,
                variant: item.variant,
                // Dikilecek ağaç, dikilince görüneceği gibi fidan olarak.
                stage: grows && growth.stages >= 4 ? 1 : null,
                dir: item.stashDir,
                level: item.level,
                fill: true),
          ),
          if (count > 1)
            Positioned(
              top: -6,
              right: -8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD24A),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: _ink, width: 2),
                ),
                child: Text('×$count',
                    style: const TextStyle(
                        fontFamily: _font,
                        fontFamilyFallback: ['Inter'],
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _ink)),
              ),
            ),
        ]),
        const SizedBox(width: 10),
        Expanded(
            child: LayoutBuilder(
                // Dar ekranda ya da büyük yazıda ad üstte, düğmeler altında:
                // ad harf harf bölünmesin.
                builder: (_, box) => box.maxWidth - (place == null ? 88 : 176) <
                        MediaQuery.textScalerOf(context).scale(80)
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                            name,
                            const SizedBox(height: 6),
                            Row(children: [
                              if (place != null) ...[
                                Expanded(child: place),
                                const SizedBox(width: 6),
                              ],
                              Expanded(child: sell),
                            ])
                          ])
                    : Row(children: [
                        Expanded(child: name),
                        if (place != null) ...[
                          const SizedBox(width: 6),
                          SizedBox(width: 82, child: place),
                        ],
                        const SizedBox(width: 6),
                        SizedBox(width: 82, child: sell),
                      ]))),
      ]),
    );
  }
}
