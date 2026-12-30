// Tests tools/ci_app_env.dart, which checks the secret CI_APP_ENV against the
// names in .github/ci_app_env_names, and the steps of the workflows that have
// the secret.
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'ci_app_env.dart';

/// A command in place of dart: it runs the tool for real, makes the app that
/// the matrix tool generates, and notes the values that this tool gets.
const _dart = r'''
#!/usr/bin/env bash
case "$*" in
  "tools/ci_app_env.dart "*) exec "$DART" "$@" ;;
  *" --create "*)
    while [ "$1" != --app ]; do shift; done
    mkdir -p "$3/$4"
    ;;
  *" --env-values "*)
    while [ "$1" != --env-values ]; do shift; done
    { echo "secret in the env: ${CI_APP_ENV:-none}"; ls -l "$2" | cut -c 1-10; cat "$2"; } > "$LOG"
    ;;
esac
''';

void main() {
  final root =
      '${Process.runSync('git', ['rev-parse', '--show-toplevel']).stdout}'
          .trim();

  group('valuesFor', () {
    test('takes a value in each form of .env', () {
      final result = valuesFor(
        ['PLAIN', 'SPACED', 'QUOTED'],
        '# FOR=the tests\nPLAIN=a#b\n\n  SPACED = c # why\nQUOTED="d e"\n',
      );
      expect(
        result.lines,
        ['PLAIN=a#b', 'SPACED = c # why', 'QUOTED="d e"'],
      );
      expect(result.missing, isEmpty);
      expect(result.other, isEmpty);
    });

    test('misses a name without a line, and one without a value', () {
      final result = valuesFor(
        ['ONE', 'EMPTY', 'QUOTES', 'COMMENT', 'NONE'],
        'ONE=1\nEMPTY=\nQUOTES=""\nCOMMENT= # later\n',
      );
      expect(result.lines, ['ONE=1']);
      expect(result.missing, ['EMPTY', 'QUOTES', 'COMMENT', 'NONE']);
    });

    test('leaves out a value that has no name', () {
      final result = valuesFor(['ONE'], 'ONE=1\nTWO=2\n');
      expect(result.lines, ['ONE=1']);
      expect(result.other, ['TWO']);
    });

    test('refuses a line that is no value, without showing it', () {
      expect(
        () => valuesFor(['ONE'], 'ONE=1\nthe-value\n'),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            allOf(startsWith('Line 2 of CI_APP_ENV'), isNot(contains('the-'))),
          ),
        ),
      );
    });
  });

  test('namesIn refuses a value in the file of the names, and does not show it',
      () {
    expect(namesIn('# names\n\nONE\n TWO \n'), ['ONE', 'TWO']);
    expect(
      () => namesIn('ONE\nTWO=the-value\n'),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          allOf(startsWith('Line 2 of '), isNot(contains('the-value'))),
        ),
      ),
    );
  });

  test('the repository names at least one value', () {
    final file = File('$root/.github/ci_app_env_names');
    expect(namesIn(file.readAsStringSync()), isNotEmpty);
  });

  group('in a checkout whose file names two values', () {
    late Directory temp;
    setUp(() {
      temp = Directory.systemTemp.createTempSync('ci_app_env_');
      File('${temp.path}/.github/ci_app_env_names')
        ..createSync(recursive: true)
        ..writeAsStringSync('ONE\nTWO\n');
      Directory('${temp.path}/tools').createSync();
      File('$root/tools/ci_app_env.dart')
          .copySync('${temp.path}/tools/ci_app_env.dart');
    });
    tearDown(() => temp.deleteSync(recursive: true));

    ({int exitCode, String output}) run(
      String? secret, [
      List<String> arguments = const [],
    ]) {
      final result = Process.runSync(
        Platform.resolvedExecutable,
        ['tools/ci_app_env.dart', ...arguments],
        workingDirectory: temp.path,
        environment: {'CI_APP_ENV': secret ?? ''},
      );
      return (
        exitCode: result.exitCode,
        output: '${result.stdout}${result.stderr}',
      );
    }

    test('the tool writes the named values, and prints none', () {
      final file = File('${temp.path}/values');
      final result = run('ONE=no-key-1\nMORE=no-key-3\nTWO="no key 2"\n', [
        file.path,
      ]);
      expect(result.exitCode, 0, reason: result.output);
      expect(file.readAsStringSync(), 'ONE=no-key-1\nTWO="no key 2"\n');
      expect(result.output, contains('::notice::The apps start without MORE'));
      expect(result.output, isNot(contains('no-key')));
      expect(result.output, isNot(contains('no key')));
    });

    test('the tool fails when the secret lacks a value', () {
      final file = File('${temp.path}/values');
      for (final secret in ['ONE=no-key-1', 'ONE=no-key-1\nTWO=', null]) {
        final result = run(secret, [file.path]);
        expect(result.exitCode, 1);
        expect(result.output, contains('::error::CI_APP_ENV has no value of '));
        expect(result.output, contains('TWO'));
        expect(result.output, isNot(contains('no-key')));
        expect(file.existsSync(), isFalse);
      }
    });

    test('the tool without a file only checks', () {
      expect(run('ONE=1\nTWO=2').exitCode, 0);
      expect(run('ONE=1').exitCode, 1);
    });

    // Each job that has the secret starts an app with its values, so each
    // step that has it checks them. A step may also ask only whether the
    // secret is there.
    group(
      'the step with the secret',
      () {
        final secret = RegExp(r"secrets\.CI_APP_ENV(?! != '')");
        final steps = {
          for (final file in Directory('$root/.github/workflows').listSync())
            if (file is File && file.path.endsWith('.yml'))
              for (final MapEntry(key: name, value: job)
                  in ((loadYaml(file.readAsStringSync()) as YamlMap)['jobs']
                          as YamlMap)
                      .entries)
                for (final step in (job as YamlMap)['steps'] as YamlList? ?? [])
                  if ('${(step as YamlMap)['env']}'.contains(secret))
                    '${file.uri.pathSegments.last}, job $name':
                        '${step['run']}',
        };

        ({int exitCode, String output, String? values}) runStep(
          String commands,
          String secret,
        ) {
          final dart = File('${temp.path}/bin/dart')
            ..createSync(recursive: true)
            ..writeAsStringSync(_dart.trimLeft());
          Process.runSync('chmod', ['+x', dart.path]);
          final log = File('${temp.path}/log');
          if (log.existsSync()) log.deleteSync();
          final result = Process.runSync(
            'bash',
            ['-e', '-c', commands],
            workingDirectory: temp.path,
            environment: {
              'PATH': '${temp.path}/bin:${Platform.environment['PATH']}',
              'DART': Platform.resolvedExecutable,
              'LOG': log.path,
              'RUNNER_TEMP': temp.path,
              'APP': 'every module (bloc)',
              'CI_APP_ENV': secret,
            },
          );
          return (
            exitCode: result.exitCode,
            output: '${result.stdout}${result.stderr}',
            values: log.existsSync() ? log.readAsStringSync() : null,
          );
        }

        test('is in the jobs that start an app without external services', () {
          expect(
            steps.keys,
            unorderedEquals([
              'apps.yml, job android-start',
              'mac.yml, job ios',
            ]),
          );
        });

        for (final MapEntry(key: where, value: commands) in steps.entries) {
          test('of $where gives the app the named values alone', () {
            final all = runStep(commands, 'ONE=1\nMORE=3\nTWO=2');
            expect(all.exitCode, 0, reason: all.output);
            expect(
              all.values,
              'secret in the env: none\n-rw-------\nONE=1\nTWO=2\n',
            );
            expect(File('${temp.path}/ci_app_env').existsSync(), isFalse);
          });

          test('of $where generates no app without one of them', () {
            final less = runStep(commands, 'ONE=1');
            expect(less.exitCode, isNot(0));
            expect(less.values, isNull);
          });

          test('of $where goes on without the secret, as in a fork', () {
            final none = runStep(commands, '');
            expect(none.exitCode, 0, reason: none.output);
            expect(none.output, contains('::notice::CI_APP_ENV is not set'));
            expect(none.values, 'secret in the env: none\n-rw-------\n');
          });
        }
      },
      testOn: '!windows',
    );
  });
}
