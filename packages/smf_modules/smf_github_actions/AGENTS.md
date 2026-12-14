# smf_github_actions

The guide of the module `github_actions` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the CI role and uses the env role. The contract of each, with its tests in running apps: [CI](../../smf_contracts/doc/roles/ci.md), [env](../../smf_contracts/doc/roles/env.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_github_actions` | `github_actions` | Provides the CI role on GitHub Actions: its render hook writes what `ciRole.pipelineIn` gives into `.github/workflows/ci.yml` (`GithubActionsModule.workflowFile`), because a brick would take `${{ … }}` for its own tag. On each push to a branch, the job `checks` runs the checks of the role. From the Actions tab or with `gh workflow run`, the job `build` runs for the environment that the developer picks: the preparation of the role, the build as `flutter build apk --release --flavor "$APP_ENVIRONMENT" …`, and an upload of the APK that fails when the file is missing. The step that runs `tool/write_env.dart` maps each key of the role to `${{ vars.<key> }}`, and no `run:` has an expression. A new push cancels the run of an older push of its branch, and the concurrency group of a build has its environment, since GitHub keeps only one run waiting in a group. A command that YAML would not read as a plain text, such as the first check, which starts with `[`, is a block. Each action is pinned to a full commit, with its tag in a comment, in constants of `lib/src/workflow.dart`, and the app gets no `dependabot.yml`, so what SMF puts into a repository does not change under its owner. The commits are refreshed by hand for a release of SMF. The workflow runs the latest stable Flutter, and the section `GitHub Actions` of the README of the app gives the line that stays on one version. `test/workflow_test.dart` of the package parses the file with `package:yaml`, for what the rule `ci.pipeline_rendered` of the role cannot see: the jobs and the order of their commands, the events, the map of the keys, and that no `run:` has an expression. The module has no app test, since the role has nothing to see in a running app. |
