import 'package:flutter/widgets.dart';

/// What the second fixture feature gives the main navigation to show on
/// every destination, between the screen of the destination and the bar: a
/// band 24 high, which keeps itself above the inset of the device at the
/// bottom that its MediaQuery gives it, as every widget of the strip does.
class FixtureStrip extends StatelessWidget {
  /// Creates the band.
  const FixtureStrip({super.key});

  /// The key of the band, without the inset below it.
  static const bandKey = ValueKey('fake_second.strip');

  /// The height of the band.
  static const height = 24.0;

  @override
  Widget build(BuildContext context) => const SafeArea(
        top: false,
        child: SizedBox(
          key: bandKey,
          height: height,
          child: ColoredBox(color: Color(0xFF2E7D32)),
        ),
      );
}
