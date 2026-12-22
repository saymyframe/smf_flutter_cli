import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_onboarding/bundles/onboarding_bundle.dart';
import 'package:smf_onboarding/src/agents.dart';

/// The module of the onboarding of the app: a feature with one route, whose
/// screen, `OnboardingScreen`, a new user goes through on the first launch
/// of the app, before every other screen.
///
/// The screen shows three pages: a welcome with the name of the app, a
/// question with answers to choose from, and a page that ends the
/// onboarding. The first and the last page are each a cell of the periodic
/// table among smaller cells, with a title and a text below them. The
/// cell of the first page has the symbol of the app, such as `Ma` for
/// `my_app`, which the module takes from the name of the app when it
/// generates the app ([SmfNames.elementSymbolOf]), and that of the last
/// page has an icon. Skip is above
/// the pages. Below them are a mark for each page and one button: Next,
/// and Get started on the last page, where Skip is gone. The pages are the
/// list that `onboardingPages()` returns in
/// `lib/features/onboarding/onboarding_pages.dart`, which the app replaces
/// with its own.
///
/// The question, "How did you hear about us?", is an example of an
/// `OnboardingQuestionPage`, which the app edits, deletes or repeats with
/// other ids. The user chooses one answer or none: a tap chooses an answer,
/// a tap on another one changes it, and Next leads on either way. The app
/// keeps the answers in `onboardingAnswers`, a listenable top-level object
/// of `lib/features/onboarding/onboarding_answers.dart` with the id of the
/// answer by the id of its question, and saves them at once under one key,
/// [answersKey], as a list of `question=answer`, since the preferences do
/// not tell which keys they have. An entry of another form is left out when
/// they are restored. In debug mode, a page with fewer than two answers, or
/// with an id that is not in lower snake_case or that Google Analytics keeps
/// for its own names, says what is wrong, and so does the screen when two
/// questions have one id.
///
/// The module provides the [OnboardingScreenRole]: the screen shows the
/// steps that the modules of the app add to the onboarding, the list
/// `appOnboardingSteps` that the template of the role generates, before
/// the last of its own pages. It asks each step for its showIf once, when
/// the screen opens, and shows each step that it keeps on a page in the
/// look of its own pages, with the icon of the step in the cell. On the
/// page of a step, the button below the pages is the action of the step: it
/// calls the function of the step and spins until its future completes,
/// while the pages stay where they are, and then shows the next page, also
/// when the future fails, whose error goes on to the handlers of the errors
/// of the app. A step with a later has a second button below that one. In
/// an app with such a step, that button has its place on every page, so
/// the pages keep their size while they turn. Skip skips the steps too.
/// The module names its route as the screen of the role with an
/// [OnboardingScreenRoute], so that code which knows only the role finds
/// it.
///
/// A turn of the pages goes to a page and not to a place on the screen: when
/// the user turns the phone on the way, or while the screen of a step covers
/// the pages, the turn starts again in the new width.
///
/// While the pages turn, the cells and the texts of a page move at their
/// own pace, the background blends into that of the last page, and the
/// marks follow. Each of these motions ends. In an app that asks for less
/// motion, Next shows the next page at once, the cells of a page are there
/// at once when the page is first shown, and the button of a step takes no
/// tap instead of spinning. The letters and the number of a cell keep their
/// size at a large text size, since the cell is a picture that does not
/// grow, and the labels of the buttons below the pages grow only by half,
/// since the pages take the room that the buttons leave. The screen takes
/// its colours and its text styles from the theme of the app, whichever
/// module provides it, and names no font but the monospaced one of the
/// device, for the number of a cell.
///
/// The route is `/` of the module, so its full path is `/onboarding`. It is
/// no destination of the main navigation, and the app cannot start on it.
/// The module declares a guard of the routes, `firstRun`, whose target is
/// that route (see [RouteGuard]): until the user has finished the
/// onboarding, the router shows it in place of every other screen of the
/// app, whichever module provides the router. The guard is of the stage
/// [GuardStage.welcome], so the app asks it before a guard of a later
/// stage, such as one that asks who the user is: the onboarding comes
/// first, whatever the order of the modules. Skip and the last button
/// only finish the onboarding, and the router leaves it for the location
/// that the guard kept the user from: on a first launch, the screen that
/// the app starts on, or the fallback screen of the app entry in an app
/// that no route can start. The next launches of the app start there.
///
/// Whether the user has finished the onboarding is in `onboardingStatus`, a
/// top-level object of `lib/features/onboarding/onboarding_status.dart`,
/// which the guard, the screen and the restorer of the module share, so the
/// module needs no DI container. `onboardingStatus.complete()` finishes the
/// onboarding at once and saves that. The module requires the preferences
/// role: the app saves it under the key [completedKey], and the restorer
/// that the module gives [PreferencesRole.restorers] takes it from there
/// before the first frame of the app, so a later launch never shows the
/// onboarding first. The restorer keeps the current value when nothing is
/// saved, so `complete()` before the app starts, which changes only memory,
/// opens the guard for a test of another screen.
///
/// The same restorer takes the answers to the questions. The app saves an
/// answer as soon as the user chooses it, and nothing else before the user
/// finishes: an app that is closed in the middle of the onboarding starts it
/// from its first page the next time, with the answers still chosen.
///
/// The module feeds the [StateManagementRole] whether the user has finished
/// the onboarding, as an entry, [completedState]: in an app with a state
/// manager, a bridge of the provider of that role follows
/// `onboardingStatus.completed`, through `onboardingCompleted()`, the
/// function that the guard asks. The module renders the same files without
/// a state manager.
///
/// It feeds the [AnalyticsRole] the answers in two ways, through functions
/// that know nothing of the analytics. [answerProperties] makes each answer a
/// user property, whose name is the id of the question and whose value is the
/// id of the answer. [answeredEvents] is the event `onboarding_answered` with
/// both ids, one for each answer once the user finishes the onboarding, since
/// a provider may hold the user properties until the app identifies a user.
/// `complete()` sends the events first, before the router leaves the
/// onboarding, since a provider may give an event the current screen, and only
/// when the onboarding was not finished: a second call sends nothing, and
/// neither does the start of an app, but a user who goes through the
/// onboarding again sends them again. The module renders the same files
/// without analytics, where nothing calls the two functions and the app sends
/// the answers nowhere. The app keeps, and with analytics sends, the answer to
/// a question that it no longer asks, until `onboardingAnswers.forget()` drops
/// it.
///
/// `onboardingStatus.restart()` starts the onboarding again, at once, and
/// saves that, for an app that lets its user see the onboarding again. The
/// guard stops allowing, so the router shows the onboarding in place of the
/// screen that the user is on. Once it is finished again, the router shows
/// that screen again, or the screen below the pushed pages if the user was
/// on a page pushed over another screen: the guard brings the user back,
/// as a guard does unless it says otherwise ([RouteGuard.resumes]). Before
/// the start-up of the app opened the preferences, `restart()` changes only
/// memory, and the start-up then takes what is saved. The answers to the
/// questions stay.
///
/// So the app shows the screen of the onboarding exactly while the
/// onboarding is not finished, and nothing navigates to it. The route is
/// the flow of the guard, which is over once the onboarding is finished: a
/// navigation to it then, such as a link, shows the screen that the app
/// starts on, or the target of another guard of the app while that one
/// does not allow, as the router role says of the flow of a guard.
/// `restart()` is the only way to show the onboarding again.
///
/// The texts of the screen, [texts], are in English and in Ukrainian. The
/// module only uses the localization role: in an app with the role they are
/// texts of the app, and in an app without it they are English.
///
/// As a feature, the module requires the router role too, whichever module
/// provides it, and keeps its files in `lib/features/onboarding/`. The page
/// that the user sees is the state of a `PageController` in the screen, so
/// the module has no variants for the modules that manage state, and it
/// adds no package to the app.
///
/// The guide for coding agents of the app has a section of the module: what
/// shows the onboarding, where its pages, its questions with their answers,
/// its steps and its status are, how to show it again, and what a test of
/// another screen does about it.
final class OnboardingModule extends SmfModule {
  /// Creates the module.
  const OnboardingModule();

