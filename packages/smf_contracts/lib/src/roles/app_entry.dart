import 'dart:convert';

import 'package:meta/meta.dart';
import 'package:smf_contracts/bundles/app_entry_role_bundle.dart';
import 'package:smf_contracts/smf_contracts.dart';

part 'app_entry_flavors.dart';
part 'app_entry_guide.dart';
part 'app_entry_native.dart';
part 'app_entry_signing.dart';

/// The app entry role; see [AppEntryRole].
const appEntryRole = AppEntryRole._();

/// The role of the app's entry point: `main()`, the start-up sequence and
/// the native project files.
///
/// Every app has exactly one provider, the scaffold module, which generates:
/// - `lib/main.dart`, whose `main()` calls
///   `WidgetsFlutterBinding.ensureInitialized()`, then awaits `bootstrap()`
///   in a `try` statement, then calls `runApp()`; the clause of that
///   statement that catches every error calls [showFailedStart] and runs no
///   root of the app;
/// - `lib/bootstrap.dart`, whose `Future<void> bootstrap()` runs the
///   start-up code of all modules and imports neither `material` nor
///   `cupertino`;
/// - [fallbackStartScreen], the screen that an app starts on when no route
///   starts it, in such an app only;
/// - the project of each platform of the app ([AppIdentity.platforms]), at
///   the paths of Flutter's templates, such as [androidManifestFile] and
///   [xcodeProjectFile]; the iOS project also has [iosEntitlementsFile],
///   which the app target signs with, and its app delegate in Swift,
///   [appDelegateFile];
/// - the three native flavors of [flavors], in the project of each platform,
///   of which `default-flavor` in the pubspec names [defaultFlavor], so that
///   a command of the `flutter` tool without `--flavor` builds that one; the
///   structural rule `app_entry.flavors` holds a provider to them;
/// - [readmeFile], the README of the app, which says under its title that
///   Say My Frame generated the app, with the line [generatedWith];
/// - [gitignoreFile], which keeps out of git what Flutter and its tools
///   write, followed by the patterns of the modules ([gitignore]).
///
/// The provider builds the root of the app, inside the [rootWrappers], as a
/// `MaterialApp`, or a `MaterialApp.router` when the router role is present.
/// So the screens of every module have the Material ancestors they rely
/// on, such as the theme of the app and `MaterialLocalizations`.
///
/// The provider creates that `MaterialApp` in the `build` of a widget and
/// evaluates the expressions of the [appArgs] there. So `context` in such
/// an expression is the `BuildContext` of that widget, which is below the
/// [rootWrappers], and the root rebuilds when an inherited widget that the
/// expression read notifies. The rules of the role check both places. Its
/// module rules check that the tags of the [rootWrappers] are in the body
/// of `main()` in [mainFile], which runs the root widget inside them. Its
/// structural rules check that the provider creates a `MaterialApp`, and
/// every one of its code in `lib/` in a method
/// `build(BuildContext context)` of a class, since they cannot tell which
/// of them is the root.
///
/// The role's template generates the guide for coding agents that work on
/// the app, whichever module provides the role: [agentsFile], with a
/// section for each role and module of the app that has notes for them
/// (see [agentSections]), and [claudeFile], which gives the same guide to
/// the agents that read that file instead. The structural rule
/// `app_entry.agent_guide_paths` checks the paths that the guide names
/// below the top-level directories of a Flutter project, and its paths to
/// Dart files: each is a file or a directory of the app.
///
/// The template also tells the system which icons of the status bar suit
/// the theme of the app, on every screen: it generates [statusBarIconsFile]
/// with the widget `StatusBarIcons`, which reads the brightness of the
/// theme below the root `MaterialApp` and asks for dark icons on a light
/// theme and for light ones on a dark theme, and [statusBarIconsTestFile],
/// a widget test of it, and puts the widget into [appBuilder]. So a screen
/// without an app bar tells nothing of the status bar itself, in an app
/// with a module that provides the theme and in one without it; a screen
/// with an `AppBar` gets the icons that suit its bar. The test is in every
/// app, so `flutter test` has a test to run in an app whose modules bring
/// none.
///
/// A user who asked the device for less motion gets it in the whole app:
/// the template generates [reducedMotionFile] with the widget
/// `ReducedMotion`, and [reducedMotionTestFile], a widget test of it, and
/// puts the widget into [rootWrappers]. So below the root
/// `MediaQuery.disableAnimationsOf(context)` is true for "Remove
/// animations" of Android, as Flutter has it, and for Reduce Motion of iOS,
/// which no Flutter puts there, and it follows both while the app runs.
/// Code that moves something asks it alone, on every platform. A module
/// whose own wrapper of the root moves something requires this role, which
/// puts the wrapper below the widget (see [rootWrappers]). A provider gives
/// the routes no `MediaQuery` of its own from the view, which would hide that
/// answer. Only a running app shows it: the CLI keeps the test of the role
/// that does, `reduced_motion`.
///
/// When the start-up fails, the app shows why, in place of the splash
/// screen of the system, which would otherwise stay: the template of the
/// role generates [failedStartFile], whose [showFailedStart] runs
/// [failedStartApp] and reports the error to `FlutterError.onError`, so the
/// handlers that the start-up set up before it failed, such as those of
/// crash reporting, hear of it. The screen needs nothing of the start-up,
/// so it has neither the theme nor the texts of the app, and is in English.
/// It shows the error and its stack trace only in a debug build. The
/// structural rule `app_entry.main_sequence` checks that `main()` catches
/// every error of `bootstrap()` and calls [showFailedStart] then, that no
/// clause before keeps the app on the splash screen, and that no `runApp()`
/// in a clause or a `finally` block runs the root over the screen. Whether
/// `main()` stops after it only a running app shows: the fixture registry
/// keeps the test of the role that does, `failed_start`.
///
/// The template also writes [infoPlistTextsFile], a String Catalog with the
/// texts of keys of `Info.plist` in the other languages of the app, which
/// only the template of the [LocalizationRole] gives it (see
/// [infoPlistTexts]): every provider builds the catalog in its iOS app.
///
/// A module stops a build of the app for a store while the app is not
/// ready to ship, such as while it has the sample id of a service, with a
/// check of [androidStoreChecks] or [iosStoreChecks]. The checks run only on
/// a build for a store of [releaseFlavor], so a release APK and an archive
/// that Xcode does not sign still build, as CI builds them. The archive of a
/// release to TestFlight is one of those, so the scripts of the [CiRole] run
/// the checks of [iosStoreChecksFile] before that build.
///
/// The developer signs what goes to Google Play with an upload key, which
/// [uploadKeyFile] names, a file that a new app does not have. Every provider
/// reads it in [gradleAppFile] and keeps to what [uploadKeyFile] says: which
/// builds the key signs, and what a build for Google Play checks of the app
/// itself before it compiles. The template of the role tells in the section
/// [signingHeading] of [readmeFile] how to make the key, and the structural
/// rule `app_entry.upload_key` checks that the Gradle file reads each name of
/// the file.
///
/// The role takes one kind of data, [AppEntryData], from every module: an
/// [AndroidKeepRule] of a module whose library R8 would break in a release
/// build of the Android app, such as one that creates a class by its name.
/// The template writes the rules into [androidKeepRulesFile], only in an
/// app with such rules, so an app without them has the files of
/// `flutter create`.
///
/// In an app with steps of the setup that its developer does by hand (see
/// [ManualStep]), the template lists them in the section [setupHeading] of
/// [readmeFile], the first of its sections, and tells coding agents in the
/// note of the role that only a person does them. The role publishes one
/// such step itself, [iosAppIdStep], which every contributor of an
/// entitlement of [paidTeamEntitlements] lists.
///
/// The keyed sockets of the native files, of [gitignoreFile] and of the
/// README, [mainActivityIntentFilters],
/// [androidManifestApplicationComponents], [iosAppDelegateLaunch],
/// [iosAppDelegateEngine] and both places of [androidCoreLibraryDesugaring]
/// render complete lines, so their tags stand alone at the start of a line
/// of their file, like the tags of [PipelineSockets]. The tag of
/// [iosDeploymentTarget] stands where the version goes, as in
/// `IPHONEOS_DEPLOYMENT_TARGET = {{{tag}}};`. The module rules of the role
/// check these tags in the templates of its provider, the element of the
/// Android manifest that holds each tag of the manifest, and the places of
/// the tags of [iosAppDelegateLaunch] and [iosAppDelegateEngine] in their
/// methods, and its structural rules check that the native files name every
/// key once, that the app target signs with [iosEntitlementsFile], and that
/// an app with an entitlement of [paidTeamEntitlements] lists
/// [iosAppIdStep].
///
/// Unlike other roles, its sockets and symbols are open to every module
/// (see [openToAllModules]), so any module can take part in start-up.
final class AppEntryRole extends Role<AppEntryData> {
  const AppEntryRole._();

  /// The path of the file with `main()`.
  static const mainFile = 'lib/main.dart';

  /// The path of the file with `bootstrap()`.
  static const bootstrapFile = 'lib/bootstrap.dart';

  /// The path of the file with [fallbackStartScreen].
  static const fallbackStartScreenFile =
      'lib/core/app/fallback_start_screen.dart';

  /// The path of the manifest of the Android app.
  static const androidManifestFile = 'android/app/src/main/AndroidManifest.xml';

  /// The path of the Gradle settings of the Android project.
  static const gradleSettingsFile = 'android/settings.gradle.kts';

  /// The path of the Gradle build script of the Android app module.
  static const gradleAppFile = 'android/app/build.gradle.kts';

  /// The path of the rules that R8 keeps when it shrinks a release build
  /// of the Android app, which Flutter's Gradle plugin adds to that build
  /// when the file exists.
  ///
  /// The template of the role writes it, whichever module provides the
  /// role, from the [AndroidKeepRule]s that the modules and the templates
  /// of roles give the role, and only in an app with such rules.
  static const androidKeepRulesFile = 'android/app/proguard-rules.pro';

  /// The path of the `Info.plist` of the iOS app.
  static const infoPlistFile = 'ios/Runner/Info.plist';

  /// The path of the Xcode project of the iOS app.
  static const xcodeProjectFile = 'ios/Runner.xcodeproj/project.pbxproj';

  /// The path of the entitlements of the iOS app; see [iosEntitlements].
  static const iosEntitlementsFile = 'ios/Runner/Runner.entitlements';

  /// The path of the String Catalog of the texts of `Info.plist` in other
  /// languages than English; see [infoPlistTexts].
  static const infoPlistTextsFile = 'ios/Runner/InfoPlist.xcstrings';

  /// The path of the shell script with the checks of a build of the iOS app
  /// for the App Store; see [iosStoreChecks].
  static const iosStoreChecksFile = 'ios/Runner/store_checks.sh';

  /// The path of the app delegate of the iOS app, in Swift; see
  /// [iosAppDelegateLaunch] and [iosAppDelegateEngine].
  static const appDelegateFile = 'ios/Runner/AppDelegate.swift';

