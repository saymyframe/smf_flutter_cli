part of '../services.dart';

/// The analytics role; see [AnalyticsRole].
const analyticsRole = AnalyticsRole._();

/// Whether an app collects analytics before its code chose: the value of
/// [AnalyticsRole.collectionOption], and the choice of the [AnalyticsRole].
enum AnalyticsCollection {
  /// The app collects from its first start, until its code turns collection
  /// off. The default.
  on('Yes, from its first start'),

  /// The app collects nothing until its code turns collection on, as once
  /// the user agreed.
  off('No: only once your code turns it on, as after the user agrees');

  const AnalyticsCollection(this.label);

  /// The value as the question of `smf create` offers it.
  final String label;
}

/// The role of the services that record what users do in the app, such as
/// Firebase Analytics; an app can have any number of them.
///
/// The role's template generates `lib/core/analytics/analytics_service.dart`
/// with the `AnalyticsService` interface and
/// `AnalyticsService createAnalyticsService()`, which returns one service
/// that forwards every call to the implementations of all providers. If
/// some are created asynchronously, `bootstrap()` awaits `initAnalytics()`
/// in its platform phase. With a DI container, the service is registered as
/// a lazy singleton.
///
/// The service of the app calls each implementation on its own, and never
/// fails: an implementation that throws, or whose future fails, keeps no
/// other from the call, and its failure does not reach the code that
/// called. That code may not await the call, and then the failure would be
/// an error that nothing catches, which crash reporting reports. In debug
/// mode the service prints the failure, so that an implementation that
/// does not work shows in the console. Each implementation gets a copy of
/// its own of the map of parameters of a call, so that one that changes the
/// map, such as to add a parameter of its own, changes nothing that the
/// caller or another implementation has. An implementation whose factory
/// throws, or whose asynchronous start fails, is left out, and the app
/// starts and works with the others (see [RoleImplementation]).
///
/// `setAnalyticsCollectionEnabled` of the service is the one switch of
/// collection, for every provider of the app:
/// - Once `setAnalyticsCollectionEnabled(false)` completes, nothing that
///   the app logs from then on, and nothing that an SDK records itself from
///   then on, such as a screen, a session or an install, reaches the backend
///   of a provider. This holds until `setAnalyticsCollectionEnabled(true)`
///   completes, and the reverse. What the app logged before the call may
///   still leave with a batch that a provider had queued: an SDK may keep
///   its queue of events on the device and not empty it when it opts out.
/// - Each provider keeps the setting on the device, so that it holds from
///   the first moment of every later start, before any code of the app
///   runs. No other call of the service changes it.
/// - Until the code first chose, the app collects as the constant
///   `analyticsCollectedFromFirstStart` of [file] says, which the template
///   writes from [collectionOption]. A provider whose SDK starts before
///   Dart follows that value in the native projects too, from its render
///   hook ([collectionIn]).
/// - What an SDK asks its backend for its own configuration is out of the
///   guarantee, and so are crash reports, which are the
///   [crashReportingRole]'s.
///
/// In a debug build of an app that collects nothing before its code chose,
/// `bootstrap()` prints at each start that collection waits for the code to
/// turn it on. The template also writes the section [readmeHeading] of the
/// README of the app: whether the app collects from its first start, the
/// switch, and what consent in the EEA and the UK asks of the app.
///
/// A module, or the template of another role, that has something to tell the
/// analytics gives the role its events ([AnalyticsEvents]) and its user
/// properties ([AnalyticsUserProperties]), and knows nothing of the service:
/// it only feeds the role. In an app with such data the template also
/// generates `connectAnalytics()`, which `bootstrap()` calls in its last
/// phase: it logs the events, and sets the user properties at once and when
/// they change. The service of the app sets them again once
/// `setUserId()` gave an implementation the id of a user, and once
/// `setAnalyticsCollectionEnabled(true)` turned its collection on. Each
/// source is connected on its own, so one that throws keeps no other from
/// the analytics, nor the app from its start. The section [readmeHeading] of
/// the README lists what the app sends so, for its privacy policy.
///
/// A provider contributes its implementation as an [AnalyticsImplementation].
/// It may also follow the router, with `when: {routerRole}`: log the screens
/// the user sees with a listener in [RouterRole.screenListeners], or watch
/// the navigators of the router with observers in [RouterRole.observers].
///
/// The app does not wait for one call before it makes the next: its code need
/// not await a call, and `connectAnalytics()` awaits none. So a provider whose
/// SDK may finish the calls in another order sends each call, and each screen
/// view of its listener of the router, only once the one before was answered.
/// Otherwise an event may come before the id of its user or with the name of
/// the next screen, and the older of two values of a user property may come
/// last and stay.
///
/// The user may sign in or out while collection is off, when an SDK may drop
/// the id that it gets. The provider then keeps the last id of `setUserId()`,
/// `null` included, and gives it to its SDK once
/// `setAnalyticsCollectionEnabled(true)` turned collection on, before that
/// call completes and before any later call. It may keep the id in memory:
/// an app that turns collection on at a later start calls `setUserId()` right
/// after it, with the id of the user who is signed in, or with `null` when
/// nobody is.
final class AnalyticsRole extends Role<AnalyticsData> {
  const AnalyticsRole._();

