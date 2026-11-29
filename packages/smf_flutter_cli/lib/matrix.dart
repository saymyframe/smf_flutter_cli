/// The matrix of apps that the continuous integration of SMF generates
/// with `smf create` and analyzes with Flutter: every app that the contract
/// harness builds for a set of modules, and the apps with every module, of
/// which CI also builds a covering for Android and iOS and starts it on
/// devices, one app for each job of the plan of CI; those apps once more
/// for the other values of the mode options of the roles, which CI only
/// analyzes and tests; the apps whose tests must fail, which show that the
/// tests can fail; and the versions of Flutter that its nightly run checks
/// them with.
///
/// It serves the repository of SMF, and its API may change in any release.
library;

import 'dart:convert';
import 'dart:io' show Platform, Process, stdout;
import 'dart:isolate' show Isolate;

import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:smf_contracts/core.dart';
import 'package:smf_flutter_cli/src/ci_commands.dart';
import 'package:smf_flutter_cli/src/cli.dart';
import 'package:smf_flutter_cli/src/expected_failures.dart';
import 'package:smf_flutter_cli/src/matrix_plan.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';

export 'src/ci_commands.dart';
export 'src/expected_failures.dart';
export 'src/flutter_versions.dart';
export 'src/matrix_plan.dart';

/// An app of the matrix: the modules to ask for, which name every module of
/// the app so that no question is left, and the options of its roles.
final class MatrixApp {
  /// Creates the app that the contract harness built for [name].
  const MatrixApp(
    this.name,
    this.modules, {
    this.roleOptions = const {},
    this.modes = const {},
    this.everyModuleWith,
    this.hook,
    this.warnings = const [],
  });

  /// The case of the contract harness that the app comes from.
  final String name;

  /// The modules of the app.
  final List<ModuleId> modules;

  /// The values of role options by name, which `smf create` gets as its
  /// options ([createArguments]).
  ///
  /// An app has none for a mode option (see [RoleOption.mode]) with its
  /// first value, unless the options of every app of the matrix give one:
  /// the role chooses the first value without the option, so the matrix
  /// generates the app as a user who does not give the option does.
  final Map<String, String?> roleOptions;

  /// The values of the mode options (see [RoleOption.mode]) that set the
  /// app apart from the app with the same modules and the first value of
  /// each, by the name of the option, such as `{'clock-hours': '12'}`: those
  /// that its case of the contract harness gives (see
  /// [ContractHarness.casesOfRole] and [ContractHarness.casesOfModes]),
  /// which are among the [roleOptions] too. None for the app of any other
  /// case, whose mode options have their first value, or the value that the
  /// options of every app of the matrix give them.
  ///
  /// They tell the matrix which app it is. A [MatrixAppTest] takes the mode
  /// of an app from the choice of the role instead ([hook]), as it takes
  /// everything else that a role chose (see [MatrixAppTests.modeProblems]).
  final Map<String, String> modes;

  /// For an app with every module, one of those that the contract harness
  /// builds for each combination of the providers of the roles that take
  /// one (see [ContractHarness.casesOfAll]): the providers of its roles
  /// that take one other than the first registered provider of each, in
  /// the order of the roles, such as `[riverpod]` for the app with riverpod
  /// rather than bloc, and none for the app with the first provider of
  /// every role. The providers of a role that takes many, which every app
  /// with every module has, set no app apart. `null` for any other app of
  /// the matrix.
  ///
  /// Unlike the [name] of the case, which names the provider of every role
  /// that has several, they stay the same when another role gets a second
  /// provider.
  final List<ModuleId>? everyModuleWith;

  /// The name of the package of this app with every module among the apps
  /// generated as [base]: [base] and the ids of [everyModuleWith] after it,
  /// such as `start_app` and `start_app_riverpod`. So the app keeps its
  /// name when another role gets a second provider, and so do the ids that
  /// come from it, by which an external service may know the app.
  String packageName(String base) => [base, ...?everyModuleWith].join('_');

  /// The data and roles of the app, as for the hooks of its roles, with
  /// the choices that the roles made when the contract harness rendered
  /// it, which `smf create` makes the same with the [roleOptions]; `null`
  /// for an app that the harness did not build.
  ///
  /// A role reads what it chose for the app from the input that
  /// [Role.hookInput] builds of it, such as the route the app starts on,
  /// so a [MatrixAppTest] can expect what the app does without knowing
  /// its modules.
  final RoleHookRequest? hook;

  /// The codes of the warnings about what the app is made of that
  /// `smf create` reports for the app (see [SmfIssue.code]), such as
  /// `router.no_start` for an app that no route starts, sorted and each
  /// once: those that the contract harness found when it built the app
  /// (see [ContractResult.warnings]). None for an app that the harness did
  /// not build.
  ///
  /// The app has them on purpose, as a case of the harness with only some
  /// of the modules of an app has. So [createArguments] allows each with
  /// `--allow-warning`, and `smf create --strict` stops on any other
  /// warning, such as one that the harness missed.
  final List<String> warnings;

  /// The arguments of `smf create` that generate the app as [appName] in
  /// [directory], as CI does: without questions, external setup or the
  /// full `dart fix`, and failing instead of leaving out a module and on a
  /// warning about the app other than its [warnings].
  ///
  /// With [dartFix], they leave the full `dart fix` on, as `smf create`
  /// runs it by default: the app is then what a user gets, which the `dart
  /// fix` of a newer Flutter may change, as that of Flutter 3.50 moves an
  /// app whose code does not ignore the deprecation of the Material library
  /// to `package:material_ui`. Without it, CI checks the generated code as
  /// it is.
  List<String> createArguments(
    String appName,
    String directory, {
    bool dartFix = false,
  }) =>
      [
        'create',
        appName,
        '-m',
        modules.join(','),
        for (final MapEntry(:key, :value) in roleOptions.entries)
          if (value != null) '--$key=$value',
        '-o',
        directory,
        '--on-conflict',
        'replace',
        '--no-input',
        '--skip-external-setup',
        if (!dartFix) '--no-dart-fix',
        for (final code in warnings) '--allow-warning=$code',
        '--strict',
      ];

  /// This app with [name], [modules], [roleOptions], [modes] and
  /// [everyModuleWith], each as it is unless given: the same app of the
  /// matrix otherwise, with its [hook] and its [warnings].
  MatrixApp _with({
    String? name,
    List<ModuleId>? modules,
    Map<String, String?>? roleOptions,
    Map<String, String>? modes,
    List<ModuleId>? everyModuleWith,
  }) =>
      MatrixApp(
        name ?? this.name,
        modules ?? this.modules,
        roleOptions: roleOptions ?? this.roleOptions,
        modes: modes ?? this.modes,
        everyModuleWith: everyModuleWith ?? this.everyModuleWith,
        hook: hook,
        warnings: warnings,
      );

  @override
  String toString() => '$name (${modules.join(', ')})';
}

/// The apps of the matrix of [modules]: every app that the contract harness
/// builds for them, which covers every module and every provider with each
/// subset of the roles it uses, and the apps with every module, one for each
/// combination of the providers of roles that take one
/// (see [everyModuleAppsOf]).
///
/// Each app gets [roleOptions], the values of role options for every app,
/// the options of its case, and the answers of the harness to the
/// questions of the roles that they leave open (see
/// [ContractResult.answers]), such as `--start` with the first of several
/// screens that can start the app: `smf create` then makes the same
/// choices without a terminal. It gets no answer to the question of a mode
/// option (see [RoleOption.mode]): the role chooses the first value of
/// such an option without it, in a terminal and in a run without one, as
/// the harness checks. So `smf create` generates an app with the first
/// value without the option, as for a user who does not give it, and an
/// app of another value with the option of its case. Each app gets the
/// choices too, with the data and roles of its case ([MatrixApp.hook]),
/// and the codes of the warnings about it that the harness found
/// ([MatrixApp.warnings]), which `smf create --strict` then allows.
/// The harness renders each app in memory first, so a case that it finds
/// errors in is among the `failed` ones, since its app could not be
/// generated.
///
/// An app with every module that another case built already is that app,
/// which then has the [MatrixApp.everyModuleWith] of the app with every
/// module. The apps with every module are those of [everyModuleApps], such
/// as a pairwise covering of them; the contract harness checks all of them
/// anyway, and those that fail are among the `failed` ones.
///
/// The last apps are the apps with every module for the other values of
/// the mode options of the roles ([modeAppsOf]), those that
/// [everyModuleApps] takes next to its apps with every module (see
/// [EveryModuleSelection.selectModes]). They come after every other app,
/// so that the others have the same positions, and with them the same
/// numbers in a run, whichever of these apps a selection takes.
Future<({List<MatrixApp> apps, List<ContractResult> failed})> matrixOf(
  List<SmfModule> modules, {
  Map<String, String?> roleOptions = const {},
  EveryModuleSelection everyModuleApps = EveryModuleCombinations.all,
}) async {
  final harness = ContractHarness(
    ModuleRegistry(modules),
    roleOptions: roleOptions,
  );
  final apps = <MatrixApp>[];
  final failed = <ContractResult>[];
  for (final result in await harness.checkAll()) {
    switch (_appOf(result, harness)) {
      case final app?:
        apps.add(app);
      case null:
        failed.add(result);
    }
  }
  final everyModule = await everyModuleAppsOf(
    modules,
    roleOptions: roleOptions,
  );
  final modes = await modeAppsOf(modules, roleOptions: roleOptions);
  failed
    ..addAll(everyModule.failed)
    ..addAll(modes.failed);
  final selected = everyModuleApps.select(everyModule.apps, modules);
  for (final app in [
    ...selected,
    ...everyModuleApps.selectModes(modes.apps, selected, modules),
  ]) {
    final index = apps.indexWhere((other) => _keyOf(other) == _keyOf(app));
    if (index < 0) {
      apps.add(app);
    } else {
      apps[index] = apps[index]._with(everyModuleWith: app.everyModuleWith);
    }
  }
  return (apps: apps, failed: failed);
}

/// The apps with every module of [modules]: those that the contract
/// harness builds for each combination of the providers of the roles that
/// take one, each with as many modules as one app can have (see
/// [ContractHarness.casesOfAll]), with their [MatrixApp.everyModuleWith].
/// The apps and the options of their roles are those of [matrixOf].
///
/// With [withoutExternalSteps], they are the apps with every module that
/// needs nothing outside the app: without the modules whose steps after
/// generation need an external service, such as a network account
/// ([PostGenStep.external]), which a run that skips external setup leaves
/// for later, so that the app is complete once it is generated, and it
/// starts. The modules that depend on them, directly or not, and those
/// that are then left without a provider of a role they require, stay out
/// too, and each of the other roles gets one app for each of its
/// providers that are left.
Future<({List<MatrixApp> apps, List<ContractResult> failed})> everyModuleAppsOf(
  List<SmfModule> modules, {
  Map<String, String?> roleOptions = const {},
  bool withoutExternalSteps = false,
}) async {
  // The providers of each role in the order of all modules, which the
  // everyModuleWith of each app is relative to.
  final names = ModuleRegistry(modules);
  var registry = names;
  while (true) {
    final (:apps, :failed, :external) = await _everyModuleOf(
      ContractHarness(registry, roleOptions: roleOptions),
      names,
      withoutExternalSteps: withoutExternalSteps,
    );
    if (external.isEmpty) return (apps: apps, failed: failed);
    registry = ModuleRegistry(_without(registry.modules, external));
  }
}

/// The apps with every module of [modules] for the other values of the
/// mode options of their roles (see [RoleOption.mode]): each app of
/// [everyModuleAppsOf] once more for every combination of the values of
/// the mode options of its roles, but the combination of the first value
/// of each, which is that app itself (see [ContractHarness.casesOfModes]).
///
/// Each is an app with every module too: it has the
/// [MatrixApp.everyModuleWith] of the app with its modules, so the tests
/// that a matrix runs in its apps with every module run in it, and its
/// [MatrixApp.modes] tell it from that app. None for modules without a
/// role with a mode option, and none for an option that [roleOptions], the
/// options of every app, give a value.
///
/// The harness renders all of them in memory, and those that it finds
/// errors in are among the `failed` ones. A run of the matrix generates
/// only those that its selection takes (see
/// [EveryModuleSelection.selectModes]). CI generates none of them to build
/// it for a platform or to start it on a device: the apps of those jobs
/// are apps of [everyModuleAppsOf], which get no value of a mode option
/// from the matrix, and so the first one.
Future<({List<MatrixApp> apps, List<ContractResult> failed})> modeAppsOf(
  List<SmfModule> modules, {
  Map<String, String?> roleOptions = const {},
}) async {
  final registry = ModuleRegistry(modules);
  final harness = ContractHarness(registry, roleOptions: roleOptions);
  final apps = <MatrixApp>[];
  final failed = <ContractResult>[];
  for (final contractCase in harness.casesOfModes()) {
    final result = await harness.check(contractCase);
    final app = _appOf(
      result,
      harness,
      everyModuleWith: _everyModuleWith(contractCase, registry),
    );
    switch (app) {
      case final app?:
        apps.add(app);
      case null:
        failed.add(result);
    }
  }
  return (apps: apps, failed: failed);
}

/// The apps with every module of the registry of [harness], with their
/// [MatrixApp.everyModuleWith] relative to the providers of [names], and
/// the cases that failed. With [withoutExternalSteps], the modules of the
/// apps whose steps need an external service, which [everyModuleAppsOf]
/// then leaves out; otherwise none.
Future<
    ({
      List<MatrixApp> apps,
      List<ContractResult> failed,
      Set<ModuleId> external,
    })> _everyModuleOf(
  ContractHarness harness,
  ModuleRegistry names, {
  required bool withoutExternalSteps,
}) async {
  final apps = <MatrixApp>[];
  final failed = <ContractResult>[];
  final external = <ModuleId>{};
  for (final contractCase in harness.casesOfAll()) {
    final result = await harness.check(contractCase);
    final app = _appOf(
      result,
      harness,
      everyModuleWith: _everyModuleWith(contractCase, names),
    );
    if (app == null) {
      failed.add(result);
      continue;
    }
    apps.add(app);
    if (withoutExternalSteps) {
      external.addAll(_withExternalSteps(result.validation!));
    }
  }
  return (apps: apps, failed: failed, external: external);
}

/// The providers that [contractCase], a case of an app with every module,
/// picks for the roles that take one other than the first provider of
/// their role in [names]; see [MatrixApp.everyModuleWith]. The pick of a
/// role that takes many is its first provider in the registry of the case,
/// which is another one when the apps without external steps leave the
/// first of [names] out, and the app has all of them anyway.
List<ModuleId> _everyModuleWith(
  ContractCase contractCase,
  ModuleRegistry names,
) =>
    [
      ...{
        for (final MapEntry(key: role, value: provider)
            in contractCase.picks.entries)
          if (!role.cardinality.allowsMany &&
              provider != names.providersOf(role).first.descriptor.id)
            provider,
      },
    ];

