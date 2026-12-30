import 'dart:convert';
import 'dart:io';

import 'package:pub_semver/pub_semver.dart';
import 'package:smf_flutter_cli/matrix.dart';
import 'package:smf_flutter_cli/smf_flutter_cli.dart';

/// Prints, on one line of JSON for `$GITHUB_OUTPUT`, the matrix of the
/// versions of Flutter that the nightly workflow of CI checks the apps of
/// the modules of `smf create` with: every stable release that the apps
/// allow, from the lists of releases of Flutter for Linux, macOS and
/// Windows; see `flutterVersionsOf`. With `--night <number>`, which a
/// scheduled run gives, only those of its night; see
/// `flutterVersionsOfNight`. What the versions are goes to the standard
/// error.
Future<void> main(List<String> arguments) async {
  exitCode = await printFlutterVersions(
    arguments,
    constraints: () => matrixSdkConstraints(smfModules),
    releases: _releases,
    out: stdout,
    err: stderr,
  );
}

/// The stable releases of Flutter for each system, from the lists that
/// Flutter publishes.
Future<Map<FlutterSystem, Map<Version, FlutterRelease>>> _releases() async {
  final client = HttpClient();
  try {
    return {
      for (final system in FlutterSystem.values)
        system: stableReleasesOf(await _json(client, system.releases), system),
    };
  } finally {
    client.close();
  }
}

/// The JSON at [uri], with two more tries after a failure of the network.
Future<Object?> _json(HttpClient client, Uri uri) async {
  for (var tries = 1;; tries++) {
    try {
      final response = await (await client.getUrl(uri)).close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }
      return jsonDecode(await response.transform(utf8.decoder).join());
    } on IOException catch (error) {
      if (tries == 3) rethrow;
      stderr.writeln('$uri: $error. Trying again.');
      await Future<void>.delayed(const Duration(seconds: 5));
    }
  }
}
