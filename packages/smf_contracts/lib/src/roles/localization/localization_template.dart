part of '../localization.dart';

const _appLocale = ImportRef.app('core/l10n/app_locale.dart');

/// Flutter's own localizations, with a prefix. From Flutter 3.50 on,
/// `package:material_ui` and `package:cupertino_ui` declare classes of the
/// same names, and the whole `dart fix` of such a Flutter imports them in the
/// root in place of Flutter's material and cupertino libraries. Without the
/// prefix, the names of the delegates would be ambiguous there, and the app
/// would not compile.
const _flutterLocalizations = ImportRef(
  'package:flutter_localizations/flutter_localizations.dart',
  prefix: 'flutter_localizations',
);

/// The delegates of Flutter's own localizations, which support every
/// language that Flutter's widgets are translated into. Flutter 3.50
/// deprecates those of Material and Cupertino for the classes of the same
/// names of material_ui and cupertino_ui, whose widgets the root of the app
/// does not build, so the root keeps them and ignores the deprecation.
const _flutterDelegates = [
  '${_ignored}flutter_localizations.GlobalMaterialLocalizations.delegate',
  'flutter_localizations.GlobalWidgetsLocalizations.delegate',
  '${_ignored}flutter_localizations.GlobalCupertinoLocalizations.delegate',
];

/// The line before a delegate of [_flutterDelegates] that Flutter 3.50
/// deprecates: the comment that ignores the deprecation for the line below
/// it, which an item of a list of the root has to itself.
const _ignored = '// ignore: deprecated_member_use\n';

/// The key of the `Info.plist` of the iOS app with the languages of the
/// app.
const _plistLanguages = 'CFBundleLocalizations';

/// The template of the role itself, the owner of its own texts.
const _template = RoleTemplateOrigin(localizationRole);

/// The texts of the setting of the language.
const _settingTexts = TextsData([
  LocalizationRole.languageSettingTitle,
  LocalizationRole.languageOfDevice,
]);

/// The section of the role in the README of the app, whichever module
/// provides the role: where the languages of the app are, how the app comes
/// to be in another of them and that it remembers that choice, and each
/// place that a new language goes into. In an app with a settings screen
/// ([withSetting]), it names the setting of the language, which is one of
/// those places.
String _readmeSection({required bool withSetting}) => '''
The app is in the languages of `appLocales` in `${LocalizationRole.appLocaleFile}`. It shows its texts in the language that the device prefers among them, and in the first of the list when the device asks for none of them. `appLocale.choose()` puts the app into another of its languages, whatever the device prefers, and the app remembers that choice between its launches. `appLocale.choose(null)` follows the device again.${withSetting ? ' The entry `LanguageSetting` of the settings screen, in `${LocalizationRole.languageSettingFile}`, lets the user choose.' : ''}

To add a language in which Flutter has the texts of its own widgets, such as German, add the texts of the app in German, and then:

1. Add `Locale('de')` to `appLocales`, one locale for each language, since the app tells its languages apart by their codes.
2. Add `de` to `$_plistLanguages` in `${AppEntryRole.infoPlistFile}`, which tells iOS the languages of the app.
3. Add the texts of `${AppEntryRole.infoPlistFile}` that iOS shows, such as the purpose of a permission, in German to `${AppEntryRole.infoPlistTextsFile}`, a String Catalog. Without them, iOS shows the English text of `${AppEntryRole.infoPlistFile}`.
${withSetting ? "4. Add `'de': 'Deutsch'` to `_names` in `${LocalizationRole.languageSettingFile}`, the name that the setting shows for the language. Without it, the setting shows `de`.\n" : ''}
A build in the Xcode IDE may add to `${AppEntryRole.infoPlistTextsFile}` the keys of `${AppEntryRole.infoPlistFile}` that it finds. They are edits of yours: keep them or remove them, since nothing writes the file again.
''';

/// The note of the localization role in the guide for coding agents,
/// whichever module provides the role: that code shows the user no text of
/// its own, where the languages of the app and the choice of the user are,
/// how code changes the language, and what a new language needs. What the
/// doc comments of [LocalizationRole.appLocaleFile] tell, the note leaves
/// to them. The name of the app is no text of the role: the screens of the
/// modules show it from a literal.
const _agentNote = '''
- Show the user no text but the name of the app from a string literal. Read each text as `context.l10n.<name>`, with `${LocalizationRole.textsFile}` imported, where `context` is a `BuildContext` below the root of the app. Such an expression is no constant, so the widget around it cannot be `const`.
- `${LocalizationRole.appLocaleFile}` has `appLocales`, the languages of the app, and `appLocale`, the one that the user chose. Change the language only with `appLocale.choose(locale)`, which also saves the choice in the preferences, and write nothing under the key `${LocalizationRole.localeKey}` yourself. The root `MaterialApp` gets its `locale` and its `supportedLocales` from that file: leave both as they are.
- Every delegate among the `localizationsDelegates` of the root has to support each language of `appLocales`. A new language, one in which Flutter has the texts of its own widgets, goes into `appLocales`, into `$_plistLanguages` in the Info.plist of the iOS app, and into the texts of the app, those of the Info.plist too, in `${AppEntryRole.infoPlistTextsFile}`.
''';

