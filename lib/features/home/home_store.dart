import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/services/social_bridge.dart';
import '../countdown/countdown_screen.dart' show Trip, parseTrips;

/// Ana ekran verisinin tek kaynağı: uçuşlar (Oyunlar kartı + sayaç ekranı)
/// ve mantar panodaki notlar. İkisi tek istekte gelir (`/home`).
///
/// Ücretsiz Cloudflare kotası için tutumlu: geri sayım yazısı cihazda
/// hesaplanır, sunucuya yalnız şu durumlarda gidilir:
///  • uygulama öne gelince (en fazla dakikada bir),
///  • uygulama ekrandayken 15 dakikada bir,
///  • ekran açılırken / aşağı çekip yenileyince ve ekleme-silmede.
/// Aynı anda tek istek çalışır.
class HomeStore with WidgetsBindingObserver {
  HomeStore._();
  static final HomeStore instance = HomeStore._();

  static const minAge = Duration(minutes: 1);
  static const pollEvery = Duration(minutes: 15);

  /// Liste değişince artar.
  final ValueNotifier<int> changes = ValueNotifier(0);
  List<Trip> trips = const [];
  List<Note> notes = const [];

  /// Bu cihazdaki oyuncu (1 = yönetici mqcan, 2 = ari).
  int? me;

  /// Bu cihazdaki oyuncu ari (2. oyuncu) mu? Çiçek sürprizi yalnız ona
  /// gösterilir; kimlik henüz bilinmiyorsa (null) hiçbir şey gösterilmez.
  bool get isAri => me == 2;

  /// Kelebek sürprizini görenler: ari ve (kendisi de bakabilsin diye) mqcan.
  bool get seesButterfly => me == 1 || me == 2;
  bool connected = false, loaded = false;

  /// Son yenilemede sunucuya ulaşılamadıysa (liste önbellekten).
  String? error;

  /// Testlerde sahte sunucu bağlamak için.
  @visibleForTesting
  Future<Map<String, dynamic>> Function(String action,
      [Map<String, dynamic> data]) call = socialCall;

  @visibleForTesting
  DateTime Function() clock = DateTime.now;

  DateTime? _fetched;
  Future<void>? _running;
  Timer? _poll;

  void start() {
    if (_poll != null) return;
    WidgetsBinding.instance.addObserver(this);
    _poll = Timer.periodic(pollEvery, (_) {
      final s = WidgetsBinding.instance.lifecycleState;
      if (s == null || s == AppLifecycleState.resumed) refresh();
    });
  }

  /// Oyunlar ekranı kapanınca (yalnız testlerde) zamanlayıcıyı bırakır.
  void stop() {
    if (_poll == null) return;
    _poll?.cancel();
    _poll = null;
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  /// [force] olmadan son yenilemeden bu yana [minAge] geçmediyse istek atmaz.
  Future<void> refresh({bool force = false}) {
    final running = _running;
    if (running != null) return running;
    final last = _fetched;
    if (!force && last != null && clock().difference(last) < minAge) {
      return Future.value();
    }
    return _running = _load().whenComplete(() => _running = null);
  }

  /// İlk açılışta önce cihazdaki son kopya gösterilir (ağ beklenmez), güncel
  /// veri arkadan gelir. Sunucudaki veri aynıysa ekran yeniden kurulmaz.
  Future<void> _load() async {
    if (!loaded) {
      final cached = await call('home', {'cached': true});
      _apply(cached);
      // Önbellek yoksa bu zaten sunucunun yanıtıdır.
      if (cached['cached'] != true) {
        _fetched = clock();
        return;
      }
    }
    final r = await call('home', {'known': true});
    _fetched = clock();
    if (r['unchanged'] == true) {
      if (error != null) {
        error = null;
        changes.value++;
      }
      return;
    }
    _apply(r);
  }

  /// Ekleme/silme: sunucunun döndürdüğü güncel liste hemen uygulanır.
  Future<Map<String, dynamic>> add(String destination, DateTime arrival) =>
      _write('tripAdd', {
        'destination': destination,
        'arrival': arrival.millisecondsSinceEpoch ~/ 1000,
      });

  Future<Map<String, dynamic>> delete(int id) =>
      _write('tripDelete', {'id': id});

  Future<Map<String, dynamic>> addNote(String text) =>
      _write('noteAdd', {'text': text});

  Future<Map<String, dynamic>> deleteNote(int id) =>
      _write('noteDelete', {'id': id});

  Future<Map<String, dynamic>> _write(
      String action, Map<String, dynamic> data) async {
    final r = await call(action, data);
    if (r['error'] == null) {
      _apply(r);
      _fetched = clock();
    }
    return r;
  }

  /// Gruptan çıkıldı: bu cihazdaki oyuncu artık bilinmiyor.
  void forgetPlayer() {
    if (me == null) return;
    me = null;
    changes.value++;
  }

  void _apply(Map<String, dynamic> r) {
    loaded = true;
    connected = r['connected'] == true;
    error = r['offline'] == true ? r['error'] as String? : null;
    if (r['trips'] != null) trips = parseTrips(r);
    if (r['notes'] != null) notes = parseNotes(r);
    // Gruptan çıkılınca (bağlantı yok, kimlik yok) oyuncu unutulur.
    me = r['me'] is int ? r['me'] as int : (r['connected'] == false ? null : me);
    changes.value++;
  }
}

/// Mantar panodaki not (24 saat sonra kaybolur).
class Note {
  Note.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        player = j['player'] as int,
        name = (j['name'] as String?) ?? 'Oyuncu',
        text = j['text'] as String,
        expires =
            DateTime.fromMillisecondsSinceEpoch((j['expires'] as int) * 1000);

  final int id, player;
  final String name, text;
  final DateTime expires;
}

List<Note> parseNotes(Map<String, dynamic> r) => [
      for (final n in (r['notes'] as List? ?? const []).whereType<Map>())
        Note.fromJson(n.cast<String, dynamic>())
    ];
