import 'dart:async';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/social_bridge.dart';
import '../farm/farm_rules.dart';
import '../farm/farm_state.dart';
import '../shop/shop_contract.dart';
import '../shop/wallet_store.dart';
import 'garden_shop_kinds.dart';

String _products(Set<String> ids, bool opening) {
  final crops = ids.every((id) => kFarmRecipeById[id]?.isCrop == true);
  if (opening && crops) return 'Tarlada hasat bekleyen ekin var';
  final names = ids.map((id) => kFarmGoodById[id]?.label ?? 'Ürün');
  if (ids.length > 1) {
    final title = crops ? 'Ekinler' : 'Ürünler';
    if (ids.length > 3) return '$title hazır! (${ids.length} çeşit)';
    return '$title hazır: ${names.map((s) => s.toLowerCase()).join(', ')}';
  }
  final name = names.first;
  if (!crops || ids.first == 'pumpkin') return '$name hazır!';
  final vowel = RegExp('[aeıioöuü]').allMatches(name.toLowerCase()).last[0]!;
  final suffix = 'aıou'.contains(vowel) ? 'lar' : 'ler';
  return '$name$suffix oldu!${ids.first == 'corn' ? ' 🌽' : ''}';
}

class GardenAlertHistory {
  final _seen = <(String, int)>{};
  final _levels = <int, int>{};
  bool _opening = true;
  int? _trip;

  String? check(FarmState farm, List<InventoryItem> items, int now,
      {required bool inGarden, required bool enabled}) {
    final ids = <String>{
      for (final j in farm.jobs.values)
        if (j.readyAtTime(now) && _seen.add((j.uid, j.readyAt))) j.recipe,
      // Atölyede ara işler susar; kuyruğun sonuncusu bitince tek haber.
      for (final q in farm.queues.values)
        if (q.isNotEmpty &&
            q.last.readyAtTime(now) &&
            _seen.add((q.last.uid, q.last.readyAt)))
          for (final b in q) b.recipe,
    };
    final opening = _opening;
    if (farm.loaded) _opening = false;
    // Tüccar: uğrayış başına bir haber. Açılışta çoktan gelmişse sus.
    final m = farm.merchant;
    var merchant = false;
    if (m != null && m.hereAt(now) && _trip != m.trip) {
      _trip = m.trip;
      merchant = !opening || now - m.at < 60000;
    }
    // Sunucu seviye alanına inşaat başlarken hedefi yazar.
    // Bahçedeki kutlamayı GardenScreen._upgradeTick zaten gösterir.
    final upgrades = <String>[];
    for (final item in items) {
      final level = item.shownLevel(now);
      final old = _levels[item.id];
      if (old != null && level <= old) continue;
      _levels[item.id] = level;
      if (old != null && !inGarden) {
        final name = gardenKind(item.kind)?.label ?? 'Yapı';
        upgrades.add('$name $level. seviyeye yükseldi!');
      }
    }
    if (!enabled && !inGarden) return null;
    final news = ids.isNotEmpty && upgrades.isNotEmpty
        ? 'Ürünler hazır, inşaat bitti!'
        : ids.isNotEmpty
            ? _products(ids, opening)
            : upgrades.length > 1
                ? '${upgrades.length} yükseltme tamamlandı!'
                : upgrades.firstOrNull;
    if (!merchant) return news;
    if (news == null) return 'Tüccar geldi!';
    final end = RegExp(r'[!)🌽]$', unicode: true).hasMatch(news) ? '' : '.';
    return '$news$end Tüccar da geldi!';
  }
}

class GardenAlerts {
  GardenAlerts._();
  static final instance = GardenAlerts._();
  final enabled = ValueNotifier(true);
  final _history = GardenAlertHistory();
  final _farm = FarmStore.instance;
  final _wallet = WalletStore.instance;
  final _garden = <ValueChanged<String>, bool Function()>{};
  ValueChanged<String>? _banner;
  Timer? _poll, _deadline, _batch;
  VoidCallback? _stopVisibility;
  static final _buildings = kFarmRecipes.map((r) => r.building).toSet();

  bool get inGarden => _toast != null;

  void listen(ValueChanged<String> say, bool Function() current) {
    _garden[say] = current;
  }

  void remove(ValueChanged<String> say) => _garden.remove(say);

  Future<void> start(ValueChanged<String> banner) async {
    if (_banner != null) return;
    _banner = banner;
    final prefs = await SharedPreferences.getInstance();
    if (_banner != banner) return;
    enabled.value = prefs.getBool('garden.push') ?? true;
    _farm.state.addListener(_schedule);
    _wallet.inventory.addListener(_inventory);
    _stopVisibility = socialListenVisibility((visible) {
      if (visible) {
        _inventory();
      } else {
        _cancelTimers();
      }
    });
    _inventory();
    if (socialPageVisible()) unawaited(_wallet.refresh());
  }

