// ignore_for_file: depend_on_referenced_packages
import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'package:task_flow/config/router/router_annotations.dart';

Builder routerBuilder(BuilderOptions options) =>
    SharedPartBuilder([RouterGenerator()], 'router_generator');

/// Turns `@TaskFlowRouter(routes: [...])` into the `AppLink` class: one place
/// that knows every path, how to build each screen, and how to parse a deep
/// link back into a page stack.
class RouterGenerator extends GeneratorForAnnotation<TaskFlowRouter> {
  @override
  String generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) {
    final routeDefs = annotation.read('routes').listValue;

    final routes = <_Route>[];
    for (final routeObj in routeDefs) {
      final r = ConstantReader(routeObj);

      final page = r.read('page').typeValue;
      final className = page.element?.name ?? '';

      final nameField = r.peek('name');
      final name = (nameField != null && !nameField.isNull)
          ? nameField.stringValue
          : _inferName(className);

      final pathField = r.peek('path');
      final path = (pathField != null && !pathField.isNull)
          ? pathField.stringValue
          : _inferPath(name);

      final titleField = r.peek('title');
      final title = (titleField != null && !titleField.isNull)
          ? titleField.stringValue
          : _inferTitle(className);

      final declaredParams = r.read('params').listValue;
      final params = declaredParams.isNotEmpty
          ? declaredParams.map((paramObj) {
              final pr = ConstantReader(paramObj);
              final paramName = pr.read('name').stringValue;
              final typeField = pr.peek('type');
              final typeName = (typeField != null && !typeField.isNull)
                  ? (typeField.typeValue.element?.name ?? 'String')
                  : 'String';
              return _RouteParam(paramName, typeName);
            }).toList()
          : _inferParamsFromConstructor(page.element);

      // RouteAction enum index: push = 0, replace = 1
      final actionIdx =
          routeObj.getField('action')?.getField('index')?.toIntValue() ?? 0;
      final actionName = actionIdx == 1 ? 'replace' : 'push';

      routes.add(_Route(
        name: name,
        path: path,
        title: title,
        className: className,
        params: params,
        actionName: actionName,
        isAuthRoute: r.read('isAuthRoute').boolValue,
        hasConstCtor: _hasConstUnnamedConstructor(page.element),
      ));
    }

    if (routes.isEmpty) {
      throw InvalidGenerationSourceError('No routes declared.');
    }

    final fallback = routes.firstWhere(
      (r) => r.isAuthRoute && r.actionName == 'replace',
      orElse: () => routes.first,
    );

    final constants = routes
        .map((r) => "  static const String ${r.name} = '${r.path}';")
        .join('\n');

    final allPaths = routes.map((r) => r.name).join(', ');
    final ctors = routes.map(_buildCtor).join('\n\n');

    final cases =
        routes.where((r) => r.name != fallback.name).map(_buildCase).join('\n');

    final defaultWidget = fallback.hasConstCtor
        ? 'const ${fallback.className}()'
        : '${fallback.className}()';

    final authPaths =
        routes.where((r) => r.isAuthRoute).map((r) => r.name).toList();
    final isAuthExpr = authPaths.isEmpty
        ? 'false'
        : authPaths.map((n) => 'location == $n').join(' || ');

    final titleCases =
        routes.map((r) => "    ${r.name} => '${r.title}',").join('\n');

    final actionCases = routes
        .where((r) => r.actionName == 'replace')
        .map((r) => '      ${r.name} => RouteAction.replace,')
        .join('\n');

    return '''
// ignore_for_file: prefer_const_constructors
class AppLink {
  // ── Path constants ──────────────────────────────────────────────────────────
$constants

  static final List<String> allPaths = [$allPaths];

  // ── Core fields ─────────────────────────────────────────────────────────────
  final String location;
  final Map<String, String>? options;
  final RouteAction routeAction;

  const AppLink({
    required this.location,
    this.options,
    this.routeAction = RouteAction.push,
  });

  // ── Type-safe navigation factories ──────────────────────────────────────────
$ctors

  // ── Screen factory ──────────────────────────────────────────────────────────
  static Widget getScreen(AppLink link) => switch (link.location) {
$cases
    _ => $defaultWidget,
  };

  // ── Deep-link support ───────────────────────────────────────────────────────
  static AppLink fromLocation(String? location) {
    final uri = Uri.parse(Uri.decodeFull(location ?? ''));
    final Map<String, String>? opts =
        uri.queryParameters.isNotEmpty ? uri.queryParameters : null;
    final path = allPaths.firstWhere(
      (p) => p.toLowerCase() == uri.path.toLowerCase(),
      orElse: () => ${fallback.name},
    );
    final action = switch (path) {
$actionCases
      _ => RouteAction.push,
    };
    return AppLink(location: path, options: opts, routeAction: action);
  }

  String toLocation() =>
      Uri(path: location, queryParameters: options).toString();

  bool get isAuthRoute => $isAuthExpr;

  String get pageTitle => switch (location) {
$titleCases
    _ => Flavor.current.title,
  };

  @override
  String toString() =>
      'AppLink(location: \$location, options: \$options, action: \$routeAction)';
}
''';
  }

  // ── Code builders ───────────────────────────────────────────────────────────

  String _buildCtor(_Route r) {
    if (r.params.isEmpty) {
      final body = r.actionName == 'replace'
          ? 'const AppLink(location: ${r.name}, routeAction: RouteAction.replace)'
          : 'const AppLink(location: ${r.name})';
      return '  static AppLink to${_cap(r.name)}() => $body;';
    }

    final argDecls =
        r.params.map((p) => '    required ${p.typeName} ${p.name},').join('\n');

    final mapEntries = r.params.map((p) {
      final val = p.typeName == 'String' ? p.name : '${p.name}.toString()';
      return "'${p.name}': $val";
    }).join(', ');

    final actionSuffix =
        r.actionName == 'replace' ? ', routeAction: RouteAction.replace' : '';

    return '  static AppLink to${_cap(r.name)}({\n$argDecls\n  }) =>\n'
        '      AppLink(location: ${r.name}, options: {$mapEntries}$actionSuffix);';
  }

  String _buildCase(_Route r) => '    ${r.name} => ${_buildWidget(r)},';

  String _buildWidget(_Route r) {
    if (r.params.isEmpty) {
      return r.hasConstCtor ? 'const ${r.className}()' : '${r.className}()';
    }

    final args = r.params.map((p) {
      final raw = "link.options?['${p.name}']";
      final expr = switch (p.typeName) {
        'int' => 'int.tryParse($raw ?? \'\') ?? 0',
        'double' => 'double.tryParse($raw ?? \'\') ?? 0.0',
        'bool' => '$raw == \'true\'',
        _ => "$raw ?? ''",
      };
      return '${p.name}: $expr';
    }).join(', ');

    return '${r.className}($args)';
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  /// Required constructor parameters become route params; `Key? key` and other
  /// optionals are skipped.
  List<_RouteParam> _inferParamsFromConstructor(Element? element) {
    final ctor = _unnamedConstructor(element);
    if (ctor == null) return [];

    const supported = {'String', 'int', 'double', 'bool'};

    return ctor.formalParameters
        .where((p) => !p.isOptional)
        .map((p) {
          final raw = p.type.element?.name ?? 'String';
          return _RouteParam(
            p.name ?? '',
            supported.contains(raw) ? raw : 'String',
          );
        })
        .where((p) => p.name.isNotEmpty)
        .toList();
  }

  bool _hasConstUnnamedConstructor(Element? element) =>
      _unnamedConstructor(element)?.isConst ?? false;

  ConstructorElement? _unnamedConstructor(Element? element) {
    if (element is! ClassElement) return null;
    final ctors = element.constructors;
    if (ctors.isEmpty) return null;
    for (final ctor in ctors) {
      final name = ctor.name;
      if (name == null || name.isEmpty || name == 'new') return ctor;
    }
    return ctors.first;
  }

  String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  /// `ProjectDetailPage` → `projectDetail`
  String _inferName(String className) {
    final stripped = className.endsWith('Page')
        ? className.substring(0, className.length - 4)
        : className;
    if (stripped.isEmpty) return stripped;
    return stripped[0].toLowerCase() + stripped.substring(1);
  }

  /// `ProjectDetailPage` → `Project Detail`
  String _inferTitle(String className) {
    final stripped = className.endsWith('Page')
        ? className.substring(0, className.length - 4)
        : className;
    return stripped.replaceAllMapped(
      RegExp(r'(?<=[a-z])[A-Z]'),
      (m) => ' ${m.group(0)}',
    );
  }

  /// `projectDetail` → `/project-detail`
  String _inferPath(String name) {
    final kebab = name.replaceAllMapped(
      RegExp(r'[A-Z]'),
      (m) => '-${m.group(0)!.toLowerCase()}',
    );
    return '/$kebab';
  }
}

// ── Internal model ────────────────────────────────────────────────────────────

class _RouteParam {
  final String name;
  final String typeName; // 'String' | 'int' | 'double' | 'bool'
  const _RouteParam(this.name, this.typeName);
}

class _Route {
  final String name;
  final String path;
  final String title;
  final String className;
  final List<_RouteParam> params;
  final String actionName;
  final bool isAuthRoute;
  final bool hasConstCtor;

  const _Route({
    required this.name,
    required this.path,
    required this.title,
    required this.className,
    required this.params,
    required this.actionName,
    required this.isAuthRoute,
    required this.hasConstCtor,
  });
}
