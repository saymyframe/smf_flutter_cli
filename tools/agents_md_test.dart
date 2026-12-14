// Checks the guides of the repository for AI coding agents: the root
// AGENTS.md, the AGENTS.md next to the code of a package or of CI, and the
// file of each role in packages/smf_contracts/doc/roles/.
//
// Claude Code loads the root guide whole into every session, through the
// root CLAUDE.md, and Codex reads 32 KiB of it by default, so the root
// stays within 32 KiB. A guide next to the code is loaded once an agent
// reads a file in its directory: Claude Code through the CLAUDE.md next to
// it, which imports it, and whole only up to 40,000 characters, its limit
// with a context of 200K tokens. Other agents find the guides in the list
// of the root, and the guide of a module links to the files of its roles.
// So a guide that grows past its limit fails here, and is split rather
// than read in part.
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'workspace.dart';

/// The most bytes of the root guide: what Codex reads by default.
const int rootLimit = 32 * 1024;

/// The most characters of any other guide: what Claude Code loads whole
/// when it reads a file in its directory, with a context of 200K tokens.
const guideLimit = 40000;

/// The directory of the files of the roles, from the root.
const rolesDirectory = 'packages/smf_contracts/doc/roles';

/// What the CLAUDE.md next to a guide has.
const claudeImport = '@AGENTS.md\n';

/// Whether [path], from the root, is the guide of the package of a module,
/// whose list in the root is the pattern of its path.
bool isModuleGuide(String path) =>
    RegExp(r'^packages/smf_modules/smf_\w+/AGENTS\.md$').hasMatch(path);

/// The problems of the sizes of the [guides], by their paths from the root,
/// with their lines ended as git keeps them.
List<String> sizeProblems(Map<String, String> guides) => [
      for (final MapEntry(key: path, value: raw) in guides.entries)
        if (raw.replaceAll('\r\n', '\n') case final text)
          if (path == 'AGENTS.md') ...[
            if (utf8.encode(text).length case final bytes
                when bytes > rootLimit)
              _rootTooLarge(bytes),
          ] else if (text.runes.length case final characters
              when characters > guideLimit)
            _guideTooLarge(path, characters),
    ];

String _rootTooLarge(int bytes) =>
    'AGENTS.md has $bytes bytes, more than $rootLimit: move what only some '
    'changes need into the guide of the package or the file of the role that '
    'it is about.';

String _guideTooLarge(String path, int characters) =>
    '$path has $characters characters, more than $guideLimit: split it, as '
    'by directory or by role.';

/// The problems of the CLAUDE.md next to each guide named AGENTS.md among
/// [guides], with [claudeOf] giving the text of the CLAUDE.md in a
/// directory, or `null` without one. A checkout on Windows may end the line
/// with `\r\n`, which git keeps as `\n`.
List<String> claudeProblems(
  Iterable<String> guides,
  String? Function(String directory) claudeOf,
) =>
    [
      for (final path in guides)
        if (path == 'AGENTS.md' || path.endsWith('/AGENTS.md'))
          if (claudeOf(_directoryOf(path))?.replaceAll('\r\n', '\n')
              case final text when text != claudeImport)
            text == null
                ? '${_pathIn(_directoryOf(path), 'AGENTS.md')} has no '
                    'CLAUDE.md next to it, so Claude Code does not load it.'
                : '${_pathIn(_directoryOf(path), 'CLAUDE.md')} is not just '
                    '${claudeImport.trim()}.',
    ];

/// The guides among [guides] that the [root] guide does not name by their
/// paths: every guide but the root and those of the packages of modules,
/// which the root names by the pattern of their paths.
List<String> unlistedGuides(String root, Iterable<String> guides) => [
      for (final path in guides)
        if (path != 'AGENTS.md' && !isModuleGuide(path) && !root.contains(path))
          '$path is not in the list of the guides of the root AGENTS.md.',
    ];

