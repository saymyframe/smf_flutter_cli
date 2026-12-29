part of '../ci.dart';

/// A variable of the process that a command of CI reads, whose value the
/// developer gives on the host.
///
/// Two commands that read the same value list the same variable, with one
/// description, so a provider that lists the variables for the developer needs
/// each name once.
@immutable
final class CiVariable {
  const CiVariable._(this.name, this.description, {this.secret = false});

  /// The name of the variable, such as `MY_SERVICE_KEY`. The role gives its own
  /// variables names that neither a host nor a tool of one sets itself, so a
  /// command never reads a value that nobody gave it.
  final String name;

  /// What the developer gives as the value, as one line that a provider may
  /// show next to the [name], such as `The public key of the service`.
  final String description;

  /// Whether the value is a secret, such as a password or the key of an
  /// account, which the developer gives where the host keeps its secrets. The
  /// value of any other variable is no secret: a key of the env role ends up in
  /// the app, where everyone can read it.
  final bool secret;
}

/// A command of CI: the text of a line of a POSIX shell, a [name] that a
/// provider may show for its step, and the [variables] that it reads.
///
/// A provider can put the text into the format of its host as it is:
/// - it is one line and stands alone. What it leaves for a later command is a
///   file, and never a state of the shell, since a host may start a shell for
///   each command;
/// - it has no pipe, since some shells go on when the left side of one fails,
///   and no double quote, which a format may put around the command;
/// - it has none of its [variables], since a host may print each command with
///   the values in it.
///
/// Only the arguments of [EnvRole.toolArgumentsIn] may differ: they stand in a
/// command as the provider of the env role gives them, each as one word.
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

/// The release of the app to the stores, for their testers, which a developer
/// asks for; see [CiRole].
@immutable
final class CiRelease {
  const CiRelease._({required this.environment, required this.stores});

  /// The environment that every release builds, whose values and secrets the
  /// commands read: the name of [AppEntryRole.releaseFlavor]. A developer has
  /// no choice here, since only this flavor has the id of the app in a store.
  final String environment;

  /// The stores that a developer can release to. The release to one does not
  /// depend on the release to another.
  final List<CiStoreRelease> stores;
}

/// The release of the app to one store: a [check] of what the developer has
/// set up, a [build], and what sends the file of the build to the store,
/// [publish].
///
/// The two lists are apart because of what they run. A build runs code of
/// every package of the app, and that code can read each variable of its job.
/// So no command of [build] reads a secret of the account of the store, and
/// [publish] runs only code that is in the repository, on the one file that the
/// build made. [CiRole] says how a provider keeps the two apart.
@immutable
final class CiStoreRelease {
  const CiStoreRelease._({
    required this.id,
    required this.title,
    required this.needsXcode,
    required this.check,
    required this.build,
    required this.artifact,
    required this.publish,
    required String readme,
  }) : _readme = readme;

  /// The id of the store in lower snake_case, such as `google_play`, which a
  /// provider may use in the name of a job.
  final String id;

  /// The name of the store, as the developer knows it, such as `Google Play`.
  final String title;

  /// Whether [build] and [publish] need Xcode, and so a Mac, with a version of
  /// Xcode from which the store takes an app. The [check] never needs one, so
  /// that a setup with a problem costs no time on a Mac.
  final bool needsXcode;

  /// The command that runs first and fails while the release cannot pass, so
  /// that no build starts in vain. It needs Dart and `openssl` on macOS or
  /// Linux, also in a release that [needsXcode], and neither Flutter nor the
  /// packages of the app. It reads every variable that the developer sets for
  /// the release to this store; the keys of the env role are for the app and
  /// not for the release.
  final CiCommand check;

  /// What builds the [artifact] in a fresh copy of the repository, in this
  /// order. In a release that [needsXcode], it installs each [CiDartTool] of
  /// the app before it builds the app. It may read a key that only signs the
  /// app, and reads no secret of the account of the store. Where that account
  /// signs the app, the build leaves it without a signature, and [publish]
  /// signs it.
  final List<CiCommand> build;

  /// The path of the file that [build] writes, the one thing that [publish]
  /// takes from it, at this same path in its copy of the repository.
  final String artifact;

  /// What sends the [artifact] to the store, in this order, in a fresh copy of
  /// the repository that has it. It needs Dart and `openssl`, with Xcode in a
  /// release that [needsXcode], and neither Flutter nor the packages of the
  /// app.
  final List<CiCommand> publish;

  /// What the template of the role says of this release in the README of the
  /// app, below its commands: what holds for this store and for no other.
  final String _readme;
}

/// What CI of an app runs; see [CiRole].
@immutable
final class CiPipeline {
  const CiPipeline._({
    required this.checks,
    required this.build,
    required this.release,
  });

  /// What runs on each push, in this order.
  final List<CiCommand> checks;

  /// What runs on request, for one environment.
  final CiBuild build;

  /// What runs on request to give the testers of a store a new version.
  final CiRelease release;
}
