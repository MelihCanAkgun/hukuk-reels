// Görev defteri (dosyalar, günlük görevler, rozetler) ve bahçedeki tek
// satırlık görev şeridi. İlerleme FarmState.stats'tan, "yapı koy" dosyaları
// bahçeye konmuş market eşyalarından hesaplanır (köyün varsayılan
// eşyalarında bu türlerin hiçbiri yoktur).
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/services/sfx_service.dart';
import '../../core/widgets/pressable.dart';
import '../game/arcade/arcade_kit.dart' show SpriteBank;
import '../garden/garden_progress_api.dart';
import '../garden/garden_wood.dart' show kWood;
import '../guide/guide_lawyer_sprites.dart';
import '../guide/guide_overlay.dart';
import '../shop/gold_coin.dart';
import '../shop/gold_toast.dart';
import '../shop/kind_sprite.dart';
import '../shop/shop_contract.dart' show InventoryItem;
import '../shop/wallet_store.dart';
import 'farm_building_sheet.dart' show farmToast;
import 'farm_icon.dart';
import 'farm_rules.dart';
import 'farm_state.dart';
import 'farm_texts.dart';

const _paper = Color(0xFFFFF4DE);
const _card = Color(0xFFFFFBEF);
const _ink = Color(0xFF402816);
const _border = Color(0xFF7A4A2E);
const _wood = Color(0xFFB07A4C);
const _line = Color(0xFFDCB987);
const _muted = Color(0xFF7A5234);
const _leaf = Color(0xFF386431);
const _track = Color(0xFFEFD9AE);
const _gold = Color(0xFFFFC23D);

TextStyle _type(double size, {Color color = _ink, bool bold = false}) =>
    TextStyle(
        fontFamily: 'PixelifySans',
        fontFamilyFallback: const ['Inter'],
        fontSize: size,
        height: 1.15,
        color: color,
        decoration: TextDecoration.none,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500);

/// Bahçeye konmuş türler (görevlerin [StoryStep.own] denetimi).
Set<String> placedKinds(Iterable<InventoryItem> inventory) => {
      for (final i in inventory)
        if (i.placed) i.kind,
    };

/// Günlük görevlerin yenilenmesine kalan süre (İstanbul gece yarısı, UTC+3).
int msToNextDay(int now) {
  const day = 24 * 60 * 60 * 1000, tr = 3 * 60 * 60 * 1000;
  return day - (now + tr) % day;
}

/// [now] anının İstanbul takvim günü ("2026-12-22").
String trDayKey(int now) =>
    DateTime.fromMillisecondsSinceEpoch(now + 3 * 60 * 60 * 1000, isUtc: true)
        .toIso8601String()
        .substring(0, 10);

/// Dosyanın nasıl yapılacağını söyleyen kısa ipucu.
String? storyHint(StoryStep s, int gardenLevel) {
  String market(String kind) {
    final unlock = kFarmKindUnlock[kind] ?? 1;
    return gardenLevel < unlock
        ? "Bahçe Sv $unlock olunca Pazar'da açılır"
        : "Pazar'ın Çiftlik rafında";
  }

  if (s.own case final kind?) return market(kind);
  final stat = s.stat!;
  if (stat == 'good:$kWood') return 'Bahçede bir ağaca dokunup kes';
  if (stat.startsWith('good:')) {
    final r = kFarmRecipeById[stat.substring(5)];
    if (r == null) return null;
    if (gardenLevel < r.unlockLevel) return 'Bahçe Sv ${r.unlockLevel} ister';
    return '${kindLabel(r.building)} yapar';
  }
  return switch (stat) {
    'crate' when gardenLevel < kBalloonLevel =>
      'Balon Sv $kBalloonLevel olunca iner',
    'crate' => 'Balona dokunup ürün koy',
    'order' => 'Sipariş panosuna bak',
    'visitor' => 'Bekleyen ziyaretçiye dokun',
    'merchant' => 'Tüccar gelince tezgâhına dokun',
    'build' => 'Odun biriktir, marangozdan bir yapı seç',
    'clear' => 'Taşa, mantara ya da ağaca dokun',
    'water' => 'Ekili tarlaya dokun, kuyu yanına ekmek de sayılır',
    'plant' => 'Boş tarlaya dokun',
    'harvest' => 'Olgun ekine dokun',
    _ => null,
  };
}

