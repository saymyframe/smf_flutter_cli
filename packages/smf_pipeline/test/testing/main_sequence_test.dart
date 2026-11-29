import 'dart:isolate';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';

import '../support.dart';

/// Bodies of `main()` between `WidgetsFlutterBinding.ensureInitialized()`
/// and `runApp(const App())`, by their names.
///
/// They stay within what the rule can tell without control flow and types:
/// the types of the clauses of a body do not overlap, since the rule takes
/// it that each clause gets some of the errors; each call of
/// `showFailedStart()` is followed by a `return`, since whether `main()`
/// stops after it only a running app shows; and no clause both shows the
/// screen and throws.
const _bodies = {
  'the clause of flutter_core': '''
  try {
    await bootstrap();
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }''',
  'a clause without on': '''
  try {
    await bootstrap();
  } catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }''',
  'no try statement': '''
  await bootstrap();''',
  'a clause of some errors only': '''
  try {
    await bootstrap();
  } on Exception catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }''',
  'a clause that keeps the app on the splash screen': '''
  try {
    await bootstrap();
  } on StateError {
    return;
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }''',
  'a catch-all clause that keeps the app on the splash screen': '''
  try {
    await bootstrap();
  } catch (_) {
    return;
  }''',
  'a clause that shows the screen too': '''
  try {
    await bootstrap();
  } on StateError catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }''',
  'a rethrow next to the clause that shows the screen': '''
  try {
    await bootstrap();
  } on StateError {
    rethrow;
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }''',
  'a throw next to the clause that shows the screen': '''
  try {
    await bootstrap();
  } on StateError catch (error) {
    throw FormatException(error.message);
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }''',
  'Error.throwWithStackTrace() next to the clause that shows the screen': '''
  try {
    await bootstrap();
  } on StateError catch (error, stackTrace) {
    Error.throwWithStackTrace(error, stackTrace);
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }''',
  'a rethrow inside a statement whose clause shows the screen': '''
  try {
    try {
      await bootstrap();
    } on StateError {
      rethrow;
    } on FormatException catch (error, stackTrace) {
      Error.throwWithStackTrace(error, stackTrace);
    }
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }''',
  'a rethrow inside a statement without a catch-all clause': '''
  try {
    try {
      await bootstrap();
    } on StateError {
      rethrow;
    } on Object catch (error, stackTrace) {
      showFailedStart(error, stackTrace);
      return;
    }
  } on FormatException catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }''',
  'a rethrow to a catch-all clause that keeps the app on the splash screen': '''
  try {
    try {
      await bootstrap();
    } on StateError {
      rethrow;
    } on Object catch (error, stackTrace) {
      showFailedStart(error, stackTrace);
      return;
    }
  } catch (_) {
    return;
  }''',
  'a catch-all clause that rethrows': '''
  try {
    await bootstrap();
  } catch (_) {
    rethrow;
  }''',
  'a catch-all clause that rethrows to one that shows the screen': '''
  try {
    try {
      await bootstrap();
    } catch (_) {
      rethrow;
    }
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }''',
  'a timeout of bootstrap()': '''
  try {
    await bootstrap().timeout(const Duration(milliseconds: 50));
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }''',
  'bootstrap() not awaited': '''
  try {
    bootstrap();
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }''',
  'runApp() in the clause that shows the screen': '''
  try {
    await bootstrap();
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    runApp(const App());
    return;
  }''',
  'runApp() in a finally block': '''
  try {
    await bootstrap();
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  } finally {
    runApp(const App());
  }''',
};

/// The text of a function [name] with the calls of `main()` of an app:
/// `WidgetsFlutterBinding.ensureInitialized()`, [body] and
/// `runApp(const App())`.
String _mainOf(String name, String body) => '''
Future<void> $name() async {
  WidgetsFlutterBinding.ensureInitialized();
$body
  runApp(const App());
}
''';

/// A program that runs the `main()` of each of [_bodies] once for each kind
/// of error that `bootstrap()` throws, and sends whether each showed the
/// screen of a failed start after every error, and nothing else: no root of
/// the app, and no error that left it.
String _program() {
  final names = [
    for (var index = 0; index < _bodies.length; index++) 'main$index',
  ];
  final mains = [
    for (final (index, body) in _bodies.values.indexed)
      _mainOf(names[index], body),
  ];
  return '''
import 'dart:async';
import 'dart:isolate';

/// What bootstrap() throws.
Object? failure;

/// What main() did: 'shown' for the screen of a failed start, 'ran' for
/// the root of the app.
final events = <String>[];

Future<void> bootstrap() async => throw failure!;

void showFailedStart(Object error, StackTrace stackTrace) => events.add('shown');

void runApp(Object app) => events.add('ran');

final class App {
  const App();
}

abstract final class WidgetsFlutterBinding {
  static void ensureInitialized() {}
}

${mains.join('\n')}
Future<void> main(List<String> arguments, SendPort port) async {
  final shown = <bool>[];
  for (final main in [${names.join(', ')}]) {
    var every = true;
    for (final error in <Object>[
      StateError('state'),
      const FormatException('format'),
      TimeoutException('timeout'),
      Exception('exception'),
      'text',
    ]) {
      failure = error;
      events.clear();
      var escaped = false;
      final done = Completer<void>();
      runZonedGuarded(() async {
        try {
          await main();
        } on Object {
          escaped = true;
        }
        // The error of a bootstrap() that main() does not await comes later.
        await Future<void>.delayed(Duration.zero);
        done.complete();
      }, (error, stackTrace) => escaped = true);
      await done.future;
      every = every && !escaped && events.join(',') == 'shown';
    }
    shown.add(every);
  }
  port.send(shown);
}
''';
}

void main() {
  test(
      'app entry: main_sequence accepts a main() exactly when Dart ends '
      'every error of bootstrap() at the screen of a failed start and runs no '
      'root after it', () async {
    final port = ReceivePort();
    await Isolate.spawnUri(
      Uri.dataFromString(_program(), mimeType: 'application/dart'),
      const [],
      port.sendPort,
      onError: port.sendPort,
      onExit: port.sendPort,
    );
    final message = await port.first;
    port.close();
    expect(message, isA<List<Object?>>(), reason: 'The program failed.');
    final shown = (message! as List<Object?>).cast<bool>();

    final disagreements = <String>[];
    for (final (index, MapEntry(key: name, value: body))
        in _bodies.entries.indexed) {
      final issues = appEntryRole.checkStructure(
        StructuralRuleRequest(
          hook: const RoleHookRequest(
            data: [],
            presentRoles: {appEntryRole},
            context: testContext,
          ),
          files: {
            'lib/main.dart': DartFileIndexer.index(
              'lib/main.dart',
              _mainOf('main', body),
            ),
          },
        ),
      );
      if (issues.isEmpty != shown[index]) {
        disagreements.add(
          '$name: Dart ${shown[index] ? 'shows' : 'does not show'} the '
          'screen of a failed start after every error, but the rule reports '
          '${[for (final issue in issues) issue.message]}',
        );
      }
    }
    expect(disagreements, isEmpty);
  });
}
