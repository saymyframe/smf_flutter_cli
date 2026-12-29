part of '../ci.dart';

/// The problems of the tools that the module of [input] gives the role, which
/// the module rule `ci.dart_tools` reports.
List<SmfIssue> _checkDartTools(ModuleRuleInput<CiData> input) =>
    _toolIssuesOf(input.data, input.roleInput);

/// The problems of the tools in [given], a part of the data of the role in
/// [input]: those of a tool on its own, and a version of a package other than
/// the first that the app has of it. A tool with a problem of its own is
/// compared with no other.
///
/// So of two owners with different versions, only the later one is reported,
/// or only the one whose tool is wrong on its own, and lenient mode leaves out
/// one module and not both.
List<SmfIssue> _toolIssuesOf(
  Iterable<RoleData<CiData>> given,
  RoleHookInput<CiData> input,
) {
  final firsts = <String, (CiDartTool, ContributionOrigin?)>{};
  for (final (tool, owner) in _toolsOf(input.data)) {
    if (tool.problems().isEmpty) {
      firsts.putIfAbsent(tool.package, () => (tool, owner));
    }
  }
  return [
    for (final (tool, owner) in _toolsOf(given))
      if (tool.problems() case final problems when problems.isNotEmpty)
        for (final problem in problems) SmfIssue(problem, origin: owner)
      else if (firsts[tool.package] case (final first, final other)?
          when first.version != tool.version)
        SmfIssue(
          'The app has two versions of the Dart tool ${tool.package}, '
          '${first.version} of $other and ${tool.version} of $owner, and CI '
          'can install only one.',
          hint: 'Name one version in both places.',
          origin: owner,
        ),
  ];
}

/// The tools of [data], each with who gave it.
Iterable<(CiDartTool, ContributionOrigin?)> _toolsOf(
  Iterable<RoleData<CiData>> data,
) =>
    [
      for (final RoleData(:value, :origin) in data)
        switch (value) { final CiDartTool tool => (tool, origin) },
    ];

/// Whether [line] of a file of the provider is a comment: of a format with
/// `#` or with `//`.
bool _isComment(String line) {
  final text = line.trimLeft();
  return text.startsWith('#') || text.startsWith('//');
}

/// What may stand before a command or a file in a line: the start of the
/// line, white space, a quote or a bracket.
const _boundary = r'''(?:^|[\s"'\[(])''';

/// What may stand after a command at the end of a line: a closing quote, a
/// comma and white space.
const _closes = r'''["']?,?\s*$''';

/// How a message of the rule starts.
final _filesHave = 'The files of the provider of the $ciRole have';

/// [command] as it has to stand in a line, with nothing of another command
/// after it: so `flutter test` does not pass for
/// `flutter test --dart-define-from-file=.env`, or the other way round.
RegExp _commandAtEnd(String command) =>
    RegExp('$_boundary${RegExp.escape(command)}$_closes');

/// What may not stand after the path of a file in a line: a character of a path
/// would make it another file. A format may have the path inside a list on one
/// line, so the path need not end the line.
const _pathEnds = r'(?![\w./-])';

/// [text] in a line, followed by [end], with anything in place of the name of
/// the environment, in the first group: a name, or what stands for one in the
/// format of a provider, whatever its syntax.
RegExp _perEnvironment(CiPerEnvironment text, String end) => RegExp(
      '$_boundary${RegExp.escape(text._before)}(.+?)'
      '${RegExp.escape(text._after)}$end',
    );

/// What stands in place of the environment wherever [pattern] of
/// [_perEnvironment] matches in [lines], without the quotes around it.
List<String> _standInsIn(Iterable<String> lines, RegExp pattern) => [
      for (final line in lines)
        for (final match in pattern.allMatches(line))
          match[1]!.replaceAll(RegExp(r'''^["']|["']$'''), ''),
    ];