  /// The path of the file with `AnalyticsService`.
  static const file = 'lib/core/analytics/analytics_service.dart';

  /// `--analytics-collection`, whether the app collects analytics from its
  /// first start: `on`, the default, or `off`, the names of the
  /// [AnalyticsCollection]s.
  ///
  /// Some SDKs start before any Dart code runs and record an install or a
  /// session there, so only what the app was generated with can make it
  /// start with collection off: the constant that the template writes and
  /// the native defaults that such a provider writes.
  static const collectionOption = RoleOption.mode(
    name: 'analytics-collection',
    help: 'Whether the app collects analytics from its first start (on, the '
        'default), or nothing until its code turns collection on, as once '
        'the user agreed (off).',
    values: ['on', 'off'],
  );

  /// The heading of the section of the README of the app in which the
  /// template tells whether the app collects from its first start, how the
  /// code turns collection on and off, and what consent asks of the app.
  /// The section of a provider whose SDK starts before Dart, on its native
  /// lines, can refer to it.
  static const readmeHeading = 'Analytics';

  /// The implementations of the service, which the template renders from the
  /// providers' [AnalyticsImplementation]s; modules do not contribute to it.
  static const implementations = SocketRef<CodeSocket>.role(
    analyticsRole,
    'implementations',
    CodeSocket(),
  );

  @override
  String get id => 'analytics';

  @override
  String get description => 'Analytics';

  @override
  RoleCardinality get cardinality => RoleCardinality.many;

  @override
  Set<Role> get uses => {diRole, routerRole};

  @override
  List<SocketRef> get sockets => const [implementations];

  @override
  List<RoleOption> get options => const [collectionOption];

  @override
  RoleInterface get interface => const RoleInterface(files: [file]);

  @override
  RoleTemplate<AnalyticsData> get template => const _AnalyticsTemplate();

  @override
  List<ModuleRule<AnalyticsData>> get moduleRules => const [
        ModuleRule(
          id: _implementationsRuleId,
          description: _implementationsRuleDescription,
          check: _checkImplementations,
        ),
        ModuleRule(
          id: 'analytics.sources',
          description: 'Each source of events or of user properties of a '
              'module is a function of a file of the app that the bricks of '
              'the module generate, given once, with a description of one '
              'line.',
          check: _checkAnalyticsSources,
        ),
      ];

  @override
  List<StructuralRule<AnalyticsData>> get structuralRules => const [
        StructuralRule(
          id: 'analytics.factory_calls',
          description: 'Only the DI container calls createAnalyticsService().',
          check: _checkAnalyticsFactory,
        ),
        StructuralRule(
          id: 'analytics.implementation_factories',
          description: 'The function of every implementation is in its file '
              'and takes no arguments.',
          check: _checkImplementationFactories,
        ),
        StructuralRule(
          id: 'analytics.source_functions',
          description: 'The function of every source of events or of user '
              'properties is a top-level function in its file that requires '
              'no arguments and returns the type of the source.',
          check: _checkAnalyticsSourceFunctions,
        ),
      ];

  /// Whether the app collects analytics from its first start: the choice of
  /// the role in [input], the input of a render hook of the role or of its
  /// provider.
  AnalyticsCollection collectionIn(RoleHookInput<AnalyticsData> input) =>
      input.choice! as AnalyticsCollection;

  /// The sources of events of the app in [input], the input of a hook of
  /// this role or of its provider, in the order of the data of the role
  /// ([RoleHookInput.data]): those of the modules, in the order the modules
  /// were selected, and then those of the templates of roles.
  List<AnalyticsEvents> eventsIn(RoleHookInput<Object> input) => [
        for (final data in dataIn(input))
          if (data.value case final AnalyticsEvents events) events,
      ];

  /// The sources of user properties of the app in [input], in the order of
  /// [eventsIn].
  List<AnalyticsUserProperties> userPropertiesIn(
    RoleHookInput<Object> input,
  ) =>
      [
        for (final data in dataIn(input))
          if (data.value case final AnalyticsUserProperties properties)
            properties,
      ];
}