/// The links of the guide at [path] that lead nowhere: the relative ones
/// that [exists] does not find from the directory of the guide, but for
/// those in code, which are no links.
List<String> brokenLinks(
  String path,
  String text,
  bool Function(String target) exists,
) {
  final directory = _directoryOf(path);
  return [
    for (final match
        in RegExp(r'\]\(([^)\s]+)\)').allMatches(_withoutCode(text)))
      if (match.group(1)!.split('#').first case final target
          when target.isNotEmpty &&
              !target.contains('://') &&
              !target.startsWith('mailto:') &&
              !exists(
                _normalize(directory.isEmpty ? target : '$directory/$target'),
              ))
        '$path links to $target, which does not exist.',
  ];
}

/// The classes of roles that no file of a role names, among the [roles]
/// and the texts of the [files] of the roles.
List<String> rolesWithoutFile(Iterable<String> roles, Iterable<String> files) =>
    [
      for (final role in roles)
        if (!files.any((text) => text.contains('`$role`')))
          '$role has no file in $rolesDirectory that names it.',
    ];

/// [text] without its code: its fenced blocks and its spans.
String _withoutCode(String text) => text
    .replaceAll(RegExp('^```.*?^```', multiLine: true, dotAll: true), '')
    .replaceAll(RegExp('`[^`]*`'), '');

String _pathIn(String directory, String name) =>
    directory.isEmpty ? name : '$directory/$name';

String _directoryOf(String path) =>
    path.contains('/') ? path.substring(0, path.lastIndexOf('/')) : '';

String _normalize(String path) {
  final parts = <String>[];
  for (final part in path.split('/')) {
    if (part == '..') {
      if (parts.isEmpty) return '../$path';
      parts.removeLast();
    } else if (part != '.' && part.isNotEmpty) {
      parts.add(part);
    }
  }
  return parts.join('/');
}

/// The guides of the repository at [root], by their paths from it: every
/// AGENTS.md that git has or would add, but for the templates of the
/// bricks, and the files of the roles.
Map<String, String> guidesOf(String root) {
  final listed = Process.runSync(
    'git',
    ['ls-files', '--cached', '--others', '--exclude-standard'],
    workingDirectory: root,
  );
  if (listed.exitCode != 0) throw StateError('git ls-files: ${listed.stderr}');
  return {
    for (final path in '${listed.stdout}'.split('\n')..sort())
      if ((path == 'AGENTS.md' ||
              path.endsWith('/AGENTS.md') ||
              path.startsWith('$rolesDirectory/') && path.endsWith('.md')) &&
          !path.contains('/__brick__/') &&
          File('$root/$path').existsSync())
        path: File('$root/$path').readAsStringSync(),
  };
}

/// The classes that extend `Role` in the files of [directory].
List<String> roleClassesIn(String directory) => [
      for (final path in dartFilesIn(directory))
        for (final match in RegExp(r'class (\w+) extends Role<')
            .allMatches(File('$directory/$path').readAsStringSync()))
          match.group(1)!,
    ];

