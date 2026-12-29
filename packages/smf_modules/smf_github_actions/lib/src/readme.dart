import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_github_actions/src/github_actions_module.dart';
import 'package:smf_github_actions/src/release_workflow.dart';

/// The command that gives the variables of an environment on GitHub, whose name
/// goes at its end, the values of [EnvRole.dotEnvFile].
///
/// It leaves out each key without a value, since GitHub refuses an empty
/// variable, and the command would fail. The GitHub CLI takes a `$` before a
/// capital letter or a digit for the name of a variable, whose value it puts
/// there, so each `$` gets a backslash, which the CLI removes.
const _copyFilledKeys =
    r"""grep -Ev '^[^=]*=[[:space:]]*("")?[[:space:]]*(#|$)' """
    '${EnvRole.dotEnvFile} | '
    r"""sed 's/\$/\\$/g' | gh variable set --env-file - --env""";

/// The section of the module in the README of the app: how to start a build on
/// GitHub, where the values of an environment go in an app with the env role,
/// as [hasEnv] tells, how to stay on one version of Flutter, and how to set up
/// and start a release. What CI runs is in the section of the role.
String readmeSectionOf(CiPipeline pipeline, {required bool hasEnv}) {
  final build = pipeline.build;
  final variables = [
    for (final command in build.prepare) ...command.variables,
  ];
  final first = build.environments.first;
  final names = [for (final name in build.environments) '`$name`'];
  final environments =
      '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
  final release = pipeline.release.environment;
  final buffer = StringBuffer('''
`${GithubActionsModule.workflowFile}` runs on GitHub once you push the app there. Each push runs the checks of the section "${CiRole.readmeHeading}", which need no setup.

To build an APK, open **Actions**, then **CI**, then **Run workflow**, and pick an environment, or run:

```bash
gh workflow run ci.yml -f environment=$first
```

The file has to be on the default branch of the repository for that. The APK is an artifact of the run. Each run gets a new machine, so the debug key of its APK is new too.

The environments are the flavors of the app: a new or renamed flavor goes under `options` of the input `environment` in `${GithubActionsModule.workflowFile}`, and a renamed `$first` into its `default` too. `${GithubActionsModule.releaseWorkflowFile}` releases `$release` alone, so a renamed `$release` changes in every line there that has it, also inside the path of the file.
''');
  if (hasEnv) {
    buffer.write('''

A build takes the values of `${EnvRole.dotEnvFile}` from the variables of the GitHub environment that you picked. Set them in **Settings**, **Environments**, one environment for each of $environments that you build, under **Environment variables**, by the names of the keys${_keysOf(variables)}

```bash
gh variable set <KEY> --env $first --body '<value>'
```

Repeat this for each environment that needs it. GitHub documents environment variables on a private repository only for its paid plans, though a private repository on the Free plan takes them with this command too. If yours does not, set **Repository variables** instead, which give every build the same values. A key of your own also needs a line under `env:` of the step that writes `${EnvRole.dotEnvFile}`, in both workflows, as in `MY_SERVICE_KEY: \${{ vars.MY_SERVICE_KEY }}`.
''');
  }
  buffer
    ..write('''

CI runs the latest stable Flutter, so a new release can turn it red with no change in your code: `flutter analyze` fails on a new deprecation, and the format check on a change of the formatter. To stay on the version that you develop with, add `flutter-version: <version>` under each `channel: stable`, in both workflows, with the version that `flutter --version` prints, and change it when you upgrade. The jobs on a Mac name their Xcode in the same way: `DEVELOPER_DIR` of ${_jobNamesOf(macJobsOf(pipeline.release))} in `${GithubActionsModule.releaseWorkflowFile}`, where a comment tells when to name a newer one. They have Xcode 27, so stay on Flutter 3.47 or newer to release to TestFlight.

A build that fails on a download usually passes when you run it again.
''')
    ..write(_releasePartOf(pipeline.release, hasEnv: hasEnv));
  return '$buffer';
}

/// The end of the sentence that names the keys of an app, with [variables], one
/// for each key, in a list with their descriptions when the app has some. With
/// the GitHub CLI, the sentence goes on.
String _keysOf(List<CiVariable> variables) {
  const cli = 'With the GitHub CLI:';
  if (variables.isEmpty) return '. $cli';
  final items = [
    for (final CiVariable(:name, :description) in variables)
      '- `$name`: $description',
  ];
  return ':\n\n${items.join('\n')}\n\n$cli';
}

