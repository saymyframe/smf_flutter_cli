## 0.7.0

> Note: This release has breaking changes.

 - **FIX**(contracts): correct what a release asks the stores and tells the developer ([#457](https://github.com/saymyframe/smf_flutter_cli/issues/457)). ([8bb49dfb](https://github.com/saymyframe/smf_flutter_cli/commit/8bb49dfb6d1847d92d1b195d8ed599fa0b5859c3))
 - **FIX**(firebase_core): configure the app with flutterfire_cli 1.5.0 ([#449](https://github.com/saymyframe/smf_flutter_cli/issues/449)). ([e3018e07](https://github.com/saymyframe/smf_flutter_cli/commit/e3018e078561fe11e4f89c896474b44e58ff0a79))
 - **FEAT**(firebase_core): stop a store build without Firebase for prod ([#453](https://github.com/saymyframe/smf_flutter_cli/issues/453)). ([a0b33cde](https://github.com/saymyframe/smf_flutter_cli/commit/a0b33cdeed70ae206b7e19e66bd9f034be75887b))
 - **BREAKING** **FEAT**(contracts): let a module name a Dart tool that CI needs for iOS ([#456](https://github.com/saymyframe/smf_flutter_cli/issues/456)). ([b2d6ed20](https://github.com/saymyframe/smf_flutter_cli/commit/b2d6ed208019348eec9f2fcc155c684917c3361a))
 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))

## 0.6.2

 - Update a dependency to the latest release.

## 0.6.1

 - **FIX**(firebase_core): refuse an org whose ids flutterfire would refuse, before the app is generated ([#394](https://github.com/saymyframe/smf_flutter_cli/issues/394)). ([6b597514](https://github.com/saymyframe/smf_flutter_cli/commit/6b59751404ae06a99c3a86ce30017f5965a2153a))
 - **FIX**(flutter_core,contracts,firebase_core,github_actions,email_feedback): name every place of a flavor in the README and the guide of an app, each module its own files ([#378](https://github.com/saymyframe/smf_flutter_cli/issues/378)). ([302d0f75](https://github.com/saymyframe/smf_flutter_cli/commit/302d0f75671c9f7aa391593d6039b2079a98fec9))
 - **FIX**(firebase_core): check for the gem xcodeproj on macOS before the configure script runs flutterfire, and name it in the README ([#377](https://github.com/saymyframe/smf_flutter_cli/issues/377)). ([a20a6c59](https://github.com/saymyframe/smf_flutter_cli/commit/a20a6c59efde80adbab37dd71be6c6518c0693b0))

## 0.6.0

> Note: This release has breaking changes.

 - **FIX**(flutter_core): build for Android with Gradle 9.5.0, the Android Gradle plugin 9.3.1 and Kotlin 2.4.20, which Flutter 3.50 builds without a warning ([#368](https://github.com/saymyframe/smf_flutter_cli/issues/368)). ([cacf1e93](https://github.com/saymyframe/smf_flutter_cli/commit/cacf1e9341e556a6a1326061bc3fbcef6196c9c2))
 - **FIX**(firebase_core): install the Firebase CLI on Linux without an npm prefix that breaks nvm ([#360](https://github.com/saymyframe/smf_flutter_cli/issues/360)). ([43d858bb](https://github.com/saymyframe/smf_flutter_cli/commit/43d858bbee776871cf5b730ee5032c2d94c2b417))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))

## 0.5.1

 - **FIX**(flutter_core): build for Android with Gradle 9.3.1 and the Android Gradle plugin 9.1.1, which Flutter 3.50 asks for at least ([#329](https://github.com/saymyframe/smf_flutter_cli/issues/329)). ([b4252617](https://github.com/saymyframe/smf_flutter_cli/commit/b42526172d6474a16476aa202d1de9be6fc8dd4e))

## 0.5.0

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(firebase_core): configure Firebase for each flavor ([#297](https://github.com/saymyframe/smf_flutter_cli/issues/297)). ([f08f2a15](https://github.com/saymyframe/smf_flutter_cli/commit/f08f2a15522ee292462c3bfb7c5bec24bb9794a8))
 - **BREAKING** **FEAT**(flutter_core): three native flavors in every app ([#286](https://github.com/saymyframe/smf_flutter_cli/issues/286)). ([0294ab7a](https://github.com/saymyframe/smf_flutter_cli/commit/0294ab7a78fe4f26ec3b238fe91bb4efd28aec4b))

## 0.4.3

 - Update a dependency to the latest release.

## 0.4.2

 - Update a dependency to the latest release.

## 0.4.1

 - **FIX**(pipeline): check the machine for a module after the modules it depends on ([#151](https://github.com/saymyframe/smf_flutter_cli/issues/151)). ([494c1eb0](https://github.com/saymyframe/smf_flutter_cli/commit/494c1eb0839d4fba35eac6dca80203d416cabd9d))
 - **FEAT**(pipeline): list the steps left for later after the app is created, without a warning ([#176](https://github.com/saymyframe/smf_flutter_cli/issues/176)). ([571c0ace](https://github.com/saymyframe/smf_flutter_cli/commit/571c0acea10fc246ca3cb8dd81b2446d1ed9a00a))
 - **FEAT**(firebase_core): a check of the version of the Firebase CLI for the modules that depend on it ([#146](https://github.com/saymyframe/smf_flutter_cli/issues/146)). ([b911fe46](https://github.com/saymyframe/smf_flutter_cli/commit/b911fe46304dabdc4460112d264e7e67191d17b4))

## 0.4.0

> Note: This release has breaking changes.

 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **FEAT**(firebase_crashlytics): fix the build phase of Crashlytics from its own module. ([4302a13c](https://github.com/saymyframe/smf_flutter_cli/commit/4302a13c2b7eb657e689f16fe51042eff7d117f7))
 - **FEAT**(cli): fan out the jobs of CI over a pairwise covering of the apps and shards of the matrices ([#76](https://github.com/saymyframe/smf_flutter_cli/issues/76)). ([423d6056](https://github.com/saymyframe/smf_flutter_cli/commit/423d60567ffaba2ef372eff6a4ef1dfe9c6e76dc))
 - **BREAKING** **TEST**(cli): run the app tests with the platform mocks of every module of the app, next to other providers of their roles ([#75](https://github.com/saymyframe/smf_flutter_cli/issues/75)). ([87001859](https://github.com/saymyframe/smf_flutter_cli/commit/87001859841890e28f3a9ab2ba685ee32c9bdd87))
 - **BREAKING** **FEAT**(contracts): continue a post-generation step of another module by its id ([#89](https://github.com/saymyframe/smf_flutter_cli/issues/89)). ([cfce8114](https://github.com/saymyframe/smf_flutter_cli/commit/cfce8114f4c1299d98ea3150695c79ae8c8065c8))
 - **BREAKING** **FEAT**(contracts): keep the platforms of the app in AppIdentity ([#58](https://github.com/saymyframe/smf_flutter_cli/issues/58)). ([eb1225ce](https://github.com/saymyframe/smf_flutter_cli/commit/eb1225cea24a9a4e6d5cc0375532ada7d71af96a))

## 0.3.0

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

## 0.2.1+1

 - **FIX**(firebase_core): check if Firebase CLI is installed. ([4462df06](https://github.com/saymyframe/smf_modules/commit/4462df06601637af1c5b3661dbdd1688735ad54f))

## 0.2.1

- **FIX**(firebase_core): fix Firebase installation process across
  platforms. ([#14](https://github.com/saymyframe/smf_modules/issues/14)). ([6b50f3e9](https://github.com/saymyframe/smf_modules/commit/6b50f3e95f9332bd79c42c1d506076ac8372b623))

## 0.2.0

> Note: This release has breaking changes.

- **REFACTOR**: remove hardcoded values and fix Firebase/Home module
  dependencies. ([f60c4f94](https://github.com/saymyframe/smf_modules/commit/f60c4f94e80c5a19cadd30a96ae2d65555037970))
- **BREAKING** **FEAT**(modules): migrate modules to factories with profile
  support. ([b94a95dd](https://github.com/saymyframe/smf_modules/commit/b94a95ddacf7eeeafadf86abd163c73e394331a6))

## 0.1.0

- Initial version.
