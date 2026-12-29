import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_github_actions/src/steps.dart';

/// The action that sets up Dart alone, for the jobs that need no Flutter,
/// pinned as [checkoutAction] is.
const _dart =
    'dart-lang/setup-dart@cee4e449d4fea02e63936d7de06aebedcd436e91 # v1.9.0';

/// The action that gets an artifact of the run, pinned as [checkoutAction] is.
const _download =
    'actions/download-artifact@9000827ccba6bdab643e8b6fd33ac0654aef8333 # v8.0.2';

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

/// The workflow of [release], which [CiRole.pipelineIn] gives: the text of
/// `.github/workflows/release.yml`.
///
/// It runs only when a developer starts it, so an app that is not set up for a
/// store never fails. Each store has three jobs, and a job runs only after the
/// one before it passed, so nothing builds before the check passes.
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
/// The whole workflow is one concurrency group, without `cancel-in-progress`:
/// a store may drop an upload when another starts, so the next release waits.
String releaseWorkflowOf(CiRelease release) => '''
# The release of this app to the testers of a store. The section "GitHub
# Actions" of README.md tells how to set it up and how to start it.
#
# The check, the build and the upload are a job each, since the code of every
# package of the app runs in the build and can read the secrets of its job. So
# the build gets no key of a store account, the other two jobs run only the
# scripts of this repository, and no job uses a cache, which a build could fill
# for them.
#
# ${CiRole.releaseSummaryVariable} is the path of the file whose text GitHub shows on the page of
# the run. It stands in front of each command, since GitHub does not fill in a
# variable of the shell under `env:`.
name: Release

on:
  workflow_dispatch:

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
  final CiStoreRelease(:id, :title, :artifact) = store;
  final jobs = releaseJobsOf(store);
  return '''
  ${jobs.check}:
    name: Check the setup for $title
    runs-on: ubuntu-latest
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
    runs-on: ubuntu-latest
    timeout-minutes: 45
    environment:
      name: $environment
      deployment: false
    steps:
$_checkoutStep
${javaStep(cache: false)}
${flutterStep(cache: false)}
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
    runs-on: ubuntu-latest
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
String _stepOf(CiCommand command) => stepOf(
      command,
      text: '${CiRole.releaseSummaryVariable}="\$GITHUB_STEP_SUMMARY" '
          '${command.command}',
    );
