import 'package:smf_contracts/smf_contracts.dart';

/// An action at a full commit, with its tag in a comment after the line of the
/// step: a tag can move, and SMF cannot change the file once it is in the
/// repository of the app.
const checkoutAction =
    'actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1';
const _flutter =
    'subosito/flutter-action@1a449444c387b1966244ae4d4f8c696479add0b2 # v2.23.0';
const _java =
    'actions/setup-java@b843ebf9b913146b38da2eaa7aeddf76074ae1ad # v6.1.0';

/// The action that keeps a file of a job as an artifact of the run, pinned as
/// [checkoutAction] is.
const uploadAction =
    'actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2';

/// The step of a job that sets up Flutter, at the indent of a step. With
/// [cache], it takes the SDK and the packages from the cache of the
/// repository, and saves them there.
String flutterStep({required bool cache}) => '''
      - uses: $_flutter
        with:
          channel: stable
          cache: $cache''';

/// The step of a job that sets up the JDK of a build for Android, at the indent
/// of a step. With [cache], it takes the files of Gradle from the cache of the
/// repository, and saves them there; without it, the action caches nothing.
String javaStep({required bool cache}) => [
      '      - uses: $_java',
      '        with:',
      '          distribution: temurin',
      '          java-version: "17"',
      if (cache) '          cache: gradle',
    ].join('\n');

/// The step of [command], which runs as [text], or as it is without one. The
/// `env:` of the step has each of the [CiCommand.variables], and nothing else:
/// a secret from the secrets of GitHub, and any other value from its
/// variables.
String stepOf(CiCommand command, {String? text}) => step(
      command.name,
      text ?? command.command,
      env: {
        for (final CiVariable(:name, :secret) in command.variables)
          name: '\${{ ${secret ? 'secrets' : 'vars'}.$name }}',
      },
    );

/// A step with [name] that runs [command], with the variables of [env].
String step(
  String name,
  String command, {
  Map<String, String> env = const {},
}) =>
    [
      '      - name: $name',
      if (env.isNotEmpty) '        env:',
      for (final MapEntry(:key, :value) in env.entries)
        '          $key: $value',
      ..._runOf(command),
    ].join('\n');

/// The lines of the `run:` of [command]: on one line when YAML reads the
/// command as a plain text, and otherwise as a block, which YAML reads as it
/// is. A command that starts with `[` would be a list, and one with `: ` or
/// ` #` a map or a comment.
List<String> _runOf(String command) => _isPlain(command)
    ? ['        run: $command']
    : ['        run: |', '          $command'];

/// Whether YAML reads [command] as a plain text, as it is.
bool _isPlain(String command) =>
    RegExp('^[A-Za-z]').hasMatch(command) &&
    !command.contains(': ') &&
    !command.contains(' #') &&
    !command.endsWith(':');