  /// The id of the module.
  static const id = ModuleId('onboarding');

  /// The key of the preferences of the app under which the app saves
  /// whether the user has finished the onboarding: `true` once the user
  /// has, and `false` once the onboarding starts again.
  static const completedKey = 'onboarding.completed';

  /// The key of the preferences of the app under which the app saves the
  /// answers that the user chose on the question pages: a list with a
  /// `question=answer` of their ids for each question that has one.
  static const answersKey = 'onboarding.answers';

  /// Whether the user has finished the onboarding, as an entry of the
  /// [StateManagementRole]: in an app with a state manager, a bridge of the
  /// provider of that role follows `onboardingStatus.completed`, through
  /// `onboardingCompleted()` of `lib/features/onboarding/onboarding_status.dart`,
  /// the function that the guard of the routes asks.
  static const completedState = SharedState(
    'onboardingCompleted',
    listenable: FunctionRef('onboardingCompleted', import: _status),
    type: TypeRef('bool'),
    description: 'Whether the user finished the onboarding; '
        '`onboardingStatus.complete()` and `restart()` change it.',
  );

  /// What the user answered, as an event of the [AnalyticsRole] for each
  /// answer once the user finishes the onboarding: `onboarding_answered` with
  /// the ids of the `question` and of the `answer`. It comes from
  /// `onboardingEvents()` of
  /// `lib/features/onboarding/onboarding_status.dart`.
  static const answeredEvents = AnalyticsEvents(
    stream: FunctionRef('onboardingEvents', import: _status),
    description: 'the answers to the questions of the onboarding, once it is '
        'finished, as `onboarding_answered`',
  );

