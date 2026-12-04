import 'package:meta/meta.dart';
import 'package:smf_contracts/bundles/layout_role_bundle.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_contracts/src/roles/brick_templates.dart';
import 'package:smf_contracts/src/roles/contributors.dart';
import 'package:smf_contracts/src/roles/symbol_uses.dart';

/// The layout role; see [LayoutRole].
const layoutRole = LayoutRole._();

/// The role of the main navigation of the app around its screens, such as
/// a bottom bar with a tab per feature.
///
/// The destinations are the top-level routes with a [Destination], in the
/// order of the features (see [destinationsIn]). The role's template
/// generates [destinationFile], whichever provider is selected, with the
/// class [destination], a label and an icon, and with the list
/// [appDestinations] of the destinations of the app. Every provider
/// generates the widget [appShell], which shows the selected destination's
/// branch as its `body`. The router builds the shell with that list and
/// keeps each branch's stack; without destinations there is no shell.
///
/// The label of a destination is a text of its module, which the app shows
/// in its language, so the role uses the [LocalizationRole]. In an app with
/// that role, the label reads from the texts of the app when its module
/// gave them the text, and otherwise it is the English text: in an app
/// without that role, and for a module that does not list it among its
/// roles (see [LocalizationRole.expressionOf]). Either way the label of a
/// destination in the app is a function of a `BuildContext`, so the list of
/// the destinations is a constant, and a layout that calls the function
/// when it builds shows the label in the language that the app is in.
///
/// The main navigation also shows a strip on every destination, between
/// the screen of the destination and the bar of a layout that has one:
/// [appShellStrip], which the role's template generates in [stripFile]
/// with the widgets of the [ShellStrip]s that the modules and the templates
/// of roles give the role, such as a banner, in the order of [stripsIn]. A
/// module or a template that only gives the strip a widget feeds the role
/// (see [ModuleDescriptor.feeds] and [Role.feeds]): its widget is in every
/// app with it, and shows where the app has a main navigation. The rule
/// `layout.strip_shown` checks that the files of the provider create the
/// strip, and `layout.strip_widgets` the widget of each strip; where the
/// shell shows the strip is for the test of the role in running apps.
final class LayoutRole extends Role<ShellStrip> {
  const LayoutRole._();

  /// The path of the file with [destination] and [appDestinations].
  static const destinationFile = 'lib/core/layout/destination.dart';

  /// The class of a destination in the app, which the role's template
  /// generates: `Destination(label: ..., icon: ...)`, with an `IconData`
  /// icon and a label of the type `String Function(BuildContext context)`,
  /// which returns the text of the item in the language of the app.
  ///
  /// Its constructor is `const`, and the template creates the destinations
  /// as constants in [appDestinations], each with a top-level function as
  /// its label, which lets a release build tree-shake the icon fonts.
  static const destination = RequiredClass(
    'Destination',
    path: destinationFile,
    namedParameters: ['label', 'icon'],
    constConstructor: true,
  );

  /// The name of the list of the destinations of the app, which the role's
  /// template generates in [destinationFile] as
  /// `const List<Destination> appDestinations`: a [destination] for each
  /// route of [destinationsIn], in their order, with its icon and with a
  /// function of the file that returns its label.
  ///
  /// The router gives the list to the shell as its `destinations` and has a
  /// branch for each, in the same order, so it renders neither the labels
  /// nor the icons. The list is empty in an app without destinations.
  static const appDestinations = 'appDestinations';

  /// The path of the provider's file with [appShell].
  static const appShellFile = 'lib/core/layout/app_shell.dart';

  /// The path of the file with [appShellStrip], which the role's template
  /// generates in every app with the role.
  static const stripFile = 'lib/core/layout/shell_strip.dart';

  /// The widget of the strip of the main navigation, created as
  /// `const AppShellStrip()`: the widgets of the strips of [stripsIn], one
  /// below the other in that order, each as wide as the strip, or nothing
  /// in an app without strips.
  ///
  /// A widget of the strip that shows something keeps itself above the
  /// inset of the device at the bottom that its `MediaQuery` gives it,
  /// `MediaQuery.paddingOf(context).bottom`, as a `SafeArea` does, and one
  /// that shows nothing takes no room. So the strip shows above the inset
  /// wherever [appShell] puts it, and takes no room while it has nothing to
  /// show.
  static const appShellStrip = RequiredClass(
    'AppShellStrip',
    path: stripFile,
    constConstructor: true,
  );