  void stop() {
    if (_banner == null) return;
    _banner = null;
    _stopVisibility?.call();
    _farm.state.removeListener(_schedule);
    _wallet.inventory.removeListener(_inventory);
    _cancelTimers();
  }

  void _cancelTimers() {
    _poll?.cancel();
    _poll = null;
    _deadline?.cancel();
    _batch?.cancel();
    _batch = null;
  }

  Future<bool> setEnabled(bool on) async {
    enabled.value = on;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('garden.push', on);
    final result = await walletCall('gardenPush', {'on': on});
    return result['garden_push'] == on;
  }

  ValueChanged<String>? get _toast {
    for (final entry in _garden.entries) {
      if (entry.value()) return entry.key;
    }
    return null;
  }

  void _inventory() {
    if (!socialPageVisible()) return;
    if (_wallet.inventory.value
        .any((i) => i.placed && _buildings.contains(i.kind))) {
      if (_poll == null) {
        _poll = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
        _refresh();
      }
    } else {
      _poll?.cancel();
      _poll = null;
    }
    _schedule();
  }

  void _refresh() {
    if (_poll != null && socialPageVisible() && _toast == null) {
      unawaited(_farm.refresh());
    }
  }

  void _schedule() {
    if (!socialPageVisible()) return;
    // Aynı anda gelen envanter ve çiftlik değişikliklerini birleştir.
    _batch ??= Timer(const Duration(milliseconds: 180), _check);
  }

  void _check() {
    _batch = null;
    _deadline?.cancel();
    if (!socialPageVisible()) return;
    final farm = _farm.state.value;
    final items = _wallet.inventory.value;
    final now = _farm.now();
    final toast = _toast;
    final message = _history.check(farm, items, now,
        inGarden: toast != null, enabled: enabled.value);
    if (message != null) (toast ?? _banner)?.call(message);
    int? next;
    for (final time in [
      for (final j in farm.jobs.values) j.readyAt,
      for (final q in farm.queues.values)
        if (q.isNotEmpty) q.last.readyAt,
      for (final i in items)
        if (i.upgradeUntil != null) i.upgradeUntil!,
    ]) {
      if (time > now && (next == null || time < next)) next = time;
    }
    if (next != null) {
      _deadline = Timer(Duration(milliseconds: next - now), _schedule);
    }
  }
}

// Web dışındaki uygulamada yalnız uygulama içi mesajları göster.
typedef GardenAlertBanner = GardenAlertHost;

class GardenAlertHost extends StatefulWidget {
  const GardenAlertHost(
      {super.key,
      required this.child,
      required this.open,
      required this.unlocked});
  final Widget child;
  final VoidCallback open;
  final ValueListenable<bool> unlocked;
  @override
  State<GardenAlertHost> createState() => _GardenAlertHostState();
}

class _GardenAlertHostState extends State<GardenAlertHost> {
  final alerts = GardenAlerts.instance;
  Timer? _hide;
  String? message;
  @override
  void initState() {
    super.initState();
    widget.unlocked.addListener(_gate);
    alerts.enabled.addListener(_preference);
    _gate();
  }

  void _gate() {
    if (widget.unlocked.value) {
      unawaited(alerts.start(_show));
    } else {
      alerts.stop();
      _dismiss();
    }
  }

  void _preference() {
    if (!alerts.enabled.value) _dismiss();
  }

  void _show(String text) {
    _hide?.cancel();
    setState(() => message = text);
    _hide = Timer(const Duration(seconds: 3), _dismiss);
  }

  void _dismiss() {
    _hide?.cancel();
    if (message != null) setState(() => message = null);
  }

  @override
  void dispose() {
    widget.unlocked.removeListener(_gate);
    alerts.enabled.removeListener(_preference);
    alerts.stop();
    _hide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        widget.child,
        Positioned(
            top: 0,
            left: 12,
            right: 12,
            child: SafeArea(
                bottom: false,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, a) => SlideTransition(
                        position: Tween(
                                begin: const Offset(0, -1.7), end: Offset.zero)
                            .animate(a),
                        child: child),
                    child: message == null
                        ? null
                        : GestureDetector(
                            key: ValueKey(message),
                            onVerticalDragUpdate: (d) {
                              if (d.delta.dy < 0) _dismiss();
                            },
                            onTap: () {
                              if (message == null) return;
                              _dismiss();
                              widget.open();
                            },
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 360),
                              margin: const EdgeInsets.only(top: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 9),
                              decoration: BoxDecoration(
                                  color: const Color(0xffffedc3),
                                  border: Border.all(
                                      color: const Color(0xff603419), width: 2),
                                  borderRadius: BorderRadius.circular(9)),
                              child: Text(message!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      inherit: false,
                                      fontFamily: 'PixelifySans',
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Color(0xff492714))),
                            ),
                          ),
                  ),
                )))
      ]);
}
