import 'dart:convert';
import 'dart:io' as io;

import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:mason/mason.dart' show MasonBundle, MasonBundledFile;
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/src/environment.dart';
import 'package:smf_pipeline/src/resolver.dart';

// The tests reach the stages of the pipeline, which the public library
// keeps internal, through this file.
export 'package:smf_pipeline/src/choices.dart';
export 'package:smf_pipeline/src/collector.dart';
export 'package:smf_pipeline/src/environment.dart';
export 'package:smf_pipeline/src/errors.dart';
export 'package:smf_pipeline/src/explain.dart';
export 'package:smf_pipeline/src/identity.dart';
export 'package:smf_pipeline/src/order.dart';
export 'package:smf_pipeline/src/pipeline.dart';
export 'package:smf_pipeline/src/postgen.dart';
export 'package:smf_pipeline/src/preflight.dart';
export 'package:smf_pipeline/src/pubspec.dart';
export 'package:smf_pipeline/src/resolver.dart';
export 'package:smf_pipeline/src/selection.dart';
export 'package:smf_pipeline/src/steps.dart';
export 'package:smf_pipeline/src/validation.dart';

/// A role for tests, configured through its constructor.
final class TestRole<D extends Object> extends Role<D> {
  TestRole(
    this.id, {
    this.cardinality = RoleCardinality.atMostOne,
    Set<Role> requires = const {},
    Set<Role> uses = const {},
    Set<Role> feeds = const {},
    this.sockets = const [],
    this.socketFamilies = const [],
    this.options = const [],
    this.template,
    this.moduleRules = const [],
    this.structuralRules = const [],
    this.openToAllModules = false,
    this.interface = const RoleInterface(),
  })  : _requires = requires,
        _uses = uses,
        _feeds = feeds;

  @override
  final String id;

  @override
  String get description => id;

  @override
  final RoleCardinality cardinality;

  @override
  final bool openToAllModules;

  final Set<Role> _requires;
  final Set<Role> _uses;
  final Set<Role> _feeds;

  @override
  Set<Role> get requires => _requires;

  @override
  Set<Role> get uses => _uses;

  @override
  Set<Role> get feeds => _feeds;

  @override
  final List<SocketRef> sockets;

  @override
  final List<SocketFamily<Object?, SocketKind>> socketFamilies;

  @override
  final List<RoleOption> options;

  @override
  final RoleTemplate<D>? template;

  @override
  final List<ModuleRule<D>> moduleRules;

  @override
  final List<StructuralRule<D>> structuralRules;

  @override
  final RoleInterface interface;
}

/// A template for tests that returns what it is given and records its
/// calls.
final class TestTemplate<D extends Object> extends RoleTemplate<D> {
  TestTemplate({
    this.contributions = const [],
    this.issues = const [],
    this.choice,
    this.warnings = const [],
    this.steps = const [],
  });

  final List<Contribution> contributions;
  final List<SmfIssue> issues;
  final Object? choice;

  /// The warnings that [choose] reports with [RoleChoiceContext.warn].
  final List<SmfIssue> warnings;

  /// The steps by hand that [manualSteps] returns.
  final List<ManualStep> steps;

  /// The inputs of [validate], in order.
  final List<RoleHookInput<D>> validated = [];

  /// The inputs of [manualSteps], in order.
  final List<RoleHookInput<D>> listed = [];

  /// The contexts of [choose], in order.
  final List<RoleChoiceContext<D>> chosen = [];

  @override
  List<Contribution> contribute(ModuleContext context) => contributions;

  @override
  List<SmfIssue> validate(RoleHookInput<D> input) {
    validated.add(input);
    return issues;
  }

  @override
  List<ManualStep> manualSteps(RoleHookInput<D> input) {
    listed.add(input);
    return steps;
  }

  @override
  Future<Object?> choose(RoleChoiceContext<D> context) async {
    chosen.add(context);
    warnings.forEach(context.warn);
    return choice;
  }
}

/// A provider for tests that returns [issues] from [validate] and [steps]
/// from [manualSteps].
final class TestProvider<D extends Object> extends RoleProvider<D> {
  TestProvider(this.role, {this.issues = const [], this.steps = const []});

