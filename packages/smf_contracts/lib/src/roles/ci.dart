import 'package:meta/meta.dart';
import 'package:smf_contracts/bundles/ci_role_bundle.dart';
import 'package:smf_contracts/bundles/ci_role_env_bundle.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_contracts/src/roles/shell_words.dart';

part 'ci/ci_data.dart';
part 'ci/ci_pipeline.dart';
part 'ci/ci_release.dart';
part 'ci/ci_rules.dart';
part 'ci/ci_template.dart';

/// The CI role; see [CiRole].
const ciRole = CiRole._();

/// The role of the continuous integration of the app: what runs on a server
/// once the developer pushes the app to a repository, what builds the app for
/// an environment on request, and what releases it to the testers of a store.
///
/// The role knows what runs and not where. An app has at most one provider,
/// since a repository lives on one host. [pipelineIn] gives the commands as
/// data, the same for every provider, and the provider writes them in the
/// format of its host, from its render hook. A file with such a format comes
/// from [RoleOutput.files], since its syntax may read like a tag of a brick.
/// What the app needs before a command runs is in git or comes from
/// `flutter pub get`, but for a tool that the build of the iOS app runs: a
/// module names it as a [CiDartTool], and the role installs it. The modules
/// give the role nothing else.
///
/// A provider keeps to the following, which only its own tests and a real run
/// on its host can show:
/// - on each push, a job runs [CiPipeline.checks] in their order, in a fresh
///   copy of the repository, without any setup by the developer;
/// - on request, the developer chooses one of [CiBuild.environments], the
///   first by default. A job then runs [CiBuild.prepare] in their order, runs
///   [CiBuild.command] for the environment, and keeps the file
///   [CiBuild.artifact] of the environment;
/// - on request, and at no other time, CI releases the app to a store of
///   [CiPipeline.release], as below;
/// - each command runs in a POSIX shell at the root of the repository, on a
///   machine with the Flutter SDK and a JDK, which the provider sets up. The
///   check and the upload of a release need only Dart and `openssl`. For a
///   store with [CiStoreRelease.needsXcode], the build and the upload run on a
///   Mac, with Xcode in place of the JDK;
/// - the commands of a build run on one machine with one home directory and,
///   where the host sets one, one `PUB_CACHE`, since a [CiDartTool] that one of
///   them installs is in the pub cache for a later one;
/// - a command gets a variable of the process for each of its
///   [CiCommand.variables], with the value that the developer gave it on the
///   host for the environment of the build or of the release, and none that
///   only other commands list. On a host that gives variables only to a whole
///   job, a job gets those that its commands list, and none that only the
///   commands of other jobs list;
/// - a value reaches a command only as a variable of the process, and never
///   as a part of the text of a script, so that no value runs as code. The
///   value of a [CiVariable.secret] goes where the host keeps its secrets, out
///   of its logs.
///
/// A provider keeps to the following for a release:
/// - for each store that the developer asks for, it runs
///   [CiStoreRelease.check], then [CiStoreRelease.build] and then
///   [CiStoreRelease.publish], and nothing after a command that failed. The
///   release to one store goes on when the release to another fails;
/// - where the host has jobs, the check, the build and the upload are a job
///   each. The code of every package runs in a build and can read each variable
///   of its job, and change what a later command of the job runs, so only the
///   border of a job keeps the key of a store from it. For the same reason, the
///   jobs of the check and of the upload take nothing that a build may have
///   written, such as a cache, but for the file of the next point;
/// - the job of the upload starts from a fresh copy of the same commit and gets
///   the file [CiStoreRelease.artifact] of the build, at that path. Once an
///   upload fails, the developer can repeat it with the same file, without a
///   new build, for as long as the host keeps the file;
/// - a host with one machine for a release runs the three one after another in
///   one copy of the repository, where the file is at its path already, and
///   keeps that file for the developer. The release to another store gets a
///   copy of its own, since a script of a build never replaces what the build
///   of another store wrote. The packages of the app can read the key of the
///   store there, and the section of the provider in the README says so;
/// - where the host can make a run wait for another, one release runs at a
///   time, for all stores together. The next one waits for it and does not
///   cancel it, since a store may drop an upload that is under way when another
///   starts. On a host that cannot, the section of the provider in the README
///   says to start a release only once the one before it has ended;
/// - on a host that shows the developer a summary of a run, the commands of a
///   release get [releaseSummaryVariable];
/// - where a host that cancels a run tells only the shell that it started, a
///   command of a release runs in the place of the shell, with `exec`. A shell
///   passes no signal on, and [uploadToTestFlightFile] has to get it, to stop
///   and delete the file with its key.
///
/// The upload is a command of the role and not a feature of the host, so an app
/// keeps its way to a store when it moves to another host. A provider that
/// sends the file with the upload of its host does not keep to the role, and
/// the rule below reports it.
///
/// The template of the role generates the scripts of a release, the Dart files
/// of [interface], and in an app with the env role [writeEnvFile], the script
/// that writes [EnvRole.dotEnvFile] for a build. They need only Dart and
/// `openssl`, and run on macOS and Linux, but for [uploadToTestFlightFile],
/// which also needs Xcode. None of them takes a secret as an argument or prints
/// one, also not when a store repeats one in its answer. The template keeps
/// every keystore and every `.p8` file, the form in which Apple gives a key,
/// out of git with [AppEntryRole.gitignore], wherever in the app the developer
/// puts it. It also writes the section [readmeHeading] of the README of the
/// app, which has the commands of [pipelineIn], and the notes of the role in
/// the guide for coding agents, and lists [googlePlayReleaseStep] and
/// [testFlightReleaseStep] among the steps by hand of the app. A provider tells
/// in a section of its own how a developer starts a build and a release on its
/// host, and where the values of an environment and the secrets of a release
/// go.
///
/// The rule `ci.dart_tools` checks the tools that the modules name. The rule
/// `ci.pipeline_rendered` checks that the files of the provider have the
/// commands. It reads text, so it sees what the files have and not what they
/// do; see [CiRole.structuralRules].
final class CiRole extends Role<CiData> {
  const CiRole._();

