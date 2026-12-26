// Tarla toprağı, ekinler ve temizlenen fazlalıklar.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'field_clutter.dart';
import 'field_crops.dart';
import 'field_scarecrow.dart';
import 'field_soil.dart';

Piece? fieldPiece(
        String kind, int variant, int dir, int level, GardenSeason s) =>
    switch (kind) {
      'cropPlot' => plotPiece(variant, dir, level, s),
      'bed' => bedPiece(dir, s),
      'scarecrow' => scarecrowPiece(dir, level, s),
      _ => clutterPiece(kind, variant, dir, level, s),
    };

/// Ekinin [stage] aşaması (0 yeni ekilmiş … 3 olgun), 28 × 24.
Art? cropArt(String crop, int stage, GardenSeason s) =>
    cropArt2(crop, stage, s);
