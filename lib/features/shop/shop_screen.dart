import 'dart:async';

import '../farm/farm_icon.dart';
import '../guide/guide_overlay.dart';
import '../farm/farm_rules.dart';
import '../farm/farm_texts.dart';
import '../garden/garden_lands.dart';
import '../garden/garden_progress_api.dart';
import '../garden/garden_facing.dart';
import 'collectors.dart';
import 'gold_toast.dart';
import 'shop_categories.dart';
import 'upgrades.dart';

import 'package:flutter/material.dart';
import '../guide/kind_info.dart';

import '../../core/services/sfx_service.dart';
import '../../core/widgets/pixel_text.dart';
import '../garden/garden_growth.dart';
import '../garden/garden_shop_kinds.dart';
import '../garden/garden_time.dart';
import 'bag_sheet.dart';
import 'gold_coin.dart';
import 'gold_pill.dart';
import 'kind_sprite.dart';
import 'shop_catalog.dart';
import 'shop_contract.dart';
import 'wallet_store.dart';

const _wood = Color(0xFF6B4226),
    _woodDark = Color(0xFF3E2414),
    _woodLight = Color(0xFF9A6A3E),
    _paper = Color(0xFFFFF4DE),
    _ink = Color(0xFF2E2018);
const _font = 'PixelifySans';

/// ShopItem.seasons dizini (0 ilkbahar … 3 kış).
int shopSeason(GardenSeason s) => switch (s) {
      GardenSeason.spring => 0,
      GardenSeason.summer => 1,
      GardenSeason.autumn => 2,
      GardenSeason.winter => 3,
    };

const _seasonNames = ['İlkbaharda', 'Yazın', 'Sonbaharda', 'Kışın'];

/// Bu mevsim satılıyor mu?
bool onSale(ShopItem i, [DateTime? now]) =>
    i.seasons == null ||
    i.seasons!
        .contains(shopSeason(GardenTime.at(now ?? DateTime.now()).season));

/// Ürünün görünen adı: büyüyen türler fidan/tohum olarak satılır.
String shopName(ShopItem i) {
  final label = gardenKind(i.kind)?.label ?? i.kind;
  final g = kGrowthSpecs[i.kind];
  if (g == null) return label;
  return g.stages >= 4 ? '$label fidanı' : '$label tohumu';
}

