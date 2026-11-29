import 'package:file/file.dart';
import 'package:smf_contracts/core.dart';
import 'package:smf_pipeline/src/errors.dart';
import 'package:smf_pipeline/src/selection.dart';

/// The files and directories that Flutter and pub write into an app with
/// the absolute path of the app or of the machine's tools, relative to the
/// root of the app. They are not moved with the app from its temporary
/// directory; `flutter pub get` writes them again in the app's final place.
const flutterToolFiles = [
  '.dart_tool',
  'build',
  '.flutter-plugins',
  '.flutter-plugins-dependencies',
  'ios/Flutter/Generated.xcconfig',
  'ios/Flutter/flutter_export_environment.sh',
  'ios/Flutter/ephemeral',
  'macos/Flutter/ephemeral',
  'linux/flutter/ephemeral',
  'windows/flutter/ephemeral',
];

/// Stage 10 of the pipeline: moves the app from [source], the temporary
/// directory it was generated in, to the place that stage 1 decided,
/// [target].
///
/// The files of [flutterToolFiles] stay behind, since they hold the
/// temporary path; `flutter pub get` writes them again in the app's
/// place.
///
/// The app first goes next to [target], under a name that nothing has: a
/// rename moves it there, or, when the temporary directory is on another
/// file system, a copy. Only then does the move make way at [target]: it
/// deletes an empty directory there, or sets aside a directory that the
/// app replaces, and renames the app into its place. So [target] never
/// holds half an app, and the directory that the app replaces is missing
/// only while that one rename runs. The directory set aside is deleted
/// once the app is in its place; if the move fails, it is put back. A
/// directory that appeared at the target meanwhile is never replaced
/// unless stage 1 decided to replace it.
///
/// Throws a [GenerationFailedException] if the app cannot be moved; the app
/// is then still in [source], or where the error says. What only takes
/// space once the app is in place, such as the replaced directory that
/// cannot be deleted, is a warning of [logger].
Future<void> moveApp(
  FileSystem fileSystem, {
  required String source,
  required TargetDecision target,
  required SmfLogger logger,
}) async {
  final destination = fileSystem.directory(target.path);
  try {
    await _deleteToolFiles(fileSystem, source);
    await destination.parent.create(recursive: true);
  } on FileSystemException catch (error) {
    throw GenerationFailedException(
      'The app could not be moved to ${target.path}, so it stays in $source: '
      '$error',
    );
  }

  final staged = await _stage(
    fileSystem.directory(source),
    destination,
    logger,
  );
  Directory? setAside;
  try {
    setAside = await _clearTarget(fileSystem, target);
    await staged.app.rename(target.path);
  } on Object catch (error) {
    throw await _takeBack(
      error,
      staged,
      setAside,
      source: source,
      target: target,
      logger: logger,
    );
  }

  if (staged.copied) {
    await _deleteOrWarn(
      fileSystem.directory(source),
      logger,
      (error) => 'The app is in ${target.path}, but its temporary copy could '
          'not be deleted from $source: $error',
    );
  }
  if (setAside case final aside?) {
    await _deleteOrWarn(
      aside,
      logger,
      (error) => 'The app replaced ${target.path}, but the old files could '
          'not be deleted from ${aside.path}: $error',
    );
  }
}

/// How many times [_deleteToolFiles] tries to delete a file of the tools.
const _toolFileAttempts = 5;

/// How long [_deleteToolFiles] waits before it tries again.
const _toolFileWait = Duration(milliseconds: 500);

/// Deletes the [flutterToolFiles] of the app in [source].
///
/// A process that the steps before this stage started may still write to
/// such a file. A directory that gets a new file while it is being deleted
/// fails the deletion ("Directory not empty"), and Windows refuses to delete
/// a file that a process has open, so it tries again for a moment before it
/// gives up.
Future<void> _deleteToolFiles(FileSystem fileSystem, String source) async {
  for (final path in flutterToolFiles) {
    final entity = fileSystem.path.joinAll([source, ...path.split('/')]);
    for (var attempt = 1;; attempt++) {
      try {
        final type = fileSystem.typeSync(entity, followLinks: false);
        if (type == FileSystemEntityType.directory) {
          await fileSystem.directory(entity).delete(recursive: true);
        } else if (type != FileSystemEntityType.notFound) {
          await fileSystem.file(entity).delete();
        }
        break;
      } on FileSystemException {
        if (attempt == _toolFileAttempts) rethrow;
        await Future<void>.delayed(_toolFileWait);
      }
    }
  }
}

/// Makes way at [target] for the app: deletes an empty directory there,
/// and sets aside a directory that the app replaces, which it returns.
///
/// Throws a [_TargetTaken] if the target is a file, or a directory that is
/// not empty and that the app does not replace.
Future<Directory?> _clearTarget(
  FileSystem fileSystem,
  TargetDecision target,
) async {
  final destination = fileSystem.directory(target.path);
  final type = fileSystem.typeSync(target.path);
  if (type == FileSystemEntityType.directory) {
    if (destination.listSync().isEmpty) {
      await destination.delete();
    } else if (target.replaceExisting) {
      final aside = await _freeSibling(destination, 'replaced');
      await destination.rename(aside);
      return fileSystem.directory(aside);
    } else {
      throw const _TargetTaken('appeared while the app was being generated');
    }
  } else if (type != FileSystemEntityType.notFound) {
    throw const _TargetTaken('is a file');
  }
  return null;
}

