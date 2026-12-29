import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_github_actions/src/steps.dart';

/// The action that sets up Dart alone, for the jobs that need no Flutter,
/// pinned as [checkoutAction] is.
const _dart =
    'dart-lang/setup-dart@cee4e449d4fea02e63936d7de06aebedcd436e91 # v1.9.0';

/// The action that gets an artifact of the run, pinned as [checkoutAction] is.
const _download =
    'actions/download-artifact@9000827ccba6bdab643e8b6fd33ac0654aef8333 # v8.0.2';

/// The machine of GitHub for a job that needs Xcode. GitHub names it after the
/// major version of its Xcode, and `macos-latest` has an older one.
const _xcodeMachine = 'xcode-27';

/// The Xcode of [_xcodeMachine] for a job that needs one: a final version, of
/// those that the readme of the image lists.
const _xcode = '/Applications/Xcode_27.2.app/Contents/Developer';

/// The readme of the image of [_xcodeMachine], for the developer who has to
/// name another [_xcode].
const _xcodeMachineReadme =
    'https://github.com/actions/runner-images/blob/main/images/macos/'
    '$_xcodeMachine-arm64-Readme.md';

/// The machine of GitHub for every other job of a release.
const _linuxMachine = 'ubuntu-latest';

/// The choice of the developer that releases to both stores, the default.
const _bothStores = 'both';

/// What the developer can pick as the store of [release]: both of them, or one
/// by its title.
List<String> storeChoicesOf(CiRelease release) => [
      _bothStores,
      for (final CiStoreRelease(:title) in release.stores) title,
    ];

/// For how many days GitHub keeps the file of a build, and so for how long an
/// upload that failed can run again without a new build. An app of a store is
/// large, and the storage of a free account is small.
const releaseFileDays = 3;

/// The ids of the three jobs of [store] in the workflow of the release: the
/// check, the build and the upload.
({String check, String build, String publish}) releaseJobsOf(
  CiStoreRelease store,
) =>
    (
      check: '${store.id}_check',
      build: '${store.id}_build',
      publish: '${store.id}_publish',
    );

/// The ids of the jobs of [release] that run on a Mac, with [_xcode].
List<String> macJobsOf(CiRelease release) => [
      for (final store in release.stores)
        if (store.needsXcode) ...[
          releaseJobsOf(store).build,
          releaseJobsOf(store).publish,
        ],
    ];

/// The workflow of [release], which [CiRole.pipelineIn] gives: the text of
/// `.github/workflows/release.yml`.
///
/// It runs only when a developer starts it, so an app that is not set up for a
/// store never fails. The developer picks both stores or one of them. Each
/// store has three jobs, and a job runs only after the one before it passed, so
/// nothing builds before the check passes. The choice is a condition of the
/// check alone, since GitHub also skips a job that needs a skipped one. No job
/// needs one of the other store, so a problem with one store never stops the
/// release to the other.
///
/// The three are apart because the code of every package runs in a build, can
/// read each secret of its job and can change what a later step runs. GitHub
/// gives a job only the secrets that its own text names, so the build never has
/// the key of a store account, although all three name the same environment.
/// The check and the upload have that key, so they run nothing but the scripts
/// of the repository and actions of GitHub and of the Dart team: no Flutter and
/// no package. No job uses a cache, since a build could leave a Dart SDK of its
/// own there for the other two; `setup-dart` caches unless it is told not to.
///
/// The upload gets the file of the build in the directory where the build wrote
/// it, after the checkout, and never at the root, where a file could take the
/// place of a script. The artifact has one name for every attempt, so an upload
/// that runs again finds the file of the build that passed.
///
/// The build and the upload of a store with [CiStoreRelease.needsXcode] run on
/// a Mac, with one Xcode for the two. Every other job runs on Linux, the check
/// of such a store too, since a minute on a Mac costs about ten times as much.
///
/// The whole workflow is one concurrency group, without `cancel-in-progress`:
/// a store may drop an upload when another starts, so the next release waits.
String releaseWorkflowOf(CiRelease release) => '''
# The release of this app to the testers of a store. The section "GitHub
# Actions" of README.md tells how to set it up and how to start it.
#
# The check, the build and the upload for a store are a job each, since the code
# of every package of the app runs in the build and can read the secrets of its
# job. So the build gets no key of a store account, the other two jobs run only
# the scripts of this repository, and no job uses a cache, which a build could
# fill for them. No job needs one of the other store, so a problem with one store
# does not stop the release to the other.
#
# ${CiRole.releaseSummaryVariable} is the path of the file whose text GitHub shows on the page of
# the run. It stands in front of each command, since GitHub does not fill in a
# variable of the shell under `env:`. `exec` puts the command in the place of the
# shell, since GitHub tells only the shell when you cancel a run: so an upload
# still deletes the file with its key, and stops.
name: Release

on:
  workflow_dispatch:
    inputs:
      store:
        description: The store whose testers get the app
        type: choice
        required: true
        default: $_bothStores
        options:
${storeChoicesOf(release).map((choice) => '          - $choice').join('\n')}

permissions:
  contents: read

# One release runs at a time. The next one waits and does not cancel it.
concurrency:
  group: release

jobs:
${[
      for (final store in release.stores) _jobsOf(store, release.environment),
    ].join('\n\n')}
''';

