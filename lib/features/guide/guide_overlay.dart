import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../shop/gold_amount.dart';
import 'package:flutter/scheduler.dart';

import '../../core/services/social_bridge.dart';
import '../game/arcade/arcade_kit.dart';
import 'guide_lawyer_sprites.dart';
import 'guide_store.dart';
import 'guides.dart';

const _bodyStyle = TextStyle(
    fontFamily: _font,
    fontFamilyFallback: _fontFallback,
    fontSize: 15,
    color: _ink,
    height: 1.3);

const _cream = Color(0xFFFFF4DE);
const _ink = Color(0xFF402816);
const _mutedInk = Color(0xFF7A4A2E);
const _leaf = Color(0xFF386431);
const _dotIdle = Color(0xFFD6B98F);
const _font = 'PixelifySans';
const _fontFallback = ['Inter'];

/// Ari The Lawyer’ın tek seferlik rehber katmanı ayarları ve yardımcıları.
class GuideOverlay {
  GuideOverlay._();

  /// Testlerde sonsuz animasyonun `pumpAndSettle`ı kilitlememesi için
  /// `false` yapılabilir.
  @visibleForTesting
  static bool debugAnimate = true;

  /// Testlerde rehber katmanını zorla açmak/kapatmak için. `null` iken
  /// yalnız gerçek uygulamada (`WidgetsFlutterBinding`) açılır, ilgisiz
  /// widget testlerinin dokunuşlarını yutmaz.
  @visibleForTesting
  static bool? debugEnabled;

  /// Bildirim izni durumunu okuyan işlev (testlerde sahtesi verilebilir).
  @visibleForTesting
  static Future<Map<String, dynamic>> Function() pushStateLoader =
      () => socialCall('state');

  /// Doğrudan bildirim izni isteyen işlev (testlerde sahtesi verilebilir).
  @visibleForTesting
  static Future<Map<String, dynamic>> Function() pushSubscriber =
      () => socialCall('subscribe');

  static bool get _enabled =>
      debugEnabled ?? (WidgetsBinding.instance is WidgetsFlutterBinding);
}

/// [id] kimlikli rehberi cihazda henüz görülmediyse [context]'in kök overlay'i
/// üstünde (modal panoların da üstünde) gösterir. Görülmüşse ya da oturum
/// sınırı dolmuşsa hiçbir şey yapmaz.
Future<void> showGuide(BuildContext context, String id) async {
  if (!GuideOverlay._enabled) return;
  final spec = guideById(id);
  if (spec == null || spec.pages.isEmpty) return;

  var canSubscribe = false;

  await GuideStore.instance.enqueue(
    id,
    () async {
      if (!context.mounted) return false;
      final overlay = Overlay.maybeOf(context, rootOverlay: true);
      if (overlay == null) return false;
      final done = Completer<void>();
      late OverlayEntry entry;
      void close() {
        if (done.isCompleted) return;
        entry.remove();
        entry.dispose();
        done.complete();
      }

      entry = OverlayEntry(
        builder: (_) => _GuideOverlayHost(
          spec: spec,
          canSubscribe: canSubscribe,
          onDismiss: close,
        ),
      );
      overlay.insert(entry);
      await done.future;
      return true;
    },
    skipAndMarkSeenIf: spec.isNotificationGuide
        ? () async {
            try {
              final state = await GuideOverlay.pushStateLoader();
              final granted = state['subscribed'] == true ||
                  state['permission'] == 'granted';
              if (granted) return true;
              canSubscribe =
                  state['connected'] == true && state['supported'] == true;
              return false;
            } catch (_) {
              canSubscribe = false;
              return false;
            }
          }
        : null,
  );
}

/// Oyuncunun çağırdığı bilgi balonu oturum kotasından bağımsızdır.
Future<void> showGuideInfo(BuildContext context, GuideSpec spec) =>
    showGeneralDialog<void>(
      context: context,
      barrierColor: Colors.transparent,
      transitionDuration: Duration.zero,
      pageBuilder: (ctx, _, __) => _GuideOverlayHost(
          spec: spec,
          canSubscribe: false,
          onDismiss: () {
            if (ModalRoute.of(ctx)?.isCurrent == true) Navigator.pop(ctx);
          }),
    );

