import 'package:meta/meta.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_contracts/src/roles/brick_templates.dart';
import 'package:smf_contracts/src/roles/contributors.dart';
import 'package:smf_contracts/src/roles/screen_routes.dart';
import 'package:smf_contracts/src/roles/symbol_uses.dart';

/// The settings screen role; see [SettingsScreenRole].
const settingsScreenRole = SettingsScreenRole._();

/// The role of the settings screen: the screen of the app where the user
/// changes what the modules of the app let them change, such as the theme
/// or the language.
///
/// A module with a setting uses the role and contributes a
/// [SettingsEntry], which names the widget of the setting in a file that
/// the module generates; the template of a role that uses this role may
/// contribute one too. The contributor knows nothing of the screen: its
/// widget requires no arguments, so it needs nothing from the provider,
/// which only shows it.
///
/// A provider is a module with a route that shows the screen, which it
/// names with a [SettingsScreenRoute]; the role requires the router. The
/// screen shows every entry of [entriesIn] once, in that order: the
/// entries of the modules, in the order of the modules, and then those of
/// the templates of roles. It shows them one below the other in a list
/// that scrolls, on a `Material`. The screen sets the width of each entry,
/// the same for every entry, between the same left and right edges, and
/// puts no limit on its height, so an entry is as tall as it takes. The
/// entries need not reach the edges of the list, which may inset them.
///
/// A screen reader reads each entry on its own, in the order of the screen:
/// each entry has a node of the semantics tree around it that holds nothing
/// of another entry. The node takes in the texts of the entry that have no
/// node of their own, such as a title above a control, which a node around
/// several entries, such as that of a `Card`, would read before all of
/// them. A child of a `ListView` has such a node, and
/// `Semantics(container: true)` around an entry gives it one elsewhere. The
/// controls of an entry keep their own nodes, which a `MergeSemantics`
/// around the entry would take away, so that a screen reader reaches each.
///
/// An entry may show only at times, such as on one platform: its
/// [SettingsEntry.showIf] says whether the screen shows it. The screen
/// asks the function of each such entry each time it builds, and shows the
/// entry only while it returns `true`, as if the app had no such entry:
/// nothing of the entry stays in its place. A screen with no entry to show
/// shows what it shows in an app whose modules have no setting.
///
/// The provider creates the widget of each entry in a file other than
/// that of the widget, through an import of that file with a prefix that
/// no import of another file has, such as `entry0` for the first. So
/// widgets of the same name in the files of different contributors never
/// clash with each other or with the names of the file of the provider.
/// It calls the function of an entry through an import of its file with a
/// prefix of its own as well, for functions of the same name. The contract
/// harness checks the imports and creations of the widgets (the rule
/// `settings_screen.entries_rendered`) and the functions themselves (the
/// rule `settings_screen.entry_widgets`), so the tests of a module that
/// contributes an entry check it through [entriesIn], not in the files of a
/// provider. What only a running app shows is for a test of the role in
/// running apps: each entry once, their order, also for a screen reader, the
/// list that scrolls, the `Material`, the width and the height of each, and
/// no entry whose function returns `false`.
///
/// How the user gets to the screen is up to the provider and the rest of
/// the app: a provider may make its route a destination of the main
/// navigation, which an app with a layout shows.
final class SettingsScreenRole extends Role<SettingsData> {
  const SettingsScreenRole._();

  @override
  String get id => 'settings_screen';

  @override
  String get description => 'Settings screen';

  @override
  RoleCardinality get cardinality => RoleCardinality.atMostOne;

  @override
  Set<Role> get requires => {routerRole};

  @override
  RoleTemplate<SettingsData> get template => const _SettingsScreenTemplate();

  @override
  List<ModuleRule<SettingsData>> get moduleRules => const [
        ModuleRule(
          id: 'settings_screen.entries',
          description: 'The bricks of a module generate the file of the '
              'widget of each of its settings entries, and only in an app '
              'with a settings screen if the module only uses the role, and '
              'the file of the function that says whether the entry shows, '
              'if it has one.',
          check: _checkEntries,
        ),
        ModuleRule(
          id: 'settings_screen.route',
          description: 'The provider of the role, and no other module, '
              'names one route of its own that needs no values as the '
              'settings screen.',
          check: _checkRoute,
        ),
      ];

