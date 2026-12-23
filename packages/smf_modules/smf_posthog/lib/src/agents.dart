import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_posthog/src/posthog_module.dart';
import 'package:smf_posthog/src/readme.dart';

/// The note of the module in the guide for coding agents of the app, in the
/// section of the analytics: where PostHog starts, the property of the
/// flavor, when to start a new anonymous user, what becomes of a user who
/// changes while collection is off, and what the code of the app must not call
/// of PostHog.
final String agentNote = '''
With `posthog_flutter`:

- `initPostHogAnalytics()` in `$serviceFile` starts PostHog with `${PostHogModule.projectTokenKey.name}` and `${PostHogModule.hostKey.name}` of `${EnvRole.dotEnvFile}`, and `${AppEntryRole.bootstrap.name}()` awaits it. Without a token, the app starts without PostHog.
- Every event has `${PostHogModule.flavorProperty}`, the flavor of the build, but those that PostHog records while it starts on a new install.
- `setUserId(null)` starts a new anonymous user in PostHog: call it when the user signs out, not at each start.
- After each start, call `setUserId(id)` for a user who is signed in: until then, the properties of `setUserProperty()` wait in memory, and they are lost if the app closes.
- While collection is off, a new user, a sign-out and a property wait in memory, and PostHog gets them once collection is on again, but only in the same run of the app. So code that turns collection on at a later start calls `setUserId()` right after `setAnalyticsCollectionEnabled(true)`, with the id of the user who is signed in, or with `null` when nobody is. `setUserId(null)` drops the properties that still wait, as those of a user without an id do until the next id: after it, set the properties of your code again.
- Record through `AnalyticsService`, and never call `Posthog().optIn()`, `Posthog().optOut()` or `Posthog().reset()`: `reset()` erases the setting of collection that PostHog keeps on the device, which the service keeps.
''';

/// The note of the module in an app with a router, after [agentNote]: the
/// function of its file that records the screens, why the app has no
/// observer of PostHog, and the name that a screen which code pushes itself
/// needs to be recorded.
const String screensAgentNote = '''
- Screens need no code: the router calls `logPostHogScreen()` with each screen that the user sees, and it records the screen under the name of its route. Add no `PosthogObserver` with its defaults, which would record each screen a second time.
- A screen that code pushes itself with `Navigator.of(context, rootNavigator: true)` is recorded under the name of its route too, so pass that route `RouteSettings(name: 'my_feature.offer')` as its settings. A dialog, a sheet and a route without a name are not recorded.
''';
