import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'onboarding_question_page.dart';

/// The pages of the onboarding, in the order in which the user goes through
/// them: a welcome with the name of the app, a question whose answer the app
/// remembers, and a page that ends it.
///
/// To change what the onboarding shows, change this list. A page is any
/// widget, such as an [OnboardingPage] or an [OnboardingQuestionPage]. The
/// screen of the onboarding shows them one at a time, with Skip above them
/// and, below them, a mark for each page and the button that leads on.
/// Before the last page of the list, it shows the steps that the modules of
/// the app add to the onboarding, each on an [OnboardingPage] with the icon
/// of the step.
///
/// The question is an example: edit it, delete it, or add another one with
/// an id of its own. The app reads the answer with
/// `onboardingAnswers.value['heard_from']`. Keep the ids when the texts
/// change, and give a question that asks something else a new id. Ask for no
/// sensitive data, such as the health, the religion or the politics of the
/// user, and name each question in the privacy policy of the app. In an app
/// with analytics, the answers go there too.
///
/// The app keeps the answers to a question that you delete, and in an app
/// with analytics still sends them. Drop them with
/// `onboardingAnswers.forget('heard_from')` after `bootstrap()`, or keep the
/// question in the privacy policy.
List<Widget> onboardingPages(BuildContext context) => [
  OnboardingPage(
    symbol: {{{symbol}}},
    title: '{{app_name.titleCase()}}',
    text: {{{text_welcome}}},
  ),
  OnboardingQuestionPage(
    id: 'heard_from',
    question: {{{text_heard_from}}},
    answers: [
      OnboardingAnswer(
        id: 'store',
        label: {{{text_heard_from_store}}},
        icon: Icons.storefront_outlined,
      ),
      OnboardingAnswer(
        id: 'friend',
        label: {{{text_heard_from_friend}}},
        icon: Icons.people_alt_outlined,
      ),
      OnboardingAnswer(
        id: 'social',
        label: {{{text_heard_from_social}}},
        icon: Icons.forum_outlined,
      ),
      OnboardingAnswer(
        id: 'search',
        label: {{{text_heard_from_search}}},
        icon: Icons.search_rounded,
      ),
      OnboardingAnswer(
        id: 'other',
        label: {{{text_heard_from_other}}},
        icon: Icons.more_horiz_rounded,
      ),
    ],
  ),
  OnboardingPage(
    icon: Icons.check_rounded,
    title: {{{text_ready_title}}},
    text: {{{text_ready}}},
  ),
];

/// What a page of the onboarding knows of the pages around it: its place
/// among them, and how far the user has turned them. The screen of the
/// onboarding puts one around each page, so that the parts of a page can move
/// at their own pace while the pages turn.
class OnboardingPageScope extends InheritedWidget {
  /// Creates the scope of the page at [index].
  const OnboardingPageScope({
    required this.index,
    required this.position,
    required super.child,
    super.key,
  });

  /// The place of the page among the pages, from zero.
  final int index;

  /// How far the user has turned the pages, in pages: zero on the first
  /// page, one on the second, and a fraction in between while they turn.
  ///
  /// The screen of the onboarding tells it, and not the controller of the
  /// pages, whose page is a wrong one while the pages are laid out in another
  /// size, as when the user turns the phone. A page builds its parts for the
  /// new size just then.
  final ValueListenable<double> position;

  /// The scope of the page around [context], or `null` for a page that is
  /// shown outside the screen of the onboarding.
  static OnboardingPageScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OnboardingPageScope>();

  /// Whether a screen of [size] is low, as that of a phone on its side is,
  /// and wide enough for a page with the buttons beside it.
  static bool isLow(Size size) => size.height < 480 && size.width >= 560;

  /// How far the pages are turned away from this page: zero while it is the
  /// one on the screen, up to one once the user has turned on to the next
  /// page, and down to minus one before the user has reached it.
  double get turned => (position.value - index).clamp(-1, 1);

  @override
  bool updateShouldNotify(OnboardingPageScope oldWidget) =>
      oldWidget.index != index || oldWidget.position != position;
}

