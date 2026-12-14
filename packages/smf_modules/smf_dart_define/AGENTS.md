# smf_dart_define

The guide of the module `dart_define` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the env role. The contract of each, with its tests in running apps: [env](../../smf_contracts/doc/roles/env.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_dart_define` | `dart_define` | Provides the env role with `--dart-define-from-file`, an option of the `flutter` tool. `AppEnv` of `lib/core/env/app_env.dart` has a static getter for each key, which reads its value with `const String.fromEnvironment` and returns `null` for an empty one. Its `supplied` is `bool.hasEnvironment` of the keys joined by `||`, since the argument declares each key that `.env` has a line of, also with an empty value, and `true` in an app without keys. Nothing is generated after an edit of `.env`, and the analyzer sees the empty values, so a fresh clone of the app analyzes and builds in debug mode, while a release build without the argument stops in the check of the role. The module gives the role `--dart-define-from-file=.env` as its tool arguments, and the run configurations that the template of the role writes pass them. The README of the app gives the commands with the argument, with `--flavor prod` on each build for a store, says to start `flutter run` again after an edit of `.env`, and tells how an archive in Xcode gets the values. |
