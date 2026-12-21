// Seviye atlama kutlaması: Ari, yeni seviye ve adı, ödül ve AÇILANLAR.
// Açılanlar kurallardan hesaplanır ([levelUnlocks]); yeni ekin, yapı ya da
// arazi eklenince kendiliğinden görünür.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../shop/gold_amount.dart';
import '../../core/services/sfx_service.dart';
import '../../core/widgets/pressable.dart';
import '../farm/farm_icon.dart';
import '../farm/farm_rules.dart';
import '../farm/farm_texts.dart';
import '../game/arcade/arcade_kit.dart' show SpriteBank;
import '../guide/guide_lawyer_sprites.dart';
import '../shop/gold_coin.dart';
import '../shop/gold_toast.dart';
import '../shop/kind_sprite.dart';
import 'garden_lands.dart';
import 'garden_level_chip.dart' show PixelHeartBadge;
import 'garden_progress.dart';
import 'garden_progress_api.dart';

const _paper = Color(0xFFFFF4DE);
const _card = Color(0xFFFFFBEF);
const _ink = Color(0xFF402816);
const _border = Color(0xFF7A4A2E);
const _wood = Color(0xFFB07A4C);
const _line = Color(0xFFDCB987);
const _muted = Color(0xFF7A5234);
const _leaf = Color(0xFF386431);

/// Bir seferde en çok bu kadar açılan gösterilir, gerisi "ve N daha".
const int kLevelUpMaxItems = 6;

enum UnlockIcon { kind, good, ui }

/// Seviyeyle açılan bir şey: ad ve ne olduğu ("Ahır", "Yeni yapı").
@immutable
class LevelUnlock {
  const LevelUnlock(this.icon, this.id, this.title, this.note);
  final UnlockIcon icon;
  final String id, title, note;
}

/// [level]. seviyede açılanlar, önemliden küçüğe.
List<LevelUnlock> levelUnlocks(int level) {
  int kindAt(String kind) => kFarmKindUnlock[kind] ?? 1;
  return [
    if (level == kBalloonLevel)
      const LevelUnlock(
          UnlockIcon.ui, 'balloon', 'Balon', 'Büyük teslimatlar başlıyor'),
    for (final e in kFarmKindUnlock.entries)
      if (e.value == level && level > 1)
        LevelUnlock(UnlockIcon.kind, e.key, kindLabel(e.key), 'Yeni yapı'),
    for (final l in kGardenLands)
      if (l.minLevel == level)
        LevelUnlock(UnlockIcon.ui, 'land', l.label, 'Satılık arazi'),
    for (final r in kFarmRecipes)
      if (level > 1 &&
          math.max(r.unlockLevel, kindAt(r.building)) == level &&
          // Kümes açılınca yumurtayı ayrıca saymaya gerek yok.
          (r.isCrop || r.isMachine || kindAt(r.building) != level))
        LevelUnlock(UnlockIcon.good, r.id, kFarmGoodById[r.id]!.label,
            r.isCrop ? 'Yeni ekin' : '${kindLabel(r.building)} tarifi'),
    if (orderSlots(level) > orderSlots(level - 1))
      LevelUnlock(UnlockIcon.ui, 'orders', '${orderSlots(level)} sipariş',
          'Panoda aynı anda'),
    if (visitorSlots(level) > visitorSlots(level - 1))
      LevelUnlock(UnlockIcon.ui, 'heart', '${visitorSlots(level)} ziyaretçi',
          'Bahçede aynı anda'),
    for (final kind in kFarmBuildings)
      if (kindAt(kind) < level &&
          farmKindLimit(kind, level) > farmKindLimit(kind, level - 1))
        LevelUnlock(UnlockIcon.kind, kind, kindLabel(kind),
            'En çok ${farmKindLimit(kind, level)} tane'),
    if (level > 1 && level <= 30)
      LevelUnlock(UnlockIcon.ui, 'clock', 'Bereket',
          'Üretim %${((level - 1) * kBlessPerLevel * 100).round()} hızlı'),
  ];
}

TextStyle _type(double size, {Color color = _ink, bool bold = false}) =>
    TextStyle(
        fontFamily: 'PixelifySans',
        fontFamilyFallback: const ['Inter'],
        fontSize: size,
        height: 1.15,
        color: color,
        decoration: TextDecoration.none,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500);