  /// The path of the README of the app.
  static const readmeFile = 'README.md';

  /// The path of the `.gitignore` of the app; see [gitignore].
  static const gitignoreFile = '.gitignore';

  /// The line of [readmeFile] that says that Say My Frame generated the
  /// app, with a link to its documentation.
  ///
  /// The provider writes it on a line of its own under the title of the
  /// README, before the first section, and the structural rule
  /// `app_entry.readme_generated_with` checks that it is there. So a search
  /// for the line finds the published apps that kept it. The developer of
  /// the app may remove it.
  static const generatedWith =
      'Generated with [Say My Frame](https://doc.saymyframe.com).';

  /// The heading of the section of [readmeFile] in which the template of
  /// the role lists the steps of the setup that the developer of the app
  /// does by hand, since no command can do them (see [ManualStep]), with
  /// the link to their guide when the run has one (see
  /// [RoleHookInput.manualSetup]).
  ///
  /// Only an app with such steps has the section, which comes before the
  /// other sections of [readmeSections]. No other contributor writes it:
  /// a step by hand is a [ManualStep] of its contributor, which the section
  /// lists.
  static const setupHeading = 'Finish the setup';

  /// The heading of the section of [readmeFile] in which the template of
  /// the role tells of the [flavors] of the app.
  static const flavorsHeading = 'Flavors';

  /// The heading of the section of [readmeFile] in which the provider tells
  /// where each flavor is in its native projects, for a developer who renames,
  /// adds or removes one. It follows the section [flavorsHeading].
  static const flavorProjectsHeading = 'Flavors in the native projects';

  /// The heading of the section of [readmeFile] in which the template of
  /// the role tells how the developer signs the app for Google Play (see
  /// [uploadKeyFile]), and how to change the id of the app. The messages of
  /// the checks of a provider name it. It follows the section
  /// [flavorProjectsHeading].
  static const signingHeading = 'Signing';

  /// The heading of the section of [readmeFile] in which the template of
  /// the role tells what the app does when its start-up fails (see
  /// [showFailedStart]). It follows the section [signingHeading].
  static const failedStartHeading = 'When the start-up fails';

  /// The path of the guide for coding agents that work on the app; see
  /// [agentSections].
  static const agentsFile = 'AGENTS.md';

  /// The path of the file that gives [agentsFile] to the agents that read
  /// `CLAUDE.md` instead: its whole content is `@AGENTS.md`.
  static const claudeFile = 'CLAUDE.md';

  /// The path of the file with `StatusBarIcons`, the widget that the
  /// template of the role puts around the content of every route (see
  /// [appBuilder]), which asks the system for the icons of the status bar
  /// that suit the theme.
  static const statusBarIconsFile = 'lib/core/app/status_bar_icons.dart';

  /// The path of the widget test of `StatusBarIcons` (see
  /// [statusBarIconsFile]), which the template of the role generates in
  /// every app, so that `flutter test` has a test to run in an app whose
  /// modules bring none.
  static const statusBarIconsTestFile =
      'test/core/app/status_bar_icons_test.dart';

  /// The path of the file with `ReducedMotion`, the widget that the template
  /// of the role puts around the root of the app (see [rootWrappers]), which
  /// makes `MediaQuery.disableAnimationsOf(context)` true for Reduce Motion
  /// of iOS too.
  static const reducedMotionFile = 'lib/core/app/reduced_motion.dart';

  /// The path of the widget test of `ReducedMotion` (see
  /// [reducedMotionFile]), which the template of the role generates in every
  /// app.
  static const reducedMotionTestFile = 'test/core/app/reduced_motion_test.dart';

  /// The path of the file with [showFailedStart] and [failedStartApp], what
  /// the app shows when its start-up fails, which the template of the role
  /// generates in every app.
  static const failedStartFile = 'lib/core/app/failed_start.dart';

  /// The native flavors of every app, in the order from development to the
  /// stores: a constant of the role rather than an option, so that every
  /// app has the same ones.
  static const List<AppFlavor> flavors = [
    _devFlavor,
    _stagingFlavor,
    _prodFlavor,
  ];

  /// The flavor that a command of the `flutter` tool without `--flavor`
  /// builds, also in release mode.
  static const AppFlavor defaultFlavor = _devFlavor;

  /// The flavor that a build for the stores names, which has the id of the
  /// app itself.
  static const AppFlavor releaseFlavor = _prodFlavor;

  /// The Gradle task of a build of the app for Google Play: the app bundle
  /// of [releaseFlavor] in release mode, such as `bundleProdRelease`, which
  /// `flutter build appbundle --flavor prod` runs. The checks of
  /// [androidStoreChecks] run before it, between those of the provider (see
  /// [uploadKeyFile]).
  static String get androidStoreBuildTask =>
      'bundle${releaseFlavor.name[0].toUpperCase()}'
      '${releaseFlavor.name.substring(1)}Release';

  /// The path of the file that names the upload key of the app, the key that
  /// signs what its developer uploads to Google Play: a Java properties file
  /// in UTF-8 with the names of [uploadKeyProperties], those of the guide of
  /// Flutter. The developer writes it on their machine, and CI on its own. A
  /// new app does not have it, and the provider keeps it out of git.
  ///
  /// Every provider of the role reads it in [gradleAppFile], and takes none of
  /// its values from anywhere else, such as from a variable of the process. A
  /// name with an empty value counts as one without a value. A file that does
  /// not load, such as one with the path `C:\Users\me\upload-keystore.jks`,
  /// whose `\u` starts an escape there, stops every build with a message that
  /// names the file and says to write its paths with `/`.
  ///
  /// With the file, the key signs each release build of [releaseFlavor], the
  /// app bundle and the APK. The debug key signs every other build, and every
  /// build of an app without the file. So `flutter run --release`, which
  /// builds [defaultFlavor], installs over a debug build, and CI builds the
  /// other flavors without the key.
  ///
  /// A build that asks for [androidStoreBuildTask] stops before anything
  /// compiles, in this order, while
  /// 1. the application id of the app is under [AppIdentity.exampleOrg]. The
  ///    id comes first, since the setup that a check of a module asks for may
  ///    depend on it, such as an app in the project of a service;
  /// 2. a check of a module stops it ([androidStoreChecks]);
  /// 3. the file names no key;
  /// 4. the key does not open with the values of the file, with a message that
  ///    starts with [uploadKeyDoesNotOpen].
  ///
  /// The last two do not stop a build that Android Studio signs with the key
  /// that its wizard asks for, which it gives to Gradle as the property
  /// `android.injected.signing.store.file`. Each message says what to do and
  /// names the section [signingHeading] of [readmeFile], and none shows a
  /// password. Only a build shows which key signs it, and that the checks
  /// stop it.
  static const uploadKeyFile = 'android/key.properties';

  /// The name in [uploadKeyFile] of the path of the keystore with the upload
  /// key. A relative path counts from the directory of [gradleAppFile].
  static const storeFileProperty = 'storeFile';

  /// The name in [uploadKeyFile] of the password of the keystore.
  static const storePasswordProperty = 'storePassword';

  /// The name in [uploadKeyFile] of the alias of the upload key in the
  /// keystore.
  static const keyAliasProperty = 'keyAlias';

  /// The name in [uploadKeyFile] of the password of the upload key, which is
  /// that of the keystore in a file without it.
  static const keyPasswordProperty = 'keyPassword';

  /// The names that a provider reads from [uploadKeyFile].
  static const List<String> uploadKeyProperties = [
    storeFileProperty,
    storePasswordProperty,
    keyAliasProperty,
    keyPasswordProperty,
  ];

  /// The alias of the upload key that the command of the section
  /// [signingHeading] makes. A developer may name another in [uploadKeyFile].
  /// Code that writes the file without the developer, such as a release from
  /// CI, takes this one, so that it asks for no alias.
  static const uploadKeyAlias = 'upload';

  /// What the message of a build for Google Play starts with whose upload key
  /// does not open, as with a wrong password (see [uploadKeyFile]).
  static const uploadKeyDoesNotOpen = 'The upload key does not open: ';

  /// The Xcode build configuration of an archive of the app for the App
  /// Store: that of [releaseFlavor] in release mode, such as `Release-prod`.
  /// The checks of [iosStoreChecks] run in it.
  static String get iosStoreBuildConfiguration =>
      'Release-${releaseFlavor.name}';

  /// The screen that an app starts on when no route starts it, created as
  /// `const FallbackStartScreen()`; import it with
  /// [RequiredSymbol.importRef].
  ///
  /// Only an app where [RouterRole.noStartRoute] holds has it: one without a
  /// router, which shows the screen as the home of its root, and one whose
  /// router has no route to start on, which builds the screen at `/`. Any
  /// other app has no file at [fallbackStartScreenFile]. So the provider
  /// contributes the file, and what only the screen needs, such as its
  /// texts and its test, under that condition (see
  /// [Contribution.whenChosen]).
  static const fallbackStartScreen = RequiredClass(
    'FallbackStartScreen',
    path: fallbackStartScreenFile,
    constConstructor: true,
    whenChosen: {RouterRole.noStartRoute},
  );

  /// `Future<void> bootstrap()`, which runs the start-up code of all modules
  /// before the app starts.
  static const bootstrap = RequiredFunction(
    'bootstrap',
    path: bootstrapFile,
    returnType: 'Future<void>',
  );

  /// `Future<void> main()`, the entry point of the app.
  static const main = RequiredFunction(
    'main',
    path: mainFile,
    returnType: 'Future<void>',
  );

  /// `void showFailedStart(Object error, StackTrace stackTrace)` of the
  /// template of the role, which `main()` calls when `bootstrap()` throws.
  ///
  /// It runs [failedStartApp] with the error, in place of the splash screen
  /// of the system, which would otherwise stay, and then reports the error
  /// to `FlutterError.onError`. So the handlers that the start-up set up
  /// before it failed, such as those of crash reporting, hear of it, and a
  /// test that runs `main()` fails on it.
  static const showFailedStart = RequiredFunction(
    'showFailedStart',
    path: failedStartFile,
    returnType: 'void',
    positionalArguments: 2,
  );

  /// The app that [showFailedStart] runs, created as
  /// `FailedStartApp(error: error, stackTrace: stackTrace)`: a screen that
  /// says that the app could not start, with the error and its stack trace
  /// when `showsError` holds, by default in a debug build only.
  ///
  /// It needs nothing of the start-up that failed, so it has neither the
  /// theme nor the texts nor the root wrappers of the app, and its texts are
  /// in English. Code that looks at the screen of a failed start, such as a
  /// test, finds it by its type and reads `error` and `stackTrace` from it.
  static const failedStartApp = RequiredClass(
    'FailedStartApp',
    path: failedStartFile,
    namedParameters: ['error', 'stackTrace', 'showsError'],
    constConstructor: true,
    getters: ['error', 'stackTrace'],
  );

  /// Start-up code that runs first in `bootstrap()`, before any platform
  /// service is set up.
  static const bootstrapEarly = SocketRef<CodeSocket>.role(
    appEntryRole,
    'bootstrap_early',
    CodeSocket(),
  );