  @override
  final Role<D> role;

  final List<SmfIssue> issues;

  /// The steps by hand that [manualSteps] returns.
  final List<ManualStep> steps;

  /// The inputs of [validate], in order.
  final List<RoleHookInput<D>> validated = [];

  @override
  List<SmfIssue> validate(RoleHookInput<D> input) {
    validated.add(input);
    return issues;
  }

  @override
  List<ManualStep> manualSteps(RoleHookInput<D> input) => steps;
}

/// A module for tests with a fixed descriptor and contributions.
final class TestModule extends SmfModule {
  TestModule(
    String id, {
    ModuleKind kind = plainKind,
    Set<String> dependsOn = const {},
    Set<Role> requires = const {},
    Set<Role> uses = const {},
    Set<Role> feeds = const {},
    List<RoleProvider> providers = const [],
    Variants? variants,
    List<SocketRef> sockets = const [],
    List<SocketFamily<Object?, SocketKind>> socketFamilies = const [],
    this.contributions = const [],
    String? description,
    bool selectedByDefault = false,
  }) : descriptor = ModuleDescriptor(
          id: ModuleId(id),
          description: description ?? 'The module $id',
          kind: kind,
          dependsOn: {for (final id in dependsOn) ModuleId(id)},
          requires: requires,
          uses: uses,
          feeds: feeds,
          providers: providers,
          variants: variants,
          sockets: sockets,
          socketFamilies: socketFamilies,
          selectedByDefault: selectedByDefault,
        );

  @override
  final ModuleDescriptor descriptor;

  final List<Contribution> contributions;

  @override
  List<Contribution> contribute(ModuleContext context) => contributions;
}

/// A kind without rules, for tests.
const plainKind = ModuleKind(id: 'plain', label: 'Plain modules');

/// The module that provides the app entry in tests, with the base value of
/// the minimum iOS version, the Dart SDK constraint and the dependency on
/// Flutter, as flutter_core contributes them, and the files of [entryBrick]
/// and [fallbackBrick] with the default flavor unless [bricks] is `false`.
TestModule scaffold({
  List<Contribution> contributions = const [],
  bool bricks = true,
}) =>
    TestModule(
      'scaffold',
      kind: ModuleKinds.scaffold,
      providers: [const RoleProvider.plain(appEntryRole)],
      contributions: [
        if (bricks) ...[
          entryBrick(),
          fallbackBrick(),
          PubspecContribution.flutter(
            defaultFlavor: AppEntryRole.defaultFlavor.name,
          ),
        ],
        AppEntryRole.iosDeploymentTarget.value('13.0'),
        const PubspecContribution.environment(sdk: '^3.8.1'),
        const PubspecContribution.sdk('flutter'),
        ...contributions,
      ],
    );

