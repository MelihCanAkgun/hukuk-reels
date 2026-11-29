import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'butterfly_poem.dart';

/// Belirli bir andaki görünürlük durumu.
class TypewriterState {
  const TypewriterState({
    required this.titleChars,
    required this.lineChars,
    required this.activeLine,
    required this.typing,
    required this.finished,
  });

  /// Başlığın görünen grapheme sayısı.
  final int titleChars;

  /// [Poem.lines] ile aynı uzunlukta; her satırın görünen grapheme sayısı.
  final List<int> lineChars;

  /// -1 = başlık yazılıyor/başlık sonrası bekleme; 0.. = satır indeksi.
  final int activeLine;

  /// Şu an karakter basılıyor mu (`false` = duraklamada).
  final bool typing;

  /// Şiirin tamamı yazıldı mı.
  final bool finished;
}

class _TypeEvent {
  const _TypeEvent({
    required this.timeUs,
    required this.segmentIndex,
    required this.charCount,
    required this.segmentDone,
  });

  final int timeUs;
  final int segmentIndex; // -1 = başlık, 0.. = satır indeksi
  final int charCount;
  final bool segmentDone;
}

/// Saf zamanlama. Tüm süreler [Duration].
class TypewriterSchedule {
  TypewriterSchedule(
    this.poem, {
    this.startDelay = const Duration(milliseconds: 600),
    this.charDelay = const Duration(milliseconds: 14),
    this.commaPause = const Duration(milliseconds: 45),
    this.periodPause = const Duration(milliseconds: 70),
    this.titlePause = const Duration(milliseconds: 700),
    this.linePause = const Duration(milliseconds: 90),
    this.stanzaPause = const Duration(milliseconds: 1000),
  }) {
    _buildTimeline();
  }

  final Poem poem;
  final Duration startDelay;
  final Duration charDelay;
  final Duration commaPause;
  final Duration periodPause;
  final Duration titlePause;
  final Duration linePause;
  final Duration stanzaPause;

  late final int _titleLength;
  late final List<int> _lineLengths;
  late final List<Duration> _lineStartTimes;
  late final List<_TypeEvent> _events;
  late final Duration _totalDuration;

  void _buildTimeline() {
    final events = <_TypeEvent>[];
    final lineLengths = <int>[];
    final lineStartTimes = <Duration>[];

    final nonEmptyStanzas = <List<String>>[
      for (final stanza in poem.stanzas)
        if (stanza.isNotEmpty) stanza,
    ];
    final hasLines = nonEmptyStanzas.isNotEmpty;

    var cursorUs = startDelay.inMicroseconds;

    // Başlık olayları.
    final titleGraphemes = poem.title.characters.toList(growable: false);
    _titleLength = titleGraphemes.length;
    for (var i = 0; i < titleGraphemes.length; i++) {
      final last = i == titleGraphemes.length - 1;
      events.add(_TypeEvent(
        timeUs: cursorUs,
        segmentIndex: -1,
        charCount: i + 1,
        segmentDone: last,
      ));
      cursorUs += charDelay.inMicroseconds + _punctuationUs(titleGraphemes[i]);
    }
    if (titleGraphemes.isNotEmpty && hasLines) {
      cursorUs += titlePause.inMicroseconds;
    }

    // Kıta ve satır olayları.
    var lineIndex = 0;
    for (var s = 0; s < nonEmptyStanzas.length; s++) {
      final stanza = nonEmptyStanzas[s];
      final isLastStanza = s == nonEmptyStanzas.length - 1;

      for (var l = 0; l < stanza.length; l++) {
        final isLastInStanza = l == stanza.length - 1;
        final isLastOverall = isLastStanza && isLastInStanza;
        final graphemes = stanza[l].characters.toList(growable: false);

        lineLengths.add(graphemes.length);
        lineStartTimes.add(Duration(microseconds: cursorUs));

        for (var i = 0; i < graphemes.length; i++) {
          final last = i == graphemes.length - 1;
          events.add(_TypeEvent(
            timeUs: cursorUs,
            segmentIndex: lineIndex,
            charCount: i + 1,
            segmentDone: last,
          ));
          cursorUs += charDelay.inMicroseconds + _punctuationUs(graphemes[i]);
        }

        if (!isLastOverall) {
          cursorUs += isLastInStanza
              ? stanzaPause.inMicroseconds
              : linePause.inMicroseconds;
        }
        lineIndex++;
      }
    }

    _lineLengths = List<int>.unmodifiable(lineLengths);
    _lineStartTimes = List<Duration>.unmodifiable(lineStartTimes);
    _events = List<_TypeEvent>.unmodifiable(events);
    _totalDuration = events.isEmpty
        ? startDelay
        : Duration(microseconds: events.last.timeUs);
  }

