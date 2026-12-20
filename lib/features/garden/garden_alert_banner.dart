import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'garden_alerts.dart' show GardenAlertHost, GardenAlerts;

@JS('hukukListenGarden')
external JSFunction? get _listenGarden;

/// PWA, hem açılış hedefini hem de açık sekmeye gelen bildirim
/// dokunuşlarını aynı şeridin bahçeye geçişine bağlar.
class GardenAlertBanner extends StatefulWidget {
  const GardenAlertBanner(
      {super.key,
      required this.child,
      required this.open,
      required this.unlocked});
  final Widget child;
  final VoidCallback open;
  final ValueListenable<bool> unlocked;

  @override
  State<GardenAlertBanner> createState() => _GardenAlertBannerState();
}

class _GardenAlertBannerState extends State<GardenAlertBanner> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _listenGarden?.callAsFunction(null, _open.toJS);
    });
  }

  void _open() {
    if (mounted && !GardenAlerts.instance.inGarden) widget.open();
  }

  @override
  Widget build(BuildContext context) => GardenAlertHost(
      unlocked: widget.unlocked, open: _open, child: widget.child);
}
