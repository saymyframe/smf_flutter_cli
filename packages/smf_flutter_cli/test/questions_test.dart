import 'dart:convert';

import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_flutter_cli/setup_steps.dart';
import 'package:smf_flutter_cli/smf_flutter_cli.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';

/// A question that `smf create` asked: its message and the choices it
/// showed.
typedef _Question = ({String message, List<String> shown});

/// Answers the questions of a run in a terminal from a script, which gives
/// each question the starts of the choices to pick, and records them.
final class _Prompter implements SmfPrompter {
  _Prompter(this._answers);

  final Map<String, List<String>> _answers;

  final List<_Question> asked = [];

  /// What each question of many answers offers selected, by its message.
  final Map<String, List<String>> selected = {};

  List<T> _pick<T extends Object>(
    String message,
    List<T> choices,
    String Function(T choice)? display,
  ) {
    final shown = [
      for (final choice in choices) display?.call(choice) ?? '$choice',
    ];
    asked.add((message: message, shown: shown));
    final answer = _answers.entries
        .firstWhere(
          (entry) => message.startsWith(entry.key),
          orElse: () => throw StateError('Unexpected question: $message'),
        )
        .value;
    return [
      for (final start in answer)
        choices[shown.indexWhere((label) => label.startsWith(start))],
    ];
  }

  @override
  Future<T> select<T extends Object>(
    String message,
    List<T> choices, {
    String Function(T choice)? display,
    T? defaultValue,
  }) async =>
      _pick(message, choices, display).single;

  @override
  Future<List<T>> multiSelect<T extends Object>(
    String message,
    List<T> choices, {
    String Function(T choice)? display,
    List<T> defaultValues = const [],
  }) async {
    selected[message] = [
      for (final value in defaultValues) display?.call(value) ?? '$value',
    ];
    return _pick(message, choices, display);
  }

  /// The step of a module that is skippable asks before it runs: this answers
  /// yes when a question of the script starts the message, and fails on any
  /// other question.
  @override
  Future<bool> confirm(String message, {bool defaultValue = false}) async {
    asked.add((message: message, shown: const []));
    final answer = _answers.entries
        .firstWhere(
          (entry) => message.startsWith(entry.key),
          orElse: () => throw StateError('Unexpected question: $message'),
        )
        .value;
    return answer.single == 'yes';
  }

  @override
  Future<String> input(String message, {String? defaultValue}) =>
      throw StateError('Unexpected question: $message');
}

/// Records what the run reports.
final class _Logger implements SmfLogger {
  final List<String> lines = [];

  /// Those of the [lines] that the run reported as warnings.
  final List<String> warnings = [];

  /// Those of the [lines] that the run reported as information.
  final List<String> infos = [];

  @override
  void info(String message) {
    lines.add(message);
    infos.add(message);
  }

  @override
  void detail(String message) {}

  @override
  void warn(String message) {
    lines.add(message);
    warnings.add(message);
  }

  @override
  void error(String message) => lines.add(message);

  @override
  void success(String message) => lines.add(message);

  @override
  SmfProgress progress(String message) => _Progress();
}

final class _Progress implements SmfProgress {
  @override
  void update(String message) {}

  @override
  void complete([String? message]) {}

  @override
  void fail([String? message]) {}
}

/// Runs every command with success, as the tools that `smf create` runs
/// in the new app would.
final class _Commands implements SmfProcessRunner {
  @override
  Future<SmfProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String> environment = const {},
    bool runInShell = false,
    void Function(String line)? onOutput,
    Duration? timeout,
  }) async =>
      const SmfProcessResult(exitCode: 0);

  @override
  Future<int> runInteractive(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String> environment = const {},
    bool runInShell = false,
  }) async =>
      0;
}

/// What a run of `smf create` in a terminal did: its exit code, the
/// questions it asked, what it reported, which of that as warnings and
/// which as information, and the file system with the app.
typedef _Run = ({
  int code,
  List<_Question> asked,
  Map<String, List<String>> selected,
  List<String> lines,
  List<String> warnings,
  List<String> infos,
  MemoryFileSystem files,
});

/// Runs `smf create my_app` with [options] and the modules of the CLI in a
/// terminal that answers with [answers], on a machine with a Flutter SDK
/// whose commands all succeed; the app goes to `/work/my_app`. The steps by
/// hand of the app lead to their guide on the site of SMF, as in `runCli`.
Future<_Run> _create(
  Map<String, List<String>> answers, {
  List<String> options = const [],
}) async {
  final files = MemoryFileSystem.test();
  files.directory('/sdk/bin/cache/dart-sdk').createSync(recursive: true);
  files.file('/sdk/bin/cache/flutter.version.json').writeAsStringSync(
        '{"flutterVersion": "3.44.2", "dartSdkVersion": "3.12.2"}',
      );
  for (final tool in ['flutter', 'dart']) {
    files.file('/sdk/bin/$tool').createSync();
  }
  files.directory('/work').createSync();
  files.currentDirectory = '/work';
  final prompter = _Prompter(answers);
  final logger = _Logger();
  final code = await runSmf(
    ['create', 'my_app', '--org', 'com.example', ...options],
    modules: smfModules,
    hostFor: ({required verbose}) => SmfHost(
      prompter: prompter,
      processRunner: _Commands(),
      logger: logger,
      fileSystem: files,
      environmentVariables: const {'PATH': '/sdk/bin'},
      operatingSystem: HostOperatingSystem.macos,
      hasTerminal: true,
    ),
    setupLink: setupGuideLinkOf,
  );
  return (
    code: code,
    asked: prompter.asked,
    selected: prompter.selected,
    lines: logger.lines,
    warnings: logger.warnings,
    infos: logger.infos,
    files: files,
  );
}

/// How a run in a terminal offers the feature `sign_in`.
const _signInChoice = 'sign_in — Sign-in, sign-up and password reset with '
    "email or the app's ways to sign in, and an account screen";

/// How a run in a terminal offers the feature `paywall`.
const _paywallChoice = 'paywall — A paywall with the plans of the purchases '
    'of the app, and a subscription screen';

/// How a run in a terminal offers the feature `update_required`.
const _updateRequiredChoice = 'update_required — A screen in place of the '
    'app below the lowest version of remote config';

