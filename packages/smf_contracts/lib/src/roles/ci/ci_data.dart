part of '../ci.dart';

/// The form of the name of a package, as pub takes it.
final _packageName = RegExp(r'^[a-z_][a-z0-9_]*$');

/// The form of one version of a package, such as `1.5.0` or `2.0.0-dev.1`. A
/// range is none.
final _exactVersion = RegExp(
  r'^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?$',
);

/// What the [CiRole] takes from the app: a [CiDartTool] from the owner of what
/// runs the tool.
@immutable
sealed class CiData {
  const CiData();
}

/// A Dart tool that the build of the iOS app runs and that is neither in git
/// nor in what `flutter pub get` brings, such as the tool that a build phase of
/// the Xcode project calls:
///
/// ```dart
/// ciRole.data(const CiDartTool('my_service_cli', '2.1.0'))
/// ```
///
/// A Mac of a developer has the tool, since the setup of the app needed it, and
/// the machine of a host does not. So the build of each store with
/// [CiStoreRelease.needsXcode] installs it with `dart pub global activate`
/// before it builds the app, and nothing else that CI runs does. The tool is
/// then in the directory `bin` of the pub cache, where the code that runs it
/// looks for it.
///
/// The role writes the command itself, and the rule `ci.dart_tools` checks both
/// values, so no other text of a module gets into the file of a host. A module
/// that has nothing else to do with the role feeds it, see
/// [ModuleDescriptor.feeds].
@immutable
final class CiDartTool extends CiData {
  /// Creates the tool of [package] in [version].
  const CiDartTool(this.package, this.version);

  /// The name of the package of the tool on pub.dev.
  final String package;

  /// The one version of [package] that CI installs, such as `2.1.0`. It is no
  /// range, so that CI never takes another version of the tool on its own.
  ///
  /// The version fixes the tool alone. Nothing locks the packages that the tool
  /// depends on, so each build takes the newest of them that the tool allows,
  /// and their code runs in the build, as that of the packages of the app does.
  final String version;

  /// Describes what is wrong with the tool on its own, or returns an empty
  /// list. Whether the app has another version of it is for the role to tell.
  List<String> problems() {
    final what = 'The Dart tool "$package"';
    final problems = <String>[];
    if (!_packageName.hasMatch(package)) {
      problems.add(
        '$what needs the name of a package: lowercase letters, digits and '
        'underscores, with no digit at the start.',
      );
    }
    if (!_exactVersion.hasMatch(version)) {
      problems.add(
        '$what needs one version, such as 2.1.0, and has "$version".',
      );
    }
    return problems;
  }
}
