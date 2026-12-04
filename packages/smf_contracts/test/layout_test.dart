@TestOn('vm')
library;

import 'dart:convert';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:mason/mason.dart' show MasonBundle, MasonBundledFile;
import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

import 'dart_files.dart';
import 'role_support.dart';
import 'support.dart';

const _icon = Fragment(
  'Icons.home',
  imports: [ImportRef('package:flutter/material.dart')],
);

/// The label of the destination of the route [tab] of a module of the
/// tests: a text named after the route, with its name as its English text,
/// and with a translation into Ukrainian if [translated] is set.
LocalizedText _label(String tab, {bool translated = false}) => LocalizedText(
      '${tab}Label',
      en: tab,
      translations: {if (translated) 'uk': 'uk $tab'},
    );

/// The routes of a feature [module] with a destination per name in [tabs],
/// each labelled with [_label], and a route without one.
RoleData<Object> _feature(
  String module,
  List<String> tabs, {
  bool translated = false,
  Fragment icon = _icon,
}) =>
    dataOf(
      routerRole,
      RoutesData([
        for (final tab in tabs)
          Route(
            '/$tab',
            name: tab,
            screen: ScreenRef(
              '${tab[0].toUpperCase()}${tab.substring(1)}Screen',
              import: ImportRef.app('features/$module/$tab.dart'),
            ),
            destination: Destination(
              label: _label(tab, translated: translated),
              icon: icon,
            ),
          ),
        Route(
          '/plain',
          name: 'plain',
          screen: ScreenRef(
            'PlainScreen',
            import: ImportRef.app('features/$module/plain.dart'),
          ),
        ),
      ]),
      module: module,
    );

/// The texts that the module [module] gives the localization role: the
/// labels of the destinations of its routes [tabs], as [_feature] has them.
RoleData<Object> _labels(String module, List<String> tabs) => dataOf(
      localizationRole,
      TextsData([for (final tab in tabs) _label(tab, translated: true)]),
      module: module,
    );

/// A stand-in for the part of Flutter's widgets library that the file of
/// the destinations uses, with the signatures of Flutter 3.44, and a
/// context that is in a language, as one below the root of an app is.
const _widgets = '''
final class BuildContext {
  const BuildContext(this.language);

  /// The code of the language of the app at the context.
  final String language;
}

final class IconData {
  const IconData(this.codePoint);

  final int codePoint;
}
''';

/// A stand-in for the icons of Flutter's material library.
const _material = '''
import 'widgets.dart';

abstract final class Icons {
  static const IconData home = IconData(1);

  static const IconData inbox = IconData(2);
}
''';

/// The file of the texts of a provider of the localization role, with a
/// getter for each of [getters], which returns the name of the getter after
/// the language of the context.
String _textsFile(List<String> getters) => [
      "import 'package:flutter/widgets.dart';",
      '',
      'final class Texts {',
      '  const Texts(this._language);',
      '',
      '  final String _language;',
      for (final getter in getters) ...[
        '',
        "  String get $getter => '\$_language $getter';",
      ],
      '}',
      '',
      'extension AppTexts on BuildContext {',
      '  Texts get l10n => Texts(language);',
      '}',
      '',
    ].join('\n');

/// A script that sends the destinations of the app: for each, its label in
/// English and in Ukrainian and the code point of its icon.
const _readDestinations = r'''
import 'dart:isolate';

import 'package:flutter/widgets.dart';
import 'package:my_app/core/layout/destination.dart';

void main(List<String> arguments, SendPort port) {
  port.send([
    for (final destination in appDestinations)
      [
        destination.label(const BuildContext('en')),
        destination.label(const BuildContext('uk')),
        '${destination.icon.codePoint}',
      ].join(' | '),
  ]);
}
''';

/// The destinations of the app whose file of the destinations is [code],
/// as [_readDestinations] sends them, once the file type-checks against
/// the stand-ins of Flutter and [texts], the file of the texts of the app,
/// if it has one.
Future<Object?> _destinationsOf(String code, {String? texts}) async {
  final files = DartFiles.write(
    {
      LayoutRole.destinationFile: code,
      if (texts != null) LocalizationRole.textsFile: texts,
    },
    flutter: const {'widgets.dart': _widgets, 'material.dart': _material},
  );
  try {
    expect(await files.analysisProblems(), isEmpty, reason: code);
    return await files.run(_readDestinations);
  } finally {
    files.delete();
  }
}

/// The top-level declarations of the Dart [code] by name, each as its
/// source.
Map<String, String> _topLevelOf(String code) => {
      for (final declaration in parseString(content: code).unit.declarations)
        switch (declaration) {
          FunctionDeclaration(:final name) => name.lexeme,
          TopLevelVariableDeclaration(:final variables) =>
            variables.variables.single.name.lexeme,
          ClassDeclaration(:final namePart) => namePart.typeName.lexeme,
          _ => '$declaration',
        }: declaration.toSource(),
    };

/// The URIs of the imports of the Dart [code], in order.
List<String?> _importsOf(String code) => [
      for (final directive in parseString(content: code).unit.directives)
        if (directive is ImportDirective) directive.uri.stringValue,
    ];