/// Sayaç ya da yapı için simge.
Widget questIcon(String? stat, {String? own, double size = 28}) {
  if (own != null) {
    return SizedBox.square(
        dimension: size, child: Center(child: KindSprite(own, fill: true)));
  }
  if (stat != null && stat.startsWith('good:')) {
    return FarmIcon(stat.substring(5), size: size);
  }
  return switch (stat) {
    'plant' => FarmUiIcon('seedBag', size: size),
    'harvest' => FarmUiIcon('sickle', size: size),
    'water' => FarmUiIcon('wateringCan', size: size),
    'order' => FarmUiIcon('orders', size: size),
    'visitor' => FarmUiIcon('heart', size: size),
    'merchant' => FarmUiIcon('merchant', size: size),
    'clear' => FarmUiIcon('clear', size: size),
    'build' => FarmUiIcon('carpenter', size: size),
    'crate' || 'balloon' => FarmUiIcon('balloon', size: size),
    'animal' => FarmIcon('egg', size: size),
    'fruit' => FarmIcon('apple', size: size),
    'craft' => FarmIcon('bread', size: size),
    _ => FarmUiIcon('quests', size: size),
  };
}

Future<void> _claim(BuildContext context, Future<FarmResult> request) async {
  final r = await request;
  if (!context.mounted) return;
  if (r.error != null) {
    farmToast(context, r.error!);
    return;
  }
  SfxService.instance.garden('heart_pop');
  if (r.paid > 0) GoldToast.show(context, r.paid);
}

Future<void> showQuestBook(BuildContext context) {
  unawaited(FarmStore.instance.refresh());
  return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _paper,
      constraints: const BoxConstraints(maxWidth: 480),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          side: BorderSide(color: _border, width: 2)),
      builder: (_) => const QuestBook());
}

