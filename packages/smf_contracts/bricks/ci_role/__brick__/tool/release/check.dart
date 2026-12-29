// Checks what the developer has set up for a release, before a build starts,
// and reports every problem at once:
//
//   dart tool/release/check.dart google_play
//
// It fails on a problem, and also when it could not check something, since the
// release would need the same. It changes nothing in the store.
import 'dart:async';
import 'dart:io';

import 'google_play.dart';
import 'release_tools.dart';

Future<void> main(List<String> arguments) async {
  if (arguments case ['google_play']) {
    await runScript(_checkGooglePlay);
  } else {
    stderr.writeln('Usage: dart tool/release/check.dart google_play');
    exitCode = 64;
  }
}

Future<void> _checkGooglePlay() async {
  final found = _Findings();
  final app = await found.of(applicationId);
  await found.of(uploadKeystore);
  await found.of(uploadKeystorePassword);
  final account = await found.of(serviceAccount);
  if (account != null) {
    final token = await found.of(
      () => withRepeats(() => GooglePlay.signIn(account)),
    );
    if (token != null && app != null) {
      // Whoever may open an edit has access to the app.
      final play = GooglePlay(token, app);
      await found.of(() => withRepeats(() => play.lookIntoEdit((_) async {})));
    }
  }
  found.reportFor('Google Play', notSeen: _notSeenForGooglePlay);
}

const _notSeenForGooglePlay = [
  'Whether the service account has the right "Release apps to testing tracks". '
      'Google tells it only at the end of the upload.',
  'Whether Google Play knows your upload key.',
  'Declarations that Play Console still asks for, such as the one on the '
      'advertising ID.',
  'Changes in Play Console that nobody has sent for review. Google may send '
      'them for review along with the release.',
  'Whether the password opens the keystore, whether the alias of the key is '
      '`upload`, and what the packages of the app need for a store. The build '
      'stops for each of them in its first minutes.',
];

/// What the checks of a store found.
class _Findings {
  final _wrong = <Problem>[];
  final _unchecked = <Fault>[];

  /// The result of [check], or `null` when it found a problem.
  Future<T?> of<T>(FutureOr<T> Function() check) async {
    try {
      return await check();
    } on Fault catch (fault) {
      _unchecked.add(fault);
    } on Problem catch (problem) {
      _wrong.add(problem);
    }
    return null;
  }

  /// Reports what the checks of [store] found, and [notSeen], what no check can
  /// see before the release.
  void reportFor(String store, {required List<String> notSeen}) {
    final failed = _wrong.isNotEmpty || _unchecked.isNotEmpty;
    report(
      [
        if (_wrong.isNotEmpty)
          _list('The setup for $store is not complete:', _wrong),
        if (_unchecked.isNotEmpty)
          _list('Could not check the setup for $store:', _unchecked),
        if (!failed) 'The check found no problem in the setup for $store.',
        _list('No check can see this before a release to $store:', notSeen),
      ].join('\n\n'),
      failed: failed,
    );
    if (failed) exitCode = 1;
  }

  String _list(String title, List<Object> items) =>
      [title, '', for (final item in items) '- $item'].join('\n');
}
