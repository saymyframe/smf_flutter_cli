## 0.8.3

 - Update a dependency to the latest release.

## 0.8.2

 - **FIX**(firebase_analytics): give Firebase the user who signed in or out while collection was off ([#439](https://github.com/saymyframe/smf_flutter_cli/issues/439)). ([07390fc8](https://github.com/saymyframe/smf_flutter_cli/commit/07390fc8cdfab7b29db051ce1da6037513ed3c12))
 - **FIX**(paywall): give large texts room, and keep the dots of the links between them ([#430](https://github.com/saymyframe/smf_flutter_cli/issues/430)). ([e0d1a3e5](https://github.com/saymyframe/smf_flutter_cli/commit/e0d1a3e551c1b336854ea17ddebf5dfc9a811208))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **FIX**(paywall): keep words whole beside a long price, announce plans as radio buttons, and raise two contrasts ([#427](https://github.com/saymyframe/smf_flutter_cli/issues/427)). ([0ec8364a](https://github.com/saymyframe/smf_flutter_cli/commit/0ec8364afeabbee32dcaa10fd4233947a3a62c76))
 - **FEAT**(paywall): tell analytics which look the user saw and bought from ([#426](https://github.com/saymyframe/smf_flutter_cli/issues/426)). ([28a7b11f](https://github.com/saymyframe/smf_flutter_cli/commit/28a7b11fc57724e1812e99d7946b65de24e6ce76))
 - **FEAT**(paywall): add a comparison look and a free trial look, chosen by remote config ([#422](https://github.com/saymyframe/smf_flutter_cli/issues/422)). ([c03590a0](https://github.com/saymyframe/smf_flutter_cli/commit/c03590a078256142a30b4a09dd1af5072cb0536c))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

## 0.8.1

 - **FIX**(contracts,go_router,paywall): let the screen listeners of the router hear of a named route that code shows on the root navigator, and name the route of the onboarding's paywall ([#386](https://github.com/saymyframe/smf_flutter_cli/issues/386)). ([6a71a280](https://github.com/saymyframe/smf_flutter_cli/commit/6a71a280422a6d1e7febf5564ffb245ef7c6e6fa))

## 0.8.0

> Note: This release has breaking changes.

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))

## 0.7.1

 - Update a dependency to the latest release.

## 0.7.0

 - **FEAT**(paywall): add the paywall, its guard of premium and the subscription screen, in a bloc and a riverpod variant ([#265](https://github.com/saymyframe/smf_flutter_cli/issues/265)). ([e65f88ba](https://github.com/saymyframe/smf_flutter_cli/commit/e65f88ba07965ca3923026f3c8aaa7fbc155b1a2))
 - **DOCS**(paywall): say that the paywall has its close button only over a page. ([c25bfdc6](https://github.com/saymyframe/smf_flutter_cli/commit/c25bfdc6e34c8d83dc7473357e9548794eabae70))