/// The app of the matrix that [result] built, a result of [harness], or
/// `null` if the case has errors. The harness of the matrix renders every
/// app, so a case without errors has the request that the hooks of the
/// roles got ([ContractResult.hook]).
///
/// The values of its role options are the options of every case of the
/// harness, those of its case and the answers of the harness, but for its
/// answers to the questions of mode options: the harness answers such a
/// question with the first value, which the role chooses without the
/// option too, as the harness checks in a run without a terminal that gets
/// none. So the app is generated without that option. The values that its
/// case gives the mode options of the roles of the registry are its
/// [MatrixApp.modes], and the codes of the warnings about the app of the
/// result are its [MatrixApp.warnings].
MatrixApp? _appOf(
  ContractResult result,
  ContractHarness harness, {
  List<ModuleId>? everyModuleWith,
}) {
  final resolution = result.resolution;
  if (result.errors.isNotEmpty || resolution == null) return null;
  final options = result.contractCase.roleOptions;
  final modes = _modeNamesOf(harness.registry);
  return MatrixApp(
    '${result.contractCase}',
    [for (final module in resolution.modules) module.id],
    roleOptions: {
      ...harness.roleOptions,
      ...options,
      for (final MapEntry(:key, :value) in result.answers.entries)
        if (!modes.contains(key)) key: value,
    },
    modes: {
      for (final name in modes)
        if (options[name] case final value?) name: value,
    },
    everyModuleWith: everyModuleWith,
    hook: result.hook,
    warnings: List.unmodifiable(
      {for (final warning in result.warnings) warning.code!}.toList()..sort(),
    ),
  );
}

/// The names of the mode options of the roles of [registry] (see
/// [RoleOption.isMode]), in the order of the roles and of their options.
Set<String> _modeNamesOf(ModuleRegistry registry) => {
      for (final role in registry.roles)
        for (final option in role.options)
          if (option.isMode) option.name,
    };

/// What tells [app] apart from the other apps of the matrix: its modules,
/// which the variants of the modules follow from, and its
/// [MatrixApp.modes], each as `--<name>=<value>` in the order of the names.
/// So the app of another value of a mode option is not the app with the
/// same modules and the first value.
String _keyOf(MatrixApp app) => [
      ([for (final module in app.modules) module.value]..sort()).join(','),
      ...[
        for (final MapEntry(:key, :value) in app.modes.entries) '--$key=$value',
      ]..sort(),
    ].join(' ');

/// The modules whose steps after generation in the app that [validation]
/// checked need an external service ([PostGenStep.external]). A step that
/// continues a step of another module (see [PostGenStep.followUpOf]) is a
/// step of the module that contributes it.
Set<ModuleId> _withExternalSteps(ValidationResult validation) => {
      for (final collected in validation.postGenOrder.contributions)
        if (collected
            case Collected(
              contribution: PostGenStep(external: true),
              origin: ModuleOrigin(:final module),
            ))
          module,
    };

/// [modules] without those of [removed], without those that depend on one
/// of them, directly or not, and without those that are then left without a
/// provider of a role they require.
List<SmfModule> _without(List<SmfModule> modules, Set<ModuleId> removed) {
  final gone = {...removed};
  var kept = modules;
  while (true) {
    kept = [
      for (final module in kept)
        if (!gone.contains(module.descriptor.id)) module,
    ];
    final lost = _lostOf(kept, gone);
    if (lost.isEmpty) return kept;
    gone.addAll(lost);
  }
}

/// The modules of [kept] that depend on a module of [gone], or require a
/// role that no module of [kept] provides.
Set<ModuleId> _lostOf(List<SmfModule> kept, Set<ModuleId> gone) {
  final provided = {for (final module in kept) ...module.descriptor.provides};
  return {
    for (final module in kept)
      if (module.descriptor.dependsOn.any(gone.contains) ||
          !provided.containsAll(module.descriptor.effectiveRequires))
        module.descriptor.id,
  };
}

/// What the checks of the repository need to know of each of [tests], as
/// JSON, which the matrix tools print with `--app-tests --json`
/// (`tools/app_tests_test.dart`):
/// - `directory`, the directory of its files;
/// - `modules`, the ids of the modules of the matrix that the package whose
///   `app_tests` holds the directory declares, by [packages], the package
///   of each module of the matrix, such as `smf_home_flutter` for `home`;
/// - `appliesWithout`, the names of the apps of the matrix that it applies
///   to once those modules are taken out of their modules, and out of their
///   [MatrixApp.everyModuleWith], with the same name, role options and
///   hook;
/// - `uses`, the modules of the matrix whose ids it uses: those that, with
///   another id in their place in an app of the matrix, change whether it
///   applies to the app, the values of its files there, the files it
///   generates there or the values it gives the app there (see
///   [MatrixAppTest.envValues]). Each has the id of the module (`module`),
///   its package (`package`) and the names of those apps (`apps`), in the
///   order of the apps;
/// - `roles`, the ids of the roles whose contract it checks
///   ([MatrixAppTest.roles]), such as `router`;
/// - `roleFunctionUses`, the uses, in its Dart files, of the functions of
///   the roles of [modules], the modules of the matrix, that an app can
///   have several providers of. Each has the path of the file from the
///   directory and the function (`use`), such as `test/a_test.dart:
///   createCrashReporter() of lib/core/crash_reporting/crash_reporter.dart`,
///   and the id of the role of the function (`role`), such as
///   `crash_reporting`;
/// - `envKeys`, the keys that it gives the apps of the matrix values of
///   ([MatrixAppTest.envValues]), each with the module that gives the app
///   the key (`module`) and its package (`package`), or else the id of the
///   role whose template gives it (`role`), as [env] tells them (see
///   [MatrixEnv.keys]), all `null` where nothing in the app gives the key,
///   and the names of those apps (`apps`), in the order of the apps and of
///   the keys;
/// - `answer`, the answer of CI that its probe asks for
///   ([MatrixStartProbe.answer]), only if it has one, so that the checks of
///   the repository find an answer that a workflow gives the script that
///   starts the apps and that no probe asks for, which the script would
///   skip in every app; and with it `verdict`, what gives the verdict on the
///   answer ([MatrixStartProbe.verdict]), by the name of the
///   [MatrixAnswerVerdict], `app` or `exitCode`.
///
/// The app tests that a package of modules keeps test its modules, so they
/// apply only to the apps that have one of them, whichever other modules
/// the matrix has: a check of the start of every app that the provider of
/// the app entry kept would reach no app with another provider. And what
/// they depend on of the other modules of an app comes from its roles
/// ([MatrixApp.hook]), not from the ids of its modules: the screen that an
/// app starts on is the choice of the router role, which a second feature
/// that can start the app, or `--start`, changes while the app keeps the
/// modules it had. [apps] gives the apps of the matrix, which it builds
/// once, if there are [tests].
///
/// An app test of a module runs in every app with its module, whatever else
/// the app has, so it uses no function of a role that reaches every
/// provider of the role, such as `createCrashReporter()`, whose reporter
/// reports to all of them: what another provider does, only the tests of
/// its own module know. A test of the contract of such a role calls them,
/// since what the role does with every provider is its contract, and looks
/// only at what reaches the providers that it knows; the checks of the
/// repository tell it from the others by its `roles` and the role of each
/// use. Such functions are the public top-level functions of the files of
/// the interface of each role that an app can have several providers of,
/// in the app of each of its providers that the contract harness renders
/// first, and a use is a call or a tear-off through an import of their
/// file as `package:{{app_name}}/...`, with a prefix or without. Throws a
/// [StateError] if the harness renders no such app, or one without a file
/// of the interface of the role.
Future<List<Map<String, Object>>> appTestsReport(
  List<MatrixAppTest> tests, {
  required List<SmfModule> modules,
  required Map<ModuleId, String> packages,
  required Future<List<MatrixApp>> Function() apps,
  MatrixEnv? env,
  FileSystem fileSystem = const LocalFileSystem(),
}) async {
  final appTests = {
    for (final package in {...packages.values})
      package: await appTestsDirectoryOf(package),
  };
  final functions = await _roleFunctionsOf(modules);
  List<MatrixApp>? all;
  final report = <Map<String, Object>>[];
  for (final test in tests) {
    final matrix = all ??= await apps();
    final ids = _modulesKeeping(test, packages, appTests);
    report.add({
      'directory': test.directory,
      'modules': [for (final id in ids) id.value],
      'appliesWithout':
          ids.isEmpty ? const <String>[] : _appliesWithout(test, ids, matrix),
      'uses': _usesReportOf(test, matrix, packages),
      'roles': [for (final role in test.roles) role.id],
      'roleFunctionUses': _roleFunctionUses(
        test.directory,
        functions,
        fileSystem,
      ),
      'envKeys': _envKeysGivenBy(test, matrix, env, packages),
      if (test.startProbe
          case MatrixStartProbe(:final answer?, :final verdict)) ...{
        'answer': answer,
        'verdict': verdict.name,
      },
    });
  }
  return report;
}

/// The ids of the modules of [packages], the package of each module of the
/// matrix, whose package keeps [test] in its `app_tests`, by [appTests], the
/// directory `app_tests` of each package; see [appTestsReport].
Set<ModuleId> _modulesKeeping(
  MatrixAppTest test,
  Map<ModuleId, String> packages,
  Map<String, String> appTests,
) {
  final path = const LocalFileSystem().path;
  return {
    for (final MapEntry(key: id, value: package) in packages.entries)
      if (path.isWithin(appTests[package]!, test.directory)) id,
  };
}

/// The modules of [apps] whose ids [test] uses, each with its id, its
/// package of [packages] and the names of the apps; see [appTestsReport].
List<Map<String, Object>> _usesReportOf(
  MatrixAppTest test,
  List<MatrixApp> apps,
  Map<ModuleId, String> packages,
) =>
    [
      for (final MapEntry(key: id, value: names) in _usesOf(test, apps).entries)
        {'module': id.value, 'package': packages[id]!, 'apps': names},
    ];

/// The uses of [functions], the functions of roles by the path of their
/// file in the app, in the Dart files of the tests in [directory], each
/// with the path of the file from [directory] and the use, and the id of
/// the role; none if [directory] does not exist, which the checks of the
/// repository find otherwise.
List<Map<String, String>> _roleFunctionUses(
  String directory,
  Map<String, _RoleFunctions> functions,
  FileSystem fileSystem,
) {
  if (!fileSystem.directory(directory).existsSync()) return const [];
  final context = fileSystem.path;
  return [
    for (final (relative, file) in _filesOf(directory, fileSystem))
      if (context.split(relative).join('/') case final path
          when path.endsWith('.dart'))
        for (final (:use, :role) in _roleFunctionUsesIn(
          DartFileIndexer.index(path, file.readAsStringSync()),
          functions,
        ))
          {'use': '$path: $use', 'role': role.id},
  ];
}

/// The keys that [test] gives the apps of [apps] values of, each with the
/// owner of the key in the app, as [env] tells it: the module with its
/// package of [packages], or the id of the role, all `null` where nothing in
/// the app gives the key. Each has the names of the apps; see
/// [appTestsReport].
List<Map<String, Object?>> _envKeysGivenBy(
  MatrixAppTest test,
  List<MatrixApp> apps,
  MatrixEnv? env,
  Map<ModuleId, String> packages,
) {
  final given = <(String, MatrixEnvKeyOwner?), List<String>>{};
  for (final app in apps) {
    if (!test.appliesTo(app)) continue;
    final values = test.envValues?.call(app) ?? const <String, String?>{};
    if (values.isEmpty) continue;
    final owners = env?.keys(app) ?? const <String, MatrixEnvKeyOwner>{};
    for (final key in values.keys) {
      (given[(key, owners[key])] ??= []).add(app.name);
    }
  }
  return [
    for (final MapEntry(key: (key, owner), value: names) in given.entries)
      {
        'key': key,
        'module': owner?.module?.value,
        'package': packages[owner?.module],
        'role': owner?.role,
        'apps': names,
      },
  ];
}

/// A role and the names of its functions in one file of its interface.
typedef _RoleFunctions = ({Role role, Set<String> names});

/// The functions of the roles of [modules] that an app can have several
/// providers of, by the path in the app of the file of the role that
/// declares them, such as `lib/core/crash_reporting/crash_reporter.dart`:
/// the public top-level functions of the files of the interface of each
/// such role, in the app of each of its providers that the contract harness
/// renders first; see [appTestsReport].
Future<Map<String, _RoleFunctions>> _roleFunctionsOf(
  List<SmfModule> modules,
) async {
  final harness = ContractHarness(ModuleRegistry(modules));
  final functions = <String, _RoleFunctions>{};
  for (final module in modules) {
    final roles = [
      for (final role in module.descriptor.provides)
        if (role.cardinality.allowsMany) role,
    ];
    if (roles.isEmpty) continue;
    final id = module.descriptor.id;
    final app = await _firstAppOf(harness, id, roles);
    for (final role in roles) {
      for (final path in role.interface.files) {
        (functions[path] ??= (role: role, names: {}))
            .names
            .addAll(_publicFunctionsOf(app, id, role, path));
      }
    }
  }
  return functions;
}

/// The app of the module [id] that the contract [harness] renders first, in
/// which the module provides [roles].
Future<RenderedApp> _firstAppOf(
  ContractHarness harness,
  ModuleId id,
  List<Role> roles,
) async {
  final result = await harness.check(harness.casesOfModule(id).first);
  final app = result.app;
  if (app == null) {
    throw StateError(
      'The contract harness renders no app of $id, which provides the '
      '${roles.join(', the ')}: ${result.errors.join('; ')}',
    );
  }
  return app;
}

/// The names of the public top-level functions of [path], a file of the
/// interface of [role], in [app], the app of the module [id].
List<String> _publicFunctionsOf(
  RenderedApp app,
  ModuleId id,
  Role role,
  String path,
) {
  final file = app.files[path];
  if (file == null) {
    throw StateError(
      'The app of $id that the contract harness renders has no $path '
      'of the $role.',
    );
  }
  return [
    for (final declaration
        in DartFileIndexer.index(path, file.text).declarations)
      if (declaration.kind == DeclarationKind.function &&
          !declaration.name.startsWith('_'))
        declaration.name,
  ];
}

/// The uses in [file], a Dart file of app tests, of the [functions] of
/// roles by the path of their file in the app: calls and tear-offs through
/// an import of that file as `package:{{app_name}}/...`, with a prefix or
/// without, each as `<function>() of <path>`, with the role of the
/// function.
List<({String use, Role role})> _roleFunctionUsesIn(
  DartFileIndex file,
  Map<String, _RoleFunctions> functions,
) =>
    [
      for (final MapEntry(key: path, value: (:role, :names))
          in functions.entries)
        for (final name in _usedThrough(
          _importsOf(
            file,
            'package:{{app_name}}/${path.substring('lib/'.length)}',
          ),
          file,
          names,
        ))
          (use: '$name() of $path', role: role),
    ];

/// How a Dart file imports a library: without a prefix, and with which
/// prefixes; neither if it does not import the library.
typedef _Imports = ({bool unprefixed, Set<String> prefixes});

/// How [file] imports the library [uri].
_Imports _importsOf(DartFileIndex file, String uri) {
  final imports = [
    for (final import in file.imports)
      if (import.uri == uri) import,
  ];
  return (
    unprefixed: imports.any((import) => import.prefix == null),
    prefixes: {
      for (final import in imports)
        if (import.prefix case final prefix?) prefix,
    },
  );
}

/// The [names] of a library that [file] calls or tears off through its
/// [imports] of the library.
Set<String> _usedThrough(
  _Imports imports,
  DartFileIndex file,
  Set<String> names,
) {
  final (:unprefixed, :prefixes) = imports;
  bool through(String? target) =>
      target == null ? unprefixed : prefixes.contains(target);
  return {
    for (final call in file.invocations)
      if (names.contains(call.name) && through(call.target)) call.name,
    if (unprefixed)
      ...file.references
          .map((reference) => reference.name)
          .where(names.contains),
    for (final access in file.memberAccesses)
      if (names.contains(access.name) && prefixes.contains(access.target))
        access.name,
  };
}