/// The part of the section that tells of [release]: how to start it, how to set
/// up its environment and values, with the values of [EnvRole.dotEnvFile] in an
/// app with the env role, as [hasEnv] tells, and how to repeat an upload.
String _releasePartOf(CiRelease release, {required bool hasEnv}) {
  final CiRelease(:environment, :stores) = release;
  final titles = [for (final store in stores) store.title].join(' and ');
  final choices = storeChoicesOf(release);
  final commands = [
    for (final choice in choices)
      "gh workflow run release.yml -f store='$choice'",
  ].join('\n');
  final jobs = stores.map(releaseJobsOf);
  final rows = [
    for (final store in stores)
      for (final variable in store.check.variables)
        _rowOf(variable, store: store.title),
  ].join('\n');
  final buffer = StringBuffer('''

### Release

`${GithubActionsModule.releaseWorkflowFile}` builds the app for `$environment` and sends it to the testers of $titles, or of the one that you pick. It runs only when you start it: open **Actions**, then **Release**, then **Run workflow**, and pick ${_boldOf(choices)}, or run one of these:

```bash
$commands
```

This file has to be on the default branch too. Before the first release, set up the environment `$environment` on GitHub, in this order:

1. In **Settings**, **Environments**, create `$environment` if it is not there.
2. Under **Deployment branches and tags** of `$environment`, pick **Selected branches and tags** and add your default branch. Without this rule, everyone who can push to the repository can read the secrets, with a workflow on a branch of their own. **Protected branches only** does not do it: in a repository without a protected branch, it lets every branch in. The rule holds for a build of `$environment` by `${GithubActionsModule.workflowFile}` too. It is as strong as your default branch: whoever can push there can still read the secrets, so protect that branch where others can push. A private repository on the Free plan cannot protect a branch.
3. Add these values to `$environment`. A release to one store needs only the values of that store. The steps of the section "${AppEntryRole.setupHeading}" tell how to get them.

| Store | Name | Where | Value |
| --- | --- | --- | --- |
$rows

In a terminal of macOS or Linux, in the directory of the app, the GitHub CLI sets a secret in one of three ways, none of which leaves the value in the history. Give it the path of your file:

- A password, which it asks for: `gh secret set <NAME> --env $environment`
- The text of a file, such as a JSON key or a `.p8` file: `gh secret set <NAME> --env $environment < "\$HOME/Downloads/key.json"`
- A file in base64, such as a keystore: `base64 < "\$HOME/upload-keystore.jks" | gh secret set <NAME> --env $environment`

Keep the file of a key out of the directory of the app, since git does not ignore a JSON key there, and delete it once GitHub has it. A value for the environment variables is no secret: `gh variable set <NAME> --env $environment --body '<value>'`.

GitHub documents the secrets and the branch rule of an environment on a private repository only for its paid plans, though a private repository on the Free plan has both too. If yours does not, add the values under **Secrets and variables**, **Actions** instead, where everyone who can push to the repository can read the secrets. Whoever can read a key can do all that its row in the table says. So where others can push, leave out a key that you would not give to each of them, such as the one for your whole Apple team, and release to the other store alone.
''');
  if (hasEnv) {
    buffer.write('''

A release also takes the values of `${EnvRole.dotEnvFile}` from the variables of `$environment`, and never from the file on your machine. Once that file has your values for `$environment`, this command copies each key that has one, in such a terminal too:

```bash
$_copyFilledKeys $environment
```
''');
  }
  final wrongValue =
      hasEnv ? ' or a wrong value of `${EnvRole.dotEnvFile}`' : '';
  buffer.write('''

The release to a store has three jobs, each only after the one before it passed: ${_jobNamesOf(jobs.map((job) => job.check))} look at your setup and list every problem that they find, ${_jobNamesOf(jobs.map((job) => job.build))} build the app, and ${_jobNamesOf(jobs.map((job) => job.publish))} send it to the store. A problem with one store does not stop the release to the other. The packages of the app run their code in the build and can read what that job gets, so give it no key of a store account.

${_jobNamesOf(macJobsOf(release))} run on a Mac. In a private repository, a minute there costs about ten times as much as on Linux, out of the same monthly allowance as your checks.

GitHub does not always have a free Mac. A job that got none ends after about 15 minutes as cancelled, with the message "The job was not acquired by Runner of type hosted even after multiple attempts". None of its steps ran, so pick **Re-run failed jobs** on the page of the run to queue it again.

When a job fails and the cause is outside the repository, such as a missing value or an account that the store does not let in yet, solve it and pick **Re-run failed jobs** on the page of the run. That goes on where the release stopped, and sends nothing to a store that has the app already. An upload sends the same file again, without a new build, for as long as GitHub keeps the file: $releaseFileDays days. After that, or when a build that passed had the wrong upload key$wrongValue, pick **Re-run all jobs** instead, within 30 days of the first run: GitHub then builds the app again and sends it to every store of the run, also to one that has the app already. To leave that one out, start a new release to the other store alone. A run that you repeat takes the commit of its first attempt: after you changed a file of the app, such as its id or this workflow, push the change and start a new release with **Run workflow** instead.

The file of a build is an artifact of the run, so in a public repository everyone who is signed in to GitHub can download it.

One release runs at a time. The next one waits for it, and when several wait, GitHub keeps only the newest and cancels the others.
''');
  return '$buffer';
}

/// The ids of [jobs] of the workflow of the release, for a sentence.
String _jobNamesOf(Iterable<String> jobs) =>
    [for (final job in jobs) '`$job`'].join(' and ');

/// [choices] of the input of the workflow, as the page of GitHub shows them,
/// for a sentence.
String _boldOf(List<String> choices) {
  final names = [for (final choice in choices) '**$choice**'];
  return '${names.sublist(0, names.length - 1).join(', ')} or ${names.last}';
}

/// The row of [variable] in the table of the values of a release to [store],
/// with the part of an environment on GitHub that takes it.
String _rowOf(CiVariable variable, {required String store}) {
  final CiVariable(:name, :secret, :description) = variable;
  final where = secret ? 'Environment secrets' : 'Environment variables';
  return '| $store | `$name` | $where | $description |';
}
