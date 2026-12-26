// Eşyalar: bank, çit, lamba, posta kutusu ve küçük eşyalar. Her tür kendi
// `things_*.dart` dosyasında; buradan yalnız dağıtılır.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'things_bench.dart';
import 'things_big.dart';
import 'things_fence.dart';
import 'things_ground.dart';
import 'things_lamp.dart';
import 'things_posts.dart';
import 'things_small.dart';

/// [dir]: 0 ön, 1 sağa bakan yan, 2 arka. Çizilmeyen tür için null.
Piece? thingsPiece(
        String kind, int variant, int dir, int level, GardenSeason s) =>
    switch (kind) {
      'bench' => benchPiece(dir, level, s),
      'picketFence' => fencePiece(variant, dir, level, s),
      'lamp' => lampPiece(dir, level, s),
      'barrel' => barrelPiece(variant, dir, s),
      'crates' => cratesPiece(dir, s),
      'haystack' => haystackPiece(dir, s),
      'barrow' => barrowPiece(dir, s),
      'woodpile' => woodpilePiece(dir, s),
      'signpost' => signpostPiece(dir, s),
      'stump' => stumpPiece(dir, s),
      'log' => logPiece(dir, s),
      'rock' => rockPiece(variant, dir, s),
      'snowman' => snowmanPiece(dir, s),
      'picnic' => picnicPiece(dir, s),
      'swing' => swingPiece(dir, level, s),
      'well' => wellPiece(dir, level, s),
      'fountain' => fountainPiece(dir, level, s),
      'mailbox' => mailboxPiece(dir, level, s),
      'birdhouse' => birdhousePiece(variant, dir, level, s),
      'apiary' => apiaryPiece(dir, level, s),
      _ => null,
    };
