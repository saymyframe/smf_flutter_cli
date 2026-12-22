import 'dart:convert';

import 'package:mason/mason.dart' show MasonBundle, MasonBundledFile;
import 'package:smf_contracts/smf_contracts.dart';

/// The brick [name] with the text files [files], each by its path in the
/// app.
MasonBundle _bundle(String name, Map<String, String> files) => MasonBundle(
      name: name,
      description: name,
      version: '0.1.0',
      files: [
        for (final MapEntry(key: path, value: text) in files.entries)
          MasonBundledFile(path, base64.encode(utf8.encode(text)), 'text'),
      ],
    );

/// A provider of the preferences role for the tests, whose preferences keep
/// the settings in memory, in plain Dart: over `savedPreferences`, a map
/// that stands for the storage of a device, which each open of the
/// preferences reads anew and each write changes. While `writeError` is
/// set, a write fails with it and saves nothing.
///
/// So the code of the app that keeps a setting runs with the Dart SDK
/// alone, and a test sets what an earlier launch saved, and reads what
/// this one did.
final class MemoryPreferencesModule extends SmfModule {
  /// Creates the module.
  const MemoryPreferencesModule();

  /// The id of the module.
  static const id = ModuleId('memory_preferences');

  /// The path below `lib/` of the file of the preferences.
  static const file = 'core/preferences/memory_app_preferences.dart';

  static const _file = ImportRef.app(file);

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Preferences in memory (test)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(preferencesRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(_bundle('memory_preferences', {'lib/$file': _code})),
        preferencesRole.data(
          const RoleImplementation(
            type: TypeRef('MemoryAppPreferences', import: _file),
            create: FactoryRef('createMemoryAppPreferences', import: _file),
          ),
        ),
      ];

  static const _code = '''
import 'app_preferences.dart';

/// What the device has saved: each open of the preferences reads it anew,
/// and each write changes it.
final Map<String, Object> savedPreferences = {};

/// What the writes fail with, or `null` while they save.
Object? writeError;

/// Opens the preferences with what [savedPreferences] have.
AppPreferences createMemoryAppPreferences() =>
    MemoryAppPreferences(Map.of(savedPreferences));

/// The preferences of the tests, in memory.
final class MemoryAppPreferences implements AppPreferences {
  /// Creates the preferences that have read [_values].
  MemoryAppPreferences(this._values);

  final Map<String, Object> _values;

  T? _read<T>(String key) => switch (_values[key]) {
    final T value => value,
    _ => null,
  };

  Future<void> _write(String key, Object value) async {
    // A write takes a moment, as that of a device does.
    await Future<void>.delayed(Duration.zero);
    if (writeError case final error?) throw error;
    _values[key] = value;
    savedPreferences[key] = value;
  }

  @override
  String? getString(String key) => _read<String>(key);

  @override
  bool? getBool(String key) => _read<bool>(key);

  @override
  int? getInt(String key) => _read<int>(key);

  @override
  double? getDouble(String key) => _read<double>(key);

  @override
  List<String>? getStringList(String key) => switch (_read<List<String>>(key)) {
    final list? => List.of(list),
    null => null,
  };

  @override
  Future<void> setString(String key, String value) => _write(key, value);

  @override
  Future<void> setBool(String key, bool value) => _write(key, value);

  @override
  Future<void> setInt(String key, int value) => _write(key, value);

  @override
  Future<void> setDouble(String key, double value) => _write(key, value);

  @override
  Future<void> setStringList(String key, List<String> value) =>
      _write(key, List.of(value));

  @override
  Future<void> remove(String key) async {
    await Future<void>.delayed(Duration.zero);
    if (writeError case final error?) throw error;
    _values.remove(key);
    savedPreferences.remove(key);
  }
}
''';
}

/// A provider of the analytics role for the tests, whose service only notes
/// each call that reaches it in `analyticsCalls`, as the name of its method
/// followed by its arguments, in plain Dart.
///
/// So a test reads what the app gives the analytics on its own, whichever
/// module provides the role in the app of a user.
final class MemoryAnalyticsModule extends SmfModule {
  /// Creates the module.
  const MemoryAnalyticsModule();

  /// The id of the module.
  static const id = ModuleId('memory_analytics');

  /// The path below `lib/` of the file of the service.
  static const file = 'core/analytics/memory_analytics_service.dart';

  static const _file = ImportRef.app(file);

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Analytics in memory (test)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(analyticsRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(_bundle('memory_analytics', {'lib/$file': _code})),
        analyticsRole.data(
          const AnalyticsImplementation(
            type: TypeRef('MemoryAnalyticsService', import: _file),
            create: FactoryRef('createMemoryAnalyticsService', import: _file),
          ),
        ),
      ];

