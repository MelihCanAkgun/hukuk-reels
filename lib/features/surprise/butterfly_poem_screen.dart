import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/services/audio_service.dart';
import '../reels/widgets/music_button.dart';
import 'butterfly_config.dart';
import 'butterfly_poem.dart';
import 'butterfly_sprite.dart';
import 'typewriter_poem.dart';
import 'valley_background.dart';

/// Kelebek sürprizinin şiir sayfası: piksel-art vadi arka planı üzerinde
/// şiir daktilo efektiyle belirir, köşede bir kelebek kanat çırpar.
///
/// Şarkıyı sayfayı açan akış başlatır. Zaman aşımıyla açılışta dokunuş
/// olmadığından tarayıcı otomatik çalmayı engellemiş olabilir; bu durumda
/// ([musicFallback] true iken) "ekrana dokun" yedeği gösterilir.
class ButterflyPoemScreen extends StatefulWidget {
  const ButterflyPoemScreen({super.key, this.musicFallback = true});

  /// true → açılıştan ~1 sn sonra müzik çalmıyorsa "dokun, şarkı başlasın"
  /// yedeği gösterilir.
  final bool musicFallback;

  @override
  State<ButterflyPoemScreen> createState() => _ButterflyPoemScreenState();
}

class _ButterflyPoemScreenState extends State<ButterflyPoemScreen> {
  static const _bg = Color(0xFF141A3A);
  static const _chipDelay = Duration(seconds: 1);
  static const _heartDelay = Duration(milliseconds: 800);

  Timer? _chipTimer;
  Timer? _heartTimer;
  StreamSubscription<bool>? _playingSub;
  bool _showChip = false;
  bool _showHeart = false;

  @override
  void initState() {
    super.initState();
    if (widget.musicFallback) {
      // Müzik başlarsa (ör. MusicButton'dan) yedek çipi kendiliğinden kalkar.
      try {
        _playingSub = AudioService.instance.playingStream.listen(
          (playing) {
            if (playing) _hideChip();
          },
          onError: (Object _) {},
        );
      } catch (_) {}
      _chipTimer = Timer(_chipDelay, () {
        if (!mounted) return;
        if (_safeIsPlaying()) return;
        setState(() => _showChip = true);
      });
    }
  }

  bool _safeIsPlaying() {
    try {
      return AudioService.instance.isPlaying;
    } catch (_) {
      return false;
    }
  }

  void _hideChip() {
    _chipTimer?.cancel();
    if (mounted && _showChip) setState(() => _showChip = false);
  }

  Offset? _downAt;

  /// Çip görünürken ilk dokunuş (parmak kalkınca): şarkıyı dokunuşun içinde,
  /// senkron başlatır. GestureDetector yerine ham Listener kullanılır; böylece
  /// jest arenasına girmez ve kapat düğmesi / kaydırma etkilenmez. Tarayıcılar
  /// sesi parmak kalkışını (click/touchend) kullanıcı etkinliği sayar.
  void _onFallbackDown(PointerDownEvent e) => _downAt = e.position;

  void _onFallbackUp(PointerUpEvent e) {
    final down = _downAt;
    _downAt = null;
    if (!_showChip || down == null) return;
    // Kaydırma değil, gerçek bir dokunuş olmalı.
    if ((e.position - down).distance > kTouchSlop) return;
    // Üst satır (kapat / müzik düğmesi) kendi işini yapsın.
    if (e.position.dy < MediaQuery.paddingOf(context).top + 60) return;
    try {
      unawaited(
        AudioService.instance
            .playSpecial(kButterflySong)
            .catchError((Object _) {}),
      );
    } catch (_) {}
    _hideChip();
  }

  void _onPoemFinished() {
    _heartTimer?.cancel();
    _heartTimer = Timer(_heartDelay, () {
      if (mounted) setState(() => _showHeart = true);
    });
  }

  @override
  void dispose() {
    _chipTimer?.cancel();
    _heartTimer?.cancel();
    _playingSub?.cancel();
    AudioService.instance.endSpecial();
    super.dispose();
  }

  /// Şiir paneli: arka planı yumuşakça kapatan yarı saydam gece mavisi,
  /// ince buz mavisi kenar ve hafif mavi ışıltı (piksel temasına uygun,
  /// köşeleri az yuvarlak).
  static const BoxDecoration _panelDecoration = BoxDecoration(
    color: Color(0xB3121633),
    borderRadius: BorderRadius.all(Radius.circular(10)),
    border:
        Border.fromBorderSide(BorderSide(color: Color(0x55A7D8F5), width: 1.5)),
    boxShadow: [
      BoxShadow(color: Color(0x40A7D8F5), blurRadius: 24),
      BoxShadow(color: Color(0x66080A1E), blurRadius: 12, offset: Offset(0, 4)),
    ],
  );

  // Piksel yazıya ince koyu kontur: panel üstünde de net okunur.
  static const List<Shadow> _outline = [
    Shadow(color: Color(0xE60B0E24), offset: Offset(1.5, 0)),
    Shadow(color: Color(0xE60B0E24), offset: Offset(-1.5, 0)),
    Shadow(color: Color(0xE60B0E24), offset: Offset(0, 1.5)),
    Shadow(color: Color(0xE60B0E24), offset: Offset(0, -1.5)),
  ];