/// The directory `app_tests` of the package [package], next to its `lib/`
/// in the configuration of the packages of this program: the directory of
/// the files of the [MatrixAppTest]s that the package keeps, each in a
/// directory of its own.
Future<String> appTestsDirectoryOf(String package) async {
  final path = const LocalFileSystem().path;
  return path.join(
    path.dirname(
      path.fromUri(
        await Isolate.resolvePackageUri(Uri.parse('package:$package/')),
      ),
    ),
    'app_tests',
  );
}

/// The names of [apps] that [test] applies to once the modules [ids] are
/// taken out of their modules and their [MatrixApp.everyModuleWith], with
/// the same name, role options, modes and hook.
List<String> _appliesWithout(
  MatrixAppTest test,
  Set<ModuleId> ids,
  List<MatrixApp> apps,
) =>
    [
      for (final app in apps)
        if (test.appliesTo(
          app._with(
            modules: [
              for (final id in app.modules)
                if (!ids.contains(id)) id,
            ],
            everyModuleWith:
                app.everyModuleWith?.where((id) => !ids.contains(id)).toList(),
          ),
        ))
          app.name,
    ];

/// The modules of [apps] whose ids [test] uses, each with the names of the
/// apps where another id in its place changes whether [test] applies, the
/// values of its files, the files it generates or the values it gives the
/// app; in the order of the apps and of their modules.
Map<ModuleId, List<String>> _usesOf(
  MatrixAppTest test,
  List<MatrixApp> apps,
) {
  final uses = <ModuleId, List<String>>{};
  for (final app in apps) {
    for (final id in app.modules) {
      if (_usesId(test, app, id)) (uses[id] ??= []).add(app.name);
    }
  }
  return uses;
}

/// Whether [test] uses the id of the module [id] of [app]: whether it
/// applies to [app] with another id in place of [id] other than to [app],
/// or fills the values of its files, generates files or gives the app
/// values there otherwise, or throws there, as a test that looks the module
/// up by its id does.
bool _usesId(MatrixAppTest test, MatrixApp app, ModuleId id) {
  final selection = _selectionOf(test, app);
  try {
    return _selectionOf(test, _renamed(app, id)) != selection;
  } on Object {
    return true;
  }
}

/// Whether a test applies to an app and, if it does, the values of its
/// files, the files that it generates and the values that it gives the app
/// there, each as text.
typedef _Selection = ({
  bool applies,
  String values,
  String files,
  String envValues,
});

/// Whether [test] applies to [app] and, if it does, the values of its
/// files, the files it generates and the values it gives the app there.
_Selection _selectionOf(MatrixAppTest test, MatrixApp app) =>
    test.appliesTo(app)
        ? (
            applies: true,
            values: jsonEncode(
              test.values?.call(app) ?? const <String, String>{},
            ),
            files: jsonEncode(
              test.generatedFiles?.call(app, _packageOfUses) ??
                  const <String, String>{},
            ),
            envValues: jsonEncode(
              test.envValues?.call(app) ?? const <String, String?>{},
            ),
          )
        : (applies: false, values: '', files: '', envValues: '');

/// What of an app of the matrix says how the matrix generates it, rather
/// than what the app is, which a [MatrixAppTest] does not read (see
/// [MatrixAppTests.modeProblems]).
enum _CaseRead {
  /// [MatrixApp.name].
  appName('the name of the app (MatrixApp.name)', 'under another name'),

  /// [MatrixApp.roleOptions].
  roleOptions(
    'the role options of the app (MatrixApp.roleOptions)',
    'without them',
  ),

  /// [MatrixApp.modes].
  modes('the modes of the app (MatrixApp.modes)', 'without them'),

  /// One of them where the app lacks another, as a test that takes a value
  /// from the modes of an app without that role option does.
  together(
    'the name, the role options or the modes of the app, one where it '
        'lacks another',
    'under another name and without its role options and modes',
  );

  const _CaseRead(this.what, this.otherwise);

  /// What a test reads, for a message.
  final String what;

  /// How an app differs without it, for a message.
  final String otherwise;

  /// Each of the three alone.
  static const List<_CaseRead> each = [appName, roleOptions, modes];

  /// The name of an app under another name.
  static const _otherName = 'another app';

  /// [app] without this of it: under another name, without its role
  /// options or without its modes, and the same app otherwise, with the
  /// same modules and the same data and choices of its roles.
  MatrixApp without(MatrixApp app) => switch (this) {
        appName => app._with(name: _otherName),
        roleOptions => app._with(roleOptions: const {}),
        modes => app._with(modes: const {}),
        together => app._with(
            name: _otherName,
            roleOptions: const {},
            modes: const {},
          ),
      };
}

/// What a [MatrixAppTest] does otherwise in an app without something that
/// it read of the app (see [_CaseRead]).
enum _CaseEffect {
  /// It applies to one of the two apps only.
  applies('apply otherwise'),

  /// It fills the placeholders of its files otherwise.
  fills('get other values for their files'),

  /// It generates other files.
  generates('generate other files'),

  /// It gives the app other values (see [MatrixAppTest.envValues]).
  gives('give the app other values'),

  /// It throws, as a test that looks the app up by its name does.
  fails('fail');

  const _CaseEffect(this.what);

  /// What the tests would do, for a message.
  final String what;
}

/// The name of the package that [_selectionOf] gives the apps whose files
/// a test generates: the same for every app, so that only what the app is
/// changes the files.
const _packageOfUses = 'matrix_app';

/// [app] with another id in place of the module [id], in its modules, its
/// [MatrixApp.everyModuleWith] and its name, as if another module took the
/// place of the module: with the same roles, role options, modes and hook.
MatrixApp _renamed(MatrixApp app, ModuleId id) {
  ModuleId rename(ModuleId module) => module == id ? _otherModule : module;
  return app._with(
    name: app.name.replaceAll(
      RegExp('\\b${RegExp.escape(id.value)}\\b'),
      _otherModule.value,
    ),
    modules: [for (final module in app.modules) rename(module)],
    everyModuleWith: app.everyModuleWith?.map(rename).toList(),
  );
}

/// The id that [_renamed] puts in place of the id of a module.
const _otherModule = ModuleId('other_module');

/// Tests that the matrix adds to the apps it generates and runs with
/// `flutter test`: the files of a [directory] for the apps that
/// [appliesTo] accepts.
///
/// They check what only a running app shows, such as that the start-up of
/// the app works with the platform side of its plugins mocked, and a
/// package keeps them, such as the package of the module they test. They
/// are not part of the apps that `smf create` generates.
final class MatrixAppTest {
  /// Creates the tests of the files in [directory] for the apps that
  /// [appliesTo] accepts.
  const MatrixAppTest(
    this.directory, {
    required this.appliesTo,
    this.devDependencies = const [],
    this.values,
    this.generatedFiles,
    this.envValues,
    this.roles = const {},
    this.mocks,
    this.startProbe,
    this.readsStartProbes = false,
  });

  /// The directory of the files that go into an app, each at its path
  /// relative to the directory, such as `test/firebase_core_test.dart`,
  /// over the file of the app at that path, if the app has one.
  ///
  /// In the text of each file, `{{app_name}}` becomes the name of the
  /// package of the app, and `{{<key>}}` the value of each key of the
  /// [values] of the app. Hidden files stay out. The files of the tests of
  /// an app may use those of other tests that the app always has too, such
  /// as the tests of a module that another depends on, and those that the
  /// tests generate for the app ([generatedFiles]).
  final String directory;

  /// Whether the tests run in an app of the matrix.
  final bool Function(MatrixApp app) appliesTo;

  /// The packages that the tests use besides those of the app, which the
  /// matrix adds to the app as dev dependencies, such as the mocks of the
  /// platform side of a plugin.
  ///
  /// Each is a package as `flutter pub add` takes it after `dev:`: a
  /// hosted package by its name, or a package with its descriptor after
  /// `@`, such as `integration_test@{sdk: flutter}` for a package of the
  /// Flutter SDK.
  final List<String> devDependencies;

  /// The values of the placeholders of the files in an app of the matrix,
  /// besides `app_name`.
  final Map<String, String> Function(MatrixApp app)? values;

  /// The files that the matrix generates for the tests in an app of the
  /// matrix, next to the files of [directory], or `null` if they need none:
  /// the text of each by its path in the app, such as
  /// `integration_test/di_role/registered_services.dart`, for the app and
  /// the name of its package, which the imports of the files of the app
  /// take, as `package:<name>/...`. The matrix writes them as they are, with
  /// no placeholder filled.
  ///
  /// A test of a role needs to know what the modules of an app give the
  /// role, such as the services that they register in the DI container,
  /// and the files of [directory], the same in every app, cannot say it.
  /// The function writes it from the data of the roles of the app
  /// ([MatrixApp.hook]), such as the registrations of
  /// `diRole.graphOf(diRole.hookInput(app.hook!))`, and the files of
  /// [directory] import what it writes. So it takes what it needs of the
  /// modules of the app from their roles, as [values] do.
  final Map<String, String> Function(MatrixApp app, String packageName)?
      generatedFiles;

  /// The values that the tests need in the file of the values of an app of
  /// the matrix ([MatrixEnv.file]), such as `.env`, by their keys, or `null`
  /// if they need none.
  ///
  /// The code of a module may read values that the developer of the app
  /// fills in after generating it, such as the public key of a service,
  /// which are empty in an app as `smf create` generates it. The tests of
  /// the module give values for the keys of the modules that their package
  /// keeps, such as a key that the mocks of the service take, so that the
  /// code of the module runs in the tests as with the values of a
  /// developer. A test of a role gives values for the keys of the template
  /// of that role ([roles]) in the same way. A value takes the place of the
  /// value in the line of its key, and `null` removes the line, as for a key
  /// that the developer left out of the file, which only the tests of the
  /// values themselves need.
  ///
  /// The matrix writes them in its runs, [runMatrix] and [runFailingApps],
  /// before `flutter test`, which it runs with the arguments of
  /// [MatrixEnv.toolArguments] that give the app the values. It writes no
  /// value into an app that [addAppTestsTo] adds tests to, such as one that
  /// CI starts on a device, which takes values of CI from a file instead,
  /// if any. A run fails when two tests of an app give a key
  /// different values, when the app has no file of values or the file has
  /// no line of a key, and when a value has a line break or a double quote,
  /// which the file cannot hold. A value without white space, `#` or a
  /// quote goes into the file as it is, and any other in double quotes,
  /// which every provider of the values reads alike.
  final Map<String, String?> Function(MatrixApp app)? envValues;

  /// The roles whose contract the tests check, whichever module provides
  /// each, such as the router role, whose provider calls the listeners of
  /// the screen once for each screen the user sees.
  ///
  /// Such tests apply to the apps of every provider of each of the roles,
  /// which [appliesTo] selects by the role, through the roles of the app
  /// ([MatrixApp.hook]), rather than by the ids of the modules that provide
  /// it; [runMatrix] fails when they apply to no app of one of them, or
  /// when they select their apps, take their [values], generate their
  /// [generatedFiles] or give their [envValues] by the id of one of them
  /// (see [MatrixAppTests]).
  /// Tests of what only one provider does name no role.
  final Set<Role> roles;

  /// The mocks of the platform side of what the module of the tests runs in
  /// an app, such as its part of the start-up of the app and its services,
  /// or `null` if it needs none.
  ///
  /// An app runs the start-up and the services of all of its modules, and
  /// a test of any of them may run them, as a test that starts the app with
  /// `main()` does, while only the tests of each module know its platform
  /// side. So the matrix sets up the mocks of all the tests that apply to
  /// an app before the tests of each test file of the app, whichever module
  /// the file tests (see [addAppTests]), and the tests that apply to every
  /// app with a module declare the mocks of the module. A test file may set
  /// up mocks of its own after them, in its `setUpAll`, its `setUp` or its
  /// tests rather than while its `main()` declares them, such as mocks that
  /// record what reaches the platform side of its module.
  ///
  /// The mocks also put the app into the state that the tests of the other
  /// modules expect when they start it. So a module with a guard of the
  /// routes, which keeps the user from the screens of the app until a
  /// condition holds, opens the guard there: the tests of the other modules
  /// expect those screens, and the test of the walk of the routes fails on
  /// each guard that does not allow, by its name. A test of the module that
  /// needs the guard closed closes it again itself.
  final MatrixMocks? mocks;

  /// The probe of the tests for a check that runs on a device, such as the
  /// start check, or `null` if they have none: a function that goes through
  /// what the tests check in the running app, without a test framework, and
  /// returns what is wrong, such as the walk of the routes of the app.
  ///
  /// The matrix lists the probes of the tests that it adds to an app with a
  /// test that runs them ([readsStartProbes]); see [addAppTests].
  ///
  /// A probe depends on no other probe. It holds whichever probes ran
  /// before it, on whatever screen they left the app, and whichever guards
  /// of the routes allow on the device, where no mocks open one: the walk of
  /// the routes expects the target of a guard in place of each location
  /// that the guard keeps the user from.
  final MatrixStartProbe? startProbe;

  /// Whether the tests run the probes of the tests of the app
  /// ([startProbe]), as the start check does once the first screen of the
  /// app settled: with such tests, the matrix writes the list of the probes
  /// of the tests that it adds to the app, [startProbesFile], which they
  /// import.
  final bool readsStartProbes;
}

/// A function among the files of a [MatrixAppTest], in their directory
/// `integration_test/`, that a check on a device runs once the first screen
/// of the app settled (see [MatrixAppTest.startProbe]).
final class MatrixStartProbe {
  /// Creates the probe that the function [function] of the file at [path]
  /// is, which asks the script of CI for the [answer] if it has one, with
  /// the [verdict] on it.
  const MatrixStartProbe(
    this.path,
    this.function, {
    this.answer,
    this.verdict = MatrixAnswerVerdict.app,
  }) : assert(
          answer != null || verdict == MatrixAnswerVerdict.app,
          'Only a probe that asks for an answer takes the exit code of the '
          'answer for the verdict on it.',
        );

  /// The path of the Dart file with the function among the files of the
  /// tests or those that they generate, in their directory
  /// `integration_test/`, such as `integration_test/router_walk/walk.dart`.
  final String path;

  /// The name of the top-level function of the file, of the type
  /// `Future<List<String>> Function(Future<void> Function() settle)`, such
  /// as `probeRoutes`. The check calls it with a function that waits until
  /// the screen settles, and adds the problems that it returns to its own.
  final String function;

  /// The name of what the probe asks of the script of CI that starts the
  /// app on a device, once the app runs, or `null` if it asks nothing: an
  /// answer of the script, such as a push message, which only a server
  /// with a key can send. It has small letters, digits and underscores, and
  /// names the files of the exchange, `smf_start_request_<answer>` and
  /// `smf_start_report_<answer>` in the temporary directory of the app, and
  /// the answer that the script is given, `<answer>=<command>`.
  ///
  /// The matrix lists the answers of the probes that it adds to an app,
  /// [startAnswersFile], and the script runs only the answers that the app
  /// lists. So a job that gives every answer of CI starts each app of a
  /// covering of the providers of a role, whether the provider of the probe
  /// is in the app or not.
  final String? answer;

  /// What gives the verdict on the [answer]: the app, as by default, or the
  /// exit code of the answer. A probe without an answer keeps the default.
  final MatrixAnswerVerdict verdict;
}

