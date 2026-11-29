import 'package:pub_semver/pub_semver.dart';
import 'package:smf_contracts/core.dart';
import 'package:smf_pipeline/src/access.dart';
import 'package:smf_pipeline/src/choices.dart';
import 'package:smf_pipeline/src/collector.dart';
import 'package:smf_pipeline/src/errors.dart';
import 'package:smf_pipeline/src/machine_files.dart';
import 'package:smf_pipeline/src/manual_steps.dart';
import 'package:smf_pipeline/src/order.dart';
import 'package:smf_pipeline/src/pubspec.dart';
import 'package:smf_pipeline/src/registry.dart';
import 'package:smf_pipeline/src/resolver.dart';
import 'package:smf_pipeline/src/steps.dart';
import 'package:smf_pipeline/src/templates.dart';

/// What stage 5 found and computed.
final class ValidationResult {
  /// Creates the result.
  const ValidationResult({
    required this.issues,
    required this.socketOrders,
    required this.postGenOrder,
    required this.pubspec,
    this.manualSteps = const [],
    this.setupLink,
  });

  /// The errors and warnings found.
  final List<SmfIssue> issues;

  /// The contributions of each socket that apply, in their final order.
  final Map<SocketRef, ContributionOrder> socketOrders;

  /// The post-generation steps that apply, in the order of their
  /// contributors; see [bindSteps] for the order they run in.
  final ContributionOrder postGenOrder;

  /// The merged `pubspec.yaml`.
  final MergedPubspec pubspec;

  /// The steps of the app that its developer does by hand, each once, in
  /// their order, with their contributors (see [planManualSteps]).
  ///
  /// The pipeline plans them here, before the roles choose, and only here,
  /// so a run that stops before the choices, as `--explain` does, has the
  /// steps that the render hooks of the app get.
  final List<PlannedManualStep> manualSteps;

  /// The link to the page that guides the developer through the
  /// [manualSteps], which the front end of the pipeline named for them when
  /// they were planned (see [SetupLink]), or `null` for an app without
  /// steps or a front end that names no page.
  final Uri? setupLink;

  /// Whether generation cannot continue.
  bool get hasErrors => issues.any((issue) => issue.isError);
}

/// Brick variables that the pipeline sets itself, besides the tags of
/// sockets, `smf_…`, and the presence flags of roles, `has_…`; see
/// [isReservedVar].
const _reservedVars = {'app_name', 'org_name'};

/// Whether the pipeline or mason sets the brick variable [name] itself, so
/// neither a brick nor a render hook may set it: the names of the app, the
/// tags of sockets, the presence flags of roles, and mason's case lambdas
/// and brace variables.
bool isReservedVar(String name) =>
    _reservedVars.contains(name) ||
    name.startsWith('smf_') ||
    name.startsWith('has_') ||
    masonLambdas.contains(name) ||
    masonVariables.contains(name);

/// The request that the hooks of the roles get: the data of [collection]
/// that applies, the present roles of [resolution], the [context], the
/// [choices] of the roles once they are made, and the [manualSteps] that
/// stage 5 planned with their [setupLink], for the render hooks and the
/// structural rules (see [RoleHookRequest.manualSetup]).
///
/// With the [choices], [collection] is the one that they decided (see
/// [Collection.decide]), so that the hooks get only the data whose
/// conditions on what the roles chose hold.
///
/// Data of the wrong type, or for a role its contributor neither has access
/// to nor feeds, is reported with its contribution by [validate] and left
/// out here: the hooks would only add confusing problems about it, and
/// building their input cannot fail on the type.
RoleHookRequest hookRequest({
  required ModuleRegistry registry,
  required Resolution resolution,
  required Collection collection,
  required ModuleContext context,
  Map<Role, Object?> choices = const {},
  List<PlannedManualStep> manualSteps = const [],
  Uri? setupLink,
}) =>
    RoleHookRequest(
      data: [
        for (final data in collection.roleData)
          if (data.role.accepts(data.value) &&
              _mayGiveData(
                rolesOf(data.origin!, registry, resolution),
                data.role,
              ))
            data,
      ],
      presentRoles: resolution.presentRoles,
      context: context,
      choices: choices,
      manualSetup: manualSetupOf(manualSteps, link: setupLink),
    );

/// The names of the brick variables among [vars] that are not plain data:
/// `null`, strings, numbers, booleans, and lists and maps of them with
/// string keys. mason calls a function as a lambda and renders another
/// object as nothing.
List<String> nonPlainVars(Map<String, Object?> vars) {
  bool plain(Object? value) => switch (value) {
        null || String() || num() || bool() => true,
        final List<Object?> items => items.every(plain),
        final Map<Object?, Object?> map =>
          map.keys.every((key) => key is String) && map.values.every(plain),
        _ => false,
      };
  return [
    for (final MapEntry(:key, :value) in vars.entries)
      if (!plain(value)) key,
  ];
}

/// The dev dependency the pipeline adds when a [CodegenRequest] applies.
///
/// `build_runner` 2.7 and later always delete conflicting outputs, and 2.10
/// and later take `--force-jit`; see `codegenArguments`.
const codegenDependency =
    PubspecContribution.hosted('build_runner', '^2.10.0', dev: true);

/// The names of the brick variables among [vars] whose text mason would
/// change, since it removes a backslash before a line break or a non-ASCII
/// character from everything it renders; see
/// [Fragment.hasStrippedBackslash]. Lists and maps are searched too.
List<String> strippedVars(Map<String, Object?> vars) {
  bool strips(Object? value) => switch (value) {
        final String text => Fragment.hasStrippedBackslash(text),
        final Iterable<Object?> items => items.any(strips),
        final Map<Object?, Object?> map =>
          map.keys.any(strips) || map.values.any(strips),
        _ => false,
      };
  return [
    for (final MapEntry(:key, :value) in vars.entries)
      if (strips(value)) key,
  ];
}

/// What is wrong with [fragment], the value of a brick variable, besides
/// what [strippedVars] finds in its code: a wrapper, and imports that are
/// not valid.
List<String> fragmentVarProblems(Fragment fragment) => [
      if (fragment.isWrapper)
        'is a Fragment.wrap, but a variable takes a Fragment of code.',
      for (final import in fragment.imports)
        for (final problem in import.problems())
          'has an invalid import. $problem',
    ];

/// The issues of the contributions of [collection] that break a rule of
/// the pipeline (see [contributionIssues]), and the sockets with such a
/// contribution.
({List<SmfIssue> issues, Set<SocketRef> broken}) _brokenContributions(
  Collection collection,
  ModuleRegistry registry,
  Resolution resolution,
) {
  final issues = <SmfIssue>[];
  final broken = <SocketRef>{};
  for (final collected in collection.all) {
    final found = contributionIssues(collected, registry, resolution).toList();
    if (found.isEmpty) continue;
    issues.addAll(found);
    if (collected.contribution case SocketContribution(:final socket)) {
      broken.add(socket);
    }
  }
  return (issues: issues, broken: broken);
}