  /// The widget of the main navigation, created as
  /// `AppShell(destinations: ..., currentIndex: ..., onSelect: ..., body:
  /// ...)`.
  ///
  /// It takes the destinations as a `List<Destination>`, the index of the
  /// selected one, an `onSelect` callback of type `ValueChanged<int>` that
  /// switches to another destination, and the `body`, the widget of the
  /// selected destination's branch.
  ///
  /// Wherever it shows the label of a destination, as a text, in a tooltip
  /// or to the semantics of the app, it calls `label(context)` of the
  /// destination in the `build` of the widget that shows it, with the
  /// context of that widget. The label is then in the language that the app
  /// is in, and the widget builds again, with the new label, when the
  /// language changes. A layout that keeps what a label returned shows it
  /// in the language of before.
  ///
  /// It keeps `destinations`, `currentIndex` and `onSelect` as public fields
  /// or getters, since code that knows only the role reads them from the
  /// shell, whichever layout provides it: a test of the main navigation
  /// finds a destination among `destinations` by its label and icon,
  /// selects it with `onSelect` as the layout does when the user selects
  /// it, and reads the selected one from `currentIndex`. The `body` is the
  /// widget of the router, which the shell only shows; such code finds what
  /// the shell shows in the widget tree, so the provider may keep `body`
  /// private.
  ///
  /// On every destination, whatever the number of destinations, it shows
  /// [appShellStrip] once, as `const AppShellStrip()`, as wide as the
  /// shell, below the screen of the selected destination and above its
  /// bar, if it has one: the screen ends where the strip starts. It gives
  /// the strip a `MediaQuery` whose bottom padding is the part of the inset
  /// of the device at the bottom that the strip covers. A layout whose bar
  /// takes that inset below the strip wraps the strip in
  /// `MediaQuery.removePadding(context: context, removeBottom: true, ...)`,
  /// and a strip at the bottom of the shell keeps the inset of its context.
  /// So what the strip shows is above the inset, and with nothing to show
  /// it adds no band above the inset either: the screen of the destination
  /// then keeps the inset in its own `MediaQuery`, as it would without a
  /// strip.
  static const appShell = RequiredClass(
    'AppShell',
    path: appShellFile,
    namedParameters: ['destinations', 'currentIndex', 'onSelect', 'body'],
    getters: ['destinations', 'currentIndex', 'onSelect'],
  );

  @override
  String get id => 'layout';

  @override
  String get description => 'Layout';

  @override
  RoleCardinality get cardinality => RoleCardinality.atMostOne;

  @override
  Set<Role> get requires => {routerRole};

  @override
  Set<Role> get uses => {localizationRole};

  @override
  RoleInterface get interface => const RoleInterface(
        files: [destinationFile, stripFile],
        symbols: [destination, appShell, appShellStrip],
      );

  @override
  RoleTemplate<ShellStrip> get template => const _LayoutTemplate();

  @override
  List<ModuleRule<ShellStrip>> get moduleRules => const [
        ModuleRule(
          id: 'layout.strips',
          description: 'The widget of each strip of a module is a class of a '
              'file of the app that the bricks of the module generate.',
          check: _checkStrips,
        ),
      ];

  @override
  List<StructuralRule<ShellStrip>> get structuralRules => const [
        StructuralRule(
          id: 'layout.strip_shown',
          description: 'The files of the provider of the role create '
              'AppShellStrip of lib/core/layout/shell_strip.dart.',
          check: _checkStripShown,
        ),
        StructuralRule(
          id: 'layout.strip_widgets',
          description: 'The widget of every strip is a class in a file of the '
              'contributor of the strip, with a const unnamed constructor '
              'that requires no arguments.',
          check: _checkStripWidgets,
        ),
      ];

  /// The routes that are destinations of the main navigation, in order, in
  /// [input], the input of a hook of this role or of its provider.
  List<FacadeRoute> destinationsIn(RoleHookInput<Object> input) =>
      routerRole.facadeOf(input).destinations;

  /// The strips of the main navigation in [input], the input of a hook of
  /// this role, of its provider, or of a role that requires or uses this
  /// role, in the order in which [appShellStrip] shows them.
  ///
  /// It is the order of the data of the role ([RoleHookInput.data]): the
  /// strips of the modules, in the order the modules were selected, and
  /// then those of the templates of roles. The strips of one contributor
  /// keep its order.
  List<ShellStrip> stripsIn(RoleHookInput<Object> input) => [
        for (final data in dataIn(input)) data.value,
      ];
}

