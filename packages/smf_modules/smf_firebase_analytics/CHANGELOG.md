## 0.8.1

 - Update a dependency to the latest release.

## 0.8.0

> Note: This release has breaking changes.

 - **FIX**(firebase_analytics): give Firebase the user who signed in or out while collection was off ([#439](https://github.com/saymyframe/smf_flutter_cli/issues/439)). ([07390fc8](https://github.com/saymyframe/smf_flutter_cli/commit/07390fc8cdfab7b29db051ce1da6037513ed3c12))
 - **FIX**(firebase_analytics): send the calls in the order of the app, so that an event keeps its screen on Android ([#434](https://github.com/saymyframe/smf_flutter_cli/issues/434)). ([6d53dc5c](https://github.com/saymyframe/smf_flutter_cli/commit/6d53dc5ccf7400753ecd0e5f9fd622908f34fcd5))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))
 - **BREAKING** **FEAT**(contracts): let modules give the analytics role events and user properties ([#420](https://github.com/saymyframe/smf_flutter_cli/issues/420)). ([644da668](https://github.com/saymyframe/smf_flutter_cli/commit/644da668d21e8ece16d5ace4888817934a6767f7))

## 0.7.0

> Note: This release has breaking changes.

 - **FIX**(contracts,go_router,paywall): let the screen listeners of the router hear of a named route that code shows on the root navigator, and name the route of the onboarding's paywall ([#386](https://github.com/saymyframe/smf_flutter_cli/issues/386)). ([6a71a280](https://github.com/saymyframe/smf_flutter_cli/commit/6a71a280422a6d1e7febf5564ffb245ef7c6e6fa))
 - **BREAKING** **FEAT**(contracts): let the main navigation show a strip that other roles fill, on every destination ([#407](https://github.com/saymyframe/smf_flutter_cli/issues/407)). ([4c2f12b1](https://github.com/saymyframe/smf_flutter_cli/commit/4c2f12b10495ce4c430de8c203ca5b7f8b46059b))

## 0.6.0

> Note: This release has breaking changes.

 - **DOCS**(posthog,firebase_analytics): say what the first launch and an opt-out send, as the devices showed ([#365](https://github.com/saymyframe/smf_flutter_cli/issues/365)). ([bd3e2e4a](https://github.com/saymyframe/smf_flutter_cli/commit/bd3e2e4a40535e76b2a84ce2bb2a8a89290b65c7))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))
 - **BREAKING** **FEAT**(contracts): keep the setting of analytics collection across restarts, and let an app start with it off ([#338](https://github.com/saymyframe/smf_flutter_cli/issues/338)). ([3e2c37b0](https://github.com/saymyframe/smf_flutter_cli/commit/3e2c37b04c1be0a20ae5971be7d535a134c95426))

## 0.5.0

> Note: This release has breaking changes.

 - **DOCS**(firebase_messaging,firebase_analytics): say what repeats for each project ([#304](https://github.com/saymyframe/smf_flutter_cli/issues/304)). ([76a27328](https://github.com/saymyframe/smf_flutter_cli/commit/76a27328c1380b6c03783f923333c66a941c23a1))
 - **BREAKING** **FEAT**(firebase_core): configure Firebase for each flavor ([#297](https://github.com/saymyframe/smf_flutter_cli/issues/297)). ([f08f2a15](https://github.com/saymyframe/smf_flutter_cli/commit/f08f2a15522ee292462c3bfb7c5bec24bb9794a8))

## 0.4.3

 - **FIX**(firebase_analytics): turn off the screen views that Firebase logs itself ([#273](https://github.com/saymyframe/smf_flutter_cli/issues/273)). ([e90566e0](https://github.com/saymyframe/smf_flutter_cli/commit/e90566e03115e3c61a12984adf6f1e83a8b3d9cb))

## 0.4.2

 - **FEAT**(firebase_auth,firebase_analytics): the steps by hand of Apple, Google Play and Analytics ([#236](https://github.com/saymyframe/smf_flutter_cli/issues/236)). ([e009ede2](https://github.com/saymyframe/smf_flutter_cli/commit/e009ede2c1b205763ef4ad05455defb8fcdf8b9e))

## 0.4.1

 - Update a dependency to the latest release.

## 0.4.0

> Note: This release has breaking changes.

 - **FIX**(contracts): leave out a provider of analytics or crash reporting that fails to be created. ([52d5b07b](https://github.com/saymyframe/smf_flutter_cli/commit/52d5b07b6804f1459eec52cbd6f880b4b1d57df7))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **BREAKING** **TEST**(cli): run the app tests with the platform mocks of every module of the app, next to other providers of their roles ([#75](https://github.com/saymyframe/smf_flutter_cli/issues/75)). ([87001859](https://github.com/saymyframe/smf_flutter_cli/commit/87001859841890e28f3a9ab2ba685ee32c9bdd87))
 - **BREAKING** **FEAT**(contracts,go_router,bottom_tabs,home,settings): label the destinations in the language of the app ([#127](https://github.com/saymyframe/smf_flutter_cli/issues/127)). ([7cc173f0](https://github.com/saymyframe/smf_flutter_cli/commit/7cc173f0756807c274a98bfceeac3b8db99bb835))

## 0.3.0

> Note: This release has breaking changes.

 - **FIX**(firebase_analytics): add bloc and riverpod variants of the demo feature ([#24](https://github.com/saymyframe/smf_flutter_cli/issues/24)). ([52212678](https://github.com/saymyframe/smf_flutter_cli/commit/52212678b9bf3bb825cbcf8f86df7953d7dad36e))
 - **FIX**(firebase_core): fix Firebase installation process across platforms. ([#14](https://github.com/saymyframe/smf_flutter_cli/issues/14)). ([103a3080](https://github.com/saymyframe/smf_flutter_cli/commit/103a3080f19314d631891e5951a4f6f52d8a6f3e))
 - **FEAT**: firebase crashlytics module. ([beffc40b](https://github.com/saymyframe/smf_flutter_cli/commit/beffc40bd2c28dcbc07fdf4f63fa22534d2632e3))
 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

## 0.2.0

> Note: This release has breaking changes.

 - **REFACTOR**: remove hardcoded values and fix Firebase/Home module dependencies. ([f60c4f94](https://github.com/saymyframe/smf_modules/commit/f60c4f94e80c5a19cadd30a96ae2d65555037970))
 - **BREAKING** **FEAT**(modules): migrate modules to factories with profile support. ([b94a95dd](https://github.com/saymyframe/smf_modules/commit/b94a95ddacf7eeeafadf86abd163c73e394331a6))

## 0.1.0

- Initial version.
