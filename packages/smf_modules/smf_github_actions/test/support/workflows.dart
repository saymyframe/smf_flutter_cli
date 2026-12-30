import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:yaml/yaml.dart';

/// The job [job] of [workflow].
YamlMap jobOf(YamlMap workflow, String job) =>
    (workflow['jobs'] as YamlMap)[job] as YamlMap;

/// The steps of the job [job] of [workflow].
List<YamlMap> stepsOf(YamlMap workflow, String job) =>
    (jobOf(workflow, job)['steps'] as YamlList).cast<YamlMap>().toList();

/// The steps of [steps] that run a command, each as its name and its command,
/// without the line break of a block.
List<(String, String)> runsOf(List<YamlMap> steps) => [
      for (final step in steps)
        if (step.containsKey('run'))
          (step['name'] as String, (step['run'] as String).trimRight()),
    ];

/// The actions that [steps] use, without their versions, in their order.
List<String> actionsOf(List<YamlMap> steps) => [
      for (final step in steps)
        if (step.containsKey('uses')) '${step['uses']}'.split('@').first,
    ];

/// The step of [steps] that uses the action [action].
YamlMap stepOfAction(List<YamlMap> steps, String action) => steps.singleWhere(
      (step) => '${step['uses']}'.startsWith('$action@'),
    );

/// The `env:` of each of [steps] that has one, by the name of the step.
Map<Object?, Object?> envsOf(List<YamlMap> steps) => {
      for (final step in steps)
        if (step.containsKey('env')) step['name']: step['env'],
    };

/// The `env:` that the step of each of [commands] with variables needs, by the
/// name of the step: each value from the one of its name on GitHub, a secret
/// from the secrets there and any other from the variables.
Map<String, Map<String, String>> envsFor(List<CiCommand> commands) => {
      for (final command in commands)
        if (command.variables.isNotEmpty)
          command.name: {
            for (final CiVariable(:name, :secret) in command.variables)
              name: secret ? '\${{ secrets.$name }}' : '\${{ vars.$name }}',
          },
    };

/// The jobs of [workflow] that GitHub runs, in the order of the file, when the
/// developer picks [store] and the jobs of [failing] fail.
///
/// It follows the two rules that GitHub has for a job: a job runs when its
/// `if:` holds, and only after each job that it `needs:` ran and passed. An
/// `if:` here asks for nothing but the choice of the developer, so that a
/// status function such as `always()`, with which a job runs also after one
/// that failed, is an error.
List<String> jobsThatRun(
  YamlMap workflow, {
  required String store,
  Set<String> failing = const {},
}) {
  final ran = <String>[];
  for (final MapEntry(key: id as String, value: job as YamlMap)
      in (workflow['jobs'] as YamlMap).entries) {
    final needs = switch (job['needs']) {
      null => const <String>[],
      final String need => [need],
      final YamlList needs => needs.cast<String>(),
      final other => throw FormatException('needs: $other'),
    };
    final isChosen = switch (job['if']) {
      null => true,
      final condition => '$condition'.split(' || ').map((part) {
          final choice =
              RegExp(r"^inputs\.store == '([^']+)'$").firstMatch(part);
          if (choice == null) throw FormatException('if: $condition');
          return choice[1]!;
        }).contains(store),
    };
    if (isChosen &&
        needs.every((need) => ran.contains(need) && !failing.contains(need))) {
      ran.add(id);
    }
  }
  return ran;
}

/// The lines of [text], the text of a workflow, that use an action.
List<String> usesLinesOf(String text) => [
      for (final line in text.split('\n'))
        if (line.contains('uses:')) line,
    ];

/// A line of a step that uses an action at a full commit, with its tag in a
/// comment.
final pinnedAction = RegExp(
  r'^\s*- uses: [\w-]+/[\w-]+@[0-9a-f]{40} # v\d+\.\d+\.\d+$',
);

/// The pipeline of an app with the env role whose provider gives the tool
/// arguments [arguments].
CiPipeline pipelineWith(List<String> arguments) => ciRole.pipelineIn(
      ciRole.hookInput(
        RoleHookRequest(
          data: [
            envRole.data(EnvToolArguments(arguments)).withOrigin(
                  const ModuleOrigin(ModuleId('another_env')),
                ),
          ],
          presentRoles: const {ciRole, envRole},
          context: ContractHarness.defaultContext,
        ),
      ),
    );
