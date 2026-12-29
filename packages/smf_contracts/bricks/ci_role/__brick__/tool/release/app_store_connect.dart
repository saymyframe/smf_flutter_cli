// App Store Connect, as the scripts of a release use it: the key that opens it,
// the questions to its API, and what to do about a refusal of Apple.
//
// https://developer.apple.com/documentation/appstoreconnectapi
import 'ios_app.dart';
import 'release_tools.dart';

/// A key for App Store Connect: the text of its .p8 file, and the ids that tell
/// Apple which key it is.
typedef AppleKey = ({String text, String id, String issuer});

/// The text of `APPLE_API_KEY`.
String appleKeyText() {
  const name = 'APPLE_API_KEY';
  final text = secret(
    name,
    'the text of the .p8 file of your key for App Store Connect',
    setup: testFlightSetup,
  ).trim();
  if (!text.startsWith('-----BEGIN PRIVATE KEY-----') ||
      !text.endsWith('-----END PRIVATE KEY-----')) {
    throw Problem(_unreadableKey);
  }
  return '$text\n';
}

const _unreadableKey =
    'APPLE_API_KEY is not the text of a .p8 file. Copy all of the file, also '
    'the lines with BEGIN and END. $testFlightSetup';

/// The value of `APPLE_API_KEY_ID`.
String appleKeyId() => setting(
  'APPLE_API_KEY_ID',
  'the key ID of your key for App Store Connect, ten letters and digits, which '
      'the name of its .p8 file has too',
  form: _tenCharacters,
  setup: testFlightSetup,
);

/// The value of `APPLE_API_ISSUER_ID`.
String appleIssuerId() => setting(
  'APPLE_API_ISSUER_ID',
  'the issuer ID that App Store Connect shows above your team keys, 36 '
      'characters with four hyphens',
  form: RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$'),
  setup: testFlightSetup,
);

/// The value of `APPLE_TEAM_ID`.
String appleTeamId() => setting(
  'APPLE_TEAM_ID',
  'the Team ID in the membership details of your Apple Developer account, ten '
      'letters and digits',
  form: _tenCharacters,
  setup: testFlightSetup,
);

final _tenCharacters = RegExp(r'^[0-9A-Z]{10}$');

/// The capability of an App ID that each of these entitlements of an app needs:
/// its name in the API, and the one that the developer sees.
const capabilities = {
  'aps-environment': (type: 'PUSH_NOTIFICATIONS', name: 'Push Notifications'),
  'com.apple.developer.applesignin': (
    type: 'APPLE_ID_AUTH',
    name: 'Sign In with Apple',
  ),
  'com.apple.developer.associated-domains': (
    type: 'ASSOCIATED_DOMAINS',
    name: 'Associated Domains',
  ),
};

/// What the developer does about a refusal, by a part of the words or by the
/// code with which Apple says it: in its API, in Xcode when it signs the app,
/// or at the upload. The first that fits counts.
const _advice = {
  'Authentication credentials are missing or invalid':
      'Either the key, its key ID and the issuer ID do not belong together, or '
      'somebody revoked the key. It has to be a team key for App Store '
      'Connect: an individual key has no issuer ID, and a key for push '
      'messages does not open App Store Connect. $testFlightSetup',
  _noAgreement:
      'Apple has a new agreement. The Account Holder of your team has to accept '
      'it, at developer.apple.com/account or in App Store Connect, under '
      'Business. Every key of the team waits for that.',
  _notAllowed: _roleOfKey,
  'Cloud signing permission error': _roleOfKey,
  'access to cloud-managed distribution certificates': _roleOfKey,
  'cannot register bundle identifier':
      'Your team has no App ID for the app yet. Register it, with the '
      'capabilities of the app. $testFlightSetup',
  'cannot update bundle identifier':
      'The App ID lacks a capability that the app needs. Turn it on at '
      'developer.apple.com/account, under Identifiers. $testFlightSetup',
  'App Store Connect access for':
      'Look whether APPLE_TEAM_ID is the Team ID of the team that the key is '
      'of. $testFlightSetup',
  'is closed for new build submissions': _closedVersion,
  'than that of the previously approved version': _closedVersion,
  'already been used':
      'App Store Connect takes each build number of a version once, and no '
      'lower one later. Look under TestFlight there whether an earlier run has '
      'sent this build: then nothing is left to do. Otherwise the version has a '
      'higher build number from before: raise `version` in pubspec.yaml, with '
      'which the numbers start again, and start a new release.',
  'ITSEncryptionExportComplianceCode': noEncryptionCode,
  '90592': noEncryptionCode,
  '90035': accentInName,
};

