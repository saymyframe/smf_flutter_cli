import 'package:smf_contracts/smf_contracts.dart';

/// The note of the module in the guide for coding agents of an app with a
/// router, in the section of the analytics: the function of its file that
/// logs the screen views, the name that a screen which code pushes itself
/// needs to be logged, and the native files that turn off the screen views
/// that Firebase Analytics logs itself.
const screenViewsAgentNote = '''
With `firebase_analytics`:

- Screen views need no code: the router calls `logFirebaseScreenView()` with each screen that the user sees, and it logs the screen under the name of its route.
- A screen that code pushes itself with `Navigator.of(context, rootNavigator: true)` is logged under the name of its route too, so pass that route `RouteSettings(name: 'my_feature.offer')` as its settings. A dialog, a sheet and a route without a name are not logged.
- `${AppEntryRole.androidManifestFile}` and `${AppEntryRole.infoPlistFile}` turn off the screen views that Firebase Analytics logs itself, which would name the one activity or view controller of Flutter rather than a screen.
''';
