import 'dart:async';
import 'package:flutter/material.dart';
import '../guide/kind_info.dart';
import '../garden/garden_shop_kinds.dart';
import '../garden/garden_lands.dart';
import '../guide/guide_overlay.dart';
import 'farm_icon.dart';
import 'farm_rules.dart';
import 'farm_state.dart';

const _ink = Color(0xff402816), _leaf = Color(0xff386431);

// Üç panonun ortak çerçevesi. Kısa ekranda başlık da içerikle kayar.
Future<void> farmSheet(
    BuildContext context, String icon, String title, WidgetBuilder body,
    {bool refreshFarm = true,
    void Function(BuildContext)? onInfo,
    String? infoKind,
    int level = 1}) {
  final store = FarmStore.instance;
  // Her açılışta tazele: eşin yaptığı hasat/teslim hemen görünsün.
  if (refreshFarm) unawaited(store.refresh());
  return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xfffff4de),
      constraints: const BoxConstraints(maxWidth: 600),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => SafeArea(
          top: false,
          child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
              child: Theme(
                  data: Theme.of(ctx).copyWith(
                      filledButtonTheme: FilledButtonThemeData(
                          style: FilledButton.styleFrom(
                              backgroundColor: _leaf,
                              foregroundColor: Colors.white,
                              disabledForegroundColor: const Color(0xff716659),
                              disabledBackgroundColor: const Color(0xffeadfcf),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(7)))),
                      textButtonTheme: TextButtonThemeData(
                          style: TextButton.styleFrom(foregroundColor: _ink))),
                  child: DefaultTextStyle(
                      style: const TextStyle(
                          fontFamily: 'PixelifySans',
                          fontFamilyFallback: ['Inter'],
                          color: _ink,
                          fontSize: 15),
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              FarmUiIcon(icon),
                              const SizedBox(width: 8),
                              Expanded(
                                  child: Text(title,
                                      style: const TextStyle(
                                          fontSize: 21,
                                          fontWeight: FontWeight.bold))),
                              if (onInfo != null)
                                KindInfoButton(onTap: () => onInfo(ctx)),
                              if (infoKind != null)
                                KindInfoButton(
                                    onTap: () => showKindInfo(ctx, infoKind,
                                        level: infoKind == 'barn'
                                            ? kBarnCapacity.indexOf(store
                                                    .state.value.capacity) +
                                                1
                                            : level)),
                              IconButton(
                                  tooltip: 'Kapat',
                                  onPressed: () => Navigator.pop(ctx),
                                  icon: const Icon(Icons.close, color: _ink))
                            ]),
                            ListenableBuilder(
                                listenable:
                                    Listenable.merge([store.busy, store.state]),
                                builder: (c, _) => body(c)),
                          ]))))));
}

Widget farmCard(Widget child, {VoidCallback? tap, bool selected = false}) =>
    Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Material(
            color: selected ? const Color(0xffe3efbe) : const Color(0xfffffbef),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
                side: BorderSide(
                    color: selected ? _leaf : const Color(0xffdcb987),
                    width: 2)),
            child: InkWell(
                onTap: tap,
                borderRadius: BorderRadius.circular(9),
                child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: DefaultTextStyle(
                        style: const TextStyle(
                            fontFamily: 'PixelifySans',
                            fontFamilyFallback: ['Inter'],
                            color: _ink,
                            fontSize: 15),
                        child: child)))));

Widget farmNeeds(Map<String, int> items, FarmState state) =>
    Wrap(spacing: 10, runSpacing: 4, children: [
      for (final e in items.entries)
        Row(mainAxisSize: MainAxisSize.min, children: [
          FarmIcon(e.key),
          const SizedBox(width: 3),
          Text('${state.have(e.key)}/${e.value}',
              style: TextStyle(
                  color: state.have(e.key) < e.value
                      ? const Color(0xffae3122)
                      : _leaf,
                  fontWeight: FontWeight.bold))
        ])
    ]);

// Bildirim açık panonun üstünde de görünür.
void farmToast(BuildContext context, String message) {
  final entry = OverlayEntry(
      builder: (_) => Positioned(
          top: 0,
          left: 12,
          right: 12,
          child: IgnorePointer(
              child: SafeArea(
                  child: Center(
                      child: Material(
                          color: _ink,
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(message,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold)))))))));
  Overlay.of(context).insert(entry);
  Timer(const Duration(milliseconds: 1600), entry.remove);
}

String _time(int ms) {
  final s = (ms / 1000).ceil();
  return [
    if (s >= 3600) '${s ~/ 3600} sa',
    if (s % 3600 >= 60) '${s ~/ 60 % 60} dk',
    if (s % 60 > 0) '${s % 60} sn'
  ].join(' ');
}

