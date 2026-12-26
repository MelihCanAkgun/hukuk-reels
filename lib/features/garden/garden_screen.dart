import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show mapEquals, setEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/scheduler.dart';

import '../../core/services/sfx_service.dart';
import '../../core/services/social_bridge.dart' show socialPageVisible;
import '../../core/utils/pixel_canvas.dart';
import '../../core/widgets/pressable.dart';
import '../farm/carpenter_sheet.dart';
import '../farm/farm_building_sheet.dart';
import '../farm/farm_store_sheet.dart';
import '../farm/farm_orders_sheet.dart';
import '../farm/farm_icon.dart';
import '../farm/farm_crops_art.dart';
import '../farm/farm_merchant_sheet.dart';
import '../farm/farm_rules.dart';
import '../look2/garden/decor.dart' show paintDecor2;
import '../look2/garden/works.dart' show paintWorks2;
import '../look2/look.dart';
import '../farm/farm_settings.dart';
import '../farm/farm_settings_sheet.dart';
import '../farm/farm_state.dart';
import '../farm/farm_visitor_sheet.dart';
import '../farm/quest_book.dart';
import '../guide/guide_overlay.dart';
import '../guide/kind_info.dart';
import 'garden_farm.dart';
import 'garden_frame.dart';
import '../shop/bag_sheet.dart';
import '../shop/earn.dart';
import '../shop/gold_amount.dart';
import '../shop/gold_pill.dart';
import '../shop/shop_catalog.dart';
import 'garden_decor_badges.dart';
import 'garden_level_chip.dart';
import 'garden_lands.dart';
import 'garden_land_store.dart';
import 'garden_land_sheet.dart';
import 'garden_level_sheet.dart';
import 'garden_progress_api.dart';
import 'garden_upgrade_groups.dart';
import 'garden_upgrade_preview.dart';
import 'garden_upgrades_panel.dart';
import '../shop/shop_contract.dart';
import '../shop/shop_screen.dart';
import '../shop/collectors.dart';
import '../shop/upgrades.dart';
import '../shop/wallet_store.dart';
import 'garden_anim_art.dart';
import 'garden_audio.dart';
import 'garden_cat.dart';
import 'garden_cut_fx.dart';
import 'garden_facing.dart';
import 'garden_look.dart';
import 'garden_decor_obstacles.dart' show paintScaffold, paintCollectBubble;
import 'garden_edit.dart';
import 'garden_hud_layout.dart';
import 'garden_placement_pad.dart';
import 'garden_rise.dart';
import 'garden_select_bar.dart';
import 'garden_side_decor.dart' show lampSideGlass;
import 'garden_soil.dart';
import 'garden_farm_life.dart';
import 'garden_farm_tools.dart';
import 'garden_gifts.dart';
import 'garden_alerts.dart';
import 'garden_growth.dart';
import 'garden_items.dart';
import 'garden_builders.dart';
import 'garden_builders_art.dart';
import 'garden_critters.dart';
import 'garden_critters_land.dart';
import 'garden_critters_pond.dart';
import 'garden_critters_water.dart';
import 'garden_critters_young.dart';
import 'garden_level_up.dart';
import 'garden_life.dart';
import 'garden_look_art_ranch.dart' show kRestingVariant, paintFruitOverlay;
import 'garden_weather.dart';
import 'garden_look_art_wood.dart'
    show kWoodFrames, paintWoodFrame, woodFrameAt;
import 'garden_wood.dart';
import 'garden_shop_kinds.dart';
import 'garden_sync.dart';
import 'garden_work_anim.dart';
import 'garden_world.dart';

Route<void> _fade(Widget page) => PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
    );

Future<void> openGarden(BuildContext context) =>
    Navigator.of(context).push(_fade(const GardenDoor()));

/// Görünüm değişince bahçe baştan kurulur; resimler yeniden çizilir.
class GardenDoor extends StatelessWidget {
  const GardenDoor({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
      valueListenable: newLook,
      builder: (_, fresh, __) => GardenScreen(key: ValueKey(fresh)));
}

const _ink = Color(0xFF3A1F12);

/// Dokunulabilir bir nesne: dünya dikdörtgeni, derinliği (ayak hizası; üst
/// üste binenlerde önde olan kazanır) ve dokunulan noktayla tepkisi.
class _Spot {
  const _Spot(this.rect, this.depth, this.onTap);
  final Rect rect;
  final double depth;
  final void Function(Offset p) onTap;
}

/// Aşk Bahçesi: hediyelerin bitki olarak açtığı, gerçek saate ve mevsime
/// göre değişen veri odaklı piksel köy. Dünya kaydırılır ve iki parmakla
/// yakınlaştırılır; eşyalar dokununca ses ve hareketle tepki verir, basılı
/// tutup sürükleyerek yeniden yerleştirilebilir.
class GardenScreen extends StatefulWidget {
  const GardenScreen({
    super.key,
    this.clock = DateTime.now,
    this.gifts,
    this.random,
    this.sync,
    this.farm,
  });

  final DateTime Function() clock;
  final List<GardenGift>? gifts;
  final Random? random;
  final GardenSyncApi? sync;

  /// Çiftlik deposu (testlerde sahtesi verilebilir).
  final FarmStore? farm;

  @override
  State<GardenScreen> createState() => _GardenScreenState();
}

class _GardenScreenState extends State<GardenScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _repaint = ValueNotifier<int>(0);
  final _cam = ValueNotifier<int>(0);
  late final GardenSyncApi _sync = widget.sync ?? GardenSync.instance;
  late final List<GardenGift> _gifts = widget.gifts ?? visibleGardenGifts();
  late final Random _rng = widget.random ?? Random();
  late GardenTime _time = _timeNow();

  /// Bahçe saati: gerçek saat, mevsim bahçe ayarından.
  GardenTime _timeNow() =>
      (_farm.state.value.loaded ? _farm.state.value.settings : _lastSettings)
          .timeAt(widget.clock());

  /// Son bilinen ayar: açılışta durum gelene dek yanlış mevsim görünmesin.
  static var _lastSettings = const FarmSettings();

  /// Saat ya da ayar değişti: sahne yeni mevsimle yeniden pişer.
  void _applyTime() {
    final now = _timeNow();
    if (now == _time) return;
    final turned = now.season != _time.season;
    _time = now;
    _weatherCheck = 0;
    _load();
    if (turned && _art != null && _elapsed > 3) {
      _sfx('season_chime', _audio.view.center.dx, _audio.view.center.dy);
    }
  }

  late final _fx = _GardenFx(_rng);
  late final _audio = GardenAudio(_rng);
  late final _critters = GardenCritters(
    _rng,
    (name, x, y, gain) => _audio.play(name,
        x: x, y: y, gain: gain, rate: _audio.vary(), duck: false),
    onHearts: (x, y) => _fx.hearts(x, y, 2),
    onRipple: (x, y) => _fx.ripple(x, y),
  );
  late final _builders = GardenBuilders(_rng)
    ..onHammer = (b, x, y) {
      _audio.play('hammer_tap',
          x: x, y: y, gain: .85, rate: _audio.vary(.08), duck: false);
      _hammerSparks.add([x, y, 0]);
    };

  /// Çekiç kıvılcımları: x, y, yaş (sn).
  final List<List<double>> _hammerSparks = [];

  /// Süren inşaatlar, ustalara iş olarak (en çok [kUpgradeBuilders]).
  List<BuilderJob> _builderJobs() {
    if (_building.isEmpty) return const [];
    // Süresi dolan iş de _upgradeTick kutlayana dek listede kalır; yoksa
    // usta sevinmeden eve yürürdü.
    return [
      for (final e in _building.entries)
        if (_layout.itemByUid(e.key) case final it?)
          (
            uid: e.key,
            x: it.x,
            y: _layout.worldY(it.y),
            width: it.spec.fw,
            player:
                _invByUid[e.key]?.upgradeBy ?? _invByUid[e.key]?.boughtBy ?? 1,
          ),
    ];
  }

  late final _life = GardenLife(
    _rng,
    (name, x, y, gain) => _audio.play(
      name,
      x: x,
      y: y,
      gain: gain,
      rate: _audio.vary(),
      duck: false,
    ),
  );
  final _lands = LandStore.instance.owned;
  late GardenLayout _layout =
      GardenLayout(_gifts.length, moves: _syncMoves, owned: _lands.value);
  GardenLand? _land(GardenItem? it) {
    if (it == null) return null;
    final land = landAt(it.x, it.y);
    return _layout.owned.contains(land?.id) ? land : null;
  }

  void _landBought(GardenLand land) {
    if (!mounted) return;
    final p = _layout.signRect(land).center;
    _fx.burst(p.dx, p.dy, 18, const [Color(0xffffd86a), Colors.white],
        spread: 18, up: 12);
    _sfx('gift_sparkle', p.dx, p.dy);
    _say('${land.label} artık sizin!');
    unawaited(showGuide(context, 'lands_bought'));
  }

  /// Taşımalar + market eşyalarının türü (yerel taşıma kaydı türü taşımaz;
  /// türü eşitlemenin parça listesinden tamamlanır).
  Map<String, GardenMove> get _syncMoves {
    final sync = _sync;
    final moves = sync.moves;
    if (sync is! GardenSync) return moves;
    final pieces = sync.shopPieces;
    final obstacles = sync.obstacles;
    final adopted = sync.adopted;
    if (pieces.isEmpty && obstacles.isEmpty && adopted.isEmpty) return moves;
    return {
      // Engeller köyde yoktur; taşıma gibi eklenip taşınamaz eşya olur.
      for (final o in obstacles)
        o.uid: GardenMove(o.uid, o.x, o.y, 0, kind: o.kind, variant: o.variant),
      for (final e in moves.entries)
        e.key: switch (pieces[e.key]) {
          final pc? when e.value.kind == null => GardenMove(
              e.value.uid, e.value.x, e.value.y, e.value.at,
              kind: pc.kind, variant: pc.variant, dir: e.value.dir),
          _ => e.value,
        },
      // Sahiplenilen köy eşyası köyden kalkar.
      for (final u in adopted) u: GardenMove(u, 0, 0, 0, kind: kGoneKind),
    };
  }

  /// Büyümekte olan bitkiler: uid -> (aşama, solgun mu, susuzluk).
  final Map<String, (int, bool, Thirst)> _growing = {};
  Map<String, PlantState> _plantStates = const {};
  int get _nowMs => widget.clock().millisecondsSinceEpoch;

  void _refreshPlants({bool ensure = true}) {
    final sync = _sync;
    _plantStates = sync is GardenSync ? sync.plants : const {};
    final now = _nowMs;
    _growing.clear();
    for (final p in _plantStates.values) {
      if (p.grown(now)) continue;
      final th = p.thirst(now);
      _growing[p.uid] = (p.stage(now), th == Thirst.wilted, th);
    }
    if (ensure) _ensureSprites();
  }

  /// Yeni eşya/aşama sprite'larını arka planda pişirir.
  void _ensureSprites() {
    final art = _art;
    if (art == null) return;
    art.ensureSprites([
      for (final it in _layout.items)
        if (_growing.containsKey(it.uid))
          (
            it.kind,
            it.variant,
            _growing[it.uid]?.$1,
            _growing[it.uid]?.$2 ?? false
          ),
    ]).then((added) {
      if (added && mounted && _art == art) _repaint.value++;
    });
    _ensureExtras();
  }

  Future<void> _waterPlant(GardenItem it) async {
    final sync = _sync;
    final p = _plantStates[it.uid];
    final wx = it.x.toDouble(), wy = _layout.worldY(it.y).toDouble();
    if (sync is! GardenSync || p == null) return;
    final now = _nowMs;
    if (!p.canWater(now)) {
      _fx.wob(it.uid);
      final left = kWaterCooldownMs - (now - p.lastWater);
      final h = (left / 3600000).ceil();
      _say(p.grown(now)
          ? 'Bu bitki büyüdü.'
          : 'Toprağı hâlâ nemli. $h saat sonra yine sulayabilirsin.');
      return;
    }
    _sfx('water_plop', wx, wy - 4);
    _fx.burst(wx, wy - 14, 9,
        const [Color(0xFF8FD0F6), Color(0xFFFFFFFF), Color(0xFF3F96DE)],
        spread: 7, up: -6);
    final ok = await sync.water(it.uid);
    if (!mounted) return;
    if (ok) {
      _fx.wob(it.uid);
      _fx.hearts(wx, wy - 10, 1);
      _refreshPlants();
      final next = _plantStates[it.uid];
      final left = next?.msToNextStage(_nowMs) ?? 0;
      _say(next != null && next.grown(_nowMs)
          ? 'Tamamen büyüdü!'
          : 'Sulandı! Sonraki boya ${(left / 3600000).ceil()} saat büyüme kaldı.');
      setState(() {});
    } else {
      _say('Sulanamadı. İnternet bağlantını kontrol et.');
    }
  }

  void _say(String text) {
    if (!mounted) return;
    setState(() {
      _toastText = text;
      _toastId++;
    });
    _toastTimer?.cancel();
    // Okuma süresi kadar: kısa cümle 1,4 sn, uzunu en çok 3 sn.
    final ms = (900 + text.length * 30).clamp(1400, 3000);
    _toastTimer = Timer(Duration(milliseconds: ms), () {
      if (mounted) setState(() => _toastText = null);
    });
  }