  /// The heading of the section of the README of the app in which the
  /// template tells what CI runs.
  static const readmeHeading = 'Continuous integration';

  /// The path of the script that writes [EnvRole.dotEnvFile] for a build, in
  /// an app with the env role.
  ///
  /// It reads the keys from [EnvRole.exampleFile] when it runs, and the
  /// value of each from the variable of the process of the same name.
  /// It stops and writes nothing when [EnvRole.dotEnvFile] has a value, so it
  /// never replaces what a developer filled in, and a job that runs it starts
  /// from a copy of the repository, which has no such file. A key without a
  /// value never stops it. It prints the names of such keys and adds them to
  /// the summary of [releaseSummaryVariable], since a build has only the values
  /// that its host gives, and none that the developer has on a machine.
  static const writeEnvFile = 'tool/write_env.dart';

  /// The path of the script that checks what the developer has set up for a
  /// release, [CiStoreRelease.check]. It takes the id of a store as its one
  /// argument, and reports every problem that it sees at once, with what to do
  /// about each, and what no check can see before the release. It fails when
  /// there is a problem, also one that passes, such as a review of the app that
  /// is in progress. It also fails when it could not check something that the
  /// release needs, such as the access to the app without a connection to the
  /// store, but then it does not call the setup wrong. It only tells what may
  /// be right, such as a release that waits to be sent for review, and what it
  /// could not see but the release does not need, such as the tracks of the
  /// app.
  static const checkReleaseFile = 'tool/release/check.dart';

  /// The path of the script that writes [AppEntryRole.uploadKeyFile], and the
  /// keystore that it names, for a build of a release. It never replaces a file
  /// that is there already.
  static const writeUploadKeyFile = 'tool/release/write_upload_key.dart';

  /// The path of the script that sends the [CiStoreRelease.artifact] of Google
  /// Play to the internal track there.
  ///
  /// It never cancels a review of the app that is in progress. After a fault
  /// that may pass, it starts again with the same file, and after a commit
  /// without an answer it first looks whether the release is there. For an app
  /// from which Google Play takes only a draft, or whose changes a person has
  /// to send for review, it ends well and says what is left to do.
  static const uploadToGooglePlayFile =
      'tool/release/upload_to_google_play.dart';

