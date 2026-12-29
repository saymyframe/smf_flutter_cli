// Google Play, as the scripts of a release use it.
//
// Its API changes an app in an edit: a script opens an edit, puts the changes
// into it and commits it, and nothing changes before the commit. An account has
// one open edit for an app. Google drops it once the account opens another, or
// once somebody else changes the app, such as a person in Play Console.
//
// https://developers.google.com/android-publisher/edits
import 'dart:convert';
import 'dart:io';

import 'release_tools.dart';

/// The id of the app in Google Play, that of the flavor `prod`: the
/// `applicationId` of the flavor or else of the app, and the suffix of the
/// flavor. When you rename the flavor, change its name here too.
String applicationId() {
  const path = 'android/app/build.gradle.kts';
  final file = File(path);
  final code = _withoutComments(
    file.existsSync() ? file.readAsStringSync() : '',
  );
  final flavors = _blockAfter(RegExp(r'\bproductFlavors\s*\{'), code);
  final prod = _blockAfter(RegExp(r'\(\s*"prod"\s*\)\s*\{'), flavors ?? '');
  if (flavors != null && prod == null) {
    throw Problem(
      'The script found no flavor `prod` in $path, and that is the one that a '
      'release builds. If you renamed it, the section Continuous integration '
      'of README.md names the scripts that need the new name too.',
    );
  }
  final idOfApp = _textOf(
    'applicationId',
    code.replaceFirst(flavors ?? '', ''),
  );
  final id = _textOf('applicationId', prod ?? '') ?? idOfApp;
  if (id == null) {
    throw Problem(
      'The script found no `applicationId = "<the id of the app>"` in $path, '
      'so it does not know which app to release.',
    );
  }
  if ('$id.'.startsWith('com.example.')) {
    throw Problem(
      'The id of the app, `$id`, is under `com.example`, and Google Play takes '
      'no such app. Give the app an id of your own, which you cannot change '
      'after its first release: see the section Signing of README.md.',
    );
  }
  return '$id${_textOf('applicationIdSuffix', prod ?? '') ?? ''}';
}

/// [code] without its comments. Two slashes inside a string, as in an address,
/// start none.
String _withoutComments(String code) => code.replaceAllMapped(
  RegExp(r'"(?:\\.|[^"\\])*"|/\*.*?\*/|//[^\n]*', dotAll: true),
  (part) => part[0]!.startsWith('"') ? part[0]! : '',
);

/// What [code] has between the brace at the end of [start] and the brace that
/// closes it, or `null` without a match.
String? _blockAfter(RegExp start, String code) {
  final open = start.firstMatch(code);
  if (open == null) return null;
  var depth = 1;
  // A brace inside a string opens and closes nothing.
  final stringsAndBraces = RegExp(r'"(?:\\.|[^"\\])*"|[{}]');
  for (final part in stringsAndBraces.allMatches(code, open.end)) {
    if (part[0] == '{') depth++;
    if (part[0] == '}') depth--;
    if (depth == 0) return code.substring(open.end, part.start);
  }
  return null;
}

/// The id, or a part of one, that [code] gives the property [name].
String? _textOf(String name, String code) =>
    RegExp('\\b$name\\s*=\\s*"([\\w.]+)"').firstMatch(code)?[1];

/// The account that sends the app, from its JSON key.
typedef ServiceAccount = ({String email, String privateKey});

/// The service account of `GOOGLE_PLAY_SERVICE_ACCOUNT`.
ServiceAccount serviceAccount() {
  const name = 'GOOGLE_PLAY_SERVICE_ACCOUNT';
  final key = _objectIn(secret(name, 'the JSON key of your service account'));
  if (key case {
    'type': 'service_account',
    'client_email': final String email,
    'private_key': final String privateKey,
  }) {
    hide(privateKey);
    hide(email);
    if (email.startsWith('firebase-adminsdk')) {
      throw Problem(
        '$name is the key of the Firebase Admin SDK, which can read and change '
        'all data of your Firebase project. Make a service account that only '
        'sends the app to Google Play. $googlePlaySetup',
      );
    }
    return (email: email, privateKey: privateKey);
  }
  throw Problem(
    '$name is not the JSON key of a service account. Copy the whole file that '
    'Google Cloud gave you for the key. $googlePlaySetup',
  );
}

/// The JSON object in [text], or an empty one.
Map<String, Object?> _objectIn(String text) {
  try {
    // Some editors put a byte order mark at the start, which trim removes.
    if (jsonDecode(text.trim()) case final Map<String, Object?> json) {
      return json;
    }
  } on FormatException {
    // The error has the text in it, so nothing passes it on.
  }
  return const {};
}