/// What gives the verdict on an answer of the script of CI that starts an
/// app on a device ([MatrixStartProbe.answer]).
enum MatrixAnswerVerdict {
  /// The app, for an answer that sends the app something, such as a push
  /// message: the probe writes its verdict once that came,
  /// `smf_start_report_<answer>` in the temporary directory of the app. The
  /// script runs the answer up to three times while no verdict comes, since
  /// what the answer sent may not have reached the app.
  app,

  /// The exit code of the answer, for an answer that asks a server whether
  /// what the app sent has come, such as an event of a crash reporter,
  /// which the server sees and the app does not: 0 passes, and any other
  /// code fails. The script runs the answer once, since the app cannot send
  /// again and the answer waits for the server itself. A verdict that the
  /// app gives without a request, as when it has nothing to send, still
  /// counts, and then the answer does not run.
  exitCode,
}

/// The path in an app of the list of the probes of its tests, which
/// [addAppTests] writes for the tests that run them
/// ([MatrixAppTest.readsStartProbes]): `startProbes`, the name of the tests
/// of each probe and the probe, in the order of the tests.
const startProbesFile = 'integration_test/start_probes.dart';

/// The path in an app of the answers of CI that the probes of its tests ask
/// for ([MatrixStartProbe.answer]), one on each line in the order of the
/// tests, which [addAppTests] writes next to [startProbesFile]: the script
/// of CI that starts the app on a device runs only those of its answers.
/// The line of an answer is its name, with ` exit-code` after it when the
/// exit code of the answer is the verdict on it
/// ([MatrixAnswerVerdict.exitCode]).
const startAnswersFile = 'integration_test/start_answers';

/// The path in an app of the arguments of the `flutter` tool that build the
/// app with its values, one on each line, which [addAppTests] writes next
/// to [startProbesFile] (see [MatrixEnv.toolArguments]): the script of CI
/// that starts the app on a device builds it with them.
const startBuildArgumentsFile = 'integration_test/start_build_arguments';

/// The path in an app of the arguments of the `flutter` tool that a build of
/// the app as a release takes too, one on each line, which [addAppTests]
/// writes next to [startProbesFile]: the script of CI that starts the app on
/// a device builds a release app with them, and a debug app without them, so
/// that it names no flavor of the app.
const startReleaseArgumentsFile = 'integration_test/start_release_arguments';

/// A function among the files of a [MatrixAppTest] that sets up the mocks of
/// the platform side of what the module of the tests runs in an app (see
/// [MatrixAppTest.mocks]).
final class MatrixMocks {
  /// Creates the mocks that the function [function] of the file at [path]
  /// sets up.
  const MatrixMocks(this.path, this.function);

  /// The path of the Dart file with the function among the files of the
  /// tests, in their directory `test/`, such as
  /// `test/firebase_core_mocks.dart`.
  final String path;

  /// The name of the top-level function of the file that sets up the
  /// mocks, such as `mockFirebaseCore`. The matrix calls it without
  /// arguments once the binding of the tests is initialized, and leaves
  /// out what it returns, so it sets up the mocks before it returns.
  final String function;
}

/// How the apps of a matrix get the values that their code reads, which
/// the developer of an app fills in after generating it, such as the public
/// key of a service: the [file] of an app with them, and the [toolArguments]
/// with which the commands of the `flutter` tool that build, run or test an
/// app give it those values.
///
/// The tool of a matrix gives it, from the role whose providers give an app
/// its values, as it gives the plan of CI the role whose providers own the
/// native projects: this library knows neither the role nor its providers.
/// The matrix writes the values of the tests of an app into [file] (see
/// [MatrixAppTest.envValues]), and runs `flutter test` with the
/// [toolArguments] of the app.
final class MatrixEnv {
  /// Creates how the apps get their values: from [file], with the
  /// [toolArguments] of each app, whose [keys] its modules give.
  const MatrixEnv({
    required this.file,
    required this.toolArguments,
    required this.keys,
  });

  /// The path in an app of the file with the values, such as `.env`.
  final String file;

  /// The arguments that each command of the `flutter` tool that builds,
  /// runs or tests an app of the matrix needs so that the values reach the
  /// app, in their order, which come after the name of the command, as in
  /// `flutter test <arguments>`; none for an app that needs none, such as
  /// an app whose modules read no values.
  final List<String> Function(MatrixApp app) toolArguments;

  /// The keys of the values of an app of the matrix, each with who gives
  /// the app the key; none for an app that reads no values.
  ///
  /// The report of the tests of a matrix tool ([appTestsReport]) names, for
  /// each key that a test gives an app a value of, its owner, so that the
  /// checks of the repository find a test that gives values for the keys of
  /// a module that it does not know, or of a role whose contract it does not
  /// check.
  final Map<String, MatrixEnvKeyOwner> Function(MatrixApp app) keys;
}

/// Who gives an app a key of its values ([MatrixEnv.keys]): the module with
/// the id `module`, or else the template of the role with the id `role`, since
/// this library knows no role.
typedef MatrixEnvKeyOwner = ({ModuleId? module, String? role});

/// The tests that a matrix adds to its apps, and the roles whose contract
/// they must check with every provider.
final class MatrixAppTests {
  /// Creates the [tests] of the apps, which must check the contract of
  /// each of [testedRoles].
  const MatrixAppTests(this.tests, {this.testedRoles = const {}});

  /// The tests of the apps.
  final List<MatrixAppTest> tests;

  /// The roles whose contract some of the [tests] must check with every
  /// provider of each, such as the router role (see [MatrixAppTest.roles]).
  final Set<Role> testedRoles;

  /// The problems of the tests of roles in the matrix of [modules], whose
  /// apps are [apps]: for each role of the [tests] and of [testedRoles],
  /// and each module that provides it and is in [apps], a test of the role
  /// that applies to none of the apps of the module, or that selects its
  /// apps, takes its values, generates its files or gives the app values by
  /// the id of the module, and no test of a role of [testedRoles] at all.
  ///
  /// A provider of the role that the tests leave out, such as one that a
  /// module adds later, is a problem, since its apps would be generated and
  /// analyzed, but nothing would check at runtime that it keeps the
  /// contract of the role. So is a test that tells the providers apart by
  /// their ids, which a new provider would not have: with another id in
  /// place of that of a provider in one of its apps, it must apply to the
  /// app, fill its values, generate its files and give the app its values
  /// as before.
  List<String> roleProblems(List<SmfModule> modules, List<MatrixApp> apps) {
    final roles = {...testedRoles, for (final test in tests) ...test.roles};
    return [
      for (final role in roles) ..._problemsOfRole(role, modules, apps),
    ];
  }

  /// The problems of the tests of [role] with the modules of [modules] that
  /// provide it, in the matrix whose apps are [apps].
  List<String> _problemsOfRole(
    Role role,
    List<SmfModule> modules,
    List<MatrixApp> apps,
  ) {
    final ofRole = [
      for (final test in tests)
        if (test.roles.contains(role)) test,
    ];
    return [
      for (final module in modules)
        if (module.descriptor.provides.contains(role))
          ..._problemsOfProvider(role, module.descriptor.id, ofRole, apps),
    ];
  }

  /// The problems of [ofRole], the tests of [role], with the module [id],
  /// which provides it, in the matrix whose apps are [apps]: none if the
  /// matrix has no app of the module, whose cases failed.
  static List<String> _problemsOfProvider(
    Role role,
    ModuleId id,
    List<MatrixAppTest> ofRole,
    List<MatrixApp> apps,
  ) {
    final withModule = [
      for (final app in apps)
        if (app.modules.contains(id)) app,
    ];
    if (withModule.isEmpty) return const [];
    if (ofRole.isEmpty) return [_untested(role, id)];
    final problems = <String>[];
    for (final test in ofRole) {
      final using = [
        for (final app in withModule)
          if (_usesId(test, app, id)) app.name,
      ];
      if (!withModule.any(test.appliesTo)) {
        problems.add(_leftOut(test, role, id));
      } else if (using.isNotEmpty) {
        problems.add(_byId(test, role, id, using));
      }
    }
    return problems;
  }

  /// The problem that no test checks [role], which the module [id]
  /// provides.
  static String _untested(Role role, ModuleId id) =>
      'No test of the $role applies to an app with $id, which provides it: '
      'nothing checks at runtime that $id keeps the contract of the role.';

  /// The problem that [test], a test of [role], leaves out the module
  /// [id], which provides it.
  static String _leftOut(MatrixAppTest test, Role role, ModuleId id) =>
      'The tests of ${test.directory} check the $role, but apply to no app '
      'with $id, which provides it: a test of a role applies to the apps of '
      'every provider of the role, which it selects by the role.';

  /// The problem that [test], a test of [role], selects its apps, takes its
  /// values, generates its files or gives the app values by the id of the
  /// module [id], which provides it, in the apps [using].
  static String _byId(
    MatrixAppTest test,
    Role role,
    ModuleId id,
    List<String> using,
  ) =>
      'The tests of ${test.directory} check the $role, but select their apps, '
      'take the values of their files, generate files or give the app values '
      'by the id of $id, which provides it: with another module in its '
      'place, they would apply otherwise, or get or give other values or '
      'files, in these apps of the matrix: '
      '${using.join(', ')}. A test of a role takes what it needs of the '
      'providers of the role from the roles of the app (MatrixApp.hook), such '
      'as whether the app has the role (presentRoles), so that a new provider '
      'of the role gets the test as it is.';

  /// The problems of the [tests] that read what says how the matrix
  /// generates an app of [apps], the apps of a matrix, rather than what the
  /// app is: its name, its [MatrixApp.roleOptions] or its
  /// [MatrixApp.modes]. Each problem tells which of them a test read, what
  /// the test would do otherwise without it, and in which apps: apply to
  /// one of the two apps only, fill other values, generate other files,
  /// give the app other values or fail. The other app has another name, no
  /// role options or no modes, and the same modules and the same data and
  /// choices of its roles ([MatrixApp.hook]).
  ///
  /// The name and the options of an app are how the matrix generates it,
  /// such as `--clock-hours=12` for the app of another value of a mode
  /// option (see [RoleOption.mode]). What the app is, its roles chose: a
  /// role chooses the first value of a mode option for an app that gets no
  /// value of it, and an option may be given to an app whose roles do not
  /// read it. So a test takes the mode of an app from the choice of the
  /// role, with a function of the role that reads it from the input of its
  /// hooks ([Role.hookInput]), as it takes the route that the app starts on
  /// with `routerRole.startIn(routerRole.hookInput(app.hook!))`.
  ///
  /// The rule is about where a test reads the mode, not about the apps
  /// that it runs in: a test may apply only to the apps in which a role
  /// chose one value, which it reads from the hook.
  List<String> modeProblems(List<MatrixApp> apps) {
    final problems = <String>[];
    for (final test in tests) {
      // The apps in which the test read each thing, with each effect, in
      // the order found.
      final seen = <(_CaseRead, _CaseEffect), List<String>>{};
      for (final app in apps) {
        for (final read in _readsOf(test, app)) {
          (seen[read] ??= []).add(app.name);
        }
      }
      for (final MapEntry(key: (read, effect), value: names) in seen.entries) {
        problems.add(_byCase(test, read, effect, names));
      }
    }
    return problems;
  }

  /// The problem that [test] reads [read] of the apps [reading], without
  /// which it would do [effect] there.
  static String _byCase(
    MatrixAppTest test,
    _CaseRead read,
    _CaseEffect effect,
    List<String> reading,
  ) =>
      'The tests of ${test.directory} read ${read.what}: ${read.otherwise}, '
      'they would ${effect.what} in these apps of the matrix: '
      '${reading.join(', ')}. The name, the role options and the modes of an '
      'app say how the matrix generates it. A test takes what a role chose '
      'for the app, such as the value of a mode option, from the roles of '
      'the app (MatrixApp.hook), with a function of the role, since the role '
      'may choose it without the option.';

  /// What [test] reads of [app] that says how the matrix generates it,
  /// each with what the test does otherwise without it: the name, the role
  /// options and the modes, each alone, or, when none of them alone
  /// changes anything, the three together, as for a test that takes a
  /// value from one of them only where the app lacks another.
  static List<(_CaseRead, _CaseEffect)> _readsOf(
    MatrixAppTest test,
    MatrixApp app,
  ) {
    final selection = _selectionOf(test, app);
    List<(_CaseRead, _CaseEffect)> seen(List<_CaseRead> reads) => [
          for (final read in reads)
            if (_effectOf(test, selection, read.without(app))
                case final effect?)
              (read, effect),
        ];
    final each = seen(_CaseRead.each);
    return each.isNotEmpty ? each : seen(const [_CaseRead.together]);
  }

  /// What [test] does in [other] otherwise than [selection], what it does
  /// in the app that [other] is but for something that it may have read,
  /// or `null` if it does the same.
  static _CaseEffect? _effectOf(
    MatrixAppTest test,
    _Selection selection,
    MatrixApp other,
  ) {
    final _Selection otherwise;
    try {
      otherwise = _selectionOf(test, other);
    } on Object {
      return _CaseEffect.fails;
    }
    if (otherwise.applies != selection.applies) return _CaseEffect.applies;
    if (otherwise.values != selection.values) return _CaseEffect.fills;
    if (otherwise.files != selection.files) return _CaseEffect.generates;
    if (otherwise.envValues != selection.envValues) return _CaseEffect.gives;
    return null;
  }
}

/// Copies the files of [tests] into the `generated` app of [target], with the
/// placeholders of the files filled, writes the files that the tests generate
/// for the app next to them, and returns the paths of the files in the app;
/// see [MatrixAppTest.directory] and [MatrixAppTest.generatedFiles].
///
/// Without the `app` of [target], for an app that `smf create` generated
/// outside the matrix, only `{{app_name}}` is filled: the
/// [MatrixAppTest.values] come from an app of the matrix, and so do the files
/// that the tests generate.
///
/// If some of the [tests] declare [MatrixAppTest.mocks], it also writes the
/// configuration of the tests of the app, `test/flutter_test_config.dart`,
/// with which `flutter test` runs each test file in `test/`: in a
/// `setUpAll` that runs before those of the file, it initializes the
/// binding of the tests and calls the function of the mocks of each of
/// those tests, in the order of the [tests]. So the mocks of every module
/// of an app are set up for the tests of each module, which the tests of
/// the matrix and the tests added to an app outside it get alike.
///
/// If some of the [tests] run the probes of the tests of the app
/// ([MatrixAppTest.readsStartProbes]), such as the start check, it also
/// writes the list of the probes of the [tests], [startProbesFile], in the
/// order of the [tests], each named after the directory of its tests. So
/// the start check that the matrix analyzes in its apps and the one that CI
/// starts on a device run the probes of the tests that go into the app.
/// Next to it, it writes what the script of CI that starts the app on a
/// device needs: the answers that those probes ask for, each with what gives
/// the verdict on it, [startAnswersFile];
/// the [buildArguments], the arguments of the `flutter` tool that build the
/// app with its values (see [MatrixEnv.toolArguments]),
/// [startBuildArgumentsFile]; and the [releaseBuildArguments], those that a
/// build of the app as a release takes too, [startReleaseArgumentsFile]; each
/// with one on a line.
///
/// Throws a [MatrixAppTestException], before it copies anything, if a test
/// generates files without the `app` of [target], if a file keeps a placeholder
/// that no value fills, if two of the [tests] have a file at the same path, the
/// files they generate included, if a test generates a file at a path that
/// is no relative path in the app, if the mocks of a test are in no file
/// of it in `test/`, if its probe is in no file of it in
/// `integration_test/`, if the answer of a probe is no name of small
/// letters, digits and underscores or the answer of another probe too, if
/// a build argument is empty or has a line break, or if a test has a file
/// at the path of the configuration of the mocks, of the list of the
/// probes, of the answers or of either list of build arguments, which the
/// matrix writes, or at [envFile], the path of the file of the values of the
/// app
/// (see [MatrixEnv.file]), whose values the tests give through
/// [MatrixAppTest.envValues].
List<String> addAppTests(
  TestedApp target,
  List<MatrixAppTest> tests, {
  String? envFile,
  List<String> buildArguments = const [],
  List<String> releaseBuildArguments = const [],
  FileSystem fileSystem = const LocalFileSystem(),
}) {
  final (:generated, :app) = target;
  final context = fileSystem.path;
  final (:texts, :owners) = _filesOfTests(
    tests,
    packageName: generated.name,
    app: app,
    fileSystem: fileSystem,
  );
  String matrixFile(String path, String written) =>
      _matrixFileOf(path, written, owners, fileSystem);
  if (envFile != null) {
    matrixFile(
      envFile,
      'whose values the matrix writes from those that the tests give '
      '(MatrixAppTest.envValues).',
    );
  }
  final mocks = _mocksOf(tests, owners, fileSystem);
  if (mocks.isNotEmpty) {
    final config = matrixFile(
      _testConfig,
      'which the matrix writes for the mocks of the tests.',
    );
    texts[config] = _testConfigOf(mocks);
  }
  final probes = _probesOf(tests, owners, fileSystem);
  if (tests.any((test) => test.readsStartProbes)) {
    _checkBuildArguments(startBuildArgumentsFile, buildArguments);
    _checkBuildArguments(startReleaseArgumentsFile, releaseBuildArguments);
    for (final (path, text, what) in _startFilesOf(
      probes,
      buildArguments,
      releaseBuildArguments,
    )) {
      texts[matrixFile(path, 'which the matrix writes for $what.')] = text;
    }
  }
  for (final MapEntry(key: path, value: text) in texts.entries) {
    fileSystem.file(context.join(generated.path, path))
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
  }
  return [...texts.keys];
}

