import 'dart:convert';
import 'dart:io';

import 'package:fixture_registry/broken_providers.dart';
import 'package:smf_flutter_cli/matrix.dart';
import 'package:smf_flutter_cli/matrix_env.dart';

/// The number of apps that a shard checks at most, about 20 minutes, and up
/// to 30 on a slow runner: an app takes from 17 to 37 seconds there, by the
/// runner.
const _appsPerShard = 45;

/// Generates in the directory given as the last argument the app of each
/// provider of a role with one known bug (`brokenProviders` of
/// `lib/broken_providers.dart`) with `smf create`, as the matrix does, adds
/// to it the app tests that apply to it, those of the apps of the fixtures
/// and of the app of several providers (`brokenProviderAppTests`), and runs
/// them with `flutter test` once the app with them passes
/// `flutter analyze`: the tests of the role that the registry names for the
/// provider must fail first on an expectation with the reason that it
/// gives, and every other test of the app must pass; see `runFailingApps`.
/// So each test of a role shows that it fails when a provider breaks the
/// contract that it checks. It does the same with the apps of the modules
/// that break what the app tests expect of every module (`brokenModuleApps`),
/// such as a guard of the routes that nothing opens for the tests. The
/// tests of an app give it values through its `.env`, as in the other
/// matrices; see `matrixEnv`.
///
/// With `--shard <index>/<count>` before the directory, it checks only its
/// share of these apps, which go to the shards in turn. With `--plan` alone,
/// it prints as one line of JSON the `shards` of the jobs of CI, as many as
/// it takes for each to check at most [_appsPerShard] apps, so a new broken
/// provider makes no job longer than that.
Future<void> main(List<String> arguments) async {
  final apps = [
    for (final provider in brokenProviders())
      (
        app: provider.failingApp,
        bug: '${provider.module.descriptor.id} provides the ${provider.role} '
            'with a bug: ${provider.bug}',
      ),
    for (final app in brokenModuleApps())
      (
        app: app,
        bug: '${app.name} must fail '
            '${{for (final failure in app.failures) failure.file}.join(', ')}.',
      ),
  ];
  switch (arguments) {
    case ['--plan']:
      final shards = MatrixShard.allFor(apps.length, perShard: _appsPerShard);
      stdout.writeln(
        jsonEncode({
          'shards': [for (final shard in shards) '$shard'],
        }),
      );
    case ['--shard', final share, final directory]
        when !directory.startsWith('-'):
      final shard = MatrixShard.parse(share);
      if (shard == null) _usage();
      await _check(apps, directory, shard);
    case [final directory] when !directory.startsWith('-'):
      await _check(apps, directory, const MatrixShard(1, 1));
    default:
      _usage();
  }
}

/// Checks the share [shard] of [apps] in [directory], with the bug of each
/// first, and exits with the code of the run.
Future<Never> _check(
  List<({MatrixFailingApp app, String bug})> apps,
  String directory,
  MatrixShard shard,
) async {
  for (final (index, (app: _, :bug)) in apps.indexed) {
    if (shard.takes(index)) stdout.writeln(bug);
  }
  final code = await runFailingApps(
    [for (final (:app, bug: _) in apps) app],
    directory: directory,
    shard: shard,
    appTests: MatrixAppTests(await brokenProviderAppTests()),
    env: matrixEnv,
  );
  await Future.wait<void>([stdout.flush(), stderr.flush()]);
  exit(code);
}

/// Prints the usage and exits with 64.
Never _usage() {
  stderr
    ..writeln(
      'Usage: dart run tool/broken_providers_matrix.dart '
      '[--shard <index>/<count>] <directory>',
    )
    ..writeln('       dart run tool/broken_providers_matrix.dart --plan');
  exit(64);
}
