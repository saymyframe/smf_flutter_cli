// Checks the secret CI_APP_ENV, the lines KEY=value that CI gives the apps
// that it starts for their .env, against the names in
// .github/ci_app_env_names, and writes the lines of those names into a file:
//
//   dart tools/ci_app_env.dart [<file>]
//
// It takes the secret from the environment, and without a file only checks
// it. The repository has the secret for the Macs of GitHub, and
// saymyframe/mac-ci a copy of it for our own Mac. When the copy lacks a value,
// the app starts there without it, and a check that needs it passes with a
// notice. So the tool fails when a name has no value. And it leaves out, with
// a notice, a value whose name the file lacks, so that no Mac tests an app
// with a value that the other one may not have. A new value in the secret then
// changes nothing until the commit that names it.
//
// It prints names, and never a line or a value of the secret. Whether a value
// has the form that .env takes is up to the matrix tool, which reads the file
// next (--env-values of packages/smf_flutter_cli/tool/matrix.dart).
import 'dart:io';

/// A name of a value, as the matrix tool takes the key of a line.
final _name = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');

/// A line KEY=value without the white space around it.
final _line = RegExp(r'^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$');

/// What stands for no value after the `=` of a line: nothing or an empty text
/// in quotes, with a comment after it or none.
final _noValue = RegExp(r'^(?:"")?\s*(?:#.*)?$');

/// The names in [text], the text of .github/ci_app_env_names, without its
/// comments.
///
/// Throws a [FormatException] for a line that is no name, and does not repeat
/// it, since it may have a value.
List<String> namesIn(String text) => [
      for (final (index, line) in text.split('\n').indexed)
        if (line.trim() case final name
            when name.isNotEmpty && !name.startsWith('#'))
          _name.hasMatch(name)
              ? name
              : throw FormatException(
                  'Line ${index + 1} of .github/ci_app_env_names is no name of '
                  'a value. The file has names alone.',
                ),
    ];

/// What the secret has for [names]: the `lines` of their values, the names
/// that are `missing`, as those without a value are, and the names of the
/// `other` values.
///
/// Throws a [FormatException] for a line of [secret] that is neither
/// KEY=value, a comment nor empty, and does not repeat it.
({List<String> lines, List<String> missing, List<String> other}) valuesFor(
  List<String> names,
  String secret,
) {
  final lines = <String>[];
  final given = <String>{};
  for (final (index, raw) in secret.split('\n').indexed) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final match = _line.firstMatch(line);
    if (match == null) {
      throw FormatException(
        'Line ${index + 1} of CI_APP_ENV is neither KEY=value, a comment nor '
        'empty.',
      );
    }
    if (_noValue.hasMatch(match[2]!)) continue;
    given.add(match[1]!);
    if (names.contains(match[1])) lines.add(line);
  }
  return (
    lines: lines,
    missing: [
      for (final name in names)
        if (!given.contains(name)) name,
    ],
    other: [
      for (final name in given)
        if (!names.contains(name)) name,
    ],
  );
}

void main(List<String> arguments) {
  try {
    final names = namesIn(
      File.fromUri(Platform.script.resolve('../.github/ci_app_env_names'))
          .readAsStringSync(),
    );
    final (:lines, :missing, :other) =
        valuesFor(names, Platform.environment['CI_APP_ENV'] ?? '');
    if (other.isNotEmpty) {
      stdout.writeln(
        '::notice::The apps start without ${other.join(', ')} of CI_APP_ENV, '
        'which .github/ci_app_env_names does not name.',
      );
    }
    if (missing.isNotEmpty) {
      throw FormatException(
        'CI_APP_ENV has no value of ${missing.join(', ')}, which '
        '.github/ci_app_env_names names. Add the line to the secret, here and '
        'in saymyframe/mac-ci.',
      );
    }
    if (arguments case [final file]) {
      File(file).writeAsStringSync(
        [for (final line in lines) '$line\n'].join(),
      );
    }
    stdout.writeln('CI_APP_ENV has a value of ${names.join(', ')}.');
  } on FormatException catch (error) {
    stdout.writeln('::error::${error.message}');
    exitCode = 1;
  }
}
