import 'dart:convert';
import 'dart:io';
import 'dart:mirrors';

import 'package:file/local.dart';
import 'package:path/path.dart' as p;
import 'package:smf_contracts/core.dart';
// The app entry, whose providers own the native projects of the apps: the
// plan gives CI one app for each of them to configure and start.
import 'package:smf_contracts/smf_contracts.dart' show appEntryRole;
import 'package:smf_flutter_cli/matrix.dart';
import 'package:smf_flutter_cli/matrix_app_tests.dart';
import 'package:smf_flutter_cli/matrix_ci.dart';
import 'package:smf_flutter_cli/matrix_env.dart';
import 'package:smf_flutter_cli/smf_flutter_cli.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:yaml/yaml.dart';

/// Generates the apps of the matrix of the modules of `smf create` in the
/// directory given as the first argument, analyzes each with Flutter and
/// runs the tests that the modules keep for the apps they are in; see
/// `runMatrix`. The tests, and the roles whose contract they check with
/// every provider, are those of `smfAppTests` in
/// `lib/matrix_app_tests.dart`, which the tests of the package check too. Any further argument names an app of the matrix, such as
/// `go_router with layout`, and only the apps named are checked. The matrix
/// writes the values that the tests give an app into its `.env`, and runs
/// `flutter test` with the arguments that the provider of the env role of
/// the app needs; see `matrixEnv`.
///
/// With `--every-module` before the directory, it checks only the apps with
/// every module, one for each combination of the providers of the roles
/// that take one, such as one for each state manager; see
/// `everyModuleAppsOf`. CI checks these apps so, rather than by names that
/// change when a role gets another provider.
///
/// Of the apps with every module, a run takes a pairwise covering of the
/// combinations of the providers, or those of `--combinations 3-wise` or
/// `--combinations all`, or only one, by the name of its case, with
/// `--app`; and with `--shard <index>/<count>`, only its share of the apps
/// that it checks. These options come before the directory; see
/// `MatrixToolOptions`. With `--dart-fix` among them, `smf create`
/// generates each app with the full `dart fix`, as it makes an app by
/// default, rather than without it, so that the run checks what a user
/// gets; the nightly run of CI does so for the apps with every module with
/// its latest Flutter. With `--plan [--every-combination]` alone, it
/// prints the plan of the jobs of CI that check the matrix and build,
/// archive and start its apps, one app or shard for each job; see
/// `matrixPlanOf`.
///
/// A role with a mode option has its apps with every module once more for
/// each other value of the option, each named as the app with the first
/// value and then `--<option>=<value>`; see `modeAppsOf`. A run of the
/// matrix checks those that its covering takes, once, as any app of the
/// matrix. `--every-module`, `--app` and `--create` take none of them: the
/// apps that CI builds and starts get no value of such an option, and so
/// the first one.
///
/// With `--create`, a directory and a name, it generates the apps with
/// every module in the directory instead, without checking them, each as
/// the name followed by the providers that set it apart, such as
/// `start_app` and `start_app_riverpod`; see `createEveryModuleApps`. With
/// `--without-external-steps` after `--create`, it leaves out the modules
/// whose steps need an external service, such as a network account, so the
/// apps start without it. Any further argument is an option of
/// `smf create`, such as `--org com.example`. Next to each app, outside it,
/// it writes the arguments of the `flutter` tool that build the app with
/// its values, from the provider of the env role of the app, one on each
/// line, such as `start_app.tool_arguments`, and an empty file for an app
/// that needs none; see `toolArgumentsExtension`. CI builds these apps for
/// Android and iOS and starts them on devices, and a second provider of a
/// role gets its own app there without a change of CI: a step that builds
/// one as a release takes its arguments from that file, through
/// `.github/scripts/each_app.sh --tool-arguments`.
///
/// With `--app-tests` alone, it prints the directory of each of its
/// `MatrixAppTest`s on a line of its own instead. With `--app-tests --json`,
/// it prints what the tests of the repository check of them
/// (`tools/app_tests_test.dart`), see `appTestsReport`: their directories,
/// the apps of the matrix that each test that a package of modules keeps
/// applies to without the modules of that package, and the modules whose
/// ids each test uses.
///
/// With `--add-app-tests`, the directory of an app that `smf create`
/// generated outside the matrix and the directories of some of its
/// `MatrixAppTest`s, as `--app-tests` prints them or relative to the
/// working directory, it adds those tests to the app instead, with their
/// dev dependencies and the configuration that sets up their mocks, and
/// runs nothing else; see `addAppTestsTo`. So CI runs tests of the matrix
/// in apps of its own, such as on a device. Tests that run the start-up of
/// the app with `flutter test` need the mocks of every module of the app,
/// which the tests of each module declare, so those tests go into the app
/// too.
///
/// With `--app` and the name of an app with every module, it adds the
/// tests to the app that `--create --app` generated as that app, with
/// `--without-external-steps` after `--add-app-tests` when `--create` had
/// it: the values of the tests and the files that they generate come from
/// that app of the matrix. With the start check, which runs the probes of
/// the tests of the app on a device, it adds the tests of this tool with a
/// probe that apply to the app too, such as the walk of its routes; see
/// `appTestsFor`. Next to the list of the probes, it writes what
/// `.github/scripts/start_app.sh`, which starts the app on a device, reads:
/// the answers of CI that the probes ask for, each with what gives the
/// verdict on it, `startAnswersFile`; the
/// arguments of the `flutter` tool that build the app with its values, from
/// the provider of the env role of the app, `startBuildArgumentsFile`; and
/// those that a build of the app as a release takes too, from the app entry
/// role, `startReleaseArgumentsFile`.
/// Without `--app`, a test that needs an app of the matrix, such as one
/// that generates files, fails, and the start check gets no probes, no
/// answers and no build arguments but those of a release.
///
/// With `--env-values` and a file after `--app` and the other options of
/// `--add-app-tests`, it writes the values of that file, lines `KEY=value`
/// in the forms of a value of `.env`, into the lines of `.env` of the app
/// that have no value yet, such as the public key of a service of the
/// project of CI, which CI keeps in a secret; see `addAppTestsTo`. It names
/// the keys, and prints no value but in a job of GitHub Actions, where it
/// first prints `::add-mask::<value>` for each value of the file, as it
/// reads it, which the runner takes and never shows: so the values are
/// hidden in the rest of the log of the job. Without `--app`, the build of
/// the app would get no arguments that give it the values, so the tool
/// refuses `--env-values` then. Of the values that the tests give an app of
/// the matrix in its runs, it writes none.
///
/// A run of the matrix also runs the commands of the CI of each app of a
/// provider of the CI role in a clone of it; see `runMatrix`. An app with every
/// module has CI of a job of its own: with `--ci-commands`, `--app` and the
/// name of such an app, and its directory, the tool runs the commands of the
/// CI of the app that `--create --app` generated as that app, in a clone of
/// it, and nothing else; with `--build` after `--ci-commands`, it then builds
/// the app as its CI does, in a clone of its own; see `runCiOf` and `matrixCi`.
Future<void> main(List<String> given) async {
  if (given case ['--plan', ...final options]) {
    exit(await printMatrixPlan(smfModules, options, native: appEntryRole));
  }
  final choice = MatrixToolOptions.parse(given);
  if (choice.problem case final problem?) _usage(problem);
  final arguments = choice.arguments;
  if (arguments case ['--app-tests']) {
    for (final test in (await smfAppTests()).tests) {
      stdout.writeln(test.directory);
    }
    return;
  }
  if (arguments case ['--app-tests', '--json']) {
    final report = await appTestsReport(
      (await smfAppTests()).tests,
      modules: smfModules,
      packages: _packagesOf(smfModules),
      apps: () async => (await matrixOf(smfModules)).apps,
      env: matrixEnv,
    );
    stdout.writeln(jsonEncode(report));
    return;
  }
  if (arguments case ['--add-app-tests', ...final rest]) {
    final withoutExternalSteps = rest.firstOrNull == '--without-external-steps';
    final named = switch (choice.selection) {
      final NamedEveryModuleApp named => named,
      _ => null,
    };
    var given = withoutExternalSteps ? rest.skip(1).toList() : rest;
    String? envValues;
    if (given case ['--env-values', final file, ...final after]) {
      envValues = file;
      given = after;
    }
    // The values reach the build of the app only through the arguments of
    // its provider of the env role, which come from the app of --app.
    if (envValues != null && named == null) {
      _usage(
        '--env-values goes with --app: without the app of the matrix, the '
        'start check gets no arguments that build the app with its values, so '
        'the values of .env would not reach the app.',
      );
    }
    // --without-external-steps tells which app with every module --app
    // names, so it goes only with --app.
    if (given case [final app, ...final directories]
        when directories.isNotEmpty &&
            !app.startsWith('-') &&
            (named != null || !withoutExternalSteps)) {
      exit(
        await _addAppTests(
          app,
          directories,
          named,
          withoutExternalSteps: withoutExternalSteps,
          envValues: envValues,
        ),
      );
    }
    _usage();
  }
  if (arguments case ['--ci-commands', ...final rest]) {
    final build = rest.firstOrNull == '--build';
    final directories = build ? rest.skip(1).toList() : rest;
    if (directories case [final directory]
        when !directory.startsWith('-') &&
            choice.selection is NamedEveryModuleApp) {
      exit(
        await _ciCommands(
          choice.selection as NamedEveryModuleApp,
          directory,
          build: build,
        ),
      );
    }
    _usage();
  }
  if (arguments
      case [
        '--create',
        '--without-external-steps',
        final directory,
        final name,
        ...final options,
      ]) {
    exit(
      await _create(
        directory,
        name,
        options,
        choice.selection,
        withoutExternalSteps: true,
      ),
    );
  }
  if (arguments
      case [
        '--create',
        final directory,
        final name,
        ...final options,
      ] when !directory.startsWith('-')) {
    exit(await _create(directory, name, options, choice.selection));
  }
  final everyModule = arguments.firstOrNull == '--every-module';
  final rest = everyModule ? arguments.skip(1).toList() : arguments;
  if (rest.isEmpty ||
      rest.first.startsWith('-') ||
      (everyModule && rest.length > 1)) {
    _usage();
  }
  final code = await runMatrix(
    smfModules,
    directory: rest.first,
    appTests: await smfAppTests(),
    env: matrixEnv,
    ci: matrixCi,
    selection: MatrixSelection(
      only: rest.length > 1 ? rest.skip(1).toSet() : null,
      everyModule: everyModule,
      everyModuleApps: choice.selection,
      shard: choice.shard,
      dartFix: choice.dartFix,
    ),
  );
  await Future.wait<void>([stdout.flush(), stderr.flush()]);
  exit(code);
}

