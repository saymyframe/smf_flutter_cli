# smf_gen_l10n

The guide of the module `gen_l10n` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the localization role, requires the preferences role and uses the settings screen role. The contract of each, with its tests in running apps: [localization](../../smf_contracts/doc/roles/localization.md), [preferences](../../smf_contracts/doc/roles/preferences.md), [settings screen](../../smf_contracts/doc/roles/settings_screen.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_gen_l10n` | `gen_l10n` | Provides the localization role with gen-l10n of Flutter: it writes the texts of the modules into ARB files, one for each language of the app, and `flutter pub get` generates the class through which code reads them. Its `l10n.yaml` gives gen-l10n the header `// ignore_for_file: deprecated_member_use`: the code that gen-l10n of Flutter 3.50 writes still uses `GlobalMaterialLocalizations` and `GlobalCupertinoLocalizations`, which Flutter 3.50 deprecates for `material_ui` and `cupertino_ui`, and the apps keep the Material library of Flutter (see "Generated files and templates" of the root `AGENTS.md`). |
