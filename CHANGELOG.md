# Change Log

All notable changes to this project will be documented in this file.
See [Conventional Commits](https://conventionalcommits.org) for commit guidelines.

## 2026-12-30

### Changes

---

Packages with breaking changes:

 - [`smf_admob` - `v0.11.0`](#smf_admob---v0110)
 - [`smf_contracts` - `v0.12.0`](#smf_contracts---v0120)
 - [`smf_firebase_auth` - `v0.8.0`](#smf_firebase_auth---v080)
 - [`smf_firebase_core` - `v0.7.0`](#smf_firebase_core---v070)
 - [`smf_firebase_crashlytics` - `v0.6.0`](#smf_firebase_crashlytics---v060)
 - [`smf_flutter_cli` - `v0.12.0`](#smf_flutter_cli---v0120)
 - [`smf_flutter_core` - `v0.10.0`](#smf_flutter_core---v0100)
 - [`smf_gen_l10n` - `v0.8.0`](#smf_gen_l10n---v080)
 - [`smf_github_actions` - `v0.9.0`](#smf_github_actions---v090)
 - [`smf_pipeline` - `v0.12.0`](#smf_pipeline---v0120)

Packages with other changes:

 - [`smf_google_sign_in` - `v0.8.3`](#smf_google_sign_in---v083)
 - [`smf_sentry` - `v0.9.3`](#smf_sentry---v093)
 - [`smf_apple_sign_in` - `v0.7.4`](#smf_apple_sign_in---v074)
 - [`smf_bloc` - `v0.4.3`](#smf_bloc---v043)
 - [`smf_bottom_tabs` - `v0.6.2`](#smf_bottom_tabs---v062)
 - [`smf_dart_define` - `v0.8.3`](#smf_dart_define---v083)
 - [`smf_dio` - `v0.8.4`](#smf_dio---v084)
 - [`smf_email_feedback` - `v0.9.3`](#smf_email_feedback---v093)
 - [`smf_event_bus` - `v0.3.9`](#smf_event_bus---v039)
 - [`smf_firebase_analytics` - `v0.8.1`](#smf_firebase_analytics---v081)
 - [`smf_firebase_messaging` - `v0.8.2`](#smf_firebase_messaging---v082)
 - [`smf_firebase_remote_config` - `v0.9.3`](#smf_firebase_remote_config---v093)
 - [`smf_get_it` - `v0.4.8`](#smf_get_it---v048)
 - [`smf_go_router` - `v0.8.2`](#smf_go_router---v082)
 - [`smf_home_flutter` - `v0.6.3`](#smf_home_flutter---v063)
 - [`smf_in_app_review` - `v0.9.3`](#smf_in_app_review---v093)
 - [`smf_launcher_icons` - `v0.8.4`](#smf_launcher_icons---v084)
 - [`smf_local_notifications` - `v0.6.6`](#smf_local_notifications---v066)
 - [`smf_material_theme` - `v0.4.8`](#smf_material_theme---v048)
 - [`smf_native_splash` - `v0.8.4`](#smf_native_splash---v084)
 - [`smf_onboarding` - `v0.7.3`](#smf_onboarding---v073)
 - [`smf_paywall` - `v0.8.3`](#smf_paywall---v083)
 - [`smf_posthog` - `v0.10.1`](#smf_posthog---v0101)
 - [`smf_revenuecat` - `v0.7.5`](#smf_revenuecat---v075)
 - [`smf_riverpod` - `v0.4.3`](#smf_riverpod---v043)
 - [`smf_settings` - `v0.5.3`](#smf_settings---v053)
 - [`smf_shared_preferences` - `v0.4.9`](#smf_shared_preferences---v049)
 - [`smf_sign_in` - `v0.8.3`](#smf_sign_in---v083)
 - [`smf_update_required` - `v0.9.3`](#smf_update_required---v093)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `smf_apple_sign_in` - `v0.7.4`
 - `smf_bloc` - `v0.4.3`
 - `smf_bottom_tabs` - `v0.6.2`
 - `smf_dart_define` - `v0.8.3`
 - `smf_dio` - `v0.8.4`
 - `smf_email_feedback` - `v0.9.3`
 - `smf_event_bus` - `v0.3.9`
 - `smf_firebase_analytics` - `v0.8.1`
 - `smf_firebase_messaging` - `v0.8.2`
 - `smf_firebase_remote_config` - `v0.9.3`
 - `smf_get_it` - `v0.4.8`
 - `smf_go_router` - `v0.8.2`
 - `smf_home_flutter` - `v0.6.3`
 - `smf_in_app_review` - `v0.9.3`
 - `smf_launcher_icons` - `v0.8.4`
 - `smf_local_notifications` - `v0.6.6`
 - `smf_material_theme` - `v0.4.8`
 - `smf_native_splash` - `v0.8.4`
 - `smf_onboarding` - `v0.7.3`
 - `smf_paywall` - `v0.8.3`
 - `smf_posthog` - `v0.10.1`
 - `smf_revenuecat` - `v0.7.5`
 - `smf_riverpod` - `v0.4.3`
 - `smf_settings` - `v0.5.3`
 - `smf_shared_preferences` - `v0.4.9`
 - `smf_sign_in` - `v0.8.3`
 - `smf_update_required` - `v0.9.3`

---

#### `smf_admob` - `v0.11.0`

 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))

#### `smf_contracts` - `v0.12.0`

 - **FIX**(contracts): correct what a release asks the stores and tells the developer ([#457](https://github.com/saymyframe/smf_flutter_cli/issues/457)). ([8bb49dfb](https://github.com/saymyframe/smf_flutter_cli/commit/8bb49dfb6d1847d92d1b195d8ed599fa0b5859c3))
 - **FIX**(flutter_core): check the id of an app first in a build for Google Play ([#452](https://github.com/saymyframe/smf_flutter_cli/issues/452)). ([41190ddb](https://github.com/saymyframe/smf_flutter_cli/commit/41190ddbbb7ea5f4603504761c89cf369179e0f3))
 - **FEAT**(firebase_core): stop a store build without Firebase for prod ([#453](https://github.com/saymyframe/smf_flutter_cli/issues/453)). ([a0b33cde](https://github.com/saymyframe/smf_flutter_cli/commit/a0b33cdeed70ae206b7e19e66bd9f034be75887b))
 - **BREAKING** **FEAT**(contracts): let a module name a Dart tool that CI needs for iOS ([#456](https://github.com/saymyframe/smf_flutter_cli/issues/456)). ([b2d6ed20](https://github.com/saymyframe/smf_flutter_cli/commit/b2d6ed208019348eec9f2fcc155c684917c3361a))
 - **BREAKING** **FEAT**(contracts,github_actions): release to TestFlight ([#455](https://github.com/saymyframe/smf_flutter_cli/issues/455)). ([1c8ef56b](https://github.com/saymyframe/smf_flutter_cli/commit/1c8ef56bb9f9b8d578bf648c1e50171eb42d9fa7))
 - **BREAKING** **FEAT**(contracts,github_actions): release to the internal track of Google Play ([#454](https://github.com/saymyframe/smf_flutter_cli/issues/454)). ([5070c7cc](https://github.com/saymyframe/smf_flutter_cli/commit/5070c7cc7973cfc6ea949e28748348f1ffcbc10d))
 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))
 - **BREAKING** **FEAT**(contracts): tell CI which variables each command reads ([#448](https://github.com/saymyframe/smf_flutter_cli/issues/448)). ([ec3e0ba3](https://github.com/saymyframe/smf_flutter_cli/commit/ec3e0ba3f8fd6ea8d761b7491c3a21e4783ca46c))

#### `smf_firebase_auth` - `v0.8.0`

 - **FIX**(contracts): correct what a release asks the stores and tells the developer ([#457](https://github.com/saymyframe/smf_flutter_cli/issues/457)). ([8bb49dfb](https://github.com/saymyframe/smf_flutter_cli/commit/8bb49dfb6d1847d92d1b195d8ed599fa0b5859c3))
 - **FIX**(firebase_core): configure the app with flutterfire_cli 1.5.0 ([#449](https://github.com/saymyframe/smf_flutter_cli/issues/449)). ([e3018e07](https://github.com/saymyframe/smf_flutter_cli/commit/e3018e078561fe11e4f89c896474b44e58ff0a79))
 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))

#### `smf_firebase_core` - `v0.7.0`

 - **FIX**(contracts): correct what a release asks the stores and tells the developer ([#457](https://github.com/saymyframe/smf_flutter_cli/issues/457)). ([8bb49dfb](https://github.com/saymyframe/smf_flutter_cli/commit/8bb49dfb6d1847d92d1b195d8ed599fa0b5859c3))
 - **FIX**(firebase_core): configure the app with flutterfire_cli 1.5.0 ([#449](https://github.com/saymyframe/smf_flutter_cli/issues/449)). ([e3018e07](https://github.com/saymyframe/smf_flutter_cli/commit/e3018e078561fe11e4f89c896474b44e58ff0a79))
 - **FEAT**(firebase_core): stop a store build without Firebase for prod ([#453](https://github.com/saymyframe/smf_flutter_cli/issues/453)). ([a0b33cde](https://github.com/saymyframe/smf_flutter_cli/commit/a0b33cdeed70ae206b7e19e66bd9f034be75887b))
 - **BREAKING** **FEAT**(contracts): let a module name a Dart tool that CI needs for iOS ([#456](https://github.com/saymyframe/smf_flutter_cli/issues/456)). ([b2d6ed20](https://github.com/saymyframe/smf_flutter_cli/commit/b2d6ed208019348eec9f2fcc155c684917c3361a))
 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))

#### `smf_firebase_crashlytics` - `v0.6.0`

 - **FIX**(contracts): correct what a release asks the stores and tells the developer ([#457](https://github.com/saymyframe/smf_flutter_cli/issues/457)). ([8bb49dfb](https://github.com/saymyframe/smf_flutter_cli/commit/8bb49dfb6d1847d92d1b195d8ed599fa0b5859c3))
 - **FIX**(firebase_core): configure the app with flutterfire_cli 1.5.0 ([#449](https://github.com/saymyframe/smf_flutter_cli/issues/449)). ([e3018e07](https://github.com/saymyframe/smf_flutter_cli/commit/e3018e078561fe11e4f89c896474b44e58ff0a79))
 - **BREAKING** **FEAT**(contracts): let a module name a Dart tool that CI needs for iOS ([#456](https://github.com/saymyframe/smf_flutter_cli/issues/456)). ([b2d6ed20](https://github.com/saymyframe/smf_flutter_cli/commit/b2d6ed208019348eec9f2fcc155c684917c3361a))
 - **BREAKING** **FEAT**(contracts,github_actions): release to TestFlight ([#455](https://github.com/saymyframe/smf_flutter_cli/issues/455)). ([1c8ef56b](https://github.com/saymyframe/smf_flutter_cli/commit/1c8ef56bb9f9b8d578bf648c1e50171eb42d9fa7))

#### `smf_flutter_cli` - `v0.12.0`

 - **FIX**(contracts): correct what a release asks the stores and tells the developer ([#457](https://github.com/saymyframe/smf_flutter_cli/issues/457)). ([8bb49dfb](https://github.com/saymyframe/smf_flutter_cli/commit/8bb49dfb6d1847d92d1b195d8ed599fa0b5859c3))
 - **FIX**(flutter_core): check the id of an app first in a build for Google Play ([#452](https://github.com/saymyframe/smf_flutter_cli/issues/452)). ([41190ddb](https://github.com/saymyframe/smf_flutter_cli/commit/41190ddbbb7ea5f4603504761c89cf369179e0f3))
 - **FIX**(firebase_core): configure the app with flutterfire_cli 1.5.0 ([#449](https://github.com/saymyframe/smf_flutter_cli/issues/449)). ([e3018e07](https://github.com/saymyframe/smf_flutter_cli/commit/e3018e078561fe11e4f89c896474b44e58ff0a79))
 - **FEAT**(firebase_core): stop a store build without Firebase for prod ([#453](https://github.com/saymyframe/smf_flutter_cli/issues/453)). ([a0b33cde](https://github.com/saymyframe/smf_flutter_cli/commit/a0b33cdeed70ae206b7e19e66bd9f034be75887b))
 - **DOCS**(cli): show the run of smf create of 0.12 in the READMEs. ([afff55eb](https://github.com/saymyframe/smf_flutter_cli/commit/afff55ebbd1cc2e595b58dcfbadebc370af0f9d3))
 - **DOCS**(github_actions): tell what to do when GitHub had no Mac for a job of a release ([#458](https://github.com/saymyframe/smf_flutter_cli/issues/458)). ([632defad](https://github.com/saymyframe/smf_flutter_cli/commit/632defad3d7551d478e15497a1e77fc0f68707b1))
 - **DOCS**(sentry): correct what --split-debug-info does ([#446](https://github.com/saymyframe/smf_flutter_cli/issues/446)). ([df095557](https://github.com/saymyframe/smf_flutter_cli/commit/df0955576996f078158140359de4082040af72d1))
 - **BREAKING** **FEAT**(contracts): let a module name a Dart tool that CI needs for iOS ([#456](https://github.com/saymyframe/smf_flutter_cli/issues/456)). ([b2d6ed20](https://github.com/saymyframe/smf_flutter_cli/commit/b2d6ed208019348eec9f2fcc155c684917c3361a))
 - **BREAKING** **FEAT**(contracts,github_actions): release to TestFlight ([#455](https://github.com/saymyframe/smf_flutter_cli/issues/455)). ([1c8ef56b](https://github.com/saymyframe/smf_flutter_cli/commit/1c8ef56bb9f9b8d578bf648c1e50171eb42d9fa7))
 - **BREAKING** **FEAT**(contracts,github_actions): release to the internal track of Google Play ([#454](https://github.com/saymyframe/smf_flutter_cli/issues/454)). ([5070c7cc](https://github.com/saymyframe/smf_flutter_cli/commit/5070c7cc7973cfc6ea949e28748348f1ffcbc10d))
 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))
 - **BREAKING** **FEAT**(contracts): tell CI which variables each command reads ([#448](https://github.com/saymyframe/smf_flutter_cli/issues/448)). ([ec3e0ba3](https://github.com/saymyframe/smf_flutter_cli/commit/ec3e0ba3f8fd6ea8d761b7491c3a21e4783ca46c))

#### `smf_flutter_core` - `v0.10.0`

 - **FIX**(flutter_core): check the id of an app first in a build for Google Play ([#452](https://github.com/saymyframe/smf_flutter_cli/issues/452)). ([41190ddb](https://github.com/saymyframe/smf_flutter_cli/commit/41190ddbbb7ea5f4603504761c89cf369179e0f3))
 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))

#### `smf_gen_l10n` - `v0.8.0`

 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))

#### `smf_github_actions` - `v0.9.0`

 - **FIX**(contracts): correct what a release asks the stores and tells the developer ([#457](https://github.com/saymyframe/smf_flutter_cli/issues/457)). ([8bb49dfb](https://github.com/saymyframe/smf_flutter_cli/commit/8bb49dfb6d1847d92d1b195d8ed599fa0b5859c3))
 - **DOCS**(github_actions): tell what to do when GitHub had no Mac for a job of a release ([#458](https://github.com/saymyframe/smf_flutter_cli/issues/458)). ([632defad](https://github.com/saymyframe/smf_flutter_cli/commit/632defad3d7551d478e15497a1e77fc0f68707b1))
 - **BREAKING** **FEAT**(contracts): let a module name a Dart tool that CI needs for iOS ([#456](https://github.com/saymyframe/smf_flutter_cli/issues/456)). ([b2d6ed20](https://github.com/saymyframe/smf_flutter_cli/commit/b2d6ed208019348eec9f2fcc155c684917c3361a))
 - **BREAKING** **FEAT**(contracts,github_actions): release to TestFlight ([#455](https://github.com/saymyframe/smf_flutter_cli/issues/455)). ([1c8ef56b](https://github.com/saymyframe/smf_flutter_cli/commit/1c8ef56bb9f9b8d578bf648c1e50171eb42d9fa7))
 - **BREAKING** **FEAT**(contracts,github_actions): release to the internal track of Google Play ([#454](https://github.com/saymyframe/smf_flutter_cli/issues/454)). ([5070c7cc](https://github.com/saymyframe/smf_flutter_cli/commit/5070c7cc7973cfc6ea949e28748348f1ffcbc10d))
 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))
 - **BREAKING** **FEAT**(contracts): tell CI which variables each command reads ([#448](https://github.com/saymyframe/smf_flutter_cli/issues/448)). ([ec3e0ba3](https://github.com/saymyframe/smf_flutter_cli/commit/ec3e0ba3f8fd6ea8d761b7491c3a21e4783ca46c))

#### `smf_pipeline` - `v0.12.0`

 - **FIX**(contracts): correct what a release asks the stores and tells the developer ([#457](https://github.com/saymyframe/smf_flutter_cli/issues/457)). ([8bb49dfb](https://github.com/saymyframe/smf_flutter_cli/commit/8bb49dfb6d1847d92d1b195d8ed599fa0b5859c3))
 - **FIX**(flutter_core): check the id of an app first in a build for Google Play ([#452](https://github.com/saymyframe/smf_flutter_cli/issues/452)). ([41190ddb](https://github.com/saymyframe/smf_flutter_cli/commit/41190ddbbb7ea5f4603504761c89cf369179e0f3))
 - **FIX**(firebase_core): configure the app with flutterfire_cli 1.5.0 ([#449](https://github.com/saymyframe/smf_flutter_cli/issues/449)). ([e3018e07](https://github.com/saymyframe/smf_flutter_cli/commit/e3018e078561fe11e4f89c896474b44e58ff0a79))
 - **FEAT**(firebase_core): stop a store build without Firebase for prod ([#453](https://github.com/saymyframe/smf_flutter_cli/issues/453)). ([a0b33cde](https://github.com/saymyframe/smf_flutter_cli/commit/a0b33cdeed70ae206b7e19e66bd9f034be75887b))
 - **DOCS**(sentry): correct what --split-debug-info does ([#446](https://github.com/saymyframe/smf_flutter_cli/issues/446)). ([df095557](https://github.com/saymyframe/smf_flutter_cli/commit/df0955576996f078158140359de4082040af72d1))
 - **BREAKING** **FEAT**(contracts): let a module name a Dart tool that CI needs for iOS ([#456](https://github.com/saymyframe/smf_flutter_cli/issues/456)). ([b2d6ed20](https://github.com/saymyframe/smf_flutter_cli/commit/b2d6ed208019348eec9f2fcc155c684917c3361a))
 - **BREAKING** **FEAT**(contracts,github_actions): release to TestFlight ([#455](https://github.com/saymyframe/smf_flutter_cli/issues/455)). ([1c8ef56b](https://github.com/saymyframe/smf_flutter_cli/commit/1c8ef56bb9f9b8d578bf648c1e50171eb42d9fa7))
 - **BREAKING** **FEAT**(contracts,github_actions): release to the internal track of Google Play ([#454](https://github.com/saymyframe/smf_flutter_cli/issues/454)). ([5070c7cc](https://github.com/saymyframe/smf_flutter_cli/commit/5070c7cc7973cfc6ea949e28748348f1ffcbc10d))
 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))
 - **BREAKING** **FEAT**(contracts): tell CI which variables each command reads ([#448](https://github.com/saymyframe/smf_flutter_cli/issues/448)). ([ec3e0ba3](https://github.com/saymyframe/smf_flutter_cli/commit/ec3e0ba3f8fd6ea8d761b7491c3a21e4783ca46c))

#### `smf_google_sign_in` - `v0.8.3`

 - **FIX**(contracts): correct what a release asks the stores and tells the developer ([#457](https://github.com/saymyframe/smf_flutter_cli/issues/457)). ([8bb49dfb](https://github.com/saymyframe/smf_flutter_cli/commit/8bb49dfb6d1847d92d1b195d8ed599fa0b5859c3))

#### `smf_sentry` - `v0.9.3`

 - **FIX**(contracts): correct what a release asks the stores and tells the developer ([#457](https://github.com/saymyframe/smf_flutter_cli/issues/457)). ([8bb49dfb](https://github.com/saymyframe/smf_flutter_cli/commit/8bb49dfb6d1847d92d1b195d8ed599fa0b5859c3))
 - **DOCS**(sentry): correct what --split-debug-info does ([#446](https://github.com/saymyframe/smf_flutter_cli/issues/446)). ([df095557](https://github.com/saymyframe/smf_flutter_cli/commit/df0955576996f078158140359de4082040af72d1))


## 2026-12-23

### Changes

---

Packages with breaking changes:

 - [`smf_contracts` - `v0.11.0`](#smf_contracts---v0110)
 - [`smf_firebase_analytics` - `v0.8.0`](#smf_firebase_analytics---v080)
 - [`smf_flutter_cli` - `v0.11.0`](#smf_flutter_cli---v0110)
 - [`smf_pipeline` - `v0.11.0`](#smf_pipeline---v0110)
 - [`smf_posthog` - `v0.10.0`](#smf_posthog---v0100)

Packages with other changes:

 - [`smf_email_feedback` - `v0.9.2`](#smf_email_feedback---v092)
 - [`smf_firebase_messaging` - `v0.8.1`](#smf_firebase_messaging---v081)
 - [`smf_firebase_remote_config` - `v0.9.2`](#smf_firebase_remote_config---v092)
 - [`smf_flutter_core` - `v0.9.1`](#smf_flutter_core---v091)
 - [`smf_home_flutter` - `v0.6.2`](#smf_home_flutter---v062)
 - [`smf_material_theme` - `v0.4.7`](#smf_material_theme---v047)
 - [`smf_onboarding` - `v0.7.2`](#smf_onboarding---v072)
 - [`smf_paywall` - `v0.8.2`](#smf_paywall---v082)
 - [`smf_riverpod` - `v0.4.2`](#smf_riverpod---v042)
 - [`smf_settings` - `v0.5.2`](#smf_settings---v052)
 - [`smf_sign_in` - `v0.8.2`](#smf_sign_in---v082)
 - [`smf_update_required` - `v0.9.2`](#smf_update_required---v092)
 - [`smf_admob` - `v0.10.1`](#smf_admob---v0101)
 - [`smf_apple_sign_in` - `v0.7.3`](#smf_apple_sign_in---v073)
 - [`smf_bloc` - `v0.4.2`](#smf_bloc---v042)
 - [`smf_bottom_tabs` - `v0.6.1`](#smf_bottom_tabs---v061)
 - [`smf_dart_define` - `v0.8.2`](#smf_dart_define---v082)
 - [`smf_dio` - `v0.8.3`](#smf_dio---v083)
 - [`smf_event_bus` - `v0.3.8`](#smf_event_bus---v038)
 - [`smf_firebase_auth` - `v0.7.3`](#smf_firebase_auth---v073)
 - [`smf_firebase_core` - `v0.6.2`](#smf_firebase_core---v062)
 - [`smf_firebase_crashlytics` - `v0.5.3`](#smf_firebase_crashlytics---v053)
 - [`smf_gen_l10n` - `v0.7.2`](#smf_gen_l10n---v072)
 - [`smf_get_it` - `v0.4.7`](#smf_get_it---v047)
 - [`smf_github_actions` - `v0.8.3`](#smf_github_actions---v083)
 - [`smf_go_router` - `v0.8.1`](#smf_go_router---v081)
 - [`smf_google_sign_in` - `v0.8.2`](#smf_google_sign_in---v082)
 - [`smf_in_app_review` - `v0.9.2`](#smf_in_app_review---v092)
 - [`smf_launcher_icons` - `v0.8.3`](#smf_launcher_icons---v083)
 - [`smf_local_notifications` - `v0.6.5`](#smf_local_notifications---v065)
 - [`smf_native_splash` - `v0.8.3`](#smf_native_splash---v083)
 - [`smf_revenuecat` - `v0.7.4`](#smf_revenuecat---v074)
 - [`smf_sentry` - `v0.9.2`](#smf_sentry---v092)
 - [`smf_shared_preferences` - `v0.4.8`](#smf_shared_preferences---v048)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `smf_admob` - `v0.10.1`
 - `smf_apple_sign_in` - `v0.7.3`
 - `smf_bloc` - `v0.4.2`
 - `smf_bottom_tabs` - `v0.6.1`
 - `smf_dart_define` - `v0.8.2`
 - `smf_dio` - `v0.8.3`
 - `smf_event_bus` - `v0.3.8`
 - `smf_firebase_auth` - `v0.7.3`
 - `smf_firebase_core` - `v0.6.2`
 - `smf_firebase_crashlytics` - `v0.5.3`
 - `smf_gen_l10n` - `v0.7.2`
 - `smf_get_it` - `v0.4.7`
 - `smf_github_actions` - `v0.8.3`
 - `smf_go_router` - `v0.8.1`
 - `smf_google_sign_in` - `v0.8.2`
 - `smf_in_app_review` - `v0.9.2`
 - `smf_launcher_icons` - `v0.8.3`
 - `smf_local_notifications` - `v0.6.5`
 - `smf_native_splash` - `v0.8.3`
 - `smf_revenuecat` - `v0.7.4`
 - `smf_sentry` - `v0.9.2`
 - `smf_shared_preferences` - `v0.4.8`

---

#### `smf_contracts` - `v0.11.0`

 - **FIX**(firebase_remote_config): start the app without waiting for the network on Android ([#425](https://github.com/saymyframe/smf_flutter_cli/issues/425)). ([95308f60](https://github.com/saymyframe/smf_flutter_cli/commit/95308f6014d8f15e3f3f8c3f9c80a86f4345f992))
 - **FIX**(firebase_messaging): ask Firebase for the push address again on Android after a registration that failed ([#423](https://github.com/saymyframe/smf_flutter_cli/issues/423)). ([da36d902](https://github.com/saymyframe/smf_flutter_cli/commit/da36d902db9818485833983650b9439fdf760fe4))
 - **FIX**(firebase_analytics): give Firebase the user who signed in or out while collection was off ([#439](https://github.com/saymyframe/smf_flutter_cli/issues/439)). ([07390fc8](https://github.com/saymyframe/smf_flutter_cli/commit/07390fc8cdfab7b29db051ce1da6037513ed3c12))
 - **FIX**(settings): let a screen reader read each setting in its place ([#436](https://github.com/saymyframe/smf_flutter_cli/issues/436)). ([f0b93745](https://github.com/saymyframe/smf_flutter_cli/commit/f0b937459b3edaa855c847bd9d508d2cfc428423))
 - **FIX**(onboarding): show one page, with its texts, marks and button, whatever the size of the screen ([#435](https://github.com/saymyframe/smf_flutter_cli/issues/435)). ([cf272293](https://github.com/saymyframe/smf_flutter_cli/commit/cf272293f6b8c4014190b557afbb3db2aa7363e5))
 - **FIX**(contracts): take Reduce Motion of iOS for less motion in the whole app ([#431](https://github.com/saymyframe/smf_flutter_cli/issues/431)). ([4a447eed](https://github.com/saymyframe/smf_flutter_cli/commit/4a447eed22b438c3c335de838cdddbaf3c711180))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **FIX**(onboarding): keep the page when the phone turns during a step, tell a screen reader which page shows, and leave room for the page on a low screen ([#428](https://github.com/saymyframe/smf_flutter_cli/issues/428)). ([61ae7f90](https://github.com/saymyframe/smf_flutter_cli/commit/61ae7f90cf7a058c46ab6c0e0a5abedc67d49c04))
 - **FEAT**(paywall): add a comparison look and a free trial look, chosen by remote config ([#422](https://github.com/saymyframe/smf_flutter_cli/issues/422)). ([c03590a0](https://github.com/saymyframe/smf_flutter_cli/commit/c03590a078256142a30b4a09dd1af5072cb0536c))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))
 - **BREAKING** **FEAT**(contracts): let modules give the analytics role events and user properties ([#420](https://github.com/saymyframe/smf_flutter_cli/issues/420)). ([644da668](https://github.com/saymyframe/smf_flutter_cli/commit/644da668d21e8ece16d5ace4888817934a6767f7))

#### `smf_firebase_analytics` - `v0.8.0`

 - **FIX**(firebase_analytics): give Firebase the user who signed in or out while collection was off ([#439](https://github.com/saymyframe/smf_flutter_cli/issues/439)). ([07390fc8](https://github.com/saymyframe/smf_flutter_cli/commit/07390fc8cdfab7b29db051ce1da6037513ed3c12))
 - **FIX**(firebase_analytics): send the calls in the order of the app, so that an event keeps its screen on Android ([#434](https://github.com/saymyframe/smf_flutter_cli/issues/434)). ([6d53dc5c](https://github.com/saymyframe/smf_flutter_cli/commit/6d53dc5ccf7400753ecd0e5f9fd622908f34fcd5))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))
 - **BREAKING** **FEAT**(contracts): let modules give the analytics role events and user properties ([#420](https://github.com/saymyframe/smf_flutter_cli/issues/420)). ([644da668](https://github.com/saymyframe/smf_flutter_cli/commit/644da668d21e8ece16d5ace4888817934a6767f7))

#### `smf_flutter_cli` - `v0.11.0`

 - **FIX**(firebase_remote_config): start the app without waiting for the network on Android ([#425](https://github.com/saymyframe/smf_flutter_cli/issues/425)). ([95308f60](https://github.com/saymyframe/smf_flutter_cli/commit/95308f6014d8f15e3f3f8c3f9c80a86f4345f992))
 - **FIX**(firebase_messaging): ask Firebase for the push address again on Android after a registration that failed ([#423](https://github.com/saymyframe/smf_flutter_cli/issues/423)). ([da36d902](https://github.com/saymyframe/smf_flutter_cli/commit/da36d902db9818485833983650b9439fdf760fe4))
 - **FIX**(firebase_analytics): give Firebase the user who signed in or out while collection was off ([#439](https://github.com/saymyframe/smf_flutter_cli/issues/439)). ([07390fc8](https://github.com/saymyframe/smf_flutter_cli/commit/07390fc8cdfab7b29db051ce1da6037513ed3c12))
 - **FIX**(posthog): keep the flavor and the user on an event right after a change of the user ([#438](https://github.com/saymyframe/smf_flutter_cli/issues/438)). ([716e343d](https://github.com/saymyframe/smf_flutter_cli/commit/716e343dc9767ec35705c0ebf31fc04ab6733523))
 - **FIX**(onboarding): show the title of a page on a small phone, and keep the buttons where VoiceOver finds them after a turn ([#437](https://github.com/saymyframe/smf_flutter_cli/issues/437)). ([f19517a7](https://github.com/saymyframe/smf_flutter_cli/commit/f19517a717b6d7966d5862588265e8a24f0b2d04))
 - **FIX**(settings): let a screen reader read each setting in its place ([#436](https://github.com/saymyframe/smf_flutter_cli/issues/436)). ([f0b93745](https://github.com/saymyframe/smf_flutter_cli/commit/f0b937459b3edaa855c847bd9d508d2cfc428423))
 - **FIX**(onboarding): show one page, with its texts, marks and button, whatever the size of the screen ([#435](https://github.com/saymyframe/smf_flutter_cli/issues/435)). ([cf272293](https://github.com/saymyframe/smf_flutter_cli/commit/cf272293f6b8c4014190b557afbb3db2aa7363e5))
 - **FIX**(firebase_analytics): send the calls in the order of the app, so that an event keeps its screen on Android ([#434](https://github.com/saymyframe/smf_flutter_cli/issues/434)). ([6d53dc5c](https://github.com/saymyframe/smf_flutter_cli/commit/6d53dc5ccf7400753ecd0e5f9fd622908f34fcd5))
 - **FIX**(posthog): name the screen that the user sees on the events after a sign-out or a change of the user ([#433](https://github.com/saymyframe/smf_flutter_cli/issues/433)). ([373f993c](https://github.com/saymyframe/smf_flutter_cli/commit/373f993cd41a8611fa50c970ad8e98fba9fdcf29))
 - **FIX**(contracts): take Reduce Motion of iOS for less motion in the whole app ([#431](https://github.com/saymyframe/smf_flutter_cli/issues/431)). ([4a447eed](https://github.com/saymyframe/smf_flutter_cli/commit/4a447eed22b438c3c335de838cdddbaf3c711180))
 - **FIX**(paywall): give large texts room, and keep the dots of the links between them ([#430](https://github.com/saymyframe/smf_flutter_cli/issues/430)). ([e0d1a3e5](https://github.com/saymyframe/smf_flutter_cli/commit/e0d1a3e551c1b336854ea17ddebf5dfc9a811208))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **FIX**(onboarding): keep the page when the phone turns during a step, tell a screen reader which page shows, and leave room for the page on a low screen ([#428](https://github.com/saymyframe/smf_flutter_cli/issues/428)). ([61ae7f90](https://github.com/saymyframe/smf_flutter_cli/commit/61ae7f90cf7a058c46ab6c0e0a5abedc67d49c04))
 - **FIX**(paywall): keep words whole beside a long price, announce plans as radio buttons, and raise two contrasts ([#427](https://github.com/saymyframe/smf_flutter_cli/issues/427)). ([0ec8364a](https://github.com/saymyframe/smf_flutter_cli/commit/0ec8364afeabbee32dcaa10fd4233947a3a62c76))
 - **FEAT**(paywall): tell analytics which look the user saw and bought from ([#426](https://github.com/saymyframe/smf_flutter_cli/issues/426)). ([28a7b11f](https://github.com/saymyframe/smf_flutter_cli/commit/28a7b11fc57724e1812e99d7946b65de24e6ce76))
 - **FEAT**(onboarding): give analytics the answers of the question pages ([#424](https://github.com/saymyframe/smf_flutter_cli/issues/424)). ([5f220c92](https://github.com/saymyframe/smf_flutter_cli/commit/5f220c9238f54595a87e1db22cffb2a9e4122903))
 - **FEAT**(paywall): add a comparison look and a free trial look, chosen by remote config ([#422](https://github.com/saymyframe/smf_flutter_cli/issues/422)). ([c03590a0](https://github.com/saymyframe/smf_flutter_cli/commit/c03590a078256142a30b4a09dd1af5072cb0536c))
 - **FEAT**(onboarding): add question pages whose answers the app keeps ([#421](https://github.com/saymyframe/smf_flutter_cli/issues/421)). ([b523c839](https://github.com/saymyframe/smf_flutter_cli/commit/b523c839a274bc961b4c051443c1b0c3e59b4ec0))
 - **DOCS**(cli): show the run of smf create and the app of 0.11 in the READMEs. ([d38ee6da](https://github.com/saymyframe/smf_flutter_cli/commit/d38ee6da94a800d5d752688e9efa8ccfb2aebccd))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))
 - **BREAKING** **FEAT**(contracts): let modules give the analytics role events and user properties ([#420](https://github.com/saymyframe/smf_flutter_cli/issues/420)). ([644da668](https://github.com/saymyframe/smf_flutter_cli/commit/644da668d21e8ece16d5ace4888817934a6767f7))

#### `smf_pipeline` - `v0.11.0`

 - **FIX**(firebase_remote_config): start the app without waiting for the network on Android ([#425](https://github.com/saymyframe/smf_flutter_cli/issues/425)). ([95308f60](https://github.com/saymyframe/smf_flutter_cli/commit/95308f6014d8f15e3f3f8c3f9c80a86f4345f992))
 - **FIX**(firebase_messaging): ask Firebase for the push address again on Android after a registration that failed ([#423](https://github.com/saymyframe/smf_flutter_cli/issues/423)). ([da36d902](https://github.com/saymyframe/smf_flutter_cli/commit/da36d902db9818485833983650b9439fdf760fe4))
 - **FIX**(firebase_analytics): give Firebase the user who signed in or out while collection was off ([#439](https://github.com/saymyframe/smf_flutter_cli/issues/439)). ([07390fc8](https://github.com/saymyframe/smf_flutter_cli/commit/07390fc8cdfab7b29db051ce1da6037513ed3c12))
 - **FIX**(posthog): keep the flavor and the user on an event right after a change of the user ([#438](https://github.com/saymyframe/smf_flutter_cli/issues/438)). ([716e343d](https://github.com/saymyframe/smf_flutter_cli/commit/716e343dc9767ec35705c0ebf31fc04ab6733523))
 - **FIX**(onboarding): show the title of a page on a small phone, and keep the buttons where VoiceOver finds them after a turn ([#437](https://github.com/saymyframe/smf_flutter_cli/issues/437)). ([f19517a7](https://github.com/saymyframe/smf_flutter_cli/commit/f19517a717b6d7966d5862588265e8a24f0b2d04))
 - **FIX**(settings): let a screen reader read each setting in its place ([#436](https://github.com/saymyframe/smf_flutter_cli/issues/436)). ([f0b93745](https://github.com/saymyframe/smf_flutter_cli/commit/f0b937459b3edaa855c847bd9d508d2cfc428423))
 - **FIX**(onboarding): show one page, with its texts, marks and button, whatever the size of the screen ([#435](https://github.com/saymyframe/smf_flutter_cli/issues/435)). ([cf272293](https://github.com/saymyframe/smf_flutter_cli/commit/cf272293f6b8c4014190b557afbb3db2aa7363e5))
 - **FIX**(firebase_analytics): send the calls in the order of the app, so that an event keeps its screen on Android ([#434](https://github.com/saymyframe/smf_flutter_cli/issues/434)). ([6d53dc5c](https://github.com/saymyframe/smf_flutter_cli/commit/6d53dc5ccf7400753ecd0e5f9fd622908f34fcd5))
 - **FIX**(posthog): name the screen that the user sees on the events after a sign-out or a change of the user ([#433](https://github.com/saymyframe/smf_flutter_cli/issues/433)). ([373f993c](https://github.com/saymyframe/smf_flutter_cli/commit/373f993cd41a8611fa50c970ad8e98fba9fdcf29))
 - **FIX**(contracts): take Reduce Motion of iOS for less motion in the whole app ([#431](https://github.com/saymyframe/smf_flutter_cli/issues/431)). ([4a447eed](https://github.com/saymyframe/smf_flutter_cli/commit/4a447eed22b438c3c335de838cdddbaf3c711180))
 - **FIX**(paywall): give large texts room, and keep the dots of the links between them ([#430](https://github.com/saymyframe/smf_flutter_cli/issues/430)). ([e0d1a3e5](https://github.com/saymyframe/smf_flutter_cli/commit/e0d1a3e551c1b336854ea17ddebf5dfc9a811208))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **FIX**(onboarding): keep the page when the phone turns during a step, tell a screen reader which page shows, and leave room for the page on a low screen ([#428](https://github.com/saymyframe/smf_flutter_cli/issues/428)). ([61ae7f90](https://github.com/saymyframe/smf_flutter_cli/commit/61ae7f90cf7a058c46ab6c0e0a5abedc67d49c04))
 - **FIX**(paywall): keep words whole beside a long price, announce plans as radio buttons, and raise two contrasts ([#427](https://github.com/saymyframe/smf_flutter_cli/issues/427)). ([0ec8364a](https://github.com/saymyframe/smf_flutter_cli/commit/0ec8364afeabbee32dcaa10fd4233947a3a62c76))
 - **FEAT**(paywall): tell analytics which look the user saw and bought from ([#426](https://github.com/saymyframe/smf_flutter_cli/issues/426)). ([28a7b11f](https://github.com/saymyframe/smf_flutter_cli/commit/28a7b11fc57724e1812e99d7946b65de24e6ce76))
 - **FEAT**(onboarding): give analytics the answers of the question pages ([#424](https://github.com/saymyframe/smf_flutter_cli/issues/424)). ([5f220c92](https://github.com/saymyframe/smf_flutter_cli/commit/5f220c9238f54595a87e1db22cffb2a9e4122903))
 - **FEAT**(paywall): add a comparison look and a free trial look, chosen by remote config ([#422](https://github.com/saymyframe/smf_flutter_cli/issues/422)). ([c03590a0](https://github.com/saymyframe/smf_flutter_cli/commit/c03590a078256142a30b4a09dd1af5072cb0536c))
 - **FEAT**(onboarding): add question pages whose answers the app keeps ([#421](https://github.com/saymyframe/smf_flutter_cli/issues/421)). ([b523c839](https://github.com/saymyframe/smf_flutter_cli/commit/b523c839a274bc961b4c051443c1b0c3e59b4ec0))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))
 - **BREAKING** **FEAT**(contracts): let modules give the analytics role events and user properties ([#420](https://github.com/saymyframe/smf_flutter_cli/issues/420)). ([644da668](https://github.com/saymyframe/smf_flutter_cli/commit/644da668d21e8ece16d5ace4888817934a6767f7))

#### `smf_posthog` - `v0.10.0`

 - **FIX**(firebase_analytics): give Firebase the user who signed in or out while collection was off ([#439](https://github.com/saymyframe/smf_flutter_cli/issues/439)). ([07390fc8](https://github.com/saymyframe/smf_flutter_cli/commit/07390fc8cdfab7b29db051ce1da6037513ed3c12))
 - **FIX**(posthog): keep the flavor and the user on an event right after a change of the user ([#438](https://github.com/saymyframe/smf_flutter_cli/issues/438)). ([716e343d](https://github.com/saymyframe/smf_flutter_cli/commit/716e343dc9767ec35705c0ebf31fc04ab6733523))
 - **FIX**(posthog): name the screen that the user sees on the events after a sign-out or a change of the user ([#433](https://github.com/saymyframe/smf_flutter_cli/issues/433)). ([373f993c](https://github.com/saymyframe/smf_flutter_cli/commit/373f993cd41a8611fa50c970ad8e98fba9fdcf29))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))
 - **BREAKING** **FEAT**(contracts): let modules give the analytics role events and user properties ([#420](https://github.com/saymyframe/smf_flutter_cli/issues/420)). ([644da668](https://github.com/saymyframe/smf_flutter_cli/commit/644da668d21e8ece16d5ace4888817934a6767f7))

#### `smf_email_feedback` - `v0.9.2`

 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

#### `smf_firebase_messaging` - `v0.8.1`

 - **FIX**(firebase_messaging): ask Firebase for the push address again on Android after a registration that failed ([#423](https://github.com/saymyframe/smf_flutter_cli/issues/423)). ([da36d902](https://github.com/saymyframe/smf_flutter_cli/commit/da36d902db9818485833983650b9439fdf760fe4))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

#### `smf_firebase_remote_config` - `v0.9.2`

 - **FIX**(firebase_remote_config): start the app without waiting for the network on Android ([#425](https://github.com/saymyframe/smf_flutter_cli/issues/425)). ([95308f60](https://github.com/saymyframe/smf_flutter_cli/commit/95308f6014d8f15e3f3f8c3f9c80a86f4345f992))
 - **FEAT**(paywall): add a comparison look and a free trial look, chosen by remote config ([#422](https://github.com/saymyframe/smf_flutter_cli/issues/422)). ([c03590a0](https://github.com/saymyframe/smf_flutter_cli/commit/c03590a078256142a30b4a09dd1af5072cb0536c))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

#### `smf_flutter_core` - `v0.9.1`

 - **FIX**(contracts): take Reduce Motion of iOS for less motion in the whole app ([#431](https://github.com/saymyframe/smf_flutter_cli/issues/431)). ([4a447eed](https://github.com/saymyframe/smf_flutter_cli/commit/4a447eed22b438c3c335de838cdddbaf3c711180))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

#### `smf_home_flutter` - `v0.6.2`

 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

#### `smf_material_theme` - `v0.4.7`

 - **FIX**(contracts): take Reduce Motion of iOS for less motion in the whole app ([#431](https://github.com/saymyframe/smf_flutter_cli/issues/431)). ([4a447eed](https://github.com/saymyframe/smf_flutter_cli/commit/4a447eed22b438c3c335de838cdddbaf3c711180))
 - **FIX**(paywall): give large texts room, and keep the dots of the links between them ([#430](https://github.com/saymyframe/smf_flutter_cli/issues/430)). ([e0d1a3e5](https://github.com/saymyframe/smf_flutter_cli/commit/e0d1a3e551c1b336854ea17ddebf5dfc9a811208))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

#### `smf_onboarding` - `v0.7.2`

 - **FIX**(onboarding): show the title of a page on a small phone, and keep the buttons where VoiceOver finds them after a turn ([#437](https://github.com/saymyframe/smf_flutter_cli/issues/437)). ([f19517a7](https://github.com/saymyframe/smf_flutter_cli/commit/f19517a717b6d7966d5862588265e8a24f0b2d04))
 - **FIX**(onboarding): show one page, with its texts, marks and button, whatever the size of the screen ([#435](https://github.com/saymyframe/smf_flutter_cli/issues/435)). ([cf272293](https://github.com/saymyframe/smf_flutter_cli/commit/cf272293f6b8c4014190b557afbb3db2aa7363e5))
 - **FIX**(firebase_analytics): send the calls in the order of the app, so that an event keeps its screen on Android ([#434](https://github.com/saymyframe/smf_flutter_cli/issues/434)). ([6d53dc5c](https://github.com/saymyframe/smf_flutter_cli/commit/6d53dc5ccf7400753ecd0e5f9fd622908f34fcd5))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **FIX**(onboarding): keep the page when the phone turns during a step, tell a screen reader which page shows, and leave room for the page on a low screen ([#428](https://github.com/saymyframe/smf_flutter_cli/issues/428)). ([61ae7f90](https://github.com/saymyframe/smf_flutter_cli/commit/61ae7f90cf7a058c46ab6c0e0a5abedc67d49c04))
 - **FEAT**(onboarding): give analytics the answers of the question pages ([#424](https://github.com/saymyframe/smf_flutter_cli/issues/424)). ([5f220c92](https://github.com/saymyframe/smf_flutter_cli/commit/5f220c9238f54595a87e1db22cffb2a9e4122903))
 - **FEAT**(onboarding): add question pages whose answers the app keeps ([#421](https://github.com/saymyframe/smf_flutter_cli/issues/421)). ([b523c839](https://github.com/saymyframe/smf_flutter_cli/commit/b523c839a274bc961b4c051443c1b0c3e59b4ec0))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

#### `smf_paywall` - `v0.8.2`

 - **FIX**(firebase_analytics): give Firebase the user who signed in or out while collection was off ([#439](https://github.com/saymyframe/smf_flutter_cli/issues/439)). ([07390fc8](https://github.com/saymyframe/smf_flutter_cli/commit/07390fc8cdfab7b29db051ce1da6037513ed3c12))
 - **FIX**(paywall): give large texts room, and keep the dots of the links between them ([#430](https://github.com/saymyframe/smf_flutter_cli/issues/430)). ([e0d1a3e5](https://github.com/saymyframe/smf_flutter_cli/commit/e0d1a3e551c1b336854ea17ddebf5dfc9a811208))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **FIX**(paywall): keep words whole beside a long price, announce plans as radio buttons, and raise two contrasts ([#427](https://github.com/saymyframe/smf_flutter_cli/issues/427)). ([0ec8364a](https://github.com/saymyframe/smf_flutter_cli/commit/0ec8364afeabbee32dcaa10fd4233947a3a62c76))
 - **FEAT**(paywall): tell analytics which look the user saw and bought from ([#426](https://github.com/saymyframe/smf_flutter_cli/issues/426)). ([28a7b11f](https://github.com/saymyframe/smf_flutter_cli/commit/28a7b11fc57724e1812e99d7946b65de24e6ce76))
 - **FEAT**(paywall): add a comparison look and a free trial look, chosen by remote config ([#422](https://github.com/saymyframe/smf_flutter_cli/issues/422)). ([c03590a0](https://github.com/saymyframe/smf_flutter_cli/commit/c03590a078256142a30b4a09dd1af5072cb0536c))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

#### `smf_riverpod` - `v0.4.2`

 - **FIX**(contracts): take Reduce Motion of iOS for less motion in the whole app ([#431](https://github.com/saymyframe/smf_flutter_cli/issues/431)). ([4a447eed](https://github.com/saymyframe/smf_flutter_cli/commit/4a447eed22b438c3c335de838cdddbaf3c711180))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

#### `smf_settings` - `v0.5.2`

 - **FIX**(settings): let a screen reader read each setting in its place ([#436](https://github.com/saymyframe/smf_flutter_cli/issues/436)). ([f0b93745](https://github.com/saymyframe/smf_flutter_cli/commit/f0b937459b3edaa855c847bd9d508d2cfc428423))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

#### `smf_sign_in` - `v0.8.2`

 - **FIX**(contracts): take Reduce Motion of iOS for less motion in the whole app ([#431](https://github.com/saymyframe/smf_flutter_cli/issues/431)). ([4a447eed](https://github.com/saymyframe/smf_flutter_cli/commit/4a447eed22b438c3c335de838cdddbaf3c711180))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

#### `smf_update_required` - `v0.9.2`

 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))


## 2026-12-10

### Changes

---

Packages with breaking changes:

 - [`smf_bottom_tabs` - `v0.6.0`](#smf_bottom_tabs---v060)
 - [`smf_contracts` - `v0.10.0`](#smf_contracts---v0100)
 - [`smf_firebase_analytics` - `v0.7.0`](#smf_firebase_analytics---v070)
 - [`smf_firebase_messaging` - `v0.8.0`](#smf_firebase_messaging---v080)
 - [`smf_flutter_cli` - `v0.10.0`](#smf_flutter_cli---v0100)
 - [`smf_flutter_core` - `v0.9.0`](#smf_flutter_core---v090)
 - [`smf_go_router` - `v0.8.0`](#smf_go_router---v080)
 - [`smf_pipeline` - `v0.10.0`](#smf_pipeline---v0100)

Packages with other changes:

 - [`smf_admob` - `v0.10.0`](#smf_admob---v0100)
 - [`smf_contribution_engine` - `v0.3.1`](#smf_contribution_engine---v031)
 - [`smf_email_feedback` - `v0.9.1`](#smf_email_feedback---v091)
 - [`smf_firebase_core` - `v0.6.1`](#smf_firebase_core---v061)
 - [`smf_firebase_crashlytics` - `v0.5.2`](#smf_firebase_crashlytics---v052)
 - [`smf_github_actions` - `v0.8.2`](#smf_github_actions---v082)
 - [`smf_paywall` - `v0.8.1`](#smf_paywall---v081)
 - [`smf_posthog` - `v0.9.1`](#smf_posthog---v091)
 - [`smf_revenuecat` - `v0.7.3`](#smf_revenuecat---v073)
 - [`smf_sign_in` - `v0.8.1`](#smf_sign_in---v081)
 - [`smf_apple_sign_in` - `v0.7.2`](#smf_apple_sign_in---v072)
 - [`smf_bloc` - `v0.4.1`](#smf_bloc---v041)
 - [`smf_dart_define` - `v0.8.1`](#smf_dart_define---v081)
 - [`smf_dio` - `v0.8.2`](#smf_dio---v082)
 - [`smf_event_bus` - `v0.3.7`](#smf_event_bus---v037)
 - [`smf_firebase_auth` - `v0.7.2`](#smf_firebase_auth---v072)
 - [`smf_firebase_remote_config` - `v0.9.1`](#smf_firebase_remote_config---v091)
 - [`smf_gen_l10n` - `v0.7.1`](#smf_gen_l10n---v071)
 - [`smf_get_it` - `v0.4.6`](#smf_get_it---v046)
 - [`smf_google_sign_in` - `v0.8.1`](#smf_google_sign_in---v081)
 - [`smf_home_flutter` - `v0.6.1`](#smf_home_flutter---v061)
 - [`smf_in_app_review` - `v0.9.1`](#smf_in_app_review---v091)
 - [`smf_launcher_icons` - `v0.8.2`](#smf_launcher_icons---v082)
 - [`smf_local_notifications` - `v0.6.4`](#smf_local_notifications---v064)
 - [`smf_material_theme` - `v0.4.6`](#smf_material_theme---v046)
 - [`smf_native_splash` - `v0.8.2`](#smf_native_splash---v082)
 - [`smf_onboarding` - `v0.7.1`](#smf_onboarding---v071)
 - [`smf_riverpod` - `v0.4.1`](#smf_riverpod---v041)
 - [`smf_sentry` - `v0.9.1`](#smf_sentry---v091)
 - [`smf_settings` - `v0.5.1`](#smf_settings---v051)
 - [`smf_shared_preferences` - `v0.4.7`](#smf_shared_preferences---v047)
 - [`smf_update_required` - `v0.9.1`](#smf_update_required---v091)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `smf_apple_sign_in` - `v0.7.2`
 - `smf_bloc` - `v0.4.1`
 - `smf_dart_define` - `v0.8.1`
 - `smf_dio` - `v0.8.2`
 - `smf_event_bus` - `v0.3.7`
 - `smf_firebase_auth` - `v0.7.2`
 - `smf_firebase_remote_config` - `v0.9.1`
 - `smf_gen_l10n` - `v0.7.1`
 - `smf_get_it` - `v0.4.6`
 - `smf_google_sign_in` - `v0.8.1`
 - `smf_home_flutter` - `v0.6.1`
 - `smf_in_app_review` - `v0.9.1`
 - `smf_launcher_icons` - `v0.8.2`
 - `smf_local_notifications` - `v0.6.4`
 - `smf_material_theme` - `v0.4.6`
 - `smf_native_splash` - `v0.8.2`
 - `smf_onboarding` - `v0.7.1`
 - `smf_riverpod` - `v0.4.1`
 - `smf_sentry` - `v0.9.1`
 - `smf_settings` - `v0.5.1`
 - `smf_shared_preferences` - `v0.4.7`
 - `smf_update_required` - `v0.9.1`

---

#### `smf_bottom_tabs` - `v0.6.0`

 - **BREAKING** **FEAT**(contracts): let the main navigation show a strip that other roles fill, on every destination ([#407](https://github.com/saymyframe/smf_flutter_cli/issues/407)). ([4c2f12b1](https://github.com/saymyframe/smf_flutter_cli/commit/4c2f12b10495ce4c430de8c203ca5b7f8b46059b))

#### `smf_contracts` - `v0.10.0`

 - **REFACTOR**(contracts): name the import of appPurchases once and give the translations of a text of Info.plist a function of their own, which SonarCloud reports. ([cce5dabc](https://github.com/saymyframe/smf_flutter_cli/commit/cce5dabca2d1234a4726264cae55e3e50ef32b7f))
 - **REFACTOR**(contracts,pipeline,cli): split five functions and two parameter lists, and name a repeated option, which SonarCloud reports. ([14136e97](https://github.com/saymyframe/smf_flutter_cli/commit/14136e97131b6d5ae4bd384048247daf312633b1))
 - **FIX**(contracts,cli): leave nothing of the app behind when a second Ctrl-C quits at once, and stop a login or flutterfire on SIGTERM ([#399](https://github.com/saymyframe/smf_flutter_cli/issues/399)). ([b08a3a93](https://github.com/saymyframe/smf_flutter_cli/commit/b08a3a93e6a6e0e87daf6ed9d954fca1448e6128))
 - **FIX**(contracts): mark the name of each language in the setting of the language with that language, so that a screen reader reads it in that language ([#388](https://github.com/saymyframe/smf_flutter_cli/issues/388)). ([434a4336](https://github.com/saymyframe/smf_flutter_cli/commit/434a43367277c80fa9bc89e3d696100c370b5fce))
 - **FIX**(contracts,go_router,paywall): let the screen listeners of the router hear of a named route that code shows on the root navigator, and name the route of the onboarding's paywall ([#386](https://github.com/saymyframe/smf_flutter_cli/issues/386)). ([6a71a280](https://github.com/saymyframe/smf_flutter_cli/commit/6a71a280422a6d1e7febf5564ffb245ef7c6e6fa))
 - **FIX**(contracts,pipeline): index the URI of each configuration of a conditional import or export, so that the checks of the harness see it ([#385](https://github.com/saymyframe/smf_flutter_cli/issues/385)). ([25737437](https://github.com/saymyframe/smf_flutter_cli/commit/25737437b26398619652cca7dcd0b0ed9ffa0b8b))
 - **FIX**(contracts): refuse a socket family whose places end with an underscore and the name of another ([#380](https://github.com/saymyframe/smf_flutter_cli/issues/380)). ([1301952f](https://github.com/saymyframe/smf_flutter_cli/commit/1301952f87da13b5bfc28b4ec9a25b4198b795e1))
 - **FIX**(flutter_core,contracts,firebase_core,github_actions,email_feedback): name every place of a flavor in the README and the guide of an app, each module its own files ([#378](https://github.com/saymyframe/smf_flutter_cli/issues/378)). ([302d0f75](https://github.com/saymyframe/smf_flutter_cli/commit/302d0f75671c9f7aa391593d6039b2079a98fec9))
 - **FEAT**(contracts): add the ads role, with a banner in the strip of the main navigation, interstitials when due, consent and no ads while ad-free ([#410](https://github.com/saymyframe/smf_flutter_cli/issues/410)). ([1e346c0f](https://github.com/saymyframe/smf_flutter_cli/commit/1e346c0f7ce26b8fbd0038fc73e82fcc7ebd9096))
 - **FEAT**(contracts): let a module refuse the app of its context before the app is generated ([#393](https://github.com/saymyframe/smf_flutter_cli/issues/393)). ([acdccded](https://github.com/saymyframe/smf_flutter_cli/commit/acdccdedf3c83cebbf6ced2bd6dab8ba4f4684cc))
 - **BREAKING** **FEAT**(contracts): translate texts of Info.plist into each language of the app ([#409](https://github.com/saymyframe/smf_flutter_cli/issues/409)). ([0151b13e](https://github.com/saymyframe/smf_flutter_cli/commit/0151b13e2531d06ef9fd93b1377dfb4caa293e81))
 - **BREAKING** **FEAT**(contracts): let modules stop a store build of the app while it is not ready to ship ([#408](https://github.com/saymyframe/smf_flutter_cli/issues/408)). ([3490b7be](https://github.com/saymyframe/smf_flutter_cli/commit/3490b7be773e79db870fab3b606ce587c11eb361))
 - **BREAKING** **FEAT**(contracts): let the main navigation show a strip that other roles fill, on every destination ([#407](https://github.com/saymyframe/smf_flutter_cli/issues/407)). ([4c2f12b1](https://github.com/saymyframe/smf_flutter_cli/commit/4c2f12b10495ce4c430de8c203ca5b7f8b46059b))
 - **BREAKING** **FEAT**(contracts): let modules add R8 keep rules and arrays of dictionaries to Info.plist ([#406](https://github.com/saymyframe/smf_flutter_cli/issues/406)). ([d956058a](https://github.com/saymyframe/smf_flutter_cli/commit/d956058a485b3d53548b4706152c99da9f0686eb))
 - **BREAKING** **FEAT**(contracts): give the device a new push address when the user of the session changes ([#401](https://github.com/saymyframe/smf_flutter_cli/issues/401)). ([c20167ed](https://github.com/saymyframe/smf_flutter_cli/commit/c20167ed2594c972310252c501a8fde27a89fc5e))

#### `smf_firebase_analytics` - `v0.7.0`

 - **FIX**(contracts,go_router,paywall): let the screen listeners of the router hear of a named route that code shows on the root navigator, and name the route of the onboarding's paywall ([#386](https://github.com/saymyframe/smf_flutter_cli/issues/386)). ([6a71a280](https://github.com/saymyframe/smf_flutter_cli/commit/6a71a280422a6d1e7febf5564ffb245ef7c6e6fa))
 - **BREAKING** **FEAT**(contracts): let the main navigation show a strip that other roles fill, on every destination ([#407](https://github.com/saymyframe/smf_flutter_cli/issues/407)). ([4c2f12b1](https://github.com/saymyframe/smf_flutter_cli/commit/4c2f12b10495ce4c430de8c203ca5b7f8b46059b))

#### `smf_firebase_messaging` - `v0.8.0`

 - **BREAKING** **FEAT**(contracts): give the device a new push address when the user of the session changes ([#401](https://github.com/saymyframe/smf_flutter_cli/issues/401)). ([c20167ed](https://github.com/saymyframe/smf_flutter_cli/commit/c20167ed2594c972310252c501a8fde27a89fc5e))

#### `smf_flutter_cli` - `v0.10.0`

 - **REFACTOR**(contracts,pipeline,cli): split five functions and two parameter lists, and name a repeated option, which SonarCloud reports. ([14136e97](https://github.com/saymyframe/smf_flutter_cli/commit/14136e97131b6d5ae4bd384048247daf312633b1))
 - **FIX**(contracts,cli): leave nothing of the app behind when a second Ctrl-C quits at once, and stop a login or flutterfire on SIGTERM ([#399](https://github.com/saymyframe/smf_flutter_cli/issues/399)). ([b08a3a93](https://github.com/saymyframe/smf_flutter_cli/commit/b08a3a93e6a6e0e87daf6ed9d954fca1448e6128))
 - **FIX**(contracts): mark the name of each language in the setting of the language with that language, so that a screen reader reads it in that language ([#388](https://github.com/saymyframe/smf_flutter_cli/issues/388)). ([434a4336](https://github.com/saymyframe/smf_flutter_cli/commit/434a43367277c80fa9bc89e3d696100c370b5fce))
 - **FIX**(contracts,go_router,paywall): let the screen listeners of the router hear of a named route that code shows on the root navigator, and name the route of the onboarding's paywall ([#386](https://github.com/saymyframe/smf_flutter_cli/issues/386)). ([6a71a280](https://github.com/saymyframe/smf_flutter_cli/commit/6a71a280422a6d1e7febf5564ffb245ef7c6e6fa))
 - **FIX**(contracts,pipeline): index the URI of each configuration of a conditional import or export, so that the checks of the harness see it ([#385](https://github.com/saymyframe/smf_flutter_cli/issues/385)). ([25737437](https://github.com/saymyframe/smf_flutter_cli/commit/25737437b26398619652cca7dcd0b0ed9ffa0b8b))
 - **FIX**(cli): cancel a question that waits for a key when the run gets SIGTERM ([#384](https://github.com/saymyframe/smf_flutter_cli/issues/384)). ([86330ce7](https://github.com/saymyframe/smf_flutter_cli/commit/86330ce7766365cea478b96d3eac9b04ebed5d95))
 - **FIX**(cli): end a run whose output reader went away with the run's own exit code, not a crash with 255 ([#383](https://github.com/saymyframe/smf_flutter_cli/issues/383)). ([e73a239b](https://github.com/saymyframe/smf_flutter_cli/commit/e73a239b5150cf516dfe7be2caf6b9315fd7c495))
 - **FIX**(sign_in): lead "I already have an account" and "Back to sign in" to the sign-in whatever page is below ([#379](https://github.com/saymyframe/smf_flutter_cli/issues/379)). ([fe9dc8b3](https://github.com/saymyframe/smf_flutter_cli/commit/fe9dc8b3e2cb603d86b69159078bcd77f82508c0))
 - **FIX**(flutter_core,contracts,firebase_core,github_actions,email_feedback): name every place of a flavor in the README and the guide of an app, each module its own files ([#378](https://github.com/saymyframe/smf_flutter_cli/issues/378)). ([302d0f75](https://github.com/saymyframe/smf_flutter_cli/commit/302d0f75671c9f7aa391593d6039b2079a98fec9))
 - **FIX**(firebase_core): check for the gem xcodeproj on macOS before the configure script runs flutterfire, and name it in the README ([#377](https://github.com/saymyframe/smf_flutter_cli/issues/377)). ([a20a6c59](https://github.com/saymyframe/smf_flutter_cli/commit/a20a6c59efde80adbab37dd71be6c6518c0693b0))
 - **FIX**(revenuecat): tell the developer to run the prod flavor to try the sandbox of a store ([#376](https://github.com/saymyframe/smf_flutter_cli/issues/376)). ([6ea23cb7](https://github.com/saymyframe/smf_flutter_cli/commit/6ea23cb729884cfa136778cc275e9055913202d7))
 - **FEAT**(admob): add the provider of the ads role on google_mobile_ads ([#411](https://github.com/saymyframe/smf_flutter_cli/issues/411)). ([7edf829e](https://github.com/saymyframe/smf_flutter_cli/commit/7edf829ebc41534e457175a946b23ae835e8e513))
 - **FEAT**(contracts): add the ads role, with a banner in the strip of the main navigation, interstitials when due, consent and no ads while ad-free ([#410](https://github.com/saymyframe/smf_flutter_cli/issues/410)). ([1e346c0f](https://github.com/saymyframe/smf_flutter_cli/commit/1e346c0f7ce26b8fbd0038fc73e82fcc7ebd9096))
 - **FEAT**(pipeline): check that a module package depends on the package of another module only when its modules depend on that module, in the fixtures too ([#396](https://github.com/saymyframe/smf_flutter_cli/issues/396)). ([7b0a43d1](https://github.com/saymyframe/smf_flutter_cli/commit/7b0a43d1f6eeb9e335748042e56ccdbe3af2e811))
 - **DOCS**(cli): show the run of smf create of 0.10, with its question of the ads, on pub.dev and in the READMEs. ([ed8dc56b](https://github.com/saymyframe/smf_flutter_cli/commit/ed8dc56b47ef2c51f2db3735a5e0d6efc90b9a40))
 - **BREAKING** **FEAT**(contracts): translate texts of Info.plist into each language of the app ([#409](https://github.com/saymyframe/smf_flutter_cli/issues/409)). ([0151b13e](https://github.com/saymyframe/smf_flutter_cli/commit/0151b13e2531d06ef9fd93b1377dfb4caa293e81))
 - **BREAKING** **FEAT**(contracts): let modules stop a store build of the app while it is not ready to ship ([#408](https://github.com/saymyframe/smf_flutter_cli/issues/408)). ([3490b7be](https://github.com/saymyframe/smf_flutter_cli/commit/3490b7be773e79db870fab3b606ce587c11eb361))
 - **BREAKING** **FEAT**(contracts): let the main navigation show a strip that other roles fill, on every destination ([#407](https://github.com/saymyframe/smf_flutter_cli/issues/407)). ([4c2f12b1](https://github.com/saymyframe/smf_flutter_cli/commit/4c2f12b10495ce4c430de8c203ca5b7f8b46059b))
 - **BREAKING** **FEAT**(contracts): give the device a new push address when the user of the session changes ([#401](https://github.com/saymyframe/smf_flutter_cli/issues/401)). ([c20167ed](https://github.com/saymyframe/smf_flutter_cli/commit/c20167ed2594c972310252c501a8fde27a89fc5e))

#### `smf_flutter_core` - `v0.9.0`

 - **FIX**(flutter_core): exclude the native projects from the analysis, as Flutter 3.50 does, so that a new app has no change in git after its first analysis ([#391](https://github.com/saymyframe/smf_flutter_cli/issues/391)). ([7c9e34bd](https://github.com/saymyframe/smf_flutter_cli/commit/7c9e34bdb242c8bac512c0bf4659759c655cd457))
 - **FIX**(flutter_core,contracts,firebase_core,github_actions,email_feedback): name every place of a flavor in the README and the guide of an app, each module its own files ([#378](https://github.com/saymyframe/smf_flutter_cli/issues/378)). ([302d0f75](https://github.com/saymyframe/smf_flutter_cli/commit/302d0f75671c9f7aa391593d6039b2079a98fec9))
 - **BREAKING** **FEAT**(contracts): translate texts of Info.plist into each language of the app ([#409](https://github.com/saymyframe/smf_flutter_cli/issues/409)). ([0151b13e](https://github.com/saymyframe/smf_flutter_cli/commit/0151b13e2531d06ef9fd93b1377dfb4caa293e81))
 - **BREAKING** **FEAT**(contracts): let modules stop a store build of the app while it is not ready to ship ([#408](https://github.com/saymyframe/smf_flutter_cli/issues/408)). ([3490b7be](https://github.com/saymyframe/smf_flutter_cli/commit/3490b7be773e79db870fab3b606ce587c11eb361))

#### `smf_go_router` - `v0.8.0`

 - **FIX**(contracts,go_router,paywall): let the screen listeners of the router hear of a named route that code shows on the root navigator, and name the route of the onboarding's paywall ([#386](https://github.com/saymyframe/smf_flutter_cli/issues/386)). ([6a71a280](https://github.com/saymyframe/smf_flutter_cli/commit/6a71a280422a6d1e7febf5564ffb245ef7c6e6fa))
 - **BREAKING** **FEAT**(contracts): let the main navigation show a strip that other roles fill, on every destination ([#407](https://github.com/saymyframe/smf_flutter_cli/issues/407)). ([4c2f12b1](https://github.com/saymyframe/smf_flutter_cli/commit/4c2f12b10495ce4c430de8c203ca5b7f8b46059b))

#### `smf_pipeline` - `v0.10.0`

 - **REFACTOR**(contracts,pipeline,cli): split five functions and two parameter lists, and name a repeated option, which SonarCloud reports. ([14136e97](https://github.com/saymyframe/smf_flutter_cli/commit/14136e97131b6d5ae4bd384048247daf312633b1))
 - **FIX**(pipeline): format the new app without build/, where flutter pub get on macOS copies plugins that the dart format of Flutter 3.44.0 stops at ([#416](https://github.com/saymyframe/smf_flutter_cli/issues/416)). ([dc14f2ac](https://github.com/saymyframe/smf_flutter_cli/commit/dc14f2ac903c9bd41d770960b09e38057e5a1efe))
 - **FIX**(pipeline): stop the fetch of Swift packages that flutter pub get of Flutter 3.44.0 leaves writing into build/, before the app moves ([#415](https://github.com/saymyframe/smf_flutter_cli/issues/415)). ([c4a60d85](https://github.com/saymyframe/smf_flutter_cli/commit/c4a60d852ea2f4ad55a0f40ffc59c7ae8ccb2933))
 - **FIX**(pipeline): keep the directory that --on-conflict replace replaces in its place while the app is copied there ([#398](https://github.com/saymyframe/smf_flutter_cli/issues/398)). ([2f536124](https://github.com/saymyframe/smf_flutter_cli/commit/2f53612479378824d90251bfe299ee12c417996f))
 - **FIX**(pipeline): stop at once with a usage error that names the app's directory when it cannot be read or written ([#397](https://github.com/saymyframe/smf_flutter_cli/issues/397)). ([1ba9d936](https://github.com/saymyframe/smf_flutter_cli/commit/1ba9d936d29e2e55f3ffb82c5c9cb5c1c6fd0b31))
 - **FIX**(pipeline): refuse an app name that the app depends on through Flutter, before anything is generated ([#390](https://github.com/saymyframe/smf_flutter_cli/issues/390)). ([622aba8a](https://github.com/saymyframe/smf_flutter_cli/commit/622aba8a09e8317b4cb894bc37ee905f50b193e4))
 - **FIX**(contracts): mark the name of each language in the setting of the language with that language, so that a screen reader reads it in that language ([#388](https://github.com/saymyframe/smf_flutter_cli/issues/388)). ([434a4336](https://github.com/saymyframe/smf_flutter_cli/commit/434a43367277c80fa9bc89e3d696100c370b5fce))
 - **FIX**(contracts,go_router,paywall): let the screen listeners of the router hear of a named route that code shows on the root navigator, and name the route of the onboarding's paywall ([#386](https://github.com/saymyframe/smf_flutter_cli/issues/386)). ([6a71a280](https://github.com/saymyframe/smf_flutter_cli/commit/6a71a280422a6d1e7febf5564ffb245ef7c6e6fa))
 - **FIX**(contracts,pipeline): index the URI of each configuration of a conditional import or export, so that the checks of the harness see it ([#385](https://github.com/saymyframe/smf_flutter_cli/issues/385)). ([25737437](https://github.com/saymyframe/smf_flutter_cli/commit/25737437b26398619652cca7dcd0b0ed9ffa0b8b))
 - **FIX**(pipeline): check a member of a socket family by its own tags, so a key that ends like a place or a wrapper is accepted ([#381](https://github.com/saymyframe/smf_flutter_cli/issues/381)). ([cf3fbc79](https://github.com/saymyframe/smf_flutter_cli/commit/cf3fbc795b3cc3e101fb33cdea25f826450fc535))
 - **FIX**(sign_in): lead "I already have an account" and "Back to sign in" to the sign-in whatever page is below ([#379](https://github.com/saymyframe/smf_flutter_cli/issues/379)). ([fe9dc8b3](https://github.com/saymyframe/smf_flutter_cli/commit/fe9dc8b3e2cb603d86b69159078bcd77f82508c0))
 - **FIX**(flutter_core,contracts,firebase_core,github_actions,email_feedback): name every place of a flavor in the README and the guide of an app, each module its own files ([#378](https://github.com/saymyframe/smf_flutter_cli/issues/378)). ([302d0f75](https://github.com/saymyframe/smf_flutter_cli/commit/302d0f75671c9f7aa391593d6039b2079a98fec9))
 - **FIX**(firebase_core): check for the gem xcodeproj on macOS before the configure script runs flutterfire, and name it in the README ([#377](https://github.com/saymyframe/smf_flutter_cli/issues/377)). ([a20a6c59](https://github.com/saymyframe/smf_flutter_cli/commit/a20a6c59efde80adbab37dd71be6c6518c0693b0))
 - **FIX**(revenuecat): tell the developer to run the prod flavor to try the sandbox of a store ([#376](https://github.com/saymyframe/smf_flutter_cli/issues/376)). ([6ea23cb7](https://github.com/saymyframe/smf_flutter_cli/commit/6ea23cb729884cfa136778cc275e9055913202d7))
 - **FEAT**(admob): add the provider of the ads role on google_mobile_ads ([#411](https://github.com/saymyframe/smf_flutter_cli/issues/411)). ([7edf829e](https://github.com/saymyframe/smf_flutter_cli/commit/7edf829ebc41534e457175a946b23ae835e8e513))
 - **FEAT**(contracts): add the ads role, with a banner in the strip of the main navigation, interstitials when due, consent and no ads while ad-free ([#410](https://github.com/saymyframe/smf_flutter_cli/issues/410)). ([1e346c0f](https://github.com/saymyframe/smf_flutter_cli/commit/1e346c0f7ce26b8fbd0038fc73e82fcc7ebd9096))
 - **FEAT**(pipeline): check that a module package depends on the package of another module only when its modules depend on that module, in the fixtures too ([#396](https://github.com/saymyframe/smf_flutter_cli/issues/396)). ([7b0a43d1](https://github.com/saymyframe/smf_flutter_cli/commit/7b0a43d1f6eeb9e335748042e56ccdbe3af2e811))
 - **FEAT**(contracts): let a module refuse the app of its context before the app is generated ([#393](https://github.com/saymyframe/smf_flutter_cli/issues/393)). ([acdccded](https://github.com/saymyframe/smf_flutter_cli/commit/acdccdedf3c83cebbf6ced2bd6dab8ba4f4684cc))
 - **BREAKING** **FEAT**(contracts): translate texts of Info.plist into each language of the app ([#409](https://github.com/saymyframe/smf_flutter_cli/issues/409)). ([0151b13e](https://github.com/saymyframe/smf_flutter_cli/commit/0151b13e2531d06ef9fd93b1377dfb4caa293e81))
 - **BREAKING** **FEAT**(contracts): let modules stop a store build of the app while it is not ready to ship ([#408](https://github.com/saymyframe/smf_flutter_cli/issues/408)). ([3490b7be](https://github.com/saymyframe/smf_flutter_cli/commit/3490b7be773e79db870fab3b606ce587c11eb361))
 - **BREAKING** **FEAT**(contracts): let the main navigation show a strip that other roles fill, on every destination ([#407](https://github.com/saymyframe/smf_flutter_cli/issues/407)). ([4c2f12b1](https://github.com/saymyframe/smf_flutter_cli/commit/4c2f12b10495ce4c430de8c203ca5b7f8b46059b))
 - **BREAKING** **FEAT**(contracts): let modules add R8 keep rules and arrays of dictionaries to Info.plist ([#406](https://github.com/saymyframe/smf_flutter_cli/issues/406)). ([d956058a](https://github.com/saymyframe/smf_flutter_cli/commit/d956058a485b3d53548b4706152c99da9f0686eb))
 - **BREAKING** **FEAT**(contracts): give the device a new push address when the user of the session changes ([#401](https://github.com/saymyframe/smf_flutter_cli/issues/401)). ([c20167ed](https://github.com/saymyframe/smf_flutter_cli/commit/c20167ed2594c972310252c501a8fde27a89fc5e))

#### `smf_admob` - `v0.10.0`

 - **FEAT**(admob): add the provider of the ads role on google_mobile_ads ([#411](https://github.com/saymyframe/smf_flutter_cli/issues/411)). ([7edf829e](https://github.com/saymyframe/smf_flutter_cli/commit/7edf829ebc41534e457175a946b23ae835e8e513))

#### `smf_contribution_engine` - `v0.3.1`

 - **FIX**(contribution_engine): keep the comment of the kept argument when ModifyWidgetArguments removes the last argument ([#382](https://github.com/saymyframe/smf_flutter_cli/issues/382)). ([cc399d24](https://github.com/saymyframe/smf_flutter_cli/commit/cc399d24d673d703cc14e0b9d3670397807947b5))

#### `smf_email_feedback` - `v0.9.1`

 - **FIX**(flutter_core,contracts,firebase_core,github_actions,email_feedback): name every place of a flavor in the README and the guide of an app, each module its own files ([#378](https://github.com/saymyframe/smf_flutter_cli/issues/378)). ([302d0f75](https://github.com/saymyframe/smf_flutter_cli/commit/302d0f75671c9f7aa391593d6039b2079a98fec9))

#### `smf_firebase_core` - `v0.6.1`

 - **FIX**(firebase_core): refuse an org whose ids flutterfire would refuse, before the app is generated ([#394](https://github.com/saymyframe/smf_flutter_cli/issues/394)). ([6b597514](https://github.com/saymyframe/smf_flutter_cli/commit/6b59751404ae06a99c3a86ce30017f5965a2153a))
 - **FIX**(flutter_core,contracts,firebase_core,github_actions,email_feedback): name every place of a flavor in the README and the guide of an app, each module its own files ([#378](https://github.com/saymyframe/smf_flutter_cli/issues/378)). ([302d0f75](https://github.com/saymyframe/smf_flutter_cli/commit/302d0f75671c9f7aa391593d6039b2079a98fec9))
 - **FIX**(firebase_core): check for the gem xcodeproj on macOS before the configure script runs flutterfire, and name it in the README ([#377](https://github.com/saymyframe/smf_flutter_cli/issues/377)). ([a20a6c59](https://github.com/saymyframe/smf_flutter_cli/commit/a20a6c59efde80adbab37dd71be6c6518c0693b0))

#### `smf_firebase_crashlytics` - `v0.5.2`

 - **FIX**(firebase_core): check for the gem xcodeproj on macOS before the configure script runs flutterfire, and name it in the README ([#377](https://github.com/saymyframe/smf_flutter_cli/issues/377)). ([a20a6c59](https://github.com/saymyframe/smf_flutter_cli/commit/a20a6c59efde80adbab37dd71be6c6518c0693b0))

#### `smf_github_actions` - `v0.8.2`

 - **FIX**(flutter_core,contracts,firebase_core,github_actions,email_feedback): name every place of a flavor in the README and the guide of an app, each module its own files ([#378](https://github.com/saymyframe/smf_flutter_cli/issues/378)). ([302d0f75](https://github.com/saymyframe/smf_flutter_cli/commit/302d0f75671c9f7aa391593d6039b2079a98fec9))

#### `smf_paywall` - `v0.8.1`

 - **FIX**(contracts,go_router,paywall): let the screen listeners of the router hear of a named route that code shows on the root navigator, and name the route of the onboarding's paywall ([#386](https://github.com/saymyframe/smf_flutter_cli/issues/386)). ([6a71a280](https://github.com/saymyframe/smf_flutter_cli/commit/6a71a280422a6d1e7febf5564ffb245ef7c6e6fa))

#### `smf_posthog` - `v0.9.1`

 - **FIX**(contracts,go_router,paywall): let the screen listeners of the router hear of a named route that code shows on the root navigator, and name the route of the onboarding's paywall ([#386](https://github.com/saymyframe/smf_flutter_cli/issues/386)). ([6a71a280](https://github.com/saymyframe/smf_flutter_cli/commit/6a71a280422a6d1e7febf5564ffb245ef7c6e6fa))

#### `smf_revenuecat` - `v0.7.3`

 - **FIX**(revenuecat): tell the developer to run the prod flavor to try the sandbox of a store ([#376](https://github.com/saymyframe/smf_flutter_cli/issues/376)). ([6ea23cb7](https://github.com/saymyframe/smf_flutter_cli/commit/6ea23cb729884cfa136778cc275e9055913202d7))

#### `smf_sign_in` - `v0.8.1`

 - **FIX**(sign_in): lead "I already have an account" and "Back to sign in" to the sign-in whatever page is below ([#379](https://github.com/saymyframe/smf_flutter_cli/issues/379)). ([fe9dc8b3](https://github.com/saymyframe/smf_flutter_cli/commit/fe9dc8b3e2cb603d86b69159078bcd77f82508c0))


## 2026-11-29

### Changes

---

Packages with breaking changes:

 - [`smf_bloc` - `v0.4.0`](#smf_bloc---v040)
 - [`smf_bottom_tabs` - `v0.5.0`](#smf_bottom_tabs---v050)
 - [`smf_contracts` - `v0.9.0`](#smf_contracts---v090)
 - [`smf_dart_define` - `v0.8.0`](#smf_dart_define---v080)
 - [`smf_firebase_analytics` - `v0.6.0`](#smf_firebase_analytics---v060)
 - [`smf_firebase_core` - `v0.6.0`](#smf_firebase_core---v060)
 - [`smf_flutter_cli` - `v0.9.0`](#smf_flutter_cli---v090)
 - [`smf_flutter_core` - `v0.8.0`](#smf_flutter_core---v080)
 - [`smf_gen_l10n` - `v0.7.0`](#smf_gen_l10n---v070)
 - [`smf_go_router` - `v0.7.0`](#smf_go_router---v070)
 - [`smf_google_sign_in` - `v0.8.0`](#smf_google_sign_in---v080)
 - [`smf_home_flutter` - `v0.6.0`](#smf_home_flutter---v060)
 - [`smf_onboarding` - `v0.7.0`](#smf_onboarding---v070)
 - [`smf_paywall` - `v0.8.0`](#smf_paywall---v080)
 - [`smf_pipeline` - `v0.9.0`](#smf_pipeline---v090)
 - [`smf_riverpod` - `v0.4.0`](#smf_riverpod---v040)
 - [`smf_settings` - `v0.5.0`](#smf_settings---v050)
 - [`smf_sign_in` - `v0.8.0`](#smf_sign_in---v080)

Packages with other changes:

 - [`smf_in_app_review` - `v0.9.0`](#smf_in_app_review---v090)
 - [`smf_firebase_remote_config` - `v0.9.0`](#smf_firebase_remote_config---v090)
 - [`smf_update_required` - `v0.9.0`](#smf_update_required---v090)
 - [`smf_email_feedback` - `v0.9.0`](#smf_email_feedback---v090)
 - [`smf_sentry` - `v0.9.0`](#smf_sentry---v090)
 - [`smf_posthog` - `v0.9.0`](#smf_posthog---v090)
 - [`smf_apple_sign_in` - `v0.7.1`](#smf_apple_sign_in---v071)
 - [`smf_firebase_auth` - `v0.7.1`](#smf_firebase_auth---v071)
 - [`smf_material_theme` - `v0.4.5`](#smf_material_theme---v045)
 - [`smf_revenuecat` - `v0.7.2`](#smf_revenuecat---v072)
 - [`smf_dio` - `v0.8.1`](#smf_dio---v081)
 - [`smf_event_bus` - `v0.3.6`](#smf_event_bus---v036)
 - [`smf_firebase_crashlytics` - `v0.5.1`](#smf_firebase_crashlytics---v051)
 - [`smf_firebase_messaging` - `v0.7.1`](#smf_firebase_messaging---v071)
 - [`smf_get_it` - `v0.4.5`](#smf_get_it---v045)
 - [`smf_github_actions` - `v0.8.1`](#smf_github_actions---v081)
 - [`smf_launcher_icons` - `v0.8.1`](#smf_launcher_icons---v081)
 - [`smf_local_notifications` - `v0.6.3`](#smf_local_notifications---v063)
 - [`smf_native_splash` - `v0.8.1`](#smf_native_splash---v081)
 - [`smf_shared_preferences` - `v0.4.6`](#smf_shared_preferences---v046)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `smf_dio` - `v0.8.1`
 - `smf_event_bus` - `v0.3.6`
 - `smf_firebase_crashlytics` - `v0.5.1`
 - `smf_firebase_messaging` - `v0.7.1`
 - `smf_get_it` - `v0.4.5`
 - `smf_github_actions` - `v0.8.1`
 - `smf_launcher_icons` - `v0.8.1`
 - `smf_local_notifications` - `v0.6.3`
 - `smf_native_splash` - `v0.8.1`
 - `smf_shared_preferences` - `v0.4.6`

---

#### `smf_bloc` - `v0.4.0`

 - **FEAT**(contracts): give the state manager the values of remote config and whether the onboarding is finished, and check the bridges in running apps ([#347](https://github.com/saymyframe/smf_flutter_cli/issues/347)). ([586af5c0](https://github.com/saymyframe/smf_flutter_cli/commit/586af5c0172cf049887e1c38edd0a136d96ddf9c))
 - **BREAKING** **FEAT**(contracts): follow the values that the controllers of roles keep in the state manager of the app ([#345](https://github.com/saymyframe/smf_flutter_cli/issues/345)). ([696fddc7](https://github.com/saymyframe/smf_flutter_cli/commit/696fddc7d363df4b2e7db5e9164740573f134aa2))

#### `smf_bottom_tabs` - `v0.5.0`

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **BREAKING** **FEAT**(contracts): show a not-found screen of the router role in the language of the app ([#326](https://github.com/saymyframe/smf_flutter_cli/issues/326)). ([0d5c065c](https://github.com/saymyframe/smf_flutter_cli/commit/0d5c065c249124a5b2ca9d9f709116407a75d023))

#### `smf_contracts` - `v0.9.0`

 - **REFACTOR**(contracts,go_router): split four functions of rules and name a repeated line of a route, which SonarCloud reports. ([dbd69e46](https://github.com/saymyframe/smf_flutter_cli/commit/dbd69e46b37d3eda1e74ace95fbbe6e97185bb07))
 - **REFACTOR**(contracts): split the rule of the sequence of main() into smaller functions. ([b6a35cd7](https://github.com/saymyframe/smf_flutter_cli/commit/b6a35cd7c502d6403998aeae42dedce8dfd42abb))
 - **PERF**(pipeline): read each file of a bundle once and check no case twice, so the tests of the matrices take a fraction of the time ([#355](https://github.com/saymyframe/smf_flutter_cli/issues/355)). ([4edb3765](https://github.com/saymyframe/smf_flutter_cli/commit/4edb3765728093e6aac5694170fbd39fe0b0f4c2))
 - **FIX**(contracts): order the guide for coding agents by what an agent needs first, so that those sections fit the 32 KiB that Codex reads ([#372](https://github.com/saymyframe/smf_flutter_cli/issues/372)). ([6d31eb9c](https://github.com/saymyframe/smf_flutter_cli/commit/6d31eb9ca233cd00d59637505fa5cf59978f47a2))
 - **FIX**(onboarding): let the button below the pages act only on the page that the user sees, and run the action of a step once ([#369](https://github.com/saymyframe/smf_flutter_cli/issues/369)). ([756323a3](https://github.com/saymyframe/smf_flutter_cli/commit/756323a3dd4915ac88dec0c8bdd7e7784f34ff7c))
 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FIX**(contracts,pipeline): report a clause of main() that rethrows past the clause that shows the screen ([#364](https://github.com/saymyframe/smf_flutter_cli/issues/364)). ([ef30c6cc](https://github.com/saymyframe/smf_flutter_cli/commit/ef30c6ccc24f658ea1ecfa07fce51b3776eb254a))
 - **FIX**(contracts): keep the words of the rows of the settings screen whole at a large text size ([#346](https://github.com/saymyframe/smf_flutter_cli/issues/346)). ([8951f55e](https://github.com/saymyframe/smf_flutter_cli/commit/8951f55eb8aadb2fdfadf614f06fdf185fcc4f9e))
 - **FIX**(contracts): the engine code of the app delegate needs a class that conforms to FlutterImplicitEngineDelegate. ([ca640588](https://github.com/saymyframe/smf_flutter_cli/commit/ca640588523300d7c0486ce20e4ff8400baf64bc))
 - **FIX**(contracts): the env check stops a release build without .env, not one with empty values. ([5041a00a](https://github.com/saymyframe/smf_flutter_cli/commit/5041a00ac0d09ac3da80e13ff9638bbf4c3fda1e))
 - **FIX**(contracts): the README of an app without keys says when a release build needs the values. ([4324ff3d](https://github.com/saymyframe/smf_flutter_cli/commit/4324ff3d8f8760fc62333048e3c5f407a68a2a48))
 - **FIX**(contracts): keep a run of spaces whole where a literal of the texts of the env check ends. ([eefe23bc](https://github.com/saymyframe/smf_flutter_cli/commit/eefe23bc18f9e526729382310c369571a6cfa7b4))
 - **FEAT**(posthog): add the PostHog provider of the analytics role on posthog_flutter ([#350](https://github.com/saymyframe/smf_flutter_cli/issues/350)). ([476582ea](https://github.com/saymyframe/smf_flutter_cli/commit/476582ea339354fa65962f3ea0acc108ccd0fe4f))
 - **FEAT**(contracts): give the state manager the values of remote config and whether the onboarding is finished, and check the bridges in running apps ([#347](https://github.com/saymyframe/smf_flutter_cli/issues/347)). ([586af5c0](https://github.com/saymyframe/smf_flutter_cli/commit/586af5c0172cf049887e1c38edd0a136d96ddf9c))
 - **FEAT**(in_app_review): add the provider of the review role on in_app_review ([#344](https://github.com/saymyframe/smf_flutter_cli/issues/344)). ([261276aa](https://github.com/saymyframe/smf_flutter_cli/commit/261276aa85539fc96c66b86639cc85c7f3718ede))
 - **FEAT**(contracts): add the feedback role, through which a user writes to the developer, with the entry Write to us ([#343](https://github.com/saymyframe/smf_flutter_cli/issues/343)). ([08c2d363](https://github.com/saymyframe/smf_flutter_cli/commit/08c2d363458327ecdfbe4259ac0bf39cc6367f82))
 - **FEAT**(contracts): add the review role, which asks for the review dialog of the store when one is due and opens the store page ([#339](https://github.com/saymyframe/smf_flutter_cli/issues/339)). ([d1bce387](https://github.com/saymyframe/smf_flutter_cli/commit/d1bce38733d96d5008c4f6aab47b5b2aff042e2c))
 - **FEAT**(contracts): let a module or the template of a role feed a role with data alone ([#341](https://github.com/saymyframe/smf_flutter_cli/issues/341)). ([cceae92b](https://github.com/saymyframe/smf_flutter_cli/commit/cceae92b4d3611640d21c4264fd83056a5611016))
 - **FEAT**(contracts): add the remote config role, with typed values from the modules and their defaults, which never hold the start ([#335](https://github.com/saymyframe/smf_flutter_cli/issues/335)). ([736acb62](https://github.com/saymyframe/smf_flutter_cli/commit/736acb62cf8fbc4ce33409fe539ef8e823b7eea8))
 - **DOCS**(contracts,dio): say which headers appRest keeps to the origin on a redirect, and how a test of an app with sign-in gives appRest tokens of its own ([#370](https://github.com/saymyframe/smf_flutter_cli/issues/370)). ([4ce81aff](https://github.com/saymyframe/smf_flutter_cli/commit/4ce81affb488a9ff87642465f6b0e624b7bdc930))
 - **DOCS**: plainer READMEs, pubspec descriptions and agent notes of the 0.9 modules ([#356](https://github.com/saymyframe/smf_flutter_cli/issues/356)). ([9f9b5edf](https://github.com/saymyframe/smf_flutter_cli/commit/9f9b5edfcf6137252645b73fb974d8f8ab09444c))
 - **DOCS**(contracts): say that the texts of the not-found screen bring Ukrainian into an app with a router. ([4fdf4ef6](https://github.com/saymyframe/smf_flutter_cli/commit/4fdf4ef6286ecb7955ffdada36a378b23bf63086))
 - **DOCS**(contracts): the compiler quotes the release error of the env role with escapes. ([08900a61](https://github.com/saymyframe/smf_flutter_cli/commit/08900a61fa3ddc4e54fd7ff10c7f708bc97aa1a5))
 - **BREAKING** **FIX**(contracts): stop a release build without the values of .env ([#324](https://github.com/saymyframe/smf_flutter_cli/issues/324)). ([c8aa95e1](https://github.com/saymyframe/smf_flutter_cli/commit/c8aa95e1b57012ebd70da1715d9a33573c8511c1))
 - **BREAKING** **FIX**(google_sign_in): check the iOS setup before the Google Sign-In SDK can stop the app ([#325](https://github.com/saymyframe/smf_flutter_cli/issues/325)). ([1d7b7b55](https://github.com/saymyframe/smf_flutter_cli/commit/1d7b7b557780b120fe1d372dcae07f59752d7a61))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))
 - **BREAKING** **FEAT**(contracts): follow the values that the controllers of roles keep in the state manager of the app ([#345](https://github.com/saymyframe/smf_flutter_cli/issues/345)). ([696fddc7](https://github.com/saymyframe/smf_flutter_cli/commit/696fddc7d363df4b2e7db5e9164740573f134aa2))
 - **BREAKING** **FEAT**(contracts): keep the setting of analytics collection across restarts, and let an app start with it off ([#338](https://github.com/saymyframe/smf_flutter_cli/issues/338)). ([3e2c37b0](https://github.com/saymyframe/smf_flutter_cli/commit/3e2c37b04c1be0a20ae5971be7d535a134c95426))
 - **BREAKING** **FEAT**(contracts): let an entry of the settings screen hide, through a function that the screen asks ([#334](https://github.com/saymyframe/smf_flutter_cli/issues/334)). ([bd6cfe5d](https://github.com/saymyframe/smf_flutter_cli/commit/bd6cfe5daa43f6edb93a4ca1bfb7ebe7e26edcd5))
 - **BREAKING** **FEAT**(contracts): show a not-found screen of the router role in the language of the app ([#326](https://github.com/saymyframe/smf_flutter_cli/issues/326)). ([0d5c065c](https://github.com/saymyframe/smf_flutter_cli/commit/0d5c065c249124a5b2ca9d9f709116407a75d023))

#### `smf_dart_define` - `v0.8.0`

 - **REFACTOR**(dart_define): choose the layout of AppEnv.supplied without a nested conditional. ([8f413623](https://github.com/saymyframe/smf_flutter_cli/commit/8f41362337c8009f10836407fb505b5c8c46420e))
 - **FIX**(dart_define): AppEnv says that only a release build of an app with keys stops. ([efb4b703](https://github.com/saymyframe/smf_flutter_cli/commit/efb4b703f52996b777a6219fe77c325d5671174f))
 - **DOCS**(flutter_core): say which commands of flutter give Generated.xcconfig a flavor. ([87dd0b25](https://github.com/saymyframe/smf_flutter_cli/commit/87dd0b255a69df3454a180a567ccedc134eb5e3f))
 - **DOCS**(dart_define): say which commands of flutter write the values that Xcode takes. ([1c9d7de7](https://github.com/saymyframe/smf_flutter_cli/commit/1c9d7de7a91218d5a6a77c119f04762776f5f1a1))
 - **DOCS**(dart_define): the example shows AppEnv.supplied and the stop of a release build. ([4ec0e495](https://github.com/saymyframe/smf_flutter_cli/commit/4ec0e495f387e8ed32bc0cddba180eb00decc2c1))
 - **BREAKING** **FIX**(contracts): stop a release build without the values of .env ([#324](https://github.com/saymyframe/smf_flutter_cli/issues/324)). ([c8aa95e1](https://github.com/saymyframe/smf_flutter_cli/commit/c8aa95e1b57012ebd70da1715d9a33573c8511c1))

#### `smf_firebase_analytics` - `v0.6.0`

 - **DOCS**(posthog,firebase_analytics): say what the first launch and an opt-out send, as the devices showed ([#365](https://github.com/saymyframe/smf_flutter_cli/issues/365)). ([bd3e2e4a](https://github.com/saymyframe/smf_flutter_cli/commit/bd3e2e4a40535e76b2a84ce2bb2a8a89290b65c7))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))
 - **BREAKING** **FEAT**(contracts): keep the setting of analytics collection across restarts, and let an app start with it off ([#338](https://github.com/saymyframe/smf_flutter_cli/issues/338)). ([3e2c37b0](https://github.com/saymyframe/smf_flutter_cli/commit/3e2c37b04c1be0a20ae5971be7d535a134c95426))

#### `smf_firebase_core` - `v0.6.0`

 - **FIX**(flutter_core): build for Android with Gradle 9.5.0, the Android Gradle plugin 9.3.1 and Kotlin 2.4.20, which Flutter 3.50 builds without a warning ([#368](https://github.com/saymyframe/smf_flutter_cli/issues/368)). ([cacf1e93](https://github.com/saymyframe/smf_flutter_cli/commit/cacf1e9341e556a6a1326061bc3fbcef6196c9c2))
 - **FIX**(firebase_core): install the Firebase CLI on Linux without an npm prefix that breaks nvm ([#360](https://github.com/saymyframe/smf_flutter_cli/issues/360)). ([43d858bb](https://github.com/saymyframe/smf_flutter_cli/commit/43d858bbee776871cf5b730ee5032c2d94c2b417))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))

#### `smf_flutter_cli` - `v0.9.0`

 - **REFACTOR**(cli): give createEveryModuleApps the directory of the apps with its file system, and the role options with the apps. ([fd9bd2b0](https://github.com/saymyframe/smf_flutter_cli/commit/fd9bd2b084d462e39d3de192fb48f21fd8b3410c))
 - **PERF**(pipeline): read each file of a bundle once and check no case twice, so the tests of the matrices take a fraction of the time ([#355](https://github.com/saymyframe/smf_flutter_cli/issues/355)). ([4edb3765](https://github.com/saymyframe/smf_flutter_cli/commit/4edb3765728093e6aac5694170fbd39fe0b0f4c2))
 - **FIX**(go_router): build every route as an explicit MaterialPage, so it keeps its transition and the iOS back swipe whichever library declares the root MaterialApp ([#366](https://github.com/saymyframe/smf_flutter_cli/issues/366)). ([50a3f548](https://github.com/saymyframe/smf_flutter_cli/commit/50a3f548c2a952acd7a46aa110a2bb462abbc776))
 - **FIX**(onboarding): let the button below the pages act only on the page that the user sees, and run the action of a step once ([#369](https://github.com/saymyframe/smf_flutter_cli/issues/369)). ([756323a3](https://github.com/saymyframe/smf_flutter_cli/commit/756323a3dd4915ac88dec0c8bdd7e7784f34ff7c))
 - **FIX**(flutter_core): build for Android with Gradle 9.5.0, the Android Gradle plugin 9.3.1 and Kotlin 2.4.20, which Flutter 3.50 builds without a warning ([#368](https://github.com/saymyframe/smf_flutter_cli/issues/368)). ([cacf1e93](https://github.com/saymyframe/smf_flutter_cli/commit/cacf1e9341e556a6a1326061bc3fbcef6196c9c2))
 - **FIX**(contracts): order the guide for coding agents by what an agent needs first, so that those sections fit the 32 KiB that Codex reads ([#372](https://github.com/saymyframe/smf_flutter_cli/issues/372)). ([6d31eb9c](https://github.com/saymyframe/smf_flutter_cli/commit/6d31eb9ca233cd00d59637505fa5cf59978f47a2))
 - **FIX**(cli): the start check fails on the screen of a failed start ([#323](https://github.com/saymyframe/smf_flutter_cli/issues/323)). ([e19ae682](https://github.com/saymyframe/smf_flutter_cli/commit/e19ae6827749b864218017463332c7516821fc18))
 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FIX**(flutter_core): warn of a Flutter 3.44 whose second release build or whose build with Xcode 27 is known to break ([#362](https://github.com/saymyframe/smf_flutter_cli/issues/362)). ([58c22935](https://github.com/saymyframe/smf_flutter_cli/commit/58c229354bc5997732ffa47ef81dd2d14baa38f6))
 - **FIX**(revenuecat): read the key of the Test Store only in a debug build, so that no profile or release build carries it ([#361](https://github.com/saymyframe/smf_flutter_cli/issues/361)). ([7d0e17c8](https://github.com/saymyframe/smf_flutter_cli/commit/7d0e17c8d68dce3ac84b0979905aee7ecd18bbd5))
 - **FIX**(contracts): keep the words of the rows of the settings screen whole at a large text size ([#346](https://github.com/saymyframe/smf_flutter_cli/issues/346)). ([8951f55e](https://github.com/saymyframe/smf_flutter_cli/commit/8951f55eb8aadb2fdfadf614f06fdf185fcc4f9e))
 - **FIX**(firebase_auth): write the URL scheme of Google after every run of flutterfire ([#320](https://github.com/saymyframe/smf_flutter_cli/issues/320)). ([af85ccdd](https://github.com/saymyframe/smf_flutter_cli/commit/af85ccdd227bdf2cba58c29237ac65450dfb00e9))
 - **FIX**(gen_l10n): give gen-l10n a header that ignores deprecated_member_use, so a new app analyzes clean on Flutter 3.50 ([#333](https://github.com/saymyframe/smf_flutter_cli/issues/333)). ([841fbdf4](https://github.com/saymyframe/smf_flutter_cli/commit/841fbdf4cbf5c290a67f1a07c752b1e4f0a74c02))
 - **FEAT**(update_required): add the update_required feature, a screen in place of an app below the minimum version of remote config ([#351](https://github.com/saymyframe/smf_flutter_cli/issues/351)). ([4cd967b4](https://github.com/saymyframe/smf_flutter_cli/commit/4cd967b47d91940aed9946e43cba889e7efd5106))
 - **FEAT**(posthog): add the PostHog provider of the analytics role on posthog_flutter ([#350](https://github.com/saymyframe/smf_flutter_cli/issues/350)). ([476582ea](https://github.com/saymyframe/smf_flutter_cli/commit/476582ea339354fa65962f3ea0acc108ccd0fe4f))
 - **FEAT**(firebase_remote_config): add the provider of the remote config role on firebase_remote_config ([#340](https://github.com/saymyframe/smf_flutter_cli/issues/340)). ([1a4160fd](https://github.com/saymyframe/smf_flutter_cli/commit/1a4160fdb651d086259340d16e580d7dc7ec1ed2))
 - **FEAT**(email_feedback): add the provider of the feedback role that opens a mail to the developer in the mail app ([#348](https://github.com/saymyframe/smf_flutter_cli/issues/348)). ([c2b3489e](https://github.com/saymyframe/smf_flutter_cli/commit/c2b3489e3dfbd6ba717653dfbc820d305d9a0cb6))
 - **FEAT**(sentry): add the Sentry provider of the crash reporting role on sentry_flutter ([#342](https://github.com/saymyframe/smf_flutter_cli/issues/342)). ([cb5f800b](https://github.com/saymyframe/smf_flutter_cli/commit/cb5f800b47eec3ee8e2c60dac818408c89e7053c))
 - **FEAT**(contracts): give the state manager the values of remote config and whether the onboarding is finished, and check the bridges in running apps ([#347](https://github.com/saymyframe/smf_flutter_cli/issues/347)). ([586af5c0](https://github.com/saymyframe/smf_flutter_cli/commit/586af5c0172cf049887e1c38edd0a136d96ddf9c))
 - **FEAT**(in_app_review): add the provider of the review role on in_app_review ([#344](https://github.com/saymyframe/smf_flutter_cli/issues/344)). ([261276aa](https://github.com/saymyframe/smf_flutter_cli/commit/261276aa85539fc96c66b86639cc85c7f3718ede))
 - **FEAT**(contracts): add the feedback role, through which a user writes to the developer, with the entry Write to us ([#343](https://github.com/saymyframe/smf_flutter_cli/issues/343)). ([08c2d363](https://github.com/saymyframe/smf_flutter_cli/commit/08c2d363458327ecdfbe4259ac0bf39cc6367f82))
 - **FEAT**(contracts): add the review role, which asks for the review dialog of the store when one is due and opens the store page ([#339](https://github.com/saymyframe/smf_flutter_cli/issues/339)). ([d1bce387](https://github.com/saymyframe/smf_flutter_cli/commit/d1bce38733d96d5008c4f6aab47b5b2aff042e2c))
 - **FEAT**(contracts): add the remote config role, with typed values from the modules and their defaults, which never hold the start ([#335](https://github.com/saymyframe/smf_flutter_cli/issues/335)). ([736acb62](https://github.com/saymyframe/smf_flutter_cli/commit/736acb62cf8fbc4ce33409fe539ef8e823b7eea8))
 - **DOCS**(contracts,dio): say which headers appRest keeps to the origin on a redirect, and how a test of an app with sign-in gives appRest tokens of its own ([#370](https://github.com/saymyframe/smf_flutter_cli/issues/370)). ([4ce81aff](https://github.com/saymyframe/smf_flutter_cli/commit/4ce81affb488a9ff87642465f6b0e624b7bdc930))
 - **DOCS**(posthog,firebase_analytics): say what the first launch and an opt-out send, as the devices showed ([#365](https://github.com/saymyframe/smf_flutter_cli/issues/365)). ([bd3e2e4a](https://github.com/saymyframe/smf_flutter_cli/commit/bd3e2e4a40535e76b2a84ce2bb2a8a89290b65c7))
 - **DOCS**: plainer READMEs, pubspec descriptions and agent notes of the 0.9 modules ([#356](https://github.com/saymyframe/smf_flutter_cli/issues/356)). ([9f9b5edf](https://github.com/saymyframe/smf_flutter_cli/commit/9f9b5edfcf6137252645b73fb974d8f8ab09444c))
 - **DOCS**: show the app of 0.9 in the READMEs, with the settings entries Rate the app and Write to us ([#373](https://github.com/saymyframe/smf_flutter_cli/issues/373)). ([dda9dc1f](https://github.com/saymyframe/smf_flutter_cli/commit/dda9dc1f37a33a117609feb54271dd0688cf0659))
 - **DOCS**(cli): the test of the first screen runs in each app whose only role is the app entry. ([6fd913f6](https://github.com/saymyframe/smf_flutter_cli/commit/6fd913f694237f5cca81e0f0e978a376c3864108))
 - **DOCS**(firebase_remote_config): say that on Android the real-time updates may stop until a later start once the app was in the background ([#371](https://github.com/saymyframe/smf_flutter_cli/issues/371)). ([66bbfe01](https://github.com/saymyframe/smf_flutter_cli/commit/66bbfe0115155432a1b654e9ea4a34290dcc2460))
 - **DOCS**(cli): say why the start check gives problemsOfFirstScreen() its probes as a function. ([924562de](https://github.com/saymyframe/smf_flutter_cli/commit/924562de9b89eb9edc1b1b5dcc3bd6b572008c34))
 - **BREAKING** **FIX**(contracts): stop a release build without the values of .env ([#324](https://github.com/saymyframe/smf_flutter_cli/issues/324)). ([c8aa95e1](https://github.com/saymyframe/smf_flutter_cli/commit/c8aa95e1b57012ebd70da1715d9a33573c8511c1))
 - **BREAKING** **FIX**(google_sign_in): check the iOS setup before the Google Sign-In SDK can stop the app ([#325](https://github.com/saymyframe/smf_flutter_cli/issues/325)). ([1d7b7b55](https://github.com/saymyframe/smf_flutter_cli/commit/1d7b7b557780b120fe1d372dcae07f59752d7a61))
 - **BREAKING** **FIX**(pipeline): take every -m of a command line, and refuse an option of one value that is given twice ([#359](https://github.com/saymyframe/smf_flutter_cli/issues/359)). ([3f33e0d6](https://github.com/saymyframe/smf_flutter_cli/commit/3f33e0d677ddf9e85c55e1c1b52afa50026a04e7))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))
 - **BREAKING** **FEAT**(contracts): follow the values that the controllers of roles keep in the state manager of the app ([#345](https://github.com/saymyframe/smf_flutter_cli/issues/345)). ([696fddc7](https://github.com/saymyframe/smf_flutter_cli/commit/696fddc7d363df4b2e7db5e9164740573f134aa2))
 - **BREAKING** **FEAT**(contracts): keep the setting of analytics collection across restarts, and let an app start with it off ([#338](https://github.com/saymyframe/smf_flutter_cli/issues/338)). ([3e2c37b0](https://github.com/saymyframe/smf_flutter_cli/commit/3e2c37b04c1be0a20ae5971be7d535a134c95426))
 - **BREAKING** **FEAT**(contracts): show a not-found screen of the router role in the language of the app ([#326](https://github.com/saymyframe/smf_flutter_cli/issues/326)). ([0d5c065c](https://github.com/saymyframe/smf_flutter_cli/commit/0d5c065c249124a5b2ca9d9f709116407a75d023))
 - **BREAKING** **FEAT**(contracts): let an entry of the settings screen hide, through a function that the screen asks ([#334](https://github.com/saymyframe/smf_flutter_cli/issues/334)). ([bd6cfe5d](https://github.com/saymyframe/smf_flutter_cli/commit/bd6cfe5daa43f6edb93a4ca1bfb7ebe7e26edcd5))

#### `smf_flutter_core` - `v0.8.0`

 - **FIX**(flutter_core): build for Android with Gradle 9.5.0, the Android Gradle plugin 9.3.1 and Kotlin 2.4.20, which Flutter 3.50 builds without a warning ([#368](https://github.com/saymyframe/smf_flutter_cli/issues/368)). ([cacf1e93](https://github.com/saymyframe/smf_flutter_cli/commit/cacf1e9341e556a6a1326061bc3fbcef6196c9c2))
 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FIX**(flutter_core): warn of a Flutter 3.44 whose second release build or whose build with Xcode 27 is known to break ([#362](https://github.com/saymyframe/smf_flutter_cli/issues/362)). ([58c22935](https://github.com/saymyframe/smf_flutter_cli/commit/58c229354bc5997732ffa47ef81dd2d14baa38f6))
 - **DOCS**(flutter_core): say which commands of flutter give Generated.xcconfig a flavor. ([87dd0b25](https://github.com/saymyframe/smf_flutter_cli/commit/87dd0b255a69df3454a180a567ccedc134eb5e3f))
 - **BREAKING** **FIX**(google_sign_in): check the iOS setup before the Google Sign-In SDK can stop the app ([#325](https://github.com/saymyframe/smf_flutter_cli/issues/325)). ([1d7b7b55](https://github.com/saymyframe/smf_flutter_cli/commit/1d7b7b557780b120fe1d372dcae07f59752d7a61))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))
 - **BREAKING** **FEAT**(contracts): show a not-found screen of the router role in the language of the app ([#326](https://github.com/saymyframe/smf_flutter_cli/issues/326)). ([0d5c065c](https://github.com/saymyframe/smf_flutter_cli/commit/0d5c065c249124a5b2ca9d9f709116407a75d023))

#### `smf_gen_l10n` - `v0.7.0`

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FIX**(gen_l10n): give gen-l10n a header that ignores deprecated_member_use, so a new app analyzes clean on Flutter 3.50 ([#333](https://github.com/saymyframe/smf_flutter_cli/issues/333)). ([841fbdf4](https://github.com/saymyframe/smf_flutter_cli/commit/841fbdf4cbf5c290a67f1a07c752b1e4f0a74c02))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))

#### `smf_go_router` - `v0.7.0`

 - **REFACTOR**(contracts,go_router): split four functions of rules and name a repeated line of a route, which SonarCloud reports. ([dbd69e46](https://github.com/saymyframe/smf_flutter_cli/commit/dbd69e46b37d3eda1e74ace95fbbe6e97185bb07))
 - **FIX**(go_router): build every route as an explicit MaterialPage, so it keeps its transition and the iOS back swipe whichever library declares the root MaterialApp ([#366](https://github.com/saymyframe/smf_flutter_cli/issues/366)). ([50a3f548](https://github.com/saymyframe/smf_flutter_cli/commit/50a3f548c2a952acd7a46aa110a2bb462abbc776))
 - **BREAKING** **FEAT**(contracts): show a not-found screen of the router role in the language of the app ([#326](https://github.com/saymyframe/smf_flutter_cli/issues/326)). ([0d5c065c](https://github.com/saymyframe/smf_flutter_cli/commit/0d5c065c249124a5b2ca9d9f709116407a75d023))

#### `smf_google_sign_in` - `v0.8.0`

 - **FIX**(google_sign_in): say in the hint of iOS that the handler of the app delegate may fail. ([1636a57e](https://github.com/saymyframe/smf_flutter_cli/commit/1636a57e914b2e5738e70eeb3d37ebe0d222d27f))
 - **FIX**(google_sign_in): give the iOS client of the app's own to initialize() and the check of the iOS setup from one constant. ([8e7aa66e](https://github.com/saymyframe/smf_flutter_cli/commit/8e7aa66e7565633698765a0b3bccf926d0e35fdc))
 - **FIX**(google_sign_in): fail with notConfigured when the app delegate fails or answers with no map. ([26c69baa](https://github.com/saymyframe/smf_flutter_cli/commit/26c69baa7a658759ac270e9e1b64c9f259c6a62a))
 - **BREAKING** **FIX**(google_sign_in): check the iOS setup before the Google Sign-In SDK can stop the app ([#325](https://github.com/saymyframe/smf_flutter_cli/issues/325)). ([1d7b7b55](https://github.com/saymyframe/smf_flutter_cli/commit/1d7b7b557780b120fe1d372dcae07f59752d7a61))

#### `smf_home_flutter` - `v0.6.0`

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))

#### `smf_onboarding` - `v0.7.0`

 - **FIX**(onboarding): let the button below the pages act only on the page that the user sees, and run the action of a step once ([#369](https://github.com/saymyframe/smf_flutter_cli/issues/369)). ([756323a3](https://github.com/saymyframe/smf_flutter_cli/commit/756323a3dd4915ac88dec0c8bdd7e7784f34ff7c))
 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FEAT**(contracts): give the state manager the values of remote config and whether the onboarding is finished, and check the bridges in running apps ([#347](https://github.com/saymyframe/smf_flutter_cli/issues/347)). ([586af5c0](https://github.com/saymyframe/smf_flutter_cli/commit/586af5c0172cf049887e1c38edd0a136d96ddf9c))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))

#### `smf_paywall` - `v0.8.0`

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))

#### `smf_pipeline` - `v0.9.0`

 - **PERF**(pipeline): read each file of a bundle once and check no case twice, so the tests of the matrices take a fraction of the time ([#355](https://github.com/saymyframe/smf_flutter_cli/issues/355)). ([4edb3765](https://github.com/saymyframe/smf_flutter_cli/commit/4edb3765728093e6aac5694170fbd39fe0b0f4c2))
 - **FIX**(pipeline): read what a program of DartOnlyApp printed alike on Windows, and split the factory of DartOnlyApp. ([ac131b3a](https://github.com/saymyframe/smf_flutter_cli/commit/ac131b3a7ef1c7ccd0bdaa214739df401ef0752a))
 - **FIX**(pipeline): read every output of dart in DartOnlyApp with line breaks as \n, also in the failure of a program. ([0539b605](https://github.com/saymyframe/smf_flutter_cli/commit/0539b605c872cde2bccbd46dc1db862a4f09fb43))
 - **FIX**(onboarding): let the button below the pages act only on the page that the user sees, and run the action of a step once ([#369](https://github.com/saymyframe/smf_flutter_cli/issues/369)). ([756323a3](https://github.com/saymyframe/smf_flutter_cli/commit/756323a3dd4915ac88dec0c8bdd7e7784f34ff7c))
 - **FIX**(flutter_core): build for Android with Gradle 9.5.0, the Android Gradle plugin 9.3.1 and Kotlin 2.4.20, which Flutter 3.50 builds without a warning ([#368](https://github.com/saymyframe/smf_flutter_cli/issues/368)). ([cacf1e93](https://github.com/saymyframe/smf_flutter_cli/commit/cacf1e9341e556a6a1326061bc3fbcef6196c9c2))
 - **FIX**(go_router): build every route as an explicit MaterialPage, so it keeps its transition and the iOS back swipe whichever library declares the root MaterialApp ([#366](https://github.com/saymyframe/smf_flutter_cli/issues/366)). ([50a3f548](https://github.com/saymyframe/smf_flutter_cli/commit/50a3f548c2a952acd7a46aa110a2bb462abbc776))
 - **FIX**(cli): the start check fails on the screen of a failed start ([#323](https://github.com/saymyframe/smf_flutter_cli/issues/323)). ([e19ae682](https://github.com/saymyframe/smf_flutter_cli/commit/e19ae6827749b864218017463332c7516821fc18))
 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FIX**(flutter_core): warn of a Flutter 3.44 whose second release build or whose build with Xcode 27 is known to break ([#362](https://github.com/saymyframe/smf_flutter_cli/issues/362)). ([58c22935](https://github.com/saymyframe/smf_flutter_cli/commit/58c229354bc5997732ffa47ef81dd2d14baa38f6))
 - **FIX**(revenuecat): read the key of the Test Store only in a debug build, so that no profile or release build carries it ([#361](https://github.com/saymyframe/smf_flutter_cli/issues/361)). ([7d0e17c8](https://github.com/saymyframe/smf_flutter_cli/commit/7d0e17c8d68dce3ac84b0979905aee7ecd18bbd5))
 - **FIX**(contracts,pipeline): report a clause of main() that rethrows past the clause that shows the screen ([#364](https://github.com/saymyframe/smf_flutter_cli/issues/364)). ([ef30c6cc](https://github.com/saymyframe/smf_flutter_cli/commit/ef30c6ccc24f658ea1ecfa07fce51b3776eb254a))
 - **FIX**(contracts): order the guide for coding agents by what an agent needs first, so that those sections fit the 32 KiB that Codex reads ([#372](https://github.com/saymyframe/smf_flutter_cli/issues/372)). ([6d31eb9c](https://github.com/saymyframe/smf_flutter_cli/commit/6d31eb9ca233cd00d59637505fa5cf59978f47a2))
 - **FIX**(contracts): keep the words of the rows of the settings screen whole at a large text size ([#346](https://github.com/saymyframe/smf_flutter_cli/issues/346)). ([8951f55e](https://github.com/saymyframe/smf_flutter_cli/commit/8951f55eb8aadb2fdfadf614f06fdf185fcc4f9e))
 - **FIX**(firebase_auth): write the URL scheme of Google after every run of flutterfire ([#320](https://github.com/saymyframe/smf_flutter_cli/issues/320)). ([af85ccdd](https://github.com/saymyframe/smf_flutter_cli/commit/af85ccdd227bdf2cba58c29237ac65450dfb00e9))
 - **FEAT**(update_required): add the update_required feature, a screen in place of an app below the minimum version of remote config ([#351](https://github.com/saymyframe/smf_flutter_cli/issues/351)). ([4cd967b4](https://github.com/saymyframe/smf_flutter_cli/commit/4cd967b47d91940aed9946e43cba889e7efd5106))
 - **FEAT**(posthog): add the PostHog provider of the analytics role on posthog_flutter ([#350](https://github.com/saymyframe/smf_flutter_cli/issues/350)). ([476582ea](https://github.com/saymyframe/smf_flutter_cli/commit/476582ea339354fa65962f3ea0acc108ccd0fe4f))
 - **FEAT**(firebase_remote_config): add the provider of the remote config role on firebase_remote_config ([#340](https://github.com/saymyframe/smf_flutter_cli/issues/340)). ([1a4160fd](https://github.com/saymyframe/smf_flutter_cli/commit/1a4160fdb651d086259340d16e580d7dc7ec1ed2))
 - **FEAT**(email_feedback): add the provider of the feedback role that opens a mail to the developer in the mail app ([#348](https://github.com/saymyframe/smf_flutter_cli/issues/348)). ([c2b3489e](https://github.com/saymyframe/smf_flutter_cli/commit/c2b3489e3dfbd6ba717653dfbc820d305d9a0cb6))
 - **FEAT**(sentry): add the Sentry provider of the crash reporting role on sentry_flutter ([#342](https://github.com/saymyframe/smf_flutter_cli/issues/342)). ([cb5f800b](https://github.com/saymyframe/smf_flutter_cli/commit/cb5f800b47eec3ee8e2c60dac818408c89e7053c))
 - **FEAT**(contracts): give the state manager the values of remote config and whether the onboarding is finished, and check the bridges in running apps ([#347](https://github.com/saymyframe/smf_flutter_cli/issues/347)). ([586af5c0](https://github.com/saymyframe/smf_flutter_cli/commit/586af5c0172cf049887e1c38edd0a136d96ddf9c))
 - **FEAT**(in_app_review): add the provider of the review role on in_app_review ([#344](https://github.com/saymyframe/smf_flutter_cli/issues/344)). ([261276aa](https://github.com/saymyframe/smf_flutter_cli/commit/261276aa85539fc96c66b86639cc85c7f3718ede))
 - **FEAT**(contracts): add the feedback role, through which a user writes to the developer, with the entry Write to us ([#343](https://github.com/saymyframe/smf_flutter_cli/issues/343)). ([08c2d363](https://github.com/saymyframe/smf_flutter_cli/commit/08c2d363458327ecdfbe4259ac0bf39cc6367f82))
 - **FEAT**(contracts): add the review role, which asks for the review dialog of the store when one is due and opens the store page ([#339](https://github.com/saymyframe/smf_flutter_cli/issues/339)). ([d1bce387](https://github.com/saymyframe/smf_flutter_cli/commit/d1bce38733d96d5008c4f6aab47b5b2aff042e2c))
 - **FEAT**(contracts): add the remote config role, with typed values from the modules and their defaults, which never hold the start ([#335](https://github.com/saymyframe/smf_flutter_cli/issues/335)). ([736acb62](https://github.com/saymyframe/smf_flutter_cli/commit/736acb62cf8fbc4ce33409fe539ef8e823b7eea8))
 - **FEAT**(contracts): let a module or the template of a role feed a role with data alone ([#341](https://github.com/saymyframe/smf_flutter_cli/issues/341)). ([cceae92b](https://github.com/saymyframe/smf_flutter_cli/commit/cceae92b4d3611640d21c4264fd83056a5611016))
 - **DOCS**: plainer READMEs, pubspec descriptions and agent notes of the 0.9 modules ([#356](https://github.com/saymyframe/smf_flutter_cli/issues/356)). ([9f9b5edf](https://github.com/saymyframe/smf_flutter_cli/commit/9f9b5edfcf6137252645b73fb974d8f8ab09444c))
 - **DOCS**(contracts,dio): say which headers appRest keeps to the origin on a redirect, and how a test of an app with sign-in gives appRest tokens of its own ([#370](https://github.com/saymyframe/smf_flutter_cli/issues/370)). ([4ce81aff](https://github.com/saymyframe/smf_flutter_cli/commit/4ce81affb488a9ff87642465f6b0e624b7bdc930))
 - **DOCS**(posthog,firebase_analytics): say what the first launch and an opt-out send, as the devices showed ([#365](https://github.com/saymyframe/smf_flutter_cli/issues/365)). ([bd3e2e4a](https://github.com/saymyframe/smf_flutter_cli/commit/bd3e2e4a40535e76b2a84ce2bb2a8a89290b65c7))
 - **DOCS**(firebase_remote_config): say that on Android the real-time updates may stop until a later start once the app was in the background ([#371](https://github.com/saymyframe/smf_flutter_cli/issues/371)). ([66bbfe01](https://github.com/saymyframe/smf_flutter_cli/commit/66bbfe0115155432a1b654e9ea4a34290dcc2460))
 - **BREAKING** **FIX**(pipeline): take every -m of a command line, and refuse an option of one value that is given twice ([#359](https://github.com/saymyframe/smf_flutter_cli/issues/359)). ([3f33e0d6](https://github.com/saymyframe/smf_flutter_cli/commit/3f33e0d677ddf9e85c55e1c1b52afa50026a04e7))
 - **BREAKING** **FIX**(contracts): stop a release build without the values of .env ([#324](https://github.com/saymyframe/smf_flutter_cli/issues/324)). ([c8aa95e1](https://github.com/saymyframe/smf_flutter_cli/commit/c8aa95e1b57012ebd70da1715d9a33573c8511c1))
 - **BREAKING** **FIX**(google_sign_in): check the iOS setup before the Google Sign-In SDK can stop the app ([#325](https://github.com/saymyframe/smf_flutter_cli/issues/325)). ([1d7b7b55](https://github.com/saymyframe/smf_flutter_cli/commit/1d7b7b557780b120fe1d372dcae07f59752d7a61))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))
 - **BREAKING** **FEAT**(contracts): let an entry of the settings screen hide, through a function that the screen asks ([#334](https://github.com/saymyframe/smf_flutter_cli/issues/334)). ([bd6cfe5d](https://github.com/saymyframe/smf_flutter_cli/commit/bd6cfe5daa43f6edb93a4ca1bfb7ebe7e26edcd5))
 - **BREAKING** **FEAT**(contracts): follow the values that the controllers of roles keep in the state manager of the app ([#345](https://github.com/saymyframe/smf_flutter_cli/issues/345)). ([696fddc7](https://github.com/saymyframe/smf_flutter_cli/commit/696fddc7d363df4b2e7db5e9164740573f134aa2))
 - **BREAKING** **FEAT**(contracts): show a not-found screen of the router role in the language of the app ([#326](https://github.com/saymyframe/smf_flutter_cli/issues/326)). ([0d5c065c](https://github.com/saymyframe/smf_flutter_cli/commit/0d5c065c249124a5b2ca9d9f709116407a75d023))
 - **BREAKING** **FEAT**(contracts): keep the setting of analytics collection across restarts, and let an app start with it off ([#338](https://github.com/saymyframe/smf_flutter_cli/issues/338)). ([3e2c37b0](https://github.com/saymyframe/smf_flutter_cli/commit/3e2c37b04c1be0a20ae5971be7d535a134c95426))

#### `smf_riverpod` - `v0.4.0`

 - **FEAT**(contracts): give the state manager the values of remote config and whether the onboarding is finished, and check the bridges in running apps ([#347](https://github.com/saymyframe/smf_flutter_cli/issues/347)). ([586af5c0](https://github.com/saymyframe/smf_flutter_cli/commit/586af5c0172cf049887e1c38edd0a136d96ddf9c))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))
 - **BREAKING** **FEAT**(contracts): follow the values that the controllers of roles keep in the state manager of the app ([#345](https://github.com/saymyframe/smf_flutter_cli/issues/345)). ([696fddc7](https://github.com/saymyframe/smf_flutter_cli/commit/696fddc7d363df4b2e7db5e9164740573f134aa2))

#### `smf_settings` - `v0.5.0`

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FEAT**(in_app_review): add the provider of the review role on in_app_review ([#344](https://github.com/saymyframe/smf_flutter_cli/issues/344)). ([261276aa](https://github.com/saymyframe/smf_flutter_cli/commit/261276aa85539fc96c66b86639cc85c7f3718ede))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))
 - **BREAKING** **FEAT**(contracts): let an entry of the settings screen hide, through a function that the screen asks ([#334](https://github.com/saymyframe/smf_flutter_cli/issues/334)). ([bd6cfe5d](https://github.com/saymyframe/smf_flutter_cli/commit/bd6cfe5daa43f6edb93a4ca1bfb7ebe7e26edcd5))
 - **BREAKING** **FEAT**(contracts): show a not-found screen of the router role in the language of the app ([#326](https://github.com/saymyframe/smf_flutter_cli/issues/326)). ([0d5c065c](https://github.com/saymyframe/smf_flutter_cli/commit/0d5c065c249124a5b2ca9d9f709116407a75d023))

#### `smf_sign_in` - `v0.8.0`

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))

#### `smf_in_app_review` - `v0.9.0`

 - **FEAT**(in_app_review): add the provider of the review role on in_app_review ([#344](https://github.com/saymyframe/smf_flutter_cli/issues/344)). ([261276aa](https://github.com/saymyframe/smf_flutter_cli/commit/261276aa85539fc96c66b86639cc85c7f3718ede))
 - **DOCS**: plainer READMEs, pubspec descriptions and agent notes of the 0.9 modules ([#356](https://github.com/saymyframe/smf_flutter_cli/issues/356)). ([9f9b5edf](https://github.com/saymyframe/smf_flutter_cli/commit/9f9b5edfcf6137252645b73fb974d8f8ab09444c))

#### `smf_firebase_remote_config` - `v0.9.0`

 - **FEAT**(firebase_remote_config): add the provider of the remote config role on firebase_remote_config ([#340](https://github.com/saymyframe/smf_flutter_cli/issues/340)). ([1a4160fd](https://github.com/saymyframe/smf_flutter_cli/commit/1a4160fdb651d086259340d16e580d7dc7ec1ed2))
 - **DOCS**(firebase_remote_config): say that on Android the real-time updates may stop until a later start once the app was in the background ([#371](https://github.com/saymyframe/smf_flutter_cli/issues/371)). ([66bbfe01](https://github.com/saymyframe/smf_flutter_cli/commit/66bbfe0115155432a1b654e9ea4a34290dcc2460))
 - **DOCS**: plainer READMEs, pubspec descriptions and agent notes of the 0.9 modules ([#356](https://github.com/saymyframe/smf_flutter_cli/issues/356)). ([9f9b5edf](https://github.com/saymyframe/smf_flutter_cli/commit/9f9b5edfcf6137252645b73fb974d8f8ab09444c))

#### `smf_update_required` - `v0.9.0`

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FEAT**(update_required): add the update_required feature, a screen in place of an app below the minimum version of remote config ([#351](https://github.com/saymyframe/smf_flutter_cli/issues/351)). ([4cd967b4](https://github.com/saymyframe/smf_flutter_cli/commit/4cd967b47d91940aed9946e43cba889e7efd5106))
 - **DOCS**: plainer READMEs, pubspec descriptions and agent notes of the 0.9 modules ([#356](https://github.com/saymyframe/smf_flutter_cli/issues/356)). ([9f9b5edf](https://github.com/saymyframe/smf_flutter_cli/commit/9f9b5edfcf6137252645b73fb974d8f8ab09444c))

#### `smf_email_feedback` - `v0.9.0`

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FEAT**(email_feedback): add the provider of the feedback role that opens a mail to the developer in the mail app ([#348](https://github.com/saymyframe/smf_flutter_cli/issues/348)). ([c2b3489e](https://github.com/saymyframe/smf_flutter_cli/commit/c2b3489e3dfbd6ba717653dfbc820d305d9a0cb6))
 - **DOCS**: plainer READMEs, pubspec descriptions and agent notes of the 0.9 modules ([#356](https://github.com/saymyframe/smf_flutter_cli/issues/356)). ([9f9b5edf](https://github.com/saymyframe/smf_flutter_cli/commit/9f9b5edfcf6137252645b73fb974d8f8ab09444c))

#### `smf_sentry` - `v0.9.0`

 - **FEAT**(sentry): add the Sentry provider of the crash reporting role on sentry_flutter ([#342](https://github.com/saymyframe/smf_flutter_cli/issues/342)). ([cb5f800b](https://github.com/saymyframe/smf_flutter_cli/commit/cb5f800b47eec3ee8e2c60dac818408c89e7053c))
 - **DOCS**: plainer READMEs, pubspec descriptions and agent notes of the 0.9 modules ([#356](https://github.com/saymyframe/smf_flutter_cli/issues/356)). ([9f9b5edf](https://github.com/saymyframe/smf_flutter_cli/commit/9f9b5edfcf6137252645b73fb974d8f8ab09444c))

#### `smf_posthog` - `v0.9.0`

 - **FEAT**(posthog): add the PostHog provider of the analytics role on posthog_flutter ([#350](https://github.com/saymyframe/smf_flutter_cli/issues/350)). ([476582ea](https://github.com/saymyframe/smf_flutter_cli/commit/476582ea339354fa65962f3ea0acc108ccd0fe4f))
 - **DOCS**(posthog,firebase_analytics): say what the first launch and an opt-out send, as the devices showed ([#365](https://github.com/saymyframe/smf_flutter_cli/issues/365)). ([bd3e2e4a](https://github.com/saymyframe/smf_flutter_cli/commit/bd3e2e4a40535e76b2a84ce2bb2a8a89290b65c7))
 - **DOCS**: plainer READMEs, pubspec descriptions and agent notes of the 0.9 modules ([#356](https://github.com/saymyframe/smf_flutter_cli/issues/356)). ([9f9b5edf](https://github.com/saymyframe/smf_flutter_cli/commit/9f9b5edfcf6137252645b73fb974d8f8ab09444c))

#### `smf_apple_sign_in` - `v0.7.1`

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))

#### `smf_firebase_auth` - `v0.7.1`

 - **FIX**(firebase_auth): write the URL scheme of Google after every run of flutterfire ([#320](https://github.com/saymyframe/smf_flutter_cli/issues/320)). ([af85ccdd](https://github.com/saymyframe/smf_flutter_cli/commit/af85ccdd227bdf2cba58c29237ac65450dfb00e9))

#### `smf_material_theme` - `v0.4.5`

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))

#### `smf_revenuecat` - `v0.7.2`

 - **FIX**(revenuecat): read the key of the Test Store only in a debug build, so that no profile or release build carries it ([#361](https://github.com/saymyframe/smf_flutter_cli/issues/361)). ([7d0e17c8](https://github.com/saymyframe/smf_flutter_cli/commit/7d0e17c8d68dce3ac84b0979905aee7ecd18bbd5))


## 2026-11-12

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`smf_contracts` - `v0.8.1`](#smf_contracts---v081)
 - [`smf_firebase_core` - `v0.5.1`](#smf_firebase_core---v051)
 - [`smf_flutter_cli` - `v0.8.1`](#smf_flutter_cli---v081)
 - [`smf_flutter_core` - `v0.7.1`](#smf_flutter_core---v071)
 - [`smf_gen_l10n` - `v0.6.1`](#smf_gen_l10n---v061)
 - [`smf_pipeline` - `v0.8.1`](#smf_pipeline---v081)

---

#### `smf_contracts` - `v0.8.1`

 - **FIX**(contracts): import flutter_localizations with a prefix, so that the root still compiles after dart fix of Flutter 3.50 ([#328](https://github.com/saymyframe/smf_flutter_cli/issues/328)). ([4a851e22](https://github.com/saymyframe/smf_flutter_cli/commit/4a851e22cbcc4047b2a36b2a84ffb3e02eefbfe0))

#### `smf_firebase_core` - `v0.5.1`

 - **FIX**(flutter_core): build for Android with Gradle 9.3.1 and the Android Gradle plugin 9.1.1, which Flutter 3.50 asks for at least ([#329](https://github.com/saymyframe/smf_flutter_cli/issues/329)). ([b4252617](https://github.com/saymyframe/smf_flutter_cli/commit/b42526172d6474a16476aa202d1de9be6fc8dd4e))

#### `smf_flutter_cli` - `v0.8.1`

 - **FIX**(flutter_core): build for Android with Gradle 9.3.1 and the Android Gradle plugin 9.1.1, which Flutter 3.50 asks for at least ([#329](https://github.com/saymyframe/smf_flutter_cli/issues/329)). ([b4252617](https://github.com/saymyframe/smf_flutter_cli/commit/b42526172d6474a16476aa202d1de9be6fc8dd4e))
 - **FIX**(contracts): import flutter_localizations with a prefix, so that the root still compiles after dart fix of Flutter 3.50 ([#328](https://github.com/saymyframe/smf_flutter_cli/issues/328)). ([4a851e22](https://github.com/saymyframe/smf_flutter_cli/commit/4a851e22cbcc4047b2a36b2a84ffb3e02eefbfe0))

#### `smf_flutter_core` - `v0.7.1`

 - **FIX**(flutter_core): build for Android with Gradle 9.3.1 and the Android Gradle plugin 9.1.1, which Flutter 3.50 asks for at least ([#329](https://github.com/saymyframe/smf_flutter_cli/issues/329)). ([b4252617](https://github.com/saymyframe/smf_flutter_cli/commit/b42526172d6474a16476aa202d1de9be6fc8dd4e))

#### `smf_gen_l10n` - `v0.6.1`

 - **FIX**(contracts): import flutter_localizations with a prefix, so that the root still compiles after dart fix of Flutter 3.50 ([#328](https://github.com/saymyframe/smf_flutter_cli/issues/328)). ([4a851e22](https://github.com/saymyframe/smf_flutter_cli/commit/4a851e22cbcc4047b2a36b2a84ffb3e02eefbfe0))

#### `smf_pipeline` - `v0.8.1`

 - **FIX**(pipeline): clean up the imports after the full dart fix, once the app has the packages that the fix added ([#330](https://github.com/saymyframe/smf_flutter_cli/issues/330)). ([cb879738](https://github.com/saymyframe/smf_flutter_cli/commit/cb8797389906ca7b19ec0cc66f0516ef6da4e34c))
 - **FIX**(flutter_core): build for Android with Gradle 9.3.1 and the Android Gradle plugin 9.1.1, which Flutter 3.50 asks for at least ([#329](https://github.com/saymyframe/smf_flutter_cli/issues/329)). ([b4252617](https://github.com/saymyframe/smf_flutter_cli/commit/b42526172d6474a16476aa202d1de9be6fc8dd4e))
 - **FIX**(contracts): import flutter_localizations with a prefix, so that the root still compiles after dart fix of Flutter 3.50 ([#328](https://github.com/saymyframe/smf_flutter_cli/issues/328)). ([4a851e22](https://github.com/saymyframe/smf_flutter_cli/commit/4a851e22cbcc4047b2a36b2a84ffb3e02eefbfe0))


## 2026-11-02

### Changes

---

Packages with breaking changes:

 - [`smf_launcher_icons` - `v0.8.0`](#smf_launcher_icons---v080)
 - [`smf_native_splash` - `v0.8.0`](#smf_native_splash---v080)
 - [`smf_apple_sign_in` - `v0.7.0`](#smf_apple_sign_in---v070)
 - [`smf_contracts` - `v0.8.0`](#smf_contracts---v080)
 - [`smf_firebase_analytics` - `v0.5.0`](#smf_firebase_analytics---v050)
 - [`smf_firebase_auth` - `v0.7.0`](#smf_firebase_auth---v070)
 - [`smf_firebase_core` - `v0.5.0`](#smf_firebase_core---v050)
 - [`smf_firebase_crashlytics` - `v0.5.0`](#smf_firebase_crashlytics---v050)
 - [`smf_firebase_messaging` - `v0.7.0`](#smf_firebase_messaging---v070)
 - [`smf_flutter_cli` - `v0.8.0`](#smf_flutter_cli---v080)
 - [`smf_flutter_core` - `v0.7.0`](#smf_flutter_core---v070)
 - [`smf_gen_l10n` - `v0.6.0`](#smf_gen_l10n---v060)
 - [`smf_google_sign_in` - `v0.7.0`](#smf_google_sign_in---v070)
 - [`smf_pipeline` - `v0.8.0`](#smf_pipeline---v080)
 - [`smf_sign_in` - `v0.7.0`](#smf_sign_in---v070)

Packages with other changes:

 - [`smf_dio` - `v0.8.0`](#smf_dio---v080)
 - [`smf_github_actions` - `v0.8.0`](#smf_github_actions---v080)
 - [`smf_dart_define` - `v0.7.1`](#smf_dart_define---v071)
 - [`smf_event_bus` - `v0.3.5`](#smf_event_bus---v035)
 - [`smf_home_flutter` - `v0.5.2`](#smf_home_flutter---v052)
 - [`smf_bloc` - `v0.3.5`](#smf_bloc---v035)
 - [`smf_bottom_tabs` - `v0.4.4`](#smf_bottom_tabs---v044)
 - [`smf_get_it` - `v0.4.4`](#smf_get_it---v044)
 - [`smf_go_router` - `v0.6.2`](#smf_go_router---v062)
 - [`smf_local_notifications` - `v0.6.2`](#smf_local_notifications---v062)
 - [`smf_material_theme` - `v0.4.4`](#smf_material_theme---v044)
 - [`smf_onboarding` - `v0.6.1`](#smf_onboarding---v061)
 - [`smf_paywall` - `v0.7.1`](#smf_paywall---v071)
 - [`smf_revenuecat` - `v0.7.1`](#smf_revenuecat---v071)
 - [`smf_riverpod` - `v0.3.5`](#smf_riverpod---v035)
 - [`smf_settings` - `v0.4.4`](#smf_settings---v044)
 - [`smf_shared_preferences` - `v0.4.5`](#smf_shared_preferences---v045)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `smf_bloc` - `v0.3.5`
 - `smf_bottom_tabs` - `v0.4.4`
 - `smf_get_it` - `v0.4.4`
 - `smf_go_router` - `v0.6.2`
 - `smf_local_notifications` - `v0.6.2`
 - `smf_material_theme` - `v0.4.4`
 - `smf_onboarding` - `v0.6.1`
 - `smf_paywall` - `v0.7.1`
 - `smf_revenuecat` - `v0.7.1`
 - `smf_riverpod` - `v0.3.5`
 - `smf_settings` - `v0.4.4`
 - `smf_shared_preferences` - `v0.4.5`

---

#### `smf_launcher_icons` - `v0.8.0`

 - **FEAT**(cli): offer the modules in their order, and run the commands of the CI of an app in CI ([#309](https://github.com/saymyframe/smf_flutter_cli/issues/309)). ([706b83e5](https://github.com/saymyframe/smf_flutter_cli/commit/706b83e534e1bbaafea0d33e01039e31df3d9d9a))
 - **FEAT**(launcher_icons): the app icon with flutter_launcher_icons ([#301](https://github.com/saymyframe/smf_flutter_cli/issues/301)). ([d58bcf55](https://github.com/saymyframe/smf_flutter_cli/commit/d58bcf5532eeaa3d18c6b6d9fd2ed265b0399f2c))
 - **BREAKING** **FEAT**(contracts): remove the hosts of a step ([#305](https://github.com/saymyframe/smf_flutter_cli/issues/305)). ([057d76d0](https://github.com/saymyframe/smf_flutter_cli/commit/057d76d043d82eb72d3917d678b5f8387e0bd9c3))

#### `smf_native_splash` - `v0.8.0`

 - **FEAT**(cli): offer the modules in their order, and run the commands of the CI of an app in CI ([#309](https://github.com/saymyframe/smf_flutter_cli/issues/309)). ([706b83e5](https://github.com/saymyframe/smf_flutter_cli/commit/706b83e534e1bbaafea0d33e01039e31df3d9d9a))
 - **FEAT**(native_splash): the splash screen with flutter_native_splash ([#299](https://github.com/saymyframe/smf_flutter_cli/issues/299)). ([b168e074](https://github.com/saymyframe/smf_flutter_cli/commit/b168e074763c65bef82517ee3c9e4809f02e12ad))
 - **BREAKING** **FEAT**(contracts): remove the hosts of a step ([#305](https://github.com/saymyframe/smf_flutter_cli/issues/305)). ([057d76d0](https://github.com/saymyframe/smf_flutter_cli/commit/057d76d043d82eb72d3917d678b5f8387e0bd9c3))

#### `smf_apple_sign_in` - `v0.7.0`

 - **BREAKING** **FEAT**(contracts): give the session of the app the token of the user ([#293](https://github.com/saymyframe/smf_flutter_cli/issues/293)). ([4703346e](https://github.com/saymyframe/smf_flutter_cli/commit/4703346e3b980629f7a985454f835f9efe341819))

#### `smf_contracts` - `v0.8.0`

 - **REFACTOR**(contracts): split the checks of the flavors and of the CI pipeline into smaller functions. ([4fe62e2f](https://github.com/saymyframe/smf_flutter_cli/commit/4fe62e2f46248e59ce27cf2b75bb57e8d68302a5))
 - **FEAT**(contracts): let a module be selected by default in a run in a terminal, and offer home so ([#310](https://github.com/saymyframe/smf_flutter_cli/issues/310)). ([3eacd80d](https://github.com/saymyframe/smf_flutter_cli/commit/3eacd80def0cec6d0c1f8af25b2ac64969bca0b0))
 - **FEAT**(dio): provide the REST role with dio ([#308](https://github.com/saymyframe/smf_flutter_cli/issues/308)). ([1e1ae336](https://github.com/saymyframe/smf_flutter_cli/commit/1e1ae33682f31abf01d6e2e57957624e89220041))
 - **FEAT**(contracts): add the REST role, whose guarantees hold with every provider ([#300](https://github.com/saymyframe/smf_flutter_cli/issues/300)). ([06ed33d0](https://github.com/saymyframe/smf_flutter_cli/commit/06ed33d02d6e6aaa71abdf87eab4418377ff071b))
 - **FEAT**(contracts): the app icon and splash roles ([#292](https://github.com/saymyframe/smf_flutter_cli/issues/292)). ([6a1384ac](https://github.com/saymyframe/smf_flutter_cli/commit/6a1384aca95792e5d6db0e7ba904bc86d3800a28))
 - **FEAT**(contracts): the CI role ([#291](https://github.com/saymyframe/smf_flutter_cli/issues/291)). ([235978de](https://github.com/saymyframe/smf_flutter_cli/commit/235978de06bb8101bc402b0f9cf797f17588dc90))
 - **FEAT**(contracts): let the template of a role give the env role a key of its own ([#288](https://github.com/saymyframe/smf_flutter_cli/issues/288)). ([3f30d639](https://github.com/saymyframe/smf_flutter_cli/commit/3f30d639616c841b200c35e12331755dd8775b2a))
 - **FEAT**(contracts): run configurations for each flavor from the env role ([#287](https://github.com/saymyframe/smf_flutter_cli/issues/287)). ([3d971715](https://github.com/saymyframe/smf_flutter_cli/commit/3d9717154f273600e3ca6cafccb76a4c5c1ba53f))
 - **FEAT**(contracts): a default flavor in the flutter section of the pubspec ([#284](https://github.com/saymyframe/smf_flutter_cli/issues/284)). ([0fdf1895](https://github.com/saymyframe/smf_flutter_cli/commit/0fdf18952f439715216f75440b4e9a99c810ba6c))
 - **BREAKING** **FEAT**(contracts): remove the hosts of a step ([#305](https://github.com/saymyframe/smf_flutter_cli/issues/305)). ([057d76d0](https://github.com/saymyframe/smf_flutter_cli/commit/057d76d043d82eb72d3917d678b5f8387e0bd9c3))
 - **BREAKING** **FEAT**(contracts): give the session of the app the token of the user ([#293](https://github.com/saymyframe/smf_flutter_cli/issues/293)). ([4703346e](https://github.com/saymyframe/smf_flutter_cli/commit/4703346e3b980629f7a985454f835f9efe341819))
 - **BREAKING** **FEAT**(contracts): hold every provider of the app entry to the flavors of the role ([#289](https://github.com/saymyframe/smf_flutter_cli/issues/289)). ([b54cea70](https://github.com/saymyframe/smf_flutter_cli/commit/b54cea7017587c9acaa5881ea09cf32baeea4468))
 - **BREAKING** **FEAT**(flutter_core): three native flavors in every app ([#286](https://github.com/saymyframe/smf_flutter_cli/issues/286)). ([0294ab7a](https://github.com/saymyframe/smf_flutter_cli/commit/0294ab7a78fe4f26ec3b238fe91bb4efd28aec4b))

#### `smf_firebase_analytics` - `v0.5.0`

 - **DOCS**(firebase_messaging,firebase_analytics): say what repeats for each project ([#304](https://github.com/saymyframe/smf_flutter_cli/issues/304)). ([76a27328](https://github.com/saymyframe/smf_flutter_cli/commit/76a27328c1380b6c03783f923333c66a941c23a1))
 - **BREAKING** **FEAT**(firebase_core): configure Firebase for each flavor ([#297](https://github.com/saymyframe/smf_flutter_cli/issues/297)). ([f08f2a15](https://github.com/saymyframe/smf_flutter_cli/commit/f08f2a15522ee292462c3bfb7c5bec24bb9794a8))

#### `smf_firebase_auth` - `v0.7.0`

 - **FIX**(firebase_auth): name the script and the several projects ([#303](https://github.com/saymyframe/smf_flutter_cli/issues/303)). ([574808d7](https://github.com/saymyframe/smf_flutter_cli/commit/574808d7e252e3f116a7e85655b09c36ad3138a0))
 - **FEAT**(native_splash): the splash screen with flutter_native_splash ([#299](https://github.com/saymyframe/smf_flutter_cli/issues/299)). ([b168e074](https://github.com/saymyframe/smf_flutter_cli/commit/b168e074763c65bef82517ee3c9e4809f02e12ad))
 - **DOCS**(cli): describe flavors and the app icon in the READMEs, and what holds for the default mark ([#311](https://github.com/saymyframe/smf_flutter_cli/issues/311)). ([be105aae](https://github.com/saymyframe/smf_flutter_cli/commit/be105aae497e0e2c9aaf0d2ef1de8adb99d1fa7b))
 - **BREAKING** **FEAT**(contracts): remove the hosts of a step ([#305](https://github.com/saymyframe/smf_flutter_cli/issues/305)). ([057d76d0](https://github.com/saymyframe/smf_flutter_cli/commit/057d76d043d82eb72d3917d678b5f8387e0bd9c3))
 - **BREAKING** **FEAT**(firebase_core): configure Firebase for each flavor ([#297](https://github.com/saymyframe/smf_flutter_cli/issues/297)). ([f08f2a15](https://github.com/saymyframe/smf_flutter_cli/commit/f08f2a15522ee292462c3bfb7c5bec24bb9794a8))
 - **BREAKING** **FEAT**(contracts): give the session of the app the token of the user ([#293](https://github.com/saymyframe/smf_flutter_cli/issues/293)). ([4703346e](https://github.com/saymyframe/smf_flutter_cli/commit/4703346e3b980629f7a985454f835f9efe341819))
 - **BREAKING** **FEAT**(flutter_core): three native flavors in every app ([#286](https://github.com/saymyframe/smf_flutter_cli/issues/286)). ([0294ab7a](https://github.com/saymyframe/smf_flutter_cli/commit/0294ab7a78fe4f26ec3b238fe91bb4efd28aec4b))

#### `smf_firebase_core` - `v0.5.0`

 - **BREAKING** **FEAT**(firebase_core): configure Firebase for each flavor ([#297](https://github.com/saymyframe/smf_flutter_cli/issues/297)). ([f08f2a15](https://github.com/saymyframe/smf_flutter_cli/commit/f08f2a15522ee292462c3bfb7c5bec24bb9794a8))
 - **BREAKING** **FEAT**(flutter_core): three native flavors in every app ([#286](https://github.com/saymyframe/smf_flutter_cli/issues/286)). ([0294ab7a](https://github.com/saymyframe/smf_flutter_cli/commit/0294ab7a78fe4f26ec3b238fe91bb4efd28aec4b))

#### `smf_firebase_crashlytics` - `v0.5.0`

 - **FIX**(firebase_crashlytics): keep the build phase working after each configured flavor ([#302](https://github.com/saymyframe/smf_flutter_cli/issues/302)). ([1a6886b7](https://github.com/saymyframe/smf_flutter_cli/commit/1a6886b7a4ed3eea748cb3b67307d473cb264d5c))
 - **BREAKING** **FEAT**(firebase_core): configure Firebase for each flavor ([#297](https://github.com/saymyframe/smf_flutter_cli/issues/297)). ([f08f2a15](https://github.com/saymyframe/smf_flutter_cli/commit/f08f2a15522ee292462c3bfb7c5bec24bb9794a8))

#### `smf_firebase_messaging` - `v0.7.0`

 - **DOCS**(firebase_messaging,firebase_analytics): say what repeats for each project ([#304](https://github.com/saymyframe/smf_flutter_cli/issues/304)). ([76a27328](https://github.com/saymyframe/smf_flutter_cli/commit/76a27328c1380b6c03783f923333c66a941c23a1))
 - **BREAKING** **FEAT**(firebase_core): configure Firebase for each flavor ([#297](https://github.com/saymyframe/smf_flutter_cli/issues/297)). ([f08f2a15](https://github.com/saymyframe/smf_flutter_cli/commit/f08f2a15522ee292462c3bfb7c5bec24bb9794a8))

#### `smf_flutter_cli` - `v0.8.0`

 - **FIX**(github_actions): name the build job without an expression ([#312](https://github.com/saymyframe/smf_flutter_cli/issues/312)). ([1b8d9d57](https://github.com/saymyframe/smf_flutter_cli/commit/1b8d9d57ca1354705b31fd63ae4d5676f72463a4))
 - **FIX**(firebase_crashlytics): keep the build phase working after each configured flavor ([#302](https://github.com/saymyframe/smf_flutter_cli/issues/302)). ([1a6886b7](https://github.com/saymyframe/smf_flutter_cli/commit/1a6886b7a4ed3eea748cb3b67307d473cb264d5c))
 - **FIX**(firebase_auth): name the script and the several projects ([#303](https://github.com/saymyframe/smf_flutter_cli/issues/303)). ([574808d7](https://github.com/saymyframe/smf_flutter_cli/commit/574808d7e252e3f116a7e85655b09c36ad3138a0))
 - **FEAT**(contracts): let a module be selected by default in a run in a terminal, and offer home so ([#310](https://github.com/saymyframe/smf_flutter_cli/issues/310)). ([3eacd80d](https://github.com/saymyframe/smf_flutter_cli/commit/3eacd80def0cec6d0c1f8af25b2ac64969bca0b0))
 - **FEAT**(cli): offer the modules in their order, and run the commands of the CI of an app in CI ([#309](https://github.com/saymyframe/smf_flutter_cli/issues/309)). ([706b83e5](https://github.com/saymyframe/smf_flutter_cli/commit/706b83e534e1bbaafea0d33e01039e31df3d9d9a))
 - **FEAT**(dio): provide the REST role with dio ([#308](https://github.com/saymyframe/smf_flutter_cli/issues/308)). ([1e1ae336](https://github.com/saymyframe/smf_flutter_cli/commit/1e1ae33682f31abf01d6e2e57957624e89220041))
 - **FEAT**(launcher_icons): the app icon with flutter_launcher_icons ([#301](https://github.com/saymyframe/smf_flutter_cli/issues/301)). ([d58bcf55](https://github.com/saymyframe/smf_flutter_cli/commit/d58bcf5532eeaa3d18c6b6d9fd2ed265b0399f2c))
 - **FEAT**(native_splash): the splash screen with flutter_native_splash ([#299](https://github.com/saymyframe/smf_flutter_cli/issues/299)). ([b168e074](https://github.com/saymyframe/smf_flutter_cli/commit/b168e074763c65bef82517ee3c9e4809f02e12ad))
 - **FEAT**(github_actions): CI on GitHub Actions ([#294](https://github.com/saymyframe/smf_flutter_cli/issues/294)). ([439843f0](https://github.com/saymyframe/smf_flutter_cli/commit/439843f0a1903505af654292a137c94d03a75566))
 - **FEAT**(contracts): the CI role ([#291](https://github.com/saymyframe/smf_flutter_cli/issues/291)). ([235978de](https://github.com/saymyframe/smf_flutter_cli/commit/235978de06bb8101bc402b0f9cf797f17588dc90))
 - **FEAT**(contracts): let the template of a role give the env role a key of its own ([#288](https://github.com/saymyframe/smf_flutter_cli/issues/288)). ([3f30d639](https://github.com/saymyframe/smf_flutter_cli/commit/3f30d639616c841b200c35e12331755dd8775b2a))
 - **FEAT**(contracts): run configurations for each flavor from the env role ([#287](https://github.com/saymyframe/smf_flutter_cli/issues/287)). ([3d971715](https://github.com/saymyframe/smf_flutter_cli/commit/3d9717154f273600e3ca6cafccb76a4c5c1ba53f))
 - **DOCS**(cli): show the recording and the screenshots of 0.8 ([#314](https://github.com/saymyframe/smf_flutter_cli/issues/314)). ([52d3c98d](https://github.com/saymyframe/smf_flutter_cli/commit/52d3c98dca17d9cf1b5c82fb512b01c2d6c6ac7b))
 - **DOCS**(cli): describe flavors and the app icon in the READMEs, and what holds for the default mark ([#311](https://github.com/saymyframe/smf_flutter_cli/issues/311)). ([be105aae](https://github.com/saymyframe/smf_flutter_cli/commit/be105aae497e0e2c9aaf0d2ef1de8adb99d1fa7b))
 - **DOCS**(github_actions): tell what a private repository on the Free plan does with environments ([#313](https://github.com/saymyframe/smf_flutter_cli/issues/313)). ([b96b307a](https://github.com/saymyframe/smf_flutter_cli/commit/b96b307adecd76dd37e088f4ebdbe5e6ede4efde))
 - **DOCS**(firebase_messaging,firebase_analytics): say what repeats for each project ([#304](https://github.com/saymyframe/smf_flutter_cli/issues/304)). ([76a27328](https://github.com/saymyframe/smf_flutter_cli/commit/76a27328c1380b6c03783f923333c66a941c23a1))
 - **BREAKING** **REFACTOR**(cli): take the app that tests go into as one parameter, and drop the role options of runMatrix that no caller gives. ([b95bd55a](https://github.com/saymyframe/smf_flutter_cli/commit/b95bd55a14edb605135b2b3a2218a343e4af5454))
 - **BREAKING** **FEAT**(firebase_core): configure Firebase for each flavor ([#297](https://github.com/saymyframe/smf_flutter_cli/issues/297)). ([f08f2a15](https://github.com/saymyframe/smf_flutter_cli/commit/f08f2a15522ee292462c3bfb7c5bec24bb9794a8))
 - **BREAKING** **FEAT**(contracts): give the session of the app the token of the user ([#293](https://github.com/saymyframe/smf_flutter_cli/issues/293)). ([4703346e](https://github.com/saymyframe/smf_flutter_cli/commit/4703346e3b980629f7a985454f835f9efe341819))
 - **BREAKING** **FEAT**(flutter_core): three native flavors in every app ([#286](https://github.com/saymyframe/smf_flutter_cli/issues/286)). ([0294ab7a](https://github.com/saymyframe/smf_flutter_cli/commit/0294ab7a78fe4f26ec3b238fe91bb4efd28aec4b))

#### `smf_flutter_core` - `v0.7.0`

 - **DOCS**(cli): describe flavors and the app icon in the READMEs, and what holds for the default mark ([#311](https://github.com/saymyframe/smf_flutter_cli/issues/311)). ([be105aae](https://github.com/saymyframe/smf_flutter_cli/commit/be105aae497e0e2c9aaf0d2ef1de8adb99d1fa7b))
 - **BREAKING** **FEAT**(contracts): hold every provider of the app entry to the flavors of the role ([#289](https://github.com/saymyframe/smf_flutter_cli/issues/289)). ([b54cea70](https://github.com/saymyframe/smf_flutter_cli/commit/b54cea7017587c9acaa5881ea09cf32baeea4468))
 - **BREAKING** **FEAT**(flutter_core): three native flavors in every app ([#286](https://github.com/saymyframe/smf_flutter_cli/issues/286)). ([0294ab7a](https://github.com/saymyframe/smf_flutter_cli/commit/0294ab7a78fe4f26ec3b238fe91bb4efd28aec4b))

#### `smf_gen_l10n` - `v0.6.0`

 - **BREAKING** **FEAT**(flutter_core): three native flavors in every app ([#286](https://github.com/saymyframe/smf_flutter_cli/issues/286)). ([0294ab7a](https://github.com/saymyframe/smf_flutter_cli/commit/0294ab7a78fe4f26ec3b238fe91bb4efd28aec4b))

#### `smf_google_sign_in` - `v0.7.0`

 - **BREAKING** **FEAT**(contracts): give the session of the app the token of the user ([#293](https://github.com/saymyframe/smf_flutter_cli/issues/293)). ([4703346e](https://github.com/saymyframe/smf_flutter_cli/commit/4703346e3b980629f7a985454f835f9efe341819))

#### `smf_pipeline` - `v0.8.0`

 - **FIX**(pipeline): try again to delete the files of the Flutter tools that a process still writes to ([#315](https://github.com/saymyframe/smf_flutter_cli/issues/315)). ([075c0925](https://github.com/saymyframe/smf_flutter_cli/commit/075c09256590e9e0fd2f64c152eb496918d786b8))
 - **FIX**(firebase_crashlytics): keep the build phase working after each configured flavor ([#302](https://github.com/saymyframe/smf_flutter_cli/issues/302)). ([1a6886b7](https://github.com/saymyframe/smf_flutter_cli/commit/1a6886b7a4ed3eea748cb3b67307d473cb264d5c))
 - **FIX**(firebase_auth): name the script and the several projects ([#303](https://github.com/saymyframe/smf_flutter_cli/issues/303)). ([574808d7](https://github.com/saymyframe/smf_flutter_cli/commit/574808d7e252e3f116a7e85655b09c36ad3138a0))
 - **FEAT**(contracts): let a module be selected by default in a run in a terminal, and offer home so ([#310](https://github.com/saymyframe/smf_flutter_cli/issues/310)). ([3eacd80d](https://github.com/saymyframe/smf_flutter_cli/commit/3eacd80def0cec6d0c1f8af25b2ac64969bca0b0))
 - **FEAT**(dio): provide the REST role with dio ([#308](https://github.com/saymyframe/smf_flutter_cli/issues/308)). ([1e1ae336](https://github.com/saymyframe/smf_flutter_cli/commit/1e1ae33682f31abf01d6e2e57957624e89220041))
 - **FEAT**(launcher_icons): the app icon with flutter_launcher_icons ([#301](https://github.com/saymyframe/smf_flutter_cli/issues/301)). ([d58bcf55](https://github.com/saymyframe/smf_flutter_cli/commit/d58bcf5532eeaa3d18c6b6d9fd2ed265b0399f2c))
 - **FEAT**(native_splash): the splash screen with flutter_native_splash ([#299](https://github.com/saymyframe/smf_flutter_cli/issues/299)). ([b168e074](https://github.com/saymyframe/smf_flutter_cli/commit/b168e074763c65bef82517ee3c9e4809f02e12ad))
 - **FEAT**(contracts): the app icon and splash roles ([#292](https://github.com/saymyframe/smf_flutter_cli/issues/292)). ([6a1384ac](https://github.com/saymyframe/smf_flutter_cli/commit/6a1384aca95792e5d6db0e7ba904bc86d3800a28))
 - **FEAT**(contracts): the CI role ([#291](https://github.com/saymyframe/smf_flutter_cli/issues/291)). ([235978de](https://github.com/saymyframe/smf_flutter_cli/commit/235978de06bb8101bc402b0f9cf797f17588dc90))
 - **FEAT**(contracts): let the template of a role give the env role a key of its own ([#288](https://github.com/saymyframe/smf_flutter_cli/issues/288)). ([3f30d639](https://github.com/saymyframe/smf_flutter_cli/commit/3f30d639616c841b200c35e12331755dd8775b2a))
 - **FEAT**(contracts): run configurations for each flavor from the env role ([#287](https://github.com/saymyframe/smf_flutter_cli/issues/287)). ([3d971715](https://github.com/saymyframe/smf_flutter_cli/commit/3d9717154f273600e3ca6cafccb76a4c5c1ba53f))
 - **FEAT**(contracts): a default flavor in the flutter section of the pubspec ([#284](https://github.com/saymyframe/smf_flutter_cli/issues/284)). ([0fdf1895](https://github.com/saymyframe/smf_flutter_cli/commit/0fdf18952f439715216f75440b4e9a99c810ba6c))
 - **DOCS**(cli): describe flavors and the app icon in the READMEs, and what holds for the default mark ([#311](https://github.com/saymyframe/smf_flutter_cli/issues/311)). ([be105aae](https://github.com/saymyframe/smf_flutter_cli/commit/be105aae497e0e2c9aaf0d2ef1de8adb99d1fa7b))
 - **DOCS**(firebase_messaging,firebase_analytics): say what repeats for each project ([#304](https://github.com/saymyframe/smf_flutter_cli/issues/304)). ([76a27328](https://github.com/saymyframe/smf_flutter_cli/commit/76a27328c1380b6c03783f923333c66a941c23a1))
 - **BREAKING** **FEAT**(contracts): remove the hosts of a step ([#305](https://github.com/saymyframe/smf_flutter_cli/issues/305)). ([057d76d0](https://github.com/saymyframe/smf_flutter_cli/commit/057d76d043d82eb72d3917d678b5f8387e0bd9c3))
 - **BREAKING** **FEAT**(firebase_core): configure Firebase for each flavor ([#297](https://github.com/saymyframe/smf_flutter_cli/issues/297)). ([f08f2a15](https://github.com/saymyframe/smf_flutter_cli/commit/f08f2a15522ee292462c3bfb7c5bec24bb9794a8))
 - **BREAKING** **FEAT**(contracts): give the session of the app the token of the user ([#293](https://github.com/saymyframe/smf_flutter_cli/issues/293)). ([4703346e](https://github.com/saymyframe/smf_flutter_cli/commit/4703346e3b980629f7a985454f835f9efe341819))
 - **BREAKING** **FEAT**(contracts): hold every provider of the app entry to the flavors of the role ([#289](https://github.com/saymyframe/smf_flutter_cli/issues/289)). ([b54cea70](https://github.com/saymyframe/smf_flutter_cli/commit/b54cea7017587c9acaa5881ea09cf32baeea4468))
 - **BREAKING** **FEAT**(flutter_core): three native flavors in every app ([#286](https://github.com/saymyframe/smf_flutter_cli/issues/286)). ([0294ab7a](https://github.com/saymyframe/smf_flutter_cli/commit/0294ab7a78fe4f26ec3b238fe91bb4efd28aec4b))

#### `smf_sign_in` - `v0.7.0`

 - **BREAKING** **FEAT**(contracts): give the session of the app the token of the user ([#293](https://github.com/saymyframe/smf_flutter_cli/issues/293)). ([4703346e](https://github.com/saymyframe/smf_flutter_cli/commit/4703346e3b980629f7a985454f835f9efe341819))

#### `smf_dio` - `v0.8.0`

 - **FEAT**(cli): offer the modules in their order, and run the commands of the CI of an app in CI ([#309](https://github.com/saymyframe/smf_flutter_cli/issues/309)). ([706b83e5](https://github.com/saymyframe/smf_flutter_cli/commit/706b83e534e1bbaafea0d33e01039e31df3d9d9a))
 - **FEAT**(dio): provide the REST role with dio ([#308](https://github.com/saymyframe/smf_flutter_cli/issues/308)). ([1e1ae336](https://github.com/saymyframe/smf_flutter_cli/commit/1e1ae33682f31abf01d6e2e57957624e89220041))

#### `smf_github_actions` - `v0.8.0`

 - **FIX**(github_actions): name the build job without an expression ([#312](https://github.com/saymyframe/smf_flutter_cli/issues/312)). ([1b8d9d57](https://github.com/saymyframe/smf_flutter_cli/commit/1b8d9d57ca1354705b31fd63ae4d5676f72463a4))
 - **FEAT**(github_actions): CI on GitHub Actions ([#294](https://github.com/saymyframe/smf_flutter_cli/issues/294)). ([439843f0](https://github.com/saymyframe/smf_flutter_cli/commit/439843f0a1903505af654292a137c94d03a75566))
 - **DOCS**(github_actions): tell what a private repository on the Free plan does with environments ([#313](https://github.com/saymyframe/smf_flutter_cli/issues/313)). ([b96b307a](https://github.com/saymyframe/smf_flutter_cli/commit/b96b307adecd76dd37e088f4ebdbe5e6ede4efde))

#### `smf_dart_define` - `v0.7.1`

 - **FEAT**(contracts): add the REST role, whose guarantees hold with every provider ([#300](https://github.com/saymyframe/smf_flutter_cli/issues/300)). ([06ed33d0](https://github.com/saymyframe/smf_flutter_cli/commit/06ed33d02d6e6aaa71abdf87eab4418377ff071b))
 - **FEAT**(contracts): run configurations for each flavor from the env role ([#287](https://github.com/saymyframe/smf_flutter_cli/issues/287)). ([3d971715](https://github.com/saymyframe/smf_flutter_cli/commit/3d9717154f273600e3ca6cafccb76a4c5c1ba53f))

#### `smf_event_bus` - `v0.3.5`

 - **FEAT**(cli): offer the modules in their order, and run the commands of the CI of an app in CI ([#309](https://github.com/saymyframe/smf_flutter_cli/issues/309)). ([706b83e5](https://github.com/saymyframe/smf_flutter_cli/commit/706b83e534e1bbaafea0d33e01039e31df3d9d9a))

#### `smf_home_flutter` - `v0.5.2`

 - **FEAT**(contracts): let a module be selected by default in a run in a terminal, and offer home so ([#310](https://github.com/saymyframe/smf_flutter_cli/issues/310)). ([3eacd80d](https://github.com/saymyframe/smf_flutter_cli/commit/3eacd80def0cec6d0c1f8af25b2ac64969bca0b0))


## 2026-10-29

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`smf_flutter_cli` - `v0.7.1`](#smf_flutter_cli---v071)
 - [`smf_google_sign_in` - `v0.6.2`](#smf_google_sign_in---v062)
 - [`smf_pipeline` - `v0.7.1`](#smf_pipeline---v071)

---

#### `smf_flutter_cli` - `v0.7.1`

 - **FIX**(google_sign_in): fail with notConfigured when Android answers an unknown key as a cancel ([#281](https://github.com/saymyframe/smf_flutter_cli/issues/281)). ([4fcd71fa](https://github.com/saymyframe/smf_flutter_cli/commit/4fcd71fab131b780d47ab1f8c7e3864f83a76d32))

#### `smf_google_sign_in` - `v0.6.2`

 - **FIX**(google_sign_in): fail with notConfigured when Android answers an unknown key as a cancel ([#281](https://github.com/saymyframe/smf_flutter_cli/issues/281)). ([4fcd71fa](https://github.com/saymyframe/smf_flutter_cli/commit/4fcd71fab131b780d47ab1f8c7e3864f83a76d32))

#### `smf_pipeline` - `v0.7.1`

 - **FIX**(google_sign_in): fail with notConfigured when Android answers an unknown key as a cancel ([#281](https://github.com/saymyframe/smf_flutter_cli/issues/281)). ([4fcd71fa](https://github.com/saymyframe/smf_flutter_cli/commit/4fcd71fab131b780d47ab1f8c7e3864f83a76d32))


## 2026-10-27

### Changes

---

Packages with breaking changes:

 - [`smf_contracts` - `v0.7.0`](#smf_contracts---v070)
 - [`smf_flutter_cli` - `v0.7.0`](#smf_flutter_cli---v070)
 - [`smf_flutter_core` - `v0.6.0`](#smf_flutter_core---v060)
 - [`smf_onboarding` - `v0.6.0`](#smf_onboarding---v060)
 - [`smf_pipeline` - `v0.7.0`](#smf_pipeline---v070)

Packages with other changes:

 - [`smf_dart_define` - `v0.7.0`](#smf_dart_define---v070)
 - [`smf_paywall` - `v0.7.0`](#smf_paywall---v070)
 - [`smf_revenuecat` - `v0.7.0`](#smf_revenuecat---v070)
 - [`smf_firebase_analytics` - `v0.4.3`](#smf_firebase_analytics---v043)
 - [`smf_google_sign_in` - `v0.6.1`](#smf_google_sign_in---v061)
 - [`smf_settings` - `v0.4.3`](#smf_settings---v043)
 - [`smf_shared_preferences` - `v0.4.4`](#smf_shared_preferences---v044)
 - [`smf_sign_in` - `v0.6.1`](#smf_sign_in---v061)
 - [`smf_apple_sign_in` - `v0.6.1`](#smf_apple_sign_in---v061)
 - [`smf_bloc` - `v0.3.4`](#smf_bloc---v034)
 - [`smf_bottom_tabs` - `v0.4.3`](#smf_bottom_tabs---v043)
 - [`smf_event_bus` - `v0.3.4`](#smf_event_bus---v034)
 - [`smf_firebase_auth` - `v0.6.1`](#smf_firebase_auth---v061)
 - [`smf_firebase_core` - `v0.4.3`](#smf_firebase_core---v043)
 - [`smf_firebase_crashlytics` - `v0.4.3`](#smf_firebase_crashlytics---v043)
 - [`smf_firebase_messaging` - `v0.6.1`](#smf_firebase_messaging---v061)
 - [`smf_gen_l10n` - `v0.5.1`](#smf_gen_l10n---v051)
 - [`smf_get_it` - `v0.4.3`](#smf_get_it---v043)
 - [`smf_go_router` - `v0.6.1`](#smf_go_router---v061)
 - [`smf_home_flutter` - `v0.5.1`](#smf_home_flutter---v051)
 - [`smf_local_notifications` - `v0.6.1`](#smf_local_notifications---v061)
 - [`smf_material_theme` - `v0.4.3`](#smf_material_theme---v043)
 - [`smf_riverpod` - `v0.3.4`](#smf_riverpod---v034)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `smf_apple_sign_in` - `v0.6.1`
 - `smf_bloc` - `v0.3.4`
 - `smf_bottom_tabs` - `v0.4.3`
 - `smf_event_bus` - `v0.3.4`
 - `smf_firebase_auth` - `v0.6.1`
 - `smf_firebase_core` - `v0.4.3`
 - `smf_firebase_crashlytics` - `v0.4.3`
 - `smf_firebase_messaging` - `v0.6.1`
 - `smf_gen_l10n` - `v0.5.1`
 - `smf_get_it` - `v0.4.3`
 - `smf_go_router` - `v0.6.1`
 - `smf_home_flutter` - `v0.5.1`
 - `smf_local_notifications` - `v0.6.1`
 - `smf_material_theme` - `v0.4.3`
 - `smf_riverpod` - `v0.3.4`

---

#### `smf_contracts` - `v0.7.0`

 - **REFACTOR**(contracts): split the check of the reads of the values of the app that SonarCloud finds too complex. ([dc69854c](https://github.com/saymyframe/smf_flutter_cli/commit/dc69854ceced397417f5919030c76d633946ffe1))
 - **REFACTOR**(contracts): split the checks of the onboarding steps that SonarCloud finds too complex ([#251](https://github.com/saymyframe/smf_flutter_cli/issues/251)). ([7ec11898](https://github.com/saymyframe/smf_flutter_cli/commit/7ec11898e1644e28c086ef31ed554ccfd15de584))
 - **REFACTOR**(contracts,pipeline,cli,sign_in): split the functions that SonarCloud finds too complex ([#240](https://github.com/saymyframe/smf_flutter_cli/issues/240)). ([7055060d](https://github.com/saymyframe/smf_flutter_cli/commit/7055060df967273c99faa10f381fcca99b19955b))
 - **FIX**(contracts): call the env role the env role in messages, not the values in .env role ([#277](https://github.com/saymyframe/smf_flutter_cli/issues/277)). ([90d58df8](https://github.com/saymyframe/smf_flutter_cli/commit/90d58df8d407de3a6058e7b2b9c39c293fc94ec9))
 - **FIX**(contracts): let a call made before the first start of a controller wait in its own zone ([#257](https://github.com/saymyframe/smf_flutter_cli/issues/257)). ([994cb3a6](https://github.com/saymyframe/smf_flutter_cli/commit/994cb3a6c670a6c0219aa9e6e5c91605c1325c87))
 - **FEAT**(contracts): add the env role ([#250](https://github.com/saymyframe/smf_flutter_cli/issues/250)). ([ade87c6f](https://github.com/saymyframe/smf_flutter_cli/commit/ade87c6fca5892aefd80e7a2677ce2b4ee36ef1e))
 - **FEAT**(contracts): add the purchases role, which sells premium access through one provider ([#245](https://github.com/saymyframe/smf_flutter_cli/issues/245)). ([745cd159](https://github.com/saymyframe/smf_flutter_cli/commit/745cd159b1c464821856d06521a29c9810b3d12d))
 - **FEAT**(contracts): say in the README of every app that Say My Frame generated it ([#239](https://github.com/saymyframe/smf_flutter_cli/issues/239)). ([a1e47e53](https://github.com/saymyframe/smf_flutter_cli/commit/a1e47e531aa1e0adbbf9aee74fc4e79402b6ac92))
 - **BREAKING** **FEAT**(contracts): add the stage offer of the onboarding steps and give the action of a step the context of the onboarding screen ([#247](https://github.com/saymyframe/smf_flutter_cli/issues/247)). ([d054df6f](https://github.com/saymyframe/smf_flutter_cli/commit/d054df6f197d5891c6316167c76f467394465afc))
 - **BREAKING** **FEAT**(contracts): add a .gitignore socket to the app entry role ([#243](https://github.com/saymyframe/smf_flutter_cli/issues/243)). ([27879740](https://github.com/saymyframe/smf_flutter_cli/commit/278797409cae63825923bd95865fca6d70a9d736))

#### `smf_flutter_cli` - `v0.7.0`

 - **REFACTOR**(cli): give addAppTestsTo the file of the values of CI and its mask as one parameter, which SonarCloud finds too many apart. ([8319c535](https://github.com/saymyframe/smf_flutter_cli/commit/8319c535170d1e7671cab16cb73755c058bbc642))
 - **REFACTOR**(cli): split the functions of the matrix that SonarCloud finds too complex. ([e42e9c9f](https://github.com/saymyframe/smf_flutter_cli/commit/e42e9c9f35eb3c9cc1cbb9df2db4ef2f086aa380))
 - **REFACTOR**(contracts,pipeline,cli,sign_in): split the functions that SonarCloud finds too complex ([#240](https://github.com/saymyframe/smf_flutter_cli/issues/240)). ([7055060d](https://github.com/saymyframe/smf_flutter_cli/commit/7055060df967273c99faa10f381fcca99b19955b))
 - **FIX**(contracts): call the env role the env role in messages, not the values in .env role ([#277](https://github.com/saymyframe/smf_flutter_cli/issues/277)). ([90d58df8](https://github.com/saymyframe/smf_flutter_cli/commit/90d58df8d407de3a6058e7b2b9c39c293fc94ec9))
 - **FIX**(firebase_analytics): turn off the screen views that Firebase logs itself ([#273](https://github.com/saymyframe/smf_flutter_cli/issues/273)). ([e90566e0](https://github.com/saymyframe/smf_flutter_cli/commit/e90566e03115e3c61a12984adf6f1e83a8b3d9cb))
 - **FIX**(sign_in): measure the words of a text between every white space but a no-break space, and check where its lines start ([#267](https://github.com/saymyframe/smf_flutter_cli/issues/267)). ([597b5c5f](https://github.com/saymyframe/smf_flutter_cli/commit/597b5c5f9b07f8e1c135eb202a5a2b8ddbfeb839))
 - **FIX**(onboarding): break the titles of the onboarding between words on a small phone with a large text size ([#266](https://github.com/saymyframe/smf_flutter_cli/issues/266)). ([f93373c8](https://github.com/saymyframe/smf_flutter_cli/commit/f93373c8cd343c61f9f1db58202ed21be379749e))
 - **FIX**(contracts): let a call made before the first start of a controller wait in its own zone ([#257](https://github.com/saymyframe/smf_flutter_cli/issues/257)). ([994cb3a6](https://github.com/saymyframe/smf_flutter_cli/commit/994cb3a6c670a6c0219aa9e6e5c91605c1325c87))
 - **FIX**(google_sign_in): let a sign-in after the start of google_sign_in wait in its own zone ([#256](https://github.com/saymyframe/smf_flutter_cli/issues/256)). ([872b148d](https://github.com/saymyframe/smf_flutter_cli/commit/872b148d875c9c32cfe70399a8459c71bcc8f79d))
 - **FEAT**(paywall): add the paywall, its guard of premium and the subscription screen, in a bloc and a riverpod variant ([#265](https://github.com/saymyframe/smf_flutter_cli/issues/265)). ([e65f88ba](https://github.com/saymyframe/smf_flutter_cli/commit/e65f88ba07965ca3923026f3c8aaa7fbc155b1a2))
 - **FEAT**(revenuecat): add RevenueCat as the provider of the purchases role ([#260](https://github.com/saymyframe/smf_flutter_cli/issues/260)). ([f5019461](https://github.com/saymyframe/smf_flutter_cli/commit/f50194614da578baeb86cc2c016946b2bda235db))
 - **FEAT**(dart_define): provide the env role with --dart-define-from-file ([#258](https://github.com/saymyframe/smf_flutter_cli/issues/258)). ([d74bac6d](https://github.com/saymyframe/smf_flutter_cli/commit/d74bac6d3708bfd40e21ddc8db7f6ddd56d41a76))
 - **FEAT**(contracts): say in the README of every app that Say My Frame generated it ([#239](https://github.com/saymyframe/smf_flutter_cli/issues/239)). ([a1e47e53](https://github.com/saymyframe/smf_flutter_cli/commit/a1e47e531aa1e0adbbf9aee74fc4e79402b6ac92))
 - **DOCS**(cli): show the recordings of 0.7 in the READMEs and on pub.dev, and list dart_define, revenuecat and paywall ([#276](https://github.com/saymyframe/smf_flutter_cli/issues/276)). ([64f7e866](https://github.com/saymyframe/smf_flutter_cli/commit/64f7e866f606dfb102a88ad71fc2f1f580bc6427))
 - **DOCS**(paywall): say that the paywall has its close button only over a page. ([c25bfdc6](https://github.com/saymyframe/smf_flutter_cli/commit/c25bfdc6e34c8d83dc7473357e9548794eabae70))
 - **DOCS**(revenuecat): tell that a lifetime plan of Google Play is Non-consumable in RevenueCat. ([352737c6](https://github.com/saymyframe/smf_flutter_cli/commit/352737c630362a263aa3f3b4f663ebf08ddb1259))
 - **DOCS**(revenuecat): name the default offering of RevenueCat in the step by hand and in the READMEs. ([41aa5fff](https://github.com/saymyframe/smf_flutter_cli/commit/41aa5fff56d271622bd53b5ff6021d89c2862174))
 - **BREAKING** **FEAT**(contracts): add the stage offer of the onboarding steps and give the action of a step the context of the onboarding screen ([#247](https://github.com/saymyframe/smf_flutter_cli/issues/247)). ([d054df6f](https://github.com/saymyframe/smf_flutter_cli/commit/d054df6f197d5891c6316167c76f467394465afc))

#### `smf_flutter_core` - `v0.6.0`

 - **FEAT**(contracts): say in the README of every app that Say My Frame generated it ([#239](https://github.com/saymyframe/smf_flutter_cli/issues/239)). ([a1e47e53](https://github.com/saymyframe/smf_flutter_cli/commit/a1e47e531aa1e0adbbf9aee74fc4e79402b6ac92))
 - **BREAKING** **FEAT**(contracts): add a .gitignore socket to the app entry role ([#243](https://github.com/saymyframe/smf_flutter_cli/issues/243)). ([27879740](https://github.com/saymyframe/smf_flutter_cli/commit/278797409cae63825923bd95865fca6d70a9d736))

#### `smf_onboarding` - `v0.6.0`

 - **FIX**(onboarding): break the titles of the onboarding between words on a small phone with a large text size ([#266](https://github.com/saymyframe/smf_flutter_cli/issues/266)). ([f93373c8](https://github.com/saymyframe/smf_flutter_cli/commit/f93373c8cd343c61f9f1db58202ed21be379749e))
 - **BREAKING** **FEAT**(contracts): add the stage offer of the onboarding steps and give the action of a step the context of the onboarding screen ([#247](https://github.com/saymyframe/smf_flutter_cli/issues/247)). ([d054df6f](https://github.com/saymyframe/smf_flutter_cli/commit/d054df6f197d5891c6316167c76f467394465afc))

#### `smf_pipeline` - `v0.7.0`

 - **REFACTOR**(contracts,pipeline,cli,sign_in): split the functions that SonarCloud finds too complex ([#240](https://github.com/saymyframe/smf_flutter_cli/issues/240)). ([7055060d](https://github.com/saymyframe/smf_flutter_cli/commit/7055060df967273c99faa10f381fcca99b19955b))
 - **FIX**(firebase_analytics): turn off the screen views that Firebase logs itself ([#273](https://github.com/saymyframe/smf_flutter_cli/issues/273)). ([e90566e0](https://github.com/saymyframe/smf_flutter_cli/commit/e90566e03115e3c61a12984adf6f1e83a8b3d9cb))
 - **FIX**(sign_in): measure the words of a text between every white space but a no-break space, and check where its lines start ([#267](https://github.com/saymyframe/smf_flutter_cli/issues/267)). ([597b5c5f](https://github.com/saymyframe/smf_flutter_cli/commit/597b5c5f9b07f8e1c135eb202a5a2b8ddbfeb839))
 - **FIX**(onboarding): break the titles of the onboarding between words on a small phone with a large text size ([#266](https://github.com/saymyframe/smf_flutter_cli/issues/266)). ([f93373c8](https://github.com/saymyframe/smf_flutter_cli/commit/f93373c8cd343c61f9f1db58202ed21be379749e))
 - **FIX**(contracts): let a call made before the first start of a controller wait in its own zone ([#257](https://github.com/saymyframe/smf_flutter_cli/issues/257)). ([994cb3a6](https://github.com/saymyframe/smf_flutter_cli/commit/994cb3a6c670a6c0219aa9e6e5c91605c1325c87))
 - **FIX**(google_sign_in): let a sign-in after the start of google_sign_in wait in its own zone ([#256](https://github.com/saymyframe/smf_flutter_cli/issues/256)). ([872b148d](https://github.com/saymyframe/smf_flutter_cli/commit/872b148d875c9c32cfe70399a8459c71bcc8f79d))
 - **FEAT**(paywall): add the paywall, its guard of premium and the subscription screen, in a bloc and a riverpod variant ([#265](https://github.com/saymyframe/smf_flutter_cli/issues/265)). ([e65f88ba](https://github.com/saymyframe/smf_flutter_cli/commit/e65f88ba07965ca3923026f3c8aaa7fbc155b1a2))
 - **FEAT**(revenuecat): add RevenueCat as the provider of the purchases role ([#260](https://github.com/saymyframe/smf_flutter_cli/issues/260)). ([f5019461](https://github.com/saymyframe/smf_flutter_cli/commit/f50194614da578baeb86cc2c016946b2bda235db))
 - **FEAT**(dart_define): provide the env role with --dart-define-from-file ([#258](https://github.com/saymyframe/smf_flutter_cli/issues/258)). ([d74bac6d](https://github.com/saymyframe/smf_flutter_cli/commit/d74bac6d3708bfd40e21ddc8db7f6ddd56d41a76))
 - **FEAT**(contracts): add the env role ([#250](https://github.com/saymyframe/smf_flutter_cli/issues/250)). ([ade87c6f](https://github.com/saymyframe/smf_flutter_cli/commit/ade87c6fca5892aefd80e7a2677ce2b4ee36ef1e))
 - **FEAT**(contracts): add the purchases role, which sells premium access through one provider ([#245](https://github.com/saymyframe/smf_flutter_cli/issues/245)). ([745cd159](https://github.com/saymyframe/smf_flutter_cli/commit/745cd159b1c464821856d06521a29c9810b3d12d))
 - **FEAT**(contracts): say in the README of every app that Say My Frame generated it ([#239](https://github.com/saymyframe/smf_flutter_cli/issues/239)). ([a1e47e53](https://github.com/saymyframe/smf_flutter_cli/commit/a1e47e531aa1e0adbbf9aee74fc4e79402b6ac92))
 - **DOCS**(paywall): say that the paywall has its close button only over a page. ([c25bfdc6](https://github.com/saymyframe/smf_flutter_cli/commit/c25bfdc6e34c8d83dc7473357e9548794eabae70))
 - **DOCS**(revenuecat): tell that a lifetime plan of Google Play is Non-consumable in RevenueCat. ([352737c6](https://github.com/saymyframe/smf_flutter_cli/commit/352737c630362a263aa3f3b4f663ebf08ddb1259))
 - **DOCS**(revenuecat): name the default offering of RevenueCat in the step by hand and in the READMEs. ([41aa5fff](https://github.com/saymyframe/smf_flutter_cli/commit/41aa5fff56d271622bd53b5ff6021d89c2862174))
 - **BREAKING** **FEAT**(contracts): add the stage offer of the onboarding steps and give the action of a step the context of the onboarding screen ([#247](https://github.com/saymyframe/smf_flutter_cli/issues/247)). ([d054df6f](https://github.com/saymyframe/smf_flutter_cli/commit/d054df6f197d5891c6316167c76f467394465afc))
 - **BREAKING** **FEAT**(contracts): add a .gitignore socket to the app entry role ([#243](https://github.com/saymyframe/smf_flutter_cli/issues/243)). ([27879740](https://github.com/saymyframe/smf_flutter_cli/commit/278797409cae63825923bd95865fca6d70a9d736))

#### `smf_dart_define` - `v0.7.0`

 - **FEAT**(dart_define): provide the env role with --dart-define-from-file ([#258](https://github.com/saymyframe/smf_flutter_cli/issues/258)). ([d74bac6d](https://github.com/saymyframe/smf_flutter_cli/commit/d74bac6d3708bfd40e21ddc8db7f6ddd56d41a76))

#### `smf_paywall` - `v0.7.0`

 - **FEAT**(paywall): add the paywall, its guard of premium and the subscription screen, in a bloc and a riverpod variant ([#265](https://github.com/saymyframe/smf_flutter_cli/issues/265)). ([e65f88ba](https://github.com/saymyframe/smf_flutter_cli/commit/e65f88ba07965ca3923026f3c8aaa7fbc155b1a2))
 - **DOCS**(paywall): say that the paywall has its close button only over a page. ([c25bfdc6](https://github.com/saymyframe/smf_flutter_cli/commit/c25bfdc6e34c8d83dc7473357e9548794eabae70))

#### `smf_revenuecat` - `v0.7.0`

 - **FIX**(contracts): call the env role the env role in messages, not the values in .env role ([#277](https://github.com/saymyframe/smf_flutter_cli/issues/277)). ([90d58df8](https://github.com/saymyframe/smf_flutter_cli/commit/90d58df8d407de3a6058e7b2b9c39c293fc94ec9))
 - **FEAT**(revenuecat): add RevenueCat as the provider of the purchases role ([#260](https://github.com/saymyframe/smf_flutter_cli/issues/260)). ([f5019461](https://github.com/saymyframe/smf_flutter_cli/commit/f50194614da578baeb86cc2c016946b2bda235db))
 - **DOCS**(revenuecat): tell that a lifetime plan of Google Play is Non-consumable in RevenueCat. ([352737c6](https://github.com/saymyframe/smf_flutter_cli/commit/352737c630362a263aa3f3b4f663ebf08ddb1259))
 - **DOCS**(revenuecat): name the default offering of RevenueCat in the step by hand and in the READMEs. ([41aa5fff](https://github.com/saymyframe/smf_flutter_cli/commit/41aa5fff56d271622bd53b5ff6021d89c2862174))

#### `smf_firebase_analytics` - `v0.4.3`

 - **FIX**(firebase_analytics): turn off the screen views that Firebase logs itself ([#273](https://github.com/saymyframe/smf_flutter_cli/issues/273)). ([e90566e0](https://github.com/saymyframe/smf_flutter_cli/commit/e90566e03115e3c61a12984adf6f1e83a8b3d9cb))

#### `smf_google_sign_in` - `v0.6.1`

 - **FIX**(google_sign_in): let a sign-in after the start of google_sign_in wait in its own zone ([#256](https://github.com/saymyframe/smf_flutter_cli/issues/256)). ([872b148d](https://github.com/saymyframe/smf_flutter_cli/commit/872b148d875c9c32cfe70399a8459c71bcc8f79d))

#### `smf_settings` - `v0.4.3`

 - **FIX**(settings): fit the note of an app without settings on a phone in landscape ([#254](https://github.com/saymyframe/smf_flutter_cli/issues/254)). ([57370b68](https://github.com/saymyframe/smf_flutter_cli/commit/57370b6814d16de636b62c01b90fcdd3d5b36787))

#### `smf_shared_preferences` - `v0.4.4`

 - **FIX**(shared_preferences): allow shared_preferences_android 2.5.2, which keeps the Kotlin classes that release builds need ([#252](https://github.com/saymyframe/smf_flutter_cli/issues/252)). ([9f671572](https://github.com/saymyframe/smf_flutter_cli/commit/9f67157246610f17ad742c6e3daf843fb5cc207e))

#### `smf_sign_in` - `v0.6.1`

 - **REFACTOR**(contracts,pipeline,cli,sign_in): split the functions that SonarCloud finds too complex ([#240](https://github.com/saymyframe/smf_flutter_cli/issues/240)). ([7055060d](https://github.com/saymyframe/smf_flutter_cli/commit/7055060df967273c99faa10f381fcca99b19955b))
 - **FIX**(sign_in): measure the words of a text between every white space but a no-break space, and check where its lines start ([#267](https://github.com/saymyframe/smf_flutter_cli/issues/267)). ([597b5c5f](https://github.com/saymyframe/smf_flutter_cli/commit/597b5c5f9b07f8e1c135eb202a5a2b8ddbfeb839))


## 2026-10-20

### Changes

---

Packages with breaking changes:

 - [`smf_apple_sign_in` - `v0.6.0`](#smf_apple_sign_in---v060)
 - [`smf_firebase_messaging` - `v0.6.0`](#smf_firebase_messaging---v060)
 - [`smf_contracts` - `v0.6.0`](#smf_contracts---v060)
 - [`smf_firebase_auth` - `v0.6.0`](#smf_firebase_auth---v060)
 - [`smf_flutter_cli` - `v0.6.0`](#smf_flutter_cli---v060)
 - [`smf_flutter_core` - `v0.5.0`](#smf_flutter_core---v050)
 - [`smf_gen_l10n` - `v0.5.0`](#smf_gen_l10n---v050)
 - [`smf_go_router` - `v0.6.0`](#smf_go_router---v060)
 - [`smf_home_flutter` - `v0.5.0`](#smf_home_flutter---v050)
 - [`smf_pipeline` - `v0.6.0`](#smf_pipeline---v060)
 - [`smf_sign_in` - `v0.6.0`](#smf_sign_in---v060)

Packages with other changes:

 - [`smf_google_sign_in` - `v0.6.0`](#smf_google_sign_in---v060)
 - [`smf_local_notifications` - `v0.6.0`](#smf_local_notifications---v060)
 - [`smf_firebase_analytics` - `v0.4.2`](#smf_firebase_analytics---v042)
 - [`smf_get_it` - `v0.4.2`](#smf_get_it---v042)
 - [`smf_onboarding` - `v0.5.1`](#smf_onboarding---v051)
 - [`smf_bloc` - `v0.3.3`](#smf_bloc---v033)
 - [`smf_bottom_tabs` - `v0.4.2`](#smf_bottom_tabs---v042)
 - [`smf_event_bus` - `v0.3.3`](#smf_event_bus---v033)
 - [`smf_firebase_core` - `v0.4.2`](#smf_firebase_core---v042)
 - [`smf_firebase_crashlytics` - `v0.4.2`](#smf_firebase_crashlytics---v042)
 - [`smf_material_theme` - `v0.4.2`](#smf_material_theme---v042)
 - [`smf_riverpod` - `v0.3.3`](#smf_riverpod---v033)
 - [`smf_settings` - `v0.4.2`](#smf_settings---v042)
 - [`smf_shared_preferences` - `v0.4.3`](#smf_shared_preferences---v043)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `smf_bloc` - `v0.3.3`
 - `smf_bottom_tabs` - `v0.4.2`
 - `smf_event_bus` - `v0.3.3`
 - `smf_firebase_core` - `v0.4.2`
 - `smf_firebase_crashlytics` - `v0.4.2`
 - `smf_material_theme` - `v0.4.2`
 - `smf_riverpod` - `v0.3.3`
 - `smf_settings` - `v0.4.2`
 - `smf_shared_preferences` - `v0.4.3`

---

#### `smf_apple_sign_in` - `v0.6.0`

 - **FEAT**(apple_sign_in): add Sign in with Apple on iOS ([#212](https://github.com/saymyframe/smf_flutter_cli/issues/212)). ([79b7c4e4](https://github.com/saymyframe/smf_flutter_cli/commit/79b7c4e44294b3c104e45ca474d2e84eac83ec90))
 - **BREAKING** **FEAT**(contracts,apple_sign_in): the App ID among the steps by hand ([#234](https://github.com/saymyframe/smf_flutter_cli/issues/234)). ([e0b73a02](https://github.com/saymyframe/smf_flutter_cli/commit/e0b73a0295316ec57d8a50ec8336d076a1182f87))

#### `smf_firebase_messaging` - `v0.6.0`

 - **FEAT**(firebase_messaging): the APNs key among the steps by hand ([#235](https://github.com/saymyframe/smf_flutter_cli/issues/235)). ([b1e02466](https://github.com/saymyframe/smf_flutter_cli/commit/b1e024661876640c0a88fd35ac99e756e2477299))
 - **FEAT**(firebase_messaging): add Firebase Cloud Messaging as the provider of the push role ([#210](https://github.com/saymyframe/smf_flutter_cli/issues/210)). ([5bbbfa9a](https://github.com/saymyframe/smf_flutter_cli/commit/5bbbfa9ad0835e2344f3241a3f364110796b874e))
 - **BREAKING** **FEAT**(contracts,apple_sign_in): the App ID among the steps by hand ([#234](https://github.com/saymyframe/smf_flutter_cli/issues/234)). ([e0b73a02](https://github.com/saymyframe/smf_flutter_cli/commit/e0b73a0295316ec57d8a50ec8336d076a1182f87))

#### `smf_contracts` - `v0.6.0`

 - **REFACTOR**(contracts): split the checks of the ways to sign in that SonarCloud finds too complex ([#228](https://github.com/saymyframe/smf_flutter_cli/issues/228)). ([bc6709e5](https://github.com/saymyframe/smf_flutter_cli/commit/bc6709e512b306b955bfb64c7daf9951b92afb40))
 - **FEAT**(contracts): the README section "Finish the setup" ([#232](https://github.com/saymyframe/smf_flutter_cli/issues/232)). ([d2114702](https://github.com/saymyframe/smf_flutter_cli/commit/d21147029fedb43e1b8b7f97898096403efd936f))
 - **FEAT**(sign_in): continue with the sign-in methods of the app ([#219](https://github.com/saymyframe/smf_flutter_cli/issues/219)). ([5c2a7051](https://github.com/saymyframe/smf_flutter_cli/commit/5c2a705198ce2e6ad525ed40983e3d8ce5c53db0))
 - **FEAT**(firebase_auth): sign in, link and delete with the credentials of the sign-in methods ([#205](https://github.com/saymyframe/smf_flutter_cli/issues/205)). ([caf1e446](https://github.com/saymyframe/smf_flutter_cli/commit/caf1e446f337171ec212aab9ae82a23b2bad18e9))
 - **FEAT**(contracts): add the push role with the address of the device, its messages and their taps ([#193](https://github.com/saymyframe/smf_flutter_cli/issues/193)). ([1f1a3566](https://github.com/saymyframe/smf_flutter_cli/commit/1f1a3566781392561d7488da6bd8edd95a5b17a3))
 - **FEAT**(contracts): give every app the icons of the status bar as a widget of its own, with a widget test ([#191](https://github.com/saymyframe/smf_flutter_cli/issues/191)). ([4ab6b288](https://github.com/saymyframe/smf_flutter_cli/commit/4ab6b288cd00e6b94a0a4a27d1440480e21d4a30))
 - **FEAT**(contracts): add the notifications role with the permission, showing, scheduling and taps ([#189](https://github.com/saymyframe/smf_flutter_cli/issues/189)). ([26dff4e9](https://github.com/saymyframe/smf_flutter_cli/commit/26dff4e90c6920dc553f4f77c120a3fafec32ccf))
 - **FEAT**(contracts): add the onboarding screen role, to which modules add the steps of the onboarding ([#185](https://github.com/saymyframe/smf_flutter_cli/issues/185)). ([04c269ce](https://github.com/saymyframe/smf_flutter_cli/commit/04c269ceb3003a7993699dc822c25771a8273eae))
 - **BREAKING** **FEAT**(contracts,apple_sign_in): the App ID among the steps by hand ([#234](https://github.com/saymyframe/smf_flutter_cli/issues/234)). ([e0b73a02](https://github.com/saymyframe/smf_flutter_cli/commit/e0b73a0295316ec57d8a50ec8336d076a1182f87))
 - **BREAKING** **FEAT**(contracts,pipeline): steps of an app that its developer does by hand ([#230](https://github.com/saymyframe/smf_flutter_cli/issues/230)). ([542e1089](https://github.com/saymyframe/smf_flutter_cli/commit/542e1089bed294361086f39191529267ab652b95))
 - **BREAKING** **FEAT**(contracts): let modules add components to the Android application ([#201](https://github.com/saymyframe/smf_flutter_cli/issues/201)). ([6dfcaec9](https://github.com/saymyframe/smf_flutter_cli/commit/6dfcaec92bf72dea1922940ea6834b564c24118a))
 - **BREAKING** **FEAT**(contracts): let modules run code in the AppDelegate before launch finishes ([#200](https://github.com/saymyframe/smf_flutter_cli/issues/200)). ([263b3079](https://github.com/saymyframe/smf_flutter_cli/commit/263b307907e85ea4aee51d7c1fa6330712b6cd1f))
 - **BREAKING** **FEAT**(contracts): let modules enable core library desugaring of the Android app ([#199](https://github.com/saymyframe/smf_flutter_cli/issues/199)). ([7f760ba7](https://github.com/saymyframe/smf_flutter_cli/commit/7f760ba7d53081d6023607b045cca7e185d09787))
 - **BREAKING** **FEAT**(contracts): sign in with a credential of an identity provider, and list the ways to sign in of an app ([#197](https://github.com/saymyframe/smf_flutter_cli/issues/197)). ([73e8a21c](https://github.com/saymyframe/smf_flutter_cli/commit/73e8a21cb3807482f53a161baf1b9b0717aea5e4))
 - **BREAKING** **FEAT**(flutter_core): give the fallback start screen only to an app that no route starts ([#192](https://github.com/saymyframe/smf_flutter_cli/issues/192)). ([9cc0a8f1](https://github.com/saymyframe/smf_flutter_cli/commit/9cc0a8f19515e003b50778cb1c5a627aa1f1daa5))
 - **BREAKING** **FEAT**(contracts): give each warning about the app a code, and let a choice report one ([#188](https://github.com/saymyframe/smf_flutter_cli/issues/188)). ([80f2c7ed](https://github.com/saymyframe/smf_flutter_cli/commit/80f2c7edd737e63ea3085b8202bb04a9bc9c4b7b))
 - **BREAKING** **FEAT**(contracts): sign the iOS app with Runner.entitlements and let modules add entitlements ([#187](https://github.com/saymyframe/smf_flutter_cli/issues/187)). ([2f2b0374](https://github.com/saymyframe/smf_flutter_cli/commit/2f2b037442262cec28376137bf2fe35b8adf2852))
 - **BREAKING** **FEAT**(contracts): let a contribution and a symbol of a role depend on what a role chose ([#184](https://github.com/saymyframe/smf_flutter_cli/issues/184)). ([d5deac8e](https://github.com/saymyframe/smf_flutter_cli/commit/d5deac8ef366a40d24b74bb77ae444cf6ced274f))

#### `smf_firebase_auth` - `v0.6.0`

 - **FIX**(firebase_auth): need Firebase CLI 15.34.0, which adds no web app to a project that has apps ([#182](https://github.com/saymyframe/smf_flutter_cli/issues/182)). ([8afc173a](https://github.com/saymyframe/smf_flutter_cli/commit/8afc173a846a6cf6ae3eea227615b902e416932e))
 - **FEAT**(firebase_auth,firebase_analytics): the steps by hand of Apple, Google Play and Analytics ([#236](https://github.com/saymyframe/smf_flutter_cli/issues/236)). ([e009ede2](https://github.com/saymyframe/smf_flutter_cli/commit/e009ede2c1b205763ef4ad05455defb8fcdf8b9e))
 - **FEAT**(firebase_auth): enable Google, register the debug key and write the URL scheme for the methods of the app ([#214](https://github.com/saymyframe/smf_flutter_cli/issues/214)). ([313fc8c9](https://github.com/saymyframe/smf_flutter_cli/commit/313fc8c98e0a3c48f74b13ad145efaecc0ce5ecb))
 - **FEAT**(apple_sign_in): add Sign in with Apple on iOS ([#212](https://github.com/saymyframe/smf_flutter_cli/issues/212)). ([79b7c4e4](https://github.com/saymyframe/smf_flutter_cli/commit/79b7c4e44294b3c104e45ca474d2e84eac83ec90))
 - **FEAT**(firebase_auth): sign in, link and delete with the credentials of the sign-in methods ([#205](https://github.com/saymyframe/smf_flutter_cli/issues/205)). ([caf1e446](https://github.com/saymyframe/smf_flutter_cli/commit/caf1e446f337171ec212aab9ae82a23b2bad18e9))
 - **BREAKING** **FEAT**(contracts): sign in with a credential of an identity provider, and list the ways to sign in of an app ([#197](https://github.com/saymyframe/smf_flutter_cli/issues/197)). ([73e8a21c](https://github.com/saymyframe/smf_flutter_cli/commit/73e8a21cb3807482f53a161baf1b9b0717aea5e4))

#### `smf_flutter_cli` - `v0.6.0`

 - **REFACTOR**(pipeline,cli): split the functions that SonarCloud finds too complex ([#229](https://github.com/saymyframe/smf_flutter_cli/issues/229)). ([7ebe3a31](https://github.com/saymyframe/smf_flutter_cli/commit/7ebe3a3157ffab1079ab62500f64efc22e1c39fc))
 - **FIX**(sign_in): let the pages of the sign-in scroll under the bar of the home gesture ([#223](https://github.com/saymyframe/smf_flutter_cli/issues/223)). ([9faac56b](https://github.com/saymyframe/smf_flutter_cli/commit/9faac56bec27d7a2038484529241f0a8618e9fa7))
 - **FIX**(firebase_auth): need Firebase CLI 15.34.0, which adds no web app to a project that has apps ([#182](https://github.com/saymyframe/smf_flutter_cli/issues/182)). ([8afc173a](https://github.com/saymyframe/smf_flutter_cli/commit/8afc173a846a6cf6ae3eea227615b902e416932e))
 - **FEAT**(cli): web addresses of the output are links of the terminal ([#237](https://github.com/saymyframe/smf_flutter_cli/issues/237)). ([dad45266](https://github.com/saymyframe/smf_flutter_cli/commit/dad45266f95c773b07f55c14f6ccad20f32dc0f2))
 - **FEAT**(firebase_auth,firebase_analytics): the steps by hand of Apple, Google Play and Analytics ([#236](https://github.com/saymyframe/smf_flutter_cli/issues/236)). ([e009ede2](https://github.com/saymyframe/smf_flutter_cli/commit/e009ede2c1b205763ef4ad05455defb8fcdf8b9e))
 - **FEAT**(firebase_messaging): the APNs key among the steps by hand ([#235](https://github.com/saymyframe/smf_flutter_cli/issues/235)). ([b1e02466](https://github.com/saymyframe/smf_flutter_cli/commit/b1e024661876640c0a88fd35ac99e756e2477299))
 - **FEAT**(cli): the guide of the steps by hand and its catalog ([#233](https://github.com/saymyframe/smf_flutter_cli/issues/233)). ([a744ff20](https://github.com/saymyframe/smf_flutter_cli/commit/a744ff20e7adbb031aa845ff518aee1832ce49b1))
 - **FEAT**(sign_in): continue with the sign-in methods of the app ([#219](https://github.com/saymyframe/smf_flutter_cli/issues/219)). ([5c2a7051](https://github.com/saymyframe/smf_flutter_cli/commit/5c2a705198ce2e6ad525ed40983e3d8ce5c53db0))
 - **FEAT**(google_sign_in): add sign-in with Google ([#216](https://github.com/saymyframe/smf_flutter_cli/issues/216)). ([231156eb](https://github.com/saymyframe/smf_flutter_cli/commit/231156ebe66206968d27022fcff3d6c08e3d03be))
 - **FEAT**(firebase_auth): enable Google, register the debug key and write the URL scheme for the methods of the app ([#214](https://github.com/saymyframe/smf_flutter_cli/issues/214)). ([313fc8c9](https://github.com/saymyframe/smf_flutter_cli/commit/313fc8c98e0a3c48f74b13ad145efaecc0ce5ecb))
 - **FEAT**(firebase_messaging): add Firebase Cloud Messaging as the provider of the push role ([#210](https://github.com/saymyframe/smf_flutter_cli/issues/210)). ([5bbbfa9a](https://github.com/saymyframe/smf_flutter_cli/commit/5bbbfa9ad0835e2344f3241a3f364110796b874e))
 - **FEAT**(apple_sign_in): add Sign in with Apple on iOS ([#212](https://github.com/saymyframe/smf_flutter_cli/issues/212)). ([79b7c4e4](https://github.com/saymyframe/smf_flutter_cli/commit/79b7c4e44294b3c104e45ca474d2e84eac83ec90))
 - **FEAT**(local_notifications): add a provider of the notifications role on flutter_local_notifications ([#206](https://github.com/saymyframe/smf_flutter_cli/issues/206)). ([d16e9a43](https://github.com/saymyframe/smf_flutter_cli/commit/d16e9a4349cf578660660b535744b66490995fb6))
 - **FEAT**(firebase_auth): sign in, link and delete with the credentials of the sign-in methods ([#205](https://github.com/saymyframe/smf_flutter_cli/issues/205)). ([caf1e446](https://github.com/saymyframe/smf_flutter_cli/commit/caf1e446f337171ec212aab9ae82a23b2bad18e9))
 - **FEAT**(onboarding): show the steps that the modules of the app add to the onboarding ([#203](https://github.com/saymyframe/smf_flutter_cli/issues/203)). ([32652cbf](https://github.com/saymyframe/smf_flutter_cli/commit/32652cbf289502cce513a2e2c9a7720d0791fa1c))
 - **FEAT**(contracts): give every app the icons of the status bar as a widget of its own, with a widget test ([#191](https://github.com/saymyframe/smf_flutter_cli/issues/191)). ([4ab6b288](https://github.com/saymyframe/smf_flutter_cli/commit/4ab6b288cd00e6b94a0a4a27d1440480e21d4a30))
 - **DOCS**(cli): show the recordings of 0.6 in the READMEs and on pub.dev ([#224](https://github.com/saymyframe/smf_flutter_cli/issues/224)). ([c517cf2f](https://github.com/saymyframe/smf_flutter_cli/commit/c517cf2f6dabef70cd043174456a2bdb7c06d8d1))
 - **BREAKING** **FEAT**(contracts,apple_sign_in): the App ID among the steps by hand ([#234](https://github.com/saymyframe/smf_flutter_cli/issues/234)). ([e0b73a02](https://github.com/saymyframe/smf_flutter_cli/commit/e0b73a0295316ec57d8a50ec8336d076a1182f87))
 - **BREAKING** **FEAT**(contracts): let modules run code in the AppDelegate before launch finishes ([#200](https://github.com/saymyframe/smf_flutter_cli/issues/200)). ([263b3079](https://github.com/saymyframe/smf_flutter_cli/commit/263b307907e85ea4aee51d7c1fa6330712b6cd1f))
 - **BREAKING** **FEAT**(contracts): sign in with a credential of an identity provider, and list the ways to sign in of an app ([#197](https://github.com/saymyframe/smf_flutter_cli/issues/197)). ([73e8a21c](https://github.com/saymyframe/smf_flutter_cli/commit/73e8a21cb3807482f53a161baf1b9b0717aea5e4))
 - **BREAKING** **FEAT**(flutter_core): give the fallback start screen only to an app that no route starts ([#192](https://github.com/saymyframe/smf_flutter_cli/issues/192)). ([9cc0a8f1](https://github.com/saymyframe/smf_flutter_cli/commit/9cc0a8f19515e003b50778cb1c5a627aa1f1daa5))
 - **BREAKING** **FEAT**(pipeline): stop a --strict run on a warning about what the app is made of ([#190](https://github.com/saymyframe/smf_flutter_cli/issues/190)). ([530c4f88](https://github.com/saymyframe/smf_flutter_cli/commit/530c4f8865b3b8de5c9672e4f3c78ea802951af1))
 - **BREAKING** **FEAT**(contracts): give each warning about the app a code, and let a choice report one ([#188](https://github.com/saymyframe/smf_flutter_cli/issues/188)). ([80f2c7ed](https://github.com/saymyframe/smf_flutter_cli/commit/80f2c7edd737e63ea3085b8202bb04a9bc9c4b7b))
 - **BREAKING** **FEAT**(contracts): sign the iOS app with Runner.entitlements and let modules add entitlements ([#187](https://github.com/saymyframe/smf_flutter_cli/issues/187)). ([2f2b0374](https://github.com/saymyframe/smf_flutter_cli/commit/2f2b037442262cec28376137bf2fe35b8adf2852))

#### `smf_flutter_core` - `v0.5.0`

 - **FEAT**(contracts): give every app the icons of the status bar as a widget of its own, with a widget test ([#191](https://github.com/saymyframe/smf_flutter_cli/issues/191)). ([4ab6b288](https://github.com/saymyframe/smf_flutter_cli/commit/4ab6b288cd00e6b94a0a4a27d1440480e21d4a30))
 - **BREAKING** **FEAT**(contracts,apple_sign_in): the App ID among the steps by hand ([#234](https://github.com/saymyframe/smf_flutter_cli/issues/234)). ([e0b73a02](https://github.com/saymyframe/smf_flutter_cli/commit/e0b73a0295316ec57d8a50ec8336d076a1182f87))
 - **BREAKING** **FEAT**(contracts): let modules add components to the Android application ([#201](https://github.com/saymyframe/smf_flutter_cli/issues/201)). ([6dfcaec9](https://github.com/saymyframe/smf_flutter_cli/commit/6dfcaec92bf72dea1922940ea6834b564c24118a))
 - **BREAKING** **FEAT**(contracts): let modules run code in the AppDelegate before launch finishes ([#200](https://github.com/saymyframe/smf_flutter_cli/issues/200)). ([263b3079](https://github.com/saymyframe/smf_flutter_cli/commit/263b307907e85ea4aee51d7c1fa6330712b6cd1f))
 - **BREAKING** **FEAT**(contracts): let modules enable core library desugaring of the Android app ([#199](https://github.com/saymyframe/smf_flutter_cli/issues/199)). ([7f760ba7](https://github.com/saymyframe/smf_flutter_cli/commit/7f760ba7d53081d6023607b045cca7e185d09787))
 - **BREAKING** **FEAT**(flutter_core): give the fallback start screen only to an app that no route starts ([#192](https://github.com/saymyframe/smf_flutter_cli/issues/192)). ([9cc0a8f1](https://github.com/saymyframe/smf_flutter_cli/commit/9cc0a8f19515e003b50778cb1c5a627aa1f1daa5))
 - **BREAKING** **FEAT**(contracts): sign the iOS app with Runner.entitlements and let modules add entitlements ([#187](https://github.com/saymyframe/smf_flutter_cli/issues/187)). ([2f2b0374](https://github.com/saymyframe/smf_flutter_cli/commit/2f2b037442262cec28376137bf2fe35b8adf2852))

#### `smf_gen_l10n` - `v0.5.0`

 - **BREAKING** **FEAT**(flutter_core): give the fallback start screen only to an app that no route starts ([#192](https://github.com/saymyframe/smf_flutter_cli/issues/192)). ([9cc0a8f1](https://github.com/saymyframe/smf_flutter_cli/commit/9cc0a8f19515e003b50778cb1c5a627aa1f1daa5))

#### `smf_go_router` - `v0.6.0`

 - **FEAT**(contracts): give every app the icons of the status bar as a widget of its own, with a widget test ([#191](https://github.com/saymyframe/smf_flutter_cli/issues/191)). ([4ab6b288](https://github.com/saymyframe/smf_flutter_cli/commit/4ab6b288cd00e6b94a0a4a27d1440480e21d4a30))
 - **BREAKING** **FEAT**(flutter_core): give the fallback start screen only to an app that no route starts ([#192](https://github.com/saymyframe/smf_flutter_cli/issues/192)). ([9cc0a8f1](https://github.com/saymyframe/smf_flutter_cli/commit/9cc0a8f19515e003b50778cb1c5a627aa1f1daa5))

#### `smf_home_flutter` - `v0.5.0`

 - **BREAKING** **FEAT**(flutter_core): give the fallback start screen only to an app that no route starts ([#192](https://github.com/saymyframe/smf_flutter_cli/issues/192)). ([9cc0a8f1](https://github.com/saymyframe/smf_flutter_cli/commit/9cc0a8f19515e003b50778cb1c5a627aa1f1daa5))

#### `smf_pipeline` - `v0.6.0`

 - **REFACTOR**(pipeline,cli): split the functions that SonarCloud finds too complex ([#229](https://github.com/saymyframe/smf_flutter_cli/issues/229)). ([7ebe3a31](https://github.com/saymyframe/smf_flutter_cli/commit/7ebe3a3157ffab1079ab62500f64efc22e1c39fc))
 - **FIX**(sign_in): let the pages of the sign-in scroll under the bar of the home gesture ([#223](https://github.com/saymyframe/smf_flutter_cli/issues/223)). ([9faac56b](https://github.com/saymyframe/smf_flutter_cli/commit/9faac56bec27d7a2038484529241f0a8618e9fa7))
 - **FIX**(firebase_auth): need Firebase CLI 15.34.0, which adds no web app to a project that has apps ([#182](https://github.com/saymyframe/smf_flutter_cli/issues/182)). ([8afc173a](https://github.com/saymyframe/smf_flutter_cli/commit/8afc173a846a6cf6ae3eea227615b902e416932e))
 - **FEAT**(firebase_auth,firebase_analytics): the steps by hand of Apple, Google Play and Analytics ([#236](https://github.com/saymyframe/smf_flutter_cli/issues/236)). ([e009ede2](https://github.com/saymyframe/smf_flutter_cli/commit/e009ede2c1b205763ef4ad05455defb8fcdf8b9e))
 - **FEAT**(firebase_messaging): the APNs key among the steps by hand ([#235](https://github.com/saymyframe/smf_flutter_cli/issues/235)). ([b1e02466](https://github.com/saymyframe/smf_flutter_cli/commit/b1e024661876640c0a88fd35ac99e756e2477299))
 - **FEAT**(pipeline): the link to the guide of the steps by hand ([#231](https://github.com/saymyframe/smf_flutter_cli/issues/231)). ([c5cde6df](https://github.com/saymyframe/smf_flutter_cli/commit/c5cde6dfaa0d501dd76ec920743580c52bfb0780))
 - **FEAT**(sign_in): continue with the sign-in methods of the app ([#219](https://github.com/saymyframe/smf_flutter_cli/issues/219)). ([5c2a7051](https://github.com/saymyframe/smf_flutter_cli/commit/5c2a705198ce2e6ad525ed40983e3d8ce5c53db0))
 - **FEAT**(google_sign_in): add sign-in with Google ([#216](https://github.com/saymyframe/smf_flutter_cli/issues/216)). ([231156eb](https://github.com/saymyframe/smf_flutter_cli/commit/231156ebe66206968d27022fcff3d6c08e3d03be))
 - **FEAT**(firebase_auth): enable Google, register the debug key and write the URL scheme for the methods of the app ([#214](https://github.com/saymyframe/smf_flutter_cli/issues/214)). ([313fc8c9](https://github.com/saymyframe/smf_flutter_cli/commit/313fc8c98e0a3c48f74b13ad145efaecc0ce5ecb))
 - **FEAT**(firebase_messaging): add Firebase Cloud Messaging as the provider of the push role ([#210](https://github.com/saymyframe/smf_flutter_cli/issues/210)). ([5bbbfa9a](https://github.com/saymyframe/smf_flutter_cli/commit/5bbbfa9ad0835e2344f3241a3f364110796b874e))
 - **FEAT**(apple_sign_in): add Sign in with Apple on iOS ([#212](https://github.com/saymyframe/smf_flutter_cli/issues/212)). ([79b7c4e4](https://github.com/saymyframe/smf_flutter_cli/commit/79b7c4e44294b3c104e45ca474d2e84eac83ec90))
 - **FEAT**(local_notifications): add a provider of the notifications role on flutter_local_notifications ([#206](https://github.com/saymyframe/smf_flutter_cli/issues/206)). ([d16e9a43](https://github.com/saymyframe/smf_flutter_cli/commit/d16e9a4349cf578660660b535744b66490995fb6))
 - **FEAT**(firebase_auth): sign in, link and delete with the credentials of the sign-in methods ([#205](https://github.com/saymyframe/smf_flutter_cli/issues/205)). ([caf1e446](https://github.com/saymyframe/smf_flutter_cli/commit/caf1e446f337171ec212aab9ae82a23b2bad18e9))
 - **FEAT**(onboarding): show the steps that the modules of the app add to the onboarding ([#203](https://github.com/saymyframe/smf_flutter_cli/issues/203)). ([32652cbf](https://github.com/saymyframe/smf_flutter_cli/commit/32652cbf289502cce513a2e2c9a7720d0791fa1c))
 - **FEAT**(contracts): give every app the icons of the status bar as a widget of its own, with a widget test ([#191](https://github.com/saymyframe/smf_flutter_cli/issues/191)). ([4ab6b288](https://github.com/saymyframe/smf_flutter_cli/commit/4ab6b288cd00e6b94a0a4a27d1440480e21d4a30))
 - **BREAKING** **FEAT**(contracts,apple_sign_in): the App ID among the steps by hand ([#234](https://github.com/saymyframe/smf_flutter_cli/issues/234)). ([e0b73a02](https://github.com/saymyframe/smf_flutter_cli/commit/e0b73a0295316ec57d8a50ec8336d076a1182f87))
 - **BREAKING** **FEAT**(contracts,pipeline): steps of an app that its developer does by hand ([#230](https://github.com/saymyframe/smf_flutter_cli/issues/230)). ([542e1089](https://github.com/saymyframe/smf_flutter_cli/commit/542e1089bed294361086f39191529267ab652b95))
 - **BREAKING** **FEAT**(contracts): let modules add components to the Android application ([#201](https://github.com/saymyframe/smf_flutter_cli/issues/201)). ([6dfcaec9](https://github.com/saymyframe/smf_flutter_cli/commit/6dfcaec92bf72dea1922940ea6834b564c24118a))
 - **BREAKING** **FEAT**(contracts): let modules run code in the AppDelegate before launch finishes ([#200](https://github.com/saymyframe/smf_flutter_cli/issues/200)). ([263b3079](https://github.com/saymyframe/smf_flutter_cli/commit/263b307907e85ea4aee51d7c1fa6330712b6cd1f))
 - **BREAKING** **FEAT**(contracts): let modules enable core library desugaring of the Android app ([#199](https://github.com/saymyframe/smf_flutter_cli/issues/199)). ([7f760ba7](https://github.com/saymyframe/smf_flutter_cli/commit/7f760ba7d53081d6023607b045cca7e185d09787))
 - **BREAKING** **FEAT**(contracts): sign in with a credential of an identity provider, and list the ways to sign in of an app ([#197](https://github.com/saymyframe/smf_flutter_cli/issues/197)). ([73e8a21c](https://github.com/saymyframe/smf_flutter_cli/commit/73e8a21cb3807482f53a161baf1b9b0717aea5e4))
 - **BREAKING** **FEAT**(flutter_core): give the fallback start screen only to an app that no route starts ([#192](https://github.com/saymyframe/smf_flutter_cli/issues/192)). ([9cc0a8f1](https://github.com/saymyframe/smf_flutter_cli/commit/9cc0a8f19515e003b50778cb1c5a627aa1f1daa5))
 - **BREAKING** **FEAT**(pipeline): stop a --strict run on a warning about what the app is made of ([#190](https://github.com/saymyframe/smf_flutter_cli/issues/190)). ([530c4f88](https://github.com/saymyframe/smf_flutter_cli/commit/530c4f8865b3b8de5c9672e4f3c78ea802951af1))
 - **BREAKING** **FEAT**(contracts): give each warning about the app a code, and let a choice report one ([#188](https://github.com/saymyframe/smf_flutter_cli/issues/188)). ([80f2c7ed](https://github.com/saymyframe/smf_flutter_cli/commit/80f2c7edd737e63ea3085b8202bb04a9bc9c4b7b))
 - **BREAKING** **FEAT**(contracts): sign the iOS app with Runner.entitlements and let modules add entitlements ([#187](https://github.com/saymyframe/smf_flutter_cli/issues/187)). ([2f2b0374](https://github.com/saymyframe/smf_flutter_cli/commit/2f2b037442262cec28376137bf2fe35b8adf2852))
 - **BREAKING** **FEAT**(contracts): let a contribution and a symbol of a role depend on what a role chose ([#184](https://github.com/saymyframe/smf_flutter_cli/issues/184)). ([d5deac8e](https://github.com/saymyframe/smf_flutter_cli/commit/d5deac8ef366a40d24b74bb77ae444cf6ced274f))

#### `smf_sign_in` - `v0.6.0`

 - **FIX**(sign_in): let the pages of the sign-in scroll under the bar of the home gesture ([#223](https://github.com/saymyframe/smf_flutter_cli/issues/223)). ([9faac56b](https://github.com/saymyframe/smf_flutter_cli/commit/9faac56bec27d7a2038484529241f0a8618e9fa7))
 - **FEAT**(sign_in): continue with the sign-in methods of the app ([#219](https://github.com/saymyframe/smf_flutter_cli/issues/219)). ([5c2a7051](https://github.com/saymyframe/smf_flutter_cli/commit/5c2a705198ce2e6ad525ed40983e3d8ce5c53db0))
 - **BREAKING** **FEAT**(contracts): sign in with a credential of an identity provider, and list the ways to sign in of an app ([#197](https://github.com/saymyframe/smf_flutter_cli/issues/197)). ([73e8a21c](https://github.com/saymyframe/smf_flutter_cli/commit/73e8a21cb3807482f53a161baf1b9b0717aea5e4))
 - **BREAKING** **FEAT**(contracts): give each warning about the app a code, and let a choice report one ([#188](https://github.com/saymyframe/smf_flutter_cli/issues/188)). ([80f2c7ed](https://github.com/saymyframe/smf_flutter_cli/commit/80f2c7edd737e63ea3085b8202bb04a9bc9c4b7b))

#### `smf_google_sign_in` - `v0.6.0`

 - **FEAT**(google_sign_in): add sign-in with Google ([#216](https://github.com/saymyframe/smf_flutter_cli/issues/216)). ([231156eb](https://github.com/saymyframe/smf_flutter_cli/commit/231156ebe66206968d27022fcff3d6c08e3d03be))

#### `smf_local_notifications` - `v0.6.0`

 - **FEAT**(local_notifications): add a provider of the notifications role on flutter_local_notifications ([#206](https://github.com/saymyframe/smf_flutter_cli/issues/206)). ([d16e9a43](https://github.com/saymyframe/smf_flutter_cli/commit/d16e9a4349cf578660660b535744b66490995fb6))

#### `smf_firebase_analytics` - `v0.4.2`

 - **FEAT**(firebase_auth,firebase_analytics): the steps by hand of Apple, Google Play and Analytics ([#236](https://github.com/saymyframe/smf_flutter_cli/issues/236)). ([e009ede2](https://github.com/saymyframe/smf_flutter_cli/commit/e009ede2c1b205763ef4ad05455defb8fcdf8b9e))

#### `smf_get_it` - `v0.4.2`

 - **FEAT**(contracts): give every app the icons of the status bar as a widget of its own, with a widget test ([#191](https://github.com/saymyframe/smf_flutter_cli/issues/191)). ([4ab6b288](https://github.com/saymyframe/smf_flutter_cli/commit/4ab6b288cd00e6b94a0a4a27d1440480e21d4a30))

#### `smf_onboarding` - `v0.5.1`

 - **FEAT**(local_notifications): add a provider of the notifications role on flutter_local_notifications ([#206](https://github.com/saymyframe/smf_flutter_cli/issues/206)). ([d16e9a43](https://github.com/saymyframe/smf_flutter_cli/commit/d16e9a4349cf578660660b535744b66490995fb6))
 - **FEAT**(onboarding): show the steps that the modules of the app add to the onboarding ([#203](https://github.com/saymyframe/smf_flutter_cli/issues/203)). ([32652cbf](https://github.com/saymyframe/smf_flutter_cli/commit/32652cbf289502cce513a2e2c9a7720d0791fa1c))


## 2026-10-17

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`smf_flutter_cli` - `v0.5.1`](#smf_flutter_cli---v051)
 - [`smf_pipeline` - `v0.5.1`](#smf_pipeline---v051)
 - [`smf_shared_preferences` - `v0.4.2`](#smf_shared_preferences---v042)
 - [`smf_sign_in` - `v0.5.1`](#smf_sign_in---v051)

---

#### `smf_flutter_cli` - `v0.5.1`

 - **FIX**(shared_preferences): keep shared_preferences_android below 2.5.0, whose release builds fail to open the preferences ([#204](https://github.com/saymyframe/smf_flutter_cli/issues/204)). ([2ddbaed2](https://github.com/saymyframe/smf_flutter_cli/commit/2ddbaed27da0031c144abb606c6d192a94a3eda8))

#### `smf_pipeline` - `v0.5.1`

 - **FIX**(shared_preferences): keep shared_preferences_android below 2.5.0, whose release builds fail to open the preferences ([#204](https://github.com/saymyframe/smf_flutter_cli/issues/204)). ([2ddbaed2](https://github.com/saymyframe/smf_flutter_cli/commit/2ddbaed27da0031c144abb606c6d192a94a3eda8))

#### `smf_shared_preferences` - `v0.4.2`

 - **FIX**(shared_preferences): keep shared_preferences_android below 2.5.0, whose release builds fail to open the preferences ([#204](https://github.com/saymyframe/smf_flutter_cli/issues/204)). ([2ddbaed2](https://github.com/saymyframe/smf_flutter_cli/commit/2ddbaed27da0031c144abb606c6d192a94a3eda8))

#### `smf_sign_in` - `v0.5.1`

 - **FIX**(shared_preferences): keep shared_preferences_android below 2.5.0, whose release builds fail to open the preferences ([#204](https://github.com/saymyframe/smf_flutter_cli/issues/204)). ([2ddbaed2](https://github.com/saymyframe/smf_flutter_cli/commit/2ddbaed27da0031c144abb606c6d192a94a3eda8))


## 2026-10-12

### Changes

---

Packages with breaking changes:

 - [`smf_contracts` - `v0.5.0`](#smf_contracts---v050)
 - [`smf_flutter_cli` - `v0.5.0`](#smf_flutter_cli---v050)
 - [`smf_go_router` - `v0.5.0`](#smf_go_router---v050)
 - [`smf_onboarding` - `v0.5.0`](#smf_onboarding---v050)
 - [`smf_pipeline` - `v0.5.0`](#smf_pipeline---v050)

Packages with other changes:

 - [`smf_sign_in` - `v0.5.0`](#smf_sign_in---v050)
 - [`smf_firebase_auth` - `v0.5.0`](#smf_firebase_auth---v050)
 - [`smf_bloc` - `v0.3.2`](#smf_bloc---v032)
 - [`smf_firebase_core` - `v0.4.1`](#smf_firebase_core---v041)
 - [`smf_material_theme` - `v0.4.1`](#smf_material_theme---v041)
 - [`smf_riverpod` - `v0.3.2`](#smf_riverpod---v032)
 - [`smf_settings` - `v0.4.1`](#smf_settings---v041)
 - [`smf_bottom_tabs` - `v0.4.1`](#smf_bottom_tabs---v041)
 - [`smf_event_bus` - `v0.3.2`](#smf_event_bus---v032)
 - [`smf_firebase_analytics` - `v0.4.1`](#smf_firebase_analytics---v041)
 - [`smf_firebase_crashlytics` - `v0.4.1`](#smf_firebase_crashlytics---v041)
 - [`smf_flutter_core` - `v0.4.1`](#smf_flutter_core---v041)
 - [`smf_gen_l10n` - `v0.4.1`](#smf_gen_l10n---v041)
 - [`smf_get_it` - `v0.4.1`](#smf_get_it---v041)
 - [`smf_home_flutter` - `v0.4.1`](#smf_home_flutter---v041)
 - [`smf_shared_preferences` - `v0.4.1`](#smf_shared_preferences---v041)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `smf_bottom_tabs` - `v0.4.1`
 - `smf_event_bus` - `v0.3.2`
 - `smf_firebase_analytics` - `v0.4.1`
 - `smf_firebase_crashlytics` - `v0.4.1`
 - `smf_flutter_core` - `v0.4.1`
 - `smf_gen_l10n` - `v0.4.1`
 - `smf_get_it` - `v0.4.1`
 - `smf_home_flutter` - `v0.4.1`
 - `smf_shared_preferences` - `v0.4.1`

---

#### `smf_contracts` - `v0.5.0`

 - **FIX**(contracts,go_router): open a page of the flow of a condition over the start screen when a link asks for it ([#166](https://github.com/saymyframe/smf_flutter_cli/issues/166)). ([0c42e365](https://github.com/saymyframe/smf_flutter_cli/commit/0c42e36578dac19accdf3767c7a00a299f50fbf2))
 - **FIX**(go_router): show what push() and replace() ask for when go_router shows its error screen alone ([#165](https://github.com/saymyframe/smf_flutter_cli/issues/165)). ([c55c01e2](https://github.com/saymyframe/smf_flutter_cli/commit/c55c01e2c74ec839e11cef3d5a1bf8a07a7cbc5e))
 - **FIX**(go_router): keep the back button of the system from throwing on the error screen ([#161](https://github.com/saymyframe/smf_flutter_cli/issues/161)). ([5a933e9f](https://github.com/saymyframe/smf_flutter_cli/commit/5a933e9fd848545f747ea4c91749a7d8bcf7a6c7))
 - **FIX**(go_router): drop the pages of every branch when a guard closes and opens in one turn ([#157](https://github.com/saymyframe/smf_flutter_cli/issues/157)). ([976dbad8](https://github.com/saymyframe/smf_flutter_cli/commit/976dbad8458eda9cbaf2dfdb8b48b5008294362b))
 - **FIX**(pipeline): check the machine for a module after the modules it depends on ([#151](https://github.com/saymyframe/smf_flutter_cli/issues/151)). ([494c1eb0](https://github.com/saymyframe/smf_flutter_cli/commit/494c1eb0839d4fba35eac6dca80203d416cabd9d))
 - **FEAT**(contracts): warn of the destinations of an app without a main navigation ([#175](https://github.com/saymyframe/smf_flutter_cli/issues/175)). ([39a624ba](https://github.com/saymyframe/smf_flutter_cli/commit/39a624ba72cb4d4c878409f46bb8b266820d3ebd))
 - **FEAT**(contracts): say how the auth role writes the mode of the app, for a tool that reads it ([#167](https://github.com/saymyframe/smf_flutter_cli/issues/167)). ([c61033c6](https://github.com/saymyframe/smf_flutter_cli/commit/c61033c65a401179eea8c5452e387b44a688047a))
 - **FEAT**(contracts): publish the account condition of the auth role, and warn when no guard stands for it ([#156](https://github.com/saymyframe/smf_flutter_cli/issues/156)). ([b35edee1](https://github.com/saymyframe/smf_flutter_cli/commit/b35edee1dc1838bc960defd4047793fcd7a78f46))
 - **FEAT**(contracts): a condition that only some routes ask for ([#155](https://github.com/saymyframe/smf_flutter_cli/issues/155)). ([9c239fe1](https://github.com/saymyframe/smf_flutter_cli/commit/9c239fe105f8adbc30ae9c98cab63b26e1c234ed))
 - **FEAT**(contracts): add the auth role with the session, the mode and the service of a provider ([#153](https://github.com/saymyframe/smf_flutter_cli/issues/153)). ([3063e085](https://github.com/saymyframe/smf_flutter_cli/commit/3063e085e900eda5b8e9ed41b413165864d1cfeb))
 - **FEAT**(contracts,pipeline): let a role option have modes, with a case of the harness for each ([#149](https://github.com/saymyframe/smf_flutter_cli/issues/149)). ([4fd6a70f](https://github.com/saymyframe/smf_flutter_cli/commit/4fd6a70fef36a8272c8565b8d0b2dea543b3d983))
 - **FEAT**(contracts,pipeline): a post-generation step that continues another may ask its own question ([#147](https://github.com/saymyframe/smf_flutter_cli/issues/147)). ([434fbb27](https://github.com/saymyframe/smf_flutter_cli/commit/434fbb27562d9085ad1d1a33061d8d872c3dab17))
 - **BREAKING** **FEAT**(contracts,go_router): open the flow of a condition over the screen the user is on ([#163](https://github.com/saymyframe/smf_flutter_cli/issues/163)). ([b7f7e655](https://github.com/saymyframe/smf_flutter_cli/commit/b7f7e655374c8109c1daf255cdb43c80a6dc4c67))
 - **BREAKING** **FEAT**(contracts,onboarding): say when a guard is asked and whether it brings the user back ([#152](https://github.com/saymyframe/smf_flutter_cli/issues/152)). ([7b12df77](https://github.com/saymyframe/smf_flutter_cli/commit/7b12df77edbc4a785ae192b8c16bbca0523197ac))
 - **BREAKING** **FEAT**(contracts,onboarding): close the flow of a guard that allows ([#150](https://github.com/saymyframe/smf_flutter_cli/issues/150)). ([731e53f9](https://github.com/saymyframe/smf_flutter_cli/commit/731e53f9bf3c7147f8fa8c6e781788b1ee67b47f))

#### `smf_flutter_cli` - `v0.5.0`

 - **FIX**(contracts,go_router): open a page of the flow of a condition over the start screen when a link asks for it ([#166](https://github.com/saymyframe/smf_flutter_cli/issues/166)). ([0c42e365](https://github.com/saymyframe/smf_flutter_cli/commit/0c42e36578dac19accdf3767c7a00a299f50fbf2))
 - **FIX**(go_router): show what push() and replace() ask for when go_router shows its error screen alone ([#165](https://github.com/saymyframe/smf_flutter_cli/issues/165)). ([c55c01e2](https://github.com/saymyframe/smf_flutter_cli/commit/c55c01e2c74ec839e11cef3d5a1bf8a07a7cbc5e))
 - **FIX**(go_router): keep the back button of the system from throwing on the error screen ([#161](https://github.com/saymyframe/smf_flutter_cli/issues/161)). ([5a933e9f](https://github.com/saymyframe/smf_flutter_cli/commit/5a933e9fd848545f747ea4c91749a7d8bcf7a6c7))
 - **FIX**(go_router): drop the pages of every branch when a guard closes and opens in one turn ([#157](https://github.com/saymyframe/smf_flutter_cli/issues/157)). ([976dbad8](https://github.com/saymyframe/smf_flutter_cli/commit/976dbad8458eda9cbaf2dfdb8b48b5008294362b))
 - **FEAT**(pipeline): list the steps left for later after the app is created, without a warning ([#176](https://github.com/saymyframe/smf_flutter_cli/issues/176)). ([571c0ace](https://github.com/saymyframe/smf_flutter_cli/commit/571c0acea10fc246ca3cb8dd81b2446d1ed9a00a))
 - **FEAT**(contracts): warn of the destinations of an app without a main navigation ([#175](https://github.com/saymyframe/smf_flutter_cli/issues/175)). ([39a624ba](https://github.com/saymyframe/smf_flutter_cli/commit/39a624ba72cb4d4c878409f46bb8b266820d3ebd))
 - **FEAT**(bloc,riverpod): tell in the agent note how a screen, shared state and an awaited call are written ([#172](https://github.com/saymyframe/smf_flutter_cli/issues/172)). ([6f819423](https://github.com/saymyframe/smf_flutter_cli/commit/6f8194238bcb957d19409d3acf867445e2b3989e))
 - **FEAT**(sign_in): add the account screen and the entry of the settings screen that leads to it ([#171](https://github.com/saymyframe/smf_flutter_cli/issues/171)). ([4d7fac2b](https://github.com/saymyframe/smf_flutter_cli/commit/4d7fac2bf04907ce9c9474b5accbca1247d3fed3))
 - **FEAT**(sign_in): add the module with the screens of sign-in, sign-up and password reset, in a bloc and a riverpod variant ([#170](https://github.com/saymyframe/smf_flutter_cli/issues/170)). ([bfcd9025](https://github.com/saymyframe/smf_flutter_cli/commit/bfcd9025f26b607315846995ed1a2006930a7a0f))
 - **FEAT**(firebase_auth): enable the sign-in methods in Firebase after flutterfire configure ([#168](https://github.com/saymyframe/smf_flutter_cli/issues/168)). ([1d4a1c27](https://github.com/saymyframe/smf_flutter_cli/commit/1d4a1c27b1ea1f63ef866081dbdaa5e5f3e49275))
 - **FEAT**(contracts): say how the auth role writes the mode of the app, for a tool that reads it ([#167](https://github.com/saymyframe/smf_flutter_cli/issues/167)). ([c61033c6](https://github.com/saymyframe/smf_flutter_cli/commit/c61033c65a401179eea8c5452e387b44a688047a))
 - **FEAT**(firebase_auth): provide the auth role with Firebase Authentication ([#162](https://github.com/saymyframe/smf_flutter_cli/issues/162)). ([c541d0d4](https://github.com/saymyframe/smf_flutter_cli/commit/c541d0d4b3ae3a23a148d61293c41338a1bf27a1))
 - **FEAT**(material_theme): give text fields the look of the theme ([#160](https://github.com/saymyframe/smf_flutter_cli/issues/160)). ([2d1d6a24](https://github.com/saymyframe/smf_flutter_cli/commit/2d1d6a2446b29a5a5486aba0a97d34909589186b))
 - **FEAT**(contracts): a condition that only some routes ask for ([#155](https://github.com/saymyframe/smf_flutter_cli/issues/155)). ([9c239fe1](https://github.com/saymyframe/smf_flutter_cli/commit/9c239fe105f8adbc30ae9c98cab63b26e1c234ed))
 - **FEAT**(cli): give the modes of a role option their apps with every module ([#154](https://github.com/saymyframe/smf_flutter_cli/issues/154)). ([19384819](https://github.com/saymyframe/smf_flutter_cli/commit/193848190a66b3301dfc20b4f430ae7e82a62519))
 - **DOCS**(cli): name sign-in in the description of the package ([#177](https://github.com/saymyframe/smf_flutter_cli/issues/177)). ([b137f4dd](https://github.com/saymyframe/smf_flutter_cli/commit/b137f4dd35dfd4d646598b5d99540cc55e8a6913))
 - **DOCS**(cli): show the run of smf create with sign-in and the screens of sign-in in the READMEs and on pub.dev ([#174](https://github.com/saymyframe/smf_flutter_cli/issues/174)). ([e6bbea1f](https://github.com/saymyframe/smf_flutter_cli/commit/e6bbea1fd52f61d6cc14215774e590ac7c01a011))
 - **DOCS**(cli): show the run of smf create of 0.4 in the READMEs and in the screenshot ([#145](https://github.com/saymyframe/smf_flutter_cli/issues/145)). ([1da4e3ac](https://github.com/saymyframe/smf_flutter_cli/commit/1da4e3aca5bf70168aa41869d6ad8086d7edf594))
 - **BREAKING** **FEAT**(contracts,go_router): open the flow of a condition over the screen the user is on ([#163](https://github.com/saymyframe/smf_flutter_cli/issues/163)). ([b7f7e655](https://github.com/saymyframe/smf_flutter_cli/commit/b7f7e655374c8109c1daf255cdb43c80a6dc4c67))
 - **BREAKING** **FEAT**(contracts,onboarding): say when a guard is asked and whether it brings the user back ([#152](https://github.com/saymyframe/smf_flutter_cli/issues/152)). ([7b12df77](https://github.com/saymyframe/smf_flutter_cli/commit/7b12df77edbc4a785ae192b8c16bbca0523197ac))
 - **BREAKING** **FEAT**(contracts,onboarding): close the flow of a guard that allows ([#150](https://github.com/saymyframe/smf_flutter_cli/issues/150)). ([731e53f9](https://github.com/saymyframe/smf_flutter_cli/commit/731e53f9bf3c7147f8fa8c6e781788b1ee67b47f))

#### `smf_go_router` - `v0.5.0`

 - **FIX**(contracts,go_router): open a page of the flow of a condition over the start screen when a link asks for it ([#166](https://github.com/saymyframe/smf_flutter_cli/issues/166)). ([0c42e365](https://github.com/saymyframe/smf_flutter_cli/commit/0c42e36578dac19accdf3767c7a00a299f50fbf2))
 - **FIX**(go_router): show what push() and replace() ask for when go_router shows its error screen alone ([#165](https://github.com/saymyframe/smf_flutter_cli/issues/165)). ([c55c01e2](https://github.com/saymyframe/smf_flutter_cli/commit/c55c01e2c74ec839e11cef3d5a1bf8a07a7cbc5e))
 - **FIX**(go_router): keep the back button of the system from throwing on the error screen ([#161](https://github.com/saymyframe/smf_flutter_cli/issues/161)). ([5a933e9f](https://github.com/saymyframe/smf_flutter_cli/commit/5a933e9fd848545f747ea4c91749a7d8bcf7a6c7))
 - **FIX**(go_router): drop the pages of every branch when a guard closes and opens in one turn ([#157](https://github.com/saymyframe/smf_flutter_cli/issues/157)). ([976dbad8](https://github.com/saymyframe/smf_flutter_cli/commit/976dbad8458eda9cbaf2dfdb8b48b5008294362b))
 - **FEAT**(contracts): a condition that only some routes ask for ([#155](https://github.com/saymyframe/smf_flutter_cli/issues/155)). ([9c239fe1](https://github.com/saymyframe/smf_flutter_cli/commit/9c239fe105f8adbc30ae9c98cab63b26e1c234ed))
 - **BREAKING** **FEAT**(contracts,go_router): open the flow of a condition over the screen the user is on ([#163](https://github.com/saymyframe/smf_flutter_cli/issues/163)). ([b7f7e655](https://github.com/saymyframe/smf_flutter_cli/commit/b7f7e655374c8109c1daf255cdb43c80a6dc4c67))
 - **BREAKING** **FEAT**(contracts,onboarding): say when a guard is asked and whether it brings the user back ([#152](https://github.com/saymyframe/smf_flutter_cli/issues/152)). ([7b12df77](https://github.com/saymyframe/smf_flutter_cli/commit/7b12df77edbc4a785ae192b8c16bbca0523197ac))
 - **BREAKING** **FEAT**(contracts,onboarding): close the flow of a guard that allows ([#150](https://github.com/saymyframe/smf_flutter_cli/issues/150)). ([731e53f9](https://github.com/saymyframe/smf_flutter_cli/commit/731e53f9bf3c7147f8fa8c6e781788b1ee67b47f))

#### `smf_onboarding` - `v0.5.0`

 - **BREAKING** **FEAT**(contracts,onboarding): say when a guard is asked and whether it brings the user back ([#152](https://github.com/saymyframe/smf_flutter_cli/issues/152)). ([7b12df77](https://github.com/saymyframe/smf_flutter_cli/commit/7b12df77edbc4a785ae192b8c16bbca0523197ac))
 - **BREAKING** **FEAT**(contracts,onboarding): close the flow of a guard that allows ([#150](https://github.com/saymyframe/smf_flutter_cli/issues/150)). ([731e53f9](https://github.com/saymyframe/smf_flutter_cli/commit/731e53f9bf3c7147f8fa8c6e781788b1ee67b47f))

#### `smf_pipeline` - `v0.5.0`

 - **FIX**(contracts,go_router): open a page of the flow of a condition over the start screen when a link asks for it ([#166](https://github.com/saymyframe/smf_flutter_cli/issues/166)). ([0c42e365](https://github.com/saymyframe/smf_flutter_cli/commit/0c42e36578dac19accdf3767c7a00a299f50fbf2))
 - **FIX**(go_router): show what push() and replace() ask for when go_router shows its error screen alone ([#165](https://github.com/saymyframe/smf_flutter_cli/issues/165)). ([c55c01e2](https://github.com/saymyframe/smf_flutter_cli/commit/c55c01e2c74ec839e11cef3d5a1bf8a07a7cbc5e))
 - **FIX**(go_router): keep the back button of the system from throwing on the error screen ([#161](https://github.com/saymyframe/smf_flutter_cli/issues/161)). ([5a933e9f](https://github.com/saymyframe/smf_flutter_cli/commit/5a933e9fd848545f747ea4c91749a7d8bcf7a6c7))
 - **FIX**(go_router): drop the pages of every branch when a guard closes and opens in one turn ([#157](https://github.com/saymyframe/smf_flutter_cli/issues/157)). ([976dbad8](https://github.com/saymyframe/smf_flutter_cli/commit/976dbad8458eda9cbaf2dfdb8b48b5008294362b))
 - **FIX**(pipeline): check the machine for a module after the modules it depends on ([#151](https://github.com/saymyframe/smf_flutter_cli/issues/151)). ([494c1eb0](https://github.com/saymyframe/smf_flutter_cli/commit/494c1eb0839d4fba35eac6dca80203d416cabd9d))
 - **FEAT**(pipeline): list the steps left for later after the app is created, without a warning ([#176](https://github.com/saymyframe/smf_flutter_cli/issues/176)). ([571c0ace](https://github.com/saymyframe/smf_flutter_cli/commit/571c0acea10fc246ca3cb8dd81b2446d1ed9a00a))
 - **FEAT**(bloc,riverpod): tell in the agent note how a screen, shared state and an awaited call are written ([#172](https://github.com/saymyframe/smf_flutter_cli/issues/172)). ([6f819423](https://github.com/saymyframe/smf_flutter_cli/commit/6f8194238bcb957d19409d3acf867445e2b3989e))
 - **FEAT**(sign_in): add the account screen and the entry of the settings screen that leads to it ([#171](https://github.com/saymyframe/smf_flutter_cli/issues/171)). ([4d7fac2b](https://github.com/saymyframe/smf_flutter_cli/commit/4d7fac2bf04907ce9c9474b5accbca1247d3fed3))
 - **FEAT**(sign_in): add the module with the screens of sign-in, sign-up and password reset, in a bloc and a riverpod variant ([#170](https://github.com/saymyframe/smf_flutter_cli/issues/170)). ([bfcd9025](https://github.com/saymyframe/smf_flutter_cli/commit/bfcd9025f26b607315846995ed1a2006930a7a0f))
 - **FEAT**(firebase_auth): enable the sign-in methods in Firebase after flutterfire configure ([#168](https://github.com/saymyframe/smf_flutter_cli/issues/168)). ([1d4a1c27](https://github.com/saymyframe/smf_flutter_cli/commit/1d4a1c27b1ea1f63ef866081dbdaa5e5f3e49275))
 - **FEAT**(contracts): say how the auth role writes the mode of the app, for a tool that reads it ([#167](https://github.com/saymyframe/smf_flutter_cli/issues/167)). ([c61033c6](https://github.com/saymyframe/smf_flutter_cli/commit/c61033c65a401179eea8c5452e387b44a688047a))
 - **FEAT**(firebase_auth): provide the auth role with Firebase Authentication ([#162](https://github.com/saymyframe/smf_flutter_cli/issues/162)). ([c541d0d4](https://github.com/saymyframe/smf_flutter_cli/commit/c541d0d4b3ae3a23a148d61293c41338a1bf27a1))
 - **FEAT**(material_theme): give text fields the look of the theme ([#160](https://github.com/saymyframe/smf_flutter_cli/issues/160)). ([2d1d6a24](https://github.com/saymyframe/smf_flutter_cli/commit/2d1d6a2446b29a5a5486aba0a97d34909589186b))
 - **FEAT**(contracts): a condition that only some routes ask for ([#155](https://github.com/saymyframe/smf_flutter_cli/issues/155)). ([9c239fe1](https://github.com/saymyframe/smf_flutter_cli/commit/9c239fe105f8adbc30ae9c98cab63b26e1c234ed))
 - **FEAT**(cli): give the modes of a role option their apps with every module ([#154](https://github.com/saymyframe/smf_flutter_cli/issues/154)). ([19384819](https://github.com/saymyframe/smf_flutter_cli/commit/193848190a66b3301dfc20b4f430ae7e82a62519))
 - **FEAT**(contracts,pipeline): let a role option have modes, with a case of the harness for each ([#149](https://github.com/saymyframe/smf_flutter_cli/issues/149)). ([4fd6a70f](https://github.com/saymyframe/smf_flutter_cli/commit/4fd6a70fef36a8272c8565b8d0b2dea543b3d983))
 - **FEAT**(contracts,pipeline): a post-generation step that continues another may ask its own question ([#147](https://github.com/saymyframe/smf_flutter_cli/issues/147)). ([434fbb27](https://github.com/saymyframe/smf_flutter_cli/commit/434fbb27562d9085ad1d1a33061d8d872c3dab17))
 - **BREAKING** **FEAT**(contracts,go_router): open the flow of a condition over the screen the user is on ([#163](https://github.com/saymyframe/smf_flutter_cli/issues/163)). ([b7f7e655](https://github.com/saymyframe/smf_flutter_cli/commit/b7f7e655374c8109c1daf255cdb43c80a6dc4c67))
 - **BREAKING** **FEAT**(contracts,onboarding): say when a guard is asked and whether it brings the user back ([#152](https://github.com/saymyframe/smf_flutter_cli/issues/152)). ([7b12df77](https://github.com/saymyframe/smf_flutter_cli/commit/7b12df77edbc4a785ae192b8c16bbca0523197ac))
 - **BREAKING** **FEAT**(contracts,onboarding): close the flow of a guard that allows ([#150](https://github.com/saymyframe/smf_flutter_cli/issues/150)). ([731e53f9](https://github.com/saymyframe/smf_flutter_cli/commit/731e53f9bf3c7147f8fa8c6e781788b1ee67b47f))

#### `smf_sign_in` - `v0.5.0`

 - **FEAT**(contracts): warn of the destinations of an app without a main navigation ([#175](https://github.com/saymyframe/smf_flutter_cli/issues/175)). ([39a624ba](https://github.com/saymyframe/smf_flutter_cli/commit/39a624ba72cb4d4c878409f46bb8b266820d3ebd))
 - **FEAT**(sign_in): add the account screen and the entry of the settings screen that leads to it ([#171](https://github.com/saymyframe/smf_flutter_cli/issues/171)). ([4d7fac2b](https://github.com/saymyframe/smf_flutter_cli/commit/4d7fac2bf04907ce9c9474b5accbca1247d3fed3))
 - **FEAT**(sign_in): add the module with the screens of sign-in, sign-up and password reset, in a bloc and a riverpod variant ([#170](https://github.com/saymyframe/smf_flutter_cli/issues/170)). ([bfcd9025](https://github.com/saymyframe/smf_flutter_cli/commit/bfcd9025f26b607315846995ed1a2006930a7a0f))

#### `smf_firebase_auth` - `v0.5.0`

 - **FEAT**(pipeline): list the steps left for later after the app is created, without a warning ([#176](https://github.com/saymyframe/smf_flutter_cli/issues/176)). ([571c0ace](https://github.com/saymyframe/smf_flutter_cli/commit/571c0acea10fc246ca3cb8dd81b2446d1ed9a00a))
 - **FEAT**(firebase_auth): enable the sign-in methods in Firebase after flutterfire configure ([#168](https://github.com/saymyframe/smf_flutter_cli/issues/168)). ([1d4a1c27](https://github.com/saymyframe/smf_flutter_cli/commit/1d4a1c27b1ea1f63ef866081dbdaa5e5f3e49275))
 - **FEAT**(firebase_auth): provide the auth role with Firebase Authentication ([#162](https://github.com/saymyframe/smf_flutter_cli/issues/162)). ([c541d0d4](https://github.com/saymyframe/smf_flutter_cli/commit/c541d0d4b3ae3a23a148d61293c41338a1bf27a1))

#### `smf_bloc` - `v0.3.2`

 - **FEAT**(bloc,riverpod): tell in the agent note how a screen, shared state and an awaited call are written ([#172](https://github.com/saymyframe/smf_flutter_cli/issues/172)). ([6f819423](https://github.com/saymyframe/smf_flutter_cli/commit/6f8194238bcb957d19409d3acf867445e2b3989e))

#### `smf_firebase_core` - `v0.4.1`

 - **FIX**(pipeline): check the machine for a module after the modules it depends on ([#151](https://github.com/saymyframe/smf_flutter_cli/issues/151)). ([494c1eb0](https://github.com/saymyframe/smf_flutter_cli/commit/494c1eb0839d4fba35eac6dca80203d416cabd9d))
 - **FEAT**(pipeline): list the steps left for later after the app is created, without a warning ([#176](https://github.com/saymyframe/smf_flutter_cli/issues/176)). ([571c0ace](https://github.com/saymyframe/smf_flutter_cli/commit/571c0acea10fc246ca3cb8dd81b2446d1ed9a00a))
 - **FEAT**(firebase_core): a check of the version of the Firebase CLI for the modules that depend on it ([#146](https://github.com/saymyframe/smf_flutter_cli/issues/146)). ([b911fe46](https://github.com/saymyframe/smf_flutter_cli/commit/b911fe46304dabdc4460112d264e7e67191d17b4))

#### `smf_material_theme` - `v0.4.1`

 - **FEAT**(material_theme): give text fields the look of the theme ([#160](https://github.com/saymyframe/smf_flutter_cli/issues/160)). ([2d1d6a24](https://github.com/saymyframe/smf_flutter_cli/commit/2d1d6a2446b29a5a5486aba0a97d34909589186b))

#### `smf_riverpod` - `v0.3.2`

 - **FEAT**(bloc,riverpod): tell in the agent note how a screen, shared state and an awaited call are written ([#172](https://github.com/saymyframe/smf_flutter_cli/issues/172)). ([6f819423](https://github.com/saymyframe/smf_flutter_cli/commit/6f8194238bcb957d19409d3acf867445e2b3989e))

#### `smf_settings` - `v0.4.1`

 - **FEAT**(contracts): warn of the destinations of an app without a main navigation ([#175](https://github.com/saymyframe/smf_flutter_cli/issues/175)). ([39a624ba](https://github.com/saymyframe/smf_flutter_cli/commit/39a624ba72cb4d4c878409f46bb8b266820d3ebd))


## 2026-10-07

### Changes

---

Packages with breaking changes:

 - [`smf_bottom_tabs` - `v0.4.0`](#smf_bottom_tabs---v040)
 - [`smf_contracts` - `v0.4.0`](#smf_contracts---v040)
 - [`smf_contribution_engine` - `v0.3.0`](#smf_contribution_engine---v030)
 - [`smf_firebase_analytics` - `v0.4.0`](#smf_firebase_analytics---v040)
 - [`smf_firebase_core` - `v0.4.0`](#smf_firebase_core---v040)
 - [`smf_firebase_crashlytics` - `v0.4.0`](#smf_firebase_crashlytics---v040)
 - [`smf_flutter_cli` - `v0.4.0`](#smf_flutter_cli---v040)
 - [`smf_flutter_core` - `v0.4.0`](#smf_flutter_core---v040)
 - [`smf_get_it` - `v0.4.0`](#smf_get_it---v040)
 - [`smf_go_router` - `v0.4.0`](#smf_go_router---v040)
 - [`smf_home_flutter` - `v0.4.0`](#smf_home_flutter---v040)
 - [`smf_onboarding` - `v0.4.0`](#smf_onboarding---v040)
 - [`smf_pipeline` - `v0.4.0`](#smf_pipeline---v040)
 - [`smf_settings` - `v0.4.0`](#smf_settings---v040)

Packages with other changes:

 - [`smf_gen_l10n` - `v0.4.0`](#smf_gen_l10n---v040)
 - [`smf_material_theme` - `v0.4.0`](#smf_material_theme---v040)
 - [`smf_shared_preferences` - `v0.4.0`](#smf_shared_preferences---v040)
 - [`smf_bloc` - `v0.3.1`](#smf_bloc---v031)
 - [`smf_event_bus` - `v0.3.1`](#smf_event_bus---v031)
 - [`smf_riverpod` - `v0.3.1`](#smf_riverpod---v031)

---

#### `smf_bottom_tabs` - `v0.4.0`

 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**(bottom_tabs,material_theme): draw the bar of the tabs without an indicator, in the colours of the theme ([#136](https://github.com/saymyframe/smf_flutter_cli/issues/136)). ([23fcbb77](https://github.com/saymyframe/smf_flutter_cli/commit/23fcbb77e944a679bdaa391c885c2a76734c8648))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **BREAKING** **FEAT**(contracts,go_router,bottom_tabs,home,settings): label the destinations in the language of the app ([#127](https://github.com/saymyframe/smf_flutter_cli/issues/127)). ([7cc173f0](https://github.com/saymyframe/smf_flutter_cli/commit/7cc173f0756807c274a98bfceeac3b8db99bb835))

#### `smf_contracts` - `v0.4.0`

 - **REFACTOR**(contracts,pipeline,cli): split the functions that SonarCloud finds too complex. ([c3f5aadc](https://github.com/saymyframe/smf_flutter_cli/commit/c3f5aadc0ea6cf6458aa189cdd2936d850c4d1b9))
 - **FIX**(contracts): tell that a dispose function gets its service, not the dependencies ([#84](https://github.com/saymyframe/smf_flutter_cli/issues/84)). ([433f5709](https://github.com/saymyframe/smf_flutter_cli/commit/433f57091e512f8b5c60eb98a16835901be5543f))
 - **FIX**(contracts,shared_preferences): correct the texts for coding agents and the READMEs that the reviews found wrong ([#132](https://github.com/saymyframe/smf_flutter_cli/issues/132)). ([7f936e51](https://github.com/saymyframe/smf_flutter_cli/commit/7f936e51b2f2ae2f80eba144f5cf29ae5d7101f9))
 - **FIX**(contracts): say that on<T>() delivers the events fired once its stream is listened to. ([06668c45](https://github.com/saymyframe/smf_flutter_cli/commit/06668c45dd58e3d7de05b71f89c8eb474920ac5b))
 - **FIX**(go_router): call each listener of the screen on its own. ([8b44ecd1](https://github.com/saymyframe/smf_flutter_cli/commit/8b44ecd1e02ca5aa01b12f0dbbaba4937c68972e))
 - **FIX**(cli,ci): stop a timed-out command before the processes it started, and annotate failed tests ([#54](https://github.com/saymyframe/smf_flutter_cli/issues/54)). ([a3fa33b2](https://github.com/saymyframe/smf_flutter_cli/commit/a3fa33b2a3729986299795fa0f7af1a5a5db54ca))
 - **FIX**(contracts): leave out a provider of analytics or crash reporting that fails to be created. ([52d5b07b](https://github.com/saymyframe/smf_flutter_cli/commit/52d5b07b6804f1459eec52cbd6f880b4b1d57df7))
 - **FIX**(contracts): give each analytics service a copy of its own of the parameters. ([21c6ca39](https://github.com/saymyframe/smf_flutter_cli/commit/21c6ca39980e3af0446b053dac01267fd26788de))
 - **FIX**(contracts): keep one provider of analytics or crash reporting from failing the others. ([42c8db26](https://github.com/saymyframe/smf_flutter_cli/commit/42c8db26e9c68c8733bf2d4dcd9e4eb195d861ab))
 - **FEAT**(pipeline): check the notes of roles against their providers, and require a note from every role and module ([#131](https://github.com/saymyframe/smf_flutter_cli/issues/131)). ([2980ddc1](https://github.com/saymyframe/smf_flutter_cli/commit/2980ddc13ff7a77be5122b4fe4515ebaa1e1eb70))
 - **FEAT**(contracts): guarantee a MaterialApp at the root of the app ([#57](https://github.com/saymyframe/smf_flutter_cli/issues/57)). ([5bc4f0b8](https://github.com/saymyframe/smf_flutter_cli/commit/5bc4f0b8b7f5c7ca003f007b1fb2a711beef7289))
 - **FEAT**(contracts,settings): describe the settings screen in the guide for coding agents ([#129](https://github.com/saymyframe/smf_flutter_cli/issues/129)). ([f6353e4d](https://github.com/saymyframe/smf_flutter_cli/commit/f6353e4d8a864949a5b58ce78b8e3c4ddeff7175))
 - **FEAT**(contracts): remember the language of the app and let the user choose it in the settings ([#120](https://github.com/saymyframe/smf_flutter_cli/issues/120)). ([9f3c847b](https://github.com/saymyframe/smf_flutter_cli/commit/9f3c847bc372a9b6a1d852d7cf6da2a69f172afe))
 - **FEAT**(contracts): tell coding agents about the guards of the routes ([#119](https://github.com/saymyframe/smf_flutter_cli/issues/119)). ([262427e6](https://github.com/saymyframe/smf_flutter_cli/commit/262427e68aa737aa812241867507fbdc48729668))
 - **FEAT**(gen_l10n): provide the localization role with gen-l10n of Flutter ([#117](https://github.com/saymyframe/smf_flutter_cli/issues/117)). ([36afeb32](https://github.com/saymyframe/smf_flutter_cli/commit/36afeb32e8e21c1a14fb4345bbbbcd252bd7260a))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **FEAT**(contracts): add the theme role ([#112](https://github.com/saymyframe/smf_flutter_cli/issues/112)). ([822056da](https://github.com/saymyframe/smf_flutter_cli/commit/822056daf2695b8007e30ade24213b4c6252bebf))
 - **FEAT**(shared_preferences): add the module that keeps the preferences with shared_preferences ([#113](https://github.com/saymyframe/smf_flutter_cli/issues/113)). ([170c9ff3](https://github.com/saymyframe/smf_flutter_cli/commit/170c9ff307d0bc7a766d4434ec0c46ef572fe6bf))
 - **FEAT**(contracts): check that the provider of the DI role renders every registration ([#90](https://github.com/saymyframe/smf_flutter_cli/issues/90)). ([e905d406](https://github.com/saymyframe/smf_flutter_cli/commit/e905d40625a8ae674c94aa8ee74fe1ab548bd3d6))
 - **FEAT**(contracts): add guards of routes to the router role ([#109](https://github.com/saymyframe/smf_flutter_cli/issues/109)). ([b86cb319](https://github.com/saymyframe/smf_flutter_cli/commit/b86cb3193872185840b001f9a9236dde6f0049f7))
 - **FEAT**(contracts,pipeline): add the localization role ([#107](https://github.com/saymyframe/smf_flutter_cli/issues/107)). ([84091023](https://github.com/saymyframe/smf_flutter_cli/commit/840910231936c42fa783f9f9b9a430610a52e003))
 - **FEAT**(contracts): add the preferences role for the settings of the app that are no secret ([#106](https://github.com/saymyframe/smf_flutter_cli/issues/106)). ([3304ebd2](https://github.com/saymyframe/smf_flutter_cli/commit/3304ebd267731bb624d61d13c5823ace4cfd5b45))
 - **FEAT**(contracts): add the settings screen role ([#105](https://github.com/saymyframe/smf_flutter_cli/issues/105)). ([4577c781](https://github.com/saymyframe/smf_flutter_cli/commit/4577c78121add85f715677fd4b8d20b19bf6f348))
 - **FEAT**(contracts,pipeline): let a brick variable depend on the presence of a role ([#104](https://github.com/saymyframe/smf_flutter_cli/issues/104)). ([02677b81](https://github.com/saymyframe/smf_flutter_cli/commit/02677b814381632ea0400126ef59c1ab0c188d76))
 - **FEAT**(contracts): add the guide for coding agents to the app entry role ([#110](https://github.com/saymyframe/smf_flutter_cli/issues/110)). ([92b78ad8](https://github.com/saymyframe/smf_flutter_cli/commit/92b78ad863e409806ce491ea463de45c01503030))
 - **FEAT**(contracts,pipeline): check that a provider of the app entry creates the root where the arguments of the modules read its context ([#101](https://github.com/saymyframe/smf_flutter_cli/issues/101)). ([78293c3c](https://github.com/saymyframe/smf_flutter_cli/commit/78293c3c881dd5471f5b9cce2445a7d437922b0c))
 - **FEAT**(contracts): let the root MaterialApp take themeMode and locale from its context ([#100](https://github.com/saymyframe/smf_flutter_cli/issues/100)). ([3a10b311](https://github.com/saymyframe/smf_flutter_cli/commit/3a10b311d6ea8e5f1a29764c5fa9d90cb093aeb3))
 - **FEAT**(contracts): check that the tags of the phases of start-up are in the body of bootstrap(). ([149aede7](https://github.com/saymyframe/smf_flutter_cli/commit/149aede761f3ed27bc5890675b7056b5315aea60))
 - **FEAT**(settings,contracts): show the settings as one group, the theme modes as segments and the languages in a sheet ([#140](https://github.com/saymyframe/smf_flutter_cli/issues/140)). ([72a29d05](https://github.com/saymyframe/smf_flutter_cli/commit/72a29d05024e6a5f7326e1c446d9b6833d4a9054))
 - **FEAT**(contracts,pipeline): let a render hook generate files of the app ([#102](https://github.com/saymyframe/smf_flutter_cli/issues/102)). ([620eb402](https://github.com/saymyframe/smf_flutter_cli/commit/620eb40246af1db18d9a139e67eb39a823c1ce87))
 - **DOCS**(readme): add the SonarCloud coverage badge ([#99](https://github.com/saymyframe/smf_flutter_cli/issues/99)). ([39c28873](https://github.com/saymyframe/smf_flutter_cli/commit/39c288733a22495b6b90ef6afc67d89704eefcee))
 - **BREAKING** **FEAT**(contracts,flutter_core,home,onboarding,settings): take the symbol of the app and the icons of the status bar from one place each ([#143](https://github.com/saymyframe/smf_flutter_cli/issues/143)). ([43a87a36](https://github.com/saymyframe/smf_flutter_cli/commit/43a87a36c3d847dc1398f415ec64de46a3a1a177))
 - **BREAKING** **FEAT**(contracts): continue a post-generation step of another module by its id ([#89](https://github.com/saymyframe/smf_flutter_cli/issues/89)). ([cfce8114](https://github.com/saymyframe/smf_flutter_cli/commit/cfce8114f4c1299d98ea3150695c79ae8c8065c8))
 - **BREAKING** **FEAT**(contracts): let one contributor give the supported locales of the root MaterialApp ([#121](https://github.com/saymyframe/smf_flutter_cli/issues/121)). ([5a440409](https://github.com/saymyframe/smf_flutter_cli/commit/5a4404090da4cfe0892df42916c1b6f1275b3b44))
 - **BREAKING** **FEAT**(contracts): drop the factory parameters of the DI role ([#64](https://github.com/saymyframe/smf_flutter_cli/issues/64)). ([0c8bc398](https://github.com/saymyframe/smf_flutter_cli/commit/0c8bc3981842e961f69cb4b21a0b26a10feca74d))
 - **BREAKING** **FEAT**(contracts): require the getters that code of a role reads, such as the navigation of the AppShell ([#69](https://github.com/saymyframe/smf_flutter_cli/issues/69)). ([5e5301d8](https://github.com/saymyframe/smf_flutter_cli/commit/5e5301d82120389548d59a8cb44547a71f2f2755))
 - **BREAKING** **FEAT**(contracts): keep the platforms of the app in AppIdentity ([#58](https://github.com/saymyframe/smf_flutter_cli/issues/58)). ([eb1225ce](https://github.com/saymyframe/smf_flutter_cli/commit/eb1225cea24a9a4e6d5cc0375532ada7d71af96a))
 - **BREAKING** **FEAT**(contracts,go_router,bottom_tabs,home,settings): label the destinations in the language of the app ([#127](https://github.com/saymyframe/smf_flutter_cli/issues/127)). ([7cc173f0](https://github.com/saymyframe/smf_flutter_cli/commit/7cc173f0756807c274a98bfceeac3b8db99bb835))
 - **BREAKING** **FEAT**(contracts): move the composition file out of the core into the DI role ([#56](https://github.com/saymyframe/smf_flutter_cli/issues/56)). ([84e85d07](https://github.com/saymyframe/smf_flutter_cli/commit/84e85d079b01150ee28405eaea42c599f7278c38))
 - **BREAKING** **FEAT**(contracts): require resetDependencies() of the providers of the DI role. ([9911bf11](https://github.com/saymyframe/smf_flutter_cli/commit/9911bf11bdfc654f284cdfaac5015b3ce690dee2))

#### `smf_contribution_engine` - `v0.3.0`

 - **REFACTOR**(contribution_engine): find the body of a method or of a function in one place. ([81e3196f](https://github.com/saymyframe/smf_flutter_cli/commit/81e3196f366fe085e097c82fe245fbfcfbf37c6b))
 - **BREAKING** **REFACTOR**(contribution_engine): patch Dart files with the AST of analyzer 13, which it now needs. ([ca9792f2](https://github.com/saymyframe/smf_flutter_cli/commit/ca9792f20a6b90c8d35c2bb59ba2962e0b429c99))

#### `smf_firebase_analytics` - `v0.4.0`

 - **FIX**(contracts): leave out a provider of analytics or crash reporting that fails to be created. ([52d5b07b](https://github.com/saymyframe/smf_flutter_cli/commit/52d5b07b6804f1459eec52cbd6f880b4b1d57df7))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **BREAKING** **TEST**(cli): run the app tests with the platform mocks of every module of the app, next to other providers of their roles ([#75](https://github.com/saymyframe/smf_flutter_cli/issues/75)). ([87001859](https://github.com/saymyframe/smf_flutter_cli/commit/87001859841890e28f3a9ab2ba685ee32c9bdd87))
 - **BREAKING** **FEAT**(contracts,go_router,bottom_tabs,home,settings): label the destinations in the language of the app ([#127](https://github.com/saymyframe/smf_flutter_cli/issues/127)). ([7cc173f0](https://github.com/saymyframe/smf_flutter_cli/commit/7cc173f0756807c274a98bfceeac3b8db99bb835))

#### `smf_firebase_core` - `v0.4.0`

 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **FEAT**(firebase_crashlytics): fix the build phase of Crashlytics from its own module. ([4302a13c](https://github.com/saymyframe/smf_flutter_cli/commit/4302a13c2b7eb657e689f16fe51042eff7d117f7))
 - **FEAT**(cli): fan out the jobs of CI over a pairwise covering of the apps and shards of the matrices ([#76](https://github.com/saymyframe/smf_flutter_cli/issues/76)). ([423d6056](https://github.com/saymyframe/smf_flutter_cli/commit/423d60567ffaba2ef372eff6a4ef1dfe9c6e76dc))
 - **BREAKING** **TEST**(cli): run the app tests with the platform mocks of every module of the app, next to other providers of their roles ([#75](https://github.com/saymyframe/smf_flutter_cli/issues/75)). ([87001859](https://github.com/saymyframe/smf_flutter_cli/commit/87001859841890e28f3a9ab2ba685ee32c9bdd87))
 - **BREAKING** **FEAT**(contracts): continue a post-generation step of another module by its id ([#89](https://github.com/saymyframe/smf_flutter_cli/issues/89)). ([cfce8114](https://github.com/saymyframe/smf_flutter_cli/commit/cfce8114f4c1299d98ea3150695c79ae8c8065c8))
 - **BREAKING** **FEAT**(contracts): keep the platforms of the app in AppIdentity ([#58](https://github.com/saymyframe/smf_flutter_cli/issues/58)). ([eb1225ce](https://github.com/saymyframe/smf_flutter_cli/commit/eb1225cea24a9a4e6d5cc0375532ada7d71af96a))

#### `smf_firebase_crashlytics` - `v0.4.0`

 - **FIX**(contracts): leave out a provider of analytics or crash reporting that fails to be created. ([52d5b07b](https://github.com/saymyframe/smf_flutter_cli/commit/52d5b07b6804f1459eec52cbd6f880b4b1d57df7))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **FEAT**(firebase_crashlytics): fix the build phase of Crashlytics from its own module. ([4302a13c](https://github.com/saymyframe/smf_flutter_cli/commit/4302a13c2b7eb657e689f16fe51042eff7d117f7))
 - **BREAKING** **TEST**(cli): run the app tests with the platform mocks of every module of the app, next to other providers of their roles ([#75](https://github.com/saymyframe/smf_flutter_cli/issues/75)). ([87001859](https://github.com/saymyframe/smf_flutter_cli/commit/87001859841890e28f3a9ab2ba685ee32c9bdd87))

#### `smf_flutter_cli` - `v0.4.0`

 - **REFACTOR**(cli): take the hook request of an app of the matrix from the result of its case. ([dca8e7a5](https://github.com/saymyframe/smf_flutter_cli/commit/dca8e7a57beee67c1912c04641d9942a1dbcc88d))
 - **REFACTOR**(go_router): write AppShell with the name of the layout role ([#63](https://github.com/saymyframe/smf_flutter_cli/issues/63)). ([a1f8ed28](https://github.com/saymyframe/smf_flutter_cli/commit/a1f8ed28e19ffa88bd6dbe63678761139bdccc73))
 - **REFACTOR**(contracts,pipeline,cli): split the functions that SonarCloud finds too complex. ([c3f5aadc](https://github.com/saymyframe/smf_flutter_cli/commit/c3f5aadc0ea6cf6458aa189cdd2936d850c4d1b9))
 - **REFACTOR**(cli): split the two functions of the covering that SonarCloud finds too complex. ([eda050db](https://github.com/saymyframe/smf_flutter_cli/commit/eda050db531140a78dbffb12aa8814f4fda1d8ea))
 - **FIX**(cli): draw the frame of the closing note straight in every terminal ([#133](https://github.com/saymyframe/smf_flutter_cli/issues/133)). ([ba84f066](https://github.com/saymyframe/smf_flutter_cli/commit/ba84f066bf42ece456016dc957a833a541f638db))
 - **FIX**(contracts): keep one provider of analytics or crash reporting from failing the others. ([42c8db26](https://github.com/saymyframe/smf_flutter_cli/commit/42c8db26e9c68c8733bf2d4dcd9e4eb195d861ab))
 - **FIX**(contracts,shared_preferences): correct the texts for coding agents and the READMEs that the reviews found wrong ([#132](https://github.com/saymyframe/smf_flutter_cli/issues/132)). ([7f936e51](https://github.com/saymyframe/smf_flutter_cli/commit/7f936e51b2f2ae2f80eba144f5cf29ae5d7101f9))
 - **FIX**(ci): check that the apps start on devices without the connection of flutter test ([#48](https://github.com/saymyframe/smf_flutter_cli/issues/48)). ([05628617](https://github.com/saymyframe/smf_flutter_cli/commit/05628617185e55a75a3ad318570351ec067d6aa5))
 - **FIX**(cli,ci): stop a timed-out command before the processes it started, and annotate failed tests ([#54](https://github.com/saymyframe/smf_flutter_cli/issues/54)). ([a3fa33b2](https://github.com/saymyframe/smf_flutter_cli/commit/a3fa33b2a3729986299795fa0f7af1a5a5db54ca))
 - **FIX**(go_router): complete push() with the value of its page after a refresh ([#71](https://github.com/saymyframe/smf_flutter_cli/issues/71)). ([ae37c5de](https://github.com/saymyframe/smf_flutter_cli/commit/ae37c5de79b6d387ea3f392461d3ebf5c2c2b9d6))
 - **FIX**(contracts): leave out a provider of analytics or crash reporting that fails to be created. ([52d5b07b](https://github.com/saymyframe/smf_flutter_cli/commit/52d5b07b6804f1459eec52cbd6f880b4b1d57df7))
 - **FIX**(go_router): call each listener of the screen on its own. ([8b44ecd1](https://github.com/saymyframe/smf_flutter_cli/commit/8b44ecd1e02ca5aa01b12f0dbbaba4937c68972e))
 - **FIX**(contracts): say that on<T>() delivers the events fired once its stream is listened to. ([06668c45](https://github.com/saymyframe/smf_flutter_cli/commit/06668c45dd58e3d7de05b71f89c8eb474920ac5b))
 - **FIX**(contracts): give each analytics service a copy of its own of the parameters. ([21c6ca39](https://github.com/saymyframe/smf_flutter_cli/commit/21c6ca39980e3af0446b053dac01267fd26788de))
 - **FEAT**(contracts): remember the language of the app and let the user choose it in the settings ([#120](https://github.com/saymyframe/smf_flutter_cli/issues/120)). ([9f3c847b](https://github.com/saymyframe/smf_flutter_cli/commit/9f3c847bc372a9b6a1d852d7cf6da2a69f172afe))
 - **FEAT**(material_theme): add the module of the Material 3 theme ([#123](https://github.com/saymyframe/smf_flutter_cli/issues/123)). ([9801be57](https://github.com/saymyframe/smf_flutter_cli/commit/9801be57a9523db6cfa1a3ae2a29199c0dd2d0f9))
 - **FEAT**(bottom_tabs,material_theme): draw the bar of the tabs without an indicator, in the colours of the theme ([#136](https://github.com/saymyframe/smf_flutter_cli/issues/136)). ([23fcbb77](https://github.com/saymyframe/smf_flutter_cli/commit/23fcbb77e944a679bdaa391c885c2a76734c8648))
 - **FEAT**(onboarding): show the pages as cells of the periodic table, with motion ([#137](https://github.com/saymyframe/smf_flutter_cli/issues/137)). ([875e738a](https://github.com/saymyframe/smf_flutter_cli/commit/875e738a10c4a002588684119da265d37f9f7a11))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **FEAT**(shared_preferences): add the module that keeps the preferences with shared_preferences ([#113](https://github.com/saymyframe/smf_flutter_cli/issues/113)). ([170c9ff3](https://github.com/saymyframe/smf_flutter_cli/commit/170c9ff307d0bc7a766d4434ec0c46ef572fe6bf))
 - **FEAT**(contracts): add the guide for coding agents to the app entry role ([#110](https://github.com/saymyframe/smf_flutter_cli/issues/110)). ([92b78ad8](https://github.com/saymyframe/smf_flutter_cli/commit/92b78ad863e409806ce491ea463de45c01503030))
 - **FEAT**(settings): add the settings module, a screen for the entries of the modules ([#108](https://github.com/saymyframe/smf_flutter_cli/issues/108)). ([72264395](https://github.com/saymyframe/smf_flutter_cli/commit/722643958073a814660bbf51bd7eb4352dad40e7))
 - **FEAT**(contracts): add the preferences role for the settings of the app that are no secret ([#106](https://github.com/saymyframe/smf_flutter_cli/issues/106)). ([3304ebd2](https://github.com/saymyframe/smf_flutter_cli/commit/3304ebd267731bb624d61d13c5823ace4cfd5b45))
 - **FEAT**(cli): fan out the jobs of CI over a pairwise covering of the apps and shards of the matrices ([#76](https://github.com/saymyframe/smf_flutter_cli/issues/76)). ([423d6056](https://github.com/saymyframe/smf_flutter_cli/commit/423d60567ffaba2ef372eff6a4ef1dfe9c6e76dc))
 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**(material_theme): give the themes a palette, text styles and a bundled font ([#135](https://github.com/saymyframe/smf_flutter_cli/issues/135)). ([f9c6a279](https://github.com/saymyframe/smf_flutter_cli/commit/f9c6a279d9c5fd245d0dded9dca85e028455a934))
 - **FEAT**(home): welcome the developer of the app on the start screen ([#138](https://github.com/saymyframe/smf_flutter_cli/issues/138)). ([0f0c7c86](https://github.com/saymyframe/smf_flutter_cli/commit/0f0c7c864e8b3877c988e905450a968219be054a))
 - **FEAT**(cli): add the tests of the matrix to an app with every module by its name. ([eb20aa70](https://github.com/saymyframe/smf_flutter_cli/commit/eb20aa70053f25ee4ee1787a87865a9048f714e2))
 - **FEAT**(cli): run the probes of the tests of the roles in the start check. ([f7faea4e](https://github.com/saymyframe/smf_flutter_cli/commit/f7faea4e0f5c4553e7cc4f2bad9d12d6efba8ca2))
 - **FEAT**(cli): make an app whose tests must fail an app with every module of its registry. ([86aeabe7](https://github.com/saymyframe/smf_flutter_cli/commit/86aeabe7c23400e36120d36064abe74d72ae183c))
 - **FEAT**(settings,contracts): show the settings as one group, the theme modes as segments and the languages in a sheet ([#140](https://github.com/saymyframe/smf_flutter_cli/issues/140)). ([72a29d05](https://github.com/saymyframe/smf_flutter_cli/commit/72a29d05024e6a5f7326e1c446d9b6833d4a9054))
 - **FEAT**(cli): check that apps of the matrix fail as expected. ([e59e043c](https://github.com/saymyframe/smf_flutter_cli/commit/e59e043ca961d43c8a557f44260388be5f8ada4f))
 - **FEAT**(onboarding): add the onboarding of the first run ([#126](https://github.com/saymyframe/smf_flutter_cli/issues/126)). ([009d74d1](https://github.com/saymyframe/smf_flutter_cli/commit/009d74d11fad0840b883e5cd601872e4d6441700))
 - **FEAT**(pipeline): check that the code of modules takes the names of the classes of roles from the roles, in the fixtures too ([#86](https://github.com/saymyframe/smf_flutter_cli/issues/86)). ([64d130c8](https://github.com/saymyframe/smf_flutter_cli/commit/64d130c829fd87be8924773737237caf29be4923))
 - **FEAT**(contracts,settings): describe the settings screen in the guide for coding agents ([#129](https://github.com/saymyframe/smf_flutter_cli/issues/129)). ([f6353e4d](https://github.com/saymyframe/smf_flutter_cli/commit/f6353e4d8a864949a5b58ce78b8e3c4ddeff7175))
 - **FEAT**(firebase_crashlytics): fix the build phase of Crashlytics from its own module. ([4302a13c](https://github.com/saymyframe/smf_flutter_cli/commit/4302a13c2b7eb657e689f16fe51042eff7d117f7))
 - **FEAT**(cli): write files that the matrix generates from the data of the roles next to the app tests. ([62459045](https://github.com/saymyframe/smf_flutter_cli/commit/624590453f8948317a86e5040c0eef1d69397f23))
 - **FEAT**(settings): read the title of the settings screen in the language of the app ([#128](https://github.com/saymyframe/smf_flutter_cli/issues/128)). ([493dff7b](https://github.com/saymyframe/smf_flutter_cli/commit/493dff7bdb396a6d4ee89cb5220fad22fa9f68bc))
 - **FEAT**(pipeline): check the notes of roles against their providers, and require a note from every role and module ([#131](https://github.com/saymyframe/smf_flutter_cli/issues/131)). ([2980ddc1](https://github.com/saymyframe/smf_flutter_cli/commit/2980ddc13ff7a77be5122b4fe4515ebaa1e1eb70))
 - **FEAT**(gen_l10n): provide the localization role with gen-l10n of Flutter ([#117](https://github.com/saymyframe/smf_flutter_cli/issues/117)). ([36afeb32](https://github.com/saymyframe/smf_flutter_cli/commit/36afeb32e8e21c1a14fb4345bbbbcd252bd7260a))
 - **DOCS**: describe the probes of the roles that the start check runs on devices. ([64fa6e24](https://github.com/saymyframe/smf_flutter_cli/commit/64fa6e24b23db5569227cb02c419949529afbc9e))
 - **DOCS**: describe the plan of CI and the checks of the app tests as they are ([#81](https://github.com/saymyframe/smf_flutter_cli/issues/81)). ([629321e9](https://github.com/saymyframe/smf_flutter_cli/commit/629321e9fb7a4632818d04aa556e73f1c1e3d747))
 - **DOCS**(cli): show the generated app in the READMEs and among the screenshots on pub.dev ([#141](https://github.com/saymyframe/smf_flutter_cli/issues/141)). ([76fef2e2](https://github.com/saymyframe/smf_flutter_cli/commit/76fef2e23be7731095d652f81c41737aa04a1ee0))
 - **BREAKING** **TEST**(cli): run the app tests with the platform mocks of every module of the app, next to other providers of their roles ([#75](https://github.com/saymyframe/smf_flutter_cli/issues/75)). ([87001859](https://github.com/saymyframe/smf_flutter_cli/commit/87001859841890e28f3a9ab2ba685ee32c9bdd87))
 - **BREAKING** **REFACTOR**(cli): group the apps that runMatrix and createEveryModuleApps take into one parameter each ([#97](https://github.com/saymyframe/smf_flutter_cli/issues/97)). ([d60801f2](https://github.com/saymyframe/smf_flutter_cli/commit/d60801f2871dd68eea6b8dddc5339462e02ed280))
 - **BREAKING** **FEAT**(contracts): continue a post-generation step of another module by its id ([#89](https://github.com/saymyframe/smf_flutter_cli/issues/89)). ([cfce8114](https://github.com/saymyframe/smf_flutter_cli/commit/cfce8114f4c1299d98ea3150695c79ae8c8065c8))
 - **BREAKING** **FEAT**(pipeline): build the cases of the roles a module uses with each of their providers ([#88](https://github.com/saymyframe/smf_flutter_cli/issues/88)). ([f5ecbb45](https://github.com/saymyframe/smf_flutter_cli/commit/f5ecbb45eb715f4237a57fb57bef124ef73a6b4a))
 - **BREAKING** **FEAT**(contracts): drop the factory parameters of the DI role ([#64](https://github.com/saymyframe/smf_flutter_cli/issues/64)). ([0c8bc398](https://github.com/saymyframe/smf_flutter_cli/commit/0c8bc3981842e961f69cb4b21a0b26a10feca74d))
 - **BREAKING** **FEAT**(contracts): keep the platforms of the app in AppIdentity ([#58](https://github.com/saymyframe/smf_flutter_cli/issues/58)). ([eb1225ce](https://github.com/saymyframe/smf_flutter_cli/commit/eb1225cea24a9a4e6d5cc0375532ada7d71af96a))
 - **BREAKING** **FEAT**(contracts,flutter_core,home,onboarding,settings): take the symbol of the app and the icons of the status bar from one place each ([#143](https://github.com/saymyframe/smf_flutter_cli/issues/143)). ([43a87a36](https://github.com/saymyframe/smf_flutter_cli/commit/43a87a36c3d847dc1398f415ec64de46a3a1a177))
 - **BREAKING** **FEAT**(contracts,go_router,bottom_tabs,home,settings): label the destinations in the language of the app ([#127](https://github.com/saymyframe/smf_flutter_cli/issues/127)). ([7cc173f0](https://github.com/saymyframe/smf_flutter_cli/commit/7cc173f0756807c274a98bfceeac3b8db99bb835))
 - **BREAKING** **FEAT**(contracts): require resetDependencies() of the providers of the DI role. ([9911bf11](https://github.com/saymyframe/smf_flutter_cli/commit/9911bf11bdfc654f284cdfaac5015b3ce690dee2))

#### `smf_flutter_core` - `v0.4.0`

 - **FIX**(ci): check that the apps start on devices without the connection of flutter test ([#48](https://github.com/saymyframe/smf_flutter_cli/issues/48)). ([05628617](https://github.com/saymyframe/smf_flutter_cli/commit/05628617185e55a75a3ad318570351ec067d6aa5))
 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **FEAT**(contracts): add the guide for coding agents to the app entry role ([#110](https://github.com/saymyframe/smf_flutter_cli/issues/110)). ([92b78ad8](https://github.com/saymyframe/smf_flutter_cli/commit/92b78ad863e409806ce491ea463de45c01503030))
 - **FEAT**(contracts): let the root MaterialApp take themeMode and locale from its context ([#100](https://github.com/saymyframe/smf_flutter_cli/issues/100)). ([3a10b311](https://github.com/saymyframe/smf_flutter_cli/commit/3a10b311d6ea8e5f1a29764c5fa9d90cb093aeb3))
 - **DOCS**: say that smf create adds a provider by itself only while it is the only one ([#55](https://github.com/saymyframe/smf_flutter_cli/issues/55)). ([4d1097d4](https://github.com/saymyframe/smf_flutter_cli/commit/4d1097d48e4bab3f86748b5764d33975614be933))
 - **BREAKING** **FEAT**(contracts,flutter_core,home,onboarding,settings): take the symbol of the app and the icons of the status bar from one place each ([#143](https://github.com/saymyframe/smf_flutter_cli/issues/143)). ([43a87a36](https://github.com/saymyframe/smf_flutter_cli/commit/43a87a36c3d847dc1398f415ec64de46a3a1a177))
 - **BREAKING** **FEAT**(contracts): keep the platforms of the app in AppIdentity ([#58](https://github.com/saymyframe/smf_flutter_cli/issues/58)). ([eb1225ce](https://github.com/saymyframe/smf_flutter_cli/commit/eb1225cea24a9a4e6d5cc0375532ada7d71af96a))

#### `smf_get_it` - `v0.4.0`

 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **DOCS**: say that smf create adds a provider by itself only while it is the only one ([#55](https://github.com/saymyframe/smf_flutter_cli/issues/55)). ([4d1097d4](https://github.com/saymyframe/smf_flutter_cli/commit/4d1097d48e4bab3f86748b5764d33975614be933))
 - **BREAKING** **FEAT**(contracts): require resetDependencies() of the providers of the DI role. ([9911bf11](https://github.com/saymyframe/smf_flutter_cli/commit/9911bf11bdfc654f284cdfaac5015b3ce690dee2))
 - **BREAKING** **FEAT**(contracts): drop the factory parameters of the DI role ([#64](https://github.com/saymyframe/smf_flutter_cli/issues/64)). ([0c8bc398](https://github.com/saymyframe/smf_flutter_cli/commit/0c8bc3981842e961f69cb4b21a0b26a10feca74d))

#### `smf_go_router` - `v0.4.0`

 - **REFACTOR**(go_router): write AppShell with the name of the layout role ([#63](https://github.com/saymyframe/smf_flutter_cli/issues/63)). ([a1f8ed28](https://github.com/saymyframe/smf_flutter_cli/commit/a1f8ed28e19ffa88bd6dbe63678761139bdccc73))
 - **FIX**(go_router): call each listener of the screen on its own. ([8b44ecd1](https://github.com/saymyframe/smf_flutter_cli/commit/8b44ecd1e02ca5aa01b12f0dbbaba4937c68972e))
 - **FIX**(go_router): complete push() with the value of its page after a refresh ([#71](https://github.com/saymyframe/smf_flutter_cli/issues/71)). ([ae37c5de](https://github.com/saymyframe/smf_flutter_cli/commit/ae37c5de79b6d387ea3f392461d3ebf5c2c2b9d6))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **FEAT**(go_router): ask the guards of the routes ([#111](https://github.com/saymyframe/smf_flutter_cli/issues/111)). ([ea4d43f6](https://github.com/saymyframe/smf_flutter_cli/commit/ea4d43f6d39d8036c3763ba01235638adbdb09ee))
 - **DOCS**: say that smf create adds a provider by itself only while it is the only one ([#55](https://github.com/saymyframe/smf_flutter_cli/issues/55)). ([4d1097d4](https://github.com/saymyframe/smf_flutter_cli/commit/4d1097d48e4bab3f86748b5764d33975614be933))
 - **BREAKING** **FEAT**(contracts,go_router,bottom_tabs,home,settings): label the destinations in the language of the app ([#127](https://github.com/saymyframe/smf_flutter_cli/issues/127)). ([7cc173f0](https://github.com/saymyframe/smf_flutter_cli/commit/7cc173f0756807c274a98bfceeac3b8db99bb835))

#### `smf_home_flutter` - `v0.4.0`

 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**(home): welcome the developer of the app on the start screen ([#138](https://github.com/saymyframe/smf_flutter_cli/issues/138)). ([0f0c7c86](https://github.com/saymyframe/smf_flutter_cli/commit/0f0c7c864e8b3877c988e905450a968219be054a))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **BREAKING** **FEAT**(contracts,flutter_core,home,onboarding,settings): take the symbol of the app and the icons of the status bar from one place each ([#143](https://github.com/saymyframe/smf_flutter_cli/issues/143)). ([43a87a36](https://github.com/saymyframe/smf_flutter_cli/commit/43a87a36c3d847dc1398f415ec64de46a3a1a177))
 - **BREAKING** **FEAT**(contracts,go_router,bottom_tabs,home,settings): label the destinations in the language of the app ([#127](https://github.com/saymyframe/smf_flutter_cli/issues/127)). ([7cc173f0](https://github.com/saymyframe/smf_flutter_cli/commit/7cc173f0756807c274a98bfceeac3b8db99bb835))
 - **BREAKING** **FEAT**(contracts): keep the platforms of the app in AppIdentity ([#58](https://github.com/saymyframe/smf_flutter_cli/issues/58)). ([eb1225ce](https://github.com/saymyframe/smf_flutter_cli/commit/eb1225cea24a9a4e6d5cc0375532ada7d71af96a))

#### `smf_onboarding` - `v0.4.0`

 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**(onboarding): show the pages as cells of the periodic table, with motion ([#137](https://github.com/saymyframe/smf_flutter_cli/issues/137)). ([875e738a](https://github.com/saymyframe/smf_flutter_cli/commit/875e738a10c4a002588684119da265d37f9f7a11))
 - **FEAT**(onboarding): add the onboarding of the first run ([#126](https://github.com/saymyframe/smf_flutter_cli/issues/126)). ([009d74d1](https://github.com/saymyframe/smf_flutter_cli/commit/009d74d11fad0840b883e5cd601872e4d6441700))
 - **BREAKING** **FEAT**(contracts,flutter_core,home,onboarding,settings): take the symbol of the app and the icons of the status bar from one place each ([#143](https://github.com/saymyframe/smf_flutter_cli/issues/143)). ([43a87a36](https://github.com/saymyframe/smf_flutter_cli/commit/43a87a36c3d847dc1398f415ec64de46a3a1a177))

#### `smf_pipeline` - `v0.4.0`

 - **REFACTOR**(contracts,pipeline,cli): split the functions that SonarCloud finds too complex. ([c3f5aadc](https://github.com/saymyframe/smf_flutter_cli/commit/c3f5aadc0ea6cf6458aa189cdd2936d850c4d1b9))
 - **FIX**(contracts): keep one provider of analytics or crash reporting from failing the others. ([42c8db26](https://github.com/saymyframe/smf_flutter_cli/commit/42c8db26e9c68c8733bf2d4dcd9e4eb195d861ab))
 - **FIX**(contracts,shared_preferences): correct the texts for coding agents and the READMEs that the reviews found wrong ([#132](https://github.com/saymyframe/smf_flutter_cli/issues/132)). ([7f936e51](https://github.com/saymyframe/smf_flutter_cli/commit/7f936e51b2f2ae2f80eba144f5cf29ae5d7101f9))
 - **FIX**(contracts): leave out a provider of analytics or crash reporting that fails to be created. ([52d5b07b](https://github.com/saymyframe/smf_flutter_cli/commit/52d5b07b6804f1459eec52cbd6f880b4b1d57df7))
 - **FIX**(go_router): complete push() with the value of its page after a refresh ([#71](https://github.com/saymyframe/smf_flutter_cli/issues/71)). ([ae37c5de](https://github.com/saymyframe/smf_flutter_cli/commit/ae37c5de79b6d387ea3f392461d3ebf5c2c2b9d6))
 - **FIX**(go_router): call each listener of the screen on its own. ([8b44ecd1](https://github.com/saymyframe/smf_flutter_cli/commit/8b44ecd1e02ca5aa01b12f0dbbaba4937c68972e))
 - **FIX**(contracts): say that on<T>() delivers the events fired once its stream is listened to. ([06668c45](https://github.com/saymyframe/smf_flutter_cli/commit/06668c45dd58e3d7de05b71f89c8eb474920ac5b))
 - **FIX**(pipeline): recognize module packages by their dependency on smf_contracts ([#59](https://github.com/saymyframe/smf_flutter_cli/issues/59)). ([87f45875](https://github.com/saymyframe/smf_flutter_cli/commit/87f45875e420b20fec3c1b8dade0ccd8dbd3a29f))
 - **FIX**(contracts): give each analytics service a copy of its own of the parameters. ([21c6ca39](https://github.com/saymyframe/smf_flutter_cli/commit/21c6ca39980e3af0446b053dac01267fd26788de))
 - **FEAT**(contracts): let the root MaterialApp take themeMode and locale from its context ([#100](https://github.com/saymyframe/smf_flutter_cli/issues/100)). ([3a10b311](https://github.com/saymyframe/smf_flutter_cli/commit/3a10b311d6ea8e5f1a29764c5fa9d90cb093aeb3))
 - **FEAT**(onboarding): add the onboarding of the first run ([#126](https://github.com/saymyframe/smf_flutter_cli/issues/126)). ([009d74d1](https://github.com/saymyframe/smf_flutter_cli/commit/009d74d11fad0840b883e5cd601872e4d6441700))
 - **FEAT**(contracts,settings): describe the settings screen in the guide for coding agents ([#129](https://github.com/saymyframe/smf_flutter_cli/issues/129)). ([f6353e4d](https://github.com/saymyframe/smf_flutter_cli/commit/f6353e4d8a864949a5b58ce78b8e3c4ddeff7175))
 - **FEAT**(settings): read the title of the settings screen in the language of the app ([#128](https://github.com/saymyframe/smf_flutter_cli/issues/128)). ([493dff7b](https://github.com/saymyframe/smf_flutter_cli/commit/493dff7bdb396a6d4ee89cb5220fad22fa9f68bc))
 - **FEAT**(material_theme): add the module of the Material 3 theme ([#123](https://github.com/saymyframe/smf_flutter_cli/issues/123)). ([9801be57](https://github.com/saymyframe/smf_flutter_cli/commit/9801be57a9523db6cfa1a3ae2a29199c0dd2d0f9))
 - **FEAT**(home): welcome the developer of the app on the start screen ([#138](https://github.com/saymyframe/smf_flutter_cli/issues/138)). ([0f0c7c86](https://github.com/saymyframe/smf_flutter_cli/commit/0f0c7c864e8b3877c988e905450a968219be054a))
 - **FEAT**(contracts): remember the language of the app and let the user choose it in the settings ([#120](https://github.com/saymyframe/smf_flutter_cli/issues/120)). ([9f3c847b](https://github.com/saymyframe/smf_flutter_cli/commit/9f3c847bc372a9b6a1d852d7cf6da2a69f172afe))
 - **FEAT**(contracts): tell coding agents about the guards of the routes ([#119](https://github.com/saymyframe/smf_flutter_cli/issues/119)). ([262427e6](https://github.com/saymyframe/smf_flutter_cli/commit/262427e68aa737aa812241867507fbdc48729668))
 - **FEAT**(gen_l10n): provide the localization role with gen-l10n of Flutter ([#117](https://github.com/saymyframe/smf_flutter_cli/issues/117)). ([36afeb32](https://github.com/saymyframe/smf_flutter_cli/commit/36afeb32e8e21c1a14fb4345bbbbcd252bd7260a))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **FEAT**(contracts): guarantee a MaterialApp at the root of the app ([#57](https://github.com/saymyframe/smf_flutter_cli/issues/57)). ([5bc4f0b8](https://github.com/saymyframe/smf_flutter_cli/commit/5bc4f0b8b7f5c7ca003f007b1fb2a711beef7289))
 - **FEAT**(shared_preferences): add the module that keeps the preferences with shared_preferences ([#113](https://github.com/saymyframe/smf_flutter_cli/issues/113)). ([170c9ff3](https://github.com/saymyframe/smf_flutter_cli/commit/170c9ff307d0bc7a766d4434ec0c46ef572fe6bf))
 - **FEAT**(contracts): add the guide for coding agents to the app entry role ([#110](https://github.com/saymyframe/smf_flutter_cli/issues/110)). ([92b78ad8](https://github.com/saymyframe/smf_flutter_cli/commit/92b78ad863e409806ce491ea463de45c01503030))
 - **FEAT**(settings): add the settings module, a screen for the entries of the modules ([#108](https://github.com/saymyframe/smf_flutter_cli/issues/108)). ([72264395](https://github.com/saymyframe/smf_flutter_cli/commit/722643958073a814660bbf51bd7eb4352dad40e7))
 - **FEAT**(contracts,pipeline): add the localization role ([#107](https://github.com/saymyframe/smf_flutter_cli/issues/107)). ([84091023](https://github.com/saymyframe/smf_flutter_cli/commit/840910231936c42fa783f9f9b9a430610a52e003))
 - **FEAT**(contracts): add the preferences role for the settings of the app that are no secret ([#106](https://github.com/saymyframe/smf_flutter_cli/issues/106)). ([3304ebd2](https://github.com/saymyframe/smf_flutter_cli/commit/3304ebd267731bb624d61d13c5823ace4cfd5b45))
 - **FEAT**(contracts,pipeline): let a brick variable depend on the presence of a role ([#104](https://github.com/saymyframe/smf_flutter_cli/issues/104)). ([02677b81](https://github.com/saymyframe/smf_flutter_cli/commit/02677b814381632ea0400126ef59c1ab0c188d76))
 - **FEAT**(contracts,pipeline): let a render hook generate files of the app ([#102](https://github.com/saymyframe/smf_flutter_cli/issues/102)). ([620eb402](https://github.com/saymyframe/smf_flutter_cli/commit/620eb40246af1db18d9a139e67eb39a823c1ce87))
 - **FEAT**(contracts,pipeline): check that a provider of the app entry creates the root where the arguments of the modules read its context ([#101](https://github.com/saymyframe/smf_flutter_cli/issues/101)). ([78293c3c](https://github.com/saymyframe/smf_flutter_cli/commit/78293c3c881dd5471f5b9cce2445a7d437922b0c))
 - **FEAT**(contracts): add the theme role ([#112](https://github.com/saymyframe/smf_flutter_cli/issues/112)). ([822056da](https://github.com/saymyframe/smf_flutter_cli/commit/822056daf2695b8007e30ade24213b4c6252bebf))
 - **FEAT**(cli): fan out the jobs of CI over a pairwise covering of the apps and shards of the matrices ([#76](https://github.com/saymyframe/smf_flutter_cli/issues/76)). ([423d6056](https://github.com/saymyframe/smf_flutter_cli/commit/423d60567ffaba2ef372eff6a4ef1dfe9c6e76dc))
 - **FEAT**(firebase_crashlytics): fix the build phase of Crashlytics from its own module. ([4302a13c](https://github.com/saymyframe/smf_flutter_cli/commit/4302a13c2b7eb657e689f16fe51042eff7d117f7))
 - **FEAT**(bottom_tabs,material_theme): draw the bar of the tabs without an indicator, in the colours of the theme ([#136](https://github.com/saymyframe/smf_flutter_cli/issues/136)). ([23fcbb77](https://github.com/saymyframe/smf_flutter_cli/commit/23fcbb77e944a679bdaa391c885c2a76734c8648))
 - **FEAT**(cli): run the probes of the tests of the roles in the start check. ([f7faea4e](https://github.com/saymyframe/smf_flutter_cli/commit/f7faea4e0f5c4553e7cc4f2bad9d12d6efba8ca2))
 - **FEAT**(pipeline): give the result of a contract case the hook request of its app. ([1b46e2fb](https://github.com/saymyframe/smf_flutter_cli/commit/1b46e2fb6d6ca3a6ede21236f263637bf3551981))
 - **FEAT**(pipeline): keep in the rendered app the order of the contributions of every socket. ([3cd6c981](https://github.com/saymyframe/smf_flutter_cli/commit/3cd6c9819c380fb55f34832b3c15fe6b20791212))
 - **FEAT**(onboarding): show the pages as cells of the periodic table, with motion ([#137](https://github.com/saymyframe/smf_flutter_cli/issues/137)). ([875e738a](https://github.com/saymyframe/smf_flutter_cli/commit/875e738a10c4a002588684119da265d37f9f7a11))
 - **FEAT**(material_theme): give the themes a palette, text styles and a bundled font ([#135](https://github.com/saymyframe/smf_flutter_cli/issues/135)). ([f9c6a279](https://github.com/saymyframe/smf_flutter_cli/commit/f9c6a279d9c5fd245d0dded9dca85e028455a934))
 - **FEAT**(settings,contracts): show the settings as one group, the theme modes as segments and the languages in a sheet ([#140](https://github.com/saymyframe/smf_flutter_cli/issues/140)). ([72a29d05](https://github.com/saymyframe/smf_flutter_cli/commit/72a29d05024e6a5f7326e1c446d9b6833d4a9054))
 - **FEAT**(pipeline): check the notes of roles against their providers, and require a note from every role and module ([#131](https://github.com/saymyframe/smf_flutter_cli/issues/131)). ([2980ddc1](https://github.com/saymyframe/smf_flutter_cli/commit/2980ddc13ff7a77be5122b4fe4515ebaa1e1eb70))
 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**(pipeline): check that the code of modules takes the names of the classes of roles from the roles, in the fixtures too ([#86](https://github.com/saymyframe/smf_flutter_cli/issues/86)). ([64d130c8](https://github.com/saymyframe/smf_flutter_cli/commit/64d130c829fd87be8924773737237caf29be4923))
 - **DOCS**: describe the tests of the roles at run time and the broken providers that they fail on. ([0501c45c](https://github.com/saymyframe/smf_flutter_cli/commit/0501c45c2cfb564e46091d76a88cdd0d849de1d1))
 - **DOCS**: say which expectation gives the reason of a broken provider, and that the app of several providers walks the routes. ([5495f757](https://github.com/saymyframe/smf_flutter_cli/commit/5495f757ea427f7ccf0f9a2991c6d6a5bf8f5694))
 - **DOCS**: describe the plan of CI and the checks of the app tests as they are ([#81](https://github.com/saymyframe/smf_flutter_cli/issues/81)). ([629321e9](https://github.com/saymyframe/smf_flutter_cli/commit/629321e9fb7a4632818d04aa556e73f1c1e3d747))
 - **DOCS**(readme): add the SonarCloud coverage badge ([#99](https://github.com/saymyframe/smf_flutter_cli/issues/99)). ([39c28873](https://github.com/saymyframe/smf_flutter_cli/commit/39c288733a22495b6b90ef6afc67d89704eefcee))
 - **BREAKING** **TEST**(cli): run the app tests with the platform mocks of every module of the app, next to other providers of their roles ([#75](https://github.com/saymyframe/smf_flutter_cli/issues/75)). ([87001859](https://github.com/saymyframe/smf_flutter_cli/commit/87001859841890e28f3a9ab2ba685ee32c9bdd87))
 - **BREAKING** **REFACTOR**(pipeline): index Dart files with the AST of analyzer 13, which it now needs (13.1 or later). ([e4ecaded](https://github.com/saymyframe/smf_flutter_cli/commit/e4ecadeded1ae3a6d7b2d66fc1d7c29a27e0cbfe))
 - **BREAKING** **REFACTOR**(cli): group the apps that runMatrix and createEveryModuleApps take into one parameter each ([#97](https://github.com/saymyframe/smf_flutter_cli/issues/97)). ([d60801f2](https://github.com/saymyframe/smf_flutter_cli/commit/d60801f2871dd68eea6b8dddc5339462e02ed280))
 - **BREAKING** **FEAT**(contracts): continue a post-generation step of another module by its id ([#89](https://github.com/saymyframe/smf_flutter_cli/issues/89)). ([cfce8114](https://github.com/saymyframe/smf_flutter_cli/commit/cfce8114f4c1299d98ea3150695c79ae8c8065c8))
 - **BREAKING** **FEAT**(pipeline): build the cases of the roles a module uses with each of their providers ([#88](https://github.com/saymyframe/smf_flutter_cli/issues/88)). ([f5ecbb45](https://github.com/saymyframe/smf_flutter_cli/commit/f5ecbb45eb715f4237a57fb57bef124ef73a6b4a))
 - **BREAKING** **FEAT**(contracts,go_router,bottom_tabs,home,settings): label the destinations in the language of the app ([#127](https://github.com/saymyframe/smf_flutter_cli/issues/127)). ([7cc173f0](https://github.com/saymyframe/smf_flutter_cli/commit/7cc173f0756807c274a98bfceeac3b8db99bb835))
 - **BREAKING** **FEAT**(contracts): drop the factory parameters of the DI role ([#64](https://github.com/saymyframe/smf_flutter_cli/issues/64)). ([0c8bc398](https://github.com/saymyframe/smf_flutter_cli/commit/0c8bc3981842e961f69cb4b21a0b26a10feca74d))
 - **BREAKING** **FEAT**(contracts): require the getters that code of a role reads, such as the navigation of the AppShell ([#69](https://github.com/saymyframe/smf_flutter_cli/issues/69)). ([5e5301d8](https://github.com/saymyframe/smf_flutter_cli/commit/5e5301d82120389548d59a8cb44547a71f2f2755))
 - **BREAKING** **FEAT**(contracts): keep the platforms of the app in AppIdentity ([#58](https://github.com/saymyframe/smf_flutter_cli/issues/58)). ([eb1225ce](https://github.com/saymyframe/smf_flutter_cli/commit/eb1225cea24a9a4e6d5cc0375532ada7d71af96a))
 - **BREAKING** **FEAT**(contracts,flutter_core,home,onboarding,settings): take the symbol of the app and the icons of the status bar from one place each ([#143](https://github.com/saymyframe/smf_flutter_cli/issues/143)). ([43a87a36](https://github.com/saymyframe/smf_flutter_cli/commit/43a87a36c3d847dc1398f415ec64de46a3a1a177))
 - **BREAKING** **FEAT**(contracts): let one contributor give the supported locales of the root MaterialApp ([#121](https://github.com/saymyframe/smf_flutter_cli/issues/121)). ([5a440409](https://github.com/saymyframe/smf_flutter_cli/commit/5a4404090da4cfe0892df42916c1b6f1275b3b44))
 - **BREAKING** **FEAT**(contracts): require resetDependencies() of the providers of the DI role. ([9911bf11](https://github.com/saymyframe/smf_flutter_cli/commit/9911bf11bdfc654f284cdfaac5015b3ce690dee2))

#### `smf_settings` - `v0.4.0`

 - **FEAT**(settings,contracts): show the settings as one group, the theme modes as segments and the languages in a sheet ([#140](https://github.com/saymyframe/smf_flutter_cli/issues/140)). ([72a29d05](https://github.com/saymyframe/smf_flutter_cli/commit/72a29d05024e6a5f7326e1c446d9b6833d4a9054))
 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**(contracts,settings): describe the settings screen in the guide for coding agents ([#129](https://github.com/saymyframe/smf_flutter_cli/issues/129)). ([f6353e4d](https://github.com/saymyframe/smf_flutter_cli/commit/f6353e4d8a864949a5b58ce78b8e3c4ddeff7175))
 - **FEAT**(settings): read the title of the settings screen in the language of the app ([#128](https://github.com/saymyframe/smf_flutter_cli/issues/128)). ([493dff7b](https://github.com/saymyframe/smf_flutter_cli/commit/493dff7bdb396a6d4ee89cb5220fad22fa9f68bc))
 - **FEAT**(settings): add the settings module, a screen for the entries of the modules ([#108](https://github.com/saymyframe/smf_flutter_cli/issues/108)). ([72264395](https://github.com/saymyframe/smf_flutter_cli/commit/722643958073a814660bbf51bd7eb4352dad40e7))
 - **DOCS**(settings): say why nothing opens the settings screen of an app without another screen, with any layout. ([696d4ccd](https://github.com/saymyframe/smf_flutter_cli/commit/696d4ccdc457aff78625dfcac08d2adc063619a9))
 - **BREAKING** **FEAT**(contracts,flutter_core,home,onboarding,settings): take the symbol of the app and the icons of the status bar from one place each ([#143](https://github.com/saymyframe/smf_flutter_cli/issues/143)). ([43a87a36](https://github.com/saymyframe/smf_flutter_cli/commit/43a87a36c3d847dc1398f415ec64de46a3a1a177))
 - **BREAKING** **FEAT**(contracts,go_router,bottom_tabs,home,settings): label the destinations in the language of the app ([#127](https://github.com/saymyframe/smf_flutter_cli/issues/127)). ([7cc173f0](https://github.com/saymyframe/smf_flutter_cli/commit/7cc173f0756807c274a98bfceeac3b8db99bb835))

#### `smf_gen_l10n` - `v0.4.0`

 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**(contracts): remember the language of the app and let the user choose it in the settings ([#120](https://github.com/saymyframe/smf_flutter_cli/issues/120)). ([9f3c847b](https://github.com/saymyframe/smf_flutter_cli/commit/9f3c847bc372a9b6a1d852d7cf6da2a69f172afe))
 - **FEAT**(gen_l10n): provide the localization role with gen-l10n of Flutter ([#117](https://github.com/saymyframe/smf_flutter_cli/issues/117)). ([36afeb32](https://github.com/saymyframe/smf_flutter_cli/commit/36afeb32e8e21c1a14fb4345bbbbcd252bd7260a))

#### `smf_material_theme` - `v0.4.0`

 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**(bottom_tabs,material_theme): draw the bar of the tabs without an indicator, in the colours of the theme ([#136](https://github.com/saymyframe/smf_flutter_cli/issues/136)). ([23fcbb77](https://github.com/saymyframe/smf_flutter_cli/commit/23fcbb77e944a679bdaa391c885c2a76734c8648))
 - **FEAT**(material_theme): give the themes a palette, text styles and a bundled font ([#135](https://github.com/saymyframe/smf_flutter_cli/issues/135)). ([f9c6a279](https://github.com/saymyframe/smf_flutter_cli/commit/f9c6a279d9c5fd245d0dded9dca85e028455a934))
 - **FEAT**(settings): read the title of the settings screen in the language of the app ([#128](https://github.com/saymyframe/smf_flutter_cli/issues/128)). ([493dff7b](https://github.com/saymyframe/smf_flutter_cli/commit/493dff7bdb396a6d4ee89cb5220fad22fa9f68bc))
 - **FEAT**(material_theme): add the module of the Material 3 theme ([#123](https://github.com/saymyframe/smf_flutter_cli/issues/123)). ([9801be57](https://github.com/saymyframe/smf_flutter_cli/commit/9801be57a9523db6cfa1a3ae2a29199c0dd2d0f9))

#### `smf_shared_preferences` - `v0.4.0`

 - **FIX**(contracts,shared_preferences): correct the texts for coding agents and the READMEs that the reviews found wrong ([#132](https://github.com/saymyframe/smf_flutter_cli/issues/132)). ([7f936e51](https://github.com/saymyframe/smf_flutter_cli/commit/7f936e51b2f2ae2f80eba144f5cf29ae5d7101f9))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **FEAT**(shared_preferences): add the module that keeps the preferences with shared_preferences ([#113](https://github.com/saymyframe/smf_flutter_cli/issues/113)). ([170c9ff3](https://github.com/saymyframe/smf_flutter_cli/commit/170c9ff307d0bc7a766d4434ec0c46ef572fe6bf))

#### `smf_bloc` - `v0.3.1`

 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))

#### `smf_event_bus` - `v0.3.1`

 - **FIX**(contracts): say that on<T>() delivers the events fired once its stream is listened to. ([06668c45](https://github.com/saymyframe/smf_flutter_cli/commit/06668c45dd58e3d7de05b71f89c8eb474920ac5b))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))

#### `smf_riverpod` - `v0.3.1`

 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))


## 2026-09-29

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`smf_contribution_engine` - `v0.2.2`](#smf_contribution_engine---v022)

---

#### `smf_contribution_engine` - `v0.2.2`

 - **FIX**(contribution_engine): fix the known bugs of the inserts, the widget matching and the formatter ([#46](https://github.com/saymyframe/smf_flutter_cli/issues/46)). ([2b86c053](https://github.com/saymyframe/smf_flutter_cli/commit/2b86c05392a677a4f0539fcb5a0970600e424819))


## 2026-09-29

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`smf_contribution_engine` - `v0.2.1`](#smf_contribution_engine---v021)

---

#### `smf_contribution_engine` - `v0.2.1`

 - **DOCS**: say that the modules of the SMF CLI do not use the engine, and add an example.

 - **FIX**(contribution_engine): imports, widget edits and mustache rendering ([#27](https://github.com/saymyframe/smf_flutter_cli/issues/27)). ([daa02e56](https://github.com/saymyframe/smf_flutter_cli/commit/daa02e5625f433fdd7a6ed55f1850390102f7748))


## 2026-09-29

### Changes

---

Packages with breaking changes:

 - [`smf_firebase_crashlytics` - `v0.3.0`](#smf_firebase_crashlytics---v030)
 - [`smf_bloc` - `v0.3.0`](#smf_bloc---v030)
 - [`smf_bottom_tabs` - `v0.3.0`](#smf_bottom_tabs---v030)
 - [`smf_contracts` - `v0.3.0`](#smf_contracts---v030)
 - [`smf_event_bus` - `v0.3.0`](#smf_event_bus---v030)
 - [`smf_firebase_analytics` - `v0.3.0`](#smf_firebase_analytics---v030)
 - [`smf_firebase_core` - `v0.3.0`](#smf_firebase_core---v030)
 - [`smf_flutter_cli` - `v0.3.0`](#smf_flutter_cli---v030)
 - [`smf_flutter_core` - `v0.3.0`](#smf_flutter_core---v030)
 - [`smf_get_it` - `v0.3.0`](#smf_get_it---v030)
 - [`smf_go_router` - `v0.3.0`](#smf_go_router---v030)
 - [`smf_home_flutter` - `v0.3.0`](#smf_home_flutter---v030)
 - [`smf_pipeline` - `v0.3.0`](#smf_pipeline---v030)
 - [`smf_riverpod` - `v0.3.0`](#smf_riverpod---v030)

Packages with other changes:

 - There are no other changes in this release.

---

#### `smf_firebase_crashlytics` - `v0.3.0`

 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

#### `smf_bloc` - `v0.3.0`

 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

#### `smf_bottom_tabs` - `v0.3.0`

 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

#### `smf_contracts` - `v0.3.0`

 - **FIX**(go_router,contracts): route merging, guard imports, AppRoutes and camelCase ([#26](https://github.com/saymyframe/smf_flutter_cli/issues/26)). ([abcedc5d](https://github.com/saymyframe/smf_flutter_cli/commit/abcedc5d7b1b704e1626b495f934e050382d9a2c))
 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

#### `smf_event_bus` - `v0.3.0`

 - **FIX**(firebase_core): fix Firebase installation process across platforms. ([#14](https://github.com/saymyframe/smf_flutter_cli/issues/14)). ([103a3080](https://github.com/saymyframe/smf_flutter_cli/commit/103a3080f19314d631891e5951a4f6f52d8a6f3e))
 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

#### `smf_firebase_analytics` - `v0.3.0`

 - **FIX**(firebase_analytics): add bloc and riverpod variants of the demo feature ([#24](https://github.com/saymyframe/smf_flutter_cli/issues/24)). ([52212678](https://github.com/saymyframe/smf_flutter_cli/commit/52212678b9bf3bb825cbcf8f86df7953d7dad36e))
 - **FIX**(firebase_core): fix Firebase installation process across platforms. ([#14](https://github.com/saymyframe/smf_flutter_cli/issues/14)). ([103a3080](https://github.com/saymyframe/smf_flutter_cli/commit/103a3080f19314d631891e5951a4f6f52d8a6f3e))
 - **FEAT**: firebase crashlytics module. ([beffc40b](https://github.com/saymyframe/smf_flutter_cli/commit/beffc40bd2c28dcbc07fdf4f63fa22534d2632e3))
 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

#### `smf_firebase_core` - `v0.3.0`

 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

#### `smf_flutter_cli` - `v0.3.0`

 - **FIX**(firebase_analytics): add bloc and riverpod variants of the demo feature ([#24](https://github.com/saymyframe/smf_flutter_cli/issues/24)). ([52212678](https://github.com/saymyframe/smf_flutter_cli/commit/52212678b9bf3bb825cbcf8f86df7953d7dad36e))
 - **FIX**(cli): print the real version in smf --version ([#25](https://github.com/saymyframe/smf_flutter_cli/issues/25)). ([ad569837](https://github.com/saymyframe/smf_flutter_cli/commit/ad569837614518f18f216de17d80ee48f9b0fb83))
 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

#### `smf_flutter_core` - `v0.3.0`

 - **FIX**(flutter_core): drop machine-local files from the core brick bundle. ([6f0f3b4b](https://github.com/saymyframe/smf_flutter_cli/commit/6f0f3b4b75063472f9422009a093844d5995159e))
 - **FIX**(firebase_core): fix Firebase installation process across platforms. ([#14](https://github.com/saymyframe/smf_flutter_cli/issues/14)). ([103a3080](https://github.com/saymyframe/smf_flutter_cli/commit/103a3080f19314d631891e5951a4f6f52d8a6f3e))
 - **FEAT**: firebase crashlytics module. ([beffc40b](https://github.com/saymyframe/smf_flutter_cli/commit/beffc40bd2c28dcbc07fdf4f63fa22534d2632e3))
 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

#### `smf_get_it` - `v0.3.0`

 - **FIX**(firebase_core): fix Firebase installation process across platforms. ([#14](https://github.com/saymyframe/smf_flutter_cli/issues/14)). ([103a3080](https://github.com/saymyframe/smf_flutter_cli/commit/103a3080f19314d631891e5951a4f6f52d8a6f3e))
 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

#### `smf_go_router` - `v0.3.0`

 - **FIX**(go_router,contracts): route merging, guard imports, AppRoutes and camelCase ([#26](https://github.com/saymyframe/smf_flutter_cli/issues/26)). ([abcedc5d](https://github.com/saymyframe/smf_flutter_cli/commit/abcedc5d7b1b704e1626b495f934e050382d9a2c))
 - **FIX**(go_router): remove unrendered tabs shell when no module adds tabs ([#16](https://github.com/saymyframe/smf_flutter_cli/issues/16)). ([1b42b8cc](https://github.com/saymyframe/smf_flutter_cli/commit/1b42b8cc7391d5424a9497b73a344b98cd9d7e39))
 - **FIX**(firebase_core): fix Firebase installation process across platforms. ([#14](https://github.com/saymyframe/smf_flutter_cli/issues/14)). ([103a3080](https://github.com/saymyframe/smf_flutter_cli/commit/103a3080f19314d631891e5951a4f6f52d8a6f3e))
 - **FEAT**: firebase crashlytics module. ([beffc40b](https://github.com/saymyframe/smf_flutter_cli/commit/beffc40bd2c28dcbc07fdf4f63fa22534d2632e3))
 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

#### `smf_home_flutter` - `v0.3.0`

 - **FIX**(firebase_core): fix Firebase installation process across platforms. ([#14](https://github.com/saymyframe/smf_flutter_cli/issues/14)). ([103a3080](https://github.com/saymyframe/smf_flutter_cli/commit/103a3080f19314d631891e5951a4f6f52d8a6f3e))
 - **FEAT**: firebase crashlytics module. ([beffc40b](https://github.com/saymyframe/smf_flutter_cli/commit/beffc40bd2c28dcbc07fdf4f63fa22534d2632e3))
 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

#### `smf_pipeline` - `v0.3.0`

 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

#### `smf_riverpod` - `v0.3.0`

 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))


## 2025-09-16

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`smf_flutter_cli` - `v0.2.1+1`](#smf_flutter_cli---v0211)

---

#### `smf_flutter_cli` - `v0.2.1+1`

 - **FIX**(safe-write): correct project name in safe write. ([e1cdb985](https://github.com/saymyframe/smf_flutter_cli/commit/e1cdb98564f302c25485418c1c42f04d8c497524))


## 2025-09-16

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`smf_flutter_cli` - `v0.2.1`](#smf_flutter_cli---v021)

---

#### `smf_flutter_cli` - `v0.2.1`

 - **FIX**: add extra space between emoji and message. ([#11](https://github.com/saymyframe/smf_flutter_cli/issues/11)). ([84535ff4](https://github.com/saymyframe/smf_flutter_cli/commit/84535ff47ac322e587ef3921372060f94f9fd443))
 - **FEAT**: improve UX when cli stop with an error. ([f770f643](https://github.com/saymyframe/smf_flutter_cli/commit/f770f64307515a0ce9252d7c4fd55a3a1d082c84))
 - **FEAT**: firebase crashlytics module. ([9679223f](https://github.com/saymyframe/smf_flutter_cli/commit/9679223f6f635e3d98a88fa671fc9fb6ff1c30fb))


## 2025-09-01

### Changes

---

Packages with breaking changes:

 - [`smf_flutter_cli` - `v0.2.0`](#smf_flutter_cli---v020)

Packages with other changes:

 - There are no other changes in this release.

---

#### `smf_flutter_cli` - `v0.2.0`

 - **FIX**(prompt): avoid crash when no module provides an initial route. ([9c295b99](https://github.com/saymyframe/smf_flutter_cli/commit/9c295b997c903792cbafda7ffb7aefcaa0907d5c))
 - **FEAT**: app post gen cta message. ([2bfb7f46](https://github.com/saymyframe/smf_flutter_cli/commit/2bfb7f467c7df6472a756e9f307185d0ad9ff6cb))
 - **FEAT**: app post gen cta message. ([5a714024](https://github.com/saymyframe/smf_flutter_cli/commit/5a71402475e1c022caacb143d4d1c34332b7a28b))
 - **FEAT**: add safe write mechanism. ([e174323a](https://github.com/saymyframe/smf_flutter_cli/commit/e174323a77a297febc13ba1285e992c3f015f297))
 - **DOCS**: add comprehensive API documentation and fix linting issues. ([50dac3d6](https://github.com/saymyframe/smf_flutter_cli/commit/50dac3d656302140dc3191b8e21f104890818a6a))
 - **DOCS**: add comprehensive API documentation and copyright headers. ([5872d386](https://github.com/saymyframe/smf_flutter_cli/commit/5872d3860e5035bd74005f464b77093bd55a58b8))
 - **BREAKING** **FEAT**(cli): adopt factories with ModuleCreator; add --strict and verbose dep logs ([#3](https://github.com/saymyframe/smf_flutter_cli/issues/3)). ([2a669b81](https://github.com/saymyframe/smf_flutter_cli/commit/2a669b8138c4e742622de36741d6d96229b214d2))

# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.0.1] - 2025-06-XX

### Added
- Initial version of SMF Flutter CLI
- Basic project scaffolding capabilities
- Modular architecture support
