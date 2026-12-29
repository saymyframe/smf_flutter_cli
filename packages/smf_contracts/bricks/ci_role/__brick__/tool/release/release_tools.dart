// What the scripts of a release share: the values that the developer gave CI,
// what the scripts print, requests to a store, and signatures.
//
// The scripts run where the key of a store is, so they need only Dart and
// openssl, on macOS or Linux. No package gets near the key.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// The sentence of a problem that the setup for Google Play solves.
const googlePlaySetup =
    'See the step '
    '"{{{google_play_step}}}" '
    'in the section "{{{setup_heading}}}" of README.md.';

/// The sentence of a problem that the setup for TestFlight solves.
const testFlightSetup =
    'See the step '
    '"{{{testflight_step}}}" '
    'in the section "{{{setup_heading}}}" of README.md.';

/// The text of a fault on Windows, which lacks what the scripts need.
const notOnWindows = 'The scripts of a release run on macOS and Linux only.';

/// Something that stops a release, in words for the developer: what is wrong
/// and what to do about it.
class Problem implements Exception {
  Problem(this.text);

  final String text;

  @override
  String toString() => text;
}

/// A problem of the network or of the machine. It does not tell whether the
/// setup of the release is right.
class Fault extends Problem {
  Fault(super.text);
}

/// A fault that may pass, such as a connection that broke.
class PassingFault extends Fault {
  PassingFault(super.text);
}

/// Runs [script], and fails the command on a [Problem], whose text the
/// developer gets.
///
/// The text of any other error may have a value in it, so the developer gets
/// only its type and the lines of code that it comes from.
Future<void> runScript(Future<void> Function() script) async {
  try {
    await script();
  } on Problem catch (problem) {
    report(problem.text, failed: true);
    exitCode = 1;
  } on Object catch (error, stackTrace) {
    report('The script stopped on a ${error.runtimeType}.', failed: true);
    stderr.writeln(stackTrace);
    exitCode = 1;
  }
}

/// Runs [attempt] again after a [PassingFault], with a longer pause each time.
Future<T> withRepeats<T>(Future<T> Function() attempt) async {
  for (final seconds in const [5, 15, 45]) {
    try {
      return await attempt();
    } on PassingFault catch (fault) {
      say('${fault.text} Trying again in $seconds seconds.');
    }
    await Future<void>.delayed(Duration(seconds: seconds));
  }
  return attempt();
}

// What the scripts print.

final _hidden = <String>{};

/// Keeps [value] out of everything that the scripts print, and each of its
/// lines too, also when a store repeats one in its answer.
void hide(String value) {
  if (value.trim().isEmpty) return;
  _hidden.add(value.trim());
  for (final line in LineSplitter.split(value)) {
    // A line such as a single brace is no secret, and is in many texts.
    if (line.trim().length >= 8) _hidden.add(line.trim());
  }
}

String _withoutHidden(String text) {
  // The longest first, since a value has its lines in it.
  final values = _hidden.toList()..sort((a, b) => b.length.compareTo(a.length));
  return values.fold(text, (rest, value) => rest.replaceAll(value, '***'));
}

/// Prints [text].
void say(String text) => stdout.writeln(_withoutHidden(text));

/// Prints [text], which is Markdown, and adds it to the summary of the run: a
/// host that shows one names the file for it in `RELEASE_SUMMARY`.
void report(String text, {bool failed = false}) {
  final shown = _withoutHidden(text);
  (failed ? stderr : stdout).writeln(shown);
  final summary = Platform.environment['RELEASE_SUMMARY'] ?? '';
  if (summary.isEmpty) return;
  try {
    File(summary).writeAsStringSync('$shown\n\n', mode: FileMode.append);
  } on FileSystemException {
    // A release does not fail for its summary.
    say('Could not add this to the summary of the run.');
  }
}

// The values that the developer gave CI.

/// The value of the variable [name], a secret of CI. [content] says what the
/// developer gives as its value, and [setup] where to read about it.
String secret(String name, String content, {required String setup}) {
  final value = _valueOf(name, 'a secret', content, setup);
  hide(value);
  return value;
}