void main() {
  group('the guides of the repository', () {
    final root = repositoryRoot();
    final guides = guidesOf(root);

    test('have the root guide, guides of packages and files of roles', () {
      expect(guides.keys, contains('AGENTS.md'));
      expect(guides.keys.where(isModuleGuide), isNotEmpty);
      expect(
        guides.keys.where((path) => path.startsWith(rolesDirectory)),
        isNotEmpty,
      );
    });

    test(
        'are within their sizes: the root within 32 KiB, every other guide '
        'within 40,000 characters', () {
      expect(sizeProblems(guides), isEmpty);
    });

    test('each have a CLAUDE.md next to them that imports them', () {
      String? claudeOf(String directory) {
        final file = File(
          directory.isEmpty ? '$root/CLAUDE.md' : '$root/$directory/CLAUDE.md',
        );
        return file.existsSync() ? file.readAsStringSync() : null;
      }

      expect(claudeProblems(guides.keys, claudeOf), isEmpty);
    });

    test('are each in the list of the root guide', () {
      expect(unlistedGuides(guides['AGENTS.md']!, guides.keys), isEmpty);
    });

    test('link only to files and directories of the repository', () {
      bool exists(String target) =>
          FileSystemEntity.typeSync('$root/$target') !=
          FileSystemEntityType.notFound;

      expect(
        [
          for (final MapEntry(key: path, value: text) in guides.entries)
            ...brokenLinks(path, text, exists),
        ],
        isEmpty,
      );
    });

    test('have one for each package of modules', () {
      expect(
        [
          for (final package in workspacePackages(root))
            if (package.declaresModules && package.published)
              if (!guides.containsKey('${package.path}/AGENTS.md'))
                '${package.path} has no AGENTS.md.',
        ],
        isEmpty,
      );
    });

    test('have a file that names each role', () {
      final roles = roleClassesIn('$root/packages/smf_contracts/lib/src/roles');
      expect(roles, isNotEmpty);
      expect(
        rolesWithoutFile(roles, [
          for (final MapEntry(key: path, value: text) in guides.entries)
            if (path.startsWith('$rolesDirectory/')) text,
        ]),
        isEmpty,
      );
    });
  });

  group('the checks of the guides find', () {
    test('a root over 32 KiB and another guide over 40,000 characters', () {
      expect(
        sizeProblems({
          'AGENTS.md': '${'a' * (rootLimit - 2)}\r\na',
          'packages/a/AGENTS.md': '${'é' * (guideLimit - 1)}\r\n',
        }),
        isEmpty,
      );
      // A character beyond ASCII takes two bytes, so the root counts bytes.
      expect(
        sizeProblems({
          'AGENTS.md': '${'a' * (rootLimit - 1)}é',
          'packages/a/AGENTS.md': 'a' * (guideLimit + 1),
        }),
        [
          startsWith('AGENTS.md has ${rootLimit + 1} bytes'),
          startsWith('packages/a/AGENTS.md has ${guideLimit + 1} characters'),
        ],
      );
    });

    test('a guide without a CLAUDE.md that imports it', () {
      final claude = {
        '': claudeImport,
        'packages/a': '@AGENTS.md\r\n',
        'packages/b': '@AGENTS.md\n@other.md\n',
      };
      expect(
        claudeProblems(
          [
            'AGENTS.md',
            'packages/a/AGENTS.md',
            'packages/b/AGENTS.md',
            'packages/c/AGENTS.md',
            '$rolesDirectory/auth.md',
          ],
          (directory) => claude[directory],
        ),
        [
          'packages/b/CLAUDE.md is not just @AGENTS.md.',
          startsWith('packages/c/AGENTS.md has no CLAUDE.md'),
        ],
      );
    });

    test('a guide that the root does not list, but those of modules', () {
      expect(
        unlistedGuides(
          'See `packages/smf_pipeline/AGENTS.md` and '
          '[auth]($rolesDirectory/auth.md).',
          [
            'AGENTS.md',
            'packages/smf_pipeline/AGENTS.md',
            'packages/smf_modules/smf_dio/AGENTS.md',
            '$rolesDirectory/auth.md',
            '$rolesDirectory/push.md',
            'packages/smf_flutter_cli/AGENTS.md',
          ],
        ),
        [
          startsWith('$rolesDirectory/push.md is not in the list'),
          startsWith('packages/smf_flutter_cli/AGENTS.md is not in the list'),
        ],
      );
    });

    test('a relative link that leads nowhere, and no other link', () {
      const exist = 'exist.';
      final files = {'AGENTS.md', 'packages/a/README.md', 'packages/b'};
      expect(
        brokenLinks(
          'packages/a/AGENTS.md',
          '[root](../../AGENTS.md), [readme](README.md#usage), '
              '[b](../b), [site](https://doc.saymyframe.com), [top](#top), '
              '[gone](../c/AGENTS.md), `[code](../d)`, '
              '[also gone](../../../AGENTS.md) and\n```\n[block](../e)\n```\n',
          files.contains,
        ),
        [
          'packages/a/AGENTS.md links to ../c/AGENTS.md, which does not exist.',
          'packages/a/AGENTS.md links to ../../../AGENTS.md, which does not $exist',
        ],
      );
    });

    test('a role that no file of a role names', () {
      expect(
        rolesWithoutFile(
          ['AuthRole', 'PushRole', 'EventsRole'],
          ['The role is `AuthRole`.', 'The roles are `EventsRole` and more.'],
        ),
        ['PushRole has no file in $rolesDirectory that names it.'],
      );
    });
  });
}
