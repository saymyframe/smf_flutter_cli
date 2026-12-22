import 'package:flutter/widgets.dart';

/// Asks [child] for less motion when the user asked the device for it, on
/// iOS too.
///
/// Flutter tells of "Remove animations" of Android in
/// [MediaQueryData.disableAnimations], and never of Reduce Motion of iOS
/// there: Flutter before 3.50 has that one only in
/// `AccessibilityFeatures.reduceMotion`, and Flutter 3.50 adds
/// `MediaQuery.reduceMotionOf(context)`. This widget sets
/// [MediaQueryData.disableAnimations] for both settings, so
/// `MediaQuery.disableAnimationsOf(context)` is all that the code of the
/// app asks, on each Flutter that the app allows. It follows the setting
/// while the app runs.
///
/// `main()` puts it around the root of the app, so it holds for every
/// screen and for the dialogs and sheets over them. It leaves the
/// transitions between routes to Flutter, which plays those of iOS with
/// Reduce Motion on too: a sheet slides in unless the code that opens it
/// asks and gives it no animation.
///
/// An [Image] with frames, such as a GIF, stands still while the user asks
/// for less motion, on its first frame when it opens then. So that frame
/// must make sense on its own, and such a picture must not be the only sign
/// of progress.
class ReducedMotion extends StatefulWidget {
  /// Creates the widget around [child].
  const ReducedMotion({required this.child, super.key});

  /// What is asked for less motion: the root of the app.
  final Widget child;

  @override
  State<ReducedMotion> createState() => _ReducedMotionState();
}

class _ReducedMotionState extends State<ReducedMotion>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Reads the setting again: before Flutter 3.50, a change of Reduce
  /// Motion alone changes nothing in the [MediaQuery] around this widget,
  /// so that one does not rebuild it.
  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    final features = View.of(context).platformDispatcher.accessibilityFeatures;
    return MediaQuery(
      data: data.copyWith(
        disableAnimations: data.disableAnimations || features.reduceMotion,
      ),
      child: widget.child,
    );
  }
}