  Widget _toast(GardenHudLayout hud) => Positioned(
        left: 0,
        right: 0,
        top: hud.toastTop,
        child: IgnorePointer(
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              child: _toastText == null
                  ? const SizedBox.shrink()
                  : Container(
                      key: ValueKey(_toastId),
                      constraints: const BoxConstraints(maxWidth: 340),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xE63A1F12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: GoldText(
                        _toastText!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontFamily: 'Alagard',
                            fontSize: 14,
                            height: 1.2,
                            color: Color(0xFFFFE9C2)),
                      ),
                    ),
            ),
          ),
        ),
      );

  GardenPlacement? _placement;
  late InventoryItem _placementStock;

  bool get _canConfirm => _edit.ghostValid && !_coversPlaque(_placement!.item);

  GardenMagnet get _magnet => GardenMagnet.forZoom(_u);

  /// Hayaleti parmağa götürür; yeni bir hizaya yapışınca hafifçe tıkırdar.
  void _dragTo(Offset screen) {
    final x = _edit.ghostX, y = _edit.ghostY, valid = _edit.ghostValid;
    _edit.updateDrag(_screenToVillage(screen), _layout.village, _layout.items,
        winter: _time.winter, magnet: _magnet);
    _afterGhost(x, y, valid);
  }

  void _afterGhost(int x, int y, bool valid) {
    if (_edit.ghostX == x && _edit.ghostY == y) return;
    if (_edit.guides.isNotEmpty) {
      _sfx('place_snap', _edit.ghostX.toDouble(),
          _layout.worldY(_edit.ghostY).toDouble());
    }
    if (_placement != null) setState(() {});
    _repaint.value++;
  }

  /// Ok düğmesi: eşya bir adım kayar, ekrandan çıkarsa kamera izler.
  void _nudge(int dx, int dy) {
    if (_placement == null || _placement!.busy || !_edit.isDragging) return;
    final x = _edit.ghostX, y = _edit.ghostY, valid = _edit.ghostValid;
    if (!_edit.nudge(dx, dy, _layout.village, _layout.items,
        winter: _time.winter)) {
      _sfx('fence_tap', x.toDouble(), _layout.worldY(y).toDouble(), gain: .4);
      return;
    }
    _afterGhost(x, y, valid);
    if (_placeHold) {
      // Parmak eşyayı tutarken: sonraki hareket adımı geri almasın.
      _edit.regrab(_screenToVillage(_dragScreen));
      return;
    }
    final hud = GardenHudLayout.of(_view, MediaQuery.paddingOf(context));
    final low = max(hud.toastTop + 44, _view.height - hud.bottom - 104);
    _fling = Offset.zero;
    _trip = null;
    _glide = gardenRevealShift(
        _pieceRect(_edit.ghostItems.first).scaled(_u, _pan),
        Rect.fromLTRB(12, hud.toastTop, _view.width - 12, low));
    // Haritayı tutan parmak varsa yeni yerinden sürsün.
    _camGesture = false;
  }

  /// Elde duran parçanın dünyadaki resmi (seviye payı yalnız doluysa).
  Rect _pieceRect(GardenItem it) {
    if ((_placement?.level ?? 1) > 1) return _layout.itemRect(it);
    final k = it.spec;
    final r = Rect.fromLTWH((it.x - k.ax).toDouble(),
        (_layout.worldY(it.y) - k.ay).toDouble(), k.w + 0.0, k.h + 0.0);
    return it.kind == 'bed' && _layout.giftIndexOf(it.uid) != null
        ? Rect.fromLTRB(r.left - 2, r.top - 20, r.right + 2, r.bottom + 12)
        : r;
  }

  /// Parmak yerleştirilen eşyanın (ya da sıranın bir parçasının) üstünde mi?
  bool _onGhost(Offset screen) => _edit.ghostItems.any(
      (it) => gardenTouchBox(_pieceRect(it).scaled(_u, _pan)).contains(screen));

  /// Eşya parmağa bağlı: kamera kilitli. Yerleştirmede eşya kendi başına da
  /// durur; o sırada harita serbestçe kayar ve yakınlaşır.
  bool get _itemHeld => _edit.isDragging && (_placement == null || _placeHold);

  /// Yerleştirmede parmağın işi bitti ya da yarıda kaldı.
  void _releasePlace() {
    _pressPointer = null;
    _placeHold = _placeTap = false;
  }

  /// "Taşı": eşya (seçili sıradaysa bütün sıra) elde kalır; parmak eşyanın
  /// üstündeyse onu, dışındaysa haritayı sürükler. Oklar ince ayar yapar,
  /// onayla biter.
  void _startMove(GardenItem it) {
    if (_placement != null || _edit.isDragging || _upBusy) return;
    _chain = null;
    _armed = null;
    _upOpen = _levelOpen = false;
    if (!_beginDrag(it, Offset(it.x.toDouble(), _layout.worldY(it.y) + 0.0))) {
      return;
    }
    _suppressTap = false;
    _releasePlace();
    _placement = GardenPlacement.move(_edit, level: _shownLevel(it));
    setState(() {});
    unawaited(showGuide(context, 'placement'));
  }

  void _cancelPlacement() => setState(() {
        _releasePlace();
        _edit.cancelDrag();
        _placement = null;
      });

  void _lift(GardenItem it, Offset finger) {
    _glide = Offset.zero;
    _edit.startDrag(it, finger, _layout.village, _layout.items,
        winter: _time.winter);
  }

  /// Ekranın ortasından dışa doğru en yakın uygun ızgara noktasını ara.
  void _placeFromBag(InventoryItem inv) {
    if (!mounted ||
        _edit.isDragging ||
        _chainBusy ||
        gardenKind(inv.kind)?.movable != true) {
      return;
    }
    final center = _screenToVillage(_view.center(Offset.zero));
    final cx = snapToGardenGrid(center.dx), cy = snapToGardenGrid(center.dy);
    final probe = GardenItem('shop-probe', inv.kind, cx, cy,
        variant: inv.variant, dir: normFacing(inv.kind, inv.stashDir));
    final visible = Rect.fromPoints(_screenToWorld(const Offset(0, 48)),
        _screenToWorld(Offset(_view.width, _view.height - 66)));
    GardenItem? spot;
    var best = double.infinity;
    void check(int dx, int dy) {
      final d = dx * dx + dy * dy;
      if (d >= best) return;
      final it = probe.moved(cx + dx, cy + dy);
      final rect = _layout.itemRect(it);
      if (!visible.contains(rect.topLeft) ||
          !visible.contains(rect.bottomRight)) {
        return;
      }
      if (canPlaceGardenItem(it, it.x, it.y, _layout.village, _layout.items,
              owned: _layout.owned, winter: _time.winter) &&
          !_coversPlaque(it)) {
        spot = it;
        best = d.toDouble();
      }
    }

    final limit = max(visible.width, visible.height) / 2 + 2;
    for (var r = 0; r <= limit && r * r < best; r += kEditGridSnap) {
      for (var i = -r; i <= r; i += kEditGridSnap) {
        check(i, r);
        check(i, -r);
        if (i.abs() < r) {
          check(r, i);
          check(-r, i);
        }
      }
    }
    // Görünen alan doluysa kırmızı önizlemeyi kenara sürükleyerek gezilebilir.
    final it = spot ?? probe;
    _select(null);
    _chain = null;
    _fling = Offset.zero;
    _snapT = -1;
    _releasePlace();
    _lpTimer?.cancel();
    _upOpen = _levelOpen = false;
    _lift(it, center);
    _placementStock = inv;
    _placement = GardenPlacement(_edit, (g) {
      // Öteki oyuncu aynı kaydı bu arada koyduysa çantadaki eşi kullanılır.
      final stock = _placementInv();
      if (stock == null) return Future.value(false);
      _placementStock = stock;
      return WalletStore.instance.place(stock.id, g.x, g.y, dir: g.dir);
    }, level: inv.shownLevel(_nowMs));
    _ensureExtras();
    setState(() {});
    unawaited(showGuide(context, 'placement'));
  }

  /// Önizlenen eşyanın çantadaki kaydı: önce aynı kayıt, yoksa aynı tür ve
  /// çeşitten konmamış bir eşi (öteki oyuncu ilkini koymuş olabilir).
  InventoryItem? _placementInv() {
    final want = _placementStock;
    final stock = _chainStockOf(want.kind, want.variant).toList();
    return stock.where((i) => i.id == want.id).firstOrNull ??
        stock.where((i) => i.level == want.level).firstOrNull ??
        stock.firstOrNull;
  }

  /// Önizlenen eşya çantadan başka yolla çıktıysa önizlemeyi kapat.
  void _dropStalePlacement() {
    final p = _placement;
    if (p == null || p.moving || p.busy || _placementInv() != null) return;
    _edit.cancelDrag();
    _placement = null;
    _releasePlace();
    _say('Bu eşya artık çantada yok.');
  }

  Future<void> _confirmPlacement() async {
    final placement = _placement;
    if (placement == null || placement.busy || !_canConfirm || _placeHold) {
      return;
    }
    // Haritayı tutan parmak kalkınca eşyayı oraya çağırmasın.
    _releasePlace();
    if (placement.moving) {
      setState(() => _placement = null);
      _finishDrag();
      return;
    }
    final it = placement.item;
    final request = placement.confirm();
    setState(() {});
    final ok = await request;
    if (!mounted) return;
    setState(() {
      if (ok) _placement = null;
    });
    if (!ok) {
      _dropStalePlacement();
      if (_placement != null) _say('Yerleştirilemedi. Tekrar dene.');
      return;
    }
    _sfx('heart_pop', it.x, _layout.worldY(it.y), rate: 1.1);
    _fx.hearts(it.x.toDouble(), _layout.worldY(it.y) - 10.0, 3);
    _startChain(it.kind, it.variant, it.x, it.y, it.dir);
    if (_chain != null) {
      _tip('chain', 'Bir tane daha koymak için hayalete dokun.');
    } else if (it.kind == kCropPlot) {
      _tip('farmPlot2', 'Tarlaya dokun, tohumu üstünden sürükle.');
    } else if (kGrowthSpecs.containsKey(it.kind) &&
        (!_placementStock.free || _placementStock.sapling)) {
      _tip('water', 'Dikildi! Her gün sula.');
    }
  }

  Widget _placementBar(GardenPlacement p) {
    final it = p.item;
    return GardenSelectBar(
      title: it.spec.label,
      subtitle: p.busy
          ? 'Yerleştiriliyor'
          : _canConfirm
              ? 'Sürükle ya da yere dokun'
              : 'Buraya sığmıyor',
      onClose: () {
        if (!p.busy) _cancelPlacement();
      },
      onRotate: p.busy || p.moving || facingCycle(it.kind).length < 2
          ? null
          : () {
              setState(() {
                final next = it.turned(nextFacing(it.kind, it.dir));
                _lift(next, _screenToVillage(_dragScreen));
              });
            },
      actions: [
        GardenSelectAction(Icons.check, 'Yerleştir', _confirmPlacement,
            enabled: !p.busy && _canConfirm, accent: true),
      ],
    );
  }

  static const _chainKinds = {'picketFence', 'hedge'};
  ({String kind, int variant, int x, int y, int dir})? _chain;
  var _chainBusy = false;

  Iterable<InventoryItem> _chainStockOf(String kind, int variant) =>
      WalletStore.instance.inventory.value
          .where((i) => !i.placed && i.kind == kind && i.variant == variant);

  void _startChain(String kind, int variant, int x, int y, [int dir = 0]) {
    _chain = _chainStockOf(kind, variant).isNotEmpty
        ? (kind: kind, variant: variant, x: x, y: y, dir: dir)
        : null;
    if (_chain != null) _ensureExtras();
  }

  /// Şu an gösterilen saydam eşyalar (boşsa zincir yok ya da yer kalmadı).
  // Hayaletler her karede çizilir ama yalnız girdileri değişince hesaplanır
  // (yerleştirme denetimi bütün eşyaları tarar).
  List<GardenItem> _ghostCache = const [];
  Object? _ghostKey;
  int _ghostCount = 0;
  ui.Paragraph? _ghostLabel;

  List<GardenItem> _chainGhosts() {
    final key = (
      _chain,
      _layout,
      WalletStore.instance.inventory.value,
      _edit.isDragging,
      _time.winter,
    );
    if (key == _ghostKey) return _ghostCache;
    _ghostKey = key;
    return _ghostCache = _computeChainGhosts();
  }

  List<GardenItem> _computeChainGhosts() {
    final c = _chain;
    if (c == null || _edit.isDragging) return const [];
    final count = _chainStockOf(c.kind, c.variant).length;
    if (count == 0) return const [];
    if (_ghostCount != count) {
      _ghostCount = count;
      _ghostLabel?.dispose();
      _ghostLabel = _para('×$count', 12, const Color(0xFFFFF4DE));
    }
    final anchor = _layout.items
        .where((it) =>
            it.kind == c.kind &&
            it.variant == c.variant &&
            it.x == c.x &&
            it.y == c.y)
        .firstOrNull;
    if (anchor == null) return const [];
    return [
      for (final g in gardenChainCandidates(anchor, _layout.items))
        if (canPlaceGardenItem(g, g.x, g.y, _layout.village, _layout.items,
                owned: _layout.owned, winter: _time.winter) &&
            !_coversPlaque(g))
          g
    ];
  }

  /// Eşyanın resmi bir hediye tabelasının üstüne biniyor mu (tabela ayak
  /// izine girmediği için yerleştirme denetimi bunu görmez).
  bool _coversPlaque(GardenItem g) {
    final r = _layout.itemRect(g).deflate(1);
    for (var i = 0; i < _gifts.length; i++) {
      if (_layout.plaque(i).overlaps(r)) return true;
    }
    return false;
  }

  Rect _chainRect(GardenItem g) {
    if (!_chainKinds.contains(g.kind)) {
      // Üst üste binen uzun yapıların da dokunma alanı kendi hücresinde kalsın.
      final fp = g.footprint;
      return Rect.fromLTWH(
              fp.left.toDouble(),
              _layout.ground + fp.top.toDouble(),
              fp.width.toDouble(),
              fp.height.toDouble())
          .inflate(1);
    }
    if (g.dir.isEven) return _layout.itemRect(g);
    // Üst üste binen yan görsellerde çapanın dokunuşunu hayalet kapmasın.
    final r = _layout.itemRect(g);
    return Rect.fromLTWH(r.left - 4, _layout.worldY(g.y) - g.spec.fh + 1.0,
        r.width + 8, g.spec.fh.toDouble());
  }

  /// Hayalete dokunuldu mu: ayak izi her zaman; çit dışı türlerde resmin
  /// geri kalanı da, yeter ki orada gerçek bir eşya ya da engel olmasın
  /// (uzun ağacın tepesine dokunmak da koyar, öndeki eşyanın dokunuşu çalınmaz).
  bool _ghostHit(GardenItem g, Offset p) {
    if (_chainRect(g).contains(p)) return true;
    return !_chainKinds.contains(g.kind) &&
        _layout.itemRect(g).contains(p) &&
        _findMovableAt(p) == null &&
        _obstacleAt(p) == null;
  }

  /// Dokunuş zinciri bitirir mi: yalnız başka bir nesneye (başka tür eşya,
  /// kedi, engel, hediye tabelası) dokununca. Boş zemin zinciri bozmaz.
  bool _chainBreaks(Offset p) {
    final c = _chain;
    if (c == null) return false;
    final hit = _findMovableAt(p);
    if (hit != null) {
      return hit.kind != c.kind ||
          hit.variant != c.variant ||
          hit.x != c.x ||
          hit.y != c.y;
    }
    if (_cat.hits(p.dx, p.dy) ||
        _obstacleAt(p) != null ||
        _spots.any((spot) => spot.rect.contains(p))) {
      return true;
    }
    for (var i = 0; i < _gifts.length; i++) {
      if (_layout.plaque(i).inflate(1).contains(p)) return true;
    }
    return false;
  }

  Future<void> _extendChain(GardenItem ghost) async {
    final c = _chain;
    final inv = c == null ? null : _chainStockOf(c.kind, c.variant).firstOrNull;
    if (c == null || inv == null || _chainBusy) return;
    _chainBusy = true;
    final ok = await WalletStore.instance
        .place(inv.id, ghost.x, ghost.y, dir: ghost.dir);
    _chainBusy = false;
    if (!mounted) return;
    if (!ok) {
      _say('Yerleştirilemedi. İnternet bağlantını kontrol et.');
      return;
    }
    final wy = _layout.worldY(ghost.y).toDouble();
    _sfx(ghost.spec.sound, ghost.x.toDouble(), wy - 6,
        rate: _audio.vary(.08) * 1.1);
    _fx.hearts(ghost.x.toDouble(), wy - 10, 1);
    // Zincir yalnız hâlâ aynı eşyadan devam ediyorsa ilerler.
    if (_chain == c) {
      _startChain(c.kind, c.variant, ghost.x, ghost.y, ghost.dir);
      if (_chain == null) {
        _say('Çantandaki ${ghost.spec.label.toLowerCase()} bitti.');
      }
    }
    unawaited(_sync.refresh());
  }

  void _openShop() {
    SfxService.instance.garden('door_bell');
    showShop(context, onPlace: _placeFromBag);
  }

  late final GardenCat _cat = GardenCat(_layout, rng: _rng);
  @visibleForTesting
  GardenCat get debugCat => _cat;
  final _edit = GardenEditController();
  @visibleForTesting
  GardenEditController get debugEdit => _edit;

  GardenArt? _art;
  List<_Spot> _spots = const [];
  Timer? _clockTimer;
  Timer? _upTimer;

  // ---- Yükseltmeler (Clash of Clans usulü) ----
  /// Bahçedeki market eşyaları: uid → çanta kaydı (düzey, inşaat).
  Map<String, InventoryItem> _invByUid = const {};

  /// Bitişi kutlanmamış inşaatlar (uid → bitiş anı).
  final Map<String, int> _building = {};

  /// "Yükselt"e bir kez basıldı; ikinci basış onaylar (yanlışlıkla harcama
  /// olmasın).
  String? _armed;
  bool _upBusy = false;

  /// Altın değişince (engel, hediye, ortağın kazancı) düğmelerin ve panelin
  /// alınabilir/kırmızı hâli tazelenir.
  void _onGold() {
    if (mounted) setState(() {});
  }

  final _progress = GardenProgressStore.instance;
  bool _levelOpen = false;
  Map<int, String?>? _placements;

  Future<void> _claimLevel(int level) async {
    final result = await _progress.claim(level);
    if (!mounted) return;
    _say(result.error ??
        (result.granted > 0
            ? '+${result.granted} altın · Seviye $level ödülü'
            : 'Bu ödül zaten alındı.'));
  }

  void _onInventory() {
    // Çantadan satış dahil, yerleştirme ve kaldırmayı tek yerden izle.
    final placements = {
      for (final i in WalletStore.instance.inventory.value) i.id: i.placedUid
    };
    if (_placements != null && !mapEquals(_placements, placements)) {
      unawaited(_progress.refresh());
    }
    _placements = placements;
    _dropStalePlacement();
    final c = _chain;
    if (!_chainBusy && c != null && _chainStockOf(c.kind, c.variant).isEmpty) {
      _chain = null;
    }
    final now = _nowMs;
    _invByUid = {
      for (final i in WalletStore.instance.inventory.value)
        if (i.placedUid != null) i.placedUid!: i
    };
    for (final i in _invByUid.values) {
      if (i.upgrading(now)) _building[i.placedUid!] = i.upgradeUntil!;
    }
    // Artık sürmeyen inşaatlar (partner hızlandırdı ya da eşya çantaya
    // kalktı): bahçedeyse bir sonraki saniyede kutlanır, değilse unutulur.
    for (final uid in _building.keys.toList()) {
      final i = _invByUid[uid];
      if (i == null) {
        _building.remove(uid);
      } else if (!i.upgrading(now)) {
        _building[uid] = 0;
      }
    }
    _ensureExtras();
    if (mounted) setState(() {});
  }

  /// Seçili eşyanın görünen düzeyi ve (inşaat sürüyorsa) 0..1 ilerlemesi.
  (int level, double? progress)? _levelLook(String uid) {
    final i = _upInv(uid);
    if (i == null || !kUpgradableKinds.contains(i.kind)) return null;
    final now = _nowMs;
    if (!i.upgrading(now)) return (i.level, null);
    // Not: `1 << 40` JavaScript derlemesinde 0 olur; clamp yerine max.
    final total =
        max(1, upgradeDuration(i.kind, i.price, i.level).inMilliseconds);
    return (i.level - 1, 1 - (i.upgradeUntil! - now) / total);
  }

  /// Üreticide (arı kovanı, meyve ağacı) şu an toplanabilecek altın; üretici
  /// değilse, bahçede değilse ya da ağaç henüz büyümediyse 0.
  int _stored(String uid) {
    final i = _invByUid[uid];
    if (i == null || !kProducers.containsKey(i.kind) || !i.placed) return 0;
    final now = _nowMs;
    if (kGrowthSpecs.containsKey(i.kind) &&
        !i.free &&
        !(_plantStates[uid]?.grown(now) ?? false)) {
      return 0;
    }
    return storedAmount(i.kind, i.shownLevel(now), i.collectedAt, now,
        perk: _land(_layout.itemByUid(uid))?.perk);
  }

  /// Baloncuk çıkacak kadar birikti mi (deponun dörtte biri, en az 2).
  /// Günlük hasat sınırının dolduğu gün (o gün baloncuk gösterilmez).
  String? _capFullDay;

  bool _bubbleOn(String uid) {
    if (_capFullDay != null &&
        _capFullDay == GoldRewards.istanbulDay(widget.clock())) {
      return false;
    }
    final n = _stored(uid);
    if (n < 2) return false;
    final i = _invByUid[uid]!;
    return n >=
        max(
            2,
            storeCap(i.kind, i.shownLevel(_nowMs),
                    perk: _land(_layout.itemByUid(uid))?.perk) ~/
                4);
  }

  bool _collecting = false;

  /// Üreticinin birikimini kumbaraya alır (CoC'deki gibi dokununca).
  /// [selectOnFail]: eşyanın gövdesine dokunuldu; toplanamazsa seçilir ki
  /// yükseltme/çanta çubuğu yine açılabilsin.
  Future<void> _collect(GardenItem it, {bool selectOnFail = false}) async {
    final inv = _invByUid[it.uid];
    if (inv == null || _collecting) return;
    _collecting = true;
    final foot = _edit.visualVillageFoot(it);
    final wx = foot.dx, wy = _layout.ground + foot.dy - it.spec.h;
    final (n, err) = await WalletStore.instance.collect(inv.id);
    _collecting = false;
    if (!mounted) return;
    if (err != null) {
      _say(err);
      if (err.contains('sınırı doldu')) {
        _capFullDay = GoldRewards.istanbulDay(widget.clock());
        _repaint.value++;
      }
      if (selectOnFail) _select(_sel == it.uid ? null : it.uid);
      return;
    }
    final res = kProducers[inv.kind]!.$1;
    _sfx('gift_sparkle', wx, wy);
    _fx.burst(
        wx, wy, 8 + min(n, 12), const [Color(0xFFFFD86A), Color(0xFFFFF4C2)],
        spread: 8, up: -9);
    _say(res == GardenResource.honey
        ? 'Bal toplandı: +$n altın'
        : 'Meyveler toplandı: +$n altın');
    _repaint.value++;
  }

  late final FarmStore _farm = widget.farm ?? FarmStore.instance;
  int _farmLevel(GardenItem it) => it.uid == 'shop-probe'
      ? (_placement?.level ?? 1)
      : farmLevelOf(it, _invByUid, _nowMs);

  bool _upgradingUid(String uid) => _invByUid[uid]?.upgrading(_nowMs) ?? false;

  /// Son ekilen ekin tepside başa gelir.
  String? _lastSeed;
  int _lastSeedAt = -1;

  void _rememberCrops() {
    for (final job in _farm.state.value.jobs.values) {
      if (job.startedAt <= _lastSeedAt || job.spec?.isCrop != true) continue;
      _lastSeedAt = job.startedAt;
      _lastSeed = job.recipe;
    }
  }

  /// Ağıldaki hayvanlar, ziyaretçiler, balon ve teslimat arabası.
  late final _farmLife = GardenFarmLife(
    _rng,
    (name, x, y, gain) => _audio.play(name,
        x: x, y: y, gain: gain, rate: _audio.vary(), duck: false),
  );
  int? _orderCount;

  /// Teslimat arabası, sipariş sayfası kapanınca yola çıkar.
  bool _cartDue = false;

  void _farmChanged() {
    _rememberCrops();
    final st = _farm.state.value;
    if (st.loaded) {
      final n = st.stat('order');
      if (_orderCount case final old? when n > old) _cartDue = true;
      _orderCount = n;
      _rememberSettings(st.settings);
    }
    _applyTime();
    _ensureExtras();
    _refreshMarks();
    unawaited(_growFruit());
    _repaint.value++;
    setState(() {});
  }

  static const _seasonKey = 'garden_season_v1';
  void _rememberSettings(FarmSettings next) {
    if (next == _lastSettings) return;
    if (next.weather != _lastSettings.weather) _weatherCheck = 0;
    final season = next.season != _lastSettings.season;
    _lastSettings = next;
    if (season) {
      SharedPreferences.getInstance()
          .then((p) => p.setString(_seasonKey, next.season?.name ?? 'auto'))
          .ignore();
    }
  }

  /// Uygulama yeni açıldı: durum gelene dek son seçilen mevsim.
  Future<void> _recallSeason() async {
    try {
      final id = (await SharedPreferences.getInstance()).getString(_seasonKey);
      if (!mounted || id == null || _farm.state.value.loaded) return;
      _lastSettings = FarmSettings.fromJson({'season': id});
      _applyTime();
    } catch (_) {
      // Kayıt okunamazsa takvim mevsimi görünür.
    }
  }

  void _ensureFarmArt() {
    final art = _art;
    if (art == null) return;
    art.ensureFarm(_layout, _farm.state.value).then((added) {
      if (added && mounted && art == _art) _repaint.value++;
    });
  }

  /// Bahçede üretim yapısı var mı (periyodik tazeleme).
  static bool _hasFarm(GardenLayout l) =>
      kFarmBuildings.any((kind) => l.itemsOfKind(kind).isNotEmpty);

  /// Yalnız etki veren süsler ve kulübeler (her karede bütün eşyaları
  /// taramamak için türe göre önbellekten).
  static Iterable<GardenItem> _auraItems(GardenLayout l) =>
      kFarmAuras.keys.expand(l.itemsOfKind);

  int get _shedLevel =>
      shedLevelOf(_layout.itemsOfKind('toolShed'), _farmLevel);

  /// Ambar; "Yükselt" bahçedeki ambara götürür, yoksa pazarı açar.
  void _openStore() {
    unawaited(showFarmStoreSheet(context, onUpgrade: () {
      if (!mounted) return;
      final barns = [..._layout.itemsOfKind('barn')]
        ..sort((a, b) => _farmLevel(b).compareTo(_farmLevel(a)));
      if (barns.isEmpty) {
        _openShop();
      } else {
        _pickSuggestion(barns.first.uid);
      }
    }, onCarpenter: () {
      if (mounted) unawaited(_openCarpenter());
    }));
  }

  Future<void> _openFarm(GardenItem it) async {
    await showFarmBuildingSheet(context,
        land: _land(it),
        uid: it.uid,
        kind: it.kind,
        level: _farmLevel(it),
        gardenLevel: _progress.progress.value.level,
        shedLevel: _shedLevel,
        near: nearAuras(it, _auraItems(_layout), _farmLevel),
        scarecrowLevel: _scarecrowLevelNear(it),
        upgrading: _upgradingUid(it.uid));
    // Sayfanın kendi rehberiyle üst üste gelmesin diye kapanınca.
    if (mounted && it.kind == 'pastryTable') {
      unawaited(showGuide(context, 'pastry'));
    } else if (mounted &&
        kMachines.contains(it.kind) &&
        _farm.state.value.queueOf(it.uid).isNotEmpty) {
      unawaited(showGuide(context, 'queue'));
    }
  }

  /// Tarlayı koruyan en yüksek seviyeli korkuluk (sunucu da en iyisini sayar).
  int _scarecrowLevelNear(GardenItem plot) {
    var best = 1;
    for (final s in _layout.itemsOfKind('scarecrow')) {
      final level = _farmLevel(s);
      if (level > best &&
          inAura('scarecrow', level, s.x, s.y, plot.x, plot.y)) {
        best = level;
      }
    }
    return best;
  }

  /// Süren çiftlik isteği bitene kadar bekler: art arda kaydırmalar "Biraz
  /// bekle…" demeden sıraya girer ([FarmStore] aynı anda tek istek gönderir).
  /// Bekleyenler tek zincirdedir: ikisi birden uyanıp aynı boşluğa istek
  /// göndermesin (WebAssembly'de sonuncular "Biraz bekle…" ile düşüyordu).
  Future<void> _farmTail = Future.value();
  Future<T> _farmQueued<T>(Future<T> Function() request) {
    final turn = _farmTail.then((_) async {
      await _farmIdle();
      return request();
    });
    _farmTail = turn.then<void>((_) {}, onError: (_) {});
    return turn;
  }

  Future<void> _farmIdle() async {
    while (_farm.busy.value != null) {
      final idle = Completer<void>();
      void check() {
        if (_farm.busy.value == null && !idle.isCompleted) idle.complete();
      }

      _farm.busy.addListener(check);
      try {
        await idle.future;
      } finally {
        _farm.busy.removeListener(check);
      }
    }
  }

  // Sunucu hasattan sonra sıradaki meyveyi kendisi başlatır; yeni dikilen
  // ağacın ilk işini istemci sessizce başlatır.
  final _fruitTried = <String, double>{};
  bool _fruitBusy = false;
  Future<void> _growFruit() async {
    if (_fruitBusy || !_farm.state.value.loaded) return;
    final settings = _farm.state.value.settings;
    _fruitBusy = true;
    try {
      for (final kind in kFruitBuildings) {
        // Mevsiminde değil: ağaç dinlenir.
        if (!settings.grows(recipesOf(kind).first.id, _time.season)) continue;
        for (final it in _layout.itemsOfKind(kind)) {
          final tried = _fruitTried[it.uid];
          if (!it.uid.startsWith('shop-') ||
              _farm.jobFor(it.uid) != null ||
              _upgradingUid(it.uid) ||
              (tried != null && _elapsed - tried < 60)) {
            continue;
          }
          _fruitTried[it.uid] = _elapsed;
          await _farmQueued(() async {
            if (!mounted || _farm.jobFor(it.uid) != null) return;
            await _farm.start(it.uid, recipesOf(kind).first.id);
          });
          if (!mounted) return;
        }
      }
    } finally {
      _fruitBusy = false;
    }
  }

  // ── Kaydırarak ekme, sulama, hasat (garden_farm_tools.dart) ──

  /// Yanıtı beklenen yapıların iyimser hâli.
  final _ghosts = <String, FarmGhost>{};
  FarmStroke? _stroke;
  Offset _strokePos = Offset.zero;
  double _strokeSoundAt = -1;
  final _flights = FarmFlights();
  final _barnBump = ValueNotifier<int>(0);
  bool _reduced = false;

  /// Parmak bu dokunuşta bir araç başlattı; kamera kalkana dek kımıldamaz.
  bool _strokeGesture = false;
  FarmTool? _strokeArm;

  List<FarmMark> _marks = const [];
  void _refreshMarks() => _marks =
      farmMarks(_layout, _farm.state.value, _farm.now(), ghosts: _ghosts);

  /// Tarlanın toprağı: yan yana dizilenler birbirine değmez.
  Rect _soilRect(GardenItem it) {
    final f = it.footprint;
    return Rect.fromLTWH(f.left.toDouble(), _layout.worldY(f.top).toDouble(),
        f.width.toDouble(), f.height.toDouble());
  }

  /// Dokunulan çiftlik yapısı. Boylu ekin arkadaki tarlayı örtse de parmağın
  /// altındaki toprak kazanır.
  GardenItem? _farmTarget(GardenItem? found, Offset world) {
    if (found == null || !kFarmBuildings.contains(found.kind)) return null;
    if (found.kind != kCropPlot) return found;
    for (final p in _layout.itemsOfKind(kCropPlot)) {
      if (_soilRect(p).contains(world)) return p;
    }
    return found;
  }

  /// Bu yapıda parmağın ucuna gelecek araç (yoksa null).
  FarmTool? _toolFor(GardenItem it) {
    if (_ghosts.containsKey(it.uid)) return null;
    if (_farm.state.value.readyAt(it.uid, _farm.now())) return FarmTool.sickle;
    final job = _farm.jobFor(it.uid);
    return it.kind == kCropPlot && job != null && !job.watered
        ? FarmTool.water
        : null;
  }

  /// Yem bekleyen hayvan yapıları.
  Iterable<GardenItem> _hungry() sync* {
    final st = _farm.state.value;
    if (!st.loaded) return;
    for (final kind in kAnimalBuildings) {
      for (final it in _layout.itemsOfKind(kind)) {
        if (!_ghosts.containsKey(it.uid) &&
            !st.jobs.containsKey(it.uid) &&
            !_upgradingUid(it.uid)) {
          yield it;
        }
      }
    }
  }

  FarmStroke _newStroke(FarmTool tool, {String? recipe}) {
    final st = _farm.state.value, now = _farm.now();
    final pending = _ghosts.values
        .where((g) => g.tool == tool)
        .fold<int>(0, (a, g) => a + g.cost);
    final targets = <FarmTarget>[];
    final plots = _layout.itemsOfKind(kCropPlot);
    int? budget;
    switch (tool) {
      case FarmTool.seed:
        final gold = kFarmRecipeById[recipe]!.seedGold;
        budget = max(0, WalletStore.instance.gold.value - pending);
        for (final p in plots) {
          if (_ghosts.containsKey(p.uid) ||
              st.jobs.containsKey(p.uid) ||
              _upgradingUid(p.uid)) {
            continue;
          }
          targets.add(FarmTarget(p.uid, _soilRect(p),
              good: recipe, need: gold, cost: gold));
        }
      case FarmTool.water:
        for (final p in plots) {
          if (_toolFor(p) == FarmTool.water) {
            targets.add(FarmTarget(p.uid, _soilRect(p), cost: 0));
          }
        }
      case FarmTool.sickle:
        budget = max(0, st.free - pending);
        for (final kind in kFarmBuildings) {
          for (final it in _layout.itemsOfKind(kind)) {
            if (_ghosts.containsKey(it.uid)) continue;
            final ready = readyGood(st, it.uid, now);
            if (ready == null) continue;
            final queue = st.queueOf(it.uid);
            targets.add(FarmTarget(it.uid,
                kind == kCropPlot ? _soilRect(it) : _layout.itemRect(it),
                good: ready.$1,
                need: queue.isEmpty ? ready.$2 : queue.first.yieldCount,
                cost: ready.$2));
          }
        }
      case FarmTool.feed:
        budget = max(0, st.have('feed') - pending);
        for (final it in _hungry()) {
          final need = recipesOf(it.kind).first.inputs.values.first;
          targets.add(FarmTarget(it.uid, _layout.itemRect(it),
              good: 'feed', need: need, cost: need));
        }
      case FarmTool.make || FarmTool.rush || FarmTool.cut:
        break;
    }
    return FarmStroke(tool, targets, recipe: recipe, budget: budget);
  }

  void _startStroke(FarmTool tool, {String? recipe}) {
    _stroke = _newStroke(tool, recipe: recipe);
    _strokeGesture = true;
    _suppressTap = true;
    _fling = _glide = Offset.zero;
    _trip = null;
    _snapT = -1;
    _lpTimer?.cancel();
    if (_hint) _hint = false;
    setState(() {});
  }

  void _strokeTo(Offset screen) {
    final k = _stroke;
    if (k == null) return;
    _strokePos = screen;
    for (final t in k.moveTo(_screenToWorld(screen))) {
      _strokeHit(k, t);
    }
    _flights.setCursor(farmToolImage(k.tool, k.recipe), screen);
  }

  static const _soilBits = [Color(0xFF9C7A54), Color(0xFF6B4430)];
  static const _waterBits = [Color(0xFF86DFFF), Color(0xFFFFFFFF)];
  static const _reapBits = [Color(0xFFFFD86A), Color(0xFF8CD66A)];

  /// Bir yapı araca değdi: o an değişmiş görünür, ses ve parçacık çıkar.
  void _strokeHit(FarmStroke k, FarmTarget t, {bool tap = false}) {
    _ghosts[t.uid] = FarmGhost(k.tool, recipe: k.recipe, cost: t.cost);
    final it = _layout.itemByUid(t.uid);
    if (it == null) return;
    _edit.triggerBounce(t.uid);
    final c = t.rect.center, n = k.picked.length;
    // Art arda gelenler giderek tizleşir; saniyede en çok ~18 ses.
    if (_elapsed - _strokeSoundAt > .055 || _elapsed < _strokeSoundAt) {
      _strokeSoundAt = _elapsed;
      _audio.play(
          switch (k.tool) {
            FarmTool.seed => 'soil_dig',
            FarmTool.water => 'water_plop',
            FarmTool.sickle =>
              it.kind == kCropPlot || kFruitBuildings.contains(it.kind)
                  ? 'bush_rustle'
                  : it.kind == 'pastryTable'
                      ? 'cake_ding'
                      : 'heart_pop',
            _ => 'feed_pour',
          },
          x: c.dx,
          y: c.dy,
          gain: .8,
          rate: 1 + min(n, 14) * .035,
          duck: false);
    }
    _fx.burst(
        c.dx,
        c.dy - 2,
        tap ? 8 : 4,
        switch (k.tool) {
          FarmTool.seed => _soilBits,
          FarmTool.water => _waterBits,
          _ => _reapBits,
        },
        spread: 8,
        up: 8);
    if (k.tool == FarmTool.feed) {
      _refreshMarks();
      _fx.hearts(c.dx, c.dy - 8, tap ? 3 : 2);
    } else if (k.tool == FarmTool.sickle) {
      _refreshMarks();
      if (t.good case final good? when !_reduced) {
        final from = _pan + c * _u, to = _barnCenter;
        for (var i = 0;
            i < (tap ? min(3, t.cost) : 1) && _flights.length < 12;
            i++) {
          _flights.add('good:$good', from, to, delay: i * .09);
        }
      }
    }
    _repaint.value++;
  }

  /// Ambar düğmesinin ortası (ekran).
  Offset get _barnCenter {
    final box = _barnKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      return box.localToGlobal(box.size.center(Offset.zero));
    }
    return Offset(29, _view.height - 29);
  }

  void _endStroke() {
    final k = _stroke;
    if (k == null) return;
    _stroke = null;
    _strokeArm = null;
    _flights.setCursor(null);
    // Kalan parmak kamerayı sürerse eski çapadan sıçramasın.
    _gPointers = 0;
    if (k.picked.isNotEmpty) _select(null);
    setState(() {});
    unawaited(_commitStroke(k));
  }

  /// Yalnız [uid] için (dokunuş): ek, sula ya da topla.
  void _farmTapOne(FarmTool tool, String uid, {String? recipe}) {
    if (_ghosts.containsKey(uid)) return;
    final k = _newStroke(tool, recipe: recipe);
    if (k.take(uid) case final t?) _strokeHit(k, t, tap: true);
    unawaited(_commitStroke(k, tap: true));
  }

  Future<void> _commitStroke(FarmStroke k, {bool tap = false}) async {
    final uids = List.of(k.picked);
    final shortText = switch (k.tool) {
      FarmTool.seed => 'Altın yetmiyor',
      FarmTool.feed => 'Yem yetmiyor',
      _ => 'Ambar dolu',
    };
    if (k.tool == FarmTool.feed && uids.isNotEmpty) {
      return _commitFeed(uids, k.short ? shortText : null);
    }
    if (uids.isEmpty) {
      if (!k.short) return;
      _say(shortText);
      if (tap && k.tool == FarmTool.sickle) {
        _openStore();
      }
      return;
    }
    final auras = _auraItems(_layout);
    final near = {
      if (k.tool == FarmTool.seed)
        for (final u in uids)
          if (_layout.itemByUid(u) case final it?)
            u: nearAuras(it, auras, _farmLevel),
    };
    if (k.tool == FarmTool.seed) _lastSeed = k.recipe;
    final FarmBatchResult r;
    try {
      // Ekran bu arada kapansa da istek gider: kullanıcı işi yapılmış gördü.
      r = await _farmQueued(() => switch (k.tool) {
            FarmTool.seed => _farm.plantMany(k.recipe!, near),
            FarmTool.water => _farm.waterMany(uids),
            _ => _farm.harvestMany(uids),
          });
    } finally {
      uids.forEach(_ghosts.remove);
      if (mounted) {
        _refreshMarks();
        _repaint.value++;
      }
    }
    if (!mounted) return;
    final gained = r.result.gained;
    final skip = r.error ?? r.skipped;
    final full = k.tool == FarmTool.sickle &&
        ((skip?.startsWith('Ambar dolu') ?? false) ||
            (skip == null && k.short));
    final note = full
        ? 'Ambar dolu'
        : r.error ??
            // Ortağın önce davrandığı tek tük tarla söylenmez.
            (r.done.isEmpty ? r.skipped : null) ??
            (k.short ? shortText : null);
    final text = [
      if (gained.isNotEmpty) gainText(gained),
      if (note != null) note,
    ].join(' · ');
    if (text.isNotEmpty) _say(text);
    if (full && tap && gained.isEmpty) {
      _openStore();
      return;
    }
    if (r.error != null) return;
    switch (k.tool) {
      case FarmTool.seed:
        unawaited(showGuide(context, 'notifications'));
      case FarmTool.sickle:
        unawaited(showGuide(context, 'barn'));
      default:
        break;
    }
  }

  /// Hayvanlara sırayla yem: her yapı kendi isteğiyle başlar, ekranda hepsi
  /// o an yemini almış görünür.
  /// Yem verilen ahırdan gelecek yeme sesi: zamanı ve yeri.
  (double, Offset)? _munch;

  Future<void> _commitFeed(List<String> uids, String? note) async {
    String? error;
    for (final uid in uids) {
      final it = _layout.itemByUid(uid);
      try {
        if (it == null) continue;
        final r = await _farmQueued(
            () => _farm.start(uid, recipesOf(it.kind).first.id));
        error ??= r.error;
        if (r.error == null) {
          // Yem dökülür, bir an sonra yemeye başlarlar.
          _munch = (_elapsed + .7, _layout.itemRect(it).center);
        }
      } finally {
        _ghosts.remove(uid);
        if (mounted) {
          _refreshMarks();
          _repaint.value++;
        }
      }
    }
    if ((error ?? note) case final text? when mounted) _say(text);
  }

  // ── Tepsi ──

  /// Onay dokunuşu bekleyen kutucuk (bitir, seviyeli ağacı kes); seçim
  /// değişince düşer.
  FarmTool? _trayArm;

  /// Yola çıkmış üretimler: malzeme ve kuyruk hemen düşmüş görünür, art arda
  /// dokunuşlar yanıt beklemez.
  final _making = <(String uid, String recipe)>[];

  int? _trayPointer;
  FarmTrayItem? _trayItem;
  Offset _trayStart = Offset.zero;

  /// Sürükleme sürerken tepsi içeriği donar (parmağın tuttuğu tohum
  /// ağaçtan düşmesin).
  (GardenItem, List<FarmTrayItem>, FarmTrayStatus?)? _trayHeld;

  (GardenItem, List<FarmTrayItem>, FarmTrayStatus?)? _trayData() {
    if (_trayPointer != null) return _trayHeld;
    final sel = _sel;
    if (sel == null ||
        _placement != null ||
        _armed != null ||
        _stroke != null ||
        _edit.isDragging ||
        _ghosts.containsKey(sel) ||
        _upgradingUid(sel)) {
      return null;
    }
    final it = _layout.itemByUid(sel);
    if (it == null) return null;
    if (_cutSpec(it) case final c?) return (it, [_cutTile(it, c)], null);
    if (!kFarmBuildings.contains(it.kind) ||
        (it.kind != kCropPlot && !_farm.state.value.loaded)) {
      return null;
    }
    final now = _farm.now(), job = _farm.jobFor(sel);
    if (kMachines.contains(it.kind)) return _machineTray(it, now);
    if (it.kind != kCropPlot) return _animalTray(it, now);
    if (job != null) {
      final ready = job.readyAtTime(now);
      return (
        it,
        [
          if (ready)
            const FarmTrayItem(FarmTool.sickle,
                label: 'Hasat et', caption: 'Hasat')
          else ...[
            if (!job.watered)
              const FarmTrayItem(FarmTool.water,
                  label: 'Sula', caption: 'Sula'),
            _rushTile(job.readyAt - now),
          ],
        ],
        FarmTrayStatus(job.recipe, job.progress(now), job.readyAt - now)
      );
    }
    final level = _progress.progress.value.level;
    final gold = WalletStore.instance.gold.value;
    final near = nearAuras(it, _auraItems(_layout), _farmLevel);
    final crops = recipesOf(kCropPlot);
    final open = [
      for (final r in crops)
        if (r.unlockLevel <= level) r
    ];
    final last = open.indexWhere((r) => r.id == _lastSeed);
    if (last > 0) open.insert(0, open.removeAt(last));
    FarmTrayItem seed(FarmRecipe r) {
      final locked = r.unlockLevel > level;
      final span = Duration(
          milliseconds: jobMs(r,
              buildingLevel: _farmLevel(it),
              gardenLevel: level,
              shedLevel: _shedLevel,
              perk: _land(it)?.perk,
              watered: near.contains('well')));
      final name = kFarmGoodById[r.id]!.label;
      return FarmTrayItem(FarmTool.seed,
          recipe: r.id,
          label: locked
              ? '$name, seviye ${r.unlockLevel} olunca açılır'
              : '$name ek, ${r.seedGold} altın, ${formatUpgradeTime(span)}',
          lines: [trayTime(span)],
          gold: r.seedGold,
          lockLevel: locked ? r.unlockLevel : null,
          enabled: gold >= r.seedGold);
    }

    return (
      it,
      [
        for (final r in open) seed(r),
        for (final r in crops.where((r) => r.unlockLevel > level).take(1))
          seed(r),
      ],
      null
    );
  }

  /// Süren işi altınla bitirme; altın gittiği için iki dokunuş ister.
  FarmTrayItem _rushTile(int leftMs) {
    final cost = farmRushCost(leftMs), armed = _trayArm == FarmTool.rush;
    return FarmTrayItem(FarmTool.rush,
        label: armed ? 'Onayla, $cost altın' : 'Hemen bitir, $cost altın',
        caption: 'Bitir',
        gold: cost,
        armed: armed,
        enabled: WalletStore.instance.gold.value >= cost);
  }

  (GardenItem, List<FarmTrayItem>, FarmTrayStatus?) _animalTray(
      GardenItem it, int now) {
    final r = recipesOf(it.kind).first;
    if (_farm.jobFor(it.uid) case final job?) {
      return (
        it,
        [
          if (job.readyAtTime(now))
            const FarmTrayItem(FarmTool.sickle,
                label: 'Topla', caption: 'Topla')
          else
            _rushTile(job.readyAt - now),
        ],
        FarmTrayStatus(job.recipe, job.progress(now), job.readyAt - now)
      );
    }
    final time = trayTime(_jobTime(it, r));
    if (r.inputs.isEmpty) {
      return (
        it,
        [
          FarmTrayItem(FarmTool.make,
              recipe: r.id, label: 'Büyüt', caption: 'Büyüt', lines: [time])
        ],
        null
      );
    }
    final e = r.inputs.entries.first;
    final have = max(
        0,
        _farm.state.value.have(e.key) -
            _ghosts.values
                .where((g) => g.tool == FarmTool.feed)
                .fold<int>(0, (a, g) => a + g.cost));
    final herd = _hungry().toList();
    final total = herd.fold<int>(
        0, (a, h) => a + recipesOf(h.kind).first.inputs.values.first);
    return (
      it,
      [
        FarmTrayItem(FarmTool.feed,
            label: 'Yem ver',
            caption: 'Yem ver',
            needs: [(e.key, e.value, have)],
            lines: [time],
            enabled: have >= e.value),
        if (herd.length > 1 && have >= total)
          FarmTrayItem(FarmTool.feed,
              label: 'Hepsine yem ver',
              caption: 'Hepsine',
              needs: [(e.key, total, have)],
              lines: ['${herd.length} yapı'],
              all: true),
      ],
      null
    );
  }

  Duration _jobTime(GardenItem it, FarmRecipe r) => Duration(
      milliseconds: jobMs(r,
          buildingLevel: _farmLevel(it),
          gardenLevel: _progress.progress.value.level,
          shedLevel: _shedLevel,
          perk: _land(it)?.perk));

  /// Eldeki ürün, yola çıkmış üretimlerin harcayacağı düşülmüş.
  int _haveGood(String good) =>
      _farm.state.value.have(good) -
      _making.fold<int>(
          0, (a, m) => a + (kFarmRecipeById[m.$2]?.inputs[good] ?? 0));

  int _queueLength(String uid) =>
      _farm.state.value.queueOf(uid).length +
      _making.where((m) => m.$1 == uid).length;

  (GardenItem, List<FarmTrayItem>, FarmTrayStatus?) _machineTray(
      GardenItem it, int now) {
    final queue = _farm.state.value.queueOf(it.uid);
    final slots = queueSlots(_farmLevel(it)), used = _queueLength(it.uid);
    final running = queue.where((b) => b.runningAt(now)).firstOrNull;
    final level = _progress.progress.value.level;
    final recipes = recipesOf(it.kind);
    FarmTrayItem tile(FarmRecipe r) {
      final locked = r.unlockLevel > level;
      final needs = [
        for (final e in r.inputs.entries) (e.key, e.value, _haveGood(e.key))
      ];
      final name = kFarmGoodById[r.id]!.label, span = _jobTime(it, r);
      return FarmTrayItem(FarmTool.make,
          recipe: r.id,
          label: locked
              ? '$name, seviye ${r.unlockLevel} olunca açılır'
              : '$name yap, ${formatUpgradeTime(span)}',
          needs: needs,
          lines: [trayTime(span)],
          lockLevel: locked ? r.unlockLevel : null,
          enabled: used < slots && needs.every((n) => n.$3 >= n.$2));
    }

    return (
      it,
      [
        if (queue.any((b) => b.readyAtTime(now)))
          const FarmTrayItem(FarmTool.sickle, label: 'Topla', caption: 'Topla'),
        if (running != null) _rushTile(running.readyAt - now),
        for (final r in recipes.where((r) => r.unlockLevel <= level)) tile(r),
        for (final r in recipes.where((r) => r.unlockLevel > level).take(1))
          tile(r),
      ],
      FarmTrayStatus(running?.recipe, running?.progress(now) ?? 0,
          running == null ? 0 : running.readyAt - now,
          slots: [
            for (final b in queue)
              FarmTraySlot(b.recipe,
                  ready: b.readyAtTime(now), running: b.runningAt(now)),
            for (final m in _making)
              if (m.$1 == it.uid) FarmTraySlot(m.$2),
            for (var i = used; i < slots; i++) const FarmTraySlot(null),
          ])
    );
  }

  // ── Kesme ve temizlik ──

  /// Bu eşya kesilebilir ya da temizlenebilir mi. Pazardan parayla alınan taş
  /// ve mantar temizlenmez (çantaya alınır); ağacın her türlüsü kesilir ama
  /// önce büyümesi gerekir.
  CutSpec? _cutSpec(GardenItem it) {
    final c = kCutSpecs[it.kind];
    if (c == null ||
        _clearing.contains(it.uid) ||
        _growing.containsKey(it.uid)) {
      return null;
    }
    final bought =
        it.uid.startsWith('shop-') && !(_invByUid[it.uid]?.free ?? false);
    return bought && !kCutTrees.contains(it.kind) ? null : c;
  }

  FarmTrayItem _cutTile(GardenItem it, CutSpec c) {
    final armed = _trayArm == FarmTool.cut;
    final word = c.tool == CutTool.axe && c.cost == 0 ? 'Kes' : 'Temizle';
    return FarmTrayItem(FarmTool.cut,
        icon: switch (c.tool) {
          CutTool.axe => 'axe',
          CutTool.pick => 'pickaxe',
          CutTool.hand => 'clear',
        },
        label: armed
            ? 'Onayla'
            : [word, if (c.cost > 0) '${c.cost} altın'].join(', '),
        caption: word,
        gold: c.cost > 0 ? c.cost : null,
        gains: [
          if (c.wood > 0) ('good:$kWood', c.wood),
          ('ui:heart', c.xp),
        ],
        armed: armed,
        enabled: WalletStore.instance.gold.value >= c.cost);
  }

  Offset _local(Offset global) =>
      (context.findRenderObject() as RenderBox).globalToLocal(global);

  void _trayDown(FarmTrayItem item, PointerDownEvent e) {
    if (_trayPointer != null || _stroke != null) return;
    final held = _trayData();
    _trayPointer = e.pointer;
    _trayHeld = held;
    _trayItem = item;
    _trayStart = _local(e.position);
  }

  void _trayMove(PointerMoveEvent e) {
    final item = _trayItem;
    if (e.pointer != _trayPointer || item == null) return;
    final p = _local(e.position);
    if (_stroke == null) {
      if ((p - _trayStart).distance < kEditMoveSlop) return;
      if (!item.tool.drags) {
        // Yalnız dokunulan kutucuk: parmak uzağa kayarsa vazgeçilmiş sayılır.
        if ((p - _trayStart).distance > 36) _trayItem = null;
        return;
      }
      if (item.lockLevel != null || !item.enabled) {
        _trayItem = null;
        _trayBlocked(item);
        return;
      }
      // Bahçede bekleyen başka parmak bu sürüklemeyi yönetmesin.
      _lpTimer?.cancel();
      _pressPointer = null;
      _startStroke(item.tool, recipe: item.recipe);
    }
    _strokeTo(p);
  }

  void _trayEnd(PointerEvent e) {
    if (e.pointer != _trayPointer) return;
    final item = _trayItem;
    _trayPointer = null;
    _trayItem = null;
    _trayHeld = null;
    if (_stroke != null) {
      _endStroke();
    } else if (item != null && e is PointerUpEvent) {
      _trayTap(item);
    }
  }

  void _trayBlocked(FarmTrayItem item) {
    if (item.lockLevel case final l?) return _say('Seviye $l olunca açılır.');
    final short = item.needs.where((n) => n.$3 < n.$2).firstOrNull;
    if (short != null) {
      final (good, need, have) = short;
      final text = farmGoodSource(good).split(': ');
      return _say('${text.first} yetmiyor: ${max(0, have)}/$need'
          '${text.length > 1 ? ' · ${text.last}' : ''}');
    }
    _say(item.tool == FarmTool.make ? 'Kuyruk dolu' : 'Altın yetmiyor');
  }

  void _trayTap(FarmTrayItem item) {
    final uid = _sel;
    final it = uid == null ? null : _layout.itemByUid(uid);
    if (uid == null || it == null) return;
    if (item.lockLevel != null || !item.enabled) return _trayBlocked(item);
    switch (item.tool) {
      case FarmTool.make:
        unawaited(_make(it, item.recipe!));
      case FarmTool.rush || FarmTool.cut when _needsArm(it, item.tool):
        setState(() => _trayArm = item.tool);
        _sfx('fence_tap', 0, 0, gain: .6, rate: 1.3);
      case FarmTool.rush:
        unawaited(_rushJob(it));
      case FarmTool.cut:
        if (_cutSpec(it) case final c?) unawaited(_cut(it, c));
      case FarmTool.feed when item.all:
        final k = _newStroke(FarmTool.feed);
        for (final h in _hungry().toList()) {
          if (k.take(h.uid) case final t?) _strokeHit(k, t, tap: true);
        }
        _select(null);
        unawaited(_commitStroke(k, tap: true));
      default:
        _farmTapOne(item.tool, uid, recipe: item.recipe);
        // Toplayınca baloncuk açık kalır: hemen yenisi başlatılabilsin.
        if (item.tool != FarmTool.sickle || it.kind == kCropPlot) _select(null);
    }
  }

  /// Altın harcatan bitirme ve yükseltilmiş ağacı kesme iki dokunuş ister.
  bool _needsArm(GardenItem it, FarmTool tool) =>
      _trayArm != tool && (tool == FarmTool.rush || _shownLevel(it) > 1);

  /// Atölyeye bir iş ekler (meyvede ilk büyümeyi başlatır). Yanıt gelmeden
  /// kuyrukta görünür; art arda dokunulabilir.
  Future<void> _make(GardenItem it, String recipe) async {
    final entry = (it.uid, recipe);
    setState(() => _making.add(entry));
    final wy = _layout.worldY(it.y).toDouble();
    _edit.triggerBounce(it.uid);
    _sfx('ui_tick', it.x, wy - 8);
    if (!kMachines.contains(it.kind)) _select(null);
    final FarmResult r;
    try {
      r = await _farmQueued(() => _farm.start(it.uid, recipe));
    } finally {
      _making.remove(entry);
      if (mounted) {
        _refreshMarks();
        setState(() {});
      }
    }
    if (!mounted) return;
    if (r.error case final msg?) return _say(msg);
    if (kMachines.contains(it.kind)) unawaited(showGuide(context, 'queue'));
  }

  Future<void> _rushJob(GardenItem it) async {
    setState(() => _trayArm = null);
    final now = _farm.now();
    final running = _farm.state.value
        .queueOf(it.uid)
        .where((b) => b.runningAt(now))
        .firstOrNull;
    final r = await _farmQueued(() => _farm.rush(it.uid, id: running?.id));
    if (!mounted) return;
    if (r.error case final msg?) return _say(msg);
    final c = _layout.itemRect(it).center;
    _sfx('gift_sparkle', c.dx, c.dy);
    _fx.burst(c.dx, c.dy, 10, _reapBits, spread: 9, up: 0);
    _refreshMarks();
    setState(() {});
  }

  /// Tarlanın yanındaki tepsi; kamera kayınca tarlayla birlikte gider.
  Widget? _trayLayer(GardenHudLayout hud) {
    final data = _trayData();
    if (data == null) return null;
    final (it, items, status) = data;
    return ValueListenableBuilder<int>(
      valueListenable: _cam,
      builder: (_, __, child) {
        final anchor = (it.kind == kCropPlot
                ? Rect.fromLTRB(
                    it.x - it.spec.w / 2,
                    _layout.worldY(it.y) - it.spec.h - 8.0,
                    it.x + it.spec.w / 2,
                    _layout.worldY(it.y) + 2)
                : _layout.itemRect(it))
            .scaled(_u, _pan);
        final scale = trayScale(_u, _startU(_view));
        // Eşya ekrandan çıktıysa baloncuğu da görünmez.
        final seen = _stroke != null ||
            _view.isEmpty ||
            anchor.overlaps(Offset.zero & _view);
        return IgnorePointer(
          ignoring: !seen,
          child: Opacity(
            opacity: seen ? 1 : 0,
            child: CustomSingleChildLayout(
              delegate: FarmTrayLayout(
                  anchor,
                  EdgeInsets.fromLTRB(
                      hud.sidePad, hud.top + 42, hud.sidePad, hud.bottom + 56),
                  scale),
              child: Transform.scale(
                  scale: scale, alignment: Alignment.topLeft, child: child),
            ),
          ),
        );
      },
      // Sürüklerken görünmez ama ağaçta kalır: parmak hâlâ ona bağlı.
      child: Opacity(
        opacity: _stroke == null ? 1 : 0,
        child: FarmTray(
            items: items,
            status: status,
            onDown: _trayDown,
            onMove: _trayMove,
            onEnd: _trayEnd,
            onTap: _trayTap),
      ),
    );
  }

  /// Çiftlik yapısına dokunuldu: hazırsa toplanır, değilse yanında baloncuk
  /// açılır; ikinci dokunuş kapatır. Büyük sayfa yalnız "Ayrıntı"dan açılır.
  void _tapFarm(GardenItem it) {
    if (_ghosts.containsKey(it.uid)) return;
    final st = _farm.state.value, now = _farm.now();
    final machine = kMachines.contains(it.kind);
    // Atölyede yalnız sığan iş kendiliğinden toplanır (ambar doluyken malzeme
    // harcayıp yer açılabilsin).
    final ready = machine
        ? st.queueOf(it.uid).any((b) =>
            b.readyAtTime(now) && st.stored + b.yieldCount <= st.capacity)
        : st.readyAt(it.uid, now);
    if (ready) {
      _farmTapOne(FarmTool.sickle, it.uid);
      // Tarlada sıradaki iş kaydırmaktır; ötekilerde yem ya da tarif seçmek.
      if (it.kind != kCropPlot && _sel != it.uid) _select(it.uid);
      return;
    }
    if (_sel == it.uid) return _select(null);
    _sfx('ui_pop', it.x, _layout.worldY(it.y));
    _select(it.uid);
  }

  List<GardenSelectAction> _farmActions(GardenItem it) => [
        if (!_ghosts.containsKey(it.uid))
          GardenSelectAction(
              Icons.menu_book_rounded, 'Ayrıntı', () => _openFarm(it)),
      ];

  /// İlk ziyaretçi ve ilk balon rehberi (cihazda bir kez).
  bool _visitorGuide = false, _balloonGuide = false;
  void _lifeGuides() {
    if (!(_route?.isCurrent ?? true)) return;
    final st = _farm.state.value, now = _farm.now();
    if (!_visitorGuide && st.visitors.any((v) => v.hereAt(now))) {
      _visitorGuide = true;
      unawaited(showGuide(context, 'visitors'));
    }
    if (!_balloonGuide && (st.balloon?.hereAt(now) ?? false)) {
      _balloonGuide = true;
      unawaited(showGuide(context, 'balloon'));
    }
  }

  // ── Alt düğmeler ──

  bool _hudAway(GardenHudLayout hud) =>
      // Yan sütunlar ortadaki seçim çubuğuyla çakışmaz, yerinde kalır.
      (_sel != null && !hud.rails) ||
      _placement != null ||
      _edit.isDragging ||
      (_stroke != null && _stroke!.tool != FarmTool.sickle);

  /// Ambar düğmesi: toplanan ürünler oraya uçar.
  final _barnKey = GlobalKey();

  /// Dikeyde altta tek sıra; yatayda baş parmakların altında iki yan sütun
  /// (garden_hud_layout.dart).
  Widget _hud(GardenHudLayout hud, List<UpgradeGroup> groups) {
    final st = _farm.state.value;
    final ready = groups.fold<int>(0, (sum, g) => sum + g.startableCount);
    final orders = st.fillableOrders(_farm.now());
    final quests = st.loaded ? st.claimable(_layout.kinds) : 0;
    final full = st.loaded && st.free <= 0;
    String? count(int n) => n > 0 ? '${min(n, 99)}' : null;
    final away = _hudAway(hud);
    final duration =
        _reduced ? Duration.zero : const Duration(milliseconds: 180);
    final size = hud.button, icon = hud.icon;
    final barn = ValueListenableBuilder<int>(
      key: _barnKey,
      valueListenable: _barnBump,
      builder: (_, n, child) => TweenAnimationBuilder<double>(
        key: ValueKey(n),
        tween: Tween(begin: n == 0 ? 1 : 1.16, end: 1),
        duration: const Duration(milliseconds: 160),
        builder: (_, k, child) => Transform.scale(scale: k, child: child),
        child: child,
      ),
      child: GardenHudButton(
          extent: size,
          icon: FarmUiIcon('barn', size: icon),
          label: full ? 'Ambar, dolu' : 'Ambar',
          badge: full ? '!' : null,
          alert: true,
          onTap: _openStore),
    );
    final left = [
      barn,
      GardenHudButton(
          extent: size,
          icon: FarmUiIcon('orders', size: icon),
          label: 'Siparişler',
          badge: count(orders),
          onTap: () => showFarmOrdersSheet(context)),
      GardenHudButton(
          extent: size,
          icon: FarmUiIcon('quests', size: icon),
          label: 'Görevler',
          badge: count(quests),
          onTap: () => showQuestBook(context)),
    ];
    final hammer = GardenHudButton(
        extent: size,
        icon: FarmUiIcon('hammer', size: icon),
        label: 'Yükseltmeler',
        badge: _upOpen ? null : count(ready),
        color: _upOpen ? const Color(0xFFFFCB45) : const Color(0xFFB07A4C),
        onTap: () => setState(() {
              _levelOpen = false;
              _upOpen = !_upOpen;
            }));
    final right = [
      GardenHudButton(
          extent: size,
          icon: FarmUiIcon('cart', size: icon),
          label: 'Pazar',
          color: const Color(0xFFD9483B),
          onTap: _openShop),
      GardenHudButton(
          extent: size,
          icon: FarmUiIcon('bag', size: icon),
          label: 'Çanta',
          onTap: () => showBag(context, onPlace: _placeFromBag)),
    ];
    Widget group(List<Widget> children, Offset out) => IgnorePointer(
          ignoring: away,
          child: ExcludeSemantics(
            excluding: away,
            child: AnimatedSlide(
              offset: away ? out : Offset.zero,
              duration: duration,
              child: AnimatedOpacity(
                opacity: away ? 0 : 1,
                duration: duration,
                child: Flex(
                    direction: hud.rails ? Axis.vertical : Axis.horizontal,
                    mainAxisSize: MainAxisSize.min,
                    spacing: hud.gap,
                    children: children),
              ),
            ),
          ),
        );
    return Positioned(
      left: hud.left,
      right: hud.right,
      top: hud.rails ? hud.top + hud.corner + 8 : null,
      bottom: hud.bottom,
      child: hud.rails
          ? Row(children: [
              Align(
                  alignment: hud.railAlign,
                  child: group(left, const Offset(-1.6, 0))),
              const Spacer(),
              Align(
                  alignment: hud.railAlign,
                  child: group([hammer, ...right], const Offset(1.6, 0))),
            ])
          : Row(children: [
              group([...left, hammer], const Offset(0, 1.6)),
              const Spacer(),
              group(right, const Offset(0, 1.6)),
            ]),
    );
  }

  int _shownLevel(GardenItem it) {
    if (!kUpgradableKinds.contains(it.kind)) return 1;
    return _farmLevel(it);
  }

  /// "Yükselt"e ilk basışta açılan önizleme: şimdiki ve yükseltilmiş görünüm,
  /// artan özellikler, süre ve bedel.
  Widget? _upPreview() {
    final sel = _sel, armed = _armed, art = _art;
    if (sel == null ||
        art == null ||
        armed == null ||
        !armed.startsWith('u:')) {
      return null;
    }
    final it = _layout.itemByUid(sel);
    final invs = _upgradeTargets(sel, rush: false);
    if (it == null || invs.isEmpty || armed != _upgradeKey(sel, invs)) {
      return null;
    }
    final i = invs.first;
    final from = i.level, to = i.level + 1;
    final cost =
        invs.fold<int>(0, (a, x) => a + upgradeCost(x.price, x.level + 1));
    final dur = upgradeDuration(i.kind, i.price, to);
    return GardenUpgradePreview(
      perk: _land(it)?.perk,
      name: it.spec.label,
      kind: it.kind,
      variant: it.variant,
      dir: it.dir,
      time: art.time,
      from: from,
      to: to,
      cost: cost,
      duration: dur == Duration.zero ? '' : formatUpgradeTime(dur),
      count: invs.length,
      blocker: cost > WalletStore.instance.gold.value
          ? 'Altın yetmiyor'
          : dur > Duration.zero &&
                  _busyBuilders + invs.length > kUpgradeBuilders
              ? 'Ustalar meşgul'
              : null,
    );
  }

  final _plotLooks = <String, int>{};
  Object? _plotLooksKey;

  /// Tarla görünüşleri yalnız yerleşim ya da eldeki eşya değişince hesaplanır.
  int _plotLookOf(GardenItem it) {
    final key = (_layout, _edit.dragging?.uid, _edit.followers.length);
    if (key != _plotLooksKey) {
      _plotLooksKey = key;
      _plotLooks.clear();
      final plots = _layout.itemsOfKind(kCropPlot);
      for (final p in plots) {
        _plotLooks[p.uid] = plotLook(p, plots, skip: _edit.isLifted);
      }
    }
    return _plotLooks[it.uid] ?? 0;
  }

  /// Mevsimi olmayan, işi de sürmeyen meyve ağacı dinlenir (yapraksız).
  GardenItem _lookOf(GardenItem it) {
    // Tarlanın kenarı komşularına göre değişir (garden_soil.dart).
    if (it.kind == kCropPlot) {
      var look = _plotLookOf(it);
      // Yön 3 aynalanarak çizilir: sağdaki komşu resimde solda durmalı.
      if (facingMirrored(it.dir)) {
        look = look & ~(kPlotE | kPlotW) |
            (look & kPlotE != 0 ? kPlotW : 0) |
            (look & kPlotW != 0 ? kPlotE : 0);
      }
      return GardenItem(it.uid, it.kind, it.x, it.y,
          variant: look, dir: it.dir);
    }
    if (!kFruitBuildings.contains(it.kind)) return it;
    final st = _farm.state.value;
    final job = _farm.jobFor(it.uid);
    // Yeni çizimin meyvesi dalındadır: büyürken meyvesiz hâli görünür.
    if (job != null &&
        drawsNew(it.kind, it.dir) &&
        job.progress(_farm.now()) < 1) {
      return GardenItem(it.uid, it.kind, it.x, it.y,
          variant: kRestingVariant, dir: it.dir);
    }
    if (!st.loaded ||
        job != null ||
        st.settings.grows(recipesOf(it.kind).first.id, _time.season)) {
      return it;
    }
    return GardenItem(it.uid, it.kind, it.x, it.y,
        variant: kRestingVariant, dir: it.dir);
  }

  /// Görünümleri ve inşaat iskelelerini arka planda pişirir.
  void _ensureExtras() {
    final art = _art;
    if (art == null) return;
    _ensureFarmArt();
    art.ensureLooks([
      for (final it in _layout.items) ...[
        (_lookOf(it), _shownLevel(it)),
        // Meyve olgunlaşınca beklemeden değişsin.
        if (kFruitBuildings.contains(it.kind)) (it, _shownLevel(it)),
        if (_invByUid[it.uid] case final i? when i.upgrading(_nowMs))
          (_lookOf(it), i.level),
      ],
      // Komşuluk sürüklerken de değişir: bütün kenar biçimleri hazır dursun.
      for (final (lv, dir) in {
        for (final it in _layout.itemsOfKind(kCropPlot))
          (_shownLevel(it), it.dir)
      })
        for (var v = 0; v < kPlotLooks; v++)
          (GardenItem('', kCropPlot, 0, 0, variant: v, dir: dir), lv),
      if (_placement case final p?)
        for (final dir in facingCycle(p.item.kind))
          (p.item.turned(dir), _shownLevel(p.item)),
      if (_chain case final c?)
        for (final dir in facingCycle(c.kind))
          (
            GardenItem('shop-ghost', c.kind, 0, 0,
                variant: c.variant, dir: dir),
            1
          )
    ]).then((added) {
      if (added && mounted && _art == art) setState(() {});
    });
    final wanted = <String, PixelCanvas Function(GardenTime)>{};
    for (final it in _layout.items) {
      for (var f = 1; f < (kWoodFrames[it.kind] ?? 0); f++) {
        wanted['wood:${it.kind}:${it.dir}:$f'] =
            (t) => paintWoodFrame(it.kind, f, t, dir: it.dir);
      }
    }
    if (newLook.value) {
      for (final it in _layout.items) {
        final n = liveFrames(it.kind, it.dir, art.time.season);
        final level = _shownLevel(it);
        for (var f = 1; f < n; f++) {
          wanted[_liveKey(it, level, f)] = (t) =>
              paintLive(it.kind, it.variant, it.dir, level, f, t) ??
              paintLook(it.kind, it.variant, it.dir, level, t);
        }
      }
    }
    for (final i in _invByUid.values) {
      if (!kUpgradableKinds.contains(i.kind)) continue;
      final k = _layout.itemByUid(i.placedUid!)?.spec;
      if (k == null) continue;
      if (i.upgrading(_nowMs)) {
        for (var f = 0; f < 4; f++) {
          wanted['scaf:${k.w}x${k.h}:$f'] =
              (t) => carryOr('scaf', paintScaffold(k.w, k.h, f), t);
        }
      }
    }
    for (final r in GardenResource.values) {
      for (var f = 0; f < 2; f++) {
        wanted['bubble:${r.name}:$f'] = (_) => paintCollectBubble(r.name, f);
      }
    }
    art.ensureExtras(wanted).then((added) {
      if (added && mounted && _art == art) _repaint.value++;
    });
  }

  /// Saniyede bir: biten inşaatı kutlar, seçim çubuğundaki süreyi günceller.
  void _upgradeTick() {
    if (!mounted) return;
    final now = _nowMs;
    _refreshMarks();
    _lifeGuides();
    for (final m in _marks) {
      final it = m.item;
      if (m.work != null && it.kind == 'firePit' && !_edit.isLifted(it.uid)) {
        _fx.puff(it.x.toDouble(), _layout.worldY(it.y) - it.spec.ay.toDouble());
      }
    }
    final done = [
      for (final e in _building.entries)
        if (e.value <= now) e.key
    ];
    for (final uid in done) {
      _building.remove(uid);
      _builders.finish(uid);
      final it = _layout.itemByUid(uid);
      final inv = _invByUid[uid];
      if (it == null || inv == null) continue;
      final wx = it.x.toDouble(), wy = _layout.worldY(it.y).toDouble();
      _sfx('build_done', wx, wy - 8);
      _fx.burst(wx, wy - 12, 16,
          const [Color(0xFFFFD86A), Color(0xFFFFFFFF), Color(0xFFF28AB0)],
          spread: 12, up: -10);
      _fx.hearts(wx, wy - 18, 3);
      _edit.triggerBounce(uid);
      _say('${it.spec.label} ${inv.level}. seviyeye yükseldi!');
    }
    if (done.isNotEmpty) {
      _progress.recompute();
      _ensureExtras();
    }
    final sel = _sel;
    // Seçili eşyanın ya da açık Yükseltmeler panelinin geri sayımı akar.
    if (done.isNotEmpty ||
        (sel != null &&
            (_farm.jobFor(sel) != null ||
                _farm.state.value.workingAt(sel, _farm.now()))) ||
        (sel != null && _building.containsKey(sel)) ||
        (_upOpen && _building.isNotEmpty)) {
      setState(() {});
    }
  }

  // Partnerin değiştirdiği bir grubu eski onayla yükseltme.
  String _upgradeKey(String uid, List<InventoryItem> items) =>
      'u:$uid:${items.map((i) => "${i.placedUid}@${i.at}@${i.level}").join(",")}';

  /// Seçili eşya (ya da seçili çit sırası) için yükseltme / hızlandırma.
  Future<void> _upgradeSelected({required bool rush}) async {
    final sel = _sel;
    if (sel == null || _upBusy) return;
    var invs = _upgradeTargets(sel, rush: rush);
    if (invs.isEmpty) return;
    var uids = [for (final i in invs) i.placedUid!];
    final key = rush
        ? 'r:$sel:${invs.first.at}:${invs.first.level}'
        : _upgradeKey(sel, invs);
    if (_armed != key) {
      setState(() => _armed = key);
      _sfx('fence_tap', 0, 0, gain: .6, rate: 1.3);
      return;
    }
    setState(() {
      _panelTargets = null;
      _armed = null;
      _upBusy = true;
    });
    if (invs.any((i) => i.id < 0)) {
      final (real, err) = await _adoptAll(invs);
      if (!mounted) return;
      if (real == null) {
        setState(() => _upBusy = false);
        _say(err ?? 'Eşya alınamadı.');
        return;
      }
      invs = real;
      uids = [for (final i in invs) i.placedUid!];
    }
    // Beklerken _upgradeTick kutlamış olabilir: önce inşaatta olanlar.
    final wasBuilding = {
      for (final u in uids)
        if (_building.containsKey(u)) u
    };
    String? err;
    final succeeded = <String>[];
    for (final i in invs) {
      final current = _invByUid[i.placedUid];
      if (current == null ||
          current.level != i.level ||
          current.upgrading(_nowMs) != rush) {
        err = 'Eşyanın durumu değişti.';
        break;
      }
      if (!rush) {
        if (WalletStore.instance.gold.value <
            upgradeCost(i.price, i.level + 1)) {
          err = 'Altın yetmiyor';
          break;
        }
        if (!kInstantUpgradeKinds.contains(i.kind) &&
            _busyBuilders >= kUpgradeBuilders) {
          err = 'Ustalar meşgul';
          break;
        }
      }
      final e = rush
          ? await WalletStore.instance.rush(i.id, expected: i)
          : await WalletStore.instance.upgrade(i.id, expected: i);
      if (e == null) {
        succeeded.add(i.placedUid!);
      } else {
        err = e;
        break;
      }
    }
    if (!mounted) return;
    setState(() => _upBusy = false);
    final ok = succeeded.length;
    if (ok > 0) {
      final now = _nowMs;
      for (final u in succeeded) {
        final it = _layout.itemByUid(u);
        final inv = _invByUid[u];
        if (it == null || inv == null) continue;
        final wx = it.x.toDouble(), wy = _layout.worldY(it.y).toDouble();
        _edit.triggerBounce(u);
        if (inv.upgrading(now)) {
          _sfx('knock_house', wx, wy - 6);
          _fx.puff(wx, wy - 4);
        } else if (_building.remove(u) != null || !wasBuilding.contains(u)) {
          _builders.finish(u);
          _sfx('build_done', wx, wy - 8);
          _fx.burst(
              wx, wy - 10, 10, const [Color(0xFFFFD86A), Color(0xFFFFFFFF)],
              spread: 9, up: -8);
        }
      }
      final first = _invByUid[succeeded.first] ?? invs.first;
      final label = gardenKind(first.kind)?.label ?? 'Eşya';
      final name = ok == 1 ? label : '$ok ${label.toLowerCase()}';
      final summary = first.upgrading(now)
          ? '$name yükseltmesi başladı'
          : '$name yükseltildi';
      _say(err == null ? summary : '$summary · $err');
      if (!rush && first.upgrading(now)) {
        unawaited(showGuide(context, 'upgrade'));
      }
    } else {
      _say(err ?? 'Yükseltilemedi.');
    }
  }

  bool _upOpen = false;

  List<UpgradeGroup> _groups(int freeBuilders) => groupUpgrades([
        for (final it in _layout.items)
          if (kUpgradableKinds.contains(it.kind))
            if (_upInv(it.uid) case final i?)
              UpgradeCandidate(
                  uid: it.uid,
                  kind: it.kind,
                  variant: it.variant,
                  label: it.spec.label,
                  level: i.level,
                  price: i.price,
                  upgradeUntil: i.upgradeUntil),
      ],
          gold: WalletStore.instance.gold.value,
          freeBuilders: freeBuilders,
          now: _nowMs);

  // Panel grubu farklı konumlardaki eşyaları kapsar; sıra gibi taşınamaz.
  List<String>? _panelTargets;

  void _panelAction(List<String> uids, {bool rush = false}) {
    if (_upBusy || uids.isEmpty || _layout.itemByUid(uids.first) == null) {
      return;
    }
    _pickSuggestion(uids.first);
    _panelTargets = rush ? null : uids;
    unawaited(_upgradeSelected(rush: rush));
  }

  /// Şu an yükseltilebilecek (sürmeyen, en üst düzeyde olmayan) eşyalar.
  Iterable<String> get _arrowUids sync* {
    final now = _nowMs;
    for (final it in _layout.items) {
      if (!kUpgradableKinds.contains(it.kind)) continue;
      final i = _upInv(it.uid);
      if (i == null || i.upgrading(now) || i.level >= kMaxItemLevel) continue;
      yield it.uid;
    }
  }

  /// Panelde bir satıra dokunuldu: kamera eşyaya gider, eşya seçilir.
  void _pickSuggestion(String uid) {
    final it = _layout.itemByUid(uid);
    if (it == null) return;
    _select(uid);
    _travelTo(Offset(it.x.toDouble(), _layout.worldY(it.y) - it.spec.ay / 2));
    _repaint.value++;
  }

  /// Kamera [w] noktasına yavaş yavaş kayar; dokunan parmak yolu keser.
  /// Yolun kaç saniye sürdüğünü döndürür.
  double _travelTo(Offset w) {
    final to =
        _clamp(Offset(_view.width / 2, _view.height / 2 - 20) - w * _u, _u);
    final far = (to - _pan).distance;
    if (_reduced || _view.isEmpty || far < 1) {
      _centerOn(w);
      return 0;
    }
    final sec = (.9 + far / _view.width * 1.1).clamp(1.1, 2.8);
    setState(() {
      _upOpen = false;
      _fling = _glide = Offset.zero;
      _snapT = -1;
      _trip = (from: _pan, to: to, sec: sec);
      _tripT = 0;
    });
    return sec;
  }

  /// Kamera dünyadaki [w] noktasını ortalar.
  void _centerOn(Offset w) {
    setState(() {
      _upOpen = false;
      _fling = Offset.zero;
      _trip = null;
      _snapT = -1;
      _pan =
          _clamp(Offset(_view.width / 2, _view.height / 2 - 20) - w * _u, _u);
    });
    _camChanged();
  }

  List<InventoryItem> _upgradeTargets(String sel, {required bool rush}) {
    final i = _upInv(sel);
    if (i == null) return const [];
    if (rush) return i.upgrading(_nowMs) ? [i] : const [];
    if (i.level >= kMaxItemLevel) return const [];
    final Iterable<String> uids =
        _panelTargets ?? (_selRow.length > 1 ? _selRow : {sel});
    final now = _nowMs;
    return [
      for (final u in uids)
        if (_upInv(u) case final r?
            when r.kind == i.kind && r.level == i.level && !r.upgrading(now))
          r
    ];
  }

  /// Köyle gelip envantere alınamayanlar (hediye yatakları, usta kulübesi…).
  static const _notAdoptable = {'bed', 'builderHut', 'hiveTree'};

  /// Köyle gelen ve çantaya alınabilen / yükseltilebilen eşya mı.
  bool _adoptable(GardenItem it) =>
      !it.uid.startsWith('shop-') &&
      !it.uid.startsWith('obs-') &&
      !_notAdoptable.contains(it.kind) &&
      kShopItems.any((s) => s.kind == it.kind);

  /// Envanterdeki eşya; köy eşyası için henüz sahiplenilmemiş "sanal" kayıt
  /// (id -1): düğmeler ve fiyatlar hemen görünür, onaylayınca sahiplenilir.
  InventoryItem? _upInv(String uid) {
    final real = _invByUid[uid];
    if (real != null) return real;
    final it = _layout.itemByUid(uid);
    if (it == null || !_adoptable(it)) return null;
    final price = (kShopItems
                .where((s) =>
                    s.kind == it.kind &&
                    (s.variant == null || s.variant == it.variant))
                .firstOrNull ??
            kShopItems.firstWhere((s) => s.kind == it.kind))
        .price;
    return InventoryItem(
        id: -1,
        kind: it.kind,
        variant: it.variant,
        price: price,
        boughtBy: 0,
        at: 0,
        placedUid: uid,
        free: true);
  }

  /// Sanal kayıtları (köy eşyalarını) envantere alır; seçimi yeni uid'lere
  /// taşır. Gerçek kayıtları döner; biri alınamazsa (null, neden).
  Future<(List<InventoryItem>?, String?)> _adoptAll(
      List<InventoryItem> invs) async {
    final out = <InventoryItem>[];
    final renamed = <String, String>{};
    String? err;
    for (final i in invs) {
      if (i.id >= 0) {
        out.add(i);
        continue;
      }
      final it = _layout.itemByUid(i.placedUid!);
      if (it == null) continue;
      final (uid, e) = await WalletStore.instance
          .adopt(it.uid, it.kind, it.variant, it.x, it.y, dir: it.dir);
      if (uid == null) {
        err = e;
        break;
      }
      renamed[it.uid] = uid;
      final real = WalletStore.instance.inventory.value
          .where((r) => r.placedUid == uid)
          .firstOrNull;
      if (real != null) out.add(real);
    }
    // Yarıda kalsa da alınanların seçimi yeni kimliğe geçer.
    if (renamed.isNotEmpty && mounted) {
      _onInventory();
      setState(() {
        if (renamed[_sel] case final n?) _sel = n;
        if (_selRow.isNotEmpty) {
          _selRow = {for (final u in _selRow) renamed[u] ?? u};
        }
      });
    }
    return err == null ? (out, null) : (null, err);
  }

  /// Çalışan usta sayısı: çantadaki eşyanın inşaatı da bir ustayı tutar
  /// (sunucu da öyle sayar).
  int get _busyBuilders {
    final now = _nowMs;
    return WalletStore.instance.inventory.value
        .where((i) => i.upgrading(now))
        .length;
  }

  /// Çubuktaki yükseltme düğmeleri.
  List<GardenSelectAction> _upgradeActions(GardenItem it, bool rowOn) {
    final i = _upInv(it.uid);
    if (i == null || !kUpgradableKinds.contains(i.kind)) return const [];
    final now = _nowMs;
    if (i.upgrading(now)) {
      final left = i.upgradeUntil! - now;
      final armed = _armed == 'r:${it.uid}:${i.at}:${i.level}';
      return [
        GardenSelectAction(Icons.bolt_rounded, armed ? 'Onayla' : 'Hızlandır',
            () {
          unawaited(_upgradeSelected(rush: true));
        },
            accent: true,
            armed: armed,
            enabled: !_upBusy,
            badge: '${rushCost(left)} altın'),
      ];
    }
    if (i.level >= kMaxItemLevel) return const [];
    final row = _upgradeTargets(it.uid, rush: false);
    final cost =
        row.fold<int>(0, (a, r) => a + upgradeCost(r.price, r.level + 1));
    final dur = upgradeDuration(i.kind, i.price, i.level + 1);
    final key = _upgradeKey(it.uid, row);
    final armed = _armed == key;
    final busy =
        _busyBuilders + row.length > kUpgradeBuilders && dur > Duration.zero;
    return [
      GardenSelectAction(
          Icons.arrow_upward_rounded, armed ? 'Onayla' : 'Yükselt', () {
        unawaited(_upgradeSelected(rush: false));
      },
          accent: true,
          // İlk basış her zaman önizlemeyi açar; onay için usta ve altın gerekir.
          enabled: !_upBusy &&
              (!armed || (!busy && WalletStore.instance.gold.value >= cost)),
          armed: armed,
          badge: '$cost altın'),
    ];
  }

  Timer? _lpTimer;
  ModalRoute<Object?>? _route;
  int _loadId = 0, _rebakeId = 0, _frame = -1;
  Duration _last = Duration.zero;
  double _elapsed = 0;
  final _later = <(double, VoidCallback)>[];

  // Uzun basma ve sürükleme işaretçi takibi (ekran/görünüm koordinatı).
  final _pointers = <int>{};
  int? _pressPointer;

  /// Yerleştirirken parmak henüz sürüklemedi (kalkarsa dokunuş sayılır).
  bool _placeTap = false;

  /// Yerleştirirken parmak eşyanın üstünde başladı: eşyayı o sürükler.
  bool _placeHold = false;
  Offset _pressDownScreen = Offset.zero;
  Offset _dragScreen = Offset.zero;
  bool _suppressTap = false;
  final Map<String, (int, int)> _pendingLocalMoves = {};

  /// Clash of Clans usulü seçim: dokunulan eşya seçili kalır, alttaki çubuk
  /// açılır; seçili eşya uzun basmadan doğrudan sürüklenir. [_selRow] doluysa
  /// bütün çit sırası birlikte seçilidir.
  String? _sel;
  Set<String> _selRow = const {};
  bool _pressOnSel = false;
  bool _resetDialogOpen = false;

  // Kamera: ekran = dünya * _u + _pan (mantıksal piksel).
  double _u = 0, _dpr = 1;
  Offset _pan = Offset.zero;
  Size _view = Size.zero;
  double _gu = 0;
  Offset _gWorld = Offset.zero, _focal = Offset.zero;
  int _gPointers = 0;

  /// Süren hareket kamerayı gerçekten sürüyor (eşya sürüklemesi değil).
  bool _camGesture = false;
  Offset _fling = Offset.zero;

  /// Kameranın kendiliğinden gideceği kalan yol ([_reveal]).
  Offset _glide = Offset.zero;

  /// Hikâyenin gösterdiği yere yumuşak yolculuk ([_travelTo]).
  ({Offset from, Offset to, double sec})? _trip;
  double _tripT = 0;
  double _snapT = -1, _snapFrom = 0, _snapTo = 0;

  /// İlk açılış ipucu: cihazda bir kez gösterilir ([_tipOnce]).
  bool _hint = false;
  double _hintUntil = 6;
  int _knownLevel = 0;

  /// Bu oturumda kutlanan en yüksek seviye (eşya kaldırıp geri koymak aynı
  /// seviyeyi yeniden kutlamasın).
  int _celebrated = 0;
  bool _celebrating = false;

  void _onProgress() {
    final lv = _progress.progress.value.level;
    if (lv > _knownLevel) unawaited(_celebrate());
    _knownLevel = lv;
  }

  Future<void> _celebrate() async {
    if (_celebrating) return;
    _celebrating = true;
    try {
      while (mounted) {
        final lv = _progress.progress.value.level;
        if (lv <= _celebrated) break;
        _celebrated = lv;
        await showLevelUp(context, lv);
        // Rehber kutlamadan sonra gelir, üstüne binmez.
        if (mounted && lv >= 2) unawaited(showGuide(context, 'lands'));
      }
    } finally {
      _celebrating = false;
    }
  }

  /// Kısa bildirim (ekranın üstünde küçük bir hap; kendiliğinden kaybolur).
  String? _toastText;
  int _toastId = 0;
  Timer? _toastTimer;

  /// Öğretici ipuçları bu cihazda yalnız bir kez gösterilir.
  static Set<String>? _tipsSeen;
  static const _tipsKey = 'garden_tips_seen';

  Future<Set<String>> _loadTips() async {
    if (_tipsSeen case final t?) return t;
    try {
      final p = await SharedPreferences.getInstance();
      return _tipsSeen = {...?p.getStringList(_tipsKey)};
    } catch (_) {
      return _tipsSeen = <String>{};
    }
  }

  /// [key] ipucu daha önce gösterilmediyse true döner ve gösterilmiş sayar.
  Future<bool> _tipOnce(String key) async {
    final seen = await _loadTips();
    if (!seen.add(key)) return false;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_tipsKey, seen.toList());
    } catch (_) {}
    return true;
  }

  /// Öğretici bir cümle: bu cihazda yalnız ilk kez söylenir.
  void _tip(String key, String text) {
    unawaited(_tipOnce(key).then((first) {
      if (first && mounted) _say(text);
    }));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(showGuide(context, 'garden_welcome').then((_) async {
        if (await _tipOnce('drag') && mounted) {
          setState(() {
            _hintUntil = _elapsed + 6;
            _hint = true;
          });
        }
      }));
      unawaited(showGuide(context, 'new_look'));
    });
    _edit
      ..owned = _layout.owned
      ..avoid = _coversPlaque;
    _lands.addListener(_onSyncChanged);
    _fx.relayout(_layout);
    _life.relayout(_layout);
    _critters.relayout(_layout);
    _builders.relayout(_layout, reset: true);
    _audio.load();
    _sync.changes.addListener(_onSyncChanged);
    _rememberCrops();
    _refreshMarks();
    if (_farm.state.value.loaded) {
      _orderCount = _farm.state.value.stat('order');
    }
    _flights.onLand = () => _barnBump.value++;
    _farmLife
      ..levelOf = _farmLevel
      ..isLifted = _edit.isLifted;
    _farm.state.addListener(_farmChanged);
    GardenAlerts.instance.listen(_say, () => _route?.isCurrent == true);
    unawaited(_farm.refresh());
    _sync.startPolling();
    unawaited(_sync.refresh());
    _load();
    if (!_farm.state.value.loaded) unawaited(_recallSeason());
    _refreshPlants();
    if (_sync case final GardenSync g) {
      // Açılışta kumbara zaten tazelenir; bu sürümden sonraki her değişiklik
      // (partnerin ilk hamlesi dahil) yeniden tazeletir.
      _seenRev = g.rev;
      WalletStore.instance.refresh();
      // Bahçeye günün ilk gelişi: küçük altın hediyesi (günde bir kez).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) GoldRewards.instance.maybeClaimDaily(context).ignore();
      });
    }
    _progress.start();
    unawaited(Future.wait([_progress.refresh(), _farm.refresh()]).then((_) {
      if (!mounted) return;
      _celebrated = _knownLevel = _progress.progress.value.level;
      _progress.progress.addListener(_onProgress);
      // Partner arazi almış olsa da tanıtım (tabelalar, sıra) bu oyuncuya
      // ayrıca gösterilir; alınacak arazi kalmadıysa gerek yok.
      // Yanıt ilk kareden önce de gelebilir; hoş geldin ve yeni görünüm
      // rehberleri sırada öndedir.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final owned = _lands.value;
        if (_knownLevel >= 2 && owned.length < kGardenLands.length) {
          unawaited(showGuide(context, 'lands'));
        }
        if (owned.isNotEmpty) unawaited(showGuide(context, 'lands_bought'));
      });
    }));
    WalletStore.instance.inventory.addListener(_onInventory);
    WalletStore.instance.gold.addListener(_onGold);
    _onInventory();
    _ticker.start();
    _upTimer =
        Timer.periodic(const Duration(seconds: 1), (_) => _upgradeTick());
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if ((_route?.isCurrent ?? true) &&
          socialPageVisible() &&
          (_farm.state.value.loaded || _hasFarm(_layout))) {
        unawaited(_farm.refresh());
      }
      _refreshPlants();
      _applyTime();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    _reduced = MediaQuery.disableAnimationsOf(context);
    _cutFx.reduced = _reduced;
  }

  /// Tabela yazıları (hediye başına bir kez dizilir) ve başlık.
  final _texts = <int, ui.Paragraph>{};
  ui.Paragraph? _titleText;
  bool? _titleDark;

  ui.Paragraph _para(String text, double size, Color color) {
    final b = ui.ParagraphBuilder(ui.ParagraphStyle(
      textAlign: TextAlign.center,
      fontFamily: 'Alagard',
      fontSize: size,
      height: 1.05,
    ))
      ..pushStyle(ui.TextStyle(
        color: color,
        fontFamily: 'Alagard',
        fontSize: size,
        height: 1.05,
      ))
      ..addText(text);
    final p = b.build()..layout(const ui.ParagraphConstraints(width: 600));
    return p
      ..layout(ui.ParagraphConstraints(
        width: p.maxIntrinsicWidth.ceilToDouble() + 1,
      ));
  }

  ui.Paragraph _plaqueText(int i) =>
      _texts[i] ??= _para('${_gifts[i].title}\n${_gifts[i].date}', 12, _ink);

  ui.Paragraph _title(bool dark) {
    final t = _titleText;
    if (t != null && _titleDark == dark) return t;
    t?.dispose();
    _titleDark = dark;
    return _titleText =
        _para('Aşk Bahçesi', 22, dark ? const Color(0xFFFFE9C2) : _ink);
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _progress.progress.removeListener(_onProgress);
    _progress.stop();
    WalletStore.instance.inventory.removeListener(_onInventory);
    WalletStore.instance.gold.removeListener(_onGold);
    _upTimer?.cancel();
    _lands.removeListener(_onSyncChanged);
    _sync.changes.removeListener(_onSyncChanged);
    GardenAlerts.instance.remove(_say);
    _farm.state.removeListener(_farmChanged);
    _farmLife.dispose();
    _flights.dispose();
    _cutFx.dispose();
    _barnBump.dispose();
    _sync.stopPolling();
    _lpTimer?.cancel();
    for (final p in _texts.values) {
      p.dispose();
    }
    _ghostLabel?.dispose();
    _titleText?.dispose();
    _ticker.dispose();
    _clockTimer?.cancel();
    _audio.dispose();
    _art?.dispose();
    _repaint.dispose();
    _cam.dispose();
    super.dispose();
  }

  void _load() {
    final id = ++_loadId;
    final layout = _layout, time = _time;
    unawaited(_farmLife.load(time));
    GardenArt.load(layout, time).then((art) {
      if (!mounted || id != _loadId) {
        art.dispose();
        return;
      }
      final old = _art;
      setState(() {
        _art = art;
        _spots = _buildSpots(_layout, art.time);
      });
      if (layout != _layout) _rebakeBackground();
      _ensureSprites();
      if (old != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      }
    });
  }

  void _rebakeBackground() {
    final art = _art;
    if (art == null) {
      _load();
      return;
    }
    final id = ++_rebakeId;
    final next = _layout;
    art.rebakeBackground(next).then((oldBg) {
      if (oldBg == null) return;
      if (!mounted || id != _rebakeId || _art != art) {
        oldBg.dispose();
        return;
      }
      _repaint.value++;
      WidgetsBinding.instance.addPostFrameCallback((_) => oldBg.dispose());
    });
  }

  int? _seenRev;

  void _onSyncChanged() {
    if (!mounted) return;
    final sync = _sync;
    // Sıfırlarken rev bir an null olur: o ara tazeleme sunucu sıfırlamadan
    // önceki envanteri getirirdi.
    if (sync is GardenSync && sync.rev != null && sync.rev != _seenRev) {
      // Öteki oyuncunun yükseltmesi, alışverişi ya da yerleştirmesi. (Önbellek
      // yokken ilk yükleme: açılıştaki tazeleme yeter.)
      if (_seenRev != null) WalletStore.instance.refresh();
      unawaited(_farm.refresh());
      _seenRev = sync.rev;
    }
    final prev = _layout;
    final next = prev.withMoves(_syncMoves, lands: _lands.value);
    final plantsBefore = Map.of(_growing);
    _refreshPlants(ensure: false);
    var changed = !setEquals(prev.owned, next.owned) ||
        next.items.length != prev.items.length ||
        next.items.any((it) => prev.itemByUid(it.uid) == null) ||
        !_sameGrowing(plantsBefore, _growing);
    var catHopped = false;
    final renamed = _adoptedNow(prev, next);
    for (final it in next.items) {
      final old = prev.itemByUid(it.uid);
      if (old == null) {
        // Yeni konan eşya kedinin üstüne geldiyse kedi içinde kalmasın.
        if (!it.uid.startsWith('obs-') &&
            !renamed.containsValue(it.uid) &&
            _cat.hopAside(next.itemWorldFootprint(it))) {
          catHopped = true;
        }
        continue;
      }
      if (old.x == it.x &&
          old.y == it.y &&
          old.dir == it.dir &&
          old.kind == it.kind &&
          old.variant == it.variant) {
        continue;
      }
      changed = true;
      final local = _pendingLocalMoves[it.uid];
      if (local != null && local.$1 == it.x && local.$2 == it.y) {
        _pendingLocalMoves.remove(it.uid);
      } else if ((old.x != it.x || old.y != it.y) && !_edit.isLifted(it.uid)) {
        // Öteki oyuncunun taşıması (veya sıfırlama): 0.6 sn yumuşak kayma.
        _edit.startGlide(
          it.uid,
          old.x.toDouble(),
          old.y.toDouble(),
          it.x.toDouble(),
          it.y.toDouble(),
          duration: kEditSyncGlideDuration,
        );
      }
      if (_cat.hopAside(next.itemWorldFootprint(it))) {
        catHopped = true;
      }
    }
    if (!changed) return;
    _layout = next;
    if (renamed.isNotEmpty) {
      if (renamed[_sel] case final uid?) _sel = uid;
      _selRow = {for (final uid in _selRow) renamed[uid] ?? uid};
    }
    // Seçili eşya kesildi ya da ortak kaldırdı: çubuk ve düğmeler geri gelsin.
    if (_sel case final sel? when next.itemByUid(sel) == null) {
      _sel = null;
      _selRow = const {};
      _trayArm = null;
    } else if (_selRow.any((uid) => next.itemByUid(uid) == null)) {
      final left = {
        for (final uid in _selRow)
          if (next.itemByUid(uid) != null) uid
      };
      _selRow = left.length > 1 ? left : const {};
    }
    _edit.owned = next.owned;
    if (_edit.dragging case final lead? when !(_placement?.busy ?? false)) {
      final fromBag = _placement != null && !_placement!.moving;
      if (!fromBag &&
          [lead, ..._edit.followers]
              .any((it) => next.itemByUid(it.uid) == null)) {
        // Öteki oyuncu elde tutulan eşyayı (ya da sıranın bir parçasını)
        // kaldırdı: bırakınca kaydedilip geri gelmesin.
        _edit.cancelDrag();
        _placement = null;
        _releasePlace();
        _gPointers = 0;
      } else {
        _edit.revalidate(next.village, next.items, winter: _time.winter);
      }
    }
    _ensureSprites();
    _cat.updateLayout(_layout);
    _life.updateLayout(_layout);
    _critters.updateLayout(_layout);
    _builders.relayout(_layout);
    _fx.updateLayout(_layout);
    _spots = _buildSpots(_layout, _time);
    _refreshMarks();
    unawaited(_growFruit());
    if (catHopped) {
      _sfx('meow${1 + _rng.nextInt(3)}', _cat.x, _cat.y);
    }
    setState(() {});
    _rebakeBackground();
  }

  /// Köy eşyası çantaya alınınca yerine aynı yerde yeni kimlikli kopyası gelir
  /// (eski kimlik → yenisi); seçim onunla sürer.
  static Map<String, String> _adoptedNow(GardenLayout prev, GardenLayout next) {
    final out = <String, String>{};
    for (final it in next.items) {
      if (!it.uid.startsWith('shop-') || prev.itemByUid(it.uid) != null) {
        continue;
      }
      for (final old in prev.itemsOfKind(it.kind)) {
        if (!old.uid.startsWith('shop-') &&
            old.variant == it.variant &&
            old.x == it.x &&
            old.y == it.y &&
            next.itemByUid(old.uid) == null) {
          out[old.uid] = it.uid;
        }
      }
    }
    return out;
  }

  static bool _sameGrowing(
      Map<String, (int, bool, Thirst)> a, Map<String, (int, bool, Thirst)> b) {
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (b[e.key] != e.value) return false;
    }
    return true;
  }

  void _after(double seconds, VoidCallback f) =>
      _later.add((_elapsed + seconds, f));

  /// Ustaya dokunuldu: el sallar, ne yaptığını söyler.
  void _tapBuilder(GardenBuilder b) {
    _builders.poke(b);
    final name = b.who == 0 ? 'Pembe baretli usta' : 'Mavi baretli usta';
    final site = b.site;
    final until = site == null ? null : _building[site];
    final it = site == null ? null : _layout.itemByUid(site);
    if (until != null && it != null) {
      final left = Duration(milliseconds: max(0, until - _nowMs));
      _say('$name: "${it.spec.label} için ${formatUpgradeTime(left)} '
          'daha çalışacağım!"');
    } else if (_time.night) {
      _say('$name uyukluyor. Şşş…');
    } else {
      _say('$name çay molasında.');
      _tip(
          'builder', 'Bir eşyayı seçip "Yükselt"e basarsan hemen işe koyulur.');
    }
    _sfx('heart_pop', b.x, b.y - 10, gain: .6, rate: 1.2);
    _fx.hearts(b.x, b.y - 14, 1);
  }

  // ── Hava durumu (garden_weather.dart) ──────────────────────────────────
  GardenWeather _weather = GardenWeather.clear;
  double _weatherCheck = 0;

  void _updateWeather(double dt) {
    _weatherCheck -= dt;
    if (_weatherCheck > 0) return;
    _weatherCheck = 2;
    final prev = _weather;
    final w = GardenWeather.at(widget.clock(), _time.season,
        day: !_time.dark, mode: _farm.state.value.settings.weather);
    _weather = w;
    _audio.rain = w.rain;
    _audio.storm = w.storm;
    _critters.rain = w.rain;
    _fx.storm = w.storm;
    _builders
      ..rain = w.rain
      ..storm = w.storm;
    if (w.raining && !prev.raining) {
      final v = _audio.view;
      _audio.play('rain_patter', x: v.center.dx, y: v.center.dy, duck: false);
      if (_elapsed > 3) _say('Yağmur başladı; bahçe serinliyor.');
    } else if (w.storm > .05 && prev.storm <= .05 && _elapsed > 3) {
      _say('Tipi başladı; kar savruluyor. Ustalar kulübede.');
    } else if (w.rainbow > 0 && prev.rainbow == 0 && _elapsed > 3) {
      _say('Yağmur dindi, gökyüzünde gökkuşağı var!');
    }
    // Yağarken gölete damlalar düşer.
    if (w.raining && !_time.winter) {
      final l = _layout;
      for (var i = 0; i < 2 + (w.rain * 4).round(); i++) {
        final a = _rng.nextDouble() * pi * 2, r = sqrt(_rng.nextDouble()) * .8;
        _fx.ripple(
            l.pond.x + cos(a) * l.pondRx * r, l.pond.y + sin(a) * l.pondRy * r);
      }
    }
  }

  void _tick(Duration now) {
    final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = now;
    _elapsed += dt;
    if (_art == null) return;
    final cat = _cat;
    cat.update(dt, cozy: _time.winter || _time.dark);
    _edit.update(dt);
    _fx.update(dt, _time, cat);
    _life.update(dt, _time, cat.x, cat.y, catVisible: cat.visible);
    _critters.update(dt, _time, cat.x, cat.y, catVisible: cat.visible);
    _builders.update(dt, _time, _builderJobs());
    _farmLife.update(dt, _layout, _farm.state.value, _farm.now());
    if (_cartDue && (_route?.isCurrent ?? true)) {
      _cartDue = false;
      _farmLife.sendCart(_layout);
    }
    _flights.update(dt);
    if (_cutFx.active) _cutFx.update(dt);
    if (_munch case (final at, final where) when _elapsed >= at) {
      _munch = null;
      _sfx('eat_munch', where.dx, where.dy);
    }
    if (_hammerSparks.isNotEmpty) {
      for (final p in _hammerSparks) {
        p[2] += dt;
      }
      _hammerSparks.removeWhere((p) => p[2] > .3);
    }
    _updateWeather(dt);
    _audio.update(dt, _time, _layout,
        active: _route?.isCurrent ?? true,
        leaving: !(_route?.isActive ?? true));
    if (_later.isNotEmpty) {
      final due = _later.where((e) => e.$1 <= _elapsed).toList();
      _later.removeWhere((e) => e.$1 <= _elapsed);
      for (final e in due) {
        e.$2();
      }
    }
    _camStep(dt);
    if (_hint && _elapsed > _hintUntil) setState(() => _hint = false);
    final f = (_elapsed * 30).floor();
    if (f != _frame) {
      _frame = f;
      _repaint.value = f;
    }
  }

  // ── Kamera ──

  /// Bahçenin açıldığı yakınlık.
  static double _startU(Size s) => min(s.width / 140, s.height / 130);
  double get _minU => max(_view.width / _layout.w, _view.height / _layout.h);
  double get _maxU => max(_minU * 1.6, min(_view.width, _view.height) / 44);

  /// Birimi tam sayı fiziksel piksele yuvarlar: kareler keskin ve eşit.
  double _crisp(double u) {
    final k = max(1, (u * _dpr).round()) / _dpr;
    return k < _minU - 1e-6 ? (_minU * _dpr).ceil() / _dpr : k;
  }

  /// Kamera bahçenin altından bu kadar (mantıksal piksel) fazla iner: en
  /// alttaki eşyalar seçim çubuğunun altında kalmasın, dokunulabilsin. Bu
  /// şeride zeminin devamı çizilir (garden_frame.dart).
  static const _bottomPad = 64.0;

  /// Yatay düzende kenardaki eşya yan düğmelerin altından bu kadar çıkar.
  double _sidePad = 0;

  Offset _clamp(Offset p, double u) {
    double c(double v, double size, double view,
            [double pad = 0, double lead = 0]) =>
        size + lead <= view
            ? (view - size) / 2
            : v.clamp(view - size - pad, lead);
    return Offset(
      c(p.dx, _layout.w * u, _view.width, _sidePad, _sidePad),
      c(p.dy, _layout.h * u, _view.height, _bottomPad),
    );
  }

  Offset _screenToWorld(Offset screenPos) =>
      _u <= 0 ? Offset.zero : (screenPos - _pan) / _u;

  Offset _screenToVillage(Offset screenPos) {
    final w = _screenToWorld(screenPos);
    return Offset(w.dx, w.dy - _layout.ground);
  }

  void _setView(Size size, double dpr) {
    if (size == _view && dpr == _dpr && _u > 0) return;
    final center =
        _u > 0 ? (Offset(_view.width / 2, _view.height / 2) - _pan) / _u : null;
    _view = size;
    _dpr = dpr;
    if (size.isEmpty) return;
    if (center == null) {
      // İlk açılış: başlık ve ilk hediye yatağı kadrajda rahatça görünür.
      _u = _crisp(max(_minU, _startU(size)));
      // Tabela yeni görünümde çatının solundadır; açılış hep evin ortasıdır.
      var cx = _layout.village.titleX + 31.0;
      var topY = 0.0;
      if (_gifts.isNotEmpty) {
        final p0 = _layout.plaque(0);
        final viewW = size.width / _u;
        final viewH = size.height / _u;
        if ((p0.center.dx - cx).abs() > viewW * 0.40) {
          // İlk yatak sırasını (bed-0..2) ekrana dengeli ortala.
          var sumX = 0.0, count = 0;
          for (var i = 0; i < min(3, _layout.beds.length); i++) {
            final bx = _layout.beds[i].x.toDouble();
            if ((bx - p0.center.dx).abs() < viewW * 0.75) {
              sumX += bx;
              count++;
            }
          }
          cx = count > 0 ? sumX / count : p0.center.dx;
          // İlk hediye yine de ekran içinde kalsın.
          final minCx = p0.left - 12 + viewW / 2;
          final maxCx = p0.right + 12 - viewW / 2;
          if (maxCx <= minCx) {
            cx = cx.clamp(maxCx, minCx);
          }
        }
        if (p0.bottom + 8 > viewH) {
          topY = (p0.center.dy - viewH * 0.55)
              .clamp(0.0, max(0.0, _layout.h - viewH));
        }
      }
      _pan = _clamp(Offset(size.width / 2 - cx * _u, -topY * _u), _u);
    } else {
      // Ekran döndü: ortadaki nokta ortada kalır. Eski boya göre süren
      // yakınlaşma ve kaydırma yeni sınırların dışına götürmesin.
      _fling = _glide = Offset.zero;
      _trip = null;
      _snapT = -1;
      _u = _crisp(_u.clamp(_minU, _maxU));
      _pan = _clamp(Offset(size.width / 2, size.height / 2) - center * _u, _u);
    }
    _syncView();
  }

  void _syncView() {
    if (_u <= 0) return;
    _audio.view = Rect.fromLTWH(
        -_pan.dx / _u, -_pan.dy / _u, _view.width / _u, _view.height / _u);
  }

  void _camChanged() {
    _syncView();
    _cam.value++;
  }

  Matrix4 get _matrix {
    final x = (_pan.dx * _dpr).round() / _dpr;
    final y = (_pan.dy * _dpr).round() / _dpr;
    return Matrix4(_u, 0, 0, 0, 0, _u, 0, 0, 0, 0, 1, 0, x, y, 0, 1);
  }

  void _scaleStart(ScaleStartDetails d) {
    _camGesture = !_itemHeld && !_strokeGesture;
    if (!_camGesture) return;
    _placeTap = false;
    _fling = _glide = Offset.zero;
    _trip = null;
    _snapT = -1;
    _gu = _u;
    _focal = d.localFocalPoint;
    _gWorld = (d.localFocalPoint - _pan) / _u;
    _gPointers = d.pointerCount;
  }

  void _scaleUpdate(ScaleUpdateDetails d) {
    if (_itemHeld || _strokeGesture) {
      _camGesture = false;
      return;
    }
    if (d.pointerCount != _gPointers || !_camGesture) {
      _camGesture = true;
      _gPointers = d.pointerCount;
      _gu = _u / (d.scale == 0 ? 1 : d.scale);
      _gWorld = (d.localFocalPoint - _pan) / _u;
    }
    final u = (_gu * d.scale).clamp(_minU * .9, _maxU * 1.1);
    _u = u;
    _focal = d.localFocalPoint;
    _pan = _clamp(d.localFocalPoint - _gWorld * u, u);
    _camChanged();
  }

  void _scaleEnd(ScaleEndDetails d) {
    if (_itemHeld || _strokeGesture) return;
    // Eşyayı bırakan parmağın hızı haritayı fırlatmaz.
    if (_camGesture && (_u - _gu).abs() < 1e-3 && d.pointerCount == 0) {
      _fling = d.velocity.pixelsPerSecond;
    }
    _camGesture = false;
    _snapZoom(_focal);
  }

  void _snapZoom(Offset focal) {
    final target = _crisp(_u.clamp(_minU, _maxU));
    if ((target - _u).abs() < 1e-4) return;
    _snapFrom = _u;
    _snapTo = target;
    _snapT = 0;
    _focal = focal;
  }

  void _wheel(PointerSignalEvent e) {
    if (_itemHeld || _stroke != null || e is! PointerScrollEvent) {
      return;
    }
    final w = (e.localPosition - _pan) / _u;
    _u = (_u * exp(-e.scrollDelta.dy / 400)).clamp(_minU, _maxU);
    _pan = _clamp(e.localPosition - w * _u, _u);
    _snapZoom(e.localPosition);
    _camChanged();
  }

  void _camStep(double dt) {
    var changed = false;
    if (_stroke != null) {
      // Araç kenara yaklaşınca kamera hafifçe kayar, yeni tarlalar gelir.
      final next = _clamp(
          _pan + computeEdgeAutoScroll(_strokePos, _view, maxSpeed: 130) * dt,
          _u);
      if (next != _pan) {
        _pan = next;
        _camChanged();
        _strokeTo(_strokePos);
      }
      return;
    }
    if (_itemHeld) {
      // Eşyaya yalnız dokunuldu: sürüklenene dek kenar kaydırmaz.
      if (_placement != null && _placeTap) return;
      // Sürüklerken ekran kenarına (40 px) yaklaşınca otomatik kaydır.
      final vel = computeEdgeAutoScroll(_dragScreen, _view);
      if (vel != Offset.zero) {
        final next = _clamp(_pan + vel * dt, _u);
        if (next != _pan) {
          _pan = next;
          changed = true;
          _dragTo(_dragScreen);
        }
      }
      if (changed) _camChanged();
      return;
    }
    if (_snapT >= 0) {
      _snapT = min(1, _snapT + dt / .2);
      final e = 1 - pow(1 - _snapT, 3);
      final w = (_focal - _pan) / _u;
      _u = _snapFrom + (_snapTo - _snapFrom) * e;
      _pan = _clamp(_focal - w * _u, _u);
      if (_snapT >= 1) _snapT = -1;
      changed = true;
    }
    if (_fling.distance > 12) {
      final before = _pan;
      _pan = _clamp(_pan + _fling * dt, _u);
      final moved = _pan - before;
      _fling = Offset(
            moved.dx.abs() < 1e-3 ? 0 : _fling.dx,
            moved.dy.abs() < 1e-3 ? 0 : _fling.dy,
          ) *
          exp(-4.2 * dt);
      changed = true;
    } else {
      _fling = Offset.zero;
    }
    if (_glide != Offset.zero) {
      final step = _reduced || _glide.distance < .6
          ? _glide
          : _glide * (1 - exp(-11 * dt));
      _glide -= step;
      final next = _clamp(_pan + step, _u);
      // Dünya kenarına dayandı: kalan yol boşa gitmesin.
      if (next == _pan) _glide = Offset.zero;
      _pan = next;
      changed = true;
    }
    if (_trip case final trip?) {
      _tripT = min(1.0, _tripT + dt / trip.sec);
      _pan = _clamp(
          Offset.lerp(
              trip.from, trip.to, Curves.easeInOutCubic.transform(_tripT))!,
          _u);
      if (_tripT >= 1) _trip = null;
      changed = true;
    }
    if (changed) _camChanged();
  }

  /// Seçilen eşya alttaki kutucukların altında ya da ekranın yanında
  /// kaldıysa kamera onu görünecek kadar kaydırır.
  void _reveal(GardenItem it) {
    if (_view.isEmpty) return;
    final hud = GardenHudLayout.of(_view, MediaQuery.paddingOf(context));
    final r = _layout.itemRect(it).scaled(_u, _pan);
    final low = _view.height - hud.bottom - 104, high = hud.toastTop;
    var dy = 0.0;
    if (r.bottom > low) dy = max(low - r.bottom, min(0.0, high - r.top));
    var dx = 0.0;
    if (r.width < _view.width - 24) {
      if (r.left < 12) dx = 12 - r.left;
      if (r.right > _view.width - 12) dx = _view.width - 12 - r.right;
    }
    _fling = Offset.zero;
    _glide = Offset(dx, dy);
    _trip = null;
  }

  // ── Düzenleme modu (uzun basma + sürükle-bırak) ──

  void _pointerDown(PointerDownEvent e) {
    _pointers.add(e.pointer);
    _glide = Offset.zero;
    _trip = null;
    if (_placement case final p?) return _placeDown(p, e);
    // Sürükleme sürerken ikinci parmak (avuç, yakınlaştırma denemesi) yok
    // sayılır; yoksa ilk parmak kalkınca sürükleme hiç bitmezdi.
    if (_pointers.length > 1 && (_edit.isDragging || _stroke != null)) return;
    if (_stroke != null || _trayPointer != null) {
      // Tohum tepsiden sürüklenirken bahçeye değen ikinci parmak.
      _suppressTap = true;
      return;
    }
    _suppressTap = false;
    _strokeArm = null;
    if (_pointers.length == 1) _strokeGesture = false;
    if (_pointers.length > 1) {
      _lpTimer?.cancel();
      _lpTimer = null;
      _pressPointer = null;
      return;
    }
    if (_edit.isDragging || _art == null || _u <= 0) return;
    _pressPointer = e.pointer;
    _pressDownScreen = e.localPosition;
    _dragScreen = e.localPosition;
    final at = _screenToWorld(e.localPosition);
    final hit = _findMovableAt(at);
    // Olgun ya da susuz tarladan başlayan sürükleme kamerayı değil aracı
    // hareket ettirir; basılı tutmak yine taşır.
    // Çapası kaldırılmış zincirin hayaleti yoktur, aracı da engellemez.
    if (_chain == null || _chainGhosts().isEmpty) {
      if (_farmTarget(hit, at) case final it?) _strokeArm = _toolFor(it);
    }
    _pressOnSel = hit != null &&
        _sel != null &&
        (hit.uid == _sel || _selRow.contains(hit.uid));
    _lpTimer?.cancel();
    _lpTimer = Timer(kEditLongPress, _onLongPressReady);
  }

  /// Yerleştirirken parmak indi: eşyanın üstündeyse onu tutar, dışındaysa
  /// harita kayar ve eşya dünyadaki yerinde kalır.
  void _placeDown(GardenPlacement p, PointerDownEvent e) {
    _suppressTap = true;
    _strokeArm = null;
    _strokeGesture = _pressOnSel = false;
    if (_pointers.length > 1) {
      // Sürüklenen eşya ikinci parmağı yok sayar. Henüz kıpırdamadıysa iki
      // parmak haritayı yakınlaştırır.
      if (!_placeHold || _placeTap) _releasePlace();
      return;
    }
    _releasePlace();
    if (p.busy || !_edit.isDragging || _u <= 0) return;
    // Kayan haritaya dokunmak onu durdurur, eşyayı çağırmaz.
    final rolling = _fling.distance > 60;
    _fling = Offset.zero;
    _pressPointer = e.pointer;
    _pressDownScreen = _dragScreen = e.localPosition;
    _placeHold = _onGhost(e.localPosition);
    _placeTap = _placeHold || !rolling;
    if (_placeHold) {
      _snapT = -1;
      _edit.regrab(_screenToVillage(_dragScreen));
    }
  }

  void _placeMove(PointerMoveEvent e) {
    _dragScreen = e.localPosition;
    if (_placeTap) {
      // Harita da ancak bu kadar kayınca yürümeye başlar.
      final slop = _placeHold ? kEditMoveSlop : kTouchSlop;
      if ((e.localPosition - _pressDownScreen).distance < slop) return;
      _placeTap = false;
    }
    if (_placeHold) _dragTo(e.localPosition);
  }

  void _placeUp(PointerUpEvent e) {
    if (e.pointer != _pressPointer) return;
    final tapped = _placeTap && !_placeHold;
    if (_placeHold) {
      // Yakınlaşma otururken tutulduysa yarım kalan oturma tamamlansın.
      _snapZoom(_focal = e.localPosition);
    }
    _releasePlace();
    if (!tapped || !_edit.isDragging || _placement!.busy) return;
    // Boş yere dokunuş: eşya dokunulan yere gelir.
    final x = _edit.ghostX, y = _edit.ghostY, valid = _edit.ghostValid;
    _edit.jumpTo(_screenToVillage(e.localPosition), _layout.village,
        _layout.items, _magnet,
        winter: _time.winter);
    _afterGhost(x, y, valid);
  }

  void _pointerMove(PointerMoveEvent e) {
    if (e.pointer != _pressPointer) return;
    if (_placement != null) return _placeMove(e);
    _dragScreen = e.localPosition;
    if (_stroke != null) return _strokeTo(e.localPosition);
    if (_edit.isDragging) {
      _dragTo(e.localPosition);
      return;
    }
    if ((e.localPosition - _pressDownScreen).distance >= kEditMoveSlop) {
      _lpTimer?.cancel();
      _lpTimer = null;
      if (_strokeArm case final tool? when _pointers.length == 1) {
        _strokeArm = null;
        _startStroke(tool);
        _strokeTo(_pressDownScreen);
        _strokeTo(e.localPosition);
        return;
      }
      if (_pressOnSel && _pointers.length == 1) {
        // Seçili eşya: uzun basmaya gerek yok, parmakla birlikte kalkar.
        _pressOnSel = false;
        final world = _screenToWorld(_pressDownScreen);
        final item = _findMovableAt(world);
        if (item != null && _beginDrag(item, world)) {
          _dragTo(e.localPosition);
          return;
        }
      }
      _pressPointer = null;
    }
  }

  void _pointerUp(PointerUpEvent e) {
    _pointers.remove(e.pointer);
    if (_placement != null) return _placeUp(e);
    if (e.pointer != _pressPointer) {
      // Güvenlik ağı: bütün parmaklar kalktı ama sürükleme açık kaldıysa bitir.
      if (_pointers.isEmpty && _edit.isDragging) {
        _pressPointer = null;
        _finishDrag();
      }
      return;
    }
    _lpTimer?.cancel();
    _lpTimer = null;
    _pressPointer = null;
    if (_stroke != null) return _endStroke();
    if (_edit.isDragging) {
      _finishDrag();
    }
  }

  void _pointerCancel(PointerCancelEvent e) {
    _pointers.remove(e.pointer);
    if (_placement != null) {
      if (e.pointer == _pressPointer) _releasePlace();
      return;
    }
    if (e.pointer != _pressPointer) {
      if (_pointers.isEmpty && _edit.isDragging) {
        _pressPointer = null;
        _edit.cancelDrag();
        _repaint.value++;
      }
      return;
    }
    _lpTimer?.cancel();
    _lpTimer = null;
    _pressPointer = null;
    // Sistem dokunuşu kesti: geçilen tarlalar zaten yapılmış görünüyor.
    if (_stroke != null) return _endStroke();
    if (_edit.isDragging) {
      _edit.cancelDrag();
      _repaint.value++;
    }
  }

  void _onLongPressReady() {
    _lpTimer = null;
    if (!mounted ||
        _pressPointer == null ||
        _art == null ||
        _resetDialogOpen ||
        !(_route?.isCurrent ?? true)) {
      return;
    }
    final world = _screenToWorld(_dragScreen);
    // Başlık tabelasına uzun basma → varsayılana döndürme onayı.
    if (_layout.titleBoardRect.inflate(2).contains(world)) {
      _suppressTap = true;
      _pressPointer = null;
      _fx.swing('title');
      _sfx('sign_creak', _layout.title.center.dx, _layout.title.center.dy);
      unawaited(_showResetDialog());
      return;
    }
    final item = _findMovableAt(world);
    if (item == null) return;
    _beginDrag(item, world);
  }

  /// [item] eşyasını (seçili çit sırasının parçasıysa bütün sırayla) kaldırır.
  bool _beginDrag(GardenItem item, Offset world) {
    final inRow = _selRow.contains(item.uid);
    if (!inRow && _sel != item.uid) _select(item.uid);
    final followers = inRow
        ? _selRow
            .where((uid) => uid != item.uid)
            .map(_layout.itemByUid)
            .whereType<GardenItem>()
            .toList()
        : const <GardenItem>[];
    final started = _edit.startDrag(
      item,
      Offset(world.dx, world.dy - _layout.ground),
      _layout.village,
      _layout.items,
      winter: _time.winter,
      followers: followers,
    );
    if (!started) return false;
    _suppressTap = true;
    // Seçilirken başlayan kaydırma da durur; yoksa bırakınca sürerdi.
    _fling = _glide = Offset.zero;
    _trip = null;
    _snapT = -1;
    _audio.play(
      'heart_pop',
      x: item.x.toDouble(),
      y: _layout.worldY(item.y).toDouble(),
      rate: 1.25,
    );
    if (_hint) setState(() => _hint = false);
    _repaint.value++;
    return true;
  }

  /// Dokunulan engel (ot, taş…), yoksa null.
  GardenItem? _obstacleAt(Offset world) {
    GardenItem? best;
    for (final it in _layout.items) {
      if (!it.uid.startsWith('obs-') || _clearing.contains(it.uid)) continue;
      final r = _layout.itemRect(it).inflate(3);
      if (r.contains(world)) best = it;
    }
    return best;
  }

  final Set<String> _clearing = {};
  final _cutFx = GardenCutFx();

  /// Ağacı keser ya da fazlalığı temizler: animasyon hemen başlar, sunucu
  /// geri çevirirse eşya yerine döner.
  Future<void> _cut(GardenItem it, CutSpec c) async {
    final sync = _sync;
    if (sync is! GardenSync || !_clearing.add(it.uid)) return;
    final foot = _edit.visualVillageFoot(it);
    final fx = foot.dx.roundToDouble();
    final fy = (_layout.ground + foot.dy).roundToDouble();
    final box = lookBox(it.kind, it.dir);
    final mid = fy - it.spec.h / 2;
    _select(null);
    final img = _art?.lookSprite(_lookOf(it), _shownLevel(it));
    final shown = Completer<void>();
    final fells = img != null && _cutFx.fells(c.tool, img);
    if (img == null) {
      _fx.puff(fx, mid);
      shown.complete();
    } else {
      _cutFx.start(it.uid, c.tool, img,
          left: fx - box.ax,
          top: fy - box.ay,
          footX: fx,
          footY: fy,
          wood: c.wood,
          time: _time, onHit: (hit) {
        _sfx(
            switch (c.tool) {
              CutTool.axe => 'axe_hit',
              CutTool.pick => 'pick_hit',
              CutTool.hand => 'pluck',
            },
            fx,
            mid);
        // Gıcırtı ikinci vuruşta başlar; güm sesi ağacın yere indiği ana
        // denk gelir (sesin 0,8. sn'si, animasyonun 1,46. sn'si).
        if (hit == 1 && fells) {
          _audio.play('tree_fall', x: fx, y: mid, rate: .9);
        }
      }, onDone: () {
        _cutDone(it, c, Offset(fx, mid));
        shown.complete();
      });
    }
    final Map<String, dynamic> r;
    try {
      r = await sync.cut(it.uid);
    } finally {
      _clearing.remove(it.uid);
    }
    if (!mounted) return;
    if (r['connected'] == false || r['error'] != null) {
      _cutFx.cancel(it.uid);
      _say('${r['error'] ?? 'Bağlantı yok, sonra yeniden dene.'}');
      setState(() {});
      return;
    }
    await WalletStore.instance.noteCut(it.uid, r);
    unawaited(_farm.refresh());
    unawaited(_progress.refresh());
    if (!mounted) return;
    final wood = (r['wood'] as num?)?.toInt() ?? 0;
    final xp = (r['xp'] as num?)?.toInt() ?? 0;
    final sapling = r['sapling'] != null;
    _say([
      if (wood > 0) '+$wood Odun',
      if (xp > 0) '+$xp aşk puanı',
      if (sapling) 'Fidanı çantanda',
    ].join(' · '));
    // Rehber, ağaç devrilip bittikten sonra açılır; animasyonu örtmesin.
    await shown.future;
    if (mounted) unawaited(showGuide(context, wood > 0 ? 'wood' : 'clear'));
  }

  /// Ağaç yere indi, taş dağıldı: odunlar ambara uçar.
  void _cutDone(GardenItem it, CutSpec c, Offset at) {
    if (!mounted) return;
    _fx.hearts(at.dx, at.dy, min(3, c.xp));
    if (c.wood > 0) {
      _sfx('wood_drop', at.dx, at.dy);
      if (!_reduced) {
        final from = _pan + at * _u, to = _barnCenter;
        for (var i = 0; i < min(5, c.wood) && _flights.length < 12; i++) {
          _flights.add('good:$kWood', from, to, delay: i * .08);
        }
      }
    } else if (c.tool == CutTool.pick) {
      _sfx('rock_break', at.dx, at.dy);
    }
  }

  /// Marangoz: odunla yapılan yapılar. Yapılan eşya hemen yerleştirilir.
  Future<void> _openCarpenter() async {
    final made = await showCarpenterSheet(context,
        gardenLevel: _progress.progress.value.level,
        owned: (kind) => WalletStore.instance.inventory.value
            .where((i) => i.kind == kind)
            .length);
    if (made == null || !mounted) return;
    _sfx('craft_saw', 0, 0);
    _placeFromBag(made);
  }

  /// Dokunulan hasat balonu; üst üste binenlerden öndeki (ayağı aşağıda).
  GardenItem? _bubbleAt(Offset world) {
    GardenItem? best;
    var bestY = double.negativeInfinity;
    for (final it in _layout.items) {
      if (!kProducers.containsKey(it.kind) || !_bubbleOn(it.uid)) continue;
      final vf = _edit.visualVillageFoot(it);
      final s = it.spec;
      final top = _layout.ground + vf.dy - s.ay;
      final r = Rect.fromLTWH(vf.dx - s.ax + s.w / 2 - 9, top - 19, 18, 20);
      if (r.contains(world) && vf.dy > bestY) {
        best = it;
        bestY = vf.dy;
      }
    }
    return best;
  }

  GardenItem? _findMovableAt(Offset world) {
    final hits = <(GardenItem, double, Offset)>[];
    for (final it in _layout.items) {
      // Kesilen eşya yanıt gelene dek görünmez; seçilmez, taşınmaz.
      if (!it.spec.movable || _clearing.contains(it.uid)) continue;
      if (!_time.winter && it.kind == 'snowman') continue;
      final vf = _edit.visualVillageFoot(it);
      final s = lookBox(it.kind, it.dir);
      var r = Rect.fromLTWH(
        vf.dx - s.ax,
        _layout.ground + vf.dy - s.ay,
        s.w.toDouble(),
        s.h.toDouble(),
      );
      if (it.kind == kCropPlot &&
          it.dir.isEven &&
          _farm.jobFor(it.uid) != null) {
        r = r.expandToInclude(Rect.fromLTWH(
            vf.dx - kCropArtW / 2,
            _layout.ground + vf.dy + 1 - kCropArtLift - kCropArtH,
            kCropArtW.toDouble(),
            kCropArtH.toDouble()));
      } else if (it.kind == 'bed' && _layout.giftIndexOf(it.uid) != null) {
        r = Rect.fromLTRB(r.left - 2, r.top - 20, r.right + 2, r.bottom + 12);
      } else if (s.w < 12 || s.h < 12) {
        r = r.inflate(2);
      }
      if (!r.contains(world)) continue;
      hits.add(
          (it, vf.dy, Offset(vf.dx - s.ax, _layout.ground + vf.dy - s.ay)));
    }
    if (hits.isEmpty) return null;
    // Öndeki (ayağı aşağıda) önce; eşitlikte sonra çizilen.
    var front = hits.first;
    for (final h in hits) {
      if (h.$2 >= front.$2) front = h;
    }
    if (hits.length == 1) return front.$1;
    // Kutular üst üste: öndeki yapının resmindeki saydam boşluk arkadakini
    // kapatmasın (ahırın çatısının yanından görünen tarla).
    GardenItem? best;
    var bestDepth = double.negativeInfinity;
    for (final (it, depth, origin) in hits) {
      if (depth >= bestDepth && _solidAt(it, world - origin)) {
        best = it;
        bestDepth = depth;
      }
    }
    return best ?? front.$1;
  }

  /// Seviyeli yapının resmi [at] noktasında (sprite içi) dolu mu? Bir
  /// piksellik pay vardır; öbür türler kutularıyla dolu sayılır.
  bool _solidAt(GardenItem it, Offset at) {
    if (it.kind == kCropPlot || !kTieredKinds.contains(it.kind)) return true;
    final c =
        paintLookStill(it.kind, it.variant, it.dir, _farmLevel(it), _time);
    final x = at.dx.floor(), y = at.dy.floor();
    for (var py = max(0, y - 1); py <= min(c.height - 1, y + 1); py++) {
      for (var px = max(0, x - 1); px <= min(c.width - 1, x + 1); px++) {
        if (c.pixel(px, py).a > 0) return true;
      }
    }
    return false;
  }

  void _finishDrag() {
    // Kalan parmak kamerayı sürerse eski çapadan sıçramasın.
    _gPointers = 0;
    final res = _edit.endDrag();
    if (res == null) return;
    final wy = _layout.worldY(res.y).toDouble();
    if (res.valid) {
      _sfx('soil_dig', res.x, wy);
      _fx.burst(
        res.x.toDouble(),
        wy,
        10,
        _time.winter
            ? _snowBits
            : const [Color(0xFF9C7A54), Color(0xFF6B4430), Color(0xFFD2C4A8)],
        spread: 14,
        up: 8,
      );
      final dx = res.x - res.item.x, dy = res.y - res.item.y;
      final all = [
        (res.item, res.x, res.y),
        for (final f in res.followers) (f, f.x + dx, f.y + dy),
      ];
      // Zincirin çapası taşındıysa saydam çitler yeni yerinin yanına geçer
      // (eski konumda asılı kalmasın).
      final c = _chain;
      if (res.moved && c != null) {
        for (final (it, nx, ny) in all) {
          if (it.kind == c.kind && it.x == c.x && it.y == c.y) {
            _chain =
                (kind: c.kind, variant: c.variant, x: nx, y: ny, dir: it.dir);
            break;
          }
        }
      }
      var hopped = false;
      for (final (it, nx, ny) in all) {
        if (res.moved) {
          _pendingLocalMoves[it.uid] = (nx, ny);
          _savePosition(it.moved(nx, ny));
        }
        if (_cat.hopAside(_layout.itemWorldFootprint(it.moved(nx, ny)))) {
          hopped = true;
        }
      }
      if (hopped) {
        _sfx('meow${1 + _rng.nextInt(3)}', _cat.x, _cat.y);
      }
    } else {
      _sfx('fence_tap', res.x, wy, gain: .7, rate: .9);
    }
    _repaint.value++;
  }

  Future<void> _showResetDialog() async {
    if (_resetDialogOpen || !mounted) return;
    _resetDialogOpen = true;
    try {
      final ok = await showDialog<bool>(
        context: context,
        barrierColor: const Color(0x88000000),
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFFF5E6C8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: Color(0xFF7A4A2E), width: 2),
          ),
          content: const Text(
            'Bahçe düzeni varsayılana dönsün mü? (İkiniz için de)',
            style: TextStyle(
              fontFamily: 'Alagard',
              fontSize: 16,
              color: _ink,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(
                'Vazgeç',
                style: TextStyle(fontFamily: 'Alagard', color: _ink),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'Sıfırla',
                style: TextStyle(
                  fontFamily: 'Alagard',
                  color: Color(0xFFB52A3A),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
      if (ok == true && mounted) {
        _sfx('bulbs_twinkle', _layout.title.center.dx, _layout.title.center.dy);
        _fx.twinkle();
        await _sync.resetAll();
        // Bahçedeki market eşyaları sunucuda çantaya döndü.
        if (_sync case final GardenSync g) {
          await WalletStore.instance.refresh();
          // Partnerin sıfırlama sonrası ilk hamlesi de kumbarayı tazelesin.
          _seenRev = g.rev;
        }
        if (mounted) {
          setState(() {
            _armed = null;
            _panelTargets = null;
            _sel = null;
            _selRow = const {};
            _chain = null;
          });
        }
      }
    } finally {
      _resetDialogOpen = false;
    }
  }

  // ── Dokunuşlar ──

  void _sfx(String name, num x, num y, {double gain = 1, double rate = 1}) =>
      _audio.play(
        name,
        x: x.toDouble(),
        y: y.toDouble(),
        gain: gain,
        rate: rate * _audio.vary(.04),
      );

  /// Kutusunun üstü boş kalan yapılarda işaret çatıya yaklaşır.
  static const _markDrop = {
    'cowShed': 10,
    'sheepPen': 8,
    'chickenCoop': 6,
    'windmill': 6,
  };

  Rect _farmBubble(GardenItem it) {
    final foot = _edit.visualVillageFoot(it);
    // Seviye arttıkça yapı pay içinde uzar; işaret çatının üstünde kalsın.
    final grow = (kTierHeadroom[it.kind]?.$1 ?? 0) * (_farmLevel(it) - 1) ~/ 4;
    final y = _layout.ground +
        foot.dy -
        it.spec.ay -
        (it.kind == kCropPlot ? 10 : grow) +
        (_markDrop[it.kind] ?? 0);
    return Rect.fromLTWH(foot.dx.roundToDouble() - 8,
        y.roundToDouble() - 20 + sin(_fx.t * 3 + it.x).round(), 16, 18);
  }

  void _tap(Offset p) {
    if (_art == null || _edit.isDragging || _suppressTap) return;
    if (_chain != null) {
      for (final g in _chainGhosts()) {
        if (_art!.lookSprite(g, 1) != null && _ghostHit(g, p)) {
          unawaited(_extendChain(g));
          return;
        }
      }
      // Başka bir nesneye dokunuldu: zincir biter (boş zemin bozmaz).
      if (_chainBreaks(p)) _chain = null;
    }
    if (_onTrail(p)) {
      _chain = null;
      _select(null);
      _wonder(p);
      return;
    }
    for (final land in kGardenLands) {
      if (!_layout.owned.contains(land.id) &&
          _layout.signRect(land).inflate(6).contains(p)) {
        _chain = null;
        unawaited(showLandSheet(context, land, () => _landBought(land)));
        return;
      }
    }
    final l = _layout, cat = _cat;
    for (final m in _marks) {
      if (m.ready != null &&
          !_edit.isLifted(m.item.uid) &&
          _farmBubble(m.item).inflate(2).contains(p)) {
        _farmTapOne(FarmTool.sickle, m.item.uid);
        return;
      }
    }
    switch (_farmLife.hit(p)) {
      case VisitorHit(:final slot):
        _chain = null;
        _select(null);
        unawaited(showVisitorCard(context, slot));
        return;
      case BalloonHit():
        _chain = null;
        _select(null);
        unawaited(showBalloonSheet(context));
        return;
      case MerchantHit():
        _chain = null;
        _select(null);
        unawaited(showMerchantSheet(context));
        return;
      case AnimalHit(:final uid):
        _chain = null;
        if (l.itemByUid(uid) case final it?) _tapFarm(it);
        return;
      case null:
    }
    if (_life.tap(p.dx, p.dy) || _critters.tap(p.dx, p.dy)) {
      _chain = null;
      return;
    }
    if (_builders.at(p.dx, p.dy) case final b?) {
      _chain = null;
      _tapBuilder(b);
      return;
    }
    var best = double.negativeInfinity;
    VoidCallback? act;
    void consider(double depth, VoidCallback f) {
      if (depth > best) {
        best = depth;
        act = f;
      }
    }

    // Kedi bir tabelanın önündeyse önce kedi, arkasındaysa tabela.
    for (var i = 0; i < _gifts.length; i++) {
      final r = l.plaque(i);
      if (r.inflate(1).contains(p)) consider(r.bottom + 2, () => _openGift(i));
    }
    if (cat.hits(p.dx, p.dy)) consider(cat.y, _tapCat);
    for (final s in _spots) {
      if (s.rect.contains(p)) consider(s.depth, () => s.onTap(p));
    }
    final a = act;
    // Engel ile eşya üst üste ise öndeki (ayağı aşağıda olan) kazanır.
    final mov = _findMovableAt(p), o = _obstacleAt(p);
    final obs = o != null && (mov == null || o.y >= mov.y) ? o : null;
    if (obs != null) {
      _chain = null;
      _fx.wob(obs.uid);
      _sfx(obs.spec.sound, obs.x, l.worldY(obs.y) - 4);
      _select(_sel == obs.uid ? null : obs.uid);
      return;
    }
    // Baloncuğun kendisi, arkada kalan eşyadan önce gelir.
    final bubble = _bubbleAt(p);
    if (bubble != null) {
      unawaited(_collect(bubble));
      return;
    }
    final hit = mov;
    // Yapının önündeki kedi ya da tabela önce gelir (eski davranış: onlar
    // çalışır, yapı yine seçilir). Yapının kendi noktası aynı derinliktedir.
    final farm = _farmTarget(hit, p);
    if (farm != null && best <= l.worldY(hit!.y)) {
      _tapFarm(farm);
      return;
    }
    // Seçili eşyaya yeniden dokunmak arayüzünü kapatır (önünde duran kedi ya
    // da tabela yine kendi işini yapar).
    if (hit != null &&
        (_sel == hit.uid || _selRow.contains(hit.uid)) &&
        !_bubbleOn(hit.uid) &&
        best <= l.worldY(hit.y)) {
      _chain = null;
      _sfx('ui_pop', hit.x, l.worldY(hit.y), gain: .6, rate: .82);
      _select(null);
      return;
    }
    if (hit != null && _bubbleOn(hit.uid)) {
      unawaited(_collect(hit, selectOnFail: true));
      return;
    }
    if (a != null) {
      a();
    } else {
      _groundTap(p);
    }
    if (hit == null || !_selRow.contains(hit.uid)) _select(hit?.uid);
  }

  /// Güneydeki ormana giren patika. Üstünde duran biri ya da bir eşya önce
  /// gelir.
  bool _onTrail(Offset p) {
    final v = _layout.village, y = p.dy - _layout.ground;
    return y > v.h - 34 &&
        v.trailDistance(p.dx, y) < 11 &&
        _farmLife.hit(p) == null &&
        !_cat.hits(p.dx, p.dy) &&
        _builders.at(p.dx, p.dy) == null &&
        _findMovableAt(p) == null &&
        _obstacleAt(p) == null;
  }

  /// Patika bugün bir yere çıkmaz: çalılar hışırdar, birkaç soru işareti
  /// fırlar.
  void _wonder(Offset p) {
    if (!_fx.wonder(p.dx, p.dy, calm: _reduced)) return;
    _sfx('bush_rustle', p.dx, p.dy, gain: .8);
    _sfx('ui_pop', p.dx, p.dy, gain: .5, rate: .8);
  }

  /// Bir eşyayı seçer (null: seçimi kaldırır); seçilen eşya hafifçe zıplar.
  void _select(String? uid) {
    if (uid == _sel && _selRow.isEmpty) return;
    setState(() {
      if (uid != null) {
        _upOpen = false;
        _levelOpen = false;
      }
      _sel = uid;
      _selRow = const {};
      _panelTargets = null;
      _armed = null;
      _trayArm = null;
    });
    if (uid != null) {
      _edit.triggerBounce(uid);
      final it = _layout.itemByUid(uid);
      if (it == null) return;
      _reveal(it);
      if (it.kind == kCropPlot) {
        final level = _progress.progress.value.level;
        _art?.ensureSeeds([
          for (final r in recipesOf(kCropPlot))
            if (r.unlockLevel <= level) r.id
        ]).ignore();
      }
      final guide = kFarmAuras.containsKey(it.kind)
          ? 'aura'
          : it.kind == kCropPlot && _farm.jobFor(uid) == null
              ? 'swipe'
              : kAnimalBuildings.contains(it.kind)
                  ? 'animals'
                  : kMachines.contains(it.kind)
                      ? 'quickbar'
                      : null;
      if (guide != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(showGuide(context, guide));
        });
      }
    }
  }

  /// Konum ve yön tek kayıt. Aynı milisaniyedeki ikinci dokunuş da kazanır.
  void _savePosition(GardenItem it) {
    final at = max(_nowMs, (_sync.moves[it.uid]?.at ?? 0) + 1);
    final shop = it.uid.startsWith('shop-');
    unawaited(_sync.save(GardenMove(it.uid, it.x, it.y, at,
        dir: it.dir,
        kind: shop ? it.kind : null,
        variant: shop ? it.variant : null)));
  }

  void _rotate(GardenItem it) {
    final next = nextFittingFacing(it, _layout.village, _layout.items,
        owned: _layout.owned, winter: _time.winter);
    if (next == null) {
      _fx.wob(it.uid);
      _say('Döndürecek yer yok');
      return;
    }
    _panelTargets = null;
    _armed = null;
    if (_chainKinds.contains(it.kind) || _chain != null) {
      _startChain(it.kind, it.variant, next.x, next.y, next.dir);
    }
    _sfx('fence_tap', it.x, _layout.worldY(it.y));
    _savePosition(next);
    _reveal(next);
  }

  List<GardenItem> _rowOf(GardenItem it) =>
      _chainKinds.contains(it.kind) ? gardenRow(it, _layout.items) : [it];

  void _selectRow(GardenItem it) {
    final row = _rowOf(it);
    setState(() {
      _sel = it.uid;
      _selRow = {for (final r in row) r.uid};
      _panelTargets = null;
      _armed = null;
    });
    for (final r in row) {
      _edit.triggerBounce(r.uid);
    }
    _sfx('fence_tap', it.x, _layout.worldY(it.y), rate: 1.15);
    _tip('row', 'Sırayı sürükle: hepsi birlikte taşınır.');
  }

  Future<void> _stashSelected() async {
    if (_upBusy) return;
    final sel = [
      for (final u in (_selRow.isEmpty ? {_sel} : _selRow))
        if (u != null) u
    ];
    _chain = null;
    _select(null);
    setState(() => _upBusy = true);
    var ok = 0, all = 0;
    String? err;
    try {
      for (final u in sel) {
        var uid = u;
        if (!u.startsWith('shop-')) {
          final it = _layout.itemByUid(u);
          if (it == null || !_adoptable(it)) continue;
          final (n, e) = await WalletStore.instance
              .adopt(it.uid, it.kind, it.variant, it.x, it.y, dir: it.dir);
          if (n == null) {
            err = e;
            break;
          }
          uid = n;
        }
        // Her parça hemen çantaya: yarıda kalınca sahiplenilen ortada kalmaz.
        all++;
        if (await WalletStore.instance.stash(uid)) ok++;
      }
    } finally {
      if (mounted) setState(() => _upBusy = false);
    }
    if (!mounted || all + (err == null ? 0 : 1) == 0) return;
    _say(err ??
        (ok == all
            ? (ok == 1
                ? 'Çantana kaldırıldı.'
                : '$ok parça çantana kaldırıldı.')
            : 'Kaldırılamadı. İnternet bağlantını kontrol et.'));
  }

  /// Marangozun açıldığı yapılar.
  static const _carpenterKinds = {'toolShed', 'woodpile'};

  Widget? _selBar() {
    if (_placement case final p?) return _placementBar(p);
    final uid = _sel;
    if (uid == null || _edit.isDragging || _stroke != null) return null;
    final it = _layout.itemByUid(uid);
    if (it == null) return null;
    final shop = uid.startsWith('shop-');
    final row = _chainKinds.contains(it.kind) ? _rowOf(it) : const [];
    final rowOn = _selRow.length > 1;
    final look = _levelLook(uid);
    final inv = _invByUid[uid];
    final now = _nowMs;
    final upgrading = inv != null && inv.upgrading(now);
    final freeBuilders = max(0, kUpgradeBuilders - _busyBuilders);
    // Alt satır yalnız durum bilgisi (öğretici cümle yok; ipuçları bir kez
    // gösterilir).
    final land = _land(it);
    final String? subtitle;
    if (upgrading) {
      subtitle =
          '${formatUpgradeTime(Duration(milliseconds: inv.upgradeUntil! - now))} kaldı';
    } else if (rowOn) {
      subtitle = '${_selRow.length} parça';
    } else if (inv != null && inv.placed && kProducers.containsKey(it.kind)) {
      final lv = inv.shownLevel(now);
      final honey = kProducers[it.kind]!.$1 == GardenResource.honey;
      final rate = produceRate(it.kind, lv, perk: land?.perk);
      final rateText = rate == rate.roundToDouble()
          ? '${rate.round()}'
          : rate.toString().replaceAll('.', ',');
      subtitle = kGrowthSpecs.containsKey(it.kind) &&
              !inv.free &&
              !(_plantStates[uid]?.grown(now) ?? false)
          ? 'Büyüyor'
          : '${honey ? 'Bal' : 'Meyve'} ${_stored(uid)}/${storeCap(it.kind, lv, perk: land?.perk)}'
              ' · saatte $rateText';
    } else if (look != null &&
        look.$1 < kMaxItemLevel &&
        !kInstantUpgradeKinds.contains(it.kind) &&
        freeBuilders == 0) {
      subtitle = 'Ustalar meşgul';
    } else if (look != null && look.$1 >= kMaxItemLevel) {
      subtitle = 'En yüksek seviye';
    } else {
      subtitle = null;
    }
    return GardenSelectBar(
      onInfo: () => showKindInfo(context, it.kind,
          level: _shownLevel(it), perk: land?.perk),
      onRotate:
          !rowOn && facingCycle(it.kind).length > 1 ? () => _rotate(it) : null,
      title: rowOn ? '${it.spec.label} sırası' : it.spec.label,
      subtitle: rowOn || land == null
          ? subtitle
          : [landBadge(land, it.kind), subtitle]
              .whereType<String>()
              .join(' · '),
      level: look?.$1,
      progress: look?.$2,
      actions: [
        if (kFarmBuildings.contains(it.kind)) ..._farmActions(it),
        if (_carpenterKinds.contains(it.kind))
          GardenSelectAction(Icons.carpenter_rounded, 'Marangoz',
              () => unawaited(_openCarpenter()),
              glyph: const FarmUiIcon('carpenter', size: 25), accent: true),
        if (_stored(uid) >= 1)
          GardenSelectAction(Icons.savings_rounded, 'Topla', () {
            unawaited(_collect(it));
          }, accent: true, badge: '+${_stored(uid)} altın'),
        ..._upgradeActions(it, rowOn),
        if (row.length > 1 && !rowOn)
          GardenSelectAction(
              Icons.linear_scale_rounded, 'Sıra', () => _selectRow(it),
              badge: '${row.length} parça'),
        if (it.spec.movable && !upgrading)
          GardenSelectAction(
              Icons.open_with_rounded, 'Taşı', () => _startMove(it)),
        if (shop || _adoptable(it))
          GardenSelectAction(Icons.backpack_rounded, 'Çantaya', () {
            unawaited(_stashSelected());
          }, enabled: !_upBusy),
      ],
    );
  }

  void _tapCat() {
    final cat = _cat;
    final wasAsleep = cat.sleeping;
    cat.tap();
    if (wasAsleep || cat.state == CatState.roll) {
      _sfx('purr', cat.x, cat.y);
      if (!wasAsleep) _fx.hearts(cat.x, cat.y - 11, 3);
    } else {
      _sfx('meow${1 + _rng.nextInt(3)}', cat.x, cat.y);
    }
    _fx.hearts(cat.x, cat.y - 15, 3);
  }

  /// Boş çimene dokunuldu: kedi oraya gelir.
  void _groundTap(Offset p) {
    final l = _layout;
    if (p.dy < l.ground + 6 || l.inPond(p.dx, p.dy)) return;
    final to = Point(
      p.dx.round().clamp(6, l.w - 6),
      p.dy.round().clamp(l.ground + 8, l.h - 4),
    );
    if (_cat.callTo(to)) _fx.mark(p.dx, p.dy);
  }

  void _openGift(int i) {
    final base = _layout.plantBase(i);
    _fx.hearts(base.x.toDouble(), base.y - 20.0, 5);
    _fx.wiggle(i);
    // Senkron: hediyenin şarkısı dokunuşun içinde başlamalı (web/iOS).
    _gifts[i].open(context);
  }

  static const _snowBits = [
    Color(0xFFFFFFFF),
    Color(0xFFE2ECF8),
    Color(0xFFC3D3EA),
  ];

  static const _blossomBits = [
    Color(0xFFFFB8D4),
    Color(0xFFFFD8E8),
    Color(0xFFFFFFFF),
  ];

  static const _strawBits = [
    Color(0xFFE8C060),
    Color(0xFFD2A040),
    Color(0xFFF5DF96),
  ];

  List<Color> _leafBits(GardenTime t) => switch (t.season) {
        GardenSeason.winter => _snowBits,
        GardenSeason.spring => const [
            Color(0xFFFFC2DA),
            Color(0xFFFFFFFF),
            Color(0xFF8AD668),
          ],
        GardenSeason.summer => const [
            Color(0xFF5FA84A),
            Color(0xFF8CD66A),
            Color(0xFF3D7F2E),
          ],
        GardenSeason.autumn => const [
            Color(0xFFE08A2E),
            Color(0xFFC9452A),
            Color(0xFFF2B33A),
          ],
      };

  List<_Spot> _buildSpots(GardenLayout l, GardenTime t) {
    final s = <_Spot>[];
    void add(Rect r, num depth, void Function(Offset p) f) =>
        s.add(_Spot(r, depth.toDouble(), f));

    // Gece gökyüzü: kayan yıldız.
    if (t.night) {
      add(Rect.fromLTWH(0, 0, l.w + 0, l.horizon - 12.0), -10, (p) {
        _fx.shootingStar(p.dx, p.dy);
        _sfx('gift_sparkle', p.dx, p.dy, gain: .5, rate: 1.1);
      });
    }
    // Başlık tabelası: iplerinde sallanır.
    add(l.titleBoardRect, -1, (_) {
      _fx.swing('title');
      _sfx('sign_creak', l.title.center.dx, l.title.center.dy);
      if (t.winter) {
        _fx.burst(l.title.center.dx, l.title.top - 1, 10, _snowBits,
            spread: 30, up: 0);
      }
      if (t.christmas) _fx.twinkle();
    });
    // Arka çit: tahta tıkırtısı; Noel'de evin iki yanındaki çelenkler ışıldar.
    final cx0 = l.village.cottageX;
    add(Rect.fromLTWH(0, l.horizon - 1.0, l.w + 0, 14), l.horizon, (p) {
      final onGarland = t.christmas &&
          ((p.dx > l.cottage.right && p.dx < l.cottage.right + 60) ||
              (p.dx > l.cottage.left - 60 && p.dx < l.cottage.left));
      if (onGarland) {
        _sfx('bulbs_twinkle', p.dx, p.dy);
        _fx.twinkle();
      } else {
        _sfx('fence_tap', p.dx, p.dy);
      }
      if (t.winter) {
        _fx.burst(p.dx, l.horizon + 2.0, 6, _snowBits, spread: 8, up: 0);
      }
    });
    // Ev: duvar, kapı, baca, saçak ampulleri.
    add(l.cottage, l.ground, (_) {
      _sfx('knock_door', cx0 + 19, l.ground - 8);
      _fx.knock(cx0 + 19.0, l.ground - 20.0);
    });
    add(l.cottageDoor, l.ground + 1, (_) {
      _sfx('door_bell', cx0 + 19, l.ground - 6);
      _fx.hearts(cx0 + 19.0, l.ground - 18.0, 2);
    });
    add(Rect.fromLTWH(l.chimney.x - 4.0, l.chimney.y - 4.0, 9, 10),
        l.ground + 1, (_) {
      _sfx('chimney_puff', l.chimney.x, l.chimney.y);
      _fx.puff(l.chimney.x.toDouble(), l.chimney.y.toDouble());
    });
    if (t.christmas) {
      add(Rect.fromLTWH(cx0 + 1.0, l.ground - 19.0, 33, 6), l.ground + 2, (_) {
        _sfx('bulbs_twinkle', cx0 + 17, l.ground - 16);
        _fx.twinkle();
      });
    }
    // Gölet: kışın buz tıkırtısı, değilse su halkaları.
    final pd = l.pond;
    add(
      Rect.fromCenter(
        center: Offset(pd.x + .5, pd.y + .5),
        width: l.pondRx * 2.0,
        height: l.pondRy * 2.0,
      ),
      pd.y - l.pondRy,
      (p) {
        if (t.winter) {
          _sfx('ice_tap', p.dx, p.dy);
          _fx.burst(
            p.dx,
            p.dy,
            8,
            const [Color(0xFFFFFFFF), Color(0xFFCFE6F5)],
            spread: 10,
            up: 6,
          );
        } else {
          _sfx('water_plop', p.dx, p.dy);
          _fx.ripple(p.dx, p.dy);
        }
      },
    );

    // Köy eşyaları: her eşyanın sprite dikdörtgeninden ayak derinliğinde.
    for (final it in l.items) {
      if (it.kind == 'snowman' && !t.winter) continue;
      final wx = it.x.toDouble();
      final wy = l.worldY(it.y).toDouble();
      final r = l.itemRect(it);
      final uid = it.uid;
      // Köyden sahiplenilen eşya köydeki dokunuşunu korur (kedi evi kediyi
      // uyandırır, lamba titrer...); büyümüyorsa aşağıdaki türe göre işlenir.
      final adopted = _invByUid[uid]?.free ?? false;
      if (uid.startsWith('shop-') && !(adopted && !_growing.containsKey(uid))) {
        // Market eşyası: büyüyorsa dibine dokununca sulanır, değilse kendi
        // sesiyle sallanır.
        final grows = kGrowthSpecs.containsKey(it.kind);
        // Büyüyen bitkide dibi de, resmin tamamı da dokunulur (küçük filiz
        // ıskalanmasın).
        final hit = grows
            ? r.expandToInclude(Rect.fromLTWH(wx - 9, wy - 16, 18, 19))
            : r;
        add(hit, wy, (p) {
          if (_growing.containsKey(uid)) {
            unawaited(_waterPlant(it));
            return;
          }
          _fx.wob(uid);
          _sfx(it.spec.sound, wx, wy - 6);
          if (grows && _plantStates.containsKey(uid)) {
            _say('Bu bitki tam boyda; artık sulamaya gerek yok.');
          }
          // Çitin üst payı arkasındaki taşın üstüne taşar: sıra yalnız
          // gerçekten seçilen çitte başlar.
          if (_chainKinds.contains(it.kind) && _findMovableAt(p)?.uid == uid) {
            _startChain(it.kind, it.variant, it.x, it.y, it.dir);
          }
        });
        continue;
      }
      switch (it.kind) {
        case 'bed':
          final gi = l.giftIndexOf(uid);
          if (gi != null) {
            add(
              Rect.fromLTWH(r.left - 2, r.top - 20, r.width + 4, 44),
              wy,
              (_) => _openGift(gi),
            );
          } else {
            add(r, wy, (p) {
              _fx.wob(uid);
              _sfx('soil_dig', p.dx, p.dy);
              _fx.burst(
                p.dx,
                p.dy,
                8,
                t.winter
                    ? _snowBits
                    : const [Color(0xFF6B4430), Color(0xFF4E2F20)],
                spread: 8,
                up: 9,
              );
            });
          }
        case 'lamp':
          add(r.inflate(1), wy, (_) {
            _fx.wob(uid);
            _sfx('lamp_tink', wx, wy - 20);
            _fx.flicker(uid);
            _fx.burst(
              wx,
              wy - 22,
              5,
              const [Color(0xFFFFF4D6), Color(0xFFFFD98A)],
              spread: 8,
              up: 10,
            );
          });
        case 'bigPine':
          add(r, wy, (_) {
            _fx.bend(uid);
            _sfx('pine_rustle', wx, wy - 16);
            _fx.burst(
              wx,
              wy - 30,
              14,
              t.winter
                  ? _snowBits
                  : const [Color(0xFF2F7D4A), Color(0xFF4CA864)],
              spread: 22,
              up: 0,
            );
            if (t.christmas) _fx.twinkle();
            if (t.night && _rng.nextDouble() < .35) {
              _after(1.1, () => _sfx('owl_hoot', wx, wy - 44, gain: .8));
            }
          });
        case 'catHouse':
          add(r.inflate(2), wy, (_) {
            _fx.wob(uid);
            _sfx('knock_house', r.center.dx, r.center.dy);
            _fx.knock(r.topCenter.dx, r.top + 4);
            if (_cat.state == CatState.inside) _after(.45, _cat.knock);
          });
        case 'snowman':
          add(r, wy, (_) {
            _sfx('snow_poof', wx, wy - 10);
            _fx.wob(uid);
            _fx.burst(wx, wy - 18, 12, _snowBits, spread: 14, up: 8);
          });
        case 'fruitTree':
          add(r, wy, (_) {
            _fx.bend(uid);
            _sfx('tree_rustle', wx, wy - 22);
            _fx.burst(wx, wy - 30, 12, _leafBits(t), spread: 24, up: 0);
          });
        case 'hiveTree':
          add(r, wy, (_) {
            _fx.bend(uid);
            _sfx('tree_rustle', wx, wy - 22);
            _fx.burst(wx, wy - 30, 12, _leafBits(t), spread: 24, up: 0);
            final hp = l.hiveSpot(it);
            final out = !t.winter && !t.dark;
            _after(.3, () {
              _sfx('hive_buzz', hp.x, hp.y,
                  gain: out ? 1 : .45, rate: out ? 1 : .85);
              if (out) _life.swarm(from: hp);
            });
          });
        case 'apiary':
          add(r, wy, (_) {
            _fx.wob(uid);
            final out = !t.winter && !t.dark;
            _sfx('hive_buzz', wx, wy - 7,
                gain: out ? 1 : .45, rate: out ? 1 : .85);
            if (out) _life.swarm(from: Point(it.x, l.worldY(it.y) - 7));
          });
        case 'oak' || 'birch':
          add(r, wy, (_) {
            _fx.bend(uid);
            _sfx('tree_rustle', wx, wy - it.spec.h * .5);
            _fx.burst(wx, wy - it.spec.h * .68, 14, _leafBits(t),
                spread: it.spec.w * .6, up: 0);
          });
        case 'cherry':
          add(r, wy, (_) {
            _fx.bend(uid);
            _sfx('tree_rustle', wx, wy - 22);
            _fx.burst(
              wx,
              wy - 28,
              16,
              t.season == GardenSeason.spring ? _blossomBits : _leafBits(t),
              spread: 26,
              up: 0,
            );
          });
        case 'smallPine':
          add(r, wy, (_) {
            _fx.bend(uid);
            _sfx('pine_rustle', wx, wy - 16);
            _fx.burst(
              wx,
              wy - 22,
              10,
              t.winter
                  ? _snowBits
                  : const [Color(0xFF2F7D4A), Color(0xFF4CA864)],
              spread: 14,
              up: 0,
            );
          });
        case 'bench':
          add(r, wy, (_) {
            _sfx('sign_creak', wx, wy - 6, gain: .8, rate: 1.3);
            _fx.wob(uid);
            final dest = Point(
              (it.x - 18).clamp(8, l.w - 8),
              (l.worldY(it.y) + 3).clamp(l.ground + 8, l.h - 6),
            );
            _cat.callTo(dest);
          });
        case 'well':
          add(r, wy, (_) {
            _sfx('well_bucket', wx, wy - 10);
            _fx.wob(uid);
            _fx.burst(
              wx,
              wy - 12,
              6,
              t.winter
                  ? _snowBits
                  : const [Color(0xFF8FD0F6), Color(0xFFFFFFFF)],
              spread: 8,
              up: 14,
            );
          });
        case 'barrow':
          add(r, wy, (_) {
            _sfx('fence_tap', wx, wy - 6, rate: .8);
            _fx.wob(uid);
          });
        case 'swing':
          add(r, wy, (_) {
            _fx.pendulum(uid);
            _sfx('sign_creak', wx, wy - 14);
          });
        case 'fountain':
          add(r, wy, (p) {
            _fx.wob(uid);
            if (t.winter) {
              _sfx('ice_tap', wx, wy - 8);
              _fx.burst(wx, wy - 10, 8, _snowBits, spread: 12, up: 8);
            } else {
              _sfx('water_plop', wx, wy - 8);
              _fx.ripple(wx, wy - 8);
              _fx.burst(
                wx,
                wy - 12,
                8,
                const [Color(0xFF8FD0F6), Color(0xFFE2F4FB), Color(0xFFFFFFFF)],
                spread: 12,
                up: 14,
              );
            }
          });
        case 'birdhouse':
          add(r.inflate(1), wy, (_) {
            _fx.wob(uid);
            _life.flush(wx, wy - 18);
          });
        case 'mailbox':
          add(r.inflate(1), wy, (_) {
            _fx.wob(uid);
            _sfx('door_bell', wx, wy - 10);
            _fx.hearts(wx, wy - 16, 3);
          });
        case 'gazebo':
          add(r, wy, (_) {
            _fx.wob(uid);
            _fx.twinkleGazebo(uid);
            _fx.twinkle();
            _sfx('bulbs_twinkle', wx, wy - 20);
            _fx.burst(
              wx,
              wy - 26,
              10,
              const [Color(0xFFFFE27A), Color(0xFFFFF4D6), Color(0xFFFF8AD8)],
              spread: 34,
              up: 6,
            );
          });
        case 'scarecrow':
          add(r, wy, (_) {
            _fx.bend(uid);
            _sfx('bush_rustle', wx, wy - 14);
            _fx.burst(wx, wy - 18, 9, _strawBits, spread: 12, up: 8);
            _life.flush(wx, wy - 24);
          });
        case 'bush':
          add(r, wy, (_) {
            _fx.wob(uid);
            _sfx('bush_rustle', wx, wy - 4);
            _fx.burst(wx, wy - 5, 9, _leafBits(t), spread: 12, up: 6);
            if (!t.dark && _rng.nextDouble() < .3) {
              _life.flush(wx, wy - 6);
            }
          });
        case 'hedge':
          add(r, wy, (_) {
            _fx.wob(uid);
            _sfx('bush_rustle', wx, wy - 5);
            _fx.burst(wx, wy - 6, 10, _leafBits(t), spread: 18, up: 6);
          });
        case 'flowerBed' || 'flowers' || 'roseBush' || 'lavender' || 'planter':
          add(r, wy, (_) {
            _fx.wob(uid);
            _sfx(it.spec.sound, wx, wy - 4, gain: .65, rate: 1.25);
            final bits = switch (it.kind) {
              'roseBush' => const [
                  Color(0xFFE23A4A),
                  Color(0xFFFF8FB3),
                  Color(0xFF58B14C),
                ],
              'lavender' => const [
                  Color(0xFF9A7AF0),
                  Color(0xFFC2AEFF),
                  Color(0xFF58B14C),
                ],
              _ => _leafBits(t),
            };
            _fx.burst(wx, wy - 6, 8, t.winter ? _snowBits : bits,
                spread: it.spec.w * .7, up: 8);
            if (!t.winter && !t.dark) _life.callBee(wx, wy);
          });
        case 'sunflowers':
          add(r, wy, (_) {
            _fx.bend(uid);
            _sfx('bush_rustle', wx, wy - 12);
            _fx.burst(
              wx,
              wy - 16,
              8,
              t.winter
                  ? _snowBits
                  : const [
                      Color(0xFFFFD24A),
                      Color(0xFFFFE98A),
                      Color(0xFF58B14C)
                    ],
              spread: 10,
              up: 8,
            );
            if (!t.winter && !t.dark) _life.callBee(wx, wy - 10);
          });
        case 'gardenArch':
          add(r, wy, (_) {
            _fx.bend(uid);
            _sfx('bush_rustle', wx, wy - 16);
            _fx.burst(
              wx,
              wy - 22,
              12,
              t.winter ? _snowBits : _blossomBits,
              spread: 22,
              up: 2,
            );
          });
        case 'haystack':
          add(r, wy, (_) {
            _fx.wob(uid);
            _sfx('bush_rustle', wx, wy - 6);
            _fx.burst(wx, wy - 8, 12, t.winter ? _snowBits : _strawBits,
                spread: 16, up: 10);
          });
        case 'pumpkins':
          add(r, wy, (_) {
            _fx.wob(uid);
            _sfx('soil_dig', wx, wy - 4);
            _fx.burst(
              wx,
              wy - 5,
              10,
              t.winter
                  ? _snowBits
                  : const [
                      Color(0xFFE8882A),
                      Color(0xFFF5B24A),
                      Color(0xFF6B4430),
                    ],
              spread: 12,
              up: 10,
            );
          });
        case 'rock':
          add(r, wy, (_) {
            _fx.wob(uid);
            _sfx('fence_tap', wx, wy - 4, gain: .7, rate: .62);
            _fx.burst(
              wx,
              wy - 6,
              4,
              const [Color(0xFFA59C8C), Color(0xFF7E7668)],
              spread: 6,
              up: 8,
            );
          });
        case 'mushrooms':
          add(r, wy, (_) {
            _fx.wob(uid);
            _sfx('heart_pop', wx, wy - 4, rate: _audio.vary(.1));
            _fx.burst(
              wx,
              wy - 6,
              7,
              const [Color(0xFFFFF4D6), Color(0xFFFFE0F0)],
              spread: 6,
              up: 10,
            );
          });
        case 'picnic':
          add(r, wy, (_) {
            _fx.wob(uid);
            _sfx('heart_pop', wx, wy - 6);
            _fx.hearts(wx, wy - 10, 2);
          });
        case 'builderHut':
          add(r, wy, (_) {
            _fx.wob(uid);
            _sfx('knock_door', wx, wy - 8);
            _fx.knock(wx, wy - 14);
            final free = max(0, kUpgradeBuilders - _busyBuilders);
            _say(free == kUpgradeBuilders
                ? 'Usta kulübesi: iki usta da boşta, iş bekliyor.'
                : free == 0
                    ? 'Usta kulübesi: iki usta da inşaatta.'
                    : 'Usta kulübesi: bir usta inşaatta, biri boşta.');
          });
        case 'toolShed':
          add(r, wy, (_) {
            _fx.wob(uid);
            _sfx('knock_door', wx, wy - 12);
            _fx.knock(wx, wy - 18);
          });
        case 'barrel':
          add(r, wy, (_) {
            _fx.wob(uid);
            _sfx('water_plop', wx, wy - 6);
            _fx.burst(
              wx,
              wy - 10,
              5,
              t.winter
                  ? _snowBits
                  : const [Color(0xFF8FD0F6), Color(0xFFFFFFFF)],
              spread: 6,
              up: 10,
            );
          });
        case 'reeds' || 'tallGrass':
          add(r, wy, (_) {
            if (it.kind == 'reeds') {
              _fx.bend(uid);
            } else {
              _fx.wob(uid);
            }
            _sfx('bush_rustle', wx, wy - 4, gain: .65);
            _fx.burst(wx, wy - 6, 6, _leafBits(t), spread: 10, up: 6);
          });
        default:
          add(r, wy, (_) {
            _fx.wob(uid);
            _sfx(it.spec.sound, wx, wy - it.spec.h * .5);
            if (t.winter) {
              _fx.burst(wx, wy - it.spec.h * .7, 5, _snowBits,
                  spread: it.spec.w * .5, up: 4);
            }
          });
      }
    }
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final l = _layout, art = _art;
    final freeBuilders = max(0, kUpgradeBuilders - _busyBuilders);
    final groups = _groups(freeBuilders);
    final stage = SizedBox(
      width: l.w.toDouble(),
      height: l.h.toDouble(),
      child: Stack(children: [
        Positioned.fill(
          child: art == null
              ? ColoredBox(color: gardenSkyColor(_time))
              : CustomPaint(
                  key: const ValueKey('garden-world'),
                  painter: _GardenPainter(this, art)),
        ),
        if (art != null)
          for (var i = 0; i < min(_gifts.length, l.gifts); i++)
            _plaque(i, l.plaque(i)),
      ]),
    );
    return Scaffold(
      backgroundColor: gardenGroundColor(_time),
      body: LayoutBuilder(builder: (context, box) {
        final hud = GardenHudLayout.of(box.biggest, mq.padding);
        _sidePad = hud.sidePad;
        _setView(box.biggest, mq.devicePixelRatio);
        final bar = _selBar();
        return Stack(children: [
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: _pointerDown,
              onPointerMove: _pointerMove,
              onPointerUp: _pointerUp,
              onPointerCancel: _pointerCancel,
              onPointerSignal: _wheel,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                // Dokunuş ekran koordinatında yakalanır: sahne kamera
                // dönüşümünün altında ekran boyutlu bir kutuda durduğundan
                // yatay ekranda alttaki eşyalar sahnenin isabet testinden
                // düşüyordu.
                onTapUp: (d) => _tap(_screenToWorld(d.localPosition)),
                onScaleStart: _scaleStart,
                onScaleUpdate: _scaleUpdate,
                onScaleEnd: _scaleEnd,
                child: ValueListenableBuilder<int>(
                  valueListenable: _cam,
                  builder: (_, __, child) =>
                      Transform(transform: _matrix, child: child),
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: 0,
                    minHeight: 0,
                    maxWidth: double.infinity,
                    maxHeight: double.infinity,
                    child: stage,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: hud.left,
            top: hud.top,
            child: Pressable(
              semanticLabel: 'Kapat',
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: hud.corner,
                height: hud.corner,
                decoration: BoxDecoration(
                  color: const Color(0xFFB07A4C),
                  border: Border.all(color: const Color(0xFF7A4A2E), width: 2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(Icons.close_rounded,
                    color: _ink, size: hud.corner * .58),
              ),
            ),
          ),
          if (_placement == null)
            Positioned(
              left: hud.left + hud.corner + hud.gap,
              top: hud.top,
              child: GardenHudButton(
                  extent: hud.corner,
                  icon: FarmUiIcon('settings', size: hud.cornerIcon),
                  label: 'Bahçe ayarları',
                  onTap: () => showFarmSettings(context)),
            ),
          if (_placement == null)
            Positioned(
              right: hud.right,
              top: hud.top,
              left: hud.left + 2 * (hud.corner + hud.gap) + 3,
              child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        ValueListenableBuilder<GardenProgress>(
                          valueListenable: _progress.progress,
                          builder: (_, progress, __) => GardenLevelChip(
                              progress: progress,
                              onTap: () {
                                setState(() {
                                  _levelOpen = !_levelOpen;
                                  _upOpen = false;
                                });
                                if (_levelOpen) {
                                  _select(null);
                                  unawaited(_progress.refresh());
                                }
                              }),
                        ),
                        const SizedBox(width: 8),
                        GoldPill(onTap: _openShop),
                      ]))),
            ),
          if (_placement == null && !_levelOpen && !_upOpen)
            Positioned(
              left: hud.tickerLeft,
              right: hud.tickerRight,
              top: hud.tickerTop,
              child: const Align(
                  alignment: Alignment.topCenter, child: QuestTicker()),
            ),
          if (_placement == null) _hud(hud, groups),
          if (_levelOpen)
            Positioned(
              right: hud.panelRight,
              top: hud.top + hud.corner + 6,
              bottom: hud.panelBottom,
              child: Align(
                alignment: Alignment.topRight,
                child: ListenableBuilder(
                    listenable: Listenable.merge(
                        [_progress.progress, _progress.claiming]),
                    builder: (_, __) => GardenLevelSheet(
                        progress: _progress.progress.value,
                        claimingLevel: _progress.claiming.value,
                        onClaim: _claimLevel,
                        onClose: () => setState(() => _levelOpen = false))),
              ),
            ),
          if (_upOpen)
            Positioned(
              right: hud.panelRight,
              top: hud.top + hud.corner + 6,
              bottom: hud.panelBottom,
              child: Align(
                alignment: Alignment.topRight,
                child: GardenUpgradesPanel(
                  groups: groups,
                  thumbFor: (uid) {
                    final it = _layout.itemByUid(uid);
                    return it == null
                        ? null
                        : _art?.lookSprite(it, _shownLevel(it));
                  },
                  onUpgradeGroup: _panelAction,
                  onRush: (uid) => _panelAction([uid], rush: true),
                  gold: WalletStore.instance.gold.value,
                  freeBuilders: freeBuilders,
                  totalBuilders: kUpgradeBuilders,
                  onPick: _pickSuggestion,
                  onClose: () => setState(() => _upOpen = false),
                ),
              ),
            ),
          Positioned.fill(child: GardenRise(id: _sel, child: _trayLayer(hud))),
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                    painter:
                        FarmFlightPainter(_flights, (key) => _art?.props[key])),
              ),
            ),
          ),
          _toast(hud),
          if (_placement case final p?)
            Positioned(
              right: hud.right,
              bottom: hud.rails ? hud.bottom : hud.bottom + 62,
              child: GardenPlacementPad(
                  cell: hud.pad, onNudge: p.busy ? (_, __) {} : _nudge),
            ),
          Positioned(
            left: hud.left,
            right: hud.right,
            bottom: hud.bottom,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: GardenRise(
                  id: _placement == null ? _sel : 'place',
                  child: bar == null
                      ? null
                      : Column(mainAxisSize: MainAxisSize.min, children: [
                          if (_upPreview() case final pv?)
                            GardenRiseItem(
                              child: Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: IgnorePointer(child: pv)),
                            ),
                          bar,
                        ]),
                ),
              ),
            ),
          ),
          if (bar == null && _hint)
            Positioned(
              left: 0,
              right: 0,
              bottom: hud.rails ? hud.bottom : hud.bottom + 48,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xE63A1F12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Eşyaya dokun, sürükleyerek taşı',
                      style: TextStyle(
                        fontFamily: 'Alagard',
                        fontSize: 14,
                        color: Color(0xFFFFE9C2),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]);
      }),
    );
  }

  /// Tabela: görünmez dokunma ve erişilebilirlik alanı (yazısı tuvalde,
  /// derinlik sırasıyla çizilir; dokunuş kediyle birlikte değerlendirilir).
  Widget _plaque(int i, Rect r) {
    return Positioned.fromRect(
      rect: r,
      child: Semantics(
        button: true,
        label: '${_gifts[i].title} hediyesi',
        excludeSemantics: true,
        onTap: () => _openGift(i),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _tap(r.topLeft + d.localPosition),
        ),
      ),
    );
  }
}