/// Pazarı tam ekran açar. [onPlace]: çantadan "Bahçeye koy" seçilince.
Future<void> showShop(BuildContext context,
    {void Function(InventoryItem item)? onPlace}) {
  WalletStore.instance.refresh();
  return Navigator.of(context).push(MaterialPageRoute<void>(
      settings: const RouteSettings(name: 'shop'),
      builder: (_) => ShopScreen(onPlace: onPlace)));
}

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, this.onPlace});
  final void Function(InventoryItem item)? onPlace;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  ShopShelf? _cat;
  ShopSort _sort = ShopSort.ascending;
  final wallet = WalletStore.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(showGuide(context, 'market'));
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = shelfItems(kShopItems, _cat, _sort);
    return Scaffold(
        backgroundColor: _woodDark,
        body: SafeArea(
            child: Column(children: [
          SizedBox(
              height: 58,
              child: Stack(children: [
                Positioned.fill(child: CustomPaint(painter: _AwningPainter())),
                Padding(
                    padding: const EdgeInsets.fromLTRB(7, 3, 7, 11),
                    child: Row(children: [
                      _WoodButton(
                          label: 'Kapat',
                          square: true,
                          onTap: () => Navigator.pop(context)),
                      const SizedBox(width: 6),
                      ValueListenableBuilder(
                          valueListenable: wallet.inventory,
                          builder: (context, inv, _) => _WoodButton(
                              label:
                                  'ÇANTA (${inv.where((i) => !i.placed).length})',
                              onTap: () =>
                                  showBag(context, onPlace: widget.onPlace))),
                      Expanded(
                          child: Center(
                              child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Container(
                                      color: _woodDark,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 5),
                                      child:
                                          const PixelText('PAZAR', px: 3))))),
                      Tooltip(
                          message: 'Ortak kumbara',
                          child: GoldPill(onTap: () => _history(context))),
                      const SizedBox(width: 6),
                      Tooltip(
                          message: 'Altın nasıl kazanılır?',
                          child: _WoodButton(
                              label: '?',
                              square: true,
                              onTap: () => _goldInfo(context))),
                    ]))
              ])),
          SizedBox(
              height: 44,
              child: Row(children: [
                Expanded(
                    child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(6, 2, 0, 6),
                        children: [
                      for (final c in <ShopShelf?>[null, ...ShopShelf.values])
                        _choice(
                            active: c == _cat,
                            onTap: () => setState(() => _cat = c),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              SizedBox.square(
                                  dimension: 22,
                                  child: Center(
                                      child: KindSprite(c?.icon ?? 'crates',
                                          fill: true))),
                              const SizedBox(width: 5),
                              Text(c?.label ?? 'Hepsi')
                            ]))
                    ])),
                Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: _choice(
                        active: false,
                        onTap: () => setState(() => _sort = ShopSort.values[
                            (_sort.index + 1) % ShopSort.values.length]),
                        child: Text(_sort.label))),
              ])),
          Expanded(
              child: ColoredBox(
                  color: const Color(0xFF8DAF62),
                  child: ListenableBuilder(
                      listenable: Listenable.merge(
                          [wallet.inventory, wallet.gold, _progress]),
                      builder: (context, _) =>
                          LayoutBuilder(builder: (context, c) {
                            return GridView.builder(
                                key: ValueKey((_cat, _sort)),
                                primary: false,
                                padding: const EdgeInsets.all(9),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: (c.maxWidth / 145)
                                            .floor()
                                            .clamp(2, 8),
                                        mainAxisExtent: 172,
                                        mainAxisSpacing: 10,
                                        crossAxisSpacing: 8),
                                itemCount: items.length,
                                itemBuilder: (context, index) {
                                  final item = items[index];
                                  return _ItemCard(
                                      item: item,
                                      gold: wallet.gold.value,
                                      inventory: wallet.inventory.value,
                                      onTap: () => _confirm(item));
                                });
                          })))),
        ])));
  }

  Future<void> _confirm(ShopItem item) async {
    final bought = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ShopDetail(item: item));
    if (mounted && bought != null && bought > 0) {
      GoldToast.show(context, 0, purchased: bought);
    }
  }

  void _goldInfo(BuildContext context) => showDialog<void>(
      context: context,
      builder: (d) => Dialog(
          backgroundColor: _paper,
          insetPadding: const EdgeInsets.all(14),
          child: Container(
              width: 346,
              padding: const EdgeInsets.all(14),
              decoration: _frame(_paper),
              child: SingleChildScrollView(
                  child: DefaultTextStyle(
                      style: _type(14),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Row(children: [
                          const GoldCoin(px: 2),
                          const SizedBox(width: 6),
                          Expanded(
                              child: Text('Altın nasıl kazanılır?',
                                  style: _type(18))),
                          IconButton(
                              tooltip: 'Kapat',
                              onPressed: () => Navigator.pop(d),
                              icon: const Icon(Icons.close, color: _ink))
                        ]),
                        Text(
                            'Oyunlar · Kişi başı günde en çok $kEarnDailyCap altın'),
                        const SizedBox(height: 6),
                        Container(
                            decoration: _frame(const Color(0xFFFFE7AD)),
                            padding: const EdgeInsets.all(8),
                            child: Column(children: [
                              Text('Oyun başına en fazla',
                                  style: _type(13, _wood)),
                              for (final s in EarnSource.values)
                                if (s != EarnSource.daily)
                                  Row(children: [
                                    Expanded(child: Text(_games[s.name]!)),
                                    Text('${kEarnMaxPerEvent[s]}'),
                                    const SizedBox(width: 4),
                                    const GoldCoin(px: 1.3)
                                  ])
                            ])),
                        const SizedBox(height: 8),
                        Text(
                            'İlk açılış hediyesi · Günde ${kEarnMaxPerEvent[EarnSource.daily]} altın'),
                        Text(
                            'Bal ve meyve · Günde toplam $kCollectDailyCap altın',
                            textAlign: TextAlign.center),
                        const Text(
                            'Çiftlik · Ortak, günde en çok $kFarmGoldDailyCap altın',
                            textAlign: TextAlign.center),
                        const Text('Görev ve rozet ödülleri · Sınırsız',
                            textAlign: TextAlign.center),
                        Text('Hediye ve ortak hasat oyun sınırına dahil değil.',
                            style: _type(12, _wood),
                            textAlign: TextAlign.center)
                      ]))))));

  void _history(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: _paper,
        builder: (_) => ValueListenableBuilder<List<WalletEntry>>(
          valueListenable: WalletStore.instance.history,
          builder: (context, h, _) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Center(child: PixelText('ORTAK KUMBARA', px: 2.5)),
              const SizedBox(height: 4),
              ValueListenableBuilder<int>(
                valueListenable: WalletStore.instance.earnedToday,
                builder: (context, e, _) => Text(
                    'Bugün kazandığın: $e / $kEarnDailyCap',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: _font,
                        fontFamilyFallback: ['Inter'],
                        color: _ink)),
              ),
              const SizedBox(height: 10),
              if (h.isEmpty)
                const Text('Henüz hareket yok. Oyunlarda altın topla!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: _font,
                        fontFamilyFallback: ['Inter'],
                        color: _ink)),
              for (final e in h.take(30))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Expanded(
                        child: Text(_reason(e.reason),
                            style: const TextStyle(
                                fontFamily: _font,
                                fontFamilyFallback: ['Inter'],
                                fontSize: 15,
                                color: _ink))),
                    Text('${e.delta > 0 ? '+' : ''}${formatGold(e.delta)}',
                        style: TextStyle(
                            fontFamily: _font,
                            fontFamilyFallback: const ['Inter'],
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: e.delta >= 0
                                ? const Color(0xFF2F7A2F)
                                : const Color(0xFFB03A2E))),
                    const SizedBox(width: 4),
                    const GoldCoin(px: 1.5),
                  ]),
                ),
            ],
          ),
        ),
      );

  static String _reason(String r) {
    final (k, v) = switch (r.split(':')) {
      [final a, final b] => (a, b),
      _ => (r, ''),
    };

    return switch (k) {
      'reward' when v == 'glevel' => 'Bahçe seviyesi ödülü',
      'reward' when v == 'quest' => 'Görev ödülü',
      'reward' when v == 'balloon' => 'Balon ikramiyesi',
      'earn' => _games[v] ?? 'Oyun',
      'land' => '${kGardenLandById[v]?.label ?? 'Arazi'} alındı',
      'buy' => '${gardenKind(v)?.label ?? v} alındı',
      'sell' => '${gardenKind(v)?.label ?? v} satıldı',
      'upgrade' => '${gardenKind(v)?.label} yükseltildi',
      'collect' => '${gardenKind(v)?.label} hasadı',
      'rush' => '${gardenKind(v)?.label} hızlandırıldı',
      'farm' => switch (v) {
          'order' => 'Sipariş teslim edildi',
          'sell' => 'Ambardan satış',
          'seed' => 'Tohum alındı',
          'visitor' => 'Ziyaretçi',
          'balloon' => 'Balon',
          'rush' => 'Hızlandırma',
          _ => 'Çiftlik',
        },
      _ => 'Kumbara hareketi',
    };
  }
}

