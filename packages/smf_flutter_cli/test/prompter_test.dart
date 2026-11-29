import 'dart:async';
import 'dart:io';

import 'package:smf_contracts/core.dart';
import 'package:smf_flutter_cli/smf_flutter_cli.dart';
import 'package:smf_flutter_cli/src/io/greeting.dart';
import 'package:smf_flutter_cli/src/io/prompter.dart';
import 'package:smf_flutter_cli/src/io/terminal.dart';
import 'package:test/test.dart';

const _enter = PromptKey.control(PromptControl.enter);
const _up = PromptKey.control(PromptControl.up);
const _down = PromptKey.control(PromptControl.down);
const _backspace = PromptKey.control(PromptControl.backspace);
const _ctrlC = PromptKey.control(PromptControl.interrupt);
const _end = PromptKey.control(PromptControl.endOfInput);
const _ctrlD = PromptKey.control(PromptControl.ctrlD);
const _other = PromptKey.control(PromptControl.other);

PromptKey _key(String character) => PromptKey.character(character);

List<PromptKey> _typed(String text) =>
    [for (final c in text.split('')) _key(c)];

/// A terminal that answers with scripted keys and records what it shows.
final class _Terminal implements PromptTerminal {
  _Terminal(List<PromptKey> keys, {this.columns = 80}) : _keys = [...keys];

  final List<PromptKey> _keys;
  final output = StringBuffer();
  bool raw = false;
  int rawModes = 0;

  @override
  final int columns;

  @override
  void enterRawMode() {
    raw = true;
    rawModes++;
  }

  @override
  void leaveRawMode() => raw = false;

  @override
  PromptKey readKey() {
    expect(raw, isTrue, reason: 'Keys are read in raw mode.');
    if (_keys.isEmpty) throw StateError('No more keys.');
    return _keys.removeAt(0);
  }

  @override
  void write(String text) => output.write(text);

  bool get done => _keys.isEmpty;

  /// What the terminal shows at the end: the text after the last rewrite,
  /// without escape sequences.
  String get shown => output
      .toString()
      .split('\x1b[J')
      .last
      .replaceAll(RegExp(r'\x1b\[[0-9;?]*[A-Za-z]'), '');
}

/// What the fake `exit` of a test threw.
final class _Exited implements Exception {
  const _Exited(this.code);

  final int code;
}

/// The arguments with which stty switches the terminal to raw mode.
const _raw = '-icanon -echo -isig -iexten min 0 time 1';

/// A terminal of macOS or Linux that stty switches to raw mode, in which a
/// read ends after a tenth of a second without a byte.
///
/// The input gives one of the bytes that it is created with at each read,
/// where -1 is a read in which no key came; [onRead] runs at each read, with
/// how many reads there were. The device records the calls of stty in
/// [calls], and what is written.
final class _SttyDevice implements TerminalDevice {
  _SttyDevice(List<int> bytes, {this.onRead, List<String>? calls})
      : _bytes = [...bytes],
        calls = calls ?? [];

  final List<int> _bytes;
  final void Function(int read)? onRead;
  int reads = 0;
  final List<String> calls;
  final output = StringBuffer();

  @override
  bool get isWindows => false;

  @override
  bool get stdinHasTerminal => true;

  @override
  bool get stdoutHasTerminal => true;

  @override
  int get terminalColumns => 80;

  @override
  bool lineMode = true;

  @override
  bool echoMode = true;

  @override
  void write(String text) => output.write(text);

  @override
  int readByte() {
    onRead?.call(++reads);
    if (_bytes.isEmpty) throw StateError('No more input.');
    return _bytes.removeAt(0);
  }

  @override
  String? stty(String arguments) {
    calls.add('stty $arguments');
    return {'-g': 'saved\n', _raw: ''}[arguments];
  }

  @override
  (int, int)? enterConsoleRawMode() => null;

  @override
  void restoreConsole((int, int) console) {}
}

