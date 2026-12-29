import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_github_actions/src/steps.dart';

/// The variable of the process that has the environment of a build, so that
/// the choice of the developer never is a part of the text of a script.
const _environmentVariable = 'APP_ENVIRONMENT';

/// The choice of the developer, where GitHub reads an expression.
const _chosenEnvironment = r'${{ inputs.environment }}';

/// The workflow of an app with [pipeline], which [CiRole.pipelineIn] gives:
/// the text of `.github/workflows/ci.yml`.
///
/// A job for the checks runs on each push, on any branch whichever default a
/// repository has, and on no tag. A job for the build runs when a developer
/// asks for it. The `env:` of the step of a command gives it each of its
/// [CiCommand.variables] from the value of that name on GitHub, and no step
/// gets one that its command does not list. No `run:` has an expression, so
/// that no value runs as code.
///
/// A new push cancels the run of an older push of its branch. The group of a
/// build has its environment, since GitHub keeps one run waiting in a group and
/// cancels the run that waited before: otherwise, of three builds started one
/// after another, the second would never run.
///
/// GitHub shows a job that it skips with the name as it is written, expressions
/// included, so the name of the build has none: the title of the run tells the
/// environment. An empty title leaves a push the line of its commit.
String workflowOf(CiPipeline pipeline) {
  final build = pipeline.build;
  return '''
# The CI of this app. The section "GitHub Actions" of README.md tells what it
# runs and where its values come from.
name: CI
run-name: \${{ inputs.environment && format('Build for Android ({0})', inputs.environment) || '' }}

on:
  push:
    branches: ["**"]
  workflow_dispatch:
    inputs:
      environment:
        description: The environment to build the Android app for
        type: choice
        required: true
        default: ${build.environments.first}
        options:
${build.environments.map((name) => '          - $name').join('\n')}

permissions:
  contents: read

concurrency:
  group: \${{ github.workflow }}-\${{ github.ref }}-\${{ github.event_name }}-$_chosenEnvironment
  cancel-in-progress: \${{ github.event_name == 'push' }}

jobs:
  checks:
    name: Format, analyze and test
    if: github.event_name == 'push'
    runs-on: ubuntu-latest
    timeout-minutes: 20
    steps:
      - uses: $checkoutAction
${flutterStep(cache: true)}
${pipeline.checks.map(stepOf).join('\n')}

  build:
    name: Build for Android
    if: github.event_name == 'workflow_dispatch'
    runs-on: ubuntu-latest
    timeout-minutes: 45
    environment: $_chosenEnvironment
    steps:
      - uses: $checkoutAction
${javaStep(cache: true)}
${flutterStep(cache: true)}
${build.prepare.map(stepOf).join('\n')}
${_buildStepOf(build)}
      - uses: $uploadAction
        with:
          name: app-$_chosenEnvironment-release
          path: ${build.artifact.of(_chosenEnvironment)}
          if-no-files-found: error
''';
}

/// The step that runs the build, with the choice of the developer in a variable
/// of the process.
String _buildStepOf(CiBuild build) => step(
      build.name,
      build.command.of('"\$$_environmentVariable"'),
      env: const {_environmentVariable: _chosenEnvironment},
    );
