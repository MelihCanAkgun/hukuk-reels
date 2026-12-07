import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import '../../core/services/avatar_bridge.dart';
import '../profile/avatar_editor_screen.dart';
import '../../core/widgets/fit_text.dart';
import '../../core/widgets/pixel_logo.dart';
import '../countdown/countdown_text.dart';
import 'home_store.dart';
import '../../core/widgets/pressable.dart';

const _pixelFont = 'PixelifySans';

/// Mantar pano: iki oyuncunun 24 saatlik notları iğneli kağıtlar hâlinde.
/// Oyuncu 1 (mqcan) erkeksi mavi temalı, Oyuncu 2 (ari) pembe kız temalı not.
class CorkBoard extends StatefulWidget {
  const CorkBoard({super.key});

  @override
  State<CorkBoard> createState() => _CorkBoardState();
}

class _CorkBoardState extends State<CorkBoard> {
  final _store = HomeStore.instance;
  bool _busy = false;

  List<Note> get _notes {
    final now = DateTime.now();
    return [
      for (final n in _store.notes)
        if (n.expires.isAfter(now)) n
    ]..sort((a, b) => a.player.compareTo(b.player));
  }

  bool get _hasMine => _notes.any((n) => n.player == _store.me);

  void _toast(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text, style: const TextStyle(color: AppTheme.textPrimary)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppTheme.surfaceHigh,
    ));

  Future<void> _run(Future<Map<String, dynamic>> call, String done) async {
    setState(() => _busy = true);
    final r = await call;
    if (!mounted) return;
    setState(() => _busy = false);
    _toast((r['error'] as String?) ?? done);
  }

  /// "Not bırak": web uygulamasında önce yazılı not / fotoğraf seçimi.
  /// Fotoğraf seçici seçeneğe dokunulurken açılır (Safari dokunuş izni ister).
  Future<void> _leave() async {
    if (!avatarPickerSupported) return _write();
    final choice = await showModalBottomSheet<Object>(
      context: context,
      backgroundColor: AppTheme.bgElevated,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text('Panoya ne bırakalım?',
                  style: TextStyle(
                      fontFamily: _pixelFont,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary)),
            ),
            ListTile(
              leading: const Icon(Icons.edit_note_rounded),
              title: const Text('Yazılı not'),
              subtitle: const Text('En fazla 200 karakter'),
              onTap: () => Navigator.of(ctx).pop('text'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Şipşak fotoğraf'),
              subtitle: const Text('Çıkartmalar ve 20 karakterlik not'),
              // Seçici dokunuşun içinde açılmalı.
              onTap: () => Navigator.of(ctx).pop(_Picking(pickAvatarSource())),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'text') return _write();
    if (choice is _Picking) return _photo(choice.result);
  }

  Future<void> _photo(Future<String> picking) async {
    final picked = await picking;
    if (!mounted || picked.isEmpty) return;
    if (picked.startsWith('error:')) {
      _toast(picked.substring(6));
      return;
    }
    final Map<String, dynamic> src;
    final Uint8List preview;
    try {
      src = jsonDecode(picked) as Map<String, dynamic>;
      preview = base64Decode((src['preview'] as String).split(',').last);
    } catch (_) {
      forgetAvatarSource();
      _toast('Bu fotoğraf açılamadı.');
      return;
    }
    final spec = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => AvatarEditorScreen(
          preview: preview,
          srcWidth: src['w'] as int,
          srcHeight: src['h'] as int,
          admin: _store.me == 1,
          title: 'Şipşak',
          confirmLabel: 'Devam',
          circleGuide: false,
          hint: 'Fotoğrafı sürükle ve iki parmakla yakınlaştır. Kare alan '
              'panoda görünür; orijinali de en yüksek kalitede saklanır.',
        ),
      ),
    );
    if (spec == null || !mounted) {
      forgetAvatarSource();
      return;
    }
    setState(() => _busy = true);
    try {
      final rendered = await renderNotePhoto(jsonEncode(spec));
      if (!mounted) return;
      if (rendered.startsWith('error:')) {
        _toast(rendered.substring(6));
        return;
      }
      final r = jsonDecode(rendered) as Map<String, dynamic>;
      final display = base64Decode((r['display'] as String).split(',').last);
      final caption = await showDialog<String>(
        context: context,
        builder: (_) => _CaptionDialog(photo: display),
      );
      if (caption == null || !mounted) return;
      final result = await _store.addPhotoNote(caption, onPosted: () {
        if (!mounted) return;
        HapticFeedback.lightImpact();
        _toast('Fotoğraf panoya iğnelendi 📸 Tam kalitesi yükleniyor…');
      });
      if (!mounted) return;
      final error = result['error'] as String?;
      final fullError = result['fullError'] as String?;
      _toast(error ??
          (fullError != null
              ? 'Fotoğraf panoda; tam kalite kopya yüklenemedi ($fullError).'
              : 'Fotoğraf panoda, tam kalitesiyle 📸'));
    } finally {
      forgetAvatarSource();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _write() async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const _NoteDialog(),
    );
    if (text == null || !mounted) return;
    await _run(_store.addNote(text), 'Not panoya iğnelendi 📌');
    HapticFeedback.lightImpact();
  }

  Future<void> _delete(Note n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgElevated,
        title: const Text('Notu kaldır'),
        content: const Text('Not panodan kaldırılsın mı?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Vazgeç')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Kaldır',
                  style: TextStyle(color: AppTheme.danger))),
        ],
      ),
    );
    if (ok == true) await _run(_store.deleteNote(n.id), 'Not kaldırıldı.');
  }

  @override
  Widget build(BuildContext context) {
    final notes = _notes;
    final me = _store.me;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const PixelLogo(kLogoPinPink, size: 20),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Not Panosu',
                  style: TextStyle(
                      fontFamily: _pixelFont,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary)),
            ),
            if (me != null && !_hasMine)
              FilledButton.icon(
                onPressed: _busy ? null : _leave,
                icon: const Icon(Icons.push_pin_rounded, size: 18),
                label: const Text('Not bırak'),
                style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact),
              ),
          ],
        ),
        if (_hasMine)
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Text('Yeni not için önce kendi notunu kaldır.',
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
          ),
        const SizedBox(height: 10),
        Container(
          height: 236,
          decoration: BoxDecoration(
            color: const Color(0xFF6B3F22),
            border: Border.all(color: const Color(0xFF4A2A14), width: 2),
          ),
          padding: const EdgeInsets.all(7),
          child: CustomPaint(
            painter: _CorkPainter(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 16, 10, 10),
              // Boş pano: yalnız mantar dokusu.
              child: notes.isEmpty
                  ? const SizedBox.expand()
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < notes.length; i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          Expanded(
                            child: notes.length == 1
                                ? FractionallySizedBox(
                                    widthFactor: 0.62,
                                    child: _paper(notes[i], me))
                                : _paper(notes[i], me),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _paper(Note n, int? me) => NotePaper(
        note: n,
        onDelete:
            (n.player == me || me == 1) && !_busy ? () => _delete(n) : null,
        // Tam ekran (büyütme) yalnız yöneticiye (Oyuncu 1); ari panoda görür.
        onOpen: n.isPhoto && me == 1
            ? () => Navigator.of(context).push(MaterialPageRoute<void>(
                  fullscreenDialog: true,
                  builder: (_) => NotePhotoViewer(note: n, admin: me == 1),
                ))
            : null,
      );
}

/// Tek bir iğneli not kağıdı. Oyuncu 2 (ari): pembe, fiyonk/lale/kalp;
/// Oyuncu 1 (mqcan): sarı-mavi, joystick/oyun kolu.
class NotePaper extends StatelessWidget {
  const NotePaper({super.key, required this.note, this.onDelete, this.onOpen});

  final Note note;
  final VoidCallback? onDelete;

  /// Fotoğraflı notta dokununca tam ekran görüntüleyici.
  final VoidCallback? onOpen;

  bool get _girl => note.player == 2;

  @override
  Widget build(BuildContext context) {
    if (note.isPhoto) return _polaroid(context);
    final girl = _girl;
    final ink = girl ? const Color(0xFFB8285A) : const Color(0xFF22355E);
    final left = remainingText(note.expires.difference(DateTime.now()));
    return Transform.rotate(
      angle: girl ? 0.035 : -0.03,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: girl
                    ? const [Color(0xFFFFE7AE), Color(0xFFFFC6D9)]
                    : const [Color(0xFFF9E57F), Color(0xFFF0D158)],
              ),
              border: Border(
                top: BorderSide(
                    color: girl
                        ? const Color(0xFFFF8FB6)
                        : const Color(0xFF4F7FD0),
                    width: 6),
              ),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x55000000),
                    offset: Offset(3, 4),
                    blurRadius: 0),
              ],
            ),
            child: Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 18, 12, 4),
                    child: FitText(
                      note.text,
                      maxSize: 26,
                      minSize: 8,
                      style: TextStyle(
                          fontFamily: _pixelFont,
                          height: 1.15,
                          color: ink,
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(26, 0, 28, 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '— ${note.name}'
                      '${left == null ? '' : ' · $left kaldı'}',
                      maxLines: 1,
                      style: TextStyle(
                          fontFamily: _pixelFont,
                          fontSize: 12,
                          color: ink.withValues(alpha: 0.75)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Tema süsleri (köşelerde, yazının altında kalmaz).
          if (girl) ...[
            const Positioned(
                left: 4, top: 12, child: PixelLogo(kLogoBow, size: 20)),
            const Positioned(
                left: 4, bottom: 4, child: PixelLogo(kLogoTulip, size: 16)),
            const Positioned(
                right: 4, bottom: 5, child: PixelLogo(kLogoHeart, size: 15)),
          ] else ...[
            const Positioned(
                left: 4, top: 13, child: PixelLogo(kLogoJoystick, size: 17)),
            const Positioned(
                left: 4, bottom: 4, child: PixelLogo(kLogoStar, size: 15)),
            const Positioned(
                right: 4, bottom: 4, child: PixelLogo(kLogoGames, size: 18)),
          ],
          ..._pinAndDelete(),
        ],
      ),
    );
  }

  /// İğne ve (yetkiliyse) kaldırma düğmesi.
  List<Widget> _pinAndDelete() => [
        Positioned(
          top: -6,
          left: 0,
          right: 0,
          child: Center(
            child: PixelLogo(_girl ? kLogoPinPink : kLogoPinBlue, size: 22),
          ),
        ),
        if (onDelete != null)
          Positioned(
            right: -6,
            top: -2,
            child: Semantics(
              button: true,
              label: 'Notu kaldır',
              child: Pressable(
                onTap: onDelete,
                child: Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2B1220),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white54),
                  ),
                  child: const Icon(Icons.close_rounded,
                      size: 15, color: Colors.white),
                ),
              ),
            ),
          ),
      ];

  /// Şipşak: beyaz çerçeveli kare fotoğraf, altında not ve imza.
  Widget _polaroid(BuildContext context) {
    final girl = _girl;
    final ink = girl ? const Color(0xFFB8285A) : const Color(0xFF22355E);
    final left = remainingText(note.expires.difference(DateTime.now()));
    const pad = 7.0, bottom = 38.0;
    return LayoutBuilder(builder: (context, c) {
      final side = [c.maxWidth - 2 * pad, c.maxHeight - 6 - pad - bottom]
          .reduce((a, b) => a < b ? a : b)
          .clamp(24.0, 1000.0);
      return Center(
        child: SizedBox(
          width: side + 2 * pad,
          child: Transform.rotate(
            angle: girl ? 0.035 : -0.03,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.fromLTRB(pad, pad, pad, 0),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFBF8F0),
                    boxShadow: [
                      BoxShadow(
                          color: Color(0x55000000),
                          offset: Offset(3, 4),
                          blurRadius: 0),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        button: onOpen != null,
                        label: onOpen != null ? 'Fotoğrafı aç' : 'Fotoğraf',
                        child: GestureDetector(
                          onTap: onOpen,
                          child: SizedBox.square(
                            dimension: side,
                            child: NotePhotoImage(note: note),
                          ),
                        ),
                      ),
                      SizedBox(
                        height: bottom,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (note.text.isNotEmpty)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(note.text,
                                    maxLines: 1,
                                    style: TextStyle(
                                        fontFamily: _pixelFont,
                                        fontSize: 15,
                                        height: 1.1,
                                        fontWeight: FontWeight.w600,
                                        color: ink)),
                              ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '— ${note.name}'
                                '${left == null ? '' : ' · $left kaldı'}',
                                maxLines: 1,
                                style: TextStyle(
                                    fontFamily: _pixelFont,
                                    fontSize: 11,
                                    color: ink.withValues(alpha: 0.7)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ..._pinAndDelete(),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// Not fotoğrafının panodaki kopyası (yüklenirken mantar rengi zemin).
class NotePhotoImage extends StatefulWidget {
  const NotePhotoImage(
      {super.key, required this.note, this.fit = BoxFit.cover});

  final Note note;
  final BoxFit fit;

  @override
  State<NotePhotoImage> createState() => _NotePhotoImageState();
}

class _NotePhotoImageState extends State<NotePhotoImage> {
  Uint8List? _bytes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(NotePhotoImage old) {
    super.didUpdateWidget(old);
    if (old.note.id != widget.note.id || old.note.photo != widget.note.photo) {
      _load();
    }
  }

  Future<void> _load() async {
    final store = HomeStore.instance;
    final note = widget.note;
    final hit = store.cachedNotePhoto(note);
    setState(() {
      _bytes = hit;
      _failed = false;
    });
    if (hit != null) return;
    final bytes = await store.notePhoto(note);
    if (!mounted || widget.note.id != note.id) return;
    setState(() {
      _bytes = bytes;
      _failed = bytes == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes != null) {
      return Image.memory(bytes,
          fit: widget.fit,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, __, ___) => _placeholder(true));
    }
    return _placeholder(_failed);
  }

  Widget _placeholder(bool failed) => Container(
        color: const Color(0xFF3A2416),
        alignment: Alignment.center,
        child: failed
            ? IconButton(
                tooltip: 'Yeniden dene',
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
              )
            : const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white54),
              ),
      );
}

/// Fotoğraflı notu tam ekran gösterir; yönetici (Oyuncu 1) düzenlenmiş
/// hâli ve orijinali tam kalitede indirebilir.
class NotePhotoViewer extends StatefulWidget {
  const NotePhotoViewer({super.key, required this.note, required this.admin});

  final Note note;
  final bool admin;

  @override
  State<NotePhotoViewer> createState() => _NotePhotoViewerState();
}

class _NotePhotoViewerState extends State<NotePhotoViewer> {
  String? _notice;
  String? _working;
  final Set<String> _ready = {};

  String _file(String kind) {
    const tr = {
      'ç': 'c', 'ğ': 'g', 'ı': 'i', 'ö': 'o', 'ş': 's', 'ü': 'u', //
      'Ç': 'C', 'Ğ': 'G', 'İ': 'I', 'Ö': 'O', 'Ş': 'S', 'Ü': 'U',
    };
    final safe = widget.note.name
        .split('')
        .map((c) => tr[c] ?? c)
        .join()
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return 'sipsak_${safe.isEmpty ? 'oyuncu' : safe}_${widget.note.id}'
        '_${kind == 'original' ? 'orijinal' : 'duzenlenmis'}';
  }

  Future<void> _save(String kind) async {
    if (_working != null) return;
    setState(() {
      _working = kind;
      _notice =
          _ready.contains(kind) ? null : 'Tam kalite fotoğraf indiriliyor…';
    });
    final result =
        await HomeStore.instance.saveNotePhoto(widget.note, kind, _file(kind));
    if (!mounted) return;
    setState(() => _working = null);
    if (!result.startsWith('error:')) _ready.add(kind);
    if (result == 'retry') {
      // İndirme sürerken iPhone dokunuş iznini düşürür; ikinci dokunuş kaydeder.
      setState(() => _notice = null);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Fotoğraf hazır.'),
        duration: const Duration(seconds: 12),
        action: SnackBarAction(label: 'Kaydet', onPressed: () => _save(kind)),
      ));
      return;
    }
    setState(() => _notice = result.isEmpty
        ? null
        : result.startsWith('error:')
            ? result.substring(6)
            : result == 'shared'
                ? 'Fotoğraf paylaşım menüsüne gönderildi.'
                : 'Fotoğraf indirildi.');
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
      valueListenable: HomeStore.instance.changes,
      builder: (context, _, __) => _body(context));

  /// Panodaki güncel hâli (tam kalite kopyalar sonradan gelebilir).
  Note get _current => HomeStore.instance.notes
      .firstWhere((x) => x.id == widget.note.id, orElse: () => widget.note);

  Widget _body(BuildContext context) {
    final n = _current;
    final left = remainingText(n.expires.difference(DateTime.now()));
    Widget button(String kind, String label, IconData icon) {
      final has = n.files.contains(kind);
      return Expanded(
        child: FilledButton.tonalIcon(
          onPressed: has && _working == null ? () => _save(kind) : null,
          icon: _working == kind
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(icon, size: 18),
          label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(has ? label : '$label (yükleniyor)')),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${n.name}${left == null ? '' : ' · $left kaldı'}',
            style: const TextStyle(fontFamily: _pixelFont, fontSize: 17)),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: InteractiveViewer(
                maxScale: 6,
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: NotePhotoImage(note: n, fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
            if (n.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Text(n.text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: _pixelFont,
                        fontSize: 20,
                        color: Colors.white)),
              ),
            if (widget.admin) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(children: [
                  button('edited', 'Düzenlenmiş', Icons.auto_fix_high_rounded),
                  const SizedBox(width: 10),
                  button('original', 'Orijinal', Icons.download_rounded),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Text(
                    _notice ??
                        'Tam kalite: düzenlenmiş hâl çıkartmalarıyla, orijinal '
                            'hiç sıkıştırılmadan. 24 saat sonra silinir.',
                    textAlign: TextAlign.center,
                    style:
                        const TextStyle(fontSize: 12, color: Colors.white60)),
              ),
            ],
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

/// Mantar dokusu: sabit tohumlu piksel benekler (her çizimde aynı).
class _CorkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFFC79A64));
    final dark = Paint()..color = const Color(0xFFA97B47);
    final light = Paint()..color = const Color(0xFFDDB27A);
    var seed = 7;
    int next() => seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    const px = 3.0;
    final count = (size.width * size.height / 70).round();
    for (var i = 0; i < count; i++) {
      final x = (next() % (size.width / px).floor()) * px;
      final y = (next() % (size.height / px).floor()) * px;
      canvas.drawRect(
          Rect.fromLTWH(x, y, px, px), next() % 3 == 0 ? light : dark);
    }
  }

  @override
  bool shouldRepaint(_CorkPainter old) => false;
}

/// Not yazma penceresi (en fazla 200 karakter, 8 satır).
class _NoteDialog extends StatefulWidget {
  const _NoteDialog();

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _c.text.trim();
    final ok = text.isNotEmpty && text.split('\n').length <= 8;
    return AlertDialog(
      backgroundColor: AppTheme.bgElevated,
      title: const Row(children: [
        PixelLogo(kLogoPinPink, size: 22),
        SizedBox(width: 8),
        Text('Panoya not bırak'),
      ]),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _c,
            autofocus: true,
            maxLength: 200,
            minLines: 3,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Ne yazmak istersin?',
              border: OutlineInputBorder(),
            ),
          ),
          const Text('Not 24 saat panoda kalır; diğer oyuncuya bildirim gider.',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Vazgeç')),
        FilledButton(
            onPressed: ok ? () => Navigator.of(context).pop(text) : null,
            child: const Text('İğnele 📌')),
      ],
    );
  }
}

