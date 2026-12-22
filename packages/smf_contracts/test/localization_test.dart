@TestOn('vm')
library;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:mason/mason.dart' show MasonBundle;
import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

import 'dart_files.dart';
import 'role_support.dart';
import 'support.dart';

const _title = LocalizedText(
  'title',
  en: 'Settings',
  translations: {'uk': 'Налаштування'},
);

const _openDetails = LocalizedText(
  'openDetails',
  en: 'Open',
  translations: {'de': 'Öffnen', 'uk': 'Відкрити'},
);

const _texts = ImportRef.app('core/l10n/l10n.dart');

/// A role whose template has texts: it uses the localization role.
final _themeRole = TestRole<NoDsl>('app_theme', uses: {localizationRole});

/// The [texts] that the module [module] gives the localization role.
RoleData<Object> _of(String module, List<LocalizedText> texts) =>
    dataOf(localizationRole, TextsData(texts), module: module);

/// The [texts] that the template of [role] gives the localization role.
RoleData<Object> _ofTemplate(Role role, List<LocalizedText> texts) =>
    localizationRole
        .data(TextsData(texts))
        .withOrigin(RoleTemplateOrigin(role));

/// The [texts] that the variant of the module [module] for the provider
/// [variant] gives the localization role.
RoleData<Object> _ofVariant(
  String module,
  String variant,
  List<LocalizedText> texts,
) =>
    localizationRole.data(TextsData(texts)).withOrigin(
          ModuleOrigin(ModuleId(module), variant: ModuleId(variant)),
        );

/// The data of a role of the tests with texts that a user sees, as the
/// routes of a module have the labels of their destinations.
final class _Shown implements DataWithTexts {
  const _Shown(this.shownTexts);

  @override
  final List<LocalizedText> shownTexts;
}

/// The messages of [issues].
List<String> _messages(List<SmfIssue> issues) =>
    [for (final issue in issues) issue.message];

/// Collects the named arguments of each creation of the class that it is
/// for in the code that it visits, each as the code of its expression by
/// the name of the argument.
/// The doc comments of [dart] as running text: each line without its
/// marker, joined to the line before it.
String _commentsOf(String dart) => [
      for (final line in dart.split('\n'))
        if (line.trimLeft().startsWith('///'))
          line.trimLeft().substring(3).trim(),
    ].join(' ');

final class _NamedArgumentsOf extends RecursiveAstVisitor<void> {
  _NamedArgumentsOf(this.className);

  /// The name of the class.
  final String className;

  /// The named arguments of each creation, in the order of the code.
  final found = <Map<String, String>>[];

  void _note(String name, ArgumentList arguments) {
    if (name != className) return;
    found.add({
      for (final argument in arguments.arguments.whereType<NamedArgument>())
        argument.name.lexeme: argument.argumentExpression.toSource(),
    });
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _note(node.constructorName.type.name.lexeme, node.argumentList);
    super.visitInstanceCreationExpression(node);
  }

  // Unresolved code has the creation of a class without `new` or `const` as
  // the call of a method.
  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.target == null) _note(node.methodName.name, node.argumentList);
    super.visitMethodInvocation(node);
  }
}

/// Collects the arguments of each call of the top-level function that it is
/// for in the code that it visits, each as the code of its expressions, in
/// the order of the code.
final class _CallsOf extends RecursiveAstVisitor<void> {
  _CallsOf(this.functionName);

  /// The name of the function.
  final String functionName;

  /// The arguments of each call, in the order of the code.
  final found = <List<String>>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.target == null && node.methodName.name == functionName) {
      found.add([
        for (final argument in node.argumentList.arguments) argument.toSource(),
      ]);
    }
    super.visitMethodInvocation(node);
  }
}

/// Collects the string literals of the code that it visits.
final class _StringLiterals extends GeneralizingAstVisitor<void> {
  /// The literals, as the code writes them.
  final found = <String>[];

  @override
  void visitStringLiteral(StringLiteral node) => found.add(node.toSource());
}

