// An App Store Connect on 127.0.0.1, for the scripts that release an app from
// CI. It checks the token of each request with the public part of the key,
// filters as the real one does, and answers in its words, as Apple documents
// them and developers quote them. It fails a script that sends anything else
// than the API takes: the request gets the answer 418, and the test finds what
// was wrong in FakeAppStoreConnect.wrong.
import 'dart:convert';
import 'dart:io';

/// The options of `openssl genpkey` for a key as Apple makes them.
const optionsOfAppleKey = [
  '-algorithm', 'EC', '-pkeyopt', 'ec_paramgen_curve:P-256', //
];

/// Makes a throwaway key at [path] with the [options] of `openssl genpkey`, in
/// the form of a .p8 file.
File newKey(String path, {List<String> options = optionsOfAppleKey}) {
  _openssl(['genpkey', ...options, '-out', path]);
  return File(path);
}

/// Writes the public part of [key] next to it, and returns its path.
String publicPartOf(File key) {
  final path = '${key.path}.public';
  _openssl(['pkey', '-in', key.path, '-pubout', '-out', path]);
  return path;
}

void _openssl(List<String> arguments) {
  final result = Process.runSync('openssl', arguments);
  if (result.exitCode != 0) throw StateError('${result.stderr}');
}

/// A request that the scripts send.
enum Ask {
  apps('/v1/apps'),
  appIds('/v1/bundleIds'),
  capabilities('/v1/bundleIds/#/bundleIdCapabilities'),
  versions('/v1/apps/#/appStoreVersions');

  const Ask(this.pattern);

  /// The path, with `#` for the number or the id of an item.
  final String pattern;
}

/// What goes wrong with one request.
sealed class Obstacle {
  const Obstacle();
}

/// The fake answers [status] with [body].
final class Refuses extends Obstacle {
  const Refuses(this.status, this.body);

  /// The error of the API with [status], [code], [title] and [detail].
  Refuses.error(int status, String code, String title, String detail)
      : this(
          status,
          jsonEncode({
            'errors': [
              {
                'id': '5b1c0a44-6b5e-4d0f-9f39-5a3a1c6d7e8f',
                'status': '$status',
                'code': code,
                'title': title,
                'detail': detail,
              },
            ],
          }),
        );

  /// Apple does not take the token.
  Refuses.key()
      : this.error(
          401,
          'NOT_AUTHORIZED',
          'Authentication credentials are missing or invalid.',
          'Provide a properly configured and signed bearer token, and make '
              'sure that it has not expired.',
        );

  /// Nobody has accepted the newest agreement of Apple.
  Refuses.agreement()
      : this.error(
          403,
          'FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED',
          'A required agreement is missing or has expired.',
          'This request requires an in-effect agreement that has not been '
              'signed or has expired.',
        );

  /// The role of the key is too low for the request.
  Refuses.role()
      : this.error(
          403,
          'FORBIDDEN_ERROR',
          'This request is forbidden for security reasons',
          'The API key in use does not allow this request',
        );

  final int status;

  /// The text of the answer. `<the token>` in it stands for that of the
  /// request.
  final String body;
}

/// The connection breaks.
final class Drops extends Obstacle {
  const Drops();
}

/// The fake never answers.
final class Waits extends Obstacle {
  const Waits();
}

/// An App ID of the team, with the types of its capabilities.
typedef AppId = ({String id, String identifier, List<String> capabilities});

/// The fake, with one team and one key.
final class FakeAppStoreConnect {
  FakeAppStoreConnect._(
    this._server,
    this._publicKey,
    this.keyId,
    this.issuer,
  ) {
    _server.listen(_handle, onError: (Object _) {});
  }

  /// Starts a fake for the key [keyId] of [issuer], whose public part is in
  /// the file [publicKey].
  static Future<FakeAppStoreConnect> start({
    required String publicKey,
    required String keyId,
    required String issuer,
  }) async =>
      FakeAppStoreConnect._(
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
        publicKey,
        keyId,
        issuer,
      );

  /// The Team ID of the team.
  static const team = 'Q7W8E9R0T1';

  final HttpServer _server;
  final String _publicKey;
  final String keyId;
  final String issuer;