final class _AnyLayout extends LayoutProvider {
  const _AnyLayout();
}

final class _Tabs extends LayoutProvider {
  const _Tabs(this.maxDestinations);

  @override
  final int? maxDestinations;
}

const _bannerFile = ImportRef.app('core/ads/banner.dart');
const _bannerPath = 'lib/core/ads/banner.dart';
const _banner = ShellStrip(widget: TypeRef('Banner', import: _bannerFile));

const _noticeFile = ImportRef.app('features/news/notice.dart');
const _noticePath = 'lib/features/news/notice.dart';
const _notice = ShellStrip(widget: TypeRef('Notice', import: _noticeFile));

/// A second strip in the file of [_notice], whose class has the name of
/// the class of [_banner].
const _newsBanner = ShellStrip(widget: TypeRef('Banner', import: _noticeFile));

/// A role whose template gives the main navigation a strip, as a role
/// that keeps a banner does.
final _adsRole = TestRole<NoDsl>('ads', feeds: {layoutRole});

/// [strip] as the template of [role] gives it.
RoleData<Object> _stripOfRole(ShellStrip strip, Role role) =>
    layoutRole.data(strip).withOrigin(RoleTemplateOrigin(role));

/// A stand-in for the part of Flutter's widgets library that the file of
/// the strip uses, with the signatures of Flutter 3.44.
const _stripWidgets = r'''
abstract class Key {
  const Key();
}

abstract class BuildContext {}

abstract class Widget {
  const Widget({this.key});

  final Key? key;
}

abstract class StatelessWidget extends Widget {
  const StatelessWidget({super.key});

  Widget build(BuildContext context);
}

class SizedBox extends Widget {
  const SizedBox.shrink({super.key});

  @override
  String toString() => 'SizedBox.shrink()';
}

enum MainAxisSize { min, max }

enum CrossAxisAlignment { start, end, center, stretch, baseline }

class Column extends Widget {
  const Column({
    super.key,
    this.mainAxisSize = MainAxisSize.max,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.children = const [],
  });

  final MainAxisSize mainAxisSize;

  final CrossAxisAlignment crossAxisAlignment;

  final List<Widget> children;

  @override
  String toString() =>
      'Column(${mainAxisSize.name}, ${crossAxisAlignment.name}, '
      '${children.join(', ')})';
}
''';

/// The file at [path] with the widget [name] of a strip, which says which
/// file it is of when it is printed.
String _stripWidgetFile(String path, String name) => '''
import 'package:flutter/widgets.dart';

class $name extends StatelessWidget {
  const $name({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();

  @override
  String toString() => '$name of $path';
}
''';

/// A script that sends what the strip of the main navigation builds.
const _buildStrip = r'''
import 'dart:isolate';

import 'package:flutter/widgets.dart';
import 'package:my_app/core/layout/shell_strip.dart';

final class _Context implements BuildContext {}

void main(List<String> arguments, SendPort port) {
  port.send('${const AppShellStrip().build(_Context())}');
}
''';

/// What the strip of the main navigation builds, as [_buildStrip] sends
/// it, once [code], the file of the strip, type-checks against the
/// stand-ins of Flutter and [widgets], the files of the widgets of its
/// strips by their paths.
Future<Object?> _stripOf(
  String code, {
  Map<String, String> widgets = const {},
}) async {
  final files = DartFiles.write(
    {LayoutRole.stripFile: code, ...widgets},
    flutter: const {'widgets.dart': _stripWidgets},
  );
  try {
    expect(await files.analysisProblems(), isEmpty, reason: code);
    return await files.run(_buildStrip);
  } finally {
    files.delete();
  }
}

/// A brick named [name] with a file at each of [paths].
BrickContribution _brick(List<String> paths, {String name = 'brick'}) =>
    BrickContribution(
      MasonBundle(
        name: name,
        description: name,
        version: '0.1.0',
        files: [
          for (final path in paths)
            MasonBundledFile(
              path,
              base64.encode(utf8.encode('// A file of the tests.\n')),
              'text',
            ),
        ],
      ),
    );

/// A module that only gives the main navigation a strip.
const _feeder = ModuleDescriptor(
  id: ModuleId('news'),
  description: 'News',
  kind: ModuleKinds.feature,
  feeds: {layoutRole},
);

/// The issues of the module rules of the role for [module], which
/// contributes [contributions], in an app with a router.
List<SmfIssue> _moduleIssues(
  ModuleDescriptor module,
  List<Contribution> contributions,
) {
  final origin = ModuleOrigin(module.id);
  // The pipeline gives each data its origin when it collects it.
  final own = [
    for (final contribution in contributions)
      if (contribution is RoleData<Object>)
        contribution.withOrigin(origin)
      else
        contribution,
  ];
  return layoutRole.checkModule(
    ModuleRuleRequest(
      hook: RoleHookRequest(
        data: own.whereType<RoleData<Object>>().toList(),
        presentRoles: {layoutRole, routerRole},
        context: testContext,
      ),
      module: module,
      contributions: own,
    ),
  );
}