/// The requests of a release, each with what the developer reads when Google
/// refuses it, and with what to do about it.
///
/// Google has no code for most refusals: a version code that is used and a
/// right that is missing are both `403 PERMISSION_DENIED`. So [advice] goes by
/// a part of the words of Google, or by a code where there is one, and the
/// first that fits counts. The empty text fits every refusal.
enum Request {
  signIn('Google did not sign the service account in', {
    'reasonable timeframe':
        'The clock of this machine is wrong: set it, and try again.',
    '':
        'Somebody may have deleted the key or the account. Make a new JSON key '
        'in Google Cloud, and give it to CI. $googlePlaySetup',
  }),
  openEdit('Google Play did not open the app', {
    'Package not found':
        'There are two causes. Either Play Console has no app with this '
        'package name: create the app there, in the developer account that '
        'invited the service account. Or the app is older than April 2026, when '
        'the form for a new app did not ask for the package name: then upload '
        'its first app bundle by hand, under Internal testing in Play Console. '
        '$googlePlaySetup',
    'does not have permission':
        'The service account has no access to the app. Invite its email '
        'address in Play Console, under Users and permissions, with the right '
        '"Release apps to testing tracks" for this app. After you did, Google '
        'may take up to two days to let the account in. $googlePlaySetup',
    'SERVICE_DISABLED': _disabledApi,
    'has not been used in project': _disabledApi,
    'already in use by another Developer account':
        'Make a Google Cloud project for this developer account alone, with a '
        'service account of its own. $googlePlaySetup',
  }),
  sendBundle('Google Play did not take the app bundle', {
    'already been used':
        'Google Play takes a version code for one app bundle only, also when '
        'the release with that bundle failed. Look under Internal testing in '
        'Play Console whether an earlier run released it. If not, start the '
        'release again from the build, which gets a new version code from the '
        'clock.',
    'debug mode':
        'The debug key signed the app bundle, and not your upload key: see the '
        'section Signing of README.md.',
    'wrong key': _otherUploadKey,
    'upload certificate': _otherUploadKey,
  }),
  setTrack('Google Play did not put the app bundle on the internal track'),
  commit('Google Play did not release the app bundle', {
    'does not have permission':
        'The service account may not release the app. Give it the right '
        '"Release apps to testing tracks" for this app in Play Console, under '
        'Users and permissions. After you did, or after you invited the '
        'account, Google may take up to two days to know of it. $_uploadAgain '
        '$googlePlaySetup',
    'CHANGES_ALREADY_IN_REVIEW': '$reviewInProgress $_uploadAgain',
    'existing users to upgrade':
        'If a later run has released a newer build already, nothing is left to '
        'do. Otherwise the app has a higher version code from before. The '
        r'build takes its code from the clock: `--build-number $(date -u '
        r'+%y%j%H%M)`. Add a fixed number to it in the command that builds the '
        'app bundle, and start a new release with that change. The check at '
        'the start of a release tells the highest code of the app and a number '
        'that is large enough. 2100000000 is the highest code that Google Play '
        'takes.',
    'advertising ID':
        'Play Console asks whether the app uses the advertising ID, and the '
        'answer has to fit the app, where ads and analytics may use it. '
        'Correct the answer there, under App content. $_uploadAgain',
    '':
        'If Google asks for a declaration, make it in Play Console, under App '
        'content. $_uploadAgain',
  }),
  readTrack('Google Play did not show the internal track'),
  readReleases('Google Play did not show the releases of the app'),
  deleteEdit('Google Play did not delete the edit');

  const Request(this.failure, [this.advice = const {}]);

  final String failure;
  final Map<String, String> advice;
}

const _disabledApi =
    'Enable the Google Play Android Developer API in the Google Cloud project '
    'of the service account, and try again after some minutes. '
    '$googlePlaySetup';

const _otherUploadKey =
    'Google Play knows this app by another upload key, that of its first app '
    'bundle. Give CI the keystore with that key. If it is lost, the owner of '
    'the developer account can reset it: see the section Signing of README.md.';

/// What stops a release while Google reviews the app.
const reviewInProgress =
    'Google reviews changes of this app at the moment, and a release would '
    'cancel that review. Wait until the review ends, or cancel it yourself in '
    'Play Console, under Publishing overview.';

const _uploadAgain =
    'Then repeat only the upload, which sends the same app bundle again.';

/// An answer with which Google refuses a request.
class Refusal extends Problem {
  Refusal(this.request, this.status, this.words, this.reasons) : super('');