/// Şipşak notu: fotoğrafın önizlemesi + en fazla 20 karakterlik alt yazı.
class _CaptionDialog extends StatefulWidget {
  const _CaptionDialog({required this.photo});

  final Uint8List photo;

  @override
  State<_CaptionDialog> createState() => _CaptionDialogState();
}

class _CaptionDialogState extends State<_CaptionDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.bgElevated,
      title: const Row(children: [
        PixelLogo(kLogoPinPink, size: 22),
        SizedBox(width: 8),
        Text('Şipşak'),
      ]),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              color: const Color(0xFFFBF8F0),
              child: Column(children: [
                ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: 220, maxHeight: 220),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Image.memory(widget.photo, fit: BoxFit.cover),
                  ),
                ),
                SizedBox(
                  height: 34,
                  child: Center(
                    child: Text(_c.text.trim(),
                        maxLines: 1,
                        style: const TextStyle(
                            fontFamily: _pixelFont,
                            fontSize: 16,
                            color: Color(0xFF22355E))),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _c,
              autofocus: true,
              maxLength: 20,
              maxLines: 1,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => Navigator.of(context).pop(_c.text.trim()),
              decoration: const InputDecoration(
                hintText: 'Küçük bir not (isteğe bağlı)',
                border: OutlineInputBorder(),
              ),
            ),
            const Text(
                'Fotoğraf 24 saat panoda kalır; diğer oyuncuya bildirim gider.',
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Vazgeç')),
        FilledButton(
            onPressed: () => Navigator.of(context).pop(_c.text.trim()),
            child: const Text('İğnele 📸')),
      ],
    );
  }
}

/// Açılmış fotoğraf seçicinin sonucu. Kutuya konur: alt menü bir Future ile
/// kapanırsa Navigator onu bekleyip yerine metni döndürür ve seçim kaybolur.
class _Picking {
  _Picking(this.result);

  final Future<String> result;
}
