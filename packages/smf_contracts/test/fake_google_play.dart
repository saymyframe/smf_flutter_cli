// A Google Play on 127.0.0.1, for the scripts that release an app from CI. It
// keeps to the rules of the edits of the real one and answers in its words, as
// developers quote them from the logs of their releases. It fails a script
// that sends anything else than the API takes: the request gets the answer
// 418, and the test finds what was wrong in FakeGooglePlay.wrong.
import 'dart:convert';
import 'dart:io';

/// A request that the scripts send.
enum Call {
  signIn('POST /token'),
  openEdit('POST edits'),
  deleteEdit('DELETE edits/#'),
  sendBundle('POST upload edits/#/bundles'),
  setTrack('PUT edits/#/tracks/internal'),
  readTrack('GET edits/#/tracks/internal'),
  readTracks('GET edits/#/tracks'),
  readReleases('GET tracks/*/releases'),
  commit('POST edits/#:commit');

  const Call(this.pattern);

  /// The method and the path below the app, with `#` for the id of an edit and
  /// `*` for the name of a track.
  final String pattern;
}

/// What goes wrong with one request.
sealed class Trouble {
  const Trouble();
}

/// The fake answers [status] with [body], and does nothing else.
final class Answers extends Trouble {
  const Answers(this.status, this.body, {this.location});

  /// The error of the API with [status], [message] and [reason], the code that
  /// a few of its errors have in their details.
  Answers.error(int status, String message, {String? reason})
      : this(
          status,
          jsonEncode({
            'error': {
              'code': status,
              'message': message,
              'status': status == 403 ? 'PERMISSION_DENIED' : 'INVALID',
              if (reason != null)
                'details': [
                  {
                    '@type': 'type.googleapis.com/google.rpc.ErrorInfo',
                    'reason': reason,
                    'domain': 'androidpublisher.googleapis.com',
                  },
                ],
            },
          }),
        );

  final int status;
  final String body;

  /// Where the answer sends the request, or `null` for one that sends it
  /// nowhere.
  final String? location;
}

/// The connection breaks: before the fake does what the request asks for, or
/// after it, when [done].
final class Breaks extends Trouble {
  const Breaks({this.done = false});

  final bool done;
}

/// The fake never answers.
final class Hangs extends Trouble {
  const Hangs();
}

/// Somebody else changes the app right before the request, so that the open
/// edit is lost.
final class ChangedByOthers extends Trouble {
  const ChangedByOthers();
}

/// A release on the internal track.
typedef Release = ({int versionCode, String status, bool sentForReview});

/// A release on another track, with the end of its `releaseLifecycleState`.
typedef OtherRelease = ({String name, int versionCode, String state});

/// The fake, with one app and one service account.
final class FakeGooglePlay {
  FakeGooglePlay._(this._server, this._publicKey, this.app, this.email) {
    _server.listen(_handle, onError: (Object _) {});
  }

  /// Starts a fake with the app [app], for the service account [email], whose
  /// key has the public part in the file [publicKey].
  static Future<FakeGooglePlay> start({
    required String publicKey,
    required String app,
    required String email,
  }) async =>
      FakeGooglePlay._(
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
        publicKey,
        app,
        email,
      );

  final HttpServer _server;
  final String _publicKey;

  /// The id of the only app that the account sees.
  final String app;

  final String email;

  int get port => _server.port;

  /// The bytes that a script has to send as the app bundle.
  List<int> bundle = const [];

  /// The version code that the fake reads in [bundle].
  int versionCode = 4711;

  /// Whether nobody has released the app yet, so that it takes only drafts.
  bool draftApp = false;

  /// Whether a person has to send the changes of the app for review.
  bool reviewByHand = false;

  /// Whether Google reviews changes of the app that are no release.
  bool inReview = false;

  /// The tracks of the app next to the internal one, with their releases.
  final otherTracks = <String, List<OtherRelease>>{
    'production': [],
    'beta': [],
    'alpha': [],
  };

  /// What goes wrong with the next requests of each kind, `null` for nothing.
  final trouble = <Call, List<Trouble?>>{};