/// Defterin içeriği (alt sayfa olarak [showQuestBook] açar).
class QuestBook extends StatefulWidget {
  const QuestBook({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<QuestBook> createState() => _QuestBookState();
}

class _QuestBookState extends State<QuestBook> {
  final _store = FarmStore.instance;
  final _wallet = WalletStore.instance;
  late int _tab = widget.initialTab;
  Timer? _clock;
  int _retryAt = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(showGuide(context, 'quests'));
    });
    _clock = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_tab != 1) return;
      setState(() {});
      // Gün döndüyse yeni görevleri iste (en çok dakikada bir).
      final now = _store.now();
      if (_stale(_store.state.value.daily) && now >= _retryAt) {
        _retryAt = now + 60000;
        unawaited(_store.refresh());
      }
    });
  }

  bool _stale(FarmDaily d) => d.day.isEmpty || d.day != trDayKey(_store.now());

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  void _run(Future<FarmResult> Function() request) {
    if (_store.busy.value != null) return;
    unawaited(_claim(context, request()));
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: math.min(560, h * .86),
        child: DefaultTextStyle(
          style: _type(15),
          child: ListenableBuilder(
            listenable: Listenable.merge(
                [_store.state, _store.busy, _wallet.inventory]),
            builder: (context, _) {
              final s = _store.state.value;
              final placed = placedKinds(_wallet.inventory.value);
              final story = s.storyDone(placed) ? 1 : 0;
              final daily =
                  s.daily.quests.where((q) => q.complete && !q.claimed).length +
                      (s.daily.chestReady ? 1 : 0);
              final badges = s.claimable(placed) - story - daily;
              return Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 4, 0),
                  child: Row(children: [
                    const FarmUiIcon('quests'),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text('Görev defteri',
                            style: _type(20, bold: true))),
                    IconButton(
                        tooltip: 'Kapat',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.close, color: _ink)),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
                  child: Row(children: [
                    for (final (i, (label, n)) in [
                      ('Dosyalar', story),
                      ('Bugün', daily),
                      ('Rozetler', badges),
                    ].indexed) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                          child: _Tab(
                              label: label,
                              count: n,
                              active: i == _tab,
                              onTap: () => setState(() => _tab = i))),
                    ],
                  ]),
                ),
                const Divider(height: 2, thickness: 2, color: _line),
                Expanded(
                  child: !s.loaded
                      ? Center(
                          child: Text('Defter açılıyor…',
                              style: _type(15, color: _muted)))
                      : ListView(
                          key: ValueKey(_tab),
                          primary: false,
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                          children: switch (_tab) {
                            0 => _story(s, placed),
                            1 => _daily(s),
                            _ => _badges(s),
                          },
                        ),
                ),
              ]);
            },
          ),
        ),
      ),
    );
  }

  bool get _busy => _store.busy.value != null;

  List<Widget> _story(FarmState s, Set<String> placed) {
    final total = kStorySteps.length;
    final at = s.story.clamp(0, total);
    final done = s.storyDone(placed);
    final level = _gardenLevel;
    final next = math.min(total, at + 4);
    return [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        _Ari(happy: done || at == total),
        const SizedBox(width: 8),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text("Ari'nin dosyaları", style: _type(17, bold: true)),
            const SizedBox(height: 2),
            Text(
                at == total
                    ? 'Bütün dosyalar kapandı. Harikasınız!'
                    : done
                        ? 'Dosya tamam, ödülünü al!'
                        : 'Sırayla kapatıyoruz, acele yok.',
                style: _type(13.5, color: _muted)),
            const SizedBox(height: 5),
            Row(children: [
              Expanded(child: _Bar(value: at / total)),
              const SizedBox(width: 8),
              Text('$at/$total', style: _type(13, bold: true)),
            ]),
          ]),
        ),
      ]),
      const SizedBox(height: 4),
      if (at < total)
        _Entry(
          key: ValueKey('story-$at'),
          icon: questIcon(kStorySteps[at].stat,
              own: kStorySteps[at].own, size: 34),
          title: kStorySteps[at].text,
          subtitle: done ? null : storyHint(kStorySteps[at], level),
          done: _stepDone(kStorySteps[at], s, placed),
          target: kStorySteps[at].target,
          gold: kStorySteps[at].gold,
          highlight: true,
          busy: _busy,
          onClaim: done ? () => _run(() => _store.claimStory(at)) : null,
        ),
      if (at + 1 < next) const _Heading('Sırada'),
      for (var i = at + 1; i < next; i++)
        _Line(
            icon: const FarmUiIcon('lock', size: 16),
            text: kStorySteps[i].text,
            gold: kStorySteps[i].gold),
      if (next < total)
        Padding(
            padding: const EdgeInsets.only(left: 26, top: 4),
            child: Text('ve ${total - next} dosya daha',
                style: _type(13, color: _muted))),
      if (at > 0) const _Heading('Kapananlar'),
      for (var i = at - 1; i >= 0; i--)
        _Line(
            icon: const Icon(Icons.check_rounded, size: 18, color: _leaf),
            text: kStorySteps[i].text,
            done: true),
    ];
  }

  int get _gardenLevel => GardenProgressStore.instance.progress.value.level;

  int _stepDone(StoryStep step, FarmState s, Set<String> placed) =>
      step.own != null
          ? (placed.contains(step.own) ? 1 : 0)
          : math.min(step.target, s.stat(step.stat!));

  List<Widget> _daily(FarmState s) {
    final d = s.daily;
    final left = msToNextDay(_store.now());
    final h = left ~/ 3600000, m = left ~/ 60000 % 60;
    final stale = _stale(d);
    final claimed = d.quests.where((q) => q.claimed).length;
    return [
      Row(children: [
        Expanded(child: Text('Bugünün işleri', style: _type(17, bold: true))),
        const FarmUiIcon('clock', size: 16),
        const SizedBox(width: 4),
        Text(h > 0 ? 'Yenisi $h sa $m dk' : 'Yenisi ${m + 1} dk',
            style: _type(13, color: _muted)),
      ]),
      if (stale)
        Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text('Bugünün görevleri hazırlanıyor…',
                textAlign: TextAlign.center, style: _type(14, color: _muted)))
      else ...[
        for (final q in d.quests)
          _Entry(
            key: ValueKey('daily-${q.idx}'),
            icon: questIcon(q.stat),
            title: q.label,
            done: math.min(q.done, q.target),
            target: q.target,
            gold: q.gold,
            closed: q.claimed,
            busy: _busy,
            onClaim: q.complete && !q.claimed
                ? () => _run(() => _store.claimDaily(d.day, q.idx))
                : null,
          ),
        const SizedBox(height: 6),
        _Entry(
          key: const ValueKey('chest'),
          icon: const FarmUiIcon('chest', size: 34),
          title: 'Günün sandığı',
          subtitle: d.chestClaimed
              ? 'Bugünlük bu kadar, yarın yenisi gelir'
              : d.chestReady
                  ? null
                  : 'Bütün görev ödüllerini alınca açılır',
          done: claimed,
          target: math.max(1, d.quests.length),
          gold: d.chestGold,
          closed: d.chestClaimed,
          highlight: true,
          busy: _busy,
          onClaim:
              d.chestReady ? () => _run(() => _store.claimChest(d.day)) : null,
        ),
      ],
    ];
  }

  List<Widget> _badges(FarmState s) => [
        Text('Rozetler', style: _type(17, bold: true)),
        const SizedBox(height: 2),
        Text('Her rozetin üç kademesi var. Sayaçlar ikinizin ortak emeği.',
            style: _type(13.5, color: _muted)),
        for (final b in kBadges) _badge(b, s),
      ];

  Widget _badge(FarmBadge b, FarmState s) {
    final tier = (s.badges[b.id] ?? 0).clamp(0, b.tiers.length);
    final full = tier == b.tiers.length;
    final target = b.tiers[full ? tier - 1 : tier];
    final n = s.stat(b.stat);
    return _Entry(
      key: ValueKey('badge-${b.id}'),
      icon: Opacity(
          opacity: tier == 0 && n < target ? .45 : 1,
          child: FarmUiIcon('badge${math.max(1, tier)}', size: 34)),
      title: b.label,
      subtitle: badgeText(b, target),
      done: math.min(n, target),
      target: target,
      gold: full ? 0 : kBadgeGold[tier],
      closed: full,
      closedText: 'Tamam',
      busy: _busy,
      onClaim: !full && n >= target
          ? () => _run(() => _store.claimBadge(b.id, tier))
          : null,
    );
  }
}