  @override
  List<StructuralRule<SettingsData>> get structuralRules => const [
        StructuralRule(
          id: 'settings_screen.entry_widgets',
          description: 'The widget of every settings entry is a class in a '
              'file of the contributor of the entry, with a const unnamed '
              'constructor that requires no arguments, and its showIf, if it '
              'has one, is a top-level function in a file of the contributor: '
              'showIf requires no arguments and returns a bool.',
          check: _checkEntryWidgets,
        ),
        StructuralRule(
          id: 'settings_screen.entries_rendered',
          description: 'The files of the provider of the role create the '
              'widget of every settings entry, through an import of its file '
              'with a prefix of its own.',
          check: _checkEntriesRendered,
        ),
      ];

  /// The entries of the settings screen in [input], the input of a hook of
  /// this role, of its provider, or of a role that requires or uses this
  /// role, in the order the screen shows them.
  ///
  /// The order is part of the contract of the role, so that an app has its
  /// settings in the same order whichever module provides the screen. It is
  /// the order of the data of the role ([RoleHookInput.data]): the entries
  /// of the modules, in the order the modules were selected, and then those
  /// of the templates of roles, in the order of the first provider of each
  /// role. The entries of one contributor keep its order.
  List<SettingsEntry> entriesIn(RoleHookInput<Object> input) => [
        for (final data in dataIn(input))
          if (data.value case final SettingsEntry entry) entry,
      ];

  /// The route of the settings screen in [input], the input of a hook of
  /// this role or of its provider: the route that the provider names with
  /// its [SettingsScreenRoute]. It is `null` if no module names one, or if
  /// the module that does has no route of that name, which the module rule
  /// `settings_screen.route` reports.
  ///
  /// The route is one of the routes of the app, which are data of the
  /// router role. So a hook of another role reads it only if that role
  /// requires or uses the router role too, besides this role; otherwise
  /// this throws an [ArgumentError] once a module names the route.
  ///
  /// The hooks of a role see the data of the role but not its provider, so
  /// this route is how code that knows only the role finds the screen, such
  /// as a test of the role in a running app: at [FacadeRoute.fullPath],
  /// which needs no values, the app shows the screen of the route.
  FacadeRoute? screenIn(RoleHookInput<Object> input) => screenRouteIn(
        input,
        this,
        (data) => data is SettingsScreenRoute ? data.name : null,
      );
}

/// What the [SettingsScreenRole] takes from the modules of the app: a
/// [SettingsEntry] from a contributor with a setting, and the
/// [SettingsScreenRoute] from the provider of the role.
@immutable
sealed class SettingsData {
  const SettingsData();
}

/// An entry of the settings screen: a widget of its contributor that shows
/// a setting and lets the user change it, such as the theme of the app, or
/// a few settings that belong together.
///
/// The widget is a class in a file of the app that the contributor
/// generates, with a `const` unnamed constructor that requires no
/// arguments, so that the provider of the [SettingsScreenRole], which
/// knows nothing else of the widget, can create it, in a list of constants
/// too, as `const ThemeModeSetting()`. The screen puts it on a `Material`,
/// sets its width, the same as that of every other entry, and puts no
/// limit on its height, so it may be a `ListTile`, or a column of them,
/// as tall as it takes. A screen reader reads the widget on its own, with
/// those of its texts that have no semantics node of their own together,
/// before its controls that have one. The widget counts on nothing else
/// from the screen: it reads and changes its setting itself.
///
/// ```dart
/// settingsScreenRole.data(
///   const SettingsEntry(
///     widget: TypeRef(
///       'ThemeModeSetting',
///       import: ImportRef.app('core/theme/theme_mode_setting.dart'),
///     ),
///   ),
/// )
/// ```
///
/// The data needs no condition, since it applies only when the role is
/// present. A module that only uses the role generates the file of the
/// widget in a brick with `when: {settingsScreenRole}`, so that an app
/// without a settings screen does not get it; the module rule
/// `settings_screen.entries` reports a brick without it. The template of a
/// role that uses this role does the same for the widget of its entry.
///
/// An entry that the screen shows only at times names the function that
/// says so, its [showIf]:
///
/// ```dart
/// settingsScreenRole.data(
///   const SettingsEntry(
///     widget: TypeRef('RateSetting', import: rateSettingFile),
///     showIf: FunctionRef('rateSettingShows', import: rateSettingFile),
///   ),
/// )
/// ```
@immutable
final class SettingsEntry extends SettingsData {
  /// Creates the entry that shows [widget], always or while [showIf]
  /// returns `true`.
  const SettingsEntry({required this.widget, this.showIf});

