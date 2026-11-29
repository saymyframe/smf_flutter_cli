import 'package:smf_contracts/core.dart';

/// What a rendered Dart file of the generated app declares and uses, as
/// data.
///
/// The contract test harness builds an index for every Dart file it renders,
/// by parsing it without resolving types. [StructuralRule]s of roles and the
/// [RequiredSymbol]s of role interfaces are checked against these indexes,
/// so roles need no analyzer and the harness knows no role.
///
/// Names are as written in the source: without type resolution, `Foo()` is
/// an invocation of `Foo` whether `Foo` is a function or a class.
final class DartFileIndex {
  /// Creates the index of the file at [path].
  const DartFileIndex({
    required this.path,
    this.imports = const [],
    this.exports = const [],
    this.declarations = const [],
    this.invocations = const [],
    this.references = const [],
    this.memberAccesses = const [],
    this.typeNames = const [],
  });

  /// The path of the file relative to the project root, with forward
  /// slashes, such as `lib/main.dart`.
  final String path;

  /// The imports, in source order: one for each import directive, and for a
  /// conditional one, such as
  /// `import 'stub.dart' if (dart.library.io) 'io.dart';`, one for its own
  /// URI and then one for the URI of each of its configurations, each with
  /// the prefix and the combinators of the directive.
  ///
  /// A build takes the library of the first configuration whose condition
  /// holds, such as `dart.library.io` on Android and iOS, and the one of the
  /// directive otherwise, so the file imports each of them on some platform,
  /// and a check of what it imports holds each of them alike.
  final List<IndexedImport> imports;

  /// The exports, in source order, one for each library that an export
  /// directive names, as [imports] has the imports; an export has no prefix.
  final List<IndexedImport> exports;

  /// The top-level declarations, in source order.
  final List<IndexedDeclaration> declarations;

  /// The function, method and constructor invocations, in source order.
  final List<IndexedInvocation> invocations;

  /// Identifiers used without being invoked, such as tear-offs and reads of
  /// variables, in source order. Declarations and the names of invoked
  /// functions are not included.
  final List<IndexedReference> references;

  /// Property accesses, such as `context.nav` or `nav.home`, in source
  /// order.
  final List<IndexedMemberAccess> memberAccesses;

  /// The types that the code of the file names, in source order: the type
  /// of a pattern, of a type test or of a cast, of a variable, a parameter
  /// or a return value, a type argument and a supertype.
  ///
  /// The class of a constructor that the file calls is an invocation, and
  /// is not among them, and neither is a name in a comment or in an
  /// annotation. So code that tells a value by its type, as in
  /// `case ClosePages(:final pages)`, names the type here and nowhere else.
  final List<IndexedTypeName> typeNames;

  /// Whether the file imports [uri], also as the URI of a configuration of a
  /// conditional import.
  bool importsUri(String uri) => imports.any((import) => import.uri == uri);

  /// The top-level declaration named [name], if the file has one.
  IndexedDeclaration? declaration(String name) {
    for (final declaration in declarations) {
      if (declaration.name == name) return declaration;
    }
    return null;
  }

  /// The invocations of [name], optionally only those inside the top-level
  /// declaration [within].
  Iterable<IndexedInvocation> invocationsOf(String name, {String? within}) {
    return invocations.where(
      (invocation) =>
          invocation.name == name &&
          (within == null || invocation.enclosingDeclaration == within),
    );
  }

  /// Whether the file uses [name] at all: invokes it, refers to it, or
  /// accesses it as a property.
  bool uses(String name) =>
      invocations.any((invocation) => invocation.name == name) ||
      references.any((reference) => reference.name == name) ||
      memberAccesses.any((access) => access.name == name);
}

/// An import or export of an indexed file: of the library that a directive
/// names, or one of those that a conditional directive names (see
/// [DartFileIndex.imports]).
final class IndexedImport {
  /// Creates the index of an import or export of [uri].
  const IndexedImport(
    this.uri, {
    this.prefix,
    this.show = const [],
    this.hide = const [],
  });