  /// Start-up code that sets up platform services in `bootstrap()`, such
  /// as `await Firebase.initializeApp(...)` and `installCrashReporting()`.
  static const bootstrapPlatform = SocketRef<CodeSocket>.role(
    appEntryRole,
    'bootstrap_platform',
    CodeSocket(),
  );

  /// Start-up code that fills the DI container in `bootstrap()`, after the
  /// platform services: `await registerDependencies();`.
  static const bootstrapDi = SocketRef<CodeSocket>.role(
    appEntryRole,
    'bootstrap_di',
    CodeSocket(),
  );

  /// Start-up code that runs last in `bootstrap()`, when services are ready.
  static const bootstrapLate = SocketRef<CodeSocket>.role(
    appEntryRole,
    'bootstrap_late',
    CodeSocket(),
  );

  /// Widgets around the root widget in `runApp()`, such as Riverpod's
  /// `ProviderScope(child: ` and `)`; the first contribution is outermost.
  ///
  /// The provider has the tags of the socket in the body of `main()` in
  /// [mainFile], around the root widget that `main()` runs. So the widget
  /// that creates the root `MaterialApp` is below the wrappers, and the
  /// expressions of the [appArgs] can read an inherited widget among them
  /// from `context`. The template of the role puts one here itself, for less
  /// motion, in every app: so the templates of every provider have the tags
  /// of this socket, and the pipeline reports a provider without them.
  ///
  /// A wrapper of a module may be outside that widget, `ReducedMotion` of
  /// [reducedMotionFile]: contributors that nothing else orders are sorted
  /// by name, a module by its id and the template as `role:app_entry`. What
  /// is outside does not hear of Reduce Motion of iOS from
  /// `MediaQuery.disableAnimationsOf(context)`. So a module whose wrapper
  /// moves something, such as a banner that slides in over the app, has
  /// [appEntryRole] in [ModuleDescriptor.requires], which puts its wrapper
  /// inside.
  static const rootWrappers = SocketRef<WrapperSocket>.role(
    appEntryRole,
    'root_wrappers',
    WrapperSocket(),
  );

  /// The minimum iOS version of the app, such as `15.0`: the highest version
  /// any module needs.
  ///
  /// Its tag appears in the build settings of [xcodeProjectFile], once for
  /// each build configuration. When Flutter builds or runs the app, it
  /// raises the minimum iOS version of the Swift package of the plugins to
  /// this one. CocoaPods takes it for the pods through the Podfile that
  /// Flutter writes when a plugin needs pods or Swift Package Manager is
  /// off, which leaves the platform unset. The provider contributes the
  /// version of its template, so the socket always has a value. The module
  /// rule `app_entry.ios_deployment_target_tag` keeps a literal version out
  /// of that template, since it would hold only until a module raises the
  /// version.
  static const iosDeploymentTarget = SocketRef<ValueSocket<String>>.role(
    appEntryRole,
    'ios_deployment_target',
    ValueSocket(policy: MaxPolicy(), renderer: _renderString, required: true),
  );

  /// Top-level declarations in `lib/bootstrap.dart`, such as a handler of
  /// background push messages that `bootstrap()` registers.
  static const topLevel = SocketRef<CodeSocket>.role(
    appEntryRole,
    'top_level',
    CodeSocket(),
  );

  /// Arguments of the root `MaterialApp`: `theme`, `darkTheme`, `themeMode`
  /// and `locale` take one value, `localizationsDelegates` takes the list
  /// items of every contributor, and `supportedLocales` takes the list
  /// items of one contributor ([ArgShape.listOfOneContributor]).
  ///
  /// Every delegate of the root has to support each of its locales, so a
  /// module that added a locale next to another contributor would break
  /// the delegates of the other. So the pipeline reports the items of a
  /// second contributor of `supportedLocales` as a conflict. In an app with
  /// the localization role, the template of that role is the contributor.
  ///
  /// The provider evaluates the expression of an argument in the `build` of
  /// the widget that creates the root `MaterialApp`. So the expression may
  /// read `context`, the `BuildContext` of that widget, which is below the
  /// [rootWrappers]: an argument can take its value from an inherited
  /// widget that a module put around the root, such as the theme mode or
  /// the locale that the user chose, and the root rebuilds with the new
  /// value when that widget notifies. That context is above the
  /// `MaterialApp`, so it has neither the theme nor the localizations of
  /// the app.
  static const appArgs = SocketRef<ArgsSocket>.role(
    appEntryRole,
    'app_args',
    ArgsSocket({
      'theme': ArgShape.scalar,
      'darkTheme': ArgShape.scalar,
      'themeMode': ArgShape.scalar,
      'locale': ArgShape.scalar,
      'localizationsDelegates': ArgShape.list,
      'supportedLocales': ArgShape.listOfOneContributor,
    }),
  );

  /// Widgets around the content of every route, in the `builder` of the
  /// root `MaterialApp`; the first contribution is outermost. They are below
  /// the theme and the localizations of the app. The template of the role
  /// puts one here itself, for the icons of the status bar, in every app:
  /// so the templates of every provider have the tags of this socket, and
  /// the pipeline reports a provider without them.
  static const appBuilder = SocketRef<WrapperSocket>.role(
    appEntryRole,
    'app_builder',
    WrapperSocket(),
  );

  /// `<uses-permission>` elements of the Android manifest, keyed by
  /// permission, such as `android.permission.INTERNET`.
  ///
  /// A permission that the manifest of the provider has already cannot be
  /// contributed: the manifest must not name one twice.
  static const androidManifestPermissions =
      SocketRef<KeyedSocket<NoValue>>.role(
    appEntryRole,
    'android_manifest_permissions',
    KeyedSocket(
      policy: ConflictPolicy(),
      renderer: _renderAndroidPermissions,
    ),
  );

  /// `<meta-data>` elements of the `<application>` of the Android manifest,
  /// keyed by `android:name`, with an `android:value` or an
  /// `android:resource`.
  ///
  /// A name that the `<application>` of the provider has already, such as
  /// `flutterEmbedding`, cannot be contributed.
  static const androidManifestApplicationMeta =
      SocketRef<KeyedSocket<AndroidMetaData>>.role(
    appEntryRole,
    'android_manifest_application_meta',
    KeyedSocket(
      policy: ConflictPolicy(),
      renderer: _renderAndroidMetaData,
    ),
  );

  /// Components of the `<application>` of the Android manifest, such as
  /// `<receiver>`, `<service>` and `<provider>` elements, as XML without
  /// imports, after the meta-data of the application. Each contribution
  /// indents its elements by eight spaces, as children of `<application>`.
  ///
  /// A component is for one that the app itself has to declare, such as a
  /// receiver of a library whose own manifest leaves it out. The manifest
  /// declares a component of each kind, an `<activity>`, an
  /// `<activity-alias>`, a `<service>`, a `<receiver>` or a `<provider>`,
  /// under one `android:name` once. The Android build fails on two
  /// declarations of a component that differ in their attributes or
  /// children, and keeps both of two equal ones in the merged manifest. So
  /// one module declares a component, and the provider's own, such as the
  /// main activity, cannot be contributed. The structural rule
  /// `app_entry.native_keys` checks the names before any build, resolved as
  /// Android resolves them: a name that starts with a dot, or has none, is
  /// relative to the `namespace` of [gradleAppFile].
  static const androidManifestApplicationComponents =
      SocketRef<CodeSocket>.role(
    appEntryRole,
    'android_manifest_application_components',
    CodeSocket.text(),
  );

  /// `<intent-filter>` elements of the main activity of the Android
  /// manifest, such as deep links, as XML without imports.
  static const mainActivityIntentFilters = SocketRef<CodeSocket>.role(
    appEntryRole,
    'main_activity_intent_filters',
    CodeSocket.text(),
  );

  /// Keys of the iOS `Info.plist`, such as `UIBackgroundModes`: scalar
  /// values must agree, string arrays are united, and so are arrays of
  /// dictionaries ([PlistDictionaryArray]), such as `SKAdNetworkItems`, each
  /// dictionary once.
  ///
  /// The keys of the provider's `Info.plist`, such as `CFBundleName`, cannot
  /// be contributed: the dictionary must not have a key twice.
  static const infoPlist = SocketRef<KeyedSocket<PlistValue>>.role(
    appEntryRole,
    'info_plist',
    KeyedSocket(policy: PlistMergePolicy(), renderer: _renderPlistEntries),
  );

  /// The texts of keys of `Info.plist` in other languages than English,
  /// such as the purpose that iOS shows when the app asks for the camera,
  /// keyed by the key of `Info.plist`, with the text in each language by its
  /// code.
  ///
  /// Only the template of the [LocalizationRole] gives them, since only it
  /// knows the languages of the app: a module, or the template of another
  /// role, gives the localization role the text with its translations, and
  /// `Info.plist` its English text, with [LocalizationRole.infoPlistText].
  /// The template writes a text into each language of the app that it has a
  /// translation into, so iOS shows the English text of `Info.plist` in a
  /// language without one, and in an app without the localization role.
  ///
  /// The template of this role writes them into [infoPlistTextsFile], a
  /// String Catalog, in every app: without texts its `strings` is empty.
  /// Xcode compiles the catalog into the strings of each language of the
  /// app bundle, so every provider of the role references the file in the
  /// group of its app target and builds it in the Resources phase of that
  /// target, which the structural rule `app_entry.info_plist_texts` checks,
  /// with the catalog itself and a text of `Info.plist` for each of its
  /// keys. A text has no backslash, which mason may remove from the JSON of
  /// the catalog.
  static const infoPlistTexts = SocketRef<KeyedSocket<PlistTranslations>>.role(
    appEntryRole,
    'info_plist_texts',
    KeyedSocket(
      policy: _InfoPlistTextPolicy(),
      renderer: _renderInfoPlistTexts,
    ),
  );

  /// Entitlements of the iOS app in [iosEntitlementsFile], keyed by
  /// entitlement, such as `aps-environment`: as in [infoPlist], scalar
  /// values must agree and string arrays are united.
  ///
  /// The provider has the file in every app, also when no module
  /// contributes, and every build configuration of the app target signs
  /// with it (`CODE_SIGN_ENTITLEMENTS`), which the structural rule
  /// `app_entry.ios_entitlements_signed` checks. With nothing in it, the
  /// file changes nothing of how the app is signed. On a device, a
  /// capability that an entitlement stands for, such as push
  /// notifications, may need a paid membership of the Apple Developer
  /// Program; the simulator signs the app without one.
  ///
  /// An entitlement of [paidTeamEntitlements] always needs such a
  /// membership on a device, so its contributor lists [iosAppIdStep] with
  /// it, under the same roles: [paidTeamEntitlement] gives both. The
  /// structural rule `app_entry.ios_app_id_step` checks that an app with
  /// such an entitlement lists the step.
  static const iosEntitlements = SocketRef<KeyedSocket<PlistValue>>.role(
    appEntryRole,
    'ios_entitlements',
    KeyedSocket(policy: PlistMergePolicy(), renderer: _renderPlistEntries),
  );

