import 'package:flutter/widgets.dart';

import 'app_ads.dart';

/// Tells [appAds] of the first frame of the app, before which no consent
/// form of the ads shows. The template of the ads role puts it around the
/// content of the app, so the screen of a failed start, which is no content
/// of the app, never shows the form.
class AdsStart extends StatefulWidget {
  /// Puts the widget around [child].
  const AdsStart({super.key, required this.child});

  /// The content of the app.
  final Widget child;

  @override
  State<AdsStart> createState() => _AdsStartState();
}

class _AdsStartState extends State<AdsStart> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => appAds.noteFirstFrame(),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