/// What [_clearTarget] throws when the target holds what the app may not
/// replace.
final class _TargetTaken implements Exception {
  const _TargetTaken(this.what);

  /// What is at the target, said after its path.
  final String what;
}

/// A path next to [directory] that nothing has, marked with [purpose].
Future<String> _freeSibling(Directory directory, String purpose) async {
  final fileSystem = directory.fileSystem;
  var index = 1;
  while (true) {
    final candidate = '${directory.path}.smf-$purpose-$index';
    if (fileSystem.typeSync(candidate) == FileSystemEntityType.notFound) {
      return candidate;
    }
    index++;
  }
}

/// The app next to its place, and whether it is a copy of the app in its
/// temporary directory.
typedef _Staged = ({Directory app, bool copied});

/// Moves the app in [source] next to [destination], under a name that
/// nothing has: renames it, or, if a rename cannot move it, as between file
/// systems, copies it there.
///
/// Throws a [GenerationFailedException] if neither works; [source] then
/// still has the app, and a partial copy that cannot be deleted is a
/// warning of [logger].
Future<_Staged> _stage(
  Directory source,
  Directory destination,
  SmfLogger logger,
) async {
  final app = destination.fileSystem.directory(
    await _freeSibling(destination, 'new'),
  );
  try {
    await source.rename(app.path);
    return (app: app, copied: false);
  } on FileSystemException {
    // Renaming does not cross file systems; copy instead.
  }
  try {
    await _copy(source, app);
  } on Object catch (error) {
    await _deleteCopy(app, logger);
    throw GenerationFailedException(
      'The app could not be moved to ${destination.path}, so it stays in '
      '${source.path}: $error',
    );
  }
  return (app: app, copied: true);
}

/// Puts things back after [error] stopped the move of the app in [staged]
/// into [target]: the directory that the move set aside, [setAside], and
/// the app. Returns the error that says why and where both are.
Future<GenerationFailedException> _takeBack(
  Object error,
  _Staged staged,
  Directory? setAside, {
  required String source,
  required TargetDecision target,
  required SmfLogger logger,
}) async {
  String? stillAside;
  if (setAside != null) {
    try {
      await setAside.rename(target.path);
    } on FileSystemException {
      stillAside = setAside.path;
    }
  }
  final appIn = await _unstage(staged, source, logger);
  final why = error is _TargetTaken
      ? '${target.path} ${error.what}, so the app stays in $appIn.'
      : 'The app could not be moved to ${target.path}, so it stays in '
          '$appIn: $error';
  return GenerationFailedException(
    stillAside == null
        ? why
        : '$why\nThe directory it was to replace is at $stillAside.',
  );
}

/// Takes back the app that [_stage] put next to its place, and returns
/// where the app is then: a copy is deleted, since [source] still has the
/// app, and an app that a rename moved goes back to [source], or stays
/// where it is if it cannot.
Future<String> _unstage(
  _Staged staged,
  String source,
  SmfLogger logger,
) async {
  if (staged.copied) {
    await _deleteCopy(staged.app, logger);
    return source;
  }
  try {
    await staged.app.rename(source);
    return source;
  } on FileSystemException {
    return staged.app.path;
  }
}

/// Deletes [copy], a copy of the app next to its place, if there is one,
/// or warns that it cannot.
Future<void> _deleteCopy(Directory copy, SmfLogger logger) async {
  if (copy.existsSync()) {
    await _deleteOrWarn(
      copy,
      logger,
      (error) => 'The copy of the app at ${copy.path} could not be deleted: '
          '$error',
    );
  }
}

/// Deletes [directory], or warns with the [warning] of the error if it
/// cannot, since the app is safe either way.
Future<void> _deleteOrWarn(
  Directory directory,
  SmfLogger logger,
  String Function(FileSystemException error) warning,
) async {
  try {
    await directory.delete(recursive: true);
  } on FileSystemException catch (error) {
    logger.warn(warning(error));
  }
}

/// Copies the files, directories and links of [source] into [destination].
Future<void> _copy(Directory source, Directory destination) async {
  final context = source.fileSystem.path;
  final fileSystem = destination.fileSystem;
  await destination.create(recursive: true);
  await for (final entity in source.list(recursive: true, followLinks: false)) {
    final path = context.join(
      destination.path,
      context.relative(entity.path, from: source.path),
    );
    switch (entity) {
      case final Directory _:
        await fileSystem.directory(path).create(recursive: true);
      case final File file:
        await fileSystem.file(path).parent.create(recursive: true);
        await file.copy(path);
      case final Link link:
        await fileSystem.link(path).parent.create(recursive: true);
        await fileSystem.link(path).create(await link.target());
    }
  }
}