/// Tam ekran kutlama: yeni seviye, adı, ödül altını ve AÇILANLAR (ekin,
/// tarif, yapı, arazi, ziyaretçi/sipariş yuvası, balon). Kapanınca biter.
/// Ödül düğmeyle buradan alınır; alınmazsa üstteki kalpte bekler.
Future<void> showLevelUp(BuildContext context, int level) {
  SfxService.instance.garden('bulbs_twinkle');
  final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Kapat',
    barrierColor: const Color(0xA61C110A),
    transitionDuration: Duration(milliseconds: still ? 0 : 260),
    transitionBuilder: (_, a, __, child) => ScaleTransition(
        scale: Tween(begin: .85, end: 1.0)
            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
        child: child),
    pageBuilder: (_, __, ___) => LevelUpCard(level: level),
  );
}

class LevelUpCard extends StatefulWidget {
  const LevelUpCard({super.key, required this.level});
  final int level;

  @override
  State<LevelUpCard> createState() => _LevelUpCardState();
}

class _LevelUpCardState extends State<LevelUpCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confetti = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3200));
  late final _painter = _ConfettiPainter(_confetti);
  final _progress = GardenProgressStore.instance;
  bool _started = false, _claiming = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!MediaQuery.disableAnimationsOf(context)) _confetti.forward();
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  void _close() {
    if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
  }

  Future<void> _claim() async {
    if (_claiming) return;
    setState(() => _claiming = true);
    final r = await _progress.claim(widget.level);
    if (!mounted) return;
    if (r.error == null) {
      if (r.granted > 0) GoldToast.show(context, r.granted);
      _close();
      return;
    }
    setState(() {
      _claiming = false;
      _error = 'Ödül şimdi alınamadı, üstteki kalpte seni bekliyor.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height && size.height < 480;
    final level = widget.level;
    final unlocks = levelUnlocks(level);
    final shown = unlocks.take(kLevelUpMaxItems).toList();
    final more = unlocks.length - shown.length;

    final hero = Column(mainAxisSize: MainAxisSize.min, children: [
      Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AnimatedBuilder(
              animation: _confetti,
              // Ari kutlama boyunca birkaç kez zıplar.
              builder: (_, child) => Transform.translate(
                  offset: Offset(
                      0,
                      -8 *
                          math.sin(_confetti.value * math.pi * 5).abs() *
                          (1 - _confetti.value)),
                  child: child),
              child: ExcludeSemantics(
                child: RawImage(
                    image: SpriteBank.instance.of(kGuideLawyerHappy),
                    width: 84,
                    height: 96,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.none),
              ),
            ),
            const SizedBox(width: 6),
            Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: PixelHeartBadge(level: level, size: 63)),
          ]),
      const SizedBox(height: 6),
      Text('$level. seviye!',
          textAlign: TextAlign.center, style: _type(25, bold: true)),
      Text(gardenTitleOf(level),
          textAlign: TextAlign.center,
          style: _type(17, bold: true, color: const Color(0xFFC03468))),
    ]);

    final list = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (shown.isNotEmpty) ...[
            Text('Açılanlar',
                textAlign: TextAlign.center,
                style: _type(15, bold: true, color: _muted)),
            const SizedBox(height: 5),
            LayoutBuilder(builder: (context, c) {
              // Dar ekranda ya da büyük yazıda sözcükler bölünmesin.
              final cols =
                  c.maxWidth / MediaQuery.textScalerOf(context).scale(1) < 270
                      ? 1
                      : 2;
              return Column(children: [
                for (var i = 0; i < shown.length; i += cols)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: IntrinsicHeight(
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _UnlockTile(shown[i])),
                            if (cols == 2 && i + 1 < shown.length) ...[
                              const SizedBox(width: 6),
                              Expanded(child: _UnlockTile(shown[i + 1])),
                            ],
                          ]),
                    ),
                  ),
              ]);
            }),
            if (more > 0)
              Text('ve $more daha',
                  textAlign: TextAlign.center,
                  style: _type(13.5, color: _muted)),
          ],
        ]);

    final action = ValueListenableBuilder(
      valueListenable: _progress.progress,
      builder: (_, p, __) {
        final reward = gardenRewardOf(level);
        final claimed = p.claimed.contains(level);
        final canClaim = reward > 0 && !claimed && _error == null;
        return Column(mainAxisSize: MainAxisSize.min, children: [
          if (_error case final e?)
            Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(e,
                    textAlign: TextAlign.center,
                    style: _type(13.5, color: const Color(0xFF963A19))))
          else if (claimed && reward > 0)
            Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: GoldText('$reward altın ödül alındı',
                    style: _type(13.5, color: _leaf))),
          Pressable(
            onTap: _claiming ? null : (canClaim ? _claim : _close),
            semanticLabel: canClaim ? '$reward altın ödülü al' : 'Devam',
            child: Container(
              constraints: const BoxConstraints(minHeight: 42, minWidth: 170),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                  color: _claiming ? const Color(0xFF8A9A78) : _leaf,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: _ink, width: 2)),
              child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (canClaim) ...[
                      Text(_claiming ? 'Alınıyor…' : 'Ödülü al',
                          style: _type(17, bold: true, color: Colors.white)),
                      const SizedBox(width: 7),
                      const GoldCoin(px: 2),
                      const SizedBox(width: 4),
                      Text('$reward',
                          style: _type(17, bold: true, color: Colors.white)),
                    ] else
                      Text('Devam',
                          style: _type(17, bold: true, color: Colors.white)),
                  ]),
            ),
          ),
        ]);
      },
    );

    return Stack(children: [
      SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 620 : 350),
              child: Material(
                color: _paper,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: _border, width: 3)),
                // Düğme hep görünür; yalnız içerik kayar.
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: wide
                      ? Row(children: [
                          Expanded(
                              flex: 4,
                              child: SingleChildScrollView(
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      hero,
                                      const SizedBox(height: 10),
                                      action
                                    ]),
                              )),
                          const SizedBox(width: 14),
                          Expanded(
                              flex: 6,
                              child: SingleChildScrollView(child: list)),
                        ])
                      : Column(mainAxisSize: MainAxisSize.min, children: [
                          Flexible(
                            child: SingleChildScrollView(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    hero,
                                    const SizedBox(height: 12),
                                    list,
                                  ]),
                            ),
                          ),
                          const SizedBox(height: 10),
                          action,
                        ]),
                ),
              ),
            ),
          ),
        ),
      ),
      Positioned.fill(
          child: IgnorePointer(
              child: RepaintBoundary(child: CustomPaint(painter: _painter)))),
    ]);
  }
}