/// Prints the usage, after [problem] if there is one, and exits with 64.
Never _usage([String? problem]) {
  if (problem != null) stderr.writeln(problem);
  stderr
    ..writeln(
      'Usage: dart run tool/matrix.dart [--dart-fix] [--combinations <c>] '
      '[--shard <i>/<n>] <directory> [<app>...]',
    )
    ..writeln(
      '       dart run tool/matrix.dart --every-module [--dart-fix] '
      '[--combinations <c> | --app <name>] [--shard <i>/<n>] <directory>',
    )
    ..writeln(
      '       dart run tool/matrix.dart --create '
      '[--without-external-steps] [--combinations <c> | --app <name>] '
      '<directory> <name> [<option of smf create>...]',
    )
    ..writeln('       dart run tool/matrix.dart --plan [--every-combination]')
    ..writeln('       dart run tool/matrix.dart --app-tests [--json]')
    ..writeln(
      '       dart run tool/matrix.dart --add-app-tests '
      '[--without-external-steps --app <name> | --app <name>] '
      '[--env-values <file>] <app> <app tests>...',
    )
    ..writeln(
      '       dart run tool/matrix.dart --ci-commands [--build] --app <name> '
      '<app>',
    )
    ..writeln(
      '<c>: pairwise (by default), 3-wise or all, the combinations of the '
      'providers that the apps with every module cover.',
    );
  exit(64);
}