const _games = {
  'subway': 'Subway Cat',
  'flappy': 'Flappy Cat',
  'tower': 'Kule',
  'yumak': 'Silly Yumak',
  'block': 'Block Blast',
  'battle': '1v1',
  'daily': 'Günlük hediye',
};

/// Çizgili tente ve dalgalı saçak (mevsime göre renk).
class _AwningPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final season = GardenTime.at(DateTime.now()).season;
    final stripe = switch (season) {
      GardenSeason.winter => const Color(0xFF2F6FB0),
      GardenSeason.spring => const Color(0xFFE0789A),
      GardenSeason.summer => const Color(0xFFD9483B),
      GardenSeason.autumn => const Color(0xFFD9822B),
    };
    final p = Paint()..isAntiAlias = false;
    p.color = _woodDark;
    canvas.drawRect(Offset.zero & size, p);
    const sw = 24.0;
    final body = size.height - 14;
    for (var x = 0.0, i = 0; x < size.width; x += sw, i++) {
      p.color = i.isEven ? stripe : _paper;
      canvas.drawRect(Rect.fromLTWH(x, 0, sw, body), p);
      // Saçak: her şeridin altında yarım daire dilim.
      canvas.drawOval(Rect.fromLTWH(x, body - 9, sw, 18), p);
    }
    p.color = const Color(0x33000000);
    canvas.drawRect(Rect.fromLTWH(0, body - 4, size.width, 3), p);
  }

  @override
  bool shouldRepaint(_AwningPainter old) => false;
}

TextStyle _type(double size, [Color color = _ink]) => TextStyle(
    fontFamily: _font,
    fontFamilyFallback: const ['Inter'],
    fontWeight: FontWeight.w700,
    fontSize: size,
    color: color,
    height: 1.15);
BoxDecoration _frame(Color color) => BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: _ink, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x66411B0C), offset: Offset(0, 3))
        ]);