  int _punctuationUs(String grapheme) {
    if (grapheme == ',') return commaPause.inMicroseconds;
    if (grapheme == '.') return periodPause.inMicroseconds;
    return 0;
  }

  /// Tüm karakterlerin yazıldığı toplam süre.
  Duration get totalDuration => _totalDuration;

  /// [line] indeksli satırın ilk karakterinin basıldığı an.
  Duration lineStartsAt(int line) {
    RangeError.checkValidIndex(line, _lineStartTimes, 'line');
    return _lineStartTimes[line];
  }

  /// [elapsed] anındaki daktilo görünürlük durumunu O(log n) sürede hesaplar.
  TypewriterState stateAt(Duration elapsed) {
    final us = elapsed.inMicroseconds;
    final lineCount = _lineLengths.length;

    if (_events.isEmpty) {
      return TypewriterState(
        titleChars: 0,
        lineChars: List<int>.filled(lineCount, 0, growable: false),
        activeLine: -1,
        typing: false,
        finished: us >= _totalDuration.inMicroseconds,
      );
    }

    if (us < _events.first.timeUs) {
      return TypewriterState(
        titleChars: 0,
        lineChars: List<int>.filled(lineCount, 0, growable: false),
        activeLine: -1,
        typing: false,
        finished: false,
      );
    }

    if (us >= _events.last.timeUs) {
      return TypewriterState(
        titleChars: _titleLength,
        lineChars: List<int>.of(_lineLengths, growable: false),
        activeLine: lineCount == 0 ? -1 : lineCount - 1,
        typing: false,
        finished: true,
      );
    }

    // İkili arama: timeUs <= us olan en son olayı bul.
    var lo = 0;
    var hi = _events.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (_events[mid].timeUs <= us) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }

    final ev = _events[lo];
    if (ev.segmentIndex < 0) {
      return TypewriterState(
        titleChars: ev.charCount,
        lineChars: List<int>.filled(lineCount, 0, growable: false),
        activeLine: -1,
        typing: !ev.segmentDone,
        finished: false,
      );
    }

    final active = ev.segmentIndex;
    final lineChars = List<int>.generate(
      lineCount,
      (i) {
        if (i < active) return _lineLengths[i];
        if (i == active) return ev.charCount;
        return 0;
      },
      growable: false,
    );

    return TypewriterState(
      titleChars: _titleLength,
      lineChars: lineChars,
      activeLine: active,
      typing: !ev.segmentDone,
      finished: false,
    );
  }
}

/// Şiiri başlık + kıtalar halinde daktilo efektiyle aşağı doğru uzatarak
/// gösteren widget.
class TypewriterPoem extends StatefulWidget {
  const TypewriterPoem({
    super.key,
    required this.poem,
    this.schedule,
    this.titleStyle,
    this.lineStyle,
    this.padding = const EdgeInsets.fromLTRB(24, 36, 24, 64),
    this.autoStart = true,
    this.onFinished,
    this.maxWidth = 560,
    this.panelDecoration,
    this.panelPadding = const EdgeInsets.fromLTRB(22, 22, 22, 26),
  });

  final Poem poem;

  /// Null ise [TypewriterSchedule(poem)] kullanılır.
  final TypewriterSchedule? schedule;

  final TextStyle? titleStyle;
  final TextStyle? lineStyle;
  final EdgeInsetsGeometry padding;

  /// `false` ise [TypewriterPoemState.start] çağrılana dek bekler.
  final bool autoStart;

  /// Şiir tamamen bittiğinde bir kez çağrılır.
  final VoidCallback? onFinished;

  /// Şiir bloğunun en geniş hali (yatayda ortalanır).
  final double maxWidth;

  /// Verilirse şiir, kıtalarla birlikte aşağı doğru uzayan bu panelin içinde
  /// durur (arka planla karışmasın diye). Başlık başlayınca belirir.
  final BoxDecoration? panelDecoration;
  final EdgeInsetsGeometry panelPadding;

