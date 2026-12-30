# smf_github_actions

The SMF module that gives an app its CI on GitHub Actions. It provides the CI role of SMF.

The role says what CI runs, and this module writes that into two workflows. `.github/workflows/ci.yml` has the checks and a build:

- Each push to a branch runs `flutter pub get`, the format check, `flutter analyze` and `flutter test`. They pass on the first push without any setup.
- From the Actions tab of the repository, or with `gh workflow run ci.yml -f environment=staging`, a developer builds a release APK for `dev`, `staging` or `prod`. The APK is an artifact of the run. The Android project of the app signs it. This job has no upload key of yours, so that is with a debug key, and the APK is for testers.

`.github/workflows/release.yml` releases the app of `prod` to the internal track of Google Play, to TestFlight, or to both. It runs only when a developer starts it and picks the store, from the Actions tab or with `gh workflow run release.yml`. Each store has three jobs:

- The first one checks the setup before a build starts, and lists every problem that it finds.
- The next one builds the app. For Google Play, your upload key signs the app bundle. For TestFlight, the job archives the iOS app and signs nothing. Before that, it installs the Dart tools that the modules of the app name for the iOS build.
- The last one sends the app to the store. For TestFlight, it first signs the app with your key of App Store Connect, so you make no certificate and no provisioning profile. When only this job fails, GitHub can run it again with the same file for three days.

A problem with one store does not stop the release to the other. The build and the upload for TestFlight run on a Mac with Xcode 27, and every other job runs on Linux.

The packages of the app run their code in the build, so the job of a build never gets the key of a store account. The jobs that have such a key run only scripts from the repository, with Dart from an action of the Dart team, and no job of a release uses a cache. The scripts come from the role too. CI builds the iOS app only for a release.

Every build writes `.env` from the variables of its GitHub environment, through `tool/write_env.dart`, which the role generates in an app with the env role. A release also reads its secrets from the environment `prod`. No value is a part of the text of a script. Each action is pinned to a full commit, with its tag in a comment, so the files do not change under you. Nothing updates the pins, and both workflows run the latest stable Flutter. The README of the app tells how to stay on one version of Flutter, and how to set up and start a release.

## Use with the SMF CLI

`smf create` asks which module provides CI, and offers none as well. To choose it without the question:

```bash
smf create my_app -m github_actions
```

You don't add this package to an app yourself: `smf create` of the [SMF CLI](https://pub.dev/packages/smf_flutter_cli) puts what the module generates into the app.

SMF generates apps for Flutter 3.44 or newer and Dart 3.12 or newer. It is tested on macOS, Linux and Windows.

## Documentation

- [The github_actions module](https://doc.saymyframe.com/modules/github-actions)