/// What the role adds to its note for coding agents in an app with a
/// settings screen: one more place of a new language, the file of the
/// setting of the language, which only such an app has. The names of the
/// languages there are literals, which the note of every app with the role
/// allows only for the name of the app, so this note tells of them.
const _settingAgentNote = '''
- A new language also needs its name in `_names` in `${LocalizationRole.languageSettingFile}`: the setting of the language on the settings screen shows a language by that name, and by its code without one. Each name there is a string literal, the name of the language in that language, which is the same whatever language the app is in.
''';

/// The texts of `Info.plist` of the app of [input] in the [locales] of the
/// app but English, each key once: an entry of
/// [AppEntryRole.infoPlistTexts] for each key with a translation into one
/// of them, with the translations into those alone.
List<SocketContribution> _infoPlistTranslations(
  RoleHookInput<TextsData> input,
  List<String> locales,
) {
  final byKey = <String, LocalizedText>{};
  for (final text in localizationRole.infoPlistTextsIn(input)) {
    byKey.putIfAbsent(text.key, () => text.text);
  }
  return [
    for (final MapEntry(:key, value: text) in byKey.entries)
      if (_translationsOf(text, locales) case final translations
          when translations.isNotEmpty)
        AppEntryRole.infoPlistTexts.entry(key, PlistTranslations(translations)),
  ];
}

/// The translations of [text] into the [locales] of the app but English,
/// by the code of their language.
Map<String, String> _translationsOf(LocalizedText text, List<String> locales) =>
    {
      for (final language in locales)
        if (language != _english)
          if (text.textIn(language) case final translation?)
            language: translation,
    };

/// [text] with its first letter in upper case.
String _capitalized(String text) =>
    '${text[0].toUpperCase()}${text.substring(1)}';

