import 'dart:convert';

import 'package:smf_contracts/core.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';

/// The module whose files the tests check, and how a problem names it.
const _screens = ModuleOrigin(ModuleId('screens'));
final _ofScreens = 'in a file of $_screens';

/// The problems of an app whose files are [files], by their paths.
List<String> _problemsOf(Map<String, String> files) => screenHeadingProblems(
      RenderedApp([
        for (final MapEntry(key: path, value: text) in files.entries)
          RenderedFile(
            path: path,
            bytes: utf8.encode(text),
            owner: _screens,
          ),
      ]),
    );

/// The problem of [what], a place and what is there, that has no level.
String _noLevel(String what) => '$what has no headingLevel, $_ofScreens';

void main() {
  test('names each header without a level and each level without a header', () {
    expect(
      _problemsOf({
        'lib/title.dart': '''
Widget title() => Semantics(
      header: true,
      child: Column(
        children: [
          Semantics(headingLevel: 2, child: Text('Part')),
        ],
      ),
    );
''',
        'lib/properties.dart': '''
Widget title() => const widgets.Semantics.fromProperties(
      properties: widgets.SemanticsProperties(header: true),
    );
''',
      }),
      [
        'lib/properties.dart:2: header: true has no headingLevel, $_ofScreens',
        'lib/title.dart:2: header: true has no headingLevel, $_ofScreens',
        'lib/title.dart:5: headingLevel has no header: true, $_ofScreens',
      ],
    );
  });

  test('takes a header with a level, and what is no heading', () {
    expect(
      _problemsOf({
        'lib/title.dart': '''
Widget title() => Semantics(
      header: true,
      headingLevel: 1,
      child: Panel(header: Text('header: true'), open: true),
    );
Widget row() => Semantics(header: false, child: Text('Row'));
Widget card() => PremiumCard(headingLevel: 2);
''',
        'lib/plain.dart': 'const header = true;\n',
        'README.md': 'Semantics(header: true)\n',
      }),
      isEmpty,
    );
  });

  test('names each title of an app bar without a level', () {
    expect(
      _problemsOf({
        'lib/cupertino.dart': '''
Widget bar() => const CupertinoNavigationBar(middle: Text('Profile'));
Widget sliver() => cupertino.CupertinoSliverNavigationBar.search(
      largeTitle: Text('Profile'),
    );
''',
        'lib/material.dart': '''
Widget bar() => AppBar(title: const Text('Profile'));
Widget large() => material.SliverAppBar.large(
      actions: [Semantics(header: true, headingLevel: 2, child: Text('Part'))],
      title: Text('Profile'),
    );
''',
      }),
      [
        _noLevel('lib/cupertino.dart:1: the middle of CupertinoNavigationBar'),
        _noLevel(
          'lib/cupertino.dart:3: the largeTitle of '
          'CupertinoSliverNavigationBar',
        ),
        _noLevel('lib/material.dart:1: the title of AppBar'),
        _noLevel('lib/material.dart:4: the title of SliverAppBar'),
      ],
    );
  });

  test('takes an app bar whose title has a level, and one without a title', () {
    expect(
      _problemsOf({
        'lib/bars.dart': '''
Widget bar() => AppBar(
      title: Semantics(header: true, headingLevel: 1, child: Text('Profile')),
    );
Widget back() => AppBar(leading: const CloseButton(), title: null);
Widget row() => ListTile(title: Text('Row'));
''',
      }),
      isEmpty,
    );
  });

  test('takes null for no header and for no level', () {
    expect(
      _problemsOf({
        'lib/null.dart': '''
Widget row() => Semantics(header: null, child: Text('Row'));
Widget title() => Semantics(
      header: true,
      headingLevel: null,
      child: Text('Title'),
    );
Widget bar() => AppBar(title: PageTitle('Profile', headingLevel: null));
''',
      }),
      [
        'lib/null.dart:3: header: true has no headingLevel, $_ofScreens',
        _noLevel('lib/null.dart:7: the title of AppBar'),
      ],
    );
  });

  test('names a header with a condition as the code has it', () {
    expect(
      _problemsOf({
        'lib/row.dart':
            "Widget row() => Semantics(header: isTitle, child: Text('Row'));\n",
      }),
      ['lib/row.dart:1: header: isTitle has no headingLevel, $_ofScreens'],
    );
  });
}