/// The post-generation steps of [steps], those that apply to the app, that
/// run: a step that continues a step which does not apply does not apply.
List<Collected> _boundSteps(List<Collected> steps) {
  final bound = {
    for (final step in bindSteps(steps)) ...step.all,
  };
  return [
    for (final collected in steps)
      if (bound.contains(collected)) collected,
  ];
}

/// What a run of the pipeline lets the post-generation steps of the app do:
/// whether it is `interactive`, so that a step can talk to the user, and
/// whether it skips the steps that need external setup
/// (`skipExternalSetup`, see [PostGenStep.external]).
typedef PostGenRun = ({bool interactive, bool skipExternalSetup});

/// Stage 5 of the pipeline: checks the contributions against the rules of
/// the module model and the hooks of the roles, orders the contributions of
/// every socket, and merges the pubspec.
///
/// The roles have not chosen yet, so a contribution with conditions on what
/// they choose ([Contribution.whenChosen]) applies here as any other: its
/// problems are those of every app that may have it.
///
/// Checks, in this order:
/// - the options in [optionValues], those given on the command line, of
///   the roles of [registry]: each option of a role that the app lacks is a
///   warning about the app, since nothing reads it (code
///   [unusedOptionWarning]);
/// - the rules of the pipeline for each contribution: who may use which
///   socket, role, [Contribution.when] and [Contribution.whenChosen], with
///   no data of a role that depends on what the role chose, bricks without
///   hooks and with one owner per file, brick variables that are not
///   reserved and that mason renders as they are, and those among them
///   that depend on a role ([RoleVar]), which name a role of their
///   contributor and hold code;
/// - the problems that each module finds in the app of [context] (see
///   [SmfModule.validate]), each an error of the module, and the rules of
///   each module's kind;
/// - that a module contributes the package of a provider of a role only in
///   its variant for the provider or when it depends on the provider;
/// - that the conditions of the data of the roles on what other roles chose
///   leave an order in which the roles can choose (see [choiceOrder]);
/// - the pubspec, with [codegenDependency] if code generation is requested:
///   it has a Dart SDK constraint, and the app is not named like a
///   dependency;
/// - the `validate` hooks of the present roles' templates and providers,
///   and the module rules of the roles;
/// - the steps by hand of the app, which it plans with the `manualSteps`
///   hooks of the present roles' templates and providers (see
///   [planManualSteps]), and the link to their guide, which [setupLink]
///   names for an app with steps (see [setupLinkOf]);
/// - the tags of the sockets in the bricks (see [checkTemplateTags]), that
///   every socket and every section of the pubspec with contributions has
///   its tag, and that every socket that needs a value has one;
/// - the order of every socket, and a dry render of its contributions, so
///   that a merge conflict names its contributors before anything is
///   generated;
/// - that every post-generation step that applies can run in this run, as
///   [run] tells, or may be skipped; a step that continues a step which
///   does not apply does not apply either (see [PostGenStep.followUpOf]).
ValidationResult validate({
  required ModuleRegistry registry,
  required Resolution resolution,
  required Collection collection,
  required ModuleContext context,
  Map<String, String?> optionValues = const {},
  PostGenRun run = (interactive: true, skipExternalSetup: false),
  SetupLink? setupLink,
}) {
  // Sockets with a contribution that breaks a rule, whose tags are not
  // worth reporting too.
  final (issues: ofContributions, :broken) =
      _brokenContributions(collection, registry, resolution);
  final issues = <SmfIssue>[
    ..._unusedOptions(registry, resolution.presentRoles, optionValues),
    ...collection.issues,
    ...ofContributions,
    ..._ownerIssues(collection),
    ..._preflightIssues(collection),
    ..._needsIssues(collection),
    ..._stepIdIssues(collection, resolution),
  ];
  for (final module in resolution.modules) {
    issues
      ..addAll(_moduleIssues(module, context))
      ..addAll(_kindIssues(module, collection));
  }
  issues
    ..addAll(_packageIssues(resolution, collection))
    ..addAll(_choiceOrderIssues(resolution, collection));

  final codegen = collection.applyingOf<CodegenRequest>().isNotEmpty;
  // First, so that a module whose constraint conflicts is at fault.
  final merged = mergePubspec([
    if (codegen)
      const Collected(codegenDependency, PipelineOrigin(), applies: true),
    ...collection.all,
  ]);
  final pubspec = merged.pubspec;
  final request = hookRequest(
    registry: registry,
    resolution: resolution,
    collection: collection,
    context: context,
  );
  final manual = planManualSteps(
    registry: registry,
    resolution: resolution,
    collection: collection,
    request: request,
  );
  issues
    ..addAll(_appPubspecIssues(merged, context))
    ..addAll(merged.issues)
    ..addAll(_hookIssues(resolution, collection, request))
    ..addAll(manual.issues);
  final tags = scanBricks(
    registry: registry,
    resolution: resolution,
    collection: collection,
  );
  issues
    ..addAll(tags.issues)
    ..addAll(_pubspecTagIssues(pubspec, tags, collection))
    ..addAll(_requiredValueIssues(resolution, collection));

  final bySocket = <SocketRef, List<Collected>>{};
  final steps = <Collected>[];
  for (final collected in collection.applying) {
    switch (collected.contribution) {
      case final SocketContribution socket:
        bySocket.putIfAbsent(socket.socket, () => []).add(collected);
      case PostGenStep():
        steps.add(collected);
      default:
        break;
    }
  }
  final postGen = _boundSteps(steps);
  for (final collected in postGen) {
    issues.addAll(
      _runIssues(
        collected.contribution as PostGenStep,
        collected.origin,
        interactive: run.interactive,
        skipExternalSetup: run.skipExternalSetup,
      ),
    );
  }

  issues.addAll(
    _taglessIssues(
      {
        for (final MapEntry(key: socket, value: contributions)
            in bySocket.entries)
          if (!broken.contains(socket)) socket: contributions,
      },
      tags,
      resolution,
    ),
  );

  final orders = <SocketRef, ContributionOrder>{};
  for (final MapEntry(key: socket, value: contributions) in bySocket.entries) {
    final order = orderSocket(socket, contributions, resolution);
    orders[socket] = order;
    issues
      ..addAll(_orderIssues('the $socket', order))
      ..addAll(_dryRenderIssues(socket, order));
  }

  final postGenOrder = orderContributions(postGen, resolution);
  issues.addAll(_orderIssues('the post-generation steps', postGenOrder));

  return ValidationResult(
    issues: issues,
    socketOrders: orders,
    postGenOrder: postGenOrder,
    pubspec: merged.pubspec,
    manualSteps: manual.steps,
    // Once, so that every hook and line of the run has the same link.
    setupLink: setupLinkOf(manual.steps, setupLink),
  );
}

