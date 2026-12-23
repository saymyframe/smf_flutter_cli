import 'package:smf_contracts/smf_contracts.dart';

/// The note of the module in the guide for coding agents of the app, in the
/// section of the analytics: what becomes of the user, and of a user property,
/// that the code sets while collection is off.
const agentNote = '''
With `firebase_analytics`:

- While collection is off, Firebase Analytics drops a new user and a sign-out. The service gives it the last one of `setUserId()` once collection is on again, but only in the same run of the app. So code that turns collection on at a later start calls `setUserId()` right after `setAnalyticsCollectionEnabled(true)`, with the id of the user who is signed in, or with `null` when nobody is.
- A user property that the code sets with `setUserProperty()` while collection is off is lost: set it again once collection is on.
''';

/// The note of the module in an app with a router, after [agentNote]: the
/// function of its file that logs the screen views, the name that a screen
/// which code pushes itself needs to be logged, and the native files that turn
/// off the screen views that Firebase Analytics logs itself.
const screenViewsAgentNote = '''
- Screen views need no code: the router calls `logFirebaseScreenView()` with each screen that the user sees, and it logs the screen under the name of its route.
- A screen that code pushes itself with `Navigator.of(context, rootNavigator: true)` is logged under the name of its route too, so pass that route `RouteSettings(name: 'my_feature.offer')` as its settings. A dialog, a sheet and a route without a name are not logged.
- `${AppEntryRole.androidManifestFile}` and `${AppEntryRole.infoPlistFile}` turn off the screen views that Firebase Analytics logs itself, which would name the one activity or view controller of Flutter rather than a screen.
''';
