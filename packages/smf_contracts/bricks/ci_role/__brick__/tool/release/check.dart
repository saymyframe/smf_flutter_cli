// Checks what the developer has set up for a release, before a build starts,
// and reports every problem at once:
//
//   dart tool/release/check.dart google_play
//   dart tool/release/check.dart testflight
//
// It fails on a problem, and also when it could not check something that the
// release needs. It changes nothing in the store.
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'app_store_connect.dart';
import 'google_play.dart';
import 'ios_app.dart';
import 'release_tools.dart';

Future<void> main(List<String> arguments) async {
  switch (arguments) {
    case ['google_play']:
      await runScript(_checkGooglePlay);
    case ['testflight']:
      await runScript(_checkTestFlight);
    case _:
      stderr.writeln(
        'Usage: dart tool/release/check.dart <google_play or testflight>',
      );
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
    _compareWithClock(tracks.values.expand((c) => c).fold(0, max), found);

    // Google shows the releases of an app only some times an hour, for all of
    // its tracks together. A track without one has nothing in review.
    for (final MapEntry(key: track, value: codes) in tracks.entries) {
      if (codes.isEmpty) continue;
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
  'that is in progress stops the upload, and Google may send changes that '
  'nobody has sent for review yet along with this release.',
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

Future<void> _checkTestFlight() async {
  final found = _Findings();
  final app = await found.of(bundleId);
  final text = await found.of(appleKeyText);
  final id = await found.of(appleKeyId);
  final issuer = await found.of(appleIssuerId);
  final team = await found.of(appleTeamId);
  final entitlements = await found.of(entitlementsFile);
  await found.of(entitlementsOfApp);
  if (hasExtension()) found.wrong.add(extensionProblem);
  if (text != null && id != null && issuer != null) {
    final store = AppStoreConnect((text: text, id: id, issuer: issuer));
    await found.of(
      () => app == null
          ? withRepeats(store.tryKey)
          : _askAppStoreConnect(store, app, team, entitlements, found),
    );
  }
  _lookAtEncryption(found);
  found.wrong.addAll(await found.of(storeProblems) ?? const []);
  found.reportFor('TestFlight', notSeen: _notSeenForTestFlight);
}

/// Asks [store] everything that it knows of a release of [app] by [team]. The
/// file [entitlements] has what the app asks for. Either is `null` when the
/// check does not know it.
///
/// The release needs the first answer: the number of the app. It goes on
/// without the others, so one that Apple does not give is no problem, and
/// nobody asks for it twice. Only a [KeyProblem] is one in any answer.
Future<void> _askAppStoreConnect(
  AppStoreConnect store,
  String app,
  String? team,
  String? entitlements,
  _Findings found,
) async {
  String? number;
  Problem? noNumber;
  try {
    number = await withRepeats(() => store.numberOf(app));
  } on Problem catch (problem) {
    if (problem is Fault || problem is AccountProblem) rethrow;
    noNumber = problem;
  }

  try {
    _judgeAppId(await store.appId(app), app, team, entitlements, found);
  } on Problem catch (problem) {
    found.addRefusal(
      problem,
      'Look at developer.apple.com/account, under Identifiers, whether the App '
      'ID `$app` has the capabilities that ${entitlements ?? 'the app'} asks '
      'for. Apple does not sign the app without them.',
    );
  } finally {
    // App Store Connect offers only an App ID of the team for a new app, so
    // the developer reads of a missing App ID first.
    if (noNumber != null) found.addProblem(noNumber);
  }

  if (number == null) return;
  try {
    _compareVersions(await store.approvedVersions(number), found);
  } on Problem catch (problem) {
    found.addRefusal(
      problem,
      'Look there, under Distribution, whether Apple has approved version '
      '${version()} of the app already: then it takes no more builds of it, '
      'and `version` in pubspec.yaml has to be higher.',
    );
  }
}

/// Adds to [found] what [appId], the App ID of [app], lacks for the file
/// [entitlements], or that there is none, and whether it is of another team
/// than [team].
void _judgeAppId(
  AppId? appId,
  String app,
  String? team,
  String? entitlements,
  _Findings found,
) {
  final asked = entitlements == null
      ? const <String>{}
      : keysOf(propertyList(entitlements));
  final needed = [
    for (final MapEntry(key: entitlement, value: capability)
        in capabilities.entries)
      if (asked.contains(entitlement)) capability,
  ];
  if (appId == null) {
    final names = needed.map((capability) => capability.name).join(', ');
    found.wrong.add(
      'Your team has no App ID `$app`. Register it at '
      'developer.apple.com/account, under Identifiers'
      '${names.isEmpty ? '' : ', with the capabilities $names'}. '
      '$testFlightSetup',
    );
    return;
  }
  for (final (:type, :name) in needed) {
    if (appId.capabilities.contains(type)) continue;
    found.wrong.add(
      'The App ID `$app` lacks the capability $name, which $entitlements asks '
      'for, and Apple does not sign the app without it. Turn it on at '
      'developer.apple.com/account, under Identifiers. $testFlightSetup',
    );
  }
  for (final other in asked.difference(capabilities.keys.toSet())) {
    found.notes.add(
      'The check does not know which capability of an App ID the entitlement '
      '`$other` of $entitlements needs. Look at developer.apple.com/account, '
      'under Identifiers, whether `$app` has it.',
    );
  }
  if (team == null || appId.prefix == null) return;
  found.seen.add(_teamOfKey);
  if (appId.prefix == team) return;
  found.notes.add(
    'The App ID `$app` has another prefix than the value of APPLE_TEAM_ID. '
    'Only an old App ID may have one that is not the Team ID. So look in the '
    'membership details whether the value is the Team ID of the team that your '
    'key is of: Apple does not sign the app for another one.',
  );
}

/// Tells in [found] when Apple takes no more builds of the version of the app,
/// since it is no higher than one of the [approved].
void _compareVersions(List<String> approved, _Findings found) {
  if (approved.isEmpty) return;
  final highest = approved.reduce((a, b) => isHigher(a, b) ? a : b);
  final next = version();
  if (isHigher(next, highest)) return;
  found.wrong.add(
    'Apple has approved version $highest of the app for the App Store, and '
    'takes no more builds of it or of a lower one. The next build has version '
    '$next: raise `version` in pubspec.yaml.',
  );
}

/// Tells in [found] what the answer of the app about encryption means for a
/// build.
void _lookAtEncryption(_Findings found) {
  final plist = propertyList(infoPlist);
  final own = usesOwnEncryption(plist);
  if (own == null) {
    found.notes.add(
      'The app does not say whether it uses encryption that is not exempt. So '
      'App Store Connect asks you for each build, and testers do not get the '
      'build before you answer. To answer once for all builds, set '
      '`ITSAppUsesNonExemptEncryption` in $infoPlist: it is a legal statement '
      'of yours. $testFlightSetup',
    );
  } else if (own && !hasEncryptionCode(plist)) {
    found.wrong.add(noEncryptionCode);
  }
}

const _roleOfKey =
    'Whether your key has the role Admin. Apple signs the app for no other '
    'key, and tells it only at the upload.';

const _teamOfKey =
    'Whether the Team ID is that of the team that your key is of.';

const _notSeenForTestFlight = [
  _roleOfKey,
  _teamOfKey,
  accentInName,
  'What Apple finds in the app after the upload, such as a missing text for a '
      'permission. It writes you a mail about it.',
];

/// What the checks of a store found, each once.
class _Findings {
  /// What would stop the release.
  final wrong = <String>{};

  /// What the developer has to know before the release, and may be right.
  final notes = <String>{};

  /// What the checks could see this time, of what they often cannot.
  final seen = <String>{};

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
      addProblem(problem);
    }
    return null;
  }

  /// Adds [problem], which would stop the release. A refusal for the role of
  /// the key shows that role, which the check otherwise cannot see.
  void addProblem(Problem problem) {
    wrong.add(problem.text);
    if (problem is KeyProblem && problem is! AccountProblem) {
      seen.add(_roleOfKey);
    }
  }

  /// Adds [problem], with which a store refused a question that the release
  /// itself does not need. It is something to know, with where to [look], but
  /// for a [KeyProblem], and an [AccountProblem] ends the questions.
  void addRefusal(Problem problem, String look) {
    if (problem is AccountProblem) throw problem;
    if (problem is KeyProblem) {
      addProblem(problem);
    } else {
      notes.add('${problem.text} $look');
    }
  }

  /// Reports what the checks of [store] found, and [notSeen], what no check can
  /// see before the release, without what these have [seen].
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
        _list(
          'No check can see this before a release to $store:',
          notSeen.where((item) => !seen.contains(item)),
        ),
      ].join('\n\n'),
      failed: failed,
    );
    if (failed) exitCode = 1;
  }

  String _list(String title, Iterable<String> items) =>
      [title, '', for (final item in items) '- $item'].join('\n');
}
