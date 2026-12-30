## 0.8.0

> Note: This release has breaking changes.

 - **FIX**(contracts): correct what a release asks the stores and tells the developer ([#457](https://github.com/saymyframe/smf_flutter_cli/issues/457)). ([8bb49dfb](https://github.com/saymyframe/smf_flutter_cli/commit/8bb49dfb6d1847d92d1b195d8ed599fa0b5859c3))
 - **FIX**(firebase_core): configure the app with flutterfire_cli 1.5.0 ([#449](https://github.com/saymyframe/smf_flutter_cli/issues/449)). ([e3018e07](https://github.com/saymyframe/smf_flutter_cli/commit/e3018e078561fe11e4f89c896474b44e58ff0a79))
 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))

## 0.7.3

 - Update a dependency to the latest release.

## 0.7.2

 - Update a dependency to the latest release.

## 0.7.1

 - **FIX**(firebase_auth): write the URL scheme of Google after every run of flutterfire ([#320](https://github.com/saymyframe/smf_flutter_cli/issues/320)). ([af85ccdd](https://github.com/saymyframe/smf_flutter_cli/commit/af85ccdd227bdf2cba58c29237ac65450dfb00e9))

## 0.7.0

> Note: This release has breaking changes.

 - **FIX**(firebase_auth): name the script and the several projects ([#303](https://github.com/saymyframe/smf_flutter_cli/issues/303)). ([574808d7](https://github.com/saymyframe/smf_flutter_cli/commit/574808d7e252e3f116a7e85655b09c36ad3138a0))
 - **FEAT**(native_splash): the splash screen with flutter_native_splash ([#299](https://github.com/saymyframe/smf_flutter_cli/issues/299)). ([b168e074](https://github.com/saymyframe/smf_flutter_cli/commit/b168e074763c65bef82517ee3c9e4809f02e12ad))
 - **DOCS**(cli): describe flavors and the app icon in the READMEs, and what holds for the default mark ([#311](https://github.com/saymyframe/smf_flutter_cli/issues/311)). ([be105aae](https://github.com/saymyframe/smf_flutter_cli/commit/be105aae497e0e2c9aaf0d2ef1de8adb99d1fa7b))
 - **BREAKING** **FEAT**(contracts): remove the hosts of a step ([#305](https://github.com/saymyframe/smf_flutter_cli/issues/305)). ([057d76d0](https://github.com/saymyframe/smf_flutter_cli/commit/057d76d043d82eb72d3917d678b5f8387e0bd9c3))
 - **BREAKING** **FEAT**(firebase_core): configure Firebase for each flavor ([#297](https://github.com/saymyframe/smf_flutter_cli/issues/297)). ([f08f2a15](https://github.com/saymyframe/smf_flutter_cli/commit/f08f2a15522ee292462c3bfb7c5bec24bb9794a8))
 - **BREAKING** **FEAT**(contracts): give the session of the app the token of the user ([#293](https://github.com/saymyframe/smf_flutter_cli/issues/293)). ([4703346e](https://github.com/saymyframe/smf_flutter_cli/commit/4703346e3b980629f7a985454f835f9efe341819))
 - **BREAKING** **FEAT**(flutter_core): three native flavors in every app ([#286](https://github.com/saymyframe/smf_flutter_cli/issues/286)). ([0294ab7a](https://github.com/saymyframe/smf_flutter_cli/commit/0294ab7a78fe4f26ec3b238fe91bb4efd28aec4b))

## 0.6.1

 - Update a dependency to the latest release.

## 0.6.0

> Note: This release has breaking changes.

 - **FIX**(firebase_auth): need Firebase CLI 15.34.0, which adds no web app to a project that has apps ([#182](https://github.com/saymyframe/smf_flutter_cli/issues/182)). ([8afc173a](https://github.com/saymyframe/smf_flutter_cli/commit/8afc173a846a6cf6ae3eea227615b902e416932e))
 - **FEAT**(firebase_auth,firebase_analytics): the steps by hand of Apple, Google Play and Analytics ([#236](https://github.com/saymyframe/smf_flutter_cli/issues/236)). ([e009ede2](https://github.com/saymyframe/smf_flutter_cli/commit/e009ede2c1b205763ef4ad05455defb8fcdf8b9e))
 - **FEAT**(firebase_auth): enable Google, register the debug key and write the URL scheme for the methods of the app ([#214](https://github.com/saymyframe/smf_flutter_cli/issues/214)). ([313fc8c9](https://github.com/saymyframe/smf_flutter_cli/commit/313fc8c98e0a3c48f74b13ad145efaecc0ce5ecb))
 - **FEAT**(apple_sign_in): add Sign in with Apple on iOS ([#212](https://github.com/saymyframe/smf_flutter_cli/issues/212)). ([79b7c4e4](https://github.com/saymyframe/smf_flutter_cli/commit/79b7c4e44294b3c104e45ca474d2e84eac83ec90))
 - **FEAT**(firebase_auth): sign in, link and delete with the credentials of the sign-in methods ([#205](https://github.com/saymyframe/smf_flutter_cli/issues/205)). ([caf1e446](https://github.com/saymyframe/smf_flutter_cli/commit/caf1e446f337171ec212aab9ae82a23b2bad18e9))
 - **BREAKING** **FEAT**(contracts): sign in with a credential of an identity provider, and list the ways to sign in of an app ([#197](https://github.com/saymyframe/smf_flutter_cli/issues/197)). ([73e8a21c](https://github.com/saymyframe/smf_flutter_cli/commit/73e8a21cb3807482f53a161baf1b9b0717aea5e4))

## 0.5.0

 - **FEAT**(pipeline): list the steps left for later after the app is created, without a warning ([#176](https://github.com/saymyframe/smf_flutter_cli/issues/176)). ([571c0ace](https://github.com/saymyframe/smf_flutter_cli/commit/571c0acea10fc246ca3cb8dd81b2446d1ed9a00a))
 - **FEAT**(firebase_auth): enable the sign-in methods in Firebase after flutterfire configure ([#168](https://github.com/saymyframe/smf_flutter_cli/issues/168)). ([1d4a1c27](https://github.com/saymyframe/smf_flutter_cli/commit/1d4a1c27b1ea1f63ef866081dbdaa5e5f3e49275))
 - **FEAT**(firebase_auth): provide the auth role with Firebase Authentication ([#162](https://github.com/saymyframe/smf_flutter_cli/issues/162)). ([c541d0d4](https://github.com/saymyframe/smf_flutter_cli/commit/c541d0d4b3ae3a23a148d61293c41338a1bf27a1))

