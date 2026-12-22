/// The contract test harness of the module model: checks that modules and
/// role templates follow the rules of their roles, and renders the apps
/// they make in memory. `DartOnlyApp` writes the files of a rendered app
/// that need only the Dart SDK as a package, so that a test compiles them as
/// a release build does, or runs them. `ModulePackage` checks what the
/// package of a module imports and depends on,
/// `modulePackageDependencyProblems` that the packages of the modules of a
/// registry depend on the packages of other modules only as their modules
/// do, `roleClassNameProblems` that the code of packages of modules takes
/// the names of the classes of roles from the roles, and `roleNoteProblems`
/// that what the template of a role says in a socket of notes names nothing
/// of the modules that provide the roles, `flutterDeprecationProblems` that a
/// rendered app ignores what Flutter 3.50 deprecates of its material and
/// cupertino libraries, and `screenHeadingProblems` that each header of a
/// rendered app, the title of an app bar too, has a heading level, and each
/// heading level a header, though not that each title is a header.
///
/// It runs without `package:test`, so both the tests of this package and the
/// contract tests of the CLI can use it.
library;

export 'src/collector.dart' show Collected, Collection;
export 'src/manual_steps.dart' show PlannedManualStep, SetupLink;
export 'src/order.dart' show ContributionOrder, OrderEdge;
export 'src/pubspec.dart' show MergedDependency, MergedPubspec;
export 'src/render.dart' show AddedImport, RenderedApp, RenderedFile;
export 'src/resolver.dart'
    show
        DependencyOf,
        ProviderOf,
        Requested,
        Resolution,
        ResolvedModule,
        SelectionReason;
export 'src/templates.dart'
    show
        TemplateScan,
        TemplateSection,
        TemplateTag,
        checkTemplateTags,
        missingTemplateTags,
        scanTemplate,
        templateFilesOf;
export 'src/testing/dart_only_app.dart';
export 'src/testing/file_indexer.dart';
export 'src/testing/flutter_deprecations.dart';
export 'src/testing/harness.dart';
export 'src/testing/module_package.dart';
export 'src/testing/role_class_names.dart';
export 'src/testing/role_notes.dart';
export 'src/testing/screen_headings.dart';
export 'src/validation.dart' show ValidationResult;
