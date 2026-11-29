import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:smf_contracts/core.dart';
import 'package:smf_flutter_cli/smf_flutter_cli.dart';
import 'package:test/test.dart';

/// What the fake `exit` of a test threw.
final class _Exited implements Exception {
  const _Exited(this.code);

  final int code;
}

/// A process that only records that it was stopped.
final class _Process implements Process {
  final _exit = Completer<int>();
  final List<ProcessSignal> kills = [];

  @override
  Future<int> get exitCode => _exit.future;

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    kills.add(signal);
    if (!_exit.isCompleted) _exit.complete(-15);
    return true;
  }

  @override
  int get pid => 1;

  @override
  IOSink get stdin => throw UnimplementedError();

  @override
  Stream<List<int>> get stdout => const Stream.empty();

  @override
  Stream<List<int>> get stderr => const Stream.empty();
}

void main() {
  late StreamController<ProcessSignal> signals;
  late Interruption interruption;

  Future<void> interrupt() async {
    signals.add(ProcessSignal.sigint);
    await pumpEventQueue();
  }

  setUp(() {
    signals = StreamController<ProcessSignal>();
    interruption = Interruption(
      signals: signals.stream,
      exit: (code) => throw _Exited(code),
    )..listen();
  });

  tearDown(() => interruption.close());

  test('the first Ctrl-C marks the run and stops its commands', () async {
    final process = _Process();
    interruption.track(process);
    expect(interruption.interrupted, isFalse);
    expect(interruption.throwIfInterrupted, returnsNormally);

    await interrupt();

    expect(interruption.interrupted, isTrue);
    expect(process.kills, [ProcessSignal.sigterm]);
    expect(
      interruption.throwIfInterrupted,
      throwsA(isA<SmfCancelledException>()),
    );
  });

  /// Sends [sent] to a new interruption, forwarding them to a command that
  /// owns the terminal if [forwarding], and returns what happened: `restore`
  /// before it quits, and `exit <code>`.
  Future<List<String>> quitting(
    List<ProcessSignal> sent, {
    bool forwarding = false,
    void Function()? asking,
  }) async {
    final events = <String>[];
    final stream = StreamController<ProcessSignal>();
    late Interruption quitting;
    // The listener runs in the zone that listens, which catches the exit.
    runZonedGuarded(
      () => quitting = Interruption(
        signals: stream.stream,
        exit: (code) => throw _Exited(code),
        beforeQuit: () => events.add('restore'),
      )..listen(),
      (error, _) => events.add('exit ${(error as _Exited).code}'),
    );
    final done = Completer<void>();
    if (forwarding) {
      unawaited(quitting.whileForwarding(() => done.future));
    }
    if (asking != null) {
      unawaited(quitting.whileAsking(asking, () => done.future));
    }
    sent.forEach(stream.add);
    await pumpEventQueue();
    done.complete();
    await stream.close();
    return events;
  }

  test('listening again changes nothing, so one Ctrl-C only marks the run',
      () async {
    final events = <String>[];
    // Like the signals of the process, which several may listen to.
    final stream = StreamController<ProcessSignal>.broadcast();
    late Interruption twice;
    runZonedGuarded(
      () => twice = Interruption(
        signals: stream.stream,
        exit: (code) => throw _Exited(code),
      )
        ..listen()
        ..listen(),
      (error, _) => events.add('exit ${(error as _Exited).code}'),
    );

    stream.add(ProcessSignal.sigint);
    await pumpEventQueue();

    expect(twice.interrupted, isTrue);
    expect(events, isEmpty);
    await twice.close();
    await stream.close();
  });

  test('a second Ctrl-C restores the terminal and quits with 130', () async {
    expect(
      await quitting([ProcessSignal.sigint, ProcessSignal.sigint]),
      ['restore', 'exit 130'],
    );
  });

  test('a run that quits during a question gives the terminal back first',
      () async {
    final events = <String>[];

    expect(
      await quitting(
        [ProcessSignal.sigterm, ProcessSignal.sigterm],
        asking: () => events.add('leave'),
      ),
      ['restore', 'exit 130'],
    );
    expect(events, ['leave']);
    // A terminal that is gone keeps no run from quitting.
    expect(
      await quitting(
        [ProcessSignal.sigterm, ProcessSignal.sigterm],
        asking: () => throw StateError('The terminal is gone.'),
      ),
      ['restore', 'exit 130'],
    );
  });

  test('a question that ended is not left when the run quits', () async {
    final events = <String>[];
    final stream = StreamController<ProcessSignal>();
    late Interruption quitting;
    runZonedGuarded(
      () => quitting = Interruption(
        signals: stream.stream,
        exit: (code) => throw _Exited(code),
      )..listen(),
      (error, _) => events.add('exit ${(error as _Exited).code}'),
    );
    await quitting.whileAsking(() => events.add('leave'), () async {});

    stream
      ..add(ProcessSignal.sigterm)
      ..add(ProcessSignal.sigterm);
    await pumpEventQueue();

    expect(events, ['exit 130']);
    await stream.close();
  });

  test('SIGTERM stops the run like Ctrl-C', () async {
    expect(await quitting([ProcessSignal.sigterm]), isEmpty);
    expect(
      await quitting([ProcessSignal.sigterm, ProcessSignal.sigint]),
      ['restore', 'exit 130'],
    );
  });

  test('a command that owns the terminal keeps two Ctrl-C, not three',
      () async {
    expect(
      await quitting(
        [ProcessSignal.sigint, ProcessSignal.sigint],
        forwarding: true,
      ),
      isEmpty,
    );
    expect(
      await quitting(
        [ProcessSignal.sigint, ProcessSignal.sigint, ProcessSignal.sigint],
        forwarding: true,
      ),
      ['restore', 'exit 130'],
    );
    // SIGTERM does not go to the command.
    final events = await quitting(
      [ProcessSignal.sigterm, ProcessSignal.sigterm],
      forwarding: true,
    );
    expect(events, ['restore', 'exit 130']);
  });

  test(
      'quitting at once stops the commands that still run, the one that '
      'owns the terminal too, before it restores the terminal', () async {
    final events = <String>[];
    final stream = StreamController<ProcessSignal>();
    final process = _Process();
    late Interruption quitting;
    runZonedGuarded(
      () => quitting = Interruption(
        signals: stream.stream,
        exit: (code) => throw _Exited(code),
        beforeQuit: () => events.add('restore, ${process.kills.length} kill'),
      )..listen(),
      (error, _) => events.add('exit ${(error as _Exited).code}'),
    );
    final done = Completer<void>();
    unawaited(
      quitting.whileForwarding(() async {
        quitting.track(process);
        await done.future;
      }),
    );
    for (var press = 0; press < Interruption.forwardedToQuit; press++) {
      stream.add(ProcessSignal.sigint);
    }
    await pumpEventQueue();

    expect(events, ['restore, 1 kill', 'exit 130']);
    expect(process.kills, [ProcessSignal.sigterm]);
    done.complete();
    await quitting.close();
    await stream.close();
  });

  group('quitting at once', () {
    late Directory root;
    late List<Directory> watched;
    late List<String> events;
    late StreamController<ProcessSignal> stream;
    late Interruption quitting;

    Directory made(String name) =>
        Directory(p.join(root.path, name))..createSync();

    setUp(() {
      root = Directory.systemTemp.createTempSync('smf_quit_');
      watched = [];
      events = [];
      stream = StreamController<ProcessSignal>();
      String left() => [
            for (final directory in watched)
              if (directory.existsSync()) p.basename(directory.path),
          ].join(' ');
      runZonedGuarded(
        () => quitting = Interruption(
          signals: stream.stream,
          exit: (code) {
            events.add('exit $code, left: ${left()}');
            throw _Exited(code);
          },
          beforeQuit: () => events.add('restore, left: ${left()}'),
        )..listen(),
        (error, _) => expect(error, isA<_Exited>()),
      );
    });

    tearDown(() async {
      await quitting.close();
      await stream.close();
      root.deleteSync(recursive: true);
    });

    Future<void> quit() async {
      stream
        ..add(ProcessSignal.sigint)
        ..add(ProcessSignal.sigint);
      await pumpEventQueue();
    }

    test(
        'deletes the temporary directories of the run that are still there, '
        'once the terminal is restored', () async {
      final app = made('smf_create_1');
      File(p.join(app.path, 'pubspec.yaml')).writeAsStringSync('name: a\n');
      final files = made('smf_1');
      final deleted = made('smf_create_2')..deleteSync();
      watched.addAll([app, files]);
      quitting
        ..deleteOnQuit(app)
        ..deleteOnQuit(deleted)
        ..deleteOnQuit(files);

      await quit();

      expect(events, [
        'restore, left: smf_create_1 smf_1',
        'exit 130, left: ',
      ]);
    });

    test(
        'tries again while the run deletes a directory too, and exits anyway '
        'when it cannot delete one', () async {
      final racing = _Failing(failures: 1);
      final stuck = _Failing(failures: 1 << 30);
      final app = made('smf_create_1');
      watched.add(app);
      quitting
        ..deleteOnQuit(racing)
        ..deleteOnQuit(stuck)
        ..deleteOnQuit(app);
      final clock = Stopwatch()..start();

      await quit();

      expect(events, ['restore, left: smf_create_1', 'exit 130, left: ']);
      expect(racing.existsSync(), isFalse, reason: 'the second try deletes it');
      expect(stuck.existsSync(), isTrue);
      expect(clock.elapsed, greaterThanOrEqualTo(Interruption.deleteWait));
      expect(clock.elapsed, lessThan(Interruption.deleteWait * 3));
    });
  });

  test('a command that started after Ctrl-C is stopped at once', () async {
    await interrupt();
    final process = _Process();

    interruption.track(process);

    expect(process.kills, [ProcessSignal.sigterm]);
  });

  test('a command that ended is not stopped', () async {
    final process = _Process()..kill();
    interruption.track(process);
    await pumpEventQueue();

    await interrupt();

    expect(process.kills, hasLength(1));
  });

  test('Ctrl-C belongs to a command that owns the terminal', () async {
    final answer = await interruption.whileForwarding(() async {
      await interrupt();
      return 3;
    });

    expect(answer, 3);
    expect(interruption.interrupted, isFalse);

    await interrupt();
    expect(interruption.interrupted, isTrue);
  });

  test('a cancelled question marks the run', () {
    interruption.markInterrupted();

    expect(interruption.interrupted, isTrue);
  });

  test('stops listening when closed', () async {
    await interruption.close();

    expect(signals.hasListener, isFalse);
    await interruption.close();
  });
}

/// A temporary directory whose deletion fails [failures] times, as when the
/// run deletes it at the same time, or a command still holds a file in it.
final class _Failing implements Directory {
  _Failing({required this.failures});

  final int failures;
  int attempts = 0;
  var _deleted = false;

  @override
  String get path => 'smf_failing';

  @override
  bool existsSync() => !_deleted;

  @override
  void deleteSync({bool recursive = false}) {
    if (++attempts <= failures) {
      throw const FileSystemException('Directory not empty', 'smf_failing');
    }
    _deleted = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