void main() {
  test('a run in a terminal offers home selected, and no other module',
      () async {
    final run = await _create({
      'Features': ['home'],
      'Infrastructure': [],
      'Layout': ['None'],
      'Onboarding screen': ['None'],
      'Settings screen': ['None'],
      'State management': ['bloc'],
      'Theme': ['None'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['None'],
      'Dependency injection': ['None'],
      'Events': ['None'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Preferences': ['None'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    expect(run.selected['Features: which do you want?'], [
      startsWith('home — '),
    ]);
    expect(run.selected['Infrastructure: which do you want?'], isEmpty);
    expect(run.selected['Crash reporting: which module provides it?'], isEmpty);
    expect(run.selected['Analytics: which module provides it?'], isEmpty);
  });

  test(
      'a run in a terminal asks for the features first, and not for the '
      'router once the app has home', () async {
    final run = await _create({
      'Features': ['home'],
      'Infrastructure': [],
      'Layout': ['None'],
      'Onboarding screen': ['None'],
      'Settings screen': ['None'],
      'State management': ['bloc'],
      'Theme': ['None'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['None'],
      'Dependency injection': ['None'],
      'Events': ['None'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Preferences': ['None'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    expect(run.asked.map((question) => question.message), [
      'Features: which do you want?',
      'Infrastructure: which do you want?',
      'Layout: which module provides it?',
      'Settings screen: which module provides it?',
      'Onboarding screen: which module provides it?',
      'Localization: which module provides it?',
      'Theme: which module provides it?',
      'Push messages: which module provides it?',
      'Notifications: which module provides it?',
      'Store reviews: which module provides it?',
      'Preferences: which module provides it?',
      'Dependency injection: which module provides it?',
      'State management: which module provides it?',
      'Events: which module provides it?',
      'Authentication: which module provides it?',
      'REST API: which module provides it?',
      'Purchases: which module provides it?',
      'Ads: which module provides it?',
      'Feedback: which module provides it?',
      'Crash reporting: which module provides it?',
      'Analytics: which module provides it?',
      'Values in .env: which module provides it?',
      'Remote config: which module provides it?',
      'App icon: which module provides it?',
      'Splash screen: which module provides it?',
      'CI: which module provides it?',
    ]);
    expect(run.asked[0].shown, [
      'home — Start screen with a welcome and the next steps',
      _signInChoice,
      _paywallChoice,
      _updateRequiredChoice,
    ]);
    expect(run.asked[1].shown, [
      'firebase_core — Firebase with firebase_core',
      'google_sign_in — Google sign-in on Android and iOS with google_sign_in',
      'apple_sign_in — Sign in with Apple on iOS with sign_in_with_apple',
    ]);
    expect(run.asked[2].shown, [
      'bottom_tabs — Tabs in a bar at the bottom of the app',
      'None',
    ]);
    expect(run.asked[3].shown, [
      'settings — Settings screen with the settings of the modules',
      'None',
    ]);
    // The roles come in the order in which the modules of the list bring
    // them: the layout, with the router, brings the localization, whose
    // labels it shows. The theme follows, then the push messages before the
    // notifications that their role requires, the store reviews, and then
    // the preferences of the localization, the theme, the notifications and
    // the store reviews and the DI container, all before the state managers.
    expect(run.asked.last.shown, [
      'github_actions — CI on GitHub Actions',
      'None',
    ]);
    expect(run.asked[12].shown, [
      'bloc — BLoC with flutter_bloc',
      'riverpod — Riverpod with flutter_riverpod',
      'None',
    ]);
    // go_router is the only module that provides the router.
    expect(
      run.lines,
      contains(
        'Adding go_router: the only provider of the router role, which home '
        'requires.',
      ),
    );
    final app = run.files.directory('/work/my_app');
    expect(
      app.childFile('lib/features/home/home_screen.dart').existsSync(),
      isTrue,
    );
    expect(
      app
          .childFile('lib/core/router/app_router_factory.dart')
          .readAsStringSync(),
      allOf(
        contains("initialLocation: '/home',"),
        isNot(contains('StatefulShellRoute')),
      ),
    );
    expect(app.childDirectory('lib/core/layout').existsSync(), isFalse);
    expect(app.childDirectory('lib/core/di').existsSync(), isFalse);
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      allOf(contains('  go_router: '), contains('  flutter_bloc: ')),
    );
  });

  test(
      'a run in a terminal offers bottom tabs as the layout, which shows the '
      'features', () async {
    final run = await _create({
      'Features': ['home'],
      'Infrastructure': [],
      'Layout': ['bottom_tabs'],
      'Onboarding screen': ['None'],
      'Settings screen': ['None'],
      'State management': ['riverpod'],
      'Theme': ['None'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['None'],
      'Dependency injection': ['None'],
      'Events': ['None'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Preferences': ['None'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    expect(run.asked.map((question) => question.message), [
      'Features: which do you want?',
      'Infrastructure: which do you want?',
      'Layout: which module provides it?',
      'Settings screen: which module provides it?',
      'Onboarding screen: which module provides it?',
      'Localization: which module provides it?',
      'Theme: which module provides it?',
      'Push messages: which module provides it?',
      'Notifications: which module provides it?',
      'Store reviews: which module provides it?',
      'Preferences: which module provides it?',
      'Dependency injection: which module provides it?',
      'State management: which module provides it?',
      'Events: which module provides it?',
      'Authentication: which module provides it?',
      'REST API: which module provides it?',
      'Purchases: which module provides it?',
      'Ads: which module provides it?',
      'Feedback: which module provides it?',
      'Crash reporting: which module provides it?',
      'Analytics: which module provides it?',
      'Values in .env: which module provides it?',
      'Remote config: which module provides it?',
      'App icon: which module provides it?',
      'Splash screen: which module provides it?',
      'CI: which module provides it?',
    ]);
    expect(
      run.lines,
      contains(
        'Adding go_router: the only provider of the router role, which home '
        'requires.',
      ),
    );
    final app = run.files.directory('/work/my_app');
    expect(
      app.childFile('lib/core/layout/app_shell.dart').readAsStringSync(),
      contains('class AppShell extends StatelessWidget'),
    );
    expect(
      app
          .childFile('lib/core/router/app_router_factory.dart')
          .readAsStringSync(),
      allOf(
        contains('StatefulShellRoute.indexedStack('),
        contains('destinations: appDestinations,'),
        contains("initialLocation: '/home',"),
      ),
    );
    // The tab of the start screen, whose label is in English in an app
    // without a module that keeps its texts.
    expect(
      app.childFile('lib/core/layout/destination.dart').readAsStringSync(),
      allOf(
        contains('Destination(label: _homeHomeLabel, icon: Icons.home),'),
        contains("String _homeHomeLabel(BuildContext context) => 'Home';"),
      ),
    );
  });

  test(
      'a run in a terminal asks which module provides the settings screen '
      'after the layout, and offers settings, which the layout shows after '
      'the start screen', () async {
    final run = await _create({
      'Features': ['home'],
      'Infrastructure': [],
      'Layout': ['bottom_tabs'],
      'Onboarding screen': ['None'],
      'Settings screen': ['settings'],
      'State management': ['None'],
      'Theme': ['None'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['None'],
      'Dependency injection': ['None'],
      'Events': ['None'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Preferences': ['None'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    final messages = [for (final question in run.asked) question.message];
    final settings = messages.indexOf(
      'Settings screen: which module provides it?',
    );
    // Both roles require the router, so their questions come before its
    // own, in the order of the roles of the registry: the layout first,
    // which the router role uses, so it comes with the router, and then the
    // settings screen, which comes with the settings module.
    expect(settings, messages.indexOf('Layout: which module provides it?') + 1);
    expect(run.asked[settings].shown, [
      'settings — Settings screen with the settings of the modules',
      'None',
    ]);
    // The module provides a role, so it is not among the features to pick.
    expect(run.asked[0].shown, [
      'home — Start screen with a welcome and the next steps',
      _signInChoice,
      _paywallChoice,
      _updateRequiredChoice,
    ]);
    expect(
      run.lines,
      contains(
        'Adding go_router: the only provider of the router role, which home '
        'requires.',
      ),
    );
    final app = run.files.directory('/work/my_app');
    expect(
      app
          .childFile('lib/features/settings/settings_screen.dart')
          .readAsStringSync(),
      allOf(
        contains('class SettingsScreen extends StatelessWidget'),
        // No module of this app has a setting, so the screen has its note
        // for the developer of the app.
        contains('class _NoSettings extends StatelessWidget'),
      ),
    );
    // The tabs are Home and Settings, in the order of the list of modules,
    // and the app starts on the start screen.
    final destinations =
        app.childFile('lib/core/layout/destination.dart').readAsStringSync();
    final home = destinations.indexOf(
      'Destination(label: _homeHomeLabel, icon: Icons.home),',
    );
    expect(home, isNonNegative);
    expect(
      destinations.indexOf(
        'Destination(label: _settingsSettingsLabel, icon: Icons.settings),',
      ),
      greaterThan(home),
    );
    expect(
      destinations,
      allOf(
        contains("String _homeHomeLabel(BuildContext context) => 'Home';"),
        contains(
          'String _settingsSettingsLabel(BuildContext context) => '
          "'Settings';",
        ),
      ),
    );
    final router = app
        .childFile('lib/core/router/app_router_factory.dart')
        .readAsStringSync();
    expect(router, contains('destinations: appDestinations,'));
    expect(router, contains("initialLocation: '/home',"));
  });

  test(
      'a run in a terminal adds the router that the settings screen requires '
      'without a question, and the app does not start on that screen',
      () async {
    final run = await _create({
      'Features': [],
      'Infrastructure': [],
      'Layout': ['None'],
      'Onboarding screen': ['None'],
      'Settings screen': ['settings'],
      'State management': ['None'],
      'Theme': ['None'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['None'],
      'Dependency injection': ['None'],
      'Events': ['None'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Preferences': ['None'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    expect(
      run.asked.map((question) => question.message),
      isNot(contains('Router: which module provides it?')),
    );
    const added = 'Adding go_router: the only provider of the router role, '
        'which settings requires.';
    // The screen is a destination, which an app without a layout has no
    // main navigation for, and the app starts on none of its routes. The
    // template of the router role reports both.
    const start = '[role:router]: No route is marked as a start candidate, '
        'so the app starts on its fallback screen. Choose a start route with '
        '--start.';
    const destination = '[role:router]: No module provides the layout role, '
        'so the app has no main navigation to lead to the destination '
        '/settings (settings). '
        'Choose a provider of the role, or open it from a screen of yours '
        'with context.nav.';
    expect(run.lines, containsAllInOrder([added, start, destination]));
    final app = run.files.directory('/work/my_app');
    expect(
      app
          .childFile('lib/core/router/app_router_factory.dart')
          .readAsStringSync(),
      allOf(
        contains("initialLocation: '/',"),
        contains("path: '/settings',"),
        isNot(contains('AppShell')),
      ),
    );
  });

  test(
      'a run in a terminal adds the router that the layout requires without '
      'a question', () async {
    final run = await _create({
      'Features': [],
      'Infrastructure': [],
      'Layout': ['bottom_tabs'],
      'Onboarding screen': ['None'],
      'Settings screen': ['None'],
      'State management': ['None'],
      'Theme': ['None'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['None'],
      'Dependency injection': ['None'],
      'Events': ['None'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Preferences': ['None'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    expect(run.asked.map((question) => question.message), [
      'Features: which do you want?',
      'Infrastructure: which do you want?',
      'Layout: which module provides it?',
      'Settings screen: which module provides it?',
      'Onboarding screen: which module provides it?',
      'Localization: which module provides it?',
      'Theme: which module provides it?',
      'Push messages: which module provides it?',
      'Notifications: which module provides it?',
      'Store reviews: which module provides it?',
      'Preferences: which module provides it?',
      'Dependency injection: which module provides it?',
      'State management: which module provides it?',
      'Events: which module provides it?',
      'Authentication: which module provides it?',
      'REST API: which module provides it?',
      'Purchases: which module provides it?',
      'Ads: which module provides it?',
      'Feedback: which module provides it?',
      'Crash reporting: which module provides it?',
      'Analytics: which module provides it?',
      'Values in .env: which module provides it?',
      'Remote config: which module provides it?',
      'App icon: which module provides it?',
      'Splash screen: which module provides it?',
      'CI: which module provides it?',
    ]);
    expect(
      run.lines,
      contains(
        'Adding go_router: the only provider of the router role, which '
        'bottom_tabs requires.',
      ),
    );
    final app = run.files.directory('/work/my_app');
    // Without features, the app has no destinations to show.
    expect(
      app.childFile('lib/core/layout/app_shell.dart').existsSync(),
      isTrue,
    );
    expect(
      app
          .childFile('lib/core/router/app_router_factory.dart')
          .readAsStringSync(),
      allOf(
        contains("initialLocation: '/',"),
        isNot(contains('AppShell')),
      ),
    );
  });

  test('a run in a terminal asks for the router of an app without features',
      () async {
    final run = await _create({
      'Features': [],
      'Infrastructure': [],
      'Layout': ['None'],
      'Onboarding screen': ['None'],
      'Settings screen': ['None'],
      'Router': ['go_router'],
      'State management': ['None'],
      'Theme': ['None'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['None'],
      'Dependency injection': ['None'],
      'Events': ['None'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Preferences': ['None'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    expect(run.asked.map((question) => question.message), [
      'Features: which do you want?',
      'Infrastructure: which do you want?',
      'Layout: which module provides it?',
      'Settings screen: which module provides it?',
      'Onboarding screen: which module provides it?',
      'Router: which module provides it?',
      'Localization: which module provides it?',
      'Theme: which module provides it?',
      'Push messages: which module provides it?',
      'Notifications: which module provides it?',
      'Store reviews: which module provides it?',
      'Preferences: which module provides it?',
      'Dependency injection: which module provides it?',
      'State management: which module provides it?',
      'Events: which module provides it?',
      'Authentication: which module provides it?',
      'REST API: which module provides it?',
      'Purchases: which module provides it?',
      'Ads: which module provides it?',
      'Feedback: which module provides it?',
      'Crash reporting: which module provides it?',
      'Analytics: which module provides it?',
      'Values in .env: which module provides it?',
      'Remote config: which module provides it?',
      'App icon: which module provides it?',
      'Splash screen: which module provides it?',
      'CI: which module provides it?',
    ]);
    expect(run.asked[5].shown, [
      'go_router — Routes and navigation with go_router',
      'None',
    ]);
    final app = run.files.directory('/work/my_app');
    expect(app.childDirectory('lib/features').existsSync(), isFalse);
    expect(
      app
          .childFile('lib/core/router/app_router_factory.dart')
          .readAsStringSync(),
      contains("initialLocation: '/',"),
    );
  });

  test(
      'a run in a terminal asks which module provides the localization after '
      'the settings screen, and offers gen_l10n, which keeps the texts of '
      'the app in ARB files and brings the preferences, in which the app '
      'remembers its language', () async {
    final run = await _create({
      'Features': ['home'],
      'Infrastructure': [],
      'Layout': ['None'],
      'Onboarding screen': ['None'],
      'Settings screen': ['None'],
      'State management': ['None'],
      'Theme': ['None'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['gen_l10n'],
      'Dependency injection': ['None'],
      'Events': ['None'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    final messages = [for (final question in run.asked) question.message];
    final localization = messages.indexOf(
      'Localization: which module provides it?',
    );
    // The roles come in the order in which the modules of the list bring
    // them. The router brings the layout and the localization, which its
    // role uses, the second for the texts of the screen of a location that
    // it cannot show. So the question comes after those of the roles that
    // require the router, and before that of the theme, the next role that
    // the modules of the list bring.
    expect(
      localization,
      messages.indexOf('Onboarding screen: which module provides it?') + 1,
    );
    // The preferences have one provider, so the run does not ask for them.
    expect(
      messages.sublist(localization + 1, localization + 6),
      [
        'Theme: which module provides it?',
        'Push messages: which module provides it?',
        'Notifications: which module provides it?',
        'Store reviews: which module provides it?',
        'Dependency injection: which module provides it?',
      ],
    );
    expect(run.asked[localization].shown, [
      'gen_l10n — Texts in ARB files with gen-l10n of Flutter',
      'None',
    ]);
    final app = run.files.directory('/work/my_app');
    // The texts of the app are those of the start screen, after the label
    // of that screen in a main navigation, and those of the screen of the
    // router for a location that it cannot show, in English and in
    // Ukrainian, so the app is in both. The app starts on that screen, so
    // it has no fallback start screen, and none of its texts.
    for (final (language, label) in [('en', 'Home'), ('uk', 'Головна')]) {
      final texts = jsonDecode(
        app.childFile('lib/l10n/app_$language.arb').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(texts.keys.take(2), ['@@locale', 'homeLabel'], reason: language);
      expect(texts['@@locale'], language);
      expect(texts['homeLabel'], label);
      expect(
        texts.keys.skip(1),
        [
          ...texts.keys.where((key) => key.startsWith('home')),
          'routerNotFoundTitle',
          'routerNotFoundAction',
        ],
        reason: language,
      );
    }
    expect(
      app.childFile(AppEntryRole.fallbackStartScreenFile).existsSync(),
      isFalse,
    );
    expect(
      [
        for (final file in app.childDirectory('lib/l10n').listSync())
          file.basename,
      ]..sort(),
      ['app_en.arb', 'app_uk.arb'],
    );
    expect(
      app.childFile('l10n.yaml').readAsStringSync(),
      contains('nullable-getter: false'),
    );
    expect(
      app.childFile('lib/core/l10n/l10n.dart').readAsStringSync(),
      contains('AppLocalizations get l10n => AppLocalizations.of(this);'),
    );
    expect(
      app.childFile('lib/core/l10n/app_locale.dart').readAsStringSync(),
      contains("const appLocales = <Locale>[Locale('en'), Locale('uk')];"),
    );
    expect(
      app.childFile('lib/app.dart').readAsStringSync(),
      allOf(
        contains('locale: AppLocaleScope.of(context),'),
        contains('AppLocalizations.delegate,'),
        contains('supportedLocales: [\n...appLocales,\n],'),
      ),
    );
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      allOf(
        contains('  generate: true'),
        contains('  intl: "any"'),
        contains('  flutter_localizations:\n    sdk: flutter'),
      ),
    );
    expect(
      app.childFile('README.md').readAsStringSync(),
      contains('\n## Languages\n'),
    );
    // The localization requires the preferences, in which the app
    // remembers the language that the user chose. One module provides
    // them, so the run takes it without a question and says why.
    expect(messages, isNot(contains(startsWith('Preferences'))));
    expect(
      run.lines,
      contains(
        'Adding shared_preferences: the only provider of the preferences '
        'role, which gen_l10n requires.',
      ),
    );
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      contains('  shared_preferences: '),
    );
    expect(
      app
          .childFile('lib/core/preferences/app_preferences.dart')
          .readAsStringSync(),
      contains('restoreAppLocale,'),
    );
  });

  test(
      'a run in a terminal asks which module provides dependency injection '
      'after the localization and its preferences, and offers get_it',
      () async {
    final run = await _create({
      'Features': ['home'],
      'Infrastructure': [],
      'Layout': ['None'],
      'Onboarding screen': ['None'],
      'Settings screen': ['None'],
      'State management': ['None'],
      'Theme': ['None'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['None'],
      'Dependency injection': ['get_it'],
      'Events': ['None'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Preferences': ['None'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    final messages = [for (final question in run.asked) question.message];
    final di = messages.indexOf(
      'Dependency injection: which module provides it?',
    );
    // The roles come in the order in which the modules of the list bring
    // them: the preferences, which the localization requires, use the DI
    // container, so its question follows theirs, before that of the state
    // management, which comes with its own modules.
    expect(
      di,
      messages.indexOf('Preferences: which module provides it?') + 1,
    );
    expect(
      messages[di + 1],
      'State management: which module provides it?',
    );
    expect(run.asked[di].shown, [
      'get_it — Service locator with get_it',
      'None',
    ]);
    final app = run.files.directory('/work/my_app');
    // Without the events, no module of the app registers a service.
    expect(
      app.childFile('lib/core/di/dependencies.dart').readAsStringSync(),
      allOf(
        contains('ServiceLocator createServiceLocator() =>'),
        contains('Future<void> registerDependencies() async {'),
        isNot(contains('.register')),
      ),
    );
    expect(
      app.childFile('lib/core/di/service_locator.dart').existsSync(),
      isTrue,
    );
    expect(
      app.childFile('lib/bootstrap.dart').readAsStringSync(),
      contains('await registerDependencies();'),
    );
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      contains('  get_it: '),
    );
  });

  test(
      'a run in a terminal asks which module provides the events after '
      'dependency injection, and offers event_bus, whose service the DI '
      'container registers', () async {
    final run = await _create({
      'Features': [],
      'Infrastructure': [],
      'Layout': ['None'],
      'Onboarding screen': ['None'],
      'Settings screen': ['None'],
      'Router': ['None'],
      'State management': ['None'],
      'Theme': ['None'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['None'],
      'Dependency injection': ['get_it'],
      'Events': ['event_bus'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Preferences': ['None'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    final messages = [for (final question in run.asked) question.message];
    final events = messages.indexOf('Events: which module provides it?');
    // The roles come in the order of the list of modules, and event_bus is
    // after get_it.
    expect(
      events,
      greaterThan(
        messages.indexOf('Dependency injection: which module provides it?'),
      ),
    );
    expect(run.asked[events].shown, [
      'event_bus — Events between parts of the app with event_bus',
      'None',
    ]);
    final app = run.files.directory('/work/my_app');
    expect(
      app
          .childFile('lib/core/events/communication_service.dart')
          .readAsStringSync(),
      allOf(
        contains('abstract interface class CommunicationService'),
        contains('createEventBusCommunicationService()'),
      ),
    );
    expect(
      app
          .childFile('lib/core/events/event_bus_communication_service.dart')
          .readAsStringSync(),
      contains('EventBus()'),
    );
    expect(
      app.childFile('lib/core/di/dependencies.dart').readAsStringSync(),
      allOf(
        contains('.registerLazySingleton<'),
        contains('.createCommunicationService()'),
      ),
    );
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      allOf(contains('  event_bus: '), contains('  get_it: ')),
    );
  });

  test(
      'a run in a terminal asks which module provides the preferences after '
      'the localization and the theme, which require them, and offers '
      'shared_preferences, which the start-up opens and the DI container '
      'registers', () async {
    final run = await _create({
      'Features': [],
      'Infrastructure': [],
      'Layout': ['None'],
      'Onboarding screen': ['None'],
      'Settings screen': ['None'],
      'Router': ['None'],
      'State management': ['None'],
      'Theme': ['None'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['None'],
      'Dependency injection': ['get_it'],
      'Events': ['None'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Preferences': ['shared_preferences'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    final messages = [for (final question in run.asked) question.message];
    final preferences = messages.indexOf(
      'Preferences: which module provides it?',
    );
    // The roles come in the order in which the modules of the list bring
    // them, and the localization, the theme, the notifications and the
    // store reviews, whose roles require the preferences, come before the
    // preferences and before get_it, and the push messages, whose role
    // requires the notifications, before the notifications. So the question
    // of the preferences knows whether the answers on the localization, on
    // the theme, on the notifications and on the store reviews need them.
    expect(
      messages.sublist(preferences - 5, preferences + 1),
      [
        'Localization: which module provides it?',
        'Theme: which module provides it?',
        'Push messages: which module provides it?',
        'Notifications: which module provides it?',
        'Store reviews: which module provides it?',
        'Preferences: which module provides it?',
      ],
    );
    expect(
      preferences,
      lessThan(
        messages.indexOf('Dependency injection: which module provides it?'),
      ),
    );
    expect(run.asked[preferences].shown, [
      'shared_preferences — Preferences with shared_preferences',
      'None',
    ]);
    final app = run.files.directory('/work/my_app');
    expect(
      app
          .childFile('lib/core/preferences/app_preferences.dart')
          .readAsStringSync(),
      allOf(
        contains('abstract interface class AppPreferences'),
        contains('await impl0.openSharedAppPreferences()'),
      ),
    );
    expect(
      app
          .childFile('lib/core/preferences/shared_app_preferences.dart')
          .readAsStringSync(),
      contains('SharedPreferencesWithCache.create('),
    );
    // The start-up opens the preferences before it fills the container.
    final bootstrap = app.childFile('lib/bootstrap.dart').readAsStringSync();
    expect(
      bootstrap.indexOf('await initPreferences();'),
      inInclusiveRange(0, bootstrap.indexOf('await registerDependencies();')),
    );
    expect(
      app.childFile('lib/core/di/dependencies.dart').readAsStringSync(),
      allOf(
        contains('.registerLazySingleton<'),
        contains('.createAppPreferences()'),
      ),
    );
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      allOf(contains('  shared_preferences: '), contains('  get_it: ')),
    );
  });

  test(
      'a run in a terminal offers native_splash as the splash screen, and asks '
      'before it runs the tool, whose command it keeps for later on a no',
      () async {
    final answers = {
      'Features': <String>[],
      'Infrastructure': <String>[],
      'Layout': ['None'],
      'Onboarding screen': ['None'],
      'Settings screen': ['None'],
      'Router': ['None'],
      'State management': ['None'],
      'Theme': ['None'],
      'Splash screen': ['native_splash'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['None'],
      'Dependency injection': ['None'],
      'Events': ['None'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Preferences': ['None'],
      'Crash reporting': <String>[],
      'Analytics': <String>[],
      'Authentication': ['None'],
      'CI': ['None'],
      'App icon': ['None'],
    };
    const step = 'Making the splash screen from assets/branding';
    final declined = await _create({
      ...answers,
      step: ['no'],
    });

    expect(declined.code, 0, reason: declined.lines.join('\n'));
    final question = declined.asked.singleWhere(
      (question) => question.message.startsWith('Splash screen'),
    );
    expect(question.message, 'Splash screen: which module provides it?');
    expect(question.shown, [
      equals(
        'native_splash — Light and dark splash screen from assets/branding '
        'with flutter_native_splash',
      ),
      'None',
    ]);
    final app = declined.files.directory('/work/my_app');
    expect(app.childFile(SplashRole.lightImageFile).existsSync(), isTrue);
    expect(app.childFile(SplashRole.darkImageFile).existsSync(), isTrue);
    expect(
      declined.asked.last.message,
      '$step (dart run flutter_native_splash:create), for native_splash. '
      'Run it now?',
    );
    expect(
      declined.infos.join('\n'),
      contains('dart run flutter_native_splash:create'),
      reason: 'A step that the user declined is left for later.',
    );
    expect(declined.warnings, isEmpty);

    final ran = await _create({
      ...answers,
      step: ['yes'],
    });
    expect(ran.code, 0, reason: ran.lines.join('\n'));
    expect(
      ran.infos.join('\n'),
      isNot(contains('dart run flutter_native_splash:create')),
    );
  });

  test(
      'a run in a terminal asks which module provides the theme after the '
      'localization, and offers material_theme, which brings the '
      'preferences that remember the theme mode without a question, and '
      'whose mode the settings screen lets the user select', () async {
    final run = await _create({
      'Features': ['home'],
      'Infrastructure': [],
      'Layout': ['bottom_tabs'],
      'Onboarding screen': ['None'],
      'Settings screen': ['settings'],
      'State management': ['None'],
      'Theme': ['material_theme'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['None'],
      'Dependency injection': ['None'],
      'Events': ['None'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    final messages = [for (final question in run.asked) question.message];
    final theme = messages.indexOf('Theme: which module provides it?');
    expect(
      theme,
      messages.indexOf('Localization: which module provides it?') + 1,
    );
    const materialTheme =
        'material_theme — Light and dark Material 3 themes with a palette '
        'and a bundled font';
    expect(run.asked[theme].shown, [materialTheme, 'None']);
    // The theme role requires the preferences, and shared_preferences is the
    // only module that provides them, so the run does not ask for them.
    expect(messages, isNot(contains(startsWith('Preferences'))));
    expect(
      run.lines,
      contains(
        'Adding shared_preferences: the only provider of the preferences '
        'role, which material_theme requires.',
      ),
    );
    final app = run.files.directory('/work/my_app');
    DartFileIndex indexOf(String path) =>
        DartFileIndexer.index(path, app.childFile(path).readAsStringSync());
    // The file of the module, with the two themes that the root of the app
    // takes, and the files of the role, with the mode and its entry.
    expect(
      [
        for (final declaration
            in indexOf('lib/core/theme/app_theme.dart').declarations)
          declaration.name,
      ],
      containsAll(['seedColor', 'createLightTheme', 'createDarkTheme']),
    );
    expect(
      indexOf('lib/core/theme/theme_mode.dart').declaration('appThemeMode'),
      isNotNull,
    );
    expect(
      indexOf('lib/app.dart')
          .invocations
          .singleWhere((invocation) => invocation.target == 'MaterialApp')
          .namedArguments,
      containsAll(['theme', 'darkTheme', 'themeMode']),
    );
    // The settings screen shows the entry of the theme mode.
    expect(
      [
        for (final invocation
            in indexOf('lib/features/settings/settings_screen.dart')
                .invocations)
          invocation.name,
      ],
      contains('ThemeModeSetting'),
    );
    expect(
      indexOf('lib/core/theme/theme_mode_setting.dart')
          .declaration('ThemeModeSetting'),
      isNotNull,
    );
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      contains('  shared_preferences: '),
    );
  });

  test(
      'a run in a terminal asks which module provides the onboarding screen '
      'after the settings screen, offers onboarding, and adds the '
      'preferences that it requires without a question; the app still '
      'starts on the start screen', () async {
    final run = await _create({
      'Features': ['home'],
      'Infrastructure': [],
      'Layout': ['None'],
      'Onboarding screen': ['onboarding'],
      'Settings screen': ['None'],
      'State management': ['None'],
      'Theme': ['None'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Localization': ['None'],
      'Dependency injection': ['None'],
      'Events': ['None'],
      'Notifications': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    final messages = [for (final question in run.asked) question.message];
    final onboarding = messages.indexOf(
      'Onboarding screen: which module provides it?',
    );
    // Both roles require the router, so their questions come one after the
    // other, in the order of the roles of the registry.
    expect(
      onboarding,
      messages.indexOf('Settings screen: which module provides it?') + 1,
    );
    expect(run.asked[onboarding].shown, [
      'onboarding — Onboarding on the first launch of the app',
      'None',
    ]);
    // shared_preferences is the only module that provides the preferences,
    // which the onboarding requires, so there is nothing to ask.
    expect(
      run.asked.map((question) => question.message),
      isNot(contains(startsWith('Preferences:'))),
    );
    expect(
      run.lines,
      contains(
        'Adding shared_preferences: the only provider of the preferences '
        'role, which onboarding requires.',
      ),
    );
    final app = run.files.directory('/work/my_app');
    // The screen shows the steps that the modules of the app add, of which
    // this app has none.
    expect(
      app
          .childFile('lib/core/onboarding/onboarding_steps.dart')
          .readAsStringSync(),
      // The run formats nothing: its commands only stand in for those of
      // Flutter.
      matches(
        RegExp(r'const List<OnboardingStep> appOnboardingSteps = \[\s*\];'),
      ),
    );
    expect(
      app
          .childFile('lib/features/onboarding/onboarding_screen.dart')
          .readAsStringSync(),
      contains("import '../../core/onboarding/onboarding_steps.dart';"),
    );
    expect(
      app
          .childFile('lib/features/onboarding/onboarding_pages.dart')
          .readAsStringSync(),
      allOf(
        // The symbol and the name of the app that the run names.
        contains("symbol: 'Ma',"),
        contains("title: 'My App',"),
        contains("text: 'Welcome! We are glad you are here.',"),
      ),
    );
    // The router asks the guard of the onboarding, which reads what the
    // start-up restored from the preferences.
    expect(
      app.childFile('lib/core/router/app_router.dart').readAsStringSync(),
      allOf(
        contains("'onboarding.firstRun',"),
        contains('allows: guard0.onboardingCompleted(),'),
        contains('redirectTo: const OnboardingOnboardingLocation(),'),
      ),
    );
    expect(
      app
          .childFile('lib/core/preferences/app_preferences.dart')
          .readAsStringSync(),
      contains('restoreOnboarding,'),
    );
    expect(
      app.childFile('lib/bootstrap.dart').readAsStringSync(),
      contains('await initPreferences();'),
    );
    // The onboarding is a route that cannot start the app: once it is
    // finished, the app shows its start screen.
    expect(
      app
          .childFile('lib/core/router/app_router_factory.dart')
          .readAsStringSync(),
      allOf(
        contains("initialLocation: '/home',"),
        contains("path: '/onboarding',"),
      ),
    );
  });

  test(
      'a run in a terminal asks for the infrastructure after the features, '
      'and offers Firebase, which a run that skips external setup leaves for '
      'later', () async {
    final run = await _create(
      {
        'Features': [],
        'Infrastructure': ['firebase_core'],
        'Layout': ['None'],
        'Onboarding screen': ['None'],
        'Settings screen': ['None'],
        'Router': ['None'],
        'State management': ['None'],
        'Theme': ['None'],
        'App icon': ['None'],
        'Splash screen': ['None'],
        'REST API': ['None'],
        'Remote config': ['None'],
        'Localization': ['None'],
        'Dependency injection': ['None'],
        'Events': ['None'],
        'Notifications': ['None'],
        'Push messages': ['None'],
        'Values in .env': ['None'],
        'Purchases': ['None'],
        'Ads': ['None'],
        'Store reviews': ['None'],
        'Feedback': ['None'],
        'Preferences': ['None'],
        'Crash reporting': [],
        'Analytics': [],
        'Authentication': ['None'],
        'CI': ['None'],
      },
      options: ['--skip-external-setup'],
    );

    expect(run.code, 0, reason: run.lines.join('\n'));
    expect(run.asked.map((question) => question.message).take(3), [
      'Features: which do you want?',
      'Infrastructure: which do you want?',
      'Layout: which module provides it?',
    ]);
    final app = run.files.directory('/work/my_app');
    expect(
      app.childFile('lib/firebase_options_of_flavor.dart').existsSync(),
      isTrue,
    );
    expect(
      app.childFile('lib/bootstrap.dart').readAsStringSync(),
      contains('Firebase.initializeApp(options: firebaseOptionsOfFlavor)'),
    );
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      contains('  firebase_core: '),
    );
    expect(
      app.childFile('README.md').readAsStringSync(),
      contains('\n## Firebase\n'),
    );
    // The run ends with the configuration as a step for later, between the
    // line of the app and the lines on running it. The reason names what
    // the command needs too, which the machine of the test lacks.
    expect(run.lines.sublist(run.lines.length - 3), [
      'Created my_app in /work/my_app.',
      equals(
        'One step is left for later. Run it in the app:\n'
        '  Configuring Firebase with flutterfire (the run skips external '
        'setup, and Firebase CLI, Firebase login, FlutterFire CLI 1.4.1 or a '
        'later 1.x and Xcode project tools of flutterfire are missing):\n'
        '    dart tool/configure_firebase.dart dev',
      ),
      'Then run the app:\n  cd /work/my_app\n  flutter run',
    ]);
    // The run asked for it with --skip-external-setup, so only the checks
    // of the machine warn.
    expect(run.warnings, hasLength(4));
    expect(run.warnings, everyElement(contains(' is missing. ')));
    // Nothing continues the configuration in an app without the modules
    // that depend on firebase_core.
    expect(run.lines, isNot(contains(contains('Crashlytics'))));
  });

  test(
      'a run in a terminal asks which modules provide the crash reporting '
      'after the events and before the values of .env, which Sentry requires, '
      'and offers Firebase Crashlytics, which brings Firebase, and Sentry',
      () async {
    final run = await _create(
      {
        'Features': [],
        'Infrastructure': [],
        'Layout': ['None'],
        'Onboarding screen': ['None'],
        'Settings screen': ['None'],
        'Router': ['None'],
        'State management': ['None'],
        'Theme': ['None'],
        'App icon': ['None'],
        'Splash screen': ['None'],
        'REST API': ['None'],
        'Remote config': ['None'],
        'Localization': ['None'],
        'Dependency injection': ['get_it'],
        'Events': ['None'],
        'Notifications': ['None'],
        'Push messages': ['None'],
        'Values in .env': ['None'],
        'Purchases': ['None'],
        'Ads': ['None'],
        'Store reviews': ['None'],
        'Feedback': ['None'],
        'Preferences': ['None'],
        'Crash reporting': ['firebase_crashlytics'],
        'Analytics': [],
        'Authentication': ['None'],
        'CI': ['None'],
      },
      options: ['--skip-external-setup'],
    );

    expect(run.code, 0, reason: run.lines.join('\n'));
    // The roles come in the order of the list of modules, and
    // firebase_crashlytics comes after event_bus, each after the roles that
    // require it: sentry requires the values of .env. An app can report to
    // more than one service, so the question takes any number of answers,
    // none included.
    final messages = [for (final question in run.asked) question.message];
    final crashReporting = messages.indexOf(
      'Crash reporting: which module provides it?',
    );
    expect(
      crashReporting,
      greaterThan(messages.indexOf('Events: which module provides it?')),
    );
    expect(
      crashReporting,
      lessThan(messages.indexOf('Values in .env: which module provides it?')),
    );
    expect(run.asked[crashReporting].shown, [
      'firebase_crashlytics — Firebase Crashlytics with firebase_crashlytics',
      'sentry — Sentry with sentry_flutter',
    ]);
    // Firebase was not chosen among the infrastructure, but Crashlytics
    // depends on it.
    expect(
      run.lines,
      contains('Adding firebase_core: a dependency of firebase_crashlytics.'),
    );
    final app = run.files.directory('/work/my_app');
    expect(
      app
          .childFile('lib/core/crash_reporting/crash_reporter.dart')
          .readAsStringSync(),
      allOf(
        contains('abstract interface class CrashReporter'),
        contains('impl0.createCrashlyticsCrashReporter'),
      ),
    );
    expect(
      app
          .childFile('lib/core/crash_reporting/crashlytics_crash_reporter.dart')
          .readAsStringSync(),
      contains('FirebaseCrashlytics.instance'),
    );
    expect(
      app.childFile('lib/firebase_options_of_flavor.dart').existsSync(),
      isTrue,
    );
    // Firebase starts first, then the crash reporting, then the services
    // of the app.
    const bootstrap = 'lib/bootstrap.dart';
    final calls = DartFileIndexer.index(
      bootstrap,
      app.childFile(bootstrap).readAsStringSync(),
    ).invocations;
    expect(
      [
        for (final call in calls)
          if (call.enclosingDeclaration == 'bootstrap') call.name,
      ],
      ['initializeApp', 'installCrashReporting', 'registerDependencies'],
    );
    expect(
      app.childFile('lib/core/di/dependencies.dart').readAsStringSync(),
      contains('.createCrashReporter()'),
    );
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      allOf(
        contains('  firebase_crashlytics: '),
        contains('  firebase_core: '),
      ),
    );
    // The script that configures a flavor fixes the phase for Crashlytics that
    // flutterfire adds, so the run has one step to leave for later, and no
    // warning.
    const configuration = 'One step is left for later. Run it in the app:\n'
        '  Configuring Firebase with flutterfire (the run skips external '
        'setup, and ';
    const itsCommand = 'are missing):\n'
        '    dart tool/configure_firebase.dart dev';
    expect(
      run.lines[run.lines.length - 2],
      stringContainsInOrder([configuration, itsCommand]),
    );
    expect(run.warnings, isNot(contains(contains('flutterfire is not done'))));
    expect(
      app.childFile('README.md').readAsStringSync(),
      allOf(contains('\n## Firebase\n'), contains('\n## Crashlytics\n')),
    );
  });

  test(
      'a run in a terminal asks which modules provide the analytics after '
      'the purchases and before the values of .env, which PostHog requires, '
      'and offers Firebase Analytics, which brings Firebase and listens to '
      'the screen the user sees, and PostHog', () async {
    final run = await _create(
      {
        'Features': ['home'],
        'Infrastructure': [],
        'Layout': ['bottom_tabs'],
        'Onboarding screen': ['None'],
        'Settings screen': ['None'],
        'State management': ['None'],
        'Theme': ['None'],
        'App icon': ['None'],
        'Splash screen': ['None'],
        'REST API': ['None'],
        'Remote config': ['None'],
        'Localization': ['None'],
        'Dependency injection': ['None'],
        'Events': ['None'],
        'Notifications': ['None'],
        'Push messages': ['None'],
        'Values in .env': ['None'],
        'Purchases': ['None'],
        'Ads': ['None'],
        'Store reviews': ['None'],
        'Feedback': ['None'],
        'Preferences': ['None'],
        'Crash reporting': [],
        'Analytics': ['firebase_analytics'],
        'Does the app collect analytics': ['No: only once'],
        'Authentication': ['None'],
        'CI': ['None'],
      },
      options: ['--skip-external-setup'],
    );

    expect(run.code, 0, reason: run.lines.join('\n'));
    // The roles come in the order of the list of modules, each after the
    // roles that require it: posthog requires the values of .env, so the
    // analytics come before them, and so before the crash reporting, which
    // comes after them. An app can record to more than one service, so the
    // question takes any number of answers, none included.
    final messages = [for (final question in run.asked) question.message];
    final analytics = messages.indexOf('Analytics: which module provides it?');
    expect(
      analytics,
      greaterThan(messages.indexOf('Purchases: which module provides it?')),
    );
    expect(
      analytics,
      lessThan(messages.indexOf('Values in .env: which module provides it?')),
    );
    expect(run.asked[analytics].shown, [
      'firebase_analytics — Firebase Analytics with firebase_analytics',
      'posthog — PostHog with posthog_flutter',
    ]);
    // Once the modules of the app are known, the analytics role asks
    // whether the app collects before the user agrees, with the default
    // first. This app collects nothing until its code turns collection on,
    // and Firebase Analytics, which starts before any Dart code runs, has
    // its collection off by default in the native projects.
    final collection = run.asked.last;
    expect(
      collection.message,
      'Does the app collect analytics before the user agrees?',
    );
    expect(collection.shown, [
      'Yes, from its first start',
      'No: only once your code turns it on, as after the user agrees',
    ]);
    // Firebase was not chosen among the infrastructure, but Analytics
    // depends on it.
    expect(
      run.lines,
      contains('Adding firebase_core: a dependency of firebase_analytics.'),
    );
    final app = run.files.directory('/work/my_app');
    expect(
      app
          .childFile('lib/core/analytics/analytics_service.dart')
          .readAsStringSync(),
      allOf(
        contains('abstract interface class AnalyticsService'),
        contains('impl0.createFirebaseAnalyticsService'),
      ),
    );
    expect(
      app
          .childFile('lib/core/analytics/firebase_analytics_service.dart')
          .readAsStringSync(),
      allOf(
        contains('FirebaseAnalytics.instance'),
        contains('void logFirebaseScreenView(String? route, String location)'),
      ),
    );
    expect(
      app
          .childFile('lib/core/analytics/analytics_service.dart')
          .readAsStringSync(),
      contains('const bool analyticsCollectedFromFirstStart = false;'),
    );
    expect(
      app
          .childFile('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync(),
      contains(
        'android:name="firebase_analytics_collection_enabled" '
        'android:value="false"',
      ),
    );
    expect(
      app.childFile('ios/Runner/Info.plist').readAsStringSync(),
      contains('<key>FIREBASE_ANALYTICS_COLLECTION_ENABLED</key>'),
    );
    // The router tells the listener of Firebase Analytics about the screen
    // the user sees, in the main navigation too, and its navigators have no
    // observer.
    final router = app
        .childFile('lib/core/router/app_router_factory.dart')
        .readAsStringSync();
    expect(
      router,
      allOf(
        contains('show logFirebaseScreenView;'),
        contains('\nlogFirebaseScreenView,\n'),
        contains('..routerDelegate.addListener(_pagesChanged);'),
        contains('_showScreen();'),
        contains('StatefulShellBranch('),
        isNot(contains('FirebaseAnalyticsObserver')),
      ),
    );
    // The service starts without waiting, so bootstrap() only initializes
    // Firebase, after a debug build printed that collection waits for the
    // code of the app.
    const bootstrap = 'lib/bootstrap.dart';
    final calls = DartFileIndexer.index(
      bootstrap,
      app.childFile(bootstrap).readAsStringSync(),
    ).invocations;
    expect(
      [
        for (final call in calls)
          if (call.enclosingDeclaration == 'bootstrap') call.name,
      ],
      ['debugPrint', 'initializeApp'],
    );
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      allOf(
        contains('  firebase_analytics: '),
        contains('  firebase_core: '),
      ),
    );
    expect(
      run.lines[run.lines.length - 3],
      startsWith(
        'One step is left for later. Run it in the app:\n'
        '  Configuring Firebase with flutterfire (the run skips external '
        'setup, and ',
      ),
    );
    // Google Analytics in the Firebase project, which no command turns on,
    // after the steps that the run left for later.
    const googleAnalytics = 'firebase_analytics.google_analytics';
    expect(
      run.lines[run.lines.length - 2],
      'Finish the setup by hand in one step:\n'
      '  https://doc.saymyframe.com/setup?steps=$googleAnalytics',
    );
    expect(run.infos, contains(run.lines[run.lines.length - 2]));
  });

  test(
      'a run in a terminal asks which module provides the push messages '
      'before the notifications, and offers Firebase Cloud Messaging, which '
      'brings Firebase and the only providers of the notifications and of '
      'the preferences without a question', () async {
    final run = await _create(
      {
        'Features': [],
        'Infrastructure': [],
        'Layout': ['None'],
        'Onboarding screen': ['None'],
        'Settings screen': ['None'],
        'Router': ['None'],
        'State management': ['None'],
        'Theme': ['None'],
        'App icon': ['None'],
        'Splash screen': ['None'],
        'REST API': ['None'],
        'Remote config': ['None'],
        'Localization': ['None'],
        'Dependency injection': ['None'],
        'Events': ['None'],
        'Push messages': ['firebase_messaging'],
        'Values in .env': ['None'],
        'Purchases': ['None'],
        'Ads': ['None'],
        'Store reviews': ['None'],
        'Feedback': ['None'],
        'Crash reporting': [],
        'Analytics': [],
        'Authentication': ['None'],
        'CI': ['None'],
      },
      options: ['--skip-external-setup'],
    );

    expect(run.code, 0, reason: run.lines.join('\n'));
    // The push role requires the notifications, so the question of the
    // push messages comes before theirs, which knows then that the app
    // needs them. local_notifications is their only provider, and
    // shared_preferences the only provider of the preferences that the
    // push messages and the notifications require, so the run asks for
    // neither.
    final messages = [for (final question in run.asked) question.message];
    final push = messages.indexOf('Push messages: which module provides it?');
    expect(
      push,
      messages.indexOf('Theme: which module provides it?') + 1,
    );
    expect(run.asked[push].shown, [
      'firebase_messaging — Firebase Cloud Messaging with firebase_messaging',
      'None',
    ]);
    expect(
      messages,
      isNot(
        anyOf(
          contains('Notifications: which module provides it?'),
          contains('Preferences: which module provides it?'),
        ),
      ),
    );
    expect(
      run.lines,
      containsAll([
        'Adding firebase_core: a dependency of firebase_messaging.',
        equals(
          'Adding local_notifications: the only provider of the '
          'notifications role, which firebase_messaging requires.',
        ),
        equals(
          'Adding shared_preferences: the only provider of the preferences '
          'role, which firebase_messaging requires.',
        ),
      ]),
    );
    final app = run.files.directory('/work/my_app');
    expect(
      app
          .childFile('lib/core/push/firebase_push_service.dart')
          .readAsStringSync(),
      contains('FirebaseMessaging.instance'),
    );
    // Firebase starts first, then the preferences, the notifications and
    // the push messages.
    const bootstrap = 'lib/bootstrap.dart';
    final calls = DartFileIndexer.index(
      bootstrap,
      app.childFile(bootstrap).readAsStringSync(),
    ).invocations;
    expect(
      [
        for (final call in calls)
          if (call.enclosingDeclaration == 'bootstrap') call.name,
      ],
      ['initializeApp', 'initPreferences', 'initNotifications', 'initPush'],
    );
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      allOf(
        contains('  firebase_messaging: '),
        contains('  firebase_core: '),
        contains('  flutter_local_notifications: '),
      ),
    );
  });

  test(
      'a run in a terminal asks which module provides the notifications '
      'after the push messages and the two screens that their role adds to, '
      'offers local_notifications, and adds the preferences that their role '
      'requires without a question', () async {
    final run = await _create({
      'Features': [],
      'Infrastructure': [],
      'Layout': ['None'],
      'Settings screen': ['settings'],
      'Onboarding screen': ['onboarding'],
      'Localization': ['None'],
      'Theme': ['None'],
      'App icon': ['None'],
      'Splash screen': ['None'],
      'REST API': ['None'],
      'Remote config': ['None'],
      'Push messages': ['None'],
      'Values in .env': ['None'],
      'Purchases': ['None'],
      'Ads': ['None'],
      'Store reviews': ['None'],
      'Feedback': ['None'],
      'Notifications': ['local_notifications'],
      'Dependency injection': ['None'],
      'State management': ['None'],
      'Events': ['None'],
      'Crash reporting': [],
      'Analytics': [],
      'Authentication': ['None'],
      'CI': ['None'],
    });

    expect(run.code, 0, reason: run.lines.join('\n'));
    final messages = [for (final question in run.asked) question.message];
    final notifications = messages.indexOf(
      'Notifications: which module provides it?',
    );
    // The push role requires the notifications, so its question comes
    // right before theirs, which knows then whether the app needs them.
    expect(
      notifications,
      messages.indexOf('Push messages: which module provides it?') + 1,
    );
    // The role adds a step to the onboarding and an entry to the settings
    // screen, which the user has chosen or declined by then.
    expect(
      messages.indexOf('Settings screen: which module provides it?'),
      allOf(isNonNegative, lessThan(notifications)),
    );
    expect(
      messages.indexOf('Onboarding screen: which module provides it?'),
      allOf(isNonNegative, lessThan(notifications)),
    );
    expect(run.asked[notifications].shown, [
      'local_notifications — Notifications with flutter_local_notifications',
      'None',
    ]);
    // shared_preferences is the only module that provides the preferences,
    // which the notifications role requires, so there is nothing to ask.
    expect(messages, isNot(contains(startsWith('Preferences:'))));
    expect(
      run.lines,
      contains(
        'Adding shared_preferences: the only provider of the preferences '
        'role, which onboarding requires.',
      ),
    );
    final app = run.files.directory('/work/my_app');
    expect(
      app
          .childFile('lib/core/onboarding/onboarding_steps.dart')
          .readAsStringSync(),
      allOf(
        contains('/core/notifications/notifications_step.dart'),
        contains('.allowNotifications,'),
      ),
    );
    expect(
      app
          .childFile('lib/features/settings/settings_screen.dart')
          .readAsStringSync(),
      contains('.NotificationsSetting()'),
    );
    // The start-up opens the preferences before the notifications, which
    // read from them whether the app asked for the permission.
    const bootstrap = 'lib/bootstrap.dart';
    final calls = DartFileIndexer.index(
      bootstrap,
      app.childFile(bootstrap).readAsStringSync(),
    ).invocations;
    expect(
      [
        for (final call in calls)
          if (call.enclosingDeclaration == 'bootstrap') call.name,
      ],
      ['initPreferences', 'initNotifications'],
    );
  });

  test(
      'a run in a terminal gives an app without a router Firebase Analytics '
      'without screen views, and registers its service in the DI container',
      () async {
    final run = await _create(
      {
        'Features': [],
        'Infrastructure': [],
        'Layout': ['None'],
        'Onboarding screen': ['None'],
        'Settings screen': ['None'],
        'Router': ['None'],
        'State management': ['None'],
        'Theme': ['None'],
        'App icon': ['None'],
        'Splash screen': ['None'],
        'REST API': ['None'],
        'Remote config': ['None'],
        'Localization': ['None'],
        'Dependency injection': ['get_it'],
        'Events': ['None'],
        'Notifications': ['None'],
        'Push messages': ['None'],
        'Values in .env': ['None'],
        'Purchases': ['None'],
        'Ads': ['None'],
        'Store reviews': ['None'],
        'Feedback': ['None'],
        'Preferences': ['None'],
        'Crash reporting': [],
        'Analytics': ['firebase_analytics'],
        'Does the app collect analytics': ['Yes'],
        'Authentication': ['None'],
        'CI': ['None'],
      },
      options: ['--skip-external-setup'],
    );

    expect(run.code, 0, reason: run.lines.join('\n'));
    final app = run.files.directory('/work/my_app');
    expect(app.childDirectory('lib/core/router').existsSync(), isFalse);
    expect(
      app
          .childFile('lib/core/analytics/firebase_analytics_service.dart')
          .existsSync(),
      isTrue,
    );
    final lib = [
      for (final entity in app.childDirectory('lib').listSync(recursive: true))
        if (entity is File) entity.readAsStringSync(),
    ];
    expect(
      lib,
      everyElement(
        allOf(
          isNot(contains('logScreenView')),
          isNot(contains('logFirebaseScreenView')),
          isNot(contains('FirebaseAnalyticsObserver')),
        ),
      ),
    );
    expect(
      app.childFile('lib/core/di/dependencies.dart').readAsStringSync(),
      contains('.createAnalyticsService()'),
    );
  });

  test(
      'a run in a terminal asks which module provides the authentication '
      'after the events, offers Firebase Authentication, which brings '
      'Firebase, and then asks who may use the app without an account',
      () async {
    final run = await _create(
      {
        'Features': [],
        'Infrastructure': [],
        'Layout': ['None'],
        'Onboarding screen': ['None'],
        'Settings screen': ['None'],
        'Router': ['None'],
        'State management': ['None'],
        'Theme': ['None'],
        'App icon': ['None'],
        'Splash screen': ['None'],
        'REST API': ['None'],
        'Remote config': ['None'],
        'Localization': ['None'],
        'Dependency injection': ['None'],
        'Events': ['None'],
        'Notifications': ['None'],
        'Push messages': ['None'],
        'Values in .env': ['None'],
        'Purchases': ['None'],
        'Ads': ['None'],
        'Store reviews': ['None'],
        'Feedback': ['None'],
        'Preferences': ['None'],
        'Crash reporting': [],
        'Analytics': [],
        'Authentication': ['firebase_auth'],
        'Who may use the app': ['Everyone, as an anonymous user'],
        'CI': ['None'],
      },
      options: ['--skip-external-setup'],
    );

    expect(run.code, 0, reason: run.lines.join('\n'));
    // An app has one provider of sign-in, or none. The mode of the auth role
    // is a choice of the role, which it asks for once the modules of the app
    // are known, with the default first.
    final messages = [for (final question in run.asked) question.message];
    final authentication = messages.indexOf(
      'Authentication: which module provides it?',
    );
    expect(
      authentication,
      messages.indexOf('Events: which module provides it?') + 1,
    );
    final provider = run.asked[authentication];
    final mode = run.asked.last;
    expect(provider.shown, [
      'firebase_auth — Firebase Authentication with firebase_auth',
      'None',
    ]);
    expect(mode.message, 'Who may use the app without an account?');
    expect(mode.shown, [
      'Nobody: the user signs in first',
      'Everyone: an account only where a screen needs one',
      'Everyone, as an anonymous user with an id from the start',
    ]);
    // Firebase was not chosen among the infrastructure, but Firebase
    // Authentication depends on it.
    expect(
      run.lines,
      contains('Adding firebase_core: a dependency of firebase_auth.'),
    );
    final app = run.files.directory('/work/my_app');
    expect(
      app.childFile('lib/core/auth/app_session.dart').readAsStringSync(),
      allOf(
        contains('const AuthMode authMode = AuthMode.anonymous;'),
        contains('_authService = impl0.createFirebaseAuthService();'),
      ),
    );
    expect(
      app
          .childFile('lib/core/auth/firebase_auth_service.dart')
          .readAsStringSync(),
      contains('FirebaseAuthService(FirebaseAuth.instance)'),
    );
    // Firebase starts first, then the session of the app on it.
    const bootstrap = 'lib/bootstrap.dart';
    final calls = DartFileIndexer.index(
      bootstrap,
      app.childFile(bootstrap).readAsStringSync(),
    ).invocations;
    expect(
      [
        for (final call in calls)
          if (call.enclosingDeclaration == 'bootstrap') call.name,
      ],
      ['initializeApp', 'initAuth'],
    );
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      allOf(contains('  firebase_auth: '), contains('  firebase_core: ')),
    );
    // The README tells the mode of the app, and where the ways to sign in
    // of that mode are enabled in the Firebase project.
    expect(
      app.childFile('README.md').readAsStringSync(),
      allOf(
        contains('\n## Firebase\n'),
        contains('\n## Firebase Authentication\n'),
        contains('\n## Sign-in\n'),
        contains('This app was generated in the mode `anonymous`'),
      ),
    );
  });

  group('the warning of guideline 4.8 of the App Store', () {
    // What `smf create` prints of the ways to sign in of an app with
    // [modules], without a terminal, and the files of the app.
    Future<_Run> runOf(
      String modules, {
      List<String> options = const [],
    }) =>
        _create(
          {},
          options: [
            '--no-input',
            '--skip-external-setup',
            '-m',
            modules,
            ...options,
          ],
        );

    // The warnings of [run] about the ways to sign in, which the auth role
    // gives: those about the machine leave it out.
    List<String> ofAuth(_Run run) => [
          for (final warning in run.warnings)
            if (warning.startsWith('[role:auth]')) warning,
        ];

    const ofGoogle = '[role:auth]: The app offers Continue with Google on '
        'iOS, a login service of a third party, but no way to sign in that '
        'the App Store takes as an equivalent: one that asks for no more '
        'than the name and the email address of the user and lets the user '
        'keep the address private (App Store Review Guideline 4.8). (Add '
        'such a way to sign in on iOS, such as Sign in with Apple.)';

    test(
        'is given for an app with Google sign-in alone, which gets the only '
        'provider of the authentication, and not with Sign in with Apple too',
        () async {
      final google = await runOf('google_sign_in');

      const adding = 'Adding firebase_auth: the only provider of the '
          'authentication role, which google_sign_in requires.';
      expect(google.code, 0, reason: google.lines.join('\n'));
      expect(google.lines, contains(adding));
      expect(ofAuth(google), [ofGoogle]);
      final app = google.files.directory('/work/my_app');
      expect(
        app.childFile('lib/core/auth/sign_in_methods.dart').readAsStringSync(),
        allOf(
          contains('credential: method0.googleCredential,'),
          contains("issuer: 'https://accounts.google.com',"),
        ),
      );
      expect(
        app.childFile('pubspec.yaml').readAsStringSync(),
        allOf(
          contains('  google_sign_in: '),
          contains('    - "lib/core/google_sign_in/assets/google_logo.png"'),
        ),
      );
      expect(
        app.childFile('README.md').readAsStringSync(),
        contains('\n## Google sign-in\n'),
      );

      final both = await runOf('google_sign_in,apple_sign_in');
      expect(both.code, 0, reason: both.lines.join('\n'));
      expect(ofAuth(both), isEmpty);
    });

    test(
        'stops a run with --strict, which names its code and creates '
        'nothing, unless --allow-warning names the code', () async {
      final strict = await runOf('google_sign_in', options: ['--strict']);

      const stopped = 'Generation stopped because of a warning about the '
          'app. Without --strict, the run goes on after it.';
      final cause = '  warning [role:auth] auth.no_equivalent_sign_in'
          '${ofGoogle.substring('[role:auth]'.length)}';
      expect(strict.code, SmfExitCodes.generationFailed);
      expect(strict.lines, containsAllInOrder([stopped, cause]));
      expect(strict.files.directory('/work/my_app').existsSync(), isFalse);

      final allowed = await runOf(
        'google_sign_in',
        options: ['--strict', '--allow-warning=auth.no_equivalent_sign_in'],
      );
      expect(allowed.code, 0, reason: allowed.lines.join('\n'));
      expect(ofAuth(allowed), [ofGoogle]);
    });
  });

  test(
      'a run in a terminal offers Sign in with Apple among the '
      'infrastructure, adds the only provider of the authentication, which '
      'it requires, without a question, and gives the app its way to sign in '
      'and the entitlement of its capability', () async {
    final run = await _create(
      {
        'Features': [],
        'Infrastructure': ['apple_sign_in'],
        'Layout': ['None'],
        'Settings screen': ['None'],
        'Onboarding screen': ['None'],
        'Router': ['None'],
        'State management': ['None'],
        'Theme': ['None'],
        'App icon': ['None'],
        'Splash screen': ['None'],
        'REST API': ['None'],
        'Remote config': ['None'],
        'Localization': ['None'],
        'Dependency injection': ['None'],
        'Events': ['None'],
        'Notifications': ['None'],
        'Push messages': ['None'],
        'Values in .env': ['None'],
        'Purchases': ['None'],
        'Ads': ['None'],
        'Store reviews': ['None'],
        'Feedback': ['None'],
        'Preferences': ['None'],
        'Crash reporting': [],
        'Analytics': [],
        'Who may use the app': ['Nobody'],
        'CI': ['None'],
      },
      options: ['--skip-external-setup'],
    );

    expect(run.code, 0, reason: run.lines.join('\n'));
    // firebase_auth is the only module that provides the authentication,
    // which Sign in with Apple requires, so there is nothing to ask.
    expect(
      [for (final question in run.asked) question.message],
      isNot(contains(startsWith('Authentication:'))),
    );
    expect(
      run.lines,
      contains(
        'Adding firebase_auth: the only provider of the authentication '
        'role, which apple_sign_in requires.',
      ),
    );
    final app = run.files.directory('/work/my_app');
    expect(
      app.childFile('lib/core/auth/sign_in_methods.dart').readAsStringSync(),
      allOf(
        contains('credential: method0.appleCredential,'),
        contains("issuer: 'https://appleid.apple.com',"),
      ),
    );
    expect(
      app.childFile('ios/Runner/Runner.entitlements').readAsStringSync(),
      contains('<key>com.apple.developer.applesignin</key>'),
    );
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      allOf(contains('  sign_in_with_apple: '), contains('  crypto: ')),
    );
    expect(
      app.childFile('README.md').readAsStringSync(),
      contains('\n## Sign in with Apple\n'),
    );
  });

  test(
      'a run tells of the steps by hand that Sign in with Apple needs after '
      'the line of the app, with the link to their guide on the site of SMF, '
      'and --explain lists the steps with their contributors', () async {
    const options = ['--no-input', '-m', 'apple_sign_in'];
    const link = 'https://doc.saymyframe.com/setup?steps=app_entry.ios_app_id,'
        'firebase_auth.apple_provider,firebase_auth.apple_revocation';
    // The App ID of the entitlement of the module, and Apple in the Firebase
    // project of the provider of the auth role.
    const appId = 'app_entry.ios_app_id: In Xcode, sign the iOS app with '
        'your paid Apple Developer team (apple_sign_in)';
    const appleProvider = 'firebase_auth.apple_provider: Turn on Sign in '
        'with Apple in Firebase Authentication (firebase_auth)';
    const appleRevocation = 'firebase_auth.apple_revocation: Give Firebase '
        'your Sign in with Apple key, so that deleting an account works '
        '(firebase_auth)';

    final run = await _create(const {}, options: options);

    expect(run.code, 0, reason: run.lines.join('\n'));
    const byHand = 'Finish the setup by hand in 3 steps:\n  $link';
    expect(run.infos, contains(byHand));
    expect(run.warnings, isNot(contains(byHand)));
    expect(
      run.lines.indexOf(byHand),
      greaterThan(
        run.lines.indexOf('Created my_app in /work/my_app.'),
      ),
    );
    // The README of the app links to the same guide.
    expect(
      run.files.file('/work/my_app/README.md').readAsStringSync(),
      contains('[The guide]($link)'),
    );

    final explained =
        await _create(const {}, options: [...options, '--explain']);

    expect(explained.code, 0, reason: explained.lines.join('\n'));
    expect(
      explained.infos,
      containsAllInOrder([
        'After generation',
        'By hand',
        '  $link',
        '  $appId',
        '  $appleProvider',
        '  $appleRevocation',
      ]),
    );
    expect(
      explained.files.directory('/work/my_app').existsSync(),
      isFalse,
    );
  });

  test(
      'a run in a terminal offers the sign-in among the features, asks '
      'which module manages the state of its screens, with no choice of '
      'none, adds the only providers of the authentication and of the '
      'settings screen without a question, and asks who may use the app '
      'without an account', () async {
    final run = await _create(
      {
        'Features': ['home', 'sign_in'],
        'Infrastructure': [],
        'Layout': ['None'],
        'Onboarding screen': ['None'],
        'State management': ['riverpod'],
        'Theme': ['None'],
        'App icon': ['None'],
        'Splash screen': ['None'],
        'REST API': ['None'],
        'Remote config': ['None'],
        'Localization': ['None'],
        'Dependency injection': ['None'],
        'Events': ['None'],
        'Notifications': ['None'],
        'Push messages': ['None'],
        'Values in .env': ['None'],
        'Purchases': ['None'],
        'Ads': ['None'],
        'Store reviews': ['None'],
        'Feedback': ['None'],
        'Preferences': ['None'],
        'Crash reporting': [],
        'Analytics': [],
        'Who may use the app': ['Nobody'],
        'CI': ['None'],
      },
      options: ['--skip-external-setup'],
    );

    expect(run.code, 0, reason: run.lines.join('\n'));
    final asked = {
      for (final question in run.asked) question.message: question.shown,
    };
    // The screens of the sign-in keep their state with the state manager
    // of the app, so the app has one: the question says who requires it
    // and has no None.
    expect(
      asked['State management: sign_in requires the state management role. '
          'Which module provides it?'],
      [
        'bloc — BLoC with flutter_bloc',
        'riverpod — Riverpod with flutter_riverpod',
      ],
    );
    // firebase_auth is the only module that provides the authentication,
    // which the sign-in requires, so there is nothing to ask.
    expect(asked.keys, isNot(contains(startsWith('Authentication:'))));
    expect(
      run.lines,
      contains(
        'Adding firebase_auth: the only provider of the authentication '
        'role, which sign_in requires.',
      ),
    );
    expect(
      run.lines,
      contains('Adding firebase_core: a dependency of firebase_auth.'),
    );
    // Nor about the settings screen, which has the entry of the account.
    expect(asked.keys, isNot(contains(startsWith('Settings screen'))));
    expect(
      run.lines,
      contains(
        'Adding settings: the only provider of the settings screen role, '
        'which sign_in requires.',
      ),
    );
    // The mode of the auth role is asked last, as in an app without the
    // screens.
    expect(run.asked.last.message, 'Who may use the app without an account?');
    final app = run.files.directory('/work/my_app');
    // The screens come with the state layer of the chosen state manager.
    expect(
      app.childFile('lib/features/sign_in/sign_in_notifier.dart').existsSync(),
      isTrue,
    );
    expect(
      app.childFile('lib/features/sign_in/sign_in_cubit.dart').existsSync(),
      isFalse,
    );
    // The settings screen has the entry of the account, which leads to the
    // screen of the account.
    expect(
      app
          .childFile('lib/features/settings/settings_screen.dart')
          .readAsStringSync(),
      contains('AccountSetting()'),
    );
    expect(
      app.childFile('lib/features/sign_in/account_screen.dart').existsSync(),
      isTrue,
    );
    expect(
      app.childFile('pubspec.yaml').readAsStringSync(),
      allOf(contains('  flutter_riverpod: '), isNot(contains('flutter_bloc'))),
    );
    // The router asks the two guards of the sign-in, which read the
    // session of the app, and the app starts on the start screen once the
    // gate allows.
    expect(
      app.childFile('lib/core/router/app_router.dart').readAsStringSync(),
      allOf(
        contains("'sign_in.gate',"),
        contains('allows: guard0.signInAllowsApp(),'),
        contains("'sign_in.hasAccount',"),
        contains('allows: guard0.signInHasAccount(),'),
        contains('redirectTo: const SignInSignInLocation(),'),
      ),
    );
    expect(
      app
          .childFile('lib/core/router/app_router_factory.dart')
          .readAsStringSync(),
      allOf(
        contains("initialLocation: '/home',"),
        contains("path: '/sign_in',"),
      ),
    );
  });

  test(
      'a run in a terminal that picks every module asks its questions in '
      'their order, and none of a role that an earlier answer needs, whose '
      'only provider it adds', () async {
    const picked = [
      'home',
      'sign_in',
      'update_required',
      'firebase_core',
      'google_sign_in',
      'apple_sign_in',
      'bottom_tabs',
      'onboarding',
      'gen_l10n',
      'material_theme',
      'launcher_icons',
      'native_splash',
      'firebase_messaging',
      'get_it',
      'bloc',
      'event_bus',
      'paywall',
      'admob',
      'firebase_crashlytics',
      'sentry',
      'firebase_analytics',
      'posthog',
      'dio',
      'email_feedback',
      'github_actions',
    ];
    final run = await _create(
      {
        'Features': ['home', 'sign_in', 'paywall', 'update_required'],
        'Infrastructure': ['firebase_core', 'google_sign_in', 'apple_sign_in'],
        'Layout': ['bottom_tabs'],
        'Onboarding screen': ['onboarding'],
        'Localization': ['gen_l10n'],
        'Theme': ['material_theme'],
        'App icon': ['launcher_icons'],
        'Making the app icon': ['yes'],
        'Splash screen': ['native_splash'],
        'Making the splash screen': ['yes'],
        'Push messages': ['firebase_messaging'],
        'Dependency injection': ['get_it'],
        'State management': ['bloc'],
        'Events': ['event_bus'],
        'Crash reporting': ['firebase_crashlytics', 'sentry'],
        'Analytics': ['firebase_analytics', 'posthog'],
        'Does the app collect analytics': ['Yes'],
        'Who may use the app': ['Nobody'],
        'REST API': ['dio'],
        'Ads': ['admob'],
        'Feedback': ['email_feedback'],
        'CI': ['github_actions'],
      },
      options: ['--skip-external-setup'],
    );

    expect(run.code, 0, reason: run.lines.join('\n'));
    // The modules without a role come first, by kind. Then the roles, each
    // after the roles that require it: the screens, of which the layout,
    // the settings screen and the onboarding screen require the router and
    // so come before its question; the look of the app, its languages and
    // its theme; the push messages, before the notifications that their
    // role requires, which come after the two screens that the
    // notifications role adds to; what is under the hood,
    // the preferences that the localization, the theme, the onboarding, the
    // notifications and the store reviews require, the DI container, the
    // state manager and the events; what the app talks to, the
    // authentication, the REST API, the purchases, the ads and the feedback;
    // the store reviews and the remote config, which update_required
    // requires, need no question; what tells how it runs, the crash
    // reporting and the analytics, which come before the values of .env that
    // sentry and posthog require; and last what gets it released, its icon,
    // its splash screen and CI. The choices of the roles come once the
    // modules are known, and
    // the question about a step that the user may leave for later once the
    // app is rendered.
    expect(run.asked.map((question) => question.message), [
      'Features: which do you want?',
      'Infrastructure: which do you want?',
      'Layout: which module provides it?',
      'Onboarding screen: which module provides it?',
      'Localization: which module provides it?',
      'Theme: which module provides it?',
      'Push messages: which module provides it?',
      'Dependency injection: which module provides it?',
      equals(
        'State management: sign_in requires the state management role. '
        'Which module provides it?',
      ),
      'Events: which module provides it?',
      'REST API: which module provides it?',
      'Ads: which module provides it?',
      'Feedback: which module provides it?',
      'Crash reporting: which module provides it?',
      'Analytics: which module provides it?',
      'App icon: which module provides it?',
      'Splash screen: which module provides it?',
      'CI: which module provides it?',
      'Does the app collect analytics before the user agrees?',
      'Who may use the app without an account?',
      startsWith('Making the app icon from assets/branding ('),
      equals(
        'Making the splash screen from assets/branding (dart run '
        'flutter_native_splash:create), for native_splash. Run it now?',
      ),
    ]);
    // The answers before the questions of the settings screen, the router,
    // the notifications, the preferences, the purchases, the values of .env,
    // the remote config, the store reviews and the authentication need those
    // roles, so the run asks none of them and adds their only providers.
    final added = [
      for (final line in run.lines)
        if (line.startsWith('Adding ')) line,
    ];
    expect(added, [
      equals(
        'Adding flutter_core: the only provider of the app entry role, which '
        'every app needs.',
      ),
      equals(
        'Adding go_router: the only provider of the router role, which home '
        'requires.',
      ),
      equals(
        'Adding firebase_auth: the only provider of the authentication role, '
        'which sign_in requires.',
      ),
      equals(
        'Adding settings: the only provider of the settings screen role, '
        'which sign_in requires.',
      ),
      equals(
        'Adding revenuecat: the only provider of the purchases role, which '
        'paywall requires.',
      ),
      equals(
        'Adding dart_define: the only provider of the env role, '
        'which paywall requires.',
      ),
      equals(
        'Adding firebase_remote_config: the only provider of the remote '
        'config role, which update_required requires.',
      ),
      equals(
        'Adding in_app_review: the only provider of the store reviews role, '
        'which update_required requires.',
      ),
      equals(
        'Adding shared_preferences: the only provider of the preferences '
        'role, which onboarding requires.',
      ),
      equals(
        'Adding local_notifications: the only provider of the notifications '
        'role, which firebase_messaging requires.',
      ),
    ]);
    // So the app has every module of smf create but the other state
    // manager: a module that the CLI offers next fails this test until its
    // question has its place here.
    expect(
      {
        ...picked,
        for (final line in added) line.split(' ')[1].replaceAll(':', ''),
      },
      {
        for (final module in smfModules)
          if (module.descriptor.id.value != 'riverpod')
            module.descriptor.id.value,
      },
    );
  });

  test(
      'the router asks the guard of the onboarding before the gate of the '
      'sign-in, whichever of the two features was picked first, so a first '
      'launch shows the onboarding and then the sign-in', () async {
    final guards = <String, List<String>>{};
    for (final modules in [
      'onboarding,sign_in,bloc',
      'sign_in,bloc,onboarding',
    ]) {
      final run = await _create(
        {},
        options: ['--no-input', '--skip-external-setup', '-m', modules],
      );
      expect(run.code, 0, reason: run.lines.join('\n'));
      final router = run.files
          .file('/work/my_app/lib/core/router/app_router.dart')
          .readAsStringSync();
      guards[modules] = [
        for (final match
            in RegExp(r"RouteGuard\(\s*'([^']+)',").allMatches(router))
          match.group(1)!,
      ];
    }

    // The router shows the target of the first guard that does not allow.
    // The guard of the onboarding is of an earlier stage than those of the
    // sign-in, which decides their order, not the order of the modules.
    expect(guards, {
      'onboarding,sign_in,bloc': [
        'onboarding.firstRun',
        'sign_in.gate',
        'sign_in.hasAccount',
      ],
      'sign_in,bloc,onboarding': [
        'onboarding.firstRun',
        'sign_in.gate',
        'sign_in.hasAccount',
      ],
    });
  });

  group('the warning of the destinations of an app without a layout', () {
    // What `smf create` reports of the destinations of an app with
    // [modules], without a terminal.
    Future<List<String>> warningsOf(
      String modules, {
      List<String> options = const [],
    }) async {
      final run = await _create(
        {},
        options: [
          '--no-input',
          '--skip-external-setup',
          '-m',
          modules,
          ...options,
        ],
      );
      expect(run.code, 0, reason: run.lines.join('\n'));
      return [
        for (final line in run.lines)
          if (line.contains('main navigation')) line,
      ];
    }

    const ofSettings = '[role:router]: No module provides the layout role, '
        'so the app has no main navigation to lead to the destination '
        '/settings (settings). '
        'Choose a provider of the role, or open it from a screen of yours '
        'with context.nav.';

    test(
        'is given once, with the path and the module of each destination '
        'that the app does not start in, and not in an app with a layout',
        () async {
      expect(await warningsOf('home,settings'), [ofSettings]);
      // The app starts on the settings screen, so the other destination is
      // the one that it has no main navigation for.
      expect(
        await warningsOf('home,settings', options: ['--start', '/settings']),
        [ofSettings.replaceFirst('/settings (settings)', '/home (home)')],
      );

      expect(await warningsOf('home,settings,bottom_tabs'), isEmpty);
      // The only destination of the app is the screen that it starts on.
      expect(await warningsOf('home'), isEmpty);
    });

    test(
        'stops a run with --strict, which names its code and creates '
        'nothing, unless --allow-warning names the code', () async {
      final strict = await _create(
        {},
        options: [
          '--no-input',
          '--skip-external-setup',
          '-m',
          'home,settings',
          '--strict',
        ],
      );

      const stopped = 'Generation stopped because of a warning about the '
          'app. Without --strict, the run goes on after it.';
      final cause = '  warning [role:router] router.no_main_navigation'
          '${ofSettings.substring('[role:router]'.length)}';

      expect(strict.code, SmfExitCodes.generationFailed);
      // After the modules that the run added.
      expect(strict.lines.skip(2), [stopped, cause]);
      expect(strict.warnings, isEmpty);
      expect(strict.files.directory('/work/my_app').existsSync(), isFalse);

      expect(
        await warningsOf(
          'home,settings',
          options: [
            '--strict',
            '--allow-warning=router.no_main_navigation',
          ],
        ),
        [ofSettings],
      );
    });

    test(
        'has only what the router knows of a destination, so it is the same '
        'line for an app with sign-in and for one without it, with no word '
        'of an account or of a setting', () async {
      final without = await warningsOf('home,settings');
      final withSignIn = await warningsOf('home,sign_in,bloc');

      expect(without, [ofSettings]);
      expect(withSignIn, without);
      // The path and the module of the destination are all that the line
      // has of the features of the app.
      final words =
          without.single.replaceAll('/settings (settings)', '').toLowerCase();
      for (final word in ['account', 'sign', 'setting', 'tab']) {
        expect(words, isNot(contains(word)), reason: word);
      }
    });
  });
}