/// The three jobs of [store], which all take their values from [environment]
/// on GitHub. Only the upload is a deployment there.
String _jobsOf(CiStoreRelease store, String environment) {
  final CiStoreRelease(:id, :title, :needsXcode, :artifact) = store;
  final jobs = releaseJobsOf(store);
  return '''
  ${jobs.check}:
    name: Check the setup for $title
    if: inputs.store == '$_bothStores' || inputs.store == '$title'
    runs-on: $_linuxMachine
    timeout-minutes: 10
    environment:
      name: $environment
      deployment: false
    steps:
$_checkoutStep
$_dartStep
${_stepOf(store.check)}

  ${jobs.build}:
    name: Build for $title
    needs: ${jobs.check}
${needsXcode ? _macOfBuild(jobs.publish) : _linux}
    timeout-minutes: 45
    environment:
      name: $environment
      deployment: false
    steps:
$_checkoutStep
${[
    if (!needsXcode) javaStep(cache: false),
    flutterStep(cache: false),
  ].join('\n')}
${store.build.map(_stepOf).join('\n')}
      - uses: $uploadAction
        with:
          name: $id
          path: $artifact
          if-no-files-found: error
          retention-days: $releaseFileDays

  ${jobs.publish}:
    name: Send to $title
    needs: ${jobs.build}
${needsXcode ? _macOfUpload(jobs.build) : _linux}
    timeout-minutes: 45
    environment:
      name: $environment
    steps:
$_checkoutStep
$_dartStep
      - uses: $_download
        with:
          name: $id
          path: ${artifact.substring(0, artifact.lastIndexOf('/'))}
${store.publish.map(_stepOf).join('\n')}''';
}

/// The machine of a job that needs no Xcode, at the indent of a key of a job.
const _linux = '    runs-on: $_linuxMachine';

/// The machine of a job that needs Xcode, and the variable with which every
/// tool of Apple takes [_xcode].
const _mac = '''
    runs-on: $_xcodeMachine
    env:
      DEVELOPER_DIR: $_xcode''';

/// The Mac of a build, whose upload is the job [publish]. The comment tells the
/// developer why the job names its Xcode, and when to name another one, since
/// SMF cannot change the file once it is in the repository of the app.
String _macOfBuild(String publish) => '''
    # From April 2027, Apple takes only apps built with the SDK of iOS 27. This
    # machine has it, and `macos-latest` may have an older one. DEVELOPER_DIR
    # names one final version of Xcode, so that the build and the upload use the
    # same one, also when the upload runs again days later. GitHub keeps the iOS
    # platform of only three versions of Xcode there, betas included. So name a
    # newer final version, here and in $publish, before three newer
    # ones are there, or once a build says that its iOS is not installed:
    # $_xcodeMachineReadme
$_mac''';

/// The Mac of an upload, whose build is the job [build].
String _macOfUpload(String build) => '''
    # The Mac and the Xcode of $build: change the two jobs together.
$_mac''';

/// The step that gets the repository, without leaving the token of the run in
/// it for the commands of the job.
const _checkoutStep = '''
      - uses: $checkoutAction
        with:
          persist-credentials: false''';

/// The step that sets up Dart, without the cache that a build could fill.
const _dartStep = '''
      - uses: $_dart
        with:
          sdk: stable
          cache: false''';

/// The step of [command], which gets the file of the summary of its step in
/// [CiRole.releaseSummaryVariable], through an assignment in front of it: under
/// `env:`, `\$GITHUB_STEP_SUMMARY` would stay as it is written.
///
/// `exec` runs the command in the process of the shell. GitHub sends the signal
/// of a cancelled run or of a timeout to that process alone, and a shell does
/// not pass it on, so the script of an upload would not delete the file with
/// the key. Nothing after such a command runs, so [command] has to be a single
/// one, without `&&`.
String _stepOf(CiCommand command) => stepOf(
      command,
      text: '${CiRole.releaseSummaryVariable}="\$GITHUB_STEP_SUMMARY" exec '
          '${command.command}',
    );
