// Ziyaretçi kartı ve balon sayfası.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/services/social_bridge.dart';
import '../films/film_store.dart';
import '../garden/garden_farm_life_art.dart' show visitorPortrait;
import 'farm_icon.dart';
import 'farm_recipe_chain.dart';
import 'farm_rules.dart';
import 'farm_sheet_kit.dart';
import 'farm_state.dart';

// ── Ziyaretçi ──

/// Ziyaretçinin kartı: istediği ürün, eldeki, ödediği; "Ver" / "Gelecek sefere".
Future<void> showVisitorCard(BuildContext context, int slot) {
  final store = FarmStore.instance;
  final first =
      store.state.value.visitors.where((v) => v.slot == slot).firstOrNull;
  if (first == null) return Future.value();
  unawaited(store.refresh());
  return showDialog<void>(
      context: context,
      barrierColor: const Color(0x66000000),
      builder: (ctx) => Dialog(
          backgroundColor: kFarmCream,
          insetPadding: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xffb07a4c), width: 3)),
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: farmTheme(ctx, _VisitorCard(first))))));
}

class _VisitorCard extends StatefulWidget {
  const _VisitorCard(this.visitor);
  final FarmVisitor visitor;
  @override
  State<_VisitorCard> createState() => _VisitorCardState();
}

class _VisitorCardState extends State<_VisitorCard> {
  final store = FarmStore.instance;

  void _close() {
    if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
  }

  Future<void> _serve(FarmVisitor v) async {
    final r = await store.serveVisitor(v);
    if (!mounted) return;
    if (r.error case final error?) return farmToast(context, error);
    farmCelebrate(context, 'Teşekkürler!\n${farmGainText(r.paid, r.charm)}');
    _close();
  }

  Future<void> _skip(FarmVisitor v) async {
    final r = await store.skipVisitor(v);
    if (!mounted) return;
    farmToast(context, r.error ?? 'Gelecek sefere!');
    if (r.error == null) _close();
  }

  @override
  Widget build(BuildContext context) =>
      FarmTick(builder: (_, now) => _card(now));

  Widget _card(int now) {
    final s = store.state.value;
    final busy = store.busy.value != null;
    // Eşi uğurladıysa ya da süresi dolduysa yuvada artık başkası var.
    final v = s.visitors
        .where((v) =>
            v.slot == widget.visitor.slot &&
            v.at == widget.visitor.at &&
            v.hereAt(now))
        .firstOrNull;
    final kind = widget.visitor.kind;
    final head = Row(children: [
      Container(
          decoration: BoxDecoration(
              color: kFarmTrack,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: kFarmLine, width: 2)),
          child: visitorPortrait(widget.visitor.who, size: 60)),
      const SizedBox(width: 10),
      Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(kind?.name ?? 'Misafir',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Text(v == null ? 'Az önce ayrıldı.' : kind?.hello ?? 'Merhaba!',
            style: const TextStyle(fontSize: 14, color: kFarmSoft)),
      ])),
    ]);
    if (v == null) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        head,
        const SizedBox(height: 10),
        FilledButton(onPressed: _close, child: const Text('Tamam')),
      ]);
    }
    final enough = s.have(v.good) >= v.qty;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      head,
      farmCard(
          Row(children: [
            FarmIcon(v.good, size: 40),
            const SizedBox(width: 8),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('${v.qty} ${kFarmGoodById[v.good]?.label ?? v.good}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('Ambarda ${s.have(v.good)}',
                      style: TextStyle(
                          fontSize: 13, color: enough ? kFarmLeaf : kFarmRed)),
                ])),
            const SizedBox(width: 6),
            // Dar ekranda büyük yazıda ürün adına yer kalsın.
            ConstrainedBox(
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width < 360 ? 74 : 96),
                child: farmReward(farmPayable(s, v.gold), v.charm)),
          ]),
          margin: const EdgeInsets.only(top: 10)),
      if (!enough)
        Padding(
            padding: const EdgeInsets.only(top: 4),
            child: TextButton(
                onPressed: () =>
                    unawaited(showRecipeChain(context, v.good, v.qty)),
                child: const Text('Nasıl yapılır?'))),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
            child: OutlinedButton(
                onPressed: busy ? null : () => _skip(v),
                child: const FittedBox(
                    fit: BoxFit.scaleDown, child: Text('Gelecek sefere')))),
        const SizedBox(width: 8),
        Expanded(
            child: FilledButton(
                onPressed: busy || !enough ? null : () => _serve(v),
                child: const Text('Ver'))),
      ]),
      const SizedBox(height: 6),
      Text('${farmTime(v.until - now)} daha bekler',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: kFarmSoft)),
    ]);
  }
}

// ── Oyuncular ──

/// Oyuncu durumunu okuyan işlev (testlerde sahtesi verilebilir).
@visibleForTesting
Future<Map<String, dynamic>> Function() farmPlayersLoader =
    () => socialCall('state');

/// (ben, oyuncu adları); [loadFarmPlayers] doldurur.
final farmPlayers = ValueNotifier<(int?, Map<int, String>)>((null, const {}));

