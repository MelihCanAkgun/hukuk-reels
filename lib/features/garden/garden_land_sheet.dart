import 'package:flutter/material.dart';

import '../shop/gold_amount.dart';
import '../farm/farm_building_sheet.dart';
import '../guide/kind_info.dart';
import '../shop/wallet_store.dart';
import 'garden_land_store.dart';
import 'garden_lands.dart';
import 'garden_progress_api.dart';

Future<void> showLandSheet(
    BuildContext context, GardenLand land, VoidCallback onBought) {
  final store = LandStore.instance;
  final progress = GardenProgressStore.instance.progress;
  final gold = WalletStore.instance.gold;
  var armed = false, busy = false;
  String? error;
  return farmSheet(
      context,
      'seed',
      land.label,
      (ctx) => StatefulBuilder(
          builder: (ctx, update) => ListenableBuilder(
              listenable: Listenable.merge([store.owned, progress, gold]),
              builder: (ctx, _) {
                final blocker = landBuyBlocker(land,
                    owned: store.owned.value,
                    gardenLevel: progress.value.level,
                    gold: gold.value);
                final neighbor = kGardenLandById[land.needs];
                Future<void> buy() async {
                  if (busy) return;
                  if (!armed) {
                    update(() {
                      armed = true;
                      error = null;
                    });
                    return;
                  }
                  update(() => busy = true);
                  final message = await store.buy(land.id);
                  if (message == null) {
                    if (ctx.mounted && ModalRoute.of(ctx)?.isCurrent == true) {
                      Navigator.pop(ctx);
                    }
                    onBought();
                  } else if (ctx.mounted) {
                    update(() {
                      busy = false;
                      armed = false;
                      error = message;
                    });
                  }
                }

                return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      farmCard(Text(land.blurb), selected: true),
                      Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: GoldText([
                            '${land.price} altın',
                            'Bahçe Sv ${land.minLevel}',
                            if (neighbor != null) 'Önce ${neighbor.label}'
                          ].join(' · '))),
                      if (!busy && (blocker ?? error) != null)
                        Text(blocker ?? error!,
                            style: const TextStyle(color: Color(0xff963a19))),
                      FilledButton(
                          onPressed: busy || blocker != null ? null : buy,
                          child: GoldText(busy
                              ? 'Alınıyor…'
                              : armed && blocker == null
                                  ? '${land.price} altına onayla'
                                  : 'Satın al')),
                    ]);
              })),
      refreshFarm: false,
      onInfo: (ctx) => showLandInfo(ctx, land));
}
