// Checks what the developer has set up for a release, before a build starts,
// and reports every problem at once:
//
//   dart tool/release/check.dart google_play
//
// It fails on a problem, and also when it could not check something that the
// release needs. It changes nothing in the store.
import 'dart:async';
import 'dart:io';
import 'dart:math';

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
      await found.of(
        () => withRepeats(
          () => play.lookIntoEdit((edit) => _lookAtReleases(play, edit, found)),
        ),
      );
    }
  }
  found.reportFor('Google Play', notSeen: _notSeenForGooglePlay);
}

/// Adds to [found] what the releases of the app mean for the next one: a review
/// stops it, and the rest is for the developer to judge.
///
/// The release itself needs none of these answers. So one that Google does not
/// give is no problem either, and nobody asks for it twice. A track that Google
/// refuses to show hides no review on another.
Future<void> _lookAtReleases(
  GooglePlay play,
  String edit,
  _Findings found,
) async {
  try {
    final tracks = await play.tracks(edit);
    final codes = tracks.values.expand((codes) => codes);
    _compareWithClock(codes.fold(0, max), found);

    for (final track in tracks.keys) {
      try {
        _judge(await play.releasesOn(track), track, found);
      } on Refusal catch (refusal) {
        _sendToPlayConsole(refusal, found);
      }
    }
  } on Problem catch (problem) {
    _sendToPlayConsole(problem, found);
  }
}

/// Adds to [found] what the review of [releases], those on [track], means.
void _judge(
  List<({String name, String state})> releases,
  String track,
  _Findings found,
) {
  for (final (:name, :state) in releases) {
    if (state == 'IN_REVIEW' || state == 'QUEUED') {
      found.wrong.add('$reviewInProgress Then start the release again.');
    } else if (state == 'NOT_SENT_FOR_REVIEW') {
      found.notes.add(
        'Nobody has sent the release "$name" on the track `$track` for review '
        'yet. Google may send it along with this release: stop this one if '
        'that has to wait.',
      );
    }
  }
}

/// Adds to [found] where to see the releases that Google did not show for
/// [problem].
void _sendToPlayConsole(Problem problem, _Findings found) => found.notes.add(
  '${problem.text} Look in Play Console, under Publishing overview. A review '
  'that is in progress stops the upload, and Google may send what waits there '
  'for review along with this release.',
);

/// Tells in [found] when the build gets a lower version code than [highest],
/// the highest of the app so far.
///
/// That is no problem, since the check cannot see the command of the build: it
/// may add a number to the clock already, as it has to for such an app.
void _compareWithClock(int highest, _Findings found) {
  final date = Process.runSync('date', ['-u', '+%y%j%H%M']);
  final clock = int.parse('${date.stdout}'.trim());
  if (highest <= clock) return;
  final extra = ((highest - clock) ~/ 1000000 + 1) * 1000000;
  found.notes.add(
    'The app has the version code $highest in Google Play, which takes no '
    'lower one. The clock gives a build $clock now. Unless the command that '
    'builds the app bundle adds a number to the clock already, stop this '
    'release, write '
    '`--build-number \$(( \$(date -u +%y%j%H%M) + $extra ))` there, and start a '
    'new one with that change. 2100000000 is the highest code that Google Play '
    'takes.',
  );
}

const _notSeenForGooglePlay = [
  'Whether the service account has the right "Release apps to testing tracks". '
      'Google tells it only at the end of the upload.',
  'Whether Google Play knows your upload key.',
  'Declarations that Play Console still asks for, such as the one on the '
      'advertising ID.',
  'Changes in Play Console that are no release, such as those of the store '
      'listing. Google may send them for review along with the release. If it '
      'reviews some already, the upload stops, so that it does not cancel the '
      'review.',
  'Whether the password opens the keystore, whether the alias of the key is '
      '`upload`, and what the packages of the app need for a store. The build '
      'stops for each of them in its first minutes.',
];

/// What the checks of a store found, each once.
class _Findings {
  /// What would stop the release.
  final wrong = <String>{};

  /// What the developer has to know before the release, and may be right.
  final notes = <String>{};

  final _unchecked = <String>{};

  /// The result of [check], or `null` when it found a problem.
  Future<T?> of<T>(FutureOr<T> Function() check) async {
    try {
      return await check();
    } on PassingFault catch (fault) {
      _unchecked.add('${fault.text} Start the release again later.');
    } on Fault catch (fault) {
      _unchecked.add(fault.text);
    } on Problem catch (problem) {
      wrong.add(problem.text);
    }
    return null;
  }

  /// Reports what the checks of [store] found, and [notSeen], what no check can
  /// see before the release.
  void reportFor(String store, {required List<String> notSeen}) {
    final failed = wrong.isNotEmpty || _unchecked.isNotEmpty;
    report(
      [
        if (wrong.isNotEmpty) _list('A release to $store would fail:', wrong),
        if (_unchecked.isNotEmpty)
          _list(
            'Could not check the setup for $store, which may be right all the '
            'same:',
            _unchecked,
          ),
        if (!failed) 'The check found no problem in the setup for $store.',
        if (notes.isNotEmpty)
          _list('Look at this before the release goes on:', notes),
        _list('No check can see this before a release to $store:', notSeen),
      ].join('\n\n'),
      failed: failed,
    );
    if (failed) exitCode = 1;
  }

  String _list(String title, Iterable<String> items) =>
      [title, '', for (final item in items) '- $item'].join('\n');
}