  @override
  TypewriterPoemState createState() => TypewriterPoemState();
}

/// Dışarıdan başlatmak için: `GlobalKey<TypewriterPoemState>` ile [start].
class TypewriterPoemState extends State<TypewriterPoem>
    with SingleTickerProviderStateMixin {
  static const Duration _blinkHalfPeriod = Duration(milliseconds: 500);
  static const Duration _endCursorDuration = Duration(seconds: 2);
  static const Duration _userScrollHold = Duration(seconds: 3);
  static const double _titleBottomGap = 30;
  static const double _stanzaGap = 26;

  // Piksel yazıya ince koyu kontur + yumuşak gölge: parlak yıldızların
  // üstünde de harfler seçilir.
  static const List<Shadow> _defaultShadows = [
    Shadow(color: Color(0xE6141A3A), offset: Offset(1.5, 0)),
    Shadow(color: Color(0xE6141A3A), offset: Offset(-1.5, 0)),
    Shadow(color: Color(0xE6141A3A), offset: Offset(0, 1.5)),
    Shadow(color: Color(0xE6141A3A), offset: Offset(0, -1.5)),
    Shadow(color: Color(0xAA0B0E24), blurRadius: 8, offset: Offset(0, 2)),
  ];

  static const TextStyle _defaultTitleStyle = TextStyle(
    fontFamily: 'PixelifySans',
    fontSize: 30,
    color: Color(0xFFFFF6FB),
    letterSpacing: 1.2,
    shadows: _defaultShadows,
  );

  static const TextStyle _defaultLineStyle = TextStyle(
    fontFamily: 'PixelifySans',
    fontSize: 18,
    height: 1.55,
    color: Color(0xFFF4F1FF),
    shadows: _defaultShadows,
  );

  // Boş gölge listesi web motorunda "ayarlanmamış" sayılıp üst stilin
  // konturunu miras alıyordu (gizli kısım koyu harflerle görünüyordu);
  // tek bir tamamen saydam gölge, miras alınan gölgeleri ezer.
  static const TextStyle _hiddenTextStyle = TextStyle(
    color: Color(0x00000000),
    shadows: <Shadow>[Shadow(color: Color(0x00000000))],
  );

  late final Ticker _ticker;
  final ScrollController _scrollController = ScrollController();

  late TypewriterSchedule _schedule;
  late TypewriterState _state;
  late List<int> _titleOffsets;
  late List<List<int>> _lineOffsets;
  late String _semanticsLabel;

  bool _started = false;
  Duration _elapsed = Duration.zero;
  Duration? _pauseStartedAt;
  Duration? _lastUserScrollUpAt;
  bool _hasCursor = false;
  bool _cursorVisible = false;
  bool _finishedNotified = false;
  double _lastMaxScrollExtent = 0;
  bool _scrollCheckPending = false;

  /// Daktilo animasyonu başladı mı.
  bool get started => _started;

  /// Animasyonu başlatır (zaten başladıysa işlem yapmaz).
  void start() {
    if (_started) return;
    _started = true;
    _ticker.start();
  }

  @override
  void initState() {
    super.initState();
    _initPoemData();
    _state = _schedule.stateAt(Duration.zero);
    _ticker = createTicker(_onTick);
    if (widget.autoStart) {
      start();
    }
  }

  @override
  void didUpdateWidget(covariant TypewriterPoem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.poem != oldWidget.poem ||
        widget.schedule != oldWidget.schedule) {
      _initPoemData();
      _state = _schedule.stateAt(_elapsed);
    }
    if (!_started && widget.autoStart && !oldWidget.autoStart) {
      start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _initPoemData() {
    _schedule = widget.schedule ?? TypewriterSchedule(widget.poem);
    _titleOffsets = _graphemeOffsets(widget.poem.title);
    _lineOffsets = [
      for (final line in widget.poem.lines) _graphemeOffsets(line),
    ];
    _semanticsLabel = _buildSemanticsLabel(widget.poem);
  }

  static List<int> _graphemeOffsets(String text) {
    final offsets = <int>[0];
    var pos = 0;
    for (final g in text.characters) {
      pos += g.length;
      offsets.add(pos);
    }
    return offsets;
  }

  static String _buildSemanticsLabel(Poem poem) {
    final buf = StringBuffer();
    if (poem.title.isNotEmpty) {
      buf.write(poem.title);
    }
    for (final stanza in poem.stanzas) {
      if (stanza.isEmpty) continue;
      if (buf.isNotEmpty) buf.write('\n\n');
      buf.write(stanza.join('\n'));
    }
    return buf.toString();
  }

  static bool _sameState(TypewriterState a, TypewriterState b) {
    if (a.titleChars != b.titleChars ||
        a.activeLine != b.activeLine ||
        a.typing != b.typing ||
        a.finished != b.finished ||
        a.lineChars.length != b.lineChars.length) {
      return false;
    }
    for (var i = 0; i < a.lineChars.length; i++) {
      if (a.lineChars[i] != b.lineChars[i]) return false;
    }
    return true;
  }

  static int _visibleLineCount(TypewriterState state) {
    var count = 0;
    for (final c in state.lineChars) {
      if (c > 0) count++;
    }
    return count;
  }

  void _onTick(Duration elapsed) {
    _elapsed = elapsed;
    final nextState = _schedule.stateAt(elapsed);
    final stateChanged = !_sameState(_state, nextState);

    final prevVisibleLines = _visibleLineCount(_state);
    final nextVisibleLines = _visibleLineCount(nextState);
    final grewContent = (_state.titleChars == 0 && nextState.titleChars > 0) ||
        nextVisibleLines > prevVisibleLines;

    // Duraklama başlangıcını takip et (imleç yanıp sönme fazı için).
    if (nextState.typing) {
      _pauseStartedAt = null;
    } else if (_pauseStartedAt == null || stateChanged) {
      _pauseStartedAt = nextState.finished ? _schedule.totalDuration : elapsed;
    }

    // İmleç görünürlüğü: yazarken sabit, duraklamada ~1 sn yanıp söner,
    // bitince 2 sn yanıp söner sonra kaybolur.
    final bool nextHasCursor;
    final bool nextCursorVisible;
    final anyTextVisible = nextState.titleChars > 0 || nextVisibleLines > 0;
    if (!anyTextVisible) {
      nextHasCursor = false;
      nextCursorVisible = false;
    } else if (nextState.finished) {
      final sinceEnd = elapsed - _schedule.totalDuration;
      if (sinceEnd >= _endCursorDuration) {
        nextHasCursor = false;
        nextCursorVisible = false;
      } else {
        nextHasCursor = true;
        final phase =
            sinceEnd.inMicroseconds ~/ _blinkHalfPeriod.inMicroseconds;
        nextCursorVisible = phase.isEven;
      }
    } else if (nextState.typing) {
      nextHasCursor = true;
      nextCursorVisible = true;
    } else {
      nextHasCursor = true;
      final sincePause = elapsed - (_pauseStartedAt ?? elapsed);
      final phase =
          sincePause.inMicroseconds ~/ _blinkHalfPeriod.inMicroseconds;
      nextCursorVisible = phase.isEven;
    }

    final cursorChanged =
        nextHasCursor != _hasCursor || nextCursorVisible != _cursorVisible;
    final shouldNotifyFinished = nextState.finished && !_finishedNotified;
    if (shouldNotifyFinished) {
      _finishedNotified = true;
    }

    if (stateChanged || cursorChanged) {
      setState(() {
        _state = nextState;
        _hasCursor = nextHasCursor;
        _cursorVisible = nextCursorVisible;
      });
      if (grewContent) {
        _scheduleAutoScroll();
      }
    }

    if (shouldNotifyFinished) {
      widget.onFinished?.call();
    }

    // Bitiş imleci de kaybolunca artık güncelleme gerekmez.
    if (nextState.finished && !nextHasCursor && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _scheduleAutoScroll() {
    if (_scrollCheckPending) return;
    _scrollCheckPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollCheckPending = false;
      if (!mounted || !_scrollController.hasClients) return;
      final maxExtent = _scrollController.position.maxScrollExtent;
      if (maxExtent <= _lastMaxScrollExtent) return;
      _lastMaxScrollExtent = maxExtent;
      final heldByUser = _lastUserScrollUpAt != null &&
          (_elapsed - _lastUserScrollUpAt!) < _userScrollHold;
      if (heldByUser) return;
      _scrollController.animateTo(
        maxExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    });
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is UserScrollNotification &&
        notification.direction == ScrollDirection.forward) {
      _lastUserScrollUpAt = _elapsed;
    } else if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null &&
        (notification.scrollDelta ?? 0) < 0) {
      _lastUserScrollUpAt = _elapsed;
    }
    return false;
  }

  Widget _buildTypedLine({
    required String text,
    required List<int> offsets,
    required int visibleChars,
    required TextStyle style,
    required TextAlign textAlign,
    required bool showCursorSlot,
    required bool cursorVisible,
  }) {
    final maxChars = offsets.length - 1;
    final clamped = visibleChars.clamp(0, maxChars);
    final cut = offsets[clamped];
    final visiblePart = text.substring(0, cut);
    final hiddenPart = text.substring(cut);

    if (!showCursorSlot && hiddenPart.isEmpty) {
      return Text.rich(
        TextSpan(text: visiblePart, style: style),
        textAlign: textAlign,
      );
    }

    final spans = <InlineSpan>[
      if (visiblePart.isNotEmpty) TextSpan(text: visiblePart),
    ];

    if (showCursorSlot) {
      final fontSize = style.fontSize ?? 18.0;
      final cursorW = fontSize * 0.45;
      final cursorH = fontSize;
      final cursorColor = style.color ?? const Color(0xFFF4F1FF);

      // Genişliği 0 tutulan sarıcı, imlecin satır kırılımını kaydırmasını önler.
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: SizedBox(
            width: 0,
            height: cursorH,
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: cursorW,
              maxWidth: cursorW,
              minHeight: cursorH,
              maxHeight: cursorH,
              child: Container(
                width: cursorW,
                height: cursorH,
                color: cursorVisible ? cursorColor : const Color(0x00000000),
              ),
            ),
          ),
        ),
      );
    }

    if (hiddenPart.isNotEmpty) {
      spans.add(
        TextSpan(
          text: hiddenPart,
          style: _hiddenTextStyle,
        ),
      );
    }

    return Text.rich(
      TextSpan(style: style, children: spans),
      textAlign: textAlign,
    );
  }

  /// [panelDecoration] verilmişse içeriği panelle sarar; panel ilk harfle
  /// yumuşakça belirir.
  Widget _panel(Widget child, {required bool visible}) {
    final decoration = widget.panelDecoration;
    if (decoration == null) return child;
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
      child: DecoratedBox(
        decoration: decoration,
        child: Padding(padding: widget.panelPadding, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleStyle = widget.titleStyle ?? _defaultTitleStyle;
    final lineStyle = widget.lineStyle ?? _defaultLineStyle;

    final children = <Widget>[];
    final hasTitle = _state.titleChars > 0;
    if (hasTitle) {
      children.add(
        _buildTypedLine(
          text: widget.poem.title,
          offsets: _titleOffsets,
          visibleChars: _state.titleChars,
          style: titleStyle,
          textAlign: TextAlign.center,
          showCursorSlot: _hasCursor && _state.activeLine == -1,
          cursorVisible: _cursorVisible,
        ),
      );
    }

    var lineIndex = 0;
    var shownStanzas = 0;
    for (final stanza in widget.poem.stanzas) {
      final stanzaWidgets = <Widget>[];
      for (final line in stanza) {
        final chars = lineIndex < _state.lineChars.length
            ? _state.lineChars[lineIndex]
            : 0;
        if (chars > 0) {
          stanzaWidgets.add(
            _buildTypedLine(
              text: line,
              offsets: _lineOffsets[lineIndex],
              visibleChars: chars,
              style: lineStyle,
              textAlign: TextAlign.left,
              showCursorSlot: _hasCursor && _state.activeLine == lineIndex,
              cursorVisible: _cursorVisible,
            ),
          );
        }
        lineIndex++;
      }

      if (stanzaWidgets.isNotEmpty) {
        if (shownStanzas == 0) {
          if (hasTitle) {
            children.add(const SizedBox(height: _titleBottomGap));
          }
        } else {
          children.add(const SizedBox(height: _stanzaGap));
        }
        children.add(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: stanzaWidgets,
          ),
        );
        shownStanzas++;
      }
    }

    return Semantics(
      label: _semanticsLabel,
      child: ExcludeSemantics(
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScrollNotification,
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: widget.padding,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: widget.maxWidth),
                child: SizedBox(
                  width: double.infinity,
                  child: _panel(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    ),
                    visible: children.isNotEmpty,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