/// Rozetin hedef cümlesi: "100 ekin hasat edin".
String badgeText(FarmBadge b, int n) {
  if (b.stat == 'good:$kWood') return '$n odun toplayın';
  if (b.stat.startsWith('good:')) {
    return '$n ${goodLower(b.stat.substring(5))} yapın';
  }
  if (b.stat == 'balloon') return '$n balonu tam dolu uçurun';
  if (b.stat == 'clear') return '$n kez temizlik yapın ya da ağaç kesin';
  if (b.stat == 'merchant') return 'Tüccardan $n kez alışveriş edin';
  for (final q in kDailyPool) {
    if (q.stat == b.stat) return q.label(n);
  }
  return '$n';
}

class _Ari extends StatelessWidget {
  const _Ari({required this.happy});
  final bool happy;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: RawImage(
            image: SpriteBank.instance
                .of(happy ? kGuideLawyerHappy : kGuideLawyerIdle),
            width: 56,
            height: 64,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.none),
      );
}

class _Tab extends StatelessWidget {
  const _Tab(
      {required this.label,
      required this.count,
      required this.active,
      required this.onTap});
  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: active,
        child: Pressable(
          onTap: onTap,
          semanticLabel: count > 0 ? '$label, $count ödül hazır' : label,
          child: Container(
            height: 36,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
                color: active ? _wood : _card,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: active ? _border : _line, width: 2)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(label,
                    style: _type(15,
                        bold: true, color: active ? Colors.white : _ink)),
                if (count > 0) ...[
                  const SizedBox(width: 5),
                  _Dot(count),
                ],
              ]),
            ),
          ),
        ),
      );
}

