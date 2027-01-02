import 'dart:convert';

import 'package:file/file.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:test/test.dart';

import 'support.dart';

/// A check that finds its tool missing.
final class _Missing extends PreflightCheck {
  const _Missing();

  @override
  String get id => 'tool';

  @override
  String get description => 'Tool';

  @override
  Future<PreflightStatus> check(SmfEnvironment environment) async =>
      const PreflightMissing(instructions: 'Install the tool.');
}

/// A provider whose render hook generates [files].
final class _FilesProvider extends RoleProvider<NoDsl> {
  _FilesProvider(this.role, this.files);

  @override
  final Role<NoDsl> role;

  final Map<String, String> files;

  @override
  RoleOutput render(RoleHookInput<NoDsl> input) => RoleOutput(files: files);
}

void main() {
  late RecordingRunner runner;
  late FakeHost host;

  /// The modules of a small app, with [contributions] of a module `extra`.
  List<SmfModule> modulesWith([List<Contribution> contributions = const []]) =>
      [
        scaffold(),
        TestModule('extra', contributions: contributions),
      ];

  CreatePipeline pipeline(List<SmfModule> modules, {SetupLink? setupLink}) =>
      CreatePipeline(
        registry: ModuleRegistry(modules),
        host: host.host,
        setupLink: setupLink,
      );

  CreateRequest request({
    List<String> modules = const ['extra'],
    OnConflict onConflict = OnConflict.prompt,
    bool explain = false,
    bool dartFix = true,
  }) =>
      CreateRequest(
        appName: 'my_app',
        outputDirectory: '/work',
        modules: [for (final id in modules) ModuleId(id)],
        onConflict: onConflict,
        explain: explain,
        dartFix: dartFix,
        skipExternalSetup: true,
      );

  setUp(() {
    runner = RecordingRunner(
      // `pub get` writes files with the path of the app, as Flutter does.
      onRun: (call) {
        if (call.arguments.contains('get')) {
          host.fileSystem.file('${call.workingDirectory}/.dart_tool/path')
            ..createSync(recursive: true)
            ..writeAsStringSync('${call.workingDirectory}');
        }
        return const SmfProcessResult(exitCode: 0);
      },
    );
    host = FakeHost(processRunner: runner);
  });

  String temporaryOf(RecordedCall call) =>
      host.fileSystem.path.dirname(call.workingDirectory!);

  test('generates the app in a temporary directory and moves it', () async {
    final app = (await pipeline(
      modulesWith([
        const CodegenRequest(),
        const PostGenStep(ToolRef('dart'), ['run', 'tool']),
      ]),
    ).run(request()))!;

    expect(app.name, 'my_app');
    expect(app.path, '/work/my_app');
    expect(app.leftOut, isEmpty);
    expect(app.skippedSteps, isEmpty);
    expect(runner.lines, [
      'flutter pub get',
      'dart run build_runner build --force-jit',
      'dart run tool',
      'dart fix --apply',
      'dart fix --apply --code=${importCleanupCodes.join(',')}',
      'dart format android ios lib test',
      'flutter pub get',
    ]);
    final temporary = runner.calls.first.workingDirectory!;
    expect(temporary, isNot(startsWith('/work')));
    expect(temporary, endsWith('/my_app'));
    for (final call in runner.calls.take(6)) {
      expect(call.workingDirectory, temporary);
    }
    expect(runner.calls.last.workingDirectory, '/work/my_app');

    final files = host.fileSystem;
    expect(files.file('/work/my_app/lib/main.dart').existsSync(), isTrue);
    expect(
      files.file('/work/my_app/pubspec.yaml').readAsStringSync(),
      contains('build_runner: "^2.10.0"'),
    );
    // Written again by pub get in the app's place, not moved.
    expect(
      files.file('/work/my_app/.dart_tool/path').readAsStringSync(),
      '/work/my_app',
    );
    expect(
      files.directory(temporaryOf(runner.calls.first)).existsSync(),
      isFalse,
    );
  });

  test('keeps the steps by hand of the app, which no command can do', () async {
    const key = ManualStep(
      ManualStepId(ModuleId('extra'), 'apns_key'),
      'Give Firebase your Apple push key (APNs key)',
    );
    const appId = ManualStep(
      ManualStepId.role(appEntryRole, 'ios_app_id'),
      'In Xcode, sign the iOS app with your paid Apple Developer team',
    );

    final app = (await pipeline(
      modulesWith(const [key, appId]),
      setupLink: guideOf,
    ).run(request()))!;
    final without = (await pipeline(modulesWith(), setupLink: guideOf).run(
      request(onConflict: OnConflict.replace),
    ))!;

    // The steps of roles come first, in the link to their guide too.
    expect(app.manualSteps, [appId, key]);
    expect(
      app.setupLink,
      Uri.parse(
        'https://guide.example/setup?steps=app_entry.ios_app_id,extra.apns_key',
      ),
    );
    expect(without.manualSteps, isEmpty);
    expect(without.setupLink, isNull);
  });

  test('writes the files of the render hooks as they are', () async {
    // mason would render the tag and remove the backslashes.
    const notes = '{{app_name}}\r\na\\\nb caf\\é\n';
    await pipeline([
      scaffold(),
      TestModule(
        'extra',
        providers: [
          _FilesProvider(
            TestRole<NoDsl>('notes'),
            const {'notes/first.txt': notes, 'notes/second.txt': ''},
          ),
        ],
      ),
    ]).run(request());

    final files = host.fileSystem;
    expect(
      files.file('/work/my_app/notes/first.txt').readAsBytesSync(),
      utf8.encode(notes),
    );
    expect(
      files.file('/work/my_app/notes/second.txt').readAsStringSync(),
      isEmpty,
    );
  });

  test('--no-dart-fix leaves out the full dart fix only', () async {
    await pipeline(modulesWith()).run(request(dartFix: false));

    expect(runner.lines, [
      'flutter pub get',
      'dart fix --apply --code=${importCleanupCodes.join(',')}',
      'dart format android ios lib test',
      'flutter pub get',
    ]);
  });

  test('lists the steps that did not run', () async {
    final app = await pipeline(
      modulesWith([
        const PostGenStep(
          ToolRef('firebase'),
          ['login'],
          description: 'Log in',
          external: true,
          skippable: true,
        ),
      ]),
    ).run(request());

    expect(
      app!.skippedSteps.map((step) => '$step'),
      ['Log in: firebase login (the run skips external setup)'],
    );
  });

  test('leaves a step for later when a check it needs did not pass', () async {
    final app = await pipeline(
      modulesWith([
        const Preflight([_Missing()]),
        const PostGenStep(
          ToolRef('tool'),
          ['go'],
          description: 'Go',
          skippable: true,
          needs: ['tool'],
        ),
      ]),
    ).run(request());

    expect(
      app!.skippedSteps.map((step) => '$step'),
      ['Go: tool go (Tool is missing)'],
    );
    expect(runner.lines, isNot(contains(startsWith('tool'))));
  });

  test(
      'runs the steps of a module that continue a step of a module it '
      'depends on right after it, or leaves them with it', () async {
    // On the PATH of the host.
    host.fileSystem.file('/sdk/bin/fix').createSync(recursive: true);
    const first = PostGenStepId(ModuleId('extra'), 'first');
    // Of a module that depends on extra, which knows nothing of it, and
    // whose own step comes before.
    final fixer = TestModule(
      'fixer',
      dependsOn: {'extra'},
      contributions: const [
        PostGenStep(ToolRef('fix'), ['own']),
        PostGenStep(
          ToolRef('fix'),
          ['it'],
          followUpOf: first,
          description: 'Fix',
          skippable: true,
        ),
      ],
    );

    final ran = await pipeline([
      ...modulesWith([
        const PostGenStep(ToolRef('fix'), ['first'], id: first),
        const PostGenStep(ToolRef('fix'), ['second']),
      ]),
      fixer,
    ]).run(request(modules: ['fixer'], onConflict: OnConflict.replace));

    expect(ran!.skippedSteps, isEmpty);
    expect(
      [
        for (final line in runner.lines)
          if (line.startsWith('fix ')) line,
      ],
      ['fix first', 'fix it', 'fix second', 'fix own'],
    );

    final left = await pipeline([
      ...modulesWith([
        const Preflight([_Missing()]),
        const PostGenStep(
          ToolRef('tool'),
          ['go'],
          id: first,
          description: 'Go',
          skippable: true,
          needs: ['tool'],
        ),
      ]),
      fixer,
    ]).run(request(modules: ['fixer'], onConflict: OnConflict.replace));

    expect(left!.skippedSteps.map((step) => '$step'), [
      'Go: tool go (Tool is missing)',
      'Fix: fix it (it runs after "Go", which is not done)',
    ]);
  });

  test('replaces the directory of the app when asked to', () async {
    host.fileSystem.file('/work/my_app/old.txt').createSync(recursive: true);

    final app = await pipeline(modulesWith())
        .run(request(onConflict: OnConflict.replace));

    expect(app!.path, '/work/my_app');
    expect(host.fileSystem.file('/work/my_app/old.txt').existsSync(), isFalse);
    expect(
      host.fileSystem.file('/work/my_app/lib/main.dart').existsSync(),
      isTrue,
    );
  });

  test('keeps the app in the temporary directory when a step fails', () async {
    runner.onRun = (call) => call.arguments.first == 'pub'
        ? const SmfProcessResult(exitCode: 69, stderr: 'offline')
        : const SmfProcessResult(exitCode: 0);

    late GenerationFailedException failure;
    try {
      await pipeline(modulesWith()).run(request());
      fail('The generation succeeded.');
    } on GenerationFailedException catch (error) {
      failure = error;
    }

    final kept = runner.calls.single.workingDirectory!;
    expect(
      failure.message,
      'flutter pub get failed: it exited with code 69:\noffline\n'
      'The app so far is in $kept.',
    );
    expect(host.fileSystem.file('$kept/lib/main.dart').existsSync(), isTrue);
    expect(host.fileSystem.directory('/work/my_app').existsSync(), isFalse);
  });

  test(
      'an app named like a package that it depends on stops with the usage '
      'error and leaves nothing behind', () async {
    final temporary = host.fileSystem.systemTempDirectory;
    final before = temporary.listSafely().length;
    runner.onRun = (call) => const SmfProcessResult(
          exitCode: 1,
          stdout: 'Resolving dependencies...\n',
          stderr: 'Because image depends on flutter_launcher_icons ^0.14.4 '
              'which depends on image ^4.2.0, image ^4.2.0 is required.\n'
              'So, because image is 1.0.0+1, version solving failed.\n'
              'Failed to update packages.\n',
        );

    await expectLater(
      pipeline(modulesWith()).run(
        const CreateRequest(
          appName: 'image',
          outputDirectory: '/work',
          modules: [ModuleId('extra')],
          skipExternalSetup: true,
        ),
      ),
      throwsA(
        isA<SmfUsageException>().having(
          (e) => e.message,
          'message',
          '"image" cannot name an app, because the app depends on the '
              'package image through flutter_launcher_icons.',
        ),
      ),
    );
    // A run with another name generates the app again.
    expect(temporary.listSafely(), hasLength(before));
    expect(host.fileSystem.directory('/work/image').existsSync(), isFalse);
    expect(host.logger.warnings, isEmpty);
  });

  test('a run the user cancels leaves nothing behind', () async {
    host.fileSystem.directory('/work/my_app/old').createSync(recursive: true);
    final temporary = host.fileSystem.systemTempDirectory;
    final before = temporary.listSafely().length;
    runner.onRun = (call) => throw const SmfCancelledException();

    await expectLater(
      pipeline(modulesWith()).run(request(onConflict: OnConflict.replace)),
      throwsA(isA<SmfCancelledException>()),
    );
    expect(temporary.listSafely(), hasLength(before));
    expect(
      host.fileSystem.directory('/work/my_app/old').existsSync(),
      isTrue,
    );
    expect(host.logger.warnings, [
      '/work/my_app will be replaced once the app has been generated.',
    ]);
  });

  test('an interrupted pub get in the place of the app still creates it',
      () async {
    final onRun = runner.onRun!;
    runner.onRun = (call) => call.workingDirectory == '/work/my_app'
        ? throw const SmfCancelledException()
        : onRun(call);

    final app = await pipeline(modulesWith()).run(request());

    expect(app?.path, '/work/my_app');
    expect(host.logger.warnings.single, contains('was interrupted'));
    expect(
      host.fileSystem.file('/work/my_app/lib/main.dart').existsSync(),
      isTrue,
    );
  });

  test('a directory that appears meanwhile keeps the app where it is',
      () async {
    final onRun = runner.onRun!;
    runner.onRun = (call) {
      host.fileSystem.file('/work/my_app/mine.txt').createSync(recursive: true);
      return onRun(call);
    };

    await expectLater(
      pipeline(modulesWith()).run(request()),
      throwsA(
        isA<GenerationFailedException>().having(
          (e) => e.message,
          'message',
          allOf(
            startsWith('/work/my_app appeared while the app was being '
                'generated, so the app stays in '),
            isNot(contains('The app so far')),
          ),
        ),
      ),
    );
    expect(
      host.fileSystem.directory('/work/my_app').listSync().single.path,
      '/work/my_app/mine.txt',
    );
  });

  test('an unexpected error after rendering says where the app is', () async {
    host = FakeHost(processRunner: runner, terminal: true);

    await expectLater(
      pipeline(
        modulesWith([
          const PostGenStep(ToolRef('dart'), ['run', 'x'], skippable: true),
        ]),
      ).run(
        const CreateRequest(
          appName: 'my_app',
          org: 'com.example',
          outputDirectory: '/work',
          modules: [ModuleId('extra')],
        ),
      ),
      // The prompter has no answer for the step.
      throwsA(isA<StateError>()),
    );

    final kept = runner.calls.first.workingDirectory!;
    expect(host.logger.warnings.last, 'The app so far is in $kept.');
    expect(host.fileSystem.file('$kept/lib/main.dart').existsSync(), isTrue);
  });

  test('temporary files of the run that cannot be deleted only warn', () async {
    final check = TempFileCheck();
    final paths = host.fileSystem.path;
    host.hostFileSystem = FaultyFileSystem(
      host.fileSystem,
      // The directory of the temporary files, which holds the file's own.
      noDelete: (path) =>
          check.path != null &&
          path == paths.dirname(paths.dirname(check.path!)),
    );

    final app = await pipeline(
      modulesWith([
        Preflight([check]),
      ]),
    ).run(request());

    expect(app!.path, '/work/my_app');
    expect(
      host.logger.warnings.single,
      startsWith('The temporary files of the run could not be deleted: '
          'FileSystemException: Permission denied'),
    );
  });

  test('a file of the app that cannot be written stops generation', () async {
    host.hostFileSystem = FaultyFileSystem(
      host.fileSystem,
      unwritable: (path) => path.endsWith('/pubspec.yaml'),
    );

    late GenerationFailedException failure;
    try {
      await pipeline(modulesWith()).run(request());
      fail('The generation succeeded.');
    } on GenerationFailedException catch (error) {
      failure = error;
    }

    final [problem, kept] = failure.message.split('\nThe app so far is in ');
    expect(
      problem,
      startsWith('The app could not be written: FileSystemException: No space '
          'left on device'),
    );
    expect(kept, endsWith('/my_app.'));
    expect(
      host.fileSystem
          .directory(kept.substring(0, kept.length - 1))
          .existsSync(),
      isTrue,
    );
    expect(runner.calls, isEmpty);
  });

  test(
      'on macOS, stops the fetch of Swift packages that each flutter pub get '
      'left running: the one that writes into build/ of the temporary app '
      'before it moves the app, and the one of the app in its place at the '
      'end, which would break the next flutter command', () async {
    host = FakeHost(
      processRunner: runner,
      operatingSystem: HostOperatingSystem.macos,
      environment: {'PATH': '/sdk/bin:/bin'},
    );
    for (final tool in ['ps', 'kill']) {
      host.fileSystem.file('/bin/$tool').createSync(recursive: true);
    }
    // The temporary app whose build/ the fetch writes to, until it stops.
    String? fetching;
    var fetchingInPlace = false;
    runner.onRun = (call) {
      final line = call.arguments.join(' ');
      final directory = call.workingDirectory;
      // As Flutter 3.44.0 does: the fetch goes on after `flutter pub get`.
      if (line == 'pub get' && directory != '/work/my_app') {
        host.fileSystem
            .directory('$directory/build/ios/SourcePackages/checkouts')
            .createSync(recursive: true);
        fetching = directory;
      }
      if (line == 'pub get' && directory == '/work/my_app') {
        fetchingInPlace = true;
      }
      if (call.executable == '/bin/kill' && line == '-TERM 500') {
        fetching = null;
      }
      if (call.executable == '/bin/kill' && line == '-TERM 510') {
        fetchingInPlace = false;
      }
      if (call.executable != '/bin/ps') {
        return const SmfProcessResult(exitCode: 0);
      }
      const developer = '/Applications/Xcode.app/Contents/Developer';
      String fetchOf(int pid, String app) =>
          '  $pid     1 $developer/usr/bin/xcodebuild '
          '-clonedSourcePackagesDirPath $app/build/ios/SourcePackages '
          '-resolvePackageDependencies';
      return SmfProcessResult(
        exitCode: 0,
        stdout: [
          '    1     0 /sbin/launchd',
          if (fetching case final app?) ...[
            fetchOf(500, app),
            '  501   500 /usr/bin/git fetch origin',
          ],
          if (fetchingInPlace) fetchOf(510, '/work/my_app'),
          // The fetch of another app, which goes on.
          fetchOf(600, '/work/other_app'),
          '',
        ].join('\n'),
      );
    };
    // A directory that gets new files while it is deleted cannot be
    // deleted ("Directory not empty").
    host.hostFileSystem = FaultyFileSystem(
      host.fileSystem,
      noDelete: (path) => fetching != null && path == '$fetching/build',
    );

    final app = await pipeline(modulesWith()).run(request());

    expect(app!.path, '/work/my_app');
    expect(
      host.fileSystem.directory('/work/my_app/build').existsSync(),
      isFalse,
    );
    final stops = [
      for (final line in runner.lines)
        if (line.startsWith('ps ') || line.startsWith('kill ')) line,
    ];
    const listing = 'ps -A -ww -o pid= -o ppid= -o command=';
    expect(stops, [
      listing,
      'kill -TERM 500',
      listing,
      listing,
      'kill -TERM 510',
      listing,
    ]);
    final inPlace = runner.lines.lastIndexOf('flutter pub get');
    expect(runner.lines.indexOf('kill -TERM 500'), lessThan(inPlace));
    expect(runner.lines.indexOf('kill -TERM 510'), greaterThan(inPlace));
  });

  test('a temporary directory that cannot be deleted after the move warns',
      () async {
    host.hostFileSystem = FaultyFileSystem(
      host.fileSystem,
      noDelete: (path) =>
          runner.calls.isNotEmpty && path == temporaryOf(runner.calls.first),
    );

    final app = await pipeline(modulesWith()).run(request());

    expect(app!.path, '/work/my_app');
    expect(
      host.fileSystem.file('/work/my_app/lib/main.dart').existsSync(),
      isTrue,
    );
    expect(
      host.logger.warnings.single,
      startsWith('The temporary directory ${temporaryOf(runner.calls.first)} '
          'could not be deleted: FileSystemException: Permission denied'),
    );
  });

  test(
      'a directory of the app that cannot be written stops the run before '
      'anything runs', () async {
    // As -o /projects does on macOS, whose / is read-only.
    host.fileSystem.directory('/ro').createSync();
    host.hostFileSystem = FaultyFileSystem(
      host.fileSystem,
      readOnly: (path) => path == '/ro' || path.startsWith('/ro/'),
    );
    final temporary = host.fileSystem.systemTempDirectory;
    final before = temporary.listSafely().length;

    for (final explain in [false, true]) {
      await expectLater(
        pipeline(modulesWith()).run(
          CreateRequest(
            appName: 'my_app',
            outputDirectory: '/ro/projects',
            modules: const [ModuleId('extra')],
            explain: explain,
            skipExternalSetup: true,
          ),
        ),
        throwsA(
          isA<SmfUsageException>().having(
            (e) => e.message,
            'message',
            'Cannot create the app at /ro/projects/my_app, because /ro '
                'cannot be written: Read-only file system.',
          ),
        ),
      );
    }
    expect(runner.calls, isEmpty);
    expect(temporary.listSafely(), hasLength(before));
    expect(host.fileSystem.directory('/ro').listSync(), isEmpty);
  });

  test('--explain generates nothing', () async {
    expect(await pipeline(modulesWith()).run(request(explain: true)), isNull);

    expect(runner.calls, isEmpty);
    expect(host.fileSystem.directory('/work/my_app').existsSync(), isFalse);
  });

  test('an app that cannot be rendered leaves nothing behind', () async {
    final temporary = host.fileSystem.systemTempDirectory;
    final before = temporary.listSafely().length;

    await expectLater(
      pipeline(
        modulesWith([
          BrickContribution(bundle('broken', files: {'lib/b.dart': '{{a}}'})),
        ]),
      ).run(request()),
      throwsA(isA<GenerationFailedException>()),
    );
    expect(temporary.listSafely(), hasLength(before));
    expect(runner.calls, isEmpty);
  });
}

extension on Directory {
  /// The entities in the directory, which may not exist.
  List<FileSystemEntity> listSafely() =>
      existsSync() ? listSync(recursive: true) : const [];
}