/// The index of the file at [path] that declares the widget class [name]
/// with one unnamed constructor, which takes [parameters] and is `const`
/// unless [isConst] is `false`.
DartFileIndex _widgetFile(
  String path,
  String name, {
  List<IndexedParameter> parameters = const [
    IndexedParameter('key', kind: ParameterKind.optionalNamed),
  ],
  bool isConst = true,
}) =>
    DartFileIndex(
      path: path,
      declarations: [
        IndexedDeclaration(
          name: name,
          kind: DeclarationKind.classType,
          constructors: [
            IndexedConstructor(parameters: parameters, isConst: isConst),
          ],
        ),
      ],
    );

/// The layout of the tests, which provides the role.
const _layout = ModuleDescriptor(
  id: ModuleId('tabs'),
  description: 'Tabs',
  kind: ModuleKinds.layout,
  providers: [_AnyLayout()],
);

/// The issues of the structural rules of the role in an app with [data],
/// the [files] with their [owners], and [modules].
List<SmfIssue> _structureIssues(
  List<RoleData<Object>> data, {
  required List<DartFileIndex> files,
  Map<String, ContributionOrigin> owners = const {},
  List<ModuleDescriptor> modules = const [],
}) =>
    layoutRole.checkStructure(
      StructuralRuleRequest(
        hook: RoleHookRequest(
          data: data,
          presentRoles: {layoutRole, routerRole},
          context: testContext,
        ),
        files: {for (final file in files) file.path: file},
        owners: owners,
        modules: modules,
      ),
    );

