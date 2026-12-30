# Generate a Flutter app with CI on GitHub Actions

`github_actions` is the module of the [SMF CLI](https://pub.dev/packages/smf_flutter_cli) that gives an app its CI on GitHub Actions. Choose it with `-m`:

```bash
dart pub global activate smf_flutter_cli
smf create my_app --org com.yourcompany -m github_actions --no-input
```

Put your own organization in place of `com.yourcompany`. It becomes a part of the id of the app, and no store takes an app under `com.example`, the default.

The app gets `.github/workflows/ci.yml` and `.github/workflows/release.yml`. Push the app to a repository on GitHub, and each push runs these commands in a fresh copy of the repository:

```bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

With the workflows on the default branch of the repository, build a release APK for `dev`, `staging` or `prod` from the Actions tab, or with the GitHub CLI:

```bash
gh workflow run ci.yml -f environment=staging
```

The APK is an artifact of the run. That build has no upload key of yours, so the Android project of the app signs it with a debug key, and the APK is for testers.

Once you have set up the environment `prod` on GitHub, as the README of the app tells, one command builds the app of `prod`, signs it, and sends it to the internal track of Google Play and to TestFlight:

```bash
gh workflow run release.yml
```

To release to one of them, name it:

```bash
gh workflow run release.yml -f store='TestFlight'
```

In an app with a provider of the env role, such as `dart_define`, a build takes the values of `.env` from the variables of the GitHub environment of that name:

```bash
gh variable set MY_SERVICE_KEY --env staging --body '<value>'
```

Every value of `.env` ends up in the app, so never use one for a secret. The secrets of a release are secrets of the environment `prod`, and none of them gets into the app.

The documentation has more on [the github_actions module](https://doc.saymyframe.com/modules/github-actions).
