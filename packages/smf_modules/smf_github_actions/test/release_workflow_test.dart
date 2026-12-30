// The workflow of the release, as YAML reads it: for what the rule
// `ci.pipeline_rendered` of the role cannot see, such as which job gets the key
// of a store account.
@TestOn('vm')
library;

import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_github_actions/src/release_workflow.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'support/apps.dart';
import 'support/workflows.dart';

/// What stands in front of each command of a release: the file of the summary
/// of its step, and `exec`, with which it takes the place of the shell.
const _summary = r'RELEASE_SUMMARY="$GITHUB_STEP_SUMMARY" exec ';

/// [commands] of a release, each as its name and the command as its step runs
/// it.
List<(String, String)> _commandsOf(List<CiCommand> commands) => [
      for (final command in commands)
        (command.name, '$_summary${command.command}'),
    ];

/// The names of the secrets that a command of [commands] reads.
Set<String> _secretsOf(List<CiCommand> commands) => {
      for (final command in commands)
        for (final CiVariable(:name, :secret) in command.variables)
          if (secret) name,
    };

/// The ids of the three jobs of [store], in their order.
List<String> _jobsOf(CiStoreRelease store) {
  final (:check, :build, :publish) = releaseJobsOf(store);
  return [check, build, publish];
}

/// The names of the secrets of GitHub that [node], a part of a workflow, reads
/// anywhere.
Set<String> _secretsIn(YamlMap node) => {
      for (final match in RegExp(r'secrets\s*\.\s*(\w+)').allMatches('$node'))
        match[1]!,
    };

