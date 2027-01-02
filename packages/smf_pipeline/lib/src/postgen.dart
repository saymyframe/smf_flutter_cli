import 'package:file/file.dart';
import 'package:smf_contracts/core.dart';
import 'package:smf_pipeline/src/collector.dart';
import 'package:smf_pipeline/src/environment.dart';
import 'package:smf_pipeline/src/errors.dart';
import 'package:smf_pipeline/src/identity.dart';
import 'package:smf_pipeline/src/move.dart';
import 'package:smf_pipeline/src/order.dart';
import 'package:smf_pipeline/src/preflight.dart';
import 'package:smf_pipeline/src/shell.dart';
import 'package:smf_pipeline/src/steps.dart';
import 'package:smf_pipeline/src/swift_package_fetch.dart';
import 'package:yaml/yaml.dart';

/// A post-generation step that did not run or did not succeed, with the
/// command to run later, and the notice of the step, if it has one.
final class SkippedStep {
  /// Creates the record of the step [description], which is not done
  /// because of [reason].
  const SkippedStep(
    this.description,
    this.command,
    this.reason, {
    this.failed = false,
    this.notice,
    this.after,
  });

  /// What the step does.
  final String description;

  /// The command, as the user runs it in the directory of the app.
  final String command;

  /// Why it is not done, as a phrase such as `the run skips external setup`
  /// or `it exited with code 1`, followed by the checks that the step needs
  /// and that have not passed, such as `, and Firebase CLI is missing`.
  final String reason;

  /// Whether the step could not run or failed, rather than being left for
  /// later by the options of the run, by the user, or with the step that it
  /// continues (see [PostGenStep.followUpOf]), whose record tells why that
  /// one is not done.
  final bool failed;

  /// What the user has to know before running the [command] and the
  /// [description] does not tell, which goes after the command, or `null`
  /// if the step has no notice (see [PostGenStep.notice]).
  final String? notice;

  /// The record of the step that this one continues and was left for later
  /// with, or `null` if it is not done for a reason of its own. The [reason]
  /// names that step by its description; a report that lists both may refer
  /// to it in another way, such as by its place in the list.
  final SkippedStep? after;

  @override
  String toString() => '$description: $command ($reason)';
}

/// The arguments of `dart` that generate code in the app.
///
/// `build_runner` compiles its builders into a program that it runs. By
/// default it compiles them ahead of time, which pays off only over many
/// builds, and runs the result as machine code from the directory of the
/// app, which a temporary directory mounted without execution, as `/tmp`
/// often is on hardened Linux machines, forbids. The pipeline builds once,
/// so it asks for the Dart VM's compiler instead.
const codegenArguments = ['run', 'build_runner', 'build', '--force-jit'];

/// The codes of the diagnostics that the import cleanup fixes.
///
/// A template may import a library that only some of its branches use, and
/// a fragment may import a library that its file imports anyway. `dart fix`
/// cleans the imports of a file only when it makes no other fix in the file
/// in the same run, so the cleanup runs alone, after the full `dart fix`.
/// That run may import a library twice itself, where a fix moves code from
/// a deprecated library to a package: the `dart fix` of Flutter 3.50, which
/// deprecates Flutter's material library, imports `package:material_ui`
/// once in place of that library and once more for a deprecated name that
/// the new library declares too. SMF's own code ignores that deprecation
/// and keeps the library, so this happens only to a file that does not,
/// such as one of a module outside the CLI. Such a fix also adds the new
/// package to the pubspec, and the cleanup sees the second import only once
/// the app has the package, so the packages are got again before it.
const importCleanupCodes = [
  'duplicate_import',
  'unnecessary_import',
  'unused_import',
];

