// build, source_gen and analyzer are dev_dependencies: this file is only ever
// compiled by build_runner and never ships inside the app.
// ignore_for_file: depend_on_referenced_packages
import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'package:task_flow/config/di/annotations.dart';

Builder diBuilder(BuilderOptions options) =>
    SharedPartBuilder([DiGenerator()], 'di_generator');

/// Turns the `@TaskFlowApp(dependencies: [...])` declaration into a
/// `$setupDependencies()` function that registers everything with GetIt.
///
/// Constructor arguments are resolved from the container by type, which is why
/// every injectable class takes its dependencies as positional parameters.
class DiGenerator extends GeneratorForAnnotation<TaskFlowApp> {
  @override
  String generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) {
    final deps = annotation.read('dependencies').listValue;

    final externalParams = <String>[]; // "required EnvConfig envConfig"
    final factoryParams = <String>[]; // "required ApiClient Function() apiClient"
    final registrations = StringBuffer();

    for (final dep in deps) {
      final depReader = ConstantReader(dep);
      final depKind = dep.type?.element?.name ?? 'Singleton';

      final classType = depReader.read('classType').typeValue;
      final className = classType.element?.name;
      if (className == null) continue;

      final asTypeField = depReader.peek('asType');
      final asType = (asTypeField != null && !asTypeField.isNull)
          ? asTypeField.typeValue.element?.name
          : null;

      final registerAs = asType ?? className;
      final paramName = _camelCase(className);

      switch (depKind) {
        // ── Parameter-based registrations ────────────────────────────────────
        case 'ExternalSingleton':
          externalParams.add('required $className $paramName');
          registrations
              .writeln('  gi.registerSingleton<$registerAs>($paramName);');

        case 'FactoryProvided':
          factoryParams.add('required $className Function() $paramName');
          registrations
              .writeln('  gi.registerSingleton<$registerAs>($paramName());');

        // ── Async init registration ──────────────────────────────────────────
        case 'AsyncSingleton':
          final initName =
              depReader.peek('initializerName')?.stringValue ?? 'initialize';
          final args = _resolveConstructorArgs(classType.element);
          registrations
            ..writeln('  final ${paramName}Instance = $className($args);')
            ..writeln('  await ${paramName}Instance.$initName();')
            ..writeln(
              '  gi.registerSingleton<$registerAs>(${paramName}Instance);',
            );

        // ── Standard registrations ───────────────────────────────────────────
        case 'Singleton':
          final args = _resolveConstructorArgs(classType.element);
          registrations.writeln(
            '  gi.registerSingleton<$registerAs>($className($args));',
          );

        case 'LazySingleton':
          final args = _resolveConstructorArgs(classType.element);
          registrations.writeln(
            '  gi.registerLazySingleton<$registerAs>(() => $className($args));',
          );

        case 'Factory':
          final args = _resolveConstructorArgs(classType.element);
          registrations.writeln(
            '  gi.registerFactory<$registerAs>(() => $className($args));',
          );

        default:
          registrations.writeln(
            '  // WARNING: unknown registration type "$depKind" for $className — skipped',
          );
      }
    }

    final allParams = [...externalParams, ...factoryParams];
    final paramList = allParams.isEmpty
        ? ''
        : '{\n${allParams.map((p) => '  $p,').join('\n')}\n}';

    return '''
// ignore_for_file: prefer_const_constructors
Future<void> \$setupDependencies($paramList) async {
  final gi = GetIt.instance;

$registrations}
''';
  }

  /// Emits `gi<A>(), gi<B>()` for the unnamed constructor's positional
  /// parameters. Optional and named parameters are skipped.
  String _resolveConstructorArgs(Element? classElement) {
    final ctor = _unnamedConstructor(classElement);
    if (ctor == null) return '';

    final parts = <String>[];
    for (final param in ctor.formalParameters) {
      if (param.isNamed || param.isOptional) continue;
      final typeName = param.type.element?.name;
      if (typeName != null) parts.add('gi<$typeName>()');
    }
    return parts.join(', ');
  }

  ConstructorElement? _unnamedConstructor(Element? classElement) {
    if (classElement is! ClassElement) return null;
    final ctors = classElement.constructors;
    if (ctors.isEmpty) return null;
    for (final ctor in ctors) {
      final name = ctor.name;
      if (name == null || name.isEmpty || name == 'new') return ctor;
    }
    return ctors.first;
  }

  /// "ApiClient" → "apiClient"
  String _camelCase(String typeName) =>
      typeName.isEmpty ? typeName : typeName[0].toLowerCase() + typeName.substring(1);
}
