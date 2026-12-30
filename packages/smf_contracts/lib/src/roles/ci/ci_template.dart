part of '../ci.dart';

/// The note of the CI role in the guide for coding agents, whichever module
/// provides the role and wherever it runs.
const _agentNote = '''
- On each push, CI runs the first commands of the section "${CiRole.readmeHeading}" of `README.md`, the checks, in a fresh copy of the repository. Keep them passing, and run them before you finish a change. The other commands of that section are for a build and for a release.
- A generated file that the app needs stays in git, or comes from `flutter pub get`, since no other check writes it.
- The scripts of a release name the flavor `prod`: a renamed `prod` also changes in `tool/release/google_play.dart`, `${CiRole.uploadToGooglePlayFile}` and `tool/release/ios_app.dart`.
- Only the developer starts a release, so never run a script of `tool/release/` whose name starts with `upload_to_`: it sends the app to testers. The scripts there run next to the key of a store account, so they import the libraries of Dart and each other, and no package.
''';

/// The note of the CI role in an app with the env role.
const _envAgentNote = '''
- `${CiRole.writeEnvFile}` writes `${EnvRole.dotEnvFile}` for a build of CI, from the keys of `${EnvRole.exampleFile}` and the variables of the process. A new key also needs its variable where CI runs. The script stops when `${EnvRole.dotEnvFile}` has a value, and never replaces one.
- The first check copies `${EnvRole.exampleFile}` only when `${EnvRole.dotEnvFile}` is missing, so running it keeps the values on your machine.
- A value of `${EnvRole.dotEnvFile}` ends up in the app, so never give a build of CI a secret through it.
''';

/// The comment of the patterns of a keystore in the `.gitignore` of the app.
/// The file of the Android project ignores a keystore only below `android/`,
/// and a developer may put it anywhere in the app to give it to CI.
const _keystoreComment =
    'The keystore with your upload key, which stays out of git';

/// The comment of the pattern of a key of Apple in the `.gitignore` of the app,
/// such as the key of App Store Connect that sends the app to TestFlight. Apple
/// gives each key once, as a file, and nothing else ignores it.
const _appleKeyComment =
    'A private key of your Apple Developer account, which stays out of git';

/// A block of shell [commands] for the README of the app.
String _commandBlock(Iterable<String> commands) =>
    '```bash\n${commands.join('\n')}\n```';

/// The section of the role in the README of the app, whichever module
/// provides the role: the commands of [pipeline], the checks first, and where
/// the values come from in an app with the env role, as [hasEnv] tells.
String _readmeSection(CiPipeline pipeline, {required bool hasEnv}) {
  final build = pipeline.build;
  final names = [for (final name in build.environments) '`$name`'];
  final environments =
      '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
  const placeholder = '<environment>';
  final buffer = StringBuffer('''
On each push, CI of this app runs these commands in a fresh copy of the repository:

${_commandBlock([for (final check in pipeline.checks) check.command])}

On request, it builds a release APK for one of the environments $environments:

${_commandBlock([
        for (final command in build.prepare) command.command,
        build.command.of(placeholder),
      ])}

The APK is `${build.artifact.of(placeholder)}`, and it is for testers. CI gives this build no upload key of yours, so a debug key signs it and no store takes it. Where each run gets a new machine, that key is new each time: a tester removes the app before installing the next APK, and a service that knows the app by its key does not know this one. CI builds the iOS app only for a release.
''');
  final release = pipeline.release;
  for (final store in release.stores) {
    buffer.write(_storePartOf(store, release.environment));
  }
  buffer.write(_everyReleasePartOf(release));
  if (hasEnv) {
    buffer.write('''

CI writes its own `${EnvRole.dotEnvFile}`, since that file is not in git. The checks copy `${EnvRole.exampleFile}` when `${EnvRole.dotEnvFile}` is missing, so in a fresh copy every value is empty, and on your machine your values stay. A build takes the values of the chosen environment with `${CiRole.writeEnvFile}`, a release those of `${release.environment}`, and the script lists the keys it found no value for. A value with a double quote or a line break stops the build, and so does a `${EnvRole.dotEnvFile}` that has a value already, which the script never replaces: delete the file to write it again. Every value ends up in the app, so never use one for a secret.
''');
  }
  buffer.write('''

The section of the module that provides CI tells how to start a build or a release, and where their values go.
''');
  return '$buffer';
}