class _GuideOverlayHost extends StatefulWidget {
  const _GuideOverlayHost({
    required this.spec,
    required this.canSubscribe,
    required this.onDismiss,
  });

  final GuideSpec spec;
  final bool canSubscribe;
  final VoidCallback onDismiss;

  @override
  State<_GuideOverlayHost> createState() => _GuideOverlayHostState();
}

class _GuideOverlayHostState extends State<_GuideOverlayHost>
    with TickerProviderStateMixin {
  static const _waveSec = 0.6;
  static const _charsPerSec = 44.0;
  static const _fps = 6.0;

  late final AnimationController _enter;
  Ticker? _ticker;

  int _page = 0;
  double _totalElapsed = 0;
  double _pageElapsed = 0;
  bool _textComplete = false;
  bool _subBusy = false;
  bool _subDone = false;
  String? _subFeedback;

  GuidePage get _current => widget.spec.pages[_page];
  bool get _isLast => _page >= widget.spec.pages.length - 1;

  int get _visibleChars {
    final full = _current.text.length;
    if (!_animate || _textComplete) return full;
    return math.min(full, (_pageElapsed * _charsPerSec).floor());
  }

  List<String> get _spriteRows {
    if (!_animate) {
      return _current.point ? kGuideLawyerPoint : kGuideLawyerIdle;
    }
    if (!_current.point &&
        _totalElapsed < _waveSec &&
        kGuideLawyerWave.isNotEmpty) {
      final idx = (_totalElapsed * _fps).floor() % kGuideLawyerWave.length;
      return kGuideLawyerWave[idx];
    }
    final frames =
        _current.point ? kGuideLawyerPointTalkFrames : kGuideLawyerTalk;
    if (!_textComplete && frames.isNotEmpty) {
      final idx = (_pageElapsed * _fps).floor() % frames.length;
      return frames[idx];
    }
    if (_current.point) {
      return kGuideLawyerPoint;
    }
    // Konuşma bitince: sabit duruş + ara ara kısa göz kırpma.
    final cycle = _totalElapsed % 3.2;
    return cycle > 3.04 ? kGuideLawyerBlink : kGuideLawyerIdle;
  }

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
  }

  /// Hareket kısılıysa yazı bir kerede gelir, Ari sabit durur.
  bool _animate = GuideOverlay.debugAnimate;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate =
        GuideOverlay.debugAnimate && !MediaQuery.disableAnimationsOf(context);
    if (!_animate) {
      _ticker?.stop();
      _enter.value = 1;
      _textComplete = true;
    } else if (_ticker == null) {
      _enter.forward();
      _ticker = createTicker(_onTick)..start();
    }
  }

  Duration _lastTick = Duration.zero;
  (int, int, int)? _lastRenderKey;

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 0.0
        : (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (dt <= 0) return;

    _totalElapsed += dt;
    _pageElapsed += dt;
    if (!_textComplete && _visibleChars >= _current.text.length) {
      _textComplete = true;
    }
    // Yalnız görünen harf sayısı ya da sprite karesi değişince yeniden çiz.
    final frameTick = (_totalElapsed * _fps).floor();
    final blinkBit = (_totalElapsed % 3.2) > 3.04 ? 1 : 0;
    final key = (_visibleChars, frameTick, blinkBit);
    if (key != _lastRenderKey && mounted) {
      _lastRenderKey = key;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _ticker?.stop();
    _ticker?.dispose();
    _enter.dispose();
    super.dispose();
  }

  void _onTapAnywhere() {
    if (!_textComplete) {
      setState(() => _textComplete = true);
      return;
    }
    _advance();
  }

  void _advance() {
    if (_isLast) {
      widget.onDismiss();
      return;
    }
    setState(() {
      _page++;
      _pageElapsed = 0;
      _textComplete = !_animate;
    });
  }

  void _requestPush() {
    if (_subBusy || _subDone) return;
    // Safari kullanıcı etkileşimini korumak için await'ten önce doğrudan çağır.
    final future = GuideOverlay.pushSubscriber();
    setState(() {
      _subBusy = true;
      _subFeedback = null;
    });
    unawaited(future.then((res) {
      if (!mounted) return;
      final ok = res['subscribed'] == true || res['permission'] == 'granted';
      final err = res['error'] as String? ?? res['pushError'] as String?;
      setState(() {
        _subBusy = false;
        _subDone = ok;
        _subFeedback = ok
            ? 'Bildirimler açıldı! Hazır olunca haber vereceğim.'
            : (err ?? 'Şimdi açılamadı; Ayarlar\'dan tekrar deneyebilirsin.');
      });
    }).catchError((Object e) {
      if (!mounted) return;
      setState(() {
        _subBusy = false;
        _subFeedback = e.toString().replaceFirst('Exception: ', '');
      });
    }));
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final width = mq.size.width - mq.padding.horizontal;
    final available = math.max(60.0, mq.size.height - mq.padding.vertical - 24);
    final img = SpriteBank.instance.of(_spriteRows);
    final preferred = width >= 600
        ? 5.0
        : width < 340
            ? 3.0
            : 4.0;
    final k = math.min(
        preferred,
        math
            .min(available / img.height, width * .31 / img.width)
            .floorToDouble()
            .clamp(1.0, 5.0));
    final mascotW = img.width * k;
    final mascotH = img.height * k;
    final horizPad = width >= 600 ? 20.0 : 10.0;
    final slide = CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic);
    final shownLen = _visibleChars;
    final fullText = _current.text;
    final shownText = fullText.substring(0, shownLen);
    final restText = fullText.substring(shownLen);
    final pages = widget.spec.pages;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Arka ekranı hafif karartır ve dokunuşları yutar.
          Positioned.fill(
            child: FadeTransition(
              opacity: slide,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _onTapAnywhere,
                child: const ColoredBox(color: Color(0x661C110A)),
              ),
            ),
          ),
          // Alttan yumuşak kayan maskot + konuşma balonu.
          Positioned(
            left: mq.padding.left + horizPad,
            right: mq.padding.right + horizPad,
            bottom: mq.padding.bottom + 12,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.35),
                end: Offset.zero,
              ).animate(slide),
              child: FadeTransition(
                opacity: slide,
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      GestureDetector(
                        onTap: _onTapAnywhere,
                        child: Semantics(
                          label: 'Rehber Ari The Lawyer',
                          image: true,
                          child: RawImage(
                            image: img,
                            width: mascotW,
                            height: mascotH,
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.none,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Flexible(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                              maxWidth: 420, maxHeight: available),
                          child: GestureDetector(
                            onTap: _onTapAnywhere,
                            child: CustomPaint(
                              painter: const _SpeechBubblePainter(),
                              child: SingleChildScrollView(
                                key: ValueKey(_page),
                                // Solda üçgen kuyruk payı (10 px) + iç boşluk.
                                padding:
                                    const EdgeInsets.fromLTRB(22, 11, 13, 10),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Align(
                                        alignment: Alignment.centerLeft,
                                        child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 7, vertical: 2),
                                            decoration: BoxDecoration(
                                                color: _leaf,
                                                borderRadius:
                                                    BorderRadius.circular(6)),
                                            child: const Text('Ari The Lawyer',
                                                style: TextStyle(
                                                    fontFamily: _font,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.white)))),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            widget.spec.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontFamily: _font,
                                              fontFamilyFallback: _fontFallback,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: _mutedInk,
                                              height: 1.1,
                                            ),
                                          ),
                                        ),
                                        if (pages.length > 1) ...[
                                          const SizedBox(width: 8),
                                          _PageDots(
                                            count: pages.length,
                                            index: _page,
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    // Yazı bitince tutarlar altın simgesine döner.
                                    if (restText.isEmpty)
                                      GoldText(fullText, style: _bodyStyle)
                                    else
                                      Text.rich(TextSpan(
                                          style: _bodyStyle,
                                          children: [
                                            TextSpan(text: shownText),
                                            TextSpan(
                                              text: restText,
                                              style: const TextStyle(
                                                  color: Colors.transparent),
                                            ),
                                          ])),
                                    if (widget.spec.isNotificationGuide &&
                                        widget.canSubscribe &&
                                        _isLast) ...[
                                      const SizedBox(height: 8),
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: OutlinedButton.icon(
                                          onPressed: (_subBusy || _subDone)
                                              ? null
                                              : _requestPush,
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: _ink,
                                            side: const BorderSide(
                                                color: _ink, width: 1.5),
                                            backgroundColor:
                                                const Color(0xFFFFE4A8),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 6),
                                            minimumSize: const Size(0, 34),
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                          icon: Icon(
                                            _subDone
                                                ? Icons.notifications_active
                                                : Icons.notifications_outlined,
                                            size: 16,
                                          ),
                                          label: Text(
                                            _subDone
                                                ? 'Bildirimler açık'
                                                : _subBusy
                                                    ? 'İzin isteniyor…'
                                                    : 'Bildirimleri aç',
                                            style: const TextStyle(
                                              fontFamily: _font,
                                              fontFamilyFallback: _fontFallback,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (_subFeedback != null) ...[
                                        const SizedBox(height: 4),
                                        GoldText(
                                          _subFeedback!,
                                          style: const TextStyle(
                                            fontFamily: _font,
                                            fontFamilyFallback: _fontFallback,
                                            fontSize: 12.5,
                                            color: _mutedInk,
                                            height: 1.25,
                                          ),
                                        ),
                                      ],
                                    ],
                                    const SizedBox(height: 8),
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        if (pages.length > 1)
                                          TextButton(
                                            onPressed: widget.onDismiss,
                                            style: TextButton.styleFrom(
                                              foregroundColor: _mutedInk,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 4),
                                              minimumSize: const Size(0, 32),
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                            ),
                                            child: const Text(
                                              'Geç',
                                              style: TextStyle(
                                                fontFamily: _font,
                                                fontFamilyFallback:
                                                    _fontFallback,
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        if (pages.length == 1)
                                          const SizedBox.shrink(),
                                        FilledButton(
                                          onPressed: _advance,
                                          style: FilledButton.styleFrom(
                                            backgroundColor: _leaf,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 6),
                                            minimumSize: const Size(0, 34),
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                          child: Text(
                                            _isLast ? 'Anladım' : 'Devam',
                                            style: const TextStyle(
                                              fontFamily: _font,
                                              fontFamilyFallback: _fontFallback,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          Container(
            width: 7,
            height: 7,
            margin: EdgeInsets.only(left: i == 0 ? 0 : 4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i == index ? _ink : _dotIdle,
              border: Border.all(
                color: i == index ? _ink : _mutedInk,
                width: 1,
              ),
            ),
          ),
      ],
    );
  }
}

/// Maskota bakan küçük üçgen kuyruklu, 2 px kahve kenarlı krem konuşma balonu.
class _SpeechBubblePainter extends CustomPainter {
  const _SpeechBubblePainter();

  static const double _tailW = 10;
  static const double _tailHalfH = 7;
  static const double _r = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final left = _tailW;
    final right = size.width;
    const top = 0.0;
    final bottom = size.height;
    final r = math.min(_r, math.min((right - left) / 2, (bottom - top) / 2));

    // Kuyruk balonun sol kenarında, maskotun yüz hizasına doğru.
    final minTailY = top + r + _tailHalfH + 2;
    final maxTailY = bottom - r - _tailHalfH - 2;
    final tailY = maxTailY <= minTailY
        ? (top + bottom) / 2
        : (bottom - 68).clamp(minTailY, maxTailY);

    final path = Path()
      ..moveTo(left + r, top)
      ..lineTo(right - r, top)
      ..arcToPoint(Offset(right, top + r), radius: Radius.circular(r))
      ..lineTo(right, bottom - r)
      ..arcToPoint(Offset(right - r, bottom), radius: Radius.circular(r))
      ..lineTo(left + r, bottom)
      ..arcToPoint(Offset(left, bottom - r), radius: Radius.circular(r))
      ..lineTo(left, tailY + _tailHalfH)
      ..lineTo(0, tailY)
      ..lineTo(left, tailY - _tailHalfH)
      ..lineTo(left, top + r)
      ..arcToPoint(Offset(left + r, top), radius: Radius.circular(r))
      ..close();

    // Yumuşak sıcak gölge.
    canvas.save();
    canvas.translate(0, 3);
    canvas.drawPath(path, Paint()..color = const Color(0x38201208));
    canvas.restore();

    canvas.drawPath(path, Paint()..color = _cream);
    canvas.drawPath(
      path,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _SpeechBubblePainter oldDelegate) => false;
}