const _noAgreement = 'agreement is missing or has expired';

const _notAllowed = 'does not allow this request';

const _roleOfKey =
    'The key needs the role Admin, since Apple signs an app for no other key. '
    'Nobody can change the role of a key, so make a new one for the release. '
    'Revoke the old one only when nothing else uses it: Apple cannot bring it '
    'back. If the key has that role, Apple may have a fault: try again later. '
    '$testFlightSetup';

const _closedVersion =
    'Apple takes no more builds of a version that it has approved for the App '
    'Store, or of a lower one. Raise `version` in pubspec.yaml, and start a new '
    'release.';

/// What the developer does about an app that says it uses encryption that is
/// not exempt, and has no code for it.
const noEncryptionCode =
    'With `ITSAppUsesNonExemptEncryption` set to `true`, $infoPlist also needs '
    'the code that Apple gives you for the documents about your encryption, '
    'under `ITSEncryptionExportComplianceCode`. If the app uses only encryption '
    'that is exempt, the value is `false`: that is a legal statement of yours.';

/// What Apple does with an app of a team whose name has such a letter, and the
/// way out that developers report. A certificate of their own is none: Xcode
/// writes the letter in another form into the signature than it has there.
const accentInName =
    'Apple refuses the signature that it makes itself when the name of your '
    'team, or of its Account Holder, has a letter with an accent or another '
    'letter outside ASCII, also when you send the app from Xcode. What has '
    'helped: ask Apple Developer Support to write that name in ASCII letters, '
    'and then revoke the cloud-managed Apple Distribution certificate of your '
    'team, so that Apple makes a new one for the next upload. Builds of any '
    'app of the team that nobody has submitted for review yet may become '
    'invalid by that.';

/// What the developer does about a refusal of Apple in [words], after a space,
/// or nothing for words that the scripts do not know.
String adviceFor(String words) {
  final sign = _advice.keys.where(words.contains).firstOrNull;
  return sign == null ? '' : ' ${_advice[sign]}';
}

/// A refusal that a release cannot pass, whatever the question was: the role of
/// the key is too low. Apple may still answer another question.
class KeyProblem extends Problem {
  KeyProblem(super.text);
}

/// A problem of the key itself or of the whole team, such as an agreement that
/// nobody has accepted. Apple answers no question before it is solved.
class AccountProblem extends KeyProblem {
  AccountProblem(super.text);
}

/// An App ID of the team: the types of its capabilities, and what stands before
/// it, which is the Team ID unless the App ID is an old one.
typedef AppId = ({Set<String> capabilities, String? prefix});

/// The API of App Store Connect, which the scripts only ask. Nothing here
/// changes anything there.
class AppStoreConnect {
  AppStoreConnect(this._key);

  final AppleKey _key;

  /// Asks something that needs no app, to see whether Apple takes the key.
  Future<void> tryKey() => _ask('your apps', 'apps', {'limit': '1'});

  /// The number of the app [bundleId] in App Store Connect, which it calls the
  /// Apple ID of the app.
  Future<String> numberOf(String bundleId) async {
    final apps = await _ask(
      'your apps',
      'apps',
      _startingWith('bundleId', bundleId),
    );
    final app = _exactly(bundleId, 'bundleId', apps);
    if (app != null) return app.id;
    throw Problem(
      'App Store Connect has no app with the id `$bundleId`. Create it there, '
      'under Apps, since the API cannot do it. $testFlightSetup',
    );
  }