  /// The entitlements of [iosEntitlements] whose capability needs a team of
  /// the paid Apple Developer Program, and an App ID that Apple registered
  /// with the capability, to sign the app for a device: push messages
  /// (`aps-environment`), Sign in with Apple
  /// (`com.apple.developer.applesignin`) and associated domains, such as
  /// universal links (`com.apple.developer.associated-domains`).
  ///
  /// A free personal team signs none of them, so an app with one needs
  /// [iosAppIdStep].
  static const paidTeamEntitlements = {
    'aps-environment',
    'com.apple.developer.applesignin',
    'com.apple.developer.associated-domains',
  };

  /// The step by hand of an iOS app that is signed with an entitlement of
  /// [paidTeamEntitlements], such as that of push messages, of Sign in with
  /// Apple or of associated domains: the developer signs the app in Xcode
  /// once with a team of the paid Apple Developer Program, which registers
  /// the App ID of the app with the capabilities of [iosEntitlementsFile].
  ///
  /// Every contributor of such an entitlement lists the step, best through
  /// [paidTeamEntitlement]. The contributors do not know each other, so the
  /// step is of the role, and the app has it once (see [ManualStep]). The
  /// structural rule `app_entry.ios_app_id_step` checks that an app whose
  /// entitlements have a key of [paidTeamEntitlements] lists it.
  static const iosAppIdStep = ManualStep(
    ManualStepId.role(appEntryRole, 'ios_app_id'),
    'In Xcode, sign the iOS app with your paid Apple Developer team',
  );

  /// The entitlement [key] of the iOS app with [value], in
  /// [iosEntitlements], and [iosAppIdStep], which an app with it needs, both
  /// under the roles [when]: what a module or the template of a role
  /// contributes for an entitlement of [paidTeamEntitlements], as in
  /// `...AppEntryRole.paidTeamEntitlement('aps-environment', value)`.
  ///
  /// Throws an [ArgumentError] for a [key] that is not one of
  /// [paidTeamEntitlements]: a free team signs any other entitlement, so it
  /// needs no step, and is an entry of [iosEntitlements] alone.
  static List<Contribution> paidTeamEntitlement(
    String key,
    PlistValue value, {
    Set<Role> when = const {},
  }) {
    if (!paidTeamEntitlements.contains(key)) {
      throw ArgumentError.value(
        key,
        'key',
        'A free team signs this entitlement, so it needs no step by hand: '
            'contribute it with AppEntryRole.iosEntitlements.entry',
      );
    }
    return [
      iosEntitlements.entry(key, value, when: when),
      ManualStep(iosAppIdStep.id, iosAppIdStep.title, when: when),
    ];
  }

  /// Swift statements that run in
  /// `application(_:didFinishLaunchingWithOptions:)` of the app delegate in
  /// [appDelegateFile], before its call of `super.application`, which hands
  /// the launch of the app to Flutter: what has to be set before the launch
  /// finishes, such as the delegate of the notification center of the
  /// system, so that a tap on a notification that launched the app reaches
  /// it, as in `UNUserNotificationCenter.current().delegate = self`.
  ///
  /// The statements run in the app delegate, a `FlutterAppDelegate`, which
  /// they read as `self`, with the parameters `application` and
  /// `launchOptions` of the method. Each contribution indents its lines by
  /// four spaces, as the body of the method is. The socket takes no
  /// imports, and the file imports `Flutter` and `UIKit`; `Flutter` brings
  /// `UserNotifications` with it.
  ///
  /// The app of `flutter create` has the scene lifecycle of UIKit, under
  /// which Flutter registers the plugins once the scene of the app
  /// connects, after this method. So the statements have no registry of
  /// plugins, no channel and no `FlutterViewController`: a method channel
  /// of the app goes into [iosAppDelegateEngine]. The module rule
  /// `app_entry.launch_code_place` checks that the tag of the provider is
  /// in that method, before the call.
  static const iosAppDelegateLaunch = SocketRef<CodeSocket>.role(
    appEntryRole,
    'ios_app_delegate_launch',
    CodeSocket.text(),
  );

  /// Swift statements that run in `didInitializeImplicitFlutterEngine(_:)`
  /// of the app delegate in [appDelegateFile], after its call of
  /// `GeneratedPluginRegistrant.register(with:)`, which registers the
  /// plugins of the app: what needs the engine of the app, such as a method
  /// channel that the Dart code of the app asks, as in
  /// `FlutterMethodChannel(name: …, binaryMessenger:
  /// engineBridge.applicationRegistrar.messenger())`.
  ///
  /// Under the scene lifecycle of UIKit, which the app of `flutter create`
  /// has, Flutter calls the method once it created the engine of the app,
  /// when the scene of the app connects, and before the Dart code of the
  /// app runs. The statements read the bridge to the engine as
  /// `engineBridge`, the parameter of the method, and the app delegate as
  /// `self`. Each contribution indents its lines by four spaces, as the
  /// body of the method is, and declares no name outside a block of its
  /// own, so the statements of two contributions cannot clash. The socket
  /// takes no imports, and the file imports `Flutter` and `UIKit`. The
  /// binary messenger keeps the handler of a channel, so a contribution
  /// need not keep the channel.
  ///
  /// The module rule `app_entry.engine_code_place` checks that the tag of
  /// the provider is in that method, after the registration of the plugins,
  /// and that the class of the method conforms to
  /// `FlutterImplicitEngineDelegate`, without which Flutter never calls it.
  static const iosAppDelegateEngine = SocketRef<CodeSocket>.role(
    appEntryRole,
    'ios_app_delegate_engine',
    CodeSocket.text(),
  );

  /// Gradle plugins declared in [gradleSettingsFile], keyed by plugin id,
  /// with the highest version any module needs.
  ///
  /// They render as `id("<id>") version("<version>") apply false`.
  ///
  /// The provider declares the Flutter plugin loader and the Android and
  /// Kotlin plugins, with their versions in the form `version "<version>"`
  /// that Flutter reads, so the socket does not take them.
  static const gradleSettingsPlugins = SocketRef<KeyedSocket<String>>.role(
    appEntryRole,
    'gradle_settings_plugins',
    KeyedSocket(
      policy: MaxPolicy(),
      renderer: _renderGradleSettingsPlugins,
      reservedKeys: {
        'dev.flutter.flutter-plugin-loader': _declaredByProvider,
        'com.android.application': _declaredByProvider,
        'org.jetbrains.kotlin.android': _declaredByProvider,
      },
    ),
  );

  /// Gradle plugins applied in [gradleAppFile], keyed by plugin id; declare
  /// their versions in [gradleSettingsPlugins].
  ///
  /// The provider applies them after the Flutter Gradle plugin, which
  /// applies the Kotlin plugin itself when the block does not, so a plugin
  /// that needs Kotlin finds it. The socket does not take the Kotlin plugin
  /// or the plugins the provider applies.
  static const gradleAppPlugins = SocketRef<KeyedSocket<NoValue>>.role(
    appEntryRole,
    'gradle_app_plugins',
    KeyedSocket(
      policy: ConflictPolicy(),
      renderer: _renderGradleAppPlugins,
      reservedKeys: {
        'com.android.application': _appliedByProvider,
        'dev.flutter.flutter-gradle-plugin': _appliedByProvider,
        'kotlin-android': _appliedByFlutter,
        'org.jetbrains.kotlin.android': _appliedByFlutter,
      },
    ),
  );

  /// `implementation` dependencies of [gradleAppFile], keyed by
  /// `group:artifact`, with the highest version any module needs.
  static const gradleAppDependencies = SocketRef<KeyedSocket<String>>.role(
    appEntryRole,
    'gradle_app_dependencies',
    KeyedSocket(policy: MaxPolicy(), renderer: _renderGradleDependencies),
  );

  /// Core library desugaring of the Android app, which a library needs
  /// when it uses Java APIs that older versions of Android lack, such as
  /// `java.time`: the version of `com.android.tools:desugar_jdk_libs`, the
  /// highest any module needs.
  ///
  /// The value renders at two places of [gradleAppFile], each with a tag of
  /// its own (see [ValueSocket.places]): the tag `<tag>_enabled` in the
  /// `compileOptions` of the `android` block, as
  /// `isCoreLibraryDesugaringEnabled = true`, and the tag `<tag>_library`
  /// in the `dependencies` block, as
  /// `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:<version>")`.
  /// The build of the app fails with either line alone, so one contribution
  /// gives both. Without a contribution the file has neither line, as the
  /// one of `flutter create`.
  ///
  /// A module contributes the version that a library of the app asks for,
  /// such as `2.1.4`, when the Android build of an app with that library
  /// fails without desugaring.
  static const androidCoreLibraryDesugaring =
      SocketRef<ValueSocket<String>>.role(
    appEntryRole,
    'android_core_library_desugaring',
    ValueSocket.places(
      policy: MaxPolicy(),
      places: {
        'enabled': _renderDesugaringEnabled,
        'library': _renderDesugaringLibrary,
      },
    ),
  );

  /// Checks of a build of the Android app for Google Play, as Kotlin
  /// statements of the Gradle file of the app, [gradleAppFile], such as a
  /// check that the app no longer has the sample id of a service.
  ///
  /// They run while Gradle configures the app, only when the build asks for
  /// [androidStoreBuildTask], the app bundle of [releaseFlavor], so before
  /// any code compiles, and on no other build: a release APK of that flavor
  /// builds, such as one that a developer installs to try the app or that
  /// CI starts. A check reads files of the app, such as
  /// `file("src/main/AndroidManifest.xml")`, which Gradle resolves from the
  /// directory of the Gradle file, never the network, and changes nothing.
  /// While the app is not ready to ship, it stops the build with
  /// `throw GradleException("<what to do>")`, a message that says what to
  /// change and where. Each contribution indents its statements by four
  /// spaces, and the checks of one contribution follow those of another in
  /// one block of Kotlin. So a check declares its variables in a block of its
  /// own, such as `run { }`, since Kotlin takes no second variable with one
  /// name in a block.
  ///
  /// Every provider of the role has the tag of the socket alone on a line of
  /// its Gradle file of the app, inside such a condition, after its own check
  /// of the id of the app and before those of the upload key (see
  /// [uploadKeyFile]), so that a build names what a module lacks also in an app
  /// without an upload key. The variables of its own checks are in a block of
  /// their own too. It keeps the file free of warnings without
  /// checks of modules, such as of a variable that no check reads. The
  /// contract harness reports a provider without the tag, the module rule
  /// `app_entry.tag_lines` a tag in another file or not alone on its line, and
  /// the structural rule `app_entry.store_checks` a file that does not name
  /// [androidStoreBuildTask]. Only a build shows that the checks stop it.
  static const androidStoreChecks = SocketRef<CodeSocket>.role(
    appEntryRole,
    'android_store_checks',
    CodeSocket.text(),
  );

