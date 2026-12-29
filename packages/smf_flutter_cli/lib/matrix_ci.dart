/// What the matrices of SMF run of the CI of an app: its commands, from the
/// CI role ([matrixCi]).
///
/// It imports, of the packages of SMF, only the module model and the matrix,
/// so that the tools of the matrices of the fixtures take it without the
/// modules of the CLI. It serves the repository of SMF, and its API may change
/// in any release.
library;

import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_flutter_cli/matrix.dart';

/// The commands of the CI of [app], from the CI role: those of each push, and
/// those that build the app for the first environment of the role; `null` for
/// an app without the role, and for one that the contract harness did not
/// build, which has no data of its roles. It leaves out those of a release,
/// which read the keys of a store.
///
/// The build is for x86_64 alone, as the release app that CI starts on an
/// emulator, so that a job of CI downloads no engine of a release for another
/// ABI, which would show nothing more of the commands. The file that the build
/// writes keeps its name.
///
/// Each command has a value for each of its variables, and only for those.
MatrixCiCommands? matrixCi(MatrixApp app) {
  final hook = app.hook;
  if (hook == null || !hook.presentRoles.contains(ciRole)) return null;
  final CiPipeline(:checks, :build) = ciRole.pipelineIn(ciRole.hookInput(hook));
  final environment = build.environments.first;
  return MatrixCiCommands(
    checks: [for (final check in checks) _commandOf(check)],
    build: MatrixCiBuild(
      commands: [
        for (final command in build.prepare) _commandOf(command),
        MatrixCiCommand(
          '${build.command.of(environment)} --target-platform android-x64',
        ),
      ],
      artifact: build.artifact.of(environment),
    ),
  );
}

/// [command] of the role with a value for each variable that it reads: in turn
/// a value that `.env` holds as it is and one that it holds only in double
/// quotes, so that the `flutter` tool of a real build reads the two forms of a
/// value there.
MatrixCiCommand _commandOf(CiCommand command) => MatrixCiCommand(
      command.command,
      environment: {
        for (final (index, variable) in command.variables.indexed)
          variable.name: index.isEven ? 'ci_value' : 'a value # of CI',
      },
    );
