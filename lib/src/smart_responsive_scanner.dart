import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'smart_responsive_config.dart';
import 'smart_responsive_issue.dart';

/// Walks the render tree and collects layout / overflow issues.
class ResponsiveTreeScanner {
  /// Creates a scanner with [config].
  const ResponsiveTreeScanner({required this.config});

  /// Scanner configuration.
  final SmartResponsiveConfig config;

  /// Scan from the current [WidgetsBinding] render tree.
  ///
  /// [routeName] is attached to every issue when provided.
  /// [screenSize] should be the logical screen size (e.g. from MediaQuery).
  List<SmartResponsiveIssue> scan({
    required Size screenSize,
    String? routeName,
  }) {
    if (!config.enabled) return const <SmartResponsiveIssue>[];

    final pipeline = RendererBinding.instance.renderViews;
    if (pipeline.isEmpty) return const <SmartResponsiveIssue>[];

    final issues = <SmartResponsiveIssue>[];
    final seen = <int>{};

    for (final view in pipeline) {
      final root = view.child;
      if (root == null) continue;
      _walk(
        root,
        issues: issues,
        seen: seen,
        screenSize: screenSize,
        routeName: routeName,
        underFlex: false,
      );
    }

    return issues;
  }

  /// Scan a specific [RenderObject] subtree (useful in tests).
  List<SmartResponsiveIssue> scanRenderObject(
    RenderObject root, {
    required Size screenSize,
    String? routeName,
  }) {
    final issues = <SmartResponsiveIssue>[];
    final seen = <int>{};
    _walk(
      root,
      issues: issues,
      seen: seen,
      screenSize: screenSize,
      routeName: routeName,
      underFlex: false,
    );
    return issues;
  }

  void _walk(
    RenderObject node, {
    required List<SmartResponsiveIssue> issues,
    required Set<int> seen,
    required Size screenSize,
    required String? routeName,
    required bool underFlex,
  }) {
    final typeName = node.runtimeType.toString();
    if (config.ignoreWidgetTypes.contains(typeName)) {
      _visitChildren(node, issues, seen, screenSize, routeName, underFlex);
      return;
    }

    final hash = identityHashCode(node);
    if (!seen.add(hash)) return;

    var childUnderFlex = underFlex;
    if (node is RenderFlex) {
      childUnderFlex = true;
      _checkFlexOverflow(node, issues, screenSize, routeName);
    }

    if (node is RenderBox && node.hasSize) {
      _checkOversized(node, issues, screenSize, routeName, underFlex);
      _checkTextOverflow(node, issues, screenSize, routeName);
    }

    _visitChildren(
      node,
      issues,
      seen,
      screenSize,
      routeName,
      childUnderFlex,
    );
  }

  void _visitChildren(
    RenderObject node,
    List<SmartResponsiveIssue> issues,
    Set<int> seen,
    Size screenSize,
    String? routeName,
    bool underFlex,
  ) {
    node.visitChildren((child) {
      _walk(
        child,
        issues: issues,
        seen: seen,
        screenSize: screenSize,
        routeName: routeName,
        underFlex: underFlex,
      );
    });
  }

  void _checkFlexOverflow(
    RenderFlex flex,
    List<SmartResponsiveIssue> issues,
    Size screenSize,
    String? routeName,
  ) {
    // RenderFlex stores overflow in debugOverflowBox / reports via
    // debugNeedsLayout; the reliable public signal in debug is
    // `debugOverflowReportEnabled` and painting errors. We approximate by
    // checking if children sizes exceed the flex constraints when laid out.
    if (!flex.hasSize) return;

    final direction = flex.direction;
    double childrenExtent = 0;
    var child = flex.firstChild;
    while (child != null) {
      final parentData = child.parentData;
      if (child.hasSize) {
        childrenExtent += direction == Axis.horizontal
            ? child.size.width
            : child.size.height;
      }
      if (parentData is FlexParentData) {
        child = parentData.nextSibling;
      } else {
        break;
      }
    }

    final available = direction == Axis.horizontal
        ? flex.size.width
        : flex.size.height;

    if (childrenExtent > available + 0.5) {
      final overflow = childrenExtent - available;
      final loc = _sourceLocation(flex);
      issues.add(
        SmartResponsiveIssue(
          kind: SmartResponsiveIssueKind.overflow,
          message:
              'RenderFlex overflowed by ${overflow.toStringAsFixed(1)}px '
              '(${direction.name})',
          widgetType: flex.runtimeType.toString(),
          routeName: routeName,
          width: flex.size.width,
          height: flex.size.height,
          screenWidth: screenSize.width,
          screenHeight: screenSize.height,
          sourceFile: loc.$1,
          sourceLine: loc.$2,
          hint: 'Wrap children in Flexible/Expanded or use LayoutBuilder.',
          renderObjectHash: identityHashCode(flex),
        ),
      );
    }
  }

