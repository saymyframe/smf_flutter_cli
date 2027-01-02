# AGENTS.md

Guidance for AI coding agents working in this repository. Human contributors: see [CONTRIBUTING.md](CONTRIBUTING.md) and [README.md](README.md). The documentation for users and module authors is at [doc.saymyframe.com](https://doc.saymyframe.com).

SMF (Say My Frame) is a Flutter CLI (`smf create`) that generates apps from independent modules (routing, DI, Firebase, features, ...). It is a Dart pub workspace managed by Melos. Every package is versioned and published to pub.dev on its own.

## Where the rest is

This file has what every change needs. The rest is next to the code that it is about:

- `packages/smf_modules/smf_<module>/AGENTS.md`: what the module does, the roles that it provides, requires, uses or feeds, with links to their contracts, and its app tests.
- `packages/smf_contracts/doc/roles/<role>.md`: the contract of each role and the tests that check it in running apps. [app entry](packages/smf_contracts/doc/roles/app_entry.md), [router](packages/smf_contracts/doc/roles/router.md), [layout](packages/smf_contracts/doc/roles/layout.md), [localization](packages/smf_contracts/doc/roles/localization.md), [settings screen](packages/smf_contracts/doc/roles/settings_screen.md), [onboarding screen](packages/smf_contracts/doc/roles/onboarding_screen.md), [preferences](packages/smf_contracts/doc/roles/preferences.md), [state management](packages/smf_contracts/doc/roles/state_management.md), [theme](packages/smf_contracts/doc/roles/theme.md), [notifications](packages/smf_contracts/doc/roles/notifications.md), [DI and events](packages/smf_contracts/doc/roles/di.md), [push](packages/smf_contracts/doc/roles/push.md), [auth](packages/smf_contracts/doc/roles/auth.md), [REST](packages/smf_contracts/doc/roles/rest.md), [env](packages/smf_contracts/doc/roles/env.md), [purchases](packages/smf_contracts/doc/roles/purchases.md), [ads](packages/smf_contracts/doc/roles/ads.md), [review](packages/smf_contracts/doc/roles/review.md), [feedback](packages/smf_contracts/doc/roles/feedback.md), [remote config](packages/smf_contracts/doc/roles/remote_config.md), [analytics and crash reporting](packages/smf_contracts/doc/roles/analytics.md), [app icon](packages/smf_contracts/doc/roles/app_icon.md), [splash](packages/smf_contracts/doc/roles/splash.md) and [CI](packages/smf_contracts/doc/roles/ci.md).
- [`packages/smf_contracts/AGENTS.md`](packages/smf_contracts/AGENTS.md): what modules describe through the DSLs and what the contract harness checks of it, files and code that depend on a role or on its choice, the options of roles, the codes of warnings, and the steps by hand.
- [`packages/smf_pipeline/AGENTS.md`](packages/smf_pipeline/AGENTS.md): the order of the checks of the machine, the steps after generation and what a run tells of them, and the cases of the contract harness.
- [`packages/smf_pipeline/fixture_registry/AGENTS.md`](packages/smf_pipeline/fixture_registry/AGENTS.md): the app tests of modules and their mocks, the app of several providers, and the broken providers.
- [`packages/smf_flutter_cli/AGENTS.md`](packages/smf_flutter_cli/AGENTS.md): the matrix tools and the checks of their app tests, how a run chooses its apps, the apps of the values of mode options, and the commands of the CI of an app.
- [`.github/workflows/AGENTS.md`](.github/workflows/AGENTS.md): the jobs of CI and their plan, the nightly run, the native caches, the job `CI`, the jobs that got no runner, the annotations of failed tests, and what the tests that need more than the machine take.
- [`.github/scripts/AGENTS.md`](.github/scripts/AGENTS.md): the Macs of GitHub and our own Mac, the start of an app on a device, the answers of CI, and the jobs with Firebase.

Read the guide of a package before changing it, and the file of a role before changing the role, its template, a provider of it or a test of it. Claude Code loads the guide of a package once it reads a file there, through the `CLAUDE.md` next to it; other agents find the guides in this list. A change describes itself next to its code, in the guide of its package or in the file of its role, and this file takes only what holds for the whole repository. `tools/agents_md_test.dart` keeps this file within 32 KiB, which is what Codex reads, and every other guide within 40,000 characters, which Claude Code loads whole.

## The module model

- A module declares the roles it provides, requires or uses (router, DI, state management, ...) instead of depending on the modules that implement them. A module that only gives a role data, and renders the same files whether the app has the role or not, feeds the role instead (`ModuleDescriptor.feeds`), and so does the template of a role (`Role.feeds`). Its data applies only where the role is present, as all data does, and the module rules of the role check a module that feeds it. It gets nothing else of the role: no `when`, `whenChosen` or `RoleVar` of it, no socket, no symbol and no presence flag, and the hooks of a role that feeds another neither read its data nor ask for its presence. A feeder does not also provide, require or use a role that it feeds, and a role feeds neither itself nor a role that it requires or uses (`ModuleRegistry.problemsOf`). It puts code into typed sockets instead of patching files, and never learns which provider of a role was selected. The model is `package:smf_contracts/smf_contracts.dart`; `package:smf_contracts/core.dart` is its core without concrete roles.
- `packages/smf_pipeline/` is the generation pipeline of `smf create`. It imports only `core.dart` and knows no concrete module or role; `test/architecture_test.dart` checks this.
- The CLI offers the modules listed in `packages/smf_flutter_cli/lib/src/modules.dart`:

  | Package | Module (`-m`) | What it is |
  | --- | --- | --- |
  | `smf_flutter_core` | `flutter_core` | Provides the app entry, which every app has exactly one of, with the native flavors of the role. |
  | `smf_go_router` | `go_router` | Provides the router role with go_router. |
  | `smf_bloc`, `smf_riverpod` | `bloc`, `riverpod` | Provide the state management role; an app has at most one. |
  | `smf_home_flutter` | `home` | The feature `home`, the start screen at `/home`. |
  | `smf_settings` | `settings` | The feature `settings`, the settings screen at `/settings`; provides the settings screen role. |
  | `smf_bottom_tabs` | `bottom_tabs` | Provides the layout role: tabs in a bar at the bottom. |
  | `smf_material_theme` | `material_theme` | Provides the theme role: a light and a dark Material 3 theme. |
  | `smf_launcher_icons` | `launcher_icons` | Provides the app icon role with flutter_launcher_icons. |
  | `smf_gen_l10n` | `gen_l10n` | Provides the localization role with gen-l10n of Flutter. |
  | `smf_native_splash` | `native_splash` | Provides the splash role with flutter_native_splash. |
  | `smf_get_it` | `get_it` | Provides the dependency injection (DI) role with get_it. |
  | `smf_event_bus` | `event_bus` | Provides the events role with the event_bus package. |
  | `smf_shared_preferences` | `shared_preferences` | Provides the preferences role with the shared_preferences package. |
  | `smf_dart_define` | `dart_define` | Provides the env role with `--dart-define-from-file`. |
  | `smf_onboarding` | `onboarding` | The feature `onboarding` at `/onboarding`; provides the onboarding screen role. |
  | `smf_local_notifications` | `local_notifications` | Provides the notifications role with flutter_local_notifications. |
  | `smf_firebase_core` | `firebase_core` | Infrastructure without a role that sets up Firebase for each flavor of the app. |
  | `smf_firebase_crashlytics` | `firebase_crashlytics` | Provides the crash reporting role with Firebase Crashlytics. |
  | `smf_sentry` | `sentry` | Provides the crash reporting role with Sentry. |
  | `smf_firebase_analytics` | `firebase_analytics` | Provides the analytics role with Firebase Analytics. |
  | `smf_posthog` | `posthog` | Provides the analytics role with PostHog. |
  | `smf_firebase_messaging` | `firebase_messaging` | Provides the push role with Firebase Cloud Messaging. |
  | `smf_firebase_auth` | `firebase_auth` | Provides the auth role with Firebase Authentication. |
  | `smf_google_sign_in` | `google_sign_in` | Infrastructure without a role that gives the auth role Google sign-in. |
  | `smf_apple_sign_in` | `apple_sign_in` | Infrastructure without a role that gives the auth role Sign in with Apple. |
  | `smf_sign_in` | `sign_in` | The feature `sign_in`: the screens of sign-in and of the account. |
  | `smf_dio` | `dio` | Provides the REST role with dio. |
  | `smf_revenuecat` | `revenuecat` | Provides the purchases role with RevenueCat. |
  | `smf_paywall` | `paywall` | The feature `paywall`: the paywall and the screen of the subscription. |
  | `smf_admob` | `admob` | Provides the ads role with Google AdMob. |
  | `smf_in_app_review` | `in_app_review` | Provides the review role with in_app_review. |
  | `smf_email_feedback` | `email_feedback` | Provides the feedback role: a new mail to the developer. |
  | `smf_firebase_remote_config` | `firebase_remote_config` | Provides the remote config role with Firebase Remote Config. |
  | `smf_update_required` | `update_required` | The feature `update_required`, the screen "Update required". |
  | `smf_github_actions` | `github_actions` | Provides the CI role on GitHub Actions. |

  Each module has the rest in the `AGENTS.md` of its package.

- Within `smf_contracts`, `test/architecture_test.dart` keeps the core free of concrete roles. A module package checks in its own `test/architecture_test.dart`, with `ModulePackage` of `package:smf_pipeline/testing.dart`, that its code uses only the module model and the packages that the test lists, and what the package depends on. `ModulePackage` does not see `dependsOn`, so `modulePackageDependencyProblems` of the same library ties those packages to it: of the module packages, a package of modules depends only on `smf_contracts`, on the package of each module that one of its modules depends on, and on the package of each role that one of its modules declares (`ModuleDescriptor.roles`) or feeds (`ModuleDescriptor.feeds`), as `fake_feature` depends on `fake_roles` for the badge role. `test/modules_test.dart` of `smf_flutter_cli` runs it over the modules of the CLI, and `test/fixture_registry_test.dart` of `fixture_registry` over its two registries, which leave out the broken providers of `fake_broken`: they take the code of the fixtures that they break. `roleClassNameProblems` of the same library checks that the code in `lib/` of a package and of the module packages it depends on takes the name of each class that a role requires from the role, such as `LayoutRole.appShell.name`, rather than spelling it out in a string; `test/role_class_names_test.dart` of `smf_flutter_cli` and of `fixture_registry` runs it. A module package other than `smf_flutter_core` renders the apps of its tests with `smf_flutter_core` as a dev dependency, for their app entry; its `lib/` imports no other module but those it depends on. Nor does a module package name the modules that depend on it: `packages/smf_flutter_cli/test/modules_test.dart` fails when the `lib/` of a module package, but its bundles, or its `bricks/`, `example/` or `README.md` has the words of the id of such a module that the id of the module of the package lacks, one after another in their order, whatever their case and also inside a camelCase name, such as `crashlytics` in `smf_firebase_core`, or `Remote Config` and `remoteConfig` of `firebase_remote_config` there, though not `remote` or `config` alone. Dev dependencies between module packages must not form a cycle, because pub.dev resolves them when it analyzes a package: `smf_flutter_core` has none on modules, and of two modules whose tests need each other's role, one tests with a provider of its own in `test/`. `tools/package_graph_test.dart` checks the packages of the workspace for a cycle, and that `smf_flutter_cli` takes each published package of the workspace that it reaches through its dependencies as a dependency of its own, with `^` and the version of that package in the tree.

## Layout

```
packages/
  smf_contracts/              # the module model: modules, roles, sockets, contributions
  smf_pipeline/               # the generation pipeline of `smf create` and the contract test harness
    fixture_registry/         # the apps of the fixtures: snapshots, their Flutter matrix with its app tests, the app of several providers, and the apps of the broken providers
    test/fixtures/            # fake modules for the features of the model that no real module uses yet, and providers of roles with a known bug
  smf_modules/
    smf_contribution_engine/  # a standalone engine that patches Dart files; no module uses it
    smf_<module>/             # first-party modules: go_router, get_it, firebase_*, event_bus, shared_preferences, dart_define, home, settings, onboarding, local_notifications, sign_in, google_sign_in, apple_sign_in, dio, revenuecat, paywall, admob, in_app_review, email_feedback, update_required, sentry, posthog, github_actions, flutter_core, bloc, riverpod, bottom_tabs, gen_l10n, material_theme, launcher_icons, native_splash
  smf_flutter_cli/            # the `smf` binary: the modules it offers, and the terminal, files and processes of the machine; setup_steps.json, the catalog of the steps by hand of its modules
tools/                        # bundle_bricks.dart and sync_cli_version.dart; banlist.dart, coverage_check.dart, native_build.dart, test_annotations.dart, workspace_members.dart, mac_runner.dart, workflow_job.dart and ci_app_env.dart with their tests; package_graph_test.dart, build_workflow_test.dart, nightly_workflow_test.dart, requeue_workflow_test.dart, workflow_apps_test.dart, workflow_runners.dart, which these two and mac_workflow_test.dart share, with its test, boot_simulator_test.dart, final_xcode_test.dart, each_app_test.dart, start_app_test.dart, stop_swift_package_fetch_test.dart, build_apk_test.dart, mac_task_test.dart, mac_workflow_test.dart, firebase_registration_test.dart, flutterfire_version_test.dart, firebase_cli_version_test.dart, sonar_lcov_test.dart, matrix_plan_test.dart, app_tests_test.dart, app_test_imports_test.dart and workspace.dart, which the last two share; the tools read the members of the workspace with workspace_members.dart, the only file that reads them from the root pubspec, as banlist.dart checks
```

Dependencies point one way only: `smf_contracts` ← `smf_pipeline` and modules ← `smf_flutter_cli`. Contracts never depend on modules, the pipeline or the CLI; the pipeline never depends on a module. Modules use `smf_pipeline` only in their tests, for the contract harness.

## The core principle: modules are independent

Module independence is the foundation of the project. Never break it, not even to fix a bug quickly.

- A module knows **only** the modules it lists in `ModuleDescriptor.dependsOn`, and only in one direction. For example, `firebase_analytics` depends on `firebase_core`, but `firebase_core` knows nothing about its dependents.
- A module that cannot work in the app of its context, such as one whose ids a tool of the module refuses, says so in `SmfModule.validate(ModuleContext)`. The pipeline reports each problem as an error of the module at stage 5, before it checks the machine or renders anything. So lenient mode leaves out the module and the modules that depend on it, `--strict` stops, and `--explain` shows the problem. The module keeps its contributions in that pass, so a module that builds on them, such as one that continues its step, gets no problem of its own. The hook branches on nothing but the context, as `contribute` does: a problem that depends on other modules belongs to a rule of a role.
- A module never references another module's generated artifacts (classes, files, packages) unless it declares that dependency, and it should avoid needing to.
- Nothing is hardcoded for a particular combination. Any selection of modules and variants (e.g. state manager `bloc` / `riverpod`) must generate an app that compiles.
- Generated UI talks only to its state-management layer (a Cubit via `context.read`, a Riverpod provider via `ref`), never directly to a DI container or infrastructure service.
- State-manager variants: a module whose code depends on the state manager declares `Variants` of the state management role in its descriptor, keyed by the id of each provider (`bloc`, `riverpod`), and each variant adds the package of its state manager with the constraint `any`, leaving the version to the provider (see the fixture `fake_feature` in `packages/smf_pipeline/test/fixtures/`). In the CLI, `sign_in` has such variants. A registry has every provider that one of its modules has a variant for (`ModuleRegistry.problemsOf`), and `packages/smf_flutter_cli/test/modules_test.dart` fails when a module of the CLI with variants has none for a provider of their role that the CLI offers, since an app with the two could not be generated.
- The package of a provider of a role, such as `flutter_riverpod` of `riverpod`, goes into another module only through its variant for the provider, with the constraint `any`, or through its `dependsOn` on the provider: the pipeline rejects any other module that adds it in an app with the provider. A module that imports or exports such a package adds it itself, even when it depends on the provider; a provider of a role may import, for a fragment or in a file that its render hook generates, the package that a module which gives the role data adds.

## Commands

Dart 3.12.2 is pinned in CI (`.github/workflows/build.yml`). The formatter output depends on the SDK version.

```bash
melos bootstrap             # resolve the workspace and re-bundle every brick (needs the Mason CLI: dart pub global activate mason_cli)
melos run format            # format lib/test/bin/tool/app_tests/example of every package, and tools/
melos run analyze           # dart analyze --fatal-infos --fatal-warnings, every package and tools/
melos run banlist           # no file uses a name that the repository bans, such as one the module model replaced (tools/banlist.dart)
melos run test              # dart test in every package with a test/ dir, and in tools/
melos run check             # format:check + analyze + banlist + test
melos run test:coverage     # test, and write coverage/lcov.info and a report of the tests in build/test-results/ of each package (needs dart pub global activate coverage)
melos run coverage:check    # after test:coverage: the tests cover every line and branch of lib/ (tools/coverage_check.dart)
```

Run the CLI from source. It finds the Flutter SDK through `flutter` on the `PATH` before it generates anything, and runs `flutter pub get`, `dart fix` and `dart format` in the new app:

```bash
cd packages/smf_flutter_cli
dart run bin/smf_flutter.dart create my_app -o /tmp/out --org com.example --no-input --on-conflict replace
```

Modules are chosen with `-m`, whose modules add up when it is given more than once, and every option of `create` comes from the command line with `--no-input`. Every other option with a value takes one, an option of a role too, such as the mode option `--auth-mode`: package:args would keep the last of two values without a word, so `CreateOptions.addTo` declares each, by the options of the roles of the registry, as an option of several values, and `CreateRequest.fromArgs` stops at a second one with a usage error that names the option, also when the two values are the same. A flag given twice takes the last, as the `--dart-fix` that the Windows job of CI gives after the `--no-dart-fix` of the matrix. `--explain` prints what would be generated and whether the machine is ready, without changing anything.

## Generated files and templates

- `lib/bundles/*_bundle.dart` are generated from `bricks/` by `tools/bundle_bricks.dart`, which `melos bootstrap` runs. Never edit them by hand. Change the brick, re-bundle and commit the result. CI fails if a committed bundle differs from what the bricks produce.
- `bricks/**/__brick__/**` holds mason templates, not Dart. They are excluded from analysis and formatting. They use mason syntax: `{{app_name.snakeCase()}}`.
- The apps keep the Material library of Flutter, `package:flutter/material.dart`, which their root `MaterialApp` is of, though Flutter 3.50 deprecates it, `package:flutter/cupertino.dart`, and `GlobalMaterialLocalizations` and `GlobalCupertinoLocalizations` of `flutter_localizations`, for `package:material_ui` and `package:cupertino_ui`. A widget of those packages finds neither the theme nor the localizations of that root, and the move to them is a later step of its own, while the apps allow Flutter 3.44. So each import of the two libraries in a template has `// ignore: deprecated_member_use` alone on the line above it, and so has each name of the two classes. A trailing `// ignore:` does not do: `dart format` wraps a long directive, and the comment then covers its second line, while Flutter 3.50 reports the first. A fragment that needs one of the libraries imports it with `ImportRef(..., ignore: ['deprecated_member_use'])`: the pipeline writes the comment on the line above the directive that it adds, keeps an import that it adds above such a comment rather than between the comment and its directive, and merges the codes of two imports of one library. `SharedStateCode` keeps the codes of the import of the type of an entry, such as `ThemeMode` of the theme role. The args socket renders each item of a list on a line of its own, so that an item may start with the comment, as the delegates of those localizations that the template of the localization role gives the root do. Then `flutter analyze` of each Flutter that the apps allow finds no issue in a new app, and the full `dart fix` of Flutter 3.50, which takes no fix for an ignored diagnostic, leaves the app on the library of its root and adds no package. `flutterDeprecationProblems` of `package:smf_pipeline/testing.dart` reads the ignores of a rendered app as the analyzer does and reports each import, export and name without one, with the module or the template that wrote it. `packages/smf_flutter_cli/test/modules_test.dart`, and `fixture_registry_test.dart` and `broken_providers_test.dart` of the fixture registry, run it over every app of their contract harness, and the snapshot tests of the CLI and of the fixture registry over their apps, among them the apps with every module, which have code that no app of `checkAll()` has, such as the bridge of the theme mode. `tools/app_test_imports_test.dart` runs it over the files of `app_tests/`, and `test/matrix_app_tests_test.dart` of the CLI and of the fixture registry over the files that the app tests generate, since the matrix analyzes each app with its tests. It is a helper rather than a check of the contract harness, since it knows a release of Flutter and nothing of the roles. The guide for coding agents of every app tells the convention, in the note of the app entry role.
- The title of a screen, of a sheet or of a part of a screen is a heading for a screen reader, with `Semantics(header: true, headingLevel: …)`: 1 for the title of a screen or a sheet, 2 for that of a part of it. It takes both: the engine of Flutter tells TalkBack of a heading only by its level, unless the title is a direct child of a list, and VoiceOver by `header` before Flutter 3.47 and by the level from then on. The `AppBar` of Flutter makes its title a header with no level, so a title there takes the `Semantics` too. `screenHeadingProblems` of `package:smf_pipeline/testing.dart` reports each half of a heading in a rendered app, a title of an app bar without a level too, but not a title that is no header at all, and the same tests as for `flutterDeprecationProblems` run it over the same apps, but for the files of `app_tests/`. The app tests check the levels.
- Bricks have no mason hooks. The pipeline rejects a brick with hooks and runs none: modules check the machine and run tools through `Preflight` and `PostGenStep` contributions.
- The snapshots in `packages/smf_flutter_cli/test/snapshots/` and `packages/smf_pipeline/fixture_registry/test/snapshots/` hold the files of the apps the CLI and the fixtures render. When a change alters them, update them with `SMF_UPDATE_SNAPSHOTS=1 dart test test/snapshot_test.dart` in the package and review the diff. The snapshot test of the CLI parses the YAML, XML and plist files of an app, and its JSON and ARB files as JSON, so a file that does not parse fails it. Of the files of the app entry, it shows the Dart code, the pubspec, the README, `.gitignore`, to which roles add patterns, and the native files with sockets. The CLI keeps no snapshot of an app with every module of another value of a mode option: it would repeat every other module of the app once for each value, and the snapshot of the app of the provider of the role for that value shows what the value changes.

## Tests

- Tests live in each package's `test/`. Sonar counts coverage only within the package that runs the tests, so a module's code needs tests in that module.
- Keep coverage at 100% of the lines and branches of `lib/` with tests that pin behavior someone relies on, never with tests that only touch a line. Remove code that cannot run instead of covering it. Code that no automated test can run, such as the terminal of a user, goes between `// coverage:ignore-start` and `// coverage:ignore-end`, with the reason in a comment next to it. Don't use `coverage:ignore-file`, which the banlist fails on: the file then drops out of `lcov.info` and Sonar counts all of it as uncovered. `melos run test:coverage` measures branches as well as lines, and `melos run coverage:check` after it fails on any line or branch of `lib/` that the tests do not cover, with its `path:line`. CI runs both.
- The contract harness of `package:smf_pipeline/testing.dart` checks a module against the rules of the roles it declares and renders every app it can be part of. `packages/smf_flutter_cli/test/modules_test.dart` runs it over every module the CLI offers, and a module package runs it over itself in its own tests. New modules must pass it.
- A change of the steps by hand of a module of the CLI (`ManualStep`) needs `dart run tool/setup_steps.dart` in `packages/smf_flutter_cli`, which writes `setup_steps.json`, and the new file on the site of SMF with a guide for each new step: `test/setup_steps_test.dart` fails until the file is written.
- Generator tests check generated code for real: they parse it or type-check it with the analyzer, not just string-match.
- Tests are hermetic: no network, no Flutter SDK, temp dirs cleaned up. The few that need more skip themselves unless CI provides it: the [guide of the workflows](.github/workflows/AGENTS.md) lists what each needs.
- A bug found but not fixed gets a test for the *correct* behavior, marked `skip: 'Bug: <description>'`. Never write a test that locks buggy behavior in. The fix removes the `skip`.

## Git and PRs

- Use [Conventional Commits](https://www.conventionalcommits.org/) with the package's short name as scope: `fix(go_router): ...`, `feat(contracts): ...`, `test(cli): ...`, `chore(ci): ...`. `melos version` derives version bumps and CHANGELOGs from them.
- Name branches `fix/<topic>`, `feat/<topic>`, `chore/<topic>`, `docs/<topic>`, `test/<topic>`.
- A PR is squash-merged: the squash commit takes the title of the PR as its only line, so the title must be a Conventional Commit too, and CI checks the title of every PR (`.github/workflows/pr-title.yml`). A breaking change needs `!` in the title, such as `feat(contracts)!: ...`: a `BREAKING CHANGE:` footer in a commit of the branch does not reach main.
- A larger change may collect its PRs in a branch of its own. The PR of that branch into main is merged with a merge commit rather than squashed, so that each commit of the branch, such as the squash commit of each of its PRs, reaches main as it is, and `melos version` reads each on its own. So the `!` of a breaking change goes into the title of the PR into that branch that makes the change.
- Once a branch is pushed, add new commits on top. Don't force-push or rewrite pushed history unless a maintainer asks.
- Don't bump package versions or edit CHANGELOGs by hand. `melos version` does both, and its preCommit hook syncs `packages/smf_flutter_cli/lib/version.dart`.
- A hotfix of a published release goes on a branch `chore/hotfix-<version>` from the tag of the CLI, with the fixes cherry-picked from main with `-x`. `melos version --no-dependent-constraints --no-dependent-versions` then versions only the packages that changed, and leaves the constraints of the CLI on them as they were, so raise each by hand before the release commit is pushed: `tools/package_graph_test.dart` fails until they are. Once the release is published, its branch merges back into main with a merge commit.
- Keep PRs focused: one concern per PR, one logical change per commit.