/// What the [AnalyticsRole] takes from the app: the
/// [AnalyticsImplementation] of each provider, and from each module or
/// template of a role that has something to tell the analytics, the
/// [AnalyticsEvents] and the [AnalyticsUserProperties] of it.
///
/// A module that only tells the analytics something feeds the role (see
/// [ModuleDescriptor.feeds]), as the template of another role does (see
/// [Role.feeds]): the data applies only where the role is present, and the
/// owner renders the same files whether it is or not.
@immutable
sealed class AnalyticsData {
  const AnalyticsData();
}

/// The implementation of `AnalyticsService` that a provider of the
/// [AnalyticsRole] contributes, created with the app or asynchronously, as a
/// [RoleImplementation] is for most service roles:
///
/// ```dart
/// analyticsRole.data(
///   const AnalyticsImplementation(
///     type: TypeRef('BackendAnalyticsService', import: file),
///     create: FactoryRef('createBackendAnalyticsService', import: file),
///   ),
/// )
/// ```
@immutable
final class AnalyticsImplementation extends AnalyticsData {
  /// An implementation of [type] that [create] returns.
  const AnalyticsImplementation({
    required this.type,
    required FactoryRef this.create,
  }) : init = null;

  /// An implementation of [type] created asynchronously: [init] returns a
  /// `Future` of it, which `initAnalytics()` awaits in the platform phase of
  /// `bootstrap()`.
  const AnalyticsImplementation.async({
    required this.type,
    required FactoryRef this.init,
  }) : create = null;

  /// The class of the implementation.
  final TypeRef type;

  /// The function that returns the implementation, if it is created
  /// synchronously.
  final FactoryRef? create;

  /// The function that returns a `Future` of the implementation, if it is
  /// created asynchronously.
  final FactoryRef? init;

  /// The implementation as the service roles take one.
  RoleImplementation get implementation => switch (init) {
        final init? => RoleImplementation.async(type: type, init: init),
        null => RoleImplementation(type: type, create: create!),
      };

  @override
  String toString() => 'implementation $type';
}

/// Events that the app logs on its own: those of a stream of a module or of
/// the template of a role, which knows nothing of the analytics.
///
/// ```dart
/// analyticsRole.data(
///   const AnalyticsEvents(
///     stream: FunctionRef(
///       'checkoutEvents',
///       import: ImportRef.app('core/checkout/checkout_events.dart'),
///     ),
///     description: 'the steps of the checkout, with the number of items',
///   ),
/// )
/// ```
///
/// `connectAnalytics()` of [AnalyticsRole.file] listens to the stream in the
/// last phase of `bootstrap()`, and logs each event through the analytics
/// service of the app. What the stream gives before that is lost, and so is
/// an event that comes while collection is off.
///
/// By that phase the platform services, the preferences and the DI container
/// are ready. The order among the start-up code of the modules within the
/// phase is not defined, so the function works before the code that its owner
/// has in [AppEntryRole.bootstrapLate] ran, and an event that this code sends
/// may be lost.
///
/// The names of the events and of their parameters are the owner's, and its
/// events go to every provider of the app, so they keep to what the common
/// backends take:
/// - names in lower snake_case of at most 40 characters, which start with a
///   letter, and not with `firebase_`, `google_` or `ga_`;
/// - no name of an event that Google Analytics reserves, such as
///   `session_start` or `app_update`;
/// - as values, only texts of at most 100 characters and numbers: a `bool`
///   goes as a text or as 0 and 1, and a list or a map does not go at all.
///
/// Firebase Analytics refuses an event with another name or value, which a
/// debug build prints, while another provider may take it. No event holds
/// what tells who the user is, such as an email address or what the user
/// wrote.
@immutable
final class AnalyticsEvents extends AnalyticsData {
  /// Creates the events of [stream], which [description] tells the reader of
  /// the README of the app.
  const AnalyticsEvents({required this.stream, required this.description});

  /// The type that [stream] returns, as its declaration writes it: the name
  /// of each event, and its parameters.
  static const streamType =
      'Stream<({String name, Map<String, Object> parameters})>';

  /// The top-level function of a file of the app, without parameters, that
  /// returns a broadcast stream of the events, a [streamType]: the same
  /// stream at each call.
  ///
  /// The rule `analytics.source_functions` checks that the function is there,
  /// requires no arguments and returns the type. Nothing checks that the
  /// stream is a broadcast stream and the same at each call, so a test of the
  /// owner does.
  final FunctionRef stream;

  /// What the events are, as one line of at most 100 characters that follows
  /// "Events:", such as `the steps of the checkout`, without a period at its
  /// end. The README of the app lists it, for the privacy policy of the app.
  final String description;

