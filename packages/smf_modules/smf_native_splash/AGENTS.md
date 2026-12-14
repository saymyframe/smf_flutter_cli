# smf_native_splash

The guide of the module `native_splash` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the splash role. The contract of each, with its tests in running apps: [splash](../../smf_contracts/doc/roles/splash.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_native_splash` | `native_splash` | Provides the splash role with flutter_native_splash: the mark of Say My Frame, in green on cream in the light mode of the device and in cream on green in the dark mode, in place of the white screen of `flutter create`. Its brick has the two images of the role and `flutter_native_splash.yaml` with the colours, which it takes from the palette of Say My Frame by value. The package is a dev dependency of the app, and no code of the app imports it. A step after generation runs the tool. The step is skippable, so a tool that fails costs a warning and the command for later, and the app stays. `android_min_sdk` stays out of the configuration: with it, the tool leaves `drawable-v21/launch_background.xml` without an image, and Android below 12 shows that file. All flavors share the screen. |

## Its app tests

`smf_native_splash` keeps the app test of its module, `native_splash`, for what the real flutter_native_splash leaves in the app, which a new version of the tool may change. From Android 12 on, the splash screen has the colours of the module in each mode. The tool rewrites `Info.plist`, whose keys must stay: `CFBundleDisplayName` and the other keys that read a build variable still read one. The test does not look at `UIStatusBarHidden`, which the tool adds and nothing relies on. `test/sources_test.dart` of the package decodes the two images of the brick with package:image: a canvas of 1152 by 1152, a transparent background, one colour of ink that shows on the background of its mode, and no ink outside the circle that Android 12 and later keep.
