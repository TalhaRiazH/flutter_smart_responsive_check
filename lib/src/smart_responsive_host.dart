import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'smart_responsive_config.dart';
import 'smart_responsive_highlight.dart';
import 'smart_responsive_issue.dart';
import 'smart_responsive_scanner.dart';

/// Wraps the app and shows a debug FAB + issue panel for responsive problems.
///
/// ```dart
/// MaterialApp(
///   builder: SmartResponsiveHost.materialBuilder(
///     config: const SmartResponsiveConfig(enabled: true),
///   ),
///   home: const HomeScreen(),
/// );
/// ```
class SmartResponsiveHost extends StatefulWidget {
  /// Creates a host around [child].
  const SmartResponsiveHost({
    super.key,
    required this.child,
    this.config = const SmartResponsiveConfig(),
  });

  /// Subtree to wrap (typically the navigator from [MaterialApp.builder]).
  final Widget child;

  /// Scanner / overlay configuration.
  final SmartResponsiveConfig config;

  /// Convenience [MaterialApp.builder] / [CupertinoApp.builder] adapter.
  static TransitionBuilder materialBuilder({
    SmartResponsiveConfig config = const SmartResponsiveConfig(),
    TransitionBuilder? builder,
  }) {
    return (context, child) {
      final wrapped = builder?.call(context, child) ?? child ?? const SizedBox.shrink();
      if (!config.enabled) return wrapped;
      return SmartResponsiveHost(config: config, child: wrapped);
    };
  }

  @override
  State<SmartResponsiveHost> createState() => _SmartResponsiveHostState();
}

class _SmartResponsiveHostState extends State<SmartResponsiveHost> {
  late final ResponsiveTreeScanner _scanner =
      ResponsiveTreeScanner(config: widget.config);

  List<SmartResponsiveIssue> _issues = const [];
  SmartResponsiveIssue? _highlighted;
  Rect? _highlightRect;
  Timer? _timer;
  bool _panelOpen = false;

  @override
  void initState() {
    super.initState();
    if (widget.config.enabled) {
      _timer = Timer.periodic(widget.config.scanInterval, (_) => _scheduleScan());
      WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleScan());
    }
  }

  @override
  void didUpdateWidget(covariant SmartResponsiveHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config.scanInterval != widget.config.scanInterval ||
        oldWidget.config.enabled != widget.config.enabled) {
      _timer?.cancel();
      if (widget.config.enabled) {
        _timer =
            Timer.periodic(widget.config.scanInterval, (_) => _scheduleScan());
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _scheduleScan() {
    if (!mounted || !widget.config.enabled) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _runScan();
    });
  }

  void _runScan() {
    final mq = MediaQuery.maybeOf(context);
    final screenSize = mq?.size ??
        View.of(context).physicalSize /
            View.of(context).devicePixelRatio;

    String? routeName;
    final route = ModalRoute.of(context);
    routeName = route?.settings.name;

    final found = _scanner.scan(
      screenSize: screenSize,
      routeName: routeName,
    );

    if (!_listEquals(found, _issues)) {
      setState(() => _issues = found);
    }
  }

  bool _listEquals(List<SmartResponsiveIssue> a, List<SmartResponsiveIssue> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _onIssueTap(SmartResponsiveIssue issue) {
    Rect? rect;
    if (issue.renderObjectHash != null) {
      rect = _findRectByHash(issue.renderObjectHash!);
    }
    setState(() {
      _highlighted = issue;
      _highlightRect = rect;
      _panelOpen = false;
    });
  }

  Rect? _findRectByHash(int hash) {
    final views = RendererBinding.instance.renderViews;
    for (final view in views) {
      final root = view.child;
      if (root == null) continue;
      Rect? found;
      void visit(RenderObject node) {
        if (found != null) return;
        if (identityHashCode(node) == hash && node is RenderBox && node.hasSize) {
          final offset = node.localToGlobal(Offset.zero);
          found = offset & node.size;
          return;
        }
        node.visitChildren(visit);
      }

      visit(root);
      if (found != null) return found;
    }
    return null;
  }

  Future<void> _openPanel() async {
    setState(() => _panelOpen = true);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.45,
            minChildSize: 0.25,
            maxChildSize: 0.85,
            builder: (context, controller) {
              if (_issues.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text('No responsive issues detected on this screen.'),
                  ),
                );
              }
              return ListView.separated(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: _issues.length + 1,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${_issues.length} issue${_issues.length == 1 ? '' : 's'}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    );
                  }
                  final issue = _issues[index - 1];
                  return ListTile(
                    dense: true,
                    leading: Icon(_iconFor(issue.kind), color: _colorFor(issue.kind)),
                    title: Text(issue.message),
                    subtitle: Text(
                      [
                        if (issue.routeName != null && issue.routeName!.isNotEmpty)
                          issue.routeName!,
                        if (issue.widgetType != null) issue.widgetType!,
                        if (issue.sourceFile != null) issue.locationLabel,
                        if (issue.hint != null) issue.hint!,
                      ].join(' · '),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _onIssueTap(issue);
                    },
                  );
                },
              );
            },
          ),
        );
      },
    );
    if (mounted) setState(() => _panelOpen = false);
  }

  IconData _iconFor(SmartResponsiveIssueKind kind) {
    switch (kind) {
      case SmartResponsiveIssueKind.overflow:
        return Icons.warning_amber_rounded;
      case SmartResponsiveIssueKind.oversized:
        return Icons.photo_size_select_large;
      case SmartResponsiveIssueKind.fixedSize:
        return Icons.straighten;
      case SmartResponsiveIssueKind.textOverflow:
        return Icons.text_fields;
    }
  }

  Color _colorFor(SmartResponsiveIssueKind kind) {
    switch (kind) {
      case SmartResponsiveIssueKind.overflow:
        return const Color(0xFFE53935);
      case SmartResponsiveIssueKind.oversized:
        return const Color(0xFFFB8C00);
      case SmartResponsiveIssueKind.fixedSize:
        return const Color(0xFF1E88E5);
      case SmartResponsiveIssueKind.textOverflow:
        return const Color(0xFF8E24AA);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.config.enabled) return widget.child;

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_highlightRect != null)
          Positioned.fill(
            child: SmartResponsiveHighlight(rect: _highlightRect!),
          ),
        if (widget.config.showFab)
          Positioned(
            right: 16,
            bottom: 16,
            child: SafeArea(
              child: FloatingActionButton.extended(
                heroTag: 'smart_responsive_fab',
                backgroundColor: _issues.isEmpty
                    ? const Color(0xFF43A047)
                    : const Color(0xFFE53935),
                onPressed: _panelOpen ? null : _openPanel,
                icon: Icon(
                  _issues.isEmpty ? Icons.check : Icons.rule,
                  color: Colors.white,
                ),
                label: Text(
                  _issues.isEmpty ? 'OK' : '${_issues.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        if (_highlighted != null && _highlightRect != null)
          Positioned(
            left: 16,
            right: 16,
            top: MediaQuery.paddingOf(context).top + 8,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(8),
              color: Theme.of(context).colorScheme.surface,
              child: ListTile(
                dense: true,
                title: Text(
                  _highlighted!.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    _highlighted = null;
                    _highlightRect = null;
                  }),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