void main() {
  group('LocalizedText', () {
    test('is in English and in the languages of its translations', () {
      expect(_openDetails.languages, ['en', 'de', 'uk']);
      expect(_openDetails.textIn('en'), 'Open');
      expect(_openDetails.textIn('uk'), 'Відкрити');
      expect(_openDetails.textIn('fr'), isNull);
      expect(const LocalizedText('ok', en: 'OK').languages, ['en']);
      expect('$_openDetails', 'text openDetails');
    });

    test('has no problems with a name, an English text and translations', () {
      expect(_title.problems(), isEmpty);
      expect(_openDetails.problems(), isEmpty);
      // Quotes, percent signs and the like are text.
      expect(
        const LocalizedText('page2Title', en: "It's 100%").problems(),
        isEmpty,
      );
    });

    test('needs a lowerCamelCase name', () {
      for (final name in ['Title', 'open_details', '2nd', 'a-b', '', 'назва']) {
        expect(
          LocalizedText(name, en: 'Text').problems().single,
          'The text "$name" needs a name that is a lowerCamelCase '
          'identifier, such as title.',
        );
      }
    });

    test('needs an English text, which nothing but spaces is not', () {
      for (final english in ['', ' ', '\n\t ']) {
        expect(
          LocalizedText(
            'title',
            en: english,
            translations: const {'uk': 'Назва'},
          ).problems(),
          ['The text "title" has no English text.'],
          reason: '"$english"',
        );
      }
    });

    test('takes translations by the code of a language other than en', () {
      String notACode(String code) =>
          'The text "title" has a translation into "$code", which is not the '
          'code of a language: two or three lowercase letters, such as uk.';
      const english = 'The text "title" has a translation into en, but its '
          'English text is the text itself.';

      expect(
        const LocalizedText(
          'title',
          en: 'Title',
          translations: {
            'en': 'Title',
            'UK': 'Назва',
            'en_GB': 'Title',
            'ukr': 'Назва',
            'u': 'Назва',
            'ukra': 'Назва',
          },
        ).problems(),
        [
          english,
          notACode('UK'),
          notACode('en_GB'),
          notACode('u'),
          notACode('ukra'),
        ],
      );
    });

    test('has no empty translation, nor one of nothing but spaces', () {
      for (final translation in ['', '  ']) {
        expect(
          LocalizedText(
            'title',
            en: 'Title',
            translations: {'uk': translation},
          ).problems().single,
          'The text "title" has an empty translation into uk; leave a '
          'language out to read the text in English there.',
          reason: '"$translation"',
        );
      }
    });

    test('has no braces, which mark the parameters that it does not take', () {
      String brace(String language) =>
          'The text "greeting" has a brace in its text in $language; a text '
          'takes no parameters, so it has neither { nor }.';

      expect(
        const LocalizedText(
          'greeting',
          en: 'Hello, {name}',
          translations: {'uk': 'Вітаю}', 'de': 'Hallo'},
        ).problems(),
        [brace('en'), brace('uk')],
      );
    });
  });

  group('the localization role', () {
    test('requires the extension with the texts from its provider', () {
      expect(LocalizationRole.textsFile, 'lib/core/l10n/l10n.dart');
      expect(LocalizationRole.appTexts.path, LocalizationRole.textsFile);
      expect(LocalizationRole.appTexts.importRef, _texts);
      expect('${LocalizationRole.appTexts}', 'extension AppTexts');
      expect(localizationRole.interface.symbols, [LocalizationRole.appTexts]);
      expect(
        localizationRole.interface.files,
        [LocalizationRole.appLocaleFile],
      );

      // What code that knows only the role reads: context.l10n.
      List<String> problems(IndexedDeclaration declaration) => _messages(
            localizationRole.interface.checkSymbols(
              {
                LocalizationRole.textsFile: DartFileIndex(
                  path: LocalizationRole.textsFile,
                  declarations: [declaration],
                ),
              },
              appWith({localizationRole}),
            ),
          );
      const where = 'extension AppTexts in lib/core/l10n/l10n.dart';

      expect(
        problems(
          const IndexedDeclaration(
            name: 'AppTexts',
            kind: DeclarationKind.extension,
            type: 'BuildContext',
            members: [IndexedMember('l10n', kind: MemberKind.getter)],
          ),
        ),
        isEmpty,
      );
      expect(
        problems(
          const IndexedDeclaration(
            name: 'AppTexts',
            kind: DeclarationKind.extension,
            type: 'State',
          ),
        ),
        [
          '$where must be on BuildContext, not on State.',
          '$where must declare the instance getter l10n.',
        ],
      );
    });

    test('takes the languages of the app from --locales', () {
      expect(
        [for (final option in localizationRole.options) option.name],
        ['locales'],
      );
      expect(LocalizationRole.localesOption.allowed, isNull);
    });

    test(
        'knows the languages in which Flutter has the texts of its own '
        'widgets, by the codes that a text names them with', () {
      const languages = LocalizationRole.supportedLanguages;

      // The languages that the Material, Cupertino and widgets delegates
      // of Flutter 3.44 all support.
      expect(languages, hasLength(81));
      expect(
        languages,
        containsAll(['en', 'uk', 'de', 'he', 'fil', 'gsw', 'nb', 'no', 'zh']),
      );
      // Each is a code that a text names a translation with.
      for (final language in languages.difference({'en'})) {
        expect(
          LocalizedText('title', en: 'Title', translations: {language: 'T'})
              .problems(),
          isEmpty,
          reason: language,
        );
      }
      // Pashto has no Cupertino texts, Maltese none at all; a code of three
      // letters where Flutter has two; and a code that Locale replaces, so
      // that no text of a provider would match it.
      for (final language in ['ps', 'mt', 'ukr', 'xx', 'iw', 'in', 'ji']) {
        expect(languages, isNot(contains(language)), reason: language);
      }
    });
  });

  group('the texts of an app', () {
    final data = [
      _of('home', const [_title, _openDetails]),
      // The variant of a module gives texts of the module.
      _ofVariant('firebase_core', 'bloc', const [
        LocalizedText('ok', en: 'OK'),
      ]),
      _ofTemplate(_themeRole, const [LocalizedText('mode', en: 'Theme')]),
    ];

    test('are those of the owners in order, each with its getter', () {
      final texts =
          localizationRole.textsIn(inputOf(localizationRole, data: data));

      expect(
        [for (final text in texts) '${text.getter}: $text'],
        [
          'homeTitle: text title of the module home',
          'homeOpenDetails: text openDetails of the module home',
          'firebaseCoreOk: text ok of the module firebase_core',
          'appThemeMode: text mode of the template of the app_theme role',
        ],
      );
      expect(
        [for (final text in texts) text.owner],
        [
          const ModuleOrigin(ModuleId('home')),
          const ModuleOrigin(ModuleId('home')),
          const ModuleOrigin(ModuleId('firebase_core')),
          RoleTemplateOrigin(_themeRole),
        ],
      );
      expect(texts.first.text, same(_title));
    });

    test('are read by the hooks of a role that uses the role', () {
      final input = inputOf(
        _themeRole,
        data: data,
        present: {localizationRole},
      );

      expect(localizationRole.textsIn(input), hasLength(4));
      expect(
        () => localizationRole.textsIn(inputOf(diRole, data: data)),
        throwsArgumentError,
      );
    });

    test('are in every language of a text, English first', () {
      expect(
        localizationRole.localesIn(inputOf(localizationRole, data: data)),
        ['en', 'uk', 'de'],
      );
      expect(localizationRole.localesIn(inputOf(localizationRole)), ['en']);
    });

    test('are not in a language that no app can be in', () {
      final input = inputOf(
        localizationRole,
        data: [
          _of('home', const [
            LocalizedText(
              'title',
              en: 'Home',
              translations: {'mt': 'Dar', 'uk': 'Головна', 'ps': 'کور'},
            ),
          ]),
        ],
      );

      expect(localizationRole.localesIn(input), ['en', 'uk']);
      // The text keeps what its owner gave.
      expect(
        localizationRole.textsIn(input).single.text.languages,
        ['en', 'mt', 'uk', 'ps'],
      );
    });

    test('are in the languages that the template chose', () {
      expect(
        localizationRole.localesIn(
          inputOf(
            localizationRole,
            data: data,
            choice: const LocalizationChoice(['uk', 'en']),
          ),
        ),
        ['uk', 'en'],
      );
    });
  });

  group('the choice of the languages', () {
    final data = [
      _of('home', const [_title, _openDetails]),
      _of('feed', const [
        LocalizedText('empty', en: 'Nothing here'),
        LocalizedText('retry', en: 'Retry', translations: {'uk': 'Ще раз'}),
        LocalizedText('more', en: 'More'),
      ]),
    ];

    /// The choice for [data], whose warnings go to [warnings].
    Future<Object?> choose(
      List<RoleData<Object>> data, {
      String? locales,
      SmfEnvironment? environment,
      bool settingsScreen = false,
      List<SmfIssue>? warnings,
    }) async {
      final context = localizationRole.choiceContext(
        RoleChoiceRequest(
          data: data,
          presentRoles: {
            localizationRole,
            if (settingsScreen) settingsScreenRole,
          },
          optionValues: {'locales': locales},
          environment: environment ?? FakeEnvironment(),
          context: testContext,
        ),
      );
      final choice = await localizationRole.template.choose(context);
      warnings?.addAll(context.warnings);
      return choice;
    }

    List<String> messagesOf(List<SmfIssue> warnings) =>
        [for (final warning in warnings) warning.message];

    Matcher failsWith(String message) => throwsA(
          isA<SmfUsageException>().having((e) => e.message, 'message', message),
        );

    test('is every language of the texts, English first', () async {
      final environment = PromptingEnvironment();

      expect(
        await choose(data, environment: environment),
        const LocalizationChoice(['en', 'uk', 'de']),
      );
      expect(environment.asked, isEmpty);
      // An app whose modules have no texts speaks English, and has nothing
      // to warn of.
      expect(await choose(const []), const LocalizationChoice(['en']));
    });

    test('is the languages of --locales, in its order', () async {
      final environment = PromptingEnvironment();
      final choice = await choose(
        data,
        locales: ' uk, en ',
        environment: environment,
      );

      expect(choice, const LocalizationChoice(['uk', 'en']));
      expect(environment.asked, isEmpty);
      expect(
        () => (choice! as LocalizationChoice).locales.add('de'),
        throwsUnsupportedError,
      );
    });

    test('warns of the texts without a translation into a language', () async {
      final environment = PromptingEnvironment();
      final warnings = <SmfIssue>[];

      await choose(data, environment: environment, warnings: warnings);

      final messages = messagesOf(warnings);
      expect(messages, hasLength(3));
      expect(
        messages[0],
        'No translation into uk of the texts empty, more of the module feed: '
        'the app shows them in English there.',
      );
      expect(
        messages[1],
        'No translation into de of the text title of the module home: the '
        'app shows it in English there.',
      );
      expect(
        messages[2],
        'No translation into de of the texts empty, retry, more of the '
        'module feed: the app shows them in English there.',
      );
      expect(
        {for (final warning in warnings) warning.code},
        {LocalizationRole.untranslatedWarning},
      );
      expect(LocalizationRole.untranslatedWarning, 'localization.untranslated');
      // The hook reports through the context, not through the logger.
      expect(environment.warnings, isEmpty);
    });

    test('warns only of the languages of the app', () async {
      final warnings = <SmfIssue>[];

      await choose(data, locales: 'en', warnings: warnings);

      expect(warnings, isEmpty);
    });

    group('in an app with a settings screen', () {
      /// The warnings of the choice for [texts] that are none of a text
      /// without a translation.
      Future<List<String>> warningsOf(
        List<LocalizedText> texts, {
        String? locales,
        bool settingsScreen = true,
      }) async {
        final warnings = <SmfIssue>[];
        await choose(
          [_of('home', texts)],
          locales: locales,
          settingsScreen: settingsScreen,
          warnings: warnings,
        );
        return [
          for (final warning in warnings)
            if (warning.code != LocalizationRole.untranslatedWarning)
              '${warning.code}: ${warning.message}',
        ];
      }

      const inFour = [
        LocalizedText(
          'title',
          en: 'Settings',
          translations: {
            'uk': 'Налаштування',
            'de': 'Einstellungen',
            'fr': 'Réglages',
          },
        ),
      ];

      test(
          'warns of the languages that the setting of the language shows by '
          'their codes, and tells where their names go', () async {
        expect(LocalizationRole.languageNames.keys, ['en', 'uk']);
        expect(
          LocalizationRole.unnamedLanguageWarning,
          'localization.unnamed_language',
        );
        expect(
          (await warningsOf(inFour)).single,
          '${LocalizationRole.unnamedLanguageWarning}: '
          'The setting of the language shows de, fr by their codes: SMF has '
          'the names of en, uk only. Add the name of each language to _names '
          'in ${LocalizationRole.languageSettingFile} of the app.',
        );
        // One language, and only the languages of the app.
        expect(
          (await warningsOf(inFour, locales: 'en,de')).single,
          '${LocalizationRole.unnamedLanguageWarning}: '
          'The setting of the language shows de by its code: SMF has the '
          'names of en, uk only. Add the name of the language to _names in '
          '${LocalizationRole.languageSettingFile} of the app.',
        );
      });

      test('says nothing of the languages that the setting names', () async {
        expect(await warningsOf(const [_title]), isEmpty);
        expect(await warningsOf(inFour, locales: 'uk,en'), isEmpty);
      });

      test('says nothing in an app without the setting', () async {
        expect(await warningsOf(inFour, settingsScreen: false), isEmpty);
      });
    });

    test('needs codes with commas between them', () {
      for (final option in ['', 'en,', 'en,,uk', ' ']) {
        expect(
          () => choose(data, locales: option),
          failsWith(
            '--locales takes the codes of languages with commas between '
            'them, such as en,uk, not "$option". The app can be in en, uk, '
            'de.',
          ),
          reason: '"$option"',
        );
      }
    });

    test('takes only the languages that a text of the app is in', () {
      expect(
        () => choose(data, locales: 'en,fr,uk,pl'),
        failsWith(
          'No text of the app is in fr, pl, which --locales names. The app '
          'can be in en, uk, de.',
        ),
      );
    });

    group('with texts in a language that no app can be in', () {
      final data = [
        _of('home', const [
          LocalizedText(
            'title',
            en: 'Home',
            translations: {'mt': 'Dar', 'uk': 'Головна'},
          ),
          LocalizedText('back', en: 'Back', translations: {'mt': 'Lura'}),
        ]),
        _of('feed', const [
          LocalizedText(
            'empty',
            en: 'Nothing here',
            translations: {'uk': 'Порожньо', 'ps': 'هیڅ', 'mt': 'Xejn'},
          ),
        ]),
      ];

      test('leaves the language out, and tells whose texts are in it',
          () async {
        final warnings = <SmfIssue>[];

        expect(
          await choose(data, warnings: warnings),
          const LocalizationChoice(['en', 'uk']),
        );
        final messages = messagesOf(warnings);
        expect(messages, hasLength(4));
        expect(
          [for (final warning in warnings) warning.code],
          [
            ...List.filled(3, LocalizationRole.unsupportedLanguageWarning),
            LocalizationRole.untranslatedWarning,
          ],
        );
        expect(
          LocalizationRole.unsupportedLanguageWarning,
          'localization.unsupported_language',
        );
        expect(
          messages[0],
          'The app is not in mt, which the texts title, back of the module '
          'home have translations into: Flutter has no texts for its own '
          'widgets in that language.',
        );
        expect(
          messages[1],
          'The app is not in ps, which the text empty of the module feed has '
          'a translation into: Flutter has no texts for its own widgets in '
          'that language.',
        );
        expect(
          messages[2],
          'The app is not in mt, which the text empty of the module feed has '
          'a translation into: Flutter has no texts for its own widgets in '
          'that language.',
        );
        // The module still works in the languages that the app is in.
        expect(
          messages[3],
          'No translation into uk of the text back of the module home: the '
          'app shows it in English there.',
        );
      });

      test('refuses the language in --locales', () {
        expect(
          () => choose(data, locales: 'en,mt,uk,ps'),
          failsWith(
            'The app cannot be in mt, ps, which --locales names: Flutter has '
            'no texts for its own widgets in such a language. The app can be '
            'in en, uk.',
          ),
        );
        // A language that no text is in comes first.
        expect(
          () => choose(data, locales: 'en,mt,fr'),
          failsWith(
            'No text of the app is in fr, which --locales names. The app can '
            'be in en, uk.',
          ),
        );
      });

      test('says nothing of it when --locales names the languages', () async {
        final warnings = <SmfIssue>[];

        expect(
          await choose(data, locales: 'en', warnings: warnings),
          const LocalizationChoice(['en']),
        );
        expect(warnings, isEmpty);
      });
    });

    test('takes a language once', () {
      expect(
        () => choose(data, locales: 'en,uk,en'),
        failsWith('--locales names a language twice: en,uk,en.'),
      );
    });

    test('needs English, the language of every text', () {
      expect(
        () => choose(data, locales: 'uk,de'),
        failsWith(
          '--locales needs en: the app shows a text in English wherever it '
          'has no translation.',
        ),
      );
    });

    test('equals a choice of the same languages in the same order', () {
      const choice = LocalizationChoice(['en', 'uk']);
      final same = LocalizationChoice(['en', 'uk'].toList());

      expect(choice, same);
      expect(choice.hashCode, same.hashCode);
      expect(choice, isNot(const LocalizationChoice(['uk', 'en'])));
      expect(choice, isNot(const LocalizationChoice(['en'])));
      expect(choice, isNot(const LocalizationChoice(['en', 'uk', 'de'])));
      expect(choice, isNot(['en', 'uk']));
      expect('$choice', 'the languages en, uk');
    });
  });

  group('the code that reads a text', () {
    const home = ModuleOrigin(ModuleId('home'));

    test(
        'is the getter of context.l10n in an app with the role, for a text '
        'of the template of a role', () {
      final ofTemplate = localizationRole.expressionOf(
        // The template gave the role no text yet: the code reads the
        // getter, so that a rule of the role reports what is missing.
        inputOf(_themeRole, present: {localizationRole}),
        RoleTemplateOrigin(_themeRole),
        const LocalizedText('mode', en: 'Theme'),
      );
      final own = localizationRole.expressionOf(
        inputOf(localizationRole),
        const RoleTemplateOrigin(localizationRole),
        _title,
      );

      expect(ofTemplate.code, 'context.l10n.appThemeMode');
      expect(ofTemplate.imports, [_texts]);
      expect(own.code, 'context.l10n.localizationTitle');
      expect(own.imports, [_texts]);
    });

    test(
        'is the getter of context.l10n for a text of a module only when the '
        'module gave the role the text', () {
      final input = inputOf(
        _themeRole,
        data: [
          _of('home', const [_title]),
          // The variant of a module gives texts of the module.
          _ofVariant('feed', 'bloc', const [_openDetails]),
        ],
        present: {localizationRole},
      );
      Fragment read(String module, LocalizedText text) =>
          localizationRole.expressionOf(
            input,
            ModuleOrigin(ModuleId(module)),
            text,
          );

      expect(read('home', _title).code, 'context.l10n.homeTitle');
      expect(read('home', _title).imports, [_texts]);
      expect(read('feed', _openDetails).code, 'context.l10n.feedOpenDetails');
      // A text that the module did not give the role, and the text of a
      // module that gave it none, as one that does not list the role: the
      // app has no getter for them, so the code is the English text.
      expect(read('home', _openDetails).code, "'Open'");
      expect(read('home', _openDetails).imports, isEmpty);
      expect(read('plain', _title).code, "'Settings'");
      expect(read('plain', _title).imports, isEmpty);
    });

    test(
        'tells which text of the app a text of an owner is, if the owner '
        'gave the role one of its name', () {
      final input = inputOf(
        _themeRole,
        data: [
          _of('home', const [_title]),
          _ofVariant('feed', 'bloc', const [_openDetails]),
          _ofTemplate(_themeRole, const [LocalizedText('mode', en: 'Theme')]),
        ],
        present: {localizationRole},
      );
      const home = ModuleOrigin(ModuleId('home'));

      final title = localizationRole.appTextOf(input, home, _title)!;
      expect(title.owner, home);
      expect(title.text, same(_title));
      expect(title.getter, 'homeTitle');
      // By the name of the text, for the module of a variant too.
      expect(
        localizationRole
            .appTextOf(
              input,
              const ModuleOrigin(ModuleId('feed'), variant: ModuleId('bloc')),
              const LocalizedText('openDetails', en: 'Other'),
            )!
            .text,
        same(_openDetails),
      );
      expect(
        localizationRole
            .appTextOf(
              input,
              RoleTemplateOrigin(_themeRole),
              const LocalizedText('mode', en: 'Theme'),
            )!
            .getter,
        'appThemeMode',
      );
      // Not the text of another owner, and none in an app without the
      // role.
      expect(localizationRole.appTextOf(input, home, _openDetails), isNull);
      expect(
        localizationRole.appTextOf(
          input,
          const ModuleOrigin(ModuleId('plain')),
          _title,
        ),
        isNull,
      );
      expect(
        localizationRole.appTextOf(
          inputOf(
            _themeRole,
            data: [
              _of('home', const [_title]),
            ],
          ),
          home,
          _title,
        ),
        isNull,
      );
    });

    test('is the English text in an app without the role', () {
      const text = LocalizedText(
        'mode',
        en: r"The app's $theme",
        translations: {'uk': 'Тема'},
      );
      final fragment = localizationRole.expressionOf(
        inputOf(_themeRole),
        RoleTemplateOrigin(_themeRole),
        text,
      );
      // The text of a module too, which gave the role the text: its data
      // does not apply in an app without the role.
      final ofModule = localizationRole.expressionOf(
        inputOf(
          _themeRole,
          data: [
            _of('home', const [text]),
          ],
        ),
        home,
        text,
      );

      expect(fragment.code, r"'The app\'s \$theme'");
      expect(fragment.imports, isEmpty);
      expect(ofModule.code, fragment.code);
      expect(ofModule.imports, isEmpty);
    });

    test('is for a role that requires or uses the role, and for an owner', () {
      expect(
        () => localizationRole.expressionOf(inputOf(diRole), home, _title),
        throwsArgumentError,
      );
      expect(
        () => localizationRole.expressionOf(
          inputOf(localizationRole),
          const PipelineOrigin(),
          _title,
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            'The pipeline gives the app no texts',
          ),
        ),
      );
    });
  });

  group('the problems of a text that a module gives another role', () {
    const label = LocalizedText(
      'label',
      en: 'Home',
      translations: {'uk': 'Головна'},
    );

    ModuleDescriptor module({
      Set<Role> uses = const {},
      Set<Role> requires = const {},
      List<RoleProvider> providers = const [],
    }) =>
        ModuleDescriptor(
          id: const ModuleId('home'),
          description: 'Home',
          kind: plainKind,
          uses: uses,
          requires: requires,
          providers: providers,
        );

    test('are those of the text itself', () {
      const bad = LocalizedText('Label', en: '');

      for (final descriptor in [
        module(),
        module(uses: {localizationRole}),
      ]) {
        expect(
          localizationRole.dataTextProblems(descriptor, bad),
          bad.problems(),
        );
      }
      expect(bad.problems(), hasLength(2));
    });

    test(
        'are its translations in a module that does not list the role, whose '
        'texts every app shows in English', () {
      expect(
        localizationRole.dataTextProblems(module(), label).single,
        'The text "label" has a translation into uk, but the module home '
        'does not list the localization role among its roles, so every app '
        'would show the text in English. Add the role to the uses of the '
        'module and give it the text among the texts of the module, or leave '
        'the translation out.',
      );
      expect(
        localizationRole
            .dataTextProblems(
              module(uses: {routerRole}),
              const LocalizedText(
                'label',
                en: 'Home',
                translations: {'uk': 'Головна', 'de': 'Start'},
              ),
            )
            .single,
        allOf(
          startsWith('The text "label" has translations into uk, de, but the '),
          endsWith('or leave the translations out.'),
        ),
      );
      // In English alone, it is the text of every app.
      expect(
        localizationRole.dataTextProblems(
          module(),
          const LocalizedText('label', en: 'Home'),
        ),
        isEmpty,
      );
    });

    test('are none in a module that uses, requires or provides the role', () {
      for (final descriptor in [
        module(uses: {localizationRole}),
        module(requires: {localizationRole}),
        module(providers: const [RoleProvider.plain(localizationRole)]),
        // The provider of a role that uses the role lists it too.
        module(providers: [RoleProvider.plain(_themeRole)]),
      ]) {
        expect(
          localizationRole.dataTextProblems(descriptor, label),
          isEmpty,
        );
      }
    });
  });

  group('the code that reads a text with problems', () {
    const bad = LocalizedText('Label', en: 'Hello, {name}');
    const message = 'The text "Label" needs a name that is a lowerCamelCase '
        'identifier, such as title. '
        'The text "Label" has a brace in its text in en; a text takes no '
        'parameters, so it has neither { nor }.';

    test('is refused in an app with the role and in one without it', () {
      for (final input in [
        inputOf(_themeRole, present: {localizationRole}),
        inputOf(_themeRole),
        inputOf(localizationRole),
      ]) {
        expect(
          () => localizationRole.expressionOf(
            input,
            RoleTemplateOrigin(_themeRole),
            bad,
          ),
          throwsA(
            isA<ArgumentError>().having((e) => e.message, 'message', message),
          ),
        );
      }
    });
  });

  group('the variables of a brick that read the texts of a module', () {
    test('are named after the texts, and depend on the role', () {
      final vars = localizationRole.varsOf(
        const ModuleId('firebase_core'),
        const TextsData([
          _title,
          LocalizedText('openDetails', en: r"It's $5"),
        ]),
      );

      expect(vars.keys, ['text_title', 'text_open_details']);
      for (final variable in vars.values) {
        expect(variable.role, same(localizationRole));
      }
      final present = [
        for (final variable in vars.values) variable.present as Fragment,
      ];
      expect(
        [for (final fragment in present) fragment.code],
        [
          'context.l10n.firebaseCoreTitle',
          'context.l10n.firebaseCoreOpenDetails',
        ],
      );
      for (final fragment in present) {
        expect(fragment.imports, [_texts]);
      }
      expect(
        [for (final variable in vars.values) variable.absent],
        ["'Settings'", r"'It\'s \$5'"],
      );
      expect(
        localizationRole.varsOf(const ModuleId('home'), const TextsData([])),
        isEmpty,
      );
    });

    test('are not made of texts with problems', () {
      expect(
        () => localizationRole.varsOf(
          const ModuleId('home'),
          const TextsData([
            LocalizedText('Title', en: ''),
            _title,
            _title,
            LocalizedText('userId', en: 'Id'),
            LocalizedText('userID', en: 'ID'),
          ]),
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            'The text "Title" needs a name that is a lowerCamelCase '
                'identifier, such as title. '
                'The text "Title" has no English text. '
                'Two texts are named "title". '
                'The texts "userId" and "userID" differ only in case, so '
                'both would have the brick variable text_user_id.',
          ),
        ),
      );
    });
  });

  group('the rule localization.texts', () {
    List<SmfIssue> check(String module, List<RoleData<Object>> data) =>
        localizationRole.checkModule(
          ModuleRuleRequest(
            hook: RoleHookRequest(
              data: data,
              presentRoles: {localizationRole},
              context: testContext,
            ),
            module: ModuleDescriptor(
              id: ModuleId(module),
              description: module,
              kind: plainKind,
              uses: const {localizationRole},
            ),
            contributions: const [],
          ),
        );

    test('has the id and a description', () {
      final rule = localizationRole.moduleRules.single;

      expect(rule.id, 'localization.texts');
      expect(rule.description, isNotEmpty);
    });

    test('passes the texts of a module without problems', () {
      expect(
        check('home', [
          _of('home', const [_title, _openDetails]),
        ]),
        isEmpty,
      );
      expect(check('home', const []), isEmpty);
    });

    test('reports the problems of each text of the module', () {
      final issues = check('home', [
        _of('home', const [
          LocalizedText('Title', en: 'Title'),
          LocalizedText('empty', en: ''),
        ]),
        // The texts of another module are that module's to fix.
        _of('feed', const [LocalizedText('Other', en: '')]),
      ]);

      expect(issues, hasLength(2));
      expect(
        issues.first.message,
        'The text "Title" needs a name that is a lowerCamelCase identifier, '
        'such as title.',
      );
      expect(issues.last.message, 'The text "empty" has no English text.');
      expect(
        [for (final issue in issues) issue.origin],
        everyElement(const ModuleOrigin(ModuleId('home'))),
      );
    });

    test('reports two texts of one name, also of the variant', () {
      final issues = check('home', [
        _of('home', const [_title, LocalizedText('userId', en: 'Id')]),
        _ofVariant('home', 'bloc', const [
          LocalizedText('title', en: 'Other'),
          LocalizedText('userID', en: 'ID'),
        ]),
      ]);

      expect(issues, hasLength(2));
      expect(issues.first.message, 'Two texts are named "title".');
      expect(
        issues.last.message,
        'The texts "userId" and "userID" differ only in case, so both would '
        'have the brick variable text_user_id.',
      );
    });
  });

  group('the texts of Info.plist', () {
    const camera = 'NSCameraUsageDescription';
    const purpose = LocalizedText(
      'cameraPurpose',
      en: 'Scan codes',
      translations: {'uk': 'Сканувати коди', 'de': 'Codes scannen'},
    );
    const englishOnly = LocalizedText('bluetooth', en: 'Find devices');

    /// The texts of Info.plist [infoPlist] that the module [module] gives
    /// the localization role.
    RoleData<Object> plistOf(
      String module,
      Map<String, LocalizedText> infoPlist,
    ) =>
        dataOf(
          localizationRole,
          TextsData(const [], infoPlist: infoPlist),
          module: module,
        );

    /// The translations of the texts of Info.plist that the render hook of
    /// the template gives the app with [data] in [locales].
    Map<String, PlistTranslations> rendered(
      List<RoleData<Object>> data,
      List<String> locales,
    ) =>
        {
          for (final fragment in localizationRole.template
              .render(
                inputOf(
                  localizationRole,
                  data: data,
                  choice: LocalizationChoice(locales),
                ),
              )
              .fragments)
            if (fragment.socket == AppEntryRole.infoPlistTexts)
              fragment.entryKey!: fragment.entryValue! as PlistTranslations,
        };

    test(
        'are data apart from the texts of the code, in the order of their '
        'owners', () {
      expect(const TextsData([_title]).infoPlist, isEmpty);
      final input = inputOf(
        localizationRole,
        data: [
          plistOf('camera', const {camera: purpose}),
          localizationRole
              .data(
                const TextsData(
                  [],
                  infoPlist: {'NSBluetoothAlwaysUsageDescription': englishOnly},
                ),
              )
              .withOrigin(RoleTemplateOrigin(_themeRole)),
          _of('home', const [LocalizedText('title', en: 'Title')]),
        ],
      );

      expect(
        [
          for (final text in localizationRole.infoPlistTextsIn(input))
            (text.owner, text.key, text.text),
        ],
        [
          (const ModuleOrigin(ModuleId('camera')), camera, purpose),
          (
            RoleTemplateOrigin(_themeRole),
            'NSBluetoothAlwaysUsageDescription',
            englishOnly,
          ),
        ],
      );
      expect(
        '${localizationRole.infoPlistTextsIn(input).first}',
        'the text of NSCameraUsageDescription in Info.plist of the module '
            'camera',
      );
      // Neither a getter of the app nor a language of the app.
      expect(
        [for (final text in localizationRole.textsIn(input)) text.getter],
        ['homeTitle'],
      );
      expect(localizationRole.localesIn(input), ['en']);
    });

    test(
        'are given with their English text in Info.plist, under the same '
        'roles', () {
      final contributions = LocalizationRole.infoPlistText(
        camera,
        purpose,
        when: {settingsScreenRole},
      );

      expect(contributions, hasLength(2));
      final english = contributions.first as SocketContribution;
      expect(english.socket, AppEntryRole.infoPlist);
      expect(english.entryKey, camera);
      expect(english.entryValue, const PlistString('Scan codes'));
      expect(english.when, {settingsScreenRole});
      final data = contributions.last as RoleData<Object>;
      expect(data.role, same(localizationRole));
      expect(data.when, {settingsScreenRole});
      final value = data.value as TextsData;
      expect(value.texts, isEmpty);
      expect(value.infoPlist, {camera: purpose});
      expect(
        LocalizationRole.infoPlistText(camera, purpose).first.when,
        isEmpty,
      );
    });

    test(
        'are translated into each language of the app but English, where '
        'they have a translation', () {
      final data = [
        plistOf('camera', const {camera: purpose}),
        plistOf('radio', const {
          'NSBluetoothAlwaysUsageDescription': englishOnly,
        }),
      ];

      expect(rendered(data, ['en', 'uk']), {
        camera: const PlistTranslations({'uk': 'Сканувати коди'}),
      });
      expect(rendered(data, ['uk', 'en', 'de']), {
        camera: const PlistTranslations({
          'uk': 'Сканувати коди',
          'de': 'Codes scannen',
        }),
      });
      expect(rendered(data, ['en']), isEmpty);
      // The same text of one key from two owners is one entry.
      expect(
        rendered(
          [
            ...data,
            plistOf('scanner', const {camera: purpose}),
          ],
          ['en', 'uk'],
        ),
        hasLength(1),
      );
    });

    test('of one key from two owners are the same text', () {
      final issues = localizationRole.template.validate(
        inputOf(
          localizationRole,
          data: [
            plistOf('camera', const {camera: purpose}),
            plistOf('scanner', const {camera: purpose}),
            plistOf('photos', const {
              camera: LocalizedText('photos', en: 'Take photos'),
            }),
          ],
        ),
      );

      expect(_messages(issues), [
        equals(
          'The module camera and the module photos give the key '
          'NSCameraUsageDescription of Info.plist texts that differ.',
        ),
      ]);
      expect(issues.single.origin, const ModuleOrigin(ModuleId('photos')));
    });
  });

  group('the rule localization.texts, for the texts of Info.plist', () {
    const camera = 'NSCameraUsageDescription';
    const purpose = LocalizedText(
      'cameraPurpose',
      en: 'Scan codes',
      translations: {'uk': 'Сканувати коди'},
    );

    /// The problems of the module [module], a module that feeds the role
    /// when [feeds] and uses it otherwise, with [contributions].
    List<String> check(
      List<Contribution> contributions, {
      bool feeds = false,
      String module = 'camera',
    }) =>
        _messages(
          localizationRole.checkModule(
            ModuleRuleRequest(
              hook: RoleHookRequest(
                data: [
                  for (final data
                      in contributions.whereType<RoleData<Object>>())
                    data.withOrigin(ModuleOrigin(ModuleId(module))),
                ],
                presentRoles: {localizationRole},
                context: testContext,
              ),
              module: ModuleDescriptor(
                id: ModuleId(module),
                description: module,
                kind: plainKind,
                uses: feeds ? const {} : const {localizationRole},
                feeds: feeds ? const {localizationRole} : const {},
              ),
              contributions: contributions,
            ),
          ),
        );

    test('passes the texts that the helper gives, also of a feeder', () {
      expect(check(LocalizationRole.infoPlistText(camera, purpose)), isEmpty);
      expect(
        check(LocalizationRole.infoPlistText(camera, purpose), feeds: true),
        isEmpty,
      );
    });

    test('reports a key that is no key of Info.plist, and a text with problems',
        () {
      expect(
        check(
          LocalizationRole.infoPlistText(
            '1 camera',
            const LocalizedText('cameraPurpose', en: ''),
          ),
        ),
        [
          equals(
            'The key "1 camera" of a text of Info.plist is not a key of '
            'Info.plist: a letter, then letters, digits, "_", "." or "-".',
          ),
          'The text "cameraPurpose" has no English text.',
        ],
      );
    });

    test('reports a text of Info.plist without its English text there', () {
      final data = localizationRole.data(
        const TextsData([], infoPlist: {camera: purpose}),
      );
      const without = 'The module gives the localization role the text of '
          'the key NSCameraUsageDescription of Info.plist, but not Info.plist '
          'that key with the English text of the text, which iOS shows in '
          'every language without a translation.';

      expect(check([data]), [without]);
      expect(
        check([
          data,
          AppEntryRole.infoPlist.entry(camera, const PlistString('Other')),
        ]),
        [without],
      );
      expect(
        check([
          data,
          AppEntryRole.infoPlist.entry(camera, const PlistBoolean(true)),
        ]),
        [without],
      );
    });

    test('reports a feeder that gives a text for code', () {
      expect(
        check(
          [
            localizationRole.data(const TextsData([_title])),
            ...LocalizationRole.infoPlistText(camera, purpose),
          ],
          feeds: true,
        ),
        [
          equals(
            'The module only feeds the localization role, so no brick of it '
            'reads a text of the app, such as "title": give the role texts of '
            'Info.plist alone, or add the role to the uses of the module.',
          ),
        ],
      );
    });
  });

  group('the rule localization.texts, for the variables of the bricks', () {
    const home = ModuleId('home');
    const texts = TextsData([_title, _openDetails]);

    List<SmfIssue> check(
      List<RoleData<Object>> data,
      Map<String, Object?> vars,
    ) =>
        localizationRole.checkModule(
          ModuleRuleRequest(
            hook: RoleHookRequest(
              data: data,
              presentRoles: {localizationRole},
              context: testContext,
            ),
            module: const ModuleDescriptor(
              id: home,
              description: 'Home',
              kind: plainKind,
              uses: {localizationRole},
              dependsOn: {ModuleId('shared')},
            ),
            contributions: [
              BrickContribution(
                const MasonBundle(
                  name: 'home_screen',
                  description: 'home',
                  version: '0.1.0',
                ),
                vars: vars,
              ),
            ],
          ),
        );

    test('passes the variables of the texts that the module gave the role', () {
      expect(
        check(
          [
            _of('home', texts.texts),
          ],
          localizationRole.varsOf(home, texts),
        ),
        isEmpty,
      );
    });

    test('reports a variable whose text the module did not give the role', () {
      final issues = check(
        [
          _of('home', const [_title]),
        ],
        localizationRole.varsOf(home, texts),
      );

      expect(
        issues.single.message,
        'The variable text_open_details of the brick home_screen reads '
        'context.l10n.homeOpenDetails, but no text of the app has the getter '
        'homeOpenDetails.',
      );
      expect(issues.single.origin, const ModuleOrigin(home));
      expect(issues.single.hint, contains('localizationRole.data(texts)'));
    });

    test(
        'reports a variable whose English text differs from that of the '
        'text, so that the app would read otherwise without the role', () {
      final issues = check(
        [
          _of('home', const [
            LocalizedText('title', en: "The app's start"),
            _openDetails,
          ]),
        ],
        localizationRole.varsOf(home, texts),
      );

      expect(
        issues.single.message,
        "The variable text_title of the brick home_screen is 'Settings' in "
        'an app without the localization role, but the text title of the '
        r"module home is 'The app\'s start' in English.",
      );
      expect(issues.single.origin, const ModuleOrigin(home));
      expect(issues.single.hint, contains('localizationRole.varsOf()'));
    });

    test('compares a variable that reads the text of another module too', () {
      final data = [
        _of('home', const [_title]),
        _of('shared', const [LocalizedText('ok', en: 'OK')]),
      ];
      RoleVar reading(String english) => RoleVar(
            localizationRole,
            present: 'context.l10n.sharedOk',
            absent: english,
          );

      expect(check(data, {'ok': reading("'OK'")}), isEmpty);
      expect(
        check(data, {'ok': reading("'Fine'")}).single.message,
        "The variable ok of the brick home_screen is 'Fine' in an app "
        'without the localization role, but the text ok of the module shared '
        "is 'OK' in English.",
      );
    });

    test('leaves other variables alone', () {
      expect(
        check(
          [
            _of('home', const [_title]),
          ],
          {
            // Plain data, code of another role, and code of this role that
            // reads no text.
            'count': 3,
            'label': "'Home'",
            'zones': RoleVar(
              _themeRole,
              present: 'context.l10n.nothing',
              absent: "'None'",
            ),
            'picker': const RoleVar(
              localizationRole,
              present: Fragment('LanguagePicker()'),
              absent: 'SizedBox()',
            ),
            'upper': const RoleVar(
              localizationRole,
              present: 'context.l10n.homeTitle.toUpperCase()',
              absent: "'SETTINGS'",
            ),
          },
        ),
        isEmpty,
      );
    });
  });

  group('the rule localization.texts, for the texts of the data of a module',
      () {
    const home = ModuleId('home');
    const label = LocalizedText(
      'label',
      en: 'Home',
      translations: {'uk': 'Головна'},
    );
    const icon = Fragment('Icons.home');

    /// The routes of the module, with a destination labelled with each of
    /// [labels].
    RoleData<RoutesData> routes(List<LocalizedText> labels) => routerRole.data(
          RoutesData([
            for (final (index, label) in labels.indexed)
              Route(
                '/tab$index',
                name: 'tab$index',
                screen: ScreenRef(
                  'Tab${index}Screen',
                  import: ImportRef.app('features/home/tab$index.dart'),
                ),
                destination: Destination(label: label, icon: icon),
              ),
            const Route(
              '/plain',
              name: 'plain',
              screen: ScreenRef(
                'PlainScreen',
                import: ImportRef.app('features/home/plain.dart'),
              ),
            ),
          ]),
        );

    /// The issues of the module `home`, which gives the role [texts] and
    /// the other roles [contributions], in an app with the roles [present].
    List<SmfIssue> check(
      List<LocalizedText> texts,
      List<Contribution> contributions, {
      Set<Role> present = const {routerRole},
    }) =>
        localizationRole.checkModule(
          ModuleRuleRequest(
            hook: RoleHookRequest(
              data: [
                if (texts.isNotEmpty) _of('home', texts),
                // The texts of another module are not those of this one.
                _of('feed', const [label]),
              ],
              presentRoles: {localizationRole, ...present},
              context: testContext,
            ),
            module: const ModuleDescriptor(
              id: home,
              description: 'Home',
              kind: plainKind,
              requires: {routerRole},
              uses: {localizationRole},
            ),
            // Every contribution of the module, as the pipeline gives them
            // to the rule: its texts too, which are data without texts of
            // another role.
            contributions: [
              if (texts.isNotEmpty) localizationRole.data(TextsData(texts)),
              ...contributions,
            ],
          ),
        );

    test('the routes of a module have the labels of their destinations', () {
      const other = LocalizedText('other', en: 'Other');

      expect(routes(const [label, other]).value.shownTexts, [label, other]);
      expect(routes(const []).value.shownTexts, isEmpty);
      expect(routes(const [label]).value, isA<DataWithTexts>());
    });

    test(
        'passes the label of a destination that is one of the texts of the '
        'module', () {
      expect(
        check(
          const [_title, label],
          [
            routes(const [label, label]),
          ],
        ),
        isEmpty,
      );
      // The same text, also when it is another object.
      expect(
        check(
          const [label],
          [
            routes([
              LocalizedText(
                'label',
                en: 'Home',
                translations: {'uk': 'Головна'.substring(0)},
              ),
            ]),
          ],
        ),
        isEmpty,
      );
      // Routes without destinations, and data of other roles without texts.
      expect(
        check(
          const [_title],
          [
            routes(const []),
            settingsScreenRole.data(const SettingsScreenRoute('plain')),
          ],
        ),
        isEmpty,
      );
    });

    test(
        'reports the label of a destination that the module did not give '
        'the role, which the app would show in English only', () {
      final issues = check(
        const [_title],
        [
          // Twice in the routes, and reported once.
          routes(const [label, label]),
        ],
      );

      expect(
        issues.single.message,
        'The module gives the router role the text "label" in its data, '
        'but not the localization role, so the app would show it in '
        'English in every language.',
      );
      expect(
        issues.single.hint,
        'Give the role the text among the texts of the module: '
        'localizationRole.data(TextsData([...])).',
      );
      expect(issues.single.origin, const ModuleOrigin(home));
      // A module that gives the role no text at all, too.
      expect(
        check(const [], [
          routes(const [label]),
        ]),
        hasLength(1),
      );
    });

    test(
        'reports a label that differs from the text of its name that the '
        'module gave the role', () {
      String differs(String other) =>
          'The module gives the router role the text "label" in its data, '
          'and the localization role a text of that name that differs from '
          "it: 'Home', uk: 'Головна' and $other.";

      for (final (given, shown) in const [
        (LocalizedText('label', en: 'Start'), "'Start'"),
        (LocalizedText('label', en: 'Home'), "'Home'"),
        (
          LocalizedText('label', en: 'Home', translations: {'uk': 'Дім'}),
          "'Home', uk: 'Дім'",
        ),
        (
          LocalizedText('label', en: 'Home', translations: {'de': 'Start'}),
          "'Home', de: 'Start'",
        ),
        (
          LocalizedText(
            'label',
            en: 'Home',
            translations: {'uk': 'Головна', 'de': 'Start'},
          ),
          "'Home', uk: 'Головна', de: 'Start'",
        ),
      ]) {
        final issue = check(
          [given],
          [
            routes(const [label]),
          ],
        ).single;

        expect(issue.message, differs(shown));
        expect(
          issue.hint,
          'Give both roles the same text, such as one constant.',
        );
        expect(issue.origin, const ModuleOrigin(home));
      }
    });

    test(
        'reports two labels of one name that differ, of which the app would '
        'show one for both', () {
      const cart = LocalizedText(
        'label',
        en: 'Cart',
        translations: {'uk': 'Кошик'},
      );
      String differ(int count, String texts) =>
          'The module gives the router role $count texts named "label" in '
          'its data that differ: $texts. The app reads a text of a module by '
          'its name, so it would show the same text for each of them.';
      const first = "'Home', uk: 'Головна'";
      const second = "'Cart', uk: 'Кошик'";

      // The module gave the role the first of them, and the app would show
      // it for the second too. A text that the data has twice counts once.
      final issue = check(
        const [label],
        [
          routes(const [label, cart, label]),
        ],
      ).single;
      expect(issue.message, differ(2, '$first; $second'));
      expect(
        issue.hint,
        'Give each of these texts a name of its own, and the localization '
        'role each of them among the texts of the module.',
      );
      expect(issue.origin, const ModuleOrigin(home));

      // In the order of the data, whichever of them the module gave the
      // role, if any, and across the data that the module gives the role.
      expect(
        check(
          const [cart],
          [
            routes(const [cart]),
            routes(const [label, LocalizedText('label', en: 'Start')]),
          ],
        ).single.message,
        differ(3, "$second; $first; 'Start'"),
      );
      expect(
        check(
          const [_title],
          [
            routes(const [label, cart]),
          ],
        ).single.message,
        differ(2, '$first; $second'),
      );
    });

    test(
        'compares the texts of the data of each role on their own: a text '
        'of a name that the data of two roles have is one of each', () {
      final shelf = TestRole<_Shown>('shelf');
      const other = LocalizedText('label', en: 'Shelf');

      // The label of the routes is the text that the module gave the role,
      // and the text of that name of the other role is not.
      expect(
        check(
          const [label],
          [
            routes(const [label]),
            shelf.data(const _Shown([other, other])),
          ],
          present: {routerRole, shelf},
        ).single.message,
        'The module gives the shelf role the text "label" in its data, and '
        'the localization role a text of that name that differs from it: '
        "'Shelf' and 'Home', uk: 'Головна'.",
      );
    });

    test(
        'leaves the data of a role that the app lacks alone, which the rule '
        'does not get', () {
      // The request has every contribution of the module; the rule gets
      // those that apply.
      expect(
        check(
          const [_title],
          [
            routes(const [label]),
          ],
          present: const {},
        ),
        isEmpty,
      );
    });
  });

  group('the template checks the texts of all owners', () {
    List<String> validate(List<RoleData<Object>> data) => [
          for (final issue in localizationRole.template
              .validate(inputOf(localizationRole, data: data)))
            '${issue.origin}: ${issue.message} ${issue.hint ?? ''}'.trim(),
        ];

    test('passes texts whose getters differ', () {
      expect(
        validate([
          _of('home', const [_title]),
          _of('feed', const [_title]),
          _ofTemplate(_themeRole, const [_title]),
        ]),
        isEmpty,
      );
    });

    test('reports the problems of the texts of a template of a role', () {
      final issues = validate([
        // The rule localization.texts reports those of a module.
        _of('home', const [LocalizedText('Title', en: '')]),
        _ofTemplate(_themeRole, const [
          LocalizedText('Mode', en: 'Theme'),
          LocalizedText('dark', en: 'Dark'),
          LocalizedText('dark', en: 'Dark'),
        ]),
      ]);

      expect(issues, hasLength(2));
      expect(
        issues.first,
        'role:app_theme: The text "Mode" needs a name that is a '
        'lowerCamelCase identifier, such as title.',
      );
      expect(issues.last, 'role:app_theme: Two texts are named "dark".');
    });

    test('names a text without a name after its owner alone', () {
      final data = [
        _of('home', const [LocalizedText('', en: 'Home')]),
      ];

      // The rule localization.texts tells the module of the name.
      expect(validate(data), isEmpty);
      expect(
        localizationRole
            .textsIn(inputOf(localizationRole, data: data))
            .single
            .getter,
        'home',
      );
    });

    test('reports two owners whose texts need one getter', () {
      final issues = validate([
        _of('home_screen', const [_title]),
        _of('home', const [LocalizedText('screenTitle', en: 'Home')]),
        _ofTemplate(
          TestRole<NoDsl>('home', uses: {localizationRole}),
          const [LocalizedText('screenTitle', en: 'Home')],
        ),
      ]);

      expect(issues, hasLength(2));
      expect(
        issues.first,
        'home: The text screenTitle of the module home and the text title of '
        'the module home_screen both need the getter homeScreenTitle. Rename '
        'one of the texts.',
      );
      expect(
        issues.last,
        'role:home: The text screenTitle of the template of the home role '
        'and the text title of the module home_screen both need the getter '
        'homeScreenTitle. Rename one of the texts.',
      );
    });

    test('reports a text whose getter is a member of every object', () {
      String reserved(String owner, String name, String getter) =>
          '$owner: The text $name of the module $owner would be read as '
          'context.l10n.$getter, which no getter of a text can be named. '
          'Rename the text.';

      expect(
        validate([
          _of('hash', const [LocalizedText('code', en: 'Code')]),
          _of('runtime', const [LocalizedText('type', en: 'Type')]),
          _of('to', const [LocalizedText('string', en: 'Text')]),
          _of('no', const [LocalizedText('suchMethod', en: 'None')]),
        ]),
        [
          reserved('hash', 'code', 'hashCode'),
          reserved('runtime', 'type', 'runtimeType'),
          reserved('to', 'string', 'toString'),
          reserved('no', 'suchMethod', 'noSuchMethod'),
        ],
      );
    });
  });

  group('the rule localization.text_access', () {
    const home = ModuleDescriptor(
      id: ModuleId('home'),
      description: 'Home',
      kind: plainKind,
      dependsOn: {ModuleId('shared')},
      uses: {localizationRole},
    );
    const shared = ModuleDescriptor(
      id: ModuleId('shared'),
      description: 'Shared',
      kind: plainKind,
      uses: {localizationRole},
    );
    const feed = ModuleDescriptor(
      id: ModuleId('feed'),
      description: 'Feed',
      kind: plainKind,
      requires: {localizationRole},
    );
    // A module without the role among its roles.
    const plain = ModuleDescriptor(
      id: ModuleId('plain'),
      description: 'Plain',
      kind: plainKind,
    );
    const provider = ModuleDescriptor(
      id: ModuleId('texts'),
      description: 'Texts',
      kind: plainKind,
      providers: [RoleProvider.plain(localizationRole)],
    );
    // A provider of another role, which uses the localization role.
    final settings = ModuleDescriptor(
      id: const ModuleId('settings'),
      description: 'Settings',
      kind: plainKind,
      providers: [RoleProvider.plain(_themeRole)],
    );
    // A provider of that role that lists the localization role itself,
    // for texts of its own.
    final tabs = ModuleDescriptor(
      id: const ModuleId('tabs'),
      description: 'Tabs',
      kind: plainKind,
      providers: [RoleProvider.plain(_themeRole)],
      uses: const {localizationRole},
    );
    final data = [
      _of('home', const [_title]),
      _of('shared', const [LocalizedText('ok', en: 'OK')]),
      _of('feed', const [LocalizedText('empty', en: 'Nothing here')]),
      _ofTemplate(_themeRole, const [LocalizedText('mode', en: 'Theme')]),
    ];

    /// The issues of an app whose file at `lib/file.dart`, generated by
    /// [owner], has [accesses] and [invocations]. The app also has the
    /// roles [present], and [more] data.
    List<SmfIssue> check(
      ContributionOrigin? owner, {
      List<IndexedMemberAccess> accesses = const [],
      List<IndexedInvocation> invocations = const [],
      List<RoleData<Object>> more = const [],
      Set<Role> present = const {},
    }) =>
        localizationRole.checkStructure(
          StructuralRuleRequest(
            hook: RoleHookRequest(
              data: [...data, ...more],
              presentRoles: {localizationRole, ...present},
              context: testContext,
            ),
            files: {
              'lib/file.dart': DartFileIndex(
                path: 'lib/file.dart',
                memberAccesses: accesses,
                invocations: invocations,
              ),
            },
            // The provider renders every text, as the other rule of the
            // role asks.
            texts: const {
              LocalizationRole.textsFile:
                  'homeTitle sharedOk feedEmpty appThemeMode boardHeading '
                      'homeOther feedTitle',
            },
            owners: {
              if (owner != null) 'lib/file.dart': owner,
              LocalizationRole.textsFile: const ModuleOrigin(ModuleId('texts')),
            },
            modules: [home, shared, feed, plain, provider, settings, tabs],
          ),
        );

    const ofHome = ModuleOrigin(ModuleId('home'));

    test('has the id, and a description that says what it does not see', () {
      final rule = localizationRole.structuralRules.first;

      expect(rule.id, 'localization.text_access');
      expect(
        rule.description,
        allOf(
          contains('context.l10n or from a variable called l10n'),
          contains('no text that it reads through another expression'),
        ),
      );
    });

    test('lets a module read its texts and those of its dependencies', () {
      expect(
        check(
          ofHome,
          accesses: const [
            IndexedMemberAccess('context.l10n', 'homeTitle'),
            IndexedMemberAccess('l10n', 'homeTitle'),
            IndexedMemberAccess('widget.context.l10n', 'sharedOk'),
            // Not the texts of the app.
            IndexedMemberAccess('context', 'l10n'),
            IndexedMemberAccess('context.nav', 'feed'),
            IndexedMemberAccess('al10n', 'feedEmpty'),
          ],
          invocations: const [
            IndexedInvocation('toUpperCase', target: 'context.l10n.homeTitle'),
            IndexedInvocation('of', target: 'Localizations'),
            IndexedInvocation('build'),
          ],
        ),
        isEmpty,
      );
    });

    test('lets the variant of a module read the texts of the module', () {
      expect(
        check(
          const ModuleOrigin(ModuleId('home'), variant: ModuleId('bloc')),
          accesses: const [IndexedMemberAccess('context.l10n', 'homeTitle')],
        ),
        isEmpty,
      );
    });

    test('reports a getter that no text of the app has', () {
      final issue = check(
        ofHome,
        accesses: const [IndexedMemberAccess('context.l10n', 'homeTitel')],
      ).single;

      expect(
        issue.message,
        'lib/file.dart reads context.l10n.homeTitel, but no text of the app '
        'has the getter homeTitel.',
      );
      expect(issue.origin, ofHome);
      expect(issue.path, 'lib/file.dart');
      expect(issue.hint, contains('settingsTitle'));
    });

    test('reports a module that reads the texts of another module', () {
      final issues = check(
        ofHome,
        accesses: const [
          IndexedMemberAccess('context.l10n', 'feedEmpty'),
          IndexedMemberAccess('l10n', 'appThemeMode'),
        ],
      );

      expect(issues, hasLength(2));
      expect(
        issues.first.message,
        'lib/file.dart reads context.l10n.feedEmpty, the text empty of the '
        'module feed, but the module home may only read its own texts and '
        'those of the modules it depends on.',
      );
      expect(
        issues.last.message,
        'lib/file.dart reads l10n.appThemeMode, the text mode of the template '
        'of the app_theme role, but the module home may only read its own '
        'texts and those of the modules it depends on.',
      );
      expect(issues.first.origin, ofHome);
      expect(issues.first.path, 'lib/file.dart');
      expect(issues.first.hint, 'Give the role a text of your own.');
    });

    group('for the template of a role that requires or uses the role', () {
      // Roles whose data has texts, and a role whose template shows the
      // texts of its own data and of the data of the first: it requires
      // that role, and uses one that the app lacks.
      final shelf = TestRole<_Shown>('shelf');
      final crate = TestRole<_Shown>('crate');
      final absent = TestRole<_Shown>('absent');
      final board = TestRole<_Shown>(
        'board',
        requires: {shelf},
        uses: {localizationRole, absent},
      );
      final ofBoard = RoleTemplateOrigin(board);
      const ok = LocalizedText('ok', en: 'OK');
      const empty = LocalizedText('empty', en: 'Nothing here');
      final heading = _ofTemplate(
        board,
        const [LocalizedText('heading', en: 'Board')],
      );
      String refused(String getter, String text) =>
          'lib/file.dart reads context.l10n.$getter, the $text, but the '
          'template of the board role may only read its own texts and those '
          'that the modules give its role in their data.';

      test(
          'lets it read its own texts, and the texts of a module that are '
          'in the data of its role or of a role that it requires or uses', () {
        expect(
          check(
            ofBoard,
            accesses: const [
              IndexedMemberAccess('context.l10n', 'boardHeading'),
              // Such as the label of a destination, a text of a module
              // that the layout role shows.
              IndexedMemberAccess('context.l10n', 'homeTitle'),
              IndexedMemberAccess('context.l10n', 'feedEmpty'),
            ],
            more: [
              heading,
              dataOf(shelf, const _Shown([_title])),
              dataOf(board, const _Shown([empty]), module: 'feed'),
            ],
            present: {shelf, board},
          ),
          isEmpty,
        );
      });

      test('reports a text of a module that is in no such data', () {
        final issues = check(
          ofBoard,
          accesses: const [
            IndexedMemberAccess('context.l10n', 'homeTitle'),
            IndexedMemberAccess('context.l10n', 'homeOther'),
            IndexedMemberAccess('context.l10n', 'feedTitle'),
            IndexedMemberAccess('context.l10n', 'feedEmpty'),
            IndexedMemberAccess('context.l10n', 'sharedOk'),
            IndexedMemberAccess('context.l10n', 'appThemeMode'),
          ],
          more: [
            heading,
            _of('home', const [LocalizedText('other', en: 'Other')]),
            _of('feed', const [LocalizedText('title', en: 'Feed')]),
            // The title of home, and no other text of home or of that name.
            dataOf(shelf, const _Shown([_title])),
            // Data of a role that the role of the template does not see,
            // and of one that the app lacks.
            dataOf(crate, const _Shown([empty]), module: 'feed'),
            dataOf(absent, const _Shown([ok]), module: 'shared'),
          ],
          present: {shelf, board, crate},
        );

        expect(_messages(issues), [
          refused('homeOther', 'text other of the module home'),
          refused('feedTitle', 'text title of the module feed'),
          refused('feedEmpty', 'text empty of the module feed'),
          refused('sharedOk', 'text ok of the module shared'),
          refused(
            'appThemeMode',
            'text mode of the template of the app_theme role',
          ),
        ]);
        expect(issues.first.origin, ofBoard);
        expect(issues.first.path, 'lib/file.dart');
        expect(
          issues.first.hint,
          'Give the role a text of your own. A text of a module comes with '
          'the data that the module gives your role, a DataWithTexts, and '
          'the code that reads it from LocalizationRole.expressionOf().',
        );
      });

      test('reports a text of a module when no data has texts', () {
        // The role of the template gets no data at all.
        final ofTheme = RoleTemplateOrigin(_themeRole);

        expect(
          check(
            ofTheme,
            accesses: const [
              IndexedMemberAccess('context.l10n', 'appThemeMode'),
            ],
            present: {_themeRole},
          ),
          isEmpty,
        );
        expect(
          check(
            ofTheme,
            accesses: const [IndexedMemberAccess('context.l10n', 'homeTitle')],
            present: {_themeRole},
          ).single.message,
          'lib/file.dart reads context.l10n.homeTitle, the text title of the '
          'module home, but the template of the app_theme role may only read '
          'its own texts and those that the modules give its role in their '
          'data.',
        );
      });

      test('reports a getter that no text of the app has', () {
        final issue = check(
          ofBoard,
          accesses: const [IndexedMemberAccess('context.l10n', 'homeLabel')],
          more: [
            dataOf(shelf, const _Shown([LocalizedText('label', en: 'Home')])),
          ],
          present: {shelf, board},
        ).single;

        // The module gave the role of the template the text, but not the
        // localization role, so the app has no such text.
        expect(
          issue.message,
          'lib/file.dart reads context.l10n.homeLabel, but no text of the '
          'app has the getter homeLabel.',
        );
        expect(issue.origin, ofBoard);
      });
    });

    test(
        'tells a provider of a role that reads a text of a module that the '
        'template of its role reads the texts of the data of the role', () {
      const ofTabs = ModuleOrigin(ModuleId('tabs'));
      final issue = check(
        ofTabs,
        accesses: const [IndexedMemberAccess('context.l10n', 'homeTitle')],
      ).single;

      expect(
        issue.message,
        'lib/file.dart reads context.l10n.homeTitle, the text title of the '
        'module home, but the module tabs may only read its own texts and '
        'those of the modules it depends on.',
      );
      expect(
        issue.hint,
        'Give the role a text of your own. A text that a module gives the '
        'app_theme role in its data is read by the template of that role, '
        'and a provider of the role shows it through what the template '
        'generates.',
      );
      expect(issue.origin, ofTabs);
    });

    test('lets the pipeline, which has no texts, read none', () {
      expect(
        check(
          const PipelineOrigin(),
          accesses: const [IndexedMemberAccess('context.l10n', 'homeTitle')],
        ).single.message,
        'lib/file.dart reads context.l10n.homeTitle, the text title of the '
        'module home, but the pipeline may only read its own texts.',
      );
    });

    test('reports a call on the texts, which are getters', () {
      final issues = check(
        ofHome,
        invocations: const [
          IndexedInvocation('homeTitle', target: 'context.l10n'),
          IndexedInvocation('toString', target: 'l10n'),
        ],
      );

      expect(issues, hasLength(2));
      expect(
        issues.first.message,
        'lib/file.dart calls context.l10n.homeTitle(), but the texts of the '
        'app are getters, each named by the role.',
      );
      expect(
        issues.last.message,
        'lib/file.dart calls l10n.toString(), but the texts of the app are '
        'getters, each named by the role.',
      );
      expect(issues.first.origin, ofHome);
      expect(issues.first.path, 'lib/file.dart');
      expect(issues.first.hint, isNotEmpty);
    });

    test('leaves the provider, which renders every text, alone', () {
      expect(
        check(
          const ModuleOrigin(ModuleId('texts')),
          accesses: const [
            IndexedMemberAccess('l10n', 'feedEmpty'),
            IndexedMemberAccess('l10n', 'delegate'),
          ],
          invocations: const [IndexedInvocation('load', target: 'l10n')],
        ),
        isEmpty,
      );
    });

    test('leaves a file that no one of the app generated alone', () {
      expect(
        check(
          null,
          accesses: const [IndexedMemberAccess('context.l10n', 'feedEmpty')],
        ),
        isEmpty,
      );
    });

    test(
        'leaves a module without the role among its roles alone, whose '
        'variable called l10n is something else', () {
      for (final module in ['plain', 'gone']) {
        expect(
          check(
            ModuleOrigin(ModuleId(module)),
            accesses: const [
              IndexedMemberAccess('l10n', 'name'),
              IndexedMemberAccess('context.l10n', 'homeTitle'),
            ],
            invocations: const [IndexedInvocation('load', target: 'l10n')],
          ),
          isEmpty,
          reason: module,
        );
      }
    });

    test(
        'leaves the template of a role alone that neither requires nor uses '
        'the role', () {
      expect(
        check(
          const RoleTemplateOrigin(diRole),
          accesses: const [IndexedMemberAccess('l10n', 'name')],
        ),
        isEmpty,
      );
      // The template of the role itself reads its own texts only: the data
      // of the role are the texts, so no module gives it one to show.
      expect(
        check(
          const RoleTemplateOrigin(localizationRole),
          accesses: const [IndexedMemberAccess('context.l10n', 'homeTitle')],
        ).single.message,
        'lib/file.dart reads context.l10n.homeTitle, the text title of the '
        'module home, but the template of the localization role may only '
        'read its own texts.',
      );
    });

    test(
        'checks a module that provides another role, as it does any module '
        'with the role among its roles', () {
      expect(
        check(
          const ModuleOrigin(ModuleId('settings')),
          accesses: const [IndexedMemberAccess('context.l10n', 'homeTitle')],
        ).single.message,
        'lib/file.dart reads context.l10n.homeTitle, the text title of the '
        'module home, but the module settings may only read its own texts '
        'and those of the modules it depends on.',
      );
      // The module that requires the role is checked too.
      expect(
        check(
          const ModuleOrigin(ModuleId('feed')),
          accesses: const [IndexedMemberAccess('context.l10n', 'homeTitle')],
        ),
        hasLength(1),
      );
    });
  });

  group('the rule localization.texts_rendered', () {
    const provider = ModuleDescriptor(
      id: ModuleId('texts'),
      description: 'Texts',
      kind: plainKind,
      providers: [RoleProvider.plain(localizationRole)],
    );
    const home = ModuleDescriptor(
      id: ModuleId('home'),
      description: 'Home',
      kind: plainKind,
      uses: {localizationRole},
    );
    const ofProvider = ModuleOrigin(ModuleId('texts'));
    const ofHome = ModuleOrigin(ModuleId('home'));
    final data = [
      _of('home', const [_title, _openDetails]),
      _ofTemplate(_themeRole, const [LocalizedText('mode', en: 'Theme')]),
    ];

    /// The issues of an app with the text files [texts], by path, each
    /// generated by its owner among [owners].
    List<SmfIssue> check(
      Map<String, String> texts,
      Map<String, ContributionOrigin> owners, {
      List<ModuleDescriptor> modules = const [provider, home],
    }) =>
        localizationRole.checkStructure(
          StructuralRuleRequest(
            hook: RoleHookRequest(
              data: data,
              presentRoles: {localizationRole},
              context: testContext,
            ),
            files: const {},
            texts: texts,
            owners: owners,
            modules: modules,
          ),
        );

    test('has the id and a description', () {
      final rule = localizationRole.structuralRules.last;

      expect(rule.id, 'localization.texts_rendered');
      expect(rule.description, isNotEmpty);
      expect(localizationRole.structuralRules, hasLength(2));
    });

    test(
        'passes a provider whose files name the getter of every text, as '
        'the key of a file of translations or as a getter in code', () {
      expect(
        check(
          {
            'lib/l10n/app_en.arb': '{"homeTitle": "Settings", '
                '"appThemeMode": "Theme"}',
            LocalizationRole.textsFile: "String get homeOpenDetails => 'Open';",
          },
          {
            'lib/l10n/app_en.arb': ofProvider,
            LocalizationRole.textsFile: ofProvider,
          },
        ),
        isEmpty,
      );
    });

    test('reports each text that no file of the provider names', () {
      final issues = check(
        {
          // The getter is a part of a longer name, and a name of the text
          // of another owner.
          LocalizationRole.textsFile: 'String get homeTitleLong => "";\n'
              r'String get $homeOpenDetails => "";'
              '\nObject get l10n => const Object();',
          // A file of a module names the getters too.
          'lib/home.dart': 'context.l10n.homeTitle context.l10n.appThemeMode',
        },
        {LocalizationRole.textsFile: ofProvider, 'lib/home.dart': ofHome},
      );

      expect(issues, hasLength(3));
      expect(
        issues[0].message,
        'The provider of the localization role does not render the text '
        'title of the module home: none of its files names the getter '
        'homeTitle.',
      );
      expect(
        issues[1].message,
        'The provider of the localization role does not render the text '
        'openDetails of the module home: none of its files names the getter '
        'homeOpenDetails.',
      );
      expect(
        issues[2].message,
        'The provider of the localization role does not render the text '
        'mode of the template of the app_theme role: none of its files names '
        'the getter appThemeMode.',
      );
      expect(issues.first.origin, ofHome);
      expect(issues.last.origin, RoleTemplateOrigin(_themeRole));
      expect(issues.first.path, LocalizationRole.textsFile);
      expect(issues.first.hint, contains('LocalizationRole.textsIn()'));
    });

    test('has nothing to check without the descriptor of a provider', () {
      expect(check(const {}, const {}, modules: const [home]), isEmpty);
    });
  });

  group('the template', () {
    final data = [
      _of('home', const [_title, _openDetails]),
    ];
    const appLocale = ImportRef.app('core/l10n/app_locale.dart');

    /// The contributions of the template.
    List<Contribution> contributions() =>
        localizationRole.template.contribute(testContext);

    test(
        'gives the state manager the language that the user chose, through '
        'a function of the file of the choice, in every app', () {
      final data = contributions().whereType<RoleData<Object>>().where(
            (data) => data.role == stateManagementRole,
          );

      expect(data.single.value, LocalizationRole.localeState);
      expect(data.single.when, isEmpty);
      expect(localizationRole.feeds, {stateManagementRole});
      const state = LocalizationRole.localeState;
      expect(state.name, 'localizationLocale');
      expect(state.listenable.name, 'localizationLocaleListenable');
      expect(
        state.listenable.import,
        const ImportRef.app('core/l10n/app_locale.dart'),
      );
      expect(
        state.type,
        const TypeRef(
          'Locale',
          import: ImportRef('package:flutter/widgets.dart'),
        ),
      );
      // The app follows the device while the user chose none.
      expect(state.nullable, isTrue);
      expect(state.listenableType, 'ValueListenable<Locale?>');
      expect(state.description, contains('`appLocale.choose()`'));
      expect(state.problems(), isEmpty);
    });

    test('gives the root its language, its languages and the delegates', () {
      final sockets = contributions().whereType<SocketContribution>().toList();
      const flutterLocalizations = ImportRef(
        'package:flutter_localizations/flutter_localizations.dart',
        prefix: 'flutter_localizations',
      );
      // Flutter 3.50 deprecates the localizations of Material and
      // Cupertino, which the root of the app keeps, and their delegates
      // start with an ignore of the deprecation, on a line of its own.
      String delegateOf(String kind) => [
            if (kind != 'Widgets') '// ignore: deprecated_member_use\n',
            'flutter_localizations.Global${kind}Localizations.delegate',
          ].join();

      final wrapper = sockets
          .singleWhere((socket) => socket.socket == AppEntryRole.rootWrappers)
          .fragment!;
      expect(wrapper.code, 'AppLocaleScope(notifier: appLocale, child: ');
      expect(wrapper.closing, ')');
      expect(wrapper.imports, [appLocale]);

      final args = [
        for (final socket in sockets)
          if (socket.socket == AppEntryRole.appArgs) socket,
      ];
      expect(
        [for (final arg in args) '${arg.argName}: ${arg.fragment!.code}'],
        [
          'locale: AppLocaleScope.of(context)',
          'supportedLocales: ...appLocales',
          for (final kind in const ['Material', 'Widgets', 'Cupertino'])
            'localizationsDelegates: ${delegateOf(kind)}',
        ],
      );
      expect(
        [for (final arg in args) arg.fragment!.imports.single],
        [
          appLocale,
          appLocale,
          flutterLocalizations,
          flutterLocalizations,
          flutterLocalizations,
        ],
      );
      // The wrapper, the arguments of the root, the restorer, the note for
      // coding agents and the one of the setting of the language.
      expect(sockets, hasLength(9));

      final package = contributions().whereType<PubspecDependency>().single;
      expect(package.package, 'flutter_localizations');
      expect(package.source, PubspecSource.sdk);
      expect(package.sdk, 'flutter');
      expect(package.dev, isFalse);
    });

    test(
        'gives the root delegates that no other library of the root makes '
        'ambiguous, such as package:material_ui, which dart fix of Flutter '
        "3.50 imports in place of Flutter's material library", () async {
      final delegates = [
        for (final socket in contributions().whereType<SocketContribution>())
          if (socket.argName == 'localizationsDelegates') socket.fragment!,
      ];
      final appName = testContext.appName;
      final imports = ImportRef.merge(
        [
          for (final delegate in delegates) ...delegate.imports,
          const ImportRef('package:material_ui/material_ui.dart'),
          const ImportRef('package:cupertino_ui/cupertino_ui.dart'),
        ],
        appName: appName,
      );
      // Flutter's localizations, and the libraries that Flutter 3.50 gives
      // the same names, each with classes of its own.
      String library(List<String> classes, {String? widget}) => [
            for (final name in classes)
              '''
class $name {
  static const Object delegate = $name._();
  const $name._();
}
''',
            if (widget != null) 'const Object $widget = Object();\n',
          ].join('\n');
      final app = DartFiles.write(
        {
          'lib/app.dart': [
            for (final import in imports) import.toDirective(appName),
            '',
            // The root uses the two libraries for its widgets.
            'const widgets = <Object>[materialApp, cupertinoApp];',
            'final delegates = <Object>[',
            for (final delegate in delegates) '  ${delegate.code},',
            '];',
            '',
          ].join('\n'),
        },
        packages: {
          'flutter_localizations': library(const [
            'GlobalMaterialLocalizations',
            'GlobalWidgetsLocalizations',
            'GlobalCupertinoLocalizations',
          ]),
          'material_ui': library(
            const ['GlobalMaterialLocalizations'],
            widget: 'materialApp',
          ),
          'cupertino_ui': library(
            const ['GlobalCupertinoLocalizations'],
            widget: 'cupertinoApp',
          ),
        },
      );
      addTearDown(app.delete);

      expect(
        await app.analysisProblems(),
        isEmpty,
        reason: 'An app on Flutter 3.50 that smf create ran the whole dart '
            'fix in has both libraries in its root, and the delegates must '
            'still compile there.',
      );
    });

    test(
        'alone gives the root its languages: a module that gives it a '
        'language of its own conflicts with the role', () {
      const slovak = ModuleOrigin(ModuleId('slovak'));
      const template = RoleTemplateOrigin(localizationRole);
      final ofRole = contributions()
          .whereType<SocketContribution>()
          .singleWhere((socket) => socket.argName == 'supportedLocales')
          .withOrigin(template);
      final ofModule = const SocketContribution.arg(
        AppEntryRole.appArgs,
        'supportedLocales',
        Fragment("Locale('sk')"),
      ).withOrigin(slovak);

      expect(
        AppEntryRole.appArgs.render([ofRole]),
        {AppEntryRole.appArgs.tag: 'supportedLocales: [\n...appLocales,\n],'},
      );
      // The module contributes before the template of the role, and is
      // the one that the conflict is reported to.
      expect(
        () => AppEntryRole.appArgs.render([ofModule, ofRole]),
        throwsA(
          isA<MergeConflict>()
              .having((conflict) => conflict.key, 'key', 'supportedLocales')
              .having((c) => c.existing, 'existing', '...appLocales')
              .having((c) => c.incoming, 'incoming', "Locale('sk')")
              .having(
                (conflict) => conflict.reason,
                'reason',
                'the argument takes the items of one contributor',
              )
              .having((c) => c.existingOrigin, 'existing origin', template)
              .having((c) => c.incomingOrigin, 'incoming origin', slovak),
        ),
      );
    });

    test('gives the preferences the restorer of the language', () {
      final restorer = contributions()
          .whereType<SocketContribution>()
          .singleWhere((socket) => socket.socket == PreferencesRole.restorers);

      expect(restorer.fragment!.code, 'restoreAppLocale');
      expect(restorer.fragment!.imports, [appLocale]);
      // The role requires the preferences, so every app with it has them.
      expect(restorer.when, isEmpty);
      expect(LocalizationRole.localeKey, 'localization.locale');
    });

    test(
        'gives an app with a settings screen the setting of the language '
        'and its texts, in English and in Ukrainian', () {
      final all = contributions();
      final bricks = all.whereType<BrickContribution>().toList();
      final entry = all
          .whereType<RoleData<Object>>()
          .singleWhere((data) => identical(data.role, settingsScreenRole));
      final texts = all
          .whereType<RoleData<Object>>()
          .singleWhere((data) => identical(data.role, localizationRole));

      expect(
        [for (final brick in bricks) brick.bundle.name],
        ['localization_role', 'localization_role_settings'],
      );
      expect(bricks.first.when, isEmpty);
      expect(bricks.last.when, {settingsScreenRole});
      expect(
        templatesOf(bricks.last.bundle).keys,
        [LocalizationRole.languageSettingFile],
      );

      final setting = entry.value as SettingsEntry;
      expect(setting.widget.name, 'LanguageSetting');
      expect(setting.file, LocalizationRole.languageSettingFile);
      expect(setting.problems(), isEmpty);
      // The data of a role applies only in an app with the role.
      expect(entry.when, isEmpty);

      // An app without a settings screen shows none of the texts, so it
      // does not get them.
      expect(texts.when, {settingsScreenRole});
      final own = (texts.value as TextsData).texts;
      expect(own, [
        LocalizationRole.languageSettingTitle,
        LocalizationRole.languageOfDevice,
      ]);
      expect(
        [
          for (final text in own)
            '${text.name}: ${text.en} / ${text.textIn('uk')}',
        ],
        ['language: Language / Мова', 'system: System / Як у системі'],
      );
      for (final text in own) {
        expect(text.problems(), isEmpty, reason: text.name);
        expect(text.languages, ['en', 'uk'], reason: text.name);
      }
    });

    group('in an app without a settings screen', () {
      late String code;
      late CompilationUnit unit;

      setUpAll(() async {
        final rendered = await renderTemplate(
          localizationRole,
          data: data,
          present: {preferencesRole},
          choice: const LocalizationChoice(['uk', 'en']),
        );
        expect(rendered.files.keys, [LocalizationRole.appLocaleFile]);
        code = rendered.files[LocalizationRole.appLocaleFile]!;
        expectParses(code);
        unit = parseString(content: code).unit;
      });

      test('generates the languages of the app and the key of the choice', () {
        final variables = {
          for (final declaration
              in unit.declarations.whereType<TopLevelVariableDeclaration>())
            for (final variable in declaration.variables.variables)
              variable.name.lexeme: (
                keyword: declaration.variables.keyword?.lexeme,
                value: variable.initializer!.toSource(),
              ),
        };

        expect(variables, {
          'appLocales': (
            keyword: 'const',
            value: "<Locale>[Locale('uk'), Locale('en')]",
          ),
          // The key is a constant of the role, which the file keeps to
          // itself.
          '_key': (
            keyword: 'const',
            value: "'${LocalizationRole.localeKey}'",
          ),
          'appLocale': (keyword: 'final', value: 'AppLocaleController._()'),
        });
      });

      test(
          'lets other code read the choice and choose, but not create a '
          'choice of its own', () {
        final controller = unit.declarations
            .whereType<ClassDeclaration>()
            .singleWhere(
              (declaration) =>
                  declaration.namePart.typeName.lexeme == 'AppLocaleController',
            );
        final members = controller.body.members;

        expect(
          [
            for (final constructor
                in members.whereType<ConstructorDeclaration>())
              constructor.name?.lexeme,
          ],
          ['_'],
        );
        expect(
          [
            for (final member in members.whereType<MethodDeclaration>())
              if (!member.name.lexeme.startsWith('_'))
                '${member.isGetter ? 'get ' : ''}${member.name.lexeme}',
          ],
          ['get value', 'choose'],
        );
        // No field of its own is public: the choice changes through
        // choose() alone.
        expect(
          [
            for (final field in members.whereType<FieldDeclaration>())
              for (final variable in field.fields.variables)
                if (!variable.name.lexeme.startsWith('_')) variable.name.lexeme,
          ],
          isEmpty,
        );
      });

      test(
          'generates the choice, its scope, its restorer and the function '
          'through which the state manager follows it', () {
        final classes = {
          for (final declaration
              in unit.declarations.whereType<ClassDeclaration>())
            declaration.namePart.typeName.lexeme: declaration,
        };
        final functions = {
          for (final function
              in unit.declarations.whereType<FunctionDeclaration>())
            if (!function.name.lexeme.startsWith('_'))
              function.name.lexeme: function,
        };
        final restorer = functions['restoreAppLocale']!;

        expect(classes.keys, ['AppLocaleController', 'AppLocaleScope']);
        expect(
          functions.keys,
          ['localizationLocaleListenable', 'restoreAppLocale'],
        );
        expect(
          classes['AppLocaleScope']!.extendsClause!.superclass.toSource(),
          'InheritedNotifier<AppLocaleController>',
        );
        // The root listens to the choice, and so may the state manager.
        expect(
          classes['AppLocaleController']!.extendsClause!.superclass.toSource(),
          'ChangeNotifier',
        );
        expect(
          [
            for (final type
                in classes['AppLocaleController']!.implementsClause!.interfaces)
              type.toSource(),
          ],
          ['ValueListenable<Locale?>'],
        );
        expect(
          functions['localizationLocaleListenable']!.toSource(),
          'ValueListenable<Locale?> localizationLocaleListenable() => '
          'appLocale;',
        );
        // A restorer of the preferences takes them, and returns nothing.
        expect(restorer.name.lexeme, 'restoreAppLocale');
        expect(restorer.returnType!.toSource(), 'void');
        expect(
          restorer.functionExpression.parameters!.toSource(),
          '(AppPreferences preferences)',
        );
      });

      test('reads the preferences from the file of their role', () {
        final imports = [
          for (final directive in unit.directives.whereType<ImportDirective>())
            directive.uri.stringValue!,
        ];

        // The foundation library has the type of the function through
        // which the state manager follows the choice.
        expect(imports, [
          'package:flutter/foundation.dart',
          'package:flutter/widgets.dart',
          '../preferences/app_preferences.dart',
        ]);
        expect(
          Uri.parse(LocalizationRole.appLocaleFile).resolve(imports.last).path,
          PreferencesRole.file,
        );
      });
    });

    test('generates the languages of the texts before a choice', () async {
      final rendered = await renderTemplate(localizationRole, data: data);

      expect(
        rendered.files[LocalizationRole.appLocaleFile],
        contains(
          "const appLocales = <Locale>[Locale('en'), Locale('uk'), "
          "Locale('de')];",
        ),
      );
    });

    test('names the languages of the app in the Info.plist of the iOS app',
        () async {
      final rendered = await renderTemplate(
        localizationRole,
        data: data,
        choice: const LocalizationChoice(['uk', 'en']),
      );

      final entry = rendered.elsewhere
          .singleWhere((socket) => socket.socket == AppEntryRole.infoPlist);
      expect(entry.entryKey, 'CFBundleLocalizations');
      expect(entry.entryValue, const PlistStringArray(['uk', 'en']));
    });

    /// The data of an app with a settings screen: [data] and the texts of
    /// the template, as the pipeline gives them to the role in such an app.
    List<RoleData<Object>> dataWithSetting() => [
          ...data,
          for (final contribution
              in contributions().whereType<RoleData<Object>>())
            if (identical(contribution.role, localizationRole))
              contribution
                  .withOrigin(const RoleTemplateOrigin(localizationRole)),
        ];

    /// What the template renders for an app in [languages], with a settings
    /// screen or without one.
    Future<RenderedTemplate> appIn(
      List<String> languages, {
      required bool setting,
    }) =>
        renderTemplate(
          localizationRole,
          data: setting ? dataWithSetting() : data,
          present: {preferencesRole, if (setting) settingsScreenRole},
          choice: LocalizationChoice(languages),
        );

    test(
        'tells coding agents how code reads a text, where the languages of '
        'the app are, how code changes the language and what a new language '
        'needs, in a note of the role that names only what every app with '
        'the role has', () async {
      final rendered = await appIn(['en', 'uk'], setting: false);
      final note = agentNoteOf(localizationRole);

      // The section of the role, whichever module provides the role.
      expect(rendered.notes.single.socket, AppEntryRole.agentSections);
      expect(rendered.notes.single.entryKey, localizationRole.description);
      expect(rendered.notes.single.entryValue, note);
      // All that it names in inline code: the two files of the role, the
      // one of the template and the one that every provider generates, what
      // they declare, and the arguments of the root. It names nothing of a
      // provider, such as its tool or the files of its texts, nothing of
      // the setting of the language, which only an app with a settings
      // screen has, and no path of the Info.plist: of the native files, the
      // interface of the app entry role, which the paths of a note of a role
      // are checked against, has only the String Catalog of its texts.
      expect(codeSpansOf(note.text).toSet(), {
        'context.l10n.<name>',
        LocalizationRole.textsFile,
        'context',
        'BuildContext',
        'const',
        LocalizationRole.appLocaleFile,
        'appLocales',
        'appLocale',
        'appLocale.choose(locale)',
        LocalizationRole.localeKey,
        'MaterialApp',
        'locale',
        'supportedLocales',
        'localizationsDelegates',
        'CFBundleLocalizations',
        AppEntryRole.infoPlistTextsFile,
      });
      expect(
        appEntryRole.interface.files,
        contains(AppEntryRole.infoPlistTextsFile),
      );
      // What it names of the file of the languages, that file declares.
      expectNamesOfCode(
        note,
        {
          LocalizationRole.appLocaleFile: [
            'appLocales',
            'appLocale',
            'AppLocaleController.choose',
          ],
        },
        files: rendered.files,
      );

      // What it names of the texts is the extension that the role requires
      // of its provider.
      expect(LocalizationRole.appTexts.path, LocalizationRole.textsFile);
      expect(LocalizationRole.appTexts.on, 'BuildContext');
      expect(LocalizationRole.appTexts.getters, ['l10n']);
      // The arguments of the root that it names are those that the
      // template gives the root, two of them from the file of the
      // languages, as it says.
      final args = {
        for (final socket in contributions().whereType<SocketContribution>())
          if (socket.socket == AppEntryRole.appArgs)
            socket.argName: socket.fragment!.imports,
      };
      expect(
        args.keys,
        {'locale', 'supportedLocales', 'localizationsDelegates'},
      );
      expect(args['locale'], [appLocale]);
      expect(args['supportedLocales'], [appLocale]);
      // The language that the user chose is in the controller whose
      // `choose()` the note names, the key that the note tells to leave
      // alone is the one that the file saves the choice under, and the key
      // of the Info.plist is the one that the template writes.
      final unit = parseString(
        content: rendered.files[LocalizationRole.appLocaleFile]!,
      ).unit;
      expect(
        {
          for (final declaration
              in unit.declarations.whereType<TopLevelVariableDeclaration>())
            for (final variable in declaration.variables.variables)
              variable.name.lexeme: variable.initializer!.toSource(),
        },
        {
          'appLocales': "<Locale>[Locale('en'), Locale('uk')]",
          '_key': "'${LocalizationRole.localeKey}'",
          'appLocale': 'AppLocaleController._()',
        },
      );
      expect(
        rendered.elsewhere
            .singleWhere((socket) => socket.socket == AppEntryRole.infoPlist)
            .entryKey,
        'CFBundleLocalizations',
      );
      // The name of the app is no text of the role, and the screens of the
      // modules show it from a literal, so the ban leaves it out.
      expect(
        note.text,
        contains(
          'Show the user no text but the name of the app from a string '
          'literal.',
        ),
      );
    });

    test(
        'tells coding agents that a new language needs its name in the '
        'setting of the language, in a note of its own for an app with a '
        'settings screen', () async {
      final rendered = await appIn(['en', 'uk'], setting: true);
      final note = agentNoteOf(localizationRole, when: {settingsScreenRole});

      // After the note of every app with the role, in the same section.
      expect(
        [
          for (final contribution in rendered.notes)
            (contribution.entryKey, contribution.entryValue),
        ],
        [
          (localizationRole.description, agentNoteOf(localizationRole)),
          (localizationRole.description, note),
        ],
      );
      expect(note.isOfRole, isTrue);
      // All that it names: the file of the setting, and the names of the
      // languages, which that file declares.
      expect(
        codeSpansOf(note.text).toSet(),
        {'_names', LocalizationRole.languageSettingFile},
      );
      expectNamesOfCode(
        note,
        {
          LocalizationRole.languageSettingFile: ['_names'],
        },
        files: rendered.files,
      );
      // The note of every app with the role lets the app show no text from
      // a literal but its name. The names of the languages are literals of
      // that file, so this note tells of them.
      expect(
        agentNoteOf(localizationRole).text,
        contains('Show the user no text but the name of the app from a '
            'string literal.'),
      );
      expect(
        note.text,
        contains(
          'Each name there is a string literal, the name of the language in '
          'that language',
        ),
      );
      expect(
        parseString(
          content: rendered.files[LocalizationRole.languageSettingFile]!,
        )
            .unit
            .declarations
            .whereType<TopLevelVariableDeclaration>()
            .single
            .variables
            .variables
            .single
            .initializer!
            .toSource(),
        "<String, String>{'en' : 'English', 'uk' : 'Українська'}",
      );
    });

    group('the section of the role in the README of the app', () {
      /// The section of [app], under the heading of the role.
      String sectionOf(RenderedTemplate app) {
        final section = app.elsewhere.singleWhere(
          (socket) => socket.socket == AppEntryRole.readmeSections,
        );
        expect(section.entryKey, LocalizationRole.readmeHeading);
        return section.entryValue! as String;
      }

      /// The places that a new language goes into in an app with a settings
      /// screen or without one: what the template writes differently for an
      /// app in Ukrainian too, a language that the role has a name for. The
      /// files, the entries of the sockets of other files, and the section
      /// of the app.
      Future<
          ({
            List<String> files,
            List<SocketContribution> entries,
            RenderedTemplate app,
            String section,
          })> placesOf({required bool setting}) async {
        final english = await appIn(['en'], setting: setting);
        final ukrainian = await appIn(['en', 'uk'], setting: setting);
        return (
          files: [
            for (final MapEntry(key: path, value: code)
                in ukrainian.files.entries)
              if (english.files[path] != code) path,
          ],
          entries: [
            for (final (index, entry) in ukrainian.elsewhere.indexed)
              if (entry.entryValue != english.elsewhere[index].entryValue)
                entry,
          ],
          app: ukrainian,
          section: sectionOf(ukrainian),
        );
      }

      /// The numbers of the steps of [section].
      List<String> stepsOf(String section) => [
            for (final step
                in RegExp(r'^(\d+)\. ', multiLine: true).allMatches(section))
              step[1]!,
          ];

      test(
          'tells where the languages of the app are, how the app comes to '
          'be in another of them, which it remembers, and each place that a '
          'new language goes into', () async {
        final (:files, :entries, :app, :section) =
            await placesOf(setting: false);

        expect(LocalizationRole.readmeHeading, 'Languages');
        expect(files, [LocalizationRole.appLocaleFile]);
        expect(
          app.files[LocalizationRole.appLocaleFile],
          contains("const appLocales = <Locale>[Locale('en'), Locale('uk')];"),
        );
        expect(entries.single.socket, AppEntryRole.infoPlist);
        expect(
          entries.single.entryValue,
          const PlistStringArray(['en', 'uk']),
        );

        // The section names each of them, and what goes there for German,
        // the language of its example.
        for (final named in [
          LocalizationRole.appLocaleFile,
          'appLocales',
          "Locale('de')",
          AppEntryRole.infoPlistFile,
          entries.single.entryKey!,
          'de',
        ]) {
          expect(section, contains('`$named`'), reason: named);
        }
        expect(stepsOf(section), ['1', '2', '3']);
        // The texts of Info.plist in German go into the String Catalog of
        // the app entry role, which a build in the Xcode IDE may change.
        expect(
          section,
          contains(
            '3. Add the texts of `${AppEntryRole.infoPlistFile}` that iOS '
            'shows, such as the purpose of a permission, in German to '
            '`${AppEntryRole.infoPlistTextsFile}`, a String Catalog.',
          ),
        );
        expect(
          section,
          contains(
            'A build in the Xcode IDE may add to '
            '`${AppEntryRole.infoPlistTextsFile}` the keys of '
            '`${AppEntryRole.infoPlistFile}` that it finds. They are edits of '
            'yours',
          ),
        );
        // A language has one locale there, as the file of the languages
        // says where it declares them.
        const oneLocale =
            'one locale for each language, since the app tells its languages '
            'apart by their codes';
        expect(
          section,
          contains("1. Add `Locale('de')` to `appLocales`, $oneLocale."),
        );
        expect(
          _commentsOf(app.files[LocalizationRole.appLocaleFile]!),
          contains(
            'A language has one locale here. The app tells its languages '
            'apart by their codes alone',
          ),
        );
        // The choice, which the file of the languages declares.
        expect(section, contains('`appLocale.choose()`'));
        expect(section, contains('`appLocale.choose(null)`'));
        expect(
          section,
          contains('the app remembers that choice between its launches'),
        );
        expect(
          declarationsOf(app.files[LocalizationRole.appLocaleFile]!),
          containsAll(['appLocale', 'AppLocaleController.choose']),
        );
        // The app has no setting of the language.
        expect(section, isNot(contains(LocalizationRole.languageSettingFile)));
        expect(section, isNot(contains('LanguageSetting')));
      });

      test(
          'names the setting of the language too in an app with a settings '
          'screen, where a new language has a fourth place, for its name',
          () async {
        final (:files, :entries, :app, :section) =
            await placesOf(setting: true);
        final withoutSetting = (await placesOf(setting: false)).section;

        expect(files, [
          LocalizationRole.appLocaleFile,
          LocalizationRole.languageSettingFile,
        ]);
        expect(entries.single.socket, AppEntryRole.infoPlist);
        final setting = app.files[LocalizationRole.languageSettingFile]!;
        expect(setting, contains("  'uk': 'Українська',\n"));

        // The example is a language that the role has no name for, so that
        // the step holds for it, written as the file writes a name.
        expect(LocalizationRole.languageNames.keys, isNot(contains('de')));
        expect(LocalizationRole.supportedLanguages, contains('de'));
        for (final named in [
          LocalizationRole.languageSettingFile,
          '_names',
          "'de': 'Deutsch'",
          'LanguageSetting',
        ]) {
          expect(section, contains('`$named`'), reason: named);
        }
        expect(
          declarationsOf(setting),
          containsAll(['_names', 'LanguageSetting']),
        );
        expect(stepsOf(section), ['1', '2', '3', '4']);
        // It is the section of an app without the setting, with the entry
        // and the fourth step.
        final lines = section.split('\n');
        final added = [
          for (final line in lines)
            if (!withoutSetting.split('\n').contains(line)) line,
        ];
        expect(added, hasLength(2));
        expect(added.first, startsWith('The app is in the languages of '));
        expect(
          added.first,
          contains('`LanguageSetting` of the settings screen'),
        );
        expect(added.last, startsWith('4. Add '));
      });
    });

    group('in an app with a settings screen', () {
      late CompilationUnit unit;
      late String code;

      /// The file with the setting of an app in the languages [locales].
      Future<String> settingOf(List<String> locales) async {
        final rendered = await appIn(locales, setting: true);
        expect(rendered.files.keys, [
          LocalizationRole.appLocaleFile,
          LocalizationRole.languageSettingFile,
        ]);
        final setting = rendered.files[LocalizationRole.languageSettingFile]!;
        expectParses(setting);
        return setting;
      }

      /// The names of the languages in the file [setting], as it writes
      /// them.
      String namesIn(String setting) {
        final names = parseString(content: setting)
            .unit
            .declarations
            .whereType<TopLevelVariableDeclaration>()
            .single
            .variables
            .variables
            .single;
        expect(names.name.lexeme, '_names');
        return names.initializer!.toSource();
      }

      setUpAll(() async {
        code = await settingOf(['en', 'uk', 'de']);
        unit = parseString(content: code).unit;
      });

      test(
          'generates the setting as a widget that the settings screen '
          'creates as a constant without arguments', () {
        final setting =
            unit.declarations.whereType<ClassDeclaration>().singleWhere(
                  (declaration) =>
                      declaration.namePart.typeName.lexeme == 'LanguageSetting',
                );
        final constructor =
            setting.body.members.whereType<ConstructorDeclaration>().single;

        expect(setting.extendsClause!.superclass.toSource(), 'StatelessWidget');
        expect(constructor.constKeyword, isNotNull);
        expect(constructor.name, isNull);
        expect(constructor.parameters.toSource(), '({super.key})');
      });

      test(
          'does not wait until a choice is saved, and catches no error of '
          'it, as its comment tells', () {
        final setting =
            unit.declarations.whereType<ClassDeclaration>().singleWhere(
                  (declaration) =>
                      declaration.namePart.typeName.lexeme == 'LanguageSetting',
                );
        final options = _NamedArgumentsOf('ListTile');
        unit.declarations
            .whereType<ClassDeclaration>()
            .singleWhere(
              (declaration) =>
                  declaration.namePart.typeName.lexeme == '_LanguageSheet',
            )
            .accept(options);

        // The callback of the tap awaits the choice, but nothing awaits the
        // callback or catches what the choice completes with.
        expect(
          options.found.single['onTap'],
          '() async {Navigator.of(context).pop(); '
          'await appLocale.choose(locale);}',
        );
        expect(
          code,
          isNot(contains(RegExp(r'\b(try|catch|catchError|onError)\b'))),
        );
        expect(
          _commentsOf(
            setting.documentationComment!.tokens
                .map((token) => token.lexeme)
                .join('\n'),
          ),
          contains(
            'The entry does not wait until a choice is saved. If the '
            'preferences fail to save it, the app is in the chosen language '
            'while it runs, its next launch starts with what was saved '
            'before, and the error is one that nothing here catches: it '
            'reaches the handlers of the uncaught errors of the app.',
          ),
        );
      });

      test('reads its texts from the texts of the app, by their getters', () {
        final input = inputOf(
          localizationRole,
          data: [
            _ofTemplate(localizationRole, const [
              LocalizedText('language', en: 'Language'),
              LocalizedText('system', en: 'System'),
            ]),
          ],
        );
        final getters = [
          for (final text in localizationRole.textsIn(input)) text.getter,
        ];
        final read = RegExp(r'context\.l10n\.(\w+)')
            .allMatches(code)
            .map((match) => match[1])
            .toSet();

        expect(getters, ['localizationLanguage', 'localizationSystem']);
        expect(read, getters.toSet());
        expect(
          [
            for (final directive
                in unit.directives.whereType<ImportDirective>())
              directive.uri.stringValue,
          ],
          unorderedEquals([
            'package:flutter/material.dart',
            // For the mark of the language of a name.
            'package:flutter/semantics.dart',
            'app_locale.dart',
            // The pipeline adds the import of the texts of the app, which
            // the code of its texts needs.
            'package:my_app/core/l10n/l10n.dart',
          ]),
        );
      });

      test(
          'shows no text but the texts of the app and the names of the '
          'languages', () {
        final literals = _StringLiterals();
        for (final declaration in unit.declarations) {
          // The names of the languages.
          if (declaration is TopLevelVariableDeclaration) continue;
          // The copy of WholeWords, whose one literal is the pattern of the
          // white space between two words, which no user sees.
          if (declaration is ClassDeclaration &&
              declaration.namePart.typeName.lexeme == '_WholeWords') {
            continue;
          }
          declaration.accept(literals);
        }

        expect(literals.found, isEmpty);
      });

      /// The named arguments of each creation of [className] in the class
      /// [declaredAs] of the file of the setting.
      List<Map<String, String>> createdIn(String declaredAs, String className) {
        final created = _NamedArgumentsOf(className);
        unit.declarations
            .whereType<ClassDeclaration>()
            .singleWhere(
              (declaration) =>
                  declaration.namePart.typeName.lexeme == declaredAs,
            )
            .accept(created);
        return created.found;
      }

      test(
          'shows the choice of the user as the value of its row, with an '
          'arrow, and below its title at a large text size, where the two '
          'do not fit one row', () {
        final row = createdIn('LanguageSetting', 'ListTile').single;

        expect(row['title'], '_WholeWords(context.l10n.localizationLanguage)');
        // The choice: the option of the device, or the name of the
        // language.
        expect(
          code,
          contains(
            'final choice = chosen == null ? '
            'context.l10n.localizationSystem : _nameOf(chosen);',
          ),
        );
        expect(
          code,
          contains(
            'final style = '
            'theme.textTheme.bodyMedium?.copyWith(color: muted);',
          ),
        );
        // The name of a language, marked with that language.
        expect(
          row['trailing'],
          'below ? arrow : Row(mainAxisSize: MainAxisSize.min, children: '
          '[_markedWith(chosen, Text(choice, style: style)), '
          'const SizedBox(width: 4), arrow])',
        );
        // Below the title, the choice wraps between its words too.
        expect(
          row['subtitle'],
          'below ? _markedWith(chosen, DefaultTextStyle.merge(style: style, '
          'child: _WholeWords(choice))) : null',
        );
        expect(
          code,
          contains(
            'final below = MediaQuery.textScalerOf(context).scale(10) > 13;',
          ),
        );
        expect(code, contains('Icon(Icons.chevron_right, color: muted)'));
      });

      test(
          'opens its options in a sheet over the main navigation of the '
          'app, which scrolls where they do not fit and comes at once with '
          'less motion', () {
        final row = createdIn('LanguageSetting', 'ListTile').single;
        final opened = createdIn('LanguageSetting', 'showModalBottomSheet');

        expect(row['onTap'], startsWith('() => showModalBottomSheet<void>('));
        expect(opened.single, {
          'context': 'context',
          // The navigator of the root of the app, above the navigator of
          // a destination of the main navigation.
          'useRootNavigator': 'true',
          // With any theme, so that the title of the sheet is below its
          // edge.
          'showDragHandle': 'true',
          // A sheet of Flutter does not ask itself.
          'sheetAnimationStyle': 'MediaQuery.disableAnimationsOf(context) ? '
              'AnimationStyle.noAnimation : null',
          'builder': '(context) => const _LanguageSheet()',
        });
        final list = createdIn('_LanguageSheet', 'ListView').single;
        expect(list['shrinkWrap'], 'true');
        expect(list['primary'], 'false');
        expect(
          list['children'],
          allOf(
            startsWith('[Padding('),
            contains('for (final Locale? locale in [null, ...appLocales]) '),
          ),
        );
        // No column of a fixed height, which the options of many languages
        // or a large text size would overflow.
        expect(createdIn('_LanguageSheet', 'Column'), isEmpty);
        // Its title, as a heading for a screen reader, with its words
        // whole.
        expect(createdIn('_LanguageSheet', 'Semantics').single, {
          'header': 'true',
          'headingLevel': '1',
          'child': 'DefaultTextStyle.merge(style: '
              'theme.textTheme.headlineSmall, child: '
              '_WholeWords(context.l10n.localizationLanguage))',
        });
      });

      test(
          'keeps the words of its texts whole at a large text size, with a '
          'copy of WholeWords of its own', () {
        expectWholeWordsCopy(code);
      });

      test(
          'marks the option of the choice of the user as selected, and with '
          'a check', () {
        final option = createdIn('_LanguageSheet', 'ListTile').single;

        expect(option['selected'], 'locale == chosen');
        expect(
          option['trailing'],
          'locale == chosen ? Icon(Icons.check_rounded, color: '
          'theme.colorScheme.secondary) : null',
        );
        // The text of an option keeps its colour when the option is
        // selected: only the check tells the choice to the eye. The name of
        // a language is marked with that language.
        expect(
          option['title'],
          '_markedWith(locale, DefaultTextStyle.merge(style: '
          'theme.textTheme.bodyLarge?.copyWith(fontSize: 19), child: '
          '_WholeWords(locale == null ? context.l10n.localizationSystem : '
          '_nameOf(locale))))',
        );
      });

      test(
          'marks the name of each language with that language, in the row '
          'and in the sheet, so that a screen reader reads it in that '
          'language whatever language the app is in', () {
        final marked = _CallsOf('_markedWith');
        unit.accept(marked);
        final named = _CallsOf('_nameOf');
        unit.accept(named);

        // Each text that shows the name of a language, the choice of the
        // row or the name of an option, with the locale of that language,
        // or with none for the option of the languages of the device.
        const choiceBelow =
            'DefaultTextStyle.merge(style: style, child: _WholeWords(choice))';
        const option = 'DefaultTextStyle.merge(style: '
            'theme.textTheme.bodyLarge?.copyWith(fontSize: 19), child: '
            '_WholeWords(locale == null ? context.l10n.localizationSystem : '
            '_nameOf(locale)))';
        expect(
          marked.found,
          [
            ['chosen', choiceBelow],
            ['chosen', 'Text(choice, style: style)'],
            ['locale', option],
          ],
          reason: 'The setting marks every name of a language that it shows.',
        );
        // The row shows a name only as its choice and the sheet only in the
        // title of an option, each inside the mark of its language, which
        // takes the name that it stands for from the same function.
        expect(named.found, [
          ['chosen'],
          ['locale'],
          ['locale'],
        ]);
        expect(
          code,
          contains(
            'final choice = chosen == null ? '
            'context.l10n.localizationSystem : _nameOf(chosen);',
          ),
        );
        // A TextSpan or the label of a Semantics gives the semantics of a
        // text a language; the locale of a Text only picks a font. The
        // label stands for that of the text, whose words it has. The option
        // of the languages of the device is a text of the app, in the
        // language of the app, which the app gives the platform itself.
        const marking = 'Widget _markedWith(Locale? locale, Widget shown) '
            '{if (locale == null) return shown; '
            'final name = _nameOf(locale); '
            'return Semantics(attributedLabel: AttributedString(name, '
            'attributes: [LocaleStringAttribute(range: '
            'TextRange(start: 0, end: name.length), locale: locale)]), '
            'excludeSemantics: true, child: shown);}';
        expect(
          [
            for (final declaration
                in unit.declarations.whereType<FunctionDeclaration>())
              if (declaration.name.lexeme == '_markedWith')
                declaration.toSource(),
          ],
          [marking],
        );
      });

      test(
          'names each language of the app that the role can name in that '
          'language, and no other', () async {
        // German has no name here, so the setting shows its code.
        expect(
          namesIn(code),
          "<String, String>{'en' : 'English', 'uk' : 'Українська'}",
        );
        expect(
          namesIn(await settingOf(['en'])),
          "<String, String>{'en' : 'English'}",
        );
      });
    });
  });

  group('the language that the user chose', () {
    /// A stand-in for the part of Flutter's widgets library that the file
    /// of the role uses, with the signatures of Flutter 3.44. It has no
    /// more of the foundation library than the widgets library exports:
    /// `ChangeNotifier` and `Listenable`, but not `ValueListenable`.
    const widgets = r'''
typedef VoidCallback = void Function();

class Locale {
  const Locale(this.languageCode, [this.countryCode]);

  final String languageCode;

  final String? countryCode;

  @override
  bool operator ==(Object other) =>
      other is Locale &&
      other.languageCode == languageCode &&
      other.countryCode == countryCode;

  @override
  int get hashCode => Object.hash(languageCode, countryCode);

  @override
  String toString() =>
      countryCode == null ? languageCode : '${languageCode}_$countryCode';
}

abstract class Listenable {
  void addListener(VoidCallback listener);

  void removeListener(VoidCallback listener);
}

class ChangeNotifier implements Listenable {
  final List<VoidCallback> _listeners = [];

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  void notifyListeners() {
    for (final listener in [..._listeners]) {
      listener();
    }
  }
}

abstract class Key {}

abstract class Widget {
  const Widget({this.key});

  final Key? key;
}

abstract class BuildContext {
  T? dependOnInheritedWidgetOfExactType<T extends Object>();
}

abstract class InheritedNotifier<T extends Listenable> extends Widget {
  const InheritedNotifier({required this.child, this.notifier, super.key});

  final T? notifier;

  final Widget child;
}
''';

    /// Preferences in memory over a map that stands for the disk, which
    /// each open reads anew. A write can be made to fail, and the
    /// preferences of an earlier open refuse to write, as the app writes
    /// through those of its last start.
    const preferences = '''
import '../core/preferences/app_preferences.dart';

/// The key of the role under which the app saves the language.
const savedKey = '${LocalizationRole.localeKey}';

/// What the preferences have saved.
final Map<String, Object> disk = {};

/// How a write fails: `future`, with a future that fails, `throw`, by
/// throwing, or not at all.
String? failure;

FakePreferences? _open;

AppPreferences openPreferences() => _open = FakePreferences(Map.of(disk));

final class FakePreferences implements AppPreferences {
  FakePreferences(this._values);

  final Map<String, Object> _values;

  T? _get<T>(String key) => switch (_values[key]) {
        final T value => value,
        _ => null,
      };

  Future<void> _write(void Function(Map<String, Object> values) change) {
    if (!identical(this, _open)) {
      throw StateError('These preferences are not those of the last start.');
    }
    if (failure == 'throw') throw StateError('The write threw.');
    if (failure == 'future') {
      return Future.error(StateError('The write failed.'));
    }
    change(_values);
    change(disk);
    return Future.value();
  }

  Future<void> _set(String key, Object value) =>
      _write((values) => values[key] = value);

  @override
  String? getString(String key) => _get(key);

  @override
  bool? getBool(String key) => _get(key);

  @override
  int? getInt(String key) => _get(key);

  @override
  double? getDouble(String key) => _get(key);

  @override
  List<String>? getStringList(String key) => _get(key);

  @override
  Future<void> setString(String key, String value) => _set(key, value);

  @override
  Future<void> setBool(String key, bool value) => _set(key, value);

  @override
  Future<void> setInt(String key, int value) => _set(key, value);

  @override
  Future<void> setDouble(String key, double value) => _set(key, value);

  @override
  Future<void> setStringList(String key, List<String> value) =>
      _set(key, value);

  @override
  Future<void> remove(String key) => _write((values) => values.remove(key));
}
''';

    /// What the scripts share: the choice and what is saved after each
    /// step, and each change of the choice that the listeners hear of.
    const notes = r'''
import 'dart:isolate';

import 'package:flutter/widgets.dart';
import 'package:my_app/core/l10n/app_locale.dart';
import 'package:my_app/core/preferences/app_preferences.dart';
import 'package:my_app/fakes/preferences.dart';

final steps = <String, Object?>{};
final changes = <String?>[];

void note(String step) =>
    steps[step] = '${appLocale.value}, saved ${disk[savedKey]}';

/// The error that [choice] completes with, or throws, as text.
Future<String> errorOf(Future<void> Function() choice) async {
  try {
    await choice();
    return 'none';
  } on Object catch (error) {
    return '${error.runtimeType}: $error'.split('\n').first;
  }
}
''';

    /// Chooses languages before and after the app opened its preferences,
    /// starts the app again with different things saved, and sends back the
    /// choice and what is saved after each step.
    const restarts = r'''
Future<void> main(List<String> arguments, SendPort port) async {
  appLocale.addListener(() => changes.add('${appLocale.value}'));

  note('at first');
  await appLocale.choose(const Locale('uk'));
  note('a choice before the preferences are open');
  await initPreferences();
  note('a start with nothing saved');
  await appLocale.choose(const Locale('uk'));
  note('the same choice again, once they are open');
  await appLocale.choose(const Locale('en'));
  note('a choice');
  disk[savedKey] = 'uk';
  await initPreferences();
  note('a start with a language of the app saved');
  disk[savedKey] = 'de';
  await initPreferences();
  note('a start with another language saved');
  disk[savedKey] = 7;
  await initPreferences();
  note('a start with no text saved');
  await appLocale.choose(null);
  note('the device again');
  await initPreferences();
  note('a start after that');
  disk[savedKey] = 'en';
  await initPreferences();
  await createAppPreferences().setString(savedKey, 'uk');
  note('a start, and then a write of the key by other code');
  steps['changes'] = changes;
  port.send(steps);
}
''';

    /// Starts the app as its first launch does, with nothing saved and
    /// nothing chosen, and then chooses: a locale of a language of the app,
    /// one of another language, and languages while the writes of the
    /// preferences fail.
    const firstLaunch = r'''
Future<void> main(List<String> arguments, SendPort port) async {
  appLocale.addListener(() => changes.add('${appLocale.value}'));

  await initPreferences();
  note('a first launch');
  await appLocale.choose(const Locale('uk'));
  note('a choice');

  // A locale of a language of the app, and one of another language.
  await appLocale.choose(const Locale('en', 'GB'));
  note('a locale of a language of the app');
  steps['the choice is the language of the app'] =
      identical(appLocale.value, appLocales.first);
  steps['a locale of another language'] =
      await errorOf(() => appLocale.choose(const Locale('de')));
  note('after it');

  // Writes that fail, by a future and by a throw.
  failure = 'future';
  steps['a choice that is not saved'] =
      await errorOf(() => appLocale.choose(const Locale('uk')));
  note('after it is not saved');
  failure = null;
  await appLocale.choose(const Locale('uk'));
  note('the same choice again');
  failure = 'throw';
  steps['the device, which is not saved'] =
      await errorOf(() => appLocale.choose(null));
  note('after the device is not saved');
  failure = null;
  await appLocale.choose(null);
  note('the device again');

  steps['changes'] = changes;
  port.send(steps);
}
''';

    /// Chooses the second of two locales of one language, in an app whose
    /// languages a developer changed by hand.
    /// Reads the choice through the function through which the state
    /// manager of the app follows it, and sends back the listenable that it
    /// returns at each call, its value, and what its listeners hear.
    const listenable = r'''
Future<void> main(List<String> arguments, SendPort port) async {
  final listenable = localizationLocaleListenable();
  final heard = <String>[];
  listenable.addListener(() => heard.add('${listenable.value}'));
  steps['the same listenable at each call'] =
      identical(listenable, localizationLocaleListenable());
  steps['the controller of the choice'] = identical(listenable, appLocale);
  steps['at first'] = '${listenable.value}';
  await appLocale.choose(const Locale('uk'));
  await appLocale.choose(const Locale('uk', 'UA'));
  await appLocale.choose(null);
  steps['after the choices'] = '${listenable.value}';
  steps['heard'] = heard;
  port.send(steps);
}
''';

    const twoLocales = '''
Future<void> main(List<String> arguments, SendPort port) async {
  await initPreferences();
  await appLocale.choose(const Locale('pt', 'PT'));
  note('the second locale of a language');
  await initPreferences();
  note('a start after that');
  port.send(steps);
}
''';

    late DartFiles app;
    late Map<String, String> files;

    setUpAll(() async {
      const fakes = ImportRef.app('fakes/preferences.dart');
      final role = await renderTemplate(
        localizationRole,
        present: {preferencesRole},
        choice: const LocalizationChoice(['en', 'uk']),
      );
      final restorers = [
        for (final contribution in role.contributions)
          if (contribution case SocketContribution(:final socket)
              when socket == PreferencesRole.restorers)
            contribution,
      ];
      // The preferences of the app, with the restorer of the role as their
      // template renders it.
      final ofPreferences = await renderTemplate(
        preferencesRole,
        data: [
          dataOf(
            preferencesRole,
            const RoleImplementation(
              type: TypeRef('FakePreferences', import: fakes),
              create: FactoryRef('openPreferences', import: fakes),
            ),
            module: 'preferences',
          ),
        ],
        fromModules: restorers,
      );
      files = {
        ...role.files,
        ...ofPreferences.files,
        'lib/fakes/preferences.dart': preferences,
      };
      app = DartFiles.write(files, flutter: {'widgets.dart': widgets});
    });

    tearDownAll(() => app.delete());

    test('is kept by code that type-checks', () async {
      expect(await app.analysisProblems(), isEmpty);
    });

    test(
        'is saved once the app opened its preferences, restored at a start '
        'when one of the languages of the app is saved, and kept otherwise',
        () async {
      final steps =
          (await app.run('$notes$restarts'))! as Map<Object?, Object?>;

      expect(steps, {
        'at first': 'null, saved null',
        // Only memory changes.
        'a choice before the preferences are open': 'uk, saved null',
        'a start with nothing saved': 'uk, saved null',
        // A choice is saved each time, also one that changes nothing.
        'the same choice again, once they are open': 'uk, saved uk',
        'a choice': 'en, saved en',
        'a start with a language of the app saved': 'uk, saved uk',
        // A language that the app does not have, and a value that is no
        // text, count as nothing saved.
        'a start with another language saved': 'uk, saved de',
        'a start with no text saved': 'uk, saved 7',
        // Following the device removes what is saved, through the
        // preferences of the last start.
        'the device again': 'null, saved null',
        'a start after that': 'null, saved null',
        // A start reads what is saved; a later write of other code does
        // not change the choice.
        'a start, and then a write of the key by other code': 'en, saved uk',
        // The listeners hear of each change of the choice once, and not
        // of a choice or a start that leaves it as it is.
        'changes': ['uk', 'en', 'uk', 'null', 'en'],
      });
    });

    test(
        'is saved from the first launch on, is one of the languages of the '
        'app, and changes at once, also when the preferences fail to save '
        'it, which the future of the choice tells', () async {
      final steps =
          (await app.run('$notes$firstLaunch'))! as Map<Object?, Object?>;

      expect(steps, {
        // Nothing is saved and nothing is chosen, as on a new device.
        'a first launch': 'null, saved null',
        'a choice': 'uk, saved uk',
        // A locale of a language of the app chooses that language.
        'a locale of a language of the app': 'en, saved en',
        'the choice is the language of the app': true,
        // A locale of another language is refused, and nothing changes.
        'a locale of another language':
            'ArgumentError: Invalid argument (locale): The app is not in '
                'the language of this locale: "de"',
        'after it': 'en, saved en',
        // The language changes, the future fails with the error of the
        // preferences, and the next launch would start with what was
        // saved before.
        'a choice that is not saved':
            'StateError: Bad state: The write failed.',
        'after it is not saved': 'uk, saved en',
        // Choosing it again saves it.
        'the same choice again': 'uk, saved uk',
        'the device, which is not saved':
            'StateError: Bad state: The write threw.',
        'after the device is not saved': 'null, saved uk',
        'the device again': 'null, saved null',
        // A refused locale and a choice that only saves change nothing
        // that the listeners hear of.
        'changes': ['uk', 'en', 'uk', 'null'],
      });
    });

    test(
        'is the value of the controller of the choice, which the function of '
        'the file returns to the state manager, and whose listeners hear of '
        'each change once', () async {
      final steps =
          (await app.run('$notes$listenable'))! as Map<Object?, Object?>;

      expect(steps, {
        'the same listenable at each call': true,
        'the controller of the choice': true,
        'at first': 'null',
        'after the choices': 'null',
        // A locale of the language that is chosen changes nothing.
        'heard': ['uk', 'null'],
      });
    });

    test(
        'is the first of two locales of one language, whichever of them is '
        'chosen, as the file tells where it declares the languages', () async {
      const generated = "const appLocales = <Locale>[Locale('en'), "
          "Locale('uk')];";
      final byHand = DartFiles.write(
        {
          ...files,
          LocalizationRole.appLocaleFile:
              files[LocalizationRole.appLocaleFile]!.replaceFirst(
            generated,
            "const appLocales = <Locale>[Locale('pt', 'BR'), "
            "Locale('pt', 'PT')];",
          ),
        },
        flutter: {'widgets.dart': widgets},
      );
      addTearDown(byHand.delete);
      expect(files[LocalizationRole.appLocaleFile], contains(generated));

      expect(await byHand.run('$notes$twoLocales'), {
        'the second locale of a language': 'pt_BR, saved pt',
        'a start after that': 'pt_BR, saved pt',
      });
      expect(
        _commentsOf(files[LocalizationRole.appLocaleFile]!),
        contains(
          'their codes alone, so of two locales of one language, such as '
          "`Locale('pt', 'BR')` and `Locale('pt', 'PT')`, "
          '`appLocale.choose()` takes the first, whichever of them it is '
          'given.',
        ),
      );
    });
  });
}
