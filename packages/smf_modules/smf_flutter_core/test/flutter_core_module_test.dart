import 'dart:convert';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_flutter_core/bundles/flutter_core_bundle.dart';
import 'package:smf_flutter_core/bundles/flutter_core_fallback_bundle.dart';
import 'package:smf_flutter_core/smf_flutter_core.dart';
import 'package:smf_flutter_core/src/agents.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'support.dart';

/// The method `build` of the class [name] in [text], the text of a Dart
/// file.
MethodDeclaration _buildOf(String name, String text) =>
    parseString(content: text)
        .unit
        .declarations
        .whereType<ClassDeclaration>()
        .singleWhere(
          (declaration) => declaration.namePart.typeName.lexeme == name,
        )
        .body
        .members
        .whereType<MethodDeclaration>()
        .singleWhere((method) => method.name.lexeme == 'build');

/// The method `build` of the class `App` in [text], the text of
/// `lib/app.dart`.
MethodDeclaration _buildOfApp(String text) => _buildOf('App', text);

/// The path of the fallback start screen.
const String _screenFile = AppEntryRole.fallbackStartScreenFile;

/// The path of the widget test of the fallback start screen.
const _screenTestFile = 'test/core/app/fallback_start_screen_test.dart';

/// What `FallbackStartScreen` builds in [text], the text of its file, as
/// written.
String _builtByScreen(String text) {
  final build = _buildOf(AppEntryRole.fallbackStartScreen.name, text);
  return (build.body as ExpressionFunctionBody).expression.toSource();
}

/// The initializer of the top-level constant [name] in [text], the text of
/// a Dart file, as written.
String _constantOf(String name, String text) => [
      for (final declaration in parseString(content: text).unit.declarations)
        if (declaration is TopLevelVariableDeclaration)
          for (final variable in declaration.variables.variables)
            if (variable.name.lexeme == name) variable.initializer!.toSource(),
    ].single;

/// The first argument of each call of [name] in [text], the text of a
/// Dart file, as written and in the order of the file.
List<String> _firstArgumentsOf(String name, String text) {
  final arguments = <String>[];
  parseString(content: text).unit.accept(_CallVisitor(name, arguments));
  return arguments;
}

/// The first argument of each `Text` that [text], the text of a Dart file,
/// creates, as written and in the order of the file.
List<String> _shownTextsOf(String text) => _firstArgumentsOf('Text', text);

final class _CallVisitor extends RecursiveAstVisitor<void> {
  _CallVisitor(this.name, this.arguments);

  final String name;
  final List<String> arguments;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    // Without resolved types, the parser reads `Text(...)` as a call too.
    if (node.methodName.name == name) {
      arguments.add(node.argumentList.arguments.first.toSource());
    }
    super.visitMethodInvocation(node);
  }
}

/// The context of an app named [appName].
ModuleContext _contextOf(String appName) => ModuleContext(
      appName: appName,
      orgName: ContractHarness.defaultContext.orgName,
      appIdentity: ContractHarness.defaultContext.appIdentity,
    );

/// The widget that `main()` passes to `runApp()` in [text], the text of
/// `lib/main.dart`, as written.
String _runAppArgumentOf(String text) {
  final main = parseString(content: text)
      .unit
      .declarations
      .whereType<FunctionDeclaration>()
      .singleWhere((function) => function.name.lexeme == 'main');
  final body = main.functionExpression.body as BlockFunctionBody;
  return [
    for (final statement in body.block.statements)
      if (statement
          case ExpressionStatement(
            expression: MethodInvocation(
              methodName: SimpleIdentifier(name: 'runApp'),
              :final argumentList,
            ),
          ))
        argumentList.arguments.single.toSource(),
  ].single;
}

/// The named arguments of [call] in their order, each as `name: expression`
/// with the expression as written.
List<String> _namedOf(MethodInvocation call) => [
      for (final argument in call.argumentList.arguments)
        if (argument case NamedArgument(:final name, :final argumentExpression))
          '${name.lexeme}: ${argumentExpression.toSource()}',
    ];

/// A module that gives the root of the app every argument that the app
/// entry role takes from the modules.
final class _RootArgumentsModule extends SmfModule {
  const _RootArgumentsModule();

  static const id = ModuleId('root_arguments');

  /// An expression for each argument, or for an item of its list.
  static const arguments = {
    'theme': 'ThemeData.light()',
    'darkTheme': 'ThemeData.dark()',
    'themeMode': 'ThemeMode.system',
    'locale': "const Locale('en')",
    'localizationsDelegates': 'DefaultMaterialLocalizations.delegate',
    'supportedLocales': "const Locale('en')",
  };

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Every argument of the root of the app',
        kind: ModuleKinds.infrastructure,
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        for (final MapEntry(key: name, value: expression) in arguments.entries)
          SocketContribution.arg(
            AppEntryRole.appArgs,
            name,
            Fragment(
              expression,
              imports: const [ImportRef('package:flutter/material.dart')],
            ),
          ),
      ];
}

