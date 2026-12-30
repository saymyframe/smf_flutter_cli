// Runs the step of .github/workflows/apps.yml that boots an iOS simulator,
// with a stand-in for xcrun that has the runtimes of the images of GitHub.
//
// The step takes a new iPhone of the newest iOS runtime that the SDK of the
// Xcode of the job runs apps on. Apple ships runtimes that run nothing but
// the iPhone Duo: iOS 27.1 has no other iPhone, and iOS 27.2 comes as two
// runtimes of one version, one for the iPhone Duo and one for every other
// device. An app of Flutter may start on a blank screen on the iPhone Duo
// (https://github.com/flutter/flutter/issues/195401), so an app that CI
// starts there would fail for no fault of its own, and the step takes the
// newest runtime with another iPhone.
@TestOn('!windows')
library;

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// What the step booted: the device type and the runtime that it created
/// the simulator with, or `null` for either when it created none, its exit
/// code, what it printed, and what it wrote for the steps after it.
typedef _Boot = ({
  String? device,
  String? runtime,
  int exitCode,
  String output,
  String environment,
  List<String> calls,
});

/// The part of the identifiers of the runtimes and of the device types that
/// each has before its own.
const _core = 'com.apple.CoreSimulator';

/// An iOS runtime of [version] with the devices named [devices], as
/// `xcrun simctl list runtimes --json` prints it. Its identifier ends with
/// [suffix], as that of a runtime for one device alone does.
Map<String, Object?> _runtime(
  String version,
  List<String> devices, {
  String platform = 'iOS',
  String suffix = '',
}) {
  final id = version.split('.').take(2).join('-');
  return {
    'name': '$platform $version',
    'version': version,
    'platform': platform,
    'identifier': '$_core.SimRuntime.$platform-$id$suffix',
    'isAvailable': true,
    'supportedDeviceTypes': [
      for (final name in devices)
        {
          'name': name,
          'productFamily': name.split(' ').first,
          'identifier':
              '$_core.SimDeviceType.${name.replaceAll(RegExp('[ ()]+'), '-')}',
        },
    ],
  };
}

/// The runtime of iOS 27.0, which has every device but the iPhone Duo.
final Map<String, Object?> _ios270 =
    _runtime('27.0', ['iPad (A16)', 'iPhone 18 Pro', 'iPhone 17']);

/// The runtime of iOS 27.1, which has the iPhone Duo alone.
final Map<String, Object?> _ios271 = _runtime('27.1', ['iPhone Duo']);

/// The runtime of iOS 27.2 for every device but the iPhone Duo.
final Map<String, Object?> _ios272 =
    _runtime('27.2', ['iPad (A16)', 'iPhone 18 Pro', 'iPhone 17']);

/// The runtime of iOS 27.2 for the iPhone Duo, next to the other one.
final Map<String, Object?> _ios272Duo =
    _runtime('27.2', ['iPhone Duo'], suffix: '-iPhone19-4');

