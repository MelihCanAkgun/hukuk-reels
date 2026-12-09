import 'dart:convert';
import 'dart:js_interop';

@JS('hukukSocialCall')
external JSPromise<JSString> _call(JSString action, JSString data);

@JS('hukukPageVisible')
external JSBoolean _pageVisible();

@JS('hukukAddVisibilityListener')
external JSNumber _addVisibilityListener(JSFunction cb);

@JS('hukukRemoveVisibilityListener')
external void _removeVisibilityListener(JSNumber id);

Future<Map<String, dynamic>> socialCall(String action,
    [Map<String, dynamic> data = const {}]) async {
  try {
    return jsonDecode(
            (await _call(action.toJS, jsonEncode(data).toJS).toDart).toDart)
        as Map<String, dynamic>;
  } catch (_) {
    return {'error': 'Bağlantı kurulamadı. Biraz sonra tekrar dene.'};
  }
}

/// Bahçe taşımalarını sunucudan çeker (`rev` eşleşirse `{rev, same: true}`).
Future<Map<String, dynamic>> gardenFetch({int? rev}) =>
    socialCall('gardenGet', {if (rev != null) 'rev': rev});

/// Tek bir bahçe taşımasını sunucuya gönderir.
Future<Map<String, dynamic>> gardenSaveMove(Map<String, dynamic> move) =>
    socialCall('gardenMove', move);

/// Ortak bahçe yerleşimini varsayılana sıfırlar.
Future<Map<String, dynamic>> gardenReset() => socialCall('gardenReset');

/// Ortak kumbara çağrıları (`op`: walletGet, walletEarn, shopBuy, shopSell,
/// shopPlace, shopStash, gardenWater).
Future<Map<String, dynamic>> walletCall(String op,
        [Map<String, dynamic> data = const {}]) =>
    socialCall(op, data);

/// Web sayfası şu an görünür mü (`document.visibilityState`).
bool socialPageVisible() {
  try {
    return _pageVisible().toDart;
  } catch (_) {
    return true;
  }
}

/// Sayfa görünürlüğü değişince çağrılır; dönen fonksiyon dinleyiciyi kaldırır.
void Function() socialListenVisibility(void Function(bool visible) onChange) {
  try {
    final id = _addVisibilityListener(((JSBoolean visible) {
      onChange(visible.toDart);
    }).toJS);
    return () {
      try {
        _removeVisibilityListener(id);
      } catch (_) {}
    };
  } catch (_) {
    return () {};
  }
}