/// A module that wraps the root of the app in a widget. Its id comes before
/// the name of the template of the app entry role, `role:app_entry`, by
/// which the root wrappers of contributors without an order are sorted.
final class _BannerModule extends SmfModule {
  const _BannerModule({required this.requires});

  static const id = ModuleId('banner');

  /// The roles that the module requires.
  final Set<Role> requires;

  @override
  ModuleDescriptor get descriptor => ModuleDescriptor(
        id: id,
        description: 'A widget around the root of the app',
        kind: ModuleKinds.infrastructure,
        requires: requires,
      );

  @override
  List<Contribution> contribute(ModuleContext context) => const [
        SocketContribution.wrap(
          AppEntryRole.rootWrappers,
          Fragment.wrap(
            'RepaintBoundary(child: ',
            ')',
            imports: [ImportRef('package:flutter/widgets.dart')],
          ),
        ),
      ];
}

void main() {
  const module = FlutterCoreModule();

  group('FlutterCoreModule', () {
    test(
        'is the scaffold that provides the app entry, and uses a router and '
        'the texts of the app', () {
      final descriptor = module.descriptor;

      expect(descriptor.id, FlutterCoreModule.id);
      expect(descriptor.kind, ModuleKinds.scaffold);
      expect(descriptor.provides, {appEntryRole});
      expect(descriptor.uses, {routerRole, localizationRole});
      expect(descriptor.dependsOn, isEmpty);
      expect(descriptor.requires, isEmpty);
    });

    test(
        'contributes the fallback start screen and its texts only to an app '
        'that no route starts, and the rest of the app to every app', () {
      final contributions = module.contribute(ContractHarness.defaultContext);
      final bricks = {
        for (final brick in contributions.whereType<BrickContribution>())
          brick.bundle.name: brick.whenChosen,
      };

      expect(bricks, {
        'flutter_core': isEmpty,
        'flutter_core_fallback': {RouterRole.noStartRoute},
      });
      expect(
        [
          for (final data in contributions.whereType<RoleData<Object>>())
            if (data.role == localizationRole) data.whenChosen,
        ],
        [
          {RouterRole.noStartRoute},
        ],
      );
    });

    test('forms a valid registry on its own and with other modules', () {
      expect(ModuleRegistry.problemsOf(const [module]), isEmpty);
      expect(ModuleRegistry.problemsOf(testRegistry().modules), isEmpty);
    });

    test('names the Android and iOS projects after the app', () {
      final brick = module
          .contribute(ContractHarness.defaultContext)
          .whereType<BrickContribution>()
          .firstWhere((brick) => brick.bundle == flutterCoreBundle);

      expect(
        {
          for (final MapEntry(key: name, :value) in brick.vars.entries)
            if (name.startsWith('android_') || name.startsWith('ios_'))
              name: value,
        },
        {
          'android_namespace': 'com.example.contract_app',
          'android_application_id': 'com.example.contract_app',
          'android_package_path': 'com/example/contract_app',
          'ios_bundle_id': 'com.example.contract-app',
        },
      );
    });

    // The cell of the app on the fallback start screen, like that of an
    // element of the periodic table.
    for (final (name, symbol, number, why) in [
      ('my_app', 'Ma', 5, 'the first letters of its first two words'),
      ('my_first_app', 'Mf', 10, 'the first letters of its first two words'),
      ('counter', 'Co', 7, 'the first two letters of its one word'),
      ('a', 'A', 1, 'its one letter'),
      ('app_2048', 'A2', 7, 'a digit that starts its second word'),
      ('b2', 'B2', 2, 'a digit as the second letter of its one word'),
    ]) {
      test(
          'gives the app $name the symbol $symbol, $why, and the number '
          '$number, the count of its letters and digits', () {
        final brick = module
            .contribute(_contextOf(name))
            .whereType<BrickContribution>()
            .firstWhere((brick) => brick.bundle == flutterCoreFallbackBundle);

        expect(brick.vars['app_symbol'], symbol);
        expect(brick.vars['app_number'], number);
      });
    }
  });

  group('the contract harness', () {
    late List<ContractResult> results;

    setUpAll(() async {
      results = await ContractHarness(testRegistry()).checkAll();
    });

    test(
        'builds the app with and without a router, each with and without '
        'the texts of the app, and an app that a route starts', () {
      expect(
        results.map((result) => result.contractCase.name),
        containsAll([
          'flutter_core with router, localization',
          'flutter_core with router',
          'flutter_core with localization',
          'flutter_core',
          TestStartModule.id.value,
        ]),
      );
    });

    test('finds no errors in any app, rendered code included', () {
      for (final result in results) {
        expect(
          result.errors.map((issue) => '$issue'),
          isEmpty,
          reason: '${result.contractCase}',
        );
        expect(result.app, isNotNull, reason: '${result.contractCase}');
      }
    });
  });

  group('an app of flutter_core alone', () {
    late RenderedApp app;
    late Map<String, String> texts;

    setUpAll(() async {
      final result = await renderedApp(const [FlutterCoreModule.id]);
      app = result.app!;
      texts = app.texts;
    });

    test('has the Dart entry point, the root widget and a widget test', () {
      expect(
        texts.keys,
        containsAll(const [
          'lib/main.dart',
          'lib/bootstrap.dart',
          'lib/app.dart',
          'lib/core/app/fallback_start_screen.dart',
          'test/core/app/fallback_start_screen_test.dart',
          'analysis_options.yaml',
          'pubspec.yaml',
          'README.md',
          '.gitignore',
          '.metadata',
        ]),
      );
    });

    test(
        'keeps out of git what flutter create keeps out, and leaves out the '
        'line of the patterns of the modules, which it has none of', () {
      final tag = '{{{${AppEntryRole.gitignore.tag}}}}';
      final template = utf8.decode(
        base64.decode(
          flutterCoreBundle.files
              .singleWhere((file) => file.path == AppEntryRole.gitignoreFile)
              .data,
        ),
      );

      // The tag stands alone on the last line, after the lines of flutter
      // create.
      expect(template, endsWith('\n/android/app/release\n$tag\n'));
      expect(
        texts[AppEntryRole.gitignoreFile],
        template.replaceFirst('$tag\n', ''),
      );
    });

    test(
        'runs the app after bootstrap() without wrappers, and shows the '
        'screen of a failed start when bootstrap() throws', () {
      final unit = parseString(content: texts['lib/main.dart']!).unit;
      final main = unit.declarations
          .whereType<FunctionDeclaration>()
          .singleWhere((function) => function.name.lexeme == 'main');
      final body = main.functionExpression.body as BlockFunctionBody;
      final [initialize, start, run] = body.block.statements;
      final TryStatement(
        body: tried,
        catchClauses: [clause],
        :finallyBlock,
      ) = start as TryStatement;

      expect(
        [
          for (final directive in unit.directives.whereType<ImportDirective>())
            directive.uri.stringValue,
        ],
        contains('core/app/failed_start.dart'),
      );
      expect(
        initialize.toSource(),
        'WidgetsFlutterBinding.ensureInitialized();',
      );
      expect(
        [for (final statement in tried.statements) statement.toSource()],
        ['await bootstrap();'],
      );
      expect(clause.exceptionType?.toSource(), 'Object');
      expect(
        [
          clause.exceptionParameter?.name.lexeme,
          clause.stackTraceParameter?.name.lexeme,
        ],
        ['error', 'stackTrace'],
      );
      // Once the screen shows, main() runs no root of the app over it.
      expect(
        [for (final statement in clause.body.statements) statement.toSource()],
        ['showFailedStart(error, stackTrace);', 'return;'],
      );
      expect(finallyBlock, isNull);
      // The template of the role puts its widget of less motion around the
      // root.
      expect(
        run.toSource(),
        'runApp(ReducedMotion(child: const App()));',
      );
    });

    test('has an empty bootstrap() without imports', () {
      final bootstrap = texts['lib/bootstrap.dart']!;

      expect(bootstrap, contains('Future<void> bootstrap() async {'));
      expect(bootstrap, isNot(contains('import ')));
    });

    test('shows the fallback start screen in a MaterialApp', () {
      final app = texts['lib/app.dart']!;

      expect(app, contains("import 'core/app/fallback_start_screen.dart';"));
      expect(app, isNot(contains('app_router.dart')));
      expect(app, contains('MaterialApp(\n'));
      expect(app, contains("title: 'Contract App',"));
      expect(app, contains('home: const FallbackStartScreen(),'));
      expect(app, isNot(contains('routerConfig')));
    });

    test(
        'tells the system around every route which icons of the status bar '
        'suit the theme, as the template of the role has it, so no screen '
        'tells it itself', () {
      final app = texts['lib/app.dart']!;
      final root = (_buildOfApp(app).body as ExpressionFunctionBody).expression
          as MethodInvocation;

      // The builder of the root, around the content of every route: the
      // widget of the template of the app entry role, which reads the theme
      // below the root, with a context of its own.
      expect(
        _namedOf(root).singleWhere((named) => named.startsWith('builder: ')),
        'builder: (context, child) => StatusBarIcons(child: child!)',
      );
      expect(
        app,
        contains(
          "import 'package:contract_app/core/app/status_bar_icons.dart';",
        ),
      );
      expect(
        texts[AppEntryRole.statusBarIconsFile],
        contains('class StatusBarIcons extends StatelessWidget'),
      );
      // The fallback start screen has no app bar, and leaves the status bar
      // to the root.
      final screen = texts[_screenFile]!;
      expect(screen, isNot(contains('AnnotatedRegion')));
      expect(screen, isNot(contains('SystemUiOverlayStyle')));
    });

    test(
        'shows on the fallback start screen the cell of the app, its name, '
        'the hint and the path of the file of the screen', () {
      final screen = texts[_screenFile]!;

      // The number and the symbol of contract_app, then the name of the
      // app, the hint that the view was given, what it says once the path
      // is copied, and the path.
      expect(_shownTextsOf(screen), [
        "'11'",
        "'Ca'",
        "'Contract App'",
        'hint',
        r"'$copied: $_file'",
        '_file',
      ]);
      // The path that a tap copies is the one of the file itself.
      expect(_constantOf('_file', screen), "'$_screenFile'");
      final index = DartFileIndexer.index(_screenFile, screen);
      expect(
        index.declaration(AppEntryRole.fallbackStartScreen.name)?.kind,
        DeclarationKind.classType,
      );
      expect(index.invocationsOf('setData').single.target, 'Clipboard');
    });

    test('has the texts of the fallback start screen in English', () {
      final screen = texts[_screenFile]!;

      // A constant, since the app has no texts to read them from.
      expect(
        _builtByScreen(screen),
        "const FallbackStartView(hint: 'No start screen yet. Add a feature "
        "with a route, or replace this screen.', copied: 'Copied')",
      );
      expect(
        DartFileIndexer.index(_screenFile, screen).imports.map(
              (import) => import.uri,
            ),
        ['package:flutter/material.dart', 'package:flutter/services.dart'],
      );
    });

    test(
        'tests the view of the fallback start screen with texts of the '
        'test, by the name of the app and the path of the file', () {
      final test = texts[_screenTestFile]!;
      final index = DartFileIndexer.index(_screenTestFile, test);

      expect(index.imports.map((import) => import.uri), [
        'package:flutter/material.dart',
        'package:flutter/services.dart',
        'package:flutter_test/flutter_test.dart',
        'package:contract_app/core/app/fallback_start_screen.dart',
      ]);
      expect(_constantOf('_file', test), "'$_screenFile'");
      // It finds the name of the app by what a screen reader reads, where
      // the number of the cell is not, and the symbol of the cell by its
      // text.
      expect(
        _firstArgumentsOf('bySemanticsLabel', test),
        ["'11'", "'Contract App'"],
      );
      expect(_firstArgumentsOf('text', test), contains("'Ca'"));
      // It shows the view, which takes its texts, and not the screen, which
      // reads them.
      expect(
        index.invocationsOf('FallbackStartView').single.namedArguments,
        ['hint', 'copied'],
      );
      expect(
        index.invocationsOf(AppEntryRole.fallbackStartScreen.name),
        isEmpty,
      );
    });

    test('depends on Flutter 3.44 and the lints of a new Flutter app', () {
      final pubspec = loadYaml(texts['pubspec.yaml']!) as YamlMap;

      expect(pubspec['name'], 'contract_app');
      expect(pubspec['publish_to'], 'none');
      expect(pubspec['environment'], {
        'sdk': '^3.12.0',
        'flutter': '>=3.44.0',
      });
      expect(pubspec['dependencies'], {
        'flutter': {'sdk': 'flutter'},
      });
      expect(pubspec['dev_dependencies'], {
        'flutter_test': {'sdk': 'flutter'},
        'flutter_lints': '^6.0.0',
      });
      expect(pubspec['flutter'], {
        'default-flavor': AppEntryRole.defaultFlavor.name,
        'uses-material-design': true,
      });
    });

    test(
        'analyzes the app with the lints of a new Flutter app, without what '
        'the Flutter tools write and without the native projects', () {
      final options = loadYaml(texts['analysis_options.yaml']!) as YamlMap;

      // On macOS, Flutter copies into build/ the Swift packages of plugins
      // that depend on other plugins, with their examples.
      expect(options, {
        'include': 'package:flutter_lints/flutter.yaml',
        'analyzer': {
          'exclude': ['build/**', 'android/**', 'ios/**'],
        },
      });
      // Flutter 3.50 writes these excludes into a new app, and adds each that
      // an app lacks at its first flutter pub get or analyze: build/** and
      // the directory of each platform that the app has.
      final platforms = {
        for (final path in texts.keys)
          if (RegExp('^(android|ios|web|windows|macos|linux)/').firstMatch(path)
              case final match?)
            '${match[1]}/**',
      };
      expect(
        (options['analyzer'] as YamlMap)['exclude'],
        containsAll({'build/**', ...platforms}),
        reason: 'Flutter 3.50 adds an exclude that the file lacks at the '
            'first flutter pub get, so a new app would have a change in git '
            'before its developer changed anything.',
      );
    });

    test(
        'names the app, and Say My Frame as what generated it, in a README '
        'whose sections are the two on the flavors, and those on the signing '
        'and on a start-up that fails', () {
      expect(
        texts['README.md'],
        startsWith(
          '# contract_app\n'
          '\n'
          'A new Flutter project.\n'
          '\n'
          '${AppEntryRole.generatedWith}\n'
          '\n'
          '## ${AppEntryRole.flavorsHeading}\n',
        ),
      );
      expect(
        RegExp(r'^## (.+)$', multiLine: true)
            .allMatches(texts['README.md']!)
            .map((match) => match[1]),
        [
          AppEntryRole.flavorsHeading,
          AppEntryRole.flavorProjectsHeading,
          // The sections of the template of the role on the signing and on a
          // start-up that fails.
          AppEntryRole.signingHeading,
          AppEntryRole.failedStartHeading,
        ],
      );
    });

    test(
        'has the guide for coding agents of the app entry role, with the '
        'section of the role', () {
      final guide = app.files[AppEntryRole.agentsFile]!;

      // The template of the role generates the guide, whichever module
      // provides the role.
      expect(guide.owner, const RoleTemplateOrigin(appEntryRole));
      expect(
        app.files[AppEntryRole.claudeFile]!.owner,
        const RoleTemplateOrigin(appEntryRole),
      );
      expect(texts[AppEntryRole.claudeFile], '@AGENTS.md\n');
      expect(guide.text, startsWith('# AGENTS.md\n\n'));
      expect(
        RegExp(r'^## (.+)$', multiLine: true)
            .allMatches(guide.text)
            .map((heading) => heading[1]),
        [appEntryRole.description],
      );
    });

    test(
        'adds its note to the section of the app entry in the guide, after '
        'that of the role', () {
      final notes = app.entriesOf(AppEntryRole.agentSections);

      // The socket takes its contributors by their ids.
      expect(
        [
          for (final (origin, heading, note) in notes)
            (origin, heading, note.isOfRole),
        ],
        [
          (
            const ModuleOrigin(FlutterCoreModule.id),
            appEntryRole.description,
            false,
          ),
          (
            const RoleTemplateOrigin(appEntryRole),
            appEntryRole.description,
            true,
          ),
        ],
      );
      expect(notes.first.$3, AgentNote(agentNote));
      // The section has what the role says first, then the note of the
      // module.
      expect(
        texts[AppEntryRole.agentsFile],
        endsWith('\n\n${notes.last.$3.text}\n\n${agentNote.trim()}\n'),
      );
    });

    test(
        'names in its note the root widget, the tests and the platforms that '
        'the app has', () {
      // The root widget, which creates the one MaterialApp of lib/.
      const root = 'lib/app.dart';
      final creating = [
        for (final MapEntry(key: path, value: text) in texts.entries)
          if (path.startsWith('lib/') && path.endsWith('.dart'))
            for (final call in DartFileIndexer.index(path, text).invocations)
              if (call.name == 'MaterialApp') path,
      ];
      // And the screen of a failed start of the template of the role, which
      // the note names too.
      expect(creating, [AppEntryRole.failedStartFile, root]..sort());
      expect(
        DartFileIndexer.index(root, texts[root]!).declaration('App')?.kind,
        DeclarationKind.classType,
      );
      // The test of a file of lib/ has its path in test/.
      final tests = texts.keys.where((path) => path.startsWith('test/'));
      expect(tests, isNotEmpty);
      for (final path in tests) {
        final tested = path
            .replaceFirst('test/', 'lib/')
            .replaceFirst(RegExp(r'_test\.dart$'), '.dart');
        expect(texts.keys, contains(tested), reason: path);
      }
      // Android and iOS, and no other platform.
      expect(
        {
          for (final path in app.files.keys)
            if (path.contains('/')) path.split('/').first,
        },
        {'android', 'ios', 'lib', 'test'},
      );
      for (final given in [
        '`lib/app.dart`',
        '`App`',
        '`MaterialApp`',
        '`${AppEntryRole.failedStartApp.name}`',
        '`lib/<path>.dart`',
        '`test/<path>_test.dart`',
        '`android/`',
        '`ios/`',
      ]) {
        expect(agentNote, contains(given), reason: given);
      }
    });

    test(
        'names in its note the entitlements of the iOS app, which every '
        'build configuration of the app target signs with', () {
      const path = AppEntryRole.iosEntitlementsFile;

      expect(agentNote, contains('`$path`'));
      expect(texts.keys, contains(path));
      // The file is the provider's, and each of the twelve build
      // configurations of the app target signs with it.
      expect(app.files[path]!.owner, const ModuleOrigin(FlutterCoreModule.id));
      expect(
        'CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;'
            .allMatches(texts[AppEntryRole.xcodeProjectFile]!),
        hasLength(12),
      );
    });

    test(
        'names in its note the commands that check a change, which format '
        'only the code of the app and run its tests', () {
      final commands = RegExp(r'```bash\n([^`]+)```').firstMatch(agentNote);

      // Not `dart format .`: after `flutter pub get` on macOS, `build/` has
      // copies of the plugins that depend on other plugins, with their Dart
      // files, which that command would format too.
      expect(commands![1]!.trim().split('\n'), [
        'dart format lib test',
        'flutter analyze',
        'flutter test',
      ]);
      // The two directories with the Dart code of the app, and a test for
      // `flutter test` to run, which the template of the role gives every
      // app, also one that no fallback start screen comes with.
      expect(
        {
          for (final path in texts.keys)
            if (path.endsWith('.dart')) path.split('/').first,
        },
        {'lib', 'test'},
      );
      expect(
        texts.keys.where((path) => path.startsWith('test/')),
        isNotEmpty,
      );
    });
  });

  group('an app of flutter_core with a router', () {
    test('passes the router to a MaterialApp.router', () async {
      final result = await renderedApp(const [
        FlutterCoreModule.id,
        TestRouterModule.id,
      ]);
      final app = result.app!.texts['lib/app.dart']!;

      expect(app, contains("import 'core/router/app_router.dart';"));
      expect(app, isNot(contains('fallback_start_screen.dart')));
      expect(app, contains('MaterialApp.router(\n'));
      expect(app, contains('routerConfig: appRouter.config,'));
      expect(app, isNot(contains('home:')));
    });

    test(
        'shows the screen of the start route, and imports no fallback '
        'start screen, in an app that a route starts', () async {
      final result = await renderedApp(const [TestStartModule.id]);
      // The Dart files of the test router, by their owner.
      final router = [
        for (final MapEntry(key: path, value: file)
            in result.app!.files.entries)
          if (file.owner == const ModuleOrigin(TestRouterModule.id) &&
              path.endsWith('.dart'))
            DartFileIndexer.index(path, result.app!.texts[path]!),
      ];
      final start = const ImportRef.app(
        'features/test_start/test_start_screen.dart',
      ).resolveUri('contract_app');
      final fallback = AppEntryRole.fallbackStartScreen.importRef.resolveUri(
        'contract_app',
      );

      expect(router, isNotEmpty);
      expect(router.where((file) => file.importsUri(start)), isNotEmpty);
      expect(router.where((file) => file.importsUri(fallback)), isEmpty);
    });

    test(
        'has neither the fallback start screen nor its widget test nor its '
        'texts in an app that a route starts', () async {
      final result = await renderedApp(const [
        TestStartModule.id,
        TestTextsModule.id,
        TestPreferencesModule.id,
      ]);
      final input = localizationRole.hookInput(result.hook!);

      expect(routerRole.startIn(routerRole.hookInput(result.hook!)), isNotNull);
      expect(result.app!.texts.keys, isNot(contains(_screenFile)));
      expect(result.app!.texts.keys, isNot(contains(_screenTestFile)));
      // flutter test still has a test to run: that of the template of the
      // role.
      expect(
        result.app!.texts.keys,
        contains(AppEntryRole.statusBarIconsTestFile),
      );
      expect(
        [
          for (final text in localizationRole.textsIn(input))
            if (text.owner == const ModuleOrigin(FlutterCoreModule.id)) text,
        ],
        isEmpty,
      );
      // Without a text of its own, the app has those of the screen of the
      // router role for a location that it cannot show alone, and is in
      // their languages.
      expect(
        {for (final text in localizationRole.textsIn(input)) text.owner},
        {const RoleTemplateOrigin(routerRole)},
      );
      expect(localizationRole.localesIn(input), ['en', 'uk']);
    });

    test(
        'has the fallback start screen, its widget test and its texts in an '
        'app whose router has no route to start on', () async {
      final result = await renderedApp(const [
        FlutterCoreModule.id,
        TestRouterModule.id,
        TestTextsModule.id,
        TestPreferencesModule.id,
      ]);

      expect(routerRole.startIn(routerRole.hookInput(result.hook!)), isNull);
      expect(
        result.app!.texts.keys,
        containsAll(const [_screenFile, _screenTestFile]),
      );
      expect(
        [
          for (final text in localizationRole.textsIn(
            localizationRole.hookInput(result.hook!),
          ))
            if (text.owner == const ModuleOrigin(FlutterCoreModule.id))
              text.getter,
        ],
        ['flutterCoreFallbackHint', 'flutterCoreFallbackCopied'],
      );
    });
  });

  group('an app of flutter_core with the texts of the app', () {
    late ContractResult result;
    late Map<String, String> texts;

    setUpAll(() async {
      result = await renderedApp(const [
        FlutterCoreModule.id,
        TestTextsModule.id,
        TestPreferencesModule.id,
      ]);
      texts = result.app!.texts;
    });

    test(
        'gives the localization role the two texts of the fallback start '
        'screen, in English and in Ukrainian', () {
      final own = [
        for (final text in localizationRole.textsIn(
          localizationRole.hookInput(result.hook!),
        ))
          if (text.owner == const ModuleOrigin(FlutterCoreModule.id)) text,
      ];

      expect(
        {
          for (final text in own)
            text.getter: {
              for (final language in text.text.languages)
                language: text.text.textIn(language),
            },
        },
        {
          'flutterCoreFallbackHint': {
            'en': 'No start screen yet. Add a feature with a route, or '
                'replace this screen.',
            'uk': 'Стартового екрана ще немає. Додайте фічу з маршрутом '
                'або замініть цей екран.',
          },
          'flutterCoreFallbackCopied': {'en': 'Copied', 'uk': 'Скопійовано'},
        },
      );
    });

    test(
        'reads the texts of the fallback start screen from the texts of '
        'the app', () async {
      final screen = texts[_screenFile]!;

      // No constant: the texts are in the language of the context.
      expect(
        _builtByScreen(screen),
        'FallbackStartView(hint: context.l10n.flutterCoreFallbackHint, '
        'copied: context.l10n.flutterCoreFallbackCopied)',
      );
      expect(
        DartFileIndexer.index(_screenFile, screen).importsUri(
          LocalizationRole.appTexts.importRef.resolveUri('contract_app'),
        ),
        isTrue,
      );
      // The view, which shows what it is given, is that of an app without
      // the texts.
      String viewOf(String screen) =>
          screen.substring(screen.indexOf('class FallbackStartView '));
      final without = await renderedApp(const [FlutterCoreModule.id]);
      expect(screen, contains('class FallbackStartView '));
      expect(viewOf(screen), viewOf(without.app!.texts[_screenFile]!));
    });

    test('is in English and in Ukrainian, the languages of those texts', () {
      expect(
        localizationRole.localesIn(localizationRole.hookInput(result.hook!)),
        ['en', 'uk'],
      );
    });
  });

  group('the widget test of the fallback start screen', () {
    test(
        'is the same in every app, with the texts of the app and a router '
        'or without: it shows the view with texts of its own, so it needs '
        'neither the texts of the app nor its start-up', () async {
      final tests = <String>{};
      for (final modules in const [
        [FlutterCoreModule.id],
        [FlutterCoreModule.id, TestRouterModule.id],
        [FlutterCoreModule.id, TestTextsModule.id, TestPreferencesModule.id],
        [
          FlutterCoreModule.id,
          TestRouterModule.id,
          TestTextsModule.id,
          TestPreferencesModule.id,
        ],
      ]) {
        final result = await renderedApp(modules);
        tests.add(result.app!.texts[_screenTestFile]!);
      }

      expect(tests, hasLength(1));
    });
  });

  group('an app with something in every socket', () {
    late Map<String, String> texts;

    setUpAll(() async {
      final result = await renderedApp(const [
        FlutterCoreModule.id,
        EverySocketModule.id,
      ]);
      texts = result.app!.texts;
    });

    test('starts up in the order of the phases of bootstrap()', () {
      final bootstrap = texts['lib/bootstrap.dart']!;
      final offsets = [
        for (final phase in ['early', 'platform', 'di', 'late'])
          bootstrap.indexOf("debugPrint('$phase');"),
      ];

      expect(offsets, everyElement(greaterThan(0)));
      expect(offsets, orderedEquals([...offsets]..sort()));
      // The code of every phase runs in bootstrap(), which main() awaits,
      // and nowhere else.
      final calls = DartFileIndexer.index('lib/bootstrap.dart', bootstrap)
          .invocationsOf('debugPrint');
      expect(
        [for (final call in calls) call.enclosingDeclaration],
        List.filled(4, 'bootstrap'),
      );
      expect(
        bootstrap,
        startsWith("import 'package:flutter/foundation.dart';\n\n"
            "@pragma('vm:entry-point')\n"
            'Future<void> onBackgroundMessage() async {}\n'),
      );
    });

    test(
        'has the sections of the modules in its README, after the steps by '
        'hand that its entitlement of the iOS app needs', () {
      final readme = texts['README.md']!;
      expect(
        readme,
        startsWith(
          '# contract_app\n'
          '\n'
          'A new Flutter project.\n'
          '\n'
          '${AppEntryRole.generatedWith}\n'
          '\n'
          '## ${AppEntryRole.setupHeading}\n'
          '\n'
          'Once any commands of the sections below have run, the setup still '
          'needs these steps, which no command can do:\n'
          '\n'
          '1. ${AppEntryRole.iosAppIdStep.title}\n',
        ),
      );
      expect(
        RegExp(r'^## (.+)$', multiLine: true)
            .allMatches(readme)
            .map((match) => match[1]),
        [
          AppEntryRole.setupHeading,
          AppEntryRole.flavorsHeading,
          AppEntryRole.flavorProjectsHeading,
          AppEntryRole.signingHeading,
          AppEntryRole.failedStartHeading,
          'Every socket',
        ],
      );
      expect(
        readme,
        endsWith(
          '\n## Every socket\n'
          '\n'
          'The app has something in every socket of its entry.\n',
        ),
      );
    });

    test(
        'keeps the patterns of the modules out of git, after the lines of '
        'flutter create', () {
      expect(
        texts[AppEntryRole.gitignoreFile],
        endsWith(
          '\n/android/app/release\n'
          '\n'
          '# What each developer keeps of every socket\n'
          '/every_socket.local\n',
        ),
      );
    });

    test('has the notes of the modules in its guide for coding agents', () {
      expect(
        texts[AppEntryRole.agentsFile],
        endsWith(
          '\n'
          '## Every socket\n'
          '\n'
          'Leave what the sockets of `lib/bootstrap.dart` got.\n',
        ),
      );
    });

    test('wraps the root widget and every route', () {
      expect(
        texts['lib/main.dart'],
        contains('RepaintBoundary(child: ReducedMotion(child: const App())),'),
      );
      final app = texts['lib/app.dart']!;
      expect(app, contains("supportedLocales: [\nLocale('en'),\n],"));
      // The widget of the module is around that of the template of the
      // role, which is around the content of the routes.
      final builder = _namedOf(
        (_buildOfApp(app).body as ExpressionFunctionBody).expression
            as MethodInvocation,
      ).singleWhere((named) => named.startsWith('builder: '));
      expect(
        builder,
        'builder: (context, child) => MediaQuery.withNoTextScaling(child: '
        'StatusBarIcons(child: child!))',
      );
    });
  });

  group('the widget of less motion around the root of the app', () {
    // As the dartdoc of AppEntryRole.rootWrappers tells the author of a
    // module whose wrapper moves something.
    for (final (requires, place, root) in [
      (
        const <Role>{},
        'may be inside the wrapper of a module',
        'RepaintBoundary(child: ReducedMotion(child: const App()))',
      ),
      (
        const <Role>{appEntryRole},
        'is around the wrapper of a module that requires the app entry role',
        'ReducedMotion(child: RepaintBoundary(child: const App()))',
      ),
    ]) {
      test(place, () async {
        final result = await ContractHarness(
          ModuleRegistry([
            const FlutterCoreModule(),
            _BannerModule(requires: requires),
          ]),
        ).check(
          const ContractCase(
            'a wrapper of the root',
            requested: [FlutterCoreModule.id, _BannerModule.id],
          ),
        );

        expect(result.errors, isEmpty);
        expect(_runAppArgumentOf(result.app!.texts['lib/main.dart']!), root);
      });
    }
  });

  group('the arguments that the modules give the root of the app', () {
    for (final (router, creation) in [
      (null, 'MaterialApp'),
      (TestRouterModule.id, 'MaterialApp.router'),
    ]) {
      test(
          'are those of the $creation that the build() of App returns, and '
          'main() runs App inside the root wrappers, so they read its '
          'context below them', () async {
        final result = await renderedApp([
          FlutterCoreModule.id,
          if (router != null) router,
          EverySocketModule.id,
        ]);
        final files = result.app!.texts;
        final build = _buildOfApp(files['lib/app.dart']!);
        final body = build.body as ExpressionFunctionBody;
        final root = body.expression as MethodInvocation;

        // The context of the arguments is the one that build() gets, so
        // App rebuilds when an inherited widget that they read notifies.
        expect(build.parameters!.toSource(), '(BuildContext context)');
        expect(
          [
            if (root.target case final target?) target.toSource(),
            root.methodName.name,
          ].join('.'),
          creation,
        );
        // Among the arguments of the root itself, in the order of the
        // socket.
        expect(
          _namedOf(root),
          containsAllInOrder([
            'themeMode: ${EverySocketModule.themeMode}',
            'locale: ${EverySocketModule.locale}',
            "supportedLocales: [Locale('en')]",
          ]),
        );
        // The widgets that the modules put around the root are ancestors
        // of that context.
        expect(
          _runAppArgumentOf(files['lib/main.dart']!),
          'RepaintBoundary(child: ReducedMotion(child: const App()))',
        );
      });
    }

    test(
        'are each named in the note of the module for coding agents, which '
        'tells that they are arguments of that MaterialApp', () async {
      // An app whose module gives the root every argument that the role
      // takes from the modules.
      final result = await ContractHarness(
        ModuleRegistry(const [FlutterCoreModule(), _RootArgumentsModule()]),
      ).check(
        const ContractCase(
          'every argument of the root',
          requested: [FlutterCoreModule.id, _RootArgumentsModule.id],
        ),
      );
      expect(result.errors, isEmpty);
      final build = _buildOfApp(result.app!.texts['lib/app.dart']!);
      final body = build.body as ExpressionFunctionBody;
      final root = body.expression as MethodInvocation;
      final named = [
        for (final argument in root.argumentList.arguments)
          if (argument case NamedArgument(:final name)) name.lexeme,
      ];

      expect(root.methodName.name, 'MaterialApp');
      final arguments = AppEntryRole.appArgs.kind.args;
      expect(_RootArgumentsModule.arguments.keys, arguments.keys);
      expect(named, containsAll(arguments.keys));
      for (final MapEntry(key: name, value: shape) in arguments.entries) {
        if (shape == ArgShape.scalar) {
          expect(agentNote, contains('`$name`'), reason: name);
        } else {
          // The lists are those of the localizations, which the note names
          // as what they are.
          expect(
            ['localizationsDelegates', 'supportedLocales'],
            contains(name),
          );
        }
      }
      expect(agentNote, contains('localizations of the app'));
    });
  });
}