  final Request request;
  final int status;

  /// What Google says, in English.
  final String words;

  /// The codes that Google gives as the reasons.
  final Set<String> reasons;

  /// Whether Google says [sign], or gives it as a reason.
  bool has(String sign) => words.contains(sign) || reasons.contains(sign);

  @override
  String get text {
    final sign = request.advice.keys.where(has).firstOrNull;
    final failure = _failure(request, status, words);
    return sign == null ? failure : '$failure ${request.advice[sign]}';
  }
}

String _failure(Request request, int status, String words) =>
    '${request.failure}${words.isEmpty ? '' : ': "$words"'} ($status).';

/// Google dropped the edit, since the app changed at the same time. The changes
/// of the edit are lost, and a new edit may work.
class LostEdit extends PassingFault {
  LostEdit(super.text);
}

/// The API of Google Play, for one app.
class GooglePlay {
  GooglePlay(this._token, String app) : _app = 'v3/applications/$app';

  final String _token;
  final String _app;

  /// How Google says that the edit is gone. It has no code for it.
  static final _lostEdit = RegExp(
    'edit has (been deleted|expired)|outside of this edit',
    caseSensitive: false,
  );

  static final _tokens = Uri.https('oauth2.googleapis.com', '/token');

  /// The token with which [account] may use the API for an hour. Google gives
  /// it for a text that the private key of the account signed, a JSON Web
  /// Token.
  static Future<String> signIn(ServiceAccount account) async {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final unsigned = [
      {'alg': 'RS256', 'typ': 'JWT'},
      {
        'iss': account.email,
        'scope': 'https://www.googleapis.com/auth/androidpublisher',
        'aud': '$_tokens',
        'iat': now,
        'exp': now + 3600,
      },
    ].map((part) => _base64Url(utf8.encode(jsonEncode(part)))).join('.');
    final signature = await sign(unsigned, account.privateKey);
    if (signature == null) {
      throw Problem(
        'openssl cannot read the private key in GOOGLE_PLAY_SERVICE_ACCOUNT. '
        'Copy the whole file that Google Cloud gave you for the key. '
        '$googlePlaySetup',
      );
    }
    final signed = '$unsigned.${_base64Url(signature)}';
    hide(signed);
    final body = utf8.encode(
      'grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Ajwt-bearer'
      '&assertion=$signed',
    );
    final json = _read(
      Request.signIn,
      await send(
        'POST',
        _tokens,
        headers: {'content-type': 'application/x-www-form-urlencoded'},
        body: Stream.value(body),
        length: body.length,
      ),
    );
    final token = _valueOf<String>('access_token', json, Request.signIn);
    hide(token);
    return token;
  }