/// Eğilen görüntüde [row]. satırın yatay kayması: dip sabit, tepe [amp].
int _rowShift(double amp, int row, int h) =>
    (amp * pow((h - 1 - row) / max(1, h - 1), 1.4)).round();

/// Salıncak sarkaç kayması: üst direk (0..5) ve zemin ayakları (h-3..h-1)
/// sabit kalır, oturak bölümü sarkaç gibi sallanır.
String _liveKey(GardenItem it, int level, int f) =>
    'live:${it.kind}:${it.variant}:${it.dir}:$level:$f';

int _pendulumShift(double amp, int row, int h) {
  if (row <= 5 || row >= h - 3) return 0;
  final f = (row - 5) / (h - 8);
  // Oturak alt üçte birde (~f = 0.72) en çok sallanır.
  final weight = sin(pi * f) * (0.4 + 0.8 * f);
  return (amp * weight).round();
}

const _bendKinds = {
  'bigPine',
  'fruitTree',
  'hiveTree',
  'oak',
  'birch',
  'cherry',
  'smallPine',
  'sunflowers',
  'reeds',
  'scarecrow',
  'gardenArch',
};

class _GardenPainter extends CustomPainter {
  _GardenPainter(this.s, this.art) : super(repaint: s._repaint);

  final _GardenScreenState s;
  final GardenArt art;
  static final _img = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  static final _shadow = Paint()
    ..color = const Color(0x30000000)
    ..isAntiAlias = false;
  static final _dragShadow = Paint()
    ..color = const Color(0x45000000)
    ..isAntiAlias = false;
  static final _eyes = Paint()
    ..color = const Color(0xFFFFE27A)
    ..isAntiAlias = false;
  static final _glassOff = Paint()
    ..color = const Color(0xFF4A4A5E)
    ..isAntiAlias = false;
  static final _ghostOkFill = Paint()
    ..color = const Color(0x554CE062)
    ..isAntiAlias = false;
  static final _ghostOkEdge = Paint()
    ..color = const Color(0xCC28A83E)
    ..isAntiAlias = false;
  static final _ghostBadFill = Paint()
    ..color = const Color(0x55F04040)
    ..isAntiAlias = false;
  static final _ghostBadEdge = Paint()
    ..color = const Color(0xCCC82424)
    ..isAntiAlias = false;
  static final _sproutDark = Paint()
    ..color = const Color(0xFF7CCB5A)
    ..isAntiAlias = false;
  static final _sproutLight = Paint()
    ..color = const Color(0xFF9ADB6E)
    ..isAntiAlias = false;
  static final _rootShadow = Paint()
    ..color = const Color(0xFF4E2F20)
    ..isAntiAlias = false;
  static final _warmSoil = Paint()
    ..color = const Color(0xFF6B4430)
    ..isAntiAlias = false;