  /// The path of the script that signs the app in the [CiStoreRelease.artifact]
  /// of TestFlight, and sends it there. It runs on a Mac with Xcode.
  ///
  /// It signs the app with the entitlements of the iOS project, and stops when
  /// the signed app lacks one: without that, an app would lose its push
  /// messages or its sign-in with no error. The key opens every app of the
  /// team, and the code of the packages made the artifact, so it sends only an
  /// app with the id of the iOS project. It does not wait until Apple has
  /// processed the build. When the app does not say whether it uses encryption
  /// that is not exempt, it ends well and says that testers do not get the
  /// build before the developer has answered that in App Store Connect.
  static const uploadToTestFlightFile =
      'tool/release/upload_to_testflight.dart';

  /// The name of the variable of the process that has the path of a file for
  /// the summary of a release: the scripts of a release add Markdown to that
  /// file, such as what the developer has to do next.
  ///
  /// A provider sets it for the commands of a release on a host that shows such
  /// a file. It is no value of the developer, so no command lists it in
  /// [CiCommand.variables]. A script also prints what it adds to the file, so
  /// nothing is lost on a host without one.
  static const releaseSummaryVariable = 'RELEASE_SUMMARY';

  /// The step by hand in which the developer of the app sets up a release to
  /// Google Play: the app in Play Console, the upload key, the account that
  /// sends the app, and the value of each variable of [CiStoreRelease.check] on
  /// the host.
  ///
  /// An app has CI for its checks too, and may never release, so the title says
  /// when the step is due. The scripts of a release name the step by its title,
  /// so that a problem of the setup leads to the guide.
  static const googlePlayReleaseStep = ManualStep(
    ManualStepId.role(ciRole, 'google_play_release'),
    'Before releasing to Google Play from CI, set up the release',
  );

  /// The step by hand in which the developer of the app sets up a release to
  /// TestFlight: the App ID with its capabilities, the app in App Store
  /// Connect, the key that signs and sends the app, and the value of each
  /// variable of [CiStoreRelease.check] on the host. Its title says when it is
  /// due, as that of [googlePlayReleaseStep] does.
  static const testFlightReleaseStep = ManualStep(
    ManualStepId.role(ciRole, 'testflight_release'),
    'Before releasing to TestFlight from CI, set up the release',
  );

  @override
  String get id => 'ci';

  @override
  String get description => 'CI';

  @override
  RoleCardinality get cardinality => RoleCardinality.atMostOne;

  @override
  Set<Role> get uses => const {envRole};

  /// The scripts of a release, which the template generates in every app with
  /// the role: the four of the commands, and what they share.
  @override
  RoleInterface get interface => const RoleInterface(
        files: [
          checkReleaseFile,
          writeUploadKeyFile,
          uploadToGooglePlayFile,
          uploadToTestFlightFile,
          'tool/release/app_store_connect.dart',
          'tool/release/google_play.dart',
          'tool/release/ios_app.dart',
          'tool/release/release_tools.dart',
        ],
      );

  @override
  RoleTemplate<CiData> get template => const _CiTemplate();

  @override
  List<ModuleRule<CiData>> get moduleRules => const [
        ModuleRule(
          id: 'ci.dart_tools',
          description: 'Each Dart tool that a module gives the role has the '
              'name of a package and one exact version of it, the same as '
              'every other module that names the package.',
          check: _checkDartTools,
        ),
      ];

  /// The rule `ci.pipeline_rendered`.
  ///
  /// It looks at the files of the provider other than Dart files, line by
  /// line, and leaves out each line that starts with `#` or `//`. So it does
  /// not know the format of a file, and a provider may have the commands in
  /// several files. It sees presence and not structure: a command in the wrong
  /// job, a job that never runs, a command without the variables that it reads,
  /// or a release whose build and upload share a job on a host with more all
  /// pass it. So does a build whose choice lacks [CiRelease.environment], since
  /// the commands of the release have that name too, and a build or a release
  /// that lacks a command which the other one has, such as that of
  /// [writeEnvFile]. Those are for the tests of the provider, which parse its
  /// format, and for a real run on its host.
  ///
  /// The file that a release hands to its upload counts only outside the
  /// commands. The command that packs the archive of the iOS app names its
  /// file, so a provider that keeps the file for no job would pass otherwise.
  ///
  /// It looks for no variable of a command, since a host may give a job all the
  /// variables of an environment, and then no file of the provider names one.
  @override
  List<StructuralRule<CiData>> get structuralRules => const [
        StructuralRule(
          id: 'ci.pipeline_rendered',
          description: 'The files of the provider of the role, other than '
              'Dart files, have outside their comments each command of the '
              'checks and of the preparation of a build at the end of a line, '
              'the command of the build at the end of a line and the file '
              'that the build keeps, each with something that stands for the '
              'environment or once for every environment, and each '
              'environment as a whole word. For each store of the release, '
              'they have each command at the end of a line, and, outside the '
              'commands, the file that the build hands to the upload. The '
              'rule looks for no variable that a command reads.',
          check: _checkPipelineRendered,
        ),
      ];

