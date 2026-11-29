import 'dart:async';
import 'dart:io' as io;

import 'package:smf_contracts/core.dart';
import 'package:smf_pipeline/smf_pipeline.dart';

/// What `smf` does when the user presses Ctrl-C, or the process gets
/// `SIGTERM` on macOS or Linux.
///
/// The first one marks the run [interrupted] and stops the commands it
/// runs, so the pipeline stops at the question that waits for a key, or at
/// its next command or question, deletes what it generated so far, and
/// exits with [SmfExitCodes.cancelled]. Once the app is in its place, the
/// pipeline only warns that `flutter pub get` did not finish there. A
/// second one quits at once: it stops the commands that still run, gives
/// the terminal its settings back, deletes the temporary directories of the
/// run that are still there (see [deleteOnQuit]) and exits with
/// [SmfExitCodes.cancelled].
///
/// A command that owns the terminal, such as a login, gets Ctrl-C itself:
/// see [whileForwarding]. `SIGTERM`, which no terminal passes on, stops it
/// like any other command. A question gets Ctrl-C as a key, and a signal
/// while it waits for one; see `TerminalPrompter`.
final class Interruption {
  /// Creates the interruption of a run that listens to [signals], by default
  /// `SIGINT`, and `SIGTERM` but on Windows, and quits with [exit], by
  /// default `dart:io`'s, after [beforeQuit].
  Interruption({
    Stream<io.ProcessSignal>? signals,
    Never Function(int code)? exit,
    void Function()? beforeQuit,
  })  : _signals = signals,
        _exit = exit ?? io.exit,
        _beforeQuit = beforeQuit;

  final Stream<io.ProcessSignal>? _signals;
  final Never Function(int code) _exit;
  final void Function()? _beforeQuit;
  final List<StreamSubscription<io.ProcessSignal>> _subscriptions = [];
  final Set<io.Process> _processes = {};
  final List<io.Directory> _temporaries = [];
  var _forwarding = 0;
  var _forwardedInterrupts = 0;
  var _interrupted = false;
  void Function()? _leaveQuestion;

  /// How many Ctrl-C quit at once while a command owns the terminal, which
  /// may keep Ctrl-C for itself.
  static const forwardedToQuit = 3;

  /// Whether the user interrupted the run.
  bool get interrupted => _interrupted;

  /// Starts listening to Ctrl-C; listening again changes nothing.
  void listen() {
    if (_subscriptions.isNotEmpty) return;
    for (final signals in [
      if (_signals case final signals?)
        signals
      else ...[
        io.ProcessSignal.sigint.watch(),
        if (!io.Platform.isWindows) io.ProcessSignal.sigterm.watch(),
      ],
    ]) {
      _subscriptions.add(signals.listen(_onSignal));
    }
  }

  /// Stops listening to Ctrl-C.
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
  }

  void _onSignal(io.ProcessSignal signal) {
    if (_forwarding > 0 && signal == io.ProcessSignal.sigint) {
      if (++_forwardedInterrupts >= forwardedToQuit) _quit();
      return;
    }
    if (_interrupted) _quit();
    _interrupted = true;
    _stopCommands();
  }

  void _stopCommands() {
    for (final process in [..._processes]) {
      process.kill();
    }
  }

  /// Quits at once: the run has no time to clean up after itself.
  Never _quit() {
    _interrupted = true;
    _stopCommands();
    try {
      _leaveQuestion?.call();
    } on Object {
      // The terminal is gone; the run quits all the same.
    }
    _beforeQuit?.call();
    final clock = Stopwatch()..start();
    for (final directory in _temporaries) {
      _deleteTemporary(directory, clock);
    }
    _exit(SmfExitCodes.cancelled);
  }

  /// How long quitting at once tries to delete the temporary directories of
  /// the run, in all.
  static const deleteWait = Duration(seconds: 1);

  /// Deletes [directory], trying again for what is left of [deleteWait] on
  /// [clock]: the run may be deleting the directory too, as after the first
  /// Ctrl-C, and a deletion fails at an entry that the other one took.
  static void _deleteTemporary(io.Directory directory, Stopwatch clock) {
    while (directory.existsSync()) {
      try {
        directory.deleteSync(recursive: true);
      } on io.FileSystemException {
        if (clock.elapsed >= deleteWait) return;
        io.sleep(const Duration(milliseconds: 20));
      }
    }
  }

  /// Deletes [directory], which the run created for its temporary files,
  /// if the run quits at once while it is still there. On every other way
  /// out, the run deletes it itself, or keeps it and names it, as the app
  /// so far of a generation that failed.
  void deleteOnQuit(io.Directory directory) => _temporaries.add(directory);

  /// Marks the run interrupted, as when the user cancels a question.
  void markInterrupted() => _interrupted = true;

  /// Throws an [SmfCancelledException] if the user interrupted the run.
  void throwIfInterrupted() {
    if (_interrupted) throw const SmfCancelledException();
  }

  /// Stops [process] if the user interrupts the run before it exits, or
  /// did while it started.
  void track(io.Process process) {
    if (_interrupted) {
      process.kill();
      return;
    }
    _processes.add(process);
    unawaited(process.exitCode.whenComplete(() => _processes.remove(process)));
  }

  /// Runs [question], which holds the terminal in raw mode until it ends: a
  /// run that quits at once meanwhile calls [leave] first, which gives the
  /// terminal its settings back.
  Future<T> whileAsking<T>(
    void Function() leave,
    Future<T> Function() question,
  ) async {
    _leaveQuestion = leave;
    try {
      return await question();
    } finally {
      _leaveQuestion = null;
    }
  }

  /// Runs [body], which runs a command that owns the terminal: while it
  /// runs, Ctrl-C goes to the command alone, which decides what it means,
  /// unless the user presses it [forwardedToQuit] times. The runner tracks
  /// the command too (see [track]), so `SIGTERM` and quitting at once stop
  /// it.
  Future<T> whileForwarding<T>(Future<T> Function() body) async {
    _forwarding++;
    try {
      return await body();
    } finally {
      if (--_forwarding == 0) _forwardedInterrupts = 0;
    }
  }
}