/// The files of [entryBrick].
const Map<String, String> entryFiles = {
  'pubspec.yaml': '''
name: {{app_name}}
publish_to: none

{{{smf_pubspec_environment}}}

{{{smf_pubspec_dependencies}}}

{{{smf_pubspec_dev_dependencies}}}

{{{smf_pubspec_flutter}}}
''',
  'lib/main.dart': '''
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'core/app/failed_start.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await bootstrap();
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }
  runApp(
    {{{smf_app_entry__root_wrappers_open}}}const App(){{{smf_app_entry__root_wrappers_close}}},
  );
}
''',
  'lib/bootstrap.dart': '''
{{{smf_app_entry__top_level}}}

Future<void> bootstrap() async {
{{{smf_app_entry__bootstrap_early}}}
{{{smf_app_entry__bootstrap_platform}}}
{{{smf_app_entry__bootstrap_di}}}
{{{smf_app_entry__bootstrap_late}}}
}
''',
  'lib/app.dart': '''
import 'package:flutter/material.dart';

{{^has_router}}import 'core/app/fallback_start_screen.dart';{{/has_router}}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
{{{smf_app_entry__app_args}}}
        builder: (context, child) =>
            {{{smf_app_entry__app_builder_open}}}child!{{{smf_app_entry__app_builder_close}}},
        {{^has_router}}home: const FallbackStartScreen(),{{/has_router}}
      );
}
''',
  'android/app/src/main/AndroidManifest.xml': '''
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
{{{smf_app_entry__android_manifest_permissions}}}
    <application>
        <activity android:name=".MainActivity">
{{{smf_app_entry__main_activity_intent_filters}}}
        </activity>
{{{smf_app_entry__android_manifest_application_meta}}}
{{{smf_app_entry__android_manifest_application_components}}}
    </application>
</manifest>
''',
  'android/settings.gradle.kts': '''
plugins {
{{{smf_app_entry__gradle_settings_plugins}}}
}
''',
  'android/app/build.gradle.kts': '''
plugins {
{{{smf_app_entry__gradle_app_plugins}}}
}

val keyProperties = Properties()
rootProject.file("key.properties").reader().use { keyProperties.load(it) }
val uploadStore = keyProperties.getProperty("storeFile")
val uploadStorePassword = keyProperties.getProperty("storePassword")
val uploadKeyAlias = keyProperties.getProperty("keyAlias")
val uploadKeyPassword = keyProperties.getProperty("keyPassword")

android {
    compileOptions {
{{{smf_app_entry__android_core_library_desugaring_enabled}}}
    }

    defaultConfig {
        applicationId = "{{org_name}}.{{app_name}}"
    }

    flavorDimensions += "default"
    productFlavors {
        create("dev") {
            dimension = "default"
            applicationIdSuffix = ".dev"
        }
        create("staging") {
            dimension = "default"
            applicationIdSuffix = ".staging"
        }
        create("prod") {
            dimension = "default"
        }
    }
}

dependencies {
{{{smf_app_entry__gradle_app_dependencies}}}
{{{smf_app_entry__android_core_library_desugaring_library}}}
}

if (gradle.startParameter.taskNames.any { it.substringAfterLast(':') == "bundleProdRelease" }) {
{{{smf_app_entry__android_store_checks}}}
}
''',
  AppEntryRole.iosStoreChecksFile: r'''
if [ "$CONFIGURATION" = "Release-prod" ] && [ "$ACTION" = install ]; then
  [ -n "$SRCROOT" ] || { echo "error: SRCROOT is not set."; exit 1; }
{{{smf_app_entry__ios_store_checks}}}
fi
''',
  'ios/Podfile':
      "platform :ios, '{{{smf_app_entry__ios_deployment_target}}}'\n",
  'README.md': '# {{app_name}}\n\n${AppEntryRole.generatedWith}\n'
      '{{{smf_app_entry__readme_sections}}}\n',
  AppEntryRole.gitignoreFile: '/build/\n{{{smf_app_entry__gitignore}}}\n',
  'ios/Runner/Info.plist': '''
<plist version="1.0">
<dict>
{{{smf_app_entry__info_plist}}}
</dict>
</plist>
''',
  'ios/Runner/AppDelegate.swift': '''
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
{{{smf_app_entry__ios_app_delegate_launch}}}
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
{{{smf_app_entry__ios_app_delegate_engine}}}
  }
}
''',
  'ios/Runner/Runner.entitlements': '''
<plist version="1.0">
<dict>
{{{smf_app_entry__ios_entitlements}}}
</dict>
</plist>
''',
};

/// A brick of a small app with the tags of every socket of the app entry
/// that a provider of the role holds, and of the pipeline in its pubspec;
/// see [entryFiles]. The template of the role has the tag of the sections
/// of the guide for coding agents.
///
/// Its root shows the fallback start screen of [fallbackBrick] in an app
/// without a router.
BrickContribution entryBrick() =>
    BrickContribution(bundle('entry', files: entryFiles));

/// The file of the fallback start screen, which only an app that no route
/// starts has, as [AppEntryRole.fallbackStartScreen] requires.
const Map<String, String> fallbackFiles = {
  AppEntryRole.fallbackStartScreenFile: '''
import 'package:flutter/widgets.dart';

class FallbackStartScreen extends StatelessWidget {
  const FallbackStartScreen({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox();
}
''',
};