  /// Describes what is wrong with the events on their own, or returns an
  /// empty list.
  List<String> problems() => _sourceProblems(
        'The source of analytics events ${stream.name}',
        function: stream,
        textName: 'description',
        text: description,
      );

  @override
  String toString() => 'source of analytics events ${stream.name}';
}

/// User properties that the app sets on its own: those of a listenable of a
/// module or of the template of a role, which knows nothing of the
/// analytics.
///
/// ```dart
/// analyticsRole.data(
///   const AnalyticsUserProperties(
///     listenable: FunctionRef(
///       'textSizeProperties',
///       import: ImportRef.app('core/text_size/text_size.dart'),
///     ),
///     description: 'the size of the texts that the user chose',
///   ),
/// )
/// ```
///
/// `connectAnalytics()` of [AnalyticsRole.file] sets every property in the
/// last phase of `bootstrap()`, and a property again when its value changes.
/// A key that leaves the map clears its property. The analytics service of
/// the app sets them all again once `setUserId()` gave a provider the id of
/// a user, since a provider may keep the properties of each user apart, and
/// once `setAnalyticsCollectionEnabled(true)` turned collection on, since a
/// provider drops what it gets before that. The function works before the
/// code that its owner has in [AppEntryRole.bootstrapLate] ran, as that of
/// [AnalyticsEvents] does.
///
/// So the properties describe this installation of the app, such as a
/// setting of it, and never the account of a user: the app sets them for
/// whoever signs in on the device. A property belongs to one source, and its
/// owner names it so that no other has the name.
///
/// They go to every provider of the app, so they keep to what the common
/// backends take: names in lower snake_case of at most 24 characters, which
/// start with a letter, and not with `firebase_`, `google_` or `ga_`, and
/// values of at most 36.
@immutable
final class AnalyticsUserProperties extends AnalyticsData {
  /// Creates the user properties of [listenable], which [description] tells
  /// the reader of the README of the app.
  const AnalyticsUserProperties({
    required this.listenable,
    required this.description,
  });

  /// The type that [listenable] returns, as its declaration writes it: the
  /// value of each property by its name.
  static const listenableType = 'ValueListenable<Map<String, String>>';

  /// The top-level function of a file of the app, without parameters, that
  /// returns the listenable of the properties, a [listenableType]: the same
  /// listenable at each call.
  ///
  /// The rule `analytics.source_functions` checks that the function is there,
  /// requires no arguments and returns the type. Nothing checks that the
  /// listenable is the same at each call, so a test of the owner does.
  final FunctionRef listenable;

  /// What the properties are, as one line of at most 100 characters that
  /// follows "User properties:", such as `the size of the texts`, without a
  /// period at its end. The README of the app lists it, for the privacy
  /// policy of the app.
  final String description;

  /// Describes what is wrong with the user properties on their own, or
  /// returns an empty list.
  List<String> problems() => _sourceProblems(
        'The source of user properties ${listenable.name}',
        function: listenable,
        textName: 'description',
        text: description,
      );

  @override
  String toString() => 'source of user properties ${listenable.name}';
}

/// [data] as a [_Source], or `null` for the implementation of a provider.
_Source? _analyticsSourceOf(AnalyticsData data) => switch (data) {
      final AnalyticsEvents events => (
          name: '$events',
          kind: 'a source of analytics events',
          function: events.stream,
          returnType: AnalyticsEvents.streamType,
          use: 'listens to the stream',
          problems: events.problems(),
        ),
      final AnalyticsUserProperties properties => (
          name: '$properties',
          kind: 'a source of user properties',
          function: properties.listenable,
          returnType: AnalyticsUserProperties.listenableType,
          use: 'follows the ValueListenable<Map<String, String>>',
          problems: properties.problems(),
        ),
      AnalyticsImplementation() => null,
    };

/// The problems of the events and of the user properties of the module of
/// [input]; see [_checkModuleSources].
///
/// The template of the role checks those of the templates of roles.
List<SmfIssue> _checkAnalyticsSources(ModuleRuleInput<AnalyticsData> input) => [
      ..._checkModuleSources(input, _analyticsSourceOf),
      ..._repeatedSourceProblems([
        for (final data in input.data)
          (data.value, ModuleOrigin(input.module.id)),
      ]),
    ];

