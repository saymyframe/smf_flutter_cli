// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// The widgets of the entries of the settings screen that show, in the
/// order of the settings screen role: an entry with a function only while
/// the function returns true.
List<Widget> get _entries => [
{{{entries}}}
];

/// The settings screen of the app, with a known bug (fixture): it merges
/// each entry into one node of the semantics tree, the controls of the entry
/// too. So a user of a screen reader cannot choose one of several controls.
{{{smf_router__screen_annotations__broken_settings_merges_entries__broken_settings_screen}}}
class BrokenSettingsScreen extends StatelessWidget {
  /// Creates the screen.
  const BrokenSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      children: [
        for (final entry in _entries) MergeSemantics(child: entry),
      ],
    ),
  );
}
