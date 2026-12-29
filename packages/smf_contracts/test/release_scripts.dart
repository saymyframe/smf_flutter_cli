// The scripts of a release, which the template of the CI role gives every app
// with the role, for the tests that run them as a job of CI does: as a process,
// in the directory of an app, with the secrets as variables, against a fake
// store on this machine.
import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

/// The `skip` of the tests of the scripts that sign in.
final Object needsOpenssl = Platform.isWindows
    ? 'The scripts give openssl the key through /dev/stdin, which Windows does '
        'not have.'
    : false;

/// The `skip` of the tests of who may read a file.
final Object needsModes =
    Platform.isWindows ? 'Windows has no mode of a file.' : false;

/// The scripts in one program, which each test starts in place of the `dart`
/// command of the role. It sends every request to the fake on `FAKE_PORT`
/// instead of its host, refuses one that is not for https, skips the pauses
/// between two attempts, and waits for an answer no longer than two seconds. It
/// adds the seconds of each pause and each limit that a script asks for to the
/// file `FAKE_TIMERS`.
const _program = '''
import 'dart:async';
import 'dart:io';

import '${CiRole.checkReleaseFile}' as check;
import '${CiRole.uploadToGooglePlayFile}' as upload_to_google_play;
import '${CiRole.uploadToTestFlightFile}' as upload_to_testflight;
import '${CiRole.writeUploadKeyFile}' as write_key;

Future<void> main(List<String> arguments) async {
  final [script, ...rest] = arguments;
  await runZoned(
    () => HttpOverrides.runWithHttpOverrides(
      () => switch (script) {
        '${CiRole.checkReleaseFile}' => check.main(rest),
        '${CiRole.uploadToGooglePlayFile}' => upload_to_google_play.main(),
        '${CiRole.uploadToTestFlightFile}' => upload_to_testflight.main(),
        '${CiRole.writeUploadKeyFile}' => write_key.main(),
        _ => throw ArgumentError(script),
      },
      _ToFake(),
    ),
    zoneSpecification: ZoneSpecification(
      createTimer: (self, parent, zone, duration, run) {
        File(Platform.environment['FAKE_TIMERS']!).writeAsStringSync(
          '\${duration.inSeconds}\\n',
          mode: FileMode.append,
        );
        return parent.createTimer(
          zone,
          switch (duration.inSeconds) {
            5 || 15 || 45 => Duration.zero,
            >= 60 => const Duration(seconds: 2),
            _ => duration,
          },
          run,
        );
      },
    ),
  );
}

final class _ToFake extends HttpOverrides {
  final int _port = int.parse(Platform.environment['FAKE_PORT']!);

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (url, _, _) {
          if (!url.isScheme('https')) throw StateError('Not https: \$url');
          return Socket.startConnect(InternetAddress.loopbackIPv4, _port);
        };
}
''';

/// The result of a script: what it printed, what it added to the summary of the
/// run, and the seconds of each pause and each limit that it asked for.
typedef ReleaseRun = ({
  int exitCode,
  String output,
  String errors,
  String summary,
  List<int> timers,
});

/// The scripts of a release, ready to run.
final class ReleaseScripts {
  ReleaseScripts._(this._compiled);

  /// The path of the compiled [_program].
  final String _compiled;

  /// Writes [files], those of the template of the CI role, into [root], and
  /// compiles the scripts.
  static Future<ReleaseScripts> compile(
    Map<String, String> files,
    Directory root,
  ) async {
    final all = {...files, 'program.dart': _program};
    for (final MapEntry(key: path, value: text) in all.entries) {
      File('${root.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(text);
    }
    final compiled = '${root.path}/program.dill';
    final result = await Process.run(Platform.resolvedExecutable, [
      'compile',
      'kernel',
      '--output=$compiled',
      '${root.path}/program.dart',
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return ReleaseScripts._(compiled);
  }

  /// Starts [command], one of the role, in [app], and sends its requests to
  /// [port]. Of [values], those of the developer, only the variables that
  /// [command] names reach it, as a host gives them. [environment] comes on
  /// top. Its temporary directory is inside [app].
  Future<Process> start(
    CiCommand command, {
    required Directory app,
    required int port,
    required Map<String, String> values,
    Map<String, String> environment = const {},
  }) {
    for (final file in [_summaryIn(app), _timersIn(app)]) {
      if (file.existsSync()) file.deleteSync();
    }
    final temporary = Directory('${app.path}/tmp')..createSync();
    final named = {for (final variable in command.variables) variable.name};
    return Process.start(
      Platform.resolvedExecutable,
      [_compiled, ...command.command.split(' ').skip(1)],
      workingDirectory: app.path,
      environment: {
        for (final MapEntry(key: name, :value) in values.entries)
          name: named.contains(name) ? value : '',
        CiRole.releaseSummaryVariable: _summaryIn(app).path,
        'FAKE_PORT': '$port',
        'FAKE_TIMERS': _timersIn(app).path,
        'TMPDIR': temporary.path,
        ...environment,
      },
    );
  }

  /// The result of [process], which [start] started in [app], once it ends.
  Future<ReleaseRun> resultOf(Process process, {required Directory app}) async {
    final [output, errors] = await Future.wait([
      for (final stream in [process.stdout, process.stderr])
        stream.transform(systemEncoding.decoder).join(),
    ]);
    final summary = _summaryIn(app);
    final timers = _timersIn(app);
    final run = (
      exitCode: await process.exitCode,
      output: output,
      errors: errors,
      summary: summary.existsSync() ? summary.readAsStringSync() : '',
      timers: [
        if (timers.existsSync()) ...timers.readAsLinesSync().map(int.parse),
      ],
    );
    // Whatever the summary tells is in the log too, for a host without one.
    for (final paragraph in run.summary.trim().split('\n\n')) {
      expect('${run.output}\n${run.errors}', contains(paragraph));
    }
    return run;
  }

  static File _summaryIn(Directory app) => File('${app.path}/summary.md');

  static File _timersIn(Directory app) => File('${app.path}/timers');
}

/// Fails when [text] has one of the [secrets], or a line of one.
void expectNoneOf(Iterable<String> secrets, String text) {
  for (final secret in secrets) {
    for (final part in {secret.trim(), ...secret.split(RegExp(r'[\r\n]+'))}) {
      // A line such as a single brace is in many texts.
      if (part.trim().length < 8) continue;
      expect(text.contains(part.trim()), isFalse, reason: 'A secret: $part');
    }
  }
}

/// What the check of a release tells below [title], a line for each item, or
/// nothing without it.
List<String> listOf(ReleaseRun run, String title) {
  final parts = '${run.output}${run.errors}'.trim().split('\n\n');
  final at = parts.indexOf(title);
  return at == -1 ? const [] : parts[at + 1].split('\n');
}

/// What the check of a release tells the developer to look at, and never fails
/// for.
List<String> notesOf(ReleaseRun run) =>
    listOf(run, 'Look at this before the release goes on:');

/// The first list of the errors of [run]: a line for each problem.
List<String> problemsOf(ReleaseRun run) =>
    run.errors.split('\n\n')[1].split('\n');
