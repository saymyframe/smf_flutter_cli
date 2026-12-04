// A test that continuous integration runs in the apps with the admob module:
// what the module puts into the native files of the app, which only a build
// reads, so no other test of the app sees it. The manifest of the Android app
// and Info.plist have Google's sample App IDs, without which the Google
// Mobile Ads SDK stops the app at its start, and delay the app measurement of
// the SDK until it is initialized; Info.plist has the SKAdNetwork identifiers
// of Google and of its buyers and the purpose of App Tracking Transparency in
// English, and the String Catalog of Info.plist has it in each other language
// of the app that the module translates it into; R8 keeps the class that
// WorkManager creates by reflection; and a build of the flavor for a store
// checks that the sample App IDs are gone.
//
// It reads the files of the app as they are, with package:xml and
// jsonDecode. The matrix writes what the module puts there for it
// (of_app.dart). Each expectation gives its reason.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

import 'of_app.dart';

/// The values of the top-level dictionary of the property list at [path],
/// each as its element, by its key.
Map<String, XmlElement> _plistOf(String path) {
  final dictionary = XmlDocument.parse(File(path).readAsStringSync())
      .rootElement
      .childElements
      .single;
  final entries = dictionary.childElements.toList();
  return {
    for (var index = 0; index + 1 < entries.length; index += 2)
      entries[index].innerText: entries[index + 1],
  };
}

void main() {
  test(
      'the manifest of the Android app has the sample App ID, and delays the '
      'app measurement of the SDK', () {
    final manifest = XmlDocument.parse(
      File(androidManifestFile).readAsStringSync(),
    );
    final application = manifest.rootElement.getElement('application')!;
    final metaData = {
      for (final element in application.findElements('meta-data'))
        element.getAttribute('android:name'):
            element.getAttribute('android:value'),
    };

    expect(
      metaData[androidAppIdKey],
      androidSampleAppId,
      reason: 'The SDK stops an app without an App ID at its start.',
    );
    expect(
      metaData[androidDelayMeasurementKey],
      'true',
      reason: 'The SDK measures nothing before the app initializes it, once '
          'the user consented.',
    );
  });

  test(
      'Info.plist has the sample App ID, delays the app measurement of the '
      'SDK, and has the SKAdNetwork identifiers and the purpose of App '
      'Tracking Transparency in English', () {
    final plist = _plistOf(infoPlistFile);

    expect(
      plist[iosAppIdKey]?.innerText,
      iosSampleAppId,
      reason: 'The SDK stops an app without an App ID at its start.',
    );
    expect(
      plist[iosDelayMeasurementKey]?.name.local,
      'true',
      reason: 'The SDK measures nothing before the app initializes it, once '
          'the user consented.',
    );
    final networks = plist['SKAdNetworkItems']!;
    expect(
      [
        for (final item in networks.childElements)
          {
            for (final (index, element) in item.childElements.indexed)
              if (index.isEven)
                element.innerText: element.nextElementSibling!.innerText,
          },
      ],
      [
        for (final network in skAdNetworks) {'SKAdNetworkIdentifier': network},
      ],
      reason: 'Google lists the identifiers of its buyers for the app, its '
          'own first.',
    );
    expect(
      plist[trackingPurposeKey]?.innerText,
      trackingPurposes['en'],
      reason: 'iOS shows the purpose in the question of App Tracking '
          'Transparency, and in English where the app has no translation.',
    );
  });

  test(
      'the String Catalog of Info.plist has the purpose of App Tracking '
      'Transparency in each other language of the app with a translation', () {
    final catalog = jsonDecode(File(infoPlistTextsFile).readAsStringSync())
        as Map<String, Object?>;
    final strings = catalog['strings']! as Map<String, Object?>;
    final localizations = (strings[trackingPurposeKey]
        as Map<String, Object?>?)?['localizations'] as Map<String, Object?>?;

    expect(
      {
        for (final MapEntry(key: language, value: entry)
            in (localizations ?? const {}).entries)
          language: ((entry! as Map<String, Object?>)['stringUnit']!
              as Map<String, Object?>)['value'],
      },
      {
        for (final MapEntry(key: language, value: text)
            in trackingPurposes.entries)
          if (language != 'en' && text != null) language: text,
      },
      reason: 'iOS shows the purpose in the language of the device, among '
          'those of the app.',
    );
  });

  test('R8 keeps what WorkManager creates by reflection', () {
    final rules = File(keepRulesFile).readAsLinesSync();

    expect(
      rules,
      contains(keepRule),
      reason: 'Without the rule, a release build of the Android app stops at '
          'its start (googleads/googleads-mobile-flutter#1532).',
    );
  });

  test(
      'a build for a store of the flavor for a release checks that the '
      'sample App IDs are gone', () {
    final gradle = File(gradleAppFile).readAsStringSync();
    final script = File(iosStoreChecksFile).readAsStringSync();
    final androidCheck = gradle.indexOf(
      'contains("$samplePublisher")',
    );
    final iosCheck = script.indexOf("Print :$iosAppIdKey");

    expect(
      androidCheck,
      greaterThan(gradle.indexOf('"$androidStoreBuildTask"')),
      reason: 'An app bundle of the flavor for a release checks the App ID of '
          'the manifest.',
    );
    expect(
      iosCheck,
      greaterThan(script.indexOf('"$iosStoreBuildConfiguration"')),
      reason: 'An archive of the flavor for a release checks the App ID of '
          'Info.plist.',
    );
    expect(script, contains('$samplePublisher*)'));
  });
}