void main() {
  test('the layout reads the destinations of the router in order', () {
    final input = inputOf(
      layoutRole,
      data: [
        _feature('home', ['feed', 'inbox']),
        _feature('settings', ['general']),
      ],
      present: {routerRole},
    );

    expect(
      [for (final route in layoutRole.destinationsIn(input)) route.fullPath],
      ['/home/feed', '/home/inbox', '/settings/general'],
    );
  });

  test(
      'the role requires the router, whose destinations it shows, and uses '
      'the localization role, for their labels', () {
    expect(layoutRole.requires, {routerRole});
    expect(layoutRole.uses, {localizationRole});
  });

  test('the app shell takes the destinations and the selected branch', () {
    expect(LayoutRole.appShell.path, LayoutRole.appShellFile);
    expect(LayoutRole.appShell.namedParameters, [
      'destinations',
      'currentIndex',
      'onSelect',
      'body',
    ]);
    // What code that knows only the role reads from the shell; the body is
    // only shown.
    expect(LayoutRole.appShell.getters, [
      'destinations',
      'currentIndex',
      'onSelect',
    ]);
    expect(
      layoutRole.interface.symbols,
      [LayoutRole.destination, LayoutRole.appShell, LayoutRole.appShellStrip],
    );
  });

  test('code that knows only the role reads the navigation from the shell', () {
    // An AppShell that takes what the router passes, but keeps none of the
    // destinations, the selected index and onSelect where code can read
    // them.
    const shell = IndexedDeclaration(
      name: 'AppShell',
      kind: DeclarationKind.classType,
      constructors: [
        IndexedConstructor(
          isConst: true,
          parameters: [
            IndexedParameter('destinations', kind: ParameterKind.requiredNamed),
            IndexedParameter('currentIndex', kind: ParameterKind.requiredNamed),
            IndexedParameter('onSelect', kind: ParameterKind.requiredNamed),
            IndexedParameter('body', kind: ParameterKind.requiredNamed),
          ],
        ),
      ],
    );

    const prefix = 'class AppShell in lib/core/layout/app_shell.dart must';
    expect(
      [
        for (final issue in LayoutRole.appShell.checkIn({
          LayoutRole.appShellFile: const DartFileIndex(
            path: LayoutRole.appShellFile,
            declarations: [shell],
          ),
        }))
          issue.message,
      ],
      [
        for (final getter in ['destinations', 'currentIndex', 'onSelect'])
          '$prefix declare the public instance field or getter $getter.',
      ],
    );
  });

  group('LayoutProvider', () {
    RoleHookInput<ShellStrip> input(int destinations) => inputOf(
          layoutRole,
          data: [
            _feature('home', ['a', 'b']),
            _feature(
              'more',
              [for (var i = 0; i < destinations - 2; i++) 't$i'],
            ),
          ],
          present: {routerRole},
        );

    test('is a provider of the layout role', () {
      expect(const _Tabs(null).role, same(layoutRole));
      expect(const _Tabs(null).maxDestinations, isNull);
    });

    test('accepts any number of destinations without a maximum', () {
      expect(const _AnyLayout().maxDestinations, isNull);
      expect(const _AnyLayout().validate(input(9)), isEmpty);
    });

    test('leaves out destinations that do not come from a module', () {
      final input = inputOf(
        layoutRole,
        data: [
          routerRole
              .data(
                const RoutesData([
                  Route(
                    '/a',
                    name: 'a',
                    screen: ScreenRef(
                      'AScreen',
                      import: ImportRef.app('a.dart'),
                    ),
                    destination: Destination(
                      label: LocalizedText('label', en: 'A'),
                      icon: _icon,
                    ),
                  ),
                ]),
              )
              .withOrigin(const RoleTemplateOrigin(routerRole)),
        ],
        present: {routerRole},
      );

      expect(const _Tabs(0).validate(input), isEmpty);
    });

    test('accepts up to its maximum of destinations', () {
      expect(const _Tabs(5).validate(input(5)), isEmpty);
    });

    test('rejects more destinations and names the first extra one', () {
      final issue = const _Tabs(3).validate(input(4)).single;

      expect(issue.message, contains('can show 3 destinations'));
      expect(issue.message, contains('/more/t1'));
      expect(issue.origin, const ModuleOrigin(ModuleId('more')));
    });
  });

  group('the template', () {
    test('generates the destination class, whose label is a function',
        () async {
      final rendered = await renderTemplate(layoutRole, present: {routerRole});

      expect(
        rendered.files.keys,
        [LayoutRole.destinationFile, LayoutRole.stripFile],
      );
      final code = rendered.files[LayoutRole.destinationFile]!;
      expectParses(code);
      expect(code, contains('final class Destination {'));
      expect(code, contains('final IconData icon;'));
      expect(
        code,
        contains('final String Function(BuildContext context) label;'),
      );
      expect(rendered.elsewhere, isEmpty);
      // As the symbol of the role says, which the contract harness checks in
      // every app with the role.
      expect(
        code,
        contains(
          'const Destination({required this.label, required this.icon});',
        ),
      );
      expect(LayoutRole.destination.path, LayoutRole.destinationFile);
      expect(LayoutRole.destination.namedParameters, ['label', 'icon']);
      expect(LayoutRole.destination.constConstructor, isTrue);
    });

    test(
        'generates the constant list of the destinations of the app, in '
        'their order, each with its icon and a function for its label',
        () async {
      final rendered = await renderTemplate(
        layoutRole,
        data: [
          _feature('home', ['feed', 'inbox']),
          _feature(
            'app_settings',
            ['general'],
            icon: const Fragment(
              'Icons.inbox',
              imports: [
                ImportRef('package:flutter/material.dart', show: ['Icons']),
              ],
            ),
          ),
        ],
        present: {routerRole},
      );
      final code = rendered.files[LayoutRole.destinationFile]!;
      final declarations = _topLevelOf(code);

      expect(declarations.keys, [
        'Destination',
        LayoutRole.appDestinations,
        '_homeFeedLabel',
        '_homeInboxLabel',
        '_appSettingsGeneralLabel',
      ]);
      const items = [
        'Destination(label: _homeFeedLabel, icon: Icons.home)',
        'Destination(label: _homeInboxLabel, icon: Icons.home)',
        'Destination(label: _appSettingsGeneralLabel, icon: Icons.inbox)',
      ];
      expect(
        declarations[LayoutRole.appDestinations],
        'const List<Destination> appDestinations = [${items.join(', ')}];',
      );
      // Without the localization role, each label is its English text.
      expect(
        declarations['_homeFeedLabel'],
        "String _homeFeedLabel(BuildContext context) => 'feed';",
      );
      // The imports of the icons, once each, and no file of texts.
      expect(_importsOf(code), [
        'package:flutter/widgets.dart',
        'package:flutter/material.dart',
      ]);
      expect(
        await _destinationsOf(code),
        ['feed | feed | 1', 'inbox | inbox | 1', 'general | general | 2'],
      );
    });

    test(
        'reads the label of a destination from the texts of the app when '
        'its module gave the localization role the text, and as its English '
        'text otherwise', () async {
      final rendered = await renderTemplate(
        layoutRole,
        data: [
          // Two modules that list the localization role and gave it their
          // labels, one of which both name alike, and a module that does not
          // list it, whose label has no translation.
          _feature('home', ['feed', 'inbox'], translated: true),
          _labels('home', ['feed', 'inbox']),
          _feature('shop', ['feed'], translated: true),
          _labels('shop', ['feed']),
          _feature('plain', ['about']),
        ],
        present: {routerRole, localizationRole},
      );
      final code = rendered.files[LayoutRole.destinationFile]!;
      final declarations = _topLevelOf(code);

      expect(
        declarations['_homeFeedLabel'],
        'String _homeFeedLabel(BuildContext context) => '
        'context.l10n.homeFeedLabel;',
      );
      expect(
        declarations['_homeInboxLabel'],
        'String _homeInboxLabel(BuildContext context) => '
        'context.l10n.homeInboxLabel;',
      );
      // The text of the module of the destination, not the text of that
      // name of another module.
      expect(
        declarations['_shopFeedLabel'],
        'String _shopFeedLabel(BuildContext context) => '
        'context.l10n.shopFeedLabel;',
      );
      expect(
        declarations['_plainAboutLabel'],
        "String _plainAboutLabel(BuildContext context) => 'about';",
      );
      // The file of the texts of the app, once.
      expect(_importsOf(code), [
        'package:flutter/widgets.dart',
        'package:flutter/material.dart',
        'package:my_app/core/l10n/l10n.dart',
      ]);
      // The list is a constant, and the labels follow the language of the
      // context that they are read at.
      expect(
        declarations[LayoutRole.appDestinations],
        startsWith('const List<Destination> appDestinations = ['),
      );
      expect(
        await _destinationsOf(
          code,
          texts: _textsFile([
            'homeFeedLabel',
            'homeInboxLabel',
            'shopFeedLabel',
          ]),
        ),
        [
          'en homeFeedLabel | uk homeFeedLabel | 1',
          'en homeInboxLabel | uk homeInboxLabel | 1',
          'en shopFeedLabel | uk shopFeedLabel | 1',
          'about | about | 1',
        ],
      );
    });

    test(
        'reads no text that the app lacks: the label of a module that gave '
        'the localization role another text is its English text', () async {
      final rendered = await renderTemplate(
        layoutRole,
        data: [
          _feature('home', ['feed', 'inbox'], translated: true),
          // The module gave the role one of its two labels: the rule of the
          // localization role reports the other.
          _labels('home', ['feed']),
        ],
        present: {routerRole, localizationRole},
      );
      final code = rendered.files[LayoutRole.destinationFile]!;

      expect(
        await _destinationsOf(code, texts: _textsFile(['homeFeedLabel'])),
        ['en homeFeedLabel | uk homeFeedLabel | 1', 'inbox | inbox | 1'],
      );
    });

    test('escapes the English text of a label', () async {
      final rendered = await renderTemplate(
        layoutRole,
        data: [
          dataOf(
            routerRole,
            const RoutesData([
              Route(
                '/',
                name: 'cart',
                screen: ScreenRef(
                  'CartScreen',
                  import: ImportRef.app('features/home/cart.dart'),
                ),
                destination: Destination(
                  label: LocalizedText('label', en: r"Today's $5 deals"),
                  icon: _icon,
                ),
              ),
            ]),
          ),
        ],
        present: {routerRole},
      );

      expect(
        await _destinationsOf(rendered.files[LayoutRole.destinationFile]!),
        [r"Today's $5 deals | Today's $5 deals | 1"],
      );
    });

    test('generates an empty list in an app without destinations', () async {
      final rendered = await renderTemplate(
        layoutRole,
        data: [_feature('home', const [])],
        present: {routerRole, localizationRole},
      );
      final code = rendered.files[LayoutRole.destinationFile]!;

      expect(
        _topLevelOf(code).keys,
        ['Destination', LayoutRole.appDestinations],
      );
      expect(_importsOf(code), ['package:flutter/widgets.dart']);
      expect(await _destinationsOf(code), isEmpty);
    });

    test('refuses a label with problems, in every app', () {
      for (final present in <Set<Role>>[
        {routerRole},
        {routerRole, localizationRole},
      ]) {
        expect(
          () => layoutRole.template.render(
            inputOf(
              layoutRole,
              data: [
                dataOf(
                  routerRole,
                  const RoutesData([
                    Route(
                      '/',
                      name: 'a',
                      screen: ScreenRef(
                        'AScreen',
                        import: ImportRef.app('a.dart'),
                      ),
                      destination: Destination(
                        label: LocalizedText('Label', en: 'A'),
                        icon: _icon,
                      ),
                    ),
                  ]),
                ),
              ],
              present: present,
            ),
          ),
          throwsArgumentError,
        );
      }
    });
  });

  test(
      'the note of the template for coding agents names the shell and the '
      'destinations of the role, and the navigation of the router', () async {
    final rendered = await renderTemplate(
      layoutRole,
      data: [
        _feature('home', ['feed']),
      ],
      present: {routerRole},
    );
    final note = agentNoteOf(layoutRole);

    expect(rendered.notes.single.socket, AppEntryRole.agentSections);
    expect(rendered.notes.single.entryKey, 'Layout');
    expect(rendered.notes.single.entryValue, note);
    // The class of a destination with its label, and the list that a new
    // destination goes into.
    expectNamesOfCode(
      note,
      {
        LayoutRole.destinationFile: [
          'Destination',
          'Destination.label',
          LayoutRole.appDestinations,
        ],
      },
      files: rendered.files,
    );
    expect(note.text, contains('`destination.label(context)`'));
    // The strip of the main navigation, which the shell shows on every
    // destination.
    expectNamesOfCode(
      note,
      {
        LayoutRole.stripFile: [LayoutRole.appShellStrip.name],
      },
      files: rendered.files,
    );
    expect(
      note.text,
      contains(
        '`${LayoutRole.appShellStrip.name}` of `${LayoutRole.stripFile}` '
        'shows what other parts of the app give the main navigation',
      ),
    );
    expect(note.text, contains('on every destination'));
    // The navigation of the router role, which the layout requires.
    expectNamesOfCode(
      note,
      {
        RouterRole.navigationFile: [
          'NavLink.go',
          'NavLink.push',
          'NavLink.replace',
        ],
      },
      files: (await renderTemplate(routerRole)).files,
    );
    // Where the router creates the shell is up to its provider: the role
    // guarantees only the function that creates the router in that file.
    expect(note.text, isNot(contains(RouterRole.appRouterFactoryFile)));
    // The shell of the provider, as the role requires it.
    for (final name in [
      LayoutRole.appShell.name,
      ...LayoutRole.appShell.namedParameters,
    ]) {
      expect(note.text, contains('`$name`'), reason: name);
    }
    expect(
      note.text,
      contains(
        'with its `destinations`, `currentIndex`, `onSelect` and `body`,',
      ),
    );
  });

  group('ShellStrip', () {
    test('names a widget of a file of the app', () {
      expect(_banner.file, _bannerPath);
      expect(_banner.problems(), isEmpty);
      expect('$_banner', 'strip Banner');
    });

    test('is a widget of the app, not of a package or of dart:core', () {
      const ofPackage = ShellStrip(
        widget: TypeRef(
          'AdWidget',
          import: ImportRef('package:ads/ads.dart'),
        ),
      );
      const withoutImport = ShellStrip(widget: TypeRef('Banner'));
      const outside = 'must be a class of a file of the app, imported with '
          'ImportRef.app.';

      expect(ofPackage.file, isNull);
      expect(
        ofPackage.problems(),
        ['The widget AdWidget of a strip $outside'],
      );
      expect(withoutImport.file, isNull);
      expect(
        withoutImport.problems(),
        ['The widget Banner of a strip $outside'],
      );
    });

    test('reports the problems of its reference', () {
      const strip = ShellStrip(
        widget: TypeRef('_Banner', import: _bannerFile),
      );

      expect(
        strip.problems(),
        ['The type "_Banner" is not a public Dart type name.'],
      );
    });
  });

  group('the strip of the main navigation', () {
    test(
        'is a class of the template, which every app with the role has, '
        'created as a constant', () {
      expect(LayoutRole.stripFile, 'lib/core/layout/shell_strip.dart');
      expect(LayoutRole.appShellStrip.name, 'AppShellStrip');
      expect(LayoutRole.appShellStrip.path, LayoutRole.stripFile);
      expect(LayoutRole.appShellStrip.constConstructor, isTrue);
      expect(LayoutRole.appShellStrip.namedParameters, isEmpty);
      expect(
        layoutRole.interface.files,
        [LayoutRole.destinationFile, LayoutRole.stripFile],
      );
    });

    test('takes strips as the data of the role', () {
      expect(layoutRole.accepts(_banner), isTrue);
      expect(layoutRole.accepts(const RoutesData([])), isFalse);
    });

    test('has a module rule and two structural rules', () {
      expect(
        [for (final rule in layoutRole.moduleRules) rule.id],
        ['layout.strips'],
      );
      expect(
        layoutRole.moduleRules.single.description,
        'The widget of each strip of a module is a class of a file of the '
        'app that the bricks of the module generate.',
      );
      expect(
        [for (final rule in layoutRole.structuralRules) rule.id],
        ['layout.strip_shown', 'layout.strip_widgets'],
      );
      const shown = 'The files of the provider of the role create '
          'AppShellStrip of lib/core/layout/shell_strip.dart.';
      const widgets = 'The widget of every strip is a class in a file of the '
          'contributor of the strip, with a const unnamed constructor that '
          'requires no arguments.';
      expect(
        [for (final rule in layoutRole.structuralRules) rule.description],
        [shown, widgets],
      );
    });

    test(
        'has the strips in the order of the data of the role: those of the '
        'modules, and then those of the templates of roles', () {
      final input = inputOf(
        layoutRole,
        data: [
          dataOf(layoutRole, _notice, module: 'news'),
          dataOf(layoutRole, _newsBanner, module: 'news'),
          _stripOfRole(_banner, _adsRole),
        ],
        present: {routerRole},
      );

      expect(layoutRole.stripsIn(input), [_notice, _newsBanner, _banner]);
    });

    test('reads the strips for a role that uses the layout', () {
      final reader = TestRole<NoDsl>('reader', uses: {layoutRole});
      final input = reader.hookInput(
        RoleHookRequest(
          data: [dataOf(layoutRole, _notice, module: 'news')],
          presentRoles: {reader, layoutRole, routerRole},
          context: testContext,
        ),
      );

      expect(layoutRole.stripsIn(input), [_notice]);
    });
  });

  group('the template renders the strip', () {
    test('as nothing in an app without strips', () async {
      final rendered = await renderTemplate(layoutRole, present: {routerRole});
      final code = rendered.files[LayoutRole.stripFile]!;

      expect(
        rendered.files.keys,
        [LayoutRole.destinationFile, LayoutRole.stripFile],
      );
      expect(_importsOf(code), ['package:flutter/widgets.dart']);
      expect(_topLevelOf(code).keys, [LayoutRole.appShellStrip.name]);
      expect(
        code,
        contains('Widget build(BuildContext context) => '
            'const SizedBox.shrink();'),
      );
      expect(await _stripOf(code), 'SizedBox.shrink()');
    });

    test(
        'as a column of the widgets of the strips, each through an import of '
        'its file with a prefix of its own, in the order of the role',
        () async {
      final rendered = await renderTemplate(
        layoutRole,
        data: [
          dataOf(layoutRole, _notice, module: 'news'),
          dataOf(layoutRole, _newsBanner, module: 'news'),
          _stripOfRole(_banner, _adsRole),
        ],
        present: {routerRole},
      );
      final code = rendered.files[LayoutRole.stripFile]!;

      // Two classes Banner of two files, and the file of the notice once,
      // with the prefix of the first strip.
      expect(_importsOf(code), [
        'package:flutter/widgets.dart',
        'package:my_app/core/ads/banner.dart',
        'package:my_app/features/news/notice.dart',
      ]);
      expect(code, contains("notice.dart' as strip0;"));
      expect(code, contains("banner.dart' as strip1;"));
      expect(
        code,
        contains(
          'Widget build(BuildContext context) => const Column(\n'
          '        mainAxisSize: MainAxisSize.min,\n'
          '        crossAxisAlignment: CrossAxisAlignment.stretch,\n'
          '        children: [\n'
          '          strip0.Notice(),\n'
          '          strip0.Banner(),\n'
          '          strip1.Banner(),\n'
          '        ],\n'
          '      );',
        ),
      );
      expect(
        await _stripOf(
          code,
          widgets: {
            _noticePath: _stripWidgetFile(_noticePath, 'Notice') +
                _stripWidgetFile(_noticePath, 'Banner').replaceFirst(
                  "import 'package:flutter/widgets.dart';\n",
                  '',
                ),
            _bannerPath: _stripWidgetFile(_bannerPath, 'Banner'),
          },
        ),
        'Column(min, stretch, Notice of $_noticePath, '
        'Banner of $_noticePath, Banner of $_bannerPath)',
      );
    });

    test('refuses a strip with problems', () {
      expect(
        () => layoutRole.template.render(
          inputOf(
            layoutRole,
            data: [
              dataOf(layoutRole, const ShellStrip(widget: TypeRef('Banner'))),
            ],
            present: {routerRole},
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('the template checks the strips', () {
    test('accepts the strips of modules and of the templates of roles', () {
      expect(
        layoutRole.template.validate(
          inputOf(
            layoutRole,
            data: [
              dataOf(layoutRole, _notice, module: 'news'),
              _stripOfRole(_banner, _adsRole),
            ],
            present: {routerRole},
          ),
        ),
        isEmpty,
      );
    });

    test(
        'reports the problems of a strip of the template of a role, with the '
        'template, and leaves those of a module to the module rule', () {
      const outside = ShellStrip(
        widget: TypeRef('Banner', import: ImportRef('package:ads/ads.dart')),
      );
      final issues = layoutRole.template.validate(
        inputOf(
          layoutRole,
          data: [
            dataOf(layoutRole, outside, module: 'news'),
            _stripOfRole(outside, _adsRole),
          ],
          present: {routerRole},
        ),
      );

      expect(
        [for (final issue in issues) (issue.message, issue.origin)],
        [
          for (final problem in outside.problems())
            (problem, RoleTemplateOrigin(_adsRole)),
        ],
      );
    });
  });

  group('the module rule layout.strips', () {
    test('accepts a strip whose file the bricks of the module generate', () {
      expect(
        _moduleIssues(_feeder, [
          _brick([_noticePath]),
          layoutRole.data(_notice),
        ]),
        isEmpty,
      );
    });

    test('reports a strip whose file the bricks of the module do not generate',
        () {
      final issue = _moduleIssues(_feeder, [
        _brick([_bannerPath]),
        layoutRole.data(_notice),
      ]).single;

      expect(
        issue.message,
        'The widget Notice of a strip is in $_noticePath, which the bricks of '
        'the module do not generate.',
      );
      expect(
        issue.hint,
        'Generate the file in a brick of the module, in every app with the '
        'module.',
      );
      expect(issue.origin, ModuleOrigin(_feeder.id));
      expect(issue.path, _noticePath);
    });

    test('reports a strip with problems, and only those', () {
      const outside = ShellStrip(widget: TypeRef('Banner'));

      expect(
        [
          for (final issue in _moduleIssues(_feeder, [
            layoutRole.data(outside),
          ]))
            (issue.message, issue.origin),
        ],
        [
          for (final problem in outside.problems())
            (problem, ModuleOrigin(_feeder.id)),
        ],
      );
    });
  });

  group('the structural rule layout.strip_widgets', () {
    const news = ModuleOrigin(ModuleId('news'));

    test('accepts a class with a const constructor without arguments', () {
      expect(
        _structureIssues(
          [dataOf(layoutRole, _notice, module: 'news')],
          files: [_widgetFile(_noticePath, 'Notice')],
          owners: {_noticePath: news},
        ),
        isEmpty,
      );
      // A file that no contributor owns is checked all the same.
      expect(
        _structureIssues(
          [dataOf(layoutRole, _notice, module: 'news')],
          files: [_widgetFile(_noticePath, 'Notice', isConst: false)],
        ).single.message,
        contains('must have a const unnamed constructor'),
      );
    });

    test(
        'reports a missing class, one that is no constant and one that '
        'requires arguments', () {
      String messageOf(DartFileIndex file) => _structureIssues(
            [dataOf(layoutRole, _notice, module: 'news')],
            files: [file],
            owners: {_noticePath: news},
          ).single.message;

      expect(
        messageOf(_widgetFile(_noticePath, 'Banner')),
        contains('class Notice'),
      );
      expect(
        messageOf(_widgetFile(_noticePath, 'Notice', isConst: false)),
        contains('must have a const unnamed constructor'),
      );
      expect(
        messageOf(
          _widgetFile(
            _noticePath,
            'Notice',
            parameters: const [
              IndexedParameter('text', kind: ParameterKind.requiredNamed),
            ],
          ),
        ),
        contains('text'),
      );
      final issue = _structureIssues(
        [dataOf(layoutRole, _notice, module: 'news')],
        files: [_widgetFile(_noticePath, 'Notice', isConst: false)],
        owners: {_noticePath: news},
      ).single;
      expect(issue.origin, news);
      expect(issue.path, _noticePath);
      expect(
        issue.hint,
        'The main navigation knows nothing of the widget of a strip but its '
        'class, so the widget requires no arguments and can be a constant.',
      );
    });

    test('reports a widget in a file of another contributor', () {
      final issue = _structureIssues(
        [dataOf(layoutRole, _notice, module: 'news')],
        files: [_widgetFile(_noticePath, 'Notice')],
        owners: {_noticePath: const ModuleOrigin(ModuleId('other'))},
      ).single;

      expect(
        issue.message,
        'The widget Notice of a strip of news is in $_noticePath, a file of '
        'other; a strip shows a widget of its own contributor.',
      );
      expect(issue.origin, news);
    });

    test('leaves a widget outside the app to the other rules', () {
      expect(
        _structureIssues(
          [dataOf(layoutRole, const ShellStrip(widget: TypeRef('Banner')))],
          files: const [],
        ),
        isEmpty,
      );
    });
  });

  group('the structural rule layout.strip_shown', () {
    const tabs = ModuleOrigin(ModuleId('tabs'));

    /// The issues of the rule where the layout of the tests generates
    /// [files], or, without [withProvider], a module that provides
    /// nothing.
    List<SmfIssue> check(
      List<DartFileIndex> files, {
      bool withProvider = true,
    }) =>
        [
          for (final issue in _structureIssues(
            const [],
            files: files,
            owners: {for (final file in files) file.path: tabs},
            modules: [
              if (withProvider)
                _layout
              else
                const ModuleDescriptor(
                  id: ModuleId('tabs'),
                  description: 'Tabs',
                  kind: ModuleKinds.feature,
                ),
            ],
          ))
            if (issue.message.contains('does not show the strip')) issue,
        ];

    test('accepts a provider whose file creates the strip', () {
      expect(
        check([
          const DartFileIndex(
            path: LayoutRole.appShellFile,
            imports: [IndexedImport('shell_strip.dart')],
            invocations: [IndexedInvocation('AppShellStrip')],
          ),
        ]),
        isEmpty,
      );
      // With a prefix, in another of its files.
      expect(
        check([
          const DartFileIndex(path: LayoutRole.appShellFile),
          const DartFileIndex(
            path: 'lib/core/layout/bar.dart',
            imports: [IndexedImport('shell_strip.dart', prefix: 'strip')],
            invocations: [
              IndexedInvocation('AppShellStrip', target: 'strip'),
            ],
          ),
        ]),
        isEmpty,
      );
    });

    test('reports a provider whose files do not create the strip', () {
      // Files of another module and of the template of the role that create
      // the strip, which the provider does not show.
      const creates = [IndexedInvocation('AppShellStrip')];
      const imports = [IndexedImport('shell_strip.dart')];
      final others = _structureIssues(
        const [],
        files: const [
          DartFileIndex(path: LayoutRole.appShellFile),
          DartFileIndex(
            path: 'lib/features/news/news.dart',
            imports: [IndexedImport('../../core/layout/shell_strip.dart')],
            invocations: creates,
          ),
          DartFileIndex(
            path: 'lib/core/layout/strip_host.dart',
            imports: imports,
            invocations: creates,
          ),
        ],
        owners: {
          LayoutRole.appShellFile: tabs,
          'lib/features/news/news.dart': const ModuleOrigin(ModuleId('news')),
          'lib/core/layout/strip_host.dart': const RoleTemplateOrigin(
            layoutRole,
          ),
        },
        modules: const [_layout, _feeder],
      );
      expect(
        [for (final issue in others) issue.message],
        [contains('does not show the strip')],
      );

      final issue = check([
        // A class of its own with the name of the strip.
        const DartFileIndex(
          path: LayoutRole.appShellFile,
          invocations: [IndexedInvocation('AppShellStrip')],
        ),
      ]).single;

      expect(
        issue.message,
        'The provider of the layout role does not show the strip of the main '
        'navigation: none of its files creates AppShellStrip of '
        'lib/core/layout/shell_strip.dart.',
      );
      expect(
        issue.hint,
        'The shell shows const AppShellStrip() on every destination, below '
        'the screen of the destination and above its bar.',
      );
      expect(issue.origin, tabs);
      expect(issue.path, LayoutRole.appShellFile);
    });

    test('checks nothing without a provider', () {
      expect(
        check(
          const [DartFileIndex(path: LayoutRole.appShellFile)],
          withProvider: false,
        ),
        isEmpty,
      );
    });
  });
}