  /// The App ID [bundleId], or `null` when the team has no such one.
  Future<AppId?> appId(String bundleId) async {
    final appIds = await _ask(
      'the App IDs of your team',
      'bundleIds',
      _startingWith('identifier', bundleId),
    );
    final appId = _exactly(bundleId, 'identifier', appIds);
    if (appId == null) return null;
    final capabilities = await _ask(
      'the capabilities of the App ID',
      // Apple refuses the `limit` that it documents for them, and gives all of
      // them without one.
      'bundleIds/${appId.id}/bundleIdCapabilities',
    );
    return (
      capabilities: {
        for (final (id: _, :attributes) in capabilities)
          '${attributes['capabilityType']}',
      },
      prefix: switch (appId.attributes['seedId']) {
        final String prefix => prefix,
        _ => null,
      },
    );
  }

  /// The versions of the app with [number] that Apple has approved for the App
  /// Store: it takes no more builds of them.
  Future<List<String>> approvedVersions(String number) async {
    final versions = await _ask(
      'the versions of the app',
      'apps/$number/appStoreVersions',
      {'filter[platform]': 'IOS', 'limit': '200'},
    );
    return [
      for (final (id: _, :attributes) in versions)
        if (_afterApproval.contains(attributes['appVersionState']))
          '${attributes['versionString']}',
    ];
  }

  /// https://developer.apple.com/documentation/appstoreconnectapi/appversionstate
  static const _afterApproval = {
    'PENDING_DEVELOPER_RELEASE',
    'PENDING_APPLE_RELEASE',
    'PROCESSING_FOR_DISTRIBUTION',
    'READY_FOR_DISTRIBUTION',
    'REPLACED_WITH_NEW_VERSION',
  };

  /// The parameters that ask for each item whose [attribute] starts with
  /// [text]. Apple has no filter for an exact text, and `com.acme.shop.dev`
  /// starts with `com.acme.shop`: see [_exactly].
  static Map<String, String> _startingWith(String attribute, String text) => {
    'filter[$attribute]': text,
    'limit': '200',
  };

  static _Item? _exactly(String text, String attribute, List<_Item> items) =>
      items.where((item) => item.attributes[attribute] == text).firstOrNull;

  /// The items at [path] of the API. [what] names them in a problem.
  Future<List<_Item>> _ask(
    String what,
    String path, [
    Map<String, String>? query,
  ]) async {
    final failure = 'App Store Connect did not show $what';
    final (:status, :text) = await send(
      'GET',
      Uri.https('api.appstoreconnect.apple.com', '/v1/$path', query),
      headers: {'authorization': 'Bearer ${await _token()}'},
    );
    final json = objectIn(text);
    if (status >= 200 && status < 300) {
      if (json['data'] case final List<Object?> items) {
        return [
          for (final item in items)
            if (item case {
              'id': final String id,
              'attributes': final Map<String, Object?> attributes,
            })
              (id: id, attributes: attributes),
        ];
      }
      // As from a proxy between this machine and Apple.
      throw PassingFault('$failure: the answer has no data.');
    }

    // {errors: [{code, title, detail}]}
    final errors = [
      if (json['errors'] case final List<Object?> errors)
        for (final error in errors)
          if (error case final Map<String, Object?> error) error,
    ];
    final words = {
      for (final error in errors)
        '${error['title'] ?? ''} ${error['detail'] ?? ''}'.trim(),
    }.join(' ');
    final problem =
        '$failure${words.isEmpty ? '' : ': "$words"'} ($status).'
        '${adviceFor(words)}';
    if (mayPass(status)) throw PassingFault(problem);
    if (status == 401 || words.contains(_noAgreement)) {
      throw AccountProblem(problem);
    }
    if (words.contains(_notAllowed)) throw KeyProblem(problem);
    throw Problem(problem);
  }

  /// A token for the next questions, which the key signed. Apple takes one that
  /// lasts 20 minutes at most.
  Future<String> _token() async {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final token = await webToken(
      {'alg': 'ES256', 'kid': _key.id, 'typ': 'JWT'},
      {
        'iss': _key.issuer,
        'iat': now,
        'exp': now + 600,
        'aud': 'appstoreconnect-v1',
      },
      _key.text,
    );
    if (token == null) throw AccountProblem(_unreadableKey);
    return token;
  }
}

/// An app, an App ID or another item of the API.
typedef _Item = ({String id, Map<String, Object?> attributes});
