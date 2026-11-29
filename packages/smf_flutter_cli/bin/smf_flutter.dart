import 'dart:async';
import 'dart:io';

import 'package:smf_flutter_cli/smf_flutter_cli.dart';

Future<void> main(List<String> arguments) async {
  // An output may lose its reader before the run ends, as a pipe into
  // `head` does once `head` has its lines. A write to it then fails inside
  // dart:io, which gives the error to `done` of the sink rather than to the
  // code that wrote, and an error of `done` that nothing handles ends the
  // VM with 255. The run goes on without that output instead, and ends with
  // its own exit code.
  final withoutReader = <IOSink>{};
  for (final sink in [stdout, stderr]) {
    unawaited(
      sink.done.then<void>(
        (_) {},
        onError: (Object _) => withoutReader.add(sink),
      ),
    );
  }
  final code = await runCli(arguments);
  // The error of a failed write reaches `done` in microtasks, which may run
  // after the run returned; a timer runs after them.
  await Future<void>.delayed(Duration.zero);
  // Nothing may keep the process alive once the command is done. The flush
  // of an output whose write failed would never complete.
  await Future.wait<void>([
    for (final sink in [stdout, stderr])
      if (!withoutReader.contains(sink)) sink.flush(),
  ]);
  exit(code);
}