  /// Checks of a build of the iOS app for the App Store, as lines of the
  /// POSIX shell in [iosStoreChecksFile], such as a check that `Info.plist`
  /// no longer has the sample id of a service.
  ///
  /// A shell script phase of the app target in [xcodeProjectFile], first
  /// among its phases, runs the file with `/bin/sh`. The checks run only in
  /// an archive of the app for the App Store: in the build configuration
  /// [iosStoreBuildConfiguration], with `ACTION` `install`, as Xcode sets it
  /// for an archive, and with code signing allowed. So they run on no other
  /// build, also not `flutter build ipa --no-codesign`, which CI runs. A
  /// check reads files of the app, by their paths from `$SRCROOT`, the
  /// directory `ios/`, such as `"$SRCROOT/Runner/Info.plist"` or
  /// `"$SRCROOT/../lib/main.dart"`, never the network, and changes nothing.
  ///
  /// The file also runs by hand, on macOS and on Linux, with `/bin/sh` and the
  /// four variables that Xcode sets in a build: `CONFIGURATION`, `ACTION`,
  /// `CODE_SIGNING_ALLOWED` and `SRCROOT`. So CI without a Mac can ask whether
  /// the app is ready to ship, as [CiRole.checkReleaseFile] does before a
  /// release to TestFlight. A check therefore uses only tools that both
  /// systems have, such as `grep`, `sed` and `tr`, by their names alone, and
  /// not `PlistBuddy`, which only macOS has.
  ///
  /// While the app is not ready to ship, a check prints a line
  /// `error: <what to do>`, which Xcode shows as an error of the build, and
  /// stops the build with `exit 1`. Each contribution indents its lines by
  /// two spaces, and the checks of one contribution follow those of
  /// another.
  ///
  /// Every provider of the role with an iOS project has [iosStoreChecksFile]
  /// with the tag of the socket alone on a line, inside such a condition,
  /// and keeps the file a script that the shell runs without checks too,
  /// since the shell refuses an empty `then`. Before the tag, it stops with a
  /// line `error: <what to do>` when `SRCROOT` is not set or names another
  /// directory, where a check would find nothing wrong.
  ///
  /// The contract harness reports a provider without the tag, the module rule
  /// `app_entry.tag_lines` a tag in another file or not alone on its line,
  /// and the structural rule `app_entry.store_checks` an iOS project without
  /// the file, a file that does not name [iosStoreBuildConfiguration], and an
  /// app target that runs it from no shell script phase. Only an archive
  /// shows that the checks stop it.
  static const iosStoreChecks = SocketRef<CodeSocket>.role(
    appEntryRole,
    'ios_store_checks',
    CodeSocket.text(),
  );

  /// Patterns of [gitignoreFile], keyed by pattern, each with a comment of
  /// one line that says what it keeps out of git, such as a file of values
  /// that each developer fills in for themselves.
  ///
  /// They follow the lines of the provider's `.gitignore`, each after an
  /// empty line and under `# <comment>`, in the order of the patterns. No
  /// pattern brings back what another ignores, so their order does not
  /// matter, and the file is the same whatever the order of the modules:
  /// the socket does not follow the order edges of its contributors (see
  /// [SocketKind.followsOrderEdges]). A pattern is one line without spaces
  /// around it and without a backslash, and starts with neither `#`, which
  /// makes its line a comment, nor `!`, which brings back what a line
  /// before it ignores. A comment is one line of text without spaces around
  /// it. Modules that do not know each other may keep the same files out
  /// of git, each in its own words, so a pattern with different comments
  /// has each of them once, in their order, on a line `# <comment>` of its
  /// own above it. Without patterns, the file is that of the provider's
  /// template.
  ///
  /// Every provider of the role has the tag of the socket alone on the last
  /// line of its `.gitignore` that has text, after its own lines, so no
  /// line of the provider takes back what a pattern of a module ignores;
  /// the module rule `app_entry.tag_lines` checks both. A provider without
  /// the tag takes no patterns: `smf create` stops on a pattern that a
  /// module contributes then, and the contract harness reports the provider
  /// in every app.
  static const gitignore = SocketRef<KeyedSocket<String>>.role(
    appEntryRole,
    'gitignore',
    KeyedSocket(
      policy: _GitignorePolicy(),
      renderer: _renderGitignore,
      followsOrderEdges: false,
    ),
  );

  /// Sections of [readmeFile], keyed by their heading, each with its text
  /// in Markdown, such as how to set up a service that the app uses.
  ///
  /// They follow the description of the app as `## <heading>` sections, in
  /// the order of the contributions (see [SocketContribution]), but for the
  /// section [setupHeading] of the steps by hand, which comes first, and the
  /// sections [flavorsHeading], [flavorProjectsHeading], [signingHeading] and
  /// [failedStartHeading], which come next. A heading is one line without
  /// spaces around it, a section has text, and two different texts under
  /// one heading conflict. Only the template of the role contributes the
  /// section [setupHeading]. The template puts the sections [flavorsHeading],
  /// [signingHeading] and [failedStartHeading] here in every app, so the
  /// template of every provider's README has the tag of this socket, and the
  /// pipeline reports a provider without it.
  static const readmeSections = SocketRef<KeyedSocket<String>>.role(
    appEntryRole,
    'readme_sections',
    KeyedSocket(
      policy: _ReadmeSectionPolicy(),
      renderer: _renderReadmeSections,
    ),
  );

  /// Sections of [agentsFile], the guide for coding agents that work on the
  /// app, keyed by their heading, each with an [AgentNote] in Markdown.
  ///
  /// A note tells what the code of the app does not show: a rule that holds
  /// across files, an order, what not to do and what to do instead, a
  /// placeholder, a step that needs a person. The section of a role has the
  /// [Role.description] of the role as its heading: the template of the
  /// role tells there, with [AgentNote.ofRole], what holds whichever module
  /// provides the role, and a provider adds what its package brings under
  /// the same heading. A module without a role has a heading of its own.
  ///
  /// The sections follow the introduction of the guide as `## <heading>`
  /// sections: those of the roles of [agentSectionsFirst] first, in its
  /// order, then the others in the order of their headings. A section has
  /// the notes of the roles first, then the others in the order of the ids
  /// of their contributors, each once, with an empty line between two
  /// notes. So replacing the provider of a role changes only its own note.
  /// The socket does not follow the order edges of its contributors (see
  /// [SocketKind.followsOrderEdges]): a role in the [Contribution.when] of
  /// a note adds no edge, so no note can make the app impossible to
  /// generate.
  ///
  /// A heading is one line without spaces around it. A note has text,
  /// starts neither a title nor a section, with a line that starts with
  /// `# ` or `## ` or a line of `=` or `-` under a line of text, and closes
  /// its fenced code blocks. Only the template of a role contributes a
  /// note of a role ([AgentNote.ofRole]).
  ///
  /// A note names a file or a directory of the app in backticks, by its
  /// path from the root of the app, such as `lib/core/di/`. The structural
  /// rule `app_entry.agent_guide_paths` reads the paths below a top-level
  /// directory of a Flutter project, such as `lib/`, `test/` or `android/`,
  /// whether the app has that directory or not, and the paths to Dart
  /// files, and reports one that the app does not have. It does not read
  /// the name of a file at the root of the app, such as `pubspec.yaml`,
  /// which nothing tells from other names. So what a note tells of a file
  /// of a role that the app may lack is a contribution of its own, with
  /// that role in its [Contribution.when], and what depends on the data of
  /// a role comes from the render hook of the role or of its provider. A
  /// file that a later step writes, such as one of a tool that runs after
  /// generation, is named as a pattern, with `<…>` or `*`, or left to the
  /// README.
  static const agentSections = SocketRef<KeyedSocket<AgentNote>>.role(
    appEntryRole,
    'agent_sections',
    KeyedSocket(
      policy: _AgentNotePolicy(),
      renderer: _renderAgentSections,
      followsOrderEdges: false,
    ),
  );

  /// The roles whose sections open the guide for coding agents
  /// ([agentSections]), in this order: this role, then the roles that most
  /// changes of the app touch, such as a new screen with its route, its
  /// place in the main navigation, its state, the services that its state
  /// takes, its texts, its look and the values that it reads. The sections
  /// of the other roles and of the modules follow them, in the order of
  /// their headings.
  ///
  /// An agent may read only the start of the guide, as Codex reads only
  /// its first 32 KiB unless its configuration says otherwise. So these
  /// sections come first whatever the headings of the others, and
  /// replacing the provider of a role moves no section.
  static const agentSectionsFirst = <Role>[
    appEntryRole,
    routerRole,
    layoutRole,
    stateManagementRole,
    diRole,
    localizationRole,
    themeRole,
    envRole,
  ];

  @override
  String get id => 'app_entry';

  @override
  String get description => 'App entry';

  @override
  RoleCardinality get cardinality => RoleCardinality.exactlyOne;

  /// The router, whose choice decides whether the app has the
  /// [fallbackStartScreen]. Every provider of the role uses it too, so it
  /// may contribute under [RouterRole.noStartRoute].
  @override
  Set<Role> get uses => {routerRole};

  @override
  bool get openToAllModules => true;

  @override
  List<SocketRef> get sockets => const [
        bootstrapEarly,
        bootstrapPlatform,
        bootstrapDi,
        bootstrapLate,
        rootWrappers,
        iosDeploymentTarget,
        topLevel,
        appArgs,
        appBuilder,
        androidManifestPermissions,
        androidManifestApplicationMeta,
        androidManifestApplicationComponents,
        mainActivityIntentFilters,
        infoPlist,
        infoPlistTexts,
        iosEntitlements,
        iosAppDelegateLaunch,
        iosAppDelegateEngine,
        gradleSettingsPlugins,
        gradleAppPlugins,
        gradleAppDependencies,
        androidCoreLibraryDesugaring,
        androidStoreChecks,
        iosStoreChecks,
        gitignore,
        readmeSections,
        agentSections,
      ];

  @override
  RoleInterface get interface => const RoleInterface(
        files: [
          agentsFile,
          claudeFile,
          infoPlistTextsFile,
          failedStartFile,
          reducedMotionFile,
          statusBarIconsFile,
          reducedMotionTestFile,
          statusBarIconsTestFile,
        ],
        symbols: [
          main,
          bootstrap,
          fallbackStartScreen,
          showFailedStart,
          failedStartApp,
        ],
      );

  @override
  RoleTemplate<AppEntryData> get template => const _AppEntryTemplate();