  static TextStyle _titleStyle(double lineSize) => TextStyle(
        fontFamily: 'PixelifySans',
        fontSize: (lineSize * 1.45).clamp(28.0, 40.0),
        color: const Color(0xFFFFF6FB),
        letterSpacing: 2,
        shadows: const [
          ..._outline,
          Shadow(color: Color(0x99A7D8F5), blurRadius: 14),
        ],
      );

  static TextStyle _lineStyle(double lineSize) => TextStyle(
        fontFamily: 'PixelifySans',
        fontSize: lineSize,
        height: 1.5,
        color: const Color(0xFFF7F4FF),
        shadows: _outline,
      );

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 420;
    // Telefonda ~20 px, geniş ekranda 27 px'e kadar büyür.
    final lineSize = (width / 19).clamp(19.0, 27.0);
    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          const Positioned.fill(child: ValleyBackground()),
          // Okunabilirlik perdesi: şiirin olduğu orta bölge hafif koyulaşır.
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x00141A3A),
                      Color(0x8C141A3A),
                      Color(0x8C141A3A),
                      Color(0x00141A3A),
                    ],
                    stops: [0, 0.18, 0.7, 1],
                  ),
                ),
              ),
            ),
          ),
          // Şiir: üst satırın altından başlar, alt kenarda yumuşakça kaybolur.
          Positioned.fill(
            top: pad.top + 56,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) {
                final h = max(bounds.height, 1.0);
                return LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: const [
                    Color(0xFFFFFFFF),
                    Color(0xFFFFFFFF),
                    Color(0x00FFFFFF),
                  ],
                  stops: [0, max(0.0, 1 - 40 / h), 1],
                ).createShader(bounds);
              },
              child: TypewriterPoem(
                poem: kButterflyPoem,
                padding: EdgeInsets.fromLTRB(
                    narrow ? 14 : 24, 8, narrow ? 14 : 24, pad.bottom + 96),
                maxWidth: 720,
                titleStyle: _titleStyle(lineSize),
                lineStyle: _lineStyle(lineSize),
                panelDecoration: _panelDecoration,
                panelPadding: EdgeInsets.fromLTRB(
                    narrow ? 18 : 30, 24, narrow ? 18 : 30, 28),
                onFinished: _onPoemFinished,
              ),
            ),
          ),
          // Çiçeğe konmuş konuk kelebek.
          Positioned(
            right: 22,
            bottom: pad.bottom + 26,
            child: const IgnorePointer(child: _PerchedButterfly()),
          ),
          // Şiir bitince alt-ortada beliren küçük kalp.
          Positioned(
            left: 0,
            right: 0,
            bottom: pad.bottom + 18,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _showHeart && !_showChip ? 1 : 0,
                duration: const Duration(milliseconds: 1200),
                child: const Text(
                  '🦋 ♥',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'PixelifySans',
                    fontSize: 14,
                    color: Color(0xCCF4F1FF),
                  ),
                ),
              ),
            ),
          ),
          // Üst satır: kapat + müzik.
          Positioned(
            top: pad.top + 4,
            left: 6,
            right: 10,
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Kapat',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon:
                      const Icon(Icons.close_rounded, color: Color(0xFFF8EBF2)),
                ),
                const Spacer(),
                const MusicButton(),
              ],
            ),
          ),
          // Müzik yedeği: çip + her yerde ilk dokunuş. Listener translucent
          // olduğundan altındaki düğmeler çalışmaya devam eder.
          if (_showChip) ...[
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: _onFallbackDown,
                onPointerUp: _onFallbackUp,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: pad.bottom + 18,
              child: const IgnorePointer(
                child: Center(child: _MusicChip()),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Şarkı için ekrana dokun" hapı; yumuşakça yanıp söner.
class _MusicChip extends StatefulWidget {
  const _MusicChip();

  @override
  State<_MusicChip> createState() => _MusicChipState();
}

class _MusicChipState extends State<_MusicChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800), // gidiş-dönüş = 1.6 sn
  );
  late final Animation<double> _opacity =
      Tween<double>(begin: 0.6, end: 1).animate(
    CurvedAnimation(parent: _c, curve: Curves.easeInOut),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Hareket azaltma açıksa yanıp sönme yok; sabit opaklık.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = 1;
    } else {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xCC1B1838),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0x66A7D8F5)),
        ),
        child: const Text(
          '🎵 Şarkı için ekrana dokun',
          style: TextStyle(
            fontFamily: 'PixelifySans',
            fontSize: 15,
            color: Color(0xFFF4F1FF),
          ),
        ),
      ),
    );
  }
}

/// Sağ alttaki konuk kelebek: yavaş kanat çırpar, 2 px süzülür, 0.6 sn'de
/// belirir. Kendi Ticker'ı yalnızca bu küçük ağacı yeniden kurar.
class _PerchedButterfly extends StatefulWidget {
  const _PerchedButterfly();

  @override
  State<_PerchedButterfly> createState() => _PerchedButterflyState();
}

class _PerchedButterflyState extends State<_PerchedButterfly>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _t = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker(
    (elapsed) => _t.value = elapsed.inMicroseconds / 1e6,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Hareket azaltma açıksa kelebek sabit durur.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _t.value = 1;
    } else {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: _t,
      builder: (context, t, _) {
        final fade = (t / 0.6).clamp(0.0, 1.0);
        return Opacity(
          opacity: fade,
          child: Transform.translate(
            offset: Offset(0, 2 * sin(t * 1.8)),
            child: ButterflySprite(
              frame: butterflyFrameAt(t, speed: 0.45),
              pixelSize: 3,
            ),
          ),
        );
      },
    );
  }
}
