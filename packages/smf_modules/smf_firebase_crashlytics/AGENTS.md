# smf_firebase_crashlytics

The guide of the module `firebase_crashlytics` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the crash reporting role and uses the DI role. The contract of each, with its tests in running apps: [crash reporting](../../smf_contracts/doc/roles/analytics.md), [DI](../../smf_contracts/doc/roles/di.md). It depends on [`firebase_core`](../smf_firebase_core/AGENTS.md).

CI archives an app with it on macOS and checks its build phase in an app that flutterfire configured: see the [guide of the workflows](../../../.github/workflows/AGENTS.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_firebase_crashlytics` | `firebase_crashlytics` | Provides the crash reporting role with Firebase Crashlytics (an app can have several providers of it); depends on `smf_firebase_core`. |
