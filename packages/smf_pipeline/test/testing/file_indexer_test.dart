import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';

import '../support.dart';

const _source = '''
import 'dart:async';
import 'package:flutter/widgets.dart' show StatelessWidget, Widget;
import 'package:my_app/core/di/service_locator.dart' as di hide Unused;

export 'home_state.dart' show HomeState;

@immutable
class HomeScreen extends StatelessWidget {
  const HomeScreen({@PathParam('id') required this.id, super.key, String? tab});

  factory HomeScreen.fromJson(Map<String, Object?> json) =>
      HomeScreen(id: json['id']! as int);

  final int id;

  Widget build(BuildContext context) {
    context.nav.home.details(id: 5).go();
    return const Text('home');
  }
}

mixin Loud {}

enum Mode { a, b }

extension type const Meters(double value) {
  Meters.zero() : value = 0;
}

extension Twice on int {}

extension on String {}

typedef Callback = void Function(int);

class Mixed = Object with Loud;

final appRouter = createAppRouter();

int get answer => 42;

set answer(int value) {}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await (bootstrap());
  runApp(const App());
  final cubit = di.resolve<HomeCubit>();
  final tearOff = di.resolve;
  locator<A>()..reset()..clear();
  (() => 1)();
  handlers[0]();
  callbacks.first();
  value.handler();
  print(cubit.state.value);
  unawaited(Future(() => tearOff));
}

external void noBody(void callback(int value), [int count = 1]);
''';