/// Stage 9 of the pipeline: runs the commands that finish the app in
/// [directory], the temporary directory it was rendered into:
/// 1. `flutter pub get`;
/// 2. `dart run build_runner build`, once, if [codegen] has requests, and
///    checks that it generated the outputs they name; see
///    [codegenArguments];
/// 3. the post-generation [steps] of the modules, in their order, each
///    with the steps that continue it right after it (see
///    [PostGenStep.followUpOf] and [bindSteps]);
/// 4. `dart fix --apply` for everything, unless [fullDartFix] is `false`,
///    and `flutter pub get` again when that changed the pubspec;
/// 5. `dart fix --apply` for the imports only; see [importCleanupCodes];
/// 6. `dart format` of the code of the app; see [formatPaths].
///
/// A step that needs a terminal in a run that cannot ask the user, or
/// external setup in a run that skips it, does not run, and neither does a
/// step with a notice (see [PostGenStep.notice]) in a run that cannot ask;
/// the pipeline checked before that such a step is skippable. Nor does a
/// step that [PostGenStep.needs] a check which has not passed among
/// [checks], the results of stage 6, and the user is not asked about it. In
/// an interactive run the user may also leave a skippable step for later,
/// but for a step that continues another, which is part of that step,
/// unless it has a notice: the question about a step with a notice has the
/// notice, and comes once the step that it continues succeeded. A skippable
/// step whose tool is missing, or that fails, is left for later too; a
/// failure is reported with the output of the command. The steps that
/// continue a step that is not done, such as one that the user left for
/// later, are left for later after it, without a question. Returns the
/// steps that are not done, with their commands for later and their
/// notices, in the order they would run.
///
/// Throws a [GenerationFailedException] when `pub get`, code generation or
/// a step that is not skippable fails or cannot run, unless it continues a
/// step that is not done, an [SmfUsageException] when `pub get` fails since
/// the app depends on a package of its own name, which the app cannot have
/// (see [AppNames.dependedOn]), and an
/// [SmfCancelledException] when the user cancels the run. `dart fix` and
/// `dart format` only warn when they fail, since the app is complete
/// without them.
Future<List<SkippedStep>> runPostGen({
  required String directory,
  required PipelineEnvironment environment,
  required List<Collected> steps,
  List<Collected> codegen = const [],
  List<CheckResult> checks = const [],
  bool fullDartFix = true,
}) async {
  final commands = _Commands(environment, directory);

  const getPackages = ['pub', 'get'];
  final packages = await commands.run(
    'Getting the packages of the app',
    const ToolRef('flutter'),
    getPackages,
  );
  if (packages != null) {
    throw await _namedLikeDependency(environment, directory, packages.detail) ??
        GenerationFailedException(
          '${commands.display(const ToolRef('flutter'), getPackages)} '
          'failed: ${packages.detail}',
        );
  }
  if (codegen.isNotEmpty) {
    await commands.require(
      'Generating code with build_runner',
      const ToolRef('dart'),
      codegenArguments,
    );
    final fileSystem = environment.fileSystem;
    for (final collected in codegen) {
      final request = collected.contribution as CodegenRequest;
      for (final output in request.outputs) {
        final path = fileSystem.path.joinAll([directory, ...output.split('/')]);
        if (!fileSystem.file(path).existsSync()) {
          throw GenerationFailedException(
            'build_runner did not generate $output, which '
            '${collected.origin} named as an output of its code generation.',
          );
        }
      }
    }
  }

  final moduleSteps = _ModuleSteps(commands, checks);
  for (final step in bindSteps(steps)) {
    await moduleSteps.run(step);
  }

  if (fullDartFix) {
    final fileSystem = environment.fileSystem;
    final pubspec = fileSystem.file(
      fileSystem.path.join(directory, 'pubspec.yaml'),
    );
    String? textOf() =>
        pubspec.existsSync() ? pubspec.readAsStringSync() : null;
    final before = textOf();
    await commands.tryRun(
      'Applying dart fix',
      const ToolRef('dart'),
      const ['fix', '--apply'],
    );
    // A package that dart fix added to the pubspec, such as material_ui of
    // Flutter 3.50, has to be in the app before the cleanup can resolve,
    // and so see, the imports of it (see [importCleanupCodes]).
    if (textOf() != before) {
      await commands.tryRun(
        'Getting the packages that dart fix added',
        const ToolRef('flutter'),
        const ['pub', 'get'],
      );
    }
  }
  await commands.tryRun(
    'Cleaning up the imports',
    const ToolRef('dart'),
    ['fix', '--apply', '--code=${importCleanupCodes.join(',')}'],
  );
  final paths = formatPaths(environment.fileSystem, directory);
  if (paths.isNotEmpty) {
    await commands.tryRun(
      'Formatting the code',
      const ToolRef('dart'),
      ['format', ...paths],
    );
  }
  return moduleSteps.skipped;
}

