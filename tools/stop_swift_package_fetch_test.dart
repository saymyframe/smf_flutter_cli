// Tests .github/scripts/stop_swift_package_fetch.sh, which stops the fetch
// of Swift packages that `flutter pub get` of Flutter 3.44.0 and 3.44.1
// leaves running for an app, before CI builds the app for iOS: the fetch
// writes into the directory of the links of the plugins, and the build that
// makes the links fails. Each fetch here is a process of its own with the
// command line of the fetch, which sleeps. So the tests run the pgrep and
// the pkill of the system, as the script does in CI.
@TestOn('mac-os')
library;

import 'dart:async';
import 'dart:io';

import 'package:test/test.dart';

void main() {
  late String script;
  late Directory temp;
  final started = <Process>[];

  setUpAll(() {
    final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
    expect(top.exitCode, 0, reason: '${top.stderr}');
    script = '${'${top.stdout}'.trim()}/.github/scripts/'
        'stop_swift_package_fetch.sh';
  });

  // As the directory of the apps of CI, with spaces and letters beyond
  // ASCII, and with characters that mean something in a regular expression.
  setUp(() {
    final parent = Directory.systemTemp
        .createTempSync('fetch_')
        .resolveSymbolicLinksSync();
    temp = Directory('$parent/SMF apps (1+1) застосунки é')..createSync();
  });
  tearDown(() {
    for (final process in started) {
      process.kill(ProcessSignal.sigkill);
    }
    started.clear();
    temp.parent.deleteSync(recursive: true);
  });

  /// The directory of the app [name].
  String app(String name) =>
      (Directory('${temp.path}/$name')..createSync()).path;

  /// A fetch of the Swift packages of the app in [directory], once it runs.
  /// With [ignoresTerm], it goes on after SIGTERM.
  Future<Process> fetchOf(String directory, {bool ignoresTerm = false}) async {
    final ignores = ignoresTerm ? r'$SIG{TERM} = "IGNORE"; ' : '';
    final process = await Process.start('perl', [
      '-e',
      '$ignores\$| = 1; print "runs\\n"; sleep 1 for 1 .. 60;',
      '--',
      'xcodebuild',
      '-clonedSourcePackagesDirPath',
      '$directory/build/ios/SourcePackages',
      '-resolvePackageDependencies',
    ]);
    started.add(process);
    await process.stdout.first;
    return process;
  }

  /// Whether [process] still runs.
  bool runs(Process process) =>
      Process.runSync('kill', ['-0', '${process.pid}']).exitCode == 0;

  ProcessResult run(String directory, {String? clock}) => Process.runSync(
        'bash',
        [script],
        workingDirectory: directory,
        environment: {if (clock != null) 'BASH_ENV': clock},
      );

  test(
      'stops the fetch of the app before it returns, and leaves that of '
      'another app', () async {
    final fetch = await fetchOf(app('start_app'));
    final other = await fetchOf(app('start_app2'));

    final result = run(app('start_app'));

    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    expect(
      await fetch.exitCode.timeout(const Duration(seconds: 10)),
      -ProcessSignal.sigterm.signalNumber,
    );
    expect(runs(other), isTrue);
    expect(
      result.stdout,
      'Stopping the fetch of Swift packages that an earlier flutter command '
      'left running for the app in ${app('start_app')}.\n',
    );
  });

  test('says nothing when no fetch of the app runs', () {
    final result = run(app('start_app'));

    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    expect('${result.stdout}${result.stderr}', isEmpty);
  });

  test('ends a fetch that goes on after SIGTERM with SIGKILL', () async {
    final fetch = await fetchOf(app('start_app'), ignoresTerm: true);
    // The wait of the script takes no time here.
    final clock = File('${temp.path}/clock.sh')
      ..writeAsStringSync('sleep() { :; }\n');

    final result = run(app('start_app'), clock: clock.path);

    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    expect(
      await fetch.exitCode.timeout(const Duration(seconds: 10)),
      -ProcessSignal.sigkill.signalNumber,
    );
    expect('${result.stdout}', contains('::warning::'));
  });
}
