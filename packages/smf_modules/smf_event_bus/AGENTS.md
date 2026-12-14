# smf_event_bus

The guide of the module `event_bus` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the events role and uses the DI role. The contract of each, with its tests in running apps: [events](../../smf_contracts/doc/roles/di.md), [DI](../../smf_contracts/doc/roles/di.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_event_bus` | `event_bus` | Provides the events role: a service on the event_bus package through which parts of the app that do not know each other exchange events. |