  int get port => _server.port;

  /// The ids of the apps in App Store Connect, by their number.
  final apps = <String, String>{};

  final appIds = <AppId>[];

  /// What stands before each App ID of the team: its Team ID, but in an App ID
  /// from before Apple did so.
  String prefix = team;

  /// The versions of each app for iOS, by its number: the text and the state of
  /// each.
  final versions = <String, Map<String, String>>{};

  /// The versions of the app for macOS under the same number, as in [versions].
  /// The API shows them too, unless a request asks for one platform.
  final versionsForMac = <String, Map<String, String>>{};

  /// The signature that a token has to have, or `null` for any that the key
  /// made.
  List<int>? signature;

  /// What goes wrong with the next requests of each kind, `null` for nothing.
  final trouble = <Ask, List<Obstacle?>>{};

  /// The requests, in their order.
  final asked = <Ask>[];

  /// What a script did that the API does not take.
  final wrong = <String>[];

  /// The tokens that the scripts sent. They are as secret as the key.
  final secrets = <String>[];

  Future<void> close() => _server.close(force: true);

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    try {
      final (ask, id) = _askOf(request);
      asked.add(ask);
      final token = request.headers.value('authorization')?.split(' ').last;
      secrets.add(token ?? '');
      final planned = trouble[ask] ?? [];
      final next = planned.isEmpty ? null : planned.removeAt(0);
      if (next is Waits) return;
      if (next is Drops) {
        return (await response.detachSocket(writeHeaders: false)).destroy();
      }
      final Refuses(:status, :body) = next is Refuses
          ? next
          : await _refusalOf(request) ??
              _itemsOf(ask, id, request.uri.queryParameters);
      response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(body.replaceAll('<the token>', '$token'));
      await response.close();
    } on _Wrong catch (error) {
      wrong.add(error.text);
      response.statusCode = 418;
      await response.close();
    } on IOException {
      // The script gave up on the request.
    }
  }

  /// Which request [request] is, and the id in its path.
  (Ask, String?) _askOf(HttpRequest request) {
    _check(request.headers.value('host'), 'api.appstoreconnect.apple.com');
    _check(request.method, 'GET');
    final segments = request.uri.pathSegments;
    final id = segments.length == 4 ? segments[2] : null;
    final pattern = [
      for (final (index, segment) in segments.indexed)
        '/${id != null && index == 2 ? '#' : segment}',
    ].join();
    return (
      Ask.values.firstWhere(
        (ask) => ask.pattern == pattern,
        orElse: () => throw _Wrong('No such request: ${request.uri}'),
      ),
      id,
    );
  }

  /// The answer to a request without a token of the key, or `null` for one with
  /// it. A token in another form than Apple documents is wrong.
  Future<Refuses?> _refusalOf(HttpRequest request) async {
    final authorization = request.headers.value('authorization') ?? '';
    final [scheme, token] = authorization.split(' ');
    _check(scheme, 'Bearer');
    final parts = token.split('.');
    final [header, claims, signature] = [
      for (final part in parts) base64Url.decode(base64Url.normalize(part)),
    ];
    // Two numbers of 32 bytes, and not the DER of openssl.
    _check(signature.length, 64);
    final head = jsonDecode(utf8.decode(header)) as Map<String, Object?>;
    _check((head['alg'], head['typ']), ('ES256', 'JWT'));
    final claimed = jsonDecode(utf8.decode(claims)) as Map<String, Object?>;
    _check((claimed.keys.toList()..sort()).join(' '), 'aud exp iat iss');
    _check(claimed['aud'], 'appstoreconnect-v1');
    final issued = claimed['iat']! as int;
    final expires = claimed['exp']! as int;
    final now = DateTime.now().millisecondsSinceEpoch / 1000;
    _check((now - issued).abs() < 60, true);
    // Apple takes no token that lasts longer than 20 minutes.
    _check(expires > now && expires - issued <= 1200, true);

    if (this.signature case final expected?) {
      _check(signature, expected);
      return null;
    }
    final isOfKey = head['kid'] == keyId &&
        claimed['iss'] == issuer &&
        await _isSignedByKey('${parts[0]}.${parts[1]}', signature);
    return isOfKey ? null : Refuses.key();
  }

  /// Whether the key made [signature] of [text]. openssl reads a signature only
  /// in DER, where a number has no zeros at its start but one before a first
  /// byte from 0x80 on, which would make it negative.
  Future<bool> _isSignedByKey(String text, List<int> signature) async {
    final numbers = [
      for (final half in [signature.sublist(0, 32), signature.sublist(32)])
        if (half.skipWhile((byte) => byte == 0).toList() case final number)
          [if (number.first >= 0x80) 0, ...number],
    ];
    final der = [
      0x30, numbers[0].length + numbers[1].length + 4, //
      for (final number in numbers) ...[0x02, number.length, ...number],
    ];
    final directory = Directory.systemTemp.createTempSync('fake_app_store');
    try {
      File('${directory.path}/text').writeAsStringSync(text);
      File('${directory.path}/signature').writeAsBytesSync(der);
      final result = await Process.run('openssl', [
        'dgst', '-sha256', '-verify', _publicKey, //
        '-signature', '${directory.path}/signature', '${directory.path}/text',
      ]);
      return result.exitCode == 0;
    } finally {
      directory.deleteSync(recursive: true);
    }
  }

  /// The items that [ask] shows with [query], below [id].
  Refuses _itemsOf(Ask ask, String? id, Map<String, String> query) {
    /// The one filter that a request has, by the start of the text. Without it,
    /// the first page may lack what a script looks for, so only the question
    /// whether Apple takes the key, which asks for one item, goes without it.
    bool fits(String filter, String text) {
      _check(query.keys.toSet().difference({'limit', filter}), <String>{});
      if (!query.containsKey(filter) && query['limit'] != '1') {
        throw _Wrong('A request without $filter.');
      }
      return text.startsWith(query[filter] ?? '');
    }

    // Apple documents a `limit` for them, up to 200, and refuses each one with
    // PARAMETER_ERROR.ILLEGAL. Without it, the answer has all of them.
    if (ask == Ask.capabilities) _check(query, <String, String>{});
    final limit = int.parse(query['limit'] ?? '50');
    _check(limit <= 200, true);
    final items = <(String, String, Map<String, Object?>)>[
      ...switch (ask) {
        Ask.apps => [
            for (final MapEntry(key: number, value: bundleId) in apps.entries)
              if (fits('filter[bundleId]', bundleId))
                ('apps', number, {'name': 'Shop', 'bundleId': bundleId}),
          ],
        Ask.appIds => [
            for (final appId in appIds)
              if (fits('filter[identifier]', appId.identifier))
                (
                  'bundleIds',
                  appId.id,
                  {'identifier': appId.identifier, 'seedId': prefix},
                ),
          ],
        Ask.capabilities => [
            for (final type
                in appIds.singleWhere((appId) => appId.id == id).capabilities)
              (
                'bundleIdCapabilities',
                '${id}_$type',
                {'capabilityType': type, 'settings': null},
              ),
          ],
        Ask.versions => [
            for (final (platform, ofPlatform) in [
              ('MAC_OS', versionsForMac[id] ?? const <String, String>{}),
              ('IOS', versions[id]!),
            ])
              for (final MapEntry(key: version, value: state)
                  in ofPlatform.entries)
                if (fits('filter[platform]', platform))
                  (
                    'appStoreVersions',
                    '$platform-$version',
                    {
                      'platform': platform,
                      'versionString': version,
                      'appVersionState': state,
                    },
                  ),
          ],
      },
    ];
    return Refuses(
      200,
      jsonEncode({
        'data': [
          for (final (type, id, attributes) in items.take(limit))
            {'type': type, 'id': id, 'attributes': attributes},
        ],
        'links': {'self': 'https://api.appstoreconnect.apple.com'},
        'meta': {
          'paging': {'total': items.length, 'limit': limit},
        },
      }),
    );
  }

  void _check(Object? actual, Object? expected) {
    if ('$actual' != '$expected') {
      throw _Wrong('Expected $expected and got $actual.');
    }
  }
}

final class _Wrong implements Exception {
  _Wrong(this.text);

  final String text;
}
