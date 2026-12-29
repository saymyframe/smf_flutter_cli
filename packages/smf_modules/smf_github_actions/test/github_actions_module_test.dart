@TestOn('vm')
library;

import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_github_actions/smf_github_actions.dart';
import 'package:smf_github_actions/src/agents.dart';
import 'package:smf_github_actions/src/release_workflow.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'support/apps.dart';
import 'support/workflows.dart';

/// The section of the module in the README of the app of [result].
String _readmeSectionOf(ContractResult result) {
  final readme = result.app!.files[AppEntryRole.readmeFile]!.text;
  final start = readme.indexOf('## ${GithubActionsModule.readmeHeading}\n');
  expect(start, isNot(-1));
  final end = readme.indexOf('\n## ', start);
  return readme.substring(start, end == -1 ? readme.length : end);
}

/// The part of the section of the module in the README of the app of [result]
/// that tells of the release, and the section before it.
({String build, String release}) _partsOf(ContractResult result) {
  final parts = _readmeSectionOf(result).split('\n### Release\n');
  expect(parts, hasLength(2));
  return (build: parts.first, release: parts.last);
}

/// The notes of the module in the guide for coding agents of the app of
/// [result], in their order.
List<AgentNote> _notesOf(ContractResult result) => [
      for (final (origin, _, note)
          in result.app!.entriesOf(AppEntryRole.agentSections))
        if (origin == const ModuleOrigin(GithubActionsModule.id)) note,
    ];

/// The paragraph or the item of a list of [markdown] that tells what a new
/// or renamed flavor changes.
String _newFlavorPartOf(String markdown) {
  final parts = [
    for (final part in markdown.split(RegExp(r'\n\n|\n(?=- )')))
      if (part.contains('new or renamed flavor')) part,
  ];
  expect(parts, hasLength(1), reason: 'What a new or renamed flavor changes');
  return parts.single;
}

