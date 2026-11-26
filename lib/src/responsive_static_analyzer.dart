import 'dart:io';

import 'smart_responsive_issue.dart';

/// Scans Dart source for fixed sizes without nearby responsive APIs.
class ResponsiveStaticAnalyzer {
  /// Creates an analyzer.
  ///
  /// [minSize] is the smallest literal width/height/padding considered "fixed".
  /// [minFontSize] is the smallest fontSize literal flagged.
  const ResponsiveStaticAnalyzer({
    this.minSize = 100,
    this.minFontSize = 20,
    this.nearbyWindow = 12,
  });

  /// Minimum width/height/padding literal to flag.
  final int minSize;

  /// Minimum fontSize literal to flag.
  final int minFontSize;

  /// Lines above/below a match searched for MediaQuery / LayoutBuilder / helpers.
  final int nearbyWindow;

  static final _responsiveNearby = RegExp(
    r'MediaQuery|LayoutBuilder|FractionallySizedBox|\.w\b|\.h\b|\.sp\b|'
    r'ScreenUtil|ResponsiveBuilder|OrientationBuilder|constraints\.|maxWidth|'
    r'maxHeight|textScaler|textScaleFactor',
  );

  /// Scan all `*.dart` files under [directory] recursively.
  List<SmartResponsiveIssue> scanDirectory(Directory directory) {
    if (!directory.existsSync()) return const [];

    final issues = <SmartResponsiveIssue>[];
    for (final entity in directory.listSync(recursive: true)) {
      if (entity is! File) continue;
      if (!entity.path.endsWith('.dart')) continue;
      // Skip generated / tooling noise.
      if (entity.path.contains('.dart_tool/') ||
          entity.path.endsWith('.g.dart') ||
          entity.path.endsWith('.freezed.dart')) {
        continue;
      }
      issues.addAll(scanFile(entity));
    }
    return issues;
  }

  /// Scan a single Dart [file].
  List<SmartResponsiveIssue> scanFile(File file) {
    final content = file.readAsStringSync();
    return scanSource(content, sourceFile: _displayPath(file.path));
  }

  /// Scan [source] text (useful in unit tests).
  List<SmartResponsiveIssue> scanSource(
    String source, {
    String? sourceFile,
  }) {
    final lines = source.split('\n');
    final issues = <SmartResponsiveIssue>[];

    final patterns = <_Pattern>[
      _Pattern(
        RegExp(r'width\s*:\s*(\d{3,})'),
        'fixed width',
        SmartResponsiveIssueKind.fixedSize,
        min: minSize,
      ),
      _Pattern(
        RegExp(r'height\s*:\s*(\d{3,})'),
        'fixed height',
        SmartResponsiveIssueKind.fixedSize,
        min: minSize,
      ),
      _Pattern(
        RegExp(r'SizedBox\s*\(\s*width\s*:\s*(\d{3,})'),
        'SizedBox fixed width',
        SmartResponsiveIssueKind.fixedSize,
        min: minSize,
      ),
      _Pattern(
        RegExp(r'SizedBox\s*\(\s*height\s*:\s*(\d{3,})'),
        'SizedBox fixed height',
        SmartResponsiveIssueKind.fixedSize,
        min: minSize,
      ),
      _Pattern(
        RegExp(
          r'EdgeInsets\.(?:all|only|symmetric)\s*\([^;]*?(\d{3,})',
        ),
        'large EdgeInsets',
        SmartResponsiveIssueKind.fixedSize,
        min: minSize,
      ),
      _Pattern(
        RegExp(r'fontSize\s*:\s*(\d{2,})'),
        'fixed fontSize',
        SmartResponsiveIssueKind.textOverflow,
        min: minFontSize,
      ),
    ];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final trimmed = line.trimLeft();
      if (trimmed.startsWith('//') || trimmed.startsWith('*')) continue;

      for (final pattern in patterns) {
        for (final match in pattern.regex.allMatches(line)) {
          final value = int.tryParse(match.group(1) ?? '');
          if (value == null || value < pattern.min) continue;

          if (_hasResponsiveNearby(lines, i)) continue;

          issues.add(
            SmartResponsiveIssue(
              kind: pattern.kind,
              message: '${pattern.label} $value without MediaQuery/LayoutBuilder nearby',
              sourceFile: sourceFile,
              sourceLine: i + 1,
              hint:
                  'Prefer MediaQuery.of(context).size, LayoutBuilder, or '
                  'responsive helpers (.w / .h / .sp).',
            ),
          );
        }
      }
    }

    return issues;
  }

  bool _hasResponsiveNearby(List<String> lines, int index) {
    final start = (index - nearbyWindow).clamp(0, lines.length);
    final end = (index + nearbyWindow + 1).clamp(0, lines.length);
    final window = lines.sublist(start, end).join('\n');
    return _responsiveNearby.hasMatch(window);
  }

  String _displayPath(String path) {
    final normalized = path.replaceAll('\\', '/');
    final libIdx = normalized.lastIndexOf('/lib/');
    if (libIdx >= 0) return normalized.substring(libIdx + 1);
    return normalized;
  }
}

class _Pattern {
  const _Pattern(this.regex, this.label, this.kind, {required this.min});

  final RegExp regex;
  final String label;
  final SmartResponsiveIssueKind kind;
  final int min;
}
