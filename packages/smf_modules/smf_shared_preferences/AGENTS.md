# smf_shared_preferences

The guide of the module `shared_preferences` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the preferences role and uses the DI role. The contract of each, with its tests in running apps: [preferences](../../smf_contracts/doc/roles/preferences.md), [DI](../../smf_contracts/doc/roles/di.md).

Its app test, `shared_preferences`, is in [di.md](../../smf_contracts/doc/roles/di.md), with the test of the preferences role.

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_shared_preferences` | `shared_preferences` | Provides the preferences role with the shared_preferences package: the settings of the app that are no secret, such as the theme mode, which the app remembers between its launches. |
