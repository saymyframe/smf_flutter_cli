## 0.5.3

 - Update a dependency to the latest release.

## 0.5.2

 - **FIX**(settings): let a screen reader read each setting in its place ([#436](https://github.com/saymyframe/smf_flutter_cli/issues/436)). ([f0b93745](https://github.com/saymyframe/smf_flutter_cli/commit/f0b937459b3edaa855c847bd9d508d2cfc428423))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

## 0.5.1

 - Update a dependency to the latest release.

## 0.5.0

> Note: This release has breaking changes.

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FEAT**(in_app_review): add the provider of the review role on in_app_review ([#344](https://github.com/saymyframe/smf_flutter_cli/issues/344)). ([261276aa](https://github.com/saymyframe/smf_flutter_cli/commit/261276aa85539fc96c66b86639cc85c7f3718ede))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))
 - **BREAKING** **FEAT**(contracts): let an entry of the settings screen hide, through a function that the screen asks ([#334](https://github.com/saymyframe/smf_flutter_cli/issues/334)). ([bd6cfe5d](https://github.com/saymyframe/smf_flutter_cli/commit/bd6cfe5daa43f6edb93a4ca1bfb7ebe7e26edcd5))
 - **BREAKING** **FEAT**(contracts): show a not-found screen of the router role in the language of the app ([#326](https://github.com/saymyframe/smf_flutter_cli/issues/326)). ([0d5c065c](https://github.com/saymyframe/smf_flutter_cli/commit/0d5c065c249124a5b2ca9d9f709116407a75d023))

## 0.4.4

 - Update a dependency to the latest release.

## 0.4.3

 - **FIX**(settings): fit the note of an app without settings on a phone in landscape ([#254](https://github.com/saymyframe/smf_flutter_cli/issues/254)). ([57370b68](https://github.com/saymyframe/smf_flutter_cli/commit/57370b6814d16de636b62c01b90fcdd3d5b36787))

## 0.4.2

 - Update a dependency to the latest release.

## 0.4.1

 - **FEAT**(contracts): warn of the destinations of an app without a main navigation ([#175](https://github.com/saymyframe/smf_flutter_cli/issues/175)). ([39a624ba](https://github.com/saymyframe/smf_flutter_cli/commit/39a624ba72cb4d4c878409f46bb8b266820d3ebd))

## 0.4.0

> Note: This release has breaking changes.

 - **FEAT**(settings,contracts): show the settings as one group, the theme modes as segments and the languages in a sheet ([#140](https://github.com/saymyframe/smf_flutter_cli/issues/140)). ([72a29d05](https://github.com/saymyframe/smf_flutter_cli/commit/72a29d05024e6a5f7326e1c446d9b6833d4a9054))
 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**(contracts,settings): describe the settings screen in the guide for coding agents ([#129](https://github.com/saymyframe/smf_flutter_cli/issues/129)). ([f6353e4d](https://github.com/saymyframe/smf_flutter_cli/commit/f6353e4d8a864949a5b58ce78b8e3c4ddeff7175))
 - **FEAT**(settings): read the title of the settings screen in the language of the app ([#128](https://github.com/saymyframe/smf_flutter_cli/issues/128)). ([493dff7b](https://github.com/saymyframe/smf_flutter_cli/commit/493dff7bdb396a6d4ee89cb5220fad22fa9f68bc))
 - **FEAT**(settings): add the settings module, a screen for the entries of the modules ([#108](https://github.com/saymyframe/smf_flutter_cli/issues/108)). ([72264395](https://github.com/saymyframe/smf_flutter_cli/commit/722643958073a814660bbf51bd7eb4352dad40e7))
 - **DOCS**(settings): say why nothing opens the settings screen of an app without another screen, with any layout. ([696d4ccd](https://github.com/saymyframe/smf_flutter_cli/commit/696d4ccdc457aff78625dfcac08d2adc063619a9))
 - **BREAKING** **FEAT**(contracts,flutter_core,home,onboarding,settings): take the symbol of the app and the icons of the status bar from one place each ([#143](https://github.com/saymyframe/smf_flutter_cli/issues/143)). ([43a87a36](https://github.com/saymyframe/smf_flutter_cli/commit/43a87a36c3d847dc1398f415ec64de46a3a1a177))
 - **BREAKING** **FEAT**(contracts,go_router,bottom_tabs,home,settings): label the destinations in the language of the app ([#127](https://github.com/saymyframe/smf_flutter_cli/issues/127)). ([7cc173f0](https://github.com/saymyframe/smf_flutter_cli/commit/7cc173f0756807c274a98bfceeac3b8db99bb835))

