import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:smf_pipeline/src/move.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  late MemoryFileSystem fileSystem;
  late FakeLogger logger;

  void write(String path, [String text = 'x']) => fileSystem.file(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  setUp(() {
    fileSystem = MemoryFileSystem.test();
    logger = FakeLogger();
    write('/tmp/smf/app/lib/main.dart', 'main');
    write('/tmp/smf/app/pubspec.yaml');
    write('/tmp/smf/app/.dart_tool/package_config.json');
    write('/tmp/smf/app/build/cache');
    write('/tmp/smf/app/ios/Flutter/Generated.xcconfig');
    write('/tmp/smf/app/ios/Flutter/Debug.xcconfig');
    write('/tmp/smf/app/ios/Flutter/ephemeral/env');
    write('/tmp/smf/app/.flutter-plugins-dependencies');
  });

  List<String> filesIn(String directory) => [
        for (final entity in fileSystem
            .directory(directory)
            .listSync(recursive: true, followLinks: false))
          if (entity is File) entity.path.substring(directory.length + 1),
      ]..sort();

  List<String> namesIn(String directory) => [
        for (final entity in fileSystem.directory(directory).listSync())
          entity.basename,
      ]..sort();

  Future<void> move(TargetDecision target, {FileSystem? on}) => moveApp(
        on ?? fileSystem,
        source: '/tmp/smf/app',
        target: target,
        logger: logger,
      );

  const moved = [
    'ios/Flutter/Debug.xcconfig',
    'lib/main.dart',
    'pubspec.yaml',
  ];

  test('moves the app without the files of the Flutter tools', () async {
    await move(const TargetDecision(path: '/work/out/app'));

    expect(filesIn('/work/out/app'), moved);
    expect(fileSystem.directory('/tmp/smf/app').existsSync(), isFalse);
  });

  test('moves the app on Windows', () async {
    final windows = MemoryFileSystem.test(style: FileSystemStyle.windows);
    for (final path in [
      r'C:\tmp\smf\app\lib\main.dart',
      r'C:\tmp\smf\app\ios\Flutter\Generated.xcconfig',
      r'C:\tmp\smf\app\windows\flutter\ephemeral\generated_config.cmake',
    ]) {
      windows.file(path).createSync(recursive: true);
    }

    await moveApp(
      windows,
      source: r'C:\tmp\smf\app',
      target: const TargetDecision(path: r'C:\work\app'),
      logger: logger,
    );

    expect(
      [
        for (final entity
            in windows.directory(r'C:\work\app').listSync(recursive: true))
          if (entity is File) entity.path,
      ],
      [r'C:\work\app\lib\main.dart'],
    );
  });

  test('replaces the directory that stage 1 decided to replace', () async {
    write('/work/app/old.txt');
    // Another run's leftover does not stop this one.
    write('/work/app.smf-replaced-1/older.txt');

    await move(const TargetDecision(path: '/work/app', replaceExisting: true));

    expect(filesIn('/work/app'), moved);
    expect(namesIn('/work'), ['app', 'app.smf-replaced-1']);
    expect(logger.warnings, isEmpty);
  });

  test(
      'keeps the directory that it replaces in place while it copies the '
      'app', () async {
    write('/work/app/old.txt');
    final copies = <String>[];
    final copiesWithoutIt = <String>[];

    await move(
      const TargetDecision(path: '/work/app', replaceExisting: true),
      on: FaultyFileSystem(
        fileSystem,
        noRename: {'/tmp/smf/app'}.contains,
        beforeChange: (change) {
          if (!change.startsWith('copy ')) return;
          copies.add(change);
          if (!fileSystem.file('/work/app/old.txt').existsSync()) {
            copiesWithoutIt.add(change);
          }
        },
      ),
    );

    expect(copies, hasLength(moved.length));
    expect(
      copiesWithoutIt,
      isEmpty,
      reason: 'A run that dies while it copies the app must leave the '
          'directory that the app replaces in its place.',
    );
    expect(filesIn('/work/app'), moved);
  });

  for (final (way, acrossFileSystems) in [
    ('renaming moves the app', false),
    ('the app is copied, as between file systems', true),
  ]) {
    test(
        'the directory that it replaces is missing only while one rename '
        'puts the app in its place, when $way', () async {
      write('/work/app/old.txt');
      final whileMissing = <String>[];

      await move(
        const TargetDecision(path: '/work/app', replaceExisting: true),
        on: FaultyFileSystem(
          fileSystem,
          noRename: (path) => acrossFileSystems && path == '/tmp/smf/app',
          beforeChange: (change) {
            if (!fileSystem.directory('/work/app').existsSync()) {
              whileMissing.add(change);
            }
          },
        ),
      );

      expect(
        whileMissing,
        [matches(RegExp(r'^rename \S+ to /work/app$'))],
        reason: 'Nothing but the rename of the app into its place may run '
            'while the directory that it replaces is set aside.',
      );
      expect(filesIn('/work/app'), moved);
      expect(namesIn('/work'), ['app']);
      expect(logger.warnings, isEmpty);
    });
  }

  test('an empty directory at the target is taken over', () async {
    fileSystem.directory('/work/app').createSync(recursive: true);

    await move(const TargetDecision(path: '/work/app'));

    expect(filesIn('/work/app'), moved);
  });

  test('never replaces a directory that appeared meanwhile, nor a file',
      () async {
    write('/work/app/mine.txt');
    write('/work/notes');

    await expectLater(
      move(const TargetDecision(path: '/work/app')),
      throwsA(
        isA<GenerationFailedException>().having(
          (e) => e.message,
          'message',
          '/work/app appeared while the app was being generated, so the app '
              'stays in /tmp/smf/app.',
        ),
      ),
    );
    await expectLater(
      move(const TargetDecision(path: '/work/notes', replaceExisting: true)),
      throwsA(
        isA<GenerationFailedException>().having(
          (e) => e.message,
          'message',
          '/work/notes is a file, so the app stays in /tmp/smf/app.',
        ),
      ),
    );
    expect(filesIn('/work/app'), ['mine.txt']);
    expect(filesIn('/tmp/smf/app'), moved);
    expect(namesIn('/work'), ['app', 'notes']);
  });

  test('copies the app next to the target when renaming cannot move it',
      () async {
    fileSystem
        .link('/tmp/smf/app/lib/sub/latest.dart')
        .createSync('../main.dart', recursive: true);

    await move(
      const TargetDecision(path: '/work/app'),
      on: FaultyFileSystem(fileSystem, noRename: {'/tmp/smf/app'}.contains),
    );

    expect(filesIn('/work/app'), moved);
    expect(
      fileSystem.file('/work/app/lib/main.dart').readAsStringSync(),
      'main',
    );
    expect(
      fileSystem.link('/work/app/lib/sub/latest.dart').targetSync(),
      '../main.dart',
    );
    expect(namesIn('/work'), ['app']);
    expect(fileSystem.directory('/tmp/smf/app').existsSync(), isFalse);
  });

  test(
      'tries again to delete a file of the Flutter tools that a process '
      'still writes to', () async {
    var refusals = 2;

    await move(
      const TargetDecision(path: '/work/app'),
      on: FaultyFileSystem(
        fileSystem,
        noDelete: (path) => path == '/tmp/smf/app/build' && refusals-- > 0,
      ),
    );

    expect(refusals, lessThan(0));
    expect(filesIn('/work/app'), moved);
    expect(fileSystem.directory('/tmp/smf/app').existsSync(), isFalse);
    expect(logger.warnings, isEmpty);
  });

  test('keeps the app where it is when a file of the Flutter tools stays',
      () async {
    await expectLater(
      move(
        const TargetDecision(path: '/work/app'),
        on: FaultyFileSystem(
          fileSystem,
          noDelete: {'/tmp/smf/app/build'}.contains,
        ),
      ),
      throwsA(
        isA<GenerationFailedException>().having(
          (e) => e.message,
          'message',
          startsWith('The app could not be moved to /work/app, so it stays in '
              '/tmp/smf/app:'),
        ),
      ),
    );
    expect(fileSystem.directory('/work/app').existsSync(), isFalse);
    expect(filesIn('/tmp/smf/app'), containsAll(moved));
  });

  test('a temporary copy that cannot be deleted only warns', () async {
    await move(
      const TargetDecision(path: '/work/app'),
      on: FaultyFileSystem(
        fileSystem,
        noRename: {'/tmp/smf/app'}.contains,
        noDelete: {'/tmp/smf/app'}.contains,
      ),
    );

    expect(filesIn('/work/app'), moved);
    expect(
      logger.warnings.single,
      startsWith('The app is in /work/app, but its temporary copy could not '
          'be deleted from /tmp/smf/app:'),
    );
  });

  test('a partial copy that cannot be deleted only adds a warning', () async {
    await expectLater(
      move(
        const TargetDecision(path: '/work/app'),
        on: FaultyFileSystem(
          fileSystem,
          noRename: {'/tmp/smf/app'}.contains,
          unreadable: {'/tmp/smf/app'}.contains,
          noDelete: {'/work/app.smf-new-1'}.contains,
        ),
      ),
      throwsA(
        isA<GenerationFailedException>().having(
          (e) => e.message,
          'message',
          startsWith('The app could not be moved to /work/app, so it stays in '
              '/tmp/smf/app:'),
        ),
      ),
    );
    expect(
      logger.warnings.single,
      startsWith('The copy of the app at /work/app.smf-new-1 could not be '
          'deleted:'),
    );
    expect(filesIn('/tmp/smf/app'), moved);
  });

  test('keeps the directory that it replaces when the app cannot be copied',
      () async {
    write('/work/app/old.txt');

    await expectLater(
      move(
        const TargetDecision(path: '/work/app', replaceExisting: true),
        on: FaultyFileSystem(
          fileSystem,
          noRename: {'/tmp/smf/app'}.contains,
          unreadable: {'/tmp/smf/app'}.contains,
        ),
      ),
      throwsA(
        isA<GenerationFailedException>().having(
          (e) => e.message,
          'message',
          startsWith('The app could not be moved to /work/app, so it stays in '
              '/tmp/smf/app:'),
        ),
      ),
    );
    expect(filesIn('/work/app'), ['old.txt']);
    expect(namesIn('/work'), ['app']);
    expect(filesIn('/tmp/smf/app'), moved);
  });

  test(
      'puts the replaced directory back when the app cannot be renamed into '
      'its place', () async {
    write('/work/app/old.txt');

    await expectLater(
      move(
        const TargetDecision(path: '/work/app', replaceExisting: true),
        on: FaultyFileSystem(
          fileSystem,
          noRename: {'/tmp/smf/app', '/work/app.smf-new-1'}.contains,
        ),
      ),
      throwsA(
        isA<GenerationFailedException>().having(
          (e) => e.message,
          'message',
          startsWith('The app could not be moved to /work/app, so it stays in '
              '/tmp/smf/app:'),
        ),
      ),
    );
    expect(filesIn('/work/app'), ['old.txt']);
    expect(namesIn('/work'), ['app']);
    expect(filesIn('/tmp/smf/app'), moved);
    expect(logger.warnings, isEmpty);
  });

  test('names the replaced directory if it cannot be put back', () async {
    write('/work/app/old.txt');

    await expectLater(
      move(
        const TargetDecision(path: '/work/app', replaceExisting: true),
        on: FaultyFileSystem(
          fileSystem,
          noRename: {
            '/tmp/smf/app',
            '/work/app.smf-new-1',
            '/work/app.smf-replaced-1',
          }.contains,
        ),
      ),
      throwsA(
        isA<GenerationFailedException>().having(
          (e) => e.message,
          'message',
          allOf(
            startsWith('The app could not be moved to /work/app, so it stays '
                'in /tmp/smf/app:'),
            endsWith('The directory it was to replace is at '
                '/work/app.smf-replaced-1.'),
          ),
        ),
      ),
    );
    expect(filesIn('/work/app.smf-replaced-1'), ['old.txt']);
    expect(namesIn('/work'), ['app.smf-replaced-1']);
    expect(filesIn('/tmp/smf/app'), moved);
  });

  test('a directory that cannot be set aside keeps the app where it is',
      () async {
    write('/work/app/old.txt');

    await expectLater(
      move(
        const TargetDecision(path: '/work/app', replaceExisting: true),
        on: FaultyFileSystem(fileSystem, noRename: {'/work/app'}.contains),
      ),
      throwsA(
        isA<GenerationFailedException>().having(
          (e) => e.message,
          'message',
          startsWith('The app could not be moved to /work/app, so it stays in '
              '/tmp/smf/app:'),
        ),
      ),
    );
    expect(filesIn('/work/app'), ['old.txt']);
    expect(namesIn('/work'), ['app']);
    expect(filesIn('/tmp/smf/app'), moved);
  });

  test(
      'names where the app is if it cannot go back to its temporary '
      'directory', () async {
    write('/work/app/old.txt');

    await expectLater(
      move(
        const TargetDecision(path: '/work/app', replaceExisting: true),
        on: FaultyFileSystem(
          fileSystem,
          noRename: {'/work/app', '/work/app.smf-new-1'}.contains,
        ),
      ),
      throwsA(
        isA<GenerationFailedException>().having(
          (e) => e.message,
          'message',
          startsWith('The app could not be moved to /work/app, so it stays in '
              '/work/app.smf-new-1:'),
        ),
      ),
    );
    expect(filesIn('/work/app'), ['old.txt']);
    expect(filesIn('/work/app.smf-new-1'), moved);
  });

  test('a replaced directory that cannot be deleted only warns', () async {
    write('/work/app/old.txt');

    await move(
      const TargetDecision(path: '/work/app', replaceExisting: true),
      on: FaultyFileSystem(
        fileSystem,
        noDelete: {'/work/app.smf-replaced-1'}.contains,
      ),
    );

    expect(filesIn('/work/app'), moved);
    expect(
      logger.warnings.single,
      startsWith('The app replaced /work/app, but the old files could not be '
          'deleted from /work/app.smf-replaced-1:'),
    );
  });
}
