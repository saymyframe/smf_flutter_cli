// The runners of GitHub that the jobs of the workflows ask for, as the tests
// of the workflows read them.
import 'package:yaml/yaml.dart';

/// The system of a runner of GitHub.
enum RunnerSystem {
  /// Ubuntu, whose jobs build for Android.
  linux,

  /// macOS, whose jobs build for iOS.
  macos,

  /// Windows.
  windows,
}

/// The first word of the labels of the images of GitHub, by the system of
/// the image. GitHub names an image of macOS after the system, such as
/// `macos-26`, and from Xcode 27 on after its one major version of Xcode,
/// such as `xcode-27`: there is no label `macos-27`.
const Map<String, RunnerSystem> _systems = {
  'ubuntu': RunnerSystem.linux,
  'macos': RunnerSystem.macos,
  'xcode': RunnerSystem.macos,
  'windows': RunnerSystem.windows,
};

/// The system of the runner that [job], a job of a workflow of GitHub
/// Actions, asks for with `runs-on`, or `null` for a job without a runner of
/// its own, which calls another workflow.
///
/// Throws a [FormatException] for a runner that is not a label of an image
/// of GitHub that it knows, such as a new label, an expression or a list.
/// So a check of the jobs of one system never passes over a job in silence
/// because GitHub named its image in another way.
RunnerSystem? runnerSystemOf(YamlMap job) {
  final runner = job['runs-on'];
  if (runner == null) return null;
  final system = _systems['$runner'.split('-').first];
  if (system == null) {
    throw FormatException(
      'A job runs on $runner, and the tests of the workflows do not know the '
      'system of this runner, so their checks would leave out the job. Add '
      'the label to runnerSystemOf in tools/workflow_runners.dart.',
    );
  }
  return system;
}
