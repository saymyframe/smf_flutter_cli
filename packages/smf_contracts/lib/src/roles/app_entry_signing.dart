part of 'app_entry.dart';

/// The section [AppEntryRole.signingHeading] of the README of the app of
/// [context]: how the developer makes an upload key and names it in
/// [AppEntryRole.uploadKeyFile], which builds it signs and why the others keep
/// the debug key, what to do about a lost key, and how to change the id of the
/// app.
///
/// The command that makes the key writes it outside the app, asks for the
/// password, so that neither the command nor the history of the shell has it,
/// and runs in bash, zsh and PowerShell alike.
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
      ? '\n\nThe id of this app is under `${AppIdentity.exampleOrg}`, which is '
          'for examples: Google Play takes no such app, so an app bundle of '
          '`$release` stops for the id too.'
      : '';

  return '''
Google Play takes an app bundle of `$release` only when your upload key signed it. A new app has none, so the debug key of your machine signs every build, and `flutter build appbundle --flavor $release` stops until you made one.

Make the key once:

```bash
keytool -genkeypair -v -keystore "\$HOME/upload-keystore.jks" -alias $_uploadKeyAlias -keyalg RSA -keysize 2048 -validity 10000
```

The command writes the key to `upload-keystore.jks` in your home directory, outside the app, and works in PowerShell on Windows too. It asks for a password: take only digits and the letters a to z, small or capital, since some versions of Java do not open a key whose password has others. Then it asks for your name and your organization, where Enter skips a question, and `yes` answers the last one. When the terminal does not find `keytool`, it is in the directory of the `java` that `flutter doctor -v` shows after "Java binary at".

Then write these four lines into `${AppEntryRole.uploadKeyFile}`, with the path of the key on your machine and your password, twice:

```properties
${AppEntryRole.storeFileProperty}=/Users/you/upload-keystore.jks
${AppEntryRole.storePasswordProperty}=<your password>
${AppEntryRole.keyAliasProperty}=$_uploadKeyAlias
${AppEntryRole.keyPasswordProperty}=<your password>
```

Write the whole path, with `/` on Windows too, such as `C:/Users/you/upload-keystore.jks`; the file knows no `~`. Git ignores the file. Keep the key and its password out of git, and keep a copy of both in a safe place, such as a password manager.

From then on, the upload key signs each release build of `$release`, the app bundle and the APK. Every other build keeps the debug key. A device takes an update of an app only with the key of the installed one, so `flutter run --release`, which builds `${defaultFlavor.name}`, still installs over your debug build. A service that knows an app by its key keeps knowing $others by the debug key, and CI builds them without your upload key.

A lost upload key does not cost you the app, since Google keeps the key that signs what users install. Make a new one. The owner of the account in the Play Console then asks Google there, under Play app signing, to reset the upload key.

### The id of the app

No store lets you change the id of an app after its first release.$example

While the app is new, generate it again with `--org`, which sets the id everywhere: `smf create ${context.appName} --org com.yourcompany`, with the same modules. To change the id by hand, change it in every place:

- Android: `applicationId` in `${AppEntryRole.gradleAppFile}`. The `namespace` next to it is the package of the Kotlin code, and may stay.
- iOS: every `PRODUCT_BUNDLE_IDENTIFIER` in `${AppEntryRole.xcodeProjectFile}`. Keep what follows the id there, such as `${defaultFlavor.idSuffix}`.
- The rest: search the app for $ids. Each file that has it, such as the setup of a service, needs the new id too. Then repeat the setup of each service that knows the app by its id.''';
}

/// The alias of the upload key in the command of the README.
const _uploadKeyAlias = 'upload';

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
