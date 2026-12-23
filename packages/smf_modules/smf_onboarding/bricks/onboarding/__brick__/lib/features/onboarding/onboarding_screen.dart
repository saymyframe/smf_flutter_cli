import 'dart:math' show min;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/onboarding/onboarding_steps.dart';
import 'onboarding_pages.dart';
import 'onboarding_question_page.dart';
import 'onboarding_status.dart';

/// The onboarding of the app, which the app shows on its first launch in
/// place of every other screen: the pages of [onboardingPages], with the
/// steps that the modules of the app add, [appOnboardingSteps], before the
/// last of them. Skip is above the pages, and below them are a mark for
/// each page and a button that leads to the next page and, on the last
/// one, into the app. On a low screen, that of a phone on its side, they
/// are beside the pages, which have the whole height then.
///
/// A step is a page in the look of the others, with the icon of the step
/// in its cell. On the page of a step, the button below the pages is the
/// action of the step: it calls the function of the step, spins until the
/// future of that function completes, or takes no tap until then in an app
/// that asks for less motion, and then shows the next page, also when the
/// future fails. A step may have a second button below it, which
/// goes on without the action. Skip skips the steps too. The buttons below
/// the pages act only on the page that the user has settled on: a tap
/// while the pages turn, such as the second tap of a double tap on Next,
/// does nothing.
///
/// The marks say in words, for a screen reader, which page the user sees:
/// its title and its place among the pages. The screen reader reads them
/// aloud when the page changes, wherever its focus is, so a user who stays
/// on Next hears that another page shows.
///
/// Skip and the last button finish the onboarding. The screen does not
/// navigate, and nothing navigates to it: the router shows it while the
/// onboarding is not finished, and then the screen that the app starts on.
/// The next launches of the app start there.
///
/// A navigation to the route of the screen once the onboarding is
/// finished, such as a link, shows the screen that the app starts on too,
/// or the target of another guard of the app while that one does not
/// allow. Only [OnboardingStatus.restart] shows the onboarding again.
{{{smf_router__screen_annotations__onboarding__onboarding_screen}}}
class OnboardingScreen extends StatefulWidget {
  /// Creates the screen.
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();

  /// The steps that the screen shows: those of [appOnboardingSteps] whose
  /// showIf keeps them when the screen opens. A step stays while the
  /// screen is shown, also once its showIf would leave it out.
  late final List<OnboardingStep> _steps = [
    for (final step in appOnboardingSteps)
      if (step.showIf?.call() ?? true) step,
  ];

  /// How far the user has turned the pages, in pages, as
  /// [OnboardingPageScope.position] says. All that the screen shows of the
  /// pages follows from it, so what is on them, beside them and below them is
  /// always that of one page. [_readPosition] takes it from the pages.
  final _position = ValueNotifier<double>(0);

  /// The index of the page that the user sees.
  int get _page => _position.value.round();

  /// Skip, the pages, and the marks with the buttons, which are the same
  /// ones when the phone turns and the screen lays them out in another way:
  /// each keeps its state and the focus. The element that a screen reader
  /// finds each of them in has to stay too: the engine of Flutter for iOS
  /// before 3.47.9 loses the place of an element that goes into another one.
  final _skipKey = GlobalKey();
  final _pagesKey = GlobalKey();
  final _controlsKey = GlobalKey();

  /// The turn of the pages that a button started, until they rest again.
  _Turn? _turn;

  /// Whether the pages have turned since the screen opened. A screen reader
  /// reads the screen that opens anyway, so the marks tell it on their own
  /// only of the pages after that.
  var _turned = false;

  /// Whether the action of a step runs: until its future completes, the
  /// pages stay where they are and the buttons of the step take no tap.
  var _running = false;

  @override
  void dispose() {
    _controller.dispose();
    _position.dispose();
    super.dispose();
  }

  /// Shows the page after the one that the user sees.
  void _next() => _turnTo(_page + 1);