/// A widget that the main navigation shows on every destination, in its
/// strip ([LayoutRole.appShellStrip]), between the screen of the destination
/// and the bar of a layout that has one, such as a banner. A module or the
/// template of a role gives it to the [LayoutRole], and feeds the role when
/// it gives it nothing else:
///
/// ```dart
/// layoutRole.data(
///   const ShellStrip(
///     widget: TypeRef(
///       'AppBannerAd',
///       import: ImportRef.app('core/ads/app_banner_ad.dart'),
///     ),
///   ),
/// )
/// ```
///
/// The widget is a class in a file of the app that the contributor
/// generates, in every app with the contributor, with a `const` unnamed
/// constructor that requires no arguments, so that the strip, which knows
/// nothing else of it, creates it as a constant. The strip makes it as wide
/// as the main navigation and puts no limit on its height. A widget that
/// shows something keeps itself above the inset of the device at the bottom
/// that its `MediaQuery` gives it, as a `SafeArea` with `top: false` does,
/// and one that shows nothing, such as a banner without an ad, takes no
/// room.
@immutable
final class ShellStrip {
  /// Creates the strip that shows [widget].
  const ShellStrip({required this.widget});

  /// The class of the widget, with the import of its file, a file of the
  /// app such as `ImportRef.app('core/ads/app_banner_ad.dart')`.
  ///
  /// The module rule `layout.strips` looks for the file among those of the
  /// bricks of the module by its path as text. So the import spells the path
  /// as the brick does, without `.` or `..` segments, and the brick has the
  /// file at a path without variables.
  ///
  /// The template of the role imports the file with a prefix of its own,
  /// so [ImportRef.prefix] and [ImportRef.show] do not apply.
  final TypeRef widget;

  /// The path of the file of [widget] relative to the project root, such
  /// as `lib/core/ads/app_banner_ad.dart`, or `null` if [widget] is not of
  /// a file of the app.
  String? get file => switch (widget.import) {
        final import? when import.isAppFile => 'lib/${import.uri}',
        _ => null,
      };

  /// Describes what is wrong with the strip on its own, or returns an empty
  /// list.
  List<String> problems() {
    final outside = 'The widget ${widget.name} of a strip must be a class of '
        'a file of the app, imported with ImportRef.app.';
    return [...widget.problems(), if (file == null) outside];
  }

  @override
  String toString() => 'strip ${widget.name}';
}

/// The problems of the strips of the module of [input]: those of a strip
/// on its own, and a file of a widget that the bricks of the module, those
/// that apply in the app, do not generate.
///
/// The template of the role checks the strips of the templates of roles.
List<SmfIssue> _checkStrips(ModuleRuleInput<ShellStrip> input) {
  final origin = ModuleOrigin(input.module.id);
  final generated = textTemplatesOf(input.contributions);
  return [
    for (final RoleData(value: strip) in input.data)
      if (strip.problems() case final problems when problems.isNotEmpty)
        for (final problem in problems) SmfIssue(problem, origin: origin)
      else if (!generated.containsKey(strip.file))
        SmfIssue(
          'The widget ${strip.widget.name} of a strip is in ${strip.file}, '
          'which the bricks of the module do not generate.',
          hint: 'Generate the file in a brick of the module, in every app '
              'with the module.',
          origin: origin,
          path: strip.file,
        ),
  ];
}

/// The problem of a provider of the role in [input] none of whose files
/// creates [LayoutRole.appShellStrip], so the main navigation shows no
/// strip. Without the descriptor of a provider in [input], there is nothing
/// to check.
List<SmfIssue> _checkStripShown(StructuralRuleInput<ShellStrip> input) {
  final providers = [
    for (final module in input.modules)
      if (module.provides.contains(layoutRole)) module.id,
  ];
  if (providers.isEmpty) return const [];
  final shows = input.files.entries.any(
    (file) => switch (input.owners[file.key]) {
      ModuleOrigin(:final module) when providers.contains(module) =>
        usesSymbols(
          file.value,
          {LayoutRole.appShellStrip.name},
          LayoutRole.stripFile,
        ),
      _ => false,
    },
  );
  if (shows) return const [];
  return [
    SmfIssue(
      'The provider of the $layoutRole does not show the strip of the main '
      'navigation: none of its files creates ${LayoutRole.appShellStrip.name} '
      'of ${LayoutRole.stripFile}.',
      hint: 'The shell shows const ${LayoutRole.appShellStrip.name}() on every '
          'destination, below the screen of the destination and above its '
          'bar.',
      origin: ModuleOrigin(providers.first),
      path: LayoutRole.appShellFile,
    ),
  ];
}