/// The brick of [fallbackFiles], under the condition of the fallback start
/// screen.
BrickContribution fallbackBrick() => BrickContribution(
      bundle('fallback', files: fallbackFiles),
      whenChosen: const {RouterRole.noStartRoute},
    );

/// The context of a test app.
const testContext = ModuleContext(
  appName: 'my_app',
  orgName: 'com.example',
  appIdentity: AppIdentity(
    platforms: ['android', 'ios'],
    androidApplicationId: 'com.example.my_app',
    iosBundleId: 'com.example.my-app',
    androidNamespace: 'com.example.my_app',
  ),
);

/// The link of a front end in the tests to the guide of [steps], the steps
/// by hand of an app (see [SetupLink]): a page with the wires of the steps,
/// in order, in its query.
Uri guideOf(List<ManualStepId> steps) => Uri.parse(
      'https://guide.example/setup?steps='
      '${[for (final step in steps) step.wire].join(',')}',
    );

/// A bundle named [name] with empty files at [paths] and the [files] with
/// their text.
MasonBundle bundle(
  String name, {
  List<String> paths = const [],
  Map<String, String> files = const {},
  bool hooks = false,
}) =>
    MasonBundle(
      name: name,
      description: name,
      version: '0.1.0',
      files: [
        for (final path in paths) MasonBundledFile(path, '', 'text'),
        for (final MapEntry(key: path, value: text) in files.entries)
          MasonBundledFile(path, base64.encode(utf8.encode(text)), 'text'),
      ],
      hooks: [
        if (hooks) const MasonBundledFile('hooks/pre_gen.dart', '', 'text'),
      ],
    );

/// What the logger of a [FakeHost] received.
final class FakeLogger implements SmfLogger {
  final List<String> infos = [];
  final List<String> details = [];
  final List<String> warnings = [];
  final List<String> errors = [];
  final List<String> successes = [];

  /// The messages but the details, in the order they came, each after its
  /// level, as in `warn: The tool is missing.`.
  final List<String> reports = [];

  /// What happened to progress indicators: `start`, `update`, `complete`
  /// or `fail`, each with its message.
  final List<String> progresses = [];

  @override
  void info(String message) {
    infos.add(message);
    reports.add('info: $message');
  }

  @override
  void detail(String message) => details.add(message);

  @override
  void warn(String message) {
    warnings.add(message);
    reports.add('warn: $message');
  }

  @override
  void error(String message) {
    errors.add(message);
    reports.add('error: $message');
  }

  @override
  void success(String message) {
    successes.add(message);
    reports.add('success: $message');
  }

  @override
  SmfProgress progress(String message) {
    progresses.add('start: $message');
    return _Progress(progresses);
  }
}

final class _Progress implements SmfProgress {
  _Progress(this._events);

  final List<String> _events;

  @override
  void complete([String? message]) => _events.add('complete: $message');

  @override
  void fail([String? message]) => _events.add('fail: $message');

  @override
  void update(String message) => _events.add('update: $message');
}

/// A question the [ScriptedPrompter] was asked.
final class Prompt {
  const Prompt(this.kind, this.message, this.shown);

  /// `confirm`, `input`, `select` or `multiSelect`.
  final String kind;

  final String message;

  /// The displayed choices of a selection.
  final List<String> shown;

  @override
  String toString() => '$kind: $message $shown';
}

/// A prompter that answers from a script and records the questions.
///
/// An answer that is an [Exception] is thrown instead, as when the user
/// cancels the question. Each other answer is, by kind of question:
/// - `confirm`: a bool;
/// - `input`: a string, or `null` for the default value;
/// - `select`: the start of the displayed choice to pick, or `null` for the
///   default value;
/// - `multiSelect`: the starts of the displayed choices to pick, or `null` for
///   the default values.
final class ScriptedPrompter implements SmfPrompter {
  ScriptedPrompter(List<Object?> answers) : _answers = [...answers];

  final List<Object?> _answers;

  /// The questions asked, in order.
  final List<Prompt> asked = [];