/// The problems that [module] finds in the app of [context] (see
/// [SmfModule.validate]), each an error of the module, whatever it says of
/// itself: a warning needs the code of a role, and a module has none. A
/// module whose hook throws gets an error too.
///
/// The module keeps its contributions in this pass, so a module that builds
/// on them gets no problem of its own: lenient mode leaves it out in the next
/// pass, because it depends on a module that was left out.
List<SmfIssue> _moduleIssues(ResolvedModule module, ModuleContext context) {
  final List<SmfIssue> found;
  try {
    found = module.module.validate(context);
  } on Object catch (error) {
    return [
      SmfIssue(
        '${module.origin} failed to validate the app: $error',
        origin: module.origin,
      ),
    ];
  }
  return [
    for (final issue in found)
      SmfIssue(
        issue.message,
        hint: issue.hint,
        path: issue.path,
        origin: module.origin,
      ),
  ];
}

/// The problems of the pubspec of the app, [merged]: it needs a Dart SDK
/// constraint, and the app of [context] cannot be named like one of its
/// dependencies.
List<SmfIssue> _appPubspecIssues(
  PubspecMergeResult merged,
  ModuleContext context,
) {
  final pubspec = merged.pubspec;
  final issues = <SmfIssue>[];
  if (pubspec.sdk == null && merged.issues.isEmpty) {
    issues.add(
      const SmfIssue(
        'No module sets the Dart SDK constraint of the app, which pub needs '
        'in every pubspec.yaml.',
        hint: 'The module that generates pubspec.yaml contributes '
            'PubspecContribution.environment(sdk: ...).',
      ),
    );
  }
  final clash = pubspec.dependencies[context.appName] ??
      pubspec.devDependencies[context.appName];
  if (clash != null) {
    issues.add(
      SmfIssue(
        'The app is named ${context.appName}, like its dependency from '
        '${clash.origins.join(', ')}, and a package cannot depend on '
        'itself.',
        hint: 'Name the app differently.',
      ),
    );
  }
  return issues;
}

/// The problem of [step] of [origin] if it cannot run in a run that is not
/// [interactive] or that has [skipExternalSetup], and the app is not
/// complete without it.
Iterable<SmfIssue> _runIssues(
  PostGenStep step,
  ContributionOrigin origin, {
  required bool interactive,
  required bool skipExternalSetup,
}) sync* {
  final needsTerminal = step.interactive && !interactive;
  final needsSetup = step.external && skipExternalSetup;
  if ((needsTerminal || needsSetup) && !step.skippable) {
    final why =
        needsTerminal ? 'without a terminal' : 'with --skip-external-setup';
    yield SmfIssue(
      'The step ${_stepName(step)} of $origin cannot run $why, and the app '
      'is not complete without it.',
      origin: origin,
    );
  }
}

/// How messages name [step]: by its description, or by its tool.
String _stepName(PostGenStep step) => step.description ?? step.tool.executable;

/// The problems of rendering the contributions of [order] to [socket] when
/// every one is valid, so that a merge conflict names its contributors
/// before anything is generated.
List<SmfIssue> _dryRenderIssues(SocketRef socket, ContributionOrder order) {
  final valid = [
    for (final collected in order.contributions)
      if (socket
          .problemsWith(collected.contribution as SocketContribution)
          .isEmpty)
        collected.contribution as SocketContribution,
  ];
  if (valid.length != order.contributions.length) return const [];
  try {
    socket.render(valid);
  } on MergeConflict catch (conflict) {
    return [
      SmfIssue(
        'The contributions to the $socket conflict: $conflict.',
        origin: conflict.incomingOrigin,
      ),
    ];
  } on Object catch (error) {
    return [SmfIssue('The $socket cannot be rendered: $error.')];
  }
  return const [];
}

/// The problem of the conditions of the data of the roles of [collection]
/// on what other roles chose (see [Contribution.whenChosen]) when they form
/// a cycle, so that no role of the cycle can choose first; see
/// [choiceOrder].
Iterable<SmfIssue> _choiceOrderIssues(
  Resolution resolution,
  Collection collection,
) sync* {
  final data = collection.roleData;
  final (order: _, :cycle) = choiceOrder(resolution.presentRoles, data);
  if (cycle.isEmpty) return;
  final contributors = <ContributionOrigin>{
    for (var i = 0; i < cycle.length - 1; i++)
      for (final item in data)
        if (identical(item.role, cycle[i]) &&
            item.whenChosen.any(
              (condition) => identical(condition.role, cycle[i + 1]),
            ))
          item.origin!,
  };
  yield SmfIssue(
    'The roles cannot choose one after another, because the data of each '
    'depends on what the next one chose: ${cycle.join(' → ')}. The data '
    'with these conditions comes from ${contributors.join(', ')}.',
    hint: 'Leave one of the conditions out.',
  );
}

Iterable<SmfIssue> _orderIssues(String what, ContributionOrder order) sync* {
  if (order.cycle.isEmpty) return;
  yield SmfIssue(
    'The contributors to $what cannot be ordered, because their order edges '
    'form a cycle: ${order.cycle.join(', ')}.',
    hint: 'Run with --explain to see the edges.',
  );
}

/// The hint of a problem of a contribution that names a role which its
/// contributor does not provide, require or use.
const _addRoleHint = 'Add the role to the uses of the module.';

/// The problems of [collected] with the rules of the pipeline: the roles in
/// its [Contribution.when] and of the conditions in its
/// [Contribution.whenChosen], who may use which role and socket, for a brick,
/// its hooks, variables and files, for a post-generation step, its id, its
/// notice and the step it continues (see [_stepIssues]), and for a step by
/// hand, its id and its title (see [manualStepIssues]).
///
/// Stage 8 checks the fragments of the render hooks with it too.
Iterable<SmfIssue> contributionIssues(
  Collected collected,
  ModuleRegistry registry,
  Resolution resolution,
) sync* {
  final origin = collected.origin;
  final contribution = collected.contribution;
  final roles = rolesOf(origin, registry, resolution);

  for (final role in contribution.when) {
    if (!roles.when.contains(role)) {
      yield SmfIssue(
        '$origin lists the $role in the condition of a contribution, '
        'but does not provide, require or use it.',
        hint: _addRoleHint,
        origin: origin,
      );
    }
  }
  yield* _whenChosenIssues(contribution, origin, roles.when);

  switch (contribution) {
    case final RoleData<Object> data:
      yield* _roleDataIssues(data, origin, roles);
    case final SocketContribution socket:
      yield* _socketIssues(socket, origin, roles.access, resolution);
    case final BrickContribution brick:
      yield* _brickIssues(brick, origin, roles.when, resolution);
    case CodegenRequest(:final outputs):
      for (final output in outputs) {
        if (!_isDartPathInApp(output)) {
          yield SmfIssue(
            'The output $output of the code generation of $origin is not '
            'the path of a Dart file inside the app, such as '
            'lib/core/di/dependencies.config.dart.',
            origin: origin,
          );
        }
      }
    case final PostGenStep step:
      yield* _stepIssues(step, origin, resolution);
    case final ManualStep step:
      yield* manualStepIssues(step, origin, roles.access);
    case Preflight() || PubspecContribution():
      break;
  }
}

