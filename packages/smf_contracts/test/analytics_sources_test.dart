@TestOn('vm')
library;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:smf_contracts/bundles/analytics_role_bundle.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

import 'dart_files.dart';
import 'role_support.dart';
import 'support.dart';

/// The file of the two providers of the test app.
const _providersFile = ImportRef.app('fakes/fake_analytics.dart');

/// The file of the sources of the module `shop` of the test app.
const _shopFile = ImportRef.app('features/shop/shop_events.dart');

/// The file of the sources of the module `text_size` of the test app.
const _textSizeFile = ImportRef.app('core/text_size/text_size.dart');

/// The events of the module `shop`.
const _shopEvents = AnalyticsEvents(
  stream: FunctionRef('shopEvents', import: _shopFile),
  description: 'the steps of the checkout, with the number of items',
);

/// The user properties of the module `shop`.
const _shopProperties = AnalyticsUserProperties(
  listenable: FunctionRef('shopProperties', import: _shopFile),
  description: 'the kind of shop that the user looks at',
);

/// The user properties of the module `text_size`.
const _textSize = AnalyticsUserProperties(
  listenable: FunctionRef('textSizeProperties', import: _textSizeFile),
  description: 'the size of the texts that the user chose',
);

/// The implementations of the two providers of the test app.
final List<RoleData<Object>> _providers = [
  for (final name in ['First', 'Second'])
    dataOf<AnalyticsData>(
      analyticsRole,
      AnalyticsImplementation(
        type: const TypeRef('FakeAnalytics', import: _providersFile),
        create: FactoryRef('create$name', import: _providersFile),
      ),
      module: 'fake_${name.toLowerCase()}',
    ),
];

/// [source] as the data of the module [module].
RoleData<Object> _of(String module, AnalyticsData source) =>
    dataOf(analyticsRole, source, module: module);

/// The sources of the test app: those of the module `shop`, and the user
/// properties of the module `text_size`.
final List<RoleData<Object>> _sources = [
  _of('shop', _shopEvents),
  _of('shop', _shopProperties),
  _of('text_size', _textSize),
];

/// The template of the role in an app with two providers and the [sources].
Future<RenderedTemplate> _rendered(List<RoleData<Object>> sources) =>
    renderTemplate(
      analyticsRole,
      data: [..._providers, ...sources],
      choice: AnalyticsCollection.on,
    );

/// The code that [rendered] gives the phases of `bootstrap()`, each with its
/// phase.
List<(SocketRef, String)> _startUpOf(RenderedTemplate rendered) => [
      for (final contribution in rendered.elsewhere)
        if (contribution.fragment case final fragment?)
          (contribution.socket, fragment.code),
    ];

/// The section of the role in the README of the app of [rendered].
String _readmeOf(RenderedTemplate rendered) => rendered.elsewhere
    .singleWhere(
      (contribution) => contribution.socket == AppEntryRole.readmeSections,
    )
    .entryValue! as String;

/// The two providers of the test app. Each notes its calls after its
/// name, fails or holds a call when the test says so, and changes the
/// parameters that it gets.
const _fakeProviders = r'''
import 'dart:async';

import '../core/analytics/analytics_service.dart';

/// The calls that reached the providers, each after the name of its
/// provider, in order.
final List<String> calls = [];

/// The [calls] since it last asked.
List<String> takeCalls() {
  final taken = [...calls];
  calls.clear();
  return taken;
}

/// The calls that throw.
final Set<String> failing = {};

/// The calls that wait until their completer completes.
final Map<String, Completer<void>> held = {};

AnalyticsService createFirst() => FakeAnalytics('first');

AnalyticsService createSecond() => FakeAnalytics('second');

final class FakeAnalytics implements AnalyticsService {
  FakeAnalytics(this.name);

  final String name;

  /// Notes [call]. It throws at once rather than through its future.
  Future<void> _note(String call) {
    calls.add('$name: $call');
    if (failing.contains('$name: $call')) throw StateError('No backend.');
    return held['$name: $call']?.future ?? Future.value();
  }

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) {
    final noted = _note('$name $parameters');
    parameters?['provider'] = this.name;
    return noted;
  }

  @override
  Future<void> logSignIn({String? method, Map<String, Object>? parameters}) =>
      _note('sign in');

  @override
  Future<void> logSignUp({
    required String method,
    Map<String, Object>? parameters,
  }) => _note('sign up');

  @override
  Future<void> setAnalyticsCollectionEnabled(bool enabled) =>
      _note('collection $enabled');

  @override
  Future<void> setUserId(String? userId) => _note('user $userId');

  @override
  Future<void> setUserProperty({
    required String name,
    required String? value,
  }) => _note('$name=$value');
}
''';