/// Oyuncu adlarını oturumda bir kez alır; bu arada varsa film
/// arşivindekiler kullanılır.
Future<void> loadFarmPlayers() async {
  if (farmPlayers.value.$2.isNotEmpty) return;
  try {
    final r = await farmPlayersLoader();
    final names = {
      for (final p in (r['players'] as List? ?? const []).whereType<Map>())
        if (p['id'] is int && p['name'] is String)
          p['id'] as int: p['name'] as String
    };
    if (names.isNotEmpty) {
      farmPlayers.value = (r['me'] is int ? r['me'] as int : null, names);
    }
  } catch (_) {}
}

/// "Sen" ya da partnerin adı.
String farmPlayerName(int player) {
  final (me, names) = farmPlayers.value;
  return player == me
      ? 'Sen'
      : names[player] ?? FilmStore.instance.players[player] ?? 'Oyuncu $player';
}

/// Panodaki not mürekkepleriyle aynı renkler.
Color _colorOf(int player) =>
    player == 2 ? const Color(0xFFB8285A) : const Color(0xFF22355E);

// ── Balon ──

/// Balonun sandıkları, kalan süre, ikramiye.
Future<void> showBalloonSheet(BuildContext context) {
  unawaited(loadFarmPlayers());
  return farmSheet(context, 'balloon', 'Balon', (_) => const _Balloon());
}

class _Balloon extends StatefulWidget {
  const _Balloon();
  @override
  State<_Balloon> createState() => _BalloonState();
}

class _BalloonState extends State<_Balloon> {
  final store = FarmStore.instance;

  Future<void> _fill(int trip, BalloonCrate c) async {
    final r = await store.fillCrate(trip, c.idx);
    if (!mounted) return;
    if (r.error case final error?) return farmToast(context, error);
    final bonus = r.raw['bonus'];
    if (bonus is Map) {
      final charm = (bonus['charm'] as num?)?.toInt() ?? 0;
      farmCelebrate(
          context,
          'Bütün sandıklar doldu!\nİkramiye: '
          '${farmGainText(r.bonusGold, charm)}',
          big: true);
    } else {
      farmToast(context,
          'Sandık doldu, ${farmGainText(r.result.paid, r.result.charm)}');
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
      valueListenable: farmPlayers,
      builder: (_, __, ___) => FarmTick(
          stale: (s, now) {
            final b = s.balloon;
            return b != null && (b.here ? now >= b.until : now >= b.at);
          },
          builder: (_, now) => _body(store.state.value, now)));

  Widget _body(FarmState s, int now) {
    final b = s.balloon;
    if (b == null || !b.hereAt(now)) {
      return Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Column(children: [
            const FarmUiIcon('balloon', size: 64),
            const SizedBox(height: 8),
            Text(
                !s.loaded
                    ? 'Balona bakılıyor…'
                    : b == null
                        ? 'Balon, bahçe Sv $kBalloonLevel olunca uğramaya başlar.'
                        : b.at > now
                            ? 'Balon ${farmTime(b.at - now)} sonra iner'
                            : b.here
                                ? 'Balon havalandı, yenisi yolda'
                                : 'Balon inmek üzere…',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            if (b != null)
              const Text('Sandıkları birlikte doldurursunuz.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: kFarmSoft)),
          ]));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child: Text('${b.filled}/${b.crates.length} sandık dolu',
                style: const TextStyle(fontWeight: FontWeight.bold))),
        const FarmUiIcon('clock', size: 16),
        const SizedBox(width: 4),
        Text(farmTime(b.until - now),
            style: const TextStyle(fontSize: 13, color: kFarmSoft)),
      ]),
      const SizedBox(height: 4),
      farmBar(b.filled / math.max(1, b.crates.length), height: 10),
      const SizedBox(height: 6),
      Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Hepsi dolunca:',
                style: TextStyle(fontSize: 13, color: kFarmSoft)),
            farmReward(b.bonusGold, b.bonusCharm),
          ]),
      LayoutBuilder(
          builder: (_, box) => farmGrid(box.maxWidth >= 300 ? 3 : 2,
              [for (final c in b.crates) _crate(b, c, s)])),
    ]);
  }

  Widget _crate(FarmBalloon b, BalloonCrate c, FarmState s) {
    final by = c.by;
    final enough = s.have(c.good) >= c.qty;
    final busy = store.busy.value != null;
    return farmCard(
        Column(children: [
          Opacity(
              opacity: by == null ? 1 : .6, child: FarmIcon(c.good, size: 36)),
          const SizedBox(height: 2),
          if (by != null) ...[
            const Text('Dolu ✓',
                style:
                    TextStyle(color: kFarmLeaf, fontWeight: FontWeight.bold)),
            const Spacer(),
            const SizedBox(height: 4),
            Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                    color: _colorOf(by),
                    borderRadius: BorderRadius.circular(7)),
                child: Text(farmPlayerName(by),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 13,
                        color: Colors.white,
                        fontWeight: FontWeight.bold))),
          ] else ...[
            Text('${s.have(c.good)}/${c.qty}',
                style: TextStyle(
                    color: enough ? kFarmLeaf : kFarmRed,
                    fontWeight: FontWeight.bold)),
            farmReward(farmPayable(s, c.gold), c.charm, icon: 15),
            const Spacer(),
            const SizedBox(height: 4),
            SizedBox(
                width: double.infinity,
                child: FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 4)),
                    onPressed: busy || !enough ? null : () => _fill(b.trip, c),
                    child: const Text('Koy'))),
          ]
        ]),
        selected: by != null || enough,
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
        tap: by == null && !enough
            ? () => unawaited(showRecipeChain(context, c.good, c.qty))
            : null);
  }
}