/// The problems of the files of the provider of the role against the pipeline
/// of the app; see [CiRole.structuralRules].
List<SmfIssue> _checkPipelineRendered(StructuralRuleInput<CiData> input) {
  final provider = input.modules
      .where((module) => module.provides.contains(ciRole))
      .firstOrNull
      ?.id;
  if (provider == null) return const [];
  final origin = ModuleOrigin(provider);

  final lines = _linesOf(provider, input);
  if (lines.isEmpty) {
    return [
      SmfIssue(
        'The provider of the $ciRole generates no file that CI could read.',
        hint: 'Write what CiRole.pipelineIn() gives in the format of the '
            'host, in a file of RoleOutput.files of the render hook of the '
            'provider.',
        origin: origin,
      ),
    ];
  }

  final pipeline = ciRole.pipelineIn(input.roleInput);
  final CiPipeline(:build, :release) = pipeline;
  final rendered = _RenderedPipeline(lines, origin);
  final commands = _commonCommandsOf(pipeline);
  // A command that names the file which it writes hands it to no job.
  final besides = rendered.without([
    for (final command in commands) _commandAtEnd(command),
  ]);
  return [
    for (final command in commands)
      if (!rendered.hasLine(_commandAtEnd(command)))
        rendered.problem('no line that ends with `$command`'),
    ...rendered.placeProblems(
      _perEnvironment(build.command, _closes),
      build.environments,
      what: 'the command of the build',
      missing: 'no line that ends with the command of the build, '
          '`${build.command.of('<environment>')}`',
    ),
    ...rendered.placeProblems(
      _perEnvironment(build.artifact, _pathEnds),
      build.environments,
      what: 'the file of the build',
      missing: 'no line with the file of the build, '
          '`${build.artifact.of('<environment>')}`',
    ),
    for (final environment in build.environments)
      if (!rendered.hasWord(environment))
        rendered.problem('no environment `$environment`'),
    for (final CiStoreRelease(:title, :artifact) in release.stores)
      if (!besides.hasLine(
        RegExp('$_boundary${RegExp.escape(artifact)}$_pathEnds'),
      ))
        rendered.problem(
          'no line with the file of the release to $title, `$artifact`',
        ),
  ];
}

/// The lines of the files that [provider] generated, without comments. Its Dart
/// files are no files of CI.
List<String> _linesOf(ModuleId provider, StructuralRuleInput<CiData> input) => [
      for (final MapEntry(key: path, value: text) in input.texts.entries)
        if (!path.endsWith('.dart') && _isOwnedBy(input.owners[path], provider))
          ...text.split('\n').where((line) => !_isComment(line)),
    ];

/// The commands of [pipeline] that are the same for every environment, each
/// once, since several jobs may run one.
Set<String> _commonCommandsOf(CiPipeline pipeline) => {
      for (final command in [
        ...pipeline.checks,
        ...pipeline.build.prepare,
        for (final store in pipeline.release.stores) ...[
          store.check,
          ...store.build,
          ...store.publish,
        ],
      ])
        command.command,
    };

/// The [lines] of the files of the provider of the role, without comments,
/// with the [origin] of the problems that the rule finds in them.
final class _RenderedPipeline {
  const _RenderedPipeline(this.lines, this.origin);

  final List<String> lines;
  final ModuleOrigin origin;

  /// The same files with nothing in place of what each of [patterns] finds.
  _RenderedPipeline without(List<RegExp> patterns) => _RenderedPipeline(
        [
          for (final line in lines)
            patterns.fold(line, (left, found) => left.replaceAll(found, '')),
        ],
        origin,
      );

  bool hasLine(RegExp pattern) => lines.any(pattern.hasMatch);

  bool hasWord(String word) => hasLine(
        RegExp('(?<![\\w-])${RegExp.escape(word)}(?![\\w-])'),
      );

  SmfIssue problem(String what) => SmfIssue(
        '$_filesHave $what.',
        hint: 'Write each command, each file and each environment that '
            'CiRole.pipelineIn() gives for the checks, the build and the '
            'release into the files of the provider, outside comments.',
        origin: origin,
      );

  /// The problems of the place of what [pattern] finds, one of
  /// [_perEnvironment], for the [environments] of the build.
  ///
  /// A stand-in that is no environment is a reference of the host, which a job
  /// fills in with the choice of the developer. Otherwise the file has to name
  /// every environment, as a format with a block for each does: with fewer, a
  /// choice of another environment would not build what it asks for.
  List<SmfIssue> placeProblems(
    RegExp pattern,
    List<String> environments, {
    required String what,
    required String missing,
  }) {
    final standIns = _standInsIn(lines, pattern);
    if (standIns.isEmpty) return [problem(missing)];
    if (!standIns.every(environments.contains)) return const [];
    final left = [
      for (final environment in environments)
        if (!standIns.contains(environment)) environment,
    ];
    if (left.isEmpty) return const [];
    final written = [
      for (final environment in environments)
        if (standIns.contains(environment)) environment,
    ];
    return [
      SmfIssue(
        '$_filesHave $what only for ${written.join(', ')}, and none for '
        '${left.join(', ')}, so a choice of one of those would not give what '
        'it asks for.',
        hint: 'Write what stands for the choice of the developer on the host '
            'in place of the environment, or one for each environment.',
        origin: origin,
      ),
    ];
  }
}

/// Whether [owner], the owner of a file, is the module [provider].
bool _isOwnedBy(ContributionOrigin? owner, ModuleId provider) =>
    owner is ModuleOrigin && owner.module == provider;