void main() {
  const module = GithubActionsModule();

  group('GithubActionsModule', () {
    test('is infrastructure that provides the CI role and needs nothing', () {
      final descriptor = module.descriptor;

      expect(descriptor.id, const ModuleId('github_actions'));
      expect(descriptor.kind, ModuleKinds.infrastructure);
      expect(descriptor.provides, {ciRole});
      expect(descriptor.dependsOn, isEmpty);
      expect(descriptor.requires, isEmpty);
      expect(descriptor.uses, isEmpty);
      expect(descriptor.variants, isNull);
    });

    test('forms a valid registry with the modules of the tests', () {
      expect(ModuleRegistry.problemsOf(testModules), isEmpty);
    });
  });

  group('the contract harness', () {
    late List<ContractResult> results;

    setUpAll(() async {
      results = await ContractHarness(ModuleRegistry(testModules)).checkAll();
    });

    test('builds the app of the module with the env role and without it', () {
      expect(results.map((result) => result.contractCase.name), [
        'flutter_core',
        'dart_define',
        'github_actions with env',
        'github_actions',
        'shop',
      ]);
    });

    test('finds no errors in any app, and no warning', () {
      for (final result in results) {
        expect(
          result.errors.map((issue) => '$issue'),
          isEmpty,
          reason: '${result.contractCase}',
        );
        expect(result.app, isNotNull, reason: '${result.contractCase}');
        expect(result.warnings, isEmpty, reason: '${result.contractCase}');
      }
    });

    test('leaves no provider of the env role unchecked', () async {
      expect(
        await ContractHarness(ModuleRegistry(testModules)).uncheckedProviders(),
        isEmpty,
      );
    });
  });

  group('the app of the module', () {
    test('has the two workflows as files of the module, and no other file',
        () async {
      for (final modules in [withoutEnv, withEnv, withKeys]) {
        final result = await renderedApp(modules);

        expect(
          [
            for (final file in result.app!.files.values)
              if (file.owner == const ModuleOrigin(GithubActionsModule.id))
                file.path,
          ],
          ['.github/workflows/ci.yml', '.github/workflows/release.yml'],
          reason: '$modules',
        );
      }
    });

    test('passes the rule of the role with the keys of its modules', () async {
      final result = await renderedApp(withKeys);

      expect(
        [
          for (final command in pipelineOf(result).build.prepare)
            for (final variable in command.variables) variable.name,
        ],
        ShopModule.keys,
      );
      expect(
        result.app!.files[EnvRole.exampleFile]!.text,
        allOf(contains('SHOP_APPLE_KEY='), contains('SHOP_TERMS_URL=')),
      );
    });
  });

  group('the section of the module in the README of the app', () {
    test('tells how to start a build, and needs no env role for that',
        () async {
      final section = _readmeSectionOf(await renderedApp(withoutEnv));

      expect(section, contains('`${GithubActionsModule.workflowFile}`'));
      expect(section, contains('"${CiRole.readmeHeading}"'));
      expect(section, contains('**Run workflow**'));
      expect(section, contains('gh workflow run ci.yml -f environment=dev'));
      expect(section, contains('default branch'));
      // The role cannot tell this of a host, and says what follows from it.
      expect(section, contains('so the debug key of its APK is new too'));
    });

    test(
        'names the format check and the analyzer as what a new Flutter can '
        'turn red, and the line that pins Flutter under the channel of the '
        'workflow', () async {
      final result = await renderedApp(withoutEnv);
      final section = _readmeSectionOf(result);

      expect(section, contains('`flutter analyze`'));
      expect(section, contains('format check'));
      expect(section, contains('`flutter-version: <version>`'));
      expect(section, contains('`channel: stable`'));
      for (final text in [
        workflowTextOf(result),
        releaseWorkflowTextOf(result),
      ]) {
        // Under each one is where the developer adds the version.
        final channels = [
          for (final line in text.split('\n'))
            if (line.trim() == 'channel: stable') line,
        ];
        final flutters = [
          for (final line in usesLinesOf(text))
            if (line.contains('subosito/flutter-action@')) line,
        ];
        expect(channels, isNotEmpty);
        expect(channels, hasLength(flutters.length));
      }
      expect(section, contains('in both workflows'));
    });

    test(
        'names the Flutter that the Xcode of the release needs, next to the '
        'line that pins Flutter', () async {
      final result = await renderedApp(withoutEnv);
      final workflow = parsedWorkflow(releaseWorkflowTextOf(result));
      final part = _readmeSectionOf(result)
          .split('\n\n')
          .singleWhere((part) => part.contains('`flutter-version: <version>`'));

      // The machine has the major version of its Xcode in its name.
      final machine = '${jobOf(workflow, 'testflight_build')['runs-on']}';
      expect(part, contains('Xcode ${machine.split('-').last}'));
      expect(part, contains('Flutter 3.47 or newer'));
      expect(part, contains('`DEVELOPER_DIR`'));
    });

    test('says nothing of values in an app without the env role', () async {
      final section = _partsOf(await renderedApp(withoutEnv)).build;

      expect(section, isNot(contains(EnvRole.dotEnvFile)));
      expect(section, isNot(contains('gh variable set')));
      expect(section, isNot(contains('Environment variables')));
    });

    test(
        'lists the keys of the app, each with what the developer fills in, '
        'and where their values go', () async {
      final section = _readmeSectionOf(await renderedApp(withKeys));

      expect(
        section,
        contains(
          ':\n'
          '\n'
          '- `SHOP_APPLE_KEY`: The public key of the shop\n'
          '- `SHOP_TERMS_URL`: The address of the terms\n'
          '\n'
          'With the GitHub CLI:\n',
        ),
      );
      expect(section, contains('**Environment variables**'));
      expect(section, contains('**Repository variables**'));
      expect(section, contains('`dev`, `staging` and `prod`'));
      expect(section, contains('gh variable set <KEY> --env dev'));
    });

    test(
        'tells where values go in an app with the env role and no keys, and '
        'lists none', () async {
      final section = _partsOf(await renderedApp(withEnv)).build;

      expect(
        section,
        contains('by the names of the keys. With the GitHub CLI'),
      );
      expect(section, isNot(contains('- `')));
      expect(section, contains('gh variable set <KEY>'));
      expect(
        section,
        contains(r'`MY_SERVICE_KEY: ${{ vars.MY_SERVICE_KEY }}`'),
      );
    });
  });

  group('the part of the section that tells of the release', () {
    test('tells how to start it from the page of the repository or a terminal',
        () async {
      final result = await renderedApp(withoutEnv);
      final part = _partsOf(result).release;
      final workflow = parsedWorkflow(releaseWorkflowTextOf(result));

      expect(part, contains('`${GithubActionsModule.releaseWorkflowFile}`'));
      expect(part, contains('**${workflow['name']}**'));
      expect(part, contains('**Run workflow**'));
      expect(part, contains('default branch'));
      // Each choice of the workflow, in a command and by its name on the page.
      final on = workflow['on'] as YamlMap;
      final dispatch = on['workflow_dispatch'] as YamlMap;
      final store = (dispatch['inputs'] as YamlMap)['store'] as YamlMap;
      final options = store['options'] as YamlList;
      expect(
        [
          for (final match in RegExp(
            r"^gh workflow run release\.yml -f store='([^']+)'$",
            multiLine: true,
          ).allMatches(part))
            match[1],
        ],
        options,
      );
      for (final option in options) {
        expect(part, contains('**$option**'));
      }
    });

    test(
        'lists the values of each store, and whether each goes to the '
        'secrets or to the variables of the environment', () async {
      for (final modules in [withoutEnv, withEnv, withKeys]) {
        final result = await renderedApp(modules);
        final part = _partsOf(result).release;
        final rows = [
          for (final line in part.split('\n'))
            if (line.split('|')
                case [_, final title, final name, final where, final what, _]
                when name.contains('`'))
              (title.trim(), name.trim(), where.trim(), what.trim()),
        ];

        expect(rows, [
          for (final store in pipelineOf(result).release.stores)
            for (final CiVariable(:name, :secret, :description)
                in store.check.variables)
              (
                store.title,
                '`$name`',
                secret ? 'Environment secrets' : 'Environment variables',
                description,
              ),
        ]);
        expect(rows, hasLength(7));
        // Else a developer who releases to one store would look for all seven.
        expect(part, contains('only the values of that store'));
      }
    });

    test('tells what the key of Apple can do, in its row', () async {
      final part = _partsOf(await renderedApp(withoutEnv)).release;
      final row = part
          .split('\n')
          .singleWhere((line) => line.contains('| `APPLE_API_KEY` |'));

      expect(row, contains('Admin'));
      expect(row, contains('every app of your team'));
      expect(row, contains('users'));
    });

    test(
        'has the rule for the branches before the secrets, which anyone who '
        'can push could read without it', () async {
      final part = _partsOf(await renderedApp(withoutEnv)).release;
      final rule = part.indexOf('**Selected branches and tags**');

      expect(part, contains('**Environments**, create `prod`'));
      expect(rule, isNot(-1));
      expect(rule, lessThan(part.indexOf('| Store |')));
      expect(rule, lessThan(part.indexOf('gh secret set')));
      // It holds for the other workflow too, which builds for `prod` as well.
      expect(part, contains('`${GithubActionsModule.workflowFile}` too'));
      // Whoever can push to the default branch can change the workflow there.
      expect(part, contains('protect that branch where others can push'));
    });

    test(
        'draws the line for a key that others with the repository could read, '
        'where it sends the values to a place that they can', () async {
      final part = _partsOf(await renderedApp(withoutEnv)).release;
      final fallback = part.split('\n\n').singleWhere(
            (part) => part.contains('**Secrets and variables**, **Actions**'),
          );

      expect(
        fallback,
        allOf(
          contains('all that its row in the table says'),
          contains('where others can push, leave out a key'),
          contains('your whole Apple team'),
        ),
      );
    });

    test('has no command with a secret in it, only one with a variable',
        () async {
      final part = _partsOf(await renderedApp(withKeys)).release;

      final secrets = RegExp('`[^`]*gh secret set[^`]*`').allMatches(part);
      expect(secrets, hasLength(3));
      for (final command in secrets) {
        expect(command[0], isNot(contains('--body')));
      }
      // Without `--body`, it would ask for the value, and take the next line
      // of several that a developer pastes at once.
      expect(
        part,
        contains("`gh variable set <NAME> --env prod --body '<value>'`"),
      );
    });

    test(
        'takes each file with a secret from outside the app, where git cannot '
        'get it, and the keystore from where the README had it made', () async {
      final result = await renderedApp(withKeys);
      final part = _partsOf(result).release;
      final readme = result.app!.files[AppEntryRole.readmeFile]!.text;
      final paths = [
        // The path after a `<` that is no placeholder.
        for (final match in RegExp('< ([^|`]+)').allMatches(part))
          match[1]!.trim(),
      ];

      expect(paths, hasLength(2));
      expect(paths, everyElement(startsWith(r'"$HOME/')));
      final made = RegExp('keytool -genkeypair .*-keystore ("[^"]+")')
          .firstMatch(readme)![1];
      expect(paths, contains(made));
      expect(part, contains('in the directory of the app'));
      expect(part, contains('git does not ignore a JSON key there'));
    });

    test('tells what to do when GitHub had no Mac for a job', () async {
      final part = _partsOf(await renderedApp(withoutEnv)).release;

      // The words of the annotation that GitHub gives such a job, which has
      // no log to look at.
      expect(
        part,
        contains(
          'ends after about 15 minutes as cancelled, with the message "The job '
          'was not acquired by Runner of type hosted even after multiple '
          'attempts". None of its steps ran, so pick **Re-run failed jobs**',
        ),
      );
    });

    test('names the jobs of the workflow, and how long GitHub keeps the file',
        () async {
      final result = await renderedApp(withoutEnv);
      final part = _partsOf(result).release;
      final workflow = parsedWorkflow(releaseWorkflowTextOf(result));

      for (final job in (workflow['jobs'] as YamlMap).keys) {
        expect(part, contains('`$job`'));
      }
      expect(part, contains('$releaseFileDays days'));
      // The first release often stops at a check, with the other store done.
      final again = part
          .split('\n\n')
          .singleWhere((part) => part.startsWith('When a job fails'));
      expect(again, contains('**Re-run failed jobs**'));
      expect(again, contains('a missing value'));
      expect(again, contains('nothing to a store that has the app already'));
      // Only a new build has another signature or is there after that time.
      expect(
        again,
        contains(
          '$releaseFileDays days. After that, or when a build that passed had '
          'the wrong upload key, pick **Re-run all jobs** instead, within 30 '
          'days of the first run: GitHub then builds the app again and sends '
          'it to every store of the run, also to one that has the app already. '
          'To leave that one out, start a new release to the other store '
          'alone.',
        ),
      );
      // A run again has the files of the first run, also the workflow.
      expect(
        again,
        contains(
          'A run that you repeat takes the commit of its first attempt: after '
          'you changed a file of the app, such as its id or this workflow, '
          'push the change and start a new release with **Run workflow** '
          'instead.',
        ),
      );
      expect(part, contains('public repository'));
      expect(part, contains('keeps only the newest'));
      expect(
        part,
        contains(
          'A problem with one store does not stop the release to the other',
        ),
      );
    });

    test('names the jobs that run on a Mac, and what chooses their Xcode',
        () async {
      final result = await renderedApp(withoutEnv);
      final workflow = parsedWorkflow(releaseWorkflowTextOf(result));
      final onMac = [
        for (final MapEntry(:key, :value)
            in (workflow['jobs'] as YamlMap).entries)
          if ((value as YamlMap)['env'] case {'DEVELOPER_DIR': String _}) key,
      ];

      expect(onMac, hasLength(2));
      // A few releases can use up what a free account has for a month.
      final cost = _partsOf(result)
          .release
          .split('\n\n')
          .singleWhere((part) => part.contains('run on a Mac'));
      expect(cost, contains('about ten times as much as on Linux'));
      expect(cost, contains('monthly allowance'));
      for (final text in [
        _readmeSectionOf(result).split('\n\n'),
        agentNote.split('\n'),
      ]) {
        final part = text.singleWhere((part) => part.contains('DEVELOPER_DIR'));
        for (final job in onMac) {
          expect(part, contains('`$job`'));
        }
      }
    });

    test('tells of the values of .env only in an app with the env role',
        () async {
      final without = _partsOf(await renderedApp(withoutEnv)).release;
      final withRole = _partsOf(await renderedApp(withEnv)).release;

      expect(without, isNot(contains(EnvRole.dotEnvFile)));
      expect(without, isNot(contains('--env-file')));
      expect(withRole, contains('`${EnvRole.dotEnvFile}`'));
      // A value is in the file of the build, so only a new build changes it.
      expect(
        withRole,
        contains(
          'or when a build that passed had the wrong upload key or a wrong '
          'value of `${EnvRole.dotEnvFile}`, pick **Re-run all jobs** instead',
        ),
      );
      expect(withRole, contains('--env-file'));
    });

    test(
      'has a command that copies the keys of .env that have a value to prod, '
      'as they are',
      skip: Platform.isWindows ? 'The command is for a POSIX shell.' : null,
      () async {
        final part = _partsOf(await renderedApp(withKeys)).release;
        final command =
            part.split('\n').singleWhere((line) => line.contains('--env-file'));
        final directory = await Directory.systemTemp.createTemp('smf_copy');
        addTearDown(() => directory.delete(recursive: true));
        // A stand-in for the GitHub CLI, which keeps what it gets.
        final gh = File('${directory.path}/gh');
        await gh.writeAsString(
          '#!/bin/sh\necho "\$*" > arguments\ncat > values\n',
        );
        await Process.run('chmod', ['+x', gh.path]);
        await File('${directory.path}/${EnvRole.dotEnvFile}').writeAsString(
          r'''
# The key of a shop
PLAIN=appl_123

EMPTY=
SPACES=  
QUOTES=""
COMMENT= # nothing yet
QUOTES_AND_COMMENT=""  # nothing yet
PADDED=YWJjZA==
LINK="https://example.com/terms?a=#refunds"
PRICE="From $5 a month"
LAST=1
''',
        );

        final result = await Process.run(
          'sh',
          ['-c', command],
          workingDirectory: directory.path,
          environment: {
            'PATH': '${directory.path}:${Platform.environment['PATH']}',
          },
        );

        expect(result.exitCode, 0, reason: '${result.stderr}');
        expect(
          File('${directory.path}/arguments').readAsStringSync().trim(),
          'variable set --env-file - --env prod',
        );
        // The CLI skips comments and empty lines, and reads `\$` as `$`.
        expect(
          [
            for (final line
                in File('${directory.path}/values').readAsLinesSync())
              if (line.isNotEmpty && !line.startsWith('#')) line,
          ],
          [
            'PLAIN=appl_123',
            'PADDED=YWJjZA==',
            'LINK="https://example.com/terms?a=#refunds"',
            r'PRICE="From \$5 a month"',
            'LAST=1',
          ],
        );
      },
    );
  });

  group('a new or renamed flavor', () {
    test(
        'tells in the README and in the note that a new or renamed flavor '
        'goes into the options of the workflow', () async {
      final result = await renderedApp(withoutEnv);
      final on = parsedWorkflow(workflowTextOf(result))['on'] as YamlMap;
      final dispatch = on['workflow_dispatch'] as YamlMap;
      final input = (dispatch['inputs'] as YamlMap)['environment'] as YamlMap;

      // The workflow lists the flavors, the default one first.
      expect(
        input['options'],
        [for (final flavor in AppEntryRole.flavors) flavor.name],
      );
      expect(input['default'], AppEntryRole.defaultFlavor.name);
      for (final text in [_readmeSectionOf(result), agentNote]) {
        final part = _newFlavorPartOf(text);
        expect(part, contains('`${GithubActionsModule.workflowFile}`'));
        expect(part, contains('`options`'));
        expect(part, contains('`default`'));
      }
    });

    test(
        'tells in the README and in the note that a renamed prod changes in '
        'the workflow of the release too', () async {
      final result = await renderedApp(withoutEnv);
      final release = pipelineOf(result).release;
      final workflow = parsedWorkflow(releaseWorkflowTextOf(result));

      expect(release.environment, AppEntryRole.releaseFlavor.name);
      for (final job in (workflow['jobs'] as YamlMap).keys) {
        final environment = jobOf(workflow, '$job')['environment'] as YamlMap;
        expect(environment['name'], release.environment);
      }
      for (final text in [_readmeSectionOf(result), agentNote]) {
        final part = _newFlavorPartOf(text);
        expect(part, contains('renamed `${release.environment}`'));
        expect(
          part,
          contains('`${GithubActionsModule.releaseWorkflowFile}`'),
        );
      }
    });
  });

  group('the note of the module in the guide for coding agents', () {
    test('opens with the host', () {
      expect(agentNote, startsWith('With `GitHub Actions`:\n'));
    });

    test('names the jobs that the workflows have', () async {
      final result = await renderedApp(withoutEnv);

      for (final (file, text) in [
        (GithubActionsModule.workflowFile, workflowTextOf(result)),
        (
          GithubActionsModule.releaseWorkflowFile,
          releaseWorkflowTextOf(result),
        ),
      ]) {
        expect(agentNote, contains('`$file`'));
        for (final job in (parsedWorkflow(text)['jobs'] as YamlMap).keys) {
          expect(agentNote, contains('`$job`'));
        }
      }
    });

    test(
        'keeps an agent from a release, and the key of the account from the '
        'build', () async {
      final result = await renderedApp(withoutEnv);
      final secrets = [
        for (final store in pipelineOf(result).release.stores)
          for (final command in store.publish)
            for (final CiVariable(:name, :secret) in command.variables)
              if (secret) name,
      ];

      expect(agentNote, contains('never run it yourself'));
      expect(secrets, isNotEmpty);
      for (final secret in secrets) {
        expect(agentNote, contains('`$secret`'));
      }
    });

    test('tells of keys only in an app with the env role', () async {
      expect(_notesOf(await renderedApp(withoutEnv)), [AgentNote(agentNote)]);
      expect(
        _notesOf(await renderedApp(withEnv)),
        [AgentNote(agentNote), AgentNote(envAgentNote)],
      );
      expect(envAgentNote, contains('`${CiRole.writeEnvFile}`'));
      expect(envAgentNote, contains('`${GithubActionsModule.workflowFile}`'));
      expect(
        envAgentNote,
        contains('`${GithubActionsModule.releaseWorkflowFile}`'),
      );
      expect(envAgentNote, contains('`${EnvRole.dotEnvFile}`'));
    });
  });
}