class _Dot extends StatelessWidget {
  const _Dot(this.count);
  final int count;
  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 17),
        height: 17,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
            color: _gold,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: _border, width: 1.5)),
        child: Text('$count',
            textScaler: TextScaler.noScaling,
            style: _type(11, bold: true).copyWith(height: 1)),
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 2),
      child: Text(text, style: _type(14, bold: true, color: _muted)));
}

/// Kapanan ya da sırada bekleyen dosya (tek ince satır).
class _Line extends StatelessWidget {
  const _Line(
      {required this.icon, required this.text, this.gold, this.done = false});
  final Widget icon;
  final String text;
  final int? gold;
  final bool done;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          SizedBox(width: 20, child: Center(child: icon)),
          const SizedBox(width: 6),
          Expanded(
              child:
                  Text(text, style: _type(14, color: done ? _leaf : _muted))),
          if (gold case final g?) _Gold(g, size: 13, color: _muted),
        ]),
      );
}

class _Gold extends StatelessWidget {
  const _Gold(this.amount, {this.size = 14, this.color = _ink});
  final int amount;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        const GoldCoin(px: 1.5),
        const SizedBox(width: 3),
        Text('$amount', style: _type(size, bold: true, color: color)),
      ]);
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, this.color = _leaf});
  final double value;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        height: 9,
        decoration: BoxDecoration(
            color: _track,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: _border, width: 1.5)),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            heightFactor: 1,
            child: ColoredBox(color: color)),
      );
}

class _ClaimButton extends StatelessWidget {
  const _ClaimButton(
      {required this.gold, required this.onTap, this.compact = false});
  final int gold;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        semanticLabel: '$gold altın ödülü al',
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 20 : 34),
          alignment: compact ? null : Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10),
          decoration: BoxDecoration(
              color: onTap == null ? const Color(0xFFEADFCF) : _gold,
              borderRadius: BorderRadius.circular(compact ? 5 : 8),
              border: Border.all(color: _border, width: compact ? 1.5 : 2)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('Al', style: _type(compact ? 12.5 : 15, bold: true)),
            const SizedBox(width: 4),
            GoldCoin(px: compact ? 1.2 : 1.5),
            const SizedBox(width: 3),
            Text('$gold', style: _type(compact ? 12.5 : 15, bold: true)),
          ]),
        ),
      );
}

/// Bir görev kartı: simge, başlık, ilerleme ve ödül / "Al" / bitti.
class _Entry extends StatelessWidget {
  const _Entry({
    super.key,
    required this.icon,
    required this.title,
    required this.done,
    required this.target,
    required this.gold,
    required this.busy,
    this.subtitle,
    this.closed = false,
    this.closedText = 'Alındı',
    this.highlight = false,
    this.onClaim,
  });
  final Widget icon;
  final String title, closedText;
  final String? subtitle;
  final int done, target, gold;
  final bool closed, highlight, busy;

  /// Ödül hazırsa dolu.
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    final ready = onClaim != null;
    return Container(
      margin: const EdgeInsets.only(top: 7),
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
      decoration: BoxDecoration(
          color: ready
              ? const Color(0xFFFFEDB8)
              : closed
                  ? const Color(0xFFEFF1D6)
                  : _card,
          borderRadius: BorderRadius.circular(9),
          border:
              Border.all(color: ready || highlight ? _wood : _line, width: 2)),
      child: Row(children: [
        SizedBox(width: 36, child: Center(child: icon)),
        const SizedBox(width: 8),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: _type(15, bold: true)),
            if (subtitle case final t?)
              Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(t, style: _type(12.5, color: _muted))),
            if (!closed) ...[
              const SizedBox(height: 5),
              Row(children: [
                Expanded(
                    child: _Bar(
                        value: done / target,
                        color: ready ? const Color(0xFFD98A1E) : _leaf)),
                const SizedBox(width: 6),
                Text('$done/$target', style: _type(12.5, bold: true)),
              ]),
            ],
          ]),
        ),
        const SizedBox(width: 8),
        if (closed)
          Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.check_rounded, size: 18, color: _leaf),
            Text(closedText, style: _type(13, bold: true, color: _leaf)),
          ])
        else if (ready)
          _ClaimButton(gold: gold, onTap: busy ? null : onClaim)
        else
          _Gold(gold),
      ]),
    );
  }
}