  /// The class of the widget, with the import of its file, a file of the
  /// app such as `ImportRef.app('core/theme/theme_mode_setting.dart')`.
  ///
  /// The module rule `settings_screen.entries` looks for the file among
  /// those of the bricks of the module by its path as text. So the import
  /// spells the path as the brick does, without `.` or `..` segments, and
  /// the brick has the file at a path without variables.
  ///
  /// The provider imports the file with a prefix of its own, so
  /// [ImportRef.prefix] and [ImportRef.show] do not apply.
  final TypeRef widget;

  /// The function that says whether the screen shows the entry, or `null`
  /// for an entry that it always shows: a top-level function of a file of
  /// the app that the contributor generates, which requires no arguments,
  /// returns a `bool` at once and has no side effects, such as whether the
  /// app has the value that the setting needs on the platform that it runs
  /// on.
  ///
  /// The screen asks it each time it builds, and shows the entry only while
  /// it returns `true`. So it reads what the app knows already, such as
  /// what the start-up of the app restored, and the screen follows a change
  /// of its answer the next time it builds.
  ///
  /// The provider imports the file with a prefix of its own, so
  /// [ImportRef.prefix] and [ImportRef.show] do not apply.
  final FunctionRef? showIf;

  /// The path of the file of [widget] relative to the project root, such
  /// as `lib/core/theme/theme_mode_setting.dart`, or `null` if [widget] is
  /// not of a file of the app.
  String? get file => switch (widget.import) {
        final import? when import.isAppFile => 'lib/${import.uri}',
        _ => null,
      };

  /// Describes what is wrong with the entry on its own, or returns an
  /// empty list.
  List<String> problems() {
    final outside = 'The widget ${widget.name} of a settings entry must be a '
        'class of a file of the app, imported with ImportRef.app.';
    final function = showIf;
    final functionOutside = 'The function ${function?.name} of the settings '
        'entry ${widget.name} must be a function of a file of the app, '
        'imported with ImportRef.app.';
    return [
      ...widget.problems(),
      if (file == null) outside,
      if (function != null) ...[
        ...function.problems(),
        if (!function.import.isAppFile) functionOutside,
      ],
    ];
  }

  @override
  String toString() => 'settings entry ${widget.name}';
}

/// The route that shows the settings screen, which the provider of the
/// [SettingsScreenRole] names among its own routes:
///
/// ```dart
/// routerRole.data(RoutesData([Route('/', name: 'settings', ...)])),
/// settingsScreenRole.data(const SettingsScreenRoute('settings')),
/// ```
///
/// The route needs no values, so that code which knows only the role can
/// go to the screen; see [SettingsScreenRole.screenIn].
@immutable
final class SettingsScreenRoute extends SettingsData {
  /// Names the route [name] of the provider as the settings screen.
  const SettingsScreenRoute(this.name);

  /// The name of the route in the module of the provider, as [Route.name]
  /// has it, such as `settings`.
  final String name;

  @override
  String toString() => 'settings screen route "$name"';
}

/// The settings screen as messages name it.
const _screen = 'settings screen';