/// A page of the onboarding: a cell of the periodic table with [symbol] or
/// [icon], among smaller cells, and a title and a text below them. The
/// cells and the texts move at their own pace while the pages turn. The
/// cells have the room that the texts leave, and get smaller on a small
/// phone. The page scrolls when it is too small for the texts even so, as
/// with a large text size, and the texts keep their words whole. A screen
/// reader announces the title as a header, and passes over the cells, which
/// are a picture.
class OnboardingPage extends StatelessWidget {
  /// Creates the page.
  const OnboardingPage({
    required this.title,
    required this.text,
    this.symbol,
    this.icon,
    super.key,
  }) : assert(symbol != null || icon != null, 'A page shows one of them.');

  /// The letters in the cell of the page, as an element has a symbol.
  final String? symbol;

  /// The icon in the cell of the page, when it has no [symbol].
  final IconData? icon;

  /// The title of the page.
  final String title;

  /// What the page says below its title.
  final String text;

  /// How far the texts keep from the sides of the page.
  static const double _sides = 28;

  @override
  Widget build(BuildContext context) {
    final scope = OnboardingPageScope.maybeOf(context);
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // The texts, built once for a width and not on each frame while the
        // pages turn, since measuring their words takes time.
        final texts = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              headingLevel: 1,
              // The title is large already, so it grows only by half with
              // the text size of the device.
              child: OnboardingWords(
                title,
                style: theme.textTheme.displaySmall,
                maxScaleFactor: 1.5,
                width: constraints.maxWidth - 2 * _sides,
              ),
            ),
            const SizedBox(height: 12),
            OnboardingWords(
              text,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              width: constraints.maxWidth - 2 * _sides,
            ),
          ],
        );
        if (scope == null) {
          return _build(constraints, texts, turned: 0, index: 0);
        }
        return AnimatedBuilder(
          animation: scope.position,
          child: texts,
          builder: (context, texts) => _build(
            constraints,
            texts!,
            turned: scope.turned,
            index: scope.index,
          ),
        );
      },
    );
  }

  /// The page at [index] in [constraints], with [texts] below its cells,
  /// while the pages are [turned] away from it.
  Widget _build(
    BoxConstraints constraints,
    Widget texts, {
    required double turned,
    required int index,
  }) {
    // The texts leave faster than the page, and fade as they go.
    final shown = (1 - turned.abs() * 1.6).clamp(0.0, 1.0);
    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: IntrinsicHeight(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ConstrainedBox(
                  // The cells have the room that the texts leave, and give way
                  // to them down to this height, so that the title shows at
                  // once on a small phone too.
                  constraints: const BoxConstraints(minHeight: 120),
                  child: Stack(
                    children: [
                      // Positioned, so that the page does not ask for the
                      // height that the cells would like to have.
                      Positioned.fill(
                        child: ExcludeSemantics(
                          child: _Cells(
                            mirrored: index.isOdd,
                            turned: turned,
                            number: index + 1,
                            symbol: symbol,
                            icon: icon,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(_sides, 8, _sides, 8),
                child: Opacity(
                  opacity: shown,
                  child: Transform.translate(
                    offset: Offset(-turned * 56, 0),
                    child: texts,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A text that keeps its words whole: it breaks between its words and never
/// inside one.
///
/// It grows with the text size of the device, by [maxScaleFactor] at most.
/// Where its longest word would still not fit the width that the text has,
/// as on a narrow phone with a large text size, the text is as large as
/// that word allows.
class OnboardingWords extends StatelessWidget {
  /// Creates the text.
  const OnboardingWords(
    this.text, {
    this.style,
    this.maxScaleFactor = double.infinity,
    this.textAlign,
    this.width,
    super.key,
  });

  /// The text.
  final String text;

  /// The style of the text, over that of the text around it. With none,
  /// the text is as the text around it, as the label of a button is in the
  /// style that the theme of the app gives the button.
  final TextStyle? style;

  /// By how much the text grows at most with the text size of the device.
  final double maxScaleFactor;

  /// Where the lines of the text stand in its width. With none, they are as
  /// those of the text around it.
  final TextAlign? textAlign;

  /// The width that the text has. Without it, the text takes the width
  /// that its parent gives it, which a parent that asks for the size of
  /// its children before it lays them out, such as [IntrinsicHeight], does
  /// not tell: below such a parent, the text needs it.
  final double? width;

  @override
  Widget build(BuildContext context) {
    if (width case final width?) return _within(context, width);
    return LayoutBuilder(
      builder: (context, constraints) => _within(context, constraints.maxWidth),
    );
  }

  /// The text, as large as its words allow in the width [room].
  Widget _within(BuildContext context, double room) {
    // The style in which a Text paints: over that of the text around it,
    // and bold for a user who asks for bold text.
    var style = DefaultTextStyle.of(context).style.merge(this.style);
    if (MediaQuery.boldTextOf(context)) {
      style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: maxScaleFactor);
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    );
    // The words of the text, between its white spaces, where a line may
    // break: every one but a no-break space, which keeps the words around
    // it together.
    final words = text.split(RegExp(r'[^\S\u00A0\u2007\u202F]+'));
    // How wide the longest word is in a font of [size].
    double widestAt(double size) {
      var widest = 0.0;
      for (final word in words) {
        painter
          ..text = TextSpan(text: word, style: style.copyWith(fontSize: size))
          ..layout();
        if (painter.width > widest) widest = painter.width;
      }
      return widest;
    }

    // The size of a text of Flutter whose style gives none.
    var size = style.fontSize ?? 14;
    var widest = widestAt(size);
    // In a few steps: the text size of a device may grow a small font by
    // more than a large one.
    for (var step = 0; step < 4 && widest > room && room > 0; step++) {
      // A little smaller than the width allows, so that the rounding of the
      // layout breaks no word.
      size *= room / widest * 0.98;
      widest = widestAt(size);
    }
    painter.dispose();
    return Text(
      text,
      style: style.copyWith(fontSize: size),
      textAlign: textAlign,
      textScaler: scaler,
    );
  }
}

/// The picture of a page: the cell of the page in the middle, as large as the
/// height of the picture lets it be, over a grid that fades at its edges, with
/// smaller cells around it, which get smaller with it. They come in once, when
/// the page is first shown, and each moves at its own pace while the pages
/// turn.
class _Cells extends StatelessWidget {
  const _Cells({
    required this.turned,
    required this.number,
    required this.mirrored,
    this.symbol,
    this.icon,
  });

  /// How far the pages are turned away from the page of the picture.
  final double turned;

  /// The number in the corner of the cell of the page.
  final int number;

  /// Whether the smaller cells are on the other side, as on every other
  /// page, so that two pages in a row do not look the same.
  final bool mirrored;

  final String? symbol;
  final IconData? icon;

  /// What the cell of the page leaves free above it and below it.
  static const double _margin = 8;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _build(
      context,
      // How large the cells are, of their size: all of it where the picture
      // is high enough for the cell of the page.
      ((constraints.maxHeight - 2 * _margin) / _Cell.side).clamp(0.0, 1.0),
    ),
  );

  /// The picture, with its cells at [scale] times their size.
  Widget _build(BuildContext context, double scale) {
    final colors = Theme.of(context).colorScheme;
    // The smaller cells: where each is, its size, its colour, whether it is
    // only an outline, and how far it moves while the page turns.
    final around = [
      (
        at: const Alignment(-0.74, -0.50),
        size: 60.0,
        color: colors.secondaryContainer,
        outlined: false,
        travel: 120.0,
      ),
      (
        at: const Alignment(0.80, -0.70),
        size: 44.0,
        color: colors.outline,
        outlined: true,
        travel: 190.0,
      ),
      (
        at: const Alignment(0.72, 0.56),
        size: 68.0,
        color: colors.primaryContainer,
        outlined: false,
        travel: 90.0,
      ),
      (
        at: const Alignment(-0.60, 0.70),
        size: 40.0,
        color: colors.tertiaryContainer,
        outlined: false,
        travel: 160.0,
      ),
      (
        at: const Alignment(-0.08, -0.90),
        size: 30.0,
        color: colors.outline,
        outlined: true,
        travel: 230.0,
      ),
      (
        at: const Alignment(0.22, 0.92),
        size: 26.0,
        color: colors.secondary,
        outlined: false,
        travel: 250.0,
      ),
    ];
    // The smaller cells fade as the page leaves.
    final leaving = (1 - turned.abs()).clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      // An app that asks for less motion shows the picture at once.
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 1000),
      builder: (context, entered, _) => Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: Curves.easeOut.transform(entered),
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => const RadialGradient(
                  radius: 0.52,
                  colors: [Colors.white, Colors.transparent],
                  stops: [0.25, 1],
                ).createShader(bounds),
                child: CustomPaint(
                  painter: _GridPainter(
                    color: colors.outlineVariant,
                    shift: -turned * 36,
                  ),
                ),
              ),
            ),
          ),
          for (final (order, cell) in around.indexed)
            // In a low picture, the two near the middle would show only as
            // thin strips behind the cell of the page.
            if (scale == 1 || cell.at.x.abs() > 0.5)
              Align(
                alignment: mirrored
                    ? Alignment(-cell.at.x, cell.at.y)
                    : cell.at,
                child: _entering(
                  entered,
                  order: order + 1,
                  opacity: leaving,
                  offset: Offset(-turned * cell.travel, 0),
                  child: Container(
                    width: cell.size * scale,
                    height: cell.size * scale,
                    decoration: BoxDecoration(
                      color: cell.outlined ? null : cell.color,
                      border: cell.outlined
                          ? Border.all(color: cell.color)
                          : null,
                    ),
                  ),
                ),
              ),
          _entering(
            entered,
            order: 0,
            opacity: 1,
            offset: Offset(-turned * 28, 0),
            scale: 1 - turned.abs() * 0.14,
            angle: turned * 0.07,
            // Smaller where the picture is not high enough for it.
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: _margin),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _Cell(number: number, symbol: symbol, icon: icon),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// [child] as it comes in while [entered] grows, later for a higher
  /// [order]: it fades in and settles from below and from a smaller size.
  Widget _entering(
    double entered, {
    required int order,
    required double opacity,
    required Offset offset,
    required Widget child,
    double scale = 1,
    double angle = 0,
  }) {
    final start = order * 0.09;
    final settled = Interval(
      start,
      (start + 0.5).clamp(0, 1),
      curve: Easing.emphasizedDecelerate,
    ).transform(entered);
    return Opacity(
      opacity: settled * opacity,
      child: Transform.translate(
        offset: offset + Offset(0, (1 - settled) * 28),
        child: Transform.rotate(
          angle: angle,
          child: Transform.scale(
            scale: scale * (0.82 + 0.18 * settled),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The cell of a page: its [symbol], or its [icon] on the primary colour,
/// with [number] in its corner, as an element has one.
class _Cell extends StatelessWidget {
  const _Cell({required this.number, this.symbol, this.icon});

  final int number;
  final String? symbol;
  final IconData? icon;

  /// How wide and how high the cell is, where it has the room.
  static const double side = 164;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final filled = symbol == null;
    final ink = filled ? colors.onPrimary : colors.onSurface;
    // The letters and the number are part of the picture, in a cell of a
    // fixed size: they do not grow with the text size of the device.
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: side,
        height: side,
        decoration: BoxDecoration(
          color: filled ? colors.primary : colors.surfaceContainerLowest,
          border: Border.all(color: filled ? colors.primary : ink, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 40,
              offset: const Offset(0, 20),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: 10,
              right: 14,
              child: Text(
                '$number',
                // The monospaced font of the device: Android has it under
                // the first name, and iOS under the next.
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontFamily: 'monospace',
                  fontFamilyFallback: const ['Menlo', 'Courier'],
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: ink,
                ),
              ),
            ),
            Center(
              child: symbol == null
                  ? Icon(icon, size: 84, color: ink)
                  : Text(
                      symbol!,
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontSize: 80,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -3,
                        color: ink,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A grid of square cells in [color], moved sideways by [shift].
class _GridPainter extends CustomPainter {
  const _GridPainter({required this.color, required this.shift});

  final Color color;
  final double shift;

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 52.0;
    final line = Paint()
      ..color = color
      ..strokeWidth = 1;
    // The grid is centred, so that the cell of the page sits on its lines.
    final left = (size.width / 2 + shift) % cell;
    for (var x = left; x < size.width; x += cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    final top = (size.height / 2) % cell;
    for (var y = top; y < size.height; y += cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.shift != shift;
}
