@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:mason/mason.dart' show MasonBundle, MasonBundledFile;
import 'package:smf_contracts/bundles/router_role_bundle.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

import 'role_support.dart';
import 'support.dart';

const _material = ImportRef('package:flutter/material.dart');

ScreenRef _screen(String name, String feature) => ScreenRef(
      name,
      import: ImportRef.app(
        'features/$feature/${SmfNames.snakeCaseOf(name)}.dart',
      ),
    );

/// A destination whose label reads [label] in English, and has no
/// translation: the text of a module without the localization role.
Destination _destination(String label) => Destination(
      label: LocalizedText('label', en: label),
      icon: const Fragment('Icons.home', imports: [_material]),
    );

final _homeRoutes = RoutesData([
  Route(
    '/',
    name: 'root',
    screen: _screen('HomeScreen', 'home'),
    destination: _destination('Home'),
    startCandidate: true,
    children: [
      Route(
        'details/:id',
        name: 'details',
        screen: _screen('DetailsScreen', 'home'),
        params: const [
          RouteParam.path('id', type: int),
          RouteParam.query('tab', type: String, optional: true),
        ],
      ),
    ],
  ),
]);

final _settingsRoutes = RoutesData([
  Route(
    '/',
    name: 'root',
    screen: _screen('SettingsScreen', 'settings'),
    destination: _destination('Settings'),
    startCandidate: true,
  ),
  Route(
    '/users/:userId',
    name: 'user',
    screen: _screen('UserScreen', 'settings'),
    params: const [RouteParam.path('userId', type: String)],
    children: [
      Route(
        'posts/:postId',
        name: 'post',
        screen: _screen('PostScreen', 'settings'),
        params: const [RouteParam.path('postId', type: int)],
      ),
    ],
  ),
  Route(
    '/search',
    name: 'search',
    screen: _screen('SearchScreen', 'settings'),
    params: const [
      RouteParam.query('q', type: String),
      RouteParam.query('page', type: int, optional: true),
    ],
  ),
]);

final List<RoleData<Object>> _data = [
  dataOf(routerRole, _homeRoutes),
  dataOf(routerRole, _settingsRoutes, module: 'settings'),
];

RouterFacade _facade([List<RoleData<Object>>? data]) =>
    routerRole.facadeOf(inputOf(routerRole, data: data ?? _data));

/// The input of the module rules of the router for [routes] of the feature
/// `home`, whose bricks are [bundles].
ModuleRuleInput<RoutesData> _moduleInput(
  List<Route> routes, {
  List<MasonBundle> bundles = const [],
  Set<Role> uses = const {},
}) {
  // The input can only be built by a role; a test role captures it.
  late ModuleRuleInput<RoutesData> captured;
  final role = TestRole<RoutesData>(
    'capture',
    moduleRules: [
      ModuleRule(
        id: 'capture',
        description: 'Captures the input.',
        check: (input) {
          captured = input;
          return const [];
        },
      ),
    ],
  );
  final data = role.data(RoutesData(routes));
  role.checkModule(
    ModuleRuleRequest(
      hook: RoleHookRequest(
        data: [data.withOrigin(const ModuleOrigin(ModuleId('home')))],
        presentRoles: {role},
        context: testContext,
      ),
      module: ModuleDescriptor(
        id: const ModuleId('home'),
        description: 'Home',
        kind: ModuleKinds.feature,
        uses: uses,
      ),
      contributions: [
        data,
        for (final bundle in bundles) BrickContribution(bundle),
      ],
    ),
  );
  return captured;
}

/// The issues of the router's module rule [id] for [input].
List<SmfIssue> _moduleIssues(String id, ModuleRuleInput<RoutesData> input) =>
    routerRole.moduleRules.firstWhere((rule) => rule.id == id).check(input);

/// The problems of [routes], the routes of the feature `home`, which lists
/// the roles [uses] among its roles.
List<String> _routeProblems(
  List<Route> routes, {
  Set<Role> uses = const {},
}) =>
    [
      for (final issue in _moduleIssues(
        'router.routes',
        _moduleInput(routes, uses: uses),
      ))
        issue.message,
    ];

MasonBundle _bundle(Map<String, String> files) => MasonBundle(
      name: 'home',
      description: 'Home',
      version: '0.1.0',
      files: [
        for (final MapEntry(key: path, value: text) in files.entries)
          MasonBundledFile(path, base64.encode(utf8.encode(text)), 'text'),
      ],
    );

/// A stand-in for the router of the app, which prints what it is asked.
const _vmRouter = r'''
final class _Navigator {
  void go(AppLocation location) => print('go ${location.path}');
  Future<T?> push<T extends Object?>(AppLocation location) async {
    print('push ${location.path}');
    return null;
  }
  void replace(AppLocation location) => print('replace ${location.path}');
}

final class _Router {
  _Navigator navigatorOf(BuildContext context) => _Navigator();
}

final appRouter = _Router();
''';

/// Prints the locations of some links and navigates with three of them.
const _vmMain = '''
Future<void> main() async {
  final context = BuildContext();
  final links = [
    context.nav.home.root(),
    context.nav.home.details(id: 5),
    context.nav.home.details(id: 5, tab: 'a b&c'),
    context.nav.settings.post(userId: 'ann/bo', postId: 7),
    context.nav.settings.search(q: 'dart', page: 2),
    context.nav.settings.search(q: ''),
  ];
  for (final link in links) {
    final location = link.location;
    print([
      location.routeName,
      location.path,
      location.chain.map((l) => l.path).join(' > '),
    ].join(' | '));
  }
  links[1].go();
  await links[3].push<bool>();
  links[4].replace();
}
''';