  void _checkOversized(
    RenderBox box,
    List<SmartResponsiveIssue> issues,
    Size screenSize,
    String? routeName,
    bool underFlex,
  ) {
    if (underFlex) return;
    if (screenSize.width <= 0) return;

    final maxAllowed = screenSize.width * config.maxWidthRatio;
    if (box.size.width <= maxAllowed) return;

    // Skip root-ish objects that naturally fill the screen.
    final type = box.runtimeType.toString();
    if (_isLikelyFullBleed(type)) return;

    // Prefer objects that look like fixed-size constraints (tight width).
    final constraints = box.constraints;
    final looksFixed = constraints.hasTightWidth ||
        (constraints.maxWidth.isFinite &&
            constraints.minWidth == constraints.maxWidth &&
            constraints.maxWidth > maxAllowed);

    if (!looksFixed && box.size.width < screenSize.width * 1.01) {
      // Soft pass: only flag clearly constrained oversized boxes.
      return;
    }

    final loc = _sourceLocation(box);
    issues.add(
      SmartResponsiveIssue(
        kind: SmartResponsiveIssueKind.oversized,
        message:
            'Widget width ${box.size.width.toStringAsFixed(0)} exceeds '
            '${(config.maxWidthRatio * 100).toStringAsFixed(0)}% of screen '
            '(${screenSize.width.toStringAsFixed(0)})',
        widgetType: type,
        routeName: routeName,
        width: box.size.width,
        height: box.size.height,
        screenWidth: screenSize.width,
        screenHeight: screenSize.height,
        sourceFile: loc.$1,
        sourceLine: loc.$2,
        hint:
            'Use MediaQuery, LayoutBuilder, or Flexible instead of a fixed width.',
        renderObjectHash: identityHashCode(box),
      ),
    );
  }

  void _checkTextOverflow(
    RenderBox box,
    List<SmartResponsiveIssue> issues,
    Size screenSize,
    String? routeName,
  ) {
    if (box is! RenderParagraph) return;
    if (!box.hasSize) return;

    // If the text would like more width than available, flag it.
    final maxIntrinsic = box.getMaxIntrinsicWidth(double.infinity);
    if (maxIntrinsic > box.size.width + 1.0 &&
        box.overflow == TextOverflow.clip) {
      final loc = _sourceLocation(box);
      issues.add(
        SmartResponsiveIssue(
          kind: SmartResponsiveIssueKind.textOverflow,
          message:
              'Text may overflow '
              '(intrinsic ${maxIntrinsic.toStringAsFixed(0)} > '
              'box ${box.size.width.toStringAsFixed(0)})',
          widgetType: 'RenderParagraph',
          routeName: routeName,
          width: box.size.width,
          height: box.size.height,
          screenWidth: screenSize.width,
          screenHeight: screenSize.height,
          sourceFile: loc.$1,
          sourceLine: loc.$2,
          hint: 'Allow softWrap, use FittedBox, or constrain with Expanded.',
          renderObjectHash: identityHashCode(box),
        ),
      );
    }
  }

  bool _isLikelyFullBleed(String type) {
    const skip = <String>{
      'RenderView',
      'RenderColoredBox',
      'RenderCustomMultiChildLayoutBox',
      'RenderSemanticsAnnotations',
      'RenderAbsorbPointer',
      'RenderIgnorePointer',
      'RenderPointerListener',
      'RenderMouseRegion',
      'RenderExcludeSemantics',
      'RenderTapRegionSurface',
      'RenderFocus',
      'RenderAnnotatedRegion',
      'RenderPadding',
      'RenderConstrainedBox',
      'RenderPositionedBox',
      'RenderStack',
      'RenderIndexedStack',
      'RenderPhysicalModel',
      'RenderPhysicalShape',
      'RenderDecoratedBox',
      'RenderClipRect',
      'RenderClipRRect',
      'RenderClipPath',
      'RenderOffstage',
      'RenderOpacity',
      'RenderAnimatedOpacity',
      'RenderRepaintBoundary',
      'RenderLeaderLayer',
      'RenderFollowerLayer',
      'RenderTransform',
      'RenderFittedBox',
      'RenderFractionallySizedOverflowBox',
      'RenderConstraintsTransformBox',
      'RenderProxyBox',
      'RenderObjectWithChildMixin',
      '_RenderTheater',
      '_RenderInkFeatures',
      'RenderCustomPaint',
      'RenderErrorBox',
    };
    return skip.contains(type) || type.startsWith('_');
  }

  /// Best-effort file:line from debugCreator / widget inspector.
  (String?, int?) _sourceLocation(RenderObject node) {
    if (!kDebugMode) return (null, null);
    try {
      final creator = node.debugCreator;
      if (creator == null) return (null, null);
      // Element.debugGetCreatorChain / toStringDeep often embeds widget names;
      // InspectorSerializationDelegate is heavier. Use debugCreator string.
      final text = creator.toString();
      // Pattern like: file:///.../foo.dart:42:10 or package:...
      final match = RegExp(
        r'((?:package:|file:|lib/)[^\s:]+\.dart)(?:[:\s]+(\d+))?',
      ).firstMatch(text);
      if (match != null) {
        return (match.group(1), int.tryParse(match.group(2) ?? ''));
      }
      return (text.length > 80 ? '${text.substring(0, 80)}…' : text, null);
    } catch (_) {
      return (null, null);
    }
  }
}