/// The path in [fileSystem] of [path], the path in the app of a file that
/// the matrix writes itself, as [written] says.
///
/// Throws a [MatrixAppTestException] if a test has a file at that path, as
/// the [owners] of the files tell, with [written] at the end of the message.
String _matrixFileOf(
  String path,
  String written,
  Map<String, String> owners,
  FileSystem fileSystem,
) {
  final file = fileSystem.path.joinAll(path.split('/'));
  if (owners[file] case final other?) {
    throw MatrixAppTestException('The tests of $other have $path, $written');
  }
  return file;
}

/// Throws a [MatrixAppTestException] if one of [buildArguments] is empty or
/// has a line break, which their [file] cannot hold.
void _checkBuildArguments(String file, List<String> buildArguments) {
  for (final argument in buildArguments) {
    if (_notALine(argument)) {
      throw MatrixAppTestException(
        'A build argument of the app is empty or has a line break, which '
        '$file cannot hold.',
      );
    }
  }
}

/// The files that the matrix writes for the script of CI that starts an app
/// on a device, with [probes], [buildArguments] and [releaseBuildArguments]:
/// the path of each, its text and for what the matrix writes it; see
/// [addAppTests].
List<(String, String, String)> _startFilesOf(
  List<(String, MatrixStartProbe)> probes,
  List<String> buildArguments,
  List<String> releaseBuildArguments,
) =>
    [
      (startProbesFile, _startProbesOf(probes), 'the probes of the tests'),
      (
        startAnswersFile,
        _linesOf([
          for (final (_, probe) in probes)
            if (probe.answer case final answer?)
              switch (probe.verdict) {
                MatrixAnswerVerdict.app => answer,
                MatrixAnswerVerdict.exitCode => '$answer exit-code',
              },
        ]),
        'the answers that their probes ask for',
      ),
      (
        startBuildArgumentsFile,
        _linesOf(buildArguments),
        'the arguments that build the app',
      ),
      (
        startReleaseArgumentsFile,
        _linesOf(releaseBuildArguments),
        'the arguments that build the app as a release',
      ),
    ];

/// The files that [tests] put into the app [app] with the package
/// [packageName], see [addAppTests]: the `texts` of the files of their
/// directories, with their values filled, and of the files that they
/// generate, by the path of each in the app, and the `owners` of the files,
/// the directory of the test of each.
({Map<String, String> texts, Map<String, String> owners}) _filesOfTests(
  List<MatrixAppTest> tests, {
  required String packageName,
  required MatrixApp? app,
  required FileSystem fileSystem,
}) {
  final texts = <String, String>{};
  final owners = <String, String>{};
  for (final test in tests) {
    final files = _generatedFilesOf(test, app, packageName);
    final values = {
      'app_name': packageName,
      if (app != null) ...?test.values?.call(app),
    };
    for (final (path, file) in _filesOf(test.directory, fileSystem)) {
      if (owners[path] case final other?) {
        throw MatrixAppTestException(
          'The tests of $other and ${test.directory} both have $path.',
        );
      }
      owners[path] = test.directory;
      texts[path] = _filled(file.readAsStringSync(), values, test, path);
    }
    for (final MapEntry(key: generated, value: text) in files.entries) {
      final path = _generatedPath(generated, test, fileSystem);
      if (owners[path] case final other?) {
        throw MatrixAppTestException(
          'The tests of ${test.directory} generate $generated, which the '
          'tests of $other have too.',
        );
      }
      owners[path] = test.directory;
      texts[path] = text;
    }
  }
  return (texts: texts, owners: owners);
}

/// The files that [test] generates for [app] with the package
/// [packageName], by the path of each in the app; a test that generates
/// files needs the app.
Map<String, String> _generatedFilesOf(
  MatrixAppTest test,
  MatrixApp? app,
  String packageName,
) =>
    switch ((test.generatedFiles, app)) {
      (null, _) => const <String, String>{},
      (final generate?, final app?) => generate(app, packageName),
      (_, null) => throw MatrixAppTestException(
          'The tests of ${test.directory} generate files for an app of the '
          'matrix, but the app is none.',
        ),
    };

/// The path in [fileSystem] of [generated], the path in the app of a file
/// that [test] generates, which has to be one.
String _generatedPath(
  String generated,
  MatrixAppTest test,
  FileSystem fileSystem,
) {
  if (!_isPathInApp(generated)) {
    throw MatrixAppTestException(
      'The tests of ${test.directory} generate a file at "$generated", '
      'which is no path in the app, such as test/services.dart: names '
      r'separated by /, none of them empty, . or .., and none with \ or '
      ':.',
    );
  }
  return fileSystem.path.joinAll(generated.split('/'));
}

/// The mocks that [tests] declare, in their order, each in a file of its
/// test in `test/`, as the [owners] of the files tell.
List<MatrixMocks> _mocksOf(
  List<MatrixAppTest> tests,
  Map<String, String> owners,
  FileSystem fileSystem,
) {
  final context = fileSystem.path;
  final mocks = <MatrixMocks>[];
  for (final test in tests) {
    final declared = test.mocks;
    if (declared == null) continue;
    final path = context.joinAll(declared.path.split('/'));
    if (!declared.path.startsWith('test/') || owners[path] != test.directory) {
      throw MatrixAppTestException(
        'The tests of ${test.directory} declare their mocks in '
        '${declared.path}, which is no file of theirs in test/.',
      );
    }
    mocks.add(declared);
  }
  return mocks;
}

/// The probes that [tests] declare, in their order, each with the name of
/// the directory of its test and in a file of its test in
/// `integration_test/`, as the [owners] of the files tell, and each with an
/// answer of its own, if it has one, that the script of CI takes.
List<(String, MatrixStartProbe)> _probesOf(
  List<MatrixAppTest> tests,
  Map<String, String> owners,
  FileSystem fileSystem,
) {
  final context = fileSystem.path;
  final probes = <(String, MatrixStartProbe)>[];
  final answers = <String, String>{};
  for (final test in tests) {
    final probe = test.startProbe;
    if (probe == null) continue;
    final path = context.joinAll(probe.path.split('/'));
    if (!probe.path.startsWith(_integrationTest) ||
        owners[path] != test.directory) {
      throw MatrixAppTestException(
        'The tests of ${test.directory} declare their probe in '
        '${probe.path}, which is no file of theirs in $_integrationTest.',
      );
    }
    if (probe.answer case final answer?) {
      if (!RegExp(r'^[a-z0-9_]+$').hasMatch(answer)) {
        throw MatrixAppTestException(
          'The probe of ${test.directory} asks for the answer "$answer", but '
          'the name of an answer has only small letters, digits and '
          'underscores, as the script of CI takes it.',
        );
      }
      if (answers[answer] case final other?) {
        throw MatrixAppTestException(
          'The probes of $other and ${test.directory} both ask for the answer '
          '$answer.',
        );
      }
      answers[answer] = test.directory;
    }
    probes.add((context.basename(test.directory), probe));
  }
  return probes;
}

/// [lines], each ended by a line break.
String _linesOf(List<String> lines) =>
    [for (final line in lines) '$line\n'].join();

/// The directory of an app with the checks that run on a device, such as
/// the start check, as the paths of the files of a [MatrixAppTest] start.
const _integrationTest = 'integration_test/';

/// The list of the probes of the tests of an app, [startProbesFile], with
/// [probes], each with the name of its tests; see [addAppTests].
String _startProbesOf(List<(String, MatrixStartProbe)> probes) {
  final imports = StringBuffer();
  final entries = StringBuffer();
  for (final (index, (name, probe)) in probes.indexed) {
    final uri = probe.path.substring(_integrationTest.length);
    imports.writeln("import '$uri' as probe$index;");
    entries.writeln(
      '  (${SmfNames.dartString(name)}, probe$index.${probe.function}),',
    );
  }
  return '''
// The probes of the tests of the app, which the matrix of SMF writes for
// the check that runs them on a device, such as the start check
// (MatrixAppTest.startProbe): each goes through the running app and
// returns what is wrong.
$imports
/// The probes of the tests of the app, each with the name of its tests: a
/// function that goes through the running app, with the function that
/// waits until the screen settles, and returns the problems that it finds.
const List<(String, Future<List<String>> Function(Future<void> Function()))>
    startProbes = [
$entries];
''';
}