void main() {
  final apps = {
    'without the env role': withoutEnv,
    'with the env role and no keys': withEnv,
    'with the env role, keys and a Dart tool': withKeys,
  };

  for (final MapEntry(key: name, value: modules) in apps.entries) {
    group('the workflow of the release of an app $name', () {
      late String text;
      late YamlMap workflow;
      late CiRelease release;

      setUpAll(() async {
        final result = await renderedApp(modules);
        text = releaseWorkflowTextOf(result);
        workflow = parsedWorkflow(text);
        release = pipelineOf(result).release;
      });

      test(
          'starts only when a developer runs it, and asks for the store, with '
          'both as the default', () {
        expect(workflow['name'], 'Release');
        final on = workflow['on'] as YamlMap;
        expect(on.keys, ['workflow_dispatch']);
        final dispatch = on['workflow_dispatch'] as YamlMap;
        final inputs = dispatch['inputs'] as YamlMap;
        expect(inputs.keys, ['store']);
        final store = inputs['store'] as YamlMap;
        expect(store['type'], 'choice');
        expect(store['required'], isTrue);
        expect(store['default'], 'both');
        expect(store['options'], ['both', 'Google Play', 'TestFlight']);
        // The word for all of them is right for two.
        expect(release.stores, hasLength(2));
      });

      test('runs the jobs of the store that the developer picks', () {
        expect(
          jobsThatRun(workflow, store: 'both'),
          [for (final store in release.stores) ..._jobsOf(store)],
        );
        for (final store in release.stores) {
          expect(
            jobsThatRun(workflow, store: store.title),
            _jobsOf(store),
            reason: store.title,
          );
        }
      });

      test(
          'goes on with one store when a job of the other fails, and runs '
          'nothing of a store after a job of it that failed', () {
        for (final store in release.stores) {
          for (final (index, job) in _jobsOf(store).indexed) {
            expect(
              jobsThatRun(workflow, store: 'both', failing: {job}),
              [
                for (final other in release.stores)
                  if (other == store)
                    ..._jobsOf(store).take(index + 1)
                  else
                    ..._jobsOf(other),
              ],
              reason: 'After $job failed',
            );
          }
        }
      });

      test(
          'has a check, a build and an upload for each store, each after the '
          'one before it passed', () {
        expect((workflow['jobs'] as YamlMap).keys, [
          for (final store in release.stores)
            for (final job in ['check', 'build', 'publish']) '${store.id}_$job',
        ]);
        for (final store in release.stores) {
          final jobs = releaseJobsOf(store);
          expect(jobOf(workflow, jobs.check).containsKey('needs'), isFalse);
          expect(jobOf(workflow, jobs.build)['needs'], jobs.check);
          expect(jobOf(workflow, jobs.publish)['needs'], jobs.build);
        }
      });

      test('stops at the first command that fails', () {
        for (final id in (workflow['jobs'] as YamlMap).keys) {
          final steps = stepsOf(workflow, '$id');
          for (final step in steps) {
            expect(step.containsKey('if'), isFalse, reason: '$id: $step');
          }
          for (final part in [jobOf(workflow, '$id'), ...steps]) {
            expect(
              part.containsKey('continue-on-error'),
              isFalse,
              reason: '$id: $part',
            );
          }
        }
      });

      test(
          'runs the commands of the role in their order, each with the file '
          'of the summary of its step', () {
        for (final store in release.stores) {
          final jobs = releaseJobsOf(store);
          expect(
            runsOf(stepsOf(workflow, jobs.check)),
            _commandsOf([store.check]),
          );
          expect(
            runsOf(stepsOf(workflow, jobs.build)),
            _commandsOf(store.build),
          );
          expect(
            runsOf(stepsOf(workflow, jobs.publish)),
            _commandsOf(store.publish),
          );
        }
      });

      test(
          'gives the step of each command exactly the values that it reads, '
          'a secret from the secrets of GitHub and any other from the '
          'variables, and no job any but the place of Xcode', () {
        for (final store in release.stores) {
          final jobs = releaseJobsOf(store);
          expect(
            envsOf(stepsOf(workflow, jobs.check)),
            envsFor([store.check]),
          );
          expect(envsOf(stepsOf(workflow, jobs.build)), envsFor(store.build));
          expect(
            envsOf(stepsOf(workflow, jobs.publish)),
            envsFor(store.publish),
          );
        }
        expect(workflow.containsKey('env'), isFalse);
        for (final store in release.stores) {
          final (:check, :build, :publish) = releaseJobsOf(store);
          expect(jobOf(workflow, check).containsKey('env'), isFalse);
          for (final job in [build, publish]) {
            final env = jobOf(workflow, job)['env'] as YamlMap?;
            expect(
              env?.keys,
              store.needsXcode ? ['DEVELOPER_DIR'] : isNull,
              reason: job,
            );
          }
        }
      });

      // GitHub hands a job the secrets that the text of the job names, so a
      // name anywhere in the job of the build would be enough.
      test('names no secret of a store account in a job that builds', () {
        final ofAccounts = {
          for (final store in release.stores) ..._secretsOf(store.publish),
        };
        for (final store in release.stores) {
          final jobs = releaseJobsOf(store);
          final ofAccount = _secretsOf(store.publish);

          expect(ofAccount, isNotEmpty);
          expect(
            _secretsIn(jobOf(workflow, jobs.check)),
            _secretsOf([store.check]),
          );
          expect(_secretsIn(jobOf(workflow, jobs.publish)), ofAccount);
          final build = jobOf(workflow, jobs.build);
          expect(_secretsIn(build), _secretsOf(store.build));
          // Of the other store neither.
          for (final secret in ofAccounts) {
            expect('$build', isNot(contains(secret)));
          }
          // Not all at once either, as with `toJSON(secrets)` or
          // `secrets: inherit`.
          expect(
            RegExp(r'\bsecrets\b(?!\s*\.\s*\w)').hasMatch('$build'),
            isFalse,
          );
        }
      });

      test('has no expression and no name of a secret in a command', () {
        for (final store in release.stores) {
          final secrets = _secretsOf([
            store.check,
            ...store.build,
            ...store.publish,
          ]);
          final jobs = releaseJobsOf(store);
          for (final job in [jobs.check, jobs.build, jobs.publish]) {
            for (final (name, command) in runsOf(stepsOf(workflow, job))) {
              expect(command, isNot(contains(r'${{')), reason: name);
              for (final secret in secrets) {
                expect(command, isNot(contains(secret)), reason: name);
              }
            }
          }
        }
      });

      test(
          'uses only actions of GitHub and of the Dart team in a job with the '
          'key of a store account, and no Flutter and no packages there', () {
        for (final store in release.stores) {
          final jobs = releaseJobsOf(store);
          final check = stepsOf(workflow, jobs.check);
          final publish = stepsOf(workflow, jobs.publish);

          expect(actionsOf(check), [
            'actions/checkout',
            'dart-lang/setup-dart',
          ]);
          expect(actionsOf(publish), [
            'actions/checkout',
            'dart-lang/setup-dart',
            'actions/download-artifact',
          ]);
          for (final (name, command) in runsOf([...check, ...publish])) {
            expect(command, isNot(contains('flutter')), reason: name);
            expect(command, isNot(contains('pub ')), reason: name);
          }
        }
      });

      test('pins each action to a full commit, with its tag in a comment', () {
        final lines = usesLinesOf(text);

        expect(lines, hasLength(17));
        for (final line in lines) {
          expect(line, matches(pinnedAction));
        }
      });

      test(
          'uses no cache in any job, since a build could leave a Dart of its '
          'own there for the job that has the key of the store', () {
        for (final id in (workflow['jobs'] as YamlMap).keys) {
          for (final step in stepsOf(workflow, '$id')) {
            final uses = '${step['uses']}';
            final options = step['with'] as YamlMap? ?? YamlMap();
            expect(uses, isNot(startsWith('actions/cache')));
            if (uses.startsWith('dart-lang/setup-dart@') ||
                uses.startsWith('subosito/flutter-action@')) {
              // Written out: `setup-dart` caches unless it is told not to.
              expect(options['cache'], isFalse, reason: '$id: $uses');
            } else {
              expect(
                options.keys.where((key) => '$key'.contains('cache')),
                isEmpty,
                reason: '$id: $uses',
              );
            }
          }
        }
      });

      test('sets up the stable Dart for the scripts of a release', () {
        for (final store in release.stores) {
          final jobs = releaseJobsOf(store);
          for (final job in [jobs.check, jobs.publish]) {
            final steps = stepsOf(workflow, job);
            // An older Dart may not parse the scripts.
            expect(stepOfAction(steps, 'dart-lang/setup-dart')['with'], {
              'sdk': 'stable',
              'cache': false,
            });
          }
        }
      });

      test(
          'sets up Flutter for a build as the other builds do, and the JDK '
          'only for Android', () {
        for (final store in release.stores) {
          final steps = stepsOf(workflow, releaseJobsOf(store).build);
          final setup = [
            'actions/checkout',
            if (!store.needsXcode) 'actions/setup-java',
            'subosito/flutter-action',
          ];

          expect(actionsOf(steps), [...setup, 'actions/upload-artifact']);
          expect(
            steps.indexWhere((step) => step.containsKey('run')),
            setup.length,
          );
          if (!store.needsXcode) {
            expect(stepOfAction(steps, 'actions/setup-java')['with'], {
              'distribution': 'temurin',
              'java-version': '17',
            });
          }
          expect(stepOfAction(steps, 'subosito/flutter-action')['with'], {
            'channel': 'stable',
            'cache': false,
          });
        }
      });

      test(
          'checks out the repository first in each job, and leaves no token '
          'of the run in it', () {
        for (final id in (workflow['jobs'] as YamlMap).keys) {
          final steps = stepsOf(workflow, '$id');
          final checkout = stepOfAction(steps, 'actions/checkout');

          expect(steps.first, checkout);
          expect(checkout['with'], {'persist-credentials': false});
        }
      });

      test(
          'keeps the file of the build for the days of a repeated upload, and '
          'fails when there is none', () {
        for (final store in release.stores) {
          final steps = stepsOf(workflow, releaseJobsOf(store).build);
          final upload = stepOfAction(steps, 'actions/upload-artifact');

          expect(steps.last, upload);
          expect(upload['with'], {
            // No number of the attempt, which would hide the file of the first
            // attempt from an upload that runs again.
            'name': store.id,
            'path': store.artifact,
            'if-no-files-found': 'error',
            'retention-days': releaseFileDays,
          });
        }
      });

      test(
          'puts that file at the path of the role in the fresh copy of the '
          'upload, after the checkout and out of reach of the scripts', () {
        for (final store in release.stores) {
          final jobs = releaseJobsOf(store);
          final steps = stepsOf(workflow, jobs.publish);
          final download = stepOfAction(steps, 'actions/download-artifact');
          final options = download['with'] as YamlMap;
          final upload = stepOfAction(
            stepsOf(workflow, jobs.build),
            'actions/upload-artifact',
          );

          // The checkout deletes what is there before it.
          expect(
            steps.indexOf(download),
            greaterThan(steps.indexOf(stepOfAction(steps, 'actions/checkout'))),
          );
          expect(
            steps.indexOf(download),
            lessThan(steps.indexWhere((step) => step.containsKey('run'))),
          );
          expect(options.keys, ['name', 'path']);
          expect(options['name'], (upload['with'] as YamlMap)['name']);
          // An artifact of one file has it without its directory.
          expect(
            '${options['path']}/${store.artifact.split('/').last}',
            store.artifact,
          );
          expect(options['path'], startsWith('build/'));
        }
      });

      test('can do nothing but read the repository', () {
        expect(workflow['permissions'], {'contents': 'read'});
        for (final job in (workflow['jobs'] as YamlMap).values) {
          expect((job as YamlMap).containsKey('permissions'), isFalse);
        }
      });

      test(
          'takes its values from the environment of the release, and calls '
          'only the upload a deployment', () {
        for (final store in release.stores) {
          final jobs = releaseJobsOf(store);
          for (final job in [jobs.check, jobs.build]) {
            expect(jobOf(workflow, job)['environment'], {
              'name': release.environment,
              'deployment': false,
            });
          }
          expect(
            jobOf(workflow, jobs.publish)['environment'],
            {'name': release.environment},
          );
        }
      });

      test(
          'runs one release at a time, for all stores, and cancels none that '
          'runs', () {
        // One fixed group for the workflow: with an expression in it, or on a
        // job, two releases could run at once.
        expect(workflow['concurrency'], {'group': 'release'});
        for (final job in (workflow['jobs'] as YamlMap).values) {
          expect((job as YamlMap).containsKey('concurrency'), isFalse);
        }
      });

      test('ends a job that hangs', () {
        for (final store in release.stores) {
          expect(
            [
              for (final job in _jobsOf(store))
                jobOf(workflow, job)['timeout-minutes'],
            ],
            [10, 45, 45],
          );
        }
      });

      test(
          'checks every setup on Linux, and takes a Mac only for the build and '
          'the upload that need Xcode', () {
        final machines = {
          for (final MapEntry(:key, :value)
              in (workflow['jobs'] as YamlMap).entries)
            key: (value as YamlMap)['runs-on'],
        };

        expect(machines, {
          'google_play_check': 'ubuntu-latest',
          'google_play_build': 'ubuntu-latest',
          'google_play_publish': 'ubuntu-latest',
          'testflight_check': 'ubuntu-latest',
          'testflight_build': 'xcode-27',
          'testflight_publish': 'xcode-27',
        });
        for (final store in release.stores) {
          final jobs = releaseJobsOf(store);
          for (final job in [jobs.build, jobs.publish]) {
            expect(
              machines[job],
              store.needsXcode ? startsWith('xcode-') : 'ubuntu-latest',
            );
          }
        }
      });

      test(
          'builds and uploads with one final version of the Xcode of the '
          'machine', () {
        for (final store in release.stores.where((store) => store.needsXcode)) {
          final jobs = releaseJobsOf(store);
          final versions = {
            for (final job in [jobs.build, jobs.publish])
              (jobOf(workflow, job)['env'] as YamlMap)['DEVELOPER_DIR'],
          };

          expect(versions, hasLength(1));
          // The path of a beta or of a release candidate has more after the
          // number.
          final version = RegExp(
            r'^/Applications/Xcode_(\d+)\.\d+\.app/Contents/Developer$',
          ).firstMatch('${versions.single}');
          expect(version, isNotNull, reason: '$versions');
          expect(
            jobOf(workflow, jobs.build)['runs-on'],
            'xcode-${version![1]}',
          );
        }
      });
    });
  }

  test(
      'gives the build the keys of the modules and the upload key, and the '
      'upload the key of the account', () async {
    final result = await renderedApp(withKeys);
    final workflow = parsedWorkflow(releaseWorkflowTextOf(result));

    expect(envsOf(stepsOf(workflow, 'google_play_build')), {
      'Write .env from the variables of the environment': {
        'SHOP_APPLE_KEY': r'${{ vars.SHOP_APPLE_KEY }}',
        'SHOP_TERMS_URL': r'${{ vars.SHOP_TERMS_URL }}',
      },
      'Write the upload key': {
        'ANDROID_UPLOAD_KEYSTORE': r'${{ secrets.ANDROID_UPLOAD_KEYSTORE }}',
        'ANDROID_UPLOAD_KEYSTORE_PASSWORD':
            r'${{ secrets.ANDROID_UPLOAD_KEYSTORE_PASSWORD }}',
      },
    });
    expect(envsOf(stepsOf(workflow, 'google_play_publish')), {
      'Send the app bundle to Google Play': {
        'GOOGLE_PLAY_SERVICE_ACCOUNT':
            r'${{ secrets.GOOGLE_PLAY_SERVICE_ACCOUNT }}',
      },
    });
    // Nothing signs the app there, so the build has no secret at all.
    expect(envsOf(stepsOf(workflow, 'testflight_build')), {
      'Write .env from the variables of the environment': {
        'SHOP_APPLE_KEY': r'${{ vars.SHOP_APPLE_KEY }}',
        'SHOP_TERMS_URL': r'${{ vars.SHOP_TERMS_URL }}',
      },
    });
    expect(envsOf(stepsOf(workflow, 'testflight_publish')), {
      'Sign the app and send it to TestFlight': {
        'APPLE_API_KEY': r'${{ secrets.APPLE_API_KEY }}',
        'APPLE_API_KEY_ID': r'${{ vars.APPLE_API_KEY_ID }}',
        'APPLE_API_ISSUER_ID': r'${{ vars.APPLE_API_ISSUER_ID }}',
        'APPLE_TEAM_ID': r'${{ vars.APPLE_TEAM_ID }}',
      },
    });
  });

  test(
      'installs the Dart tool of a module right before the iOS build, and in '
      'no other job', () async {
    final result = await renderedApp(withKeys);
    final release = parsedWorkflow(releaseWorkflowTextOf(result));
    final checksAndBuild = parsedWorkflow(workflowTextOf(result));

    expect(
      [
        for (final (name, _) in runsOf(stepsOf(release, 'testflight_build')))
          name,
      ],
      [
        'Write .env from the variables of the environment',
        'Get the packages',
        'Install shop_phases',
        'Archive the iOS app',
        'Pack the archive into one file',
      ],
    );
    final jobs = [
      for (final workflow in [checksAndBuild, release])
        for (final id in (workflow['jobs'] as YamlMap).keys)
          for (final (_, command) in runsOf(stepsOf(workflow, '$id')))
            if (command.contains('pub global activate')) (id, command),
    ];
    expect(jobs, [
      (
        'testflight_build',
        '${_summary}dart pub global activate shop_phases 1.2.0',
      ),
    ]);
  });

  for (final (what, arguments) in const [
    ('a word with a colon and a space', ['--note=a: b']),
    ('a word with a space and a hash', ['--note=a #b']),
    ('two words and a quote', ['--dart-define-from-file', ".env's"]),
  ]) {
    test('runs a build with $what among the tool arguments as it is', () {
      final release = pipelineWith(arguments).release;
      final workflow = parsedWorkflow(releaseWorkflowOf(release));

      for (final store in release.stores) {
        expect(
          runsOf(stepsOf(workflow, releaseJobsOf(store).build)),
          _commandsOf(store.build),
        );
      }
    });
  }

  test(
      'has only commands that the shell can run in its own place, since '
      'nothing after such a command would run', () async {
    final release = pipelineOf(await renderedApp(withKeys)).release;

    for (final store in release.stores) {
      for (final CiCommand(:command) in [
        store.check,
        ...store.build,
        ...store.publish,
      ]) {
        expect(command, matches(r'^[a-z]+ [^;&|<>]*$'));
      }
    }
  });

  test(
    'gives each command the summary of its own step, and the signal with which '
    'GitHub stops a run, in the shell that GitHub runs it with',
    skip: Platform.isWindows ? 'Needs bash, as the runner of the file.' : null,
    () async {
      final directory = await Directory.systemTemp.createTemp('smf_release');
      addTearDown(() => directory.delete(recursive: true));
      // Stand-ins for the tools, which tell the process, the variable and the
      // arguments. GitHub sends a signal to the process of the shell alone.
      for (final tool in ['dart', 'flutter', 'tar']) {
        final file = File('${directory.path}/$tool');
        await file.writeAsString(
          '#!/bin/sh\necho "\$\$ \$RELEASE_SUMMARY|$tool \$*"\n',
        );
        await Process.run('chmod', ['+x', file.path]);
      }
      final release = pipelineOf(await renderedApp(withKeys)).release;
      final workflow = parsedWorkflow(releaseWorkflowOf(release));

      final told = <String>[];
      for (final id in (workflow['jobs'] as YamlMap).keys) {
        for (final (index, (_, command))
            in runsOf(stepsOf(workflow, '$id')).indexed) {
          final script = File('${directory.path}/step.sh');
          await script.writeAsString(command);
          final shell = await Process.start(
            'bash',
            ['-e', script.path],
            environment: {
              'PATH': '${directory.path}:${Platform.environment['PATH']}',
              'GITHUB_STEP_SUMMARY': '/a path/$id $index',
            },
          );
          final [output, errors] = await Future.wait([
            for (final stream in [shell.stdout, shell.stderr])
              stream.transform(systemEncoding.decoder).join(),
          ]);
          expect(await shell.exitCode, 0, reason: errors);
          expect(output, startsWith('${shell.pid} '), reason: command);
          told.add(output.trim().split(' ').skip(1).join(' '));
        }
      }

      expect(told, [
        '/a path/google_play_check 0|dart tool/release/check.dart google_play',
        '/a path/google_play_build 0|dart tool/write_env.dart',
        '/a path/google_play_build 1|flutter pub get',
        '/a path/google_play_build 2|dart tool/release/write_upload_key.dart',
        matches(
          r'^/a path/google_play_build 3\|flutter build appbundle --release '
          r'--flavor prod --build-number \d{9} '
          r'--dart-define-from-file=\.env$',
        ),
        startsWith('/a path/google_play_publish 0|dart tool/release/upload_'),
        '/a path/testflight_check 0|dart tool/release/check.dart testflight',
        '/a path/testflight_build 0|dart tool/write_env.dart',
        '/a path/testflight_build 1|flutter pub get',
        '/a path/testflight_build 2|dart pub global activate shop_phases 1.2.0',
        matches(
          r'^/a path/testflight_build 3\|flutter build ipa --release '
          r'--no-codesign --flavor prod --build-number \d{9} '
          r'--dart-define-from-file=\.env$',
        ),
        startsWith('/a path/testflight_build 4|tar '),
        startsWith('/a path/testflight_publish 0|dart tool/release/upload_'),
      ]);
    },
  );
}
