## 0.10.1

 - Update a dependency to the latest release.

## 0.10.0

> Note: This release has breaking changes.

 - **FIX**(firebase_analytics): give Firebase the user who signed in or out while collection was off ([#439](https://github.com/saymyframe/smf_flutter_cli/issues/439)). ([07390fc8](https://github.com/saymyframe/smf_flutter_cli/commit/07390fc8cdfab7b29db051ce1da6037513ed3c12))
 - **FIX**(posthog): keep the flavor and the user on an event right after a change of the user ([#438](https://github.com/saymyframe/smf_flutter_cli/issues/438)). ([716e343d](https://github.com/saymyframe/smf_flutter_cli/commit/716e343dc9767ec35705c0ebf31fc04ab6733523))
 - **FIX**(posthog): name the screen that the user sees on the events after a sign-out or a change of the user ([#433](https://github.com/saymyframe/smf_flutter_cli/issues/433)). ([373f993c](https://github.com/saymyframe/smf_flutter_cli/commit/373f993cd41a8611fa50c970ad8e98fba9fdcf29))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))
 - **BREAKING** **FEAT**(contracts): let modules give the analytics role events and user properties ([#420](https://github.com/saymyframe/smf_flutter_cli/issues/420)). ([644da668](https://github.com/saymyframe/smf_flutter_cli/commit/644da668d21e8ece16d5ace4888817934a6767f7))

## 0.9.1

 - **FIX**(contracts,go_router,paywall): let the screen listeners of the router hear of a named route that code shows on the root navigator, and name the route of the onboarding's paywall ([#386](https://github.com/saymyframe/smf_flutter_cli/issues/386)). ([6a71a280](https://github.com/saymyframe/smf_flutter_cli/commit/6a71a280422a6d1e7febf5564ffb245ef7c6e6fa))

## 0.9.0

 - **FEAT**(posthog): add the PostHog provider of the analytics role on posthog_flutter ([#350](https://github.com/saymyframe/smf_flutter_cli/issues/350)). ([476582ea](https://github.com/saymyframe/smf_flutter_cli/commit/476582ea339354fa65962f3ea0acc108ccd0fe4f))
 - **DOCS**(posthog,firebase_analytics): say what the first launch and an opt-out send, as the devices showed ([#365](https://github.com/saymyframe/smf_flutter_cli/issues/365)). ([bd3e2e4a](https://github.com/saymyframe/smf_flutter_cli/commit/bd3e2e4a40535e76b2a84ce2bb2a8a89290b65c7))
 - **DOCS**: plainer READMEs, pubspec descriptions and agent notes of the 0.9 modules ([#356](https://github.com/saymyframe/smf_flutter_cli/issues/356)). ([9f9b5edf](https://github.com/saymyframe/smf_flutter_cli/commit/9f9b5edfcf6137252645b73fb974d8f8ab09444c))