Widget _choice(
        {required bool active,
        required VoidCallback onTap,
        required Widget child}) =>
    Semantics(
        button: true,
        selected: active,
        child: GestureDetector(
            onTap: onTap,
            child: Container(
                height: 36,
                constraints: const BoxConstraints(minWidth: 36),
                margin: const EdgeInsets.only(right: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: _frame(active ? const Color(0xFFFFD36A) : _wood),
                child: Center(
                    widthFactor: 1,
                    child: DefaultTextStyle(
                        style: _type(14, active ? _ink : _paper),
                        child: child)))));
String _rate(String kind, int level) =>
    'Saatte ${produceRate(kind, level).toString().replaceFirst(RegExp(r'\.0$'), '').replaceAll('.', ',')} altın';

final _progress = GardenProgressStore.instance.progress;

({int remaining, String? reason, bool locked}) _availability(
    String kind, List<InventoryItem> inventory) {
  final level = _progress.value.level;
  final unlock = kFarmKindUnlock[kind] ?? 1;
  final limit = farmKindLimit(kind, level);
  final remaining = limit - inventory.where((i) => i.kind == kind).length;
  final locked = level < unlock;
  return (
    remaining: remaining,
    locked: locked,
    reason: locked
        ? 'Bahçe Sv $unlock'
        : remaining <= 0
            ? 'En çok $limit'
            : null
  );
}

class _ItemCard extends StatelessWidget {
  const _ItemCard(
      {required this.item,
      required this.gold,
      required this.inventory,
      required this.onTap});
  final ShopItem item;
  final int gold;
  final List<InventoryItem> inventory;
  final VoidCallback onTap;

  Widget badge(String text, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      child: Text(text, style: _type(11, Colors.white)));

  @override
  Widget build(BuildContext context) {
    final sale = onSale(item);
    final stock = _availability(item.kind, inventory);
    final missing = item.price - gold;
    final owned = inventory.where((i) =>
        i.kind == item.kind &&
        (item.variant == null || item.variant == i.variant));
    final bag = owned.where((i) => !i.placed).length,
        garden = owned.length - bag;
    return Semantics(
        button: true,
        label: '${shopName(item)}, ${item.price} altın',
        child: GestureDetector(
            key: ValueKey(item.id),
            onTap: onTap,
            child: Container(
                decoration: _frame(stock.reason == null && sale && missing <= 0
                    ? _paper
                    : const Color(0xFFE1D4BE)),
                padding: const EdgeInsets.all(5),
                child: Column(children: [
                  Expanded(
                      child: Container(
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: stock.reason == null &&
                                          sale &&
                                          missing <= 0
                                      ? const [
                                          Color(0xFFFFE9AC),
                                          Color(0xFFC9E9A2),
                                          Color(0xFFA1CC77)
                                        ]
                                      : const [
                                          Color(0xFFE7DDC7),
                                          Color(0xFFB4BCA1)
                                        ]),
                              border: const Border(
                                  bottom:
                                      BorderSide(color: _woodLight, width: 4))),
                          child: Stack(children: [
                            Positioned.fill(
                                top: bag + garden > 0 ||
                                        item.isNew ||
                                        item.seasons != null
                                    ? 17
                                    : 3,
                                bottom: 3,
                                child: Center(
                                    child: KindSprite(item.kind,
                                        variant: item.variant ?? 0,
                                        fill: true))),
                            Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                child: FittedBox(
                                    alignment: Alignment.topLeft,
                                    fit: BoxFit.scaleDown,
                                    child: Row(children: [
                                      if (item.seasons != null)
                                        badge(_seasonNames[item.seasons!.first],
                                            _wood)
                                      else if (item.isNew)
                                        badge('YENİ', const Color(0xFFAD4025)),
                                      if (bag > 0)
                                        badge('Çantada $bag',
                                            const Color(0xFF33614B)),
                                      if (garden > 0)
                                        badge('Bahçede $garden', _wood)
                                    ])))
                          ]))),
                  SizedBox(
                      height: 24,
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(shopName(item), style: _type(15)))),
                  if (kUpgradableKinds.contains(item.kind) ||
                      kProducers.containsKey(item.kind))
                    SizedBox(
                        height: 18,
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(children: [
                              if (kUpgradableKinds.contains(item.kind))
                                badge("Sv $kMaxItemLevel'e kadar",
                                    const Color(0xFF74508D)),
                              if (kProducers.containsKey(item.kind))
                                badge(_rate(item.kind, 1),
                                    const Color(0xFF34634C)),
                            ]))),
                  const SizedBox(height: 3),
                  Container(
                      height: 26,
                      decoration: BoxDecoration(
                          color: stock.reason == null && sale && missing <= 0
                              ? const Color(0xFFFFD466)
                              : const Color(0xFFF8E9CE),
                          borderRadius: BorderRadius.circular(4)),
                      alignment: Alignment.center,
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            if (stock.reason case final reason?) ...[
                              if (stock.locked)
                                const FarmUiIcon('lock', size: 18),
                              Text(reason, style: _type(14, _wood)),
                            ] else ...[
                              const GoldCoin(px: 1.6),
                              const SizedBox(width: 4),
                              Text(formatGold(item.price), style: _type(15)),
                              if (!sale || missing > 0)
                                Text(
                                    !sale
                                        ? ' · Kapalı'
                                        : ' · ${formatGold(missing)} eksik',
                                    style: _type(12, const Color(0xFF993321)))
                            ]
                          ])))
                ]))));
  }
}