/// The problems with the widgets of the strips of [input]: a widget in a
/// file of another contributor, which has that problem alone, a class
/// missing from its file, and one that the strip cannot create as a
/// constant without arguments.
///
/// The module rule `layout.strips` and the template of the role report a
/// widget outside the app.
List<SmfIssue> _checkStripWidgets(StructuralRuleInput<ShellStrip> input) => [
      for (final RoleData(value: strip, :origin) in input.roleInput.data)
        if (strip.file case final path?)
          if (input.owners[path] case final owner?
              when !isContributor(owner, origin))
            SmfIssue(
              'The widget ${strip.widget.name} of a strip of $origin is in '
              '$path, a file of $owner; a strip shows a widget of its own '
              'contributor.',
              origin: origin,
              path: path,
            )
          else
            for (final issue in RequiredClass(
              strip.widget.name,
              path: path,
              constConstructor: true,
            ).checkIn(input.files))
              SmfIssue(
                issue.message,
                hint: 'The main navigation knows nothing of the widget of a '
                    'strip but its class, so the widget requires no arguments '
                    'and can be a constant.',
                origin: origin,
                path: path,
              ),
    ];

/// The name of the function of [LayoutRole.destinationFile] that returns
/// the label of [destination], one of [LayoutRole.destinationsIn], for a
/// `BuildContext`. It is named after the location class of the route, as
/// `_homeDetailsLabel` is after `HomeDetailsLocation`, so the names of two
/// destinations differ as those classes do, which the template of the
/// router role checks.
String _labelFunctionOf(FacadeRoute destination) {
  final location = destination.locationClass;
  final name = location.substring(0, location.length - 'Location'.length);
  return '_${name[0].toLowerCase()}${name.substring(1)}Label';
}

final class _LayoutTemplate extends RoleTemplate<ShellStrip> {
  const _LayoutTemplate();

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(layoutRoleBundle),
        AppEntryRole.agentSections.entry(
          layoutRole.description,
          AgentNote.ofRole(_agentNote),
        ),
      ];

  /// The destinations of the app as the items of the list of
  /// [LayoutRole.destinationFile], with the imports of their icons, and the
  /// functions of their labels, each of which reads the text of its module
  /// from the texts of the app, or is its English text; see
  /// [LocalizationRole.expressionOf]. And what the strip of
  /// [LayoutRole.stripFile] builds ([_stripsOf]).
  @override
  RoleOutput render(RoleHookInput<ShellStrip> input) {
    final items = <String>[];
    final labels = <String>[];
    final iconImports = <ImportRef>[];
    final textImports = <ImportRef>[];
    for (final route in layoutRole.destinationsIn(input)) {
      final destination = route.route.destination!;
      final function = _labelFunctionOf(route);
      final label = localizationRole.expressionOf(
        input,
        ModuleOrigin(route.feature.module),
        destination.label,
      );
      final icon = destination.icon.code;
      items.add(
        '  ${LayoutRole.destination.name}(label: $function, icon: $icon),',
      );
      labels.add('String $function(BuildContext context) => ${label.code};');
      iconImports.addAll(destination.icon.imports);
      textImports.addAll(label.imports);
    }
    return RoleOutput(
      vars: {
        'destinations': Fragment(items.join('\n'), imports: iconImports),
        // A blank line before each function, the first after the list.
        'labels': Fragment(
          [for (final label in labels) '\n$label'].join('\n'),
          imports: textImports,
        ),
        'strips': _stripsOf(layoutRole.stripsIn(input)),
      },
    );
  }

  /// What the strip builds with [strips]: nothing without strips, and
  /// otherwise a column of their widgets, one below the other, each as wide
  /// as the strip, in their order. Each widget is created through an import
  /// of its file with a prefix of its own, `strip0` for the first file, so
  /// widgets of the same name in different files never clash.
  ///
  /// Throws an [ArgumentError] for a strip with problems, which validation
  /// reports first.
  static Fragment _stripsOf(List<ShellStrip> strips) {
    if (strips.isEmpty) return const Fragment('const SizedBox.shrink()');
    final files = <String, ImportRef>{};
    final widgets = <String>[];
    for (final strip in strips) {
      final problems = strip.problems();
      if (problems.isNotEmpty) {
        throw ArgumentError.value(strip, 'strip', problems.join(' '));
      }
      final import = strip.widget.import!;
      final prefixed = files.putIfAbsent(
        import.uri,
        () => import.withPrefix('strip${files.length}'),
      );
      widgets.add(strip.widget.codeWith(prefixed.prefix));
    }
    return Fragment(
      [
        'const Column(',
        '        mainAxisSize: MainAxisSize.min,',
        '        crossAxisAlignment: CrossAxisAlignment.stretch,',
        '        children: [',
        for (final widget in widgets) '          $widget(),',
        '        ],',
        '      )',
      ].join('\n'),
      imports: [...files.values],
    );
  }

  /// Checks what the module rule `layout.strips` cannot see: the strips of
  /// the templates of roles, which that rule does not read. Each problem
  /// has the template that gave the strip as its origin.
  @override
  List<SmfIssue> validate(RoleHookInput<ShellStrip> input) => [
        for (final RoleData(value: strip, :origin) in input.data)
          if (origin is RoleTemplateOrigin)
            for (final problem in strip.problems())
              SmfIssue(problem, origin: origin),
      ];
}

