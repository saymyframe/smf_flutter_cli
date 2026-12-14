# smf_go_router

The guide of the module `go_router` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the router role and uses the layout role and the localization role. The contract of each, with its tests in running apps: [router](../../smf_contracts/doc/roles/router.md), [layout](../../smf_contracts/doc/roles/layout.md), [localization](../../smf_contracts/doc/roles/localization.md).

Its tests of what go_router alone does, `go_router_screens`, `go_router_branches` and `go_router_conditions`, are in the [guide of `smf_flutter_cli`](../../smf_flutter_cli/AGENTS.md), and the tests of the router role in [router.md](../../smf_contracts/doc/roles/router.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_go_router` | `go_router` | Provides the router role. Each route builds its page itself, a `MaterialPage` of `_page()` of `lib/core/router/app_router_factory.dart`: go_router 17 picks the page of a route that has only a builder by the class of the root of the app, and gives one with no transition under a `MaterialApp` of another library, such as that of `material_ui`. |