  @override
  List<ModuleRule<AppEntryData>> get moduleRules => const [
        ModuleRule(
          id: 'app_entry.bootstrap_phases',
          description: 'The tags of the phases of start-up are in the body '
              'of bootstrap() in lib/bootstrap.dart, in the order early, '
              'platform, di, late.',
          check: _checkBootstrapPhases,
        ),
        ModuleRule(
          id: 'app_entry.root_wrappers_in_main',
          description: 'The tags of the root wrappers are in the body of '
              'main() in lib/main.dart, which runs the root widget inside '
              'them, so the widget that creates the root MaterialApp is '
              'below the widgets that the modules put around the root.',
          check: _checkRootWrappersInMain,
        ),
        ModuleRule(
          id: 'app_entry.launch_code_place',
          description: 'The tag of the code that runs before the launch of '
              'the iOS app finishes is in the body of '
              'application(_:didFinishLaunchingWithOptions:) in '
              'ios/Runner/AppDelegate.swift, before its call of '
              'super.application, which hands the launch to Flutter.',
          check: _checkLaunchCodePlace,
        ),
        ModuleRule(
          id: 'app_entry.engine_code_place',
          description: 'The tag of the code that runs once the engine of '
              'the iOS app exists is in the body of '
              'didInitializeImplicitFlutterEngine(_ engineBridge:) in '
              'ios/Runner/AppDelegate.swift, in a class that conforms to '
              'FlutterImplicitEngineDelegate, after its call of '
              'GeneratedPluginRegistrant.register(with:), which registers '
              'the plugins of the app.',
          check: _checkEngineCodePlace,
        ),
        ModuleRule(
          id: 'app_entry.manifest_tag_places',
          description: 'The tag of each socket of the Android manifest is '
              'among the children of the element that its contributions '
              'belong to: the permissions of <manifest>, the meta-data and '
              'the components of <application>, and the intent filters of an '
              '<activity>.',
          check: _checkManifestTagPlaces,
        ),
        ModuleRule(
          id: 'app_entry.tag_lines',
          description: 'The tags of the sockets that render lines of a file, '
              'such as a native file or the README, stand alone at the start '
              'of a line of that file, and the tag of the patterns of '
              '.gitignore is on its last line with text, after the lines of '
              'the provider.',
          check: _checkTagLines,
        ),
        ModuleRule(
          id: 'app_entry.ios_deployment_target_tag',
          description: 'In the template of '
              'ios/Runner.xcodeproj/project.pbxproj, each build configuration '
              'of the project has the tag of the minimum iOS version as its '
              'IPHONEOS_DEPLOYMENT_TARGET, and one of a target has that tag or '
              'no such setting, so a version that a module raises reaches '
              'every configuration.',
          check: _checkIosDeploymentTargetTag,
        ),
      ];

  @override
  List<StructuralRule<AppEntryData>> get structuralRules => const [
        StructuralRule(
          id: 'app_entry.bootstrap_without_material',
          description: 'lib/bootstrap.dart imports neither material nor '
              'cupertino, so start-up code does not depend on a design '
              'library.',
          check: _checkBootstrapWithoutMaterial,
        ),
        StructuralRule(
          id: 'app_entry.main_sequence',
          description:
              'main() calls WidgetsFlutterBinding.ensureInitialized(), '
              'awaits bootstrap(), also through timeout(), in the try block '
              'of a try statement with a clause that catches every error and '
              'calls showFailedStart(), and calls runApp() outside the '
              'clauses and the finally blocks of the try statements around '
              'bootstrap(), in this order. A clause before that one shows the '
              'screen of a failed start too, or throws, and then a clause that '
              'catches every error in a try statement around its own shows '
              'it: what a clause throws skips the clauses after it. Whether '
              'main() stops after showFailedStart() only a running app shows.',
          check: _checkMainSequence,
        ),
        StructuralRule(
          id: 'app_entry.material_root',
          description: 'The provider builds the root of the app as a '
              'MaterialApp, or a MaterialApp.router with a router.',
          check: _checkMaterialRoot,
        ),
        StructuralRule(
          id: 'app_entry.root_in_build',
          description: 'The provider creates every MaterialApp of lib/, one '
              'of which is the root of the app, in a method '
              'build(BuildContext context) of a class, so the arguments '
              'that the modules give the root read the context of that '
              'build.',
          check: _checkRootInBuild,
        ),
        StructuralRule(
          id: 'app_entry.native_keys',
          description: 'The native files name every key once: the keys of '
              'the top-level dictionary of Info.plist and of the '
              'entitlements of the iOS app, the permissions in the Android '
              'manifest, the meta-data of its application and the components '
              'of each kind there (activity, service, receiver, provider), '
              'and the plugins of each plugins block of the Gradle files.',
          check: _checkNativeKeys,
        ),
        StructuralRule(
          id: 'app_entry.ios_entitlements_signed',
          description: 'Every build configuration of the app target in '
              'ios/Runner.xcodeproj/project.pbxproj, which reads '
              'Runner/Info.plist, signs the app with '
              'ios/Runner/Runner.entitlements (CODE_SIGN_ENTITLEMENTS), so '
              'the entitlements that the modules add reach the app. No other '
              'target signs with that file, and the build configurations of '
              'the project, which every target inherits, name no '
              'entitlements.',
          check: _checkIosEntitlementsSigned,
        ),
        StructuralRule(
          id: 'app_entry.ios_app_id_step',
          description: 'An app whose ios/Runner/Runner.entitlements has an '
              'entitlement that only a team of the paid Apple Developer '
              'Program signs (aps-environment, '
              'com.apple.developer.applesignin or '
              'com.apple.developer.associated-domains) lists the step by hand '
              'app_entry.ios_app_id, in which its developer signs the app '
              'with such a team.',
          check: _checkIosAppIdStep,
        ),
        StructuralRule(
          id: 'app_entry.store_checks',
          description: 'android/app/build.gradle.kts names the task of a '
              'build for Google Play, the app bundle of the flavor for a '
              'release. An app with an Xcode project has '
              'ios/Runner/store_checks.sh, which names the build '
              'configuration of an archive for the App Store, of that flavor, '
              'and a shell script phase of the app target runs it. Only a '
              'build shows that the checks of the modules stop it.',
          check: _checkStoreChecks,
        ),
        StructuralRule(
          id: 'app_entry.upload_key',
          description: 'android/app/build.gradle.kts names the file '
              'key.properties, in which the developer names the upload key of '
              'the app, and each of the names that it reads from it: '
              'storeFile, storePassword, keyAlias and keyPassword. Only a '
              'build shows which key signs it.',
          check: _checkUploadKey,
        ),
        StructuralRule(
          id: 'app_entry.info_plist_texts',
          description: 'An app with an Xcode project has '
              'ios/Runner/InfoPlist.xcstrings, a String Catalog: JSON with '
              'the sourceLanguage en and a map of strings, each of whose '
              'keys has a text in ios/Runner/Info.plist. A Resources phase of '
              'the app target builds it, from a reference to the file.',
          check: _checkInfoPlistTexts,
        ),
        StructuralRule(
          id: 'app_entry.flavors',
          description: 'An app with a native project has the flavors of '
              'AppEntryRole.flavors there. Its pubspec names one of them as '
              'default-flavor. android/app/build.gradle.kts has each in '
              'productFlavors, with a dimension and its application id. Every '
              'configuration list of ios/Runner.xcodeproj/project.pbxproj has '
              'its build configurations, which in the app target have its '
              'bundle id and a base, the same for the flavors of a mode. Its '
              'Xcode scheme exists, takes those configurations in each action '
              'and runs the pre-action of Flutter. The rule leaves which '
              'flavor is the default, and the form of the label of a flavor, '
              'to other tests.',
          check: _checkFlavors,
        ),
        StructuralRule(
          id: 'app_entry.agent_guide_paths',
          description: 'A path that the guide for coding agents names in '
              'inline code below a top-level directory of a Flutter '
              'project, or to a Dart file, is a file or a directory of the '
              'app, written from the root of the app.',
          check: _checkAgentGuidePaths,
        ),
        StructuralRule(
          id: 'app_entry.readme_generated_with',
          description: 'The README of the app has the line '
              'AppEntryRole.generatedWith, which says that Say My Frame '
              'generated the app, on a line of its own before its first '
              'section.',
          check: _checkReadmeGeneratedWith,
        ),
      ];
}

const _declaredByProvider = 'the provider of the app entry role declares it';
const _appliedByProvider = 'the provider of the app entry role applies it';
const _appliedByFlutter =
    'the Flutter Gradle plugin applies the Kotlin plugin itself';

/// The templates of the text files of the bricks among [contributions], by
/// path.
Map<String, String> _templatesOf(List<Contribution> contributions) => {
      for (final contribution in contributions)
        if (contribution is BrickContribution)
          for (final file in contribution.bundle.files)
            if (file.type == 'text')
              file.path.replaceAll(r'\', '/'): utf8.decode(
                base64.decode(file.data),
                allowMalformed: true,
              ),
    };

List<SmfIssue> _checkBootstrapPhases(ModuleRuleInput<AppEntryData> input) {
  const path = AppEntryRole.bootstrapFile;
  const phases = [
    AppEntryRole.bootstrapEarly,
    AppEntryRole.bootstrapPlatform,
    AppEntryRole.bootstrapDi,
    AppEntryRole.bootstrapLate,
  ];
  final origin = ModuleOrigin(input.module.id);
  final templates = _templatesOf(input.contributions);
  final text = templates[path] ?? '';
  final tags = [for (final socket in phases) '{{{${socket.tag}}}}'];
  final offsets = [
    for (final tag in tags)
      if (text.indexOf(tag) case final offset when offset >= 0) offset,
  ];
  return [
    ..._tagsOutsideBodyOf(
      AppEntryRole.bootstrap.name,
      path: path,
      does: 'runs the phases of start-up',
      tags: tags,
      templates: templates,
      origin: origin,
    ),
    if (!_ascending(offsets))
      SmfIssue(
        'The tags of the phases of start-up in $path are not in the order '
        'early, platform, di, late.',
        origin: origin,
        path: path,
      ),
  ];
}

List<SmfIssue> _checkRootWrappersInMain(ModuleRuleInput<AppEntryData> input) =>
    _tagsOutsideBodyOf(
      AppEntryRole.main.name,
      path: AppEntryRole.mainFile,
      does: 'runs the root widget inside the root wrappers',
      tags: [for (final tag in AppEntryRole.rootWrappers.tags) '{{{$tag}}}'],
      templates: _templatesOf(input.contributions),
      origin: ModuleOrigin(input.module.id),
    );

/// The problems of [tags], the tags of sockets that belong in the body of
/// the function [function] of the template at [path], among the [templates]
/// of a module: first each tag that the module has in another template
/// only, then each that is in that template outside the body. [does] says
/// what the function does there, such as `runs the phases of start-up`.
List<SmfIssue> _tagsOutsideBodyOf(
  String function, {
  required String path,
  required String does,
  required List<String> tags,
  required Map<String, String> templates,
  required ContributionOrigin origin,
}) {
  final text = templates[path] ?? '';
  final body = _bodyOf(text, function);
  SmfIssue issue(String problem) =>
      SmfIssue(problem, origin: origin, path: path);
  return [
    for (final tag in tags)
      if (!text.contains(tag) &&
          templates.values.any((template) => template.contains(tag)))
        issue('The tag $tag is not in $path, where $function() $does.'),
    for (final tag in tags)
      if (text.indexOf(tag) case final offset
          when offset >= 0 &&
              (body == null || offset <= body.start || offset >= body.end))
        issue(
          'The tag $tag is in $path, but not in the body of $function(), '
          'which $does.',
        ),
  ];
}

