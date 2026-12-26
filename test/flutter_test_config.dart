import 'dart:async';

import 'package:hukuk_reels/features/look2/look.dart';

/// Eski testler bahçenin ilk çizimlerini ölçer; yeni görünümü sınayanlar
/// anahtarı kendileri açar. Bütün testleri yeni görünümde koşmak için:
/// `flutter test --dart-define=GORUNUM=yeni`.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  newLook.value = const String.fromEnvironment('GORUNUM') == 'yeni';
  await testMain();
}
