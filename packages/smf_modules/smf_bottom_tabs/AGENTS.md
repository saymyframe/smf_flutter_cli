# smf_bottom_tabs

The guide of the module `bottom_tabs` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the layout role, requires the router role and uses the localization role. The contract of each, with its tests in running apps: [layout](../../smf_contracts/doc/roles/layout.md), [router](../../smf_contracts/doc/roles/router.md), [localization](../../smf_contracts/doc/roles/localization.md).

Its test of the tabs of the bar, `bottom_tabs_screens`, is in the [guide of `smf_flutter_cli`](../../smf_flutter_cli/AGENTS.md), and the tests of the layout role in [router.md](../../smf_contracts/doc/roles/router.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_bottom_tabs` | `bottom_tabs` | Provides the layout role: tabs in a bar at the bottom for the destinations of the features, which the router builds its main navigation around. Each tab has the icon of its destination and its label in the language of the app. The module draws the bar itself, in the colours of the theme: the selected tab differs from the others only in its colour, and each tab is one button for a screen reader. Between the screen and the bar, the shell shows the strip of the layout role, `AppShellStrip`, without the inset at the bottom of the device, which the bar takes. With one destination the strip is the whole `bottomNavigationBar` and keeps that inset, and the screen, which `extendBody` lets reach behind the strip, ends where the strip starts and keeps what the strip leaves of the inset: all of it while the strip shows nothing. The layout requires the router role. |
