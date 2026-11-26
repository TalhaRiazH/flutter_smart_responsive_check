import 'package:flutter/foundation.dart';

/// Configuration for [SmartResponsiveHost] and the render-tree scanner.
@immutable
class SmartResponsiveConfig {
  /// Creates a responsive-check configuration.
  const SmartResponsiveConfig({
    this.enabled = kDebugMode,
    this.maxWidthRatio = 0.95,
    this.scanInterval = const Duration(milliseconds: 800),
    this.showFab = true,
    this.ignoreWidgetTypes = const <String>{},
    this.minFixedSize = 100,
  });

  /// When `false`, the host is a no-op passthrough (zero cost).
  ///
  /// Defaults to [kDebugMode] so release builds stay clean unless you
  /// explicitly enable the overlay.
  final bool enabled;

  /// Flag a child when its width exceeds this fraction of the screen width
  /// and it is not under a flex / expanded parent.
  final double maxWidthRatio;

  /// How often the render tree is re-scanned while the overlay is active.
  final Duration scanInterval;

  /// Whether to show the floating action button that opens the issue panel.
  final bool showFab;

  /// Widget type names skipped during scanning (e.g. `'RenderPointerListener'`).
  final Set<String> ignoreWidgetTypes;

  /// Minimum literal size (logical px) the static scanner treats as "fixed".
  final double minFixedSize;
}