  /// The imported or exported URI, as written: that of the directive, or
  /// that of one of its configurations.
  final String uri;

  /// The import prefix, if any.
  final String? prefix;

  /// The names in `show` combinators.
  final List<String> show;

  /// The names in `hide` combinators.
  final List<String> hide;
}

/// Kinds of top-level declarations.
enum DeclarationKind {
  /// A class.
  classType,

  /// A mixin.
  mixinType,

  /// An enum.
  enumType,

  /// An extension.
  extension,

  /// An extension type.
  extensionType,

  /// A typedef.
  typedef,

  /// A function.
  function,

  /// A getter.
  getter,

  /// A setter.
  setter,

  /// A variable.
  variable,
}

/// A top-level declaration of an indexed file.
final class IndexedDeclaration {
  /// Creates the index of the declaration [name].
  const IndexedDeclaration({
    required this.name,
    required this.kind,
    this.type,
    this.parameters = const [],
    this.constructors = const [],
    this.members = const [],
    this.annotations = const [],
    this.isAsync = false,
    this.offset = 0,
  });

  /// The declared name.
  final String name;

  /// What is declared.
  final DeclarationKind kind;

  /// The declared type as written: the return type of a function or
  /// getter, the type of a variable, or the type that an extension is on;
  /// `null` if it is not written.
  final String? type;

  /// The parameters of a function or setter.
  final List<IndexedParameter> parameters;

  /// The constructors declared by a class, enum or extension type; empty if
  /// it declares none and so has only the implicit default constructor.
  final List<IndexedConstructor> constructors;

  /// The members declared in the body of a class other than its
  /// constructors, or in the body of an extension, in source order: its
  /// fields, getters, setters and methods, static or not. The members that
  /// a class inherits are not among them, and the index records no members
  /// of other declarations.
  final List<IndexedMember> members;

  /// The annotations, as written, such as `@RoutePage(name: 'HomeRoute')`.
  final List<String> annotations;

  /// Whether the body of a function is `async` or `async*`.
  final bool isAsync;

  /// The offset of the declaration in the file.
  final int offset;

  /// The unnamed constructor, the implicit default one if the declaration
  /// declares no constructors, or `null` if it declares only named ones.
  IndexedConstructor? get unnamedConstructor {
    if (constructors.isEmpty) return const IndexedConstructor();
    for (final constructor in constructors) {
      if (constructor.name.isEmpty) return constructor;
    }
    return null;
  }
}

/// A constructor of an indexed class.
final class IndexedConstructor {
  /// Creates the index of a constructor; the default is the implicit
  /// default constructor.
  const IndexedConstructor({
    this.name = '',
    this.parameters = const [],
    this.isConst = false,
    this.isFactory = false,
  });

  /// The name after the class name, or empty for the unnamed constructor.
  final String name;

  /// The parameters.
  final List<IndexedParameter> parameters;

  /// Whether the constructor is `const`.
  final bool isConst;

  /// Whether the constructor is a `factory`.
  final bool isFactory;
}

/// Kinds of members of a class.
enum MemberKind {
  /// A field; each variable of a field declaration is a member of its own.
  field,

  /// A getter.
  getter,

  /// A setter.
  setter,

  /// A method or an operator.
  method,
}

/// A member of an indexed class other than a constructor, or of an indexed
/// extension.
final class IndexedMember {
  /// Creates the index of the member [name].
  const IndexedMember(
    this.name, {
    required this.kind,
    this.isStatic = false,
    this.parameters = const [],
  });

  /// The declared name; the name of an operator is its symbol, such as
  /// `==`.
  final String name;

  /// What kind of member it is.
  final MemberKind kind;

  /// Whether the member is `static`.
  final bool isStatic;

  /// The parameters of a method or a setter; a field and a getter have
  /// none.
  final List<IndexedParameter> parameters;
}

/// Kinds of parameters.
enum ParameterKind {
  /// A required positional parameter.
  requiredPositional,

  /// An optional positional parameter, in square brackets.
  optionalPositional,

  /// A named parameter marked `required`.
  requiredNamed,

