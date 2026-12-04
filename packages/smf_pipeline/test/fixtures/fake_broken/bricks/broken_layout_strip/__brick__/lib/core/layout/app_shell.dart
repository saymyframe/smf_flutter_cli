// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'destination.dart';
import 'shell_strip.dart';

/// The main navigation of the app, with a known bug (fixture): a bar at the
/// bottom with a tab for each destination, below the screen of the selected
/// one, but the strip of the main navigation only while the first
/// destination is selected.
class AppShell extends StatelessWidget {
  /// Creates the main navigation with [destinations], the one at
  /// [currentIndex] selected with [body] as its screen; selecting a tab
  /// calls [onSelect] with its index.
  const AppShell({
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
    required this.body,
    super.key,
  });

  /// The tabs of the bar, in order.
  final List<Destination> destinations;

  /// The index of the selected destination.
  final int currentIndex;

  /// Selects the destination at the given index.
  final ValueChanged<int> onSelect;

  /// The screen of the selected destination.
  final Widget body;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: body,
        bottomNavigationBar: destinations.length < 2
            ? const AppShellStrip()
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The bug of this layout: the strip of the first
                  // destination alone.
                  if (currentIndex == 0)
                    // The bar takes the inset of the device at the bottom.
                    MediaQuery.removePadding(
                      context: context,
                      removeBottom: true,
                      child: const AppShellStrip(),
                    ),
                  NavigationBar(
                    selectedIndex: currentIndex,
                    onDestinationSelected: onSelect,
                    destinations: [
                      for (final destination in destinations)
                        NavigationDestination(
                          icon: Icon(destination.icon),
                          label: destination.label(context),
                        ),
                    ],
                  ),
                ],
              ),
      );
}
