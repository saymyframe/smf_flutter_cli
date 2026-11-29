@TestOn('vm')
library;

import 'package:file/memory.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_flutter_core/smf_flutter_core.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';

const _flutter = '/sdk/bin/flutter';
const _xcodebuild = '/usr/bin/xcodebuild';

/// Where the command line tools of Xcode are, without Xcode.
const _commandLineTools = '/Library/Developer/CommandLineTools';

/// The command that tells the version of Flutter.
const _askFlutter = '$_flutter --version --machine';

/// The command that tells the version of Xcode.
const _askXcode = '$_xcodebuild -version';

/// What `flutter --version --machine` of Flutter [version] prints, without
/// the revisions and dates.
SmfProcessResult _flutterPrints(String version) => SmfProcessResult(
      exitCode: 0,
      stdout: '{\n'
          '  "frameworkVersion": "$version",\n'
          '  "channel": "stable",\n'
          '  "repositoryUrl": "https://github.com/flutter/flutter.git",\n'
          '  "dartSdkVersion": "3.12.2",\n'
          '  "flutterVersion": "$version",\n'
          '  "flutterRoot": "/sdk"\n'
          '}\n',
    );

/// What `xcodebuild -version` of Xcode [version] prints.
SmfProcessResult _xcodePrints(String version) => SmfProcessResult(
      exitCode: 0,
      stdout: 'Xcode $version\nBuild version 27B52\n',
    );

/// The warning of a Flutter [version] whose second release build ships the
/// Dart code of the first.
String _releaseWarning(String version) =>
    'For Android release builds, Flutter 3.44.5 or later is needed, but '
    '$_flutter is Flutter $version, whose second release build ships the '
    'Dart code and the .env values of the first. Update Flutter to 3.44.5 '
    'or later, or run "flutter clean" before each release build.';

/// The warning of a Flutter [version] whose builds for the iOS simulator
/// fail with Xcode [xcode].
String _xcodeWarning(String version, String xcode) =>
    'With Xcode 27 or later, Flutter 3.44.8 or later is needed, but '
    '$_flutter is Flutter $version and Xcode is $xcode, with which builds '
    'for the iOS simulator fail at "lipo -verify_arch". Update Flutter to '
    '3.44.8 or later.';

/// The checks of the machine of the module, in their order.
final List<PreflightCheck> _checks = [
  for (final contribution
      in const FlutterCoreModule().contribute(ContractHarness.defaultContext))
    if (contribution case Preflight(:final checks)) ...checks,
];

/// What the checks of the module report on [machine], as a run prints a
/// check that did not pass.
Future<List<String>> _warningsOn(_Machine machine) async => [
      for (final check in _checks)
        if (await check.check(machine) case final status
            when status is! PreflightPassed)
          switch (status) {
            PreflightMissing(:final found, :final instructions) =>
              '${check.description} is needed, but $found. $instructions',
            _ => '${check.description}: $status',
          },
    ];

