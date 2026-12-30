## 0.12.0

> Note: This release has breaking changes.

 - **FIX**(contracts): correct what a release asks the stores and tells the developer ([#457](https://github.com/saymyframe/smf_flutter_cli/issues/457)). ([8bb49dfb](https://github.com/saymyframe/smf_flutter_cli/commit/8bb49dfb6d1847d92d1b195d8ed599fa0b5859c3))
 - **FIX**(flutter_core): check the id of an app first in a build for Google Play ([#452](https://github.com/saymyframe/smf_flutter_cli/issues/452)). ([41190ddb](https://github.com/saymyframe/smf_flutter_cli/commit/41190ddbbb7ea5f4603504761c89cf369179e0f3))
 - **FEAT**(firebase_core): stop a store build without Firebase for prod ([#453](https://github.com/saymyframe/smf_flutter_cli/issues/453)). ([a0b33cde](https://github.com/saymyframe/smf_flutter_cli/commit/a0b33cdeed70ae206b7e19e66bd9f034be75887b))
 - **BREAKING** **FEAT**(contracts): let a module name a Dart tool that CI needs for iOS ([#456](https://github.com/saymyframe/smf_flutter_cli/issues/456)). ([b2d6ed20](https://github.com/saymyframe/smf_flutter_cli/commit/b2d6ed208019348eec9f2fcc155c684917c3361a))
 - **BREAKING** **FEAT**(contracts,github_actions): release to TestFlight ([#455](https://github.com/saymyframe/smf_flutter_cli/issues/455)). ([1c8ef56b](https://github.com/saymyframe/smf_flutter_cli/commit/1c8ef56bb9f9b8d578bf648c1e50171eb42d9fa7))
 - **BREAKING** **FEAT**(contracts,github_actions): release to the internal track of Google Play ([#454](https://github.com/saymyframe/smf_flutter_cli/issues/454)). ([5070c7cc](https://github.com/saymyframe/smf_flutter_cli/commit/5070c7cc7973cfc6ea949e28748348f1ffcbc10d))
 - **BREAKING** **FEAT**(contracts): sign the release build of prod with your upload key ([#450](https://github.com/saymyframe/smf_flutter_cli/issues/450)). ([42c208c6](https://github.com/saymyframe/smf_flutter_cli/commit/42c208c6b6adbed5a3524099d8cc78133d63496e))
 - **BREAKING** **FEAT**(contracts): tell CI which variables each command reads ([#448](https://github.com/saymyframe/smf_flutter_cli/issues/448)). ([ec3e0ba3](https://github.com/saymyframe/smf_flutter_cli/commit/ec3e0ba3f8fd6ea8d761b7491c3a21e4783ca46c))

## 0.11.0

> Note: This release has breaking changes.

 - **FIX**(firebase_remote_config): start the app without waiting for the network on Android ([#425](https://github.com/saymyframe/smf_flutter_cli/issues/425)). ([95308f60](https://github.com/saymyframe/smf_flutter_cli/commit/95308f6014d8f15e3f3f8c3f9c80a86f4345f992))
 - **FIX**(firebase_messaging): ask Firebase for the push address again on Android after a registration that failed ([#423](https://github.com/saymyframe/smf_flutter_cli/issues/423)). ([da36d902](https://github.com/saymyframe/smf_flutter_cli/commit/da36d902db9818485833983650b9439fdf760fe4))
 - **FIX**(firebase_analytics): give Firebase the user who signed in or out while collection was off ([#439](https://github.com/saymyframe/smf_flutter_cli/issues/439)). ([07390fc8](https://github.com/saymyframe/smf_flutter_cli/commit/07390fc8cdfab7b29db051ce1da6037513ed3c12))
 - **FIX**(settings): let a screen reader read each setting in its place ([#436](https://github.com/saymyframe/smf_flutter_cli/issues/436)). ([f0b93745](https://github.com/saymyframe/smf_flutter_cli/commit/f0b937459b3edaa855c847bd9d508d2cfc428423))
 - **FIX**(onboarding): show one page, with its texts, marks and button, whatever the size of the screen ([#435](https://github.com/saymyframe/smf_flutter_cli/issues/435)). ([cf272293](https://github.com/saymyframe/smf_flutter_cli/commit/cf272293f6b8c4014190b557afbb3db2aa7363e5))
 - **FIX**(contracts): take Reduce Motion of iOS for less motion in the whole app ([#431](https://github.com/saymyframe/smf_flutter_cli/issues/431)). ([4a447eed](https://github.com/saymyframe/smf_flutter_cli/commit/4a447eed22b438c3c335de838cdddbaf3c711180))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **FIX**(onboarding): keep the page when the phone turns during a step, tell a screen reader which page shows, and leave room for the page on a low screen ([#428](https://github.com/saymyframe/smf_flutter_cli/issues/428)). ([61ae7f90](https://github.com/saymyframe/smf_flutter_cli/commit/61ae7f90cf7a058c46ab6c0e0a5abedc67d49c04))
 - **FEAT**(paywall): add a comparison look and a free trial look, chosen by remote config ([#422](https://github.com/saymyframe/smf_flutter_cli/issues/422)). ([c03590a0](https://github.com/saymyframe/smf_flutter_cli/commit/c03590a078256142a30b4a09dd1af5072cb0536c))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))
 - **BREAKING** **FEAT**(contracts): let modules give the analytics role events and user properties ([#420](https://github.com/saymyframe/smf_flutter_cli/issues/420)). ([644da668](https://github.com/saymyframe/smf_flutter_cli/commit/644da668d21e8ece16d5ace4888817934a6767f7))

## 0.10.0

> Note: This release has breaking changes.

 - **REFACTOR**(contracts): name the import of appPurchases once and give the translations of a text of Info.plist a function of their own, which SonarCloud reports. ([cce5dabc](https://github.com/saymyframe/smf_flutter_cli/commit/cce5dabca2d1234a4726264cae55e3e50ef32b7f))
 - **REFACTOR**(contracts,pipeline,cli): split five functions and two parameter lists, and name a repeated option, which SonarCloud reports. ([14136e97](https://github.com/saymyframe/smf_flutter_cli/commit/14136e97131b6d5ae4bd384048247daf312633b1))
 - **FIX**(contracts,cli): leave nothing of the app behind when a second Ctrl-C quits at once, and stop a login or flutterfire on SIGTERM ([#399](https://github.com/saymyframe/smf_flutter_cli/issues/399)). ([b08a3a93](https://github.com/saymyframe/smf_flutter_cli/commit/b08a3a93e6a6e0e87daf6ed9d954fca1448e6128))
 - **FIX**(contracts): mark the name of each language in the setting of the language with that language, so that a screen reader reads it in that language ([#388](https://github.com/saymyframe/smf_flutter_cli/issues/388)). ([434a4336](https://github.com/saymyframe/smf_flutter_cli/commit/434a43367277c80fa9bc89e3d696100c370b5fce))
 - **FIX**(contracts,go_router,paywall): let the screen listeners of the router hear of a named route that code shows on the root navigator, and name the route of the onboarding's paywall ([#386](https://github.com/saymyframe/smf_flutter_cli/issues/386)). ([6a71a280](https://github.com/saymyframe/smf_flutter_cli/commit/6a71a280422a6d1e7febf5564ffb245ef7c6e6fa))
 - **FIX**(contracts,pipeline): index the URI of each configuration of a conditional import or export, so that the checks of the harness see it ([#385](https://github.com/saymyframe/smf_flutter_cli/issues/385)). ([25737437](https://github.com/saymyframe/smf_flutter_cli/commit/25737437b26398619652cca7dcd0b0ed9ffa0b8b))
 - **FIX**(contracts): refuse a socket family whose places end with an underscore and the name of another ([#380](https://github.com/saymyframe/smf_flutter_cli/issues/380)). ([1301952f](https://github.com/saymyframe/smf_flutter_cli/commit/1301952f87da13b5bfc28b4ec9a25b4198b795e1))
 - **FIX**(flutter_core,contracts,firebase_core,github_actions,email_feedback): name every place of a flavor in the README and the guide of an app, each module its own files ([#378](https://github.com/saymyframe/smf_flutter_cli/issues/378)). ([302d0f75](https://github.com/saymyframe/smf_flutter_cli/commit/302d0f75671c9f7aa391593d6039b2079a98fec9))
 - **FEAT**(contracts): add the ads role, with a banner in the strip of the main navigation, interstitials when due, consent and no ads while ad-free ([#410](https://github.com/saymyframe/smf_flutter_cli/issues/410)). ([1e346c0f](https://github.com/saymyframe/smf_flutter_cli/commit/1e346c0f7ce26b8fbd0038fc73e82fcc7ebd9096))
 - **FEAT**(contracts): let a module refuse the app of its context before the app is generated ([#393](https://github.com/saymyframe/smf_flutter_cli/issues/393)). ([acdccded](https://github.com/saymyframe/smf_flutter_cli/commit/acdccdedf3c83cebbf6ced2bd6dab8ba4f4684cc))
 - **BREAKING** **FEAT**(contracts): translate texts of Info.plist into each language of the app ([#409](https://github.com/saymyframe/smf_flutter_cli/issues/409)). ([0151b13e](https://github.com/saymyframe/smf_flutter_cli/commit/0151b13e2531d06ef9fd93b1377dfb4caa293e81))
 - **BREAKING** **FEAT**(contracts): let modules stop a store build of the app while it is not ready to ship ([#408](https://github.com/saymyframe/smf_flutter_cli/issues/408)). ([3490b7be](https://github.com/saymyframe/smf_flutter_cli/commit/3490b7be773e79db870fab3b606ce587c11eb361))
 - **BREAKING** **FEAT**(contracts): let the main navigation show a strip that other roles fill, on every destination ([#407](https://github.com/saymyframe/smf_flutter_cli/issues/407)). ([4c2f12b1](https://github.com/saymyframe/smf_flutter_cli/commit/4c2f12b10495ce4c430de8c203ca5b7f8b46059b))
 - **BREAKING** **FEAT**(contracts): let modules add R8 keep rules and arrays of dictionaries to Info.plist ([#406](https://github.com/saymyframe/smf_flutter_cli/issues/406)). ([d956058a](https://github.com/saymyframe/smf_flutter_cli/commit/d956058a485b3d53548b4706152c99da9f0686eb))
 - **BREAKING** **FEAT**(contracts): give the device a new push address when the user of the session changes ([#401](https://github.com/saymyframe/smf_flutter_cli/issues/401)). ([c20167ed](https://github.com/saymyframe/smf_flutter_cli/commit/c20167ed2594c972310252c501a8fde27a89fc5e))

## 0.9.0

> Note: This release has breaking changes.

 - **REFACTOR**(contracts,go_router): split four functions of rules and name a repeated line of a route, which SonarCloud reports. ([dbd69e46](https://github.com/saymyframe/smf_flutter_cli/commit/dbd69e46b37d3eda1e74ace95fbbe6e97185bb07))
 - **REFACTOR**(contracts): split the rule of the sequence of main() into smaller functions. ([b6a35cd7](https://github.com/saymyframe/smf_flutter_cli/commit/b6a35cd7c502d6403998aeae42dedce8dfd42abb))
 - **PERF**(pipeline): read each file of a bundle once and check no case twice, so the tests of the matrices take a fraction of the time ([#355](https://github.com/saymyframe/smf_flutter_cli/issues/355)). ([4edb3765](https://github.com/saymyframe/smf_flutter_cli/commit/4edb3765728093e6aac5694170fbd39fe0b0f4c2))
 - **FIX**(contracts): order the guide for coding agents by what an agent needs first, so that those sections fit the 32 KiB that Codex reads ([#372](https://github.com/saymyframe/smf_flutter_cli/issues/372)). ([6d31eb9c](https://github.com/saymyframe/smf_flutter_cli/commit/6d31eb9ca233cd00d59637505fa5cf59978f47a2))
 - **FIX**(onboarding): let the button below the pages act only on the page that the user sees, and run the action of a step once ([#369](https://github.com/saymyframe/smf_flutter_cli/issues/369)). ([756323a3](https://github.com/saymyframe/smf_flutter_cli/commit/756323a3dd4915ac88dec0c8bdd7e7784f34ff7c))
 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **FIX**(contracts,pipeline): report a clause of main() that rethrows past the clause that shows the screen ([#364](https://github.com/saymyframe/smf_flutter_cli/issues/364)). ([ef30c6cc](https://github.com/saymyframe/smf_flutter_cli/commit/ef30c6ccc24f658ea1ecfa07fce51b3776eb254a))
 - **FIX**(contracts): keep the words of the rows of the settings screen whole at a large text size ([#346](https://github.com/saymyframe/smf_flutter_cli/issues/346)). ([8951f55e](https://github.com/saymyframe/smf_flutter_cli/commit/8951f55eb8aadb2fdfadf614f06fdf185fcc4f9e))
 - **FIX**(contracts): the engine code of the app delegate needs a class that conforms to FlutterImplicitEngineDelegate. ([ca640588](https://github.com/saymyframe/smf_flutter_cli/commit/ca640588523300d7c0486ce20e4ff8400baf64bc))
 - **FIX**(contracts): the env check stops a release build without .env, not one with empty values. ([5041a00a](https://github.com/saymyframe/smf_flutter_cli/commit/5041a00ac0d09ac3da80e13ff9638bbf4c3fda1e))
 - **FIX**(contracts): the README of an app without keys says when a release build needs the values. ([4324ff3d](https://github.com/saymyframe/smf_flutter_cli/commit/4324ff3d8f8760fc62333048e3c5f407a68a2a48))
 - **FIX**(contracts): keep a run of spaces whole where a literal of the texts of the env check ends. ([eefe23bc](https://github.com/saymyframe/smf_flutter_cli/commit/eefe23bc18f9e526729382310c369571a6cfa7b4))
 - **FEAT**(posthog): add the PostHog provider of the analytics role on posthog_flutter ([#350](https://github.com/saymyframe/smf_flutter_cli/issues/350)). ([476582ea](https://github.com/saymyframe/smf_flutter_cli/commit/476582ea339354fa65962f3ea0acc108ccd0fe4f))
 - **FEAT**(contracts): give the state manager the values of remote config and whether the onboarding is finished, and check the bridges in running apps ([#347](https://github.com/saymyframe/smf_flutter_cli/issues/347)). ([586af5c0](https://github.com/saymyframe/smf_flutter_cli/commit/586af5c0172cf049887e1c38edd0a136d96ddf9c))
 - **FEAT**(in_app_review): add the provider of the review role on in_app_review ([#344](https://github.com/saymyframe/smf_flutter_cli/issues/344)). ([261276aa](https://github.com/saymyframe/smf_flutter_cli/commit/261276aa85539fc96c66b86639cc85c7f3718ede))
 - **FEAT**(contracts): add the feedback role, through which a user writes to the developer, with the entry Write to us ([#343](https://github.com/saymyframe/smf_flutter_cli/issues/343)). ([08c2d363](https://github.com/saymyframe/smf_flutter_cli/commit/08c2d363458327ecdfbe4259ac0bf39cc6367f82))
 - **FEAT**(contracts): add the review role, which asks for the review dialog of the store when one is due and opens the store page ([#339](https://github.com/saymyframe/smf_flutter_cli/issues/339)). ([d1bce387](https://github.com/saymyframe/smf_flutter_cli/commit/d1bce38733d96d5008c4f6aab47b5b2aff042e2c))
 - **FEAT**(contracts): let a module or the template of a role feed a role with data alone ([#341](https://github.com/saymyframe/smf_flutter_cli/issues/341)). ([cceae92b](https://github.com/saymyframe/smf_flutter_cli/commit/cceae92b4d3611640d21c4264fd83056a5611016))
 - **FEAT**(contracts): add the remote config role, with typed values from the modules and their defaults, which never hold the start ([#335](https://github.com/saymyframe/smf_flutter_cli/issues/335)). ([736acb62](https://github.com/saymyframe/smf_flutter_cli/commit/736acb62cf8fbc4ce33409fe539ef8e823b7eea8))
 - **DOCS**(contracts,dio): say which headers appRest keeps to the origin on a redirect, and how a test of an app with sign-in gives appRest tokens of its own ([#370](https://github.com/saymyframe/smf_flutter_cli/issues/370)). ([4ce81aff](https://github.com/saymyframe/smf_flutter_cli/commit/4ce81affb488a9ff87642465f6b0e624b7bdc930))
 - **DOCS**: plainer READMEs, pubspec descriptions and agent notes of the 0.9 modules ([#356](https://github.com/saymyframe/smf_flutter_cli/issues/356)). ([9f9b5edf](https://github.com/saymyframe/smf_flutter_cli/commit/9f9b5edfcf6137252645b73fb974d8f8ab09444c))
 - **DOCS**(contracts): say that the texts of the not-found screen bring Ukrainian into an app with a router. ([4fdf4ef6](https://github.com/saymyframe/smf_flutter_cli/commit/4fdf4ef6286ecb7955ffdada36a378b23bf63086))
 - **DOCS**(contracts): the compiler quotes the release error of the env role with escapes. ([08900a61](https://github.com/saymyframe/smf_flutter_cli/commit/08900a61fa3ddc4e54fd7ff10c7f708bc97aa1a5))
 - **BREAKING** **FIX**(contracts): stop a release build without the values of .env ([#324](https://github.com/saymyframe/smf_flutter_cli/issues/324)). ([c8aa95e1](https://github.com/saymyframe/smf_flutter_cli/commit/c8aa95e1b57012ebd70da1715d9a33573c8511c1))
 - **BREAKING** **FIX**(google_sign_in): check the iOS setup before the Google Sign-In SDK can stop the app ([#325](https://github.com/saymyframe/smf_flutter_cli/issues/325)). ([1d7b7b55](https://github.com/saymyframe/smf_flutter_cli/commit/1d7b7b557780b120fe1d372dcae07f59752d7a61))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))
 - **BREAKING** **FEAT**(contracts): follow the values that the controllers of roles keep in the state manager of the app ([#345](https://github.com/saymyframe/smf_flutter_cli/issues/345)). ([696fddc7](https://github.com/saymyframe/smf_flutter_cli/commit/696fddc7d363df4b2e7db5e9164740573f134aa2))
 - **BREAKING** **FEAT**(contracts): keep the setting of analytics collection across restarts, and let an app start with it off ([#338](https://github.com/saymyframe/smf_flutter_cli/issues/338)). ([3e2c37b0](https://github.com/saymyframe/smf_flutter_cli/commit/3e2c37b04c1be0a20ae5971be7d535a134c95426))
 - **BREAKING** **FEAT**(contracts): let an entry of the settings screen hide, through a function that the screen asks ([#334](https://github.com/saymyframe/smf_flutter_cli/issues/334)). ([bd6cfe5d](https://github.com/saymyframe/smf_flutter_cli/commit/bd6cfe5daa43f6edb93a4ca1bfb7ebe7e26edcd5))
 - **BREAKING** **FEAT**(contracts): show a not-found screen of the router role in the language of the app ([#326](https://github.com/saymyframe/smf_flutter_cli/issues/326)). ([0d5c065c](https://github.com/saymyframe/smf_flutter_cli/commit/0d5c065c249124a5b2ca9d9f709116407a75d023))

## 0.8.1

 - **FIX**(contracts): import flutter_localizations with a prefix, so that the root still compiles after dart fix of Flutter 3.50 ([#328](https://github.com/saymyframe/smf_flutter_cli/issues/328)). ([4a851e22](https://github.com/saymyframe/smf_flutter_cli/commit/4a851e22cbcc4047b2a36b2a84ffb3e02eefbfe0))

## 0.8.0

> Note: This release has breaking changes.

 - **REFACTOR**(contracts): split the checks of the flavors and of the CI pipeline into smaller functions. ([4fe62e2f](https://github.com/saymyframe/smf_flutter_cli/commit/4fe62e2f46248e59ce27cf2b75bb57e8d68302a5))
 - **FEAT**(contracts): let a module be selected by default in a run in a terminal, and offer home so ([#310](https://github.com/saymyframe/smf_flutter_cli/issues/310)). ([3eacd80d](https://github.com/saymyframe/smf_flutter_cli/commit/3eacd80def0cec6d0c1f8af25b2ac64969bca0b0))
 - **FEAT**(dio): provide the REST role with dio ([#308](https://github.com/saymyframe/smf_flutter_cli/issues/308)). ([1e1ae336](https://github.com/saymyframe/smf_flutter_cli/commit/1e1ae33682f31abf01d6e2e57957624e89220041))
 - **FEAT**(contracts): add the REST role, whose guarantees hold with every provider ([#300](https://github.com/saymyframe/smf_flutter_cli/issues/300)). ([06ed33d0](https://github.com/saymyframe/smf_flutter_cli/commit/06ed33d02d6e6aaa71abdf87eab4418377ff071b))
 - **FEAT**(contracts): the app icon and splash roles ([#292](https://github.com/saymyframe/smf_flutter_cli/issues/292)). ([6a1384ac](https://github.com/saymyframe/smf_flutter_cli/commit/6a1384aca95792e5d6db0e7ba904bc86d3800a28))
 - **FEAT**(contracts): the CI role ([#291](https://github.com/saymyframe/smf_flutter_cli/issues/291)). ([235978de](https://github.com/saymyframe/smf_flutter_cli/commit/235978de06bb8101bc402b0f9cf797f17588dc90))
 - **FEAT**(contracts): let the template of a role give the env role a key of its own ([#288](https://github.com/saymyframe/smf_flutter_cli/issues/288)). ([3f30d639](https://github.com/saymyframe/smf_flutter_cli/commit/3f30d639616c841b200c35e12331755dd8775b2a))
 - **FEAT**(contracts): run configurations for each flavor from the env role ([#287](https://github.com/saymyframe/smf_flutter_cli/issues/287)). ([3d971715](https://github.com/saymyframe/smf_flutter_cli/commit/3d9717154f273600e3ca6cafccb76a4c5c1ba53f))
 - **FEAT**(contracts): a default flavor in the flutter section of the pubspec ([#284](https://github.com/saymyframe/smf_flutter_cli/issues/284)). ([0fdf1895](https://github.com/saymyframe/smf_flutter_cli/commit/0fdf18952f439715216f75440b4e9a99c810ba6c))
 - **BREAKING** **FEAT**(contracts): remove the hosts of a step ([#305](https://github.com/saymyframe/smf_flutter_cli/issues/305)). ([057d76d0](https://github.com/saymyframe/smf_flutter_cli/commit/057d76d043d82eb72d3917d678b5f8387e0bd9c3))
 - **BREAKING** **FEAT**(contracts): give the session of the app the token of the user ([#293](https://github.com/saymyframe/smf_flutter_cli/issues/293)). ([4703346e](https://github.com/saymyframe/smf_flutter_cli/commit/4703346e3b980629f7a985454f835f9efe341819))
 - **BREAKING** **FEAT**(contracts): hold every provider of the app entry to the flavors of the role ([#289](https://github.com/saymyframe/smf_flutter_cli/issues/289)). ([b54cea70](https://github.com/saymyframe/smf_flutter_cli/commit/b54cea7017587c9acaa5881ea09cf32baeea4468))
 - **BREAKING** **FEAT**(flutter_core): three native flavors in every app ([#286](https://github.com/saymyframe/smf_flutter_cli/issues/286)). ([0294ab7a](https://github.com/saymyframe/smf_flutter_cli/commit/0294ab7a78fe4f26ec3b238fe91bb4efd28aec4b))

## 0.7.0

> Note: This release has breaking changes.

 - **REFACTOR**(contracts): split the check of the reads of the values of the app that SonarCloud finds too complex. ([dc69854c](https://github.com/saymyframe/smf_flutter_cli/commit/dc69854ceced397417f5919030c76d633946ffe1))
 - **REFACTOR**(contracts): split the checks of the onboarding steps that SonarCloud finds too complex ([#251](https://github.com/saymyframe/smf_flutter_cli/issues/251)). ([7ec11898](https://github.com/saymyframe/smf_flutter_cli/commit/7ec11898e1644e28c086ef31ed554ccfd15de584))
 - **REFACTOR**(contracts,pipeline,cli,sign_in): split the functions that SonarCloud finds too complex ([#240](https://github.com/saymyframe/smf_flutter_cli/issues/240)). ([7055060d](https://github.com/saymyframe/smf_flutter_cli/commit/7055060df967273c99faa10f381fcca99b19955b))
 - **FIX**(contracts): call the env role the env role in messages, not the values in .env role ([#277](https://github.com/saymyframe/smf_flutter_cli/issues/277)). ([90d58df8](https://github.com/saymyframe/smf_flutter_cli/commit/90d58df8d407de3a6058e7b2b9c39c293fc94ec9))
 - **FIX**(contracts): let a call made before the first start of a controller wait in its own zone ([#257](https://github.com/saymyframe/smf_flutter_cli/issues/257)). ([994cb3a6](https://github.com/saymyframe/smf_flutter_cli/commit/994cb3a6c670a6c0219aa9e6e5c91605c1325c87))
 - **FEAT**(contracts): add the env role ([#250](https://github.com/saymyframe/smf_flutter_cli/issues/250)). ([ade87c6f](https://github.com/saymyframe/smf_flutter_cli/commit/ade87c6fca5892aefd80e7a2677ce2b4ee36ef1e))
 - **FEAT**(contracts): add the purchases role, which sells premium access through one provider ([#245](https://github.com/saymyframe/smf_flutter_cli/issues/245)). ([745cd159](https://github.com/saymyframe/smf_flutter_cli/commit/745cd159b1c464821856d06521a29c9810b3d12d))
 - **FEAT**(contracts): say in the README of every app that Say My Frame generated it ([#239](https://github.com/saymyframe/smf_flutter_cli/issues/239)). ([a1e47e53](https://github.com/saymyframe/smf_flutter_cli/commit/a1e47e531aa1e0adbbf9aee74fc4e79402b6ac92))
 - **BREAKING** **FEAT**(contracts): add the stage offer of the onboarding steps and give the action of a step the context of the onboarding screen ([#247](https://github.com/saymyframe/smf_flutter_cli/issues/247)). ([d054df6f](https://github.com/saymyframe/smf_flutter_cli/commit/d054df6f197d5891c6316167c76f467394465afc))
 - **BREAKING** **FEAT**(contracts): add a .gitignore socket to the app entry role ([#243](https://github.com/saymyframe/smf_flutter_cli/issues/243)). ([27879740](https://github.com/saymyframe/smf_flutter_cli/commit/278797409cae63825923bd95865fca6d70a9d736))

## 0.6.0

> Note: This release has breaking changes.

 - **REFACTOR**(contracts): split the checks of the ways to sign in that SonarCloud finds too complex ([#228](https://github.com/saymyframe/smf_flutter_cli/issues/228)). ([bc6709e5](https://github.com/saymyframe/smf_flutter_cli/commit/bc6709e512b306b955bfb64c7daf9951b92afb40))
 - **FEAT**(contracts): the README section "Finish the setup" ([#232](https://github.com/saymyframe/smf_flutter_cli/issues/232)). ([d2114702](https://github.com/saymyframe/smf_flutter_cli/commit/d21147029fedb43e1b8b7f97898096403efd936f))
 - **FEAT**(sign_in): continue with the sign-in methods of the app ([#219](https://github.com/saymyframe/smf_flutter_cli/issues/219)). ([5c2a7051](https://github.com/saymyframe/smf_flutter_cli/commit/5c2a705198ce2e6ad525ed40983e3d8ce5c53db0))
 - **FEAT**(firebase_auth): sign in, link and delete with the credentials of the sign-in methods ([#205](https://github.com/saymyframe/smf_flutter_cli/issues/205)). ([caf1e446](https://github.com/saymyframe/smf_flutter_cli/commit/caf1e446f337171ec212aab9ae82a23b2bad18e9))
 - **FEAT**(contracts): add the push role with the address of the device, its messages and their taps ([#193](https://github.com/saymyframe/smf_flutter_cli/issues/193)). ([1f1a3566](https://github.com/saymyframe/smf_flutter_cli/commit/1f1a3566781392561d7488da6bd8edd95a5b17a3))
 - **FEAT**(contracts): give every app the icons of the status bar as a widget of its own, with a widget test ([#191](https://github.com/saymyframe/smf_flutter_cli/issues/191)). ([4ab6b288](https://github.com/saymyframe/smf_flutter_cli/commit/4ab6b288cd00e6b94a0a4a27d1440480e21d4a30))
 - **FEAT**(contracts): add the notifications role with the permission, showing, scheduling and taps ([#189](https://github.com/saymyframe/smf_flutter_cli/issues/189)). ([26dff4e9](https://github.com/saymyframe/smf_flutter_cli/commit/26dff4e90c6920dc553f4f77c120a3fafec32ccf))
 - **FEAT**(contracts): add the onboarding screen role, to which modules add the steps of the onboarding ([#185](https://github.com/saymyframe/smf_flutter_cli/issues/185)). ([04c269ce](https://github.com/saymyframe/smf_flutter_cli/commit/04c269ceb3003a7993699dc822c25771a8273eae))
 - **BREAKING** **FEAT**(contracts,apple_sign_in): the App ID among the steps by hand ([#234](https://github.com/saymyframe/smf_flutter_cli/issues/234)). ([e0b73a02](https://github.com/saymyframe/smf_flutter_cli/commit/e0b73a0295316ec57d8a50ec8336d076a1182f87))
 - **BREAKING** **FEAT**(contracts,pipeline): steps of an app that its developer does by hand ([#230](https://github.com/saymyframe/smf_flutter_cli/issues/230)). ([542e1089](https://github.com/saymyframe/smf_flutter_cli/commit/542e1089bed294361086f39191529267ab652b95))
 - **BREAKING** **FEAT**(contracts): let modules add components to the Android application ([#201](https://github.com/saymyframe/smf_flutter_cli/issues/201)). ([6dfcaec9](https://github.com/saymyframe/smf_flutter_cli/commit/6dfcaec92bf72dea1922940ea6834b564c24118a))
 - **BREAKING** **FEAT**(contracts): let modules run code in the AppDelegate before launch finishes ([#200](https://github.com/saymyframe/smf_flutter_cli/issues/200)). ([263b3079](https://github.com/saymyframe/smf_flutter_cli/commit/263b307907e85ea4aee51d7c1fa6330712b6cd1f))
 - **BREAKING** **FEAT**(contracts): let modules enable core library desugaring of the Android app ([#199](https://github.com/saymyframe/smf_flutter_cli/issues/199)). ([7f760ba7](https://github.com/saymyframe/smf_flutter_cli/commit/7f760ba7d53081d6023607b045cca7e185d09787))
 - **BREAKING** **FEAT**(contracts): sign in with a credential of an identity provider, and list the ways to sign in of an app ([#197](https://github.com/saymyframe/smf_flutter_cli/issues/197)). ([73e8a21c](https://github.com/saymyframe/smf_flutter_cli/commit/73e8a21cb3807482f53a161baf1b9b0717aea5e4))
 - **BREAKING** **FEAT**(flutter_core): give the fallback start screen only to an app that no route starts ([#192](https://github.com/saymyframe/smf_flutter_cli/issues/192)). ([9cc0a8f1](https://github.com/saymyframe/smf_flutter_cli/commit/9cc0a8f19515e003b50778cb1c5a627aa1f1daa5))
 - **BREAKING** **FEAT**(contracts): give each warning about the app a code, and let a choice report one ([#188](https://github.com/saymyframe/smf_flutter_cli/issues/188)). ([80f2c7ed](https://github.com/saymyframe/smf_flutter_cli/commit/80f2c7edd737e63ea3085b8202bb04a9bc9c4b7b))
 - **BREAKING** **FEAT**(contracts): sign the iOS app with Runner.entitlements and let modules add entitlements ([#187](https://github.com/saymyframe/smf_flutter_cli/issues/187)). ([2f2b0374](https://github.com/saymyframe/smf_flutter_cli/commit/2f2b037442262cec28376137bf2fe35b8adf2852))
 - **BREAKING** **FEAT**(contracts): let a contribution and a symbol of a role depend on what a role chose ([#184](https://github.com/saymyframe/smf_flutter_cli/issues/184)). ([d5deac8e](https://github.com/saymyframe/smf_flutter_cli/commit/d5deac8ef366a40d24b74bb77ae444cf6ced274f))

## 0.5.0

> Note: This release has breaking changes.

 - **FIX**(contracts,go_router): open a page of the flow of a condition over the start screen when a link asks for it ([#166](https://github.com/saymyframe/smf_flutter_cli/issues/166)). ([0c42e365](https://github.com/saymyframe/smf_flutter_cli/commit/0c42e36578dac19accdf3767c7a00a299f50fbf2))
 - **FIX**(go_router): show what push() and replace() ask for when go_router shows its error screen alone ([#165](https://github.com/saymyframe/smf_flutter_cli/issues/165)). ([c55c01e2](https://github.com/saymyframe/smf_flutter_cli/commit/c55c01e2c74ec839e11cef3d5a1bf8a07a7cbc5e))
 - **FIX**(go_router): keep the back button of the system from throwing on the error screen ([#161](https://github.com/saymyframe/smf_flutter_cli/issues/161)). ([5a933e9f](https://github.com/saymyframe/smf_flutter_cli/commit/5a933e9fd848545f747ea4c91749a7d8bcf7a6c7))
 - **FIX**(go_router): drop the pages of every branch when a guard closes and opens in one turn ([#157](https://github.com/saymyframe/smf_flutter_cli/issues/157)). ([976dbad8](https://github.com/saymyframe/smf_flutter_cli/commit/976dbad8458eda9cbaf2dfdb8b48b5008294362b))
 - **FIX**(pipeline): check the machine for a module after the modules it depends on ([#151](https://github.com/saymyframe/smf_flutter_cli/issues/151)). ([494c1eb0](https://github.com/saymyframe/smf_flutter_cli/commit/494c1eb0839d4fba35eac6dca80203d416cabd9d))
 - **FEAT**(contracts): warn of the destinations of an app without a main navigation ([#175](https://github.com/saymyframe/smf_flutter_cli/issues/175)). ([39a624ba](https://github.com/saymyframe/smf_flutter_cli/commit/39a624ba72cb4d4c878409f46bb8b266820d3ebd))
 - **FEAT**(contracts): say how the auth role writes the mode of the app, for a tool that reads it ([#167](https://github.com/saymyframe/smf_flutter_cli/issues/167)). ([c61033c6](https://github.com/saymyframe/smf_flutter_cli/commit/c61033c65a401179eea8c5452e387b44a688047a))
 - **FEAT**(contracts): publish the account condition of the auth role, and warn when no guard stands for it ([#156](https://github.com/saymyframe/smf_flutter_cli/issues/156)). ([b35edee1](https://github.com/saymyframe/smf_flutter_cli/commit/b35edee1dc1838bc960defd4047793fcd7a78f46))
 - **FEAT**(contracts): a condition that only some routes ask for ([#155](https://github.com/saymyframe/smf_flutter_cli/issues/155)). ([9c239fe1](https://github.com/saymyframe/smf_flutter_cli/commit/9c239fe105f8adbc30ae9c98cab63b26e1c234ed))
 - **FEAT**(contracts): add the auth role with the session, the mode and the service of a provider ([#153](https://github.com/saymyframe/smf_flutter_cli/issues/153)). ([3063e085](https://github.com/saymyframe/smf_flutter_cli/commit/3063e085e900eda5b8e9ed41b413165864d1cfeb))
 - **FEAT**(contracts,pipeline): let a role option have modes, with a case of the harness for each ([#149](https://github.com/saymyframe/smf_flutter_cli/issues/149)). ([4fd6a70f](https://github.com/saymyframe/smf_flutter_cli/commit/4fd6a70fef36a8272c8565b8d0b2dea543b3d983))
 - **FEAT**(contracts,pipeline): a post-generation step that continues another may ask its own question ([#147](https://github.com/saymyframe/smf_flutter_cli/issues/147)). ([434fbb27](https://github.com/saymyframe/smf_flutter_cli/commit/434fbb27562d9085ad1d1a33061d8d872c3dab17))
 - **BREAKING** **FEAT**(contracts,go_router): open the flow of a condition over the screen the user is on ([#163](https://github.com/saymyframe/smf_flutter_cli/issues/163)). ([b7f7e655](https://github.com/saymyframe/smf_flutter_cli/commit/b7f7e655374c8109c1daf255cdb43c80a6dc4c67))
 - **BREAKING** **FEAT**(contracts,onboarding): say when a guard is asked and whether it brings the user back ([#152](https://github.com/saymyframe/smf_flutter_cli/issues/152)). ([7b12df77](https://github.com/saymyframe/smf_flutter_cli/commit/7b12df77edbc4a785ae192b8c16bbca0523197ac))
 - **BREAKING** **FEAT**(contracts,onboarding): close the flow of a guard that allows ([#150](https://github.com/saymyframe/smf_flutter_cli/issues/150)). ([731e53f9](https://github.com/saymyframe/smf_flutter_cli/commit/731e53f9bf3c7147f8fa8c6e781788b1ee67b47f))

## 0.4.0

> Note: This release has breaking changes.

 - **REFACTOR**(contracts,pipeline,cli): split the functions that SonarCloud finds too complex. ([c3f5aadc](https://github.com/saymyframe/smf_flutter_cli/commit/c3f5aadc0ea6cf6458aa189cdd2936d850c4d1b9))
 - **FIX**(contracts): tell that a dispose function gets its service, not the dependencies ([#84](https://github.com/saymyframe/smf_flutter_cli/issues/84)). ([433f5709](https://github.com/saymyframe/smf_flutter_cli/commit/433f57091e512f8b5c60eb98a16835901be5543f))
 - **FIX**(contracts,shared_preferences): correct the texts for coding agents and the READMEs that the reviews found wrong ([#132](https://github.com/saymyframe/smf_flutter_cli/issues/132)). ([7f936e51](https://github.com/saymyframe/smf_flutter_cli/commit/7f936e51b2f2ae2f80eba144f5cf29ae5d7101f9))
 - **FIX**(contracts): say that on<T>() delivers the events fired once its stream is listened to. ([06668c45](https://github.com/saymyframe/smf_flutter_cli/commit/06668c45dd58e3d7de05b71f89c8eb474920ac5b))
 - **FIX**(go_router): call each listener of the screen on its own. ([8b44ecd1](https://github.com/saymyframe/smf_flutter_cli/commit/8b44ecd1e02ca5aa01b12f0dbbaba4937c68972e))
 - **FIX**(cli,ci): stop a timed-out command before the processes it started, and annotate failed tests ([#54](https://github.com/saymyframe/smf_flutter_cli/issues/54)). ([a3fa33b2](https://github.com/saymyframe/smf_flutter_cli/commit/a3fa33b2a3729986299795fa0f7af1a5a5db54ca))
 - **FIX**(contracts): leave out a provider of analytics or crash reporting that fails to be created. ([52d5b07b](https://github.com/saymyframe/smf_flutter_cli/commit/52d5b07b6804f1459eec52cbd6f880b4b1d57df7))
 - **FIX**(contracts): give each analytics service a copy of its own of the parameters. ([21c6ca39](https://github.com/saymyframe/smf_flutter_cli/commit/21c6ca39980e3af0446b053dac01267fd26788de))
 - **FIX**(contracts): keep one provider of analytics or crash reporting from failing the others. ([42c8db26](https://github.com/saymyframe/smf_flutter_cli/commit/42c8db26e9c68c8733bf2d4dcd9e4eb195d861ab))
 - **FEAT**(pipeline): check the notes of roles against their providers, and require a note from every role and module ([#131](https://github.com/saymyframe/smf_flutter_cli/issues/131)). ([2980ddc1](https://github.com/saymyframe/smf_flutter_cli/commit/2980ddc13ff7a77be5122b4fe4515ebaa1e1eb70))
 - **FEAT**(contracts): guarantee a MaterialApp at the root of the app ([#57](https://github.com/saymyframe/smf_flutter_cli/issues/57)). ([5bc4f0b8](https://github.com/saymyframe/smf_flutter_cli/commit/5bc4f0b8b7f5c7ca003f007b1fb2a711beef7289))
 - **FEAT**(contracts,settings): describe the settings screen in the guide for coding agents ([#129](https://github.com/saymyframe/smf_flutter_cli/issues/129)). ([f6353e4d](https://github.com/saymyframe/smf_flutter_cli/commit/f6353e4d8a864949a5b58ce78b8e3c4ddeff7175))
 - **FEAT**(contracts): remember the language of the app and let the user choose it in the settings ([#120](https://github.com/saymyframe/smf_flutter_cli/issues/120)). ([9f3c847b](https://github.com/saymyframe/smf_flutter_cli/commit/9f3c847bc372a9b6a1d852d7cf6da2a69f172afe))
 - **FEAT**(contracts): tell coding agents about the guards of the routes ([#119](https://github.com/saymyframe/smf_flutter_cli/issues/119)). ([262427e6](https://github.com/saymyframe/smf_flutter_cli/commit/262427e68aa737aa812241867507fbdc48729668))
 - **FEAT**(gen_l10n): provide the localization role with gen-l10n of Flutter ([#117](https://github.com/saymyframe/smf_flutter_cli/issues/117)). ([36afeb32](https://github.com/saymyframe/smf_flutter_cli/commit/36afeb32e8e21c1a14fb4345bbbbcd252bd7260a))
 - **FEAT**: describe the roles and the modules in the guide for coding agents ([#114](https://github.com/saymyframe/smf_flutter_cli/issues/114)). ([6b300074](https://github.com/saymyframe/smf_flutter_cli/commit/6b3000741ecfae8e17b390738e9e797518be630f))
 - **FEAT**(contracts): add the theme role ([#112](https://github.com/saymyframe/smf_flutter_cli/issues/112)). ([822056da](https://github.com/saymyframe/smf_flutter_cli/commit/822056daf2695b8007e30ade24213b4c6252bebf))
 - **FEAT**(shared_preferences): add the module that keeps the preferences with shared_preferences ([#113](https://github.com/saymyframe/smf_flutter_cli/issues/113)). ([170c9ff3](https://github.com/saymyframe/smf_flutter_cli/commit/170c9ff307d0bc7a766d4434ec0c46ef572fe6bf))
 - **FEAT**(contracts): check that the provider of the DI role renders every registration ([#90](https://github.com/saymyframe/smf_flutter_cli/issues/90)). ([e905d406](https://github.com/saymyframe/smf_flutter_cli/commit/e905d40625a8ae674c94aa8ee74fe1ab548bd3d6))
 - **FEAT**(contracts): add guards of routes to the router role ([#109](https://github.com/saymyframe/smf_flutter_cli/issues/109)). ([b86cb319](https://github.com/saymyframe/smf_flutter_cli/commit/b86cb3193872185840b001f9a9236dde6f0049f7))
 - **FEAT**(contracts,pipeline): add the localization role ([#107](https://github.com/saymyframe/smf_flutter_cli/issues/107)). ([84091023](https://github.com/saymyframe/smf_flutter_cli/commit/840910231936c42fa783f9f9b9a430610a52e003))
 - **FEAT**(contracts): add the preferences role for the settings of the app that are no secret ([#106](https://github.com/saymyframe/smf_flutter_cli/issues/106)). ([3304ebd2](https://github.com/saymyframe/smf_flutter_cli/commit/3304ebd267731bb624d61d13c5823ace4cfd5b45))
 - **FEAT**(contracts): add the settings screen role ([#105](https://github.com/saymyframe/smf_flutter_cli/issues/105)). ([4577c781](https://github.com/saymyframe/smf_flutter_cli/commit/4577c78121add85f715677fd4b8d20b19bf6f348))
 - **FEAT**(contracts,pipeline): let a brick variable depend on the presence of a role ([#104](https://github.com/saymyframe/smf_flutter_cli/issues/104)). ([02677b81](https://github.com/saymyframe/smf_flutter_cli/commit/02677b814381632ea0400126ef59c1ab0c188d76))
 - **FEAT**(contracts): add the guide for coding agents to the app entry role ([#110](https://github.com/saymyframe/smf_flutter_cli/issues/110)). ([92b78ad8](https://github.com/saymyframe/smf_flutter_cli/commit/92b78ad863e409806ce491ea463de45c01503030))
 - **FEAT**(contracts,pipeline): check that a provider of the app entry creates the root where the arguments of the modules read its context ([#101](https://github.com/saymyframe/smf_flutter_cli/issues/101)). ([78293c3c](https://github.com/saymyframe/smf_flutter_cli/commit/78293c3c881dd5471f5b9cce2445a7d437922b0c))
 - **FEAT**(contracts): let the root MaterialApp take themeMode and locale from its context ([#100](https://github.com/saymyframe/smf_flutter_cli/issues/100)). ([3a10b311](https://github.com/saymyframe/smf_flutter_cli/commit/3a10b311d6ea8e5f1a29764c5fa9d90cb093aeb3))
 - **FEAT**(contracts): check that the tags of the phases of start-up are in the body of bootstrap(). ([149aede7](https://github.com/saymyframe/smf_flutter_cli/commit/149aede761f3ed27bc5890675b7056b5315aea60))
 - **FEAT**(settings,contracts): show the settings as one group, the theme modes as segments and the languages in a sheet ([#140](https://github.com/saymyframe/smf_flutter_cli/issues/140)). ([72a29d05](https://github.com/saymyframe/smf_flutter_cli/commit/72a29d05024e6a5f7326e1c446d9b6833d4a9054))
 - **FEAT**(contracts,pipeline): let a render hook generate files of the app ([#102](https://github.com/saymyframe/smf_flutter_cli/issues/102)). ([620eb402](https://github.com/saymyframe/smf_flutter_cli/commit/620eb40246af1db18d9a139e67eb39a823c1ce87))
 - **DOCS**(readme): add the SonarCloud coverage badge ([#99](https://github.com/saymyframe/smf_flutter_cli/issues/99)). ([39c28873](https://github.com/saymyframe/smf_flutter_cli/commit/39c288733a22495b6b90ef6afc67d89704eefcee))
 - **BREAKING** **FEAT**(contracts,flutter_core,home,onboarding,settings): take the symbol of the app and the icons of the status bar from one place each ([#143](https://github.com/saymyframe/smf_flutter_cli/issues/143)). ([43a87a36](https://github.com/saymyframe/smf_flutter_cli/commit/43a87a36c3d847dc1398f415ec64de46a3a1a177))
 - **BREAKING** **FEAT**(contracts): continue a post-generation step of another module by its id ([#89](https://github.com/saymyframe/smf_flutter_cli/issues/89)). ([cfce8114](https://github.com/saymyframe/smf_flutter_cli/commit/cfce8114f4c1299d98ea3150695c79ae8c8065c8))
 - **BREAKING** **FEAT**(contracts): let one contributor give the supported locales of the root MaterialApp ([#121](https://github.com/saymyframe/smf_flutter_cli/issues/121)). ([5a440409](https://github.com/saymyframe/smf_flutter_cli/commit/5a4404090da4cfe0892df42916c1b6f1275b3b44))
 - **BREAKING** **FEAT**(contracts): drop the factory parameters of the DI role ([#64](https://github.com/saymyframe/smf_flutter_cli/issues/64)). ([0c8bc398](https://github.com/saymyframe/smf_flutter_cli/commit/0c8bc3981842e961f69cb4b21a0b26a10feca74d))
 - **BREAKING** **FEAT**(contracts): require the getters that code of a role reads, such as the navigation of the AppShell ([#69](https://github.com/saymyframe/smf_flutter_cli/issues/69)). ([5e5301d8](https://github.com/saymyframe/smf_flutter_cli/commit/5e5301d82120389548d59a8cb44547a71f2f2755))
 - **BREAKING** **FEAT**(contracts): keep the platforms of the app in AppIdentity ([#58](https://github.com/saymyframe/smf_flutter_cli/issues/58)). ([eb1225ce](https://github.com/saymyframe/smf_flutter_cli/commit/eb1225cea24a9a4e6d5cc0375532ada7d71af96a))
 - **BREAKING** **FEAT**(contracts,go_router,bottom_tabs,home,settings): label the destinations in the language of the app ([#127](https://github.com/saymyframe/smf_flutter_cli/issues/127)). ([7cc173f0](https://github.com/saymyframe/smf_flutter_cli/commit/7cc173f0756807c274a98bfceeac3b8db99bb835))
 - **BREAKING** **FEAT**(contracts): move the composition file out of the core into the DI role ([#56](https://github.com/saymyframe/smf_flutter_cli/issues/56)). ([84e85d07](https://github.com/saymyframe/smf_flutter_cli/commit/84e85d079b01150ee28405eaea42c599f7278c38))
 - **BREAKING** **FEAT**(contracts): require resetDependencies() of the providers of the DI role. ([9911bf11](https://github.com/saymyframe/smf_flutter_cli/commit/9911bf11bdfc654f284cdfaac5015b3ce690dee2))

## 0.3.0

> Note: This release has breaking changes.

 - **FIX**(go_router,contracts): route merging, guard imports, AppRoutes and camelCase ([#26](https://github.com/saymyframe/smf_flutter_cli/issues/26)). ([abcedc5d](https://github.com/saymyframe/smf_flutter_cli/commit/abcedc5d7b1b704e1626b495f934e050382d9a2c))
 - **BREAKING** **FEAT**: compose apps from roles and sockets ([#31](https://github.com/saymyframe/smf_flutter_cli/issues/31)). ([7cf4d4a4](https://github.com/saymyframe/smf_flutter_cli/commit/7cf4d4a4b58a14e2b497b4e817f04ef466872c01))

# Changelog

## [0.2.0] - 2025-09-01



### Chore
- Enable Melos (dev dep + melos.version settings). (cf61e67)


### Documentation
- Add comprehensive API documentation and copyright headers. (5d7a228)


### Features
- Add StateManager enum for bloc and riverpod support. (2ca5a99)

## [0.1.0] - 2025-09-01

- Initial version.
