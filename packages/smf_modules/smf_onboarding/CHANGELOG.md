## 0.7.3

 - Update a dependency to the latest release.

## 0.7.2

 - **FIX**(onboarding): show the title of a page on a small phone, and keep the buttons where VoiceOver finds them after a turn ([#437](https://github.com/saymyframe/smf_flutter_cli/issues/437)). ([f19517a7](https://github.com/saymyframe/smf_flutter_cli/commit/f19517a717b6d7966d5862588265e8a24f0b2d04))
 - **FIX**(onboarding): show one page, with its texts, marks and button, whatever the size of the screen ([#435](https://github.com/saymyframe/smf_flutter_cli/issues/435)). ([cf272293](https://github.com/saymyframe/smf_flutter_cli/commit/cf272293f6b8c4014190b557afbb3db2aa7363e5))
 - **FIX**(firebase_analytics): send the calls in the order of the app, so that an event keeps its screen on Android ([#434](https://github.com/saymyframe/smf_flutter_cli/issues/434)). ([6d53dc5c](https://github.com/saymyframe/smf_flutter_cli/commit/6d53dc5ccf7400753ecd0e5f9fd622908f34fcd5))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **FIX**(onboarding): keep the page when the phone turns during a step, tell a screen reader which page shows, and leave room for the page on a low screen ([#428](https://github.com/saymyframe/smf_flutter_cli/issues/428)). ([61ae7f90](https://github.com/saymyframe/smf_flutter_cli/commit/61ae7f90cf7a058c46ab6c0e0a5abedc67d49c04))
 - **FEAT**(onboarding): give analytics the answers of the question pages ([#424](https://github.com/saymyframe/smf_flutter_cli/issues/424)). ([5f220c92](https://github.com/saymyframe/smf_flutter_cli/commit/5f220c9238f54595a87e1db22cffb2a9e4122903))
 - **FEAT**(onboarding): add question pages whose answers the app keeps ([#421](https://github.com/saymyframe/smf_flutter_cli/issues/421)). ([b523c839](https://github.com/saymyframe/smf_flutter_cli/commit/b523c839a274bc961b4c051443c1b0c3e59b4ec0))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

## 0.7.1

 - Update a dependency to the latest release.

## 0.7.0

> Note: This release has breaking changes.

 - **FIX**(onboarding): let the button below the pages act only on the page that the user sees, and run the action of a step once ([#369](https://github.com/saymyframe/smf_flutter_cli/issues/369)). ([756323a3](https://github.com/saymyframe/smf_flutter_cli/commit/756323a3dd4915ac88dec0c8bdd7e7784f34ff7c))
 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FEAT**(contracts): give the state manager the values of remote config and whether the onboarding is finished, and check the bridges in running apps ([#347](https://github.com/saymyframe/smf_flutter_cli/issues/347)). ([586af5c0](https://github.com/saymyframe/smf_flutter_cli/commit/586af5c0172cf049887e1c38edd0a136d96ddf9c))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))

## 0.6.1

 - Update a dependency to the latest release.

## 0.6.0

> Note: This release has breaking changes.

 - **FIX**(onboarding): break the titles of the onboarding between words on a small phone with a large text size ([#266](https://github.com/saymyframe/smf_flutter_cli/issues/266)). ([f93373c8](https://github.com/saymyframe/smf_flutter_cli/commit/f93373c8cd343c61f9f1db58202ed21be379749e))
 - **BREAKING** **FEAT**(contracts): add the stage offer of the onboarding steps and give the action of a step the context of the onboarding screen ([#247](https://github.com/saymyframe/smf_flutter_cli/issues/247)). ([d054df6f](https://github.com/saymyframe/smf_flutter_cli/commit/d054df6f197d5891c6316167c76f467394465afc))

## 0.5.1

 - **FEAT**(local_notifications): add a provider of the notifications role on flutter_local_notifications ([#206](https://github.com/saymyframe/smf_flutter_cli/issues/206)). ([d16e9a43](https://github.com/saymyframe/smf_flutter_cli/commit/d16e9a4349cf578660660b535744b66490995fb6))
 - **FEAT**(onboarding): show the steps that the modules of the app add to the onboarding ([#203](https://github.com/saymyframe/smf_flutter_cli/issues/203)). ([32652cbf](https://github.com/saymyframe/smf_flutter_cli/commit/32652cbf289502cce513a2e2c9a7720d0791fa1c))

## 0.5.0

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(contracts,onboarding): say when a guard is asked and whether it brings the user back ([#152](https://github.com/saymyframe/smf_flutter_cli/issues/152)). ([7b12df77](https://github.com/saymyframe/smf_flutter_cli/commit/7b12df77edbc4a785ae192b8c16bbca0523197ac))
 - **BREAKING** **FEAT**(contracts,onboarding): close the flow of a guard that allows ([#150](https://github.com/saymyframe/smf_flutter_cli/issues/150)). ([731e53f9](https://github.com/saymyframe/smf_flutter_cli/commit/731e53f9bf3c7147f8fa8c6e781788b1ee67b47f))

## 0.4.0

> Note: This release has breaking changes.

 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**(onboarding): show the pages as cells of the periodic table, with motion ([#137](https://github.com/saymyframe/smf_flutter_cli/issues/137)). ([875e738a](https://github.com/saymyframe/smf_flutter_cli/commit/875e738a10c4a002588684119da265d37f9f7a11))
 - **FEAT**(onboarding): add the onboarding of the first run ([#126](https://github.com/saymyframe/smf_flutter_cli/issues/126)). ([009d74d1](https://github.com/saymyframe/smf_flutter_cli/commit/009d74d11fad0840b883e5cd601872e4d6441700))
 - **BREAKING** **FEAT**(contracts,flutter_core,home,onboarding,settings): take the symbol of the app and the icons of the status bar from one place each ([#143](https://github.com/saymyframe/smf_flutter_cli/issues/143)). ([43a87a36](https://github.com/saymyframe/smf_flutter_cli/commit/43a87a36c3d847dc1398f415ec64de46a3a1a177))

