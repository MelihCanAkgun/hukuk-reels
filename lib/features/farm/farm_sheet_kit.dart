// Çiftlik sayfalarının ortak parçaları: çerçeve, kart, süre, eksik malzeme
// ipucu, bildirim ve küçük kutlama.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../shop/gold_amount.dart';
import '../garden/garden_wood.dart' show kWood;
import '../guide/kind_info.dart';
import 'farm_icon.dart';
import 'farm_rules.dart';
import 'farm_state.dart';

const kFarmInk = Color(0xff402816);
const kFarmLeaf = Color(0xff386431);
const kFarmSoft = Color(0xff7a4a2e);
const kFarmRed = Color(0xffae3122);
const kFarmCream = Color(0xfffff4de);
const kFarmPaper = Color(0xfffffbef);
const kFarmLine = Color(0xffdcb987);
const kFarmGreen = Color(0xffe3efbe);
const kFarmTrack = Color(0xffefd9ae);

const kFarmText = TextStyle(
    fontFamily: 'PixelifySans',
    fontFamilyFallback: ['Inter'],
    color: kFarmInk,
    fontSize: 15,
    decoration: TextDecoration.none);
const _bold = TextStyle(fontWeight: FontWeight.bold);

/// Çiftlik sayfalarının ve kartlarının düğme/yazı teması.
Widget farmTheme(BuildContext context, Widget child) {
  final label = kFarmText.copyWith(
      color: null, fontSize: 14, fontWeight: FontWeight.bold);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(7));
  return Theme(
      data: Theme.of(context).copyWith(
          filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                  backgroundColor: kFarmLeaf,
                  foregroundColor: Colors.white,
                  disabledForegroundColor: const Color(0xff716659),
                  disabledBackgroundColor: const Color(0xffeadfcf),
                  textStyle: label,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: shape)),
          outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                  foregroundColor: kFarmInk,
                  textStyle: label,
                  side: const BorderSide(color: Color(0xffb07a4c), width: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: shape)),
          textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                  foregroundColor: kFarmInk, textStyle: label))),
      child: DefaultTextStyle(style: kFarmText, child: child));
}

// Panoların ortak çerçevesi. Kısa ekranda başlık da içerikle kayar.
Future<void> farmSheet(
    BuildContext context, String icon, String title, WidgetBuilder body,
    {bool refreshFarm = true,
    void Function(BuildContext)? onInfo,
    String? infoKind,
    int level = 1,
    Widget? leading}) {
  final store = FarmStore.instance;
  // Her açılışta tazele: eşin yaptığı hasat/teslim hemen görünsün.
  if (refreshFarm) unawaited(store.refresh());
  return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: kFarmCream,
      constraints: const BoxConstraints(maxWidth: 600),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => SafeArea(
          top: false,
          child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
              child: farmTheme(
                  ctx,
                  Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          leading ?? FarmUiIcon(icon),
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
                                        ? math.max(
                                            1,
                                            farmBarnLevel(
                                                store.state.value.capacity))
                                        : level)),
                          IconButton(
                              tooltip: 'Kapat',
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(Icons.close, color: kFarmInk))
                        ]),
                        ListenableBuilder(
                            listenable:
                                Listenable.merge([store.busy, store.state]),
                            builder: (c, _) => body(c)),
                      ])))));
}

/// Depo sınırından ambar seviyesi (0: ambar yok).
int farmBarnLevel(int capacity) => kBarnCapacity.indexOf(capacity) + 1;

Widget farmCard(Widget child,
        {VoidCallback? tap,
        bool selected = false,
        EdgeInsets margin = const EdgeInsets.only(top: 6),
        EdgeInsets padding = const EdgeInsets.all(10)}) =>
    Padding(
        padding: margin,
        child: Material(
            color: selected ? kFarmGreen : kFarmPaper,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
                side: BorderSide(
                    color: selected ? kFarmLeaf : kFarmLine, width: 2)),
            child: InkWell(
                onTap: tap,
                borderRadius: BorderRadius.circular(9),
                child: Padding(
                    padding: padding,
                    child: DefaultTextStyle(style: kFarmText, child: child)))));

/// Kartları [columns] sütuna eşit yükseklikte dizer.
Widget farmGrid(int columns, List<Widget> cells, {double gap = 6}) =>
    Column(children: [
      for (var i = 0; i < cells.length; i += columns)
        Padding(
            padding: EdgeInsets.only(top: gap),
            child: IntrinsicHeight(
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  for (var c = 0; c < columns; c++) ...[
                    if (c > 0) SizedBox(width: gap),
                    Expanded(
                        child: i + c < cells.length
                            ? cells[i + c]
                            : const SizedBox())
                  ]
                ])))
    ]);