/// The problem of each source in [sources], each with who gives it, that is
/// there more than once: the app would connect its function as many times,
/// and send each event as many times.
List<SmfIssue> _repeatedSourceProblems(
  List<(AnalyticsData, ContributionOrigin)> sources,
) {
  final given = <(String, String)>{};
  final repeated = <(String, String)>{};
  return [
    for (final (value, origin) in sources)
      if (_analyticsSourceOf(value) case final source?)
        if ((source.function.import.uri, source.function.name)
            case final function
            when !given.add(function) && repeated.add(function))
          SmfIssue(
            'The ${source.name} is given more than once, so the app would '
            'send what it gives as many times.',
            hint: 'Give each function to the role once.',
            origin: origin,
          ),
  ];
}

/// The problems with the functions of the events and of the user properties
/// of the app in [input]; see [_checkSourceFunctions].
List<SmfIssue> _checkAnalyticsSourceFunctions(
  StructuralRuleInput<AnalyticsData> input,
) =>
    _checkSourceFunctions(input, _analyticsSourceOf);

/// The problems of files of modules in [input] that take the service of the
/// role from its factory; see [_checkFactoryCalls].
List<SmfIssue> _checkAnalyticsFactory(
  StructuralRuleInput<AnalyticsData> input,
) =>
    _checkFactoryCalls(input, 'createAnalyticsService', AnalyticsRole.file);

/// What `bootstrap()` of a debug build of an app that collects nothing
/// before its code chose prints at each start.
const _collectionOffMessage = 'Analytics: this app collects nothing on a '
    'device until its code turns collection on there with '
    'setAnalyticsCollectionEnabled(true), as once the user agreed. See the '
    'section ${AnalyticsRole.readmeHeading} of README.md.';

/// The section of the role in the README of an app that collects as
/// [collection] says from its first start: what the app does before its
/// code chose, the switch, which every provider keeps, how to change what
/// the app does before its code chose, consent in the EEA and the UK, the
/// switch that withdraws consent, the privacy policy, and what the setting
/// does not cover. It holds with every provider and names none.
///
/// In an app with [events] or user [properties] that the app sends on
/// its own, it also lists them for the privacy policy, and tells what becomes
/// of them while collection is off and without the id of a user.
String _analyticsReadmeSection(
  AnalyticsCollection collection, {
  required List<AnalyticsEvents> events,
  required List<AnalyticsUserProperties> properties,
}) {
  final option = '--${AnalyticsRole.collectionOption.name}';
  final mode = switch (collection) {
    AnalyticsCollection.on => 'This app was generated with `$option=on`: it '
        'collects analytics from its first start, until its code turns '
        'collection off. `analyticsCollectedFromFirstStart` in '
        '`${AnalyticsRole.file}` is `true`.',
    AnalyticsCollection.off => 'This app was generated with `$option=off`: it '
        'collects nothing until its code turns collection on, as once the '
        'user agreed. `analyticsCollectedFromFirstStart` in '
        '`${AnalyticsRole.file}` is `false`, and a debug build prints a line '
        'at each start that says so.',
  };
  final sources = StringBuffer();
  if (events.isNotEmpty || properties.isNotEmpty) {
    sources.writeln(
      'Besides what its code logs through the analytics service, and what an '
      'SDK records itself, the app sends this on its own. Name it in the '
      'privacy policy too:\n',
    );
    for (final source in events) {
      sources.writeln('- Events: ${source.description}.');
    }
    for (final source in properties) {
      sources.writeln('- User properties: ${source.description}.');
    }
    sources.writeln();
  }
  if (events.isNotEmpty) {
    sources.writeln(
      'An event that comes while collection is off is lost: the app does not '
      'keep it until collection is on.\n',
    );
  }
  if (properties.isNotEmpty) {
    sources.writeln(
      'The user properties describe this installation of the app, not an '
      'account. The app sets them at each start, sets one again when it '
      'changes, and sets all of them again after `setUserId()` with the id of '
      'a user and after `setAnalyticsCollectionEnabled(true)`. A provider may '
      'hold the user properties until the app identifies a user with '
      '`setUserId()`, so its backend may not show them before.\n',
    );
  }
  return '''
$mode

`setAnalyticsCollectionEnabled()` of the analytics service is the one switch, for every provider of the app. Once a call with `false` completes, nothing that the app logs from then on, and nothing that an SDK records itself from then on, such as a screen or a session, reaches the backend of a provider, until a call with `true` completes. What the app logged before the call may still leave with a batch that a provider had queued. Every provider keeps the setting on the device, so what the code chose holds from the first moment of every later start. `analyticsCollectedFromFirstStart` applies only on a device where the code never chose.

Off means that nothing recorded while collection is off is sent. It does not mean that no SDK writes to the device: an SDK keeps at least the setting there.

To change what the app does before its code chose, change `analyticsCollectedFromFirstStart`, and the native lines of each provider whose SDK starts before Dart, which its section of this README names. Or generate the app again with the other value of `$option`.

In the European Economic Area, the ePrivacy rules generally need the consent of the user before an app stores or reads analytics data on the device. In the UK, the Privacy and Electronic Communications Regulations, as the Data (Use and Access) Act 2025 amended them, let some analytics run without consent: storage whose only purpose is statistics on how the app is used, to improve it, as long as the user gets clear information about it and a simple and free way to object. The guidance of the ICO tells what qualifies. Where consent is needed, generate the app with `$option=off`, ask the user in a screen of your own, such as a page of the onboarding, and call `setAnalyticsCollectionEnabled(true)` once the user agreed. SMF shows no consent dialog.

Apple's App Review Guideline 5.1.1(ii) asks for an easily accessible and understandable way to withdraw consent: give the settings screen a switch that calls `setAnalyticsCollectionEnabled()`.

The App Store and Google Play ask for a link to a privacy policy in the listing of the app and inside the app. Say there what the analytics of the app collect.

${sources}Crash reports are another role, which this setting does not stop.

This is not legal advice.
''';
}