/// The commands of the release to [store], in the order in which CI runs them.
Iterable<String> _commandsOf(CiStoreRelease store) => [
      for (final command in [store.check, ...store.build, ...store.publish])
        command.command,
    ];

/// The part of the section on the release of the app of [environment] to
/// [store]: its commands, and what holds for this store alone.
String _storePartOf(CiStoreRelease store, String environment) => '''

On request, it also releases the app of `$environment` to the testers of ${store.title}:

${_commandBlock(_commandsOf(store))}

${store._readme}
''';

/// The part of the section on what holds for [release] to every store: the
/// check, the scripts, and the number of a build.
String _everyReleasePartOf(CiRelease release) {
  final CiRelease(:environment, :stores) = release;
  final onMac = [
    for (final store in stores)
      if (store.needsXcode) store.title,
  ].join(' and to ');
  return '''

The first command of a release looks at your setup before a build starts, and lists every problem that it finds.

The scripts in `tool/release/` are part of the app. They run on macOS and Linux with only Dart and `openssl`, but the upload to $onMac needs a Mac with Xcode, as its build does. They read the values and the secrets of the release from variables of the process. A renamed `$environment` also changes in `tool/release/google_play.dart`, which reads the id of the Android app, in `${CiRole.uploadToGooglePlayFile}`, which has the path of the app bundle, and in `tool/release/ios_app.dart`, which reads the id of the iOS app.

The build number is the time of the build in UTC: the year, the day of the year, the hour and the minute. It grows with every build, so a new one never has a number that a store has seen. The version that users see is still the part of `version` in `pubspec.yaml` before the `+`.
''';
}

/// The template of the [CiRole]: the scripts of a release and the steps by hand
/// that set it up, one for each store, the script that writes the values of a
/// build, the files that git ignores, the section of the role in the README of
/// the app, and its notes for coding agents.
final class _CiTemplate extends RoleTemplate<CiData> {
  const _CiTemplate();

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(ciRoleBundle),
        CiRole.googlePlayReleaseStep,
        CiRole.testFlightReleaseStep,
        BrickContribution(ciRoleEnvBundle, when: const {envRole}),
        for (final (pattern, comment) in const [
          ('*.jks', _keystoreComment),
          ('*.keystore', _keystoreComment),
          ('*.p8', _appleKeyComment),
        ])
          AppEntryRole.gitignore.entry(pattern, comment),
        AppEntryRole.agentSections.entry(
          ciRole.description,
          AgentNote.ofRole(_agentNote),
        ),
        AppEntryRole.agentSections.entry(
          ciRole.description,
          AgentNote.ofRole(_envAgentNote),
          when: const {envRole},
        ),
      ];

  /// Checks the tools of the templates of roles, which the module rule
  /// `ci.dart_tools` does not read.
  @override
  List<SmfIssue> validate(RoleHookInput<CiData> input) => _toolIssuesOf(
        input.data.where((data) => data.origin is RoleTemplateOrigin),
        input,
      );

  @override
  RoleOutput render(RoleHookInput<CiData> input) => RoleOutput(
        vars: {
          'google_play_step': CiRole.googlePlayReleaseStep.title,
          'testflight_step': CiRole.testFlightReleaseStep.title,
          'setup_heading': AppEntryRole.setupHeading,
        },
        fragments: [
          AppEntryRole.readmeSections.entry(
            CiRole.readmeHeading,
            _readmeSection(
              ciRole.pipelineIn(input),
              hasEnv: input.has(envRole),
            ),
          ),
        ],
      );
}