  static final _ghostImg = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  static final _ghostLine = Paint();

  void _image(Canvas canvas, ui.Image img, double x, double y,
      {bool flip = false}) {
    final w = img.width.toDouble(), h = img.height.toDouble();
    final src = Rect.fromLTWH(0, 0, w, h);
    if (!flip) {
      canvas.drawImageRect(img, src, Rect.fromLTWH(x, y, w, h), _img);
      return;
    }
    canvas.save();
    canvas.translate(x + w, y);
    canvas.scale(-1, 1);
    canvas.drawImageRect(img, src, Rect.fromLTWH(0, 0, w, h), _img);
    canvas.restore();
  }

  void _sliced(
    Canvas canvas,
    ui.Image img,
    double x,
    double y,
    double amp,
    int Function(double amp, int row, int h) shiftFn,
  ) {
    final h = img.height, w = img.width.toDouble();
    if (amp.abs() < .4) {
      _image(canvas, img, x, y);
      return;
    }
    var start = 0, cur = shiftFn(amp, 0, h);
    for (var r = 1; r <= h; r++) {
      final d = r < h ? shiftFn(amp, r, h) : 1 << 20;
      if (d == cur) continue;
      final n = (r - start).toDouble();
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, start + 0.0, w, n),
        Rect.fromLTWH(x + cur, y + start, w, n),
        _img,
      );
      start = r;
      cur = d;
    }
  }

  void _text(Canvas canvas, ui.Paragraph p, Rect r) {
    final box = Rect.fromLTRB(r.left + 2, r.top + 1, r.right - 2, r.bottom - 1);
    final k = min(box.width / p.width, box.height / p.height);
    canvas.save();
    canvas.translate(
      box.center.dx - p.width * k / 2,
      box.center.dy - p.height * k / 2,
    );
    canvas.scale(k);
    canvas.drawParagraph(p, Offset.zero);
    canvas.restore();
  }

  static final _guidePaint = Paint()..color = const Color(0xE6FFF1A8);

  void _drawGhostFootprint(Canvas canvas, GardenLayout l) {
    for (final fp in s._edit.ghostFootprints) {
      _ghostRect(canvas, l, fp);
    }
    // Komşuyla aynı hizada: kesikli çizgi.
    for (final g in s._edit.guides) {
      for (var a = g.from; a < g.to; a += 5) {
        final len = min(3.0, g.to - a);
        canvas.drawRect(
            g.vertical
                ? Rect.fromLTWH(g.at - .5, l.ground + a, 1, len)
                : Rect.fromLTWH(a, l.ground + g.at - .5, len, 1),
            _guidePaint);
      }
    }
  }

  void _ghostRect(Canvas canvas, GardenLayout l, Rectangle<int> fp) {
    final x = fp.left.toDouble();
    final y = (l.ground + fp.top).toDouble();
    final w = fp.width.toDouble();
    final h = fp.height.toDouble();
    final valid = s._placement == null ? s._edit.ghostValid : s._canConfirm;
    final fill = valid ? _ghostOkFill : _ghostBadFill;
    final edge = valid ? _ghostOkEdge : _ghostBadEdge;
    canvas.drawRect(Rect.fromLTWH(x, y, w, h), fill);
    canvas.drawRect(Rect.fromLTWH(x, y, w, 1), edge);
    canvas.drawRect(Rect.fromLTWH(x, y + h - 1, w, 1), edge);
    canvas.drawRect(Rect.fromLTWH(x, y, 1, h), edge);
    canvas.drawRect(Rect.fromLTWH(x + w - 1, y, 1, h), edge);
  }

  void _drawSelection(Canvas canvas, GardenLayout l) {
    final sel = s._sel;
    if (sel == null) return;
    final uids = s._selRow.isEmpty ? {sel} : s._selRow;
    final a = .45 + .35 * (.5 + .5 * sin(s._fx.t * 6));
    final edge = Paint()..color = Color.fromRGBO(255, 255, 255, a);
    final fill = Paint()..color = Color.fromRGBO(255, 255, 255, a * .22);
    for (final uid in uids) {
      final it = l.itemByUid(uid);
      if (it == null) continue;
      final vf = s._edit.visualVillageFoot(it);
      final fp = it.moved(vf.dx.round(), vf.dy.round()).footprint;
      final r = Rect.fromLTWH(fp.left - 1.0, l.ground + fp.top - 1.0,
          fp.width + 2.0, fp.height + 2.0);
      canvas.drawRect(r, fill);
      canvas.drawRect(Rect.fromLTWH(r.left, r.top, r.width, 1), edge);
      canvas.drawRect(Rect.fromLTWH(r.left, r.bottom - 1, r.width, 1), edge);
      canvas.drawRect(Rect.fromLTWH(r.left, r.top, 1, r.height), edge);
      canvas.drawRect(Rect.fromLTWH(r.right - 1, r.top, 1, r.height), edge);
      // Köşelerde CoC'deki gibi dışa bakan küçük oklar.
      final cx = r.center.dx.roundToDouble(), cy = r.center.dy.roundToDouble();
      canvas.drawRect(Rect.fromLTWH(r.left - 3, cy - 1, 2, 2), edge);
      canvas.drawRect(Rect.fromLTWH(r.right + 1, cy - 1, 2, 2), edge);
      canvas.drawRect(Rect.fromLTWH(cx - 1, r.top - 3, 2, 2), edge);
      canvas.drawRect(Rect.fromLTWH(cx - 1, r.bottom + 1, 2, 2), edge);
    }
  }

  /// Toplama baloncuğu, iskele ve ilerleme çubuğu.
  void _drawLevel(Canvas canvas, GardenItem it, double x, double y) {
    if (s._bubbleOn(it.uid)) {
      final res = kProducers[it.kind]!.$1.name;
      final f = (s._fx.t * 1.5).floor() % 2;
      final bob = ((s._fx.t * 2.2) % 2 < 1) ? 0.0 : -1.0;
      final b = art.props['bubble:$res:$f'];
      if (b != null) {
        _image(canvas, b, (x + (it.spec.w - 13) / 2).roundToDouble(),
            y - 16 + bob);
      }
    }
    final look = s._levelLook(it.uid);
    if (look == null) return;
    final progress = look.$2;
    if (progress == null) return;
    final k = it.spec;
    final f = (s._fx.t * 4).floor() % 4;
    final scaf = art.props['scaf:${k.w}x${k.h}:$f'];
    if (scaf != null) _image(canvas, scaf, x, y);
    final w = max(12.0, (k.w * .8).roundToDouble());
    final bx = (x + (k.w - w) / 2).roundToDouble(), by = y - 4;
    canvas.drawRect(Rect.fromLTWH(bx - 1, by - 1, w + 2, 4), _barEdge);
    canvas.drawRect(Rect.fromLTWH(bx, by, w, 2), _barBack);
    canvas.drawRect(
        Rect.fromLTWH(
            bx, by, (w * progress.clamp(0.0, 1.0)).roundToDouble(), 2),
        _barFill);
  }

  static final _barEdge = Paint()..color = const Color(0xFF2E2018);
  static final _barBack = Paint()..color = const Color(0xFF6B4A30);
  static final _barFill = Paint()..color = const Color(0xFF7CD65A);

  /// Marangoz işinin kımıldayan karesi (sallanan salıncak, sincap,
  /// güvercin); durağan görünüşteyse null.
  ui.Image? _woodFrame(GardenItem it, bool lifted) {
    if (lifted ||
        s._reduced ||
        !kWoodFrames.containsKey(it.kind) ||
        drawsNew(it.kind, it.dir)) {
      return null;
    }
    final f = woodFrameAt(it.kind, s._fx.t,
        seed: it.uid.hashCode % 97, busy: s._fx.touched(it.uid, 2.6));
    return f == 0 ? null : art.props['wood:${it.kind}:${it.dir}:$f'];
  }

  /// Yeni görünümün canlı karesi: çeşmenin suyu, sallanan salıncak.
  ui.Image? _liveFrame(GardenItem it, bool lifted) {
    if (lifted || s._reduced || s._growing.containsKey(it.uid)) return null;
    final n = liveFrames(it.kind, it.dir, art.time.season);
    if (n == 0) return null;
    final int f;
    if (it.kind == 'swing') {
      final amp = s._fx.pendulumOf(it.uid).toInt().clamp(-2, 2);
      f = const [6, 5, 0, 1, 2][amp + 2];
    } else {
      f = (s._fx.t * 7).floor() % n;
    }
    return f == 0 ? null : art.props[_liveKey(it, s._shownLevel(it), f)];
  }

  /// Yan dönmüş, daha büyüyen çiçek sırası: ön resmin parçaları derinliğe
  /// dizilir.
  void _deepRow(
      Canvas canvas, GardenItem it, ui.Image img, double x, double y) {
    final cols = max(1, (img.width / (it.spec.w + 2)).round());
    final n = max(2, cols), w = (img.width / cols).floorToDouble();
    final h = img.height.toDouble();
    final step = ((it.spec.h - h) / (n - 1)).floorToDouble();
    for (var i = 0; i < n; i++) {
      canvas.drawImageRect(
          img,
          Rect.fromLTWH((i % cols) * w, 0, w, h),
          Rect.fromLTWH(x - (w / 2).floorToDouble(),
              y - h + 1 - (n - 1 - i) * step, w, h),
          _img);
    }
  }

  void _drawItemSprite(
    Canvas canvas,
    GardenItem it,
    double topX,
    double topY,
    double footX,
    double footY, {
    bool lifted = false,
  }) {
    final look = s._growing[it.uid];
    final img = look == null
        ? art.lookSprite(s._lookOf(it), s._shownLevel(it))
        : art.itemSprite(it, stage: look.$1, wilted: look.$2);
    // Ekler paysız köşeyi kullanır; yalnız resim pay kadar yukarı ve sola kayar.
    // Büyüme aşamalarının resmi her yönde ön ölçüdedir.
    final box = lookBox(it.kind, look == null ? it.dir : 0);
    final x = topX + it.spec.ax - box.ax;
    final y = topY + it.spec.ay - box.ay;
    if (img == null) return;
    final fx = s._fx;
    final uid = it.uid;
    final wob = lifted ? 0.0 : fx.wobOf(uid).toDouble();

    final mirror = look != null && it.dir == 3;
    if (mirror) {
      canvas.save();
      canvas.translate(2 * (x + wob) + img.width, 0);
      canvas.scale(-1, 1);
    }
    if (look != null && it.dir.isOdd && it.spec.h > img.height + 4) {
      _deepRow(canvas, it, img, footX + wob, footY);
    } else if (_liveFrame(it, lifted) case final frame?) {
      _image(canvas, frame, x + wob, y);
    } else if (it.kind == 'swing' &&
        it.dir.isEven &&
        !lifted &&
        !drawsNew(it.kind, it.dir)) {
      _sliced(canvas, img, x + wob, y, fx.pendulumOf(uid),
          (amp, row, h) => _pendulumShift(amp, row - h + it.spec.h, it.spec.h));
    } else if (_bendKinds.contains(it.kind) && !lifted) {
      _sliced(canvas, img, x + wob, y, fx.bendOf(uid), _rowShift);
    } else if (_woodFrame(it, lifted) case final frame?) {
      _image(canvas, frame, x, y);
    } else if (it.kind != kCropPlot || lifted) {
      // Yerdeki tarlanın toprağı zemin katmanında çizilir (_plotSoil).
      _image(canvas, img, x + wob, y);
    }
    // Eski canlandırmalar eski çizime göre yerleşmiştir, yenisine uymaz:
    // yeni çizimde yalnız kendi hareketi (paintWorks2, paintDecor2) çizilir.
    // Yeni meyve ağacının meyvesi resmin içindedir.
    final fresh = look == null && drawsNew(it.kind, it.dir);
    if (look == null &&
        (!fresh || hasWorkAnim(it.kind)) &&
        kFarmBuildings.contains(it.kind)) {
      _farmLayer(canvas, it, footX + wob, footY);
    }
    if (look == null &&
        hasKindAnim(it.kind) &&
        s._levelLook(it.uid)?.$2 == null) {
      // Görünüş resmi yön 3'te zaten aynalı; canlı katman aynalı tuvale.
      final flip = facingMirrored(it.dir);
      if (flip) {
        canvas.save();
        canvas.translate(2 * (x + wob) + img.width, 0);
        canvas.scale(-1, 1);
      }
      final level = s._shownLevel(it), seed = it.uid.hashCode;
      if (!paintDecor2(canvas, it.kind,
              x: x + wob,
              y: y,
              level: level,
              dir: it.dir,
              variant: it.variant,
              t: fx.t,
              seed: seed,
              time: art.time) &&
          !fresh) {
        paintKindAnim(canvas, it.kind,
            x: x + wob,
            y: y,
            level: level,
            dir: it.dir,
            variant: it.variant,
            t: fx.t,
            seed: seed,
            time: art.time);
      }
      if (flip) canvas.restore();
    }
    if (mirror) canvas.restore();
    if (it.kind == kCropPlot) _crop(canvas, it, topX + wob, topY, lifted);
    _drawLevel(canvas, it, topX + wob, topY);
    if (fresh && it.kind == 'lamp' && art.time.dark && !lifted) {
      _lampGlass(canvas, it, x + wob, y);
    }
    if (fresh && it.kind != 'catHouse' && it.kind != 'bigPine' ||
        it.dir != 0 && !_litKinds.contains(it.kind)) {
      return;
    }
    switch (it.kind) {
      case 'bigPine' when art.time.christmas:
        fx.paintPineLights(
            canvas, art.time, topX + wob, topY, lifted ? 0 : fx.bendOf(uid));
      case 'lamp' when art.time.dark && fx.lampOff(uid):
        final level = s._shownLevel(it);
        final glasses = it.dir == 0
            ? lampGlass[level]
            : lampSideGlass[it.dir == 2 ? 2 : 1]![level];
        for (var glass in glasses ?? const <Rect>[]) {
          if (facingMirrored(it.dir)) {
            glass = Rect.fromLTWH(
                box.w - glass.right, glass.top, glass.width, glass.height);
          }
          canvas.drawRect(glass.shift(Offset(x + wob, y)), _glassOff);
        }
      case 'catHouse':
        final cat = s._cat;
        if (cat.state == CatState.inside &&
            it.uid == s._layout.catHouse?.uid &&
            fx.t % 3.3 > .18) {
          canvas.drawRect(
              Rect.fromLTWH(topX + wob + 11, topY + 21, 1, 1), _eyes);
          canvas.drawRect(
              Rect.fromLTWH(topX + wob + 15, topY + 21, 1, 1), _eyes);
        }
      case 'gazebo':
        if (art.time.dark || art.time.christmas || fx.gazeboLit(uid)) {
          canvas.save();
          if (facingMirrored(it.dir)) {
            canvas.translate(2 * (topX + wob) + it.spec.w, 0);
            canvas.scale(-1, 1);
          }
          fx.paintGazeboLights(
              canvas, art.time, topX + wob, topY, fx.gazeboLit(uid));
          canvas.restore();
        }
      case 'bed':
        final gi = s._layout.giftIndexOf(uid);
        if (gi == null && !art.time.winter) {
          // Boş yatakta minik filizler.
          for (final fy in const [3.0, 5.0]) {
            for (var sx = 5.0; sx < 24.0; sx += 6) {
              canvas.drawRect(
                  Rect.fromLTWH(topX + wob + sx, topY + fy, 1, 1), _sproutDark);
              canvas.drawRect(
                  Rect.fromLTWH(topX + wob + sx + 1, topY + fy - 1, 1, 1),
                  _sproutLight);
            }
          }
        } else if (gi != null) {
          if (art.time.winter) {
            // Kışın hediye bitkisinin dibinde sıcak erimiş toprak halkası.
            canvas.drawRect(
                Rect.fromLTWH(footX + wob - 4, footY - 5, 9, 2), _warmSoil);
            canvas.drawRect(
                Rect.fromLTWH(footX + wob - 3, footY - 6, 7, 1), _warmSoil);
          }
          canvas.drawRect(
              Rect.fromLTWH(footX + wob - 4, footY - 4, 9, 1), _rootShadow);
        }
    }
  }

  /// Üstüne ışık bindirilen, her yönde ışığı görünen türler.
  /// Yeni görünümün lambası: camın içi arada bir kısılır; söndürülünce kararır.
  void _lampGlass(Canvas canvas, GardenItem it, double x, double y) {
    final off = s._fx.lampOff(it.uid);
    if (!off && s._reduced) return;
    final seed = it.uid.hashCode % 97, t = s._fx.t + seed;
    final dim = sin(t * 2.3) * .5 + sin(t * 7.1) * .3 + sin(t * 17) * .2;
    if (!off && dim < .15) return;
    final paint = off ? _glassOff : (_glassDim..color = _dimGlass(dim));
    for (final r in glass2(it.kind, it.variant, it.dir, s._shownLevel(it))) {
      canvas.drawRect(r.shift(Offset(x, y)), paint);
    }
  }

  static final _glassDim = Paint()..isAntiAlias = false;
  static Color _dimGlass(double k) =>
      const Color(0xFFB4652F).withAlpha((k * 110).round().clamp(0, 110));

  static const _litKinds = {'bigPine', 'lamp', 'gazebo'};

  /// Çalışan atölyenin canlandırması, ağacın ve çalının meyveleri.
  void _farmLayer(Canvas canvas, GardenItem it, double x, double y) {
    final uid = it.uid, st = s._farm.state.value;
    if (kFruitBuildings.contains(it.kind)) {
      final job = st.jobs[uid];
      if (job != null && s._ghosts[uid] == null) {
        canvas.save();
        if (facingMirrored(it.dir)) {
          final box = lookBox(it.kind, it.dir);
          canvas.translate(2 * (x - box.ax) + box.w, 0);
          canvas.scale(-1, 1);
        }
        paintFruitOverlay(canvas, it.kind,
            x: x,
            y: y,
            level: s._shownLevel(it),
            progress: job.progress(s._farm.now()));
        canvas.restore();
      }
    } else if (hasWorkAnim(it.kind)) {
      // Yel değirmeninin kanatları yalnız burada: boşta ve inşaatta da çizilir.
      final building = s._levelLook(uid)?.$2 != null;
      if (building && it.kind != 'windmill') return;
      final level = s._shownLevel(it);
      final working = !building && st.workingAt(uid, s._farm.now());
      final time = s._reduced ? 0.0 : s._fx.t;
      if (paintWorks2(canvas, it.kind,
              x: x,
              y: y,
              level: level,
              dir: it.dir,
              working: working,
              t: art.time,
              time: time) ||
          drawsNew(it.kind, it.dir)) {
        return;
      }
      paintWorkAnim(canvas, it.kind,
          x: x,
          y: y,
          level: level,
          dir: it.dir,
          working: working,
          t: art.time,
          time: time);
    }
  }

  /// Tarladaki ekin ya da yanıtı beklenen iyimser hâli.
  void _plotSoil(Canvas canvas, GardenItem it, double topX, double topY) {
    final img = art.lookSprite(s._lookOf(it), s._shownLevel(it));
    if (img == null) return;
    final box = lookBox(it.kind, it.dir);
    _image(canvas, img, topX + it.spec.ax - box.ax + s._fx.wobOf(it.uid),
        topY + it.spec.ay - box.ay);
  }

  void _crop(Canvas canvas, GardenItem it, double x, double topY, bool lifted) {
    final ghost = s._ghosts[it.uid];
    final job = ghost?.tool == FarmTool.sickle ? null : s._farm.jobFor(it.uid);
    final recipe = job?.recipe ?? ghost?.recipe;
    if (recipe == null) return;
    final side = it.dir.isOdd;
    if ((job?.watered ?? false) || ghost?.tool == FarmTool.water) {
      // Su karıklarda parlar; dikdörtgen leke bırakmaz.
      if (drawsNew(it.kind, it.dir)) {
        _wetSoil(canvas, x, topY, side);
      } else {
        for (var row = 2; row <= it.spec.h - 6; row += 4) {
          canvas.drawRect(
              Rect.fromLTWH(
                  x + 2 + (row & 4) / 4, topY + row, it.spec.w - 5.0, 2),
              _wet);
        }
      }
    }
    final stage = job?.stage(s._farm.now()) ?? 0;
    final crop = art.props['crop:$recipe:$stage'];
    if (crop == null) return;
    var img = crop;
    var from = 0.0;
    if (stage >= 2 && !lifted && !s._reduced) {
      final t = s._fx.t;
      final sway = art
          .props[cropSwayKey(recipe, stage, stage == 3 && cropGust(t, it.x))];
      if (sway != null) {
        img = sway;
        from = cropSwayFrame(t, it.x) * kCropArtW + 0.0;
      }
    }
    final cy = topY + it.spec.h - kCropArtLift - kCropArtH;
    void part(double sx, double w, double dy) => canvas.drawImageRect(
        img,
        Rect.fromLTWH(from + sx, 0, w, kCropArtH + 0.0),
        Rect.fromLTWH(x + (it.spec.w - w) / 2, cy + dy, w, kCropArtH + 0.0),
        _img);
    if (!side) {
      return part(0, kCropArtW + 0.0, 0);
    }
    // Yan dönmüş tarla: sıranın sol yarısı arkada, sağ yarısı önde.
    const half = kCropArtW / 2;
    part(0, half, -half);
    part(half, half, 0);
  }

  /// Yeni toprağın ıslak karıkları: koyu şerit, üstünde kesik parıltı.
  void _wetSoil(Canvas canvas, double x, double topY, bool side) {
    void strip(double dx, double dy, double w, List<double> glints) {
      canvas.drawRect(Rect.fromLTWH(x + dx, topY + dy, w, 2), _wet2);
      for (final g in glints) {
        canvas.drawRect(Rect.fromLTWH(x + g, topY + dy, 3, 1), _glint);
      }
    }

    if (!side) {
      strip(3, 6, 23, const [7, 19]);
      strip(4, 11, 23, const [12, 23]);
      return;
    }
    for (var row = 0; row < 5; row++) {
      strip(2.0 + row % 2, 5.0 + row * 5, 8, [row.isEven ? 3 : 6]);
    }
  }

  static final _wet2 = Paint()..color = const Color(0x732B3F5C);
  static final _glint = Paint()..color = const Color(0xB36C9DAA);
  static final _wet = Paint()..color = const Color(0x661e1827);
  static final _auraFill = Paint()..color = const Color(0x244cffdc);
  static final _auraEdge = Paint()..color = const Color(0xd9fff8b4);
  static final _plotEdge = Paint()
    ..color = const Color(0xe6fff8b4)
    ..strokeWidth = 1.5
    ..style = PaintingStyle.stroke;
  static final _cream = Paint()..color = const Color(0xfffff8de);

  void _farmGround(Canvas canvas, GardenLayout l) {
    final edit = s._edit;
    final it = edit.dragging ?? (s._sel == null ? null : l.itemByUid(s._sel!));
    if (it == null || !kFarmAuras.containsKey(it.kind)) return;
    final x = edit.isDragging ? edit.ghostX : it.x;
    final y = edit.isDragging ? edit.ghostY : it.y;
    final level = s._farmLevel(it);
    final radius = auraRadius(it.kind, level).toDouble();
    final center = Offset(x.toDouble(), l.worldY(y).toDouble());
    canvas.drawCircle(center, radius, _auraFill);
    for (var a = 0.0; a < pi * 2; a += 5 / radius) {
      canvas.drawCircle(center + Offset.fromDirection(a, radius), 1, _auraEdge);
    }
    for (final plot in l.itemsOfKind(kCropPlot)) {
      if (!inAura(it.kind, level, x, y, plot.x, plot.y)) continue;
      final k = plot.spec;
      final soil = Rect.fromLTWH(plot.x - k.w / 2, l.worldY(plot.y) - k.h + 1.0,
          k.w.toDouble(), k.h.toDouble());
      canvas.drawRRect(
          RRect.fromRectAndRadius(soil.inflate(1), const Radius.circular(4)),
          _plotEdge);
    }
  }

  void _farmMarkers(Canvas canvas, GardenLayout l) {
    final now = s._farm.now(), view = _cullRect();
    for (final m in s._marks) {
      final it = m.item;
      if (s._edit.isLifted(it.uid) || _hidden(view, it.x, l.worldY(it.y))) {
        continue;
      }
      paintFarmMark(
          canvas, m, s._farmBubble(it), now, s._fx.t, (key) => art.props[key]);
    }
    final plot = s._sel == null ? null : l.itemByUid(s._sel!);
    if (plot == null || plot.kind != kCropPlot || s._edit.isDragging) return;
    final near =
        nearAuras(plot, _GardenScreenState._auraItems(l), s._farmLevel);
    final bubble = s._farmBubble(plot);
    final y = bubble.bottom - 5;
    for (final (i, kind) in near.indexed) {
      final img = art.props[kind == 'apiary' ? 'bee0' : 'buff:$kind'];
      if (img == null) continue;
      final c = Offset(bubble.center.dx + (i - (near.length - 1) / 2) * 12, y);
      canvas.drawCircle(c, 6, _barEdge);
      canvas.drawCircle(c, 5.5, _cream);
      canvas.drawImageRect(
          img,
          Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          Rect.fromCenter(center: c, width: 10, height: 10),
          _img);
    }
  }

  /// Kameranın gördüğü yer, en büyük eşyanın payıyla (null: hepsi çizilir).
  Rect? _cullRect() {
    final v = s._audio.view;
    if (!debugGardenCull || v.isEmpty) return null;
    return Rect.fromLTRB(v.left - 44, v.top - 24, v.right + 44, v.bottom + 84);
  }

  static bool _hidden(Rect? view, num x, num footY) =>
      view != null &&
      (x < view.left ||
          x > view.right ||
          footY < view.top ||
          footY > view.bottom);

  @override
  void paint(Canvas canvas, Size size) {
    final l = s._layout, fx = s._fx, edit = s._edit, props = art.props;
    _image(canvas, art.background, -kFrameSide.toDouble(), 0);
    for (final land in kGardenLands) {
      if (l.owned.contains(land.id)) continue;
      final ready = landBuyBlocker(land,
              owned: l.owned,
              gardenLevel: s._progress.progress.value.level,
              gold: land.price) ==
          null;
      final r = l.signRect(land);
      _image(canvas, props['land:${land.id}:$ready']!, r.left, r.top);
    }
    final weather = s._weather;
    if (weather.rainbow > 0) {
      _drawRainbow(canvas, l, s._audio.view, weather.rainbow);
    }

    // Başlık tabelası ve yazısı (iplerinde sallanabilir).
    final sw = fx.swingDx('title').toDouble();
    final to = l.titleOrigin;
    _image(canvas, props['title']!, to.x + sw, to.y + 0.0);
    _text(
      canvas,
      s._title(art.time.dark),
      Rect.fromLTWH(l.title.left + 2 + sw, l.title.top, 56, 12),
    );

    _farmGround(canvas, l);
    // Sürükleme hayalet ayak izi (zeminin üstünde, sprite'ların altında).
    if (edit.isDragging) {
      _drawGhostFootprint(canvas, l);
    }

    // Gölet: su altındaki koi ve nilüfer yaprakları (kışın göl buzlu).
    final crit = s._critters;
    if (!art.time.winter) {
      for (final k in crit.koi) {
        if (k.state != 0) continue;
        final img = props['koi${k.variant}:${k.frame}'];
        if (img == null) continue;
        _image(canvas, img, (k.x - kKoiW ~/ 2).roundToDouble(),
            (k.y - kKoiH ~/ 2).roundToDouble(),
            flip: k.faceLeft);
      }
      for (final p in crit.pads) {
        final img = props['lily${p.$3}'];
        if (img == null) continue;
        _image(canvas, img, (p.$1 - kLilyW ~/ 2).roundToDouble(),
            (p.$2 - kLilyH ~/ 2).roundToDouble());
      }
    }

    // Derinlik: her şey ayak hizasına göre sıralanır (eşitlikte ekleme sırası).
    final drawList = <(double, int, VoidCallback)>[];
    void add(num y, VoidCallback f) =>
        drawList.add((y.toDouble(), drawList.length, f));

    // Seçili eşyanın (veya çit sırasının) ayak izi: yanıp sönen beyaz çerçeve.
    if (!edit.isDragging) _drawSelection(canvas, l);

    for (final uid in s._cutFx.uids) {
      add(s._cutFx.depthOf(uid), () => s._cutFx.paint(canvas, uid));
    }
    final view = _cullRect();
    for (final it in l.items) {
      if (it.kind == 'snowman' && !art.time.winter) continue;
      // Kesilen eşya, animasyon bitse de sunucu yanıtlayana dek görünmez.
      if (edit.isLifted(it.uid) ||
          s._cutFx.hides(it.uid) ||
          s._clearing.contains(it.uid)) {
        continue;
      }
      final vf = edit.visualVillageFoot(it);
      final footX = vf.dx.roundToDouble();
      final footY = (l.ground + vf.dy).roundToDouble();
      if (_hidden(view, footX, footY)) continue;
      final bounce = edit.bounceOffset(it.uid).roundToDouble();
      final topX = footX - it.spec.ax;
      final topY = footY - it.spec.ay - bounce;

      // Toprak zeminin parçasıdır: hiçbir eşyanın ya da kedinin önüne geçmez.
      if (it.kind == kCropPlot) {
        add(footY - 10000, () => _plotSoil(canvas, it, topX, topY));
      }
      add(it.kind == 'bed' ? footY - 10000 : footY,
          () => _drawItemSprite(canvas, it, topX, topY, footX, footY));

      if (it.kind == 'bed') {
        final gi = l.giftIndexOf(it.uid);
        if (gi != null && gi < s._gifts.length) {
          final plantX = footX;
          final plantY = footY - 4 - bounce;
          final frames = art.plants[s._gifts[gi].plant]!;
          add(
            footY + .1,
            () => _image(
              canvas,
              frames[fx.sway(gi) + 1],
              plantX - kPlantSize / 2,
              plantY - (kPlantSize - 1.0),
            ),
          );
          final pr = Rect.fromLTWH(
            footX - 15.0,
            footY + 2.0 - bounce,
            GardenLayout.bedW + 2.0,
            9,
          );
          add(pr.bottom + 2, () {
            _image(canvas, art.plaque, pr.left, pr.top - 1);
            _text(canvas, s._plaqueText(gi), pr);
          });
        }
      }
    }

    final cat = s._cat;
    if (cat.visible) {
      add(cat.y, () {
        final x = cat.x.roundToDouble(), y = cat.y.roundToDouble();
        final hop = cat.hopOffset.roundToDouble();
        final w = cat.sleeping ? kCatSleepShadowW : kCatShadowW;
        canvas.drawRect(Rect.fromLTWH(x - w / 2, y, w, 1), _shadow);
        canvas.drawRect(Rect.fromLTWH(x - w / 2 + 2, y + 1, w - 4, 1), _shadow);
        _image(
          canvas,
          art.cat[cat.pose]!,
          x - kCatFootX,
          y - (kCatH - 1) - hop,
          flip: cat.flip,
        );
      });
    }

    final life = s._life;
    for (final b in life.birds) {
      if (b.state == 0) add(b.y, () => _bird(canvas, b));
    }
    final cr = s._critters;
    for (final d in cr.ducks) {
      add(
          d.y,
          () => _critter(
              canvas, 'duck${d.drake ? 1 : 0}:${d.frame}', d, kDuckAnchor));
    }
    for (final f in cr.frogs) {
      add(f.y + 1, () => _critter(canvas, 'frog${f.frame}', f, kFrogAnchor));
    }
    for (final k in cr.koi) {
      if (k.state == 0) continue;
      // Sudan sıçrayan balık ve düştüğü yerdeki halka.
      add(
          k.y,
          () => _critter(canvas, 'koi${k.variant}:${k.frame}', k,
              (kKoiW ~/ 2, kKoiH - 1)));
    }
    for (final d in cr.ducklings) {
      add(d.y,
          () => _critter(canvas, 'duckling${d.frame}', d, kDucklingAnchor));
    }
    for (final g in cr.ground) {
      final (key, anchor) = switch (g.kind) {
        CritterKind.bunny => ('bunny', kBunnyAnchor),
        CritterKind.hedgehog => ('hedgehog', kHedgehogAnchor),
        _ => ('squirrel', kSquirrelAnchor),
      };
      add(g.y,
          () => _critter(canvas, '$key${g.frame}', g, anchor, shadow: true));
    }

    if (!art.time.night && weather.storm == 0) {
      for (final coop in l.itemsOfKind('chickenCoop')) {
        if (edit.isLifted(coop.uid)) continue;
        final runs = l.chickenRuns(coop);
        for (var v = 0;
            v < min(runs.length, s._farmLevel(coop) >= 3 ? 3 : 2);
            v++) {
          final (left, right, y) = runs[v];
          final duration = (right - left) / 6;
          final phase = (fx.t + v * 4.7 + coop.x * .19) % (2 * duration + 6);
          final flip = phase >= duration + 3;
          final step = flip ? phase - duration - 3 : phase;
          final x = (flip
                  ? right - 6 * min(step, duration)
                  : left + 6 * min(step, duration))
              .roundToDouble();
          final frame = step < duration
              ? (step * 7).floor() % 2
              : step < duration + 1.8
                  ? 2 + (step * 5).floor() % 2
                  : 4;
          final img = props['hen:$v:$frame'];
          if (img != null) {
            add(y, () {
              canvas.drawOval(Rect.fromLTWH(x - 4, y - 1.0, 8, 2), _shadow);
              _image(canvas, img, x - kChickenW / 2, y - kChickenH + 1.0,
                  flip: flip);
            });
          }
        }
      }
    }
    for (final (y, draw) in s._farmLife.drawables(art.time)) {
      add(y, () => draw(canvas));
    }
    for (final b in s._builders.builders) {
      add(b.y, () => _builder(canvas, b));
    }

    drawList.sort((a, b) {
      final c = a.$1.compareTo(b.$1);
      return c != 0 ? c : a.$2.compareTo(b.$2);
    });
    for (final it in drawList) {
      it.$3();
    }
    for (final p in s._hammerSparks) {
      final f = min(kSparkFrames - 1, (p[2] / .1).floor());
      final img = art.props['spark$f'];
      if (img != null) {
        _image(canvas, img, (p[0] - kSparkW ~/ 2).roundToDouble(),
            (p[1] - kSparkH ~/ 2).roundToDouble());
      }
    }

    // Yükseltmeler paneli açıkken yükseltilebilir eşyaların üstünde ok.
    if (s._upOpen) {
      final f = (fx.t * 2.5).floor() % kUpArrowFrames;
      final img = art.props['uparrow$f'];
      if (img != null) {
        for (final sg in s._arrowUids) {
          final it = l.itemByUid(sg);
          if (it == null) continue;
          final r = l.itemRect(it);
          _image(canvas, img, (r.center.dx - kUpArrowW / 2).roundToDouble(),
              (r.top - kUpArrowH - 2).roundToDouble());
        }
      }
    }

    // Zincir: sıradaki eşyanın yanıp sönen saydam hâli.
    final ghosts = s._chainGhosts();
    if (ghosts.isNotEmpty) {
      final a = .28 + .3 * (.5 + .5 * sin(fx.t * 5));
      for (final g in ghosts) {
        final img = art.lookSprite(g, 1);
        if (img == null) continue;
        final rect = l.itemRect(g);
        final x = rect.left, y = rect.top;
        // Saydamlık boyanın renginden: ekran dışı katman (saveLayer) yok.
        _ghostImg.color = Color.fromRGBO(255, 255, 255, a);
        canvas.drawImage(img, Offset(x, y), _ghostImg);
        // Ayak hizasında ince parlak çizgi: "buraya konur".
        _ghostLine.color = Color.fromRGBO(255, 244, 190, min(1, a + .2));
        canvas.drawRect(
            Rect.fromLTWH(x + 1, l.ground + g.y + 1.0, img.width - 2.0, 1),
            _ghostLine);
        if ((s._ghostLabel, s._chain) case (final label?, final c?)) {
          final badge =
              l.chainBadge(g, GardenItem('', c.kind, c.x, c.y, dir: c.dir));
          canvas.drawRect(badge, _barEdge);
          _text(canvas, label, badge);
        }
      }
    }

    // Susamış bitkilerin üstünde süzülen su damlası (her şeyin üstünde).
    if (s._growing.isNotEmpty) {
      final f = (fx.t * 2).floor() & 1;
      final drop = props['water$f'];
      for (final it in l.items) {
        final look = s._growing[it.uid];
        if (drop == null || look == null || look.$3 == Thirst.ok) continue;
        if (edit.isLifted(it.uid)) continue;
        final vf = edit.visualVillageFoot(it);
        final bob = (sin(fx.t * 3 + it.x) * 1.5).roundToDouble();
        _image(canvas, drop, vf.dx.roundToDouble() - 4,
            l.ground + vf.dy.roundToDouble() - 30 + bob);
      }
    }

    _farmMarkers(canvas, l);
    // Sürüklenen eşya: 1+ birim havada, ayağında yumuşak gölge, en üstte.
    // Sıra parçaları önden arkaya, elde tutulan eşyayla aynı havada.
    final lift0 = edit.dragLift.roundToDouble();
    for (final f in [...edit.followers]..sort((a, b) => a.y.compareTo(b.y))) {
      final gx = (f.x + edit.ghostDx).toDouble();
      final gy = (l.ground + f.y + edit.ghostDy).toDouble();
      final w = f.spec.fw.toDouble();
      canvas.drawRect(Rect.fromLTWH(gx - w / 2, gy - 1, w, 2), _dragShadow);
      _drawItemSprite(
          canvas, f, gx - f.spec.ax, gy - f.spec.ay - lift0, gx, gy - lift0,
          lifted: true);
    }
    final dragged = edit.dragging;
    if (dragged != null) {
      final gx = edit.ghostX.toDouble();
      final gy = (l.ground + edit.ghostY).toDouble();
      final lift = lift0;
      final swW = dragged.spec.fw.toDouble();
      canvas.drawRect(Rect.fromLTWH(gx - swW / 2, gy - 1, swW, 2), _dragShadow);
      canvas.drawRect(
        Rect.fromLTWH(gx - swW / 2 + 2, gy + 1, max(2, swW - 4), 1),
        _dragShadow,
      );
      final topX = gx - dragged.spec.ax;
      final topY = gy - dragged.spec.ay - lift;
      _drawItemSprite(canvas, dragged, topX, topY, gx, gy - lift, lifted: true);
      if (dragged.kind == 'bed') {
        final gi = l.giftIndexOf(dragged.uid);
        if (gi != null && gi < s._gifts.length) {
          final frames = art.plants[s._gifts[gi].plant]!;
          _image(
            canvas,
            frames[fx.sway(gi) + 1],
            gx - kPlantSize / 2,
            gy - 4 - lift - (kPlantSize - 1.0),
          );
          final pr = Rect.fromLTWH(
            gx - 15.0,
            gy + 2.0 - lift,
            GardenLayout.bedW + 2.0,
            9,
          );
          _image(canvas, art.plaque, pr.left, pr.top - 1);
          _text(canvas, s._plaqueText(gi), pr);
        }
      }
    }

    // Uçan kuşlar ve arılar her şeyin üstünde.
    for (final b in life.birds) {
      if (b.state == 1) _bird(canvas, b);
    }
    if (!art.time.winter) {
      for (final b in life.bees) {
        if (b.state == 0) continue;
        final f = b.state == 1
            ? (b.phase * 22).floor() % 2
            : (b.phase * 3).floor() % 2;
        _image(
          canvas,
          props['bee$f']!,
          b.x.roundToDouble() - 3,
          b.y.roundToDouble() - 3,
          flip: b.faceLeft,
        );
      }
    }
    // Kelebekler ve ateş böcekleri (uçanlar, her şeyin üstünde).
    for (final f in cr.flyers) {
      final key = f.kind == CritterKind.butterfly
          ? 'bfly${f.variant}:${f.frame}'
          : 'ffly${f.frame}';
      final img = props[key];
      if (img == null) continue;
      if (f.kind == CritterKind.butterfly) {
        canvas.drawRect(
            Rect.fromLTWH(f.x.roundToDouble() - 1, f.y.roundToDouble(), 2, 1),
            _shadow);
      }
      _image(canvas, img, (f.x - img.width / 2).roundToDouble(),
          (f.y - f.alt - img.height / 2).roundToDouble(),
          flip: f.faceLeft);
    }
    s._farmLife.paintSky(canvas, art.time);
    fx.paint(canvas, art.time);
    if (weather.rain > 0) {
      _drawRain(canvas, s._audio.view, fx.t, weather.rain, art.time.winter);
    }
    if (weather.storm > 0) {
      _drawStorm(canvas, s._audio.view, fx.t, weather.storm);
    }
  }

  // ── Hava: yağmur ve gökkuşağı ──
  static final _rainBuf = Float32List(_rainMax * 4);
  static final _splashBuf = Float32List(_rainMax ~/ 3 * 6);
  static const _rainMax = 420;

  /// Hava çizimleri her karede yeni boya almasın (CanvasKit'te çöp yükü).
  static final _tintPaint = Paint();
  static final _bowPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..isAntiAlias = false;
  static final _rainPaint = Paint()
    ..isAntiAlias = false
    ..strokeWidth = 1
    ..strokeCap = StrokeCap.butt;

  /// 0..1 arası kararlı sözde rastgele (damla başına sabit).
  static double _h(double n) {
    final v = sin(n * 12.9898) * 43758.5453;
    return v - v.floorToDouble();
  }

  void _drawRain(Canvas canvas, Rect v, double t, double k, bool winter) {
    if (v.isEmpty) return;
    // Bulutlu gök: ancak sezilen bir serinlik. Yağmur bahçeyi örtmez; bütün
    // ayrıntılar okunur kalır.
    canvas.drawRect(
        v.inflate(4), _tintPaint..color = Color.fromRGBO(38, 50, 78, .06 * k));
    final w = v.width + 24, h = v.height + 24;
    final n = min(_rainMax, (v.width * v.height / 170 * k).round());
    final buf = _rainBuf;
    for (var i = 0; i < n; i++) {
      final speed = 150 + _h(i + .3) * 60;
      final y = (_h(i + .7) * h + t * speed) % h;
      final x = (_h(i + .1) * w - y * .22) % w;
      final x0 = v.left - 12 + x, y0 = v.top - 12 + y;
      buf[i * 4] = x0;
      buf[i * 4 + 1] = y0;
      buf[i * 4 + 2] = x0 - 1;
      buf[i * 4 + 3] = y0 + 3;
    }
    _rainPaint.color = Color.fromRGBO(206, 228, 250, .30 + .12 * k);
    canvas.drawRawPoints(
        ui.PointMode.lines, Float32List.sublistView(buf, 0, n * 4), _rainPaint);
    // Yere çarpan damlaların küçük sıçramaları.
    final m = n ~/ 3;
    final sb = _splashBuf;
    var c = 0;
    for (var i = 0; i < m; i++) {
      final ph = t * 4 + _h(i + 9.1);
      final slot = ph.floorToDouble();
      if (ph - slot > .3) continue;
      final x = v.left + _h(i * 3.1 + slot) * v.width;
      final y = v.top + _h(i * 7.7 + slot * 1.3) * v.height;
      sb[c++] = x - 1;
      sb[c++] = y;
      sb[c++] = x + 1;
      sb[c++] = y;
      sb[c++] = x;
      sb[c++] = y - 1;
    }
    _rainPaint.color = Color.fromRGBO(220, 236, 252, .5 * k);
    canvas.drawRawPoints(
        ui.PointMode.points, Float32List.sublistView(sb, 0, c), _rainPaint);
  }

  /// Tipi: rüzgârla yana savrulan seyrek, yarı saydam kar çizgileri; beyaz
  /// zeminde de seçilsinler diye mavimsi kenarlı. Görüşü kapatmaz.
  void _drawStorm(Canvas canvas, Rect v, double t, double k) {
    if (v.isEmpty) return;
    canvas.drawRect(
        v.inflate(4), _tintPaint..color = Color.fromRGBO(70, 86, 120, .05 * k));
    final w = v.width + 30, h = v.height + 24;
    final n = min(_rainMax, (v.width * v.height / 240 * k).round());
    final buf = _rainBuf;
    for (var i = 0; i < n; i++) {
      final speed = 70 + _h(i + .3) * 50;
      final y = (_h(i + .7) * h + t * speed) % h;
      final x = (_h(i + .1) * w + t * speed * 2.4) % w;
      final x0 = v.left - 15 + x, y0 = v.top - 12 + y;
      final len = 2 + _h(i + 5.5) * 3;
      buf[i * 4] = x0;
      buf[i * 4 + 1] = y0;
      buf[i * 4 + 2] = x0 + len;
      buf[i * 4 + 3] = y0 + len * .4;
    }
    final lines = Float32List.sublistView(buf, 0, n * 4);
    // Önce koyu gölge (1 aşağı), sonra beyaz çizgi.
    canvas.save();
    canvas.translate(0, 1);
    _rainPaint.color = Color.fromRGBO(120, 140, 175, .18 * k);
    canvas.drawRawPoints(ui.PointMode.lines, lines, _rainPaint);
    canvas.restore();
    _rainPaint.color = Color.fromRGBO(255, 255, 255, .40 + .20 * k);
    canvas.drawRawPoints(ui.PointMode.lines, lines, _rainPaint);
  }

  static const _bowColors = [
    Color(0xFFFF5A5A),
    Color(0xFFFFA14A),
    Color(0xFFFFE45A),
    Color(0xFF6FD36F),
    Color(0xFF5AA8FF),
    Color(0xFFA77BFF),
  ];

  /// Gökyüzünde (ufkun üstünde) yumuşak gökkuşağı yayı. Gerçekteki gibi
  /// bakanla birlikte kayar: hep görünen alanın ortasında durur.
  void _drawRainbow(Canvas canvas, GardenLayout l, Rect view, double a) {
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, l.w.toDouble(), l.horizon + 1.0));
    final vw = view.isEmpty ? l.w.toDouble() : view.width;
    final cx = view.isEmpty ? l.w / 2 : view.center.dx;
    final c = Offset(cx, l.horizon + 34.0);
    final rx = vw * .42, ry = 64.0;
    final p = _bowPaint;
    for (var k = 0; k < _bowColors.length; k++) {
      p.color = _bowColors[k].withValues(alpha: .34 * a);
      canvas.drawOval(
          Rect.fromCenter(
              center: c, width: (rx - k * 2) * 2, height: (ry - k * 2) * 2),
          p);
    }
    canvas.restore();
  }

  /// Yerdeki ya da gölet üstündeki canlı: ayak noktası [anchor] hizasında.
  void _critter(Canvas canvas, String key, GardenCritter c, (int, int) anchor,
      {bool shadow = false}) {
    final img = art.props[key];
    if (img == null) return;
    final x = c.x.roundToDouble(), y = c.y.roundToDouble();
    if (shadow) {
      final w = c.alt > 1 ? 4.0 : 6.0;
      canvas.drawRect(Rect.fromLTWH(x - w / 2, y, w, 1), _shadow);
    }
    // Sola bakarken ayna: çapa x'i sprite genişliğine göre yansır.
    final ax = c.faceLeft ? img.width - 1 - anchor.$1 : anchor.$1;
    _image(canvas, img, x - ax, y - anchor.$2 - c.alt.roundToDouble(),
        flip: c.faceLeft);
  }

  void _builder(Canvas canvas, GardenBuilder b) {
    if (b.inside) return;
    // Şemsiyeli kareler henüz pişmediyse şemsiyesiz karşılıkları.
    final img = art.props['builder${b.who}:${b.frame}'] ??
        art.props['builder${b.who}:${b.frame >= 8 ? b.frame - 8 : 0}'];
    if (img == null) return;
    final x = b.x.roundToDouble(), y = b.y.roundToDouble();
    canvas.drawRect(Rect.fromLTWH(x - 3, y, 7, 1), _shadow);
    final ax =
        b.faceLeft ? img.width - 1 - kBuilderAnchor.$1 : kBuilderAnchor.$1;
    _image(canvas, img, x - ax, y - kBuilderAnchor.$2, flip: b.faceLeft);
    if (b.sleeping) {
      // Uyurken başının üstünden süzülen "z".
      final k = (s._fx.t * .5 + b.who * .5) % 1;
      final z = art.props['zz${k < .5 ? 0 : 1}'];
      if (z != null) {
        _image(canvas, z, x + (b.faceLeft ? -6 : 2) + k * 2,
            y - kBuilderH - 4 - k * 6);
      }
    }
  }

  void _bird(Canvas canvas, GardenBird b) {
    final x = b.x.roundToDouble(), y = b.y.roundToDouble();
    if (b.state == 0 || b.alt > 3) {
      canvas.drawRect(Rect.fromLTWH(x - 2, y, 4, 1), _shadow);
    }
    _image(
      canvas,
      art.props['bird${b.pose}']!,
      x - 5,
      y - 8 - b.alt.roundToDouble(),
      flip: b.faceLeft,
    );
  }

  @override
  bool shouldRepaint(_GardenPainter old) => old.art != art;
}

