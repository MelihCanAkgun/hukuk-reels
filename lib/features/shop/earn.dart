import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gold_toast.dart';
import 'shop_contract.dart';
import 'wallet_store.dart';

/// Oyun sonuçlarından altın hesabı (saf işlevler; testlenir).
abstract final class EarnRules {
  /// Subway: koşuda toplanan altınlar 1:1.
  static int subway(int coins) => coins;

  /// Flappy: altın balık başına 5.
  static int flappy(int goldFish) => goldFish * 5;

  /// Kule, Yumak, Block Blast: oyunda toplanan altınlar 1:1.
  static int collected(int coins) => coins;

  /// 1v1: toplanan altınlar + galibiyet 30 / mağlubiyet 8.
  static int battle(int coins, {required bool won}) => coins + (won ? 30 : 8);

  /// Tek seferlik üst sınır.
  static int clamp(EarnSource s, int amount) =>
      amount.clamp(0, kEarnMaxPerEvent[s]!);
}

class GoldRewards {
  GoldRewards._();
  static final GoldRewards instance = GoldRewards._();

  /// Bir oyun bittiğinde bir kez çağrılır: [amount] oyunda kazanılan altın.
  /// Kumbaraya ekler ve ödül anını gösterir; verilen altını döndürür.
  Future<int> reward(
      BuildContext context, EarnSource source, int amount) async {
    final want = EarnRules.clamp(source, amount);
    if (want <= 0) return 0;
    final got = await WalletStore.instance.earn(source, want);
    if (!context.mounted) return got;
    GoldToast.show(context, got,
        capped: got < want && source != EarnSource.daily);
    return got;
  }

  /// Türkiye saatiyle bugünün anahtarı (yyyy-aa-gg).
  static String istanbulDay(DateTime now) {
    final d = now.toUtc().add(const Duration(hours: 3));
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  static const _dailyKey = 'gold_daily_day';

  /// Günün ilk açılışında 15 altın (günde bir kez). Verildiyse true.
  Future<bool> maybeClaimDaily(BuildContext context, {DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final today = istanbulDay(now ?? DateTime.now());
    if (prefs.getString(_dailyKey) == today) return false;
    await prefs.setString(_dailyKey, today);
    if (!context.mounted) return false;
    return await reward(
            context, EarnSource.daily, kEarnMaxPerEvent[EarnSource.daily]!) >
        0;
  }
}
