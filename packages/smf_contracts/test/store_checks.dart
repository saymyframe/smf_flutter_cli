// The checks that stop a build of a generated app for Google Play, as the
// Gradle file of the app has them: those that the modules add
// (AppEntryRole.androidStoreChecks) and those of the app entry
// (AppEntryRole.uploadKeyFile). The tests that build such an app read them with
// it, and cut out the ones that they do not want.
import 'package:smf_contracts/smf_contracts.dart';

/// What stops a build in a check: a `throw GradleException` with a string
/// literal of Kotlin. Its first group has the text of the literal up to its
/// first template, such as `${it.message}`, which has no string of its own.
final _stop = RegExp(
  r'throw GradleException\("((?:[^"\\$]|\\.)*)(?:[^"\\]|\\.)*"\)',
);

/// A check of a build for Google Play: the `statement` of the Gradle file
/// that stops the build, and its `message`, unescaped, up to what only the
/// build knows of it.
typedef StoreCheck = ({String statement, String message});

/// The checks of a build for Google Play in [gradle], the text of the Gradle
/// file of an app, in their order: each [_stop] after the name of
/// [AppEntryRole.androidStoreBuildTask].
List<StoreCheck> checksOf(String gradle) {
  final at = gradle.indexOf('"${AppEntryRole.androidStoreBuildTask}"');
  if (at < 0) return const [];
  return [
    for (final stop in _stop.allMatches(gradle, at))
      (
        statement: stop[0]!,
        message: stop[1]!.replaceAllMapped(
          RegExp(r'\\(.)'),
          (escape) => escape[1]!,
        ),
      ),
  ];
}

/// [gradle], the text of the Gradle file of an app, whose [check] stops no
/// build: `Unit` is a statement of Kotlin that does nothing.
String without(StoreCheck check, String gradle) {
  final at = gradle.indexOf('"${AppEntryRole.androidStoreBuildTask}"');
  return gradle.replaceFirst(check.statement, 'Unit', at);
}