/// The sources of the module `shop`, which knows nothing of the analytics.
const _shopSources = '''
import 'dart:async';

import 'package:flutter/foundation.dart';

final shop =
    StreamController<({String name, Map<String, Object> parameters})>.broadcast(
      sync: true,
    );

final shopKind = ValueNotifier<Map<String, String>>({});

/// Whether the functions of the shop throw.
bool shopBreaks = false;

/// Whether the stream of the shop ends without an error when nobody
/// listens to it any more.
bool shopEnds = true;

Stream<({String name, Map<String, Object> parameters})> shopEvents() =>
    shopBreaks
    ? throw StateError('No shop.')
    : shopEnds
    ? shop.stream
    : Stream.multi((controller) {
        controller.onCancel = () async => throw StateError('No end.');
      }, isBroadcast: true);

ValueListenable<Map<String, String>> shopProperties() =>
    shopBreaks ? throw StateError('No kinds.') : shopKind;
''';

/// The source of the module `text_size`, whose listenable is of a class of
/// its own, which throws when the test says so.
const _textSizeSource = '''
import 'package:flutter/foundation.dart';

final textSize = TextSize();

/// The size of the texts of the app.
final class TextSize extends ChangeNotifier
    implements ValueListenable<Map<String, String>> {
  Map<String, String>? _value = {'text_size': 'normal', 'text_font': 'serif'};

  /// How many listeners follow the size.
  int listeners = 0;

  @override
  Map<String, String> get value => _value ?? (throw StateError('No size.'));

  set value(Map<String, String>? value) {
    _value = value;
    notifyListeners();
  }

  @override
  void addListener(VoidCallback listener) {
    listeners++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    listeners--;
    super.removeListener(listener);
    if (_value == null) throw StateError('No listener.');
  }
}

ValueListenable<Map<String, String>> textSizeProperties() => textSize;
''';

/// Writes the file of the role of an app with the [sources], the providers
/// and the files of the sources.
Future<DartFiles> _app(List<RoleData<Object>> sources) async => DartFiles.write(
      {
        AnalyticsRole.file: (await _rendered(sources)).files.values.single,
        'lib/${_providersFile.uri}': _fakeProviders,
        'lib/${_shopFile.uri}': _shopSources,
        'lib/${_textSizeFile.uri}': _textSizeSource,
      },
      flutter: const {'foundation.dart': sessionFoundation},
    );

/// A script of the test app whose `main` runs [body] and sends what it put
/// into `notes`.
String _script(String body) => '''
import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:my_app/core/analytics/analytics_service.dart';
import 'package:my_app/core/text_size/text_size.dart';
import 'package:my_app/fakes/fake_analytics.dart';
import 'package:my_app/features/shop/shop_events.dart';

/// Lets the futures of the calls that nothing awaits complete.
Future<void> settle() => Future<void>.delayed(Duration.zero);

Future<void> main(List<String> arguments, SendPort port) async {
  final notes = <String, Object?>{};
  final analytics = createAnalyticsService();
$body
  port.send(notes);
}
''';

/// The calls [ofEach] as they reach the first provider and the second, one
/// call after another.
List<String> _toBoth(List<String> ofEach) => [
      for (final call in ofEach) ...['first: $call', 'second: $call'],
    ];

/// The feature `shop` of the test app, which feeds the role.
const _shop = ModuleDescriptor(
  id: ModuleId('shop'),
  description: 'Shop',
  kind: ModuleKinds.feature,
  feeds: {analyticsRole},
);