/// The problems of the conditions of [contribution] of [origin] on what
/// roles chose (see [Contribution.whenChosen]): each is of one of the
/// [roles] that [origin] may list in a condition, and data of a role has no
/// condition of that role, which chooses from its data.
Iterable<SmfIssue> _whenChosenIssues(
  Contribution contribution,
  ContributionOrigin origin,
  Set<Role> roles,
) sync* {
  for (final condition in contribution.whenChosen) {
    final role = condition.role;
    if (!roles.contains(role)) {
      yield SmfIssue(
        '$origin makes a contribution depend on what the $role chose '
        '(${condition.name}), but does not provide, require or use it.',
        hint: _addRoleHint,
        origin: origin,
      );
    }
    if (contribution case RoleData(role: final dataRole)
        when identical(dataRole, role)) {
      yield SmfIssue(
        '$origin gives the $role data that depends on what the $role chose '
        '(${condition.name}), but the $role chooses from its data.',
        hint: 'Give the data without the condition; the hooks of the role '
            'read its choice.',
        origin: origin,
      );
    }
  }
}

/// Whether a contributor with the [roles] of [rolesOf] may give [role]
/// data: a role it has access to, or a role it feeds.
bool _mayGiveData(ContributorRoles roles, Role role) =>
    roles.access.contains(role) || roles.feeds.contains(role);

/// The problems of [data] of [origin], which has the [roles] of [rolesOf]:
/// it must have access to the role of the data or feed it, and the role
/// must take the data.
Iterable<SmfIssue> _roleDataIssues(
  RoleData<Object> data,
  ContributionOrigin origin,
  ContributorRoles roles,
) sync* {
  if (!_mayGiveData(roles, data.role)) {
    yield SmfIssue(
      '$origin contributes data to the ${data.role}, but does not '
      'provide, require, use or feed it.',
      hint: 'Add the role to the feeds of the contributor if it gives the '
          'role data alone, and to its uses otherwise.',
      origin: origin,
    );
  } else if (!data.role.accepts(data.value)) {
    yield SmfIssue(
      '$origin contributes a ${data.value.runtimeType} to the '
      '${data.role}, which takes other data.',
      origin: origin,
    );
  }
}

/// The problems of [brick] of [origin], whose conditions may name the
/// [roles]: its hooks, its variables and its files.
Iterable<SmfIssue> _brickIssues(
  BrickContribution brick,
  ContributionOrigin origin,
  Set<Role> roles,
  Resolution resolution,
) sync* {
  if (brick.bundle.hooks.isNotEmpty) {
    yield SmfIssue(
      'The brick ${brick.bundle.name} of $origin has mason hooks, which '
      'the pipeline does not run.',
      hint: 'Move the hooks into Preflight checks and PostGenSteps.',
      origin: origin,
    );
  }
  yield* _brickVarIssues(brick, origin, roles);
  yield* _brickFileIssues(brick, origin, resolution);
}

/// The problems of the variables of [brick] of [origin], whose conditions
/// may name the [roles]: reserved names, values that mason would change or
/// cannot take, and for a variable that depends on a role, what
/// [_roleVarIssues] finds.
Iterable<SmfIssue> _brickVarIssues(
  BrickContribution brick,
  ContributionOrigin origin,
  Set<Role> roles,
) sync* {
  for (final name in brick.vars.keys) {
    if (isReservedVar(name)) {
      yield SmfIssue(
        'The brick ${brick.bundle.name} of $origin sets the variable '
        '$name, which the pipeline sets itself.',
        origin: origin,
      );
    }
  }
  for (final name in strippedVars(_renderedVarsOf(brick))) {
    yield SmfIssue(
      'The variable $name of the brick ${brick.bundle.name} of $origin '
      'has a backslash before a line break or a non-ASCII character, '
      'which mason removes.',
      origin: origin,
    );
  }
  for (final name in nonPlainVars(_dataVarsOf(brick))) {
    yield SmfIssue(
      'The variable $name of the brick ${brick.bundle.name} of $origin '
      'is not plain data: strings, numbers, booleans, and lists and maps '
      'of them.',
      origin: origin,
    );
  }
  for (final MapEntry(key: name, :value) in brick.vars.entries) {
    if (value is RoleVar) {
      yield* _roleVarIssues(name, value, brick.bundle.name, origin, roles);
    }
  }
}

/// What mason renders of each variable of [brick] in any app, by name: of
/// one that depends on a role, both of its values; see [_brickVarIssues].
Map<String, Object?> _renderedVarsOf(BrickContribution brick) => {
      for (final MapEntry(:key, :value) in brick.vars.entries)
        key: value is RoleVar
            ? [_renderedOf(value.present), _renderedOf(value.absent)]
            : value,
    };

/// The variables of [brick] whose value does not depend on a role, by
/// name, which mason gets as they are; see [_brickVarIssues].
Map<String, Object?> _dataVarsOf(BrickContribution brick) => {
      for (final MapEntry(:key, :value) in brick.vars.entries)
        if (value is! RoleVar) key: value,
    };

/// What mason renders of [value], a value of a variable that depends on a
/// role: the code of a fragment, or the string of code itself.
Object _renderedOf(Object value) => value is Fragment ? value.code : value;

/// The problems of [variable], the variable [name] of the brick [brick] of
/// [origin], whose code depends on a role:
/// - the role is one of [roles], those that the conditions of [origin] may
///   name;
/// - each value is code: a fragment with valid imports, or a string.
Iterable<SmfIssue> _roleVarIssues(
  String name,
  RoleVar variable,
  String brick,
  ContributionOrigin origin,
  Set<Role> roles,
) sync* {
  final role = variable.role;
  if (!roles.contains(role)) {
    yield SmfIssue(
      'The variable $name of the brick $brick of $origin depends on the '
      '$role, but $origin does not provide, require or use it.',
      hint: _addRoleHint,
      origin: origin,
    );
  }
  for (final (value, state) in [
    (variable.present, 'with'),
    (variable.absent, 'without'),
  ]) {
    final what = 'The value of the variable $name of the brick $brick of '
        '$origin $state the $role';
    if (value is Fragment) {
      for (final problem in fragmentVarProblems(value)) {
        yield SmfIssue('$what $problem', origin: origin);
      }
    } else if (value is! String) {
      yield SmfIssue(
        '$what is not code: give a fragment, or a string of code that needs '
        'no imports.',
        origin: origin,
      );
    }
  }
}

/// The problems of the files of [brick] of [origin]: files of one machine,
/// and files that the kind of its module may not generate. A path with a
/// variable is checked once it is rendered.
Iterable<SmfIssue> _brickFileIssues(
  BrickContribution brick,
  ContributionOrigin origin,
  Resolution resolution,
) sync* {
  for (final file in brick.bundle.files) {
    if (file.path.contains('{{')) continue;
    if (machineFileProblem(file.path) case final problem?) {
      yield SmfIssue(
        'The brick ${brick.bundle.name} of $origin generates '
        '${file.path}, which $problem.',
        hint: 'Remove the file from the brick.',
        origin: origin,
        path: file.path,
      );
    }
  }
  if (origin case ModuleOrigin(:final module)) {
    final kind = resolution.module(module)?.descriptor.kind;
    for (final file in brick.bundle.files) {
      if (kind != null &&
          !file.path.contains('{{') &&
          !kind.allowsFile(module, file.path)) {
        yield SmfIssue(
          'The module $module generates ${file.path}, where modules of '
          'the ${kind.id} kind may not.',
          origin: origin,
          path: file.path,
        );
      }
    }
  }
}