/// What the role adds to its note in an app that sends [events] or user
/// [properties] on its own: where the app does so, and how a source is added.
String _analyticsSourcesNote({required bool events, required bool properties}) {
  const ofEvents = "`_connectEvents('<name>', <function>)` for a function that "
      'returns a broadcast `Stream` of events';
  const ofProperties = "`_connectUserProperties('<name>', <function>)` for a "
      'function that returns a `ValueListenable` of user properties';
  final entries = [
    if (events) ofEvents,
    if (properties) ofProperties,
  ].join(', and ');
  const ofInstallation = ' The user properties describe the installation of '
      'the app, and the service sets them again for each user who signs in, so '
      'a source of them never holds data of an account: set that with '
      '`setUserProperty()` after `setUserId()`.';
  return '''
- `connectAnalytics()` in `${AnalyticsRole.file}` sends what the modules of the app give the analytics, and only `bootstrap()` calls it. It has a line for each source: $entries. So never log the events of a source a second time, and name what a new source sends in the section `${AnalyticsRole.readmeHeading}` of `README.md`.${properties ? ofInstallation : ''}
''';
}

/// The code of the file of the role that connects the sources in [data], the
/// data of the role, to the analytics service of the app, after an empty
/// line: `connectAnalytics()`, which `bootstrap()` calls, and what it needs
/// for [events] and for user [properties]. It is no code for an app without
/// sources, whose line in the template goes away.
///
/// The files of the functions are imported with a prefix of the template's
/// own, `source0` for the first file, so that no function can hide or be
/// hidden by a name of the file.
Fragment _analyticsSourcesCode(
  List<AnalyticsData> data, {
  required bool events,
  required bool properties,
}) {
  if (!events && !properties) return const Fragment('');
  final files = <String, ImportRef>{};
  final connections = StringBuffer();
  for (final value in data) {
    final source = _analyticsSourceOf(value);
    if (source == null) continue;
    final function = source.function;
    final file = files.putIfAbsent(
      function.import.uri,
      () => function.import.withPrefix('source${files.length}'),
    );
    final connect =
        value is AnalyticsEvents ? '_connectEvents' : '_connectUserProperties';
    connections.writeln(
      "  $connect('${function.name}', ${function.codeWith(file.prefix)});",
    );
  }
  return Fragment(
    [
      '''

/// Connects the analytics to what the modules of the app tell them:
${events ? '/// - each event of their streams is logged;\n' : ''}${properties ? '/// - each of their user properties is set, and set again when it changes.\n' : ''}///
/// `bootstrap()` calls it in its last phase, and nothing else in the app
/// does. Each source is connected on its own: one that throws keeps no other
/// from the analytics, nor the app from its start, and in debug mode its
/// error is printed.
///
/// It may run again, as a test does to see what the next launch of the app
/// sends: it ends the connections that it made before, so that nothing is
/// sent twice.
void connectAnalytics() {
  for (final disconnect in _connections) {
    disconnect();
  }
  _connections.clear();
${properties ? '  _userProperties.clear();\n' : ''}$connections}

/// What ends each connection that [connectAnalytics] made.
final List<void Function()> _connections = [];

/// Connects the source of the function [name] with [connect], on its own:
/// what it throws reaches nobody, and is printed in debug mode.
void _connectAlone(String name, void Function() connect) {
  try {
    connect();
  } on Object catch (error) {
    if (kDebugMode) {
      debugPrint(
        '\$name() failed, so the app sends nothing of it to the analytics: '
        '\$error',
      );
    }
  }
}

/// Prints in debug mode the [error] that the connected source of the function
/// [name] gave. The source stays connected, so what it gives next is sent.
void _printSourceError(String name, Object error) {
  if (kDebugMode) {
    debugPrint(
      '\$name() gave an error, which the analytics leave out: \$error',
    );
  }
}''',
      if (events) _connectEventsCode,
      if (properties) _connectUserPropertiesCode,
    ].join('\n\n'),
    imports: [
      const ImportRef('dart:async'),
      _foundation,
      ...files.values,
    ],
  );
}

