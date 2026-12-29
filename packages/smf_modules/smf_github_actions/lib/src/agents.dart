import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_github_actions/src/github_actions_module.dart';

/// The note of the module in the guide for coding agents of the app, in the
/// section of the CI role, after what the role says there. Its first line
/// names the host, as the note of a provider that wraps a package names the
/// package.
const agentNote = '''
With `GitHub Actions`:

- `${GithubActionsModule.workflowFile}` has the two jobs: `checks`, on each push, and `build`, which a developer starts for an environment.
- `${GithubActionsModule.releaseWorkflowFile}` sends the app to the testers of Google Play, in three jobs: `google_play_check`, `google_play_build` and `google_play_publish`. Only the developer starts it, so never run it yourself, and never ask the developer for a secret or write one into a file.
- The code of every package of the app runs in `google_play_build`, so never give that job the key of a store account, such as `GOOGLE_PLAY_SERVICE_ACCOUNT`. The other two jobs have that key, so they run only scripts of this repository: add no other action, no `flutter` command, no `pub get` and no cache to them.
- The input `environment` of `workflow_dispatch` in `${GithubActionsModule.workflowFile}` lists the flavors of the app under `options`, with the default flavor as its `default`: a new or renamed flavor goes there too. A renamed `prod` also changes in every line of `${GithubActionsModule.releaseWorkflowFile}` that has it, also inside a path.
- Never put `\${{ … }}` in a `run:` line, which would make a value a part of the script. Pass the value through `env:` of the step, and read it as a variable of the shell.
- Each `uses:` line is pinned to a full commit, with its tag in a comment after it. To update an action, change the two together.
''';

/// The note of the module in an app with the env role.
const envAgentNote = '''
- A new key of `${EnvRole.dotEnvFile}` needs a line under `env:` of each step that runs `${CiRole.writeEnvFile}`, in `${GithubActionsModule.workflowFile}` and in `${GithubActionsModule.releaseWorkflowFile}`, as in `MY_SERVICE_KEY: \${{ vars.MY_SERVICE_KEY }}`. Without it, a build leaves that value empty.
''';