/// The parameters of the shell of the main navigation as a note names them:
/// each in inline code, with `and` before the last.
String get _shellParameters {
  final names = [
    for (final name in LayoutRole.appShell.namedParameters) '`$name`',
  ];
  return '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
}

/// The note of the layout role in the guide for coding agents: who creates
/// the shell of the main navigation, what a destination is and where a new
/// one goes, whichever module provides the role.
final String _agentNote = '''
- `${LayoutRole.appShell.name}` of `${LayoutRole.appShellFile}` only shows the main navigation around the screen of the selected destination. The router creates it, with its $_shellParameters, and keeps the stack of each destination, so keep these parameters. Without destinations, the router creates no `${LayoutRole.appShell.name}`.
- `${LayoutRole.appShellStrip.name}` of `${LayoutRole.stripFile}` shows what other parts of the app give the main navigation, such as a banner, between the screen of the selected destination and the bar. Keep `const ${LayoutRole.appShellStrip.name}()` in `${LayoutRole.appShell.name}` on every destination, whatever the number of destinations. A widget of the strip keeps itself above the inset of the device at the bottom that its `MediaQuery` gives, so where a bar below the strip takes that inset, wrap the strip in `MediaQuery.removePadding` with `removeBottom: true`.
- A destination is a `${LayoutRole.destination.name}` in `${LayoutRole.appDestinations}` of `${LayoutRole.destinationFile}`, an icon and a label, for a top-level route that needs no values. The routes below it stay in its stack, and every other top-level route shows over the main navigation.
- The label of a `${LayoutRole.destination.name}` is a top-level function that takes a `BuildContext` and returns the text, so that `${LayoutRole.appDestinations}` stays `const`. Show a label with `destination.label(context)` in the `build` of the widget that shows it, and do not keep what it returned: the text follows the language of the app.
- To add a destination, add its `${LayoutRole.destination.name}` to `${LayoutRole.appDestinations}` with a function for its label, and give the router a branch for it at the same index.
- `go()` to a location in the main navigation selects its destination. From a page shown over the main navigation, `push()` and `replace()` of such a location throw a `StateError`: use `go()`.
''';

/// A module's implementation of the [LayoutRole].
///
/// It checks that the app has no more destinations than the layout can
/// show.
abstract base class LayoutProvider extends RoleProvider<ShellStrip> {
  /// Allows subclasses to have constant constructors.
  const LayoutProvider();

  @override
  Role<ShellStrip> get role => layoutRole;

  /// The most destinations the layout can show, or `null` for any number.
  int? get maxDestinations => null;

  @override
  List<SmfIssue> validate(RoleHookInput<ShellStrip> input) {
    final max = maxDestinations;
    final destinations = layoutRole.destinationsIn(input);
    if (max == null || destinations.length <= max) return const [];
    final extra = destinations[max];
    return [
      SmfIssue(
        'The layout can show $max destinations, but the app has '
        '${destinations.length}: '
        '${destinations.map((route) => route.fullPath).join(', ')}.',
        hint: 'Leave out a feature, or remove the destination of a route.',
        origin: ModuleOrigin(extra.feature.module),
      ),
    ];
  }
}