void main() {
  final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
  final apps = loadYaml(
    File('${'${top.stdout}'.trim()}/.github/workflows/apps.yml')
        .readAsStringSync(),
  ) as YamlMap;
  // The jobs that start an app on iOS take the step from one YAML anchor.
  final scripts = {
    for (final job in (apps['jobs'] as YamlMap).values)
      for (final step in (job as YamlMap)['steps'] as YamlList? ?? YamlList())
        if ((step as YamlMap)['id'] == 'simulator') '${step['run']}',
  };

  late Directory temp;
  setUp(() => temp = Directory.systemTemp.createTempSync('boot_simulator_'));
  tearDown(() => temp.deleteSync(recursive: true));

  /// Runs the step with an Xcode of the SDK [sdk] of the iOS simulator on a
  /// machine with [runtimes], in the order in which simctl lists them.
  _Boot boot(String sdk, List<Map<String, Object?>> runtimes) {
    final calls = File('${temp.path}/calls')..writeAsStringSync('');
    final environment = File('${temp.path}/env')..writeAsStringSync('');
    File('${temp.path}/runtimes.json')
        .writeAsStringSync(jsonEncode({'runtimes': runtimes}));
    final xcrun = File('${temp.path}/xcrun')..writeAsStringSync(r'''
#!/usr/bin/env bash
echo "$*" >> "$CALLS"
case "$*" in
  '--sdk iphonesimulator --show-sdk-version') echo "$SDK" ;;
  'simctl list runtimes available --json') cat "$RUNTIMES" ;;
  'simctl list runtimes') echo '== Runtimes ==' ;;
  'simctl create '*) echo 6CBE3945 ;;
  'simctl bootstatus 6CBE3945 -b') ;;
  *) echo "xcrun got $*" >&2; exit 64 ;;
esac
''');
    expect(Process.runSync('chmod', ['+x', xcrun.path]).exitCode, 0);
    final result = Process.runSync(
      'bash',
      ['-e', '-c', scripts.single],
      environment: {
        'PATH': '${temp.path}:${Platform.environment['PATH']}',
        'CALLS': calls.path,
        'GITHUB_ENV': environment.path,
        'RUNTIMES': '${temp.path}/runtimes.json',
        'SDK': sdk,
      },
    );
    const create = 'simctl create SMF start ';
    final created = [
      for (final call in calls.readAsLinesSync())
        if (call.startsWith(create))
          ...call.substring(create.length).split(' '),
    ];
    return (
      device: created.firstOrNull,
      runtime: created.elementAtOrNull(1),
      exitCode: result.exitCode,
      output: '${result.stdout}${result.stderr}',
      environment: environment.readAsStringSync(),
      calls: calls.readAsLinesSync(),
    );
  }

  /// That the step booted [device] on the runtime [runtime].
  Matcher booted(String device, String runtime) => isA<_Boot>()
      .having((boot) => boot.output, 'output', isNot(contains('::error::')))
      .having((boot) => boot.exitCode, 'exit code', 0)
      .having((boot) => boot.device, 'device', '$_core.SimDeviceType.$device')
      .having((boot) => boot.runtime, 'runtime', '$_core.SimRuntime.$runtime')
      .having((boot) => boot.calls.last, 'last call', startsWith('simctl boot'))
      .having((boot) => boot.environment, 'env', 'SIMULATOR=6CBE3945\n');

  test('every job that starts an app on iOS boots a simulator with one step',
      () {
    expect(scripts, hasLength(1));
  });

  test('takes the newest runtime that the SDK of Xcode runs apps on', () {
    const devices = ['iPhone 17 Pro', 'iPhone 17', 'iPad (A16)'];
    final runtimes = [
      _runtime('26.10', devices),
      _runtime('26.5', devices),
      _runtime('26.4.1', devices),
      _runtime('26.5', ['Apple TV'], platform: 'tvOS'),
      _ios270,
    ];

    expect(boot('26.5', runtimes), booted('iPhone-17-Pro', 'iOS-26-5'));
    expect(boot('26.10', runtimes), booted('iPhone-17-Pro', 'iOS-26-10'));
  });

  test(
      'takes the runtime with other iPhones of the two of iOS 27.2, in '
      'whichever order simctl lists them', () {
    expect(
      boot('27.2', [_ios270, _ios271, _ios272, _ios272Duo]),
      booted('iPhone-18-Pro', 'iOS-27-2'),
    );
    expect(
      boot('27.2', [_ios272Duo, _ios272, _ios271, _ios270]),
      booted('iPhone-18-Pro', 'iOS-27-2'),
    );
  });

  test('passes over a newer runtime that has the iPhone Duo alone', () {
    expect(
      boot('27.1', [_ios270, _ios271, _ios272, _ios272Duo]),
      booted('iPhone-18-Pro', 'iOS-27-0'),
    );
  });

  test('takes another iPhone of a runtime that has the iPhone Duo too', () {
    expect(
      boot('27.3', [
        _ios270,
        _runtime('27.3', ['iPhone Duo', 'iPhone 18 Pro']),
      ]),
      booted('iPhone-18-Pro', 'iOS-27-3'),
    );
  });

  test('fails when no runtime has an iPhone other than the iPhone Duo', () {
    expect(
      boot('27.1', [_ios271, _ios272]),
      isA<_Boot>()
          .having((boot) => boot.exitCode, 'exit code', 1)
          .having((boot) => boot.device, 'device', isNull)
          .having(
            (boot) => boot.output,
            'output',
            contains(
              '::error::The image has no iOS runtime with an iPhone other '
              'than the iPhone Duo for the iOS 27.1 SDK of Xcode.',
            ),
          ),
    );
  });
}