void main() {
  final index = DartFileIndexer.index('lib/home.dart', _source);

  test('keeps the path and reports no parse errors', () {
    expect(index.path, 'lib/home.dart');
    expect(DartFileIndexer.errorsOf(_source), isEmpty);
    expect(DartFileIndexer.errorsOf('void main( {'), isNotEmpty);
  });

  test('indexes imports and exports with their combinators', () {
    expect(
      [
        for (final import in index.imports)
          '${import.uri} ${import.prefix} ${import.show} ${import.hide}',
      ],
      [
        'dart:async null [] []',
        'package:flutter/widgets.dart null [StatelessWidget, Widget] []',
        'package:my_app/core/di/service_locator.dart di [] [Unused]',
      ],
    );
    expect(
      [
        for (final export in index.exports)
          '${export.uri} ${export.prefix} ${export.show}',
      ],
      ['home_state.dart null [HomeState]'],
    );
  });

  test(
      'indexes a conditional import or export as one of each library that it '
      'names, its own and that of each configuration in their order, with '
      'its prefix and combinators', () {
    // On Android and iOS a build takes io.dart, which holds dart.library.io.
    final conditional = DartFileIndexer.index('lib/platform.dart', '''
import 'dart:async';
import 'stub.dart'
    if (dart.library.io) 'io.dart'
    if (dart.library.js_interop) 'package:web/web.dart'
    as platform show Platform hide Other;

export 'stub.dart' if (dart.library.io) 'io.dart' show Platform;
''');

    expect(
      [
        for (final import in conditional.imports)
          '${import.uri} ${import.prefix} ${import.show} ${import.hide}',
      ],
      [
        'dart:async null [] []',
        'stub.dart platform [Platform] [Other]',
        'io.dart platform [Platform] [Other]',
        'package:web/web.dart platform [Platform] [Other]',
      ],
    );
    expect(
      [
        for (final export in conditional.exports)
          '${export.uri} ${export.prefix} ${export.show}',
      ],
      ['stub.dart null [Platform]', 'io.dart null [Platform]'],
    );
    expect(conditional.importsUri('io.dart'), isTrue);
  });

  test('indexes the top-level declarations', () {
    expect(
      [for (final d in index.declarations) '${d.name}:${d.kind.name}'],
      [
        'HomeScreen:classType',
        'Loud:mixinType',
        'Mode:enumType',
        'Meters:extensionType',
        'Twice:extension',
        'Callback:typedef',
        'Mixed:classType',
        'appRouter:variable',
        'answer:getter',
        'answer:setter',
        'main:function',
        'noBody:function',
      ],
    );
    expect(index.declaration('HomeScreen')!.annotations, ['@immutable']);
    expect(index.declaration('answer')!.type, 'int');
    expect(index.declaration('appRouter')!.type, isNull);
  });

  test('indexes functions', () {
    final main = index.declaration('main')!;
    expect(main.type, 'Future<void>');
    expect(main.isAsync, isTrue);
    final noBody = index.declaration('noBody')!;
    expect(noBody.isAsync, isFalse);
    expect(
      [for (final p in noBody.parameters) '${p.name} ${p.kind.name} ${p.type}'],
      [
        'callback requiredPositional void callback(int value)',
        'count optionalPositional int',
      ],
    );
  });

  test('a function-typed parameter has the whole parameter as its type', () {
    final listen = DartFileIndexer.index('lib/listen.dart', '''
void listen(void onData<T>(T value)?, onDone(), [int retry(int n) = once]) {}
''').declaration('listen')!;
    expect(
      [for (final p in listen.parameters) '${p.name}: ${p.type}'],
      [
        'onData: void onData<T>(T value)?',
        'onDone: onDone()',
        // Without its default value.
        'retry: int retry(int n)',
      ],
    );
  });

  test('indexes constructors and their parameters', () {
    final screen = index.declaration('HomeScreen')!;
    expect(
      [
        for (final c in screen.constructors)
          '${c.name}|${c.isConst}|${c.isFactory}',
      ],
      ['|true|false', 'fromJson|false|true'],
    );
    final parameters = screen.unnamedConstructor!.parameters;
    expect(
      [for (final p in parameters) '${p.name} ${p.kind.name} ${p.type}'],
      [
        // this.id takes the type of its field.
        'id requiredNamed int',
        'key optionalNamed null',
        'tab optionalNamed String?',
      ],
    );
    expect(parameters.first.annotations, ["@PathParam('id')"]);

    final meters = index.declaration('Meters')!;
    expect(
      [for (final c in meters.constructors) '${c.name}|${c.isConst}'],
      ['|true', 'zero|false'],
    );
    expect(meters.unnamedConstructor!.parameters.single.type, 'double');
    expect(index.declaration('Mode')!.constructors, isEmpty);
  });

  test('indexes the primary constructors of classes and enums', () {
    // Dart 3.13 lets a class or an enum declare its constructor after its
    // name, as an extension type does.
    final index = DartFileIndexer.index('lib/point.dart', '''
class const Point(final int x, [int y = 0]) {
  const Point.origin() : this(0);
}

class Line.between(this.from) {
  final Point from;
}

enum Tone(final String name) { soft('soft') }
''');

    final point = index.declaration('Point')!;
    expect(
      [for (final c in point.constructors) '${c.name}|${c.isConst}'],
      ['|true', 'origin|true'],
    );
    expect(
      [
        for (final p in point.unnamedConstructor!.parameters)
          '${p.name} ${p.kind.name} ${p.type}',
      ],
      ['x requiredPositional int', 'y optionalPositional int'],
    );
    final line = index.declaration('Line')!;
    expect(line.unnamedConstructor, isNull);
    // this.from takes the type of its field.
    expect(line.constructors.single.parameters.single.type, 'Point');
    expect(
      index.declaration('Tone')!.unnamedConstructor!.parameters.single.type,
      'String',
    );
  });

  test('indexes the members that a class declares', () {
    final shell = DartFileIndexer.index('lib/shell.dart', '''
class Shell {
  Shell(this.index);

  static const limit = 3;
  final int index;
  var first = 0, second = 1;
  late final String _label;

  int get count => 0;
  set count(int value) {}
  void select(int index) {}
  static Shell create() => Shell(0);
  bool operator ==(Object other) => false;
  external int get raw;
}
''').declaration('Shell')!;

    expect(
      [
        for (final m in shell.members)
          '${m.name} ${m.kind.name}${m.isStatic ? ' static' : ''}',
      ],
      [
        'limit field static',
        'index field',
        'first field',
        'second field',
        '_label field',
        'count getter',
        'count setter',
        'select method',
        'create method static',
        '== method',
        'raw getter',
      ],
    );
    // A method, a setter and an operator have their parameters.
    expect(
      [
        for (final m in shell.members)
          if (m.parameters.isNotEmpty)
            '${m.name} ${m.kind.name}: ${[
              for (final p in m.parameters) '${p.type} ${p.name}',
            ].join(', ')}',
      ],
      [
        'count setter: int value',
        'select method: int index',
        '== method: Object other',
      ],
    );
  });

  test('indexes the type that an extension is on, and its members', () {
    final extensions = DartFileIndexer.index('lib/extensions.dart', '''
extension AppTexts on BuildContext {
  static const fallback = 'en';

  Texts get l10n => Texts.of(this);
  set tone(String value) {}
  String shout(String text) => text.toUpperCase();
  static Texts create() => Texts();
}

extension Pairs<K, V> on Map<K, List<V>> {
  int get total => 0;
}

extension on String {
  int get size => length;
}
''');

    final texts = extensions.declaration('AppTexts')!;
    expect(texts.kind, DeclarationKind.extension);
    expect(texts.type, 'BuildContext');
    expect(
      [
        for (final m in texts.members)
          '${m.name} ${m.kind.name}${m.isStatic ? ' static' : ''}',
      ],
      [
        'fallback field static',
        'l10n getter',
        'tone setter',
        'shout method',
        'create method static',
      ],
    );
    expect(
      [
        for (final m in texts.members)
          if (m.parameters.isNotEmpty)
            '${m.name}: ${[
              for (final p in m.parameters) '${p.type} ${p.name}',
            ].join(', ')}',
      ],
      ['tone: String value', 'shout: String text'],
    );

    // The type is as written, with its type arguments.
    final pairs = extensions.declaration('Pairs')!;
    expect(pairs.type, 'Map<K, List<V>>');
    expect([for (final m in pairs.members) m.name], ['total']);
    // An extension without a name is no declaration that other code names.
    expect(
      [for (final d in extensions.declarations) d.name],
      ['AppTexts', 'Pairs'],
    );
  });

  test('a role can require an extension of the parsed code', () {
    const required = RequiredExtension(
      'AppTexts',
      path: 'lib/core/l10n/l10n.dart',
      on: 'BuildContext',
      getters: ['l10n'],
    );
    List<String> problemsOf(String code) => [
          for (final issue in required.checkIn({
            required.path: DartFileIndexer.index(required.path, code),
          }))
            issue.message,
        ];

    expect(
      problemsOf('''
extension AppTexts on BuildContext {
  Texts get l10n => Texts.of(this);
}
'''),
      isEmpty,
    );
    expect(
      problemsOf('''
extension AppTexts on State {
  Texts l10n() => Texts.of(context);
}
'''),
      [
        equals(
          'extension AppTexts in lib/core/l10n/l10n.dart must be on '
          'BuildContext, not on State.',
        ),
        equals(
          'extension AppTexts in lib/core/l10n/l10n.dart must declare the '
          'instance getter l10n.',
        ),
      ],
    );
  });

  test('an initializing formal of a field without a type has no type', () {
    final counter = DartFileIndexer.index('lib/counter.dart', '''
class Counter {
  Counter(this.count, this.step);

  var count = 0;
  final int step;
}
''').declaration('Counter')!;

    expect(
      [
        for (final p in counter.unnamedConstructor!.parameters)
          '${p.name} ${p.type}',
      ],
      ['count null', 'step int'],
    );
  });

  test('names the extension around a use, and none for an unnamed one', () {
    final extensions = DartFileIndexer.index('lib/extensions.dart', '''
extension Twice on int {
  int twice() => double(this);
}

extension on String {
  String loud() => shout(this);
}
''');

    expect(
      [
        for (final i in extensions.invocations)
          '${i.name} in ${i.enclosingDeclaration}',
      ],
      ['double in Twice', 'shout in null'],
    );
  });

  test(
      'names the method, getter, setter or operator around an invocation, '
      'and none outside the members of a declaration', () {
    final index = DartFileIndexer.index('lib/panel.dart', '''
class Panel {
  Panel() : created = stamp();

  final Object created;
  final label = describe();

  Widget build(BuildContext context) => Builder(builder: (context) => text());
  int get size => measure();
  set size(int value) => resize(value);
  static Panel create() => const Panel();

  void refresh() {
    void later() => schedule();
    later();
  }

  Panel operator -() => negate();
  Panel operator -(Panel other) => subtract(other);
}

mixin Loud {
  void shout() => print('loud');
}

enum Mode {
  on;

  Mode toggled() => flip(this);
}

extension Twice on int {
  int twice() => double(this);
}

extension on String {
  String loud() => upper(this);
}

extension type Meters(double value) {
  Meters doubled() => scale(value);
}

final panel = Panel.create();

void main() => run();
''');

    expect(
      [
        for (final i in index.invocations)
          '${i.name} in ${i.enclosingDeclaration}, ${i.enclosingMember}',
      ],
      [
        // In a constructor and in the initializer of a field.
        'stamp in Panel, null',
        'describe in Panel, null',
        // In a method, also in a closure of it.
        'Builder in Panel, build',
        'text in Panel, build',
        // A getter and its setter have one name.
        'measure in Panel, size',
        'resize in Panel, size',
        'Panel in Panel, create',
        // In a local function of a method, as the call of that function.
        'schedule in Panel, refresh',
        'later in Panel, refresh',
        // An operator has its symbol for a name, the unary one as the
        // binary one.
        'negate in Panel, -',
        'subtract in Panel, -',
        // In the members of a mixin, an enum, an extension and an
        // extension type, and of an extension without a name.
        'print in Loud, shout',
        'flip in Mode, toggled',
        'double in Twice, twice',
        'upper in null, loud',
        'scale in Meters, doubled',
        // In a top-level variable and in a top-level function.
        'create in panel, null',
        'run in main, null',
      ],
    );
    // The index lists the members of classes and of extensions only.
    for (final name in ['Loud', 'Mode', 'Meters']) {
      expect(index.declaration(name)!.members, isEmpty, reason: name);
    }
    expect(
      [for (final member in index.declaration('Twice')!.members) member.name],
      ['twice'],
    );
    expect(
      [for (final member in index.declaration('Panel')!.members) member.name],
      containsAll(['build', 'size', 'create', 'refresh', '-']),
    );
  });

  test('indexes invocations with targets, arguments and awaits', () {
    String describe(IndexedInvocation i) =>
        '${i.target}.${i.name}<${i.typeArguments.join(',')}>'
        '(${i.namedArguments.join(',')})${i.awaited ? ' awaited' : ''}'
        ' in ${i.enclosingDeclaration}';

    expect(
      index.invocations.map(describe),
      containsAllInOrder([
        'null.HomeScreen<>(id) in HomeScreen',
        'context.nav.home.details(id: 5).go<>() in HomeScreen',
        'context.nav.home.details<>(id) in HomeScreen',
        'null.Text<>() in HomeScreen',
        'null.createAppRouter<>() in appRouter',
        'WidgetsFlutterBinding.ensureInitialized<>() in main',
        'null.bootstrap<>() awaited in main',
        'null.runApp<>() in main',
        'null.App<>() in main',
        'di.resolve<HomeCubit>() in main',
        'null.locator<A>() in main',
        'locator<A>().reset<>() in main',
        'locator<A>().clear<>() in main',
        'callbacks.first<>() in main',
        'value.handler<>() in main',
      ]),
    );
    expect(
      index.invocationsOf('bootstrap', within: 'main').single.awaited,
      isTrue,
    );
    expect(index.invocationsOf('runApp', within: 'other'), isEmpty);
    final order = [
      for (final name in ['ensureInitialized', 'bootstrap', 'runApp'])
        index.invocationsOf(name).single.offset,
    ];
    expect(order, orderedEquals([...order]..sort()));
  });

  test(
      'takes an invocation as awaited also through timeout(), whose future '
      'completes with what the future of the invocation completes with, but '
      'not through another method of the future, nor as an argument', () {
    final index = DartFileIndexer.index('lib/main.dart', '''
Future<void> main() async {
  await bootstrap().timeout(limit);
  await (start()).timeout(limit).timeout(longer);
  await load().then(use);
  await clock.timeout(tick());
  final pending = later().timeout(limit);
  await pending;
}
''');

    expect(
      [
        for (final name in ['bootstrap', 'start', 'load', 'tick', 'later'])
          index.invocationsOf(name).single.awaited,
      ],
      [true, true, false, false, false],
    );
  });

  group('indexes the catch clauses around an invocation', () {
    const source = '''
Future<void> main() async {
  first();
  try {
    try {
      await bootstrap();
      final widget = Screen();
      run(() => later());
      void local() {
        alsoLater();
        try {
          inLocal();
        } catch (_) {}
      }
    } on Exception catch (error) {
      inInner(error);
    } finally {
      inFinally();
    }
  } on StateError {
    inOuter();
  } on Object catch (error, stackTrace) {
    report(error, stackTrace);
    return;
  }
  after();
}
''';
    final index = DartFileIndexer.index('lib/main.dart', source);

    /// The clauses of the one invocation of [name], each as its type and
    /// its parameters.
    List<String> clausesOf(String name) => [
          for (final clause in index.invocationsOf(name).single.caughtBy)
            '${clause.type} ${clause.exception} ${clause.stackTrace}',
        ];

    test('those of the innermost statement first, in their order', () {
      const all = [
        'Exception error null',
        'StateError null null',
        'Object error stackTrace',
      ];
      expect(clausesOf('bootstrap'), all);
      // A creation, as a call.
      expect(clausesOf('Screen'), all);
      // The call that takes the closure, but not what the closure calls.
      expect(clausesOf('run'), all);
    });

    test(
        'none outside the function or closure that holds the invocation, '
        'which may run after the statement', () {
      expect(clausesOf('later'), isEmpty);
      expect(clausesOf('alsoLater'), isEmpty);
      // A try statement in a local function is around what it calls.
      expect(clausesOf('inLocal'), ['null _ null']);
    });

    test(
        'a clause and a finally block are outside the try block of their '
        'statement', () {
      expect(clausesOf('inInner'), [
        'StateError null null',
        'Object error stackTrace',
      ]);
      expect(clausesOf('inFinally'), [
        'StateError null null',
        'Object error stackTrace',
      ]);
      expect(clausesOf('inOuter'), isEmpty);
      expect(clausesOf('report'), isEmpty);
      expect(clausesOf('first'), isEmpty);
      expect(clausesOf('after'), isEmpty);
    });

    test(
        'with the body of each clause, which tells whether it holds an '
        'invocation, and whether the clause catches every error', () {
      final clauses = index.invocationsOf('bootstrap').single.caughtBy;
      final report = index.invocationsOf('report').single;
      final inInner = index.invocationsOf('inInner').single;

      expect(
        [for (final clause in clauses) clause.holds(report.offset)],
        [false, false, true],
      );
      expect(
        [for (final clause in clauses) clause.holds(inInner.offset)],
        [true, false, false],
      );
      expect(
        [for (final clause in clauses) clause.catchesEverything],
        [false, false, true],
      );
      // A clause without on catches every error too.
      expect(
        index.invocationsOf('inLocal').single.caughtBy.single.catchesEverything,
        isTrue,
      );
      final last = clauses.last;
      expect(
        source.substring(last.offset, last.end),
        '{\n    report(error, stackTrace);\n    return;\n  }',
      );
    });

    test('none for an invocation that no try statement holds', () {
      final invocation = DartFileIndexer.index('lib/a.dart', 'final a = b();')
          .invocations
          .single;
      expect(invocation.tries, isEmpty);
      expect(invocation.caughtBy, isEmpty);
    });

    test(
        'by their statements, the innermost first, each with its finally '
        'block', () {
      final tries = index.invocationsOf('bootstrap').single.tries;
      final inFinally = index.invocationsOf('inFinally').single;
      final after = index.invocationsOf('after').single;

      expect(
        [for (final statement in tries) statement.clauses.length],
        [1, 2],
      );
      final block = tries.first.finallyBlock!;
      expect(
        source.substring(block.offset, block.end),
        '{\n      inFinally();\n    }',
      );
      expect(block.holds(inFinally.offset), isTrue);
      expect(block.holds(after.offset), isFalse);
      expect(tries.last.finallyBlock, isNull);
    });

    test(
        'whether a clause throws: with throw, rethrow or '
        'Error.throwWithStackTrace(), but not in a function or closure that '
        'it holds', () {
      List<bool> throwsOf(String clauses) => [
            for (final clause in DartFileIndexer.index('lib/main.dart', '''
Future<void> main() async {
  try {
    await bootstrap();
  }$clauses
}
''').invocationsOf('bootstrap').single.caughtBy) clause.throws,
          ];

      expect(
        throwsOf('''
 on StateError {
    rethrow;
  } on FormatException catch (error) {
    if (error.offset == null) throw StateError('no offset');
  } on TimeoutException catch (error, stackTrace) {
    Error.throwWithStackTrace(error, stackTrace);
  } on Exception {
    run(() => throw StateError('later'));
    void local() {
      throw StateError('later');
    }
  } on ArgumentError catch (error, stackTrace) {
    run(() => Error.throwWithStackTrace(error, stackTrace));
    log.throwWithStackTrace(error, stackTrace);
    throwWithStackTrace(error, stackTrace);
  } catch (_) {
    return;
  }'''),
        [true, true, true, false, false, false],
      );
    });
  });

  test('indexes named constructors called with const or new', () {
    final index = DartFileIndexer.index('lib/a.dart', '''
import 'package:flutter/widgets.dart' as w;

final a = const Duration.zero();
final b = new w.EdgeInsets.all(8);
final c = const w.Text('c');
final d = const Box<int>.empty();
''');

    // Without the types resolved, `Duration.zero` may be a type of the
    // import prefix Duration, which type arguments tell apart.
    expect(
      [for (final i in index.invocations) '${i.target}.${i.name}'],
      ['Duration.zero', 'w.EdgeInsets.all', 'w.Text', 'Box.empty'],
    );
  });

  test('doc comments and annotations are not uses', () {
    final index = DartFileIndexer.index('lib/a.dart', '''
import 'package:my_app/core/di/service_locator.dart';

/// Registers what [resolve] returns; see [context.nav.settings].
@Target({TargetKind.classType})
@Deprecated(createAnalyticsService)
class A {}
''');

    expect(index.references, isEmpty);
    expect(index.memberAccesses, isEmpty);
    expect(index.invocations, isEmpty);
    expect(index.declaration('A')!.annotations, [
      '@Target({TargetKind.classType})',
      '@Deprecated(createAnalyticsService)',
    ]);
  });

  test(
      'indexes the types that code names, with their prefixes: in patterns, '
      'type tests and casts, declarations and type arguments, but not the '
      'class of a constructor that it calls', () {
    const source = '''
import 'answers.dart';
import 'other.dart' as other;

/// Tells [Missing] apart.
@Annotated(Wrong)
final class Reader extends Base<Item> implements other.Marker {
  final Answer<String>? last;

  String read(Object? answer, List<other.Item> items) {
    if (answer is ShowNothing) return 'nothing';
    final shown = answer as other.Shown<String>?;
    final made = const Made<Part>();
    final built = other.Built();
    return switch (answer) {
      ClosePages(:final pages) => 'close',
      other.ShowOver<String>(flow: Set<String> _) => 'over',
      final Kept kept => 'kept',
      _ => 'none',
    };
  }
}

Future<void> top(Item item) async {}

final Map<String, Answer<int>> answers = {};
''';
    final index = DartFileIndexer.index('lib/a.dart', source);

    expect(
      [
        for (final type in index.typeNames)
          [
            if (type.prefix case final prefix?) '$prefix.',
            type.name,
            if (type.enclosingDeclaration case final within?) ' in $within',
          ].join(),
      ],
      [
        'Base in Reader',
        'Item in Reader',
        'other.Marker in Reader',
        'Answer in Reader',
        'String in Reader',
        'String in Reader',
        'Object in Reader',
        'List in Reader',
        'other.Item in Reader',
        'ShowNothing in Reader',
        'other.Shown in Reader',
        'String in Reader',
        // The class of `const Made<Part>()` is an invocation, and its type
        // argument is a type that the code names. Without the types
        // resolved, `other.Built()` is the call of a method.
        'Part in Reader',
        'ClosePages in Reader',
        'other.ShowOver in Reader',
        'String in Reader',
        'Set in Reader',
        'String in Reader',
        'Kept in Reader',
        'Future in top',
        'void in top',
        'Item in top',
        // The type of a top-level variable is in none of its variables.
        'Map',
        'String',
        'Answer',
        'int',
      ],
    );
    expect(
      [for (final call in index.invocations) call.name],
      ['Made', 'Built'],
    );
    // A type is no reference, and a name in a comment or an annotation is
    // no type that the code names. The prefix of `other.Built()` is the
    // target of that call.
    expect(
      [for (final reference in index.references) reference.name],
      ['answer', 'answer', 'other', 'answer'],
    );
    final close = index.typeNames.singleWhere(
      (type) => type.name == 'ClosePages',
    );
    expect(close.offset, source.indexOf('ClosePages(:final pages)'));
  });

  test('parse returns the index and the errors at once', () {
    final result = DartFileIndexer.parse('lib/b.dart', 'void f( {');

    expect(result.index.path, 'lib/b.dart');
    expect(result.index.declaration('f'), isNotNull);
    expect(result.errors, isNotEmpty);
  });

  test('indexes references and member accesses', () {
    expect(
      [for (final r in index.references) r.name],
      [
        'json',
        'context',
        'WidgetsFlutterBinding',
        'di',
        'di',
        'handlers',
        'callbacks',
        'value',
        'cubit',
        'tearOff',
      ],
    );
    expect(
      [for (final a in index.memberAccesses) '${a.target}.${a.name}'],
      containsAll([
        'context.nav',
        'context.nav.home',
        'di.resolve',
        'cubit.state',
        'cubit.state.value',
      ]),
    );
    expect(index.uses('resolve'), isTrue);
    expect(index.uses('nav'), isTrue);
    expect(index.uses('missing'), isFalse);
    expect(index.importsUri('dart:async'), isTrue);
  });

  group('runs the structural rules of the roles on parsed code', () {
    List<SmfIssue> appEntryIssues(
      Map<String, String> files, {
      Map<String, ContributionOrigin> owners = const {},
      List<ModuleDescriptor> modules = const [],
    }) =>
        appEntryRole.checkStructure(
          StructuralRuleRequest(
            hook: const RoleHookRequest(
              data: [],
              presentRoles: {appEntryRole},
              context: testContext,
            ),
            files: {
              for (final MapEntry(key: path, value: text) in files.entries)
                path: DartFileIndexer.index(path, text),
            },
            owners: owners,
            modules: modules,
          ),
        );

    test('app entry: a valid main and bootstrap pass', () {
      expect(
        appEntryIssues({
          'lib/main.dart': '''
import 'package:flutter/widgets.dart';
import 'package:my_app/bootstrap.dart';
import 'package:my_app/core/app/failed_start.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await bootstrap();
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }
  runApp(const App());
}
''',
          'lib/bootstrap.dart': '''
import 'package:flutter/foundation.dart';

Future<void> bootstrap() async {}
''',
        }),
        isEmpty,
      );
    });

    test(
        'app entry: main() catches every error of bootstrap() and shows the '
        'screen of a failed start in the clause', () {
      List<String> problemsOf(String body) => [
            for (final issue in appEntryIssues({
              'lib/main.dart': '''
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
$body
}
''',
            }))
              issue.message,
          ];
      const notCaught = 'main() does not catch every error of bootstrap(): '
          'await it in a try statement with a clause such as "on Object '
          'catch (error, stackTrace)".';
      const notShown = 'main() does not call showFailedStart() in the clause '
          'that catches the errors of bootstrap().';

      // As main() was before the screen of a failed start.
      expect(
        problemsOf('  await bootstrap();\n  runApp(const App());'),
        [notCaught],
      );
      expect(
        problemsOf('''
  try {
    await bootstrap();
  } on Exception catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }
  runApp(const App());'''),
        [notCaught],
      );
      expect(
        problemsOf('''
  try {
    await bootstrap();
  } catch (error) {
    return;
  }
  showFailedStart(error, StackTrace.current);
  runApp(const App());'''),
        [notShown],
      );
      // A closure in the try block runs when it is called.
      expect(
        problemsOf('''
  try {
    await Future(() async => await bootstrap());
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }
  runApp(const App());'''),
        [notCaught],
      );
      // runApp() in the try block, or after the statement.
      for (final body in [
        '''
  try {
    await bootstrap();
    runApp(const App());
  } catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
  }''',
        '''
  try {
    await bootstrap();
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }
  runApp(const App());''',
      ]) {
        expect(problemsOf(body), isEmpty, reason: body);
      }
      // Only in the clause.
      expect(
        problemsOf('''
  try {
    await bootstrap();
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    runApp(const App());
  }'''),
        [contains('runApp() in a clause that catches the errors')],
      );
    });

    test(
        'app entry: no clause and no finally block around bootstrap() keeps '
        'the app on the splash screen or runs its root over the screen of a '
        'failed start', () {
      List<String> problemsOf(String body) => [
            for (final issue in appEntryIssues({
              'lib/main.dart': '''
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
$body
}
''',
            }))
              issue.message,
          ];

      // An exception of a plugin, such as one of Firebase, never reaches the
      // clause that shows the screen of a failed start.
      expect(
        problemsOf('''
  try {
    await bootstrap();
  } on Exception {
    return;
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }
  runApp(const App());'''),
        [
          equals(
            'main() catches the errors of bootstrap() of the type Exception '
            'in a clause that neither calls showFailedStart() nor throws, so '
            'after such an error the app stays on the splash screen of the '
            'system.',
          ),
        ],
      );
      // A clause that shows the screen itself is fine, and so is one that
      // throws in a try statement around which a clause that catches every
      // error shows it.
      expect(
        problemsOf('''
  try {
    try {
      await bootstrap();
    } on TimeoutException {
      rethrow;
    } on StateError catch (error, stackTrace) {
      Error.throwWithStackTrace(error, stackTrace);
    } on FormatException catch (error, stackTrace) {
      showFailedStart(error, stackTrace);
      return;
    }
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }
  runApp(const App());'''),
        isEmpty,
      );
      // What a clause throws skips the clauses after it in its own try
      // statement, so a StateError of a plugin leaves main(), and the app
      // stays on the splash screen: with rethrow, throw or
      // Error.throwWithStackTrace().
      for (final body in [
        'rethrow;',
        'throw StateError(error.message);',
        'Error.throwWithStackTrace(error, stackTrace);',
      ]) {
        expect(
          problemsOf('''
  try {
    await bootstrap();
  } on StateError catch (error, stackTrace) {
    $body
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }
  runApp(const App());'''),
          [
            equals(
              'main() throws in a clause that catches the errors of '
              'bootstrap() of the type StateError, and no clause that catches '
              'every error gets what it throws, so after such an error the app '
              'stays on the splash screen of the system.',
            ),
          ],
          reason: body,
        );
      }
      // A timeout of bootstrap(), whose TimeoutException the clause shows
      // too, awaits bootstrap().
      expect(
        problemsOf('''
  try {
    await bootstrap().timeout(const Duration(seconds: 30));
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    return;
  }
  runApp(const App());'''),
        isEmpty,
      );
      // runApp() next to showFailedStart(), or in a finally block, runs the
      // root of the app over the screen.
      expect(
        problemsOf('''
  try {
    await bootstrap();
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
    runApp(const App());
    return;
  }
  runApp(const App());'''),
        [contains('runApp() in a clause that catches the errors')],
      );
      expect(
        problemsOf('''
  try {
    await bootstrap();
  } on Object catch (error, stackTrace) {
    showFailedStart(error, stackTrace);
  } finally {
    runApp(const App());
  }'''),
        [contains('runApp() in the finally block')],
      );
    });

    test('app entry: order, await and design libraries are checked', () {
      final issues = appEntryIssues({
        'lib/main.dart': '''
Future<void> main() async {
  runApp(const App());
  bootstrap();
  WidgetsFlutterBinding.ensureInitialized();
}
''',
        'lib/bootstrap.dart': '''
import 'package:flutter/material.dart';

Future<void> bootstrap() async {}
''',
      });

      expect(
        [for (final issue in issues) issue.message],
        [
          contains('imports package:flutter/material.dart'),
          'main() does not await bootstrap().',
          contains('in this order'),
        ],
      );
    });

    test('app entry: the root is a MaterialApp, with or without const', () {
      const provider = ModuleOrigin(ModuleId('scaffold'));
      List<SmfIssue> issuesOf(String root) => appEntryIssues(
            {
              'lib/app.dart': '''
import 'package:flutter/material.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => $root(title: 'My App');
}
''',
            },
            owners: const {'lib/app.dart': provider},
            modules: [scaffold().descriptor],
          );

      for (final root in [
        'MaterialApp',
        'const MaterialApp',
        'MaterialApp.router',
        'const MaterialApp.router',
      ]) {
        expect(issuesOf(root), isEmpty, reason: root);
      }
      for (final root in ['CupertinoApp', 'CupertinoApp.router']) {
        final issues = issuesOf(root);
        expect(
          issues.map((issue) => issue.message),
          [contains('must be a MaterialApp')],
          reason: root,
        );
        expect(issues.single.origin, provider, reason: root);
      }
    });

    test(
        'app entry: every MaterialApp of the provider is created in a method '
        'build(BuildContext context) of a class', () {
      const provider = ModuleOrigin(ModuleId('scaffold'));
      String outside(String path) =>
          '$path creates a MaterialApp outside a method build(BuildContext '
          'context) of a class. Every MaterialApp that the provider creates '
          'in lib/ counts, since each may be the root of the app, whose '
          'arguments from the modules read the context of such a build.';
      List<SmfIssue> issuesOf(String app) => appEntryIssues(
            {'lib/app.dart': "import 'package:flutter/material.dart';\n\n$app"},
            owners: const {'lib/app.dart': provider},
            modules: [scaffold().descriptor],
          );

      for (final app in [
        // In the build() of a widget.
        '''
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(title: 'My App');
}
''',
        // In a closure of it, whose own context rebuilds too.
        '''
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return Builder(builder: (context) => const MaterialApp(title: 'My App'));
  }
}
''',
        // In the build() of the state of a widget.
        '''
class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  Widget build(BuildContext context) => MaterialApp(title: 'My App');
}
''',
      ]) {
        expect(issuesOf(app), isEmpty, reason: app);
      }

      for (final app in [
        // In another method of the widget, which has no context.
        '''
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => _root();

  Widget _root() => MaterialApp(title: 'My App');
}
''',
        // In a helper that build() calls with its context: the rule asks
        // for the build itself.
        '''
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => _root(context);

  Widget _root(BuildContext context) => MaterialApp(title: 'My App');
}
''',
        // In a function, a variable or a field, outside any widget.
        "Widget createApp() => MaterialApp(title: 'My App');\n",
        "final app = MaterialApp.router(title: 'My App');\n",
        '''
class App {
  final root = const MaterialApp(title: 'My App');
}
''',
        // In a build() whose context has another name, or none.
        '''
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext ctx) => MaterialApp(title: 'My App');
}
''',
        '''
class App {
  Widget build() => MaterialApp(title: 'My App');
}
''',
        // In a build() whose context is a named parameter.
        '''
class App {
  Widget build({required BuildContext context}) =>
      MaterialApp(title: 'My App');
}
''',
        // In a getter or a setter named build, which is no method.
        '''
class App {
  Widget get build => MaterialApp(title: 'My App');

  set build(BuildContext context) {}
}
''',
        '''
class App {
  set build(BuildContext context) {
    runApp(MaterialApp(title: 'My App'));
  }
}
''',
        // In such a build(), next to the build(BuildContext context) of
        // another class of the file.
        '''
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => const _Root().build();
}

class _Root {
  const _Root();

  Widget build() => MaterialApp(title: 'My App');
}
''',
        // In a function, next to the root in the build() of a widget: every
        // MaterialApp of the provider counts.
        '''
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(title: 'My App');
}

Widget preview() => MaterialApp(title: 'Preview');
''',
      ]) {
        final issues = issuesOf(app);
        expect(
          issues.map((issue) => issue.message),
          [outside('lib/app.dart')],
          reason: app,
        );
        expect(issues.single.origin, provider, reason: app);
        expect(issues.single.path, 'lib/app.dart', reason: app);
      }

      // A MaterialApp in another file of the provider in lib/ counts too,
      // such as one for the tests of the app, and one outside lib/ does not.
      const pumpApp = "Widget pumpApp() => MaterialApp(title: 'Test');\n";
      final issues = appEntryIssues(
        {
          'lib/app.dart': '''
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(title: 'My App');
}
''',
          'lib/testing/pump_app.dart': pumpApp,
          'test/pump_app.dart': pumpApp,
        },
        owners: const {
          'lib/app.dart': provider,
          'lib/testing/pump_app.dart': provider,
          'test/pump_app.dart': provider,
        },
        modules: [scaffold().descriptor],
      );
      expect(
        issues.map((issue) => issue.message),
        [outside('lib/testing/pump_app.dart')],
      );
    });

    test('app entry: the required symbols are checked', () {
      final files = {
        'lib/main.dart': DartFileIndexer.index(
          'lib/main.dart',
          'Future<void> main() async {}',
        ),
        'lib/bootstrap.dart': DartFileIndexer.index(
          'lib/bootstrap.dart',
          'void bootstrap() {}',
        ),
      };

      expect(
        [
          for (final issue in appEntryRole.interface.checkSymbols(
            files,
            const RoleHookRequest(
              data: [],
              presentRoles: {appEntryRole},
              context: testContext,
            ),
          ))
            issue.message,
        ],
        [
          contains('must return Future<void>'),
          contains('is missing'),
          // The file of the screen of a failed start, with its function and
          // its class.
          contains('is missing'),
          contains('is missing'),
        ],
      );
    });

    test('layout: the app shell keeps public what code of the role reads', () {
      List<String> problemsOf(String shell) => [
            for (final issue in LayoutRole.appShell.checkIn({
              LayoutRole.appShellFile:
                  DartFileIndexer.index(LayoutRole.appShellFile, shell),
            }))
              issue.message,
          ];

      // Public fields, as the shell of bottom_tabs has.
      expect(
        problemsOf('''
class AppShell extends StatelessWidget {
  const AppShell({
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
    required this.body,
    super.key,
  });

  final List<Destination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final Widget body;
}
'''),
        isEmpty,
      );
      // Getters of private fields. The body, which the shell only shows,
      // may stay private.
      expect(
        problemsOf('''
class AppShell extends StatelessWidget {
  const AppShell({
    required List<Destination> destinations,
    required int currentIndex,
    required ValueChanged<int> onSelect,
    required Widget body,
    super.key,
  })  : _destinations = destinations,
        _currentIndex = currentIndex,
        _onSelect = onSelect,
        _body = body;

  final List<Destination> _destinations;
  final int _currentIndex;
  final ValueChanged<int> _onSelect;
  final Widget _body;

  List<Destination> get destinations => _destinations;
  int get currentIndex => _currentIndex;
  ValueChanged<int> get onSelect => _onSelect;
}
'''),
        isEmpty,
      );
      // Private fields alone, which code outside the library cannot read,
      // although the constructor takes what the router passes.
      const prefix = 'class AppShell in lib/core/layout/app_shell.dart must';
      expect(
        problemsOf('''
class AppShell extends StatelessWidget {
  const AppShell({
    required List<Destination> destinations,
    required int currentIndex,
    required ValueChanged<int> onSelect,
    required Widget body,
    super.key,
  })  : _destinations = destinations,
        _currentIndex = currentIndex,
        _onSelect = onSelect,
        _body = body;

  final List<Destination> _destinations;
  final int _currentIndex;
  final ValueChanged<int> _onSelect;
  final Widget _body;
}
'''),
        [
          for (final getter in ['destinations', 'currentIndex', 'onSelect'])
            '$prefix declare the public instance field or getter $getter.',
        ],
      );
    });

    test('DI: only composition files resolve services', () {
      const home = ModuleOrigin(ModuleId('home'));
      const infra = ModuleOrigin(ModuleId('infra'));
      final issues = diRole.checkStructure(
        StructuralRuleRequest(
          hook: const RoleHookRequest(
            data: [],
            presentRoles: {diRole},
            context: testContext,
          ),
          files: {
            'lib/features/home/home_composition.dart': DartFileIndexer.index(
              'lib/features/home/home_composition.dart',
              '''
import 'package:my_app/core/di/service_locator.dart' as di;

HomeCubit createHomeCubit() => HomeCubit(di.resolve<AnalyticsService>());
''',
            ),
            'lib/core/infra/infra.dart': DartFileIndexer.index(
              'lib/core/infra/infra.dart',
              '''
import '../di/service_locator.dart';

final service = serviceLocator.resolve<Thing>();
''',
            ),
          },
          owners: {
            'lib/features/home/home_composition.dart': home,
            'lib/core/infra/infra.dart': infra,
          },
          modules: [
            TestModule('home', kind: ModuleKinds.feature, requires: {diRole})
                .descriptor,
            TestModule('infra', kind: ModuleKinds.infrastructure).descriptor,
          ],
        ),
      );

      expect(issues.single.origin, infra);
      expect(issues.single.path, 'lib/core/infra/infra.dart');
    });

    test(
        'a library that a configuration of a conditional import names is '
        'one that the file imports, for the helpers of the rules and for a '
        'rule that reads the imports itself', () {
      // The configuration is what a build for Android or iOS takes.
      const infra = ModuleOrigin(ModuleId('infra'));
      final resolving = diRole.checkStructure(
        StructuralRuleRequest(
          hook: const RoleHookRequest(
            data: [],
            presentRoles: {diRole},
            context: testContext,
          ),
          files: {
            'lib/core/infra/infra.dart': DartFileIndexer.index(
              'lib/core/infra/infra.dart',
              '''
import 'locator_stub.dart' if (dart.library.io) '../di/service_locator.dart';

final service = serviceLocator.resolve<Thing>();
''',
            ),
          },
          owners: {'lib/core/infra/infra.dart': infra},
          modules: [
            TestModule('infra', kind: ModuleKinds.infrastructure).descriptor,
          ],
        ),
      );
      expect(
        [for (final issue in resolving) '${issue.origin}: ${issue.message}'],
        [
          equals(
            'infra: lib/core/infra/infra.dart resolves services, but only the '
            'composition file of a feature may.',
          ),
        ],
      );

      expect(
        [
          for (final issue in appEntryIssues({
            'lib/bootstrap.dart': '''
import 'package:flutter/foundation.dart'
    if (dart.library.io) 'package:flutter/material.dart';

Future<void> bootstrap() async {}
''',
          }))
            issue.message,
        ],
        [
          equals(
            'lib/bootstrap.dart imports package:flutter/material.dart, but '
            'start-up code must not depend on a design library.',
          ),
        ],
      );
    });
  });
}
