import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'farm_icons_art.dart';
import 'farm_rules.dart';

class FarmIcon extends _PixelIcon {
  const FarmIcon(super.id, {super.key, super.size}) : super(uiIcon: false);
}

class FarmUiIcon extends _PixelIcon {
  const FarmUiIcon(super.id, {super.key, super.size}) : super(uiIcon: true);
}

abstract class _PixelIcon extends StatelessWidget {
  const _PixelIcon(this.id, {super.key, this.size = 24, required this.uiIcon});
  final String id;
  final double size;
  final bool uiIcon;
  static final _images = <(bool, String), Future<ui.Image>>{};
  @override
  Widget build(BuildContext context) => FutureBuilder<ui.Image>(
        key: ValueKey((uiIcon, id)),
        future: _images[(uiIcon, id)] ??=
            (uiIcon ? paintFarmUiIcon(id) : paintGoodIcon(id)).toImage(),
        builder: (_, s) => Semantics(
            label: uiIcon ? null : kFarmGoodById[id]?.label,
            child: RawImage(
                image: s.data,
                width: size,
                height: size,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none)),
      );
}
