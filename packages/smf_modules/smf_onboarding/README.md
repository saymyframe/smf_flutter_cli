# smf_onboarding

The SMF module of the onboarding of the app. It is a feature: a screen with its route, which the module that provides the router renders, and a guard of the routes, which that module asks.

On its first launch, the app shows the onboarding in place of every other screen. The onboarding has three pages: a welcome with the name of the app, a question whose answer the app remembers, and a page that ends it. The first and the last page are a picture with a title and a text below it. The picture is a cell of the periodic table among smaller cells, over a grid that fades at its edges. The cell of the first page has the symbol of the app, which SMF makes from its name: `Ma` for `my_app`. The cell of the last page has an icon.

Skip is above the pages. Below them are a mark for each page and one button of the whole width: Next, and Get started on the last page, where Skip is gone. Skip and Get started finish the onboarding. The app then shows the screen that it starts on, and later launches start there.

The question is "How did you hear about us?", with five answers below it. The user taps one of them, or none: Next goes on either way, and a tap on another answer changes the choice. It is an example, so edit it, delete it or add questions of your own. See [Ask your own questions](#ask-your-own-questions).

The module provides the onboarding screen role, so other modules can add steps to the onboarding, such as a page that asks for a permission. Each step gets a page of its own before the last page, in the same look as the others, with the icon of the step in the cell. On the page of a step, the button below the pages runs the action of the step. It spins until the action is done, or is disabled until then on a device that asks for less motion. Then it shows the next page, also when the action fails. A tap while the pages turn does nothing, so a quick double tap on Next does not run the action of the step whose page is coming in. A step can have a second button below it, such as Not now, which goes on without the action. Skip skips the steps too. The template of the role writes the steps into `lib/core/onboarding/onboarding_steps.dart` as the list `appOnboardingSteps`, and the screen reads them from there. When the screen opens, it asks each step once whether to show it.

While the pages turn, the cells move at different speeds, the background blends into the colour of the last page, and the marks follow. No animation runs without end, so a widget test that waits for the screen with `pumpAndSettle()` returns. On a device that asks for less motion, the cells are there at once and Next shows the next page without the turn.

The module generates five files in `lib/features/onboarding/`:

- `onboarding_screen.dart` has `OnboardingScreen`, at `/onboarding`, which shows the pages and the steps one at a time, with Skip, the marks and the buttons around them.
- `onboarding_pages.dart` has the pages: the list that `onboardingPages()` returns, and `OnboardingPage`, the widget of a page, which takes a `symbol` or an `icon` for its cell, a title and a text. Replace the pages with your own, and the screen keeps what is around them. The screen puts an `OnboardingPageScope` around each page. Its `turned` tells how far the pages are turned away from the page, and its `position` notifies while they turn, so a page of your own can move with them, as `OnboardingPage` does.
- `onboarding_question_page.dart` has `OnboardingQuestionPage`, the widget of a page with a question, and `OnboardingAnswer`, an answer to it.
- `onboarding_answers.dart` has `onboardingAnswers`, the answers that the user chose.
- `onboarding_status.dart` has `onboardingStatus`, which knows whether the user has finished the onboarding. Its `complete()` finishes the onboarding at once and saves that, and its `restart()` starts it again.

The screen does not navigate. The guard keeps the user in the onboarding until it is finished, and the router leaves it then. The guard has the stage `welcome`. In an app with another guard that asks who the user is, such as the guard of a sign-in, the onboarding comes first, whichever order the modules were named in.

To show the onboarding again, call `onboardingStatus.restart()`, for example where the user taps a row of the settings. The app shows the onboarding at once, in place of the screen that the user is on, and saves that it is not finished. Once the user finishes it again, they are back on the screen that they were on. From a page pushed over another screen, they come back to the screen below the pushed pages. The answers to the questions stay, and their pages show them as chosen. Do not navigate to `/onboarding` to show it: the guard decides when the app shows the onboarding. Once the onboarding is finished, a navigation to that route, such as a link, shows the screen that the app starts on, or the screen of another guard of the app while that one does not allow.

While you edit the pages, the app shows the onboarding once for each install. To see it again, clear the data of the app or install it anew. For the time being, you can also call `onboardingStatus.restart()` in `main()` after `bootstrap()`. Before `bootstrap()` the call has no lasting effect, because the start-up takes what the preferences have saved.

The module requires a module that provides the preferences, which remember that the onboarding is finished. The app saves it under `onboarding.completed` and reads it before its first frame, so a later launch never shows the onboarding first. An answer to a question is saved as soon as the user chooses it, under `onboarding.answers`. Nothing else is saved before the user finishes: an app that is closed in the middle of the onboarding starts it from its first page the next time, with the answers still chosen.

The page that the user sees is the state of a `PageController` in the screen, so the module works with any module that manages state, or with none. It adds no package to the app.

In an app with a module that manages state, a widget can follow whether the onboarding is finished through that module too: the module gives it `onboardingCompleted()`, the function that the guard asks, and the state manager follows `onboardingStatus.completed` in a value of its own, which the guide for coding agents of the app names. Code still finishes or restarts the onboarding only through `onboardingStatus`.

The screen takes its colours and its text styles from the theme of the app, in its light and in its dark mode, so it follows a theme of your own. It names no font but the monospaced one of the device, for the number in a cell.

On a low screen, that of a phone on its side, Skip, the marks and the buttons are beside the page, which has the whole height there. A page scrolls when it is too small for what it shows, as with a large text size on a small phone. Skip grows with the text size of the device, but the labels of the buttons below the pages grow only by half, so the pages keep some room on a small phone. The title of a page is large already, so it also grows only by half. Titles, the texts of the pages and the labels of the buttons break between words and never inside one: a text whose longest word would not fit is as large as that word allows. The letters and the number in a cell keep their size, since they are part of the picture. A screen reader announces the title of each page as a heading and passes over the picture. When the page changes, it says the title of the page that shows and its place, such as "Page 2 of 5", and its focus stays where it was, on Next for example. The marks below the pages say the same when the focus is on them. Of the answers to a question, it says which one is chosen: TalkBack reads each as a radio button that is checked or not, and VoiceOver reads the chosen one as a selected button.

The texts of the screen are in English and in Ukrainian. In an app with a module that provides localization, they follow the language of the app. An app without such a module shows them in English.

## Ask your own questions

A question is a page in the list of `onboarding_pages.dart`:

```dart
OnboardingQuestionPage(
  id: 'goal',
  question: 'What is your goal?',
  answers: [
    OnboardingAnswer(
      id: 'learn',
      label: 'Learn something new',
      icon: Icons.school_outlined,
    ),
    OnboardingAnswer(
      id: 'relax',
      label: 'Relax',
      icon: Icons.self_improvement,
    ),
  ],
),
```

The app reads the answer by the id of the question:

```dart
final goal = onboardingAnswers.value['goal'];
```

It is the id of the chosen answer, such as `learn`, or `null` while the user has chosen none. `onboardingAnswers` is a `ValueListenable`, so a widget or a service can follow it.

- Give each question an id of its own: two questions with one id would share their answer.
- Keep the ids of a question and of its answers when you reword or translate their texts. The app finds the answers that its users chose earlier only by these ids. A question that asks something else gets a new id.
- An id is in lower snake_case. That of a question starts with a letter, has 24 characters at most and does not start with `firebase_`, `google_` or `ga_`. That of an answer has 36 at most and may start with a digit, such as `18_24`. These are the limits of a user property of Google Analytics, which an answer is in an app with analytics.
- A question has two answers or more.
- The app checks these rules in debug mode, and shows what is wrong in place of the page or of the onboarding.
- Ask nothing about health, religion, politics or other sensitive data.
- Name each question in the privacy policy of the app, with what you use its answers for.

### The answers in your analytics

In an app with a module that provides analytics, the app sends the answers there on its own:

- Each answer is a user property. Its name is the id of the question and its value is the id of the answer, such as `heard_from` with the value `friend`. The app sets it as soon as the user chooses an answer, also when the user never finishes the onboarding, sets it again when the user chooses another one, and at each start.
- Once the user finishes the onboarding, with Get started or with Skip, the app logs the event `onboarding_answered` for each answer, with the parameters `question` and `answer`. A provider may hold user properties until your code tells it who the user is, but the event does not wait for that. A user who goes through the onboarding again after `restart()` sends the events again.

While the collection of analytics is off, the app sends neither. It sets the user properties once your code turns collection on, but an event from before that is lost. So in an app that asks for consent, ask before the onboarding is finished, such as on a page of it, and go on only once collection is on. The section Analytics of the README of the app lists what the app sends, for your privacy policy.

The app keeps the answers to a question that you delete, and still sends them for the users who gave them. Drop them with a call at each start, after `bootstrap()`, or keep the question in your privacy policy:

```dart
await onboardingAnswers.forget('heard_from');
```

An app without such a module sends the answers nowhere. They are in its preferences, which a backup of the device carries. The module generates the same files either way: `onboardingEvents()` and `onboardingUserProperties()` have the events and the answers for whoever listens, and know nothing of analytics.

## Use with the SMF CLI

`smf create` asks which module provides the onboarding screen. To choose this one without the question, here with a start screen:

```bash
smf create my_app -m home,onboarding
```

The module requires a router and preferences, and `smf create` adds each when only one module provides it.

You don't add this package to an app yourself: `smf create` of the [SMF CLI](https://pub.dev/packages/smf_flutter_cli) puts what the module generates into the app.

SMF generates apps for Flutter 3.44 or newer and Dart 3.12 or newer. It is tested on macOS, Linux and Windows.

## Documentation

- [The onboarding module](https://doc.saymyframe.com/modules/onboarding)
- [Navigation](https://doc.saymyframe.com/guides/navigation)
