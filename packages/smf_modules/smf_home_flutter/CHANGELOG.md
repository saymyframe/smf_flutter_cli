## 0.6.3

 - Update a dependency to the latest release.

## 0.6.2

 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

## 0.6.1

 - Update a dependency to the latest release.

## 0.6.0

> Note: This release has breaking changes.

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))

## 0.5.2

 - **FEAT**(contracts): let a module be selected by default in a run in a terminal, and offer home so ([#310](https://github.com/saymyframe/smf_flutter_cli/issues/310)). ([3eacd80d](https://github.com/saymyframe/smf_flutter_cli/commit/3eacd80def0cec6d0c1f8af25b2ac64969bca0b0))

## 0.5.1

 - Update a dependency to the latest release.

## 0.5.0

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(flutter_core): give the fallback start screen only to an app that no route starts ([#192](https://github.com/saymyframe/smf_flutter_cli/issues/192)). ([9cc0a8f1](https://github.com/saymyframe/smf_flutter_cli/commit/9cc0a8f19515e003b50778cb1c5a627aa1f1daa5))

## 0.4.1

 - Update a dependency to the latest release.

## 0.4.0

> Note: This release has breaking changes.

 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**(home): welcome the developer of the app on the start screen ([#138](https://github.com/saymyframe/smf_flutter_cli/issues/138)). ([0f0c7c86](https://github.com/saymyframe/smf_flutter_cli/commit/0f0c7c864e8b3877c988e905450a968219be054a))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **BREAKING** **FEAT**(contracts,flutter_core,home,onboarding,settings): take the symbol of the app and the icons of the status bar from one place each ([#143](https://github.com/saymyframe/smf_flutter_cli/issues/143)). ([43a87a36](https://github.com/saymyframe/smf_flutter_cli/commit/43a87a36c3d847dc1398f415ec64de46a3a1a177))
 - **BREAKING** **FEAT**(contracts,go_router,bottom_tabs,home,settings): label the destinations in the language of the app ([#127](https://github.com/saymyframe/smf_flutter_cli/issues/127)). ([7cc173f0](https://github.com/saymyframe/smf_flutter_cli/commit/7cc173f0756807c274a98bfceeac3b8db99bb835))
 - **BREAKING** **FEAT**(contracts): keep the platforms of the app in AppIdentity ([#58](https://github.com/saymyframe/smf_flutter_cli/issues/58)). ([eb1225ce](https://github.com/saymyframe/smf_flutter_cli/commit/eb1225cea24a9a4e6d5cc0375532ada7d71af96a))

## 0.3.0

> Note: This release has breaking changes.

 - **FIX**(firebase_core): fix Firebase installation process across platforms. ([#14](https://github.com/saymyframe/smf_flutter_cli/issues/14)). ([103a3080](https://github.com/saymyframe/smf_flutter_cli/commit/103a3080f19314d631891e5951a4f6f52d8a6f3e))
 - **FEAT**: firebase crashlytics module. ([beffc40b](https://github.com/saymyframe/smf_flutter_cli/commit/beffc40bd2c28dcbc07fdf4f63fa22534d2632e3))
 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

## 0.2.0

> Note: This release has breaking changes.

 - **REFACTOR**: remove hardcoded values and fix Firebase/Home module dependencies. ([f60c4f94](https://github.com/saymyframe/smf_modules/commit/f60c4f94e80c5a19cadd30a96ae2d65555037970))
 - **BREAKING** **FEAT**(modules): migrate modules to factories with profile support. ([b94a95dd](https://github.com/saymyframe/smf_modules/commit/b94a95ddacf7eeeafadf86abd163c73e394331a6))

## 0.1.0

- Initial version.
