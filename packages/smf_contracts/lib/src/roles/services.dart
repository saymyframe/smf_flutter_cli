import 'package:mason/mason.dart' show MasonBundle;
import 'package:meta/meta.dart';
import 'package:smf_contracts/bundles/ads_role_bundle.dart';
import 'package:smf_contracts/bundles/ads_role_setting_bundle.dart';
import 'package:smf_contracts/bundles/analytics_role_bundle.dart';
import 'package:smf_contracts/bundles/auth_role_bundle.dart';
import 'package:smf_contracts/bundles/crash_reporting_role_bundle.dart';
import 'package:smf_contracts/bundles/events_role_bundle.dart';
import 'package:smf_contracts/bundles/feedback_role_bundle.dart';
import 'package:smf_contracts/bundles/feedback_role_setting_bundle.dart';
import 'package:smf_contracts/bundles/notifications_role_bundle.dart';
import 'package:smf_contracts/bundles/notifications_role_setting_bundle.dart';
import 'package:smf_contracts/bundles/notifications_role_step_bundle.dart';
import 'package:smf_contracts/bundles/preferences_role_bundle.dart';
import 'package:smf_contracts/bundles/purchases_role_bundle.dart';
import 'package:smf_contracts/bundles/purchases_role_setting_bundle.dart';
import 'package:smf_contracts/bundles/push_role_bundle.dart';
import 'package:smf_contracts/bundles/remote_config_role_bundle.dart';
import 'package:smf_contracts/bundles/rest_role_bundle.dart';
import 'package:smf_contracts/bundles/rest_role_session_bundle.dart';
import 'package:smf_contracts/bundles/review_role_bundle.dart';
import 'package:smf_contracts/bundles/review_role_setting_bundle.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_contracts/src/roles/brick_templates.dart';
import 'package:smf_contracts/src/roles/contributors.dart';
import 'package:smf_contracts/src/roles/symbol_uses.dart';

part 'services/ads.dart';
part 'services/analytics.dart';
part 'services/auth.dart';
part 'services/crash_reporting.dart';
part 'services/events.dart';
part 'services/feedback.dart';
part 'services/notifications.dart';
part 'services/preferences.dart';
part 'services/purchases.dart';
part 'services/push.dart';
part 'services/remote_config.dart';
part 'services/rest.dart';
part 'services/review.dart';

/// The implementation of a service role that a provider contributes as its
/// data, such as the Firebase implementation of `CrashReporter`.
///
/// The service roles are [eventsRole], [preferencesRole], [analyticsRole],
/// [crashReportingRole], [authRole], [notificationsRole], [pushRole],
/// [purchasesRole], [restRole], [remoteConfigRole], [reviewRole],
/// [feedbackRole] and [adsRole].
/// Each generates the interface of its service and a factory that returns
/// the implementation, or, for a role with many providers, one service that
/// forwards every call to all of them. Every provider contributes exactly
/// one implementation, for most of them a [RoleImplementation]:
///
/// ```dart
/// crashReportingRole.data(
///   const RoleImplementation(
///     type: TypeRef('BackendCrashReporter', import: file),
///     create: FactoryRef('createBackendCrashReporter', import: file),
///   ),
/// )
/// ```
///
/// The [analyticsRole], the [authRole], the [remoteConfigRole] and the
/// [adsRole] take more than implementations, so their providers contribute an
/// [AnalyticsImplementation], an [AuthImplementation], a
/// [RemoteConfigImplementation] or an [AdsImplementation] instead.
///
/// The factory takes no services: the services work without a DI
/// container. The role registers its service in the DI container when one
/// is present, but for the [authRole], the [notificationsRole], the
/// [pushRole], the [purchasesRole], the [restRole], the [remoteConfigRole],
/// the [reviewRole], the [feedbackRole] and the [adsRole], which register
/// nothing: the code of an app does not use the service of their provider,
/// only the controller that the role generates over it, the session of
/// [AuthRole], the notifications of [NotificationsRole], the push messages
/// of [PushRole], the purchases of [PurchasesRole], the client of
/// [RestRole], the values of remote config of [RemoteConfigRole], the
/// reviews of [ReviewRole], the way to write of [FeedbackRole] and the ads
/// of [AdsRole].
///
/// A role that an app can have several providers of creates each
/// implementation on its own: one whose factory throws, or whose
/// asynchronous start fails, is left out, so that the app starts and the
/// other implementations work without it, and in debug mode its error is
/// printed with the name of its factory.
@immutable
final class RoleImplementation {
  /// An implementation of [type] that [create] returns.
  const RoleImplementation({
    required this.type,
    required FactoryRef this.create,
  }) : init = null;