void main() {
  group('the checks of the machine', () {
    test(
        'warn of Flutter 3.44.0 to 3.44.4, whose second release build for '
        'Android ships the Dart code of the first, and of their betas',
        () async {
      for (final version in ['3.44.0', '3.44.4', '3.44.0-0.1.pre']) {
        final machine = _Machine(
          {_askFlutter: _flutterPrints(version)},
          operatingSystem: HostOperatingSystem.linux,
        );

        expect(
          await _warningsOn(machine),
          [_releaseWarning(version)],
          reason: version,
        );
        expect(machine.calls, [_askFlutter], reason: version);
      }
    });

    test(
        'are quiet about release builds from Flutter 3.44.5 on, which has '
        'the fix, and ask Flutter only for its version', () async {
      for (final version in ['3.44.5', '3.44.9', '3.47.0', '3.50.0']) {
        final machine = _Machine(
          {_askFlutter: _flutterPrints(version)},
          operatingSystem: HostOperatingSystem.linux,
        );

        expect(await _warningsOn(machine), isEmpty, reason: version);
        expect(machine.calls, [_askFlutter], reason: version);
      }
    });

    test(
        'warn on a Mac with Xcode 27 or later of Flutter 3.44.5 to 3.44.7, '
        'whose builds for the iOS simulator fail at lipo', () async {
      for (final (version, xcode) in [('3.44.7', '27.2'), ('3.44.5', '28.0')]) {
        final machine = _Machine({
          _askFlutter: _flutterPrints(version),
          _askXcode: _xcodePrints(xcode),
        });

        expect(
          await _warningsOn(machine),
          [_xcodeWarning(version, xcode)],
          reason: version,
        );
        expect(machine.calls, [_askFlutter, _askXcode], reason: version);
      }
    });

    test(
        'tell both bugs of Flutter 3.44.4 on a Mac with Xcode 27, and ask '
        'Flutter once for both', () async {
      final machine = _Machine({
        _askFlutter: _flutterPrints('3.44.4'),
        _askXcode: _xcodePrints('27.2'),
      });

      expect(await _warningsOn(machine), [
        _releaseWarning('3.44.4'),
        _xcodeWarning('3.44.4', '27.2'),
      ]);
      expect(machine.calls, [_askFlutter, _askXcode]);
    });

    test(
        'count a pre-release of 3.44.3, as a commit of the stable branch '
        'after 3.44.2 is, as 3.44.3', () async {
      const version = '3.44.3-0.0.pre-12';
      final machine = _Machine({
        _askFlutter: _flutterPrints(version),
        _askXcode: _xcodePrints('27.2'),
      });

      expect(await _warningsOn(machine), [
        _releaseWarning(version),
        _xcodeWarning(version, '27.2'),
      ]);
    });

    test('are quiet on a Mac with Xcode 26, which Flutter 3.44.7 builds with',
        () async {
      final machine = _Machine({
        _askFlutter: _flutterPrints('3.44.7'),
        _askXcode: _xcodePrints('26.6'),
      });

      expect(await _warningsOn(machine), isEmpty);
      expect(machine.calls, [_askFlutter, _askXcode]);
    });

    test(
        'are quiet on a Mac with Xcode 27 from Flutter 3.44.8 on, which has '
        'the fix, and do not ask Xcode then', () async {
      for (final version in ['3.44.8', '3.47.0', '3.50.0']) {
        final machine = _Machine({
          _askFlutter: _flutterPrints(version),
          _askXcode: _xcodePrints('27.2'),
        });

        expect(await _warningsOn(machine), isEmpty, reason: version);
        expect(machine.calls, [_askFlutter], reason: version);
      }
    });

    test('ask no Xcode off macOS', () async {
      for (final system in [
        HostOperatingSystem.linux,
        HostOperatingSystem.windows,
      ]) {
        final machine = _Machine(
          {
            _askFlutter: _flutterPrints('3.44.7'),
            _askXcode: _xcodePrints('27.2'),
          },
          operatingSystem: system,
        );

        expect(await _warningsOn(machine), isEmpty, reason: '$system');
        expect(machine.calls, [_askFlutter], reason: '$system');
      }
    });

    test(
        'read the version of Flutter among what Flutter prints around it, '
        'such as the notice about analytics of its first run', () async {
      final json = _flutterPrints('3.44.4').stdout;
      final machine = _Machine(
        {
          _askFlutter: SmfProcessResult(
            exitCode: 0,
            stdout: '  Welcome to Flutter! - https://flutter.dev\n\n'
                '  The Flutter tool uses Google Analytics to anonymously '
                'report feature usage statistics.\n\n'
                '$json',
          ),
        },
        operatingSystem: HostOperatingSystem.linux,
      );

      expect(await _warningsOn(machine), [_releaseWarning('3.44.4')]);
    });

    test('are quiet when they cannot read the version of Flutter', () async {
      final cases = <String, Object>{
        'fails': const SmfProcessResult(exitCode: 1, stdout: '{}'),
        'cannot start': const _CannotStart(),
        'prints no JSON': const SmfProcessResult(exitCode: 0, stdout: '3.44'),
        'prints a brace before the JSON':
            const SmfProcessResult(exitCode: 0, stdout: '} {'),
        'prints no end of the JSON': const SmfProcessResult(
          exitCode: 0,
          stdout: '{"frameworkVersion": "3.44.4"',
        ),
        'prints broken JSON': const SmfProcessResult(
          exitCode: 0,
          stdout: '{"frameworkVersion": "3.44.4",}',
        ),
        'prints no frameworkVersion': const SmfProcessResult(
          exitCode: 0,
          stdout: '{"flutterVersion": "3.44.4"}',
        ),
        'prints a version that is no text': const SmfProcessResult(
          exitCode: 0,
          stdout: '{"frameworkVersion": 3.44}',
        ),
        'prints a version that is no version': const SmfProcessResult(
          exitCode: 0,
          stdout: '{"frameworkVersion": "unknown"}',
        ),
        'prints the version of a checkout without tags':
            _flutterPrints('0.0.0-unknown'),
        'prints a number too long for an int':
            _flutterPrints('3.44.4000000000'),
      };
      for (final MapEntry(key: what, value: reply) in cases.entries) {
        final machine = _Machine({
          _askFlutter: reply,
          _askXcode: _xcodePrints('27.2'),
        });

        expect(await _warningsOn(machine), isEmpty, reason: what);
        expect(machine.calls, [_askFlutter], reason: what);
      }

      final withoutFlutter = _Machine({_askXcode: _xcodePrints('27.2')});
      expect(await _warningsOn(withoutFlutter), isEmpty);
      expect(withoutFlutter.calls, isEmpty);
    });

    test('are quiet when they cannot read the version of Xcode', () async {
      final cases = <String, Object>{
        'only has the command line tools': const SmfProcessResult(
          exitCode: 1,
          stderr: "xcode-select: error: tool 'xcodebuild' requires Xcode, "
              "but active developer directory '$_commandLineTools' is a "
              'command line tools instance\n',
        ),
        'waits for its license to be accepted': const SmfProcessResult(
          exitCode: 69,
          stdout: 'You have not agreed to the Xcode license agreements.\n',
        ),
        'cannot start': const _CannotStart(),
        'prints no version': const SmfProcessResult(
          exitCode: 0,
          stdout: 'Build version 27B52\n',
        ),
      };
      for (final MapEntry(key: what, value: reply) in cases.entries) {
        final machine = _Machine({
          _askFlutter: _flutterPrints('3.44.7'),
          _askXcode: reply,
        });

        expect(await _warningsOn(machine), isEmpty, reason: what);
        expect(machine.calls, [_askFlutter, _askXcode], reason: what);
      }

      final withoutXcode = _Machine({_askFlutter: _flutterPrints('3.44.7')});
      expect(await _warningsOn(withoutXcode), isEmpty);
      expect(withoutXcode.calls, [_askFlutter]);
    });

    test('let the user stop the run while they ask Flutter or Xcode', () async {
      for (final machine in [
        _Machine({_askFlutter: const SmfCancelledException()}),
        _Machine({
          _askFlutter: _flutterPrints('3.44.7'),
          _askXcode: const SmfCancelledException(),
        }),
      ]) {
        await expectLater(
          _warningsOn(machine),
          throwsA(isA<SmfCancelledException>()),
        );
      }
    });
  });

  group('smf create', () {
    test(
        'warns of both bugs on a Mac with Xcode 27 and Flutter 3.44.4, and '
        'creates the app with --strict too', () async {
      final run = _Run(flutter: '3.44.4', xcode: '27.2');

      final code = await run.create(['--strict']);

      expect(code, SmfExitCodes.success, reason: run.machine.reports.join());
      expect(run.warnings, [
        '[flutter_core]: ${_releaseWarning('3.44.4')}',
        '[flutter_core]: ${_xcodeWarning('3.44.4', '27.2')}',
      ]);
      expect(run.files.file('/work/my_app/lib/main.dart').existsSync(), isTrue);
      expect(
        run.machine.calls.where((call) => call == _askFlutter),
        hasLength(1),
      );
    });

    test(
        '--explain tells both bugs of Flutter 3.44.4, and that Flutter 3.44.9 '
        'has neither', () async {
      const release = 'For Android release builds, Flutter 3.44.5 or later '
          '(for flutter_core)';
      const xcode = 'With Xcode 27 or later, Flutter 3.44.8 or later (for '
          'flutter_core)';
      const releaseFound = '$_flutter is Flutter 3.44.4, whose second '
          'release build ships the Dart code and the .env values of the '
          'first';
      const releaseFix = '    Update Flutter to 3.44.5 or later, or run '
          '"flutter clean" before each release build.';
      const xcodeFound = '$_flutter is Flutter 3.44.4 and Xcode is 27.2, with '
          'which builds for the iOS simulator fail at "lipo -verify_arch"';
      final affected = _Run(flutter: '3.44.4', xcode: '27.2');

      expect(await affected.create(['--explain']), SmfExitCodes.success);
      expect(
        affected.infos,
        containsAllInOrder([
          'Machine',
          '  ✓ Flutter SDK',
          '  ✗ $release: $releaseFound',
          releaseFix,
          '  ✗ $xcode: $xcodeFound',
          '    Update Flutter to 3.44.8 or later.',
        ]),
      );
      expect(affected.warnings, isEmpty);

      final fixed = _Run(flutter: '3.44.9', xcode: '27.2');

      expect(await fixed.create(['--explain']), SmfExitCodes.success);
      expect(
        fixed.infos,
        containsAllInOrder([
          'Machine',
          '  ✓ Flutter SDK',
          '  ✓ $release',
          '  ✓ $xcode',
        ]),
      );
      expect(fixed.machine.calls, [_askFlutter]);
    });
  });
}