  /// Turns the pages to the page at [page]: at once in an app that asks for
  /// less motion.
  Future<void> _turnTo(int page) async {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(page);
    } else {
      final turn = _Turn(page, _controller.position.viewportDimension);
      setState(() {
        _turn = turn;
        _turned = true;
      });
      // Completes once the pages rest, or once the user takes hold of them.
      await _controller.animateToPage(
        page,
        duration: Durations.long2,
        curve: Easing.emphasizedDecelerate,
      );
      if (!mounted || _turn != turn) return;
      setState(() => _turn = null);
    }
    // Pages that have no width turn without a scroll, which would tell of it.
    // They have none while a screen of a step covers them and the user turned
    // a phone with a cut-out: until that screen closes, they are laid out in
    // the width of the upright phone, less the insets and the buttons of the
    // phone on its side.
    _readPosition();
  }

  /// Takes the position of the pages from their controller. The screen does
  /// so each time that something may have moved them: a scroll, a turn that a
  /// button started, or a layout in another size.
  void _readPosition() {
    final before = _page;
    _position.value = _controller.page!;
    if (_page == before) return;
    HapticFeedback.selectionClick();
    setState(() => _turned = true);
  }

  /// Reads the position of the pages once they scrolled or were laid out in
  /// another size.
  ///
  /// Starts their turn again when their width changes on the way, as when the
  /// user turns the phone. A turn runs to the place that its page had in the
  /// width at its start, which is that of another page in the new width. The
  /// width may also change while a screen of a step covers the pages: they
  /// get it only once that screen closes, after [_run] started the turn.
  bool _onPages(Notification notification) {
    final width = switch (notification) {
      ScrollUpdateNotification(depth: 0, :final metrics) ||
      ScrollMetricsNotification(
        depth: 0,
        :final metrics,
      ) => metrics.viewportDimension,
      _ => null,
    };
    if (width == null) return false;
    _readPosition();
    if (_turn case final turn? when turn.width != width) _turnTo(turn.page);
    return false;
  }

  /// Whether the pages rest on the page at [page]: the user has settled on
  /// it, and the pages neither turn nor stand between two pages.
  bool _restsOn(int page) =>
      _page == page &&
      !_controller.position.isScrollingNotifier.value &&
      ((_controller.page ?? -1) - page).abs() < 0.01;

  /// What a press of a button below the pages does that was built for the
  /// page at [page]: [action] while the pages rest on that page, and nothing
  /// while they turn. The button has the label of the next page from half
  /// of a turn on, so the second tap of a double tap on Next would otherwise
  /// take the button of a page that the user has not read yet, such as the
  /// action of a step, which may ask for a permission, or Get started.
  ///
  /// Nor does it do anything while the action of a step runs. The buttons of
  /// the step change only with the next frame, so a second tap may come
  /// before: it would call the action again, or go on without waiting for it.
  VoidCallback _onPage(int page, VoidCallback action) => () {
    if (!_running && _restsOn(page)) action();
  };

  /// Calls the action of [step] with the context of the screen, and shows
  /// the next page once its future completes, also when it fails: the error
  /// goes on to the handlers of the errors of the app that nothing caught.
  Future<void> _run(OnboardingStep step) async {
    setState(() => _running = true);
    try {
      await step.run(context);
    } finally {
      if (mounted) {
        setState(() => _running = false);
        _next();
      }
    }
  }

  /// What a screen reader says of the page at [index] of [pages]: its title,
  /// unless it is a page of another kind, and its place among the pages.
  String _placeOf(List<Widget> pages, int index) {
    final title = switch (pages.elementAtOrNull(index)) {
      OnboardingPage(:final title) => title,
      OnboardingQuestionPage(:final question) => question,
      _ => null,
    };
    final place = {{{text_place}}}
        .replaceFirst('#page', '${index + 1}')
        .replaceFirst('#count', '${pages.length}');
    return [?title, place].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final own = onboardingPages(context);
    assert(
      OnboardingQuestionPage.problemIn(own) == null,
      OnboardingQuestionPage.problemIn(own),
    );
    // The steps come before the last page of the list.
    final first = own.isEmpty ? 0 : own.length - 1;
    final pages = [
      ...own.take(first),
      for (final step in _steps)
        OnboardingPage(
          icon: step.icon,
          title: step.title(context),
          text: step.text(context),
        ),
      ...own.skip(first),
    ];
    final isLast = _page == pages.length - 1;
    // The step whose page the user sees, if it is one.
    final step = _page >= first && _page < first + _steps.length
        ? _steps[_page - first]
        : null;
    // While the action of a step runs, its button spins, but not in an app
    // that asks for less motion, where it takes no tap instead.
    final spins = _running && !MediaQuery.disableAnimationsOf(context);
    // What the button below the pages does, and what it says.
    final VoidCallback? onPressed;
    final String label;
    if (step == null) {
      onPressed = _onPage(_page, isLast ? onboardingStatus.complete : _next);
      label = isLast ? {{{text_done}}} : {{{text_next}}};
    } else {
      // A button that spins keeps its colour and does nothing.
      onPressed = _running
          ? (spins ? () {} : null)
          : _onPage(_page, () => _run(step));
      label = step.action(context);
    }
    // The steps with a second button, which is below the button of the
    // pages while the page of its step is shown.
    final withLater = [
      for (final other in _steps)
        if (other.later != null) other,
    ];
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // How long Skip and the label of the button take to change with the
    // page: no time in an app that asks for less motion.
    final fade = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Durations.short4;
    // The colour that the background has reached on the last page.
    final end = Color.alphaBlend(
      colors.secondaryContainer.withValues(alpha: 0.6),
      colors.surface,
    );
    final size = MediaQuery.sizeOf(context);
    final low = OnboardingPageScope.isLow(size);
    final skip = ConstrainedBox(
      key: _skipKey,
      constraints: const BoxConstraints(minHeight: 48),
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          // Skip fades away on the last page, where a tap no
          // longer reaches it, and is gone once it has faded.
          child: IgnorePointer(
            ignoring: isLast,
            child: AnimatedSwitcher(
              duration: fade,
              child: isLast
                  ? const SizedBox.shrink()
                  : TextButton(
                      onPressed: onboardingStatus.complete,
                      child: OnboardingWords({{{text_skip}}}),
                    ),
            ),
          ),
        ),
      ),
    );
    // The pages stay where they are while the action of a step runs.
    final shown = IgnorePointer(
      key: _pagesKey,
      ignoring: _running,
      child: NotificationListener(
        onNotification: _onPages,
        child: PageView(
          controller: _controller,
          children: [
            for (final (index, page) in pages.indexed)
              OnboardingPageScope(
                index: index,
                position: _position,
                child: page,
              ),
          ],
        ),
      ),
    );
    final controls = Padding(
      // Beside the page, whose own margin is between the two.
      padding: EdgeInsetsDirectional.fromSTEB(low ? 0 : 28, 20, 28, 16),
      // The labels of the buttons grow only by half with the text
      // size of the device: the pages take the room that the
      // buttons leave, and would have none left on a small phone.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.5,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: _PageMarks(
                position: _position,
                count: pages.length,
                // From the tap on Next on, and not from half of
                // the turn, so that a page is said only once also
                // after a screen of a step that covered the pages.
                label: _placeOf(pages, _turn?.page ?? _page),
                announces: _turned,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: onPressed,
              child: AnimatedSwitcher(
                duration: fade,
                // The fade that the switcher has anyway, but without the key
                // of the label. A finger around the middle between two pages
                // changes the label back and forth before the labels before
                // it are gone, and two of them would have the same key.
                transitionBuilder: (child, animation) =>
                    FadeTransition(opacity: animation, child: child),
                child: _ButtonLabel(
                  label,
                  spins: spins,
                  key: ValueKey<Object>(step ?? isLast),
                ),
              ),
            ),
            // The second button of a step, in a place of the height
            // of the tallest of them, so that the pages keep their
            // height from page to page. Only the one of the step
            // whose page is shown is on the screen: the others take
            // no tap and no focus.
            if (withLater.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: IndexedStack(
                  alignment: Alignment.center,
                  index: step?.later == null
                      ? withLater.length
                      : withLater.indexOf(step!),
                  children: [
                    for (final other in withLater)
                      TextButton(
                        onPressed: _running
                            ? null
                            : _onPage(_page, _next),
                        child: OnboardingWords(
                          other.later!(context),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    const SizedBox.shrink(),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    // Beside the page of a low screen, the controls scroll when the text is
    // too large for the height. Below the pages, the view is as high as the
    // controls and has nothing to scroll. It is there too, since it is the
    // element that a screen reader finds them in. The page is the primary view
    // to scroll: Page Down of a keyboard finds only one.
    final scrollable = Actions(
      key: _controlsKey,
      actions: {ScrollIntent: _ScrollPageAction(_pagesKey)},
      child: SingleChildScrollView(
        primary: false,
        reverse: true,
        child: controls,
      ),
    );
    return Scaffold(
      body: ValueListenableBuilder(
        valueListenable: _position,
        builder: (context, position, child) => ColoredBox(
          color: Color.lerp(
            colors.surface,
            end,
            pages.length < 2 ? 0 : (position / (pages.length - 1)).clamp(0, 1),
          )!,
          child: child,
        ),
        child: SafeArea(
          child: low
              ? Row(
                  children: [
                    Expanded(child: shown),
                    SizedBox(
                      width: min(300, size.width * 0.4),
                      child: Column(
                        children: [
                          skip,
                          Expanded(child: scrollable),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(children: [skip, Expanded(child: shown), scrollable]),
        ),
      ),
    );
  }
}

/// A turn of the pages to the page at [page], which started when they were
/// [width] wide.
class _Turn {
  const _Turn(this.page, this.width);

  final int page;
  final double width;
}

/// Scrolls the page that the user sees, which is in [pages], as if the focus
/// of the keyboard were on no control: with the focus on a button below the
/// pages, Page Down would scroll the view that the button is in. It scrolls
/// nothing while the pages turn, when two of them are there to scroll.
class _ScrollPageAction extends ScrollAction {
  _ScrollPageAction(this.pages);

  final GlobalKey pages;

  @override
  bool isEnabled(ScrollIntent intent, [BuildContext? context]) =>
      switch (pages.currentContext) {
        final context? =>
          PrimaryScrollController.maybeOf(context)?.positions.length == 1,
        _ => false,
      };

  @override
  void invoke(ScrollIntent intent, [BuildContext? context]) =>
      super.invoke(intent, pages.currentContext);
}

/// The label of the button below the pages, or what spins in its place
/// while the action of a step runs.
class _ButtonLabel extends StatelessWidget {
  const _ButtonLabel(this.label, {required this.spins, super.key});

  final String label;
  final bool spins;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      // The label keeps its place, so that the button keeps its size.
      // It may take two lines, as beside the page of a low screen.
      Visibility.maintain(
        visible: !spins,
        child: OnboardingWords(label, textAlign: TextAlign.center),
      ),
      if (spins)
        // In the colour that the button gives its label.
        SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: DefaultTextStyle.of(context).style.color,
          ),
        ),
    ],
  );
}

/// A mark for each of [count] pages, with the one of the page that the user
/// sees stretched and in the primary colour. The marks follow the [position]
/// of the pages while they turn. For a screen reader, they are one element
/// that says [label], and that it reads aloud when [label] changes if it
/// [announces].
class _PageMarks extends StatelessWidget {
  const _PageMarks({
    required this.position,
    required this.count,
    required this.label,
    required this.announces,
  });

  final ValueListenable<double> position;
  final int count;
  final String label;
  final bool announces;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      // The way to announce a change on both platforms: Android has given up
      // announcements that an app sends on its own, and moving the focus to
      // the page would take it from the button.
      liveRegion: announces,
      label: label,
      child: ValueListenableBuilder(
        valueListenable: position,
        builder: (context, position, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < count; index++)
              _mark(
                colors,
                // How much the mark is that of the page on the screen.
                (1 - (position - index).abs()).clamp(0, 1),
              ),
          ],
        ),
      ),
    );
  }

  /// A mark that is [current] of the way from that of another page to that
  /// of the page on the screen.
  Widget _mark(ColorScheme colors, double current) => Container(
    margin: const EdgeInsets.only(right: 6),
    height: 8,
    width: lerpDouble(8, 28, current),
    decoration: BoxDecoration(
      color: Color.lerp(
        colors.onSurface.withValues(alpha: 0.16),
        colors.primary,
        current,
      ),
      borderRadius: BorderRadius.circular(4),
    ),
  );
}