/// What stage 9 formats in the app in [directory]: its top-level
/// directories and Dart files, by name, but for those whose name starts
/// with a dot, which `dart format .` leaves out too, and the files of the
/// Flutter tools ([flutterToolFiles]).
///
/// Not `.`, which formats `build/` too. On macOS, `flutter pub get` copies
/// into `build/ios/SourcePackages` the plugins whose Swift package depends
/// on another plugin, with their examples, such as `google_mobile_ads`. The
/// `dart format` of Flutter 3.44.0 stops at such an example, whose analysis
/// options include a file that the copy lacks, and a later one formats the
/// copy.
List<String> formatPaths(FileSystem fileSystem, String directory) {
  final root = fileSystem.directory(directory);
  if (!root.existsSync()) return const [];
  return [
    for (final entity in root.listSync(followLinks: false))
      if (fileSystem.path.basename(entity.path) case final name
          when !name.startsWith('.') &&
              !flutterToolFiles.contains(name) &&
              (entity is Directory || name.endsWith('.dart')))
        name,
  ]..sort();
}

/// The usage error of the app in [directory], whose `pub get` failed with
/// [output], if it failed since the app depends on a package of its own
/// name, or `null`.
///
/// Pub ends such a failure with a line such as `So, because clock is
/// 1.0.0+1, version solving failed.`, which may have more between
/// `because` and the name of the app, and names the dependency of the app
/// that brings the package as in `Because clock depends on flutter_test`.
/// The name of the app is the one of its `pubspec.yaml`, which pub read.
Future<SmfUsageException?> _namedLikeDependency(
  PipelineEnvironment environment,
  String directory,
  String output,
) async {
  final fileSystem = environment.fileSystem;
  final String app;
  try {
    final yaml = loadYaml(
      await fileSystem
          .file(fileSystem.path.join(directory, 'pubspec.yaml'))
          .readAsString(),
    );
    if (yaml case {'name': final String name}) {
      app = name;
    } else {
      return null;
    }
  } on FileSystemException {
    return null;
  } on YamlException {
    return null;
  }
  final name = RegExp.escape(app);
  if (!RegExp('\\b$name is [^\\s,]+, version solving failed')
      .hasMatch(output)) {
    return null;
  }
  final through = RegExp('[Bb]ecause $name depends on ([a-z][a-z0-9_]*)')
      .firstMatch(output)
      ?.group(1);
  return AppNames.dependedOn(app, through: through);
}

/// Runs the post-generation steps of the modules, each with the steps that
/// continue it, and records those that are not done.
final class _ModuleSteps {
  _ModuleSteps(this._commands, this._checks);

  final _Commands _commands;

  /// The results of the preflight checks.
  final List<CheckResult> _checks;

  /// The steps that are not done, in the order they would run.
  final List<SkippedStep> skipped = [];

  PipelineEnvironment get _environment => _commands._environment;

  /// Runs [bound], then the steps that continue it once it succeeded, or
  /// records it and them as not done. The user is not asked about a
  /// [followUp], which is part of the step it continues, unless it has a
  /// notice.
  Future<void> run(BoundStep bound, {bool followUp = false}) async {
    final BoundStep(:step, :origin) = bound;
    final environment = _environment;
    final resolved = await _commands.resolve(step.tool, step.arguments);
    final command = _commands.display(step.tool, step.arguments, resolved);
    final description = step.description ?? command;
    var (:reason, :failed) = await _whyNotNow(
      step,
      origin,
      resolved,
      command: command,
      followUp: followUp,
    );
    if (reason == null) {
      final failure = await _commands.runResolved(
        description,
        resolved!,
        interactive: step.interactive,
      );
      if (failure == null) {
        for (final next in bound.followUps) {
          await run(next, followUp: true);
        }
        return;
      }
      if (!step.skippable) {
        throw GenerationFailedException(
          'The step "$description" of $origin failed: ${failure.detail}',
        );
      }
      environment.logger.warn(
        'The step "$description" failed: ${failure.detail}',
      );
      reason = failure.reason;
      failed = true;
    }
    final record = SkippedStep(
      description,
      command,
      reason,
      failed: failed,
      notice: step.notice,
    );
    skipped.add(record);
    await _leaveFollowUps(bound, record);
  }