  Object? _next(Prompt prompt) {
    asked.add(prompt);
    if (_answers.isEmpty) throw StateError('Unexpected question: $prompt');
    final answer = _answers.removeAt(0);
    if (answer is Exception) throw answer;
    return answer;
  }

  /// Whether every answer was used.
  bool get done => _answers.isEmpty;

  @override
  Future<bool> confirm(String message, {bool defaultValue = false}) async =>
      _next(Prompt('confirm', message, const [])) as bool? ?? defaultValue;

  @override
  Future<String> input(String message, {String? defaultValue}) async =>
      _next(Prompt('input', message, const [])) as String? ??
      defaultValue ??
      '';

  @override
  Future<T> select<T extends Object>(
    String message,
    List<T> choices, {
    String Function(T choice)? display,
    T? defaultValue,
  }) async {
    final shown = [for (final c in choices) display?.call(c) ?? '$c'];
    final answer = _next(Prompt('select', message, shown)) as String?;
    if (answer == null) {
      return defaultValue ?? (throw StateError('No default for: $message'));
    }
    final index = shown.indexWhere((text) => text.startsWith(answer));
    if (index < 0) throw StateError('No choice "$answer" in $shown');
    return choices[index];
  }

  @override
  Future<List<T>> multiSelect<T extends Object>(
    String message,
    List<T> choices, {
    String Function(T choice)? display,
    List<T> defaultValues = const [],
  }) async {
    final shown = [for (final c in choices) display?.call(c) ?? '$c'];
    final answer = _next(Prompt('multiSelect', message, shown)) as List?;
    if (answer == null) return defaultValues;
    return [
      for (var i = 0; i < choices.length; i++)
        if (answer.any((start) => shown[i].startsWith(start as String)))
          choices[i],
    ];
  }
}

/// A process runner that answers `run` from [results], by executable, and
/// records the calls.
final class ScriptedProcessRunner implements SmfProcessRunner {
  ScriptedProcessRunner(this.results);

  final Map<String, SmfProcessResult> results;

  /// The calls, as the executable followed by the arguments.
  final List<List<String>> calls = [];

  @override
  Future<SmfProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String> environment = const {},
    bool runInShell = false,
    void Function(String line)? onOutput,
    Duration? timeout,
  }) async {
    calls.add([executable, ...arguments]);
    return results[executable] ??
        (throw StateError('Unexpected command $executable'));
  }

  @override
  Future<int> runInteractive(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String> environment = const {},
    bool runInShell = false,
  }) =>
      throw UnimplementedError('runInteractive $executable');
}

/// A process runner that fails on every call; the stages 1 to 7 run no
/// commands themselves.
final class NoProcessRunner implements SmfProcessRunner {
  @override
  Future<SmfProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String> environment = const {},
    bool runInShell = false,
    void Function(String line)? onOutput,
    Duration? timeout,
  }) =>
      throw UnimplementedError('run $executable');

  @override
  Future<int> runInteractive(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String> environment = const {},
    bool runInShell = false,
  }) =>
      throw UnimplementedError('runInteractive $executable');
}

/// A host for tests: an in-memory file system whose current directory is
/// `/work`, with a Flutter SDK in `/sdk/bin` on the `PATH` unless
/// `flutter` is `false`.
final class FakeHost {
  FakeHost({
    List<Object?> answers = const [],
    bool terminal = false,
    bool flutter = true,
    Map<String, String>? environment,
    this.operatingSystem = HostOperatingSystem.linux,
    SmfProcessRunner? processRunner,
  })  : prompter = ScriptedPrompter(answers),
        processRunner = processRunner ?? NoProcessRunner(),
        _terminal = terminal,
        fileSystem = MemoryFileSystem.test(
          style: operatingSystem == HostOperatingSystem.windows
              ? FileSystemStyle.windows
              : FileSystemStyle.posix,
        ) {
    final context = fileSystem.path;
    final root = operatingSystem == HostOperatingSystem.windows ? r'C:\' : '/';
    final work = fileSystem.directory(context.join(root, 'work'))
      ..createSync(recursive: true);
    fileSystem.currentDirectory = work;
    final bin = context.join(root, 'sdk', 'bin');
    if (flutter) {
      final windows = operatingSystem == HostOperatingSystem.windows;
      for (final name
          in windows ? ['flutter.bat', 'dart.bat'] : ['flutter', 'dart']) {
        fileSystem.file(context.join(bin, name)).createSync(recursive: true);
      }
      // What tells the bin directory of a Flutter SDK apart.
      fileSystem
          .directory(context.join(bin, 'cache', 'dart-sdk'))
          .createSync(recursive: true);
    }
    variables = environment ?? {'PATH': bin};
  }