void main() {
  group('the routes DSL', () {
    test('RouteParam names the supported types', () {
      expect(const RouteParam.path('id', type: int).typeName, 'int');
      expect(const RouteParam.query('q', type: String).typeName, 'String');
      expect(const RouteParam.query('x', type: double).typeName, 'double');
      expect(const RouteParam.query('on', type: bool).typeName, 'bool');
      expect(const RouteParam.query('at', type: DateTime).typeName, isNull);
    });

    test('a path parameter is required, a query one when not optional', () {
      const path = RouteParam.path('id', type: int);
      const optional = RouteParam.query('q', type: String, optional: true);

      expect(path.isRequired, isTrue);
      expect(path.source, RouteParamSource.path);
      expect('$path', ':id');
      expect(const RouteParam.query('q', type: String).isRequired, isTrue);
      expect(optional.isRequired, isFalse);
      expect('$optional', '?q');
    });

    test('ScreenRef knows the file of a screen of the app', () {
      final screen = _screen('HomeScreen', 'home');

      expect(screen.file, 'lib/features/home/home_screen.dart');
      expect('$screen', 'HomeScreen');
      expect(
        const ScreenRef('X', import: ImportRef('package:x/x.dart')).file,
        isNull,
      );
    });
  });

  group('RouterFacade', () {
    test('resolves full paths and names under the modules namespaces', () {
      final facade = _facade();

      expect(
        [for (final route in facade.routes) route.fullPath],
        [
          '/home',
          '/home/details/:id',
          '/settings',
          '/settings/users/:userId',
          '/settings/users/:userId/posts/:postId',
          '/settings/search',
        ],
      );
      expect(
        [for (final route in facade.routes) route.fullName],
        [
          'home.root',
          'home.details',
          'settings.root',
          'settings.user',
          'settings.post',
          'settings.search',
        ],
      );
      expect(
        [for (final route in facade.routes) route.locationClass],
        [
          'HomeRootLocation',
          'HomeDetailsLocation',
          'SettingsRootLocation',
          'SettingsUserLocation',
          'SettingsPostLocation',
          'SettingsSearchLocation',
        ],
      );
    });

    test('keeps the features in the order of the data and merges them', () {
      final facade = _facade([
        dataOf(routerRole, _settingsRoutes, module: 'settings'),
        dataOf(routerRole, _homeRoutes),
        dataOf(
          routerRole,
          RoutesData([
            Route('/more', name: 'more', screen: _screen('MoreScreen', 'home')),
          ]),
        ),
        dataOf(routerRole, const RoutesData([]), module: 'empty'),
      ]);

      expect([
        for (final f in facade.features) '${f.module}',
      ], [
        'settings',
        'home',
      ]);
      final home = facade.features.last;
      expect(
        [for (final r in home.routes) r.fullPath],
        ['/home', '/home/more'],
      );
      expect(home.accessor, 'home');
      expect(home.routesClass, 'HomeRoutes');
      expect(home.namespace, '/home');
      expect('$home', 'routes of home');
    });

    test('knows the chain, parameters and keys of a route', () {
      final post = _facade().routeAt('/settings/users/:userId/posts/:postId')!;

      expect([for (final r in post.chain) r.route.name], ['user', 'post']);
      expect(post.topLevel.route.name, 'user');
      expect(post.parent!.children, [post]);
      expect(post.pathParams.map((p) => p.name), ['userId', 'postId']);
      expect(post.params.map((p) => p.name), ['userId', 'postId']);
      expect(post.hasRequiredParams, isTrue);
      expect(
        post.screenKey,
        (
          feature: const ModuleId('settings'),
          screen: 'PostScreen',
        ),
      );
      expect(
        post.paramKey(post.route.params.single),
        (
          feature: const ModuleId('settings'),
          screen: 'PostScreen',
          param: 'postId',
        ),
      );
      expect('$post', 'route settings.post');

      final search = _facade().routeAt('/settings/search')!;
      expect(search.params.map((p) => p.name), ['q', 'page']);
      expect(search.hasRequiredParams, isTrue);
      expect(_facade().routeAt('/home')!.hasRequiredParams, isFalse);
      expect(_facade().routeAt('/nowhere'), isNull);
    });

    test('lists the destinations of the top-level routes in order', () {
      expect(
        [for (final route in _facade().destinations) route.fullPath],
        ['/home', '/settings'],
      );
    });

    test('leaves out routes that do not come from a module', () {
      final facade = RouterFacade.of([
        routerRole
            .data(_homeRoutes)
            .withOrigin(const RoleTemplateOrigin(layoutRole)),
        routerRole.data(_homeRoutes),
        routerRole
            .data(_settingsRoutes)
            .withOrigin(const ModuleOrigin(ModuleId('settings'))),
      ]);

      expect([for (final f in facade.features) '${f.module}'], ['settings']);
    });

    test('passes path parameters of parents on, each once', () {
      final facade = _facade([
        dataOf(
          routerRole,
          RoutesData([
            Route(
              '/users/:userId',
              name: 'user',
              screen: _screen('UserScreen', 'home'),
              params: const [RouteParam.path('userId', type: String)],
              children: [
                Route(
                  'posts/:postId',
                  name: 'post',
                  screen: _screen('PostScreen', 'home'),
                  params: const [
                    RouteParam.path('userId', type: String),
                    RouteParam.path('postId', type: int),
                  ],
                ),
              ],
            ),
          ]),
        ),
      ]);
      final post = facade.routeAt('/home/users/:userId/posts/:postId')!;

      expect(post.pathParams.map((p) => p.name), ['userId', 'postId']);
      expect(post.params.map((p) => p.name), ['userId', 'postId']);
      expect(post.isInherited(post.route.params.first), isTrue);
      expect(post.isInherited(post.route.params.last), isFalse);
      expectParses(facade.toDart());
    });

    test('names the location of a route without a name', () {
      final facade = _facade([
        dataOf(
          routerRole,
          RoutesData([Route('/', name: '', screen: _screen('A', 'home'))]),
        ),
      ]);

      expect(facade.routes.single.locationClass, 'HomeLocation');
    });
  });

  group('RouterFacade.toDart', () {
    test('generates valid Dart with a location and a method per route', () {
      final code = _facade().toDart();

      expectParses(code);
      expect(code, contains('final class SettingsPostLocation extends'));
      expect(
        code,
        contains(
          'AppLocation get parent => SettingsUserLocation(userId: userId);',
        ),
      );
      expect(
        code,
        contains('AppLocation get parent => const HomeRootLocation();'),
      );
      expect(code, contains('HomeRoutes get home => HomeRoutes._(_context);'));
      expect(
        code,
        contains(
          'NavLink details({required int id, String? tab}) => '
          'NavLink(_context, HomeDetailsLocation(id: id, tab: tab));',
        ),
      );
      expect(
        code,
        contains(
          'NavLink root() => NavLink(_context, const HomeRootLocation());',
        ),
      );
      expect(code, contains('String _withQuery('));
    });

    test('leaves out the query helper when no route has a query', () {
      final code = _facade([dataOf(routerRole, _settingsRoutes)]).toDart();
      final plain = _facade([
        dataOf(
          routerRole,
          RoutesData([Route('/', name: 'root', screen: _screen('A', 'a'))]),
        ),
      ]).toDart();

      expect(code, contains('_withQuery('));
      expect(plain, isNot(contains('_withQuery')));
      expectParses(plain);
    });

    test('rebuilds a parent without its query for a child', () {
      final code = _facade([
        dataOf(
          routerRole,
          RoutesData([
            Route(
              '/search',
              name: 'search',
              screen: _screen('SearchScreen', 'home'),
              params: const [
                RouteParam.query('q', type: String, optional: true),
              ],
              children: [
                Route(
                  'results/:id',
                  name: 'result',
                  screen: _screen('ResultScreen', 'home'),
                  params: const [RouteParam.path('id', type: int)],
                ),
              ],
            ),
          ]),
        ),
      ]).toDart();

      expectParses(code);
      expect(
        code,
        contains('AppLocation get parent => const HomeSearchLocation();'),
      );
      expect(code, contains("_withQuery('/home/search', {'q': q})"));
    });

    test('generates an empty facade for an app without routes', () {
      final code = _facade(const []).toDart();

      expectParses(code);
      expect(code, contains('AppNav get nav => const AppNav._();'));
      expect(code, isNot(contains('_context')));
    });

    test('builds the locations and navigates at run time', () async {
      final directory = await Directory.systemTemp.createTemp('smf_facade');
      addTearDown(() => directory.delete(recursive: true));
      // The brick's navigation.dart with the facade, where stand-ins
      // replace Flutter and the router of the app.
      final navigation = (await renderBundle(routerRoleBundle, {
        'facade': _facade().toDart(),
      }))[RouterRole.navigationFile]!;
      final source = navigation
          .replaceFirst(
            "import 'package:flutter/widgets.dart';",
            'class BuildContext {}',
          )
          .replaceFirst("import 'app_router.dart';", _vmRouter);
      final file = File('${directory.path}/facade.dart');
      await file.writeAsString('$source$_vmMain');
      final result = await Process.run(
        Platform.resolvedExecutable,
        ['run', file.path],
      );

      expect(result.stderr, isEmpty);
      // print ends a line with \r\n on Windows.
      final lines = LineSplitter.split(result.stdout as String).toList();
      expect(lines, hasLength(9));
      expect(lines[0], 'home.root | /home | /home');
      expect(
        lines[1],
        'home.details | /home/details/5 | /home > /home/details/5',
      );
      expect(
        lines[2],
        'home.details | /home/details/5?tab=a+b%26c | /home > '
        '/home/details/5?tab=a+b%26c',
      );
      expect(
        lines[3],
        'settings.post | /settings/users/ann%2Fbo/posts/7 | '
        '/settings/users/ann%2Fbo > /settings/users/ann%2Fbo/posts/7',
      );
      expect(
        lines[4],
        'settings.search | /settings/search?q=dart&page=2 | '
        '/settings/search?q=dart&page=2',
      );
      expect(
        lines[5],
        'settings.search | /settings/search?q | /settings/search?q',
      );
      expect(lines.sublist(6), [
        'go /home/details/5',
        'push /settings/users/ann%2Fbo/posts/7',
        'replace /settings/search?q=dart&page=2',
      ]);
    });
  });

  group('the router template', () {
    final template = routerRole.template;

    test(
        'contributes its brick, the texts of the screen of a location that '
        'the router cannot show, and its note for coding agents', () {
      final contributions = template.contribute(testContext);

      expect(contributions, hasLength(3));
      expect(
        (contributions.first as BrickContribution).bundle.name,
        'router_role',
      );
      // Every app with the role has the screen, so the texts need no
      // condition: the localization role takes them where it is.
      final texts = contributions[1] as RoleData<Object>;
      expect(texts.role, localizationRole);
      expect(texts.when, isEmpty);
      expect(texts.whenChosen, isEmpty);
      expect(
        (texts.value as TextsData).texts,
        [RouterRole.notFoundTitle, RouterRole.notFoundAction],
      );
      final note = contributions.last as SocketContribution;
      expect(note.socket, AppEntryRole.agentSections);
      expect(note.entryKey, 'Router');
      expect(note.entryValue, agentNoteOf(routerRole));
    });

    test(
        'names in its note the navigation that its files declare, in an app '
        'with routes and in one without', () async {
      for (final data in [_data, const <RoleData<Object>>[]]) {
        final rendered = await renderTemplate(routerRole, data: data);

        expect(rendered.notes.single.entryValue, agentNoteOf(routerRole));
        expectNamesOfCode(
          agentNoteOf(routerRole),
          {
            // The facade, and what a location class overrides.
            RouterRole.navigationFile: [
              'AppNavigation.nav',
              'AppNav',
              'NavLink',
              'NavLink.go',
              'NavLink.push',
              'NavLink.replace',
              'AppLocation',
              'AppLocation.routeName',
              'AppLocation.path',
              'AppLocation.parent',
            ],
            RouterRole.appRouterFile: [
              'appRouter',
              'AppRouter.navigatorOf',
              'AppNavigator.goToStart',
            ],
            RouterRole.notFoundScreenFile: ['NotFoundScreen'],
          },
          files: rendered.files,
        );
        // AppLocation is sealed, as the note says: a location class is in
        // its file.
        expect(
          declaresSealedClass(
            rendered.files[RouterRole.navigationFile]!,
            'AppLocation',
          ),
          isTrue,
        );
        expect(
          agentNoteOf(routerRole).text,
          contains('the sealed `AppLocation`'),
        );
      }
    });

    test(
        'names in its note the class of the routes of a feature, which '
        'AppNav returns from a getter with the name of the feature', () async {
      final rendered = await renderTemplate(routerRole, data: _data);
      final declared = declarationsOf(
        rendered.files[RouterRole.navigationFile]!,
      );
      final facade = routerRole.facadeOf(inputOf(routerRole, data: _data));

      expect(facade.features, isNotEmpty);
      for (final feature in facade.features) {
        // The getter of AppNav, in lowerCamelCase, and the class it returns,
        // with a method for each route.
        expect(declared, contains('AppNav.${feature.accessor}'));
        expect(declared, contains(feature.routesClass));
        expect(declared, contains('${feature.routesClass}._context'));
      }
      expect(declared, contains('AppNav._context'));
      final note = agentNoteOf(routerRole).text;
      expect(note, contains('`AppNav` returns that class from a getter'));
      expect(
        note,
        contains('In `context.nav` both names are in lowerCamelCase'),
      );
    });

    test('accepts the routes of the modules', () {
      expect(template.validate(inputOf(routerRole, data: _data)), isEmpty);
    });

    test('rejects routes of a role template', () {
      final issues = template.validate(
        inputOf(
          routerRole,
          data: [
            routerRole
                .data(_homeRoutes)
                .withOrigin(const RoleTemplateOrigin(layoutRole)),
          ],
        ),
      );

      expect(issues.single.message, contains('Only modules'));
      expect(issues.single.origin, const RoleTemplateOrigin(layoutRole));
    });

    test('rejects modules whose routes cannot be a getter of context.nav', () {
      final issues = template.validate(
        inputOf(
          routerRole,
          data: [
            for (final module in ['class', 'to_string', 'home'])
              dataOf(
                routerRole,
                RoutesData([
                  Route('/', name: 'root', screen: _screen('A', module)),
                ]),
                module: module,
              ),
          ],
        ),
      );

      expect(issues, hasLength(2));
      expect(issues.first.message, contains('context.nav.class'));
      expect(issues.first.origin, const ModuleOrigin(ModuleId('class')));
      expect(issues.last.message, contains('context.nav.toString'));
    });

    test('rejects two routes that need the same location class', () {
      final issues = template.validate(
        inputOf(
          routerRole,
          data: [
            dataOf(
              routerRole,
              RoutesData([
                Route(
                  '/page',
                  name: 'settingsPage',
                  screen: _screen('A', 'home'),
                ),
              ]),
            ),
            dataOf(
              routerRole,
              RoutesData([
                Route('/', name: 'page', screen: _screen('B', 'home_settings')),
              ]),
              module: 'home_settings',
            ),
          ],
        ),
      );

      expect(issues.single.message, contains('HomeSettingsPageLocation'));
      expect(
        issues.single.origin,
        const ModuleOrigin(ModuleId('home_settings')),
      );
    });

    test('renders the facade into its brick, and no code without guards', () {
      final output = template.render(inputOf(routerRole, data: _data));

      expect(output.fragments, isEmpty);
      expect(output.vars.keys, [
        'facade',
        'guards',
        'app_symbol',
        'app_number',
        'text_not_found_title',
        'text_not_found_action',
      ]);
      expect(output.vars['facade'], _facade().toDart());
      final guards = output.vars['guards']! as Fragment;
      expect(guards.code, isEmpty);
      expect(guards.imports, isEmpty);
    });

    test('generates valid Dart files', () async {
      final rendered = await renderTemplate(routerRole, data: _data);

      expect(rendered.files.keys, [
        RouterRole.appRouterFile,
        RouterRole.navigationFile,
        RouterRole.notFoundScreenFile,
      ]);
      for (final MapEntry(key: path, value: code) in rendered.files.entries) {
        expectParses(code, reason: path);
      }
      expect(
        rendered.files[RouterRole.navigationFile],
        contains('final class HomeDetailsLocation extends AppLocation'),
      );
      expect(
        rendered.files[RouterRole.appRouterFile],
        contains('final AppRouter appRouter = createAppRouter();'),
      );
    });
  });

  group('the screen of a location that the router cannot show', () {
    late RenderedTemplate localized;
    late RenderedTemplate plain;

    setUpAll(() async {
      localized = await renderTemplate(
        routerRole,
        data: _data,
        present: {localizationRole},
      );
      plain = await renderTemplate(routerRole, data: _data);
    });

    /// The class of the screen in [rendered].
    ClassDeclaration screenOf(RenderedTemplate rendered) => parseString(
          content: rendered.files[RouterRole.notFoundScreenFile]!,
        ).unit.declarations.whereType<ClassDeclaration>().singleWhere(
              (declaration) =>
                  declaration.namePart.typeName.lexeme == 'NotFoundScreen',
            );

    test(
        'is a widget of a file that every app with the role has, whose const '
        'constructor takes no arguments, so that every provider creates it '
        'as a constant', () {
      expect(
        RouterRole.notFoundScreenFile,
        'lib/core/router/not_found_screen.dart',
      );
      expect(routerRole.interface.files, [
        RouterRole.appRouterFile,
        RouterRole.navigationFile,
        RouterRole.notFoundScreenFile,
      ]);
      expect(routerRole.interface.symbols, [
        RouterRole.createAppRouter,
        RouterRole.notFoundScreen,
      ]);
      expect(RouterRole.notFoundScreen.name, 'NotFoundScreen');
      expect(RouterRole.notFoundScreen.path, RouterRole.notFoundScreenFile);
      expect(RouterRole.notFoundScreen.constConstructor, isTrue);
      expect(RouterRole.notFoundScreen.namedParameters, isEmpty);

      for (final rendered in [localized, plain]) {
        final screen = screenOf(rendered);
        final constructor =
            screen.body.members.whereType<ConstructorDeclaration>().single;

        expect(screen.extendsClause!.superclass.toSource(), 'StatelessWidget');
        expect(constructor.constKeyword, isNotNull);
        expect(constructor.name, isNull);
        expect(constructor.parameters.toSource(), '({super.key})');
      }
    });

    test(
        'reads its title and the label of its button from the texts of the '
        'app in an app with the localization role, and shows them in '
        'English in an app without it', () {
      final texts = [RouterRole.notFoundTitle, RouterRole.notFoundAction];
      final withRole = _TextsOf();
      screenOf(localized).accept(withRole);
      final without = _TextsOf();
      screenOf(plain).accept(without);

      expect(withRole.texts, [
        'context.l10n.routerNotFoundTitle',
        'context.l10n.routerNotFoundAction',
      ]);
      expect(without.texts, [for (final text in texts) "'${text.en}'"]);
      // Only the code of an app with the role reads the texts of the app.
      const l10n = "import 'package:my_app/core/l10n/l10n.dart';";
      expect(
        localized.files[RouterRole.notFoundScreenFile],
        contains(l10n),
      );
      expect(
        plain.files[RouterRole.notFoundScreenFile],
        isNot(contains(l10n)),
      );
      expect(
        LocalizationRole.textsFile,
        'lib/core/l10n/l10n.dart',
        reason: 'The import above is that of the file of the texts.',
      );
    });

    test(
        'gives the localization role its title and the label of its button, '
        'in English and in Ukrainian', () {
      expect(RouterRole.notFoundTitle.name, 'notFoundTitle');
      expect(RouterRole.notFoundAction.name, 'notFoundAction');
      final data = [
        for (final contribution in routerRole.template.contribute(testContext))
          if (contribution case final RoleData<Object> data
              when data.role == localizationRole)
            data.withOrigin(const RoleTemplateOrigin(routerRole)),
      ];
      final input = inputOf(localizationRole, data: data);

      expect(localizationRole.template.validate(input), isEmpty);
      expect(
        [
          for (final text in localizationRole.textsIn(input))
            (
              getter: text.getter,
              en: text.text.en,
              uk: text.text.translations['uk'],
              owner: text.owner,
            ),
        ],
        [
          (
            getter: 'routerNotFoundTitle',
            en: 'Page not found',
            uk: 'Сторінку не знайдено',
            owner: const RoleTemplateOrigin(routerRole),
          ),
          (
            getter: 'routerNotFoundAction',
            en: 'Go to the start screen',
            uk: 'На стартовий екран',
            owner: const RoleTemplateOrigin(routerRole),
          ),
        ],
      );
      expect(localizationRole.localesIn(input), ['en', 'uk']);
      // So the role uses the localization role, whose code that reads a
      // text is for a role that requires or uses it.
      expect(routerRole.uses, {layoutRole, localizationRole});
    });

    test(
        'shows the cell of the app with the symbol and the number of its '
        'name, and a button that shows the screen that the app starts on', () {
      final unit = parseString(
        content: plain.files[RouterRole.notFoundScreenFile]!,
      ).unit;
      final constants = {
        for (final declaration
            in unit.declarations.whereType<TopLevelVariableDeclaration>())
          for (final variable in declaration.variables.variables)
            variable.name.lexeme: variable.initializer!.toSource(),
      };
      final calls = _CallsOf('goToStart');
      unit.accept(calls);

      // `my_app`, the app of the tests.
      expect(SmfNames.elementSymbolOf(testContext.appName), 'Ma');
      expect(constants['_appSymbol'], "'Ma'");
      expect(constants['_appNumber'], '5');
      expect(calls.targets, ['appRouter.navigatorOf(context)']);
      expect(
        declarationsOf(plain.files[RouterRole.appRouterFile]!),
        contains('AppNavigator.goToStart'),
      );
    });
  });

  group('the router choice of the start route', () {
    // The app has a layout, which shows its destinations, so the hook warns
    // of none of them.
    Future<Object?> choose(
      List<RoleData<Object>> data, {
      String? start,
      SmfEnvironment? environment,
    }) =>
        routerRole.template.choose(
          routerRole.choiceContext(
            RoleChoiceRequest(
              data: data,
              presentRoles: {routerRole, layoutRole},
              optionValues: {'start': start},
              environment: environment ?? FakeEnvironment(),
              context: testContext,
            ),
          ),
        );

    String? pathOf(Object? choice) => (choice! as RouterChoice).startPath;

    test('takes the only candidate', () async {
      expect(pathOf(await choose([_data.first])), '/home');
    });

    test('has no start route without candidates, and warns', () async {
      final environment = PromptingEnvironment();
      final context = routerRole.choiceContext(
        RoleChoiceRequest(
          data: [
            dataOf(
              routerRole,
              RoutesData([Route('/', name: 'root', screen: _screen('A', 'a'))]),
            ),
          ],
          presentRoles: {routerRole, layoutRole},
          optionValues: const {'start': null},
          environment: environment,
          context: testContext,
        ),
      );
      final choice = await routerRole.template.choose(context);

      expect(pathOf(choice), isNull);
      final warning = context.warnings.single;
      expect(warning.message, contains('--start'));
      expect(warning.code, RouterRole.noStartWarning);
      expect(RouterRole.noStartWarning, 'router.no_start');
      expect(environment.warnings, isEmpty);
      expect(pathOf(await choose(const [])), isNull);
    });

    test('asks the user to pick one of several candidates', () async {
      final environment = PromptingEnvironment(pick: 1);

      expect(
        pathOf(await choose(_data, environment: environment)),
        '/settings',
      );
      expect(environment.asked, ['Which screen does the app start on?']);
      expect(environment.shown, ['/home (home)', '/settings (settings)']);
    });

    test('needs --start for several candidates without a terminal', () {
      expect(
        () => choose(_data),
        throwsA(
          isA<SmfUsageException>().having(
            (e) => e.message,
            'message',
            allOf(contains('/home, /settings'), contains('--start')),
          ),
        ),
      );
    });

    test('compares its choices by value', () {
      expect(
        const RouterChoice(startPath: '/home'),
        const RouterChoice(startPath: '/home'),
      );
      expect(
        const RouterChoice(startPath: '/home').hashCode,
        const RouterChoice(startPath: '/home').hashCode,
      );
      expect(
        const RouterChoice(startPath: '/home'),
        isNot(const RouterChoice(startPath: '/settings')),
      );
      expect(const RouterChoice(), isNot(const RouterChoice(startPath: '/')));
      expect(
        '${const RouterChoice(startPath: '/home')}',
        'start on /home',
      );
      expect('${const RouterChoice()}', 'start on the fallback screen');
    });

    test('gives the start route of its choice as --start', () async {
      final template = routerRole.template;

      expect(
        template.optionsOf(await choose(_data, start: '/settings')),
        {'start': '/settings'},
      );
      expect(
        template.optionsOf(
          await choose(_data, environment: PromptingEnvironment(pick: 1)),
        ),
        {'start': '/settings'},
      );
      // Without a start route, the app starts on the fallback screen, which
      // no option chooses.
      expect(template.optionsOf(await choose(const [])), isEmpty);
      expect(template.optionsOf(null), isEmpty);
    });

    test('takes the route of --start', () async {
      expect(pathOf(await choose(_data, start: '/settings')), '/settings');
      expect(
        pathOf(await choose([_data.first], start: '/home')),
        '/home',
      );
    });

    test('rejects a --start that is not a route or needs values', () {
      expect(
        () => choose(_data, start: '/nowhere'),
        throwsA(
          isA<SmfUsageException>().having(
            (e) => e.message,
            'message',
            contains('no route /nowhere'),
          ),
        ),
      );
      expect(
        () => choose(const [], start: '/home'),
        throwsA(
          isA<SmfUsageException>().having(
            (e) => e.message,
            'message',
            'The app has no routes, so it cannot start on /home.',
          ),
        ),
      );
      expect(
        () => choose(_data, start: '/home/details/:id'),
        throwsA(
          isA<SmfUsageException>().having(
            (e) => e.message,
            'message',
            contains(':id'),
          ),
        ),
      );
      expect(
        () => choose(_data, start: '/settings/search'),
        throwsA(
          isA<SmfUsageException>().having(
            (e) => e.message,
            'message',
            contains('?q'),
          ),
        ),
      );
    });

    test('startIn reads the chosen route', () {
      expect(
        routerRole
            .startIn(
              inputOf(
                routerRole,
                data: _data,
                choice: const RouterChoice(startPath: '/settings'),
              ),
            )
            ?.fullName,
        'settings.root',
      );
      expect(
        routerRole.startIn(
          inputOf(routerRole, data: _data, choice: const RouterChoice()),
        ),
        isNull,
      );
      expect(routerRole.startIn(inputOf(routerRole, data: _data)), isNull);
    });

    test(
        'has the condition that no route starts the app, which holds where '
        'startIn is null and in an app without a router', () {
      const condition = RouterRole.noStartRoute;

      /// Whether [condition] holds in an app with [data], whose router
      /// chose [choice], and whether startIn of that app is null.
      (bool, bool) withRouter(Object? choice) {
        final request = RoleHookRequest(
          data: _data,
          presentRoles: const {routerRole},
          context: testContext,
          choices: {routerRole: choice},
        );
        return (
          condition.holdsIn(request),
          routerRole.startIn(routerRole.hookInput(request)) == null,
        );
      }

      expect(condition.role, routerRole);
      expect('$condition', 'no route starts the app');
      expect(
        withRouter(const RouterChoice(startPath: '/settings')),
        (false, false),
      );
      expect(withRouter(const RouterChoice()), (true, true));
      // Before the choice, or with a template that made none.
      expect(withRouter(null), (true, true));
      expect(
        condition.holdsIn(
          const RoleHookRequest(
            data: [],
            presentRoles: {appEntryRole},
            context: testContext,
          ),
        ),
        isTrue,
      );
    });
  });

  group('the warning of the destinations of an app without a layout', () {
    // Routes of modules that no registry has, so that the warning can have
    // nothing but what the data of the role give it.
    final quarry = dataOf(
      routerRole,
      RoutesData([
        Route(
          '/',
          name: 'pit',
          screen: _screen('PitScreen', 'quarry'),
          destination: _destination('Pit'),
          startCandidate: true,
          children: [
            Route('ledge', name: 'ledge', screen: _screen('Ledge', 'quarry')),
          ],
        ),
        Route(
          '/crane',
          name: 'crane',
          screen: _screen('CraneScreen', 'quarry'),
          destination: _destination('Crane'),
        ),
        Route('/gate', name: 'gate', screen: _screen('GateScreen', 'quarry')),
      ]),
      module: 'quarry',
    );
    final kiln = dataOf(
      routerRole,
      RoutesData([
        Route(
          '/',
          name: 'fire',
          screen: _screen('FireScreen', 'kiln'),
          destination: _destination('Fire'),
        ),
      ]),
      module: 'kiln',
    );
    // A module with one destination, which can start the app.
    final well = dataOf(
      routerRole,
      RoutesData([
        Route(
          '/',
          name: 'rope',
          screen: _screen('RopeScreen', 'well'),
          destination: _destination('Rope'),
          startCandidate: true,
        ),
        Route('/lid', name: 'lid', screen: _screen('LidScreen', 'well')),
      ]),
      module: 'well',
    );

    // The warning of an app whose main navigation would lead to the one
    // destination of the kiln.
    const ofKiln = 'No module provides the layout role, so the app has no '
        'main navigation to lead to the destination /kiln (kiln). Choose a '
        'provider of the role, or open it from a screen of yours with '
        'context.nav.';

    /// The messages of what the hook warned of, their codes, and the path
    /// of the route that it chose, for an app with [data] that has a layout
    /// only with [layout].
    Future<({List<String> warnings, List<String?> codes, String? start})>
        choose(
      List<RoleData<Object>> data, {
      String? start,
      bool layout = false,
      int pick = 0,
    }) async {
      final environment = PromptingEnvironment(pick: pick);
      final context = routerRole.choiceContext(
        RoleChoiceRequest(
          data: data,
          presentRoles: {routerRole, if (layout) layoutRole},
          optionValues: {'start': start},
          environment: environment,
          context: testContext,
        ),
      );
      final choice = await routerRole.template.choose(context);
      // The hook reports through the context, not through the logger.
      expect(environment.warnings, isEmpty);
      return (
        warnings: [for (final warning in context.warnings) warning.message],
        codes: [for (final warning in context.warnings) warning.code],
        start: (choice! as RouterChoice).startPath,
      );
    }

    test('names each destination but that of the start by its path and module',
        () async {
      final run = await choose([quarry, kiln]);

      expect(run.start, '/quarry');
      expect(run.codes, [RouterRole.noMainNavigationWarning]);
      expect(RouterRole.noMainNavigationWarning, 'router.no_main_navigation');
      expect(
        run.warnings.single,
        'No module provides the layout role, so the app has no main '
        'navigation to lead to the destinations /quarry/crane (quarry), /kiln '
        '(kiln). Choose a provider of the role, or open them from a screen of '
        'yours with context.nav.',
      );
    });

    test('names one destination as one', () async {
      final run = await choose([well, kiln]);

      expect(run.start, '/well');
      expect(run.warnings.single, ofKiln);
    });

    test('names the role as the role names itself', () async {
      final run = await choose([well, kiln]);

      expect(run.warnings.single, contains('provides the $layoutRole,'));
    });

    test('is given only in an app without a layout', () async {
      expect((await choose([quarry, kiln])).warnings, hasLength(1));

      final run = await choose([quarry, kiln], layout: true);

      expect(run.start, '/quarry');
      expect(run.warnings, isEmpty);
    });

    test('is given only in an app with destinations', () async {
      List<RoleData<Object>> mine({required bool withDestination}) => [
            dataOf(
              routerRole,
              RoutesData([
                Route(
                  '/',
                  name: 'shaft',
                  screen: _screen('ShaftScreen', 'mine'),
                  startCandidate: true,
                ),
                Route(
                  '/cart',
                  name: 'cart',
                  screen: _screen('CartScreen', 'mine'),
                  destination: withDestination ? _destination('Cart') : null,
                ),
              ]),
              module: 'mine',
            ),
          ];
      expect(
        (await choose(mine(withDestination: true))).warnings.single,
        contains('the destination /mine/cart (mine).'),
      );

      // Nothing leads to the route of the cart here either, but a route
      // that is no destination is not one that a main navigation shows.
      final run = await choose(mine(withDestination: false));

      expect(run.start, '/mine');
      expect(run.warnings, isEmpty);
    });

    test('is not given when the only destination starts the app', () async {
      expect(
        (await choose([well], start: '/well/lid')).warnings.single,
        contains('the destination /well (well).'),
      );

      final run = await choose([well]);

      expect(run.start, '/well');
      expect(run.warnings, isEmpty);
    });

    test('names every destination of an app that starts on its fallback screen',
        () async {
      const ofStart = 'No route is marked as a start candidate, so the app '
          'starts on its fallback screen. Choose a start route with --start.';
      // No route of the module can start the app. The hook tells first
      // where the app starts, and then of the destination: --start would
      // show one destination, and a first screen that the developer writes
      // in place of the fallback screen would lead to none.
      final run = await choose([kiln]);

      expect(run.start, isNull);
      expect(run.warnings, hasLength(2));
      expect(run.warnings.first, ofStart);
      expect(run.warnings.last, ofKiln);
      expect(
        run.codes,
        [RouterRole.noStartWarning, RouterRole.noMainNavigationWarning],
      );

      // An app with a layout gets the warning of its start alone.
      expect((await choose([kiln], layout: true)).warnings, [ofStart]);
    });

    test('names every destination when --start is a route outside them',
        () async {
      final run = await choose([quarry], start: '/quarry/gate');

      expect(run.start, '/quarry/gate');
      expect(
        run.warnings.single,
        contains('the destinations /quarry (quarry), /quarry/crane (quarry).'),
      );
    });

    test('leaves out the destination that --start is below', () async {
      // The app starts on the stack of the route, whose first page is the
      // destination, so back leads to it.
      final run = await choose([quarry], start: '/quarry/ledge');

      expect(run.start, '/quarry/ledge');
      expect(
        run.warnings.single,
        contains('the destination /quarry/crane (quarry).'),
      );
    });

    test('leaves out the destination that the user picks to start on',
        () async {
      final run = await choose([quarry, well], pick: 1);

      expect(run.start, '/well');
      expect(
        run.warnings.single,
        contains('the destinations /quarry (quarry), /quarry/crane (quarry).'),
      );
    });

    test('is not given for a start that the hook refuses', () async {
      Future<List<SmfIssue>> warningsFor(String start) async {
        final context = routerRole.choiceContext(
          RoleChoiceRequest(
            data: [quarry, kiln],
            presentRoles: {routerRole},
            optionValues: {'start': start},
            environment: PromptingEnvironment(),
            context: testContext,
          ),
        );
        try {
          await routerRole.template.choose(context);
        } on SmfUsageException {
          // The run stops with the message of the exception alone.
        }
        return context.warnings;
      }

      expect(await warningsFor('/quarry'), hasLength(1));
      expect(await warningsFor('/nowhere'), isEmpty);
    });
  });

  group('the annotation socket families', () {
    test('name a tag per screen and per parameter', () {
      const home = ModuleId('home');
      final screen =
          RouterRole.screenAnnotations((feature: home, screen: 'HomeScreen'));
      final param = RouterRole.paramAnnotations(
        (feature: home, screen: 'UserScreen', param: 'userId'),
      );

      expect(screen.tag, 'smf_router__screen_annotations__home__home_screen');
      expect(
        param.tag,
        'smf_router__param_annotations__home__user_screen__user_id',
      );
      expect(RouterRole.screenAnnotations.memberOfTag(screen.tag), screen);
      expect(RouterRole.paramAnnotations.memberOfTag(param.tag), param);
    });
  });

  group('the sockets of the navigation', () {
    test('are the observers of the navigators and the screen listeners', () {
      expect(routerRole.sockets, [
        RouterRole.observers,
        RouterRole.screenListeners,
      ]);
      expect(RouterRole.observers.tag, 'smf_router__observers');
      expect(RouterRole.screenListeners.tag, 'smf_router__screen_listeners');
      for (final socket in routerRole.sockets) {
        expect(socket.kind, isA<FactoryListSocket>(), reason: '$socket');
        expect(socket.kind.carriesImports, isTrue, reason: '$socket');
      }
    });

    test('render screen listeners as the items of a list of functions', () {
      const socket = RouterRole.screenListeners;
      // The example of the documentation of the socket, and another.
      const printed = r"(route, location) => debugPrint('$location: $route')";
      const noted = '(route, location) => seen.add(route ?? location)';
      final rendered = socket.render([
        const SocketContribution.item(socket, Fragment(printed)),
        const SocketContribution.item(socket, Fragment(noted)),
      ]);

      expect(rendered, {socket.tag: '$printed,\n$noted,'});
      // A list of the type of the functions that the listeners are.
      expectParses(
        [
          'final listeners = <void Function(String? route, String location)>[',
          rendered[socket.tag]!,
          '];',
        ].join('\n'),
      );
    });
  });
  group('the module rule router.routes', () {
    test('accepts valid routes', () {
      expect(_routeProblems(_homeRoutes.routes), isEmpty);
      expect(_routeProblems(_settingsRoutes.routes), isEmpty);
    });

    test('names the module in every issue', () {
      final issues = _moduleIssues(
        'router.routes',
        _moduleInput([Route('home', name: 'root', screen: _screen('A', 'h'))]),
      );

      expect(issues.single.origin, const ModuleOrigin(ModuleId('home')));
    });

    test('rejects a module without routes', () {
      expect(_routeProblems(const []), [
        'The module contributes routes data without routes.',
      ]);
    });

    test('rejects invalid paths', () {
      final problems = _routeProblems([
        Route('home', name: 'a', screen: _screen('A', 'h')),
        Route('/Home', name: 'b', screen: _screen('B', 'h')),
        Route('/ok/', name: 'c', screen: _screen('C', 'h')),
        Route(
          '/',
          name: 'd',
          screen: _screen('D', 'h'),
          children: [
            Route('/child', name: 'e', screen: _screen('E', 'h')),
            Route('', name: 'f', screen: _screen('F', 'h')),
          ],
        ),
      ]);

      expect(problems, hasLength(5));
      expect(problems.first, contains('a top-level path starts with /'));
      expect(problems.last, contains('the path of a child has no leading /'));
    });

    test('rejects invalid and repeated names', () {
      final problems = _routeProblems([
        Route('/a', name: 'Details', screen: _screen('A', 'h')),
        Route('/b', name: 'class', screen: _screen('B', 'h')),
        Route('/c', name: 'toString', screen: _screen('C', 'h')),
        Route('/d', name: 'same', screen: _screen('D', 'h')),
        Route('/e', name: 'same', screen: _screen('E', 'h')),
      ]);

      expect(problems.where((p) => p.contains('lowerCamelCase')), hasLength(3));
      expect(problems, contains('Two routes of the module are named "same".'));
    });

    test('rejects two routes at the same path', () {
      expect(
        _routeProblems([
          Route('/a', name: 'a', screen: _screen('A', 'h')),
          Route(
            '/',
            name: 'b',
            screen: _screen('B', 'h'),
            children: [Route('a', name: 'c', screen: _screen('C', 'h'))],
          ),
        ]),
        ['Two routes of the module have the path "/a".'],
      );
    });

    test('rejects screens that are not classes of the app or are shared', () {
      final problems = _routeProblems([
        Route('/a', name: 'a', screen: _screen('a', 'h')),
        const Route(
          '/b',
          name: 'b',
          screen: ScreenRef('B', import: ImportRef('package:x/b.dart')),
        ),
        const Route(
          '/c',
          name: 'c',
          screen: ScreenRef('C', import: ImportRef.app('c.dart', prefix: 'c')),
        ),
        Route('/d', name: 'd', screen: _screen('D', 'h')),
        Route('/e', name: 'e', screen: _screen('D', 'h')),
      ]);

      expect(problems, hasLength(4));
      expect(problems[0], contains('not an UpperCamelCase class name'));
      expect(problems[1], contains('imported with ImportRef.app'));
      expect(problems[2], contains('with a prefix or show'));
      expect(problems[3], contains('show the same screen D'));
    });

    test('rejects invalid parameters', () {
      final problems = _routeProblems([
        Route(
          '/:id/:other',
          name: 'a',
          screen: _screen('A', 'h'),
          params: const [
            RouteParam.path('id', type: int),
            RouteParam.path('id', type: int),
            RouteParam.path('missing', type: int),
            RouteParam.query('path', type: String),
            RouteParam.query('int', type: String),
            RouteParam.query('at', type: DateTime),
          ],
        ),
      ]);

      expect(problems, hasLength(6));
      expect(problems[0], contains('declares the parameter "id" twice'));
      expect(problems[1], contains('nor the path of a parent has a :missing'));
      expect(problems[2], contains('a parameter name is a lowerCamelCase'));
      expect(problems[3], contains('a parameter name is a lowerCamelCase'));
      expect(problems[4], contains('use String, int, double or bool'));
      expect(problems[5], contains('segment :other but no RouteParam.path'));
    });

    test('rejects a parameter whose name a parent already has', () {
      final problems = _routeProblems([
        Route(
          '/:id',
          name: 'a',
          screen: _screen('A', 'h'),
          params: const [
            RouteParam.path('id', type: int),
            RouteParam.query('q', type: String, optional: true),
          ],
          children: [
            Route(
              'b',
              name: 'b',
              screen: _screen('B', 'h'),
              params: const [
                RouteParam.query('id', type: int, optional: true),
                RouteParam.query('q', type: String, optional: true),
              ],
            ),
            Route(
              'c/:id',
              name: 'c',
              screen: _screen('C', 'h'),
              params: const [RouteParam.path('id', type: int)],
            ),
          ],
        ),
      ]);

      expect(problems, hasLength(3));
      expect(problems, everyElement(contains('which a parent already has')));
    });

    test('lets a child pass a path parameter of a parent to its screen', () {
      expect(
        _routeProblems([
          Route(
            '/users/:userId',
            name: 'user',
            screen: _screen('UserScreen', 'h'),
            params: const [RouteParam.path('userId', type: String)],
            children: [
              Route(
                'posts/:postId',
                name: 'post',
                screen: _screen('PostScreen', 'h'),
                params: const [
                  RouteParam.path('userId', type: String),
                  RouteParam.path('postId', type: int),
                ],
              ),
            ],
          ),
        ]),
        isEmpty,
      );
      expect(
        _routeProblems([
          Route(
            '/users/:userId',
            name: 'user',
            screen: _screen('UserScreen', 'h'),
            params: const [RouteParam.path('userId', type: String)],
            children: [
              Route(
                'posts',
                name: 'posts',
                screen: _screen('PostsScreen', 'h'),
                params: const [RouteParam.path('userId', type: int)],
              ),
            ],
          ),
        ]).single,
        contains('but the parent declares it as String'),
      );
    });

    test('rejects route names that hide members or types', () {
      final problems = _routeProblems([
        Route('/a', name: 'int', screen: _screen('A', 'h')),
        Route('/b', name: 'hashCode', screen: _screen('B', 'h')),
      ]);

      expect(problems, hasLength(2));
      expect(
        problems,
        everyElement(contains('lowerCamelCase Dart identifier')),
      );
    });

    test('rejects paths that match the same locations', () {
      expect(
        _routeProblems([
          Route(
            '/:id',
            name: 'a',
            screen: _screen('A', 'h'),
            params: const [RouteParam.path('id', type: int)],
          ),
          Route(
            '/:slug',
            name: 'b',
            screen: _screen('B', 'h'),
            params: const [RouteParam.path('slug', type: String)],
          ),
        ]).single,
        'The routes "a" and "b" have the paths "/:id" and "/:slug", which '
        'match the same locations.',
      );
    });

    group('the order of the routes', () {
      Route route(
        String path,
        String name, {
        List<Route> children = const [],
        bool destination = false,
      }) {
        final params = [
          for (final segment in path.split('/'))
            if (segment.startsWith(':'))
              RouteParam.path(segment.substring(1), type: int),
        ];
        return Route(
          path,
          name: name,
          screen: _screen('${name[0].toUpperCase()}${name.substring(1)}', 'h'),
          params: params,
          children: children,
          destination: destination ? _destination(name) : null,
        );
      }

      /// The problem of [route], a name and a path, which the earlier route
      /// [other] leaves unreachable until [declare] comes before [before].
      String unreachable(
        (String, String) route,
        (String, String) other, {
        required String declare,
        required String before,
      }) =>
          'The route "${route.$1}" (${route.$2}) cannot be reached: the route '
          '"${other.$1}" (${other.$2}) comes before it and matches every '
          'location it does. Declare "$declare" before "$before".';

      test('accepts a fixed segment before a parameter in its place', () {
        // At the top level, among the children of a route, and between a
        // child and a later top-level route.
        for (final routes in [
          [route('/new', 'create'), route('/:id', 'user')],
          [
            route(
              '/',
              'users',
              children: [route('new', 'create'), route(':id', 'user')],
            ),
          ],
          [
            route('/', 'users', children: [route('new', 'create')]),
            route('/:id', 'user'),
          ],
          [
            route('/new', 'create'),
            route('/', 'users', children: [route(':id', 'user')]),
          ],
        ]) {
          expect(_routeProblems(routes), isEmpty, reason: '$routes');
        }
      });

      test('rejects a route that an earlier route leaves unreachable', () {
        const create = ('create', '/new');
        const user = ('user', '/:id');

        // At the top level.
        expect(
          _routeProblems([route('/:id', 'user'), route('/new', 'create')]),
          [unreachable(create, user, declare: 'create', before: 'user')],
        );
        // Among the children of a route.
        expect(
          _routeProblems([
            route(
              '/',
              'users',
              children: [route(':id', 'user'), route('new', 'create')],
            ),
          ]),
          [unreachable(create, user, declare: 'create', before: 'user')],
        );
        // Between a child and a later top-level route.
        expect(
          _routeProblems([
            route('/', 'users', children: [route(':id', 'user')]),
            route('/new', 'create'),
          ]),
          [unreachable(create, user, declare: 'create', before: 'users')],
        );
        // A route whose every segment an earlier one matches.
        expect(
          _routeProblems([
            route('/:group/:id', 'member'),
            route('/', 'groups', children: [route('admins/:id', 'admin')]),
          ]),
          [
            unreachable(
              ('admin', '/admins/:id'),
              ('member', '/:group/:id'),
              declare: 'groups',
              before: 'member',
            ),
          ],
        );
      });

      test('warns about routes that share some locations', () {
        final issues = _moduleIssues(
          'router.routes',
          _moduleInput([
            route('/:section/about', 'about'),
            route('/docs/:page', 'page'),
          ]),
        );

        expect(issues.single.isError, isFalse);
        expect(issues.single.code, RouterRole.ambiguousRoutesWarning);
        expect(RouterRole.ambiguousRoutesWarning, 'router.ambiguous_routes');
        expect(
          issues.single.message,
          'The routes "about" (/:section/about) and "page" (/docs/:page) both '
          'match locations such as /docs/about, which go to "about", declared '
          'first. Change a fixed segment so that no location matches both.',
        );
      });

      group('with a main navigation', () {
        test('accepts routes that no route of the main navigation takes', () {
          for (final routes in [
            // The route with the fixed segment is in the main navigation.
            [
              route(
                '/',
                'users',
                destination: true,
                children: [route('new', 'create')],
              ),
              route('/:id', 'user'),
            ],
            // Every route is in the main navigation.
            [
              route('/settings', 'settings', destination: true),
              route(
                '/',
                'users',
                destination: true,
                children: [route('new', 'create'), route(':id', 'user')],
              ),
            ],
            // No route of the main navigation matches the other routes.
            [
              route('/new', 'create'),
              route(
                '/',
                'users',
                destination: true,
                children: [route('items/:id', 'user')],
              ),
            ],
          ]) {
            expect(_routeProblems(routes), isEmpty, reason: '$routes');
          }
        });

        test(
            'rejects a route outside the main navigation that a later route '
            'in it takes', () {
          // Declared first, so a router without a main navigation reaches
          // it.
          expect(
            _routeProblems([
              route('/new', 'create'),
              route(
                '/',
                'users',
                destination: true,
                children: [route(':id', 'user')],
              ),
            ]).single,
            'The route "create" (/new) cannot be reached in an app with a main '
            'navigation: its router matches the destination "users" and the '
            'routes below it first, and the route "user" (/:id) matches every '
            'location that "create" does. Change a fixed segment so that no '
            'location matches both.',
          );
        });

        test(
            'does not advise to declare a route before the main navigation, '
            'which comes first anyway', () {
          expect(
            _routeProblems([
              route(
                '/',
                'users',
                destination: true,
                children: [route(':id', 'user')],
              ),
              route('/new', 'create'),
            ]).single,
            'The route "create" (/new) cannot be reached: the route "user" '
            '(/:id) comes before it and matches every location it does. '
            'Declaring "create" first does not help: in an app with a main '
            'navigation, the router matches the destination "users" and the '
            'routes below it first. Change a fixed segment so that no '
            'location matches both.',
          );
          // A route of the main navigation can be declared earlier.
          expect(
            _routeProblems([
              route('/:id', 'user'),
              route('/new', 'create', destination: true),
            ]),
            [
              unreachable(
                ('create', '/new'),
                ('user', '/:id'),
                declare: 'create',
                before: 'user',
              ),
            ],
          );
        });

        test(
            'warns that a location of routes in and outside the main '
            'navigation goes to the one in it', () {
          final issues = _moduleIssues(
            'router.routes',
            _moduleInput([
              route('/:section/about', 'about'),
              route(
                '/docs',
                'docs',
                destination: true,
                children: [route(':page', 'page')],
              ),
            ]),
          );

          expect(issues.single.isError, isFalse);
          expect(
            issues.single.message,
            'The routes "about" (/:section/about) and "page" (/docs/:page) '
            'both match locations such as /docs/about, which go to "about", '
            'declared first, in an app without a main navigation, and to '
            '"page" in an app with one, whose router matches the destination '
            '"docs" and the routes below it first. Change a fixed segment so '
            'that no location matches both.',
          );
        });
      });
    });

    test('rejects names that would share the tags of annotations', () {
      final problems = _routeProblems([
        Route(
          '/a',
          name: 'a',
          screen: _screen('ABScreen', 'h'),
          params: const [
            RouteParam.query('userId', type: String, optional: true),
            RouteParam.query('userID', type: String, optional: true),
          ],
        ),
        Route('/b', name: 'b', screen: _screen('AbScreen', 'h')),
      ]);

      expect(problems, hasLength(2));
      expect(problems[0], contains('"userId" and "userID"'));
      expect(problems[1], contains('ABScreen and AbScreen'));
    });

    test('rejects destinations that need values', () {
      final problems = _routeProblems([
        Route(
          '/a/:id',
          name: 'a',
          screen: _screen('A', 'h'),
          params: const [RouteParam.path('id', type: int)],
          destination: _destination('A'),
        ),
        Route(
          '/b',
          name: 'b',
          screen: _screen('B', 'h'),
          params: const [RouteParam.query('q', type: String)],
          destination: _destination('B'),
        ),
        Route(
          '/c',
          name: 'c',
          screen: _screen('C', 'h'),
          params: const [RouteParam.query('q', type: String, optional: true)],
          destination: _destination('C'),
        ),
      ]);

      expect(problems, hasLength(2));
      expect(problems, everyElement(contains('is a destination of the main')));
    });

    test('rejects start candidates that need values', () {
      final problems = _routeProblems([
        Route(
          '/a/:id',
          name: 'a',
          screen: _screen('A', 'h'),
          params: const [RouteParam.path('id', type: int)],
          startCandidate: true,
          children: [
            Route(
              'b',
              name: 'b',
              screen: _screen('B', 'h'),
              startCandidate: true,
            ),
          ],
        ),
        Route(
          '/c',
          name: 'c',
          screen: _screen('C', 'h'),
          params: const [RouteParam.query('q', type: String, optional: true)],
          startCandidate: true,
        ),
      ]);

      expect(problems, hasLength(2));
      expect(problems, everyElement(contains('is a start candidate')));
    });

    test('rejects destinations of children and without label or icon', () {
      final problems = _routeProblems([
        Route(
          '/',
          name: 'a',
          screen: _screen('A', 'h'),
          destination: const Destination(
            label: LocalizedText('label', en: ' '),
            icon: Fragment.wrap('Icon(', ')'),
          ),
          children: [
            Route(
              'b',
              name: 'b',
              screen: _screen('B', 'h'),
              destination: _destination('B'),
            ),
          ],
        ),
      ]);

      expect(problems, hasLength(3));
      expect(
        problems[0],
        'The route "a" (/) has a destination whose label has a problem: The '
        'text "label" has no English text.',
      );
      expect(problems[1], contains('icon is not an expression'));
      expect(problems[2], contains('is a child'));
    });

    group('the label of a destination', () {
      const home = LocalizedText(
        'label',
        en: 'Home',
        translations: {'uk': 'Головна'},
      );

      Route route(LocalizedText label) => Route(
            '/',
            name: 'a',
            screen: _screen('A', 'h'),
            destination: Destination(
              label: label,
              icon: const Fragment('Icons.home', imports: [_material]),
            ),
          );

      /// The problem of the route of [route] with its label.
      String ofLabel(String problem) =>
          'The route "a" (/) has a destination whose label has a problem: '
          '$problem';

      test('is a text of the module: the role reports its problems', () {
        const noName = 'The text "Label" needs a name that is a '
            'lowerCamelCase identifier, such as title.';
        const noLanguage = 'The text "Label" has a translation into '
            '"ukr_UA", which is not the code of a language: two or three '
            'lowercase letters, such as uk.';
        const brace = 'The text "Label" has a brace in its text in en; a '
            'text takes no parameters, so it has neither { nor }.';

        expect(
          _routeProblems(
            [
              route(
                const LocalizedText(
                  'Label',
                  en: 'Hello, {name}',
                  translations: {'ukr_UA': 'Привіт'},
                ),
              ),
            ],
            uses: {localizationRole},
          ),
          [ofLabel(noName), ofLabel(noLanguage), ofLabel(brace)],
        );
      });

      test(
          'has no translation in a module that does not list the '
          'localization role, since no app would show it', () {
        // The module of the rule lists only the router among its roles.
        expect(
          _routeProblems([route(home)]).single,
          ofLabel(
            'The text "label" has a translation into uk, but the module home '
            'does not list the localization role among its roles, so every '
            'app would show the text in English. Add the role to the uses of '
            'the module and give it the text among the texts of the module, '
            'or leave the translation out.',
          ),
        );
        expect(
          _routeProblems([
            route(
              const LocalizedText(
                'label',
                en: 'Home',
                translations: {'uk': 'Головна', 'de': 'Start'},
              ),
            ),
          ]).single,
          allOf(
            contains('has translations into uk, de, but the module home'),
            endsWith('or leave the translations out.'),
          ),
        );
        // In English alone, it is the text of every app.
        expect(
          _routeProblems([route(const LocalizedText('label', en: 'Home'))]),
          isEmpty,
        );
      });

      test(
          'has its translations in a module that lists the localization '
          'role, whose rule checks that the module gives it the text', () {
        expect(
          _routeProblems([route(home)], uses: {localizationRole}),
          isEmpty,
        );
      });
    });

    test('rejects required query parameters of a route with children', () {
      final problems = _routeProblems([
        Route(
          '/',
          name: 'a',
          screen: _screen('A', 'h'),
          params: const [RouteParam.query('q', type: String)],
          children: [Route('b', name: 'b', screen: _screen('B', 'h'))],
        ),
      ]);

      expect(problems.single, contains('query parameters must be optional'));
    });
  });

  group('the module rule router.screen_sockets', () {
    const screenTag =
        '{{{smf_router__screen_annotations__home__details_screen}}}';
    const idTag =
        '{{{smf_router__param_annotations__home__details_screen__id}}}';
    const tabTag =
        '{{{smf_router__param_annotations__home__details_screen__tab}}}';
    final details = _homeRoutes.routes.single.children.single;

    /// A screen template with the tags where they belong.
    const screen = '''
import 'package:flutter/widgets.dart';

/// The details of an item; the rule looks for class DetailsScreen only in
/// declarations.
$screenTag
// The annotations of the router go above.
@immutable
class DetailsScreen extends StatelessWidget {
  const DetailsScreen({
    $idTag required this.id,
    $tabTag this.tab,
    super.key,
  });

  final int id;

  final String? tab;

  @override
  Widget build(BuildContext context) => Text('\$id \$tab');
}
''';

    List<String> problems(String? template) => [
          for (final issue in _moduleIssues(
            'router.screen_sockets',
            _moduleInput(
              [details],
              bundles: [
                if (template != null)
                  _bundle({'lib/features/home/details_screen.dart': template}),
              ],
            ),
          ))
            issue.message,
        ];

    test('accepts a screen with the tags of its annotations', () {
      expect(problems(screen), isEmpty);
    });

    test('accepts a screen that renders to valid Dart', () async {
      final bundle = _bundle({'lib/features/home/details_screen.dart': screen});
      String name(String tag) => tag.substring(3, tag.length - 3);

      for (final vars in [
        {name(screenTag): '', name(idTag): '', name(tabTag): ''},
        {
          name(screenTag): '@RoutePage()',
          name(idTag): "@PathParam('id')",
          name(tabTag): "@QueryParam('tab')",
        },
      ]) {
        final rendered = await renderBundle(bundle, vars);
        final code = rendered['lib/features/home/details_screen.dart']!;

        expectParses(code);
        expect(code, contains('${vars[name(idTag)]} required this.id,'));
      }
    });

    test('rejects a screen that the bricks do not generate', () {
      expect(problems(null).single, contains('do not generate'));
    });

    test('rejects missing tags and a missing class', () {
      expect(
        problems('''
class DetailsScreen extends StatelessWidget {
  const DetailsScreen({required this.id, this.tab});
}
'''),
        [
          contains('lacks the tag $screenTag'),
          contains('lacks the tag $idTag'),
          contains('lacks the tag $tabTag'),
        ],
      );
      expect(
        problems('$screenTag\n$idTag $tabTag').first,
        contains('does not declare the class DetailsScreen'),
      );
    });

    test('rejects a tag that follows a brace, which mustache would eat', () {
      expect(
        problems(
          screen.replaceFirst('({\n    $idTag', '({$idTag'),
        ).single,
        contains('follows a "{"'),
      );
    });

    test('rejects a class tag away from the class', () {
      expect(
        problems(
          screen.replaceFirst(
            '$screenTag\n',
            '$screenTag\nclass Helper {}\n',
          ),
        ).single,
        contains('must come right before the declaration'),
      );
      expect(
        problems(
          screen.replaceFirst('$screenTag\n', '').replaceFirst(
                'super.key,\n  });',
                'super.key,\n  });\n$screenTag',
              ),
        ).single,
        contains('must come right before the declaration'),
      );
    });

    test('rejects a parameter tag outside its parameter', () {
      expect(
        problems(
          screen
              .replaceFirst('$idTag required this.id', 'required this.id')
              .replaceFirst('final int id;', '$idTag final int id;'),
        ).single,
        contains('right before the parameter id'),
      );
      expect(
        problems(
          screen
              .replaceFirst('$idTag required this.id', 'required this.id')
              .replaceFirst('$tabTag this.tab', '$idTag $tabTag this.tab'),
        ).single,
        contains('right before the parameter id'),
      );
    });

    test('rejects parameter tags of a screen without an unnamed constructor',
        () {
      expect(
        problems(
          screen.replaceFirst(
            'const DetailsScreen({',
            'const DetailsScreen.of({',
          ),
        ),
        [
          contains('right before the parameter id'),
          contains('right before the parameter tab'),
        ],
      );
    });

    test('finds the parameters after a default value with parentheses', () {
      expect(
        problems(
          screen
              .replaceFirst(
                '({\n    $idTag',
                '({\n    this.delay = const Duration(seconds: 1),\n    $idTag',
              )
              .replaceFirst(
                '  final int id;',
                '  final Duration delay;\n\n  final int id;',
              ),
        ),
        isEmpty,
      );
    });

    test('skips screens with invalid names, which router.routes reports', () {
      expect(
        _moduleIssues(
          'router.screen_sockets',
          _moduleInput([Route('/', name: 'a', screen: _screen('a', 'home'))]),
        ),
        isEmpty,
      );
    });
  });

  group('the structural rule router.nav_access', () {
    List<SmfIssue> check(
      Map<String, ContributionOrigin> owners, {
      Set<ModuleId> dependsOn = const {},
    }) =>
        routerRole
            .checkStructure(
              StructuralRuleRequest(
                hook: RoleHookRequest(
                  data: _data,
                  presentRoles: {routerRole},
                  context: testContext,
                ),
                files: {
                  for (final path in owners.keys)
                    path: DartFileIndex(
                      path: path,
                      memberAccesses: const [
                        IndexedMemberAccess('context', 'nav'),
                        IndexedMemberAccess('context.nav', 'settings'),
                      ],
                    ),
                },
                owners: owners,
                modules: [
                  ModuleDescriptor(
                    id: const ModuleId('home'),
                    description: 'Home',
                    kind: ModuleKinds.feature,
                    dependsOn: dependsOn,
                  ),
                  const ModuleDescriptor(
                    id: ModuleId('settings'),
                    description: 'Settings',
                    kind: ModuleKinds.feature,
                  ),
                ],
              ),
            )
            .where((issue) => issue.message.contains('navigates'))
            .toList();

    test('lets a module navigate to its own routes', () {
      expect(
        check({
          'lib/features/settings/a.dart':
              const ModuleOrigin(ModuleId('settings')),
          'lib/core/router/navigation.dart':
              const RoleTemplateOrigin(routerRole),
        }),
        isEmpty,
      );
    });

    test('rejects routes of modules the module does not depend on', () {
      final issues = check({
        'lib/features/home/a.dart': const ModuleOrigin(ModuleId('home')),
      });

      expect(issues.single.message, contains('context.nav.settings'));
      expect(issues.single.origin, const ModuleOrigin(ModuleId('home')));
      expect(issues.single.path, 'lib/features/home/a.dart');
      expect(
        check(
          {'lib/features/home/a.dart': const ModuleOrigin(ModuleId('home'))},
          dependsOn: {const ModuleId('settings')},
        ),
        isEmpty,
      );
    });

    test('rejects the location classes of such modules, but not in the router',
        () {
      List<SmfIssue> locations(
        ModuleOrigin owner, {
        List<RoleProvider> providers = const [],
      }) =>
          routerRole.checkStructure(
            StructuralRuleRequest(
              hook: RoleHookRequest(
                data: _data,
                presentRoles: {routerRole},
                context: testContext,
              ),
              files: {
                'lib/a.dart': const DartFileIndex(
                  path: 'lib/a.dart',
                  invocations: [
                    IndexedInvocation('NavLink'),
                    IndexedInvocation('SettingsUserLocation'),
                    IndexedInvocation('HomeRootLocation'),
                  ],
                ),
              },
              owners: {'lib/a.dart': owner},
              modules: [
                ModuleDescriptor(
                  id: owner.module,
                  description: 'Module',
                  kind: ModuleKinds.infrastructure,
                  providers: providers,
                ),
              ],
            ),
          );

      final issues = [
        for (final issue in locations(const ModuleOrigin(ModuleId('home'))))
          if (issue.message.contains(' uses ')) issue,
      ];
      expect(issues.single.message, contains('uses SettingsUserLocation'));
      expect(issues.single.origin, const ModuleOrigin(ModuleId('home')));
      expect(
        locations(
          const ModuleOrigin(ModuleId('go_router')),
          providers: [const RoleProvider.plain(routerRole)],
        ).where((issue) => issue.message.contains(' uses ')),
        isEmpty,
      );
    });
  });

  group('the structural rule router.screen_constructors', () {
    const detailsPath = 'lib/features/home/details_screen.dart';

    List<SmfIssue> check(Map<String, DartFileIndex> files) =>
        routerRole.checkStructure(
          StructuralRuleRequest(
            hook: RoleHookRequest(
              data: [_data.first],
              presentRoles: {routerRole},
              context: testContext,
            ),
            files: files,
          ),
        );

    List<String> checkDetails(
      List<IndexedParameter> parameters, {
      bool isConst = true,
    }) =>
        [
          for (final issue in check({
            'lib/features/home/home_screen.dart': const DartFileIndex(
              path: 'lib/features/home/home_screen.dart',
              declarations: [
                IndexedDeclaration(
                  name: 'HomeScreen',
                  kind: DeclarationKind.classType,
                  constructors: [IndexedConstructor(isConst: true)],
                ),
              ],
            ),
            detailsPath: DartFileIndex(
              path: detailsPath,
              declarations: [
                IndexedDeclaration(
                  name: 'DetailsScreen',
                  kind: DeclarationKind.classType,
                  constructors: [
                    IndexedConstructor(
                      parameters: parameters,
                      isConst: isConst,
                    ),
                  ],
                ),
              ],
            ),
          }))
            issue.message,
        ];

    test('accepts a constructor that takes the route parameters', () {
      expect(
        checkDetails(const [
          IndexedParameter(
            'id',
            kind: ParameterKind.requiredNamed,
            type: 'int',
          ),
          IndexedParameter(
            'tab',
            kind: ParameterKind.optionalNamed,
            type: 'String?',
          ),
          IndexedParameter('key', kind: ParameterKind.optionalNamed),
        ]),
        isEmpty,
      );
    });

    test('rejects missing, extra required and non-nullable parameters', () {
      final problems = checkDetails(const [
        IndexedParameter(
          'tab',
          kind: ParameterKind.optionalNamed,
          type: 'String',
        ),
        IndexedParameter('title', kind: ParameterKind.requiredNamed),
      ]);

      expect(problems, hasLength(3));
      expect(problems[0], contains('must accept the named parameter id'));
      expect(problems[1], contains('must not require the parameter title'));
      expect(problems[2], contains('tab of DetailsScreen must be nullable'));
    });

    test('rejects a screen without a const constructor', () {
      final problems = checkDetails(
        const [
          IndexedParameter('id', kind: ParameterKind.requiredNamed),
          IndexedParameter(
            'tab',
            kind: ParameterKind.optionalNamed,
            type: 'String?',
          ),
        ],
        isConst: false,
      );

      expect(problems.single, contains('must have a const unnamed'));
    });

    test('skips a screen outside the app, which router.routes reports', () {
      const outside = RoutesData([
        Route(
          '/',
          name: 'home',
          screen: ScreenRef(
            'HomeScreen',
            import: ImportRef('package:other/home_screen.dart'),
          ),
        ),
      ]);

      expect(
        routerRole.checkStructure(
          StructuralRuleRequest(
            hook: RoleHookRequest(
              data: [dataOf(routerRole, outside)],
              presentRoles: {routerRole},
              context: testContext,
            ),
            files: const {},
          ),
        ),
        isEmpty,
      );
    });

    test('rejects a screen whose file is missing', () {
      final issues = check(const {});

      expect(issues, hasLength(2));
      expect(issues.first.message, contains('is missing'));
      expect(issues.first.origin, const ModuleOrigin(ModuleId('home')));
      expect(issues.first.path, 'lib/features/home/home_screen.dart');
    });
  });

  group('the structural rule router.destinations_shown', () {
    const factoryPath = RouterRole.appRouterFactoryFile;
    const provider = ModuleOrigin(ModuleId('navigator'));
    const feature = ModuleOrigin(ModuleId('home'));
    const widgetPath = 'lib/features/home/home_tabs.dart';

    /// The import of the file of the layout role with the destinations.
    const ofApp = IndexedImport('package:my_app/core/layout/destination.dart');

    /// The issues of the rule in the app of the two features with
    /// destinations, or of [data], with a layout unless [layout] is
    /// `false`, where the module `navigator`, the provider of the role
    /// unless [withProvider] is `false`, generates [files].
    List<SmfIssue> check(
      List<DartFileIndex> files, {
      List<RoleData<Object>>? data,
      bool layout = true,
      bool withProvider = true,
    }) =>
        [
          for (final issue in routerRole.checkStructure(
            StructuralRuleRequest(
              hook: RoleHookRequest(
                data: data ?? _data,
                presentRoles: {routerRole, if (layout) layoutRole},
                context: testContext,
              ),
              files: {
                for (final file in files) file.path: file,
                // A file of a feature that reads the list too, which shows
                // nothing for the router.
                widgetPath: const DartFileIndex(
                  path: widgetPath,
                  imports: [ofApp],
                  references: [IndexedReference('appDestinations')],
                ),
              },
              owners: {
                for (final file in files) file.path: provider,
                widgetPath: feature,
              },
              modules: [
                if (withProvider)
                  ModuleDescriptor(
                    id: provider.module,
                    description: 'Navigator',
                    kind: ModuleKinds.infrastructure,
                    providers: const [RoleProvider.plain(routerRole)],
                  ),
                ModuleDescriptor(
                  id: feature.module,
                  description: 'Home',
                  kind: ModuleKinds.feature,
                ),
              ],
            ),
          ))
            if (issue.message.contains('does not show the destinations')) issue,
        ];

    /// The file of the provider with `createAppRouter()`, which imports
    /// [imports] and reads [reads].
    DartFileIndex factory({
      List<IndexedImport> imports = const [],
      List<String> reads = const [],
      List<IndexedMemberAccess> accesses = const [],
    }) =>
        DartFileIndex(
          path: factoryPath,
          imports: imports,
          references: [for (final name in reads) IndexedReference(name)],
          memberAccesses: accesses,
        );

    test('is the structural rule of the role before the last one', () {
      final rules = routerRole.structuralRules;
      final rule = rules[rules.length - 2];

      expect(rule.id, 'router.destinations_shown');
      expect(
        rule.description,
        'In an app with a layout and destinations, the files of the provider '
        'of the role read appDestinations of the layout role, the '
        'destinations that its main navigation shows.',
      );
      expect(LayoutRole.appDestinations, 'appDestinations');
    });

    test('accepts a provider whose file reads the list of the layout role', () {
      expect(
        check([
          factory(imports: const [ofApp], reads: ['appDestinations']),
        ]),
        isEmpty,
      );
      // By a relative path and with a prefix, in another of its files.
      expect(
        check([
          factory(),
          const DartFileIndex(
            path: 'lib/core/router/shell.dart',
            imports: [
              IndexedImport('../layout/destination.dart', prefix: 'layout'),
            ],
            memberAccesses: [IndexedMemberAccess('layout', 'appDestinations')],
          ),
        ]),
        isEmpty,
      );
    });

    test('reports a provider that renders the destinations itself', () {
      final issue = check([
        // It creates destinations of its own, with the class of the role.
        const DartFileIndex(
          path: factoryPath,
          imports: [ofApp],
          invocations: [IndexedInvocation('Destination')],
        ),
      ]).single;

      expect(
        issue.message,
        'The provider of the router role does not show the destinations of '
        'the layout role: none of its files reads appDestinations of '
        'lib/core/layout/destination.dart.',
      );
      expect(
        issue.hint,
        'A router gives the shell of the main navigation appDestinations as '
        'its destinations, and has a branch for each, in that order.',
      );
      expect(issue.origin, provider);
      expect(issue.path, factoryPath);
    });

    test(
        'counts only what the files of the provider read of the file of the '
        'role', () {
      expect(
        check([
          factory(
            imports: const [
              // A list of that name of another file.
              IndexedImport('package:my_app/core/other.dart'),
              IndexedImport('../layout/destination.dart', prefix: 'layout'),
            ],
            reads: ['appDestinations'],
            // Of an object, not of the import.
            accesses: const [IndexedMemberAccess('shell', 'appDestinations')],
          ),
        ]),
        hasLength(1),
      );
      // The file of the feature reads the list, and no file of the
      // provider.
      expect(check(const []), hasLength(1));
    });

    test(
        'checks an app with a layout, destinations and the files of a '
        'provider among its modules, and nothing otherwise', () {
      expect(check([factory()]), hasLength(1));
      expect(check([factory()], layout: false), isEmpty);
      expect(check([factory()], withProvider: false), isEmpty);
      expect(
        check(
          [factory()],
          data: [
            dataOf(
              routerRole,
              RoutesData([
                Route('/', name: 'a', screen: _screen('AScreen', 'home')),
              ]),
            ),
          ],
        ),
        isEmpty,
      );
    });
  });

  group('the structural rule router.page_route_names', () {
    const feature = ModuleOrigin(ModuleId('home'));
    const provider = ModuleOrigin(ModuleId('navigator'));

    /// The issues of the rule for a file at [path] of [owner] that creates
    /// [invocations].
    List<SmfIssue> check(
      List<IndexedInvocation> invocations, {
      ContributionOrigin owner = feature,
      String path = 'lib/features/home/step.dart',
    }) =>
        [
          for (final issue in routerRole.checkStructure(
            StructuralRuleRequest(
              hook: RoleHookRequest(
                data: _data,
                presentRoles: {routerRole},
                context: testContext,
              ),
              files: {
                path: DartFileIndex(path: path, invocations: invocations),
              },
              owners: {path: owner},
              modules: [
                ModuleDescriptor(
                  id: feature.module,
                  description: 'Home',
                  kind: ModuleKinds.feature,
                ),
                ModuleDescriptor(
                  id: provider.module,
                  description: 'Navigator',
                  kind: ModuleKinds.infrastructure,
                  providers: const [RoleProvider.plain(routerRole)],
                ),
              ],
            ),
          ))
            if (issue.message.contains('without settings')) issue,
        ];

    test('is the last structural rule of the role', () {
      final rule = routerRole.structuralRules.last;

      expect(rule.id, 'router.page_route_names');
      expect(
        rule.description,
        'Every page route of Flutter that the code in lib/ of a module or of '
        'the template of a role creates, a MaterialPageRoute, a '
        'CupertinoPageRoute or a PageRouteBuilder, has settings, so that, '
        'shown with a name on the navigator at the root of the app, it is a '
        'screen that the listeners of the screen hear of. The pages of a '
        'provider of the role are its own.',
      );
    });

    test('reports each page route of Flutter without settings', () {
      final issues = check(const [
        IndexedInvocation('MaterialPageRoute', namedArguments: ['builder']),
        IndexedInvocation('CupertinoPageRoute', namedArguments: ['builder']),
        IndexedInvocation('PageRouteBuilder', namedArguments: ['pageBuilder']),
      ]);

      expect(issues, hasLength(3));
      expect(
        issues.first.message,
        'lib/features/home/step.dart creates a MaterialPageRoute without '
        'settings, so the listeners of the screen of the router, such as '
        'analytics, never hear of the screen that it shows.',
      );
      expect(issues.first.origin, feature);
      expect(issues.first.path, 'lib/features/home/step.dart');
    });

    test('takes a page route with settings, and other routes', () {
      expect(
        check(const [
          IndexedInvocation(
            'MaterialPageRoute',
            namedArguments: ['settings', 'builder'],
          ),
          IndexedInvocation('DialogRoute', namedArguments: ['builder']),
          IndexedInvocation('MaterialPageRoute', target: 'other'),
        ]),
        isEmpty,
      );
    });

    test('checks the templates of roles, and not the router or tests', () {
      const route = IndexedInvocation('MaterialPageRoute');
      expect(
        check(const [route], owner: const RoleTemplateOrigin(layoutRole)),
        hasLength(1),
      );
      expect(check(const [route], owner: provider), isEmpty);
      expect(
        check(const [route], owner: const ModuleOrigin(ModuleId('unknown'))),
        hasLength(1),
      );
      expect(check(const [route], path: 'test/step_test.dart'), isEmpty);
      expect(check(const [route], owner: const PipelineOrigin()), isEmpty);
    });
  });
}

/// The texts of the `Text` widgets of a declaration, in order: the code of
/// the first argument of each.
final class _TextsOf extends RecursiveAstVisitor<void> {
  final List<String> texts = [];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.target == null && node.methodName.name == 'Text') {
      texts.add(node.argumentList.arguments.first.toSource());
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (node.constructorName.type.name.lexeme == 'Text') {
      texts.add(node.argumentList.arguments.first.toSource());
    }
    super.visitInstanceCreationExpression(node);
  }
}

/// The targets of the calls of the method [name] in a unit, in order.
final class _CallsOf extends RecursiveAstVisitor<void> {
  _CallsOf(this.name);

  final String name;

  final List<String> targets = [];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == name) targets.add('${node.target}');
    super.visitMethodInvocation(node);
  }
}
