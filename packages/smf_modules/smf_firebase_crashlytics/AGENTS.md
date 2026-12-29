# smf_firebase_crashlytics

The guide of the module `firebase_crashlytics` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the crash reporting role and uses the DI role. The contract of each, with its tests in running apps: [crash reporting](../../smf_contracts/doc/roles/analytics.md), [DI](../../smf_contracts/doc/roles/di.md). It depends on [`firebase_core`](../smf_firebase_core/AGENTS.md).

CI archives an app with it on macOS and checks its build phase in an app that flutterfire configured: see the [guide of the workflows](../../../.github/workflows/AGENTS.md). `test/support/crashlytics_phases.dart` repeats the build phase for Crashlytics of the flutterfire_cli that `firebase_core` activates, whose version the archive test takes from the README of the app, and the phases of 1.4.0 and 1.4.1, for the apps that were configured before. The phase of 1.5.0 has the debug symbols of the app as its inputs and is the last one of the target `Runner`, so that Xcode runs it once they are written, which the archive test checks: flutterfire itself succeeds without them, and they never reach Crashlytics. The archive test runs the phases with the real FlutterFire CLI, which only the commands of the CI of the app install, as its README has them: without them the archive ends in the first phase, with the exit code 127. Its wrapper of the CLI notes what a phase asks for and the size of the debug symbols at that moment, gives the CLI no network, and never fails the phase, since Flutter hides what a phase says and blames a missing Development Team. The exit code 0 of the CLI covers only the validation of the upload script of Crashlytics (`Crashlytics/run`). The script then starts the upload in the background and throws its output away, so the test shows no upload, and a machine of CI that stops at the end of the job may cut one off without a trace. The README of the app says so, and how to upload the symbols by hand. A phase that embeds something in the app has to come before it, or the build has a cycle.

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_firebase_crashlytics` | `firebase_crashlytics` | Provides the crash reporting role with Firebase Crashlytics (an app can have several providers of it); depends on `smf_firebase_core`. |