  /// A named parameter that is not `required`.
  optionalNamed;

  /// Whether the parameter is named.
  bool get isNamed => this == requiredNamed || this == optionalNamed;

  /// Whether a call must pass the parameter.
  bool get isRequired => this == requiredPositional || this == requiredNamed;
}

/// A parameter of an indexed function, constructor, method or setter.
final class IndexedParameter {
  /// Creates the index of the parameter [name].
  const IndexedParameter(
    this.name, {
    required this.kind,
    this.type,
    this.annotations = const [],
  });

  /// The name of the parameter.
  final String name;

  /// What kind of parameter it is.
  final ParameterKind kind;

  /// The type as written; for an initializing formal such as `this.tab`,
  /// the type of the field it initializes, if the class declares it with
  /// one; otherwise `null`, as in `super.key`.
  final String? type;

  /// The annotations, as written, such as `@PathParam('id')`.
  final List<String> annotations;
}

/// An invocation in an indexed file, such as `locator<A>()`,
/// `context.nav.home.details(id: 1)` or `HomeScreen()`.
final class IndexedInvocation {
  /// Creates the index of an invocation of [name].
  const IndexedInvocation(
    this.name, {
    this.target,
    this.typeArguments = const [],
    this.namedArguments = const [],
    this.enclosingDeclaration,
    this.enclosingMember,
    this.awaited = false,
    this.tries = const [],
    this.offset = 0,
  });

  /// The name of the invoked function, method or class.
  final String name;

  /// The expression before the name, as written, such as `context.nav.home`
  /// in `context.nav.home.details()`; `null` for a plain call.
  final String? target;

  /// The type arguments, as written, such as `['AnalyticsService']`.
  final List<String> typeArguments;

  /// The names of the named arguments.
  final List<String> namedArguments;

  /// The name of the top-level declaration the invocation is in, or `null`
  /// outside any.
  final String? enclosingDeclaration;

  /// The name of the method, getter, setter or operator of
  /// [enclosingDeclaration] that the invocation is in, such as `build`, or
  /// `null` outside any: in a top-level function or variable, in a
  /// constructor, or in the initializer of a field.
  ///
  /// An invocation in a closure or in a local function of a member is in
  /// that member. A getter and its setter have one name, and an operator
  /// has its symbol for a name, as in [IndexedMember.name], so the unary
  /// `-` and the binary one have the same.
  ///
  /// It is set in the members of a mixin, an enum and an extension type
  /// too, which [IndexedDeclaration.members] does not list, and in those of
  /// an extension without a name, where [enclosingDeclaration] is `null`.
  final String? enclosingMember;

  /// Whether the invocation is the operand of an `await`, also as the
  /// target of a `timeout()` that is, as `bootstrap()` in
  /// `await bootstrap().timeout(limit)`: the future of such a `timeout()`
  /// completes as that of the invocation does, unless the time is over
  /// first.
  final bool awaited;

  /// The `try` statements whose try block holds the invocation, the
  /// innermost first. An invocation in a catch clause or in a `finally`
  /// block is not in the try block of its statement.
  ///
  /// The index has no control flow, so it lists the statements that the
  /// code as written puts around the invocation. It stops at the body of
  /// the function, method or closure that holds the invocation: a closure
  /// or a local function runs when it is called, which may be after the
  /// `try` statement around it, so the statements outside it do not count.
  final List<IndexedTry> tries;

  /// The catch clauses of [tries]: those of the innermost statement first,
  /// and the clauses of a statement in their order, which is the order in
  /// which they are asked about an error of the invocation.
  ///
  /// An error that a clause throws is not asked about again in its own
  /// statement: it skips the clauses after that clause and goes to the
  /// statement around it. So code that follows such an error walks [tries],
  /// statement by statement.
  List<IndexedCatch> get caughtBy => [
        for (final statement in tries) ...statement.clauses,
      ];

  /// The offset of the invocation in the file.
  final int offset;
}