/// The function of [_analyticsSourcesCode] that connects events.
const _connectEventsCode = '''
/// Logs each event of the stream that [stream], the function [name],
/// returns.
void _connectEvents(
  String name,
  Stream<({String name, Map<String, Object> parameters})> Function() stream,
) => _connectAlone(name, () {
  final subscription = stream().listen(
    (event) => unawaited(
      _analyticsService.logEvent(event.name, parameters: event.parameters),
    ),
    onError: (Object error) => _printSourceError(name, error),
  );
  _connections.add(() async {
    try {
      await subscription.cancel();
    } on Object catch (error) {
      _printSourceError(name, error);
    }
  });
});''';

/// The functions of [_analyticsSourcesCode] that connect user properties and
/// set them again.
const _connectUserPropertiesCode = '''
/// Sets each user property of the listenable that [properties], the function
/// [name], returns, sets one again when its value changes, and clears one
/// whose key leaves the map.
///
/// They describe the installation of the app, never the account of a user:
/// each user who signs in gets them, see [_setUserPropertiesAgain].
void _connectUserProperties(
  String name,
  ValueListenable<Map<String, String>> Function() properties,
) => _connectAlone(name, () {
  final listenable = properties();
  var last = const <String, String>{};
  void update() {
    try {
      final before = last;
      last = Map.of(listenable.value);
      for (final property in {...before.keys, ...last.keys}) {
        final value = last[property];
        if (value != before[property]) _setUserProperty(property, value);
      }
    } on Object catch (error) {
      _printSourceError(name, error);
    }
  }

  listenable.addListener(update);
  _connections.add(() {
    try {
      listenable.removeListener(update);
    } on Object catch (error) {
      _printSourceError(name, error);
    }
  });
  update();
});

/// The value that [connectAnalytics] last gave each user property, `null` for
/// one that it cleared.
final Map<String, String?> _userProperties = {};

/// Sets the user property [name] to [value], or clears it with `null`, and
/// keeps it for [_setUserPropertiesAgain].
void _setUserProperty(String name, String? value) {
  _userProperties[name] = value;
  unawaited(_analyticsService.setUserProperty(name: name, value: value));
}

/// Gives [service] the user properties again, each on its own: once it has
/// the id of a user, since it may keep the properties of each user apart, and
/// once collection is on, since it dropped what it got before that.
Future<void> _setUserPropertiesAgain(AnalyticsService service) async {
  await Future.wait([
    for (final MapEntry(key: name, :value) in _userProperties.entries)
      _AnalyticsServices._callAlone(
        service,
        (service) => service.setUserProperty(name: name, value: value),
      ),
  ]);
}''';

final class _AnalyticsTemplate extends _ServiceTemplate<AnalyticsData> {
  const _AnalyticsTemplate();

  @override
  Role<AnalyticsData> get role => analyticsRole;

  @override
  RoleImplementation? implementationOf(AnalyticsData data) => switch (data) {
        AnalyticsImplementation(:final implementation) => implementation,
        AnalyticsEvents() || AnalyticsUserProperties() => null,
      };

  @override
  String get implementationClass => 'AnalyticsImplementation';

  @override
  MasonBundle get bundle => analyticsRoleBundle;

  @override
  String get file => AnalyticsRole.file;

  @override
  String get service => 'AnalyticsService';

  @override
  String get factory => 'createAnalyticsService';

  @override
  String get initFunction => 'initAnalytics';

  @override
  String get variable => '_analyticsServices';

  @override
  SocketRef<CodeSocket> get implementations => AnalyticsRole.implementations;

  @override
  String get agentNote => '''
- Record what users do through `$service` of `$file`, never through the SDK of a provider. `$factory()` returns the one service of the app. Call it where the state of a screen is created, or, with a DI container in the app, take the service from the container instead.
- The service never fails, and you need not await a call: in debug mode it prints the failure of a provider.
- `setAnalyticsCollectionEnabled()` is the one switch of collection, and every provider keeps it on the device across starts. Until the code first chose, the app collects as `analyticsCollectedFromFirstStart` in that file says, and a provider whose SDK starts before Dart has native lines for it, which its section of `README.md` names. Change them together.
- A new provider implements `$service`. The function that creates it gets an entry in `$variable` in that file, `?_createAlone('<name>', <function>)`, or, if it starts asynchronously, one in `$initFunction()`, which the file has once a provider needs it.
''';