/// Whether none of [offsets] is before the one in front of it.
bool _ascending(List<int> offsets) {
  for (var i = 1; i < offsets.length; i++) {
    if (offsets[i - 1] > offsets[i]) return false;
  }
  return true;
}

/// The offsets from the opening brace to the closing brace of the body of
/// the function [name] in [template], the template of a Dart file, or
/// `null` if it declares no such function with a body in braces.
///
/// The tags of the template, and the comments and strings of its code, do
/// not count, so a brace in them does not end the body.
({int start, int end})? _bodyOf(String template, String name) => _bodyAfter(
      template,
      RegExp(
        '\\b${RegExp.escape(name)}\\s*\\([^)]*\\)\\s*(?:async\\s*)?\\{',
      ),
    );

/// [template] with the tags of the template, and the comments and strings
/// of its code, replaced by spaces, so the offsets of the rest stay.
String _codeOf(String template) =>
    template.replaceAllMapped(_notCode, (match) => ' ' * match[0]!.length);

/// The offsets from the opening brace to the closing brace of the first
/// body in [template] whose declaration [declaration] finds, up to its
/// opening brace, or `null` if it finds none with a closing brace.
///
/// The tags of the template, and the comments and strings of its code, do
/// not count, so neither the declaration nor a brace may be in them. The
/// scan knows the comments and strings of Dart. Of a template in Swift,
/// such as that of an app delegate, it reads line comments, block comments
/// that do not nest, and strings in double quotes with no string inside an
/// interpolation and no `#` around them; a brace in a comment or a string
/// of Swift beyond those may end the body early.
({int start, int end})? _bodyAfter(String template, RegExp declaration) {
  final code = _codeOf(template);
  final found = declaration.firstMatch(code);
  return found == null ? null : _bodyFrom(code, found.end - 1);
}

/// The offsets from the opening brace at [start] of [code], code without
/// tags, comments and strings, to the brace that closes it, or `null` if
/// none does.
({int start, int end})? _bodyFrom(String code, int start) {
  var depth = 0;
  for (var i = start; i < code.length; i++) {
    switch (code[i]) {
      case '{':
        depth++;
      case '}' when --depth == 0:
        return (start: start, end: i);
    }
  }
  return null;
}

/// The declaration of `application(_:didFinishLaunchingWithOptions:)` in
/// the template of an app delegate in Swift, up to the brace that opens its
/// body.
final _launchMethod = RegExp(
  r'\bfunc\s+application\s*\([^)]*\bdidFinishLaunchingWithOptions\b[^)]*\)'
  r'[^{]*\{',
);

List<SmfIssue> _checkLaunchCodePlace(ModuleRuleInput<AppEntryData> input) {
  const path = AppEntryRole.appDelegateFile;
  const method = 'application(_:didFinishLaunchingWithOptions:)';
  final tag = '{{{${AppEntryRole.iosAppDelegateLaunch.tag}}}}';
  final text = _templatesOf(input.contributions)[path] ?? '';
  final offset = text.indexOf(tag);
  if (offset < 0) return const [];
  SmfIssue issue(String problem) =>
      SmfIssue(problem, origin: ModuleOrigin(input.module.id), path: path);
  final body = _bodyAfter(text, _launchMethod);
  if (body == null || offset < body.start || offset > body.end) {
    return [
      issue(
        'The tag $tag is in $path, but not in the body of $method, where the '
        'code of the modules runs before the launch of the app finishes.',
      ),
    ];
  }
  const call = 'super.application(_:didFinishLaunchingWithOptions:)';
  final handOver = _superLaunch
      .firstMatch(_codeOf(text).substring(body.start, body.end))
      ?.start;
  if (handOver == null) {
    return [
      issue(
        'The tag $tag is in the body of $method in $path, which has no call '
        'of $call: the method hands the launch of the app to Flutter with '
        'that call, after the code of the modules.',
      ),
    ];
  }
  if (body.start + handOver < offset) {
    return [
      issue(
        'The tag $tag is in the body of $method in $path, but not before its '
        'call of $call, which hands the launch of the app to Flutter: the '
        'code of the modules runs before it.',
      ),
    ];
  }
  return const [];
}

/// The call of `super.application(...)` with which
/// `application(_:didFinishLaunchingWithOptions:)` hands the launch of the
/// app to Flutter.
final _superLaunch = RegExp(r'\bsuper\s*\.\s*application\s*\(');

/// The declaration of `didInitializeImplicitFlutterEngine(_:)` in the
/// template of an app delegate in Swift, with its parameters as the first
/// group, up to the brace that opens its body.
final _engineMethod = RegExp(
  r'\bfunc\s+didInitializeImplicitFlutterEngine\s*\(([^)]*)\)[^{]*\{',
);

/// The name of the parameter of `didInitializeImplicitFlutterEngine(_:)`
/// by which the code of the modules reads the bridge to the engine.
const _engineBridge = 'engineBridge';

/// The call of `GeneratedPluginRegistrant.register(with:)` with which
/// `didInitializeImplicitFlutterEngine(_:)` registers the plugins of the
/// app.
final _pluginRegistration =
    RegExp(r'\bGeneratedPluginRegistrant\s*\.\s*register\s*\(');

/// The declaration of a class or an extension in the template of a Swift
/// file, up to the brace that opens its body: the name of its type as the
/// first group, and what follows its colon, if it has one, as the second.
final _swiftType = RegExp(r'\b(?:class|extension)\s+(\w+)\s*(?::([^{]*))?\{');

/// The protocol of an app delegate on which Flutter calls
/// `didInitializeImplicitFlutterEngine(_:)`.
final _engineDelegate = RegExp(r'\bFlutterImplicitEngineDelegate\b');

/// Whether [code], the code of the template of a Swift file, declares the
/// type of the innermost class or extension around [offset] as conforming
/// to `FlutterImplicitEngineDelegate`, in that declaration or in another
/// declaration of the same type.
bool _conformsToEngineDelegate(String code, int offset) {
  final types = _swiftType.allMatches(code).toList();
  String? holder;
  for (final type in types) {
    final body = _bodyFrom(code, type.end - 1);
    if (body != null && body.start < offset && offset < body.end) {
      holder = type[1];
    }
  }
  return types.any(
    (type) => type[1] == holder && _engineDelegate.hasMatch(type[2] ?? ''),
  );
}

List<SmfIssue> _checkEngineCodePlace(ModuleRuleInput<AppEntryData> input) {
  const path = AppEntryRole.appDelegateFile;
  const method = 'didInitializeImplicitFlutterEngine(_:)';
  const call = 'GeneratedPluginRegistrant.register(with:)';
  final tag = '{{{${AppEntryRole.iosAppDelegateEngine.tag}}}}';
  final text = _templatesOf(input.contributions)[path] ?? '';
  final offset = text.indexOf(tag);
  if (offset < 0) return const [];
  SmfIssue issue(String problem) =>
      SmfIssue(problem, origin: ModuleOrigin(input.module.id), path: path);
  final body = _bodyAfter(text, _engineMethod);
  if (body == null || offset < body.start || offset > body.end) {
    return [
      issue(
        'The tag $tag is in $path, but not in the body of $method, where the '
        'code of the modules runs once the engine of the app exists.',
      ),
    ];
  }
  final code = _codeOf(text);
  if (!_conformsToEngineDelegate(code, body.start)) {
    return [
      issue(
        'The tag $tag is in the body of $method in $path, but no declaration '
        'of its class conforms to FlutterImplicitEngineDelegate: Flutter '
        'calls the method only on an app delegate that does.',
      ),
    ];
  }
  // The name by which the body reads the parameter: the word before its
  // type, after the label of the argument, if it has one.
  final parameters = _engineMethod.firstMatch(code)![1]!;
  if (RegExp(r'(\w+)\s*:').firstMatch(parameters)?[1] != _engineBridge) {
    return [
      issue(
        'The tag $tag is in the body of $method in $path, whose parameter is '
        'not named $_engineBridge: the code of the modules reads the bridge '
        'to the engine by that name.',
      ),
    ];
  }
  final registration = _pluginRegistration
      .firstMatch(code.substring(body.start, body.end))
      ?.start;
  if (registration == null) {
    return [
      issue(
        'The tag $tag is in the body of $method in $path, which has no call '
        'of $call: the method registers the plugins of the app with that '
        'call, before the code of the modules.',
      ),
    ];
  }
  if (body.start + registration > offset) {
    return [
      issue(
        'The tag $tag is in the body of $method in $path, but not after its '
        'call of $call, which registers the plugins of the app: the code of '
        'the modules runs after it.',
      ),
    ];
  }
  return const [];
}

/// The parts of the template of a Dart file that are not code: the tags of
/// the template, comments and strings, raw or not, on one line or on
/// several.
final _notCode = RegExp(
  r'\{\{\{[\s\S]*?\}\}\}|\{\{[\s\S]*?\}\}|//[^\n]*|/\*[\s\S]*?\*/|'
  r"r?'''[\s\S]*?'''|"
  r'r?"""[\s\S]*?"""|'
  r"r?'(?:\\.|[^'\\\n])*'|"
  r'r?"(?:\\.|[^"\\\n])*"',
);

const _designLibraries = {
  'package:flutter/material.dart',
  'package:flutter/cupertino.dart',
};

List<SmfIssue> _checkBootstrapWithoutMaterial(
  StructuralRuleInput<AppEntryData> input,
) {
  const path = AppEntryRole.bootstrapFile;
  final file = input.files[path];
  if (file == null) return const [];
  return [
    for (final import in file.imports)
      if (_designLibraries.contains(import.uri))
        SmfIssue(
          '$path imports ${import.uri}, but start-up code must not depend on '
          'a design library.',
          hint: 'Import package:flutter/widgets.dart or '
              'package:flutter/foundation.dart instead.',
          origin: input.owners[path],
          path: path,
        ),
  ];
}

const _outOfOrder =
    'main() must call WidgetsFlutterBinding.ensureInitialized(), '
    'bootstrap() and runApp() in this order.';

/// The hint of a problem of the clause of `main()` that catches the errors
/// of `bootstrap()`.
const _failedStartHint = 'Without it, an app whose start-up fails stays on '
    'the splash screen of the system. showFailedStart() of '
    '${AppEntryRole.failedStartFile} reports the error and shows the screen '
    'of a failed start; return after it.';

/// The hint of a problem of a clause of `main()` before the one that
/// catches every error of `bootstrap()`.
const _clauseHint = 'Call showFailedStart() there too and return, or leave '
    'the error to the clause that catches every error. An error that a '
    'clause throws skips the clauses after it, and goes to the try '
    'statement around its own, whose clause that catches every error then '
    'has to show the screen.';

