part of '../ci.dart';

/// A variable of the process that a command of CI reads, whose value the
/// developer gives on the host.
@immutable
final class CiVariable {
  const CiVariable._(this.name, this.description);

  /// The name of the variable, such as `MY_SERVICE_KEY`.
  final String name;

  /// What the developer gives as the value, as one line that a provider may
  /// show next to the [name], such as `The public key of the service`.
  final String description;
}

/// A command of CI: the text of a line of a POSIX shell, a [name] that a
/// provider may show for its step, and the [variables] that it reads.
@immutable
final class CiCommand {
  const CiCommand._(this.name, this.command, {this.variables = const []});

  /// What the command does, as a host may name a step, such as `Analyze`.
  final String name;

  /// The command, as it runs at the root of the repository.
  final String command;

  /// The variables of the process that the command reads, in the order in which
  /// a provider may list them; empty for a command that reads none. The
  /// provider gives the command these, and none that only other commands list;
  /// see [CiRole].
  final List<CiVariable> variables;
}

/// A text with the name of an environment inside it, such as the command that
/// builds the app for that environment.
@immutable
final class CiPerEnvironment {
  const CiPerEnvironment._(this._before, this._after);

  final String _before;
  final String _after;

  /// The text for [environment]: a name of [CiBuild.environments], or what
  /// stands for one in the format of a provider, such as a reference to a
  /// variable that the job has.
  String of(String environment) => '$_before$environment$_after';
}

/// The build of the app for an environment, which a developer asks for.
@immutable
final class CiBuild {
  const CiBuild._({
    required this.environments,
    required this.prepare,
    required this.name,
    required this.command,
    required this.artifact,
  });

  /// The environments that a developer can choose, which are the names of
  /// [AppEntryRole.flavors]. The first is the default.
  final List<String> environments;

  /// What runs before [command], in this order.
  final List<CiCommand> prepare;

  /// What the build does, as a host may name a step.
  final String name;

  /// The command that builds the app for an environment. It reads no variable,
  /// since [prepare] has written the values of the environment.
  final CiPerEnvironment command;

  /// The path of the file that [command] writes for an environment.
  final CiPerEnvironment artifact;
}

/// What CI of an app runs; see [CiRole].
@immutable
final class CiPipeline {
  const CiPipeline._({required this.checks, required this.build});

  /// What runs on each push, in this order.
  final List<CiCommand> checks;

  /// What runs on request, for one environment.
  final CiBuild build;
}
