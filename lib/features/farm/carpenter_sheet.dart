// Marangoz: odun ve altınla, pazarda satılmayan yapılar (garden_wood.dart).
import 'dart:async';

import 'package:flutter/material.dart';

import '../garden/garden_progress.dart';
import '../garden/garden_shop_kinds.dart';
import '../garden/garden_wood.dart';
import '../guide/guide_overlay.dart';
import '../shop/gold_coin.dart';
import '../shop/kind_sprite.dart';
import '../shop/shop_contract.dart';
import '../shop/wallet_store.dart';
import 'farm_icon.dart';
import 'farm_sheet_kit.dart';
import 'farm_state.dart';

/// Yapım isteği; testler değiştirir.
@visibleForTesting
Future<(InventoryItem?, String?)> Function(String kind) carpenterCraft =
    WalletStore.instance.craft;

/// Marangoz sayfası. Bir şey yapılırsa sayfa kapanır ve çantaya giren eşya
/// döner (hemen yerleştirmek için); yapılmazsa null. [owned]: türün bahçe +
/// çanta toplamı.
Future<InventoryItem?> showCarpenterSheet(BuildContext context,
    {required int gardenLevel,
    required int Function(String kind) owned}) async {
  InventoryItem? made;
  await farmSheet(
      context,
      'carpenter',
      'Marangoz',
      (_) => _Carpenter(
          gardenLevel: gardenLevel, owned: owned, onMade: (i) => made = i));
  return made;
}

class _Carpenter extends StatefulWidget {
  const _Carpenter(
      {required this.gardenLevel, required this.owned, required this.onMade});
  final int gardenLevel;
  final int Function(String kind) owned;
  final ValueChanged<InventoryItem> onMade;
  @override
  State<_Carpenter> createState() => _CarpenterState();
}

class _CarpenterState extends State<_Carpenter> {
  /// Yapılmakta olan tür; dolu iken bütün düğmeler kilitli.
  String? _making;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(showGuide(context, 'carpenter'));
    });
  }

  Future<void> _make(WoodBuild b) async {
    if (_making != null) return;
    setState(() => _making = b.kind);
    final (item, error) = await carpenterCraft(b.kind);
    // Harcanan odun ambarda, puan ve sayaçlar defterde görünsün.
    unawaited(FarmStore.instance.refresh());
    if (!mounted) return;
    if (item == null) {
      setState(() => _making = null);
      farmToast(context, error ?? 'Yapılamadı. Tekrar dene.');
      return;
    }
    widget.onMade(item);
    // Sayfa bu arada kapatıldıysa altındaki bahçeyi kapatma.
    if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge(
          [WalletStore.instance.gold, WalletStore.instance.inventory]),
      builder: (context, _) {
        final wood = FarmStore.instance.state.value.have(kWood);
        return LayoutBuilder(
            builder: (context, box) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        const FarmIcon(kWood, size: 26),
                        const SizedBox(width: 6),
                        Text('$wood odun',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 10),
                        const Expanded(
                            child: Text('Ağaç kestikçe birikir.',
                                textAlign: TextAlign.end,
                                style:
                                    TextStyle(fontSize: 13, color: kFarmSoft))),
                      ]),
                      farmGrid(
                          box.maxWidth >= 520
                              ? 4
                              : box.maxWidth >= 420
                                  ? 3
                                  : 2,
                          [for (final b in kWoodBuilds) _tile(b, wood)],
                          gap: 8),
                    ]));
      });

  Widget _tile(WoodBuild b, int wood) {
    final locked = widget.gardenLevel < b.unlock;
    final n = widget.owned(b.kind), full = n >= b.limit;
    final poor = WalletStore.instance.gold.value < b.gold,
        short = wood < b.wood;
    const bold = TextStyle(fontWeight: FontWeight.bold);
    Color color(bool lacking) =>
        lacking && !locked && !full ? kFarmRed : kFarmInk;
    return farmCard(
        Column(children: [
          SizedBox(
              height: 72,
              child: Opacity(
                  opacity: locked ? .45 : 1,
                  child: Center(child: KindSprite(b.kind, fill: true)))),
          const SizedBox(height: 4),
          Text(gardenKind(b.kind)!.label,
              textAlign: TextAlign.center, style: bold),
          const Spacer(),
          const SizedBox(height: 2),
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(children: [
                const FarmUiIcon('heart', size: 15),
                Text(' +${charmOf(b.price, 1)}',
                    style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 10),
                Text('$n/${b.limit}',
                    semanticsLabel: '${b.limit} taneden $n tanesi sizde',
                    style: const TextStyle(fontSize: 13, color: kFarmSoft)),
              ])),
          const SizedBox(height: 4),
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(children: [
                const FarmIcon(kWood, size: 20),
                Text(' $wood/${b.wood}',
                    style: bold.copyWith(color: color(short))),
                const SizedBox(width: 10),
                Semantics(
                    label: '${b.gold} altın',
                    excludeSemantics: true,
                    child: Row(children: [
                      Text('${b.gold} ',
                          style: bold.copyWith(color: color(poor))),
                      const GoldCoin(px: 1.7),
                    ])),
              ])),
          const SizedBox(height: 6),
          SizedBox(
              width: double.infinity,
              child: FilledButton(
                  key: ValueKey('craft-${b.kind}'),
                  onPressed: locked || full || short || poor || _making != null
                      ? null
                      : () => _make(b),
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(locked
                          ? 'Bahçe Sv ${b.unlock}'
                          : full
                              ? 'Hepsi yapıldı'
                              : _making == b.kind
                                  ? 'Yapılıyor…'
                                  : 'Yap')))),
        ]),
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(8));
  }
}
