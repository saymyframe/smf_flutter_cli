## 0.8.0

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))

## 0.7.2

 - Update a dependency to the latest release.

## 0.7.1

 - Update a dependency to the latest release.

## 0.7.0

> Note: This release has breaking changes.

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FIX**(gen_l10n): give gen-l10n a header that ignores deprecated_member_use, so a new app analyzes clean on Flutter 3.50 ([#333](https://github.com/saymyframe/smf_flutter_cli/issues/333)). ([841fbdf4](https://github.com/saymyframe/smf_flutter_cli/commit/841fbdf4cbf5c290a67f1a07c752b1e4f0a74c02))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))

## 0.6.1

 - **FIX**(contracts): import flutter_localizations with a prefix, so that the root still compiles after dart fix of Flutter 3.50 ([#328](https://github.com/saymyframe/smf_flutter_cli/issues/328)). ([4a851e22](https://github.com/saymyframe/smf_flutter_cli/commit/4a851e22cbcc4047b2a36b2a84ffb3e02eefbfe0))

## 0.6.0

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(flutter_core): three native flavors in every app ([#286](https://github.com/saymyframe/smf_flutter_cli/issues/286)). ([0294ab7a](https://github.com/saymyframe/smf_flutter_cli/commit/0294ab7a78fe4f26ec3b238fe91bb4efd28aec4b))

## 0.5.1

 - Update a dependency to the latest release.

## 0.5.0

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(flutter_core): give the fallback start screen only to an app that no route starts ([#192](https://github.com/saymyframe/smf_flutter_cli/issues/192)). ([9cc0a8f1](https://github.com/saymyframe/smf_flutter_cli/commit/9cc0a8f19515e003b50778cb1c5a627aa1f1daa5))

## 0.4.1

 - Update a dependency to the latest release.

## 0.4.0

 - **FEAT**(flutter_core): give the fallback start screen the look of the app ([#139](https://github.com/saymyframe/smf_flutter_cli/issues/139)). ([75d223f1](https://github.com/saymyframe/smf_flutter_cli/commit/75d223f1644b821594a73f88099fa720c65d673e))
 - **FEAT**(contracts): remember the language of the app and let the user choose it in the settings ([#120](https://github.com/saymyframe/smf_flutter_cli/issues/120)). ([9f3c847b](https://github.com/saymyframe/smf_flutter_cli/commit/9f3c847bc372a9b6a1d852d7cf6da2a69f172afe))
 - **FEAT**(gen_l10n): provide the localization role with gen-l10n of Flutter ([#117](https://github.com/saymyframe/smf_flutter_cli/issues/117)). ([36afeb32](https://github.com/saymyframe/smf_flutter_cli/commit/36afeb32e8e21c1a14fb4345bbbbcd252bd7260a))