/// A run of `smf create my_app` on a Mac whose Flutter SDK is in `/sdk/bin`,
/// in the version that the constructor gets, as is the Xcode of its
/// `xcodebuild`; the app goes to `/work/my_app`, and every other command
/// succeeds.
final class _Run {
  _Run({required String flutter, required String xcode})
      : machine = _Machine({
          _askFlutter: _flutterPrints(flutter),
          _askXcode: _xcodePrints(xcode),
        }) {
    for (final tool in [_flutter, '/sdk/bin/dart', _xcodebuild]) {
      files.file(tool).createSync(recursive: true);
    }
    files.directory('/sdk/bin/cache/dart-sdk').createSync(recursive: true);
    files.file('/sdk/bin/cache/flutter.version.json').writeAsStringSync(
          '{"flutterVersion": "$flutter", "dartSdkVersion": "3.12.2"}',
        );
    files.directory('/work').createSync();
    files.currentDirectory = '/work';
  }

  final _Machine machine;
  final files = MemoryFileSystem.test();

  /// Runs `smf create my_app` without input, with [options].
  Future<int> create(List<String> options) => runSmf(
        ['create', 'my_app', '--org', 'com.example', '--no-input', ...options],
        modules: const [FlutterCoreModule()],
        hostFor: ({required verbose}) => SmfHost(
          prompter: machine.prompter,
          processRunner: machine.processRunner,
          logger: machine.logger,
          fileSystem: files,
          environmentVariables: const {'PATH': '/sdk/bin:/usr/bin'},
          operatingSystem: HostOperatingSystem.macos,
          hasTerminal: false,
        ),
      );