  /// What CI of the app runs, for [input], the input of a hook of this role
  /// or of its provider.
  ///
  /// The arguments of [EnvRole.toolArgumentsIn] go on `flutter test` and on
  /// `flutter build`, each as one word of the shell, in quotes when it needs
  /// them. With the env role, the checks start by
  /// copying [EnvRole.exampleFile] when [EnvRole.dotEnvFile] is missing: every
  /// value is empty in a fresh copy of the repository, and the command keeps
  /// the values of a developer who runs it. A build starts from [writeEnvFile],
  /// which reads a variable for each key of [EnvRole.keysIn], with the name and
  /// the description of the key. The build of a release starts from it too,
  /// with the values of [CiRelease.environment].
  ///
  /// The format check names `lib` and `test`, which every app has, since
  /// `flutter pub get` may write Dart files of tools below `build/`, which
  /// are not formatted. `flutter analyze` takes no tool arguments.
  ///
  /// The build for each store with [CiStoreRelease.needsXcode] installs every
  /// [CiDartTool] of the app, in the order of the modules that give them,
  /// before the command that builds the app. No other command does, since only
  /// the build of the iOS app runs them.
  CiPipeline pipelineIn(RoleHookInput<Object> input) {
    final hasEnv = input.has(envRole);
    final arguments = [
      for (final argument in envRole.toolArgumentsIn(input))
        shellWord(argument),
    ].join(' ');
    String withArguments(String command) =>
        arguments.isEmpty ? command : '$command $arguments';
    const packages = CiCommand._('Get the packages', 'flutter pub get');
    final prepare = [
      if (hasEnv)
        CiCommand._(
          'Write ${EnvRole.dotEnvFile} from the variables of the environment',
          'dart $writeEnvFile',
          variables: [
            for (final key in envRole.keysIn(input))
              CiVariable._(key.name, key.description),
          ],
        ),
      packages,
    ];
    final tools = {
      for (final (tool, _) in _toolsOf(dataIn(input)))
        tool.package: tool.version,
    };
    final releaseEnvironment = AppEntryRole.releaseFlavor.name;
    return CiPipeline._(
      checks: [
        if (hasEnv)
          const CiCommand._(
            'Copy ${EnvRole.exampleFile} to ${EnvRole.dotEnvFile}',
            '[ -f ${EnvRole.dotEnvFile} ] || '
                'cp ${EnvRole.exampleFile} ${EnvRole.dotEnvFile}',
          ),
        packages,
        const CiCommand._(
          'Check the format',
          'dart format --output=none --set-exit-if-changed lib test',
        ),
        const CiCommand._('Analyze', 'flutter analyze'),
        CiCommand._('Test', withArguments('flutter test')),
      ],
      build: CiBuild._(
        environments: [for (final flavor in AppEntryRole.flavors) flavor.name],
        prepare: prepare,
        name: 'Build the Android app',
        command: CiPerEnvironment._(
          'flutter build apk --release --flavor ',
          arguments.isEmpty ? '' : ' $arguments',
        ),
        artifact: const CiPerEnvironment._(
          'build/app/outputs/flutter-apk/app-',
          '-release.apk',
        ),
      ),
      release: CiRelease._(
        environment: releaseEnvironment,
        stores: [
          _googlePlayRelease(
            environment: releaseEnvironment,
            prepare: prepare,
            arguments: arguments,
          ),
          _testFlightRelease(
            environment: releaseEnvironment,
            prepare: prepare,
            tools: tools,
            arguments: arguments,
          ),
        ],
      ),
    );
  }
}
