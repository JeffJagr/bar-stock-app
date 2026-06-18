import 'dart:io';

void main() {
  final violations = <String>[];
  final libDir = Directory('lib');

  if (!libDir.existsSync()) {
    stderr.writeln('architecture_guard: missing lib/ directory.');
    exitCode = 1;
    return;
  }

  for (final entity in libDir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    final path = entity.path.replaceAll('\\', '/');
    final imports = _readImports(entity);
    if (path.contains('/features/')) {
      _checkFeatureImports(path, imports, violations);
    } else if (path.contains('/shared/')) {
      _checkSharedImports(path, imports, violations);
    }
  }

  if (violations.isNotEmpty) {
    stderr.writeln('Architecture guard violations:');
    for (final violation in violations) {
      stderr.writeln(' - $violation');
    }
    exitCode = 1;
    return;
  }

  stdout.writeln('Architecture guard: OK');
}

List<String> _readImports(File file) {
  final importPattern =
      RegExp("^\\s*(import|export)\\s+['\\\"]([^'\\\"]+)['\\\"]");
  final imports = <String>[];
  for (final line in file.readAsLinesSync()) {
    final match = importPattern.firstMatch(line);
    if (match != null) {
      imports.add(match.group(2) ?? '');
    }
  }
  return imports.where((value) => value.isNotEmpty).toList();
}

void _checkFeatureImports(
  String path,
  List<String> imports,
  List<String> violations,
) {
  final featureName = _featureName(path);
  for (final import in imports) {
    if (import.startsWith('package:smart_bar_app/features/')) {
      final importFeature = _featureName(import);
      if (importFeature != null && importFeature != featureName) {
        violations.add(
          '$path -> $import (cross-feature import not allowed)',
        );
      }
    }
    if (_isDisallowedFeatureImport(import)) {
      violations.add('$path -> $import (layer violation)');
    }
  }
}

void _checkSharedImports(
  String path,
  List<String> imports,
  List<String> violations,
) {
  for (final import in imports) {
    if (import.startsWith('package:smart_bar_app/features/')) {
      violations.add('$path -> $import (shared must not depend on features)');
    }
    if (import.startsWith('package:smart_bar_app/ui/') ||
        import.startsWith('package:smart_bar_app/core/')) {
      violations.add('$path -> $import (shared must not depend on legacy layers)');
    }
  }
}

bool _isDisallowedFeatureImport(String import) {
  return import.startsWith('package:smart_bar_app/ui/') ||
      import.startsWith('package:smart_bar_app/core/') ||
      import.startsWith('package:smart_bar_app/data/');
  // TODO: Restrict direct Firebase imports in features once repositories cover all access.
}

String? _featureName(String path) {
  final parts = path.split('/');
  final index = parts.indexOf('features');
  if (index == -1 || index + 1 >= parts.length) {
    return null;
  }
  return parts[index + 1];
}
