import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/shop/gold_amount.dart';

/// Altın tutarı simgeyle çizilir; yazının özgün hâliyle arar.
Finder findGold(String text) => find.byWidgetPredicate(
    (w) => w is GoldText && w.text == text,
    description: 'GoldText "$text"');
