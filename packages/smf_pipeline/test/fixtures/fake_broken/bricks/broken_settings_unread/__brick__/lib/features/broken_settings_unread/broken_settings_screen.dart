// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// The widgets of the entries of the settings screen that show, in the
/// order of the settings screen role: an entry with a function only while
/// the function returns true.
List<Widget> get _entries => [
{{{entries}}}
];

/// The settings screen of the app, with a known bug (fixture): it shows
/// every entry, but keeps each out of the semantics tree. So a screen
/// reader reads none of them.
{{{smf_router__screen_annotations__broken_settings_unread__broken_settings_screen}}}
class BrokenSettingsScreen extends StatelessWidget {
  /// Creates the screen.
  const BrokenSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      children: [
        for (final entry in _entries)
          Semantics(container: true, child: ExcludeSemantics(child: entry)),
      ],
    ),
  );
}
