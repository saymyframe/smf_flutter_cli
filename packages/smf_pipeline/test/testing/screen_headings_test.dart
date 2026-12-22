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
}