  /// Why [step] of [origin], whose tool is [resolved] and whose [command]
  /// the user would run, does not run now, and whether that is a failure;
  /// no reason if it runs. In an interactive run, the user is asked about a
  /// skippable step that is not a [followUp] of another, and about a step
  /// with a notice, which a run that cannot ask leaves for later.
  ///
  /// Throws a [GenerationFailedException] if a step that is not skippable
  /// cannot run.
  Future<({String? reason, bool failed})> _whyNotNow(
    PostGenStep step,
    ContributionOrigin origin,
    ResolvedTool? resolved, {
    required String command,
    required bool followUp,
  }) async {
    final unmet = _unmetNeeds(step, origin, _checks);
    if (_leftForLater(step) case final reason?) {
      // The reason names the checks that have not passed too, since the
      // step needs them when the user runs it later.
      return (
        reason: unmet.isEmpty ? reason : '$reason, and ${_unmetReason(unmet)}',
        failed: false,
      );
    }
    if (_whyCannotRun(step, origin, resolved, unmet, command: command)
        case final reason?) {
      return (reason: reason, failed: true);
    }
    // A step that continues another is part of that step, so only its
    // notice makes a question of its own.
    final asked = step.notice != null || (!followUp && step.skippable);
    if (asked &&
        _environment.interactive &&
        !await _confirmRun(step, origin, command)) {
      return (reason: 'you chose to run it later', failed: false);
    }
    return (reason: null, failed: false);
  }

  /// Why the run leaves [step] for later whether it can run or not, or
  /// `null`: a run that skips external setup leaves a step that needs it,
  /// and a run that cannot ask the user leaves a step that talks to the
  /// user or has a notice.
  String? _leftForLater(PostGenStep step) {
    final environment = _environment;
    if (step.external && environment.skipExternalSetup) {
      return 'the run skips external setup';
    }
    if ((step.interactive || step.notice != null) && !environment.interactive) {
      return 'the run cannot ask the user';
    }
    return null;
  }

  /// Why [step] of [origin], whose tool is [resolved] and whose [command]
  /// the user would run, cannot run, or `null` if it can: [unmet] has the
  /// checks that it needs and that have not passed.
  ///
  /// Throws a [GenerationFailedException] if a step that is not skippable
  /// cannot run.
  String? _whyCannotRun(
    PostGenStep step,
    ContributionOrigin origin,
    ResolvedTool? resolved,
    List<CheckResult> unmet, {
    required String command,
  }) {
    final String reason;
    if (unmet.isNotEmpty) {
      reason = _unmetReason(unmet);
    } else if (resolved == null) {
      reason = '${step.tool.executable} was not found';
    } else {
      return null;
    }
    if (!step.skippable) {
      throw GenerationFailedException(
        'The step "${step.description ?? command}" of $origin cannot run, '
        'because $reason.',
      );
    }
    return reason;
  }

  /// Asks the user whether to run [step] of [origin], whose [command] the
  /// user would run, now, with the notice of the step after what it does.
  Future<bool> _confirmRun(
    PostGenStep step,
    ContributionOrigin origin,
    String command,
  ) {
    final description = step.description;
    final notice = step.notice;
    return _environment.prompter.confirm(
      '${description == null ? command : '$description ($command)'}'
      ', for $origin. ${notice == null ? '' : '$notice '}Run it now?',
      defaultValue: true,
    );
  }

  /// Records the steps that continue [bound], the step of the record
  /// [notDone], as not done either, each with its notice and before the
  /// steps that continue it in turn.
  Future<void> _leaveFollowUps(BoundStep bound, SkippedStep notDone) async {
    for (final followUp in bound.followUps) {
      final next = followUp.step;
      final resolved = await _commands.resolve(next.tool, next.arguments);
      final command = _commands.display(next.tool, next.arguments, resolved);
      final record = SkippedStep(
        next.description ?? command,
        command,
        'it runs after "${notDone.description}", which is not done',
        notice: next.notice,
        after: notDone,
      );
      skipped.add(record);
      await _leaveFollowUps(followUp, record);
    }
  }
}

/// The checks among [checks] that [step] of [origin] needs and that have
/// not passed, in the order of [PostGenStep.needs]. A check that did not
/// run, since its [Preflight] does not apply, is not among them.
List<CheckResult> _unmetNeeds(
  PostGenStep step,
  ContributionOrigin origin,
  List<CheckResult> checks,
) {
  final contributor = contributorName(origin);
  return [
    for (final id in step.needs)
      for (final result in checks)
        if (!result.passed &&
            result.planned.check.id == id &&
            contributorName(result.planned.origin) == contributor)
          result,
  ];
}

