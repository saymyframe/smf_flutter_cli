import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_pipeline/src/swift_package_fetch.dart';
import 'package:test/test.dart';

import 'support.dart';

/// Where Xcode is.
const _developer = '/Applications/Xcode.app/Contents/Developer/usr/bin';

/// The line of `ps` of a fetch [pid] into the build directory of [app].
String _fetch(int pid, String app, {String platform = 'ios'}) =>
    '  $pid     1 $_developer/xcodebuild -clonedSourcePackagesDirPath '
    '$app/build/$platform/SourcePackages -resolvePackageDependencies';

/// What a process runner throws for a command that cannot start.
final class _CannotStart implements Exception {
  const _CannotStart();
}

void main() {
  late RecordingRunner runner;
  late FakeHost host;

  /// The processes that `ps` lists, by id: each line of `ps` as it lists
  /// them. A process leaves the list once [ends] says that a signal ended
  /// it.
  late Map<int, String> processes;

  /// Whether a signal ends a process.
  late bool Function(String signal, int pid) ends;

  /// What `kill` exits with.
  late int killCode;

  PipelineEnvironment environmentOf({
    HostOperatingSystem operatingSystem = HostOperatingSystem.macos,
    List<String> tools = const ['ps', 'kill'],
  }) {
    host = FakeHost(
      processRunner: runner,
      operatingSystem: operatingSystem,
      environment: {'PATH': '/bin'},
    );
    for (final tool in tools) {
      host.fileSystem.file('/bin/$tool').createSync(recursive: true);
    }
    // macOS keeps temporary directories below /var, a link to /private/var.
    host.fileSystem.directory('/private/var/folders/t').createSync(
          recursive: true,
        );
    host.fileSystem.link('/var').createSync('/private/var');
    host.fileSystem
        .directory('/var/folders/t/smf_create_a/my_app')
        .createSync(recursive: true);
    return host.environment();
  }

  setUp(() {
    processes = {
      1: '    1     0 /sbin/launchd',
      // As xcodebuild names the directory: from its working directory,
      // without the link.
      500: _fetch(500, '/private/var/folders/t/smf_create_a/my_app'),
      501: '  501   500 /usr/bin/git fetch origin',
      502: '  502   501 /usr/bin/git-remote-https origin',
      // A fetch of another app, and one of an app whose name starts with
      // the name of the app.
      600: _fetch(600, '/work/other_app'),
      700: _fetch(700, '/private/var/folders/t/smf_create_a/my_app2'),
    };
    ends = (signal, pid) => signal == 'TERM';
    killCode = 0;
    runner = RecordingRunner(
      onRun: (call) {
        if (call.executable == '/bin/kill') {
          final signal = call.arguments.first.substring(1);
          for (final pid in call.arguments.skip(1).map(int.parse)) {
            if (ends(signal, pid)) {
              processes.remove(pid);
              // xcodebuild ends what it started once it gets SIGTERM.
              if (pid == 500 && signal == 'TERM') {
                processes
                  ..remove(501)
                  ..remove(502);
              }
            }
          }
          return SmfProcessResult(exitCode: killCode);
        }
        return SmfProcessResult(
          exitCode: 0,
          stdout: '${processes.values.join('\n')}\n',
        );
      },
    );
  });

  const listing = 'ps -A -ww -o pid= -o ppid= -o command=';

  test(
      'stops the fetch of the app with SIGTERM, which ends what it started, '
      'and leaves the fetches of other apps', () async {
    await stopSwiftPackageFetches(
      environmentOf(),
      '/var/folders/t/smf_create_a/my_app',
    );

    expect(runner.lines, [listing, 'kill -TERM 500', listing]);
    expect(processes.keys, [1, 600, 700]);
    expect(
      host.logger.details.single,
      'Stopping the fetch of Swift packages that Flutter left running in '
      '/var/folders/t/smf_create_a/my_app: 500',
    );
  });

  test('finds the fetch by the path as given too, also of macOS apps',
      () async {
    processes
      ..remove(500)
      ..[800] = _fetch(
        800,
        '/var/folders/t/smf_create_a/my_app',
        platform: 'macos',
      );

    await stopSwiftPackageFetches(
      environmentOf(),
      '/var/folders/t/smf_create_a/my_app',
    );

    expect(runner.lines, [listing, 'kill -TERM 800', listing]);
  });

  test(
      'finds the fetch of an app whose path has other letters than those of '
      'ASCII, which ps of macOS escapes unless the locale is one of UTF-8',
      () async {
    const app = '/work/застосунки/my_app';
    final environment = environmentOf();
    host.fileSystem.directory(app).createSync(recursive: true);
    processes[900] = _fetch(900, app);
    final answer = runner.onRun!;
    runner.onRun = (call) {
      final result = answer(call);
      // As with LC_ALL=C, such as in a shell of a server.
      if (call.environment['LC_ALL'] == 'en_US.UTF-8') return result;
      return SmfProcessResult(
        exitCode: result.exitCode,
        stdout: result.stdout.replaceAll('застосунки', 'M-PM-7M-PM-0'),
      );
    };

    await stopSwiftPackageFetches(environment, app);

    expect(runner.lines, [listing, 'kill -TERM 900', listing]);
  });

  test('waits for the fetch to end once it got SIGTERM', () async {
    var looks = 0;
    final listed = runner.onRun!;
    runner.onRun = (call) {
      // The fetch takes a moment to end.
      if (call.executable == '/bin/ps' && ++looks == 2) {
        return SmfProcessResult(
          exitCode: 0,
          stdout: _fetch(500, '/private/var/folders/t/smf_create_a/my_app'),
        );
      }
      return listed(call);
    };

    await stopSwiftPackageFetches(
      environmentOf(),
      '/var/folders/t/smf_create_a/my_app',
    );

    expect(runner.lines, [listing, 'kill -TERM 500', listing, listing]);
  });

  test(
      'sends SIGKILL to the fetch and to what it started when they still run '
      'after the grace', () async {
    ends = (signal, pid) => signal == 'KILL' && pid != 501;

    await stopSwiftPackageFetches(
      environmentOf(),
      '/var/folders/t/smf_create_a/my_app',
      grace: Duration.zero,
    );

    expect(runner.lines, [
      listing,
      'kill -TERM 500',
      listing,
      'kill -KILL 500 501 502',
      listing,
      // 501 does not end, and the wait for it ends after 2 seconds.
      ...List.filled(runner.lines.length - 5, listing),
    ]);
    expect(runner.lines.length, greaterThan(5));
    expect(processes.keys, [1, 501, 600, 700]);
  });

  test('a process that ended before the signal is no failure of kill',
      () async {
    killCode = 1;

    await stopSwiftPackageFetches(
      environmentOf(),
      '/var/folders/t/smf_create_a/my_app',
    );

    expect(runner.lines, [listing, 'kill -TERM 500', listing]);
  });

  test('gives up when kill fails', () async {
    killCode = 2;
    ends = (signal, pid) => false;

    await stopSwiftPackageFetches(
      environmentOf(),
      '/var/folders/t/smf_create_a/my_app',
    );
    expect(runner.lines, [listing, 'kill -TERM 500']);

    runner.calls.clear();
    killCode = 0;
    final listed = runner.onRun!;
    runner.onRun = (call) => call.arguments.first == '-KILL'
        ? const SmfProcessResult(exitCode: 2)
        : listed(call);
    await stopSwiftPackageFetches(
      environmentOf(),
      '/var/folders/t/smf_create_a/my_app',
      grace: Duration.zero,
    );
    expect(runner.lines, [
      listing,
      'kill -TERM 500',
      listing,
      'kill -KILL 500 501 502',
    ]);
  });

  test('does nothing more when ps cannot list the processes', () async {
    for (final failure in <SmfProcessResult Function()>[
      () => const SmfProcessResult(exitCode: 1),
      () => throw const _CannotStart(),
    ]) {
      runner.calls.clear();
      runner.onRun = (call) => failure();
      await stopSwiftPackageFetches(
        environmentOf(),
        '/var/folders/t/smf_create_a/my_app',
      );
      expect(runner.lines, [listing]);
    }

    // Nor when it can no longer list them after the signal.
    runner.calls.clear();
    var looks = 0;
    runner.onRun = (call) => call.executable == '/bin/ps' && ++looks == 2
        ? const SmfProcessResult(exitCode: 1)
        : SmfProcessResult(
            exitCode: 0,
            stdout: _fetch(500, '/private/var/folders/t/smf_create_a/my_app'),
          );
    await stopSwiftPackageFetches(
      environmentOf(),
      '/var/folders/t/smf_create_a/my_app',
      grace: Duration.zero,
    );
    expect(runner.lines, [listing, 'kill -TERM 500', listing]);
  });

  test('a kill that cannot start is a failure too', () async {
    final listed = runner.onRun!;
    runner.onRun = (call) => call.executable == '/bin/kill'
        ? throw const _CannotStart()
        : listed(call);

    await stopSwiftPackageFetches(
      environmentOf(),
      '/var/folders/t/smf_create_a/my_app',
    );

    expect(runner.lines, [listing, 'kill -TERM 500']);
  });

  test('passes on that the user cancelled the run', () async {
    for (final tool in ['/bin/ps', '/bin/kill']) {
      final listed = runner.onRun!;
      runner.onRun = (call) => call.executable == tool
          ? throw const SmfCancelledException()
          : listed(call);
      await expectLater(
        stopSwiftPackageFetches(
          environmentOf(),
          '/var/folders/t/smf_create_a/my_app',
        ),
        throwsA(isA<SmfCancelledException>()),
      );
      runner.onRun = listed;
    }
  });

  test('looks for no fetch when no fetch can be there', () async {
    // Flutter fetches Swift packages on macOS only.
    for (final operatingSystem in [
      HostOperatingSystem.linux,
      HostOperatingSystem.windows,
      HostOperatingSystem.other,
    ]) {
      await stopSwiftPackageFetches(
        environmentOf(operatingSystem: operatingSystem),
        '/var/folders/t/smf_create_a/my_app',
      );
    }
    for (final tools in [
      ['ps'],
      ['kill'],
    ]) {
      await stopSwiftPackageFetches(
        environmentOf(tools: tools),
        '/var/folders/t/smf_create_a/my_app',
      );
    }
    expect(runner.calls, isEmpty);
  });

  test('an app that is not there has no fetch to stop', () async {
    await stopSwiftPackageFetches(environmentOf(), '/nowhere/my_app');

    expect(runner.lines, [listing]);
    expect(processes, hasLength(6));
  });
}