  final ScriptedPrompter prompter;
  final SmfProcessRunner processRunner;
  final FakeLogger logger = FakeLogger();
  final MemoryFileSystem fileSystem;
  final HostOperatingSystem operatingSystem;
  final bool _terminal;
  late final Map<String, String> variables;

  /// The file system that [host] gives the pipeline: [fileSystem], unless a
  /// test puts a [FaultyFileSystem] over it.
  late FileSystem hostFileSystem = fileSystem;

  SmfHost get host => SmfHost(
        prompter: prompter,
        processRunner: processRunner,
        logger: logger,
        fileSystem: hostFileSystem,
        environmentVariables: variables,
        operatingSystem: operatingSystem,
        hasTerminal: _terminal,
      );

  /// An environment of a run on this host.
  PipelineEnvironment environment({
    bool? interactive,
    bool skipExternalSetup = false,
  }) =>
      PipelineEnvironment(
        host,
        interactive: interactive ?? _terminal,
        skipExternalSetup: skipExternalSetup,
      );
}

/// A resolution of [modules], each requested, without variants.
Resolution resolutionOf(List<SmfModule> modules) => Resolution([
      for (final module in modules) ResolvedModule(module, const Requested()),
    ]);

/// A check that writes a temporary file, to see what the run does with it.
final class TempFileCheck extends PreflightCheck {
  /// The path of the file, once the check wrote it.
  String? path;

  @override
  String get id => 'temp';

  @override
  String get description => 'Temporary file';

  @override
  Future<PreflightStatus> check(SmfEnvironment environment) async {
    path = await environment.writeTempFile('probe.sh', 'true');
    return const PreflightPassed();
  }
}

/// A check for tests that reports [status], and after [install] reports
/// [afterInstall].
final class TestCheck extends PreflightCheck {
  TestCheck(
    this.id, {
    required this.status,
    this.afterInstall,
    this.required = false,
    this.binDirs = const [],
  });

  @override
  final String id;

  @override
  String get description => 'Tool $id';

  @override
  final bool required;

  PreflightStatus status;
  final PreflightStatus? afterInstall;
  final List<String> binDirs;

  int checks = 0;
  int installs = 0;

  @override
  Future<PreflightStatus> check(SmfEnvironment environment) async {
    checks++;
    return status;
  }

  @override
  Future<ToolInstall> install(SmfEnvironment environment) async {
    installs++;
    if (afterInstall != null) status = afterInstall!;
    return ToolInstall(binDirs: binDirs);
  }
}

/// A command that a [RecordingRunner] was asked to run.
final class RecordedCall {
  const RecordedCall({
    required this.executable,
    required this.arguments,
    required this.workingDirectory,
    required this.environment,
    required this.runInShell,
    required this.interactive,
    this.onOutput,
  });

  final String executable;
  final List<String> arguments;
  final String? workingDirectory;
  final Map<String, String> environment;
  final bool runInShell;
  final bool interactive;

  /// What gets the lines of the output as they come, if the caller of
  /// `run` wants them.
  final void Function(String line)? onOutput;

  /// The executable's name and the arguments, as a line.
  String get line => [executable.split('/').last, ...arguments].join(' ');

  @override
  String toString() => line;
}

/// A process runner that records every call and answers with [onRun] and
/// [onInteractive]; by default every command succeeds.
final class RecordingRunner implements SmfProcessRunner {
  RecordingRunner({this.onRun, this.onInteractive});