  /// The warnings that the run printed.
  List<String> get warnings => _reports('warn: ');

  /// What the run printed as information, such as the lines of `--explain`.
  List<String> get infos => _reports('info: ');

  List<String> _reports(String kind) => [
        for (final report in machine.reports)
          if (report.startsWith(kind)) report.substring(kind.length),
      ];
}

/// A command that cannot start, as one whose file is not executable.
final class _CannotStart implements Exception {
  const _CannotStart();
}

/// A machine in memory whose commands answer as [_replies] say, by their
/// line: with the result there, or by throwing the exception there. A command
/// without a reply succeeds without output. Its `flutter` and `xcodebuild`
/// are those of [_askFlutter] and [_askXcode] when they have a reply.
///
/// It records the commands that ran and what was reported, each line after
/// its kind, such as `warn: …`.
final class _Machine implements SmfEnvironment {
  _Machine(
    this._replies, {
    this.operatingSystem = HostOperatingSystem.macos,
  });

  final Map<String, Object> _replies;

  @override
  final HostOperatingSystem operatingSystem;

  /// The commands that ran, as lines, in order.
  final List<String> calls = [];

  /// What was reported, each line after its kind.
  final List<String> reports = [];

  @override
  bool get interactive => false;

  @override
  bool get skipExternalSetup => false;