/// The problems of the id of [step] of [origin], of its notice and of the
/// step that it continues (see [PostGenStep.followUpOf]): its id must be
/// one of the module of [origin], which may continue only its own steps and
/// those of the modules that it depends on directly, as [resolution] tells;
/// a step that continues another has no conditions of its own; and a step
/// with a notice, which the user may decline, must be skippable, and its
/// notice one line of text; see [_noticeIssues].
Iterable<SmfIssue> _stepIssues(
  PostGenStep step,
  ContributionOrigin origin,
  Resolution resolution,
) sync* {
  if (step.notice case final notice?) {
    yield* _noticeIssues(step, notice, origin);
  }
  final id = step.id;
  if (id != null && id.module != _moduleOf(origin)) {
    yield SmfIssue(
      'The step ${_stepName(step)} of $origin has the id $id, but only '
      '${id.module} gives its steps the ids of ${id.module}.',
      hint: 'Give the step an id of its own module.',
      origin: origin,
    );
  }
  final followed = step.followUpOf;
  if (followed == null) return;
  if (!_mayContinue(origin, followed, resolution)) {
    yield SmfIssue(
      'The step ${_stepName(step)} of $origin continues the step $followed, '
      'but only ${followed.module} and the modules that depend on it '
      'directly may.',
      origin: origin,
    );
  }
  if (step.when.isNotEmpty) {
    yield SmfIssue(
      'The step ${_stepName(step)} of $origin continues another step, but '
      'has conditions of its own.',
      hint: 'A step that continues another applies whenever that step does.',
      origin: origin,
    );
  }
}

/// The problems of [notice], the notice of [step] of [origin] (see
/// [PostGenStep.notice]): the user may decline the step, so it must be
/// skippable, and the notice goes into the question about the step, which
/// is one line, so it must have text and no line break.
Iterable<SmfIssue> _noticeIssues(
  PostGenStep step,
  String notice,
  ContributionOrigin origin,
) sync* {
  if (!step.skippable) {
    yield SmfIssue(
      'The step ${_stepName(step)} of $origin has a notice, so it runs only '
      'once the user agreed to it, but the app is not complete without it.',
      hint: 'Make the step skippable, or tell what it does in its '
          'description.',
      origin: origin,
    );
  }
  if (notice.trim().isEmpty) {
    yield SmfIssue(
      'The notice of the step ${_stepName(step)} of $origin is blank, but '
      'the user is asked to agree to what it tells.',
      hint: 'Leave the notice out, or tell what the user has to know before '
          'the step runs.',
      origin: origin,
    );
  } else if (notice.contains('\n') || notice.contains('\r')) {
    yield SmfIssue(
      'The notice of the step ${_stepName(step)} of $origin has a line '
      'break, but it goes into the question about the step, which is one '
      'line.',
      hint: 'Write the notice on one line: it is also printed after the '
          'command of a step that is left for later, and under the command '
          'by --explain.',
      origin: origin,
    );
  }
}

/// The module of [origin], or `null` if a module did not contribute.
ModuleId? _moduleOf(ContributionOrigin origin) => switch (origin) {
      ModuleOrigin(:final module) => module,
      _ => null,
    };

/// Whether a step of [origin] may continue the step [followed]: a step of
/// the module of [origin], or of a module that it depends on directly, as
/// [resolution] tells.
bool _mayContinue(
  ContributionOrigin origin,
  PostGenStepId followed,
  Resolution resolution,
) {
  final module = _moduleOf(origin);
  if (module == null) return false;
  return followed.module == module ||
      (resolution.module(module)?.descriptor.dependsOn ?? const {})
          .contains(followed.module);
}

Iterable<SmfIssue> _socketIssues(
  SocketContribution contribution,
  ContributionOrigin origin,
  Set<Role> roles,
  Resolution resolution,
) sync* {
  final socket = contribution.socket;
  for (final problem in socket.problemsWith(contribution)) {
    yield SmfIssue(problem, origin: origin);
  }

  final role = socket.role;
  final owner = socket.module;
  if (role != null) {
    yield* _roleSocketIssues(socket, role, origin, roles);
  } else if (owner != null) {
    yield* _moduleSocketIssues(socket, owner, origin, resolution);
  }
}

/// The problems of code of [origin], which has access to [roles], for
/// [socket], a socket of [role]: [origin] needs access to the role, which
/// must have the socket.
Iterable<SmfIssue> _roleSocketIssues(
  SocketRef socket,
  Role role,
  ContributionOrigin origin,
  Set<Role> roles,
) sync* {
  if (!roles.contains(role)) {
    yield SmfIssue(
      '$origin puts code into the $socket, but does not provide, require '
      'or use the $role.',
      origin: origin,
    );
    return;
  }
  final declared = socket.familyKey.isEmpty
      ? role.sockets.contains(socket)
      : role.socketFamilies.any((family) => _isMember(family, socket));
  if (!declared) {
    yield SmfIssue(
      'The $role has no $socket.',
      origin: origin,
    );
  }
}

/// The problems of code of [origin] for [socket], a socket of the module
/// [owner]: [origin] must depend on [owner] directly, which must have the
/// socket.
Iterable<SmfIssue> _moduleSocketIssues(
  SocketRef socket,
  ModuleId owner,
  ContributionOrigin origin,
  Resolution resolution,
) sync* {
  final dependsOn = switch (origin) {
    ModuleOrigin(:final module) =>
      resolution.module(module)?.descriptor.dependsOn ?? const {},
    _ => const <ModuleId>{},
  };
  if (!dependsOn.contains(owner)) {
    yield SmfIssue(
      '$origin puts code into the $socket, but only modules that depend '
      'on $owner directly may.',
      origin: origin,
    );
    return;
  }
  final descriptor = resolution.module(owner)?.descriptor;
  final declared = descriptor != null &&
      (socket.familyKey.isEmpty
          ? descriptor.sockets.contains(socket)
          : descriptor.socketFamilies
              .any((family) => _isMember(family, socket)));
  if (!declared) {
    yield SmfIssue('The module $owner has no $socket.', origin: origin);
  }
}

/// Whether [socket] is a member of [family]: each of its tags is a tag of
/// that member. For a kind with several tags, the tag of the name of a
/// member is none of its tags, and may end like a tag of another member, as
/// `<key>_open` of a [WrapperSocket] is a tag of the member `<key>`.
bool _isMember(SocketFamily<Object?, SocketKind> family, SocketRef socket) =>
    family.name == socket.name &&
    socket.tags.every((tag) => family.memberOfTag(tag) == socket);

