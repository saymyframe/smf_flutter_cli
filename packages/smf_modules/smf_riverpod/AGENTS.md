# smf_riverpod

The guide of the module `riverpod` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the state management role. The contract of each, with its tests in running apps: [state management](../../smf_contracts/doc/roles/state_management.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_bloc`, `smf_riverpod` | `bloc`, `riverpod` | Provide the state management role; an app has at most one. In an app whose controllers keep values that screens read, such as the theme mode, each gives every value a read-only bridge from a render hook: `riverpod` a `NotifierProvider` of a `ListenableNotifier` in `lib/core/state/shared_state_providers.dart`, such as `themeModeProvider`, which a widget reads with `ref.watch`, and `bloc` a cubit of a `ListenableCubit` in `lib/core/state/shared_state_cubits.dart`, such as `ThemeModeCubit`, which a widget reads with `context.watch` and which `SharedStateCubits` provides lazily among the root wrappers. A bridge follows its value from its first read until the app ends, and code changes the value only through its controller. Each has a second note for coding agents in such an app, which names the file of the bridges. |