/// Uçuşan küçük kare (kar, yaprak, toprak, kıvılcım).
class _Bit {
  _Bit(this.x, this.y, this.vx, this.vy, this.life, this.color);
  double x, y, vx, vy, age = 0;
  final double life;
  final Color color;
}

/// Orman patikasından fırlayan bir soru işareti.
class _Ask {
  _Ask(this.x, this.y, this.vx, this.vy, this.age, this.big);
  double x, y, vx, vy, age;
  final bool big;
  static const life = 1.7;
  static const rows = [
    '.ooooo.',
    'oolllo.',
    'olooglo',
    'oo.oglo',
    '.ooglo.',
    '.ogoo..',
    '.oooo..',
    '.ogo...',
    '.ooo...',
  ];
  static const bigRows = [
    '..oooooo..',
    '.olllllgo.',
    'ollgooglgo',
    'olgo..olgo',
    'oooo..olgo',
    '....oolgo.',
    '...olggo..',
    '...olgo...',
    '...oooo...',
    '...olgo...',
    '...oggo...',
    '...oooo...',
  ];
}

/// Parçacıklar ve canlı efektler: yağış, ateş böcekleri, kelebekler, baca
/// dumanı, Noel ışıkları, yıldızlar, kalpler, "z"ler, patlamalar, su
/// halkaları, kayan yıldız; nesne sallanma/eğilme/sarkaç zamanlayıcıları.
class _GardenFx {
  _GardenFx(this.rng);