/// The template of a role that gives the analytics a source.
final _otherRole = TestRole<NoDsl>('games', feeds: {analyticsRole});

void main() {
  test(
      'an implementation of the analytics is one of the service roles, created '
      'with the app or asynchronously, and is named after its class', () {
    const file = ImportRef.app('core/backend/backend.dart');
    const type = TypeRef('BackendAnalytics', import: file);
    const factory = FactoryRef('createBackend', import: file);
    const sync = AnalyticsImplementation(type: type, create: factory);
    const async = AnalyticsImplementation.async(type: type, init: factory);

    for (final (data, isAsync) in [(sync, false), (async, true)]) {
      expect('$data', 'implementation BackendAnalytics');
      expect(data.implementation.type, type);
      expect(data.implementation.factory, factory);
      expect(data.implementation.isAsync, isAsync);
    }
  });

  group('a source of the analytics', () {
    test('is a function of a file of the app with a description of one line',
        () {
      expect(_shopEvents.problems(), isEmpty);
      expect(_shopProperties.problems(), isEmpty);
      expect('$_shopEvents', 'source of analytics events shopEvents');
      expect(
        '$_shopProperties',
        'source of user properties shopProperties',
      );

      const outside = ImportRef('package:shop/shop.dart');
      final long = 'a' * 101;
      for (final (what, problemsOf) in [
        (
          'The source of analytics events paid',
          (ImportRef import, String description) => AnalyticsEvents(
                stream: FunctionRef('paid', import: import),
                description: description,
              ).problems(),
        ),
        (
          'The source of user properties paid',
          (ImportRef import, String description) => AnalyticsUserProperties(
                listenable: FunctionRef('paid', import: import),
                description: description,
              ).problems(),
        ),
      ]) {
        expect(problemsOf(outside, 'the payments'), [
          '$what is of package:shop/shop.dart, which is no file of the app.',
        ]);
        expect(problemsOf(_shopFile, ' '), ['$what has no description.']);
        for (final text in [
          ' the payments',
          'the\npayments',
          'the\rpayments',
        ]) {
          expect(
            problemsOf(_shopFile, text).single,
            '$what has a description that is not one line of text without '
            'spaces around it.',
          );
        }
        // The README of the app puts a period after the description.
        expect(
          problemsOf(_shopFile, 'the payments.').single,
          '$what has a description that ends with a period, though the README '
          'of the app puts it inside a sentence.',
        );
        expect(problemsOf(_shopFile, 'a' * 100), isEmpty);
        expect(problemsOf(_shopFile, long), [
          '$what has a description of 101 characters; at most 100 fit.',
        ]);
      }
    });

    test('reaches the hooks of the role, in the order of the data', () {
      final input = inputOf(
        analyticsRole,
        data: [..._providers, ..._sources],
        choice: AnalyticsCollection.on,
      );

      expect(analyticsRole.eventsIn(input), [_shopEvents]);
      expect(
        analyticsRole.userPropertiesIn(input),
        [_shopProperties, _textSize],
      );
    });
  });

  group('the rules of the sources of the analytics', () {
    const ofShop = ModuleOrigin(ModuleId('shop'));

    /// A brick with the file of the role, which stands for a brick of the
    /// module.
    final brick = BrickContribution(analyticsRoleBundle);
    const inBrick = ImportRef.app('core/analytics/analytics_service.dart');

    List<SmfIssue> moduleIssues(
      List<AnalyticsData> sources, {
      List<Contribution> contributions = const [],
    }) =>
        analyticsRole.checkModule(
          ModuleRuleRequest(
            hook: RoleHookRequest(
              data: [for (final source in sources) _of('shop', source)],
              presentRoles: {analyticsRole},
              context: testContext,
            ),
            module: _shop,
            contributions: contributions,
          ),
        );

    test(
        'analytics.sources: a source whose function the bricks of the module '
        'generate passes, and one with problems or in another file is '
        'reported', () {
      expect(
        moduleIssues(
          const [
            AnalyticsEvents(
              stream: FunctionRef('events', import: inBrick),
              description: 'the payments',
            ),
            AnalyticsUserProperties(
              listenable: FunctionRef('properties', import: inBrick),
              description: 'the plan',
            ),
          ],
          contributions: [brick],
        ),
        isEmpty,
      );

      const path = 'lib/features/shop/shop_events.dart';
      final issues = moduleIssues([_shopEvents, _shopProperties]);
      expect(
        [for (final issue in issues) issue.message],
        [
          for (final source in [
            'shopEvents of a source of analytics events',
            'shopProperties of a source of user properties',
          ])
            allOf(
              startsWith('The function $source is in $path, '),
              endsWith('which the bricks of the module do not generate.'),
            ),
        ],
      );
      for (final issue in issues) {
        expect((issue.origin, issue.path), (ofShop, path));
      }
      expect(
        moduleIssues(const [
          AnalyticsEvents(
            stream: FunctionRef('shopEvents', import: _shopFile),
            description: '',
          ),
        ]).single.message,
        'The source of analytics events shopEvents has no description.',
      );
    });

    test(
        'analytics.sources: a source that the module gives twice is reported '
        'once, since the app would send what it gives twice', () {
      const events = AnalyticsEvents(
        stream: FunctionRef('events', import: inBrick),
        description: 'the payments',
      );
      const properties = AnalyticsUserProperties(
        listenable: FunctionRef('properties', import: inBrick),
        description: 'the plan',
      );
      final issues = moduleIssues(
        const [
          events,
          properties,
          events,
          // The function counts, whatever the description says.
          AnalyticsEvents(
            stream: FunctionRef('events', import: inBrick),
            description: 'the payments of the shop',
          ),
        ],
        contributions: [brick],
      );

      expect(
        issues.single.message,
        'The source of analytics events events is given more than once, so '
        'the app would send what it gives as many times.',
      );
      expect(issues.single.origin, ofShop);
    });

    test('the sources of the templates of roles are checked too', () {
      const unnamed = AnalyticsUserProperties(
        listenable: FunctionRef('level', import: _shopFile),
        description: '',
      );
      final origin = RoleTemplateOrigin(_otherRole);
      List<SmfIssue> issuesOf(ContributionOrigin origin) =>
          analyticsRole.template.validate(
            inputOf(
              analyticsRole,
              data: [
                ..._providers,
                analyticsRole.data(_shopEvents).withOrigin(origin),
                analyticsRole.data(unnamed).withOrigin(origin),
              ],
              choice: AnalyticsCollection.on,
            ),
          );

      final issue = issuesOf(origin).single;
      expect(
        issue.message,
        'The source of user properties level has no description.',
      );
      expect(issue.origin, origin);
      // The rule of the module reports those of a module.
      expect(issuesOf(ofShop), isEmpty);

      final twice = analyticsRole.template.validate(
        inputOf(
          analyticsRole,
          data: [
            ..._providers,
            for (var i = 0; i < 2; i++)
              analyticsRole.data(_shopEvents).withOrigin(origin),
          ],
          choice: AnalyticsCollection.on,
        ),
      );
      expect(
        twice.single.message,
        startsWith('The source of analytics events shopEvents is given more '
            'than once'),
      );
      expect(twice.single.origin, origin);
    });

    test(
        'analytics.source_functions: the function of a source is in its '
        'file, takes no arguments and returns the type of the source', () {
      List<SmfIssue> issuesOf({
        required String events,
        required String properties,
        bool parameter = false,
      }) =>
          analyticsRole.checkStructure(
            StructuralRuleRequest(
              hook: RoleHookRequest(
                data: [
                  _of('shop', _shopEvents),
                  _of('shop', _shopProperties),
                  // The module rule reports a function outside the app.
                  _of(
                    'shop',
                    const AnalyticsEvents(
                      stream: FunctionRef(
                        'paid',
                        import: ImportRef('package:shop/shop.dart'),
                      ),
                      description: 'the payments',
                    ),
                  ),
                ],
                presentRoles: {analyticsRole},
                context: testContext,
              ),
              files: {
                'lib/features/shop/shop_events.dart': DartFileIndex(
                  path: 'lib/features/shop/shop_events.dart',
                  declarations: [
                    for (final (name, type) in [
                      ('shopEvents', events),
                      ('shopProperties', properties),
                    ])
                      IndexedDeclaration(
                        name: name,
                        kind: DeclarationKind.function,
                        type: type,
                        parameters: [
                          if (parameter)
                            const IndexedParameter(
                              'user',
                              kind: ParameterKind.requiredPositional,
                            ),
                        ],
                      ),
                  ],
                ),
              },
            ),
          );

      expect(
        issuesOf(
          events: AnalyticsEvents.streamType,
          properties: AnalyticsUserProperties.listenableType,
        ),
        isEmpty,
      );
      final types = issuesOf(
        events: 'Stream<String>',
        properties: 'Map<String, String>',
      );
      expect(
        [for (final issue in types) issue.message],
        [
          allOf(
            startsWith('The function of the source of analytics events '
                'shopEvents: '),
            contains('must return Stream<({String name, Map<String, Object> '
                'parameters})>, not Stream<String>'),
          ),
          allOf(
            startsWith('The function of the source of user properties '
                'shopProperties: '),
            contains('must return ValueListenable<Map<String, String>>, not '
                'Map<String, String>'),
          ),
        ],
      );
      expect(
        [for (final issue in types) issue.hint],
        [
          for (final use in [
            'listens to the stream',
            'follows the ValueListenable<Map<String, String>>',
          ])
            endsWith('calls it without arguments, and $use that it returns.'),
        ],
      );
      for (final issue in types) {
        expect(issue.origin, ofShop);
      }
      expect(
        issuesOf(
          events: AnalyticsEvents.streamType,
          properties: AnalyticsUserProperties.listenableType,
          parameter: true,
        ),
        hasLength(2),
      );
    });

    test('the types of the sources are those of the code of a source', () {
      final functions = {
        for (final function in parseString(content: _shopSources)
            .unit
            .declarations
            .whereType<FunctionDeclaration>())
          function.name.lexeme: '${function.returnType}',
      };

      expect(functions, {
        'shopEvents': AnalyticsEvents.streamType,
        'shopProperties': AnalyticsUserProperties.listenableType,
      });
    });
  });

  group('the template of the analytics role in an app without sources', () {
    test('has no code, no note and no text about them', () async {
      final rendered = await _rendered(const []);

      expect(
        declarationsOf(rendered.files.values.single),
        isNot(contains('connectAnalytics')),
      );
      expect(_startUpOf(rendered), isEmpty);
      expect(rendered.notes, hasLength(1));
      expect(
        _readmeOf(rendered),
        allOf(
          isNot(contains('sends this on its own')),
          isNot(contains('connectAnalytics')),
          isNot(contains('is lost')),
          isNot(contains('Name it in the privacy policy')),
          isNot(contains('describe this installation')),
        ),
      );
    });
  });

  group('the template of the analytics role in an app with sources', () {
    test(
        'connects them in the last phase of bootstrap(), after the platform '
        'services and the DI container', () async {
      for (final sources in [
        _sources,
        for (final source in _sources) [source],
      ]) {
        final rendered = await _rendered(sources);
        final late = rendered.elsewhere.singleWhere(
          (contribution) => contribution.fragment != null,
        );

        expect(late.socket, AppEntryRole.bootstrapLate);
        expect(late.when, isEmpty);
        expect(late.fragment!.code, 'connectAnalytics();');
        expect(late.fragment!.imports, [
          const ImportRef.app('core/analytics/analytics_service.dart'),
        ]);
      }
    });

    test(
        'generates code that type-checks without an info, with events, with '
        'user properties and with both', () async {
      for (final sources in [
        [_sources[0]],
        [_sources[2]],
        _sources,
      ]) {
        final app = await _app(sources);
        try {
          expect(await app.analysisProblems(infos: true), isEmpty);
        } finally {
          app.delete();
        }
      }
    });

    test(
        'tells in the README what the app sends on its own, that an event is '
        'lost while collection is off, and when the user properties are set '
        'and may be held', () async {
      const lost = 'An event that comes while collection is off is lost';
      const ofInstallation = 'The user properties describe this installation '
          'of the app, not an account.';
      const held = 'A provider may hold the user properties until the app '
          'identifies a user';
      final both = _readmeOf(await _rendered(_sources));
      expect(
        both,
        allOf([
          contains('the app sends this on its own'),
          contains(
            '- Events: the steps of the checkout, with the number of items.\n'
            '- User properties: the kind of shop that the user looks at.\n'
            '- User properties: the size of the texts that the user chose.\n',
          ),
          contains('Name it in the privacy policy too:\n'),
          contains(ofInstallation),
          contains(lost),
          contains(held),
          contains('after `setUserId()` with the id of a user'),
          contains('after `setAnalyticsCollectionEnabled(true)`'),
          // The rest of the section is that of every app.
          startsWith('This app was generated with '
              '`--analytics-collection=on`: '),
          endsWith('This is not legal advice.\n'),
        ]),
      );

      final events = _readmeOf(await _rendered([_sources[0]]));
      expect(
        events,
        allOf(
          contains(lost),
          isNot(contains(held)),
          isNot(contains(ofInstallation)),
        ),
      );
      final properties = _readmeOf(await _rendered([_sources[2]]));
      expect(
        properties,
        allOf(
          isNot(contains(lost)),
          contains(held),
          contains(ofInstallation),
        ),
      );
    });

    test(
        'tells coding agents where the sources are connected, with the names '
        'of the code', () async {
      const connect = 'connectAnalytics';
      for (final (sources, names) in [
        (_sources, [connect, '_connectEvents', '_connectUserProperties']),
        ([_sources[0]], [connect, '_connectEvents']),
        ([_sources[2]], [connect, '_connectUserProperties']),
      ]) {
        final rendered = await _rendered(sources);
        final note = rendered.notes.last;

        expect(rendered.notes, hasLength(2));
        expect(note.entryKey, analyticsRole.description);
        expectNamesOfCode(
          note.entryValue! as AgentNote,
          {AnalyticsRole.file: names},
          files: rendered.files,
        );
        for (final name in ['_connectEvents', '_connectUserProperties']) {
          expect(
            (note.entryValue! as AgentNote).text.contains(name),
            names.contains(name),
            reason: '$name with $names',
          );
        }
        expect(
          (note.entryValue! as AgentNote)
              .text
              .contains('never holds data of an account'),
          names.contains('_connectUserProperties'),
          reason: 'The app sets the user properties for each user who signs '
              'in, so those of an account would reach the next one.',
        );
      }
    });
  });

  group('connectAnalytics()', () {
    late DartFiles app;

    setUpAll(() async => app = await _app(_sources));

    tearDownAll(() => app.delete());

    test(
        'logs every event of a source with every provider, each with '
        'parameters of its own', () async {
      final notes = await app.run(
        _script('''
  connectAnalytics();
  takeCalls();
  final parameters = <String, Object>{'items': 2};
  shop.add((name: 'checkout_opened', parameters: parameters));
  await settle();
  shop.add((name: 'checkout_paid', parameters: const {}));
  await settle();
  notes['calls'] = takeCalls();
  notes['parameters'] = parameters;
  notes['printed'] = debugPrinted;
'''),
      );

      expect(notes, {
        'calls': _toBoth([
          'checkout_opened {items: 2}',
          'checkout_paid {}',
        ]),
        'parameters': {'items': 2},
        'printed': <Object?>[],
      });
    });

    test(
        'sets every user property at once, a property again when its value '
        'changes, and clears one whose key left the map', () async {
      final notes = await app.run(
        _script('''
  notes['before'] = takeCalls();
  connectAnalytics();
  notes['start'] = takeCalls();
  textSize.value = {'text_size': 'large', 'text_font': 'serif'};
  notes['a change'] = takeCalls();
  shopKind.value = {'shop_kind': 'books'};
  notes['a first value'] = takeCalls();
  textSize.value = {'text_size': 'large'};
  notes['a key that left'] = takeCalls();
  textSize.value = {'text_size': 'large', 'text_font': 'mono'};
  notes['a key that came back'] = takeCalls();
  notes['printed'] = debugPrinted;
'''),
      );

      expect(notes, {
        'before': <Object?>[],
        'start': _toBoth(['text_size=normal', 'text_font=serif']),
        'a change': _toBoth(['text_size=large']),
        'a first value': _toBoth(['shop_kind=books']),
        'a key that left': _toBoth(['text_font=null']),
        'a key that came back': _toBoth(['text_font=mono']),
        'printed': <Object?>[],
      });
    });

    test(
        'sees a change of a map that a source changes in place, since it '
        'keeps a copy of the last one', () async {
      final notes = await app.run(
        _script('''
  connectAnalytics();
  takeCalls();
  final size = textSize.value;
  size['text_size'] = 'large';
  textSize.value = size;
  notes['a change in place'] = takeCalls();
'''),
      );

      expect(notes, {
        'a change in place': _toBoth(['text_size=large']),
      });
    });

    test(
        'has the future of setUserId() wait until every provider has the '
        'user properties again', () async {
      final notes = await app.run(
        _script('''
  connectAnalytics();
  takeCalls();
  final hanging = held['first: text_font=serif'] = Completer<void>();
  var done = false;
  final signIn = analytics.setUserId('ada').then((_) => done = true);
  await settle();
  notes['while the first does not answer'] = done;
  hanging.complete();
  await signIn;
  notes['once it answers'] = done;
'''),
      );

      expect(notes, {
        'while the first does not answer': false,
        'once it answers': true,
      });
    });

    test(
        'has the service set the user properties again once a provider has '
        'the id of a user, and not when the id is cleared', () async {
      final notes = await app.run(
        _script('''
  await analytics.setUserId('early');
  notes['before'] = takeCalls();
  connectAnalytics();
  textSize.value = {'text_size': 'large'};
  takeCalls();
  await analytics.setUserId('ada');
  notes['an id'] = takeCalls();
  await analytics.setUserId(null);
  notes['no id'] = takeCalls();
'''),
      );

      expect(notes, {
        'before': _toBoth(['user early']),
        // Each provider gets the properties after the id, one that was
        // cleared among them.
        'an id': [
          ..._toBoth(['user ada']),
          for (final provider in ['first', 'second']) ...[
            '$provider: text_size=large',
            '$provider: text_font=null',
          ],
        ],
        'no id': _toBoth(['user null']),
      });
    });

    test(
        'has the service set the user properties again once collection is '
        'on, and not when it goes off', () async {
      final notes = await app.run(
        _script('''
  connectAnalytics();
  takeCalls();
  await analytics.setAnalyticsCollectionEnabled(false);
  notes['off'] = takeCalls();
  await analytics.setAnalyticsCollectionEnabled(true);
  notes['on'] = takeCalls();
'''),
      );

      expect(notes, {
        'off': _toBoth(['collection false']),
        'on': [
          ..._toBoth(['collection true']),
          for (final provider in ['first', 'second']) ...[
            '$provider: text_size=normal',
            '$provider: text_font=serif',
          ],
        ],
      });
    });

    test(
        'has a provider that does not answer, or that fails, hold back no '
        'user property of another, and none of its own others', () async {
      final notes = await app.run(
        _script('''
  connectAnalytics();
  takeCalls();
  final hanging = held['first: user ada'] = Completer<void>();
  failing.add('second: text_size=normal');
  final signIn = analytics.setUserId('ada');
  await settle();
  notes['while the first does not answer'] = takeCalls();
  // A change that comes meanwhile is the last that the first provider gets.
  textSize.value = {'text_size': 'large', 'text_font': 'serif'};
  await settle();
  takeCalls();
  hanging.complete();
  await signIn;
  notes['once it answers'] = takeCalls();
  notes['printed'] = debugPrinted;
'''),
      );

      expect(notes, {
        'while the first does not answer': [
          ..._toBoth(['user ada']),
          'second: text_size=normal',
          'second: text_font=serif',
        ],
        'once it answers': [
          'first: text_size=large',
          'first: text_font=serif',
        ],
        'printed': [
          'The analytics service FakeAnalytics failed: Bad state: No backend.',
        ],
      });
    });

    test(
        'prints what a stream throws as the last connection ends, and it '
        'reaches nobody', () async {
      final notes = await app.run(
        _script(r'''
  final uncaught = <String>[];
  await runZonedGuarded(() async {
    shopEnds = false;
    connectAnalytics();
    connectAnalytics();
    await settle();
  }, (error, _) => uncaught.add('$error'));
  notes['uncaught'] = uncaught;
  notes['printed'] = debugPrinted;
'''),
      );

      const printed = 'shopEvents() gave an error, which the analytics leave '
          'out: Bad state: No end.';
      expect(notes, {
        'uncaught': <Object?>[],
        'printed': [printed],
      });
    });

    test('ends the connections of the last call when it runs again', () async {
      final notes = await app.run(
        _script('''
  connectAnalytics();
  shopKind.value = {'shop_kind': 'books'};
  shopKind.value = {};
  connectAnalytics();
  takeCalls();
  shop.add((name: 'checkout_opened', parameters: const {}));
  textSize.value = {'text_size': 'large', 'text_font': 'serif'};
  await settle();
  notes['calls'] = takeCalls();
  notes['listeners'] = textSize.listeners;
  await analytics.setUserId('ada');
  // What the last connection cleared belongs to it.
  notes['an id'] = [
    for (final call in takeCalls())
      if (call.contains('shop_kind')) call,
  ];
'''),
      );

      expect(notes, {
        'calls': unorderedEquals(
          _toBoth(['checkout_opened {}', 'text_size=large']),
        ),
        'listeners': 1,
        'an id': <Object?>[],
      });
    });

    test(
        'connects each source on its own: one that throws keeps no other '
        'from the analytics, does not reach the start of the app, and shows '
        'in debug mode', () async {
      final notes = await app.run(
        _script('''
  shopBreaks = true;
  connectAnalytics();
  notes['start'] = takeCalls();
  notes['printed'] = [...debugPrinted];
  debugPrinted.clear();

  shopBreaks = false;
  connectAnalytics();
  takeCalls();
  shop.addError(StateError('No step.'));
  shop.add((name: 'checkout_opened', parameters: const {}));
  await settle();
  notes['after an error of the stream'] = takeCalls();
  notes['printed of the stream'] = [...debugPrinted];
  debugPrinted.clear();

  textSize.value = null;
  notes['a value that throws'] = takeCalls();
  // The listener of the source throws as it is removed.
  connectAnalytics();
  notes['again'] = takeCalls();
  notes['printed of the value'] = [...debugPrinted];
  textSize.value = {'text_size': 'large'};
  shop.add((name: 'checkout_paid', parameters: const {}));
  await settle();
  notes['at last'] = takeCalls();
'''),
      );

      const failed = 'so the app sends nothing of it to the analytics: Bad '
          'state:';
      // The source stays connected, and what it gives next is sent.
      const gaveError = 'gave an error, which the analytics leave out: Bad '
          'state:';
      expect(notes, {
        'start': _toBoth(['text_size=normal', 'text_font=serif']),
        'printed': [
          'shopEvents() failed, $failed No shop.',
          'shopProperties() failed, $failed No kinds.',
        ],
        'after an error of the stream': _toBoth(['checkout_opened {}']),
        'printed of the stream': [
          'shopEvents() $gaveError No step.',
        ],
        'a value that throws': <Object?>[],
        'again': <Object?>[],
        // At the change, as the listener is removed, and as the source is
        // connected again.
        'printed of the value': [
          for (final what in ['size', 'listener', 'size'])
            'textSizeProperties() $gaveError No $what.',
        ],
        'at last': _toBoth(['text_size=large', 'checkout_paid {}']),
      });
    });
  });
}