/// The files in the directory [directory] and in its directories, each
/// with its path from [directory], sorted by it, but the hidden ones: those
/// whose path from [directory] has a name that starts with `.`.
List<(String, File)> _filesOf(String directory, FileSystem fileSystem) {
  final context = fileSystem.path;
  final root = fileSystem.directory(directory);
  return [
    for (final entity in root.listSync(recursive: true))
      if (entity is File)
        if (context.relative(entity.path, from: root.path) case final path
            when !context.split(path).any((part) => part.startsWith('.')))
          (path, entity),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
}

/// Whether [path], the path of a file that a [MatrixAppTest] generates, is a
/// path in the app, relative to its root: names separated by `/`, none of
/// them empty, `.` or `..`, which would lead out of the app, and none with
/// `\` or `:`, which would make it another path on Windows.
bool _isPathInApp(String path) => path.split('/').every(
      (name) =>
          name.isNotEmpty &&
          name != '.' &&
          name != '..' &&
          !name.contains(RegExp(r'[\\:]')),
    );

/// The path in an app of the configuration of its tests, which
/// [addAppTests] writes for the [MatrixAppTest.mocks] of the tests.
const _testConfig = 'test/flutter_test_config.dart';

/// The configuration of the tests of an app that sets up [mocks] before
/// the tests of each test file; see [addAppTests].
String _testConfigOf(List<MatrixMocks> mocks) {
  final text = StringBuffer()
    ..writeln('// The configuration of the tests of the app, which the matrix')
    ..writeln('// of SMF writes for the mocks that the tests of its modules')
    ..writeln('// declare (MatrixAppTest.mocks): flutter test runs each test')
    ..writeln('// file in test/ with it, and it sets up the mocks of every')
    ..writeln('// module of the app before the tests of the file.')
    ..writeln("import 'dart:async';")
    ..writeln()
    ..writeln("import 'package:flutter_test/flutter_test.dart';")
    ..writeln();
  for (final (index, mock) in mocks.indexed) {
    text.writeln(
      "import '${mock.path.substring('test/'.length)}' as mocks$index;",
    );
  }
  text
    ..writeln()
    ..writeln(
      'Future<void> testExecutable(FutureOr<void> Function() testMain) '
      'async {',
    )
    ..writeln('  setUpAll(() {')
    ..writeln('    TestWidgetsFlutterBinding.ensureInitialized();');
  for (final (index, mock) in mocks.indexed) {
    text.writeln('    mocks$index.${mock.function}();');
  }
  text
    ..writeln('  });')
    ..writeln('  await testMain();')
    ..writeln('}');
  return '$text';
}

/// [text], the file at [path] of [test], with the placeholders of [values]
/// filled; throws a [MatrixAppTestException] if it keeps another.
String _filled(
  String text,
  Map<String, String> values,
  MatrixAppTest test,
  String path,
) {
  var filled = text;
  for (final MapEntry(:key, :value) in values.entries) {
    filled = filled.replaceAll('{{$key}}', value);
  }
  if (_placeholder.firstMatch(filled) case final match?) {
    throw MatrixAppTestException(
      'The tests of ${test.directory} keep ${match[0]} in $path: no value '
      'fills it.',
    );
  }
  return filled;
}

/// A problem of the files of [MatrixAppTest]s, which [addAppTests] finds
/// before it copies them into an app.
final class MatrixAppTestException implements Exception {
  /// Creates the exception with [message].
  const MatrixAppTestException(this.message);

  /// What is wrong with the files.
  final String message;

  @override
  String toString() => message;
}

/// A placeholder of the files of a [MatrixAppTest], such as `{{app_name}}`.
final _placeholder = RegExp(r'\{\{\s*[A-Za-z_]\w*\s*\}\}');

/// The `flutter` commands that run [tests] in an app once their files are
/// in it: `flutter pub add` of their dev dependencies, if they have any;
/// `flutter analyze`, since the tests follow the rules of the analysis of
/// the app too; and `flutter test`, which runs every test of the app, with
/// the [toolArguments] of the app, which give it its values (see
/// [MatrixEnv.toolArguments]). `flutter analyze` takes no such argument.
List<List<String>> appTestCommands(
  List<MatrixAppTest> tests, {
  List<String> toolArguments = const [],
}) =>
    [
      ..._pubAdd(tests),
      const ['analyze'],
      ['test', ...toolArguments],
    ];

/// `flutter pub add` of the dev dependencies of [tests], if they have any.
List<List<String>> _pubAdd(List<MatrixAppTest> tests) {
  final devDependencies = {for (final test in tests) ...test.devDependencies};
  return [
    if (devDependencies.isNotEmpty)
      ['pub', 'add', for (final package in devDependencies) 'dev:$package'],
  ];
}

/// Runs `flutter` with [arguments] in [directory] and returns the exit code
/// and the output.
typedef MatrixFlutter = Future<(int, String)> Function(
  List<String> arguments,
  String directory,
);

/// Adds [tests] to [generated], the app of the matrix [app], with
/// [addAppTests], writes the values that they give the app into the file of
/// [env] (see [MatrixAppTest.envValues]), and runs the [appTestCommands]
/// with [flutter] until one fails, `flutter test` with the tool arguments
/// of [env] for [app]; returns its exit code and the output up to it, which
/// says which command failed, or 0 and the output of all. A problem of the
/// files of the tests or of their values is a failure too, with the exit
/// code 1, such as a value that the tests give without [env].
Future<(int, String)> runAppTests(
  GeneratedApp generated,
  MatrixApp app,
  List<MatrixAppTest> tests, {
  MatrixEnv? env,
  MatrixFlutter flutter = _flutter,
  FileSystem fileSystem = const LocalFileSystem(),
}) =>
    _addAndRun(
      (generated: generated, app: app),
      tests,
      appTestCommands(
        tests,
        toolArguments: env?.toolArguments(app) ?? const [],
      ),
      env: env,
      valuesOf: () => _envValuesOf(tests, app, env, generated.path, fileSystem),
      machine: (flutter: flutter, fileSystem: fileSystem),
    );

/// The tests of [all] to add to [app], an app of the matrix that
/// `smf create` generated outside it, such as one that CI starts on a
/// device, for the tests [named]: those, and, if one of them runs the
/// probes of the tests of the app ([MatrixAppTest.readsStartProbes]), such
/// as the start check, each other test of [all] with a probe
/// ([MatrixAppTest.startProbe]) that applies to [app], in the order of
/// [all]. So the start check goes through the roles of the app, whichever
/// they are, without the caller naming the tests of the roles.
///
/// Throws a [MatrixAppTestException] if a test of [named] does not apply to
/// [app]: its files would not fit the app.
List<MatrixAppTest> appTestsFor(
  MatrixApp app,
  List<MatrixAppTest> named,
  List<MatrixAppTest> all,
) {
  for (final test in named) {
    if (!test.appliesTo(app)) {
      throw MatrixAppTestException(
        'The tests of ${test.directory} do not apply to ${app.name}.',
      );
    }
  }
  return [
    ...named,
    if (named.any((test) => test.readsStartProbes))
      for (final test in all)
        if (test.startProbe != null &&
            !named.contains(test) &&
            test.appliesTo(app))
          test,
  ];
}

/// Adds [tests] to the `generated` app of [target], an app that `smf create`
/// generated outside the matrix, such as one that CI starts on a device: copies
/// their files with [addAppTests], which fills only `{{app_name}}` in them, and
/// adds their dev dependencies with `flutter pub add` through [flutter], if
/// they have any. It runs neither the analysis nor the tests, which the caller
/// runs where it needs them.
///
/// With the `app` of [target], the app of the matrix that it was generated
/// as, such as an app with every module of the plan of CI that the matrix tool
/// of the CLI generates with `--create --app`, it fills the values of the
/// tests too, and writes the files that they generate for that app (see
/// [MatrixAppTest.generatedFiles]), as for an app of the matrix. With the
/// start check, it also writes the arguments that build that app with its
/// values, the tool arguments of [env] for it ([startBuildArgumentsFile]);
/// none without the `app`, whose roles they come from, as the probes of the
/// tests of the app do.
///
/// With the start check, it also writes the [releaseBuildArguments], those
/// that a build of the app as a release takes too
/// ([startReleaseArgumentsFile]), with the `app` or without it.
///
/// It writes none of the values that the tests give an app of the matrix
/// ([MatrixAppTest.envValues]). With [envValues], whose `path` is a file of
/// values of CI in the form of the file of [env], such as `.env`, with a
/// line `KEY=value` for each key, and with the `app`, whose build arguments
/// give the build those values, it writes each of them into the line of
/// its key in the file of [env] of the app, where that line has no value
/// yet, such as the public key of a service of the project of CI. It
/// leaves out a key that the app has no such line of, and the values of an
/// app without the file. What it prints names the keys, and no value, but
/// when the `mask` of [envValues] is true, as in a job of GitHub Actions,
/// it first prints
/// `::add-mask::<value>` for each value of the file, as it reads it, a
/// command that the runner takes and never shows, which hides the value in
/// the rest of the log of the job, such as where an SDK of the app prints
/// its key.
///
/// Returns 0 and the output, or the exit code of `flutter pub add` and the
/// output if it fails. A problem of the files of the tests is a failure
/// too, with the exit code 1, such as a placeholder that only an app of the
/// matrix fills, or files that tests generate, without the `app`; and so is a
/// problem of [envValues], such as a file that is not there, a line that is
/// no line `KEY=value`, a key given twice, a value with a double quote, or
/// values without the `app` or [env].
Future<(int, String)> addAppTestsTo(
  TestedApp target,
  List<MatrixAppTest> tests, {
  MatrixEnv? env,
  List<String> releaseBuildArguments = const [],
  CiEnvValues? envValues,
  MatrixFlutter flutter = _flutter,
  FileSystem fileSystem = const LocalFileSystem(),
}) =>
    _addAndRun(
      target,
      tests,
      _pubAdd(tests),
      env: env,
      releaseBuildArguments: releaseBuildArguments,
      valuesOf: () => envValues == null
          ? null
          : _envValuesOfFile(
              envValues.path,
              target.app,
              env,
              target.generated.path,
              fileSystem,
              mask: envValues.mask,
            ),
      machine: (flutter: flutter, fileSystem: fileSystem),
    );

/// A file of values of CI for the file of the values of an app, such as
/// `.env`, which [addAppTestsTo] writes into the app: its `path`, and
/// whether the values are masked as they are read (`mask`), as in a job of
/// GitHub Actions.
typedef CiEnvValues = ({String path, bool mask});

/// An app that tests go into: the app that `smf create` generated
/// (`generated`), and the app of the matrix that it was generated as
/// (`app`), `null` for an app that it generated outside the matrix.
typedef TestedApp = ({GeneratedApp generated, MatrixApp? app});

/// What adding tests to an app works with: what runs the `flutter` tool
/// (`flutter`), and the file system of the app (`fileSystem`).
typedef _Machine = ({MatrixFlutter flutter, FileSystem fileSystem});

/// Adds [tests] to the `generated` app of [target], for its `app` of the
/// matrix if it has one, with the build arguments of [env] for that app and
/// the [releaseBuildArguments], and runs [commands] on [machine] until one
/// fails; returns its exit code and the output up to it, or 0 and the output
/// of all.
///
/// It also writes into the file of the values of the app what [valuesOf]
/// gives, such as the values that the tests give an app of the matrix in a
/// run, and prints its summary. A problem that [valuesOf] throws is a
/// failure with the exit code 1, before anything is copied.
Future<(int, String)> _addAndRun(
  TestedApp target,
  List<MatrixAppTest> tests,
  List<List<String>> commands, {
  required MatrixEnv? env,
  required _EnvValues? Function() valuesOf,
  required _Machine machine,
  List<String> releaseBuildArguments = const [],
}) async {
  final (:generated, :app) = target;
  final (:flutter, :fileSystem) = machine;
  final List<String> added;
  final _EnvValues? values;
  try {
    values = valuesOf();
    added = addAppTests(
      target,
      tests,
      envFile: env?.file,
      buildArguments: [if (app != null) ...?env?.toolArguments(app)],
      releaseBuildArguments: releaseBuildArguments,
      fileSystem: fileSystem,
    );
  } on MatrixAppTestException catch (error) {
    return (1, error.message);
  }
  final output = StringBuffer('Added the tests ${added.join(', ')}.\n');
  if (values != null) {
    if (values.text case final text?) {
      fileSystem.file(values.path).writeAsStringSync(text);
    }
    output.writeln(values.summary);
  }
  for (final arguments in commands) {
    final (code, text) = await flutter(arguments, generated.path);
    output.write(text);
    if (code != 0) {
      output.write('\nflutter ${arguments.join(' ')} exited with $code.');
      return (code, '$output');
    }
  }
  return (0, '$output');
}

/// The file of the values of an app with the values that it gets, such as
/// those that its tests give it: the `path` of the file in the file system,
/// its new `text`, or `null` when nothing changes in it, and a `summary` of
/// what changed, which names the keys and no value.
typedef _EnvValues = ({String path, String? text, String summary});

/// The values that the tests of an app give it, by their keys, and the
/// directory of the first test that gives each key (`givers`).
typedef _GivenValues = ({
  Map<String, String?> values,
  Map<String, String> givers,
});

/// A line `KEY=value` of the file of the values of an app, whose first
/// group is the key, as the `flutter` tool reads a key.
final _envLine = RegExp(r'^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=');

/// The file of the values of [app], generated in [directory], with the
/// values that [tests] give it (see [MatrixAppTest.envValues]): the file of
/// [env], with the line of each key that the tests give a value, and
/// without the line of each key that they give `null`. `null` when they
/// give none.
///
/// Throws a [MatrixAppTestException] if two of [tests] give a key different
/// values, if a value has a line break or a double quote, if there is no
/// [env], if the app has no file of [env], or if the file has no line of a
/// key. No message has a value, which may be a key of CI.
_EnvValues? _envValuesOf(
  List<MatrixAppTest> tests,
  MatrixApp app,
  MatrixEnv? env,
  String directory,
  FileSystem fileSystem,
) {
  final given = _envValuesGivenTo(tests, app);
  if (given.values.isEmpty) return null;
  final MapEntry(:key, value: giver) = given.givers.entries.first;
  if (env == null) {
    throw MatrixAppTestException(
      'The tests of $giver give the app a value of $key, but the matrix has '
      'no file of values for the apps (MatrixEnv).',
    );
  }
  final context = fileSystem.path;
  final file = fileSystem.file(
    context.join(directory, context.joinAll(env.file.split('/'))),
  );
  if (!file.existsSync()) {
    throw MatrixAppTestException(
      'The tests of $giver give the app a value of $key, but the app has no '
      '${env.file}.',
    );
  }
  return (
    path: file.path,
    text: _withEnvValues(file.readAsStringSync(), given, env.file),
    summary: _envSummaryOf(given.values, env.file),
  );
}

/// The values that [tests] give [app], each once; see [_envValuesOf].
///
/// Throws a [MatrixAppTestException] if two of [tests] give a key different
/// values, or if a value has a line break or a double quote.
_GivenValues _envValuesGivenTo(List<MatrixAppTest> tests, MatrixApp app) {
  final values = <String, String?>{};
  final givers = <String, String>{};
  for (final test in tests) {
    final given = test.envValues?.call(app) ?? const <String, String?>{};
    for (final MapEntry(:key, :value) in given.entries) {
      if (givers[key] case final other?) {
        if (values[key] != value) {
          throw MatrixAppTestException(
            'The tests of $other and ${test.directory} give $key different '
            'values.',
          );
        }
        continue;
      }
      _checkEnvValue(test, key, value);
      givers[key] = test.directory;
      values[key] = value;
    }
  }
  return (values: values, givers: givers);
}

/// Throws a [MatrixAppTestException] if [value], which [test] gives the key
/// [key], has a line break or a double quote, which the file of the values
/// of an app cannot hold.
void _checkEnvValue(MatrixAppTest test, String key, String? value) {
  if (value != null && value.contains(RegExp('["\n\r]'))) {
    throw MatrixAppTestException(
      'The tests of ${test.directory} give $key a value with a line break or '
      'a double quote, which the file of the values of the app cannot hold.',
    );
  }
}

/// [text], the file of the values of an app at [path] in it, with the
/// values that its tests have [given] it: the line of each key with its
/// value, and no line of a key whose value is `null`.
///
/// Throws a [MatrixAppTestException] if the file has no line of a key.
String _withEnvValues(String text, _GivenValues given, String path) {
  final (:values, :givers) = given;
  final unseen = {...values.keys};
  final lines = <String>[];
  for (final line in text.split('\n')) {
    final key = _envLine.firstMatch(line)?[1];
    if (key == null || !values.containsKey(key)) {
      lines.add(line);
      continue;
    }
    unseen.remove(key);
    if (values[key] case final value?) lines.add('$key=${_envValue(value)}');
  }
  if (unseen.isNotEmpty) {
    throw MatrixAppTestException(
      'The tests of ${givers[unseen.first]} give the app a value of '
      '${unseen.first}, but its $path has no line of that key.',
    );
  }
  return lines.join('\n');
}

/// What [values] change in the file of the values at [path], which names
/// the keys and no value.
String _envSummaryOf(Map<String, String?> values, String path) {
  final written = [
    for (final MapEntry(:key, :value) in values.entries)
      if (value != null) key,
  ];
  final removed = [
    for (final MapEntry(:key, :value) in values.entries)
      if (value == null) key,
  ];
  final changes = [
    if (written.isNotEmpty) 'wrote the values of ${written.join(', ')}',
    if (removed.isNotEmpty) 'removed the lines of ${removed.join(', ')}',
  ];
  return '$path: ${changes.join(', and ')}.';
}

/// [value] as it goes into a line of the file of the values of an app: as
/// it is without white space, `#` or a quote, and in double quotes
/// otherwise, the two forms that every provider of the values reads alike.
String _envValue(String value) =>
    value.contains(RegExp(r'''[\s#'"`]''')) ? '"$value"' : value;

/// The file of the values of [app], generated in [directory], with the
/// values of the file at [path], such as the values of CI for the apps
/// that it starts on a device: the file of [env], with the value of each
/// key of [path] in the line of that key that has no value yet, which
/// becomes `KEY=value`; see [addAppTestsTo]. The text is `null` when the
/// app has no such line of any of the keys, or no file of [env].
///
/// It reads the file at [path] and the file of [env] of the app in the
/// forms of a value that the env role names: a plain value, without white
/// space, `#` or quotes, or a value in double quotes, each with a comment
/// after it or none; a line that is empty or starts with `#` gives no value
/// (see [_envValuesIn]). An empty value is no value.
///
/// With [mask], the summary starts with a line `::add-mask::<value>` for
/// each value of the file at [path], which the runner of GitHub Actions
/// takes as a command to hide the value; see [addAppTestsTo].
///
/// Throws a [MatrixAppTestException] if there is no [app], whose build
/// arguments the start check would lack, if there is no [env], if there is
/// no file at [path], if a line of either file is in none of those forms,
/// or if a file gives a key twice. No message has a value or a line of a
/// file, which may be a key of CI.
_EnvValues _envValuesOfFile(
  String path,
  MatrixApp? app,
  MatrixEnv? env,
  String directory,
  FileSystem fileSystem, {
  required bool mask,
}) {
  if (app == null) {
    throw MatrixAppTestException(
      'The values of $path go only into an app of the matrix: without it, the '
      'start check gets no arguments that build the app with its values '
      '($startBuildArgumentsFile), so they would not reach the app.',
    );
  }
  if (env == null) {
    throw MatrixAppTestException(
      'The values of $path have no file of values of the apps to go into '
      '(MatrixEnv).',
    );
  }
  final values = _envValuesAt(path, fileSystem);
  final context = fileSystem.path;
  final file = fileSystem.file(
    context.join(directory, context.joinAll(env.file.split('/'))),
  );
  final (path: written, :text, :summary) = file.existsSync()
      ? _withEnvValuesOfFile(file, env.file, values, path)
      : (
          path: file.path,
          text: null,
          summary: 'The app has no ${env.file}, so it takes none of the '
              'values of $path.',
        );
  return (
    path: written,
    text: text,
    summary: [
      if (mask)
        for (final value in values.values) '::add-mask::$value',
      summary,
    ].join('\n'),
  );
}

/// The values of the file of values at [path], by their keys, each that is
/// not empty; see [_envValuesOfFile].
///
/// Throws a [MatrixAppTestException] if there is no file at [path], or if
/// the file is not one of values (see [_envValuesIn]).
Map<String, String> _envValuesAt(String path, FileSystem fileSystem) {
  final source = fileSystem.file(path);
  if (!source.existsSync()) {
    throw MatrixAppTestException('There is no file of values at $path.');
  }
  return {
    for (final (key, value, _) in _envValuesIn(source.readAsStringSync(), path))
      if (value.isNotEmpty) key: value,
  };
}

/// [file], the file of the values of an app at [envFile] in it, with
/// [values], the values of the file at [path]: the value of each key in the
/// line of that key that has no value yet; see [_envValuesOfFile].
///
/// Throws a [MatrixAppTestException] if [file] is not one of values (see
/// [_envValuesIn]).
_EnvValues _withEnvValuesOfFile(
  File file,
  String envFile,
  Map<String, String> values,
  String path,
) {
  final lines = file.readAsStringSync().split('\n');
  final written = <String>{};
  for (final (key, value, index)
      in _envValuesIn(lines.join('\n'), '$envFile of the app')) {
    if (value.isNotEmpty || !values.containsKey(key)) continue;
    written.add(key);
    lines[index] = '$key=${_envValue(values[key]!)}';
  }
  final left = [
    for (final key in values.keys)
      if (!written.contains(key)) key,
  ];
  final leftOut = '$envFile has no line without a value of '
      '${left.join(', ')}, so the values of $path for them stay out of it.';
  final summary = [
    if (written.isNotEmpty)
      '$envFile: wrote the values of ${written.join(', ')} from $path.',
    if (left.isNotEmpty) leftOut,
  ];
  return (
    path: file.path,
    text: written.isEmpty ? null : lines.join('\n'),
    summary: summary.isEmpty ? '$path gives no value.' : summary.join(' '),
  );
}

/// A line `KEY=value` of a file of values, without the white space around
/// it: the key, and the rest of the line, which starts with the value.
final _envKeyLine = RegExp(r'^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$');

/// A value in double quotes, with a comment after it or none.
final _quotedEnvValue = RegExp(r'^"([^"]*)"\s*(?:#.*)?$');

/// A plain value, which may be empty, with a comment after it or none.
final _plainEnvValue = RegExp(r'''^([^\s#"'`]*)\s*(?:#.*)?$''');

/// The values of [text], the text of the file of values [file], in the
/// forms of a value that the env role names, each with its key and the
/// index of its line, in the order of the lines. A line that is empty or
/// starts with `#` gives no value.
///
/// Throws a [MatrixAppTestException] for a line that is neither `KEY=value`,
/// a comment nor empty, for a line whose value is in none of those forms,
/// and for a key that has two lines. None names a value.
List<(String, String, int)> _envValuesIn(String text, String file) {
  final values = <(String, String, int)>[];
  final keys = <String>{};
  for (final (index, raw) in text.split('\n').indexed) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final match = _envKeyLine.firstMatch(line);
    if (match == null) {
      throw MatrixAppTestException(
        'Line ${index + 1} of $file is neither KEY=value, a comment nor '
        'empty.',
      );
    }
    final key = match[1]!;
    final value = (_quotedEnvValue.firstMatch(match[2]!) ??
            _plainEnvValue.firstMatch(match[2]!))
        ?.group(1);
    if (value == null) {
      throw MatrixAppTestException(
        'Line ${index + 1} of $file, the line of $key, has a value in none of '
        'the forms of a value of the env role: a plain value without white '
        'space, # or quotes, or a value in double quotes, each with a comment '
        'after it or none.',
      );
    }
    if (!keys.add(key)) {
      throw MatrixAppTestException('$file gives $key twice.');
    }
    values.add((key, value, index));
  }
  return values;
}

