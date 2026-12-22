import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:smf_pipeline/src/render.dart';

/// The headings in the Dart files of [app] that a screen reader does not
/// announce on every platform and every Flutter that the apps allow, one
/// line for each, as `<path>:<line>: <what>`, in the order of the files and
/// the lines: `header: true` without a `headingLevel` next to it, or a
/// `headingLevel` without `header: true`, among the arguments of a
/// `Semantics` or of its properties. A `header` with a condition needs the
/// level too, and null stands for none.
///
/// A heading needs both. The engine of Flutter tells Android that a node is
/// a heading by its level alone, so TalkBack reads a title with only
/// `header: true` as plain text, unless the title is a direct child of a
/// list. On iOS the engine takes `header: true` before Flutter 3.47, and the
/// level from Flutter 3.47 on.
///
/// The level is 1 for the title of a screen, or of a sheet, which hides the
/// screen below it from a screen reader, and 2 for the title of a part of
/// a screen. The app tests check that a level fits the place of its title.
List<String> screenHeadingProblems(RenderedApp app) => [
      for (final file in app.files.values)
        // Few files have a heading, so only those are parsed.
        if (file.path.endsWith('.dart') && _heading.hasMatch(file.text))
          ..._problemsOf(file),
    ];

/// What a file with a heading has, among what other files have too, such as
/// the header of a widget that is no heading.
final _heading = RegExp(r'\b(header|headingLevel)\s*:');

/// The headings of [screenHeadingProblems] in [file].
List<String> _problemsOf(RenderedFile file) {
  final unit = parseString(content: file.text, throwIfDiagnostics: false).unit;
  final headings = _Headings();
  unit.accept(headings);
  return [
    for (final (offset, what) in headings.problems)
      if (unit.lineInfo.getLocation(offset).lineNumber case final line)
        '${file.path}:$line: $what, in a file of ${file.owner}',
  ];
}

/// Collects the lists of arguments that make half a heading.
final class _Headings extends RecursiveAstVisitor<void> {
  /// The offset of each argument that lacks the other, and what it lacks.
  final problems = <(int, String)>[];

  /// What takes a header and a heading level.
  static const _semantics = {
    'Semantics',
    'SemanticsProperties',
    'SliverSemantics',
  };

  @override
  void visitArgumentList(ArgumentList node) {
    // The name right before the arguments, with or without a prefix.
    if (_semantics.contains(node.leftParenthesis.previous?.lexeme)) {
      _check(node);
    }
    super.visitArgumentList(node);
  }

  /// Checks [node], the arguments of a `Semantics` or of its properties.
  void _check(ArgumentList node) {
    NamedArgument? header;
    NamedArgument? level;
    for (final argument in node.arguments.whereType<NamedArgument>()) {
      switch ((argument.name.lexeme, argument.argumentExpression)) {
        // Neither makes a heading, as when the argument is left out.
        case (_, NullLiteral()) || ('header', BooleanLiteral(value: false)):
          break;
        case ('header', _):
          header = argument;
        case ('headingLevel', _):
          level = argument;
      }
    }
    if (header != null && level == null) {
      problems.add((header.offset, '${header.toSource()} has no headingLevel'));
    }
    if (level != null && header == null) {
      problems.add((level.offset, 'headingLevel has no header: true'));
    }
  }
}