/// Why a step that needs the checks of [unmet] does not run, such as
/// `Firebase CLI and Firebase login are missing`, or `FlutterFire CLI 1.4.1
/// or a later 1.x is needed, but flutterfire_cli 1.4.0 is active` for a check
/// that found something else (see [PreflightMissing.found]).
String _unmetReason(List<CheckResult> unmet) {
  String and(List<String> names) => names.length == 1
      ? names.single
      : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
  final missing = [
    for (final result in unmet)
      if (result.status case PreflightMissing(found: null))
        result.planned.check.description,
  ];
  final other = [
    for (final result in unmet)
      if (result.status case PreflightMissing(:final found?))
        '${result.planned.check.description} is needed, but $found',
  ];
  final unchecked = [
    for (final result in unmet)
      if (result.status is PreflightFailed) result.planned.check.description,
  ];
  return [
    if (missing.isNotEmpty)
      '${and(missing)} ${missing.length == 1 ? 'is' : 'are'} missing',
    ...other,
    if (unchecked.isNotEmpty) '${and(unchecked)} could not be checked',
  ].join(', and ');
}

/// Runs `flutter pub get` in [directory], the app in its final place, so
/// Flutter writes its files with the right paths; see `flutterToolFiles`.
/// Then stops the fetch of Swift packages that the command may leave running,
/// since the next `flutter` command in the app could fail on it; see
/// [stopSwiftPackageFetches].
///
/// It only warns if the command fails or the user interrupts it, since the
/// app is complete and the next `flutter` command in it runs it again.
Future<void> getPackagesInPlace(
  PipelineEnvironment environment,
  String directory,
) async {
  try {
    await _Commands(environment, directory).tryRun(
      'Getting the packages of the app in its directory',
      const ToolRef('flutter'),
      const ['pub', 'get'],
    );
    await stopSwiftPackageFetches(environment, directory);
  } on SmfCancelledException {
    environment.logger.warn(
      'The app is complete, but getting its packages was interrupted; run '
      '"flutter pub get" in it.',
    );
  }
}

/// What `flutter` writes while it waits for another `flutter` command, such
/// as one of an IDE, which may take long.
const _startupLock =
    'Waiting for another flutter command to release the startup lock';

/// Why a command failed: the [reason] for a summary, such as `it exited
/// with code 1`, and the [detail] with the end of its output.
final class _Failure {
  const _Failure(this.reason, [String? detail]) : detail = detail ?? reason;

  final String reason;
  final String detail;
}

/// Runs commands of the Flutter SDK and of the modules in the directory of
/// the app, with progress.
final class _Commands {
  _Commands(this._environment, this._directory);

  final PipelineEnvironment _environment;
  final String _directory;

  /// [tool] with [arguments] ready to run, or `null` if its executable is
  /// missing.
  Future<ResolvedTool?> resolve(ToolRef tool, List<String> arguments) async {
    try {
      return await _environment.resolveTool(tool, arguments);
    } on ToolNotFoundException {
      return null;
    }
  }

  /// [tool] with [arguments] as the user types it in the app: the
  /// executable by its name, or by its path when the tool names it by path
  /// or was installed during the run, so it may be missing from the user's
  /// `PATH`; then the arguments, quoted for the user's shell.
  String display(
    ToolRef tool,
    List<String> arguments, [
    ResolvedTool? resolved,
  ]) {
    final context = _environment.fileSystem.path;
    final executable = switch (resolved?.executable) {
      final path? when _environment.binDirs.contains(context.dirname(path)) =>
        path,
      _ when context.isAbsolute(tool.executable) => tool.executable,
      _ => context.basename(tool.executable),
    };
    final system = _environment.operatingSystem;
    return [executable, ...tool.argumentsFor(arguments)]
        .map((argument) => shellQuoted(argument, system))
        .join(' ');
  }