/// Generates the app of `smf create` with [arguments] and gives it to
/// [onCreated]; returns the exit code.
typedef MatrixCreate = Future<int> Function(
  List<String> arguments,
  void Function(GeneratedApp app) onCreated,
);

/// Analyzes the app in [directory] and returns the exit code and output of
/// the analyzer.
typedef MatrixAnalyze = Future<(int, String)> Function(String directory);

/// Adds [tests] to [generated], the app of the matrix [app], with the
/// values that they give it in the file of [env], and runs them with
/// `flutter test`, with the tool arguments of [env]; returns the exit code
/// of the first command that fails and the output up to it, or 0 and the
/// output of all.
typedef MatrixTest = Future<(int, String)> Function(
  GeneratedApp generated,
  MatrixApp app,
  List<MatrixAppTest> tests, {
  MatrixEnv? env,
});

/// Runs commands of CI in a clone of the app in a directory, as
/// [runCiCommands] does; returns the exit code of the first command that fails
/// and the output up to it, or 0 and the output of all.
typedef MatrixCiRunner = Future<(int, String)> Function(
  String directory,
  List<String> commands, {
  Map<String, String> environment,
  String? artifact,
});

/// The commands that [runMatrix] and [createEveryModuleApps] run for each
/// app, and where they write what happens, which tests of the matrix may
/// replace; each left `null` is the real one.
final class MatrixCommands {
  /// Creates the commands, with the real one for each left `null`.
  const MatrixCommands({
    this.log,
    this.create,
    this.analyze,
    this.test,
    this.ci,
  });

  /// Gets what happens, line by line: by default the standard output.
  final void Function(String line)? log;

  /// Generates an app: by default `smf create` of this CLI with the modules
  /// of the matrix.
  final MatrixCreate? create;

  /// Analyzes an app: by default `flutter analyze`.
  final MatrixAnalyze? analyze;

  /// Adds the tests that apply to an app and runs them: by default
  /// [runAppTests].
  final MatrixTest? test;

  /// Runs the commands of the CI of an app: by default [runCiCommands].
  final MatrixCiRunner? ci;
}

/// The commands of the CI of an app of a matrix, or `null` for an app without
/// CI. The tool of a matrix gives it to its runs from the role of CI, which
/// they know nothing of.
typedef MatrixCi = MatrixCiCommands? Function(MatrixApp app);

/// What the CI of an app runs; see [MatrixCi].
final class MatrixCiCommands {
  /// Creates the commands.
  const MatrixCiCommands({required this.checks, required this.build});

  /// What runs on each push, in this order, each to run with `bash -c`.
  final List<String> checks;

  /// What builds the app on request.
  final MatrixCiBuild build;
}

/// What builds an app in its CI, for one environment; see [MatrixCiCommands].
final class MatrixCiBuild {
  /// Creates the build.
  const MatrixCiBuild({
    required this.commands,
    required this.keys,
    required this.artifact,
  });

  /// What runs, in this order, each to run with `bash -c`.
  final List<String> commands;

  /// The names of the variables of the process through which the [commands]
  /// get the values of the environment.
  final List<String> keys;

  /// The path in the app of the file that the [commands] write.
  final String artifact;

  /// A value for each of [keys], for a real build: in turn a value that
  /// `.env` holds as it is and one that it holds only in double quotes, so
  /// that the `flutter` tool reads the two forms of a value there.
  Map<String, String> get variables => {
        for (final (index, key) in keys.indexed)
          key: index.isEven ? 'ci_value' : 'a value # of CI',
      };
}

/// Runs the commands of the CI of [app], which `smf create` generated in
/// [directory] as that app of the matrix, such as an app with every module of
/// the plan of a job of CI, in a clone of it ([runCiCommands]): those of each
/// push, and with [build] then the build, with the values of
/// [MatrixCiBuild.variables], in a clone of its own, since a build starts from
/// a repository without `.env`, which the checks may have written.
///
/// Returns 0 when each command succeeded and the build left its file, and 1
/// otherwise, and for an app without CI, whose run would check nothing. The
/// log of [commands] gets what happens, and their ci runs the commands.
Future<int> runCiOf(
  MatrixApp app, {
  required String directory,
  required MatrixCi ci,
  bool build = false,
  MatrixCommands commands = const MatrixCommands(),
}) async {
  // coverage:ignore-start
  // The default prints to the terminal, as the runs in CI do; the tests give
  // their own.
  final say = commands.log ?? _print;
  // coverage:ignore-end
  final run = commands.ci ?? runCiCommands;
  final ofApp = ci(app);
  if (ofApp == null) {
    say('${app.name} has no commands of CI to run.');
    return 1;
  }
  final (checked, output) = await run(directory, ofApp.checks);
  say(output.trim());
  if (checked != 0) return 1;
  if (!build) return 0;
  final (built, buildOutput) = await run(
    directory,
    ofApp.build.commands,
    environment: ofApp.build.variables,
    artifact: ofApp.build.artifact,
  );
  say(buildOutput.trim());
  return built == 0 ? 0 : 1;
}

/// Generates every app of the [matrixOf] of [modules] in [directory], with the
/// options of CI, analyzes each with
/// `flutter analyze`, and, in an app that some of the tests of [appTests]
/// apply to, adds them and runs every test of the app with `flutter test`.
/// Returns the exit code: 0 if every app was generated with every module
/// and every step that the options of CI do not leave for later, has no
/// issue and passes its tests, each of the tests applies to some app, they
/// check the contract of their roles with every provider (see
/// [MatrixAppTests.roleProblems]), and none of them reads the name or the
/// options of an app (see [MatrixAppTests.modeProblems]); 1 otherwise.
///
/// It checks the apps of [selection], every app of the matrix by default,
/// such as those with some names, only the apps with every module, or a
/// share of them (see [MatrixSelection]), and runs the [appTests] that
/// apply to them. A problem of the selection, such as a name that no app of
/// the matrix has, is a problem of the run too. The apps keep their numbers
/// in the matrix when only some are checked.
///
/// A run for one app with every module by its name
/// ([NamedEveryModuleApp]), as a job of CI checks its app of the plan, has
/// a matrix with that app alone among the apps with every module. The
/// other jobs check the others, so such a run holds the [appTests] against
/// the matrix with all of them: a test that applies only to an app with
/// every module that another job checks, such as one for another value of
/// a mode option, is no problem there.
///
/// The tests of an app give it values through [env], the file of the
/// values of the apps and the arguments of `flutter test` that give an app
/// its values, which the tool of the matrix takes from the role of the
/// values (see [MatrixAppTest.envValues]). Without [env], a test that gives
/// an app values fails, and `flutter test` gets no arguments.
///
/// Through [ci], which the tool of the matrix takes from the role of CI, each
/// app of a provider of that role also runs the commands of its CI on each
/// push, in a clone of it ([runCiCommands]), before the tests go into the app:
/// so they run as on the first push of a new app, and a command that does not
/// hold in a fresh copy of the repository, such as one that needs `.env`, is a
/// problem of the run. The apps with every module and the apps of the other
/// values of a mode option leave this out: the first have CI of a job of their
/// own (see [runCiOf]), and the second differ from the others in their Dart
/// code only. The build of the app does not run here, since a job of a shard
/// has no cache of Gradle.
///
/// With [dartFix], `smf create` generates each app with the full `dart fix`
/// (see [MatrixApp.createArguments]), as it makes an app by default, so the
/// run checks what a user gets: the nightly run of CI checks so the apps
/// with every module with its latest Flutter, whose `dart fix` may change
/// what an app does.
///
/// The apps stay in [directory], with the tests. [commands] run for each
/// app, and their log gets what happens.
Future<int> runMatrix(
  List<SmfModule> modules, {
  required String directory,
  MatrixAppTests appTests = const MatrixAppTests([]),
  MatrixSelection selection = const MatrixSelection(),
  MatrixEnv? env,
  MatrixCi? ci,
  bool dartFix = false,
  MatrixCommands commands = const MatrixCommands(),
}) async {
  final run = _MatrixRun(
    directory: directory,
    appTests: appTests.tests,
    env: env,
    ci: ci,
    dartFix: dartFix,
    // coverage:ignore-start
    // The defaults print to the terminal, create the apps with smf and
    // analyze them with Flutter, as the runs of the matrix in CI do; the
    // tests give their own.
    say: commands.log ?? _print,
    create: commands.create ?? _smfCreate(modules),
    analyze:
        commands.analyze ?? (directory) => _flutter(['analyze'], directory),
    // coverage:ignore-end
    test: commands.test ?? runAppTests,
    runCi: commands.ci ?? runCiCommands,
  );
  final (:apps, :failed) = await matrixOf(
    modules,
    everyModuleApps: selection.everyModuleApps,
  );
  final problems = [
    for (final result in failed)
      '${result.contractCase}: ${result.errors.join('; ')}',
    ...selection.problemsOf(apps),
  ];
  final checked = <MatrixApp>[];
  for (final (index, app) in selection.of(apps)) {
    checked.add(app);
    // An app keeps its number in the matrix when only some are checked.
    problems.addAll(await run.check(app, 'app_${index + 1}'));
  }
  // Tests that apply to no app would leave CI without saying so. Those of
  // the apps that are not checked run where the whole matrix is, and the
  // matrix of a run for one app with every module lacks the others.
  final all = switch (selection.everyModuleApps) {
    NamedEveryModuleApp() => (await matrixOf(modules)).apps,
    _ => apps,
  };
  for (final test in appTests.tests) {
    if (!all.any(test.appliesTo)) {
      problems.add('The tests of ${test.directory} apply to no app.');
    }
  }
  problems
    ..addAll(appTests.roleProblems(modules, all))
    ..addAll(appTests.modeProblems(all));
  run.say('\n${checked.length} apps generated in $directory.');
  return _exitCode(problems, run.say);
}

/// What the name of the file that [createEveryModuleApps] writes next to an
/// app ends with, after the name of the directory of the app, such as
/// `start_app.tool_arguments` next to `start_app`: the arguments of the
/// `flutter` tool that build, run or test the app with its values (see
/// [MatrixEnv.toolArguments]), one on each line, and none for an app that
/// needs none.
///
/// The file is outside the app, so the app stays as `smf create` generated
/// it. `.github/scripts/each_app.sh` gives a command of CI the arguments of
/// each app with `--tool-arguments`, so a step that builds the app as a
/// release, which needs them, names neither the arguments nor the role that
/// gives them.
const toolArgumentsExtension = '.tool_arguments';

