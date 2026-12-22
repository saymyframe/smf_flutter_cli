# smf_material_theme

The guide of the module `material_theme` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the theme role, requires the preferences role and uses the settings screen role and the localization role. The contract of each, with its tests in running apps: [theme](../../smf_contracts/doc/roles/theme.md), [preferences](../../smf_contracts/doc/roles/preferences.md), [settings screen](../../smf_contracts/doc/roles/settings_screen.md), [localization](../../smf_contracts/doc/roles/localization.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_material_theme` | `material_theme` | Provides the theme role: a light and a dark Material 3 theme in `lib/core/theme/app_theme.dart`, the file that a developer edits for another look, with a palette, text styles and the look of the components. Its brick has the files of the font of the themes with their licence, in `assets/fonts/geist/` of the app, and the module declares the family in the pubspec: an app loads no font from the network and gets no package for it. The theme mode that the user selects is the role's, with every provider: its template remembers the mode in the preferences, which the role requires, and adds its entry to the settings screen. |

Material gives a filled button a least height and no space above and below its label. So `_withRoom` of `app_theme.dart`, the `foregroundBuilder` of the filled buttons, puts 10 pixels there, for a label of two lines or a large text. It is no `padding` of the style: that would replace the padding of Material at the sides, which gets narrower as the text grows, and a button with a `padding` of its own would not have it. It is a function of the file rather than a closure, so that the theme which each build of the root creates equals the one before. The other buttons of the themes need none of it: Material takes the space above and below the label of a text button away as the text grows, down to none at twice its size, but a text button has no box at rest, so nothing shows it, and the role caps the text of the segmented button of its theme mode.

## Its app tests

`smf_material_theme` keeps the app test of its module, `material_theme`, for the height of its filled buttons, which only the real Flutter tells: the tests of the package read the file of the themes over a stand-in for the material library. It starts no app. In each theme, with the text at up to three times its size, a filled button, one that takes no tap, one with an icon and one with a style of its own leave 10 pixels at least above and below a label of one line or more, and are 60 pixels high where the label has the room.