  @override
  String? environmentVariable(String name) => null;

  @override
  Future<String?> findExecutable(String name) async => switch (name) {
        'flutter' when _replies.containsKey(_askFlutter) => _flutter,
        'xcodebuild' when _replies.containsKey(_askXcode) => _xcodebuild,
        _ => null,
      };

  @override
  SmfProcessRunner get processRunner => _Runner(this);

  @override
  SmfPrompter get prompter => const _NoQuestions();

  @override
  SmfLogger get logger => _Logger(reports);

  @override
  Future<String> writeTempFile(String name, String contents) =>
      throw UnimplementedError('writeTempFile $name');
}

final class _Runner implements SmfProcessRunner {
  const _Runner(this._machine);

  final _Machine _machine;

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
    final line = [executable, ...arguments].join(' ');
    _machine.calls.add(line);
    return switch (_machine._replies[line]) {
      final SmfProcessResult result => result,
      null => const SmfProcessResult(exitCode: 0),
      final Exception error => throw error,
      final reply => throw StateError('No reply: $reply'),
    };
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

final class _NoQuestions implements SmfPrompter {
  const _NoQuestions();

  @override
  Future<bool> confirm(String message, {bool defaultValue = false}) =>
      throw StateError('Unexpected question: $message');

  @override
  Future<String> input(String message, {String? defaultValue}) =>
      throw StateError('Unexpected question: $message');

  @override
  Future<T> select<T extends Object>(
    String message,
    List<T> choices, {
    String Function(T choice)? display,
    T? defaultValue,
  }) =>
      throw StateError('Unexpected question: $message');

  @override
  Future<List<T>> multiSelect<T extends Object>(
    String message,
    List<T> choices, {
    String Function(T choice)? display,
    List<T> defaultValues = const [],
  }) =>
      throw StateError('Unexpected question: $message');
}

final class _Logger implements SmfLogger {
  const _Logger(this._reports);

  final List<String> _reports;

  @override
  void info(String message) => _reports.add('info: $message');

  @override
  void detail(String message) => _reports.add('detail: $message');

  @override
  void warn(String message) => _reports.add('warn: $message');

  @override
  void error(String message) => _reports.add('error: $message');

  @override
  void success(String message) => _reports.add('success: $message');

  @override
  SmfProgress progress(String message) => _Progress(_reports, message);
}

final class _Progress implements SmfProgress {
  _Progress(this._reports, this._message);

  final List<String> _reports;
  String _message;

  @override
  void update(String message) => _message = message;

  @override
  void complete([String? message]) =>
      _reports.add('progress: ${message ?? _message}');

  @override
  void fail([String? message]) =>
      _reports.add('failed: ${message ?? _message}');
}