/// Gereken ürünler (eldeki/gereken). Eksik olana dokununca nereden geldiği
/// söylenir.
Widget farmNeeds(Map<String, int> items, FarmState state,
        {double iconSize = 24}) =>
    Builder(builder: (context) {
      final children = [
        for (final e in items.entries)
          () {
            final short = state.have(e.key) < e.value;
            return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: short
                    ? () => farmToast(context, farmGoodSource(e.key))
                    : null,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  FarmIcon(e.key, size: iconSize),
                  const SizedBox(width: 3),
                  Text('${state.have(e.key)}/${e.value}',
                      style: TextStyle(
                          color: short ? kFarmRed : kFarmLeaf,
                          fontWeight: FontWeight.bold))
                ]));
          }()
      ];
      return Wrap(spacing: 8, runSpacing: 4, children: children);
    });

const _places = {
  kCropPlot: 'tarlada',
  'chickenCoop': 'kümeste',
  'cowShed': 'ahırda',
  'sheepPen': 'koyun ağılında',
  'appleTree': 'elma ağacında',
  'berryBush': 'ahududu çalısında',
  'feedMill': 'yem değirmeninde',
  'windmill': 'yel değirmeninde',
  'firePit': 'ateş çukurunda',
  'stoneOven': 'taş fırında',
  'jamPot': 'reçel ocağında',
  'dairy': 'mandırada',
  'loom': 'dokuma tezgâhında',
  'pastryTable': 'pasta tezgâhında',
};

/// "Yem: yem değirmeninde".
String farmGoodSource(String good) {
  final label = kFarmGoodById[good]?.label ?? good;
  if (good == kWood) return '$label: ağaç, kütük ve dal keserek';
  final place = _places[kFarmRecipeById[good]?.building];
  return place == null ? label : '$label: $place';
}

/// En çok iki birim: "2 sa 5 dk", "4 dk 10 sn", "35 sn".
String farmTime(int ms) {
  final s = math.max(0, (ms / 1000).ceil());
  final h = s ~/ 3600, m = s ~/ 60 % 60, r = s % 60;
  if (h > 0) return m > 0 ? '$h sa $m dk' : '$h sa';
  if (m > 0) return r > 0 ? '$m dk $r sn' : '$m dk';
  return '$r sn';
}

/// Tarif süresi: uzunlarda saniye gösterilmez.
String farmSpan(int ms) =>
    farmTime(ms >= 10 * 60000 ? (ms / 60000).round() * 60000 : ms);

/// Dar yerde sayaç: "1:20:05", "4:10".
String farmClock(int ms) {
  final s = math.max(0, (ms / 1000).ceil());
  String two(int n) => n.toString().padLeft(2, '0');
  final tail = '${two(s ~/ 60 % 60)}:${two(s % 60)}';
  return s >= 3600 ? '${s ~/ 3600}:$tail' : tail;
}

/// Saniyede bir ve çiftlik durumu değişince yeniden kurar; [stale] doğruysa (yeni sipariş, ziyaretçi ya
/// da balon vakti geldi) sunucudan tazeler, en sık 10 saniyede bir.
class FarmTick extends StatefulWidget {
  const FarmTick({super.key, required this.builder, this.stale});
  final Widget Function(BuildContext context, int now) builder;
  final bool Function(FarmState state, int now)? stale;
  @override
  State<FarmTick> createState() => _FarmTickState();
}

class _FarmTickState extends State<FarmTick> {
  final _store = FarmStore.instance;
  late final Timer _timer;
  late final _changes = Listenable.merge([_store.state, _store.busy]);
  int _retryAt = 0;

  void _changed() => setState(() {});

  @override
  void initState() {
    super.initState();
    _changes.addListener(_changed);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {});
      final now = _store.now();
      if (_store.busy.value == null &&
          now >= _retryAt &&
          (widget.stale?.call(_store.state.value, now) ?? false)) {
        _retryAt = now + 10000;
        unawaited(_store.refresh());
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _changes.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _store.now());
}

Widget farmBar(double value, {double height = 8, Color color = kFarmLeaf}) =>
    ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            color: color,
            backgroundColor: kFarmTrack,
            minHeight: height));

/// Altın ve aşk puanı satırı; dar yerde küçülür.
Widget farmReward(int gold, int charm, {bool star = false, double icon = 18}) =>
    FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (star)
            const Icon(Icons.star_rounded,
                size: 16,
                color: Color(0xFFBF7400),
                semanticLabel: 'Büyük sipariş'),
          FarmUiIcon('coin', size: icon),
          Text(' +$gold', style: _bold),
          const SizedBox(width: 8),
          FarmUiIcon('heart', size: icon),
          Text(' +$charm', style: _bold),
        ]));

/// Günlük sınırdan kalan altınla verilecek ödül.
int farmPayable(FarmState s, int gold) =>
    math.max(0, math.min(gold, s.goldCap - s.goldToday));

/// Süren işi altınla bitirme düğmesi: ilk dokunuş sorar, ikincisi bitirir.
/// [job] değişince ya da birkaç saniye geçince soru geri alınır.
class FarmRushButton extends StatefulWidget {
  const FarmRushButton(
      {super.key,
      required this.job,
      required this.leftMs,
      required this.onRush});
  final Object job;
  final int leftMs;

  /// null: başka istek sürüyor.
  final VoidCallback? onRush;
  @override
  State<FarmRushButton> createState() => _FarmRushButtonState();
}