/// A `try` statement around an invocation in an indexed file; see
/// [IndexedInvocation.tries].
final class IndexedTry {
  /// Creates the index of a `try` statement with [clauses] and
  /// [finallyBlock].
  const IndexedTry({this.clauses = const [], this.finallyBlock});

  /// The catch clauses of the statement, in their order.
  final List<IndexedCatch> clauses;

  /// The `finally` block of the statement, which runs whether the try block
  /// threw or not, or `null` if the statement has none.
  final IndexedBlock? finallyBlock;
}

/// A block of code in an indexed file, from its opening brace to just after
/// its closing brace.
final class IndexedBlock {
  /// Creates the index of the block from [offset] to [end].
  const IndexedBlock({this.offset = 0, this.end = 0});

  /// The offset in the file of the opening brace.
  final int offset;

  /// The offset in the file just after the closing brace.
  final int end;

  /// Whether the block holds the code at [offset].
  bool holds(int offset) => offset >= this.offset && offset < end;
}

/// A catch clause of a `try` statement in an indexed file, such as
/// `on Object catch (error, stackTrace) { … }`.
final class IndexedCatch {
  /// Creates the index of a catch clause.
  const IndexedCatch({
    this.type,
    this.exception,
    this.stackTrace,
    this.throws = false,
    this.offset = 0,
    this.end = 0,
  });

  /// The type after `on`, as written, such as `Object` or `StateError`, or
  /// `null` for a clause without `on`, which catches every error.
  final String? type;

  /// The name of the parameter of the error, such as `error`, or `null`
  /// for a clause without `catch`.
  final String? exception;

  /// The name of the parameter of the stack trace, or `null` if the clause
  /// has none.
  final String? stackTrace;

  /// Whether the body of the clause has a `throw` or a `rethrow`, or calls
  /// `Error.throwWithStackTrace()`, outside a function or closure in it, so
  /// that an error may leave the clause, for the try statement around its
  /// own.
  final bool throws;

  /// The offset in the file of the body of the clause, its opening brace.
  final int offset;

  /// The offset in the file just after the body of the clause, its closing
  /// brace.
  final int end;

  /// Whether the clause catches every error: it has no `on`, or it is
  /// `on Object`.
  bool get catchesEverything => type == null || type == 'Object';

  /// Whether the body of the clause holds the code at [offset].
  bool holds(int offset) => offset >= this.offset && offset < end;
}

/// An identifier used without being invoked, such as the tear-off
/// `resolve<A>` or a read of `appRouter`.
final class IndexedReference {
  /// Creates the index of a reference to [name].
  const IndexedReference(
    this.name, {
    this.enclosingDeclaration,
    this.offset = 0,
  });

  /// The referenced name.
  final String name;

  /// The name of the top-level declaration the reference is in, or `null`
  /// outside any.
  final String? enclosingDeclaration;

  /// The offset of the reference in the file.
  final int offset;
}

/// A property access, such as `nav.home` in `context.nav.home`.
final class IndexedMemberAccess {
  /// Creates the index of an access to [name] on [target].
  const IndexedMemberAccess(
    this.target,
    this.name, {
    this.enclosingDeclaration,
    this.offset = 0,
  });

  /// The expression before the dot, as written, such as `context.nav`.
  final String target;

  /// The accessed property.
  final String name;

  /// The name of the top-level declaration the access is in, or `null`
  /// outside any.
  final String? enclosingDeclaration;

  /// The offset of the access in the file.
  final int offset;
}

/// A type that an indexed file names, such as `ClosePages` in the pattern
/// `ClosePages(:final pages)`, or `router.ClosePages` in the type test
/// `answer is router.ClosePages<L>`.
final class IndexedTypeName {
  /// Creates the index of the type [name].
  const IndexedTypeName(
    this.name, {
    this.prefix,
    this.enclosingDeclaration,
    this.offset = 0,
  });

  /// The name of the type as written, without its type arguments.
  final String name;

  /// The import prefix before the name, such as `router`, if any.
  final String? prefix;

  /// The name of the top-level declaration the type is named in, or `null`
  /// outside any.
  final String? enclosingDeclaration;

  /// The offset of the type in the file.
  final int offset;
}