/// Generates in [directory] the apps with every module of [modules], for
/// CI to build them for Android and iOS and to start them on devices: each
/// as the [MatrixApp.packageName] of [name], such as `start_app` and
/// `start_app_riverpod`, with the options of CI and then [options], such as
/// `--org com.example`. It analyzes and tests none of them, which
/// [runMatrix] does.
///
/// Next to each app that it generated, outside the app, it writes the
/// arguments of the `flutter` tool that build the app with its values,
/// which [env] gives, one on each line, in a file whose name is that of the
/// app and [toolArgumentsExtension], such as `start_app.tool_arguments`.
/// The file of an app that needs none is empty, so a step of CI never
/// guesses whether an app has them. It first deletes such a file of an
/// earlier run, so an app that is not generated, or one with an argument
/// that is empty or has a line break, which the file cannot hold and which
/// is a problem, has none.
///
/// With `--explain` among the [options], `smf create` only prints for each
/// app what it would generate and whether the machine is ready, and the
/// files stay as they are.
///
/// The apps are those of [apps], each app with every module by default,
/// such as a pairwise covering of them, one by the name that the plan of CI
/// gives a job, whose absence is a problem, or those without the modules
/// whose steps need an external service (see [EveryModuleApps]).
///
/// Returns the exit code: 0 if every app was generated with every module
/// and every step that the options of CI do not leave for later, 1
/// otherwise, and 64, without generating an app, when [name] starts with
/// `-`, which `smf create` would take for an option. The log of [commands]
/// gets what happens, and their create generates each app; they analyze
/// and test nothing here. The files go into the file system of
/// [directory].
Future<int> createEveryModuleApps(
  List<SmfModule> modules, {
  required Directory directory,
  required String name,
  required MatrixEnv env,
  List<String> options = const [],
  EveryModuleApps apps = const EveryModuleApps(),
  MatrixCommands commands = const MatrixCommands(),
}) async {
  // coverage:ignore-start
  // The defaults print to the terminal and create the apps with smf, as CI
  // does; the tests give their own.
  final say = commands.log ?? _print;
  final generate = commands.create ?? _smfCreate(modules);
  // coverage:ignore-end
  if (name.startsWith('-')) {
    say(
      'The name of the apps, $name, starts with -, so smf create would take '
      'it for an option: give the name right after the directory, and the '
      'options of smf create after it.',
    );
    return 64;
  }
  final (apps: every, :failed) = await everyModuleAppsOf(
    modules,
    roleOptions: apps.roleOptions,
    withoutExternalSteps: apps.withoutExternalSteps,
  );
  final selected = apps.selection.select(every, modules);
  final problems = [
    for (final result in failed)
      '${result.contractCase}: ${result.errors.join('; ')}',
    ...apps.selection.problemsOf(selected),
  ];
  final fileSystem = directory.fileSystem;
  final context = fileSystem.path;
  for (final app in selected) {
    final packageName = app.packageName(name);
    say('\n=== $packageName: $app');
    final file = fileSystem.file(
      '${context.normalize(context.join(directory.path, packageName))}'
      '$toolArgumentsExtension',
    );
    if (!options.contains('--explain') && file.existsSync()) file.deleteSync();
    final (generated, appProblems) = await _generate(
      generate,
      app,
      packageName,
      directory.path,
      options: options,
    );
    problems.addAll(appProblems);
    if (generated != null) {
      final toolArguments = env.toolArguments(app);
      if (toolArguments.any(_notALine)) {
        problems.add(
          '$packageName ($app): a tool argument of the app is empty or has a '
          'line break, which ${file.path} cannot hold.',
        );
      } else {
        file.writeAsStringSync(_linesOf(toolArguments));
      }
    }
  }
  return _exitCode(problems, say);
}

/// Whether [argument] cannot be a line of a file of arguments: it is empty
/// or has a line break.
bool _notALine(String argument) =>
    argument.isEmpty || argument.contains(RegExp('[\n\r]'));

/// An app whose tests must fail, and how: of the apps with every module of
/// the registry [modules], one for each combination of the providers of the
/// roles that take one, the one with the [providers], such as an app with a
/// provider of a role that has a known bug and the modules that the tests
/// of the role need, whose tests of the role must fail as [failures]
/// expect, and whose other tests must pass; see [runFailingApps].
///
/// Being an app with every module of its registry, it gets the tests that a
/// matrix runs only in such apps too ([MatrixApp.everyModuleWith]).
final class MatrixFailingApp {
  /// Creates the app [name] with every module of [modules] and [providers],
  /// generated with [roleOptions], whose tests must fail as [failures]
  /// expect.
  const MatrixFailingApp(
    this.name, {
    required this.modules,
    required this.failures,
    this.providers = const [],
    this.roleOptions = const {},
  });

  /// The name of the app, such as that of the provider with a bug.
  final String name;

  /// The registry of the app, which `smf create` generates it from: the
  /// modules of the app, and the other providers of its roles that its
  /// modules need in a registry, such as those that a module has variants
  /// for.
  final List<SmfModule> modules;

  /// The providers that the app has of the roles that take one and have
  /// several in [modules], such as the state manager of the variant of a
  /// feature; among other modules, as any module of the app may be named.
  final List<ModuleId> providers;

  /// The values of role options by name that the app is generated with,
  /// such as another value of a mode option of a role (see
  /// [RoleOption.mode]), for a provider whose bug shows only in an app with
  /// that value; none by default, so that each role chooses as it does for
  /// an app that got no option.
  final Map<String, String?> roleOptions;

  /// The tests of the app that must fail, each with the reason of its first
  /// failure.
  final List<MatrixExpectedFailure> failures;

  /// The app of the matrix, the app with every module of [modules] that has
  /// the [providers], as the contract harness builds and renders it with
  /// the [roleOptions], with the data and roles of its case
  /// ([MatrixApp.hook]), under [name]; or
  /// `null` and the problems when not one app with every module has them:
  /// the errors of the cases of the apps that the harness found errors in,
  /// and the number of the apps that have them.
  Future<({MatrixApp? app, List<String> problems})> check() async {
    final (:apps, :failed) = await everyModuleAppsOf(
      modules,
      roleOptions: roleOptions,
    );
    final withProviders = [
      for (final app in apps)
        if (providers.every(app.modules.contains)) app,
    ];
    if (withProviders case [final app]) {
      return (app: app._with(name: name), problems: const <String>[]);
    }
    final named = providers.isEmpty ? 'its modules' : providers.join(', ');
    final count = '${withProviders.length} apps with every module of the '
        'registry of $name have $named, rather than one.';
    return (
      app: null,
      problems: [
        for (final result in failed)
          '${result.contractCase}: ${result.errors.join('; ')}',
        count,
      ],
    );
  }
}

/// Adds [tests] to [generated], the app of the matrix [app], with their dev
/// dependencies and the values that they give the app in the file of [env],
/// and runs them with `flutter test --reporter json` and the tool arguments
/// of [env] through [flutter] once the app with the tests passes
/// `flutter analyze`: the tests of [failures] must fail as they expect, and
/// the other tests of the app must pass (see [expectedFailureProblems]).
///
/// Returns the problems, and the output with a line for each test that ran
/// (see [testRunSummary]). When a command before the tests fails, or the
/// files of the tests have a problem, the problem is the last line of the
/// output, and no test runs.
Future<(List<String>, String)> runFailingAppTests(
  GeneratedApp generated,
  MatrixApp app,
  List<MatrixAppTest> tests,
  List<MatrixExpectedFailure> failures, {
  MatrixEnv? env,
  MatrixFlutter flutter = _flutter,
  FileSystem fileSystem = const LocalFileSystem(),
}) async {
  final (code, output) = await _addAndRun(
    (generated: generated, app: app),
    tests,
    [
      ..._pubAdd(tests),
      const ['analyze'],
    ],
    env: env,
    valuesOf: () => _envValuesOf(tests, app, env, generated.path, fileSystem),
    machine: (flutter: flutter, fileSystem: fileSystem),
  );
  if (code != 0) return ([output.trim().split('\n').last], output);
  final (_, report) = await flutter(
    ['test', ...?env?.toolArguments(app), '--reporter', 'json'],
    generated.path,
  );
  final summary = testRunSummary(report, directory: generated.path);
  return (
    expectedFailureProblems(report, failures, directory: generated.path),
    [output, ...summary].join('\n'),
  );
}

/// Generates each of [apps] in [directory], with the options of CI, adds
/// to it the tests of [appTests] that apply to it, and runs them: its
/// expected failures must fail as they expect, and its other tests must
/// pass; see [runFailingAppTests]. Returns the exit code: 0 if the contract
/// harness builds each app without errors ([MatrixFailingApp.check]),
/// `smf create` generates it with every module and every step that the
/// options of CI do not leave for later, the app with its tests has no
/// issue, and its tests fail as expected; 1 otherwise.
///
/// So the tests of the apps of the matrix show that they can fail: the app
/// of a provider of a role that has a known bug must fail the tests of the
/// role on that bug, and on nothing else.
///
/// The tests of an app give it values through [env], as in [runMatrix].
///
/// The apps stay in [directory], with the tests. The log of [commands] gets
/// what happens, and their create generates each app, by default from the
/// registry of the app; [flutter] runs the commands of the tests on the
/// files of [fileSystem]. The analyze and the test of [commands] do not
/// run.
Future<int> runFailingApps(
  List<MatrixFailingApp> apps, {
  required String directory,
  MatrixAppTests appTests = const MatrixAppTests([]),
  MatrixEnv? env,
  MatrixCommands commands = const MatrixCommands(),
  MatrixFlutter flutter = _flutter,
  FileSystem fileSystem = const LocalFileSystem(),
}) async {
  // coverage:ignore-start
  // The default prints to the terminal, as the runs in CI do; the tests
  // give their own.
  final say = commands.log ?? _print;
  // coverage:ignore-end
  final problems = <String>[];
  var count = 0;
  for (final (index, failing) in apps.indexed) {
    final (:app, problems: checked) = await failing.check();
    if (app == null) {
      problems.addAll([
        for (final problem in checked) '${failing.name}: $problem',
      ]);
      continue;
    }
    final name = 'app_${index + 1}';
    say('\n=== $name: $app');
    final (generated, appProblems) = await _generate(
      // coverage:ignore-start
      // The default creates the app with smf, as CI does; the tests give
      // their own.
      commands.create ?? _smfCreate(failing.modules),
      // coverage:ignore-end
      app,
      name,
      directory,
    );
    problems.addAll(appProblems);
    if (generated == null) continue;
    count++;
    final (testProblems, output) = await runFailingAppTests(
      generated,
      app,
      [
        for (final test in appTests.tests)
          if (test.appliesTo(app)) test,
      ],
      failing.failures,
      env: env,
      flutter: flutter,
      fileSystem: fileSystem,
    );
    say(output.trim());
    problems.addAll([
      for (final problem in testProblems) '$name ($app): $problem',
    ]);
  }
  say('\n$count apps generated in $directory.');
  return _exitCode(problems, say);
}

/// 0 without [problems]; otherwise 1, once [say] got them.
int _exitCode(List<String> problems, void Function(String line) say) {
  if (problems.isEmpty) return 0;
  say('Problems:');
  problems.forEach(say);
  return 1;
}

/// Generates [app] as [name] in [directory] with [create], with the
/// options of CI, with the full `dart fix` if [dartFix] (see
/// [MatrixApp.createArguments]), and then [options]. Returns the app and
/// the problems found, or `null` and the problem when the app cannot be
/// checked: `smf create` failed or left out a module. With `--explain`
/// among the [options], `smf create` generates nothing, so a run that
/// succeeds returns `null` and no problem.
Future<(GeneratedApp?, List<String>)> _generate(
  MatrixCreate create,
  MatrixApp app,
  String name,
  String directory, {
  List<String> options = const [],
  bool dartFix = false,
}) async {
  GeneratedApp? created;
  final code = await create(
    [
      ...app.createArguments(name, directory, dartFix: dartFix),
      ...options,
    ],
    (generated) => created = generated,
  );
  final generated = created;
  if (code == SmfExitCodes.success && options.contains('--explain')) {
    return (null, const <String>[]);
  }
  if (code != SmfExitCodes.success || generated == null) {
    return (null, ['$name ($app): smf create exited with $code.']);
  }
  if (generated.leftOut.isNotEmpty) {
    final leftOut = generated.leftOut.map((leftOut) => leftOut.module);
    return (
      null,
      ['$name ($app): smf create left out ${leftOut.join(', ')}.'],
    );
  }
  return (
    generated,
    [
      for (final step in generated.skippedSteps)
        if (step.failed) '$name ($app): the step $step.',
    ],
  );
}

/// A run of [runMatrix], which checks one app after another.
final class _MatrixRun {
  _MatrixRun({
    required this.directory,
    required this.appTests,
    required this.env,
    required this.ci,
    required this.dartFix,
    required this.say,
    required this.create,
    required this.analyze,
    required this.test,
    required this.runCi,
  });

  final String directory;
  final List<MatrixAppTest> appTests;
  final MatrixEnv? env;
  final MatrixCi? ci;
  final bool dartFix;
  final void Function(String line) say;
  final MatrixCreate create;
  final MatrixAnalyze analyze;
  final MatrixTest test;
  final MatrixCiRunner runCi;

  /// Generates [app] as [name] in the directory, analyzes it, runs the
  /// commands of its CI in a clone of it, as far as a run of the matrix does
  /// (see [runMatrix]), and then its tests, and returns the problems found.
  Future<List<String>> check(MatrixApp app, String name) async {
    say('\n=== $name: $app');
    final (generated, problems) = await _generate(
      create,
      app,
      name,
      directory,
      dartFix: dartFix,
    );
    if (generated == null) return problems;
    final (analyzed, output) = await analyze(generated.path);
    say(output.trim());
    if (analyzed != 0) {
      return problems
        ..add('$name ($app): flutter analyze exited with $analyzed.');
    }
    if (app.everyModuleWith == null && app.modes.isEmpty) {
      if (ci?.call(app) case final ofApp?) {
        final (code, output) = await runCi(generated.path, ofApp.checks);
        say(output.trim());
        if (code != 0) {
          problems.add(
            '$name ($app): a command of its CI exited with $code in a clone of '
            'the app.',
          );
        }
      }
    }
    final tests = [
      for (final test in appTests)
        if (test.appliesTo(app)) test,
    ];
    if (tests.isEmpty) return problems;
    final (tested, testOutput) = await test(generated, app, tests, env: env);
    say(testOutput.trim());
    if (tested != 0) {
      problems
          .add('$name ($app): its tests failed with the exit code $tested.');
    }
    return problems;
  }
}

/// The command that the matrix runs for `flutter` with [arguments] in
/// [directory]: `flutter` with them, but for `flutter analyze` in a
/// directory whose path has letters beyond ASCII, where `flutter analyze`
/// of Flutter 3.44 and 3.47 fails on every system
/// (https://github.com/flutter/flutter/pull/191377). There it is
/// `dart analyze --fatal-infos`, which reports the same issues.
List<String> matrixCommand(List<String> arguments, String directory) =>
    arguments.length == 1 &&
            arguments.single == 'analyze' &&
            directory.runes.any((rune) => rune > 0x7F)
        ? const ['dart', 'analyze', '--fatal-infos']
        : ['flutter', ...arguments];

/// Analyzes the app in [directory] as the matrix analyzes its apps: with
/// [flutter], `flutter analyze` or the command of [matrixCommand] in its
/// place, which fail on any issue, an info too, as `flutter analyze` does
/// on the machine of a user. Gives the output to [say] and returns the exit
/// code. `tool/analyze_app.dart` runs it for the steps of CI that analyze
/// an app outside a run of the matrix, such as an app of the CLI from
/// pub.dev.
Future<int> analyzeApp(
  String directory, {
  MatrixFlutter flutter = _flutter,
  void Function(String line) say = _print,
}) async {
  final (code, output) = await flutter(const ['analyze'], directory);
  say(output.trim());
  return code;
}

// Tests have no Flutter SDK, and they give their own log.
// coverage:ignore-start
void _print(String line) => stdout.writeln(line);

/// Generates an app with `smf create` of this CLI with [modules].
MatrixCreate _smfCreate(List<SmfModule> modules) =>
    (arguments, onCreated) => runCli(
          arguments,
          modules: modules,
          banner: false,
          onCreated: onCreated,
        );

Future<(int, String)> _flutter(List<String> arguments, String directory) async {
  final [executable, ...rest] = matrixCommand(arguments, directory);
  final result = await Process.run(
    executable,
    rest,
    workingDirectory: directory,
    runInShell: Platform.isWindows,
    // Flutter writes UTF-8, on Windows too; cmd.exe, which runs it there,
    // may write a message of its own in another encoding.
    stdoutEncoding: const Utf8Codec(allowMalformed: true),
    stderrEncoding: const Utf8Codec(allowMalformed: true),
  );
  final instead = executable == 'flutter'
      ? ''
      : '${[executable, ...rest].join(' ')} in place of flutter '
          '${arguments.join(' ')}, which fails in this directory:\n';
  return (result.exitCode, '$instead${result.stdout}${result.stderr}');
}
// coverage:ignore-end