  final Random rng;
  GardenLayout? _l;
  double t = 0, _zTimer = 0, _smokeTimer = 0, _boost = 0;

  /// Tipi şiddeti (garden_weather.dart): kar hızlanır ve yana savrulur.
  double storm = 0;
  List<Point<int>> _stars = const [], _lights = const [];
  List<int> _lightGroup = const [];
  List<Point<int>> _titleWire = const [];
  final _fall = <List<double>>[]; // x, y, hız, faz
  final _flies = <List<double>>[]; // x, y, faz
  final _hearts = <List<double>>[]; // x, y, yaş
  final _zs = <List<double>>[];
  final _smoke = <List<double>>[];
  final _sparks = <List<double>>[];
  final _ripples = <List<double>>[]; // x, y, yaş
  final _marks = <List<double>>[];
  final _shoot = <List<double>>[]; // x, y, yaş
  final _bits = <_Bit>[];
  final _asks = <_Ask>[];
  final _wiggle = <int, double>{};
  final _since = <String, double>{};
  final _flicker = <String, double>{};
  final _gazeboTwinkle = <String, double>{};
  final _paint = Paint()
    ..isAntiAlias = false
    ..strokeWidth = 1
    ..strokeCap = StrokeCap.square;

  void relayout(GardenLayout l) {
    _l = l;
    _rebuildStaticLights(l);
    final fallCount = ((l.w * l.h) / 950).round().clamp(80, 180);
    _fall
      ..clear()
      ..addAll(List.generate(
        fallCount,
        (_) => [
          rng.nextDouble() * l.w,
          rng.nextDouble() * l.h,
          5 + rng.nextDouble() * 7,
          rng.nextDouble() * 6.28,
        ],
      ));
    final flyCount = ((l.w * l.h) / 4000).round().clamp(18, 42);
    _flies
      ..clear()
      ..addAll(List.generate(
        flyCount,
        (_) => [
          6 + rng.nextDouble() * (l.w - 12),
          l.horizon + 8 + rng.nextDouble() * (l.h - l.horizon - 16),
          rng.nextDouble() * 6.28,
        ],
      ));
  }

