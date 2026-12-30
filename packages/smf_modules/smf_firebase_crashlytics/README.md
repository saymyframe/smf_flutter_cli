# smf_firebase_crashlytics

The SMF module of [Firebase Crashlytics](https://firebase.google.com/docs/crashlytics) with [firebase_crashlytics](https://pub.dev/packages/firebase_crashlytics). It provides the crash reporting role of SMF: the app reports to Crashlytics the errors that it does not handle, and those that its code reports through its `CrashReporter`.

An app can have several modules that provide crash reporting, and the reporter of the app forwards each report to all of them. Crashlytics works on the Firebase app, so the module depends on [smf_firebase_core](https://pub.dev/packages/smf_firebase_core), which comes with it and sets up Firebase.

On macOS, `flutterfire configure` adds a build phase for Crashlytics to the Xcode project and writes it again in each run. So the module adds a script to the app, which `tool/configure_firebase.dart` runs after flutterfire for each flavor: it points the phase at the upload script of Crashlytics where Flutter puts it, so that `flutter build ipa` finds it. After you run `flutterfire configure` yourself, run the command that the README of the app gives. An app that an older flutterfire_cli configured on a Mac keeps the phase of that version until `tool/configure_firebase.dart` runs again there with 1.5.0 or a later 1.x. With the phase of 1.4.1, the debug symbols of a build may never reach Crashlytics, without an error. With that of 1.4.0, the app fails to build for iOS with Swift Package Manager; see [Firebase](https://doc.saymyframe.com/guides/firebase#an-app-configured-with-flutterfire_cli-140).

## Use with the SMF CLI

`smf create` asks which modules provide the crash reporting of the app, and the answer may be none. To choose this one without the question:

```bash
smf create my_app -m firebase_crashlytics
```

You don't add this package to an app yourself: `smf create` of the [SMF CLI](https://pub.dev/packages/smf_flutter_cli) puts what the module generates into the app.

SMF generates apps for Flutter 3.44 or newer and Dart 3.12 or newer. It is tested on macOS, Linux and Windows.

## Documentation

- [The firebase_crashlytics module](https://doc.saymyframe.com/modules/firebase-crashlytics)
- [Firebase](https://doc.saymyframe.com/guides/firebase)