/// Whether [path] is the relative path of a Dart file inside the app, with
/// forward slashes.
bool _isDartPathInApp(String path) {
  final segments = path.split('/');
  return path.endsWith('.dart') &&
      !path.contains(r'\') &&
      !path.contains(':') &&
      segments.every((s) => s.isNotEmpty && s != '.' && s != '..');
}

/// Preflight checks whose ids are not lower snake_case or not unique for
/// their contributor, which the pipeline keys their results by.
Iterable<SmfIssue> _preflightIssues(Collection collection) sync* {
  final ids = <String, Set<String>>{};
  for (final collected in collection.all) {
    if (collected.contribution case Preflight(:final checks)) {
      final origin = collected.origin;
      final seen = ids.putIfAbsent(contributorName(origin), () => {});
      for (final check in checks) {
        if (!SmfNames.isSnakeCase(check.id) || !seen.add(check.id)) {
          yield SmfIssue(
            'The preflight check "${check.id}" of $origin needs a lower '
            'snake_case id that its other checks do not have.',
            origin: origin,
          );
        }
      }
    }
  }
}

/// The problems of the ids of the post-generation steps of [collection],
/// whether they apply or not (see [PostGenStep.followUpOf]): two steps with
/// one id, a step that continues a step which the app does not have, and
/// steps that continue each other in a cycle, which would never run.
///
/// [_stepIssues] reports a step that continues a step which its module may
/// not continue, as [resolution] tells, rather than this.
Iterable<SmfIssue> _stepIdIssues(
  Collection collection,
  Resolution resolution,
) sync* {
  final steps = [
    for (final collected in collection.all)
      if (collected.contribution is PostGenStep) collected,
  ];
  final byId = <PostGenStepId, Collected>{};
  for (final collected in steps) {
    final id = (collected.contribution as PostGenStep).id;
    if (id == null) continue;
    final existing = byId.putIfAbsent(id, () => collected);
    if (identical(existing, collected)) continue;
    final who = existing.origin == collected.origin
        ? 'Two steps of ${collected.origin} have'
        : 'Both ${existing.origin} and ${collected.origin} have a step with';
    yield SmfIssue(
      '$who the id $id; a step continues the one step with its id.',
      origin: collected.origin,
    );
  }
  yield* _followUpIssues(steps, byId, resolution);
}

/// The problems of the [steps] that continue another step, with the step of
/// each id in [byId]: a step that continues a step which the app does not
/// have, and steps that continue each other in a cycle; see
/// [_stepIdIssues].
Iterable<SmfIssue> _followUpIssues(
  List<Collected> steps,
  Map<PostGenStepId, Collected> byId,
  Resolution resolution,
) sync* {
  // The steps of the cycles reported so far.
  final inCycles = <Collected>{};
  for (final collected in steps) {
    final step = collected.contribution as PostGenStep;
    final followed = step.followUpOf;
    if (followed == null ||
        !_mayContinue(collected.origin, followed, resolution)) {
      continue;
    }
    if (!byId.containsKey(followed)) {
      yield SmfIssue(
        'The step ${_stepName(step)} of ${collected.origin} continues the '
        'step $followed, but ${followed.module} has no step with that id.',
        origin: collected.origin,
      );
      continue;
    }
    final cycle = _cycleFrom(collected, byId);
    if (cycle.isEmpty || cycle.any(inCycles.contains)) continue;
    inCycles.addAll(cycle);
    final ids = [
      for (final member in cycle) '${(member.contribution as PostGenStep).id}',
    ];
    yield SmfIssue(
      ids.length == 1
          ? 'The step ${ids.single} of ${collected.origin} continues itself, '
              'so it would never run.'
          : 'The steps ${_and(ids)} of ${collected.origin} continue '
              'each other in a cycle, so none of them would run.',
      origin: collected.origin,
    );
  }
}

/// The steps of the cycle that [start] is on when each step continues the
/// step of [byId] with the id that it follows, starting with [start], or
/// none if the steps that [start] continues, directly or not, end in a
/// step that continues none, or one that the app does not have.
List<Collected> _cycleFrom(
  Collected start,
  Map<PostGenStepId, Collected> byId,
) {
  final path = <Collected>[];
  Collected? current = start;
  while (current != null) {
    final index = path.indexOf(current);
    if (index != -1) return index == 0 ? path : const [];
    path.add(current);
    final followed = (current.contribution as PostGenStep).followUpOf;
    current = followed == null ? null : byId[followed];
  }
  return const [];
}

/// Post-generation steps that need a preflight check that their contributor
/// does not have; see [PostGenStep.needs]. A check of a [Preflight] that
/// does not apply to the app is still one of the contributor.
Iterable<SmfIssue> _needsIssues(Collection collection) sync* {
  final checks = <String, Set<String>>{};
  for (final collected in collection.all) {
    if (collected.contribution case Preflight(checks: final list)) {
      checks
          .putIfAbsent(contributorName(collected.origin), () => {})
          .addAll(list.map((check) => check.id));
    }
  }
  for (final collected in collection.all) {
    if (collected.contribution case final PostGenStep step) {
      final contributor = contributorName(collected.origin);
      yield* _unknownNeedIssues(
        step,
        collected.origin,
        checks[contributor] ?? const {},
      );
    }
  }
}

/// The checks that [step] of [origin] needs but that are not among [own],
/// the ids of the checks of its contributor.
Iterable<SmfIssue> _unknownNeedIssues(
  PostGenStep step,
  ContributionOrigin origin,
  Set<String> own,
) sync* {
  final contributor = contributorName(origin);
  for (final id in step.needs) {
    if (own.contains(id)) continue;
    yield SmfIssue(
      'The step ${_stepName(step)} of $origin needs the preflight check '
      '"$id", which $contributor does not have.',
      hint: 'A step needs only checks of the Preflight of its own module.',
      origin: origin,
    );
  }
}

/// A socket for one value of a present role or of a module of the app that
/// cannot render without one, such as the minimum iOS version, but got
/// none: the providers of the role, or the module, contribute its base
/// value.
Iterable<SmfIssue> _requiredValueIssues(
  Resolution resolution,
  Collection collection,
) sync* {
  final contributed = {
    for (final collected in collection.applyingOf<SocketContribution>())
      (collected.contribution as SocketContribution).socket,
  };
  bool missing(SocketRef socket) => switch (socket.kind) {
        ValueSocket(required: true) => !contributed.contains(socket),
        _ => false,
      };
  for (final role in resolution.presentRoles) {
    for (final socket in role.sockets.where(missing)) {
      final providers = resolution.providersOf(role);
      yield SmfIssue(
        'The $socket needs a value, but nothing contributes one; the '
        'provider of the $role contributes its base value.',
        origin: providers.length == 1 ? providers.single.origin : null,
      );
    }
  }
  for (final module in resolution.modules) {
    for (final socket in module.descriptor.sockets.where(missing)) {
      yield SmfIssue(
        'The $socket needs a value, but nothing contributes one; the module '
        '${module.id} contributes its base value.',
        origin: module.origin,
      );
    }
  }
}

/// Contributions to a socket whose tag no brick of the app holds, so their
/// code would be lost.
///
/// The template that lacks the tag is at fault: that of the only provider of
/// the socket's role, or of the module that owns the socket. The tag of a
/// member of a role's family may be in the files of any module, so no one
/// is named for it.
Iterable<SmfIssue> _taglessIssues(
  Map<SocketRef, List<Collected>> bySocket,
  BrickTags tags,
  Resolution resolution,
) sync* {
  for (final MapEntry(key: socket, value: contributions) in bySocket.entries) {
    if (tags.found.containsKey(socket)) continue;
    final contributors = {
      for (final collected in contributions) collected.origin,
    };
    final providers = switch (socket.role) {
      final role? when socket.familyKey.isEmpty => resolution.providersOf(role),
      _ => const <ResolvedModule>[],
    };
    final owner = switch (socket.module) {
      final module? => resolution.module(module)?.origin,
      null => providers.length == 1 ? providers.single.origin : null,
    };
    yield SmfIssue(
      '${contributors.join(', ')} '
      '${contributors.length == 1 ? 'contributes' : 'contribute'} to the '
      '$socket, but no template of the app has its tag '
      '${socket.tags.join(', ')}, so what they contribute would be lost.',
      origin: owner,
    );
  }
}

/// A section of [pubspec] that has entries but whose tag the brick with
/// `pubspec.yaml` lacks, so it would be lost.
///
/// Without such a brick there is nothing to check here; the contract
/// harness reports every tag of the pipeline missing.
Iterable<SmfIssue> _pubspecTagIssues(
  MergedPubspec pubspec,
  BrickTags tags,
  Collection collection,
) sync* {
  final owner = [
    for (final collected in collection.applyingOf<BrickContribution>())
      if ((collected.contribution as BrickContribution)
          .bundle
          .files
          .any((file) => file.path == 'pubspec.yaml'))
        collected.origin,
  ].firstOrNull;
  if (owner == null) return;
  final texts = pubspecSocketTexts(pubspec);
  for (final socket in PipelineSockets.all) {
    if (texts[socket.tag]!.isEmpty || tags.found.containsKey(socket)) {
      continue;
    }
    yield SmfIssue(
      'The pubspec.yaml of $owner has no tag ${socket.tag}, so that section '
      'of the pubspec would be lost.',
      hint: 'Put {{{${socket.tag}}}} at the start of a line of pubspec.yaml.',
      origin: owner,
    );
  }
}

/// Two bricks that generate the same file.
///
/// The issue is that of the later of the two contributors, or, when one of
/// them is the template of a role, of the module: the file of the template
/// is part of the role, so the module is the one that an app can do
/// without.
///
/// A path with a variable is left to stage 8, which compares the rendered
/// paths.
Iterable<SmfIssue> _ownerIssues(Collection collection) sync* {
  final owners = <String, ContributionOrigin>{};
  for (final collected in collection.applyingOf<BrickContribution>()) {
    final brick = collected.contribution as BrickContribution;
    for (final file in brick.bundle.files) {
      if (file.path.contains('{{')) continue;
      final existing = owners[file.path];
      owners[file.path] = collected.origin;
      if (existing != null) {
        yield _twoBricksIssue(file.path, existing, collected.origin);
      }
    }
  }
}

/// The issue of two bricks that generate [path], a brick of [earlier] and a
/// later one of [later]: an issue of [later], or, when [later] is the
/// template of a role and [earlier] a module, of the module; see
/// [_ownerIssues].
SmfIssue _twoBricksIssue(
  String path,
  ContributionOrigin earlier,
  ContributionOrigin later,
) {
  final who = earlier == later
      ? 'Two bricks of $earlier generate'
      : 'Both $earlier and $later generate';
  return SmfIssue(
    '$who $path; every file has one brick.',
    origin: later is RoleTemplateOrigin && earlier is ModuleOrigin
        ? earlier
        : later,
    path: path,
  );
}

Iterable<SmfIssue> _kindIssues(
  ResolvedModule module,
  Collection collection,
) sync* {
  final kind = module.descriptor.kind;
  final contributions = collection.ofModule(module.id);
  final dataRoles = {
    for (final collected in contributions)
      if (collected.contribution case final RoleData<Object> data) data.role,
  };
  final applyingDataRoles = {
    for (final collected in contributions)
      if (collected.applies)
        if (collected.contribution case final RoleData<Object> data) data.role,
  };
  for (final role in kind.requiredData) {
    if (!applyingDataRoles.contains(role)) {
      yield SmfIssue(
        'The module ${module.id} is of the ${kind.id} kind, so it must '
        'contribute data to the $role.',
        origin: module.origin,
      );
    }
  }
  for (final role in kind.forbiddenData) {
    if (dataRoles.contains(role)) {
      yield SmfIssue(
        'The module ${module.id} is of the ${kind.id} kind, so it must not '
        'contribute data to the $role.',
        origin: module.origin,
      );
    }
  }
}

/// Contributions of the package of a provider of a role by modules that
/// neither have a variant for the provider nor depend on it.
///
/// A module brings a hosted package, a dependency or a dev dependency, when
/// it contributes the package itself, not in a variant, with a constraint of
/// its own rather than `any`. The package is of a provider of a role when
/// the provider brings it and no module that the provider depends on,
/// directly or not, brings it too, as a provider of the state management
/// with Riverpod brings `flutter_riverpod`. Any other module that
/// contributes the package, with any constraint, takes it from the
/// provider, which only these allow:
/// - its variant for the provider, or for a provider that depends on it;
/// - a dependency on the provider, directly or not.
///
/// With several such providers, one of them is enough. A package that no
/// provider of a role brings is shared by every module that needs it, such
/// as `collection`, which Flutter pins and modules contribute with `any`.
/// Two providers that bring the same package, neither depending on the
/// other, take it from each other, and both are reported.
///
/// Only the modules of the app count: a module that contributes the package
/// of a provider that the app does not have is not reported. Every
/// contribution counts, whether it applies in the app or not.
Iterable<SmfIssue> _packageIssues(
  Resolution resolution,
  Collection collection,
) sync* {
  final (:contributors, :bringers) = _hostedPackages(collection);
  for (final MapEntry(key: package, value: origins) in contributors.entries) {
    final owners =
        _packageOwners(resolution, bringers[package] ?? const <ModuleId>{});
    for (final origin in origins) {
      if (_takenPackageIssue(resolution, package, origin, owners)
          case final issue?) {
        yield issue;
      }
    }
  }
}

/// Who contributes each hosted package among the contributions of
/// [collection], in order, and which modules bring it: contribute it
/// themselves, not in a variant, with a constraint of their own.
({
  Map<String, List<ModuleOrigin>> contributors,
  Map<String, Set<ModuleId>> bringers,
}) _hostedPackages(Collection collection) {
  final contributors = <String, List<ModuleOrigin>>{};
  final bringers = <String, Set<ModuleId>>{};
  for (final collected in collection.all) {
    if ((collected.origin, collected.contribution)
        case (
          final ModuleOrigin origin,
          final PubspecDependency dependency,
        ) when dependency.source == PubspecSource.hosted) {
      final package = dependency.package;
      final origins = contributors.putIfAbsent(package, () => []);
      if (!origins.contains(origin)) origins.add(origin);
      if (origin.variant == null && bringsPackage(dependency)) {
        bringers.putIfAbsent(package, () => {}).add(origin.module);
      }
    }
  }
  return (contributors: contributors, bringers: bringers);
}

/// The modules of [resolution] whose package is the one that [brought]
/// bring: providers of a role that bring it, when no module they depend on
/// brings it too.
List<ResolvedModule> _packageOwners(
  Resolution resolution,
  Set<ModuleId> brought,
) =>
    [
      for (final module in resolution.modules)
        if (brought.contains(module.id) &&
            module.descriptor.provides.isNotEmpty &&
            !resolution.dependencyClosure(module.id).any(brought.contains))
          module,
    ];

/// The issue of [origin], which contributes [package], when it takes the
/// package from one of its [owners] other than its own module, without a
/// variant for one of them or a dependency on one.
SmfIssue? _takenPackageIssue(
  Resolution resolution,
  String package,
  ModuleOrigin origin,
  List<ResolvedModule> owners,
) {
  final others = [
    for (final owner in owners)
      if (owner.id != origin.module) owner,
  ];
  if (others.isEmpty) return null;
  final variant = origin.variant;
  final reached = {
    ...resolution.dependencyClosure(origin.module),
    if (variant != null) ...{
      variant,
      ...resolution.dependencyClosure(variant),
    },
  };
  if (others.any((owner) => reached.contains(owner.id))) return null;
  final whose = packageOwnersText(others);
  // The variant of the module in the app, when it would take the package
  // of an owner: the package belongs in that variant.
  final selected =
      variant == null ? resolution.module(origin.module)?.variant : null;
  if (selected != null &&
      others.any(
        (owner) =>
            owner.id == selected ||
            resolution.dependencyClosure(selected).contains(owner.id),
      )) {
    return SmfIssue(
      '$origin contributes $package, a package of $whose, outside its '
      'variant for $selected.',
      hint: 'Contribute $package in the variant of ${origin.module} for '
          '$selected, with the constraint any.',
      origin: origin,
    );
  }
  final them = others.length == 1 ? 'it' : 'any of them';
  return SmfIssue(
    '$origin contributes $package, a package of $whose, but '
    '${origin.module} neither has a variant for $them nor depends on '
    '$them.',
    hint: 'A module takes the package of a provider of a role only in its '
        'variant for the provider, with the constraint any, or by '
        'depending on the provider.',
    origin: origin,
  );
}

/// The packages of the providers of roles among the modules of
/// [resolution], each with the providers it belongs to, as stage 5 tells
/// them from [collection]'s contributions (see [validate]): a provider of a
/// role owns a hosted package that it contributes itself, not in a variant,
/// with a constraint of its own ([bringsPackage]), unless a module that it
/// depends on, directly or not, contributes the package so too. A package
/// that no provider owns has no entry.
Map<String, List<ResolvedModule>> providerPackages(
  Resolution resolution,
  Collection collection,
) {
  final (contributors: _, :bringers) = _hostedPackages(collection);
  return {
    for (final MapEntry(key: package, value: brought) in bringers.entries)
      if (_packageOwners(resolution, brought) case final owners
          when owners.isNotEmpty)
        package: owners,
  };
}

/// Whether [dependency] brings its package: a hosted package with a
/// constraint of its own, rather than one that allows every version, as
/// `any` does, which leaves the constraint to another module.
bool bringsPackage(PubspecDependency dependency) =>
    dependency.source == PubspecSource.hosted &&
    // A hosted dependency has a constraint.
    !_allowsAny(dependency.constraint!);

/// [owners], the providers a package belongs to, as a message names them:
/// `bloc, which provides the state management role`, with `, and of `
/// between them.
String packageOwnersText(Iterable<ResolvedModule> owners) => [
      for (final owner in owners)
        '${owner.id}, which provides ${_rolesText(owner.descriptor)}',
    ].join(', and of ');

/// Whether [constraint] allows every version, as `any` does.
bool _allowsAny(String constraint) {
  try {
    return VersionConstraint.parse(constraint).isAny;
  } on FormatException {
    // The merge of the pubspec reports it.
    return false;
  }
}

/// The roles that [descriptor] provides, as `the a role and the b role`.
String _rolesText(ModuleDescriptor descriptor) =>
    _and([for (final role in descriptor.provides) 'the $role']);

/// [names] as a message lists them: `a`, `a and b`, `a, b and c`.
String _and(List<String> names) => names.length == 1
    ? names.single
    : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';

/// Runs, with [request], the `validate` hooks of the present roles'
/// templates and providers, and the module rules of each role for the
/// modules that provide, require, use or feed it.
Iterable<SmfIssue> _hookIssues(
  Resolution resolution,
  Collection collection,
  RoleHookRequest request,
) sync* {
  for (final role in resolution.presentRoles) {
    // The input's runtime type argument is the role's data type, which the
    // hooks of the role's template and providers take.
    final input = role.hookInput(request);
    final template = role.template;
    if (template != null) {
      yield* _guarded(
        role,
        RoleTemplateOrigin(role),
        () => template.validate(input),
      );
    }
    for (final module in resolution.providersOf(role)) {
      final provider = Resolution.providerObject(module, role);
      yield* _guarded(
        role,
        module.origin,
        () => provider.validate(input),
      );
    }
    for (final module in resolution.modules) {
      final descriptor = module.descriptor;
      if (!descriptor.roles.contains(role) &&
          !descriptor.feeds.contains(role)) {
        continue;
      }
      yield* _guarded(
        role,
        module.origin,
        () => role.checkModule(
          ModuleRuleRequest(
            hook: request,
            module: descriptor,
            contributions: [
              for (final collected in collection.ofModule(module.id))
                collected.contribution,
            ],
          ),
        ),
      );
    }
  }
}

/// The issues of [check], a hook or the module rules of [role], each with
/// [origin] unless it names its own; a hook that throws becomes an issue
/// of [origin], and so does a warning that it may not report (see
/// [reportedBy]).
Iterable<SmfIssue> _guarded(
  Role role,
  ContributionOrigin origin,
  List<SmfIssue> Function() check,
) sync* {
  final List<SmfIssue> issues;
  try {
    issues = check();
  } on Object catch (error) {
    yield SmfIssue('A check of $origin failed: $error', origin: origin);
    return;
  }
  for (final issue in issues) {
    yield reportedBy(
      issue,
      role: role,
      who: origin is RoleTemplateOrigin
          ? 'The template of the $role'
          : 'A check of $origin',
      origin: origin,
    );
  }
}

/// A warning of each of the [optionValues] that is an option of a role of
/// [registry] that is not among the [present] roles, since nothing reads
/// it.
List<SmfIssue> _unusedOptions(
  ModuleRegistry registry,
  Set<Role> present,
  Map<String, String?> optionValues,
) =>
    [
      for (final role in registry.roles)
        if (!present.contains(role))
          for (final option in role.options)
            if (optionValues.containsKey(option.name))
              SmfIssue.warning(
                '--${option.name} has no effect: no module of the app '
                'provides the $role.',
                code: unusedOptionWarning,
              ),
    ];
