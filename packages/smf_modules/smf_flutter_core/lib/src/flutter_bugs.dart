import 'dart:convert';

import 'package:smf_contracts/smf_contracts.dart';

/// Warns of a Flutter 3.44 before 3.44.5, whose second release build for
/// Android ships the Dart code of the first.
///
/// Flutter 3.44.0 put `libapp.so`, the compiled Dart code of the app, into
/// a directory inside the output of another task of its Gradle plugin
/// (flutter/flutter#181275). In an app with flavors, as every app of SMF
/// is, Gradle then takes the tasks that merge and strip the native
/// libraries for up to date, so a second release build, such as `flutter
/// build apk --release`, packs the `libapp.so` of the first: the Dart code
/// and the values of `.env` that the first build compiled.
/// flutter/flutter#188119 fixed it for Flutter 3.47.0, and its cherry-pick
/// flutter/flutter#188516 for Flutter 3.44.5.
///
/// The check reads the version of the Flutter of the run, the `flutter`
/// that `smf create` uses, with `flutter --version --machine`, once in a
/// run. It counts a version by its three numbers, so a pre-release
/// of 3.44.3, such as a commit of the stable branch after 3.44.2, counts as
/// 3.44.3. Only 3.44.0 to 3.44.4 warn: the app needs Flutter 3.44 or later,
/// and the betas between 3.44 and 3.47 are long gone. A version that the
/// check cannot read passes.
///
/// What it finds is a warning, never an error, since `flutter clean` before
/// each release build works around the bug.
final class FlutterReleaseBuildCheck extends PreflightCheck {
  /// Creates the check.
  const FlutterReleaseBuildCheck();

  /// The first Flutter 3.44 with the fix.
  static const fixedIn = '3.44.$_releaseBuildFix';

  @override
  String get id => 'flutter_release_builds';

  @override
  String get description =>
      'For Android release builds, Flutter $fixedIn or later';

  @override
  Future<PreflightStatus> check(SmfEnvironment environment) async {
    final flutter = await _flutterOf(environment);
    if (flutter == null || !_is344Before(flutter, _releaseBuildFix)) {
      return const PreflightPassed();
    }
    return PreflightMissing(
      found: '${flutter.path} is Flutter ${flutter.version}, whose second '
          'release build ships the Dart code and the .env values of the '
          'first',
      instructions: 'Update Flutter to $fixedIn or later, or run "flutter '
          'clean" before each release build.',
    );
  }
}

/// Warns, on a Mac with Xcode 27 or later, of a Flutter 3.44 before 3.44.8,
/// whose builds for the iOS simulator fail.
///
/// Flutter 3.44 before 3.44.8 checks the frameworks that it builds for the
/// simulator with `lipo -verify_arch arm64 x86_64`, which Xcode 27 takes
/// only with one architecture, so `flutter build ios --simulator`, and a
/// debug build for the simulator such as `flutter run` on one, stop with
/// "requires exactly one input file". flutter/flutter#188625 fixed it for
/// Flutter 3.47.0, and its cherry-pick flutter/flutter#189792 for Flutter
/// 3.44.8.
///
/// The check reads the version of Flutter as [FlutterReleaseBuildCheck]
/// does, and only for a version with the bug the version of Xcode, with
/// `xcodebuild -version`. That is the Xcode that `xcode-select` or
/// `DEVELOPER_DIR` selects, which Flutter builds with. Off macOS it reads
/// nothing, and a version of Flutter or Xcode that it cannot read passes,
/// as does a Mac without Xcode.
final class FlutterXcodeCheck extends PreflightCheck {
  /// Creates the check.
  const FlutterXcodeCheck();

  /// The first Flutter 3.44 with the fix.
  static const fixedIn = '3.44.$_xcodeFix';

  /// The first version of Xcode that fails the builds of a Flutter 3.44
  /// before [fixedIn].
  static const xcode = 27;

  @override
  String get id => 'flutter_with_xcode_27';

  @override
  String get description =>
      'With Xcode $xcode or later, Flutter $fixedIn or later';

  @override
  Future<PreflightStatus> check(SmfEnvironment environment) async {
    if (environment.operatingSystem != HostOperatingSystem.macos) {
      return const PreflightPassed();
    }
    final flutter = await _flutterOf(environment);
    if (flutter == null || !_is344Before(flutter, _xcodeFix)) {
      return const PreflightPassed();
    }
    final xcode = await _xcodeOf(environment);
    if (xcode == null || xcode.major < FlutterXcodeCheck.xcode) {
      return const PreflightPassed();
    }
    return PreflightMissing(
      found: '${flutter.path} is Flutter ${flutter.version} and Xcode is '
          '${xcode.version}, with which builds for the iOS simulator fail at '
          '"lipo -verify_arch"',
      instructions: 'Update Flutter to $fixedIn or later.',
    );
  }
}

