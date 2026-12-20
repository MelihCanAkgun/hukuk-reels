import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../core/services/sfx_service.dart';
import '../../core/widgets/pixel_text.dart';
import 'gold_coin.dart';

/// Oyun sonu ödül anı: altınlar ekranın ortasından yukarıdaki sayaca uçar,
/// "+N altın" zıplar. Dokunuşları engellemez (IgnorePointer), kendi kendine
/// kaybolur. Saydamlık katmanı yok; yalnız küçük dönüşümler (iPhone'da ucuz).
class GoldToast {
  static OverlayEntry? _entry;

  static void show(BuildContext context, int amount,
      {bool capped = false, int? purchased}) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null || (amount <= 0 && !capped && purchased == null)) {
      return;
    }
    _entry?.remove();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: _GoldToastView(
          amount: amount,
          purchased: purchased,
          capped: capped,
          onDone: () {
            if (_entry != entry) return;
            _entry = null;
            entry.remove();
          },
        ),
      ),
    );
    _entry = entry;
    overlay.insert(entry);
  }
}

class _GoldToastView extends StatefulWidget {
  const _GoldToastView(
      {this.purchased,
      required this.amount,
      required this.capped,
      required this.onDone});
  final int amount;
  final int? purchased;
  final bool capped;
  final VoidCallback onDone;

  @override
  State<_GoldToastView> createState() => _GoldToastViewState();
}

class _GoldToastViewState extends State<_GoldToastView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.purchased == null ? 2600 : 1250))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    })
    ..forward();
  late final int _flyers =
      widget.amount <= 0 ? 0 : min(8, 2 + widget.amount ~/ 15);
  final _rng = Random(7);
  late final List<Offset> _from = [
    for (var i = 0; i < _flyers; i++)
      Offset(_rng.nextDouble() * 160 - 80, _rng.nextDouble() * 80 + 40)
  ];
  var _clinks = 0;

  @override
  void initState() {
    super.initState();
    _c.addListener(_clink);
  }

  /// Her altın sayaca varınca bir şıngırtı (en çok 5).
  void _clink() {
    final arrived = ((_c.value - .08) / .045).floor().clamp(0, _flyers);
    while (_clinks < arrived && _clinks < 5) {
      _clinks++;
      SfxService.instance.coin(_clinks);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + 56;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        // Giriş zıplaması, bekleme, yukarı kayıp çıkış.
        final enter = Curves.elasticOut.transform((t / .25).clamp(0.0, 1.0));
        final exit = Curves.easeIn.transform(((t - .82) / .18).clamp(0.0, 1.0));
        final dy = -40 * (1 - enter) - 80 * exit;
        final size = MediaQuery.sizeOf(context);
        final cx = size.width / 2;
        return Stack(children: [
          // Uçan altınlar: aşağıdan sayaca doğru kavisli yol.
          for (var i = 0; i < _flyers; i++)
            if (_flyT(t, i) case final ft? when ft < 1)
              Positioned(
                left: cx + _from[i].dx * (1 - ft) - 9,
                top: top +
                    6 +
                    (_from[i].dy + 120) * (1 - ft) -
                    sin(ft * pi) * 40,
                child: GoldCoin(px: 2, squash: .35 + .65 * cos(ft * 9).abs()),
              ),
          Positioned(
            left: 0,
            right: 0,
            top: top + dy,
            child: Center(
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
                decoration: BoxDecoration(
                  color: const Color(0xFF2B1A0E),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFFFC93C), width: 2),
                  boxShadow: const [
                    BoxShadow(color: Color(0x66000000), offset: Offset(0, 3)),
                  ],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (widget.purchased != null)
                    PixelText('ÇANTAYA EKLENDİ +${widget.purchased}', px: 2),
                  if (widget.amount > 0) ...[
                    Transform.scale(
                      scale: 1 + .25 * sin(min(1.0, t * 3) * pi),
                      child: const GoldCoin(px: 2.5),
                    ),
                    const SizedBox(width: 8),
                    PixelText('+${widget.amount} ALTIN', px: 2.5),
                  ],
                  if (widget.capped && widget.amount <= 0)
                    const PixelText('BUGÜNLÜK ALTIN SINIRI DOLDU',
                        px: 2, color: Color(0xFFFFE9B0)),
                ]),
              ),
            ),
          ),
          if (widget.capped && widget.amount > 0)
            Positioned(
              left: 0,
              right: 0,
              top: top + dy + 40,
              child: const Center(
                child: PixelText('BUGÜNLÜK SINIRA ULAŞTIN',
                    px: 1.5, color: Color(0xFFFFE9B0)),
              ),
            ),
        ]);
      },
    );
  }

  /// [i]. altının uçuş ilerlemesi (0..1); başlamadıysa null.
  double? _flyT(double t, int i) {
    final start = .06 + i * .045;
    if (t < start) return null;
    return ((t - start) / .2).clamp(0.0, 1.0);
  }
}
