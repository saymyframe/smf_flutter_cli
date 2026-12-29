// The tools of a Mac with Xcode that the upload to TestFlight starts, as shell
// scripts, for a test on any machine with a shell. Each writes its arguments
// to the file FAKE_LOG. They keep to what the real ones do as far as the upload
// relies on it, and none asks Apple anything.
import 'dart:io';

/// The scripts by their names.
///
/// - `codesign` keeps what it signs an app with in a file of the app. With
///   `FAKE_SIGN`, it signs nothing and fails with that text.
/// - `plutil` prints a file that is a text already.
/// - `xcodebuild` exports an archive: it signs the app again with what the
///   signature in the archive asks for, as the real one does, so an archive
///   without a signature loses all of that without an error. `FAKE_EXPORT` is
///   the path of what it prints when it fails, `FAKE_LOST` an entitlement that
///   it leaves out, and `FAKE_PUSH` the environment of push messages that it
///   writes. With `FAKE_WAIT`, it never ends, and writes its process id there.
/// - `xcrun` runs altool alone: `FAKE_UPLOAD` is the path of what it prints,
///   and `FAKE_UPLOAD_EXIT` its exit code.
///
/// The last two fail without a file that has the key in `FAKE_KEY` and that
/// only its owner can read.
const _tools = {
  'codesign': r'''
echo "codesign $*" >> "$FAKE_LOG"
for path; do :; done
case "$1" in
  --force)
    if [ -n "$FAKE_SIGN" ]; then echo "$path: $FAKE_SIGN" >&2; exit 1; fi
    [ -d "$path" ] || exit 0
    mkdir -p "$path/_CodeSignature"
    if [ "$4" = --entitlements ]; then
      cp "$5" "$path/_CodeSignature/entitlements"
    else
      : > "$path/_CodeSignature/entitlements"
    fi ;;
  --verify)
    if [ -n "$FAKE_VERIFY" ]; then echo "$path: $FAKE_VERIFY" >&2; exit 1; fi
    [ -f "$path/_CodeSignature/entitlements" ] ;;
  --display)
    echo "Executable=$path/Runner" >&2
    if [ ! -f "$path/_CodeSignature/entitlements" ]; then
      echo "$path: code object is not signed at all" >&2; exit 1
    fi
    cat "$path/_CodeSignature/entitlements" ;;
  *) exit 2 ;;
esac
''',
  'plutil': r'''
[ "$1 $2 $3 $4" = "-convert xml1 -o -" ] && cat "$5"
''',
  'xcodebuild': r'''
echo "xcodebuild $*" >> "$FAKE_LOG"
[ "$1" = -exportArchive ] || exit 64
while [ $# -gt 0 ]; do
  case "$1" in
    -archivePath) archive=$2 ;;
    -exportPath) export=$2 ;;
    -authenticationKeyPath) key=$2 ;;
  esac
  shift
done
ls -l "$key" | cut -c1-10 >> "$FAKE_LOG"
cmp "$key" "$FAKE_KEY" || exit 64
if [ -n "$FAKE_WAIT" ]; then echo $$ > "$FAKE_WAIT"; exec sleep 120; fi
if [ -n "$FAKE_EXPORT" ]; then cat "$FAKE_EXPORT" >&2; exit 70; fi
mkdir -p "$export/Payload"
app="$export/Payload/Runner.app"
cp -R "$archive/Products/Applications/Runner.app" "$app"
codesign --display --entitlements - --xml "$app" 2> /dev/null |
  sed -e "s#<string>development</string>#<string>${FAKE_PUSH:-production}</string>#" \
    -e "s#<key>${FAKE_LOST:-none}</key>#<key>another</key>#" > "$export/entitlements"
if [ -s "$export/entitlements" ]; then
  codesign --force --sign - --entitlements "$export/entitlements" "$app"
else
  codesign --force --sign - "$app"
fi
(cd "$export" && zip -qry Runner.ipa Payload && rm -r Payload)
echo "Exported Runner to: $export"
echo "** EXPORT SUCCEEDED **"
''',
  'xcrun': r'''
echo "xcrun $*" >> "$FAKE_LOG"
[ "$1" = altool ] || exit 72
while [ $# -gt 0 ]; do
  case "$1" in --api-key) id=$2 ;; esac
  shift
done
key="$API_PRIVATE_KEYS_DIR/AuthKey_$id.p8"
ls -l "$key" | cut -c1-10 >> "$FAKE_LOG"
cmp "$key" "$FAKE_KEY" || exit 64
cat "$FAKE_UPLOAD" >&2
exit "$FAKE_UPLOAD_EXIT"
''',
};

/// What altool prints for an upload that works.
const uploadSucceeded = '''
Running altool at path '/Applications/Xcode.app/Contents/SharedFrameworks/ContentDelivery.framework/Resources/altool'...

2026-12-29 09:06:23.846 ERROR: [ContentDelivery.Uploader.772EC51480] Failed to create URL for 'CDUploaderStateInfoResumeFilePath'. The file doesn’t exist. (4) The file doesn’t exist.
2026-12-29 09:06:41.060  INFO: [ContentDelivery.Uploader.772EC51480]
==========================================
UPLOAD SUCCEEDED with no errors, 1 warning
Delivery UUID: 6f2b77d3-e4f5-469e-80b2-d8cbc12f72fc
==========================================
''';

/// The environment of a script that finds [tools], a directory of
/// [writeFakeXcode], before the tools of the machine. They write their calls to
/// the file [log], take the key in the file [key] alone, and altool prints the
/// text of the file [upload].
Map<String, String> environmentOf(
  Directory tools, {
  required String log,
  required String key,
  required String upload,
}) =>
    {
      'PATH': '${tools.path}:${Platform.environment['PATH']}',
      'FAKE_LOG': log,
      'FAKE_KEY': key,
      'FAKE_UPLOAD': upload,
      'FAKE_UPLOAD_EXIT': '0',
    };

/// Writes the tools with [names] into [directory].
void writeFakeXcode(Directory directory, {Iterable<String>? names}) {
  directory.createSync();
  for (final name in names ?? _tools.keys) {
    final file = File('${directory.path}/$name')
      ..writeAsStringSync('#!/bin/sh\n${_tools[name]!}');
    Process.runSync('chmod', ['755', file.path]);
  }
}