/// Generates the apps with every module of [selection] in [directory] as
/// [name], with the [options] of `smf create`, and the file of the tool
/// arguments of each next to it; returns the exit code.
Future<int> _create(
  String directory,
  String name,
  List<String> options,
  EveryModuleSelection selection, {
  bool withoutExternalSteps = false,
}) async {
  final code = await createEveryModuleApps(
    smfModules,
    directory: const LocalFileSystem().directory(directory),
    name: name,
    options: options,
    apps: EveryModuleApps(
      selection: selection,
      withoutExternalSteps: withoutExternalSteps,
    ),
    env: matrixEnv,
  );
  await Future.wait<void>([stdout.flush(), stderr.flush()]);
  return code;
}

/// Adds the `MatrixAppTest`s of [directories] to the app of `smf create`
/// in the directory [app], or, with [named], to the app with every module
/// of that name that it was generated as, one of those without the modules
/// whose steps need an external service with [withoutExternalSteps], with
/// the tests of the probes of the roles of the app when the tests of
/// [directories] run them, and with the values of the file [envValues] in
/// its `.env`, if it is given; returns the exit code.
Future<int> _addAppTests(
  String app,
  List<String> directories,
  NamedEveryModuleApp? named, {
  required bool withoutExternalSteps,
  required String? envValues,
}) async {
  final appTests = (await smfAppTests()).tests;
  var tests = <MatrixAppTest>[];
  for (final directory in directories) {
    final test = appTests
        .where((test) => p.equals(test.directory, directory))
        .firstOrNull;
    if (test == null) {
      stderr.writeln(
        '$directory is the directory of no app test of this tool; '
        '--app-tests lists them.',
      );
      return 64;
    }
    tests.add(test);
  }
  MatrixApp? matrixApp;
  if (named != null) {
    final (:apps, failed: _) = await everyModuleAppsOf(
      smfModules,
      withoutExternalSteps: withoutExternalSteps,
    );
    final selected = named.select(apps, smfModules);
    if (selected.isEmpty) {
      stderr.writeln(named.problemsOf(selected).join('\n'));
      return 64;
    }
    matrixApp = selected.single;
    try {
      tests = appTestsFor(matrixApp, tests, appTests);
    } on MatrixAppTestException catch (error) {
      stderr.writeln(error.message);
      return 1;
    }
  }
  final pubspec = File(p.join(app, 'pubspec.yaml')).readAsStringSync();
  final name = (loadYaml(pubspec) as YamlMap)['name'] as String;
  final (code, output) = await addAppTestsTo(
    (
      generated: GeneratedApp(name: name, path: p.absolute(app)),
      app: matrixApp,
    ),
    tests,
    env: matrixEnv,
    releaseBuildArguments: startReleaseBuildArguments,
    envValues: envValues == null
        ? null
        : (
            path: envValues,
            // The runner of GitHub Actions takes the masks of the values as
            // commands, and hides the values in the rest of the log of the
            // job.
            mask: Platform.environment['GITHUB_ACTIONS'] == 'true',
          ),
  );
  stdout.writeln(output.trim());
  await Future.wait<void>([stdout.flush(), stderr.flush()]);
  return code;
}

/// Runs the commands of the CI of the app with every module [named], generated
/// in [directory], in a clone of it, and with [build] its build too; returns
/// the exit code.
Future<int> _ciCommands(
  NamedEveryModuleApp named,
  String directory, {
  required bool build,
}) async {
  final (:apps, failed: _) = await everyModuleAppsOf(smfModules);
  final selected = named.select(apps, smfModules);
  if (selected.isEmpty) {
    stderr.writeln(named.problemsOf(selected).join('\n'));
    return 64;
  }
  final code = await runCiOf(
    selected.single,
    directory: p.absolute(directory),
    ci: matrixCi,
    build: build,
  );
  await Future.wait<void>([stdout.flush(), stderr.flush()]);
  return code;
}

/// The package that declares the class of each of [modules], such as
/// smf_home_flutter for home.
Map<ModuleId, String> _packagesOf(List<SmfModule> modules) => {
      for (final module in modules)
        module.descriptor.id:
            (reflectClass(module.runtimeType).owner! as LibraryMirror)
                .uri
                .pathSegments
                .first,
    };
