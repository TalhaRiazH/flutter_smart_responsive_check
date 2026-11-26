/// Kind of responsive / layout issue detected at runtime or by the static
/// analyzer.
enum SmartResponsiveIssueKind {
  /// A flex reported an overflow.
  overflow,

  /// A render object is wider than the allowed screen ratio.
  oversized,

  /// Static hint: fixed width / height / padding without MediaQuery nearby.
  fixedSize,

  /// Text that likely overflows or uses a large fixed font size.
  textOverflow,
}

/// A single finding from the runtime scanner or static analyzer.
class SmartResponsiveIssue {
  /// Creates an issue report.
  const SmartResponsiveIssue({
    required this.kind,
    required this.message,
    this.widgetType,
    this.routeName,
    this.width,
    this.height,
    this.screenWidth,
    this.screenHeight,
    this.sourceFile,
    this.sourceLine,
    this.hint,
    this.renderObjectHash,
  });

  /// Classification of the issue.
  final SmartResponsiveIssueKind kind;

  /// Human-readable description.
  final String message;

  /// Runtime widget / render-object type name when known.
  final String? widgetType;

  /// Current route settings name when known.
  final String? routeName;

  /// Width of the offending render object (runtime).
  final double? width;

  /// Height of the offending render object (runtime).
  final double? height;

  /// Screen width at scan time (runtime).
  final double? screenWidth;

  /// Screen height at scan time (runtime).
  final double? screenHeight;

  /// Source file path when available (static or debugCreator).
  final String? sourceFile;

  /// 1-based line number when available.
  final int? sourceLine;

  /// Optional fix hint.
  final String? hint;

  /// Identity of the render object for highlight targeting (runtime).
  final int? renderObjectHash;

  /// Short location string for lists / CLI.
  String get locationLabel {
    if (sourceFile != null && sourceLine != null) {
      return '$sourceFile:$sourceLine';
    }
    if (sourceFile != null) return sourceFile!;
    if (routeName != null && routeName!.isNotEmpty) return routeName!;
    return widgetType ?? 'unknown';
  }

  @override
  String toString() {
    final loc = locationLabel;
    final extra = hint == null ? '' : ' — $hint';
    return '$loc — $message$extra';
  }

  @override
  bool operator ==(Object other) {
    return other is SmartResponsiveIssue &&
        other.kind == kind &&
        other.message == message &&
        other.widgetType == widgetType &&
        other.routeName == routeName &&
        other.sourceFile == sourceFile &&
        other.sourceLine == sourceLine &&
        other.renderObjectHash == renderObjectHash;
  }

  @override
  int get hashCode => Object.hash(
        kind,
        message,
        widgetType,
        routeName,
        sourceFile,
        sourceLine,
        renderObjectHash,
      );
}