  /// The requests, in their order.
  final calls = <Call>[];

  /// The releases of the internal track, in their order.
  final released = <Release>[];

  /// The version codes that Google Play knows from other files than [bundle].
  final codesOfOtherFiles = <int>{};

  /// What a script did that the API does not take.
  final wrong = <String>[];

  /// The tokens and the signed texts that the scripts got and sent. They are as
  /// secret as the key of the account.
  final secrets = <String>[];

  /// The one open edit of the account, with the version code of its bundle and
  /// the release that it puts on the internal track.
  ({int id, int? versionCode, Release? release})? _edit;
  int _edits = 0;

  Future<void> close() => _server.close(force: true);

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    try {
      final body = await request.expand((bytes) => bytes).toList();
      final (call, edit) = _callOf(request);
      calls.add(call);
      final planned = trouble[call] ?? [];
      final next = planned.isEmpty ? null : planned.removeAt(0);
      switch (next) {
        case Answers(:final status, body: final text, :final location):
          // An error may have what the request had in it.
          final sent = call == Call.signIn
              ? Uri.splitQueryString(utf8.decode(body))['assertion']!
              : request.headers.value('authorization')!;
          if (call == Call.signIn) secrets.add(sent);
          if (location != null) response.headers.set('location', location);
          response
            ..statusCode = status
            ..write(text.replaceAll('<what the request sent>', sent));
          return await response.close();
        case Hangs():
          return;
        case Breaks(done: false):
          return await _drop(response);
        case ChangedByOthers():
          _edit = null;
        case Breaks() || null:
      }
      final answer = await _answer(call, edit, request, body);
      if (next is Breaks) return await _drop(response);
      response
        ..statusCode = answer.status
        ..headers.contentType = ContentType.json
        ..write(answer.body);
      await response.close();
    } on _Wrong catch (error) {
      wrong.add(error.text);
      response.statusCode = 418;
      await response.close();
    } on IOException {
      // The script gave up on the request.
    }
  }

  Future<void> _drop(HttpResponse response) async =>
      (await response.detachSocket(writeHeaders: false)).destroy();

  /// Which request [request] is, and the id of its edit.
  (Call, int?) _callOf(HttpRequest request) {
    final HttpRequest(:method, :uri) = request;
    if (request.headers.value('host') == 'oauth2.googleapis.com') {
      _check('$method $uri', Call.signIn.pattern);
      return (Call.signIn, null);
    }
    _check(
      request.headers.value('host'),
      'androidpublisher.googleapis.com',
    );
    final match = RegExp(
      '^(/upload)?/androidpublisher/v3/applications/([^/]+)/'
      r'((?:edits|tracks/).*)$',
    ).firstMatch(uri.path);
    if (match == null) throw _Wrong('No such request: $method $uri');
    final id = RegExp(r'(?<=^edits/)\d+').firstMatch(match[3]!)?[0];
    final path = match[3]!
        .replaceFirst(RegExp(r'(?<=^edits/)\d+'), '#')
        .replaceFirst(RegExp('(?<=^tracks/)[^/]+'), '*');
    final pattern = '$method ${match[1] == null ? '' : 'upload '}$path';
    final call = Call.values.where((c) => c.pattern == pattern).firstOrNull;
    if (call == null) throw _Wrong('No such request: $method $uri');
    return (call, id == null ? null : int.parse(id));
  }

  Future<Answers> _answer(
    Call call,
    int? edit,
    HttpRequest request,
    List<int> body,
  ) async {
    if (call == Call.signIn) return _signIn(request, body);
    _check(
      secrets.contains(
        request.headers.value('authorization')?.replaceFirst('Bearer ', ''),
      ),
      true,
    );
    final package = request.uri.path.split('/applications/')[1].split('/')[0];
    if (package != app) {
      return Answers.error(404, 'Package not found: $package.');
    }
    final query = request.uri.queryParameters;
    if (call == Call.openEdit) {
      _edit = (id: ++_edits, versionCode: null, release: null);
      return _json({'id': '$_edits', 'expiryTimeSeconds': '1798550000'});
    }
    if (call == Call.readReleases) {
      final segments = request.uri.pathSegments;
      return _releasesOn(segments[segments.length - 2]);
    }
    final open = _edit;
    if (open == null || edit != open.id) {
      return Answers.error(400, 'This Edit has been deleted.');
    }
    switch (call) {
      case Call.signIn || Call.openEdit || Call.readReleases:
        throw StateError('$call has its answer above.');
      case Call.deleteEdit:
        _edit = null;
        return const Answers(204, '');
      case Call.sendBundle:
        _check('$query', '{uploadType: media}');
        _check(
          request.headers.value('content-type'),
          'application/octet-stream',
        );
        if (base64.encode(body) != base64.encode(bundle)) {
          throw _Wrong('Got ${body.length} bytes that are not the bundle.');
        }
        // It takes the same file again, also after its release.
        if (codesOfOtherFiles.contains(versionCode)) {
          return Answers.error(
            403,
            'Version code $versionCode has already been used.',
          );
        }
        _edit = (id: open.id, versionCode: versionCode, release: null);
        return _json({
          'versionCode': versionCode,
          'sha1': '5f3c',
          'sha256': '9be1',
        });
      case Call.setTrack:
        _check(
          request.headers.contentType?.mimeType,
          'application/json',
        );
        final track = jsonDecode(utf8.decode(body));
        final status = switch (track) {
          {'releases': [{'status': final String status}]} => status,
          _ => throw _Wrong('A track without a release: $track'),
        };
        _check(
          jsonEncode(track),
          jsonEncode({
            'track': 'internal',
            'releases': [
              {
                'versionCodes': ['${open.versionCode}'],
                'status': status,
              },
            ],
          }),
        );
        _check({'completed', 'draft'}.contains(status), true);
        _edit = (
          id: open.id,
          versionCode: open.versionCode,
          release: (
            versionCode: open.versionCode!,
            status: status,
            sentForReview: true,
          ),
        );
        return _json(track);
      case Call.readTrack:
        return _json(_internalTrack());
      case Call.readTracks:
        return _json({
          'kind': 'androidpublisher#tracksListResponse',
          'tracks': [
            _internalTrack(),
            for (final MapEntry(key: track, value: releases)
                in otherTracks.entries)
              {
                'track': track,
                if (releases.isNotEmpty)
                  'releases': [
                    for (final release in releases)
                      {
                        'name': release.name,
                        'versionCodes': ['${release.versionCode}'],
                        'status': 'completed',
                      },
                  ],
              },
          ],
        });
      case Call.commit:
        return _commit(open.release, query);
    }
  }

  /// The internal track, as an edit shows it.
  Map<String, Object?> _internalTrack() => {
        'track': 'internal',
        if (released.isNotEmpty)
          'releases': [
            // A release that somebody prepares has no version code yet.
            {'name': 'Next', 'status': 'draft'},
            for (final release in released.reversed)
              {
                'versionCodes': ['${release.versionCode}'],
                'status': release.status,
              },
          ],
      };

  /// The releases on [track] with how far each is in the review. A track
  /// without a release has an empty answer.
  Answers _releasesOn(String track) {
    final releases = track == 'internal'
        ? [
            for (final release in released)
              (
                name: '${release.versionCode} (1.0.0)',
                versionCode: release.versionCode,
                state: 'PUBLISHED',
              ),
          ]
        : otherTracks[track];
    if (releases == null) return Answers.error(404, 'Track not found.');
    return _json({
      if (releases.isNotEmpty)
        'releases': [
          for (final (:name, :versionCode, :state) in releases)
            {
              'releaseName': name,
              'track': track,
              'activeArtifacts': [
                {'versionCode': versionCode},
              ],
              'releaseLifecycleState': 'RELEASE_LIFECYCLE_STATE_$state',
            },
        ],
    });
  }

  /// Checks the signed text of [body] as Google does, and gives a token for it.
  Future<Answers> _signIn(HttpRequest request, List<int> body) async {
    _check(
      request.headers.value('content-type'),
      'application/x-www-form-urlencoded',
    );
    final form = Uri.splitQueryString(utf8.decode(body));
    _check(form['grant_type'], 'urn:ietf:params:oauth:grant-type:jwt-bearer');
    final signed = form['assertion']!;
    secrets.add(signed);
    final [header, claims, signature] = [
      for (final part in signed.split('.'))
        base64Url.decode(base64Url.normalize(part)),
    ];
    final {'alg': alg, 'typ': typ} =
        jsonDecode(utf8.decode(header)) as Map<String, Object?>;
    _check('$alg $typ', 'RS256 JWT');
    final claimed = jsonDecode(utf8.decode(claims)) as Map<String, Object?>;
    final issued = claimed['iat']! as int;
    final expected = {
      'iss': email,
      'scope': 'https://www.googleapis.com/auth/androidpublisher',
      'aud': 'https://oauth2.googleapis.com/token',
      'iat': issued,
      // The longest that Google allows.
      'exp': issued + 3600,
    };
    _check('$claimed', '$expected');
    final now = DateTime.now().millisecondsSinceEpoch / 1000;
    _check((now - issued).abs() < 60, true);
    if (!await _isSignedByAccount(signed, signature)) {
      return const Answers(
        400,
        '{"error":"invalid_grant","error_description":"Invalid JWT '
        'Signature."}',
      );
    }
    final token = 'ya29.c.token-of-the-test-${secrets.length}';
    secrets.add(token);
    return _json({
      'access_token': token,
      'expires_in': 3599,
      'token_type': 'Bearer',
    });
  }

  Future<bool> _isSignedByAccount(String signed, List<int> signature) async {
    final directory = Directory.systemTemp.createTempSync('fake_google_play');
    try {
      final text = File('${directory.path}/text')
        ..writeAsStringSync(signed.substring(0, signed.lastIndexOf('.')));
      final file = File('${directory.path}/signature')
        ..writeAsBytesSync(signature);
      final result = await Process.run('openssl', [
        'dgst',
        '-sha256',
        '-verify',
        _publicKey,
        '-signature',
        file.path,
        text.path,
      ]);
      return result.exitCode == 0;
    } finally {
      directory.deleteSync(recursive: true);
    }
  }

  Answers _commit(Release? release, Map<String, String> query) {
    final byHand = query['changesNotSentForReview'] == 'true';
    // Without the first parameter, the release cancels a review in progress.
    final expected = {
      'changesInReviewBehavior': 'ERROR_IF_IN_REVIEW',
      if (byHand) 'changesNotSentForReview': 'true',
    };
    _check('$query', '$expected');
    if (release == null) throw _Wrong('A commit without a release.');
    if (draftApp && release.status != 'draft') {
      return Answers.error(
        400,
        'Only releases with status draft may be created on draft app.',
      );
    }
    final releases = otherTracks.values.expand((releases) => releases);
    if (inReview || releases.any((release) => release.state == 'IN_REVIEW')) {
      return Answers.error(
        400,
        'You already have changes in review. Cancel this review or wait for it '
        'to complete before you try again.',
        reason: 'CHANGES_ALREADY_IN_REVIEW',
      );
    }
    if (reviewByHand && !byHand) {
      return Answers.error(
        400,
        'Changes cannot be sent for review automatically. Please set the query '
        'parameter changesNotSentForReview to true. Once committed, the '
        'changes in this edit can be sent for review from the Google Play '
        'Console UI.',
      );
    }
    if (!reviewByHand && byHand) {
      return Answers.error(
        400,
        'Changes are sent for review automatically. The query parameter '
        'changesNotSentForReview must not be set.',
      );
    }
    released
      ..removeWhere((r) => r.versionCode == release.versionCode)
      ..add(
        (
          versionCode: release.versionCode,
          status: release.status,
          sentForReview: !byHand,
        ),
      );
    final id = _edit!.id;
    _edit = null;
    return _json({'id': '$id'});
  }

  static Answers _json(Object? value) => Answers(200, jsonEncode(value));

  static void _check(Object? actual, Object? expected) {
    if (actual != expected) throw _Wrong('Got $actual, not $expected.');
  }
}

/// A request that the API does not take.
final class _Wrong implements Exception {
  _Wrong(this.text);

  final String text;
}