  /// The answers of the user as user properties of the [AnalyticsRole], the
  /// id of the answer under the id of its question. They come from
  /// `onboardingUserProperties()` of
  /// `lib/features/onboarding/onboarding_answers.dart`.
  static const answerProperties = AnalyticsUserProperties(
    listenable: FunctionRef(
      'onboardingUserProperties',
      import: ImportRef.app('features/onboarding/onboarding_answers.dart'),
    ),
    description: 'the answers to the questions of the onboarding, each under '
        'the id of its question',
  );

  /// The texts of the screen: what its three pages say, but for the name of
  /// the app, and its buttons. `heardFrom` is the question of the second
  /// page, and the texts after it are its answers. `done` is the label of
  /// the button on the last page.
  static const texts = TextsData([
    LocalizedText(
      'welcome',
      en: 'Welcome! We are glad you are here.',
      translations: {'uk': 'Вітаємо! Раді, що ви з нами.'},
    ),
    LocalizedText(
      'heardFrom',
      en: 'How did you hear about us?',
      translations: {'uk': 'Звідки ви про нас дізналися?'},
    ),
    LocalizedText(
      'heardFromStore',
      en: 'In the store',
      translations: {'uk': 'У магазині застосунків'},
    ),
    LocalizedText(
      'heardFromFriend',
      en: 'From a friend',
      translations: {'uk': 'Від друзів'},
    ),
    LocalizedText(
      'heardFromSocial',
      en: 'On social media',
      translations: {'uk': 'У соцмережах'},
    ),
    LocalizedText(
      'heardFromSearch',
      en: 'In a search',
      translations: {'uk': 'Через пошук'},
    ),
    LocalizedText(
      'heardFromOther',
      en: 'Somewhere else',
      translations: {'uk': 'Деінде'},
    ),
    LocalizedText(
      'readyTitle',
      en: 'You are all set',
      translations: {'uk': 'Усе готово'},
    ),
    LocalizedText(
      'ready',
      en: 'Enjoy the app.',
      translations: {'uk': 'Приємного користування!'},
    ),
    LocalizedText(
      'place',
      en: 'Page #page of #count',
      translations: {'uk': 'Сторінка #page з #count'},
    ),
    LocalizedText('skip', en: 'Skip', translations: {'uk': 'Пропустити'}),
    LocalizedText('next', en: 'Next', translations: {'uk': 'Далі'}),
    LocalizedText('done', en: 'Get started', translations: {'uk': 'Почати'}),
  ]);

  /// The name of the route of the screen, the target of the guard.
  static const _route = 'onboarding';

  /// The file with `onboardingStatus`, the function of the guard, the
  /// events of the answers and the restorer.
  static const _status = ImportRef.app(
    'features/onboarding/onboarding_status.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Onboarding on the first launch of the app',
        kind: ModuleKinds.feature,
        providers: [RoleProvider.plain(onboardingScreenRole)],
        requires: {preferencesRole},
        uses: {localizationRole},
        feeds: {stateManagementRole, analyticsRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(
          onboardingBundle,
          vars: {
            'completed_key': SmfNames.dartString(completedKey),
            'answers_key': SmfNames.dartString(answersKey),
            'symbol': SmfNames.dartString(
              SmfNames.elementSymbolOf(context.appName),
            ),
            ...localizationRole.varsOf(id, texts),
          },
        ),
        routerRole.data(
          const RoutesData(
            [
              Route(
                '/',
                name: _route,
                screen: ScreenRef(
                  'OnboardingScreen',
                  import: ImportRef.app(
                    'features/onboarding/onboarding_screen.dart',
                  ),
                ),
              ),
            ],
            guards: [
              RouteGuard(
                name: 'firstRun',
                allows: FunctionRef('onboardingCompleted', import: _status),
                redirectTo: _route,
                stage: GuardStage.welcome,
              ),
            ],
          ),
        ),
        onboardingScreenRole.data(const OnboardingScreenRoute(_route)),
        const SocketContribution.item(
          PreferencesRole.restorers,
          Fragment('restoreOnboarding', imports: [_status]),
        ),
        localizationRole.data(texts),
        stateManagementRole.data(completedState),
        analyticsRole.data(answeredEvents),
        analyticsRole.data(answerProperties),
        AppEntryRole.agentSections.entry(agentHeading, AgentNote(agentNote)),
      ];
}
