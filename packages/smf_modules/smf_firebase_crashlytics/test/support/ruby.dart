/// The Ruby of the machine and its gem xcodeproj, with which
/// `flutterfire configure` adds the build phase for Crashlytics to the Xcode
/// project of the app on macOS, for the tests that run them.
library;

import 'dart:convert';
import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';

import 'crashlytics_phases.dart';

/// The Ruby on the `PATH`, or `null` without one, or without `which` to find
/// it.
String? rubyOnPath() {
  final ProcessResult result;
  try {
    result = Process.runSync('which', ['ruby']);
  } on ProcessException {
    return null;
  }
  final path = result.stdout.toString().trim();
  return result.exitCode == 0 && path.isNotEmpty ? path : null;
}

/// The version of the gem xcodeproj that [ruby] loads, or `null` if it
/// loads none.
String? xcodeprojVersion(String ruby) {
  final result = Process.runSync(
    ruby,
    ['-e', "require 'xcodeproj'; print Xcodeproj::VERSION"],
  );
  final version = '${result.stdout}'.trim();
  return result.exitCode == 0 && version.isNotEmpty ? version : null;
}

/// The Xcode project of the app, relative to the app.
final String _xcodeProject = File(AppEntryRole.xcodeProjectFile).parent.path;

/// Runs [program] with [ruby] in [app], with [arguments] and the variables
/// of [environment]; returns what it prints, or throws a [StateError] with
/// its errors if it fails.
String _runRuby(
  String ruby,
  String app,
  String program,
  List<String> arguments, {
  Map<String, String> environment = const {},
}) {
  final result = Process.runSync(
    ruby,
    ['-e', program, ...arguments],
    workingDirectory: app,
    environment: environment,
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  if (result.exitCode != 0) {
    throw StateError('Ruby exited with ${result.exitCode}: ${result.stderr}');
  }
  return '${result.stdout}';
}

/// Adds the build phase for Crashlytics of flutterfire_cli [version] to the
/// target Runner of the Xcode project in [app], with the gem xcodeproj of
/// [ruby], as the program of `addFlutterFireDebugSymbolsScript` in
/// `lib/src/firebase/firebase_apple_writes.dart` of flutterfire_cli does: it
/// takes the phase of shell scripts with the name of the phase, which an
/// earlier run added, or creates one, gives it its script and its inputs, and
/// saves the project. The phase of a version with inputs then comes last in
/// the target, wherever it was, and a new one of any version does too.
void addCrashlyticsPhase(String ruby, String app, String version) => _runRuby(
      ruby,
      app,
      '''
require 'xcodeproj'
project = Xcodeproj::Project.open(ARGV[0])
target = project.targets.find { |target| target.name == 'Runner' }
phase = target.shell_script_build_phases.find { |phase| phase.name == ARGV[1] }
phase ||= target.new_shell_script_build_phase(ARGV[1])
phase.shell_script = ENV.fetch('SMF_TEST_SCRIPT')
inputs = ARGV.drop(2)
unless inputs.empty?
  phase.input_paths = inputs
  target.build_phases.move(phase, target.build_phases.count - 1)
end
project.save
''',
      [
        _xcodeProject,
        crashlyticsPhaseName,
        ...crashlyticsPhaseInputs(version),
      ],
      environment: {'SMF_TEST_SCRIPT': crashlyticsPhaseScript(version)},
    );

/// Adds the phase with which flutterfire_cli 1.4.1 and 1.5.0 add the
/// `GoogleService-Info.plist` of the build configuration to the app, to the
/// target Runner of the Xcode project in [app], with the gem xcodeproj of
/// [ruby], as the last phase of the target. flutterfire adds it before it adds
/// or updates its phase for Crashlytics.
void addBundleServiceFilePhase(String ruby, String app) {
  _runRuby(
    ruby,
    app,
    '''
require 'xcodeproj'
project = Xcodeproj::Project.open(ARGV[0])
target = project.targets.find { |target| target.name == 'Runner' }
phase = target.new_shell_script_build_phase(ARGV[1])
phase.shell_script = ENV.fetch('SMF_TEST_SCRIPT')
project.save
''',
    [_xcodeProject, bundleServiceFilePhaseName],
    environment: const {'SMF_TEST_SCRIPT': bundleServiceFilePhaseScript},
  );
}

/// The build phase for Crashlytics in the target Runner of the Xcode project
/// of [app], as the gem xcodeproj of [ruby] reads it: its script, its input
/// files, and the names of the phases that come after it.
({String script, List<String> inputs, List<String> after}) crashlyticsPhaseIn(
  String ruby,
  String app,
) {
  final phase = jsonDecode(
    _runRuby(
      ruby,
      app,
      '''
require 'json'
require 'xcodeproj'
project = Xcodeproj::Project.open(ARGV[0])
target = project.targets.find { |target| target.name == 'Runner' }
phases = target.build_phases.to_a
index = phases.index { |phase| phase.display_name == ARGV[1] }
print JSON.generate({
  script: phases[index].shell_script,
  inputs: phases[index].input_paths,
  after: phases.drop(index + 1).map(&:display_name),
})
''',
      [_xcodeProject, crashlyticsPhaseName],
    ),
  ) as Map<String, Object?>;
  List<String> strings(String key) => (phase[key]! as List<Object?>).cast();
  return (
    script: phase['script']! as String,
    inputs: strings('inputs'),
    after: strings('after'),
  );
}