  /// Checks the implementations, and what the module rule
  /// `analytics.sources` cannot see: the sources of the templates of roles,
  /// which that rule does not read.
  @override
  List<SmfIssue> validate(RoleHookInput<AnalyticsData> input) => [
        ...super.validate(input),
        ..._templateSourceProblems(input, _analyticsSourceOf),
        ..._repeatedSourceProblems([
          for (final RoleData(:value, :origin) in input.data)
            if (origin case final RoleTemplateOrigin template)
              (value, template),
        ]),
      ];

  /// Whether the app collects from its first start: the value of
  /// [AnalyticsRole.collectionOption], or its first value, which the
  /// question offers first and which a run without a terminal takes without
  /// asking.
  @override
  Future<Object?> choose(RoleChoiceContext<AnalyticsData> context) async {
    final given = context.option(AnalyticsRole.collectionOption.name);
    if (given != null) return AnalyticsCollection.values.byName(given);
    final environment = context.environment;
    if (!environment.interactive) return AnalyticsCollection.values.first;
    return environment.prompter.select<AnalyticsCollection>(
      'Does the app collect analytics before the user agrees?',
      AnalyticsCollection.values,
      display: (collection) => collection.label,
      defaultValue: AnalyticsCollection.values.first,
    );
  }

  @override
  Map<String, String> optionsOf(Object? choice) => {
        AnalyticsRole.collectionOption.name:
            (choice! as AnalyticsCollection).name,
      };

  /// The implementations, whether the app collects from its first start as
  /// the value of the constant `analyticsCollectedFromFirstStart`, the
  /// section of the role in the README of the app, in an app that collects
  /// nothing before its code chose, the line that `bootstrap()` of a debug
  /// build prints about it, and in an app with sources, what connects them.
  @override
  RoleOutput render(RoleHookInput<AnalyticsData> input) {
    final collection = analyticsRole.collectionIn(input);
    final events = analyticsRole.eventsIn(input);
    final properties = analyticsRole.userPropertiesIn(input);
    final hasSources = events.isNotEmpty || properties.isNotEmpty;
    return RoleOutput(
      fragments: [
        ...super.render(input).fragments,
        if (collection == AnalyticsCollection.off)
          SocketContribution.code(
            AppEntryRole.bootstrapEarly,
            Fragment(
              'if (kDebugMode && !analyticsCollectedFromFirstStart) {\n'
              '  debugPrint(${SmfNames.dartString(_collectionOffMessage)});\n'
              '}',
              imports: [_foundation, import],
            ),
          ),
        if (hasSources) ...[
          // The last phase: the platform services, the preferences and the
          // DI container are ready by then. Its order among the start-up
          // code that other modules have in this phase is not defined.
          SocketContribution.code(
            AppEntryRole.bootstrapLate,
            Fragment('connectAnalytics();', imports: [import]),
          ),
          AppEntryRole.agentSections.entry(
            role.description,
            AgentNote.ofRole(
              _analyticsSourcesNote(
                events: events.isNotEmpty,
                properties: properties.isNotEmpty,
              ),
            ),
          ),
        ],
        AppEntryRole.readmeSections.entry(
          AnalyticsRole.readmeHeading,
          _analyticsReadmeSection(
            collection,
            events: events,
            properties: properties,
          ),
        ),
      ],
      vars: {
        'analytics_collected_from_first_start':
            collection == AnalyticsCollection.on,
        'analytics_sources': _analyticsSourcesCode(
          [for (final data in input.data) data.value],
          events: events.isNotEmpty,
          properties: properties.isNotEmpty,
        ),
        'analytics_set_collection': _setterCode(
          'setAnalyticsCollectionEnabled(enabled)',
          againIf: properties.isEmpty ? null : 'enabled',
        ),
        'analytics_set_user_id': _setterCode(
          'setUserId(userId)',
          againIf: properties.isEmpty ? null : 'userId != null',
        ),
      },
    );
  }

  /// The function that a method of the service of the app calls with each
  /// implementation, which makes [call] on it. In an app with user
  /// properties, the implementation then gets them again if [againIf] holds.
  static String _setterCode(String call, {required String? againIf}) =>
      againIf == null
          ? '(service) => service.$call'
          : '(service) async {\n'
              '        await service.$call;\n'
              '        if ($againIf) await _setUserPropertiesAgain(service);\n'
              '      }';
}
