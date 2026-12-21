import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tek seferlik rehberlerin kalıcılık ve sıra deposu.
///
/// Her rehber cihaz başına bir kez gösterilir (`guide.<id>`). Aynı anda
/// yalnız tek rehber açık olur; arka arkaya tetiklenenler sırayla oynar.
/// Tek oturumda en çok [maxPerSession] (varsayılan 2) rehber açılır; gerisi
/// görülmedi sayıldığı için sonraki açılışa kalır.
class GuideStore {
  GuideStore._();
  static final GuideStore instance = GuideStore._();

  static const String keyPrefix = 'guide.';

  /// Tek oturumda gösterilebilecek en fazla rehber sayısı.
  static const int defaultMaxPerSession = 2;

  int maxPerSession = defaultMaxPerSession;

  int _shownThisSession = 0;
  int _generation = 0;
  bool _running = false;
  final Queue<_GuideRequest> _queue = Queue<_GuideRequest>();
  final Set<String> _pendingIds = <String>{};
  String? _activeId;

  /// Bu oturumda kaç rehber gösterildi.
  int get shownThisSession => _shownThisSession;

  /// Bu oturumda başka rehber gösterilebilir mi.
  bool get canShowInSession => _shownThisSession < maxPerSession;

  /// Şu an ekranda bir rehber var mı.
  bool get isShowing => _activeId != null;

  static String prefKey(String id) => '$keyPrefix$id';

  /// [id] rehberi bu cihazda henüz görülmediyse `true` döner.
  Future<bool> shouldShow(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(prefKey(id)) != true;
    } catch (_) {
      return false;
    }
  }

  /// [id] rehberini görüldü olarak işaretler.
  Future<void> markSeen(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefKey(id), true);
    } catch (_) {}
  }

  /// Tüm `guide.*` kayıtlarını temizler ve oturum sayacını sıfırlar.
  Future<void> resetAll() async {
    _generation++;
    while (_queue.isNotEmpty) {
      final req = _queue.removeFirst();
      _pendingIds.remove(req.id);
      req.completer.complete(false);
    }
    _shownThisSession = 0;
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys =
          prefs.getKeys().where((k) => k.startsWith(keyPrefix)).toList();
      for (final k in keys) {
        await prefs.remove(k);
      }
    } catch (_) {}
  }

  /// Yeni oturum başlatır (testlerde oturum sınırını doğrulamak için).
  @visibleForTesting
  void resetSession() {
    _shownThisSession = 0;
    _queue.clear();
    _pendingIds.clear();
    _activeId = null;
    _running = false;
  }

  /// [id] rehberini sıraya alır. [present] rehberi gerçekten gösterdiyse
  /// `true` döndürmelidir; gösterildiyse `markSeen(id)` yazılır ve oturum
  /// sayacı artar. [skipAndMarkSeenIf] `true` dönerse rehber gösterilmeden görüldü
  /// sayılır (oturum kotasını harcamaz).
  Future<bool> enqueue(
    String id,
    Future<bool> Function() present, {
    Future<bool> Function()? skipAndMarkSeenIf,
  }) {
    // Aynı rehber zaten açık ya da sırada bekliyorsa yineleme.
    if (_activeId == id || _pendingIds.contains(id)) {
      return Future<bool>.value(false);
    }
    final completer = Completer<bool>();
    _pendingIds.add(id);
    _queue.add(_GuideRequest(id, present, skipAndMarkSeenIf, completer));
    if (!_running) unawaited(_drain());
    return completer.future;
  }

  Future<void> _drain() async {
    _running = true;
    try {
      while (_queue.isNotEmpty) {
        final req = _queue.removeFirst();
        final generation = _generation;
        var shown = false;
        try {
          if (!await shouldShow(req.id) || generation != _generation) {
            req.completer.complete(false);
            continue;
          }
          if (req.skipAndMarkSeenIf != null && await req.skipAndMarkSeenIf!()) {
            if (generation == _generation) await markSeen(req.id);
            req.completer.complete(false);
            continue;
          }
          if (generation != _generation || !canShowInSession) {
            // Görülmedi sayılır; sonraki oturuma kalır.
            req.completer.complete(false);
            continue;
          }
          _activeId = req.id;
          shown = await req.present();
          if (shown && generation == _generation) {
            _shownThisSession++;
            await markSeen(req.id);
          }
        } catch (_) {
          shown = false;
        } finally {
          _pendingIds.remove(req.id);
          _activeId = null;
          if (!req.completer.isCompleted) {
            req.completer.complete(shown);
          }
        }
      }
    } finally {
      _running = false;
    }
  }
}

class _GuideRequest {
  _GuideRequest(this.id, this.present, this.skipAndMarkSeenIf, this.completer);
  final String id;
  final Future<bool> Function() present;
  final Future<bool> Function()? skipAndMarkSeenIf;
  final Completer<bool> completer;
}
