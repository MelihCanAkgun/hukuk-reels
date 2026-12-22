// Üretim yapısının sayfası: atölyede kuyruk şeridi ve tarif kartları; tarla,
// hayvan ve meyvede tek iş.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../garden/garden_lands.dart';
import '../garden/garden_look.dart';
import '../garden/garden_shop_kinds.dart';
import '../garden/garden_time.dart';
import '../guide/guide_overlay.dart';
import '../guide/kind_info.dart';
import '../shop/shop_contract.dart';
import '../shop/wallet_store.dart';
import 'farm_icon.dart';
import 'farm_rules.dart';
import 'farm_sheet_kit.dart';
import 'farm_state.dart';

export 'farm_sheet_kit.dart';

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
  final crop = kind == kCropPlot;
  final guide = crop
      ? 'farm_plot'
      : kAnimalBuildings.contains(kind)
          ? 'animals'
          : kMachines.contains(kind)
              ? 'workshop'
              : null;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (guide != null && context.mounted) {
      unawaited(showGuide(context, guide));
    }
  });
  return farmSheet(
      context,
      crop ? 'seed' : 'clock',
      '${gardenKind(kind)?.label ?? 'Üretim'} · Sv $level',
      (_) => _Building(
          uid: uid,
          kind: kind,
          level: level,
          gardenLevel: gardenLevel,
          shedLevel: shedLevel,
          near: near,
          scarecrowLevel: scarecrowLevel,
          land: land,
          upgrading: upgrading,
          opener: context),
      infoKind: kind,
      level: level,
      leading: crop ? null : _KindPicture(kind, level));
}

/// Yapının kendi görünüşü (başlıkta küçük resim).
class _KindPicture extends StatefulWidget {
  const _KindPicture(this.kind, this.level);
  final String kind;
  final int level;
  @override
  State<_KindPicture> createState() => _KindPictureState();
}

class _KindPictureState extends State<_KindPicture> {
  late final ui.Image _image = paintLook(widget.kind, 0, 0, widget.level,
          GardenTime.at(DateTime(2026, 7, 1, 12)))
      .toImageSync();

  @override
  void dispose() {
    _image.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
      dimension: 44,
      child: RawImage(
          image: _image,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.none));
}

class _Building extends StatefulWidget {
  const _Building(
      {required this.uid,
      required this.kind,
      required this.level,
      required this.gardenLevel,
      required this.shedLevel,
      required this.near,
      required this.scarecrowLevel,
      required this.land,
      required this.upgrading,
      required this.opener});
  final String uid, kind;
  final int level, gardenLevel, shedLevel, scarecrowLevel;
  final List<String> near;
  final GardenLand? land;
  final bool upgrading;

  /// Sayfayı açan bağlam (sayfa kapanınca rehber onun üstünde çıkar).
  final BuildContext opener;
  @override
  State<_Building> createState() => _BuildingState();
}

class _BuildingState extends State<_Building> {
  final store = FarmStore.instance;

  /// Kuyruğa eklenmekte olan tarif (kartı işaretli durur).
  String? _adding;

  String get kind => widget.kind;
  bool get crop => kind == kCropPlot;
  bool get machine => kMachines.contains(kind);
  bool get animal => kAnimalBuildings.contains(kind);
  bool get busy => store.busy.value != null;

  /// Yapının çantadaki kaydı: yükseltme sayfa açıkken bitebilir.
  InventoryItem? get _item => WalletStore.instance.inventory.value
      .where((i) => i.placedUid == widget.uid)
      .firstOrNull;
  bool get upgrading => _item?.upgrading(store.now()) ?? widget.upgrading;
  int get level => _item?.shownLevel(store.now()) ?? widget.level;

  Future<void> _act(Future<FarmResult> request, String? success,
      {bool close = false, String? guide}) async {
    final result = await request;
    if (!mounted) return;
    final message = result.error ?? success;
    if (message != null) farmToast(context, message);
    if (result.error != null) return;
    if (close && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    }
    if (guide != null && widget.opener.mounted) {
      unawaited(showGuide(widget.opener, guide));
    }
  }

