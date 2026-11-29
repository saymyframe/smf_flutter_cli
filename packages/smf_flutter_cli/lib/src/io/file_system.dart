import 'dart:io' as io;

import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:smf_flutter_cli/src/io/interruption.dart';

/// The file system of the machine for a run, which gives each directory
/// that the run creates in the temporary directory of the machine to
/// [Interruption.deleteOnQuit], such as the directory that holds the app
/// until it moves to its place.
///
/// The pipeline and the modules reach the machine only through the host,
/// so this file system sees every such directory of a run.
final class IoFileSystem extends ForwardingFileSystem {
  /// Creates the file system of a run that `interruption` stops, over
  /// `delegate`, by default that of the machine.
  IoFileSystem(this._interruption, [super.delegate = const LocalFileSystem()]);

  final Interruption _interruption;

  @override
  Directory get systemTempDirectory =>
      _TemporaryRoot(this, delegate.systemTempDirectory, _interruption);
}

/// The temporary directory of the machine, which gives each directory that
/// is created in it to the interruption of the run.
final class _TemporaryRoot
    extends ForwardingFileSystemEntity<Directory, io.Directory>
    with ForwardingDirectory<Directory> {
  _TemporaryRoot(this.fileSystem, this.delegate, this._interruption);

  @override
  final FileSystem fileSystem;

  @override
  final Directory delegate;

  final Interruption _interruption;

  @override
  Future<Directory> createTemp([String? prefix]) async =>
      _created(await super.createTemp(prefix));

  @override
  Directory createTempSync([String? prefix]) =>
      _created(super.createTempSync(prefix));

  Directory _created(Directory directory) {
    _interruption.deleteOnQuit(directory);
    return directory;
  }

  @override
  Directory wrapDirectory(io.Directory delegate) =>
      fileSystem.directory(delegate.path);

  @override
  File wrapFile(io.File delegate) => fileSystem.file(delegate.path);

  @override
  Link wrapLink(io.Link delegate) => fileSystem.link(delegate.path);

  @override
  Directory childDirectory(String basename) =>
      fileSystem.directory(fileSystem.path.join(path, basename));

  @override
  File childFile(String basename) =>
      fileSystem.file(fileSystem.path.join(path, basename));

  @override
  Link childLink(String basename) =>
      fileSystem.link(fileSystem.path.join(path, basename));
}