/// The template of the [LocalizationRole]: the languages of the app, the
/// language that the user chose, which the app remembers, what the root of
/// the app needs to follow it, its setting in an app with a settings
/// screen, the section of the role in the README of the app, and its notes
/// for coding agents.
final class _LocalizationTemplate extends RoleTemplate<TextsData> {
  const _LocalizationTemplate();

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(localizationRoleBundle),
        // Only an app with a settings screen gets the setting of the
        // language and its texts.
        BrickContribution(
          localizationRoleSettingsBundle,
          when: const {settingsScreenRole},
        ),
        localizationRole.data(
          _settingTexts,
          when: const {settingsScreenRole},
        ),
        stateManagementRole.data(LocalizationRole.localeState),
        settingsScreenRole.data(
          const SettingsEntry(
            widget: TypeRef(
              'LanguageSetting',
              import: ImportRef.app('core/l10n/language_setting.dart'),
            ),
          ),
        ),
        const SocketContribution.item(
          PreferencesRole.restorers,
          Fragment('restoreAppLocale', imports: [_appLocale]),
        ),
        const PubspecContribution.sdk('flutter_localizations'),
        const SocketContribution.wrap(
          AppEntryRole.rootWrappers,
          Fragment.wrap(
            'AppLocaleScope(notifier: appLocale, child: ',
            ')',
            imports: [_appLocale],
          ),
        ),
        const SocketContribution.arg(
          AppEntryRole.appArgs,
          'locale',
          Fragment('AppLocaleScope.of(context)', imports: [_appLocale]),
        ),
        const SocketContribution.arg(
          AppEntryRole.appArgs,
          'supportedLocales',
          Fragment('...appLocales', imports: [_appLocale]),
        ),
        for (final delegate in _flutterDelegates)
          SocketContribution.arg(
            AppEntryRole.appArgs,
            'localizationsDelegates',
            Fragment(delegate, imports: const [_flutterLocalizations]),
          ),
        AppEntryRole.agentSections.entry(
          localizationRole.description,
          AgentNote.ofRole(_agentNote),
        ),
        // The file of the setting is only in an app with a settings screen.
        AppEntryRole.agentSections.entry(
          localizationRole.description,
          AgentNote.ofRole(_settingAgentNote),
          when: const {settingsScreenRole},
        ),
      ];

  /// Checks what the module rule `localization.texts` cannot see from one
  /// module: the texts of the templates of roles, and the getters of the
  /// texts of all owners.
  @override
  List<SmfIssue> validate(RoleHookInput<TextsData> input) {
    final texts = localizationRole.textsIn(input);
    final ofTemplates = <ContributionOrigin, List<LocalizedText>>{};
    for (final text in texts) {
      if (text.owner is ModuleOrigin) continue;
      ofTemplates.putIfAbsent(text.owner, () => []).add(text.text);
    }
    final issues = <SmfIssue>[
      for (final MapEntry(key: owner, value: own) in ofTemplates.entries)
        for (final problem in _textProblems(own))
          SmfIssue(problem, origin: owner),
    ];

    // A getter joins the id of the owner and the name of the text, so texts
    // of different owners can need the same one.
    final byGetter = <String, AppText>{};
    for (final text in texts) {
      final getter = text.getter;
      if (_reservedGetters.contains(getter)) {
        issues.add(
          SmfIssue(
            'The $text would be read as context.l10n.$getter, which no '
            'getter of a text can be named.',
            hint: 'Rename the text.',
            origin: text.owner,
          ),
        );
      }
      final other = byGetter.putIfAbsent(getter, () => text);
      if (other.owner != text.owner) {
        issues.add(
          SmfIssue(
            'The $text and the $other both need the getter $getter.',
            hint: 'Rename one of the texts.',
            origin: text.owner,
          ),
        );
      }
    }
    return [...issues, ..._infoPlistIssues(input)];
  }

  /// The problems of the texts of `Info.plist` of all owners in [input]:
  /// two owners that give one key texts that differ, as a problem of the
  /// later owner, since `Info.plist` has one text of a key.
  List<SmfIssue> _infoPlistIssues(RoleHookInput<TextsData> input) {
    final byKey = <String, InfoPlistText>{};
    return [
      for (final text in localizationRole.infoPlistTextsIn(input))
        if (byKey.putIfAbsent(text.key, () => text) case final first
            when !sameText(first.text, text.text))
          SmfIssue(
            '${_capitalized(_named(first.owner))} and ${_named(text.owner)} '
            'give the key ${text.key} of Info.plist texts that differ.',
            hint: 'Give the key one text, such as one constant.',
            origin: text.owner,
          ),
    ];
  }

  /// Chooses the languages of the app: those of `--locales`, or every
  /// language that a text of the app is in and that an app can be in (see
  /// [LocalizationRole.supportedLanguages]), English first. It asks
  /// nothing, and warns of the languages of the texts that it leaves out
  /// because no app can be in them, of the texts that have no translation
  /// into a language of the app, and, in an app with a settings screen, of
  /// the languages that the setting of the language shows by their codes.
  @override
  Future<Object?> choose(RoleChoiceContext<TextsData> context) async {
    final texts = _textsOf(context.data);
    final available = _languagesOf(texts);
    final option = context.option(LocalizationRole.localesOption.name);
    final locales =
        option == null ? available : _chosen(option, available, texts);
    [
      // With the option, the user chose the languages, and the option
      // takes none that an app cannot be in.
      if (option == null) ..._leftOut(texts),
      for (final language in locales) ..._untranslated(texts, language),
      if (context.has(settingsScreenRole)) ..._unnamed(locales),
    ].forEach(context.warn);
    return LocalizationChoice(List.unmodifiable(locales));
  }

  /// The languages that [option], the value of `--locales`, names among
  /// the [available] ones, those of [texts] that an app can be in, in its
  /// order.
  List<String> _chosen(
    String option,
    List<String> available,
    List<AppText> texts,
  ) {
    const name = '--locales';
    final codes = [for (final code in option.split(',')) code.trim()];
    final languages = 'The app can be in ${available.join(', ')}.';
    if (codes.any((code) => code.isEmpty)) {
      throw SmfUsageException(
        '$name takes the codes of languages with commas between them, such '
        'as en,uk, not "$option". $languages',
      );
    }
    final ofTexts = {
      _english,
      for (final text in texts) ...text.text.translations.keys,
    };
    final unknown = [
      for (final code in codes)
        if (!ofTexts.contains(code)) code,
    ];
    if (unknown.isNotEmpty) {
      throw SmfUsageException(
        'No text of the app is in ${unknown.join(', ')}, which $name names. '
        '$languages',
      );
    }
    final unsupported = [
      for (final code in codes)
        if (!available.contains(code)) code,
    ];
    if (unsupported.isNotEmpty) {
      throw SmfUsageException(
        'The app cannot be in ${unsupported.join(', ')}, which $name names: '
        'Flutter has no texts for its own widgets in such a language. '
        '$languages',
      );
    }
    if (codes.toSet().length != codes.length) {
      throw SmfUsageException('$name names a language twice: $option.');
    }
    if (!codes.contains(_english)) {
      throw const SmfUsageException(
        '$name needs $_english: the app shows a text in English wherever it '
        'has no translation.',
      );
    }
    return codes;
  }

  /// A warning for each owner and each language of its texts among [texts]
  /// that no app can be in, which names the texts.
  List<SmfIssue> _leftOut(List<AppText> texts) {
    final byOwner = <(ContributionOrigin, String), List<String>>{};
    for (final text in texts) {
      for (final language in text.text.translations.keys) {
        if (!LocalizationRole.supportedLanguages.contains(language)) {
          final key = (text.owner, language);
          byOwner.putIfAbsent(key, () => []).add(text.text.name);
        }
      }
    }
    SmfIssue warning(
      ContributionOrigin owner,
      String language,
      List<String> names,
    ) =>
        SmfIssue.warning(
          'The app is not in $language, which '
          '${names.length == 1 ? 'the text' : 'the texts'} '
          '${names.join(', ')} of ${_named(owner)} '
          '${names.length == 1 ? 'has a translation' : 'have translations'} '
          'into: Flutter has no texts for its own widgets in that language.',
          code: LocalizationRole.unsupportedLanguageWarning,
        );
    return [
      for (final MapEntry(key: (owner, language), value: names)
          in byOwner.entries)
        warning(owner, language, names),
    ];
  }

  /// A warning of the languages among [locales], those of an app with the
  /// setting of the language, that the setting shows by their codes, since
  /// the role has no names for them; none if it names each.
  List<SmfIssue> _unnamed(List<String> locales) {
    final codes = [
      for (final code in locales)
        if (!LocalizationRole.languageNames.containsKey(code)) code,
    ];
    if (codes.isEmpty) return const [];
    final one = codes.length == 1;
    return [
      SmfIssue.warning(
        'The setting of the language shows ${codes.join(', ')} by '
        '${one ? 'its code' : 'their codes'}: SMF has the names of '
        '${LocalizationRole.languageNames.keys.join(', ')} only. Add the '
        'name of ${one ? 'the language' : 'each language'} to _names in '
        '${LocalizationRole.languageSettingFile} of the app.',
        code: LocalizationRole.unnamedLanguageWarning,
      ),
    ];
  }

  /// A warning for each owner with texts among [texts] that have no
  /// translation into [language].
  List<SmfIssue> _untranslated(List<AppText> texts, String language) {
    final byOwner = <ContributionOrigin, List<String>>{};
    for (final text in texts) {
      if (text.text.textIn(language) == null) {
        byOwner.putIfAbsent(text.owner, () => []).add(text.text.name);
      }
    }
    SmfIssue warning(ContributionOrigin owner, List<String> names) =>
        SmfIssue.warning(
          'No translation into $language of '
          '${names.length == 1 ? 'the text' : 'the texts'} '
          '${names.join(', ')} of ${_named(owner)}: the app shows '
          '${names.length == 1 ? 'it' : 'them'} in English there.',
          code: LocalizationRole.untranslatedWarning,
        );
    return [
      for (final MapEntry(key: owner, value: names) in byOwner.entries)
        warning(owner, names),
    ];
  }

  @override
  RoleOutput render(RoleHookInput<TextsData> input) {
    final locales = localizationRole.localesIn(input);
    return RoleOutput(
      vars: {
        'locales': [for (final code in locales) "Locale('$code')"].join(', '),
        'locale_key': SmfNames.dartString(LocalizationRole.localeKey),
        // What the setting of the language reads, in an app with a settings
        // screen.
        'text_language': localizationRole.expressionOf(
          input,
          _template,
          LocalizationRole.languageSettingTitle,
        ),
        'text_system': localizationRole.expressionOf(
          input,
          _template,
          LocalizationRole.languageOfDevice,
        ),
        'locale_names': [
          for (final code in locales)
            if (LocalizationRole.languageNames[code] case final name?)
              "  '$code': ${SmfNames.dartString(name)},",
        ].join('\n'),
      },
      fragments: [
        // iOS shows the app in the languages that its bundle names.
        AppEntryRole.infoPlist.entry(
          _plistLanguages,
          PlistStringArray(locales),
        ),
        // The texts of Info.plist in the other languages of the app; iOS
        // shows the English text of Info.plist in a language without one.
        ..._infoPlistTranslations(input, locales),
        // One text under the heading, which depends on whether the app has
        // the setting of the language.
        AppEntryRole.readmeSections.entry(
          LocalizationRole.readmeHeading,
          _readmeSection(withSetting: input.has(settingsScreenRole)),
        ),
      ],
    );
  }
}