Future<void> showFarmBuildingSheet(BuildContext context,
    {required String uid,
    required String kind,
    required int level,
    required int gardenLevel,
    required int shedLevel,
    required List<String> near,
    int scarecrowLevel = 1,
    GardenLand? land,
    bool upgrading = false}) {
  final store = FarmStore.instance;
  final crop = kind == kCropPlot;
  final buffs = [
    if (crop && near.contains('well')) 'Kuyu: sulanmış',
    if (crop && near.contains('scarecrow'))
      'Korkuluk +${scarecrowBonus(scarecrowLevel)}',
    if (crop && near.contains('apiary')) 'Arı +1 (çiçekli)',
    if (gardenLevel > 1)
      'Bereket %${((gardenLevel - 1).clamp(0, 29) * kBlessPerLevel * 100).round()}',
    if (shedLevel > 0)
      'Kulübe %${(shedLevel.clamp(0, 5) * kShedPerLevel * 100).round()}',
  ];
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted) {
      unawaited(showGuide(context, crop ? 'farm_plot' : 'workshop'));
    }
  });
  return farmSheet(context, crop ? 'seed' : 'clock',
      '${gardenKind(kind)?.label ?? 'Üretim'} · Sv $level', (ctx) {
    final busy = store.busy.value != null;
    final job = store.jobFor(uid);
    final state = store.state.value;
    Future<void> act(Future<FarmResult> request, String success,
        {bool close = false, String? guideOnSuccess}) async {
      final result = await request;
      if (!ctx.mounted) return;
      farmToast(ctx, result.error ?? success);
      if (close &&
          result.error == null &&
          ModalRoute.of(ctx)?.isCurrent == true) {
        Navigator.pop(ctx);
      }
      if (result.error == null && guideOnSuccess != null && context.mounted) {
        unawaited(showGuide(context, guideOnSuccess));
      }
    }

    Widget recipe(FarmRecipe r) {
      final locked = gardenLevel < r.unlockLevel;
      final reason = upgrading
          ? 'Yükseltme sürüyor'
          : locked
              ? 'Sv ${r.unlockLevel}'
              : !state.hasAll(r.inputs)
                  ? 'Malzeme yok'
                  : null;
      final duration = jobMs(r,
          perk: land?.perk,
          buildingLevel: level,
          gardenLevel: gardenLevel,
          shedLevel: shedLevel,
          watered: near.contains('well'));
      final amount = jobYield(r,
          perk: land?.perk,
          buildingLevel: level,
          scarecrowLevel: scarecrowLevel,
          nearScarecrow: near.contains('scarecrow'),
          nearApiary: near.contains('apiary'));
      final name = kFarmGoodById[r.id]!.label;
      final start = busy || reason != null
          ? null
          : () => act(store.start(uid, r.id, near: near),
              crop ? '$name ekildi' : 'Üretim başladı',
              close: crop, guideOnSuccess: crop ? 'notifications' : null);
      return Opacity(
          opacity: locked ? 0.55 : 1,
          child: farmCard(
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (!crop)
                  Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      children: [
                        farmNeeds(r.inputs, state),
                        const Text('→'),
                        FarmIcon(r.id),
                        Text('×$amount')
                      ]),
                Row(children: [
                  if (crop) ...[
                    FarmIcon(r.id, size: 36),
                    const SizedBox(width: 10)
                  ],
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(crop ? '$name ×$amount' : name,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(_time(duration),
                            style: const TextStyle(color: _leaf, fontSize: 13))
                      ])),
                  if (crop) ...[
                    if (locked) ...[
                      const FarmUiIcon('lock', size: 18),
                      Text('Sv ${r.unlockLevel}'),
                      const SizedBox(width: 6)
                    ],
                    const FarmUiIcon('coin'),
                    Text(' ${r.seedGold}')
                  ] else
                    Flexible(
                        child: FilledButton(
                            onPressed: start,
                            child: Text(reason ?? 'Başlat',
                                textAlign: TextAlign.center))),
                ])
              ]),
              tap: crop ? start : null));
    }

    Widget running(FarmJob j) {
      final now = store.now();
      final ready = j.readyAtTime(now);
      return farmCard(Column(children: [
        FarmIcon(j.recipe, size: 48),
        Text('${kFarmGoodById[j.recipe]?.label ?? 'Ürün'} ×${j.yieldCount}',
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        if (crop)
          Text(const ['Tohum', 'Filiz', 'Büyüyor', 'Olgun'][j.stage(now)]),
        const SizedBox(height: 10),
        LinearProgressIndicator(
            value: j.progress(now),
            color: _leaf,
            backgroundColor: const Color(0xffefd9ae),
            minHeight: 8),
        if (!ready) Text(_time(j.readyAt - now)),
        if (crop && j.watered)
          const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [FarmUiIcon('water'), Text('Sulandı ✓')]),
        if (ready)
          FilledButton(
              onPressed: busy
                  ? null
                  : () => act(store.harvest(uid), 'Ürün ambarda!',
                      guideOnSuccess: 'barn'),
              child: Text(crop ? 'Hasat' : 'Topla'))
        else if (crop && !j.watered)
          FilledButton.icon(
              onPressed: busy ? null : () => act(store.water(uid), 'Sulandı ✓'),
              icon: const FarmUiIcon('water'),
              label: const Text('Sula'))
      ]));
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (land != null)
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
                onPressed: () => showLandInfo(ctx, land),
                child: Text(landBadge(land, kind)!,
                    style: const TextStyle(
                        color: _leaf, fontWeight: FontWeight.bold)))),
      if (upgrading)
        const Text('Yükseltme sürüyor, bitince üretebilirsin',
            style: TextStyle(color: Color(0xff963a19))),
      if (job != null)
        StreamBuilder<int>(
            stream: Stream.periodic(const Duration(seconds: 1), (i) => i),
            builder: (_, __) => running(job))
      else ...[
        if (buffs.isNotEmpty)
          Wrap(spacing: 4, runSpacing: 4, children: [
            for (final b in buffs)
              Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                      color: const Color(0xffe3efbe),
                      borderRadius: BorderRadius.circular(8)),
                  child: Text(b,
                      style: const TextStyle(fontSize: 12, color: _leaf)))
          ]),
        for (final r in recipesOf(kind)) recipe(r)
      ]
    ]);
  }, infoKind: kind, level: level);
}
