import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  final nav = TestRole<NoDsl>('nav');
  final shell = TestRole<NoDsl>('shell', requires: {nav});
  final tracking = TestRole<NoDsl>(
    'tracking',
    cardinality: RoleCardinality.many,
  );
  final registry = ModuleRegistry([
    scaffold(),
    TestModule('home', requires: {nav}),
    TestModule('about'),
    TestModule(
      'firebase',
      kind: const ModuleKind(id: 'infra', label: 'Infrastructure'),
    ),
    TestModule('go', providers: [RoleProvider.plain(nav)]),
    TestModule('auto', providers: [RoleProvider.plain(nav)]),
    TestModule('tabs', providers: [RoleProvider.plain(shell)]),
    TestModule('a1', providers: [RoleProvider.plain(tracking)]),
    TestModule('a2', providers: [RoleProvider.plain(tracking)]),
  ]);

  List<String> ids(Selection selection) =>
      selection.requested.map((id) => id.value).toList();

  group('without a terminal', () {
    test('needs the app name', () {
      final host = FakeHost();

      expect(
        select(const CreateRequest(), registry, host.environment()),
        throwsA(isA<SmfUsageException>()),
      );
    });

    test('takes the modules of -m and the default organization', () async {
      final host = FakeHost();
      final selection = await select(
        const CreateRequest(
          appName: 'My App',
          modules: [ModuleId('home'), ModuleId('go')],
        ),
        registry,
        host.environment(),
      );

      expect(selection.appName, 'My App');
      expect(selection.org, 'com.example');
      expect(ids(selection), ['home', 'go']);
      expect(selection.declined, isEmpty);
      expect(selection.target.path, '/work/my_app');
      expect(selection.target.replaceExisting, isFalse);
      expect(selection.target.conflict, isFalse);
    });

    test('without -m asks for no modules', () async {
      final host = FakeHost();
      final selection = await select(
        const CreateRequest(appName: 'app', org: 'org.acme'),
        registry,
        host.environment(),
      );

      expect(selection.requested, isEmpty);
      expect(selection.org, 'org.acme');
      expect(host.logger.infos.single, contains('No modules were given'));
    });

    test('rejects unknown modules with a suggestion', () {
      expect(
        select(
          const CreateRequest(appName: 'app', modules: [ModuleId('hme')]),
          registry,
          FakeHost().environment(),
        ),
        throwsA(
          isA<SmfUsageException>().having(
            (e) => e.message,
            'message',
            allOf(contains('Did you mean home?'), contains('Modules: ')),
          ),
        ),
      );
      expect(
        select(
          const CreateRequest(appName: 'app', modules: [ModuleId('abot')]),
          registry,
          FakeHost().environment(),
        ),
        throwsA(
          isA<SmfUsageException>().having(
            (e) => e.message,
            'message',
            contains('Did you mean about?'),
          ),
        ),
      );
      expect(
        select(
          const CreateRequest(appName: 'app', modules: [ModuleId('zzzzzz')]),
          registry,
          FakeHost().environment(),
        ),
        throwsA(
          isA<SmfUsageException>().having(
            (e) => e.message,
            'message',
            isNot(contains('Did you mean')),
          ),
        ),
      );
    });

    test('suggests the closest of several similar modules', () {
      final similar = ModuleRegistry([
        scaffold(),
        TestModule('homes'),
        TestModule('home'),
      ]);

      expect(
        select(
          const CreateRequest(appName: 'app', modules: [ModuleId('hom')]),
          similar,
          FakeHost().environment(),
        ),
        throwsA(
          isA<SmfUsageException>().having(
            (e) => e.message,
            'message',
            contains('Did you mean home?'),
          ),
        ),
      );
    });

    test('rejects an invalid organization', () {
      expect(
        select(
          const CreateRequest(appName: 'app', org: '1.2'),
          registry,
          FakeHost().environment(),
        ),
        throwsA(isA<SmfUsageException>()),
      );
    });
  });

  group('the target directory', () {
    Future<TargetDecision> decide(
      FakeHost host, {
      OnConflict onConflict = OnConflict.prompt,
      bool explain = false,
      bool interactive = false,
    }) async =>
        (await select(
          CreateRequest(
            appName: 'app',
            org: 'com.example',
            outputDirectory: 'out',
            onConflict: onConflict,
            explain: explain,
            modules: const [],
          ),
          registry,
          host.environment(interactive: interactive),
        ))
            .target;

    FakeHost withExisting() {
      final host = FakeHost();
      host.fileSystem
          .file('/work/out/app/lib/main.dart')
          .createSync(recursive: true);
      return host;
    }

    test('an empty directory is no conflict', () async {
      final host = FakeHost();
      host.fileSystem.directory('/work/out/app').createSync(recursive: true);

      final target = await decide(host);

      expect(target.path, '/work/out/app');
      expect(target.conflict, isFalse);
    });

    test('a file is in the way', () async {
      final host = FakeHost();
      host.fileSystem.file('/work/out/app').createSync(recursive: true);
      await expectLater(
        decide(host),
        throwsA(
          isA<SmfUsageException>().having(
            (e) => e.message,
            'message',
            'Cannot create the app at /work/out/app, because a file is there.',
          ),
        ),
      );

      final above = FakeHost();
      above.fileSystem.file('/work/out').createSync(recursive: true);
      await expectLater(
        decide(above),
        throwsA(
          isA<SmfUsageException>().having(
            (e) => e.message,
            'message',
            'Cannot create the app at /work/out/app, because /work/out is a '
                'file.',
          ),
        ),
      );
    });

    test('--explain only reports the conflict', () async {
      final target = await decide(withExisting(), explain: true);

      expect(target.conflict, isTrue);
      expect(target.replaceExisting, isFalse);
    });

    test('replace replaces it after generation', () async {
      final host = withExisting();
      final target = await decide(host, onConflict: OnConflict.replace);

      expect(target.path, '/work/out/app');
      expect(target.replaceExisting, isTrue);
      expect(host.logger.warnings.single, contains('will be replaced'));
      expect(
        host.fileSystem.file('/work/out/app/lib/main.dart').existsSync(),
        isTrue,
      );
    });

    test('copy picks a free directory next to it', () async {
      final host = withExisting();
      expect(
        (await decide(host, onConflict: OnConflict.copy)).path,
        '/work/out/app copy',
      );
      host.fileSystem.directory('/work/out/app copy').createSync();
      host.fileSystem.file('/work/out/app copy 2').createSync();
      expect(
        (await decide(host, onConflict: OnConflict.copy)).path,
        '/work/out/app copy 3',
      );
    });

    test('cancel stops generation', () {
      expect(
        decide(withExisting(), onConflict: OnConflict.cancel),
        throwsA(isA<GenerationFailedException>()),
      );
    });

    test('prompt needs a terminal', () {
      expect(
        decide(withExisting()),
        throwsA(
          isA<SmfUsageException>().having(
            (e) => e.message,
            'message',
            contains('--on-conflict'),
          ),
        ),
      );
    });

    test('prompt asks the user', () async {
      final replace = FakeHost(answers: ['Replace']);
      replace.fileSystem.file('/work/out/app/a').createSync(recursive: true);

      final target = await decide(replace, interactive: true);

      expect(target.replaceExisting, isTrue);
      expect(replace.prompter.asked.single.shown, [
        'Keep it and create the app next to it',
        'Replace it with the new app',
        'Cancel',
      ]);

      // The default keeps the directory.
      final keep = FakeHost(answers: [null]);
      keep.fileSystem.file('/work/out/app/a').createSync(recursive: true);
      expect(
        (await decide(keep, interactive: true)).path,
        '/work/out/app copy',
      );

      // Cancel is the user's, as Ctrl-C is.
      final cancel = FakeHost(answers: ['Cancel']);
      cancel.fileSystem.file('/work/out/app/a').createSync(recursive: true);
      expect(
        decide(cancel, interactive: true),
        throwsA(isA<SmfCancelledException>()),
      );
    });
  });

  group('a directory of the app that the file system refuses', () {
    // The move of stage 10 makes a directory in the parent of the app, after
    // the directories that are missing down to it, so the nearest directory
    // that exists at or above that parent has to take a new one; and stage 1
    // has to read what is at the place of the app. Either stops the run at
    // stage 1 as a usage error that names the place, before any question,
    // in --explain too.
    bool under(String root, String path) =>
        path == root || path.startsWith('$root/');

    final cases = <String, (FaultyFileSystem Function(FakeHost), String)>{
      'a read-only parent': (
        (host) {
          host.fileSystem.directory('/work/out').createSync();
          return FaultyFileSystem(
            host.fileSystem,
            readOnly: (path) => under('/work/out', path),
          );
        },
        'Cannot create the app at /work/out/app, because /work/out cannot be '
            'written: Read-only file system.',
      ),
      'a missing parent below a read-only directory': (
        (host) => FaultyFileSystem(
              host.fileSystem,
              readOnly: (path) => under('/work', path),
            ),
        'Cannot create the app at /work/out/app, because /work cannot be '
            'written: Read-only file system.',
      ),
      'an empty directory in a read-only parent': (
        (host) {
          host.fileSystem.directory('/work/out/app').createSync(
                recursive: true,
              );
          return FaultyFileSystem(
            host.fileSystem,
            readOnly: (path) => under('/work/out', path),
          );
        },
        'Cannot create the app at /work/out/app, because /work/out cannot be '
            'written: Read-only file system.',
      ),
      'a directory with files in a read-only parent': (
        (host) {
          host.fileSystem
              .file('/work/out/app/lib/main.dart')
              .createSync(recursive: true);
          return FaultyFileSystem(
            host.fileSystem,
            readOnly: (path) => under('/work/out', path),
          );
        },
        'Cannot create the app at /work/out/app, because /work/out cannot be '
            'written: Read-only file system.',
      ),
      'a directory that cannot be read': (
        (host) {
          host.fileSystem
              .file('/work/out/app/lib/main.dart')
              .createSync(recursive: true);
          return FaultyFileSystem(
            host.fileSystem,
            unreadable: {'/work/out/app'}.contains,
          );
        },
        'Cannot create the app at /work/out/app, because SMF cannot read it: '
            'Permission denied.',
      ),
      'a parent that cannot be read': (
        (host) {
          host.fileSystem.directory('/work/out').createSync();
          return FaultyFileSystem(
            host.fileSystem,
            unreadable: {'/work/out'}.contains,
          );
        },
        'Cannot create the app at /work/out/app, because SMF cannot read it: '
            'Permission denied.',
      ),
    };

    for (final MapEntry(key: name, value: (fault, message)) in cases.entries) {
      test('stops at $name, whatever would be decided about the directory',
          () async {
        for (final (onConflict, explain, interactive) in [
          (OnConflict.prompt, false, false),
          (OnConflict.prompt, false, true),
          (OnConflict.replace, false, false),
          (OnConflict.copy, false, false),
          (OnConflict.prompt, true, false),
        ]) {
          // A question would fail: the prompter has no answer.
          final host = FakeHost(terminal: interactive);
          host.hostFileSystem = fault(host);

          await expectLater(
            select(
              CreateRequest(
                appName: 'app',
                org: 'com.example',
                outputDirectory: 'out',
                onConflict: onConflict,
                explain: explain,
                modules: const [],
              ),
              registry,
              host.environment(interactive: interactive),
            ),
            throwsA(
              isA<SmfUsageException>().having(
                (e) => e.message,
                'message',
                message,
              ),
            ),
            reason: '$onConflict, explain: $explain, interactive: '
                '$interactive',
          );
          expect(host.prompter.asked, isEmpty);
        }
      });
    }

    test('leaves nothing of the check in the directory', () async {
      final host = FakeHost();
      host.fileSystem.directory('/work/out').createSync();

      await select(
        const CreateRequest(
          appName: 'app',
          outputDirectory: 'out',
          modules: [],
        ),
        registry,
        host.environment(),
      );

      expect(host.fileSystem.directory('/work/out').listSync(), isEmpty);
    });

    test('a check that cannot be cleaned up only warns', () async {
      final host = FakeHost();
      host.fileSystem.directory('/work/out').createSync();
      host.hostFileSystem = FaultyFileSystem(
        host.fileSystem,
        noDelete: (path) => path.startsWith('/work/out/.smf-probe-'),
      );

      final selection = await select(
        const CreateRequest(
          appName: 'app',
          outputDirectory: 'out',
          modules: [],
        ),
        registry,
        host.environment(),
      );

      expect(selection.target.path, '/work/out/app');
      final [probe] = host.fileSystem.directory('/work/out').listSync();
      expect(
        host.logger.warnings.single,
        'SMF could not delete ${probe.path}, which it made to see that '
        '/work/out can be written: Permission denied.',
      );
    });
  });

  group('in a terminal', () {
    Future<(Selection, FakeHost)> run(List<Object?> answers) async {
      final host = FakeHost(answers: answers, terminal: true);
      final selection = await select(
        const CreateRequest(),
        registry,
        host.environment(),
      );
      expect(host.prompter.done, isTrue);
      return (selection, host);
    }

    test('asks again for a name or organization that cannot work', () async {
      final (selection, host) = await run([
        'class',
        'Good App',
        'com.1up',
        'com.acme',
        <String>[],
        <String>[],
        'None',
        'None',
        <String>[],
      ]);

      expect(selection.appName, 'Good App');
      expect(selection.org, 'com.acme');
      expect(host.logger.warnings, [
        contains('must start with a letter'),
        contains('every part must start with a letter'),
      ]);
    });

    test('checks -m before asking anything', () {
      final host = FakeHost(terminal: true);

      expect(
        select(
          const CreateRequest(modules: [ModuleId('nope')]),
          registry,
          host.environment(),
        ),
        throwsA(isA<SmfUsageException>()),
      );
      expect(host.prompter.asked, isEmpty);
    });

    test('asks for everything', () async {
      final (selection, host) = await run([
        'Cool App', // name
        null, // organization: the default
        ['home'], // plain modules
        ['firebase'], // infrastructure
        'tabs', // shell
        'go', // nav, required by home and the shell
        ['a1'], // tracking
      ]);

      expect(selection.appName, 'Cool App');
      expect(selection.org, 'com.example');
      expect(selection.target.path, '/work/cool_app');
      // The resolver adds the scaffold, which nobody was asked about.
      expect(ids(selection), ['home', 'firebase', 'tabs', 'go', 'a1']);
      expect(selection.declined, isEmpty);

      final asked = host.prompter.asked;
      expect(asked.map((p) => p.kind), [
        'input',
        'input',
        'multiSelect',
        'multiSelect',
        'select',
        'select',
        'multiSelect',
      ]);
      expect(asked[2].message, startsWith('Plain modules'));
      expect(asked[2].shown, [
        'home — The module home',
        'about — The module about',
      ]);
      expect(asked[3].message, startsWith('Infrastructure'));
      expect(asked[4].shown, contains('None'));
      expect(asked[5].shown, isNot(contains('None')));
      expect(
        asked[5].message,
        'nav: home requires the nav role. Which module provides it?',
      );
    });

    test('takes the only provider of a required role', () async {
      final nav = TestRole<NoDsl>('nav');
      final registry = ModuleRegistry([
        scaffold(),
        TestModule('home', requires: {nav}),
        TestModule('go', providers: [RoleProvider.plain(nav)]),
      ]);
      final host = FakeHost(
        answers: [
          ['home'],
        ],
        terminal: true,
      );

      final selection = await select(
        const CreateRequest(appName: 'app', org: 'com.example'),
        registry,
        host.environment(),
      );

      expect(ids(selection), ['home']);
      expect(host.prompter.asked, hasLength(1));
    });

    test('a role that a later answer needs is asked again', () async {
      final session = TestRole<NoDsl>('session');
      final crash = TestRole<NoDsl>('crash');
      final registry = ModuleRegistry([
        scaffold(),
        TestModule('auth', providers: [RoleProvider.plain(session)]),
        TestModule('keys', providers: [RoleProvider.plain(session)]),
        TestModule('logger', providers: [RoleProvider.plain(crash)]),
        TestModule(
          'sentry',
          dependsOn: {'sentry_core'},
          providers: [RoleProvider.plain(crash)],
        ),
        TestModule('sentry_core', requires: {session}),
      ]);
      // The session is asked first: only a dependency of a provider of the
      // crash reporting requires it.
      final host = FakeHost(
        answers: [<String>[], 'None', 'sentry', 'keys'],
        terminal: true,
      );

      final selection = await select(
        const CreateRequest(appName: 'app', org: 'com.example'),
        registry,
        host.environment(),
      );

      expect(ids(selection), ['sentry', 'keys']);
      expect(selection.declined, isEmpty);
      expect(host.prompter.asked[1].shown, contains('None'));
      expect(host.prompter.asked.last.shown, isNot(contains('None')));
    });

    test('Enter takes the modules of a kind that are selected by default',
        () async {
      final registry = ModuleRegistry([
        scaffold(),
        TestModule('about'),
        TestModule('start', selectedByDefault: true),
        TestModule(
          'firebase',
          kind: const ModuleKind(id: 'infra', label: 'Infrastructure'),
        ),
      ]);
      final host = FakeHost(
        answers: [
          null, // plain modules: the default
          null, // infrastructure: the default
        ],
        terminal: true,
      );

      final selection = await select(
        const CreateRequest(appName: 'app', org: 'com.example'),
        registry,
        host.environment(),
      );

      expect(ids(selection), ['start']);
    });

    test('a module selected by default can be left out', () async {
      final registry = ModuleRegistry([
        scaffold(),
        TestModule('start', selectedByDefault: true),
      ]);
      final host = FakeHost(
        answers: [<String>[]],
        terminal: true,
      );

      final selection = await select(
        const CreateRequest(appName: 'app', org: 'com.example'),
        registry,
        host.environment(),
      );

      expect(ids(selection), isEmpty);
    });

    test('a module chosen by kind brings its dependencies', () async {
      final nav = TestRole<NoDsl>('nav');
      final registry = ModuleRegistry([
        scaffold(),
        TestModule('links', dependsOn: {'go'}),
        TestModule('go', providers: [RoleProvider.plain(nav)]),
        TestModule('auto', providers: [RoleProvider.plain(nav)]),
      ]);
      final host = FakeHost(
        answers: [
          ['links'],
        ],
        terminal: true,
      );

      final selection = await select(
        const CreateRequest(appName: 'app', org: 'com.example'),
        registry,
        host.environment(),
      );

      // go provides the nav through links, so the nav is not asked.
      expect(ids(selection), ['links']);
      expect(host.prompter.asked, hasLength(1));
    });

    test('asks nothing about a role that no module provides', () async {
      final logs = TestRole<NoDsl>('logs');
      final registry = ModuleRegistry([
        scaffold(),
        TestModule('home', uses: {logs}),
      ]);
      final host = FakeHost(
        answers: [
          ['home'],
        ],
        terminal: true,
      );

      final selection = await select(
        const CreateRequest(appName: 'app', org: 'com.example'),
        registry,
        host.environment(),
      );

      expect(ids(selection), ['home']);
      expect(selection.declined, isEmpty);
      expect(host.prompter.asked, hasLength(1));
    });

    test('records roles declined with "None"', () async {
      final (selection, _) = await run([
        'app',
        'com.example',
        <String>[],
        <String>[],
        'None', // shell
        'None', // nav, not required now
        <String>[], // tracking
      ]);

      expect(ids(selection), isEmpty);
      expect(selection.declined, {shell, nav, tracking});
    });

    test('a required role with many providers needs one', () {
      final tracking = TestRole<NoDsl>(
        'tracking',
        cardinality: RoleCardinality.many,
      );
      final registry = ModuleRegistry([
        scaffold(),
        TestModule('home', requires: {tracking}),
        TestModule('a1', providers: [RoleProvider.plain(tracking)]),
        TestModule('a2', providers: [RoleProvider.plain(tracking)]),
      ]);
      final host = FakeHost(
        answers: [
          ['home'],
          <String>[],
        ],
        terminal: true,
      );

      expect(
        select(
          const CreateRequest(appName: 'app', org: 'com.example'),
          registry,
          host.environment(),
        ),
        throwsA(isA<SmfUsageException>()),
      );
    });

    test('asks for a role after the roles whose providers need it', () async {
      final session = TestRole<NoDsl>('session');
      final nav = TestRole<NoDsl>('nav');
      final registry = ModuleRegistry([
        scaffold(),
        TestModule('auth', providers: [RoleProvider.plain(session)]),
        TestModule('keys', providers: [RoleProvider.plain(session)]),
        TestModule(
          'auth_router',
          requires: {session},
          providers: [RoleProvider.plain(nav)],
        ),
        TestModule('go', providers: [RoleProvider.plain(nav)]),
      ]);
      final host = FakeHost(answers: ['auth_router', 'keys'], terminal: true);

      final selection = await select(
        const CreateRequest(appName: 'app', org: 'com.example'),
        registry,
        host.environment(),
      );

      expect(ids(selection), ['auth_router', 'keys']);
      expect(host.prompter.asked.last.shown, isNot(contains('None')));
    });

    test('names the role of a provider that requires another', () async {
      final nav = TestRole<NoDsl>('nav');
      final shell = TestRole<NoDsl>('shell', requires: {nav});
      final registry = ModuleRegistry([
        scaffold(),
        TestModule('tabs', providers: [RoleProvider.plain(shell)]),
        TestModule('go', providers: [RoleProvider.plain(nav)]),
        TestModule('auto', providers: [RoleProvider.plain(nav)]),
      ]);
      final host = FakeHost(answers: ['tabs', 'auto'], terminal: true);

      final selection = await select(
        const CreateRequest(appName: 'app', org: 'com.example'),
        registry,
        host.environment(),
      );

      expect(ids(selection), ['tabs', 'auto']);
      expect(host.prompter.asked.last.shown, isNot(contains('None')));
    });
  });
}