class _UnlockTile extends StatelessWidget {
  const _UnlockTile(this.unlock);
  final LevelUnlock unlock;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(6, 5, 5, 5),
        decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _line, width: 2)),
        child: Row(children: [
          SizedBox.square(
            dimension: 36,
            child: Center(
              child: switch (unlock.icon) {
                UnlockIcon.kind => KindSprite(unlock.id, fill: true),
                UnlockIcon.good => FarmIcon(unlock.id, size: 36),
                UnlockIcon.ui when unlock.id == 'land' =>
                  const KindSprite('signpost', fill: true),
                UnlockIcon.ui => FarmUiIcon(unlock.id, size: 32),
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(unlock.title, style: _type(13.5, bold: true)),
                  Text(unlock.note, style: _type(11.5, color: _muted)),
                ]),
          ),
        ]),
      );
}

/// Bir kez yağan piksel yapraklar. Parçacıklar baştan üretilir; karede yalnız
/// dikdörtgen çizilir.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.anim) : super(repaint: anim);
  final Animation<double> anim;

  static const _colors = [
    Color(0xFFE0457B),
    Color(0xFFFFC23D),
    Color(0xFF6FA64B),
    Color(0xFFFF9BBD),
    _wood,
  ];
  static final _paints = [
    for (final c in _colors)
      Paint()
        ..color = c
        ..isAntiAlias = false
  ];
  // x (0..1), gecikme, hız, salınım fazı, boy.
  static final List<List<double>> _bits = () {
    final r = math.Random(11);
    return [
      for (var i = 0; i < 44; i++)
        [
          r.nextDouble(),
          r.nextDouble() * .35,
          .9 + r.nextDouble() * .7,
          r.nextDouble() * 6.28,
          r.nextBool() ? 6.0 : 4.0,
        ]
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    if (t <= 0 || t >= 1) return;
    for (var i = 0; i < _bits.length; i++) {
      final b = _bits[i];
      final p = (t - b[1]) / (1 - b[1]) * b[2];
      if (p <= 0 || p >= 1.05) continue;
      final x = b[0] * size.width + math.sin(b[3] + p * 9) * 14;
      final y = p * (size.height + 20) - 10;
      final flat = math.sin(b[3] + p * 22) > 0;
      canvas.drawRect(Rect.fromLTWH(x, y, b[4], flat ? b[4] : b[4] / 2),
          _paints[i % _paints.length]);
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
