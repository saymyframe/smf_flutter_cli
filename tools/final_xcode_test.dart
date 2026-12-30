// Runs the step of .github/workflows/apps.yml that checks the Xcode of a job
// on macOS, in a directory with the Xcodes and the links of an image of
// GitHub.
//
// GitHub removes a beta or a release candidate of Xcode from an image again,
// so a job names a final version in DEVELOPER_DIR. Its path does not tell
// one: the image xcode-27 had Xcode 27.3 as
// Xcode_27.3_Release_Candidate.app, and Xcode_27.3.app was a link to it. So
// only the runner can tell, and the step reads the name of the bundle that
// the path ends at.
@TestOn('!windows')
library;

import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// The name of the step.
const _step = 'Check that Xcode is a final version';

void main() {
  final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
  final apps = loadYaml(
    File('${'${top.stdout}'.trim()}/.github/workflows/apps.yml')
        .readAsStringSync(),
  ) as YamlMap;
  // The scripts of the step in each job that chooses its Xcode, by job. The
  // jobs take the step from one YAML anchor.
  final scripts = {
    for (final MapEntry(key: name, value: job)
        in (apps['jobs'] as YamlMap).entries)
      if (((job as YamlMap)['env'] as YamlMap?)?['DEVELOPER_DIR'] != null)
        '$name': [
          for (final step in job['steps'] as YamlList)
            if ((step as YamlMap)['name'] == _step) '${step['run']}',
        ],
  };

  late Directory temp;
  setUp(() {
    temp = Directory.systemTemp.createTempSync('final_xcode_');
    for (final bundle in [
      'Xcode_26.4.1',
      'Xcode_27.2',
      'Xcode_27.3_Release_Candidate',
      'Xcode_27.4_beta_2',
    ]) {
      Directory('${temp.path}/$bundle.app/Contents/Developer')
          .createSync(recursive: true);
    }
    for (final MapEntry(key: link, value: bundle) in {
      'Xcode_26.4': 'Xcode_26.4.1',
      'Xcode_27.3': 'Xcode_27.3_Release_Candidate',
      'Xcode_27.4': 'Xcode_27.4_beta_2',
    }.entries) {
      Link('${temp.path}/$link.app').createSync('${temp.path}/$bundle.app');
    }
  });
  tearDown(() => temp.deleteSync(recursive: true));

  /// The exit code of the step for the Xcode at [bundle], and what it
  /// printed.
  (int, String) check(String bundle) {
    final result = Process.runSync(
      'bash',
      ['-e', '-c', scripts.values.first.single],
      environment: {
        'DEVELOPER_DIR': '${temp.path}/$bundle.app/Contents/Developer',
      },
    );
    return (result.exitCode, '${result.stdout}${result.stderr}');
  }

  test('every job that chooses its Xcode checks it with one step', () {
    expect(scripts.keys, containsAll(['macos', 'ios', 'ios-firebase']));
    expect(scripts.values, everyElement(hasLength(1)));
    expect({for (final script in scripts.values) ...script}, hasLength(1));
  });

  test('takes a final version, also by a link to its patch', () {
    expect(check('Xcode_27.2'), (0, ''));
    expect(check('Xcode_26.4'), (0, ''));
  });

  for (final (path, bundle) in [
    ('Xcode_27.3', 'Xcode_27.3_Release_Candidate'),
    ('Xcode_27.3_Release_Candidate', 'Xcode_27.3_Release_Candidate'),
    ('Xcode_27.4', 'Xcode_27.4_beta_2'),
  ]) {
    test('fails for $path.app, which is $bundle.app', () {
      final (exitCode, output) = check(path);

      expect(exitCode, 1);
      expect(
        output,
        allOf(startsWith('::error::'), contains('/$bundle.app, ')),
      );
    });
  }

  test('fails for a version that the image does not have', () {
    final (exitCode, output) = check('Xcode_27.5');

    expect(exitCode, 1);
    expect(output, contains('Xcode_27.5.app'));
  });
}