/// The note of the settings screen role in the guide for coding agents:
/// what an entry of the screen is and how code adds one, whichever module
/// provides the screen. It names no file of the app, since the screen is a
/// file of its provider and an entry a file of the code that owns the
/// setting.
const String _agentNote = '''
- The settings screen is a list with an entry for each setting of the app. An entry is a widget in a file of the code that owns the setting, such as one in `lib/core/<concern>/` or `lib/features/<feature>/`, and not in the file of the screen. It reads and changes its setting itself.
- To add a setting, write such a widget with a `const` constructor that requires no arguments. Create it in the list of the screen, and import its file there with a prefix that no other import there has, because two entries may have the same class name.
- The screen puts each entry on a `Material`, sets its width and puts no limit on its height, so an entry can be a `ListTile` or a `Column` of them. Pass an entry no arguments: it gets its state from its owner.
''';

/// The template of the [SettingsScreenRole], which generates no file: it
/// gives the guide for coding agents the note of the role, and checks the
/// data of the role.
final class _SettingsScreenTemplate extends RoleTemplate<SettingsData> {
  const _SettingsScreenTemplate();

  @override
  List<Contribution> contribute(ModuleContext context) => [
        AppEntryRole.agentSections.entry(
          settingsScreenRole.description,
          AgentNote.ofRole(_agentNote),
        ),
      ];

  /// Checks what the module rules of the role cannot see from one module:
  /// the entries of every contributor, the templates of roles included, an
  /// entry that is contributed twice, and a route of the screen that no
  /// module names.
  @override
  List<SmfIssue> validate(RoleHookInput<SettingsData> input) {
    // Who contributed each entry first, by its widget and file.
    final contributors = <String, ContributionOrigin?>{};
    return [
      for (final RoleData(:value, :origin) in input.data)
        ...switch (value) {
          final SettingsEntry entry =>
            _entryIssues(entry, origin, contributors),
          SettingsScreenRoute() => screenRouteOriginIssues(
              origin,
              settingsScreenRole,
              screen: _screen,
            ),
        },
    ];
  }

  /// The problems of [entry], which [origin] contributes: those of the
  /// entry alone, or else that it was contributed before, as [contributors]
  /// tell, who contributed each entry first, by its widget and file. An
  /// entry without problems that is new goes into [contributors].
  static List<SmfIssue> _entryIssues(
    SettingsEntry entry,
    ContributionOrigin? origin,
    Map<String, ContributionOrigin?> contributors,
  ) {
    final problems = entry.problems();
    if (problems.isNotEmpty) {
      return [
        for (final problem in problems) SmfIssue(problem, origin: origin),
      ];
    }
    final widget = '${entry.widget.name} of ${entry.file}';
    if (!contributors.containsKey(widget)) {
      contributors[widget] = origin;
      return const [];
    }
    return [
      SmfIssue(
        'The settings entry $widget is contributed twice, by '
        '${contributors[widget]} and by $origin.',
        hint: 'The settings screen shows each entry once, so contribute it '
            'once.',
        origin: origin,
      ),
    ];
  }
}

/// The problems of the files of the entries of the module of [input]: a
/// file of a widget that the bricks of the module, those that apply in the
/// app, do not generate, and one that an app without a settings screen gets
/// too, and a file of a function that says whether an entry shows which
/// those bricks do not generate.
///
/// The file of such a function needs no condition, since the function may
/// be of use without a settings screen too. The template of the role
/// reports an entry outside the app, and a function outside it.
List<SmfIssue> _checkEntries(ModuleRuleInput<SettingsData> input) {
  final module = input.module;
  final origin = ModuleOrigin(module.id);
  final bricks = input.contributions.whereType<BrickContribution>();
  final generated = textTemplatesOf(input.contributions);
  // A module that provides or requires the role is only in apps with a
  // settings screen, so its bricks need no condition.
  final onlyUses = !module.provides.contains(settingsScreenRole) &&
      !module.requires.contains(settingsScreenRole);
  return [
    for (final data in input.data)
      if (data.value case final SettingsEntry entry)
        ..._entryIssues(entry, origin, bricks, generated, onlyUses: onlyUses),
  ];
}

