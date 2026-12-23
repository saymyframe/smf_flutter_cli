// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// The widgets of the entries of the settings screen that show, in the
/// order of the settings screen role: an entry with a function only while
/// the function returns true.
List<Widget> get _entries => [
{{{entries}}}
];

/// The settings screen of the app, with a known bug (fixture): the card
/// around its entries is one node of the semantics tree, which takes in
/// each text of an entry that has no node of its own. So a screen reader
/// reads that text as the name of the card, before every entry.
{{{smf_router__screen_annotations__broken_settings_read_as_one__broken_settings_screen}}}
class BrokenSettingsScreen extends StatelessWidget {
  /// Creates the screen.
  const BrokenSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      children: [
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _entries,
          ),
        ),
      ],
    ),
  );
}
