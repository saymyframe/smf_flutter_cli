// Prints a job of .github/workflows/mac.yml as one line of JSON:
//
//   dart tools/workflow_job.dart <job>
//
// .github/scripts/mac_task.sh does the work of a job on our own Mac, and
// takes the commands of its steps from here rather than a copy of them, so
// that a change of the job reaches both Macs. bash reads no YAML, and the
// steps that several jobs share are YAML anchors, which the JSON has in full.
// The expressions of GitHub Actions stay as they are: the script gives a step
// its env itself, as tools/mac_task_test.dart checks.
import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

/// The job [name] of [workflow], the text of a workflow of GitHub Actions,
/// with its anchors resolved, or `null` when the workflow has no such job.
Map<Object?, Object?>? workflowJobOf(String workflow, String name) =>
    ((loadYaml(workflow) as YamlMap)['jobs'] as YamlMap)[name] as YamlMap?;

void main(List<String> arguments) {
  final file = File.fromUri(
    Platform.script.resolve('../.github/workflows/mac.yml'),
  );
  final job = arguments.length == 1
      ? workflowJobOf(file.readAsStringSync(), arguments.single)
      : null;
  if (job == null) {
    stderr.writeln('Usage: dart tools/workflow_job.dart <job of mac.yml>');
    exitCode = 64;
    return;
  }
  // As UTF-8 on every system: the steps name directories with letters beyond
  // ASCII.
  stdout.add(utf8.encode('${jsonEncode(job)}\n'));
}
