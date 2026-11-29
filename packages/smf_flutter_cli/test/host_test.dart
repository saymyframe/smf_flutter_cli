import 'dart:async';
import 'dart:io';

import 'package:smf_contracts/core.dart';
import 'package:smf_flutter_cli/smf_flutter_cli.dart';
import 'package:smf_flutter_cli/src/banner.dart';
import 'package:smf_flutter_cli/src/io/file_system.dart';
import 'package:smf_flutter_cli/src/io/logger.dart';
import 'package:smf_flutter_cli/src/io/process_runner.dart';
import 'package:smf_flutter_cli/src/io/prompter.dart';
import 'package:test/test.dart';

void main() {
  test('the host is this machine', () {
    final machine = IoHost(verbose: false, interruption: Interruption());
    final host = machine.host;

    expect(host.logger, same(machine.logger));
    expect(host.logger, isA<IoLogger>());
    expect(host.prompter, isA<TerminalPrompter>());
    expect(host.processRunner, isA<IoProcessRunner>());
    expect(host.fileSystem, isA<IoFileSystem>());
    expect(host.fileSystem.systemTempDirectory.path, Directory.systemTemp.path);
    expect(host.environmentVariables, Platform.environment);
    expect(
      host.operatingSystem,
      IoHost.operatingSystemOf(Platform.operatingSystem),
    );
    expect(host.hasTerminal, stdin.hasTerminal && stdout.hasTerminal);
    expect(machine.host, same(host));
  });

  test(
      'says the greeting before the first question, unless the logger has '
      'printed something before', () {
    TerminalPrompter prompterOf(IoHost machine) =>
        machine.host.prompter as TerminalPrompter;
    final machine = IoHost(verbose: false, interruption: Interruption());

    expect(prompterOf(machine).greeting?.take(), greeting);

    // The logger of the same host drops the greeting of its prompter.
    final printed = IoHost(verbose: false, interruption: Interruption());
    IOOverrides.runZoned(
      () => printed.logger.info('Adding flutter_core'),
      stdout: _Discarded.new,
    );
    expect(prompterOf(printed).greeting?.take(), isNull);
  });

  test(
      'a run that quits at once deletes the temporary directories that it '
      'created through the host', () async {
    final exits = <int>[];
    final signals = StreamController<ProcessSignal>();
    late Interruption interruption;
    // The listener runs in the zone that listens, which catches the exit.
    runZonedGuarded(
      () => interruption = Interruption(
        signals: signals.stream,
        exit: (code) => throw _Exited(code),
      )..listen(),
      (error, _) => exits.add((error as _Exited).code),
    );
    final temporary = IoHost(verbose: false, interruption: interruption)
        .host
        .fileSystem
        .systemTempDirectory;
    // As the pipeline makes the directory of the app and the one of its
    // other temporary files.
    final created = [
      await temporary.createTemp('smf_create_'),
      temporary.createTempSync('smf_'),
    ];
    addTearDown(() {
      for (final directory in created) {
        if (directory.existsSync()) directory.deleteSync(recursive: true);
      }
    });
    for (final directory in created) {
      directory.childDirectory('my_app').childFile('pubspec.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync('name: my_app\n');
    }

    signals
      ..add(ProcessSignal.sigint)
      ..add(ProcessSignal.sigint);
    await pumpEventQueue();

    expect(exits, [130]);
    expect(
      [
        for (final directory in created)
          if (directory.existsSync()) directory.path,
      ],
      isEmpty,
      reason: 'the run quit and left them',
    );
    await interruption.close();
    await signals.close();
  });

  test('knows the operating systems by their names', () {
    expect(IoHost.operatingSystemOf('macos'), HostOperatingSystem.macos);
    expect(IoHost.operatingSystemOf('linux'), HostOperatingSystem.linux);
    expect(IoHost.operatingSystemOf('windows'), HostOperatingSystem.windows);
    expect(IoHost.operatingSystemOf('fuchsia'), HostOperatingSystem.other);
  });
}

/// What the fake `exit` of a test threw.
final class _Exited implements Exception {
  const _Exited(this.code);

  final int code;
}

/// A standard output that discards what is written to it.
final class _Discarded implements Stdout {
  @override
  void write(Object? object) {}

  @override
  void writeln([Object? object = '']) {}

  @override
  bool get hasTerminal => false;

  @override
  bool get supportsAnsiEscapes => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
