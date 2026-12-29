part of 'app_entry.dart';

/// The section [AppEntryRole.signingHeading] of the README of the app of
/// [context]: how the developer makes an upload key and names it in
/// [AppEntryRole.uploadKeyFile], which builds it signs and why the others keep
/// the debug key, what to do about a lost key, and how to change the id of the
/// app. An app with an id under [AppIdentity.exampleOrg] starts with the id,
/// since the developer may generate it again for another one, which deletes
/// the file that names the key.
///
/// The command that makes the key writes it outside the app, asks for the
/// password, so that neither the command nor the history of the shell has it,
/// and runs in bash, zsh and PowerShell alike. A machine with Android Studio
/// alone has a `keytool` only inside it, whose path has spaces, and that of
/// macOS itself only says that there is no Java.
String _signingSection(ModuleContext context) {
  final identity = context.appIdentity;
  const defaultFlavor = AppEntryRole.defaultFlavor;
  final release = AppEntryRole.releaseFlavor.name;
  final others = [
    for (final flavor in AppEntryRole.flavors)
      if (flavor != AppEntryRole.releaseFlavor) '`${flavor.name}`',
  ].join(' and ');
  final ids = {
    '`${identity.androidApplicationId}`',
    '`${identity.iosBundleId}`',
  }.join(' and ');
  final example = identity.isExample
      ? 'Give the app an id of your own before you make the key. The id of '
          'this app is under `${AppIdentity.exampleOrg}`, which is for '
          'examples: Google Play takes no such app, so an app bundle of '
          '`$release` stops for the id before it asks for the key. The part '
          '"$_idHeading" below tells how to change it.\n\n'
      : '';

  return '''
${example}Google Play takes an app bundle of `$release` only when your upload key signed it. A new app has none, so the debug key of your machine signs every build, and `flutter build appbundle --flavor $release` stops until you made one.

Make the key once:

```bash
keytool -genkeypair -v -keystore "\$HOME/upload-keystore.jks" -alias ${AppEntryRole.uploadKeyAlias} -keyalg RSA -keysize 2048 -validity 10000
```

The command writes the key to `upload-keystore.jks` in your home directory, outside the app, and works in PowerShell on Windows too. When that file is there already, as when you made one for another app, give the new one another name, in the command and in the lines below. It asks for a password: take only digits and the letters a to z, small or capital, since some versions of Java do not open a key whose password has others. Then it asks for your name and your organization, where Enter skips a question, and `yes` answers the last one.

When the terminal does not find `keytool`, or macOS is unable to locate a Java Runtime, take the one of Android Studio. In place of `keytool`, write `"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool"` on macOS, and `& "C:\\Program Files\\Android\\Android Studio\\jbr\\bin\\keytool"` in PowerShell, each with its quotes. When it is not there, `flutter doctor -v` shows the `java` that Flutter uses after "Java binary at", and `keytool` is in the same directory.

Then write these four lines into `${AppEntryRole.uploadKeyFile}`, with the path of the key on your machine and your password, twice:

```properties
${AppEntryRole.storeFileProperty}=/Users/you/upload-keystore.jks
${AppEntryRole.storePasswordProperty}=<your password>
${AppEntryRole.keyAliasProperty}=${AppEntryRole.uploadKeyAlias}
${AppEntryRole.keyPasswordProperty}=<your password>
```

Write the whole path, with `/` on Windows too, such as `C:/Users/you/upload-keystore.jks`; the file knows no `~`. Git ignores the file. Keep the key and its password out of git, and keep a copy of both in a safe place, such as a password manager.

From then on, the upload key signs each release build of `$release`, the app bundle and the APK. Every other build keeps the debug key. A device takes an update of an app only with the key of the installed one, so `flutter run --release`, which builds `${defaultFlavor.name}`, still installs over your debug build. A service that knows an app by its key keeps knowing $others by the debug key of your machine.

A lost upload key does not cost you the app, nor does a forgotten password, since Google keeps the key that signs what users install. Make a new one, in a file with another name, and put it into `${AppEntryRole.uploadKeyFile}`. The owner or an admin of the account in the Play Console then asks Google to reset the upload key, under Protected with Play > Play Store protection > Manage Play app signing. Google asks for the certificate of the new key as a PEM file, and [its help](https://support.google.com/googleplay/android-developer/answer/9842756) has the command that makes one.

### $_idHeading

No store lets you change the id of an app after its first release.

While the app is new, generate it again with `--org`, which sets the id everywhere: run `smf create ${context.appName} --org com.yourcompany`, with the same modules, in the directory above that of the app, and choose to replace it. This deletes the old directory with all that it has: your changes, its git history and the files that git ignores, such as `${AppEntryRole.uploadKeyFile}`.

To change the id by hand, change it in every place:

- Android: `applicationId` in `${AppEntryRole.gradleAppFile}`. Leave the `namespace` next to it and the `package` line of `MainActivity.kt` as they are: they name the Kotlin code, not the app, and the app crashes at its start when only one of them changes.
- iOS: every `PRODUCT_BUNDLE_IDENTIFIER` in `${AppEntryRole.xcodeProjectFile}`. Keep what follows the id there, such as `${defaultFlavor.idSuffix}`.
- The rest: search the app for $ids. Every other file that has it, such as the setup of a service, needs the new id too. Then repeat the setup of each service that knows the app by its id.''';
}

/// The heading of the part of the section on the id of the app.
const _idHeading = 'The id of the app';

/// The problem of the Gradle file of the app of [input] that does not read
/// the upload key of the app: one that does not name
/// [AppEntryRole.uploadKeyFile], or lacks one of the names of the file, each
/// as a string of its code, not in a comment.
List<SmfIssue> _checkUploadKey(StructuralRuleInput<AppEntryData> input) {
  const path = AppEntryRole.gradleAppFile;
  final text = input.texts[path];
  if (text == null) return const [];
  final code = _withoutKotlinComments(text);
  final file = AppEntryRole.uploadKeyFile.split('/').last;
  final missing = [
    if (!code.contains('$file"')) file,
    for (final name in AppEntryRole.uploadKeyProperties)
      if (!code.contains('"$name"')) name,
  ];
  if (missing.isEmpty) return const [];
  return [
    SmfIssue(
      '$path does not name ${missing.map((name) => '"$name"').join(', ')}, so '
      'the upload key that the developer names in '
      '${AppEntryRole.uploadKeyFile} cannot sign the app for Google Play.',
      hint: 'Read the Java properties file ${AppEntryRole.uploadKeyFile} in '
          'the Gradle file of the app, and sign each release build of '
          'AppEntryRole.releaseFlavor with the key that it names; see '
          'AppEntryRole.uploadKeyFile.',
      origin: input.owners[path],
      path: path,
    ),
  ];
}

/// The Kotlin code [text] without its comments.
String _withoutKotlinComments(String text) =>
    text.replaceAll(RegExp(r'/\*.*?\*/|//[^\n]*', dotAll: true), '');
