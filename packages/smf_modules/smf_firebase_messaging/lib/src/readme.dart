import 'package:smf_contracts/smf_contracts.dart';

/// The heading of the section of the module in the README of the app.
const readmeHeading = 'Firebase Cloud Messaging';

/// The path in the app of the file with the service of the module.
const serviceFile = 'lib/core/push/firebase_push_service.dart';

/// The name of the meta-data of the Android app with the channel in which
/// Android shows a message that arrives in the background.
const channelMetaData =
    'com.google.firebase.messaging.default_notification_channel_id';

/// The name of the meta-data of the Android app with the small icon of a
/// message that Android shows in the background.
const iconMetaData = 'com.google.firebase.messaging.default_notification_icon';

/// The small icon of a message that Android shows in the background: the
/// drawable of the notifications of the app.
const iconResource = '@drawable/${NotificationsRole.androidIcon}';

/// The section of the module in the README of the app, which also has the
/// section of the push role: the address of the device and what the app does
/// when Android gives none for a moment, the key of the Apple Push
/// Notification service that Firebase needs for iOS, how to upload it, what
/// repeats for the iOS app of each flavor and that the section of the steps
/// by hand lists the upload, how to send a test message, what a reset of the
/// address does, what the module set up for Android, why the service sets the
/// presentation options of iOS, and how the app would handle a message in the
/// background.
const String readmeSection = '''
The app receives its push messages with [firebase_messaging](https://pub.dev/packages/firebase_messaging): `$serviceFile` implements the push service of the app on it (see the section ${PushRole.readmeHeading}). The address of this device is its registration token of Firebase Cloud Messaging.

On Android, getting that token may fail for a moment, such as while Google Play services has no connection. The app then asks Firebase again while it runs, less and less often, for about two minutes, and later each time the user comes back to it. In debug mode it prints each failure. A device without Google Play services never gets an address.

Firebase sends messages to iOS through the Apple Push Notification service (APNs), with an APNs key of your team, which you upload by hand:

1. In your Apple Developer account, under Certificates, Identifiers & Profiles, create a key under Keys with the Apple Push Notifications service (APNs) enabled. Download its `.p8` file, and note its Key ID and your Team ID.
2. In the Firebase console, open the settings of the project, then Cloud Messaging, and upload the key under the configuration of the Apple app, with its Key ID and your Team ID.

The Firebase console has this configuration under each Apple app of the project, so check it for the iOS app of each flavor that you send to, and repeat the upload where it has no key. One key serves every app of its team, so the file and the ids stay the same.

A key sends only to the apps of its team, so register the bundle id of each flavor that you send to as an App ID in that team, with Push Notifications. The key matters only for sending: the iOS app gets its address without it, but Firebase cannot send to that address. The section ${AppEntryRole.setupHeading} lists the upload among the steps that you do by hand.

To send this device a test message, run the app in debug mode and copy the address that it prints. In the Firebase console, open Messaging, create a notification campaign, choose Send test message and paste the address. A server sends a message with the HTTP v1 API of Firebase Cloud Messaging: `POST https://fcm.googleapis.com/v1/projects/<project-id>/messages:send`, with an OAuth token of a service account of the project and the address as the `token` of the message. A server sends to an address through the Firebase project of the flavor that the build has.

In an app with sign-in, the app resets the address when another user, or nobody, takes the place of the user who had it (see the section ${PushRole.readmeHeading}). The service then deletes the registration token with `deleteToken()`, and the device gets a new token. Firebase answers a message to the deleted token with the error `UNREGISTERED` (HTTP 404), so drop that token on the backend.

`${AppEntryRole.androidManifestFile}` names the channel `${NotificationsRole.defaultChannel}` of the notifications of the app (`$channelMetaData`) and their small icon `$iconResource` (`$iconMetaData`). Android shows a message that arrives in the background with them.

On iOS, firebase_messaging answers the system for every notification that arrives while the app is in the foreground, the notifications that the app shows itself too. So the service sets its presentation options to an alert, a badge and a sound when the app starts (`setForegroundNotificationPresentationOptions()`): without them, iOS would show none of these notifications in the foreground.

The app runs no code for a message that arrives in the background. To handle one, register a top-level function with `FirebaseMessaging.onBackgroundMessage()` in `main()`. It runs in an isolate of its own, without what `bootstrap()` sets up.
''';