  static String _base64Url(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  /// Opens an edit, and returns its id.
  Future<String> openEdit() async {
    final json = await _call(Request.openEdit, 'POST', 'edits');
    return _valueOf<String>('id', json, Request.openEdit);
  }

  /// Opens an edit for [look], which changes nothing in it, and deletes it.
  Future<T> lookIntoEdit<T>(Future<T> Function(String edit) look) async {
    final edit = await openEdit();
    final found = await look(edit);
    try {
      await _call(Request.deleteEdit, 'DELETE', 'edits/$edit');
    } on Problem {
      // An edit that stays open changes nothing, and Google drops it later.
    }
    return found;
  }

  /// Sends [bundle] into [edit], and returns the version code that Google Play
  /// read in it.
  Future<int> sendBundle(String edit, File bundle) async {
    final json = await _call(
      Request.sendBundle,
      'POST',
      'edits/$edit/bundles',
      upload: true,
      query: {'uploadType': 'media'},
      type: 'application/octet-stream',
      body: bundle.openRead(),
      length: bundle.lengthSync(),
      limit: const Duration(minutes: 10),
    );
    return _valueOf<int>('versionCode', json, Request.sendBundle);
  }

  /// Puts [versionCode] on the internal track in [edit], as a release for the
  /// testers or, with [asDraft], as a draft of one.
  Future<void> setTrack(
    String edit,
    int versionCode, {
    required bool asDraft,
  }) async {
    final body = utf8.encode(
      jsonEncode({
        'track': 'internal',
        'releases': [
          {
            'versionCodes': ['$versionCode'],
            'status': asDraft ? 'draft' : 'completed',
          },
        ],
      }),
    );
    await _call(
      Request.setTrack,
      'PUT',
      'edits/$edit/tracks/internal',
      type: 'application/json; charset=utf-8',
      body: Stream.value(body),
      length: body.length,
    );
  }

  /// Whether the internal track has a release with [versionCode], as [edit]
  /// shows it.
  Future<bool> trackHas(String edit, int versionCode) async {
    final track = await _call(
      Request.readTrack,
      'GET',
      'edits/$edit/tracks/internal',
    );
    return _versionCodesOn(track).contains(versionCode);
  }

  /// The tracks of the app by their names, each with the version codes of its
  /// releases, as [edit] shows them.
  Future<Map<String, Set<int>>> tracks(String edit) async {
    final json = await _call(Request.readReleases, 'GET', 'edits/$edit/tracks');
    return {
      if (json['tracks'] case final List<Object?> tracks)
        for (final track in tracks)
          if (track case {'track': final String name})
            name: _versionCodesOn(track),
    };
  }

  /// The version codes of the releases on [track], as Google gives a track.
  static Set<int> _versionCodesOn(Object? track) => {
    if (track case {'releases': final List<Object?> releases})
      for (final release in releases)
        // A release that somebody prepares may have no code yet.
        if (release case {'versionCodes': final List<Object?> codes})
          for (final code in codes) ?int.tryParse('$code'),
  };

  /// The releases on [track], each with how far it is in the review of Google,
  /// such as `IN_REVIEW`. An edit does not show that.
  ///
  /// https://developers.google.com/android-publisher/api-ref/rest/v3/applications.tracks.releases
  Future<List<({String name, String state})>> releasesOn(String track) async {
    final json = await _call(
      Request.readReleases,
      'GET',
      'tracks/$track/releases',
    );
    return [
      if (json['releases'] case final List<Object?> releases)
        for (final release in releases)
          if (release case final Map<String, Object?> json)
            (
              name: '${json['releaseName'] ?? ''}',
              state: '${json['releaseLifecycleState']}'.replaceFirst(
                'RELEASE_LIFECYCLE_STATE_',
                '',
              ),
            ),
    ];
  }

  /// Commits [edit], which releases the app.
  ///
  /// Without the first parameter, Google cancels a review that is in progress,
  /// also one of another track, and starts it again with the changes of the
  /// edit. The second keeps the changes back until somebody sends them for
  /// review in Play Console. Google refuses it for an app that does not need
  /// it.
  Future<void> commit(String edit, {required bool reviewByHand}) => _call(
    Request.commit,
    'POST',
    'edits/$edit:commit',
    query: {
      'changesInReviewBehavior': 'ERROR_IF_IN_REVIEW',
      if (reviewByHand) 'changesNotSentForReview': 'true',
    },
  );

  Future<Map<String, Object?>> _call(
    Request request,
    String method,
    String path, {
    bool upload = false,
    Map<String, String>? query,
    String? type,
    Stream<List<int>> body = const Stream.empty(),
    int length = 0,
    Duration limit = const Duration(minutes: 2),
  }) async {
    final url = Uri.https(
      'androidpublisher.googleapis.com',
      '${upload ? '/upload' : ''}/androidpublisher/$_app/$path',
      query,
    );
    final headers = {'authorization': 'Bearer $_token', 'content-type': ?type};
    final answer = await send(
      method,
      url,
      headers: headers,
      body: body,
      length: length,
      limit: limit,
    );
    return _read(request, answer);
  }

  /// The value [name] of [json], the answer to [request].
  static T _valueOf<T>(
    String name,
    Map<String, Object?> json,
    Request request,
  ) => switch (json[name]) {
    final T value => value,
    // As from a proxy between this machine and Google.
    _ => throw PassingFault('${request.failure}: the answer has no $name.'),
  };

  /// The JSON of [answer], the answer to [request], unless Google refused the
  /// request or could not answer it.
  static Map<String, Object?> _read(Request request, Answer answer) {
    final (:status, :text) = answer;
    final json = _objectIn(text);
    if (status >= 200 && status < 300) return json;

    // {error: {message, details: [{reason}]}}, or for a token
    // {error, error_description}.
    final error = switch (json['error']) {
      final Map<String, Object?> error => error,
      final code => {'message': json['error_description'] ?? code},
    };
    final words = '${error['message'] ?? ''}';
    if (status == 408 || status == 429 || status >= 500) {
      throw PassingFault(_failure(request, status, words));
    }
    if (_lostEdit.hasMatch(words)) {
      throw LostEdit(
        'Another release, or a person in Play Console, changed the app at the '
        'same time: "$words" ($status).',
      );
    }
    final details = error['details'];
    throw Refusal(request, status, words, {
      if (details is List<Object?>)
        for (final detail in details)
          if (detail case {'reason': final String reason}) reason,
    });
  }
}
