import 'package:smf_contracts/smf_contracts.dart';

/// The heading of the section of the module in the guide for coding agents
/// of the app.
const agentHeading = 'Onboarding';

/// The note of the module in the guide for coding agents: what shows the
/// onboarding, where its pages, its questions with their answers, its steps and
/// its status are, what holds for a question, what an app with analytics sends
/// of the answers, when an event is lost, what becomes of the answers to a
/// deleted question, what the screen keeps around the pages, how a screen
/// reader learns which page shows, why the animations
/// of a page end, how code finishes the onboarding and starts it again, and
/// what a test of another screen does about it.
///
/// What a router does with a guard of the routes is for the router role to
/// tell, in its own section of the guide, which every app with the module
/// has.
const agentNote = '''
- On the first launch, the guard `onboarding.firstRun` of `${RouterRole.routeGuards}` shows `OnboardingScreen` of `lib/features/onboarding/onboarding_screen.dart`, the route `onboarding.onboarding` at `/onboarding`, in place of every other screen. So no code navigates to the onboarding or away from it. Once the onboarding is finished, a navigation to that route, such as a link, shows the screen that the app starts on, or the `redirectTo` of another guard while that one does not allow.
- The pages of the onboarding are the list that `onboardingPages()` returns in `lib/features/onboarding/onboarding_pages.dart`, in the order the user goes through them. To add or reorder a page, change that list. A page is any widget, such as an `OnboardingPage` with a `symbol` or an `icon` for its cell, or an `OnboardingQuestionPage`. The screen keeps Skip above the pages, and below them a mark for each page and its button, which is Next and, on the last page, Get started. On a low screen, such as that of a phone on its side, they are beside the pages, so a page of your own scrolls when it needs more than about 300 points of height.
- Before the last page of that list, the screen shows the steps of `${OnboardingScreenRole.appOnboardingSteps}` in `${OnboardingScreenRole.stepsFile}`, each on an `OnboardingPage` with the icon of the step. On the page of a step, the button below the pages is the action of the step. It spins while its `run` runs, or is disabled then in an app that asks for less motion. The `later` of the step is a second button below it, and Skip skips the steps too.
- The marks tell a screen reader which page shows: the title of an `OnboardingPage` or the question of an `OnboardingQuestionPage`, and the place of the page among the pages. A page of another kind has its place alone. They are a live region, which the screen reader reads aloud when the page changes. So announce no page a second time with `SemanticsService`, and do not move the focus to it.
- An `OnboardingQuestionPage` of `lib/features/onboarding/onboarding_question_page.dart` asks a question with two or more answers, of which the user chooses one or none. The question `heard_from` is an example: edit it, delete it, or add another one with an `id` of its own. The app reads an answer with `onboardingAnswers.value['heard_from']` of `lib/features/onboarding/onboarding_answers.dart`, which is `null` without one and notifies its listeners of a change. It saves the answers in the preferences under `onboarding.answers`, and `restart()` keeps them.
- Keep the ids of a question and of its answers when their texts change, since the app knows the answers of its users by them, and give a question that asks something else a new id. An id is in lower snake_case. That of a question starts with a letter and has 24 characters at most, and that of an answer has 36 at most and may start with a digit. Ask nothing about health, religion, politics or other sensitive data, and name each question in the privacy policy of the app.
- In an app with analytics, each answer goes there on its own: as a user property with the id of the question as its name and that of the answer as its value, as soon as the user chooses it and at each start, and, once the onboarding is finished, as the event `onboarding_answered` with the parameters `question` and `answer`. So never log an answer a second time. `onboardingUserProperties()` of `lib/features/onboarding/onboarding_answers.dart` and `onboardingEvents()` of `lib/features/onboarding/onboarding_status.dart` give them to whoever listens. In an app without analytics nobody does, and the app sends the answers nowhere.
- While the collection of analytics is off, the event is lost, not kept. In an app that asks for consent, ask before the onboarding is finished, such as on a page of it, and go on only once the call that turns collection on completed.
- The app keeps the answers to a question that you delete, and with analytics still sends them. Drop them with `onboardingAnswers.forget('<id>')` after `bootstrap()`, or keep the question in the privacy policy.
- The pages animate when they are first shown and while they turn, and each of these animations ends. Keep it so in a page of your own: a test that waits for the app to settle with `pumpAndSettle()` never ends on a screen that animates without end.
- `onboardingStatus` in `lib/features/onboarding/onboarding_status.dart` has what the guard reads, and saves it in the preferences under `onboarding.completed`. Its `complete()`, which Skip and the button on the last page call, finishes the onboarding, and its `restart()` starts it again. Nothing else shows the onboarding again: call `restart()` where the user asks to see it, and do not navigate. The router shows the onboarding and, once it is finished, the screen that the user was on, or the screen below the pages pushed over it.
- In a test that starts the app to check another screen, call `onboardingStatus.complete()` before the app starts. It saves nothing then, and the app does not show the onboarding.
''';