  void _collect() => unawaited(() async {
        final r = await store.harvest(widget.uid);
        if (!mounted) return;
        farmToast(
            context,
            r.error ??
                (r.gained.isEmpty
                    ? 'Ürün ambarda!'
                    : [
                        for (final e in r.gained.entries)
                          '+${e.value} ${kFarmGoodById[e.key]?.label ?? e.key}'
                      ].join(', ')));
        if (r.error == null && widget.opener.mounted) {
          unawaited(showGuide(widget.opener, 'barn'));
        }
      }());

  void _rush(int cost, {int? id}) {
    if (WalletStore.instance.gold.value < cost) {
      farmToast(context, 'Altın yetmiyor');
      return;
    }
    unawaited(_act(store.rush(widget.uid, id: id), 'Bitti, toplayabilirsin!'));
  }

  int _duration(FarmRecipe r) => jobMs(r,
      perk: widget.land?.perk,
      buildingLevel: level,
      gardenLevel: widget.gardenLevel,
      shedLevel: widget.shedLevel,
      watered: widget.near.contains('well'));

  int _amount(FarmRecipe r) => jobYield(r,
      perk: widget.land?.perk,
      buildingLevel: level,
      scarecrowLevel: widget.scarecrowLevel,
      nearScarecrow: widget.near.contains('scarecrow'),
      nearApiary: widget.near.contains('apiary'));

  /// Tarif neden başlatılamaz (null: başlatılabilir).
  String? _blocker(FarmRecipe r, FarmState s) {
    if (upgrading) return 'Yükseltme sürüyor';
    if (widget.gardenLevel < r.unlockLevel) {
      return 'Bahçe Sv ${r.unlockLevel} olunca açılır';
    }
    if (machine && s.queueOf(widget.uid).length >= queueSlots(level)) {
      return s.readyAt(widget.uid, store.now())
          ? 'Kuyruk dolu, önce hazırları topla'
          : 'Kuyruk dolu';
    }
    final season =
        s.settings.seasonAt(DateTime.fromMillisecondsSinceEpoch(store.now()));
    if (!s.settings.grows(r.id, season)) return 'Bu mevsimde dinleniyor';
    for (final e in r.inputs.entries) {
      if (s.have(e.key) < e.value) return farmGoodSource(e.key);
    }
    return null;
  }

  Future<void> _start(FarmRecipe r) async {
    if (busy) return;
    final blocker = _blocker(r, store.state.value);
    if (blocker != null) return farmToast(context, blocker);
    unawaited(HapticFeedback.selectionClick());
    setState(() => _adding = r.id);
    await _act(
        store.start(widget.uid, r.id, near: widget.near),
        crop
            ? '${kFarmGoodById[r.id]!.label} ekildi'
            : null, // kuyruk şeridi ve sayaç zaten gösteriyor
        close: crop,
        guide: crop ? 'notifications' : null);
    if (mounted) setState(() => _adding = null);
  }

  // Yükseltme sürerken saniyede bir bakılır: bitince üretim hemen açılır.
  @override
  Widget build(BuildContext context) => upgrading
      ? FarmTick(builder: (context, _) => _body(context))
      : _body(context);