/// The value of the variable [name], which is no secret but has to have [form].
/// [content] and [setup] are as for a [secret].
String setting(
  String name,
  String content, {
  required RegExp form,
  required String setup,
}) {
  final value = _valueOf(name, 'a variable', content, setup).trim();
  if (!form.hasMatch(value)) {
    // The value may be a secret that got the wrong name, so nothing prints it.
    throw Problem('The value of $name is not $content. $setup');
  }
  // The log of a run may be public, and nobody needs the value there.
  hide(value);
  return value;
}

String _valueOf(String name, String kind, String content, String setup) {
  final value = Platform.environment[name] ?? '';
  // A host gives a command an empty value for a variable that is not set.
  if (value.trim().isEmpty) {
    throw Problem(
      '$name has no value. Add it to CI as $kind: $content. $setup',
    );
  }
  return value;
}

/// The keystore with the upload key.
///
/// Some tools write base64 in lines, or between a BEGIN and an END line, and a
/// developer may paste it with them, so neither counts.
List<int> uploadKeystore() {
  const name = 'ANDROID_UPLOAD_KEYSTORE';
  final text = secret(
    name,
    'your upload keystore in base64',
    setup: googlePlaySetup,
  );
  final wrong = Problem(
    '$name is not a keystore in base64. Encode the file of your keystore '
    'again, such as with `base64 < "\$HOME/upload-keystore.jks"`, and copy '
    'everything that the command prints. $googlePlaySetup',
  );
  final List<int> keystore;
  try {
    keystore = base64.decode(
      base64.normalize(text.replaceAll(RegExp(r'-----[A-Z0-9 ]+-----|\s'), '')),
    );
  } on FormatException {
    throw wrong;
  }
  // The first byte of a keystore of the types PKCS12, JKS and JCEKS.
  if (!const {0x30, 0xFE, 0xCE}.contains(keystore.firstOrNull)) throw wrong;
  return keystore;
}

/// The password of [uploadKeystore], which opens the key in it too.
String uploadKeystorePassword() {
  const name = 'ANDROID_UPLOAD_KEYSTORE_PASSWORD';
  final password = secret(
    name,
    'the password of your upload keystore',
    setup: googlePlaySetup,
  );
  if (password.contains(RegExp(r'[^\x20-\x7E]'))) {
    throw Problem(
      '$name has a line break or a character outside ASCII, such as a letter '
      'with an accent, and some versions of Java do not open a key with such a '
      'password. If your password has none, copy it again. Otherwise change it '
      'with `keytool -storepasswd -keystore "\$HOME/upload-keystore.jks"`, '
      'where the path is that of your keystore. If keytool answers with a '
      'warning about JKS or JCEKS, the key still has the old password: change '
      'that too, with `keytool -keypasswd -alias upload -keystore '
      '"\$HOME/upload-keystore.jks"`. Then give CI the new file and the new '
      'password. $googlePlaySetup',
    );
  }
  return password;
}

/// Writes [bytes] into a new file at [path] that no other user of the machine
/// can read, for a key or its password. So the file has its rights before it
/// has the bytes. On Windows, a file has the rights of its directory.
void writeForOwnerAlone(String path, List<int> bytes) {
  final file = File(path)..createSync();
  if (!Platform.isWindows &&
      Process.runSync('chmod', ['600', path]).exitCode != 0) {
    file.deleteSync();
    throw Fault(
      'Could not write $path, since `chmod 600` failed for it, and others on '
      'this machine could read the file.',
    );
  }
  file.writeAsBytesSync(bytes);
}

// The files of the app.

/// [code] of Gradle or of an Xcode project without its comments. Two slashes
/// inside a string, as in an address, start none.
String withoutComments(String code) => code.replaceAllMapped(
  RegExp(r'"(?:\\.|[^"\\])*"|/\*.*?\*/|//[^\n]*', dotAll: true),
  (part) => part[0]!.startsWith('"') ? part[0]! : '',
);