void main() {
  late Interruption interruption;

  setUp(() {
    interruption = Interruption(
      signals: const Stream.empty(),
      exit: (code) => throw StateError('exit $code'),
    );
  });

  TerminalPrompter prompter(_Terminal terminal, {Greeting? greeting}) =>
      TerminalPrompter(
        terminal,
        interruption: interruption,
        greeting: greeting,
      );

  group('select', () {
    test('moves with the arrows and chooses with enter', () async {
      final terminal = _Terminal([_down, _down, _up, _other, _enter]);

      final choice = await prompter(terminal).select(
        'Which one?',
        ['a', 'b', 'c'],
        display: (c) => c.toUpperCase(),
      );

      expect(choice, 'b');
      expect(terminal.shown, '? Which one? B\n');
      expect(terminal.raw, isFalse);
      expect(terminal.output.toString(), contains('❯ A\n  B\n  C\n'));
      expect(terminal.output.toString(), endsWith('\x1b[?25h'));
    });

    test('starts at the default, wraps around, and knows j and k', () async {
      final terminal = _Terminal([_key('j'), _down, _key('k'), _enter]);

      expect(
        await prompter(terminal)
            .select('?', ['a', 'b', 'c'], defaultValue: 'c'),
        'a',
      );
    });

    test('writes the answer over a question that wraps', () async {
      final terminal = _Terminal([_down, _enter], columns: 20);

      // "? " and 30 characters and the hint of 31: 63 characters, 4 rows.
      await prompter(terminal).select('x' * 30, ['a', 'b']);

      expect(
        terminal.output.toString(),
        contains('\x1b[6A\r\x1b[J? ${'x' * 30} b\n'),
      );
    });

    test('shortens a label that would wrap', () async {
      final terminal = _Terminal([_enter], columns: 20);

      await prompter(terminal).select('?', ['x' * 40]);

      expect(terminal.output.toString(), contains('❯ ${'x' * 14}…\n'));
    });
  });

  group('multiSelect', () {
    test('selects with space and confirms with enter', () async {
      final terminal = _Terminal([
        _key(' '),
        _down,
        _down,
        _key(' '),
        _up,
        _key(' '),
        _key(' '),
        _enter,
      ]);

      final chosen = await prompter(terminal).multiSelect(
        'Which ones?',
        ['a', 'b', 'c'],
        defaultValues: ['b'],
      );

      expect(chosen, ['a', 'b', 'c']);
      expect(terminal.shown, '? Which ones? a, b, c\n');
      expect(terminal.output.toString(), contains('❯ ◯ a\n  ◉ b\n  ◯ c\n'));
    });

    test('ignores other keys, and draws nothing for them', () async {
      Future<String> outputWith(List<PromptKey> keys) async {
        final terminal = _Terminal(keys);
        await prompter(terminal).multiSelect('Which ones?', ['a', 'b']);
        return '${terminal.output}';
      }

      expect(
        await outputWith([_other, _key('x'), _enter]),
        await outputWith([_enter]),
      );
    });

    test('may choose none', () async {
      final terminal = _Terminal([_enter]);

      expect(await prompter(terminal).multiSelect('?', ['a']), isEmpty);
      expect(terminal.shown, '? ? none\n');
    });
  });

  group('input', () {
    test('takes the typed text, with backspace', () async {
      final terminal = _Terminal([
        ..._typed('my_azz'),
        _backspace,
        _backspace,
        _other,
        ..._typed('pp'),
        _enter,
      ]);

      expect(await prompter(terminal).input('App name'), 'my_app');
      expect(terminal.shown, '? App name my_app\n');
      expect(terminal.output.toString(), contains('\b \b'));
    });

    test('writes the answer over a line that wraps', () async {
      final terminal = _Terminal([..._typed('a' * 21), _enter], columns: 20);

      // "? Name: " and 21 characters: 29 characters, 2 rows.
      await prompter(terminal).input('Name');

      expect(
        terminal.output.toString(),
        contains('\x1b[1A\r\x1b[J? Name ${'a' * 21}\n'),
      );
    });

    test('takes the default for an empty line', () async {
      final terminal = _Terminal([_backspace, _key(' '), _enter]);

      expect(
        await prompter(terminal).input('App name', defaultValue: 'my_app'),
        'my_app',
      );
      expect(terminal.output.toString(), contains('? App name (my_app): '));
    });

    test('Ctrl-D cancels only an empty line, the end of the input any',
        () async {
      final terminal = _Terminal([_key('a'), _ctrlD, _enter]);

      expect(await prompter(terminal).input('Name'), 'a');
      expect(
        prompter(_Terminal([_ctrlD])).input('Name'),
        throwsA(isA<SmfCancelledException>()),
      );
      expect(
        prompter(_Terminal([_key('a'), _end])).input('Name'),
        throwsA(isA<SmfCancelledException>()),
      );
    });
  });

  group('confirm', () {
    test('takes y or n at once, and enter for the default', () async {
      expect(
        await prompter(_Terminal([_other, _key('Y')])).confirm('Go?'),
        isTrue,
      );
      expect(
        await prompter(_Terminal([_key('n')]))
            .confirm('Go?', defaultValue: true),
        isFalse,
      );
      final terminal = _Terminal([_enter]);
      expect(
        await prompter(terminal).confirm('Go?', defaultValue: true),
        isTrue,
      );
      expect(terminal.shown, '? Go? Yes\n');
      expect(terminal.output.toString(), contains('(Y/n)'));
    });
  });

  test('says the greeting before the first question only', () async {
    final terminal = _Terminal([_enter, _enter]);
    final asking = prompter(terminal, greeting: Greeting('Hello!'));

    await asking.confirm('One?');
    await asking.confirm('Two?');

    expect(terminal.output.toString(), startsWith('Hello!\n? One?'));
    expect('Hello!'.allMatches(terminal.output.toString()), hasLength(1));
  });

  test('says no greeting that the run dropped before the first question',
      () async {
    final terminal = _Terminal([_enter]);
    final greeting = Greeting('Hello!');
    final asking = prompter(terminal, greeting: greeting);

    greeting.drop();
    await asking.confirm('Run it now?');

    expect(terminal.output.toString(), startsWith('? Run it now?'));
    expect(terminal.output.toString(), isNot(contains('Hello!')));
  });

  group('cancelling', () {
    final questions = <String, Future<Object?> Function(SmfPrompter p)>{
      'select': (p) => p.select('?', ['a']),
      'multiSelect': (p) => p.multiSelect('?', ['a']),
      'input': (p) => p.input('?'),
      'confirm': (p) => p.confirm('?'),
    };

    for (final MapEntry(key: kind, value: ask) in questions.entries) {
      test('Ctrl-C, Ctrl-D or the end of the input cancels $kind', () async {
        for (final key in [_ctrlC, _ctrlD, _end]) {
          interruption = Interruption(
            signals: const Stream.empty(),
            exit: (code) => throw StateError('exit $code'),
          );
          final terminal = _Terminal([key]);

          await expectLater(
            ask(prompter(terminal)),
            throwsA(isA<SmfCancelledException>()),
          );
          expect(terminal.raw, isFalse);
          expect(terminal.output.toString(), endsWith('\n\x1b[?25h'));
          expect(interruption.interrupted, isTrue);
        }
      });
    }

    test('an interrupted run asks nothing', () async {
      interruption.markInterrupted();
      final terminal = _Terminal(const []);

      await expectLater(
        prompter(terminal).confirm('?'),
        throwsA(isA<SmfCancelledException>()),
      );
      expect(terminal.rawModes, 0);
    });

    test('a signal is left to the interruption', () async {
      final signals = StreamController<ProcessSignal>();
      interruption = Interruption(
        signals: signals.stream,
        exit: (code) => throw StateError('exit $code'),
      )..listen();
      signals.add(ProcessSignal.sigint);
      await pumpEventQueue();

      await expectLater(
        prompter(_Terminal(const [])).input('?'),
        throwsA(isA<SmfCancelledException>()),
      );
      await interruption.close();
    });

    for (final MapEntry(key: kind, value: ask) in questions.entries) {
      test('SIGTERM cancels $kind while it waits for a key under stty',
          () async {
        final signals = StreamController<ProcessSignal>();
        interruption = Interruption(
          signals: signals.stream,
          exit: (code) => throw StateError('exit $code'),
        )..listen();
        addTearDown(interruption.close);
        // The signal comes during the first read, as an event of the event
        // loop, which is how the VM passes a signal on; a key comes only
        // after many reads, as when nobody sits at the terminal.
        final device = _SttyDevice(
          [for (var i = 0; i < 50; i++) -1, 0x0d],
          onRead: (read) {
            if (read == 1) Timer.run(() => signals.add(ProcessSignal.sigterm));
          },
        );
        final asking = TerminalPrompter(
          IoPromptTerminal(device),
          interruption: interruption,
        );

        await expectLater(
          ask(asking),
          throwsA(isA<SmfCancelledException>()),
          reason: 'SIGTERM cancels the question while it waits for a key.',
        );
        expect(interruption.interrupted, isTrue);
        expect(
          device.calls.last,
          "stty 'saved'",
          reason: 'The terminal is back.',
        );
        expect(device.output.toString(), endsWith('\n\x1b[?25h'));
      });
    }

    test('a second signal at a question quits once the terminal is back',
        () async {
      final events = <String>[];
      final signals = StreamController<ProcessSignal>();
      late Interruption quitting;
      // The listener runs in the zone that listens, which catches the exit.
      runZonedGuarded(
        () => quitting = Interruption(
          signals: signals.stream,
          exit: (code) => throw _Exited(code),
          beforeQuit: () => events.add('restore'),
        )..listen(),
        (error, _) => events.add('exit ${(error as _Exited).code}'),
      );
      addTearDown(quitting.close);
      // Two signals before the question looks again, as when a supervisor
      // sends SIGTERM twice in a few milliseconds.
      final device = _SttyDevice(
        [for (var i = 0; i < 50; i++) -1, 0x0d],
        calls: events,
        onRead: (read) {
          if (read == 1) {
            Timer.run(
              () => signals
                ..add(ProcessSignal.sigterm)
                ..add(ProcessSignal.sigterm),
            );
          }
        },
      );
      final asking = TerminalPrompter(
        IoPromptTerminal(device),
        interruption: quitting,
      );

      await expectLater(
        asking.input('?'),
        throwsA(isA<SmfCancelledException>()),
      );
      expect(
        events,
        ['stty -g', 'stty $_raw', "stty 'saved'", 'restore', 'exit 130'],
        reason: 'The run quits only once the terminal has its settings back.',
      );
    });

    test('under stty, a question waits for its key through empty reads',
        () async {
      final device = _SttyDevice([-1, -1, 0x61, -1, 0x0d]);
      final asking = TerminalPrompter(
        IoPromptTerminal(device),
        interruption: interruption,
      );

      expect(await asking.input('Name'), 'a');
      expect(device.calls.last, "stty 'saved'");
    });
  });
}
