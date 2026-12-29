// Sends the app bundle of prod to the internal track of Google Play, where your
// testers get it, with the service account of GOOGLE_PLAY_SERVICE_ACCOUNT:
//
//   dart tool/release/upload_to_google_play.dart
//
// The script does all of it in one edit of the app, which changes nothing until
// its commit. So after a fault that may pass, it starts again with a new edit.
// Google Play takes the same file again then, but no other file with the same
// version code.
import 'dart:io';

import 'google_play.dart';
import 'release_tools.dart';

/// The app bundle of the flavor `prod`, whose name is in the path twice.
const _bundle = 'build/app/outputs/bundle/prodRelease/app-prod-release.aab';

Future<void> main() => runScript(() async {
  final bundle = File(_bundle);
  if (!bundle.existsSync()) {
    throw Problem(
      'There is no $_bundle. Build the app bundle first: the section '
      'Continuous integration of README.md has the command.',
    );
  }
  final release = _Release(bundle, applicationId(), serviceAccount());
  final versionCode = await release.run();
  report(release.outcome(versionCode));
});

class _Release {
  _Release(this._bundle, this._app, this._account);

  final File _bundle;
  final String _app;
  final ServiceAccount _account;

  /// Whether Google Play takes only a draft of a release from this app.
  bool _asDraft = false;

  /// Whether Google Play wants a person to send the changes for review.
  bool _reviewByHand = false;

  /// The version code of a commit that got no answer: it may have worked.
  int? _unanswered;

  /// Releases the app, in the way that Google Play asks for, and returns its
  /// version code.
  Future<int> run() async {
    while (true) {
      try {
        return await withRepeats(_attempt);
      } on Problem catch (problem) {
        if (problem is Refusal && _takesItAnotherWay(problem)) continue;
        if (_unanswered != null) {
          throw Problem(
            '${problem.text} The release with version code $_unanswered may '
            'have worked all the same: look under Internal testing in Play '
            'Console before you release again.',
          );
        }
        if (problem is PassingFault) {
          throw Problem(
            '${problem.text} Nothing was released. Repeat only the upload '
            'later, which sends the same app bundle again.',
          );
        }
        rethrow;
      }
    }
  }

  /// Whether Google Play takes the release in another way than it was sent, as
  /// [refusal] says. The next attempt then sends it so.
  bool _takesItAnotherWay(Refusal refusal) {
    if (!_asDraft && refusal.has(_onlyDrafts)) {
      say('Google Play takes only a draft from this app. Sending one.');
      return _asDraft = true;
    }
    if (!_reviewByHand && refusal.has(_onlyByHand)) {
      say('Google Play wants a review by hand. Releasing again for it.');
      return _reviewByHand = true;
    }
    return false;
  }

  static const _onlyDrafts =
      'Only releases with status draft may be created on draft app.';
  static const _onlyByHand =
      'Please set the query parameter changesNotSentForReview to true.';

  /// Releases the app in an edit of its own.
  Future<int> _attempt() async {
    final play = GooglePlay(await GooglePlay.signIn(_account), _app);
    // A second release after a commit that worked would fail.
    if (_unanswered case final versionCode?) {
      if (await play.lookIntoEdit((edit) => play.trackHas(edit, versionCode))) {
        return versionCode;
      }
    }

    final edit = await play.openEdit();
    final size = (_bundle.lengthSync() / 1000000).toStringAsFixed(1);
    say('Sending ${_bundle.path}, $size MB.');
    final versionCode = await _sendBundle(play, edit);
    say('Google Play has the app bundle, with version code $versionCode.');
    await play.setTrack(edit, versionCode, asDraft: _asDraft);
    try {
      await play.commit(edit, reviewByHand: _reviewByHand);
    } on LostEdit {
      rethrow;
    } on PassingFault {
      _unanswered = versionCode;
      rethrow;
    }
    return versionCode;
  }

  Future<int> _sendBundle(GooglePlay play, String edit) async {
    try {
      return await play.sendBundle(edit, _bundle);
    } on Refusal catch (refusal) {
      // The commit without an answer may have worked only just now, so the next
      // attempt looks at the track again.
      if (_unanswered != null && refusal.has('already been used')) {
        throw PassingFault(refusal.text);
      }
      rethrow;
    }
  }

  /// What the developer reads about the release with [versionCode].
  String outcome(int versionCode) {
    if (!_asDraft && !_reviewByHand) {
      return 'Version code $versionCode is on the internal track of Google '
          'Play. The testers whom you added there have it within minutes. For '
          'the first release, add their email addresses under Internal testing '
          'in Play Console, on the tab Testers, and send them the link from '
          'there, which may take some hours to work.';
    }
    return [
      'Version code $versionCode is uploaded, not released: your testers do '
          'not get it yet.',
      if (_asDraft)
        'Google Play takes only a draft from an app that is still a draft '
            'itself. Open the release under Internal testing in Play Console, '
            'and roll it out there.',
      if (_reviewByHand)
        'Google Play wants a person to send the changes of this app for '
            'review. Do it in Play Console, under Publishing overview.',
    ].join(' ');
  }
}