/// What [code] has between the brace at the end of the first [start] and the
/// brace that closes it, or `null` without a match.
String? blockAfter(RegExp start, String code) {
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

// Requests and signatures.

/// The answer of a server.
typedef Answer = ({int status, String text});

/// Whether a request that got [status] may get another answer later.
bool mayPass(int status) => status == 408 || status == 429 || status >= 500;

/// The JSON object in [text], or an empty one.
Map<String, Object?> objectIn(String text) {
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

/// Sends a request with [length] bytes of [body], and waits for the answer no
/// longer than [limit].
Future<Answer> send(
  String method,
  Uri url, {
  Map<String, String> headers = const {},
  Stream<List<int>> body = const Stream.empty(),
  int length = 0,
  Duration limit = const Duration(minutes: 2),
}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
  Future<Answer> exchange() async {
    final request = await client.openUrl(method, url);
    headers.forEach(request.headers.set);
    request
      ..followRedirects = false
      ..contentLength = length;
    await request.addStream(body);
    final response = await request.close();
    const decoder = Utf8Decoder(allowMalformed: true);
    return (
      status: response.statusCode,
      text: await decoder.bind(response).join(),
    );
  }

  try {
    return await exchange().timeout(limit);
  } on TimeoutException {
    throw PassingFault(
      '${url.host} did not answer within ${limit.inMinutes} minutes.',
    );
  } on IOException catch (error) {
    throw PassingFault('The connection to ${url.host} failed: $error.');
  } finally {
    client.close(force: true);
  }
}

/// A JSON Web Token with [claims], signed with [privateKey], a key in PEM, as
/// `alg` of [header] says: with RS256 or ES256. With it, a store knows that the
/// script has the key. It is `null` when openssl cannot sign with the key.
Future<String?> webToken(
  Map<String, String> header,
  Map<String, Object> claims,
  String privateKey,
) async {
  final unsigned = [
    for (final part in [header, claims])
      _base64Url(utf8.encode(jsonEncode(part))),
  ].join('.');
  var signature = await _sign(unsigned, privateKey);
  if (header['alg'] == 'ES256') signature = _rawSignature(signature);
  if (signature == null) return null;
  final token = '$unsigned.${_base64Url(signature)}';
  hide(token);
  return token;
}

String _base64Url(List<int> bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

/// The two numbers of [signature], one of openssl with a key of the curve
/// P-256, in the form that a token has: 32 bytes for each, one after the other.
/// It is `null` for the signature of a key of another kind.
///
/// openssl writes them in DER, a list (0x30) of two integers (0x02), each after
/// its length. There, a number has no zeros at its start, so it may be shorter
/// than 32 bytes, but it has one before a first byte from 0x80 on.
List<int>? _rawSignature(List<int>? signature) {
  if (signature case [
    0x30,
    _,
    0x02,
    final length,
    ...final rest,
  ] when rest.length > length + 2) {
    final numbers = [
      for (final number in [rest.sublist(0, length), rest.sublist(length + 2)])
        number.skipWhile((byte) => byte == 0).toList(),
    ];
    if (numbers.any((number) => number.length > 32)) return null;
    return [
      for (final number in numbers) ...[
        ...List.filled(32 - number.length, 0),
        ...number,
      ],
    ];
  }
  return null;
}

/// The signature of [text] with SHA-256 and [privateKey], a key in PEM, or
/// `null` when openssl cannot sign with the key.
///
/// Dart cannot sign with such a key itself. openssl gets the key through its
/// stdin, so the key is neither in a file nor in the arguments of a process,
/// which others on the machine could read. [text] is no secret.
Future<List<int>?> _sign(String text, String privateKey) async {
  if (Platform.isWindows) throw Fault(notOnWindows);
  final directory = Directory.systemTemp.createTempSync('release_');
  try {
    final file = File('${directory.path}/text')..writeAsStringSync(text);
    final openssl = await Process.start('openssl', [
      'dgst', '-sha256', '-sign', '/dev/stdin', file.path, //
    ]);
    // Nothing prints what openssl says of a key. It may also end before it has
    // read the whole key, which breaks the pipe: its exit code tells enough.
    openssl.stderr.drain<void>().ignore();
    openssl.stdin.write(privateKey);
    openssl.stdin.close().ignore();
    final signature = await openssl.stdout.expand((bytes) => bytes).toList();
    return await openssl.exitCode == 0 ? signature : null;
  } on ProcessException {
    throw Fault('openssl did not start. Install it on the machine of CI.');
  } finally {
    directory.deleteSync(recursive: true);
  }
}
