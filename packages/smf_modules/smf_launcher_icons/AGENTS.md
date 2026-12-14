# smf_launcher_icons

The guide of the module `launcher_icons` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the app icon role. The contract of each, with its tests in running apps: [app icon](../../smf_contracts/doc/roles/app_icon.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_launcher_icons` | `launcher_icons` | Provides the app icon role with flutter_launcher_icons: an opaque icon on iOS and an adaptive icon with a themed variant on Android, made from `assets/branding/icon.png` and `assets/branding/icon_foreground.png` of its brick, which show the cell `My` of Say My Frame. Its step runs `tool/update_app_icon.dart`, a script of the app, which a developer runs again after a change of an image. flutter_launcher_icons 0.14.4 writes the name of the icon into every build setting of the Xcode project whose name has `ASSETCATALOG`, so the script gives `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` its value back, or `YES` after a run of the tool alone. The tool is only a dev dependency of the app. The workspace cannot depend on it, since `melos` needs a later `cli_util` than the tool, so the test of the script has a stand-in for the library of the tool. All flavors share the icon. The step is skippable, so a tool that fails leaves the app with the logo of Flutter and a warning. |

## Its app tests

`smf_launcher_icons` keeps the app test of its module, `launcher_icons`, for what the real tool and the script leave in the app, which no test of the package sees since the tool is no dependency of the package. Every `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` of the Xcode project is `YES`, every `ASSETCATALOG_COMPILER_APPICON_NAME` is `AppIcon`, and the app has no `flutter_launcher_icons-*.yaml`. The constraint of the tool is a caret, so a later version that damages another line of that setting fails the nightly run here.