/// The patch of Flutter 3.44 that fixed the second release build.
const _releaseBuildFix = 5;

/// The patch of Flutter 3.44 that fixed the builds with Xcode 27.
const _xcodeFix = 8;

/// The Flutter of a run: the path of `flutter`, its version as Flutter
/// prints it, and the three numbers of the version.
typedef _Flutter = ({
  String path,
  String version,
  int major,
  int minor,
  int patch,
});

/// Whether [flutter] is a Flutter 3.44 whose patch comes before [patch].
bool _is344Before(_Flutter flutter, int patch) =>
    flutter.major == 3 && flutter.minor == 44 && flutter.patch < patch;

/// The Flutter of the run of [environment], or `null` when it cannot tell.
///
/// It runs `flutter --version --machine` once in a run, which only prints
/// the versions of the SDK, so both checks of the module ask Flutter once.
/// The `flutter` is the one of the SDK that the pipeline checked before,
/// which `smf create` uses. The pipeline reads the version from the files
/// of the SDK, but a check of a module has only the commands of the
/// machine.
///
/// It takes the `frameworkVersion` of the JSON that Flutter prints, which
/// may have more around it, such as the notice about analytics of the first
/// run. It tells nothing when there is no `flutter`, when the command fails
/// or cannot start, and when it prints no such version of three numbers.
Future<_Flutter?> _flutterOf(SmfEnvironment environment) =>
    _flutters[environment] ??= _askFlutter(environment);

/// The answers of [_askFlutter] by the environment of their run.
final _flutters = Expando<Future<_Flutter?>>('flutter --version --machine');

Future<_Flutter?> _askFlutter(SmfEnvironment environment) async {
  final flutter = await environment.findExecutable('flutter');
  if (flutter == null) return null;
  final output = await _outputOf(environment, flutter, const [
    '--version',
    '--machine',
  ]);
  if (output == null) return null;
  final start = output.indexOf('{');
  final end = output.lastIndexOf('}');
  if (start < 0 || end < start) return null;
  final Object? json;
  try {
    json = jsonDecode(output.substring(start, end + 1));
  } on FormatException {
    return null;
  }
  if (json case {'frameworkVersion': final String version}) {
    if (_threeNumbers.firstMatch(version) case final match?) {
      return (
        path: flutter,
        version: version,
        major: int.parse(match[1]!),
        minor: int.parse(match[2]!),
        patch: int.parse(match[3]!),
      );
    }
  }
  return null;
}

/// A version of three numbers, which may have a pre-release after `-` or a
/// build after `+`, such as `3.44.3-0.0.pre-12`. A number has at most nine
/// digits, so that it fits an `int`.
final _threeNumbers = RegExp(r'^(\d{1,9})\.(\d{1,9})\.(\d{1,9})([-+]\S*)?$');

/// The Xcode of the machine, as a line of `xcodebuild -version` tells it,
/// such as `Xcode 27.2`: its version and its first number; or `null` when
/// there is no `xcodebuild`, when the command fails, as it does on a Mac
/// with only the command line tools, and when it prints no such line.
Future<({String version, int major})?> _xcodeOf(
  SmfEnvironment environment,
) async {
  final xcodebuild = await environment.findExecutable('xcodebuild');
  if (xcodebuild == null) return null;
  final output = await _outputOf(environment, xcodebuild, const ['-version']);
  if (output == null) return null;
  for (final line in const LineSplitter().convert(output)) {
    if (_xcode.firstMatch(line.trim()) case final match?) {
      return (version: match[1]!, major: int.parse(match[2]!));
    }
  }
  return null;
}

/// The line of `xcodebuild -version` with the version of Xcode. Its first
/// number has at most nine digits, so that it fits an `int`.
final _xcode = RegExp(r'^Xcode ((\d{1,9})(\.\d+)*)$');

/// What [executable] with [arguments] printed, or `null` when it failed or
/// could not start.
///
/// The user may stop the run while it runs, which stops the run.
Future<String?> _outputOf(
  SmfEnvironment environment,
  String executable,
  List<String> arguments,
) async {
  try {
    final result = await environment.processRunner.run(executable, arguments);
    return result.succeeded ? result.stdout : null;
  } on SmfCancelledException {
    rethrow;
  } on Object {
    // A command that cannot start tells nothing, as one that fails.
    return null;
  }
}
