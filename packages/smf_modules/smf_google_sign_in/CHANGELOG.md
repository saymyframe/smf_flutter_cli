## 0.8.3

 - **FIX**(contracts): correct what a release asks the stores and tells the developer ([#457](https://github.com/saymyframe/smf_flutter_cli/issues/457)). ([8bb49dfb](https://github.com/saymyframe/smf_flutter_cli/commit/8bb49dfb6d1847d92d1b195d8ed599fa0b5859c3))

## 0.8.2

 - Update a dependency to the latest release.

## 0.8.1

 - Update a dependency to the latest release.

## 0.8.0

> Note: This release has breaking changes.

 - **FIX**(google_sign_in): say in the hint of iOS that the handler of the app delegate may fail. ([1636a57e](https://github.com/saymyframe/smf_flutter_cli/commit/1636a57e914b2e5738e70eeb3d37ebe0d222d27f))
 - **FIX**(google_sign_in): give the iOS client of the app's own to initialize() and the check of the iOS setup from one constant. ([8e7aa66e](https://github.com/saymyframe/smf_flutter_cli/commit/8e7aa66e7565633698765a0b3bccf926d0e35fdc))
 - **FIX**(google_sign_in): fail with notConfigured when the app delegate fails or answers with no map. ([26c69baa](https://github.com/saymyframe/smf_flutter_cli/commit/26c69baa7a658759ac270e9e1b64c9f259c6a62a))
 - **BREAKING** **FIX**(google_sign_in): check the iOS setup before the Google Sign-In SDK can stop the app ([#325](https://github.com/saymyframe/smf_flutter_cli/issues/325)). ([1d7b7b55](https://github.com/saymyframe/smf_flutter_cli/commit/1d7b7b557780b120fe1d372dcae07f59752d7a61))

## 0.7.0

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(contracts): give the session of the app the token of the user ([#293](https://github.com/saymyframe/smf_flutter_cli/issues/293)). ([4703346e](https://github.com/saymyframe/smf_flutter_cli/commit/4703346e3b980629f7a985454f835f9efe341819))

## 0.6.2

 - **FIX**(google_sign_in): fail with notConfigured when Android answers an unknown key as a cancel ([#281](https://github.com/saymyframe/smf_flutter_cli/issues/281)). ([4fcd71fa](https://github.com/saymyframe/smf_flutter_cli/commit/4fcd71fab131b780d47ab1f8c7e3864f83a76d32))

## 0.6.1

 - **FIX**(google_sign_in): let a sign-in after the start of google_sign_in wait in its own zone ([#256](https://github.com/saymyframe/smf_flutter_cli/issues/256)). ([872b148d](https://github.com/saymyframe/smf_flutter_cli/commit/872b148d875c9c32cfe70399a8459c71bcc8f79d))

## 0.6.0

 - **FEAT**(google_sign_in): add sign-in with Google ([#216](https://github.com/saymyframe/smf_flutter_cli/issues/216)). ([231156eb](https://github.com/saymyframe/smf_flutter_cli/commit/231156ebe66206968d27022fcff3d6c08e3d03be))