  Widget _body(BuildContext context) {
    final state = store.state.value;
    final job = store.jobFor(widget.uid);
    final badge = widget.land == null ? null : landBadge(widget.land!, kind);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (badge != null)
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
                onPressed: () => showLandInfo(context, widget.land!),
                child: Text(badge,
                    style: const TextStyle(
                        color: kFarmLeaf, fontWeight: FontWeight.bold)))),
      if (upgrading)
        const Text('Yükseltme sürüyor, bitince üretebilirsin',
            style: TextStyle(color: Color(0xff963a19))),
      if (machine) ...[
        const SizedBox(height: 6),
        FarmTick(builder: (_, now) => _queue(store.state.value, now)),
        const SizedBox(height: 8),
        _buffs(),
        for (final r in _recipes()) _machineCard(r, state)
      ] else if (job != null)
        FarmTick(builder: (_, now) {
          final j = store.jobFor(widget.uid);
          return j == null ? const SizedBox() : _running(j, now);
        })
      else ...[
        _buffs(),
        for (final r in _recipes()) crop ? _cropCard(r) : _single(r, state)
      ]
    ]);
  }

  /// Açık tarifler önde, kilitliler sonda.
  List<FarmRecipe> _recipes() {
    final all = recipesOf(kind);
    bool open(FarmRecipe r) => widget.gardenLevel >= r.unlockLevel;
    return [...all.where(open), ...all.where((r) => !open(r))];
  }

  Widget _buffs() {
    final buffs = [
      if (crop && widget.near.contains('well')) 'Kuyu: sulanmış',
      if (crop && widget.near.contains('scarecrow'))
        'Korkuluk +${scarecrowBonus(widget.scarecrowLevel)}',
      if (crop && widget.near.contains('apiary')) 'Çiçeklilere arı +1',
      if (widget.gardenLevel > 1)
        'Bereket %${((widget.gardenLevel - 1).clamp(0, 29) * kBlessPerLevel * 100).round()}',
      if (widget.shedLevel > 0)
        'Kulübe %${(widget.shedLevel.clamp(0, 5) * kShedPerLevel * 100).round()}',
    ];
    return Wrap(spacing: 4, runSpacing: 4, children: [
      for (final b in buffs)
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
                color: kFarmGreen, borderRadius: BorderRadius.circular(8)),
            child:
                Text(b, style: const TextStyle(fontSize: 12, color: kFarmLeaf)))
    ]);
  }

  // ── Atölye ──

  Widget _queue(FarmState s, int now) {
    final q = s.queueOf(widget.uid);
    final slots = math.max(q.length, queueSlots(level));
    final ready = q.where((b) => b.readyAtTime(now)).length;
    final running = q.where((b) => b.runningAt(now)).firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        for (var i = 0; i < slots; i++) ...[
          if (i > 0) const SizedBox(width: 5),
          Flexible(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 74),
                  child: _slot(i < q.length ? q[i] : null, now)))
        ]
      ]),
      if (ready > 0 || running != null)
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(children: [
              if (ready > 0)
                Expanded(
                    child: FilledButton(
                        onPressed: busy ? null : _collect,
                        child: Text('Topla ×$ready'))),
              if (ready > 0 && running != null) const SizedBox(width: 8),
              if (running != null)
                Expanded(
                    child: FarmRushButton(
                        job: running.id,
                        leftMs: running.readyAt - now,
                        onRush: busy
                            ? null
                            : () => _rush(farmRushCost(running.readyAt - now),
                                id: running.id))),
            ])),
    ]);
  }

  Widget _slot(FarmBatch? b, int now) {
    final ready = b != null && b.readyAtTime(now);
    final running = b != null && b.runningAt(now);
    final name = b == null ? '' : kFarmGoodById[b.recipe]?.label ?? '';
    final status = b == null
        ? 'boş'
        : ready
            ? 'hazır ✓'
            : running
                ? farmClock(b.readyAt - now)
                : 'sırada';
    final box = Container(
        height: 74,
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(3, 5, 3, 4),
        decoration: BoxDecoration(
            color: ready
                ? kFarmGreen
                : b == null
                    ? const Color(0xfff6e6c8)
                    : kFarmPaper,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: ready
                    ? kFarmLeaf
                    : running
                        ? const Color(0xffb07a4c)
                        : kFarmLine,
                width: 2)),
        child: Column(children: [
          Expanded(
              child: b == null
                  ? const Center(
                      child: Icon(Icons.add, color: Color(0xffcdb48c)))
                  : Opacity(
                      opacity: ready || running ? 1 : .55,
                      child: FittedBox(child: FarmIcon(b.recipe, size: 34)))),
          if (running) farmBar(b.progress(now), height: 5),
          const SizedBox(height: 2),
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(status,
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: ready
                          ? kFarmLeaf
                          : b == null
                              ? const Color(0xff9c7a55)
                              : kFarmSoft)))
        ]));
    return Semantics(
        label: b == null ? 'Boş yuva' : '$name, $status',
        excludeSemantics: true,
        child: b == null || MediaQuery.disableAnimationsOf(context)
            ? box
            : TweenAnimationBuilder<double>(
                key: ValueKey(b.id),
                tween: Tween(begin: .75, end: 1),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                builder: (_, v, child) =>
                    Transform.scale(scale: v, child: child),
                child: box));
  }

  Widget _machineCard(FarmRecipe r, FarmState s) {
    final locked = widget.gardenLevel < r.unlockLevel;
    final open = _blocker(r, s) == null;
    final name = kFarmGoodById[r.id]!.label;
    return Opacity(
        opacity: locked ? .55 : 1,
        child: farmCard(
            Row(children: [
              FarmIcon(r.id, size: 40),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(r.out > 1 ? '$name ×${_amount(r)}' : name,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                          Text(farmSpan(_duration(r)),
                              style: const TextStyle(
                                  color: kFarmSoft, fontSize: 13)),
                        ]),
                    const SizedBox(height: 4),
                    farmNeeds(r.inputs, s, iconSize: 22)
                  ])),
              const SizedBox(width: 6),
              if (locked) ...[
                const FarmUiIcon('lock', size: 18),
                Text(' Sv ${r.unlockLevel}')
              ] else
                Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                        color: open ? kFarmLeaf : const Color(0xffeadfcf),
                        borderRadius: BorderRadius.circular(7)),
                    child: Icon(Icons.add,
                        size: 22,
                        semanticLabel: 'Kuyruğa ekle',
                        color: open ? Colors.white : const Color(0xffa08c76)))
            ]),
            selected: _adding == r.id,
            tap: () => _start(r)));
  }

  // ── Tarla, hayvan, meyve ──

  Widget _cropCard(FarmRecipe r) {
    final locked = widget.gardenLevel < r.unlockLevel;
    return Opacity(
        opacity: locked || upgrading ? .55 : 1,
        child: farmCard(
            Row(children: [
              FarmIcon(r.id, size: 36),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('${kFarmGoodById[r.id]!.label} ×${_amount(r)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(farmSpan(_duration(r)),
                        style: const TextStyle(color: kFarmSoft, fontSize: 13))
                  ])),
              if (locked) ...[
                const FarmUiIcon('lock', size: 18),
                Text('Sv ${r.unlockLevel}'),
                const SizedBox(width: 6)
              ],
              const FarmUiIcon('coin'),
              Text(' ${r.seedGold}')
            ]),
            selected: _adding == r.id,
            tap: () => _start(r)));
  }

  /// Hayvan ve meyvenin tek tarifi.
  Widget _single(FarmRecipe r, FarmState s) {
    final blocker = _blocker(r, s);
    return farmCard(Column(children: [
      FarmIcon(r.id, size: 48),
      Text('${kFarmGoodById[r.id]!.label} ×${_amount(r)}',
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      Text(farmSpan(_duration(r)),
          style: const TextStyle(color: kFarmSoft, fontSize: 13)),
      if (r.inputs.isNotEmpty) ...[
        const SizedBox(height: 8),
        farmNeeds(r.inputs, s)
      ],
      const SizedBox(height: 10),
      FilledButton(
          onPressed: busy || blocker != null ? null : () => _start(r),
          child: Text(animal ? 'Yem ver' : 'Büyüt')),
      if (blocker != null && !upgrading)
        Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(blocker,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: kFarmSoft)))
    ]));
  }

  Widget _running(FarmJob j, int now) {
    final ready = j.readyAtTime(now);
    return farmCard(Column(children: [
      FarmIcon(j.recipe, size: 48),
      Text('${kFarmGoodById[j.recipe]?.label ?? 'Ürün'} ×${j.yieldCount}',
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      if (crop)
        Text(const ['Tohum', 'Filiz', 'Büyüyor', 'Olgun'][j.stage(now)]),
      const SizedBox(height: 10),
      farmBar(j.progress(now)),
      const SizedBox(height: 4),
      Text(ready ? 'Hazır!' : farmTime(j.readyAt - now)),
      if (crop && j.watered)
        const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [FarmUiIcon('water'), Text('Sulandı ✓')]),
      const SizedBox(height: 8),
      if (ready)
        FilledButton(
            onPressed: busy ? null : _collect,
            child: Text(crop ? 'Hasat' : 'Topla'))
      else
        Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              if (crop && !j.watered)
                FilledButton.icon(
                    onPressed: busy
                        ? null
                        : () => _act(store.water(widget.uid), 'Sulandı ✓'),
                    icon: const FarmUiIcon('water'),
                    label: const Text('Sula')),
              FarmRushButton(
                  job: j.startedAt,
                  leftMs: j.readyAt - now,
                  onRush:
                      busy ? null : () => _rush(farmRushCost(j.readyAt - now)))
            ])
    ]));
  }
}
