## 0.8.3

 - Update a dependency to the latest release.

## 0.8.2

 - **FIX**(contracts): take Reduce Motion of iOS for less motion in the whole app ([#431](https://github.com/saymyframe/smf_flutter_cli/issues/431)). ([4a447eed](https://github.com/saymyframe/smf_flutter_cli/commit/4a447eed22b438c3c335de838cdddbaf3c711180))
 - **FIX**: mark the titles of the screens as headings for TalkBack and VoiceOver ([#429](https://github.com/saymyframe/smf_flutter_cli/issues/429)). ([eb903b0e](https://github.com/saymyframe/smf_flutter_cli/commit/eb903b0eaca41fdad61d5c96182e0ceb95b9a430))
 - **DOCS**: split AGENTS.md into a short root guide and guides next to the code ([#418](https://github.com/saymyframe/smf_flutter_cli/issues/418)). ([b187bb78](https://github.com/saymyframe/smf_flutter_cli/commit/b187bb78e495f379bf24b6774b6c178835fe32e7))

## 0.8.1

 - **FIX**(sign_in): lead "I already have an account" and "Back to sign in" to the sign-in whatever page is below ([#379](https://github.com/saymyframe/smf_flutter_cli/issues/379)). ([fe9dc8b3](https://github.com/saymyframe/smf_flutter_cli/commit/fe9dc8b3e2cb603d86b69159078bcd77f82508c0))

## 0.8.0

> Note: This release has breaking changes.

 - **FIX**(contracts,pipeline,flutter_core): keep a new app on one Material library on Flutter 3.50, and analyze-clean whatever supported Flutter generated it ([#358](https://github.com/saymyframe/smf_flutter_cli/issues/358)). ([996f1df7](https://github.com/saymyframe/smf_flutter_cli/commit/996f1df750c0242cd5e90f7a51ff7c4fb436e03c))
 - **BREAKING** **FIX**(contracts): an app whose start-up fails shows why ([#322](https://github.com/saymyframe/smf_flutter_cli/issues/322)). ([8cd18447](https://github.com/saymyframe/smf_flutter_cli/commit/8cd18447a2950e230c127b9568a2eec8fcd1f3f1))

## 0.7.0

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(contracts): give the session of the app the token of the user ([#293](https://github.com/saymyframe/smf_flutter_cli/issues/293)). ([4703346e](https://github.com/saymyframe/smf_flutter_cli/commit/4703346e3b980629f7a985454f835f9efe341819))

## 0.6.1

 - **REFACTOR**(contracts,pipeline,cli,sign_in): split the functions that SonarCloud finds too complex ([#240](https://github.com/saymyframe/smf_flutter_cli/issues/240)). ([7055060d](https://github.com/saymyframe/smf_flutter_cli/commit/7055060df967273c99faa10f381fcca99b19955b))
 - **FIX**(sign_in): measure the words of a text between every white space but a no-break space, and check where its lines start ([#267](https://github.com/saymyframe/smf_flutter_cli/issues/267)). ([597b5c5f](https://github.com/saymyframe/smf_flutter_cli/commit/597b5c5f9b07f8e1c135eb202a5a2b8ddbfeb839))

## 0.6.0

> Note: This release has breaking changes.

 - **FIX**(sign_in): let the pages of the sign-in scroll under the bar of the home gesture ([#223](https://github.com/saymyframe/smf_flutter_cli/issues/223)). ([9faac56b](https://github.com/saymyframe/smf_flutter_cli/commit/9faac56bec27d7a2038484529241f0a8618e9fa7))
 - **FEAT**(sign_in): continue with the sign-in methods of the app ([#219](https://github.com/saymyframe/smf_flutter_cli/issues/219)). ([5c2a7051](https://github.com/saymyframe/smf_flutter_cli/commit/5c2a705198ce2e6ad525ed40983e3d8ce5c53db0))
 - **BREAKING** **FEAT**(contracts): sign in with a credential of an identity provider, and list the ways to sign in of an app ([#197](https://github.com/saymyframe/smf_flutter_cli/issues/197)). ([73e8a21c](https://github.com/saymyframe/smf_flutter_cli/commit/73e8a21cb3807482f53a161baf1b9b0717aea5e4))
 - **BREAKING** **FEAT**(contracts): give each warning about the app a code, and let a choice report one ([#188](https://github.com/saymyframe/smf_flutter_cli/issues/188)). ([80f2c7ed](https://github.com/saymyframe/smf_flutter_cli/commit/80f2c7edd737e63ea3085b8202bb04a9bc9c4b7b))

## 0.5.1

 - **FIX**(shared_preferences): keep shared_preferences_android below 2.5.0, whose release builds fail to open the preferences ([#204](https://github.com/saymyframe/smf_flutter_cli/issues/204)). ([2ddbaed2](https://github.com/saymyframe/smf_flutter_cli/commit/2ddbaed27da0031c144abb606c6d192a94a3eda8))

## 0.5.0

 - **FEAT**(contracts): warn of the destinations of an app without a main navigation ([#175](https://github.com/saymyframe/smf_flutter_cli/issues/175)). ([39a624ba](https://github.com/saymyframe/smf_flutter_cli/commit/39a624ba72cb4d4c878409f46bb8b266820d3ebd))
 - **FEAT**(sign_in): add the account screen and the entry of the settings screen that leads to it ([#171](https://github.com/saymyframe/smf_flutter_cli/issues/171)). ([4d7fac2b](https://github.com/saymyframe/smf_flutter_cli/commit/4d7fac2bf04907ce9c9474b5accbca1247d3fed3))
 - **FEAT**(sign_in): add the module with the screens of sign-in, sign-up and password reset, in a bloc and a riverpod variant ([#170](https://github.com/saymyframe/smf_flutter_cli/issues/170)). ([bfcd9025](https://github.com/saymyframe/smf_flutter_cli/commit/bfcd9025f26b607315846995ed1a2006930a7a0f))

