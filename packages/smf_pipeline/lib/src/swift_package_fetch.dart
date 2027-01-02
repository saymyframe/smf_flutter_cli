import 'package:smf_contracts/core.dart';
import 'package:smf_pipeline/src/environment.dart';

/// How long [stopSwiftPackageFetches] waits for a fetch to end once it got
/// `SIGTERM`, before it sends `SIGKILL`.
const swiftPackageFetchGrace = Duration(seconds: 10);

/// How long [stopSwiftPackageFetches] waits for the processes to end once
/// they got `SIGKILL`.
const _killWait = Duration(seconds: 2);

/// How often [stopSwiftPackageFetches] looks whether the processes ended.
const _poll = Duration(milliseconds: 200);

/// What names the directory of the fetch in its command line.
const _fetchFlag = ' -clonedSourcePackagesDirPath ';

/// Stops what `flutter pub get` of Flutter 3.44.0 and 3.44.1 leaves running
/// on macOS for the app in [directory]: an `xcodebuild
/// -resolvePackageDependencies` that fetches the Swift packages of the
/// plugins into `build/ios/SourcePackages` or `build/macos/SourcePackages`
/// of the app, in the background, after the command exited. Flutter 3.44.2
/// no longer starts it (flutter/flutter#187384).
///
/// Stage 10 deletes `build/` before it moves the app (see
/// `flutterToolFiles`), and a fetch that still writes there makes the
/// deletion fail with "Directory not empty". The fetch clones repositories
/// and downloads the binaries of the packages, so with a slow network or
/// a cold cache of Swift Package Manager it runs for minutes. So this stops
/// each fetch of the app, as Flutter stops the fetch of an earlier command
/// when it starts one: `SIGTERM` to `xcodebuild`, which then ends the
/// processes that it started, and `SIGKILL` to the fetch and those
/// processes when they still run after [grace]. The fetch only fills a
/// cache: `flutter pub get` in the place of the app, and every build, fetch
/// again.
///
/// Stage 10 stops the fetch of that last `flutter pub get` too, which would
/// break the next command: `flutter pub add` and every build delete the
/// links to the plugins in `ios/Flutter/ephemeral/Packages/.packages` and
/// create them again, and a fetch that writes into a plugin in between makes
/// a directory where its link belongs, so that the command fails with
/// "PathExistsException: Cannot create link".
///
/// It finds a fetch with `ps`, by the directory in its command line, which
/// is in `build/` of [directory] as given or without symbolic links: the
/// fetch takes the path from its working directory, such as
/// `/private/var/folders/…` for `/var/folders/…`. It does nothing on another
/// system than macOS, without `ps` or `kill`, or when a command cannot run
/// or fails, since the deletion reports what is still in the way.
Future<void> stopSwiftPackageFetches(
  PipelineEnvironment environment,
  String directory, {
  Duration grace = swiftPackageFetchGrace,
}) async {
  if (environment.operatingSystem != HostOperatingSystem.macos) return;
  final ps = await environment.findExecutable('ps');
  final kill = await environment.findExecutable('kill');
  if (ps == null || kill == null) return;

  final fileSystem = environment.fileSystem;
  final app = fileSystem.directory(directory).absolute;
  final builds = {
    for (final root in [
      app.path,
      if (app.existsSync()) app.resolveSymbolicLinksSync(),
    ])
      '${fileSystem.path.join(root, 'build')}/',
  };
  final listed = await _processes(environment, ps);
  if (listed == null) return;
  final fetches = {
    for (final process in listed)
      if (_fetchDirectory(process.command) case final fetched?
          when builds.any(fetched.startsWith))
        process.pid,
  };
  if (fetches.isEmpty) return;

  // Listed before the fetches get the signal: once they end, `ps` lists
  // what they started under another process.
  final stopped = {...fetches, ..._descendants(listed, fetches)};
  environment.logger.detail(
    'Stopping the fetch of Swift packages that Flutter left running in '
    '$directory: ${(fetches.toList()..sort()).join(', ')}',
  );
  if (!await _signal(environment, kill, 'TERM', fetches)) return;
  final running = await _waitFor(environment, ps, stopped, grace);
  if (running == null || running.isEmpty) return;
  if (!await _signal(environment, kill, 'KILL', running)) return;
  await _waitFor(environment, ps, running, _killWait);
}

/// A process as `ps` lists it.
typedef _Process = ({int pid, int parent, String command});

/// A line of `ps -A -ww -o pid= -o ppid= -o command=`.
final _processLine = RegExp(r'^[ \t]*(\d+)[ \t]+(\d+)[ \t]+(.*?)\r?$');

/// The processes of the machine, or `null` if `ps` cannot list them.
///
/// In a locale without UTF-8, `ps` of macOS escapes the letters of a path
/// beyond ASCII, so it gets one with it.
Future<List<_Process>?> _processes(
  PipelineEnvironment environment,
  String ps,
) async {
  final SmfProcessResult result;
  try {
    result = await environment.processRunner.run(
      ps,
      const ['-A', '-ww', '-o', 'pid=', '-o', 'ppid=', '-o', 'command='],
      environment: const {'LC_ALL': 'en_US.UTF-8'},
    );
  } on SmfCancelledException {
    rethrow;
  } on Exception {
    return null;
  }
  if (!result.succeeded) return null;
  return [
    for (final line in result.stdout.split('\n'))
      if (_processLine.firstMatch(line) case final match?)
        (
          pid: int.parse(match[1]!),
          parent: int.parse(match[2]!),
          command: match[3]!,
        ),
  ];
}

/// The directory that [command] fetches Swift packages into, followed by
/// the rest of the command line, or `null` if it fetches none.
String? _fetchDirectory(String command) {
  final index = command.indexOf(_fetchFlag);
  return index < 0 ? null : command.substring(index + _fetchFlag.length);
}

/// The processes of [listed] that the processes [pids] started, and theirs.
Set<int> _descendants(List<_Process> listed, Set<int> pids) {
  final children = <int, List<int>>{};
  for (final process in listed) {
    (children[process.parent] ??= []).add(process.pid);
  }
  final found = <int>{};
  final waiting = [...pids];
  while (waiting.isNotEmpty) {
    for (final child in children[waiting.removeLast()] ?? const <int>[]) {
      if (found.add(child)) waiting.add(child);
    }
  }
  return found;
}

/// Sends [signal] to [pids] with [kill], and tells whether it could.
///
/// `kill` exits with 1 when a process ended before the signal, which is no
/// failure: the signal reached the others.
Future<bool> _signal(
  PipelineEnvironment environment,
  String kill,
  String signal,
  Set<int> pids,
) async {
  try {
    final result = await environment.processRunner.run(
      kill,
      ['-$signal', ...(pids.toList()..sort()).map((pid) => '$pid')],
    );
    return result.exitCode <= 1;
  } on SmfCancelledException {
    rethrow;
  } on Exception {
    return false;
  }
}

/// Waits at most [limit] for [pids] to end, and returns those that still
/// run, or `null` if `ps` cannot tell.
Future<Set<int>?> _waitFor(
  PipelineEnvironment environment,
  String ps,
  Set<int> pids,
  Duration limit,
) async {
  final watch = Stopwatch()..start();
  while (true) {
    final listed = await _processes(environment, ps);
    if (listed == null) return null;
    final running = {
      for (final process in listed)
        if (pids.contains(process.pid)) process.pid,
    };
    if (running.isEmpty || watch.elapsed >= limit) return running;
    await Future<void>.delayed(_poll);
  }
}
