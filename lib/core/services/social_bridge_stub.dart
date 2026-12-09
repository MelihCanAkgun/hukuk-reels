Future<Map<String, dynamic>> socialCall(String action,
        [Map<String, dynamic> data = const {}]) async =>
    {'configured': false, 'connected': false, 'native': true};

/// Bahçe taşımalarını sunucudan çeker (web dışı platformda yerel çalışır).
Future<Map<String, dynamic>> gardenFetch({int? rev}) =>
    socialCall('gardenGet', {if (rev != null) 'rev': rev});

/// Tek bir bahçe taşımasını sunucuya gönderir (web dışı platformda yerel).
Future<Map<String, dynamic>> gardenSaveMove(Map<String, dynamic> move) =>
    socialCall('gardenMove', move);

/// Ortak bahçe yerleşimini varsayılana sıfırlar (web dışı platformda yerel).
Future<Map<String, dynamic>> gardenReset() => socialCall('gardenReset');

/// Ortak kumbara çağrıları (`op`: walletGet, walletEarn, shopBuy, shopSell,
/// shopPlace, shopStash, gardenWater). Web dışında çevrimdışı sayılır.
Future<Map<String, dynamic>> walletCall(String op,
        [Map<String, dynamic> data = const {}]) =>
    socialCall(op, data);

/// Web dışı platformda sayfa görünür kabul edilir (yaşam döngüsü ayrı izlenir).
bool socialPageVisible() => true;

/// Web dışı platformda sayfa görünürlüğü olayı yoktur.
void Function() socialListenVisibility(void Function(bool visible) onChange) =>
    () {};