  /// Answers a call of [run].
  SmfProcessResult Function(RecordedCall call)? onRun;

  /// Answers a call of [runInteractive] with an exit code.
  int Function(RecordedCall call)? onInteractive;

  /// The calls, in order.
  final List<RecordedCall> calls = [];

  /// The lines of the calls, in order.
  List<String> get lines => [for (final call in calls) call.line];

  @override
  Future<SmfProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String> environment = const {},
    bool runInShell = false,
    void Function(String line)? onOutput,
    Duration? timeout,
  }) async {
    final call = RecordedCall(
      executable: executable,
      arguments: arguments,
      workingDirectory: workingDirectory,
      environment: environment,
      runInShell: runInShell,
      interactive: false,
      onOutput: onOutput,
    );
    calls.add(call);
    return onRun?.call(call) ?? const SmfProcessResult(exitCode: 0);
  }

  @override
  Future<int> runInteractive(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String> environment = const {},
    bool runInShell = false,
  }) async {
    final call = RecordedCall(
      executable: executable,
      arguments: arguments,
      workingDirectory: workingDirectory,
      environment: environment,
      runInShell: runInShell,
      interactive: true,
    );
    calls.add(call);
    return onInteractive?.call(call) ?? 0;
  }
}

/// A file system where some paths fail: directories that cannot be
/// renamed, as if they were on another file system, deleted, read or
/// created, and files that cannot be written, as [noRename], [noDelete],
/// [unreadable], [readOnly] and [unwritable] tell.
///
/// Every directory and file of it asks them when the operation runs, so a
/// test can name a path that the pipeline creates later, such as a
/// temporary directory. It also tells [beforeChange] of each change that a
/// directory or a file of it is about to make.
final class FaultyFileSystem extends ForwardingFileSystem {
  /// Creates the file system over [delegate].
  FaultyFileSystem(
    super.delegate, {
    this.noRename = _nowhere,
    this.noDelete = _nowhere,
    this.unreadable = _nowhere,
    this.readOnly = _nowhere,
    this.unwritable = _nowhere,
    this.beforeChange = _unheard,
  });

  static bool _nowhere(String path) => false;

  static void _unheard(String change) {}

  /// Hears of each change that a directory or a file of this file system
  /// is about to make, also one that then fails: `rename /a to /b` and
  /// `delete /a` of either, and `copy /a to /b`, `create /a` and `write /a`
  /// of a file.
  final void Function(String change) beforeChange;

  /// Whether the directory at a path cannot be renamed.
  final bool Function(String path) noRename;

  /// Whether the directory at a path cannot be deleted.
  final bool Function(String path) noDelete;

  /// Whether the directory at a path cannot be read, as one without any
  /// permission: it cannot be listed, and nothing below it can be looked
  /// up.
  final bool Function(String path) unreadable;

  /// Whether a path is on a file system that cannot be written, where no
  /// directory can be created.
  final bool Function(String path) readOnly;

  /// Whether the file at a path cannot be written.
  final bool Function(String path) unwritable;

  @override
  Directory directory(dynamic path) =>
      _FaultyDirectory(this, delegate.directory(path));

  @override
  File file(dynamic path) => _FaultyFile(this, delegate.file(path));

  @override
  Directory get systemTempDirectory =>
      _FaultyDirectory(this, delegate.systemTempDirectory);
}