/// The problems of the files of [entry], an entry of the module [origin]
/// whose [bricks] generate [generated], as [_checkEntries] tells them.
/// [onlyUses] says whether the module only uses the role.
List<SmfIssue> _entryIssues(
  SettingsEntry entry,
  ModuleOrigin origin,
  Iterable<BrickContribution> bricks,
  Map<String, String> generated, {
  required bool onlyUses,
}) =>
    [
      if (entry.file != null)
        ..._fileIssues(
          entry,
          origin,
          [
            for (final brick in bricks)
              if (textTemplatesOf([brick]).containsKey(entry.file)) brick,
          ],
          conditional: onlyUses,
        ),
      if (_functionFileOf(entry) case final path?
          when !generated.containsKey(path))
        SmfIssue(
          'The function ${entry.showIf!.name} of the settings entry '
          '${entry.widget.name} is in $path, which the bricks of the module '
          'do not generate.',
          hint: 'Generate the file of the function in a brick of the module.',
          origin: origin,
          path: path,
        ),
    ];

/// The path of the file of the [SettingsEntry.showIf] of [entry] relative
/// to the project root, such as `lib/core/review/review_setting.dart`, or
/// `null` if the entry has no function or its function is not of a file of
/// the app.
String? _functionFileOf(SettingsEntry entry) => switch (entry.showIf) {
      FunctionRef(:final import) when import.isAppFile => 'lib/${import.uri}',
      _ => null,
    };

/// The problems of the file of the widget of [entry], an entry of the
/// module [origin] in a file of the app, which [bricks] of the module
/// generate: no brick, or, when the bricks are [conditional] on the role
/// because the module only uses it, a brick without the role in its
/// [Contribution.when].
List<SmfIssue> _fileIssues(
  SettingsEntry entry,
  ModuleOrigin origin,
  List<BrickContribution> bricks, {
  required bool conditional,
}) {
  final path = entry.file;
  final widget = entry.widget.name;
  if (bricks.isEmpty) {
    return [
      SmfIssue(
        'The widget $widget of a settings entry is in $path, which the '
        'bricks of the module do not generate.',
        hint: 'Generate the file in a brick of the module; with when: '
            '{settingsScreenRole}, only an app with a settings screen gets '
            'it.',
        origin: origin,
        path: path,
      ),
    ];
  }
  return [
    for (final brick in bricks)
      if (conditional && !brick.when.contains(settingsScreenRole))
        SmfIssue(
          'The brick ${brick.bundle.name} of the module generates $path, the '
          'file of the widget $widget of a settings entry, in an app without '
          'a settings screen too: the module only uses the '
          '$settingsScreenRole, and the brick does not name it in its when.',
          hint: 'Contribute the brick with when: {settingsScreenRole}, so '
              'that only an app with a settings screen gets the file.',
          origin: origin,
          path: path,
        ),
  ];
}

/// The problems of the routes that the module of [input] names as the
/// settings screen: only the provider of the role names one, exactly one,
/// which is a route of its own that needs no values.
List<SmfIssue> _checkRoute(ModuleRuleInput<SettingsData> input) =>
    screenRouteIssues(
      input,
      settingsScreenRole,
      [
        for (final data in input.data)
          if (data.value case SettingsScreenRoute(:final name)) name,
      ],
      screen: _screen,
      routeClass: 'SettingsScreenRoute',
    );

/// The problems with the widgets and the functions that the entries of
/// [input] name: a widget or a function in a file of another contributor,
/// a class missing from its file, and one that the provider cannot create
/// as a constant without arguments, and a function missing from its file,
/// one that requires arguments, and one that does not return a `bool`.
///
/// The template of the role reports an entry outside the app, and a
/// function outside it.
List<SmfIssue> _checkEntryWidgets(StructuralRuleInput<SettingsData> input) => [
      for (final data in input.roleInput.data)
        if (data.value case final SettingsEntry entry) ...[
          ..._widgetIssues(input, data.origin, entry),
          ..._functionIssues(input, data.origin, entry),
        ],
    ];