class ShopDetail extends StatefulWidget {
  const ShopDetail({super.key, required this.item});
  final ShopItem item;
  @override
  State<ShopDetail> createState() => _ShopDetailState();
}

class _ShopDetailState extends State<ShopDetail> {
  late int _variant = widget.item.variant ?? 0;
  int _index = 0, _level = 1, _count = 1;
  bool _busy = false, _failed = false;

  Future<void> _buy(int count) async {
    final item = widget.item;
    final stock =
        _availability(item.kind, WalletStore.instance.inventory.value);
    if (_busy ||
        stock.reason != null ||
        count > stock.remaining ||
        !onSale(item) ||
        WalletStore.instance.gold.value < item.price * count) {
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ok =
        await WalletStore.instance.buy(item, variant: _variant, count: count);
    if (!mounted) return;
    if (ok) {
      SfxService.instance.garden('heart_pop');
      Navigator.pop(context, count);
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  Widget _preview() {
    final item = widget.item;
    final cycle = facingCycle(item.kind);
    Widget arrow(int step) => IconButton(
        tooltip: step < 0 ? 'Sola döndür' : 'Sağa döndür',
        onPressed: () =>
            setState(() => _index = (_index + step) % cycle.length),
        icon: Icon(step < 0 ? Icons.chevron_left : Icons.chevron_right,
            color: _woodDark));
    return Container(
        height: 178,
        decoration: _frame(const Color(0xFFC4DE95)),
        child: Row(children: [
          if (cycle.length > 1) arrow(-1),
          Expanded(
              child: Center(
                  child: KindSprite(item.kind,
                      variant: _variant,
                      dir: cycle[_index],
                      level: _level,
                      fill: true,
                      maxScale: 12))),
          if (cycle.length > 1) arrow(1)
        ]));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable:
            Listenable.merge([_progress, WalletStore.instance.inventory]),
        builder: (context, _) => _detail(context),
      );

  Widget _detail(BuildContext context) {
    final stock =
        _availability(widget.item.kind, WalletStore.instance.inventory.value);
    final quantities = <int>{
      1,
      5,
      10,
      if (widget.item.kind == kCropPlot) stock.remaining,
    }.where((n) => n > 0 && n <= kMaxBuyCount && n <= stock.remaining).toList()
      ..sort();
    final count = quantities.contains(_count) ? _count : 1;
    final item = widget.item;
    final kind = gardenKind(item.kind)!;
    final grow = kGrowthSpecs[item.kind];
    final tiered = kUpgradableKinds.contains(item.kind);
    var duration = Duration.zero;
    for (var i = 2; i <= _level; i++) {
      duration += upgradeDuration(item.kind, item.price, i);
    }
    final total = item.price * count;
    final controls = Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(
            child: Text(shopName(item),
                textAlign: TextAlign.center, style: _type(20))),
        KindInfoButton(
            onTap: () => showKindInfo(context, item.kind, level: _level))
      ]),
      if (farmUseText(item.kind) case final use?)
        Text('Ne işe yarar? $use',
            textAlign: TextAlign.center, style: _type(14, _wood)),
      if (grow != null)
        Text('${grow.days.round()} gün · Her gün sula',
            style: _type(14, _wood)),
      if (item.variant == null && kind.variants > 1)
        Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(runSpacing: 5, children: [
              for (var v = 0; v < kind.variants; v++)
                _choice(
                    active: v == _variant,
                    onTap: () => setState(() => _variant = v),
                    child: SizedBox.square(
                        dimension: 28,
                        child: Center(
                            child:
                                KindSprite(item.kind, variant: v, fill: true))))
            ])),
      if (tiered) ...[
        const SizedBox(height: 7),
        Wrap(
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Seviye  ', style: _type(14)),
              for (var i = 1; i <= kMaxItemLevel; i++)
                _choice(
                    active: i == _level,
                    onTap: () => setState(() => _level = i),
                    child: Text('$i'))
            ]),
        const SizedBox(height: 6),
        Text(
            'Toplam ${formatGold(investedIn(item.price, _level))} altın · ${formatUpgradeTime(duration)}',
            style: _type(14, _wood))
      ],
      if (kProducers.containsKey(item.kind))
        Text(
            '${_rate(item.kind, _level)} · Depo ${storeCap(item.kind, _level)} altın',
            style: _type(14, const Color(0xFF33614B))),
      if (item.price <= 60 && stock.reason == null && stock.remaining > 1)
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child:
                Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text('Adet  ', style: _type(14)),
              for (final n in quantities)
                _choice(
                    active: n == count,
                    onTap: () => setState(() => _count = n),
                    child: Text('×$n'))
            ])),
      const SizedBox(height: 10),
      ValueListenableBuilder(
          valueListenable: WalletStore.instance.gold,
          builder: (context, gold, _) {
            final sale = onSale(item);
            final enabled =
                stock.reason == null && sale && gold >= total && !_busy;
            return Column(children: [
              if (stock.reason == null && (!sale || gold < total || _failed))
                Text(
                    !sale
                        ? '${_seasonNames[item.seasons!.first]} satışta'
                        : _failed
                            ? 'Satın alınamadı. Tekrar dene.'
                            : '${formatGold(total - gold)} altın eksik',
                    style: _type(14, const Color(0xFF983525))),
              Row(children: [
                _WoodButton(
                    label: 'Kapat',
                    square: true,
                    onTap: () => Navigator.pop(context)),
                const SizedBox(width: 6),
                Expanded(
                    child: _WoodButton(
                        label: stock.reason ??
                            (_busy
                                ? 'Alınıyor…'
                                : '${tiered ? 'Sv 1 · ' : ''}Satın al · ${formatGold(total)}'),
                        locked: stock.locked,
                        coin: stock.reason == null,
                        primary: true,
                        onTap: enabled ? () => _buy(count) : null))
              ])
            ]);
          })
    ]);
    return PopScope(
        canPop: !_busy,
        child: AbsorbPointer(
            absorbing: _busy,
            child: SafeArea(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Container(
                        decoration: _frame(_paper),
                        padding: const EdgeInsets.all(12),
                        child: SingleChildScrollView(
                            child: LayoutBuilder(
                                builder: (context, c) => c.maxWidth >= 464
                                    ? Row(children: [
                                        Expanded(flex: 4, child: _preview()),
                                        const SizedBox(width: 12),
                                        Expanded(flex: 6, child: controls)
                                      ])
                                    : Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                            _preview(),
                                            const SizedBox(height: 8),
                                            controls
                                          ]))))))));
  }
}

