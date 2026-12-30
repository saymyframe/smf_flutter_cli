## 0.10.0

> Note: This release has breaking changes.

 - **FIX**(flutter_core): check the id of an app first in a build for Google Play ([#452](https://github.com/saymyframe/smf_flutter_cli/issues/452)). ([41190ddb](https://github.com/saymyframe/smf_flutter_cli/commit/41190ddbbb7ea5f4603504761c89cf369179e0f3))
 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))

## 0.9.1

 - **FIX**(contracts): take Reduce Motion of iOS for less motion in the whole app ([#431](https://github.com/saymyframe/smf_flutter_cli/issues/431)). ([4a447eed](https://github.com/saymyframe/smf_flutter_cli/commit/4a447eed22b438c3c335de838cdddbaf3c711180))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

## 0.9.0

> Note: This release has breaking changes.

 - **FIX**(flutter_core): exclude the native projects from the analysis, as Flutter 3.50 does, so that a new app has no change in git after its first analysis ([#391](https://github.com/saymyframe/smf_flutter_cli/issues/391)). ([7c9e34bd](https://github.com/saymyframe/smf_flutter_cli/commit/7c9e34bdb242c8bac512c0bf4659759c655cd457))
 - **FIX**(flutter_core,contracts,firebase_core,github_actions,email_feedback): name every place of a flavor in the README and the guide of an app, each module its own files ([#378](https://github.com/saymyframe/smf_flutter_cli/issues/378)). ([302d0f75](https://github.com/saymyframe/smf_flutter_cli/commit/302d0f75671c9f7aa391593d6039b2079a98fec9))
 - **BREAKING** **FEAT**(contracts): translate texts of Info.plist into each language of the app ([#409](https://github.com/saymyframe/smf_flutter_cli/issues/409)). ([0151b13e](https://github.com/saymyframe/smf_flutter_cli/commit/0151b13e2531d06ef9fd93b1377dfb4caa293e81))
 - **BREAKING** **FEAT**(contracts): let modules stop a store build of the app while it is not ready to ship ([#408](https://github.com/saymyframe/smf_flutter_cli/issues/408)). ([3490b7be](https://github.com/saymyframe/smf_flutter_cli/commit/3490b7be773e79db870fab3b606ce587c11eb361))

## 0.8.0

> Note: This release has breaking changes.

 - **FIX**(flutter_core): build for Android with Gradle 9.5.0, the Android Gradle plugin 9.3.1 and Kotlin 2.4.20, which Flutter 3.50 builds without a warning ([#368](https://github.com/saymyframe/smf_flutter_cli/issues/368)). ([cacf1e93](https://github.com/saymyframe/smf_flutter_cli/commit/cacf1e9341e556a6a1326061bc3fbcef6196c9c2))
 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FIX**(flutter_core): warn of a Flutter 3.44 whose second release build or whose build with Xcode 27 is known to break ([#362](https://github.com/saymyframe/smf_flutter_cli/issues/362)). ([58c22935](https://github.com/saymyframe/smf_flutter_cli/commit/58c229354bc5997732ffa47ef81dd2d14baa38f6))
 - **DOCS**(flutter_core): say which commands of flutter give Generated.xcconfig a flavor. ([87dd0b25](https://github.com/saymyframe/smf_flutter_cli/commit/87dd0b255a69df3454a180a567ccedc134eb5e3f))
 - **BREAKING** **FIX**(google_sign_in): check the iOS setup before the Google Sign-In SDK can stop the app ([#325](https://github.com/saymyframe/smf_flutter_cli/issues/325)). ([1d7b7b55](https://github.com/saymyframe/smf_flutter_cli/commit/1d7b7b557780b120fe1d372dcae07f59752d7a61))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))
 - **BREAKING** **FEAT**(contracts): show a not-found screen of the router role in the language of the app ([#326](https://github.com/saymyframe/smf_flutter_cli/issues/326)). ([0d5c065c](https://github.com/saymyframe/smf_flutter_cli/commit/0d5c065c249124a5b2ca9d9f709116407a75d023))

## 0.7.1

 - **FIX**(flutter_core): build for Android with Gradle 9.3.1 and the Android Gradle plugin 9.1.1, which Flutter 3.50 asks for at least ([#329](https://github.com/saymyframe/smf_flutter_cli/issues/329)). ([b4252617](https://github.com/saymyframe/smf_flutter_cli/commit/b42526172d6474a16476aa202d1de9be6fc8dd4e))

## 0.7.0

> Note: This release has breaking changes.

 - **DOCS**(cli): describe flavors and the app icon in the READMEs, and what holds for the default mark ([#311](https://github.com/saymyframe/smf_flutter_cli/issues/311)). ([be105aae](https://github.com/saymyframe/smf_flutter_cli/commit/be105aae497e0e2c9aaf0d2ef1de8adb99d1fa7b))
 - **BREAKING** **FEAT**(contracts): hold every provider of the app entry to the flavors of the role ([#289](https://github.com/saymyframe/smf_flutter_cli/issues/289)). ([b54cea70](https://github.com/saymyframe/smf_flutter_cli/commit/b54cea7017587c9acaa5881ea09cf32baeea4468))
 - **BREAKING** **FEAT**(flutter_core): three native flavors in every app ([#286](https://github.com/saymyframe/smf_flutter_cli/issues/286)). ([0294ab7a](https://github.com/saymyframe/smf_flutter_cli/commit/0294ab7a78fe4f26ec3b238fe91bb4efd28aec4b))

## 0.6.0

> Note: This release has breaking changes.

 - **FEAT**(contracts): say in the README of every app that Say My Frame generated it ([#239](https://github.com/saymyframe/smf_flutter_cli/issues/239)). ([a1e47e53](https://github.com/saymyframe/smf_flutter_cli/commit/a1e47e531aa1e0adbbf9aee74fc4e79402b6ac92))
 - **BREAKING** **FEAT**(contracts): add a .gitignore socket to the app entry role ([#243](https://github.com/saymyframe/smf_flutter_cli/issues/243)). ([27879740](https://github.com/saymyframe/smf_flutter_cli/commit/278797409cae63825923bd95865fca6d70a9d736))

## 0.5.0

> Note: This release has breaking changes.

 - **FEAT**(contracts): give every app the icons of the status bar as a widget of its own, with a widget test ([#191](https://github.com/saymyframe/smf_flutter_cli/issues/191)). ([4ab6b288](https://github.com/saymyframe/smf_flutter_cli/commit/4ab6b288cd00e6b94a0a4a27d1440480e21d4a30))
 - **BREAKING** **FEAT**(contracts,apple_sign_in): the App ID among the steps by hand ([#234](https://github.com/saymyframe/smf_flutter_cli/issues/234)). ([e0b73a02](https://github.com/saymyframe/smf_flutter_cli/commit/e0b73a0295316ec57d8a50ec8336d076a1182f87))
 - **BREAKING** **FEAT**(contracts): let modules add components to the Android application ([#201](https://github.com/saymyframe/smf_flutter_cli/issues/201)). ([6dfcaec9](https://github.com/saymyframe/smf_flutter_cli/commit/6dfcaec92bf72dea1922940ea6834b564c24118a))
 - **BREAKING** **FEAT**(contracts): let modules run code in the AppDelegate before launch finishes ([#200](https://github.com/saymyframe/smf_flutter_cli/issues/200)). ([263b3079](https://github.com/saymyframe/smf_flutter_cli/commit/263b307907e85ea4aee51d7c1fa6330712b6cd1f))
 - **BREAKING** **FEAT**(contracts): let modules enable core library desugaring of the Android app ([#199](https://github.com/saymyframe/smf_flutter_cli/issues/199)). ([7f760ba7](https://github.com/saymyframe/smf_flutter_cli/commit/7f760ba7d53081d6023607b045cca7e185d09787))
 - **BREAKING** **FEAT**(flutter_core): give the fallback start screen only to an app that no route starts ([#192](https://github.com/saymyframe/smf_flutter_cli/issues/192)). ([9cc0a8f1](https://github.com/saymyframe/smf_flutter_cli/commit/9cc0a8f19515e003b50778cb1c5a627aa1f1daa5))
 - **BREAKING** **FEAT**(contracts): sign the iOS app with Runner.entitlements and let modules add entitlements ([#187](https://github.com/saymyframe/smf_flutter_cli/issues/187)). ([2f2b0374](https://github.com/saymyframe/smf_flutter_cli/commit/2f2b037442262cec28376137bf2fe35b8adf2852))

## 0.4.1

 - Update a dependency to the latest release.

## 0.4.0

> Note: This release has breaking changes.

 - **FIX**(ci): check that the apps start on devices without the connection of flutter test ([#48](https://github.com/saymyframe/smf_flutter_cli/issues/48)). ([05628617](https://github.com/saymyframe/smf_flutter_cli/commit/05628617185e55a75a3ad318570351ec067d6aa5))
 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **FEAT**(contracts): add the guide for coding agents to the app entry role ([#110](https://github.com/saymyframe/smf_flutter_cli/issues/110)). ([92b78ad8](https://github.com/saymyframe/smf_flutter_cli/commit/92b78ad863e409806ce491ea463de45c01503030))
 - **FEAT**(contracts): let the root MaterialApp take themeMode and locale from its context ([#100](https://github.com/saymyframe/smf_flutter_cli/issues/100)). ([3a10b311](https://github.com/saymyframe/smf_flutter_cli/commit/3a10b311d6ea8e5f1a29764c5fa9d90cb093aeb3))
 - **DOCS**: say that smf create adds a provider by itself only while it is the only one ([#55](https://github.com/saymyframe/smf_flutter_cli/issues/55)). ([4d1097d4](https://github.com/saymyframe/smf_flutter_cli/commit/4d1097d48e4bab3f86748b5764d33975614be933))
 - **BREAKING** **FEAT**(contracts,flutter_core,home,onboarding,settings): take the symbol of the app and the icons of the status bar from one place each ([#143](https://github.com/saymyframe/smf_flutter_cli/issues/143)). ([43a87a36](https://github.com/saymyframe/smf_flutter_cli/commit/43a87a36c3d847dc1398f415ec64de46a3a1a177))
 - **BREAKING** **FEAT**(contracts): keep the platforms of the app in AppIdentity ([#58](https://github.com/saymyframe/smf_flutter_cli/issues/58)). ([eb1225ce](https://github.com/saymyframe/smf_flutter_cli/commit/eb1225cea24a9a4e6d5cc0375532ada7d71af96a))

## 0.3.0

> Note: This release has breaking changes.

 - **FIX**(flutter_core): drop machine-local files from the core brick bundle. ([6f0f3b4b](https://github.com/saymyframe/smf_flutter_cli/commit/6f0f3b4b75063472f9422009a093844d5995159e))
 - **FIX**(firebase_core): fix Firebase installation process across platforms. ([#14](https://github.com/saymyframe/smf_flutter_cli/issues/14)). ([103a3080](https://github.com/saymyframe/smf_flutter_cli/commit/103a3080f19314d631891e5951a4f6f52d8a6f3e))
 - **FEAT**: firebase crashlytics module. ([beffc40b](https://github.com/saymyframe/smf_flutter_cli/commit/beffc40bd2c28dcbc07fdf4f63fa22534d2632e3))
 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

## 0.2.0+1

 - **FIX**: add flutter_riverpod dependency to the core module. ([2ee5ca1b](https://github.com/saymyframe/smf_modules/commit/2ee5ca1b688005ccfb033b1899ed6b7b83feba17))

## 0.2.0

> Note: This release has breaking changes.

 - **DOCS**: add comprehensive API documentation and copyright headers. ([b2cd22b2](https://github.com/saymyframe/smf_modules/commit/b2cd22b23986f25dd611e52a65801e7518dc0e5d))
 - **BREAKING** **FEAT**(modules): migrate modules to factories with profile support. ([b94a95dd](https://github.com/saymyframe/smf_modules/commit/b94a95ddacf7eeeafadf86abd163c73e394331a6))

## 0.1.0

- Initial version.
