import 'package:smf_contracts/core.dart';

/// The platforms and the platform identifiers of the generated app.
final class AppIdentity {
  /// Creates the identity of an app.
  const AppIdentity({
    required this.platforms,
    required this.androidApplicationId,
    required this.iosBundleId,
    required this.androidNamespace,
  });

  /// The organization of an app whose developer named none, in reverse domain
  /// notation: that of the examples of Android and Flutter, which is
  /// nobody's. Google Play takes no app with an id under it.
  static const exampleOrg = 'com.example';

  /// Whether the ids of the app are under [exampleOrg], so that the app needs
  /// other ids before its first release, after which no store lets its
  /// developer change them.
  bool get isExample => androidApplicationId.startsWith('$exampleOrg.');

  /// The platforms of the app, by the names of `flutter create --platforms`,
  /// such as `android`.
  final List<String> platforms;

  /// The Android application id, such as `com.example.my_app`.
  final String androidApplicationId;

  /// The iOS bundle identifier, such as `com.example.my-app`.
  final String iosBundleId;

  /// The Android namespace of the app module, used by Gradle and the
  /// manifest.
  final String androidNamespace;
}

/// What a module may know about the app it is generated into.
///
/// It describes the app itself and nothing about the other modules or roles
/// of the run: a module that needs another role declares it and receives its
/// symbols and presence flags instead.
final class ModuleContext {
  /// Creates the context of one generation run.
  const ModuleContext({
    required this.appName,
    required this.orgName,
    required this.appIdentity,
  });

  /// The Dart package name of the app, in snake_case, such as `my_app`.
  ///
  /// Code that imports files of the app uses [ImportRef.app] instead of
  /// building `package:` URIs from this name.
  final String appName;

  /// The organization, in reverse domain notation, such as `com.example`.
  final String orgName;

  /// The platforms and the platform identifiers of the app.
  final AppIdentity appIdentity;
}
