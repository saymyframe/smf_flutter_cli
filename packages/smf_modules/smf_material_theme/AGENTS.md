# smf_material_theme

The guide of the module `material_theme` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the theme role, requires the preferences role and uses the settings screen role and the localization role. The contract of each, with its tests in running apps: [theme](../../smf_contracts/doc/roles/theme.md), [preferences](../../smf_contracts/doc/roles/preferences.md), [settings screen](../../smf_contracts/doc/roles/settings_screen.md), [localization](../../smf_contracts/doc/roles/localization.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_material_theme` | `material_theme` | Provides the theme role: a light and a dark Material 3 theme in `lib/core/theme/app_theme.dart`, the file that a developer edits for another look, with a palette, text styles and the look of the components. Its brick has the files of the font of the themes with their licence, in `assets/fonts/geist/` of the app, and the module declares the family in the pubspec: an app loads no font from the network and gets no package for it. The theme mode that the user selects is the role's, with every provider: its template remembers the mode in the preferences, which the role requires, and adds its entry to the settings screen. |
