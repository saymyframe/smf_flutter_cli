import 'dart:async';
import 'dart:io' show ProcessSignal;

import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:smf_flutter_cli/smf_flutter_cli.dart';
import 'package:smf_flutter_cli/src/io/file_system.dart';
import 'package:test/test.dart';

void main() {
  late MemoryFileSystem machine;

  setUp(() => machine = MemoryFileSystem());

  test(
      'gives the interruption each directory made in the temporary directory, '
      'which quitting at once deletes', () async {
    final exits = <int>[];
    final signals = StreamController<ProcessSignal>();
    late Interruption interruption;
    runZonedGuarded(
      () => interruption = Interruption(
        signals: signals.stream,
        exit: (code) => throw _Exited(code),
      )..listen(),
      (error, _) => exits.add((error as _Exited).code),
    );
    final temporary = IoFileSystem(interruption, machine).systemTempDirectory;
    final made = [
      await temporary.createTemp('smf_create_'),
      temporary.createTempSync('smf_'),
    ];
    // Not made by createTemp, so not one of the run.
    final other = temporary.childDirectory('other')..createSync();

    signals
      ..add(ProcessSignal.sigint)
      ..add(ProcessSignal.sigint);
    await pumpEventQueue();

    expect(exits, [130]);
    expect(
      [
        for (final directory in made)
          if (directory.existsSync()) directory.path,
      ],
      isEmpty,
    );
    expect(other.existsSync(), isTrue);
    await interruption.close();
    await signals.close();
  });

  test('is the file system of the machine otherwise', () {
    final fileSystem = IoFileSystem(Interruption(), machine);
    final temporary = fileSystem.systemTempDirectory;
    final real = machine.systemTempDirectory;
    real.childDirectory('app').createSync();
    real.childFile('notes').createSync();
    real.childLink('link').createSync('notes');

    expect(temporary.path, real.path);
    expect(
      temporary.childDirectory('app').path,
      real.childDirectory('app').path,
    );
    expect(temporary.childFile('notes').path, real.childFile('notes').path);
    expect(temporary.childLink('link').path, real.childLink('link').path);
    expect(
      [
        for (final entity in temporary.listSync(followLinks: false))
          (
            entity.basename,
            entity is Directory,
            entity is File,
            entity is Link
          ),
      ],
      unorderedEquals([
        ('app', true, false, false),
        ('notes', false, true, false),
        ('link', false, false, true),
      ]),
    );
    expect(fileSystem.directory('/a').path, machine.directory('/a').path);
  });
}

/// What the fake `exit` of a test threw.
final class _Exited implements Exception {
  const _Exited(this.code);

  final int code;
}