  /// Eşyalar taşınınca mevcut parçacıkları koruyup yerleşimi günceller.
  void updateLayout(GardenLayout l) {
    _l = l;
    _rebuildStaticLights(l);
  }

  void _rebuildStaticLights(GardenLayout l) {
    final title = l.title.inflate(4);
    _stars = [
      for (final p in gardenStars(l))
        if (!title.contains(Offset(p.x + .0, p.y + .0))) p,
    ];
    final groups = gardenLightGroups(l);
    _lights = [for (final g in groups) ...g.bulbs];
    _lightGroup = [
      for (final (i, g) in groups.indexed)
        for (var k = 0; k < g.bulbs.length; k++) i,
    ];
    _titleWire = groups[2].wire;
  }

  int sway(int i) {
    final w = _wiggle[i];
    if (w != null && w > 0) return (w * 14).floor().isEven ? 1 : -1;
    final k = ((t * 1.2 + i * 1.7) % 4).floor();
    return const [0, 1, 0, -1][k];
  }

  void wiggle(int i) => _wiggle[i] = .6;

  double _age(String k) => t - (_since[k] ?? -99);

  /// Son [s] saniyede dokunuldu mu?
  bool touched(String k, double s) => _age(k) < s;

  /// Ağaç/çam eğilmesi: tepe noktasının yatay kayması. Tam sayıdır: ara
  /// değerlerde kayma sınırı satır satır süzülüp resmi yırtılmış gösteriyordu.
  void bend(String k) => _since[k] = t;
  double bendOf(String k) {
    final a = _age(k);
    return a < 1.8
        ? (2.6 * exp(-2.2 * a) * sin(2 * pi * 1.4 * a)).roundToDouble()
        : 0;
  }