final class _FaultyDirectory
    extends ForwardingFileSystemEntity<Directory, io.Directory>
    with ForwardingDirectory<Directory> {
  _FaultyDirectory(this._faulty, this.delegate);

  final FaultyFileSystem _faulty;

  @override
  final io.Directory delegate;

  @override
  FileSystem get fileSystem => _faulty;

  @override
  Directory wrapDirectory(io.Directory delegate) =>
      _faulty.directory(delegate.path);

  @override
  File wrapFile(io.File delegate) => _faulty.file(delegate.path);

  @override
  Link wrapLink(io.Link delegate) => delegate as Link;

  @override
  Directory childDirectory(String basename) =>
      _faulty.directory(_faulty.path.join(path, basename));

  @override
  File childFile(String basename) =>
      _faulty.file(_faulty.path.join(path, basename));

  @override
  Link childLink(String basename) =>
      (delegate as Directory).childLink(basename);

  @override
  Future<Directory> rename(String newPath) async {
    _faulty.beforeChange('rename $path to $newPath');
    return _faulty.noRename(path)
        ? throw FileSystemException('Cross-device link', path)
        : super.rename(newPath);
  }

  @override
  Future<Directory> delete({bool recursive = false}) async {
    _faulty.beforeChange('delete $path');
    return _faulty.noDelete(path)
        ? throw FileSystemException('Permission denied', path)
        : super.delete(recursive: recursive);
  }

  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) =>
      _faulty.unreadable(path)
          ? Stream.error(FileSystemException('Permission denied', path))
          : super.list(recursive: recursive, followLinks: followLinks);

  @override
  List<FileSystemEntity> listSync({
    bool recursive = false,
    bool followLinks = true,
  }) =>
      _faulty.unreadable(path)
          ? throw FileSystemException(
              'Directory listing failed',
              path,
              const OSError('Permission denied', 13),
            )
          : super.listSync(recursive: recursive, followLinks: followLinks);

  @override
  bool existsSync() {
    final context = _faulty.path;
    for (var child = path, parent = context.dirname(path);
        parent != child;
        child = parent, parent = context.dirname(parent)) {
      if (_faulty.unreadable(parent)) {
        throw FileSystemException(
          'Exists failed',
          path,
          const OSError('Permission denied', 13),
        );
      }
    }
    return super.existsSync();
  }

  @override
  Future<bool> exists() async => existsSync();

  @override
  void createSync({bool recursive = false}) {
    if (!super.existsSync() && _faulty.readOnly(path)) {
      throw FileSystemException(
        'Creation failed',
        path,
        const OSError('Read-only file system', 30),
      );
    }
    super.createSync(recursive: recursive);
  }

  @override
  Future<Directory> create({bool recursive = false}) async {
    createSync(recursive: recursive);
    return this;
  }

  @override
  Directory createTempSync([String? prefix]) => _faulty.readOnly(path)
      ? throw FileSystemException(
          'Creation of temporary directory failed',
          _faulty.path.join(path, prefix ?? ''),
          const OSError('Read-only file system', 30),
        )
      : super.createTempSync(prefix);

  @override
  Future<Directory> createTemp([String? prefix]) async =>
      createTempSync(prefix);
}

final class _FaultyFile extends ForwardingFileSystemEntity<File, io.File>
    with ForwardingFile {
  _FaultyFile(this._faulty, this.delegate);

  final FaultyFileSystem _faulty;

  @override
  final io.File delegate;

  @override
  FileSystem get fileSystem => _faulty;

  @override
  Directory wrapDirectory(io.Directory delegate) =>
      _faulty.directory(delegate.path);

  @override
  File wrapFile(io.File delegate) => _faulty.file(delegate.path);

  @override
  Link wrapLink(io.Link delegate) => delegate as Link;

  @override
  Future<File> create({bool recursive = false, bool exclusive = false}) {
    _faulty.beforeChange('create $path');
    return super.create(recursive: recursive, exclusive: exclusive);
  }

  @override
  Future<File> copy(String newPath) {
    _faulty.beforeChange('copy $path to $newPath');
    return super.copy(newPath);
  }

  @override
  Future<File> rename(String newPath) {
    _faulty.beforeChange('rename $path to $newPath');
    return super.rename(newPath);
  }

  @override
  Future<File> delete({bool recursive = false}) {
    _faulty.beforeChange('delete $path');
    return super.delete(recursive: recursive);
  }

  @override
  Future<File> writeAsBytes(
    List<int> bytes, {
    FileMode mode = FileMode.write,
    bool flush = false,
  }) async {
    _faulty.beforeChange('write $path');
    return _faulty.unwritable(path)
        ? throw FileSystemException('No space left on device', path)
        : super.writeAsBytes(bytes, mode: mode, flush: flush);
  }
}