  /// An implementation of [type] created asynchronously: [init] returns a
  /// `Future` of it, which the role awaits in the platform phase of
  /// `bootstrap()`.
  const RoleImplementation.async({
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

  /// Whether the implementation is created asynchronously.
  bool get isAsync => init != null;

  /// The function that creates the implementation: [create] or [init].
  FactoryRef get factory => create ?? init!;

  /// Describes what is wrong with the implementation, or returns an empty
  /// list.
  List<String> problems() => [
        ...type.problems(),
        ...factory.problems(),
        if (factory.deps.isNotEmpty)
          'The factory ${factory.name} of $type must take no services.',
      ];

  @override
  String toString() => 'implementation $type';
}

List<SmfIssue> _checkImplementations<D extends Object>(
  ModuleRuleInput<D> input,
) {
  final role = input.roleInput.role;
  final provides = input.module.provides.contains(role);
  final origin = ModuleOrigin(input.module.id);
  // The rule is of the service roles, whose templates render the
  // implementations into a socket of their own. The other sockets of such a
  // role are for the modules, such as the restorers of the preferences.
  final template = role.template! as _ServiceTemplate<D>;
  final implementations = template.implementations;
  // The data of a role may hold more than implementations, such as the
  // ways to sign in of the auth role, which other modules give.
  final given = [
    for (final data in input.data)
      if (template.implementationOf(data.value) != null) data,
  ];
  return [
    for (final contribution in input.contributions)
      if (contribution is SocketContribution &&
          contribution.socket == implementations)
        SmfIssue(
          'The module contributes code to the ${contribution.socket}, which '
          'the template of the role fills from the implementations.',
          hint: 'Contribute the implementation as data of the role, '
              '${template.implementationClass}, instead.',
          origin: origin,
        ),
    if (!provides && given.isNotEmpty)
      SmfIssue(
        'The module contributes an implementation to the $role, which only '
        'its providers do.',
        origin: origin,
      ),
    if (provides && given.length != 1)
      SmfIssue(
        'A provider of the $role contributes exactly one implementation, but '
        'the module contributes ${given.length}.',
        origin: origin,
      ),
  ];
}

const _implementationsRule = ModuleRule<RoleImplementation>(
  id: _implementationsRuleId,
  description: _implementationsRuleDescription,
  check: _checkImplementations,
);

const _implementationsRuleId = 'services.implementations';

const _implementationsRuleDescription = 'Every provider of a service role, '
    'and only a provider, contributes one implementation, and no module '
    'contributes code to the socket of the implementations of the role.';

/// The problems of files of modules in [input] that call or tear off
/// [factory], the function in the role's [file] that returns the service of
/// a service role, unless the module provides the DI role.
///
/// Only the DI container creates the service; other code receives it through
/// `resolve` in a composition file or through the dependencies of its own
/// factory, so there is one way to get a service. [hint] tells the owner of
/// a file what to do instead.
///
/// With [templates], the files of the templates of other roles are checked
/// too: for a role that gives them its service in a way of its own, as the
/// preferences do with their restorers.
List<SmfIssue> _checkFactoryCalls<D extends Object>(
  StructuralRuleInput<D> input,
  String factory,
  String file, {
  String hint = 'Resolve the service in the composition file of a feature, '
      'or take it as a dependency of your own factory.',
  bool templates = false,
}) {
  final issues = <SmfIssue>[];
  for (final MapEntry(key: path, value: index) in input.files.entries) {
    final owner = input.owners[path];
    final mayCall = switch (owner) {
      ModuleOrigin(:final module) =>
        input.module(module)?.provides.contains(diRole) ?? false,
      // The template of the role itself declares the factory.
      RoleTemplateOrigin(:final role) =>
        !templates || identical(role, input.roleInput.role),
      _ => true,
    };
    if (mayCall || !usesSymbols(index, {factory}, file)) continue;
    issues.add(
      SmfIssue(
        '$path calls $factory(), which only the DI container calls.',
        hint: hint,
        origin: owner,
        path: path,
      ),
    );
  }
  return issues;
}

/// The problems with the functions that the implementations of the role in
/// [input] name: a function missing from its file of the app, or one that
/// needs arguments, since the template calls it without any.
///
/// Functions from other packages are left to the compiler.
List<SmfIssue> _checkImplementationFactories<D extends Object>(
  StructuralRuleInput<D> input,
) {
  final issues = <SmfIssue>[];
  for (final (:implementation, :origin)
      in _implementationsIn(input.roleInput)) {
    final factory = implementation.factory;
    if (!factory.import.isAppFile) continue;
    final symbol = RequiredFunction(
      factory.name,
      path: 'lib/${factory.import.uri}',
    );
    for (final issue in symbol.checkIn(input.files)) {
      issues.add(
        SmfIssue(
          issue.message,
          hint: 'The template of the role calls it without arguments.',
          origin: origin,
          path: issue.path,
        ),
      );
    }
  }
  return issues;
}

/// The longest text with which a source, such as the reason of an [AdFree],
/// is listed in the README of the app.
const _maxSourceText = 100;

/// A source: data of a role that names a function of the app, which the
/// template of the role calls and follows, such as an [AdFree] of the
/// [adsRole]. The owner of a source, a module or the template of a role,
/// only gives the role data.
typedef _Source = ({
  /// The source as a message names it, such as `source of ad-free paid`.
  String name,

  /// What the source is, such as `a source of ad-free`.
  String kind,

  /// The function of the source.
  FunctionRef function,

  /// The type that the function returns, as its declaration writes it.
  String returnType,

  /// What the template of the role does with what the function returns,
  /// such as `follows the ValueListenable<bool>`.
  String use,

  /// What is wrong with the source on its own.
  List<String> problems,
});

/// What is wrong on its own with a source that messages call [what], whose
/// [function] is to be a function of a file of the app, and whose [text],
/// called [textName], such as `reason`, the README of the app lists on one
/// line.
List<String> _sourceProblems(
  String what, {
  required FunctionRef function,
  required String textName,
  required String text,
}) {
  final problems = [...function.problems()];
  if (!function.import.isAppFile) {
    problems.add(
      '$what is of ${function.import.uri}, which is no file of the app.',
    );
  }
  if (text.trim().isEmpty) {
    problems.add('$what has no $textName.');
  } else if (text != text.trim() ||
      text.contains('\n') ||
      text.contains('\r')) {
    problems.add(
      '$what has a $textName that is not one line of text without spaces '
      'around it.',
    );
  } else if (text.endsWith('.')) {
    problems.add(
      '$what has a $textName that ends with a period, though the README of '
      'the app puts it inside a sentence.',
    );
  }
  if (text.length > _maxSourceText) {
    problems.add(
      '$what has a $textName of ${text.length} characters; at most '
      '$_maxSourceText fit.',
    );
  }
  return problems;
}

/// The problems of the sources of the module of [input], which [sourceOf]
/// finds in its data: those of a source on its own, and a function in a file
/// that the bricks of the module, those that apply in the app, do not
/// generate.
///
/// A module rule does not read the data of the templates of roles: see
/// [_templateSourceProblems].
List<SmfIssue> _checkModuleSources<D extends Object>(
  ModuleRuleInput<D> input,
  _Source? Function(D data) sourceOf,
) {
  final origin = ModuleOrigin(input.module.id);
  final generated = textTemplatesOf(input.contributions);
  return [
    for (final RoleData(:value) in input.data)
      if (sourceOf(value) case final source?)
        if (source.problems.isNotEmpty)
          for (final problem in source.problems)
            SmfIssue(problem, origin: origin)
        else if ('lib/${source.function.import.uri}' case final path
            when !generated.containsKey(path))
          SmfIssue(
            'The function ${source.function.name} of ${source.kind} is in '
            '$path, which the bricks of the module do not generate.',
            hint: 'Generate the file in a brick of the module, in every app '
                'with the module.',
            origin: origin,
            path: path,
          ),
  ];
}

/// The problems of the sources of the templates of roles in [input], which
/// [sourceOf] finds in the data of the role: those of a source on its own.
/// Each has the template that gave the source as its origin.
///
/// The template of the role reports them in its `validate` hook, since the
/// module rule of the sources sees those of modules only.
List<SmfIssue> _templateSourceProblems<D extends Object>(
  RoleHookInput<D> input,
  _Source? Function(D data) sourceOf,
) =>
    [
      for (final RoleData(:value, :origin) in input.data)
        if (origin case final RoleTemplateOrigin template)
          for (final problem in sourceOf(value)?.problems ?? const <String>[])
            SmfIssue(problem, origin: template),
    ];

/// The problems with the functions of the sources of the app in [input],
/// which [sourceOf] finds in the data of the role: a function missing from
/// its file of the app, one that needs arguments, since the template calls
/// it without any, and one that does not say that it returns the type of
/// the source.
///
/// [_checkModuleSources] and [_templateSourceProblems] report a function
/// outside the app.
List<SmfIssue> _checkSourceFunctions<D extends Object>(
  StructuralRuleInput<D> input,
  _Source? Function(D data) sourceOf,
) =>
    [
      for (final RoleData(:value, :origin) in input.roleInput.data)
        if (sourceOf(value) case final source?
            when source.function.import.isAppFile)
          for (final issue in RequiredFunction(
            source.function.name,
            path: 'lib/${source.function.import.uri}',
            returnType: source.returnType,
          ).checkIn(input.files))
            SmfIssue(
              'The function of the ${source.name}: ${issue.message}',
              hint: 'The template of the role calls it without arguments, and '
                  '${source.use} that it returns.',
              origin: origin,
              path: issue.path,
            ),
    ];

/// Whether [owner], the owner of a file, reaches the service of the
/// provider of [role] only through the controller that the template of
/// [role] generates over it: a module, or the template of another role.
bool _usesController(ContributionOrigin? owner, Role role) => switch (owner) {
      ModuleOrigin() => true,
      RoleTemplateOrigin(role: final other) => !identical(other, role),
      _ => false,
    };

/// The problems with the service of the provider of a role whose code the
/// app reaches only through a controller of the role's template, such as
/// the session of the [authRole], in the files of modules and of the
/// templates of other roles in [input]:
/// - a file that calls [factory], the function in [controllerFile] that
///   returns the service;
/// - a file other than those of the implementation of the provider, the
///   files of its class and of its function, that imports or exports
///   [serviceFile], the file of [service]. So another file of the provider,
///   such as a widget, is held to the rule too.
///
/// Such code would reach the service around the controller, which does what
/// is the same with every provider. [hint] tells the owner of a file what
/// to do instead.
///
/// The rule reads what a file itself imports and calls. It does not see a
/// `part` file of a library that imports [controllerFile], nor a file that
/// reaches it through an export of another file.
List<SmfIssue> _checkServiceReach<D extends Object>(
  StructuralRuleInput<D> input, {
  required String factory,
  required String service,
  required String serviceFile,
  required String controllerFile,
  required String hint,
}) {
  final role = input.roleInput.role;
  final implementation = {
    for (final (implementation: value, origin: _)
        in _implementationsIn(input.roleInput))
      for (final import in [value.type.import, value.factory.import])
        if (import != null && import.isAppFile) 'lib/${import.uri}',
  };
  final issues = <SmfIssue>[];
  for (final MapEntry(key: path, value: index) in input.files.entries) {
    final owner = input.owners[path];
    if (!_usesController(owner, role)) continue;
    if (usesSymbols(index, {factory}, controllerFile)) {
      issues.add(
        SmfIssue(
          '$path calls $factory(), which no module may call.',
          hint: hint,
          origin: owner,
          path: path,
        ),
      );
    }
    if (!implementation.contains(path) && importsLibrary(index, serviceFile)) {
      issues.add(
        SmfIssue(
          '$path imports $serviceFile, the file of $service, which only the '
          'files of the implementation of the provider of the $role import.',
          hint: hint,
          origin: owner,
          path: path,
        ),
      );
    }
  }
  return issues;
}

/// The problems with the start of the controller of a role, such as
/// `appSession` of the [authRole], in [input]:
/// - a call of [init] in any file of the app but that of `bootstrap()`,
///   which awaits it once, before the first frame;
/// - a call of `start()` on [controller] of [controllerFile] in a file of a
///   module or of the template of another role: [init] starts the
///   controller, and a test gives it a service of its own, but the code of
///   an app has no reason to.
///
/// [hint] tells the owner of a file what to do instead. The rule reads what
/// a file itself imports and calls, as [_checkServiceReach] does, and does
/// not see [controller] under another name.
List<SmfIssue> _checkControllerStart<D extends Object>(
  StructuralRuleInput<D> input, {
  required String init,
  required String controller,
  required String controllerFile,
  required String hint,
}) =>
    [
      for (final MapEntry(key: path, value: index) in input.files.entries) ...[
        if (path != AppEntryRole.bootstrapFile &&
            usesSymbols(index, {init}, controllerFile))
          SmfIssue(
            '$path calls $init(), which only bootstrap() calls.',
            hint: hint,
            origin: input.owners[path],
            path: path,
          ),
        if (_usesController(input.owners[path], input.roleInput.role) &&
            invokesOn(index, controller, 'start', controllerFile))
          SmfIssue(
            '$path calls $controller.start(), which only $init() calls.',
            hint: hint,
            origin: input.owners[path],
            path: path,
          ),
      ],
    ];

/// The code of the controller of a role that tells whether the user is in
/// the flow of a guard of the routes in the app of [input]: in an app with
/// guards, a gate that does not allow, or a screen on top that is in the
/// flow of a guard, which the listener of the screen notes; and never in an
/// app without guards, a router included.
///
/// In an app with guards the code is a [Fragment], with the listener of the
/// screen [listener], which the template of the role gives the router, and
/// otherwise a string of code without imports. The listener notes the route
/// of the screen, so that the app [purpose] in the flow of a guard, such as
/// `asks for no review`, and then runs [then], a statement of the role, if
/// any. A listener only takes note of a screen, since the router may call
/// it while the app builds, so [then] changes nothing that a widget follows.
Object _guardFlowsOf(
  RoleHookInput<Object> input, {
  required String listener,
  required String purpose,
  String? then,
}) {
  final guarded =
      input.has(routerRole) && routerRole.facadeOf(input).guards.isNotEmpty;
  if (!guarded) {
    return '''
/// Whether the user is in the flow of a guard of the routes: never, since
/// the app has no guards.
bool _inAGuardFlow() => false;''';
  }
  final body = then == null
      ? '(String? route, String location) => _screen = route;'
      : '(String? route, String location) {\n'
          '  _screen = route;\n'
          '  $then\n'
          '}';
  return Fragment(
    '''
/// The full name of the route of the screen that the user sees, as the
/// router last told [$listener], or `null` before the first screen
/// and for a screen that is no route of a module.
String? _screen;

/// A listener of the screen that the user sees, which the router calls:
/// it notes the route of the screen, so that the app $purpose in
/// the flow of a guard of the routes.
void $listener$body

/// Whether the user is in the flow of a guard of the routes, such as the
/// onboarding or a sign-in: a gate that does not allow keeps the user in
/// its flow, and the screen on top may be a route of the flow of a guard,
/// such as one that a guard of a condition opened over a page.
bool _inAGuardFlow() => ${RouterRole.routeGuards}.any(
      (guard) =>
          (guard.routes == null && !guard.allows.value) ||
          guard.flow.contains(_screen),
    );''',
    imports: const [ImportRef.app('core/router/app_router.dart')],
  );
}

/// The implementations that the providers of the role of [input] give it,
/// each with its origin, in the order of the data of the role; see
/// [_ServiceTemplate.implementationOf].
List<({RoleImplementation implementation, ContributionOrigin? origin})>
    _implementationsIn<D extends Object>(RoleHookInput<D> input) {
  final template = input.role.template! as _ServiceTemplate<D>;
  return [
    for (final data in input.data)
      if (template.implementationOf(data.value) case final implementation?)
        (implementation: implementation, origin: data.origin),
  ];
}

/// The template shared by the service roles: the brick with the service's
/// interface, the implementations in the socket [implementations], and the
/// registration of the service in the DI container, which the template of
/// a role whose service is not for the code of the app leaves out.
///
/// [D] is the data of the role. For most service roles it is the
/// [RoleImplementation] of a provider; a role that takes more than that,
/// as the auth role takes the ways to sign in, tells the implementation
/// apart with [implementationOf].
abstract base class _ServiceTemplate<D extends Object> extends RoleTemplate<D> {
  const _ServiceTemplate();

  Role<D> get role;

  /// The implementation that [data], data of the role, holds, or `null` if
  /// it holds none.
  RoleImplementation? implementationOf(D data) =>
      data is RoleImplementation ? data : null;

  /// The class of the data with which a provider contributes its
  /// implementation, as a message names it.
  String get implementationClass => 'RoleImplementation';

  MasonBundle get bundle;

  /// The path of the file of the brick, relative to the project root.
  String get file;

  /// The interface of the service, such as `AnalyticsService`.
  String get service;

  /// The function that returns the service, such as
  /// `createAnalyticsService`.
  String get factory;

  /// The function that creates the implementations created asynchronously,
  /// such as `initAnalytics`.
  String get initFunction;

  /// The name of the private variable with the implementations, or with the
  /// only implementation for a role with at most one provider.
  String get variable;

  SocketRef<CodeSocket> get implementations;

  /// The note of the role in the guide for coding agents: how the code of
  /// an app uses the service, whichever modules provide the role.
  String get agentNote;

  ImportRef get import => ImportRef.app(file.substring('lib/'.length));

  bool get single => !role.cardinality.allowsMany;

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(bundle),
        diRole.data(
          DiRegistration(
            type: TypeRef(service, import: import),
            create: FactoryRef(factory, import: import),
          ),
        ),
        AppEntryRole.agentSections.entry(
          role.description,
          AgentNote.ofRole(agentNote),
        ),
      ];

  /// Checks each implementation; the module rule of the role checks that
  /// every provider contributes exactly one.
  @override
  List<SmfIssue> validate(RoleHookInput<D> input) => [
        for (final (:implementation, :origin) in _implementationsIn(input))
          for (final problem in implementation.problems())
            SmfIssue(problem, origin: origin),
      ];

  /// Renders the implementations into [implementations].
  ///
  /// The file of each implementation is imported with a prefix of the
  /// template's own, `impl0`, `impl1` and so on, so that no factory can hide
  /// or be hidden by a name of the template or of another implementation.
  ///
  /// [input] has an implementation from every provider, as the rule of the
  /// role makes sure before an app renders, so a role that has one provider
  /// has one implementation.
  @override
  RoleOutput render(RoleHookInput<D> input) {
    final all = [
      for (final (index, (:implementation, origin: _))
          in _implementationsIn(input).indexed)
        (implementation: implementation, prefix: 'impl$index'),
    ];
    final asynchronous = [
      for (final entry in all)
        if (entry.implementation.isAsync) entry,
    ];
    return RoleOutput(
      fragments: [
        SocketContribution.code(
          implementations,
          Fragment(
            single ? _single(all, input) : _many(all),
            imports: [
              for (final entry in all)
                entry.implementation.factory.import.withPrefix(entry.prefix),
              if (single) ..._singleImports(input) else _foundation,
            ],
          ),
        ),
        if (bootstrap(hasAsync: asynchronous.isNotEmpty) case final code?)
          SocketContribution.code(
            _bootstrapSocket,
            Fragment(code, imports: [import]),
            when: _bootstrapWhen(input),
          ),
      ],
    );
  }

  /// The code of `bootstrap()` that starts the role, in the phase of
  /// [_bootstrapSocket], or `null` if the role needs none.
  String? bootstrap({required bool hasAsync}) =>
      hasAsync ? 'await $initFunction();' : null;

  /// The phase of `bootstrap()` in which the code of [bootstrap] runs: the
  /// platform phase, unless the start of the role needs the services of the
  /// app, which are ready in the last phase.
  SocketRef<CodeSocket> get _bootstrapSocket => AppEntryRole.bootstrapPlatform;

  /// The roles in the condition of the code of [bootstrap] in the app of
  /// [input], each one that the app has: none, unless the start of the role
  /// needs the start of a role that it only uses before it. The order of the
  /// code of a socket follows the conditions of that code, so the code then
  /// comes after the providers and the templates of those roles.
  Set<Role> _bootstrapWhen(RoleHookInput<D> input) => const {};

  /// The files that the code of [_single] in the app of [input] uses beyond
  /// the file of the implementation, such as the file of a role that the
  /// role uses: none, unless the role renders its implementation otherwise.
  List<ImportRef> _singleImports(RoleHookInput<D> input) => const [];

  /// The code of the only implementation in [all] in the app of [input];
  /// see [render]. A role that does more with its implementation than
  /// create it, such as the preferences, renders it otherwise.
  String _single(List<_Prefixed> all, RoleHookInput<D> input) {
    final (:implementation, :prefix) = all.single;
    final factory = implementation.factory.codeWith(prefix);
    if (!implementation.isAsync) {
      return 'final $service $variable = $factory();';
    }
    return '''
late final $service $variable;

/// Creates the $service of the app, which starts asynchronously;
/// `bootstrap()` awaits it.
Future<void> $initFunction() async {
  $variable = await $factory();
}''';
  }

  /// The code of the implementations in [all], for a role that an app can
  /// have several providers of; see [render].
  ///
  /// Each implementation is created on its own: one whose factory throws,
  /// or whose asynchronous start fails, is left out, so that the app starts
  /// and the others work without it, and in debug mode its error is
  /// printed with the name of its factory. The functions that do so,
  /// `_createAlone` and `_startAlone`, come with the implementations that
  /// need them.
  String _many(List<_Prefixed> all) {
    final synchronous = [
      for (final entry in all)
        if (!entry.implementation.isAsync) entry,
    ];
    final asynchronous = [
      for (final entry in all)
        if (entry.implementation.isAsync) entry,
    ];
    final buffer = StringBuffer('final List<$service> $variable = [\n');
    for (final (:implementation, :prefix) in synchronous) {
      final factory = implementation.factory;
      buffer.writeln(
        "  ?_createAlone('${factory.name}', ${factory.codeWith(prefix)}),",
      );
    }
    buffer.write('];');
    if (asynchronous.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln()
        ..writeln('/// Creates the implementations of $service that start')
        ..writeln('/// asynchronously; `bootstrap()` awaits it.')
        ..writeln('Future<void> $initFunction() async {')
        ..writeln('  final started = await Future.wait([');
      for (final (:implementation, :prefix) in asynchronous) {
        final factory = implementation.factory;
        buffer.writeln(
          "    _startAlone('${factory.name}', ${factory.codeWith(prefix)}),",
        );
      }
      buffer
        ..writeln('  ]);')
        ..writeln('  $variable.addAll(started.nonNulls);')
        ..write('}');
    }
    if (synchronous.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln()
        ..write(_createAlone);
    }
    if (asynchronous.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln()
        ..write(_startAlone);
    }
    return '$buffer';
  }

  /// The function of [_many] that creates an implementation on its own.
  String get _createAlone => '''
/// Calls [create], the function [name], on its own: returns what it
/// creates, or `null` if it throws, so that the app works without it, and
/// in debug mode prints the error.
$service? _createAlone(String name, $service Function() create) {
  try {
    return create();
  } on Object catch (error) {
    if (kDebugMode) {
      debugPrint('\$name() failed, so the app works without it: \$error');
    }
    return null;
  }
}''';

  /// The function of [_many] that starts an implementation on its own.
  String get _startAlone => '''
/// Calls [start], the function [name], on its own: returns what it starts,
/// or `null` if it throws or its future fails, so that the app starts and
/// works without it, and in debug mode prints the error.
Future<$service?> _startAlone(
  String name,
  Future<$service> Function() start,
) async {
  try {
    return await start();
  } on Object catch (error) {
    if (kDebugMode) {
      debugPrint('\$name() failed, so the app works without it: \$error');
    }
    return null;
  }
}''';
}

/// An implementation and the prefix of the import of its file.
typedef _Prefixed = ({RoleImplementation implementation, String prefix});

/// The library of `kDebugMode` and `debugPrint`, which the code of the
/// implementations of a role that an app can have several providers of
/// uses; see `_ServiceTemplate._many`.
const _foundation = ImportRef('package:flutter/foundation.dart');