  /// Salıncak sarkaç salınımı (2 sn).
  void pendulum(String k) => _since[k] = t;
  double pendulumOf(String k) {
    final a = _age(k);
    return a < 2.0
        ? (3.2 * exp(-1.1 * a) * sin(2 * pi * 1.15 * a)).roundToDouble()
        : 0;
  }

  /// İplerinde sallanma (başlık tabelası).
  void swing(String k) => _since[k] = t;
  int swingDx(String k) {
    final a = _age(k);
    return a < 2.4 ? (2.6 * exp(-1.5 * a) * sin(2 * pi * 1.1 * a)).round() : 0;
  }

  /// Kısa titreme.
  void wob(String k) => _since[k] = t;
  int wobOf(String k) {
    final a = _age(k);
    return a < .45 ? ((a * 22).floor().isEven ? 1 : -1) : 0;
  }

  void flicker(String uid) => _flicker[uid] = t;
  bool lampOff(String uid) {
    final a = t - (_flicker[uid] ?? -99);
    return a < .7 && sin(a * 38) > .2;
  }

  void twinkleGazebo(String uid) => _gazeboTwinkle[uid] = t;
  bool gazeboLit(String uid) => t - (_gazeboTwinkle[uid] ?? -99) < 2.5;

  void twinkle() => _boost = 1.8;

  void hearts(double x, double y, int n) {
    for (var i = 0; i < n; i++) {
      _hearts.add(
          [x - 6 + rng.nextDouble() * 12, y + rng.nextDouble() * 4, -i * .12]);
    }
  }

  void knock(double x, double y) {
    for (var i = 0; i < 4; i++) {
      _sparks.add([x - 8 + i * 5.0, y - rng.nextDouble() * 3, 0]);
    }
  }

  void puff(double x, double y) {
    for (var i = 0; i < 4; i++) {
      _smoke.add([x + rng.nextDouble() * 3 - 1, y - i * 2.0, -i * .1]);
    }
  }

  void ripple(double x, double y) {
    _ripples.add([x, y, 0]);
    _ripples.add([x, y, -.35]);
  }

  void mark(double x, double y) => _marks.add([x, y, 0]);

  void shootingStar(double x, double y) => _shoot.add([x + 20, y - 6, 0]);

  void burst(double x, double y, int n, List<Color> colors,
      {double spread = 10, double up = 6}) {
    for (var i = 0; i < n; i++) {
      _bits.add(_Bit(
        x + (rng.nextDouble() - .5) * spread,
        y + (rng.nextDouble() - .5) * spread * .4,
        (rng.nextDouble() - .5) * 14,
        -up * (.5 + rng.nextDouble()),
        .7 + rng.nextDouble() * .6,
        colors[rng.nextInt(colors.length)],
      ));
    }
  }

  /// Orman patikasından fırlayan soru işaretleri; öncekiler havadayken yenisi
  /// çıkmaz. [calm]: hareket azaltılmışsa tek işaret yerinde belirir.
  bool wonder(double x, double y, {bool calm = false}) {
    if (_asks.any((a) => a.age < 1)) return false;
    if (calm) {
      _asks.add(_Ask(x, y - 12, 0, 0, 0, true));
      return true;
    }
    for (final (i, (vx, vy)) in const [
      (-2.0, 48.0),
      (-27.0, 30.0),
      (25.0, 34.0),
    ].indexed) {
      _asks.add(_Ask(x + vx * .2, y - 4, vx + rng.nextDouble() * 3,
          -vy - rng.nextDouble() * 4, -i * .09, i == 0));
    }
    burst(x, y - 2, 5, const [Color(0xFF5E8C3E), Color(0xFF8FB653)],
        spread: 12, up: 14);
    return true;
  }

  void _ageAll(List<List<double>> list, double dt, double life,
      void Function(List<double> p) move) {
    for (final p in list) {
      p[2] += dt;
      if (p[2] > 0) move(p);
    }
    list.removeWhere((p) => p[2] > life);
  }

  void update(double dt, GardenTime time, GardenCat cat) {
    final l = _l;
    if (l == null) return;
    t += dt;
    _boost = max(0, _boost - dt);
    _wiggle.updateAll((_, v) => v - dt);
    if (time.season != GardenSeason.summer) {
      final n = time.winter ? _fall.length : min(_fall.length, 28);
      for (var i = 0; i < n; i++) {
        final p = _fall[i];
        final slow = time.winter ? 1.0 + storm * 1.8 : .6;
        p[1] += p[2] * dt * slow;
        p[0] += sin(t * 1.3 + p[3]) * 3 * dt + storm * (24 + p[2] * 2) * dt;
        if (p[0] > l.w) p[0] -= l.w;
        if (p[1] > l.h) {
          p[1] = 0;
          p[0] = rng.nextDouble() * l.w;
        }
      }
    }
    for (final f in _flies) {
      f[0] += cos(t * .7 + f[2]) * 2.5 * dt;
      f[1] += sin(t * .9 + f[2] * 1.3) * 1.8 * dt;
    }
    _ageAll(_hearts, dt, 1.2, (p) => p[1] -= 9 * dt);
    _ageAll(_sparks, dt, .45, (p) => p[1] -= 6 * dt);
    _ageAll(_ripples, dt, 1.3, (_) {});
    _ageAll(_marks, dt, .5, (_) {});
    _ageAll(_shoot, dt, .9, (p) {
      p[0] -= 80 * dt;
      p[1] += 34 * dt;
    });
    for (final b in _bits) {
      b.age += dt;
      b.vy += 38 * dt;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      b.vx *= exp(-2 * dt);
    }
    _bits.removeWhere((b) => b.age > b.life);
    for (final a in _asks) {
      a.age += dt;
      if (a.age <= 0) continue;
      // Fırlar, tepede ağırlaşıp asılı kalır.
      a.x += a.vx * dt;
      a.y += a.vy * dt;
      final drag = exp(-3.2 * dt);
      a.vx *= drag;
      a.vy *= drag;
    }
    _asks.removeWhere((a) => a.age > _Ask.life);
    if (cat.sleeping) {
      _zTimer += dt;
      if (_zTimer > 1.4) {
        _zTimer = 0;
        _zs.add([cat.x + (cat.faceLeft ? -7 : 6), cat.y - 9, 0]);
      }
    }
    _ageAll(_zs, dt, 2.2, (p) {
      p[1] -= 3.5 * dt;
      p[0] += 1.5 * dt;
    });
    if (time.winter || time.dark) {
      _smokeTimer += dt;
      if (_smokeTimer > .9) {
        _smokeTimer = 0;
        final c = l.chimney;
        _smoke.add([c.x.toDouble(), c.y.toDouble(), 0]);
      }
    }
    _ageAll(_smoke, dt, 3.2, (p) {
      p[1] -= 3 * dt;
      p[0] += 1.4 * dt;
    });
  }

  final _pts = <double>[];

  void _dot(double x, double y) => _pts
    ..add(x.floorToDouble() + .5)
    ..add(y.floorToDouble() + .5);

  void _flush(Canvas canvas, Color c) {
    if (_pts.isEmpty) return;
    _paint.color = c;
    canvas.drawRawPoints(
        ui.PointMode.points, Float32List.fromList(_pts), _paint);
    _pts.clear();
  }

  void _rect(Canvas canvas, double x, double y, double w, double h, Color c) {
    _paint.color = c;
    canvas.drawRect(
        Rect.fromLTWH(x.floorToDouble(), y.floorToDouble(), w, h), _paint);
  }

  bool _lit(int i, {bool boosted = false}) => (boosted || _boost > 0)
      ? ((t * 14 - i * .8) % 4) < 2.6
      : sin(t * 1.9 + i * 2.39) > -.55;

  /// Büyük çam üstündeki Noel telini ve ampullerini eşyaya göre canlı çizer.
  void paintPineLights(
      Canvas canvas, GardenTime time, double ox, double oy, double bendAmp) {
    for (final p in kPineLightOffsets.wire) {
      final dx = _rowShift(bendAmp, p.y.clamp(0, kBigTreeH - 1), kBigTreeH);
      _dot(ox + p.x + dx, oy + p.y);
    }
    _flush(canvas, time.shade(const Color(0xFF243626)));

    final bulbs = kPineLightOffsets.bulbs;
    for (var k = 0; k < kBulbColors.length; k++) {
      final c = kBulbColors[k];
      if (time.dark || _boost > 0) {
        for (var i = k; i < bulbs.length; i += kBulbColors.length) {
          if (!_lit(i)) continue;
          final p = bulbs[i];
          final x = ox +
              p.x +
              _rowShift(bendAmp, p.y.clamp(0, kBigTreeH - 1), kBigTreeH);
          final y = oy + p.y;
          _dot(x - 1, y);
          _dot(x + 1, y);
          _dot(x, y - 1);
          _dot(x, y + 1);
        }
        _flush(canvas, c.withAlpha(_boost > 0 ? 0x8A : 0x6A));
      }
      for (var i = k; i < bulbs.length; i += kBulbColors.length) {
        final p = bulbs[i];
        if (_lit(i)) {
          _dot(
              ox +
                  p.x +
                  _rowShift(bendAmp, p.y.clamp(0, kBigTreeH - 1), kBigTreeH),
              oy + p.y);
        }
      }
      _flush(canvas, c);
      for (var i = k; i < bulbs.length; i += kBulbColors.length) {
        final p = bulbs[i];
        if (!_lit(i)) {
          _dot(
              ox +
                  p.x +
                  _rowShift(bendAmp, p.y.clamp(0, kBigTreeH - 1), kBigTreeH),
              oy + p.y);
        }
      }
      _flush(canvas, Color.lerp(c, const Color(0xFF000000), .5)!);
    }
  }

  /// Çardak saçağındaki peri ışıkları (dokununca ya da karanlıkta parlar).
  void paintGazeboLights(
      Canvas canvas, GardenTime time, double ox, double oy, bool boosted) {
    for (var i = 0; i < kGazeboBulbOffsets.length; i++) {
      final p = kGazeboBulbOffsets[i];
      final on = _lit(i + 7, boosted: boosted);
      final c = time.christmas
          ? kBulbColors[i % kBulbColors.length]
          : const Color(0xFFFFE27A);
      final x = ox + p.x, y = oy + p.y;
      if (on && (time.dark || boosted)) {
        _dot(x - 1, y);
        _dot(x + 1, y);
        _dot(x, y + 1);
        _flush(canvas, c.withAlpha(boosted ? 0x88 : 0x55));
      }
      _dot(x, y);
      _flush(canvas, on ? c : Color.lerp(c, const Color(0xFF000000), .45)!);
    }
  }

  void paint(Canvas canvas, GardenTime time) {
    final l = _l;
    if (l == null) return;
    // Göz kırpan yıldızlar.
    if (time.night) {
      for (var i = 0; i < _stars.length; i += 5) {
        if ((t * 1.6 + i * .37) % 3 < 1) {
          _dot(_stars[i].x.toDouble(), _stars[i].y.toDouble());
        }
      }
      _flush(canvas, const Color(0xFFFFFFFF));
    }
    // Kayan yıldız: parlak baş, sönen kuyruk.
    for (final s in _shoot) {
      final fade = 1 - s[2] / .9;
      for (var k = 0; k < 9; k++) {
        _dot(s[0] + k * 2.3, s[1] - k * 1.0);
        _flush(
          canvas,
          const Color(0xFFFFF4D6)
              .withAlpha((255 * fade * (1 - k / 9)).round().clamp(0, 255)),
        );
      }
    }
    if (time.christmas) {
      final titleDx = swingDx('title');
      for (final p in _titleWire) {
        _dot(p.x + titleDx + 0.0, p.y + 0.0);
      }
      _flush(canvas, time.shade(const Color(0xFF243626)));
      for (var k = 0; k < kBulbColors.length; k++) {
        final c = kBulbColors[k];
        if (time.dark || _boost > 0) {
          for (var i = k; i < _lights.length; i += kBulbColors.length) {
            if (!_lit(i)) continue;
            final p = _lights[i];
            final dx = _lightGroup[i] == 2 ? titleDx : 0;
            final x = p.x + dx + 0.0, y = p.y.toDouble();
            _dot(x - 1, y);
            _dot(x + 1, y);
            _dot(x, y - 1);
            _dot(x, y + 1);
          }
          _flush(canvas, c.withAlpha(_boost > 0 ? 0x8A : 0x6A));
        }
        for (var i = k; i < _lights.length; i += kBulbColors.length) {
          if (_lit(i)) {
            final p = _lights[i];
            final dx = _lightGroup[i] == 2 ? titleDx : 0;
            _dot(p.x + dx + 0.0, p.y + 0.0);
          }
        }
        _flush(canvas, c);
        for (var i = k; i < _lights.length; i += kBulbColors.length) {
          if (!_lit(i)) {
            final p = _lights[i];
            final dx = _lightGroup[i] == 2 ? titleDx : 0;
            _dot(p.x + dx + 0.0, p.y + 0.0);
          }
        }
        _flush(canvas, Color.lerp(c, const Color(0xFF000000), .5)!);
      }
    }
    // Baca dumanı.
    for (final p in _smoke) {
      if (p[2] < 0) continue;
      final s = p[2] < 1 ? 1.0 : 2.0;
      _rect(canvas, p[0], p[1], s, s, time.shade(const Color(0xFFD8D8E8)));
    }
    // Uzaktaki ateş böcekleri (yakındakiler çizimli: garden_critters.dart).
    if (time.dark && !time.winter) {
      for (final f in _flies) {
        if ((t * 1.4 + f[2]) % 2.4 < 1.6) _dot(f[0], f[1]);
      }
      _flush(canvas, const Color(0xFFFFF3A0));
    }
    // Su halkaları.
    for (final r in _ripples) {
      if (r[2] < 0) continue;
      final rad = 2 + r[2] * 9, a = 1 - r[2] / 1.3;
      final n = (rad * 4).round();
      for (var k = 0; k < n; k++) {
        final ang = k / n * 2 * pi;
        _dot(r[0] + cos(ang) * rad, r[1] + sin(ang) * rad * .4);
      }
      _flush(canvas, const Color(0xFFE2F4FB).withAlpha((a * 200).round()));
    }
    // Kedinin çağrıldığı yer: küçük halka.
    for (final m in _marks) {
      final rad = 1.5 + m[2] * 8;
      for (var k = 0; k < 10; k++) {
        final ang = k / 10 * 2 * pi;
        _dot(m[0] + cos(ang) * rad, m[1] + sin(ang) * rad * .5);
      }
      _flush(
        canvas,
        const Color(0xFFFFF4D6).withAlpha(((1 - m[2] / .5) * 220).round()),
      );
    }
    // Dokunuş patlamaları (renge göre toplu).
    if (_bits.isNotEmpty) {
      final byColor = <Color, List<_Bit>>{};
      for (final b in _bits) {
        (byColor[b.color] ??= []).add(b);
      }
      for (final e in byColor.entries) {
        for (final b in e.value) {
          _dot(b.x, b.y);
        }
        _flush(canvas, time.soft(e.key));
      }
    }
    // Kar / yaprak / çiçek yaprağı.
    if (time.season != GardenSeason.summer) {
      final n = time.winter ? _fall.length : min(_fall.length, 28);
      for (var i = 0; i < n; i++) {
        _dot(_fall[i][0], _fall[i][1]);
        if (time.season == GardenSeason.autumn || (storm > .3 && i.isEven)) {
          _dot(_fall[i][0] + 1, _fall[i][1]);
        }
      }
      _flush(
        canvas,
        time.shade(switch (time.season) {
          GardenSeason.winter => const Color(0xFFFFFFFF),
          GardenSeason.spring => const Color(0xFFFFC2DA),
          _ => const Color(0xFFE08A2E),
        }),
      );
    }
    // Kalpler.
    for (final h in _hearts) {
      if (h[2] < 0) continue;
      const c = Color(0xFFFF5D8F);
      final x = h[0], y = h[1];
      _rect(canvas, x, y, 2, 1, c);
      _rect(canvas, x + 3, y, 2, 1, c);
      _rect(canvas, x, y + 1, 5, 1, c);
      _rect(canvas, x + 1, y + 2, 3, 1, c);
      _rect(canvas, x + 2, y + 3, 1, 1, c);
    }
    // Patikanın soru işaretleri: koyu kenarlı, son anda yanıp sönerek kaybolur.
    for (final a in _asks) {
      if (a.age < 0 ||
          (a.age > _Ask.life - .35 && (a.age * 16).floor().isOdd)) {
        continue;
      }
      final rows = a.big ? _Ask.bigRows : _Ask.rows;
      final x = a.x - rows.first.length / 2, y = a.y - rows.length;
      for (final (dy, row) in rows.indexed) {
        for (var dx = 0; dx < row.length; dx++) {
          final c = switch (row[dx]) {
            'o' => const Color(0xFF4A2E1A),
            'l' => const Color(0xFFFFF4D6),
            'g' => const Color(0xFFF6C453),
            _ => null,
          };
          if (c != null) _rect(canvas, x + dx, y + dy, 1, 1, c);
        }
      }
    }
    // Uyuyan kedinin "z"leri.
    for (final z in _zs) {
      const c = Color(0xFFF4F0FF);
      _rect(canvas, z[0], z[1], 3, 1, c);
      _rect(canvas, z[0] + 1, z[1] + 1, 1, 1, c);
      _rect(canvas, z[0], z[1] + 2, 3, 1, c);
    }
    for (final s in _sparks) {
      _dot(s[0], s[1]);
    }
    _flush(canvas, const Color(0xFFFFF4D6));
  }
}

extension on Rect {
  /// Dünya dikdörtgeni → ekran.
  Rect scaled(double u, Offset pan) => Rect.fromLTRB(left * u + pan.dx,
      top * u + pan.dy, right * u + pan.dx, bottom * u + pan.dy);
}