/// Şeritte gösterilecek tek görev.
class _TickerTask {
  const _TickerTask(
      this.icon, this.text, this.done, this.target, this.gold, this.claim);
  final Widget icon;
  final String text;
  final int done, target, gold;

  /// Ödülü hazırsa dolu.
  final Future<FarmResult> Function()? claim;
}

/// Bahçe ekranında duran küçük görev şeridi: sıradaki dosya ve ilerlemesi,
/// biterse "Al". Yer kaplamaz (tek satır); dokununca defter açılır. Gösterecek
/// görev yoksa boş.
class QuestTicker extends StatelessWidget {
  const QuestTicker({super.key});

  static const _icon = 17.0;

  /// Önce sıradaki dosya; dosyalar bitince bugünün görevleri.
  static _TickerTask? _task(FarmState s, Set<String> placed) {
    final store = FarmStore.instance;
    if (s.story < kStorySteps.length) {
      final i = s.story, step = kStorySteps[i];
      final done = s.storyDone(placed);
      final n = step.own != null
          ? (done ? 1 : 0)
          : math.min(step.target, s.stat(step.stat!));
      return _TickerTask(
          questIcon(step.stat, own: step.own, size: _icon),
          step.text,
          n,
          step.target,
          step.gold,
          done ? () => store.claimStory(i) : null);
    }
    final d = s.daily;
    if (d.day != trDayKey(store.now())) return null;
    if (d.chestReady) {
      return _TickerTask(const FarmUiIcon('chest', size: _icon),
          'Günün sandığı', 1, 1, d.chestGold, () => store.claimChest(d.day));
    }
    DailyEntry? pick;
    for (final q in d.quests) {
      if (q.claimed) continue;
      if (q.complete) {
        pick = q;
        break;
      }
      pick ??= q;
    }
    if (pick == null) return null;
    final q = pick;
    return _TickerTask(
        questIcon(q.stat, size: _icon),
        q.label,
        math.min(q.done, q.target),
        q.target,
        q.gold,
        q.complete ? () => store.claimDaily(d.day, q.idx) : null);
  }

  @override
  Widget build(BuildContext context) {
    final store = FarmStore.instance;
    final wallet = WalletStore.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([store.state, wallet.inventory]),
      builder: (context, _) {
        final s = store.state.value;
        if (!s.loaded) return const SizedBox.shrink();
        final placed = placedKinds(wallet.inventory.value);
        final t = _task(s, placed);
        if (t == null) return const SizedBox.shrink();
        final claim = t.claim;
        // Şeritte görünmeyen, alınmayı bekleyen öteki ödüller.
        final other = s.claimable(placed) - (claim != null ? 1 : 0);
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Pressable(
            onTap: () => unawaited(showQuestBook(context)),
            semanticLabel: 'Görev defteri. ${t.text}, ${t.done}/${t.target}',
            child: Container(
              constraints: const BoxConstraints(minHeight: 28),
              padding: const EdgeInsets.fromLTRB(5, 2, 4, 2),
              decoration: BoxDecoration(
                  color: claim != null ? const Color(0xFFFFEDB8) : _paper,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _border, width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 3,
                        offset: Offset(0, 1)),
                  ]),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                t.icon,
                const SizedBox(width: 5),
                Flexible(
                    child: Text(t.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _type(12.5))),
                const SizedBox(width: 5),
                if (claim != null)
                  _ClaimButton(
                      gold: t.gold,
                      compact: true,
                      onTap: () {
                        if (store.busy.value != null) return;
                        unawaited(_claim(context, claim()));
                      })
                else
                  Text('${t.done}/${t.target}',
                      style: _type(12.5, bold: true, color: _leaf)),
                if (other > 0) ...[const SizedBox(width: 4), _Dot(other)],
              ]),
            ),
          ),
        );
      },
    );
  }
}