class _FarmRushButtonState extends State<FarmRushButton> {
  Timer? _disarm;
  bool get _armed => _disarm != null;

  void _reset() {
    _disarm?.cancel();
    _disarm = null;
  }

  @override
  void didUpdateWidget(FarmRushButton old) {
    super.didUpdateWidget(old);
    if (old.job != widget.job) _reset();
  }

  @override
  void dispose() {
    _reset();
    super.dispose();
  }

  void _tap() {
    if (_armed) {
      setState(_reset);
      widget.onRush!();
    } else {
      setState(() => _disarm = Timer(const Duration(seconds: 4), () {
            if (mounted) setState(_reset);
          }));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cost = farmRushCost(widget.leftMs);
    return OutlinedButton(
        onPressed: widget.onRush == null ? null : _tap,
        style: _armed
            ? OutlinedButton.styleFrom(backgroundColor: const Color(0xffffe4a8))
            : null,
        child: FittedBox(
            fit: BoxFit.scaleDown,
            child: GoldText(
                _armed ? 'Emin misin? $cost altın' : 'Bitir $cost altın')));
  }
}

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
                          color: kFarmInk,
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: GoldText(message,
                                  textAlign: TextAlign.center,
                                  style: kFarmText.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold)))))))));
  Overlay.of(context, rootOverlay: true).insert(entry);
  Timer(const Duration(milliseconds: 1600), entry.remove);
}

/// "+14 altın, +1 aşk puanı!" (altın sınırı dolduysa yalnız puan).
String farmGainText(int gold, int charm) => [
      if (gold > 0) '+$gold altın',
      if (charm > 0) '+$charm aşk puanı',
    ].join(', ');

/// Küçük kutlama: ortadan saçılan altın ve kalpler, altında yazı. Hareket
/// kısılıysa yalnız bildirim.
void farmCelebrate(BuildContext context, String message, {bool big = false}) {
  if (MediaQuery.disableAnimationsOf(context)) {
    farmToast(context, message);
    return;
  }
  late final OverlayEntry entry;
  entry = OverlayEntry(
      builder: (_) =>
          _Burst(message: message, big: big, onDone: () => entry.remove()));
  Overlay.of(context, rootOverlay: true).insert(entry);
}

class _Burst extends StatefulWidget {
  const _Burst(
      {required this.message, required this.big, required this.onDone});
  final String message;
  final bool big;
  final VoidCallback onDone;
  @override
  State<_Burst> createState() => _BurstState();
}

class _BurstState extends State<_Burst> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: Duration(milliseconds: widget.big ? 2200 : 1500))
    ..forward().whenComplete(widget.onDone);
  late final int _n = widget.big ? 18 : 10;
  late final _bits = [
    for (var i = 0; i < _n; i++)
      FarmUiIcon(i.isEven ? 'coin' : 'heart', size: i % 3 == 0 ? 26 : 20)
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
          child: Center(
              child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
            Flow(
                clipBehavior: Clip.none,
                delegate: _BurstFlow(_c, widget.big ? 190 : 145),
                children: _bits),
            FadeTransition(
                opacity: TweenSequence<double>([
                  TweenSequenceItem(
                      tween: Tween(begin: 0.0, end: 1), weight: 1),
                  TweenSequenceItem(tween: ConstantTween(1.0), weight: 7),
                  TweenSequenceItem(
                      tween: Tween(begin: 1.0, end: 0), weight: 2),
                ]).animate(_c),
                child: ScaleTransition(
                    scale: CurvedAnimation(
                            parent: _c,
                            curve: const Interval(0, .25,
                                curve: Curves.easeOutBack))
                        .drive(Tween(begin: .6, end: 1.0)),
                    child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 24),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                            color: kFarmCream,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: kFarmLeaf, width: 3)),
                        child: GoldText(widget.message,
                            textAlign: TextAlign.center,
                            style: kFarmText.copyWith(
                                fontSize: widget.big ? 20 : 17,
                                fontWeight: FontWeight.bold))))),
          ])));
}

class _BurstFlow extends FlowDelegate {
  _BurstFlow(this.t, this.reach) : super(repaint: t);
  final Animation<double> t;
  final double reach;

  @override
  Size getSize(BoxConstraints constraints) => const Size(1, 1);
  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      const BoxConstraints();

  @override
  void paintChildren(FlowPaintingContext context) {
    final v = t.value, out = Curves.easeOutCubic.transform(v);
    final fade = v < .6 ? 1.0 : (1 - v) / .4;
    for (var i = 0; i < context.childCount; i++) {
      final a = i / context.childCount * 2 * math.pi - math.pi / 2;
      final r = reach * (i.isEven ? 1 : .72) * out;
      final s = context.getChildSize(i)!;
      context.paintChild(i,
          opacity: fade.clamp(0.0, 1.0),
          transform: Matrix4.translationValues(
              math.cos(a) * r * 1.2 - s.width / 2,
              math.sin(a) * r + 70 * v * v - s.height / 2,
              0));
    }
  }

  @override
  bool shouldRepaint(_BurstFlow old) => old.t != t;
}