  static const _code = '''
import 'analytics_service.dart';

/// Each call that reached the service: its method and its arguments.
final List<List<Object?>> analyticsCalls = [];

/// Creates the service.
AnalyticsService createMemoryAnalyticsService() =>
    const MemoryAnalyticsService();

/// The analytics of the tests, which note each call in [analyticsCalls].
final class MemoryAnalyticsService implements AnalyticsService {
  /// Creates the service.
  const MemoryAnalyticsService();

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async =>
      analyticsCalls.add(['logEvent', name, parameters]);

  @override
  Future<void> logSignIn({
    String? method,
    Map<String, Object>? parameters,
  }) async => analyticsCalls.add(['logSignIn', method, parameters]);

  @override
  Future<void> logSignUp({
    required String method,
    Map<String, Object>? parameters,
  }) async => analyticsCalls.add(['logSignUp', method, parameters]);

  @override
  Future<void> setAnalyticsCollectionEnabled(bool enabled) async =>
      analyticsCalls.add(['setAnalyticsCollectionEnabled', enabled]);

  @override
  Future<void> setUserId(String? userId) async =>
      analyticsCalls.add(['setUserId', userId]);

  @override
  Future<void> setUserProperty({
    required String name,
    required String? value,
  }) async => analyticsCalls.add(['setUserProperty', name, value]);
}
''';
}

/// A feature for the tests with one route, `/<name>`, which can start the
/// app, and whose screen is `<Name>Screen`.
final class StartFeature extends SmfModule {
  /// Creates the feature [name].
  const StartFeature(this.name);

  /// The id of the feature and the name of its route.
  final String name;

  /// The id of the module.
  ModuleId get id => ModuleId(name);

  String get _screen => '${name[0].toUpperCase()}${name.substring(1)}Screen';

  String get _screenFile => 'features/$name/${name}_screen.dart';

  @override
  ModuleDescriptor get descriptor => ModuleDescriptor(
        id: id,
        description: 'The feature $name (test)',
        kind: ModuleKinds.feature,
      );

  @override
  List<Contribution> contribute(ModuleContext context) {
    final tag = RouterRole.screenAnnotations((feature: id, screen: _screen));
    return [
      BrickContribution(
        _bundle(name, {
          'lib/$_screenFile': [
            "import 'package:flutter/widgets.dart';",
            '',
            '/// A screen of the tests.',
            '{{{${tag.tag}}}}',
            'class $_screen extends StatelessWidget {',
            '  /// Creates the screen.',
            '  const $_screen({super.key});',
            '',
            '  @override',
            '  Widget build(BuildContext context) => const SizedBox();',
            '}',
            '',
          ].join('\n'),
        }),
      ),
      routerRole.data(
        RoutesData([
          Route(
            '/',
            name: name,
            screen: ScreenRef(_screen, import: ImportRef.app(_screenFile)),
            startCandidate: true,
          ),
        ]),
      ),
    ];
  }
}

/// A module for the tests with a step of the onboarding, which it gives the
/// onboarding screen role in an app with that role: `ask`, whose action
/// and condition are top-level functions of a file of its brick, and whose
/// texts are in English, since the module does not list the localization
/// role.
final class StepsModule extends SmfModule {
  /// Creates the module.
  const StepsModule();

  /// The id of the module.
  static const id = ModuleId('steps');

  /// The path below `lib/` of the file of the functions of the step.
  static const file = 'core/steps/steps.dart';

  static const _file = ImportRef.app(file);

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A step of the onboarding (test)',
        kind: ModuleKinds.infrastructure,
        uses: {onboardingScreenRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(
          _bundle('steps', {
            'lib/$file': [
              "import 'package:flutter/widgets.dart';",
              '',
              '/// Asks for something, as the action of the step does.',
              'Future<void> askSomething(BuildContext context) async {}',
              '',
              '/// Whether the onboarding shows the step.',
              'bool somethingUnasked() => true;',
              '',
            ].join('\n'),
          }),
        ),
        onboardingScreenRole.data(
          const OnboardingStep(
            name: 'ask',
            stage: OnboardingStage.permission,
            icon: Fragment(
              'Icons.help_outline',
              imports: [ImportRef('package:flutter/material.dart')],
            ),
            title: LocalizedText('askTitle', en: 'A step that asks'),
            text: LocalizedText('askText', en: 'Something is asked here.'),
            action: LocalizedText('askAction', en: 'Ask'),
            later: LocalizedText('askLater', en: 'Not now'),
            run: FunctionRef('askSomething', import: _file),
            showIf: FunctionRef('somethingUnasked', import: _file),
          ),
        ),
      ];
}