class _WoodButton extends StatelessWidget {
  const _WoodButton(
      {required this.label,
      required this.onTap,
      this.square = false,
      this.coin = false,
      this.locked = false,
      this.primary = false});
  final String label;
  final VoidCallback? onTap;
  final bool square, coin, primary, locked;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        enabled: onTap != null,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 40,
            width: square ? 40 : null,
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: square ? 0 : 12),
            decoration: BoxDecoration(
              color: onTap == null
                  ? const Color(0xFF766D60)
                  : primary
                      ? const Color(0xFF3F8A3A)
                      : _wood,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: _ink, width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0x66000000), offset: Offset(0, 3))
              ],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (locked) const FarmUiIcon('lock', size: 18),
              if (coin) ...[const GoldCoin(px: 1.5), const SizedBox(width: 6)],
              if (square && label == 'Kapat')
                const Icon(Icons.close, color: _paper, size: 22)
              else
                Flexible(
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontFamily: _font,
                              fontFamilyFallback: ['Inter'],
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _paper))),
                ),
            ]),
          ),
        ),
      );
}

/// Çanta ekranının da kullandığı tahta düğme.
Widget woodButton(String label, VoidCallback onTap, {bool primary = false}) =>
    _WoodButton(label: label, onTap: onTap, primary: primary);