  /// Runs [resolved], the command of [description], and returns `null` if it
  /// succeeded, or why it failed.
  ///
  /// With [interactive], the command gets the terminal. The runner of the
  /// host decides how to start a batch file on Windows.
  Future<_Failure?> runResolved(
    String description,
    ResolvedTool resolved, {
    bool interactive = false,
  }) async {
    final logger = _environment.logger
      ..detail(
        'Running ${[resolved.executable, ...resolved.arguments].join(' ')} '
        'in $_directory',
      );
    if (interactive) return _runInteractive(description, resolved);
    final runner = _environment.processRunner;
    final progress = logger.progress(description);
    var waiting = false;
    final SmfProcessResult result;
    try {
      result = await runner.run(
        resolved.executable,
        resolved.arguments,
        workingDirectory: _directory,
        environment: resolved.environment,
        onOutput: (line) {
          // Any other line means that flutter has moved on.
          final locked = line.contains(_startupLock);
          if (locked == waiting) return;
          waiting = locked;
          progress.update(
            locked
                ? 'Waiting for another flutter command to finish'
                : description,
          );
        },
      );
    } on SmfCancelledException {
      progress.fail(description);
      rethrow;
    } on Object catch (error) {
      progress.fail(description);
      return _Failure('it could not start', 'it could not start: $error');
    }
    final streams = [result.stderr.trim(), result.stdout.trim()]
      ..removeWhere((text) => text.isEmpty);
    // After the progress, which a terminal redraws on its line.
    if (result.succeeded) {
      progress.complete(description);
    } else {
      progress.fail(description);
    }
    if (streams.isNotEmpty) logger.detail(streams.join('\n'));
    if (result.succeeded) return null;
    final reason = _exitReason(
      result.exitCode,
      _environment.operatingSystem,
    );
    return streams.isEmpty
        ? _Failure(reason)
        : _Failure(reason, '$reason:\n${streams.map(_tail).join('\n')}');
  }

  /// Runs [resolved], the command of [description], with the terminal, and
  /// returns `null` if it succeeded, or why it failed.
  Future<_Failure?> _runInteractive(
    String description,
    ResolvedTool resolved,
  ) async {
    _environment.logger.info('$description…');
    final int code;
    try {
      code = await _environment.processRunner.runInteractive(
        resolved.executable,
        resolved.arguments,
        workingDirectory: _directory,
        environment: resolved.environment,
      );
    } on SmfCancelledException {
      rethrow;
    } on Object catch (error) {
      return _Failure('it could not start', 'it could not start: $error');
    }
    return code == 0
        ? null
        : _Failure(_exitReason(code, _environment.operatingSystem));
  }

  /// Runs [tool] with [arguments], the command of [description], and
  /// returns `null` if it succeeded, or why it failed.
  ///
  /// [tool] is `flutter` or `dart` of the Flutter SDK, which the preflight
  /// checks found before anything was generated.
  Future<_Failure?> run(
    String description,
    ToolRef tool,
    List<String> arguments,
  ) async =>
      runResolved(description, await _environment.resolveTool(tool, arguments));

  /// Runs [tool] and throws a [GenerationFailedException] if it fails.
  Future<void> require(
    String description,
    ToolRef tool,
    List<String> arguments,
  ) async {
    final failure = await run(description, tool, arguments);
    if (failure == null) return;
    throw GenerationFailedException(
      '${display(tool, arguments)} failed: ${failure.detail}',
    );
  }

  /// Runs [tool] and warns if it fails.
  Future<void> tryRun(
    String description,
    ToolRef tool,
    List<String> arguments,
  ) async {
    final failure = await run(description, tool, arguments);
    if (failure == null) return;
    _environment.logger.warn(
      '${display(tool, arguments)} failed, so run it in the app yourself: '
      '${failure.detail}',
    );
  }
}

/// Why a command that ended with [code] on [system] failed. Outside
/// Windows, a negative code is the signal that stopped the command, as
/// `dart:io` reports it; on Windows, it is an exit code with the highest bit
/// set, such as that of a status code.
String _exitReason(int code, HostOperatingSystem system) =>
    code < 0 && system != HostOperatingSystem.windows
        ? 'it was stopped by signal ${-code}'
        : 'it exited with code $code';

/// The last lines of [output], which say what went wrong. Both streams of a
/// command count: tools such as `build_runner` report their errors on the
/// standard output.
String _tail(String output) {
  final lines = output.split('\n');
  return lines.length <= 20
      ? output
      : ['…', ...lines.sublist(lines.length - 20)].join('\n');
}