/// What `main()` does wrong with the errors of `bootstrap()`, whose call
/// in `main()` is [bootstrap], with [shows], the calls of
/// `showFailedStart()` in `main()`.
List<SmfIssue> _bootstrapIssues(
  IndexedInvocation? bootstrap,
  List<IndexedInvocation> shows,
  SmfIssue Function(String problem, {String? hint}) issue,
) {
  if (bootstrap == null) return [issue('main() does not call bootstrap().')];
  if (!bootstrap.awaited) return [issue('main() does not await bootstrap().')];
  final (:caught, :shown, :keepsOnSplash, :throwsPast) =
      _endsOfAnError(bootstrap.tries, shows);
  return [
    if (!caught)
      issue(
        'main() does not catch every error of bootstrap(): await it in a try '
        'statement with a clause such as "on Object catch (error, '
        'stackTrace)".',
        hint: _failedStartHint,
      )
    else if (!shown)
      issue(
        'main() does not call showFailedStart() in the clause that catches '
        'the errors of bootstrap().',
        hint: _failedStartHint,
      ),
    for (final clause in keepsOnSplash)
      issue(
        'main() catches the errors of bootstrap() of the type '
        '${clause.type} in a clause that neither calls showFailedStart() '
        'nor throws, so after such an error the app stays on the splash '
        'screen of the system.',
        hint: _clauseHint,
      ),
    for (final clause in throwsPast)
      issue(
        'main() throws in a clause that catches the errors of bootstrap() '
        'of the type ${clause.type}, and no clause that catches every error '
        'gets what it throws, so after such an error the app stays on the '
        'splash screen of the system.',
        hint: _clauseHint,
      ),
  ];
}

/// Where the errors of `bootstrap()` end, with [statements], the try
/// statements around its call, the innermost first, and [shows], the calls
/// of `showFailedStart()`.
///
/// An error goes to the clauses of a statement in their order, and the
/// first clause that catches it decides: it shows the screen of a failed
/// start, or keeps the app on the splash screen, unless it throws. What a
/// clause throws skips the clauses after it and goes to the statement
/// around its own, as an error that no clause of a statement catches does,
/// and leaves `main()` after the outermost statement. The index has no
/// types, so a clause that does not catch every error gets some of the
/// errors, and the first one that catches every error gets the rest.
///
/// `caught` says whether a clause catches every error, `shown` whether
/// every such clause that gets an error shows the screen, `keepsOnSplash`
/// has the other clauses that get an error and neither show the screen nor
/// throw, and `throwsPast` those that throw what no clause that catches
/// every error gets.
({
  bool caught,
  bool shown,
  List<IndexedCatch> keepsOnSplash,
  List<IndexedCatch> throwsPast,
}) _endsOfAnError(
  List<IndexedTry> statements,
  List<IndexedInvocation> shows,
) {
  var shown = true;
  final keepsOnSplash = <IndexedCatch>[];
  // What reaches the statement of the walk: the errors that no clause
  // caught, and those that the clauses in [thrown] threw.
  var uncaught = true;
  var thrown = <IndexedCatch>[];
  for (final statement in statements) {
    if (!uncaught && thrown.isEmpty) break;
    final ends = _endsInClauses(statement, shows);
    if (ends.hidden) shown = false;
    keepsOnSplash.addAll(ends.keepsOnSplash);
    if (ends.catchesEverything) uncaught = false;
    thrown = [if (!ends.catchesEverything) ...thrown, ...ends.throwing];
  }
  return (
    caught: !uncaught,
    shown: shown && !thrown.any((clause) => clause.catchesEverything),
    keepsOnSplash: keepsOnSplash,
    throwsPast: [
      for (final clause in thrown)
        if (!clause.catchesEverything) clause,
    ],
  );
}

/// Where the clauses of [statement] take an error that reaches it, in the
/// order of the clauses, up to the first that catches every error, after
/// which no clause gets one. [shows] are the calls of the screen of a
/// failed start, whose clauses end the errors that they get.
///
/// `throwing` has the other clauses that throw, `hidden` says whether such
/// a clause catches every error and neither shows the screen nor throws,
/// `keepsOnSplash` has the other clauses that neither show the screen nor
/// throw, and `catchesEverything` says whether a clause catches every
/// error.
({
  List<IndexedCatch> throwing,
  bool hidden,
  List<IndexedCatch> keepsOnSplash,
  bool catchesEverything,
}) _endsInClauses(IndexedTry statement, List<IndexedInvocation> shows) {
  final throwing = <IndexedCatch>[];
  var hidden = false;
  final keepsOnSplash = <IndexedCatch>[];
  for (final clause in statement.clauses) {
    // The errors of a clause that shows the screen end there.
    if (!shows.any((show) => clause.holds(show.offset))) {
      if (clause.throws) {
        throwing.add(clause);
      } else if (clause.catchesEverything) {
        hidden = true;
      } else {
        keepsOnSplash.add(clause);
      }
    }
    if (clause.catchesEverything) {
      return (
        throwing: throwing,
        hidden: hidden,
        keepsOnSplash: keepsOnSplash,
        catchesEverything: true,
      );
    }
  }
  return (
    throwing: throwing,
    hidden: hidden,
    keepsOnSplash: keepsOnSplash,
    catchesEverything: false,
  );
}

List<SmfIssue> _checkMainSequence(StructuralRuleInput<AppEntryData> input) {
  const path = AppEntryRole.mainFile;
  final file = input.files[path];
  if (file == null) return const [];
  final main = AppEntryRole.main.name;

  Iterable<IndexedInvocation> calls(String name, {String? target}) =>
      file.invocationsOf(name, within: main).where(
            (invocation) => target == null || invocation.target == target,
          );

  final ensureInitialized =
      calls('ensureInitialized', target: 'WidgetsFlutterBinding').firstOrNull;
  final bootstrap = calls(AppEntryRole.bootstrap.name).firstOrNull;
  // The try statements around bootstrap(), and their clauses.
  final statements = bootstrap?.tries ?? const <IndexedTry>[];
  final clauses = bootstrap?.caughtBy ?? const <IndexedCatch>[];
  final runApps = calls('runApp').toList();
  bool inClause(IndexedInvocation call) =>
      clauses.any((clause) => clause.holds(call.offset));
  bool inFinally(IndexedInvocation call) => statements.any(
        (statement) => statement.finallyBlock?.holds(call.offset) ?? false,
      );
  // The runApp() that runs the app once the start-up succeeded.
  final runApp =
      runApps.where((call) => !inClause(call) && !inFinally(call)).firstOrNull;
  SmfIssue issue(String problem, {String? hint}) =>
      SmfIssue(problem, hint: hint, origin: input.owners[path], path: path);
  return [
    if (ensureInitialized == null)
      issue('main() does not call WidgetsFlutterBinding.ensureInitialized().'),
    ..._bootstrapIssues(
      bootstrap,
      calls(AppEntryRole.showFailedStart.name).toList(),
      issue,
    ),
    if (runApps.isEmpty) issue('main() does not call runApp().'),
    for (final call in runApps)
      if (inClause(call))
        issue(
          'main() calls runApp() in a clause that catches the errors of '
          'bootstrap(), so it runs the root of the app over the screen of a '
          'failed start.',
          hint: 'Return after showFailedStart(), and call runApp() after the '
              'try statement.',
        )
      else if (inFinally(call))
        issue(
          'main() calls runApp() in the finally block of the try statement '
          'around bootstrap(), so it runs the root of the app over the '
          'screen of a failed start too.',
          hint: 'Return after showFailedStart(), and call runApp() after the '
              'try statement.',
        ),
    if (ensureInitialized != null &&
        bootstrap != null &&
        runApp != null &&
        !(ensureInitialized.offset < bootstrap.offset &&
            bootstrap.offset < runApp.offset))
      issue(_outOfOrder),
  ];
}

/// Whether [invocation] creates a `MaterialApp`, with or without `const`;
/// the index records `MaterialApp.router()` as `router()` on the target
/// `MaterialApp`.
bool _createsMaterialApp(IndexedInvocation invocation) =>
    switch ((invocation.name, invocation.target)) {
      ('MaterialApp', null) || ('router', 'MaterialApp') => true,
      _ => false,
    };

/// The Dart files in `lib/` of the provider of the app entry among the files
/// of [input], each with its path and the id of the provider: the root is
/// in the code of the app, not in its tests.
Iterable<(String, DartFileIndex, ModuleId)> _filesOfProvider(
  StructuralRuleInput<AppEntryData> input,
) sync* {
  for (final MapEntry(key: path, value: file) in input.files.entries) {
    final owner = input.owners[path];
    if (owner is! ModuleOrigin || !path.startsWith('lib/')) continue;
    final module = input.module(owner.module);
    if (!(module?.provides.contains(appEntryRole) ?? false)) continue;
    yield (path, file, owner.module);
  }
}

List<SmfIssue> _checkMaterialRoot(StructuralRuleInput<AppEntryData> input) {
  ModuleId? provider;
  for (final (_, file, module) in _filesOfProvider(input)) {
    if (file.invocations.any(_createsMaterialApp)) return const [];
    provider = module;
  }
  // The required symbols report the files of a provider that are missing.
  if (provider == null) return const [];
  return [
    SmfIssue(
      'The root of the app must be a MaterialApp, but the module $provider '
      'creates none in lib/.',
      hint: 'Build the root widget as a MaterialApp, or a MaterialApp.router '
          'when the router role is present: the screens of the modules need '
          'its theme and MaterialLocalizations.',
      origin: ModuleOrigin(provider),
    ),
  ];
}

/// The index cannot tell which `MaterialApp` of the provider is the root of
/// the app, so the rule asks the same of every one that the provider
/// creates in `lib/`: one in a helper of a widget or in a function, such as
/// an app for tests, is reported too.
List<SmfIssue> _checkRootInBuild(StructuralRuleInput<AppEntryData> input) => [
      for (final (path, file, provider) in _filesOfProvider(input))
        for (final invocation in file.invocations)
          if (_createsMaterialApp(invocation) && !_inBuild(file, invocation))
            SmfIssue(
              '$path creates a MaterialApp outside a method '
              'build(BuildContext context) of a class. Every MaterialApp '
              'that the provider creates in lib/ counts, since each may be '
              'the root of the app, whose arguments from the modules read '
              'the context of such a build.',
              hint: 'Create it in the build(BuildContext context) of a '
                  'widget. main() runs the widget that creates the root '
                  'inside the root wrappers.',
              origin: ModuleOrigin(provider),
              path: path,
            ),
    ];

/// Whether [invocation] of [file] is in a method `build` of a class whose
/// first parameter is `BuildContext context`.
bool _inBuild(DartFileIndex file, IndexedInvocation invocation) =>
    invocation.enclosingMember == 'build' &&
    file.declarations.any(
      (declaration) =>
          declaration.name == invocation.enclosingDeclaration &&
          declaration.members.any(_isBuildWithContext),
    );

/// Whether [member] is a method `build`, not a getter or a setter of that
/// name, whose first parameter is the positional `BuildContext context`.
bool _isBuildWithContext(IndexedMember member) =>
    member.name == 'build' &&
    member.kind == MemberKind.method &&
    switch (member.parameters) {
      [
        IndexedParameter(
          name: 'context',
          type: 'BuildContext',
          kind: ParameterKind(isNamed: false),
        ),
        ...,
      ] =>
        true,
      _ => false,
    };
