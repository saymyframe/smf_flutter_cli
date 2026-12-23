import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_firebase_messaging/src/readme.dart';

/// The note of the module in the guide for coding agents of the app, in the
/// section of the push messages: which file is on firebase_messaging, what
/// the address of the device is, when the service asks for it again and how
/// it resets it, why the service sets the presentation options of iOS, which
/// call of the package the app never makes, what the manifest of Android has
/// for the package, and what a test of the app needs in place of the
/// platform side of the package.
final String agentNote = '''
With `firebase_messaging`:

- `FirebasePushService` in `$serviceFile` implements `PushService` on `FirebaseMessaging`. In `lib/`, only that file imports the package: other code receives push messages through `appPush`.
- The address of the device is its registration token of Firebase Cloud Messaging, from `getToken()`, and a new token comes on `onTokenRefresh`. On iOS there is none until the token of the Apple Push Notification service comes, and the package tells the app nothing when it comes. So while something listens to `addressChanges`, the service reads that token with `getAPNSToken()` now and then, for at most two minutes, and then tells of the registration token. Keep that wait.
- On Android a registration may fail for a moment, and the Firebase SDK does not try it again. So after a failure, while something listens to `addressChanges`, the service calls `getToken()` again, with waits that double from half a second to 32 seconds, for about two minutes. The package gives every failure the code `unknown`, also on a device without Google Play services, which never gets a token: keep the limit of the waits.
- `resetAddress()` deletes the registration token with `deleteToken()`, after which `getToken()` gives a new one. The app calls it in an app with sign-in, when another user, or nobody, takes the place of the user who had the address. On iOS it fails until the token of the Apple Push Notification service came, and the service then starts the same wait, so that the app resets the address once the token comes. Firebase answers a message to a deleted token with `UNREGISTERED`, so the backend drops that token.
- On iOS, `createFirebasePushService()` calls `setForegroundNotificationPresentationOptions()` with an alert, a badge and a sound. Keep it: the package answers iOS for every notification in the foreground, those of `appNotifications` too, and without these options iOS shows none of them.
- Never call `requestPermission()` of the package: the permission to show notifications belongs to `appNotifications.request()`.
- `${AppEntryRole.androidManifestFile}` names the channel and the icon with which Android shows a message that arrives in the background, those of the notifications of the app. Change them together.
- The section $readmeHeading of the README tells how to upload the key of the Apple Push Notification service, which repeats for the iOS app of each flavor that the app sends to, and how to send this device a test message.
- The package has no platform side for tests. A test that runs `${AppEntryRole.bootstrap.name}()` answers the method channel `plugins.flutter.io/firebase_messaging` itself, with `setMockMethodCallHandler` of `TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger`.
''';