/// The problems with the widget of [entry], which [origin] contributed: a
/// widget in a file of another contributor, which has that problem alone,
/// a class missing from its file, and one that the provider cannot create
/// as a constant without arguments.
List<SmfIssue> _widgetIssues(
  StructuralRuleInput<SettingsData> input,
  ContributionOrigin? origin,
  SettingsEntry entry,
) {
  final SettingsEntry(:widget, file: path) = entry;
  if (path == null) return const [];
  final owner = input.owners[path];
  if (owner != null && !isContributor(owner, origin)) {
    return [
      SmfIssue(
        'The widget ${widget.name} of a settings entry of $origin is in '
        '$path, a file of $owner; an entry shows a widget of its own '
        'contributor.',
        origin: origin,
        path: path,
      ),
    ];
  }
  final symbol = RequiredClass(
    widget.name,
    path: path,
    constConstructor: true,
  );
  return [
    for (final issue in symbol.checkIn(input.files))
      SmfIssue(
        issue.message,
        hint: 'The provider of the $settingsScreenRole knows nothing of the '
            'widget of an entry but its class, so the widget requires no '
            'arguments and can be a constant.',
        origin: origin,
        path: path,
      ),
  ];
}

/// The problems with the [SettingsEntry.showIf] of [entry], which [origin]
/// contributed: a function in a file of another contributor, which has that
/// problem alone, a function missing from its file, one that requires
/// arguments, and one that does not return a `bool`.
List<SmfIssue> _functionIssues(
  StructuralRuleInput<SettingsData> input,
  ContributionOrigin? origin,
  SettingsEntry entry,
) {
  final path = _functionFileOf(entry);
  if (path == null) return const [];
  final function = entry.showIf!;
  final owner = input.owners[path];
  if (owner != null && !isContributor(owner, origin)) {
    return [
      SmfIssue(
        'The function ${function.name} of the settings entry '
        '${entry.widget.name} of $origin is in $path, a file of $owner; an '
        'entry asks a function of its own contributor.',
        origin: origin,
        path: path,
      ),
    ];
  }
  final symbol =
      RequiredFunction(function.name, path: path, returnType: 'bool');
  return [
    for (final issue in symbol.checkIn(input.files))
      SmfIssue(
        issue.message,
        hint: 'The settings screen asks showIf without arguments whether it '
            'shows the entry, each time it builds, and takes the answer at '
            'once.',
        origin: origin,
        path: path,
      ),
  ];
}

/// The entries that the provider of the role does not render: those whose
/// widget none of the files of the provider creates through an import of
/// the file of the widget with a prefix of its own, one that no import of
/// another file has.
///
/// So no provider leaves out an entry that a module declares, or takes the
/// widget of one entry for that of another of the same name, and the tests
/// of the modules need not look into the files of any provider. A file
/// does not import itself, so the widget of an entry is in a file other
/// than the one that creates it. Without the descriptor of a provider in
/// [input], no file renders the entries and there is nothing to check. The
/// template of the role reports an entry outside the app.
List<SmfIssue> _checkEntriesRendered(StructuralRuleInput<SettingsData> input) {
  final providers = {
    for (final module in input.modules)
      if (module.provides.contains(settingsScreenRole)) module.id,
  };
  if (providers.isEmpty) return const [];
  final files = [
    for (final MapEntry(key: path, value: file) in input.files.entries)
      if (input.owners[path] case ModuleOrigin(:final module)
          when providers.contains(module))
        file,
  ];
  final screen = settingsScreenRole.screenIn(input.roleInput);
  return [
    for (final data in input.roleInput.data)
      if (data.value
          case SettingsEntry(widget: TypeRef(:final name), file: final path?)
          when !files.any((file) => invokesThroughOwnPrefix(file, name, path)))
        SmfIssue(
          'The provider of the $settingsScreenRole does not render the '
          'settings entry $name: none of its files creates $name through an '
          'import of $path with a prefix of its own.',
          hint: 'Create the widget of every entry of '
              'SettingsScreenRole.entriesIn() through an import of its file '
              'with a prefix that no import of another file has, such as '
              'entry0, so that widgets of the same name in different files '
              'do not clash.',
          origin: data.origin,
          path: screen?.route.screen.file,
        ),
  ];
}
