## 0.1.2

* Migrate UI imports to `material_ui` and keep filesystem scanning behind conditional imports for broader platform support.
* Use `scanDirectoryPath` for the static CLI / analyzer filesystem API.

## 0.1.1

* README polish.

## 0.1.0

* Initial release: `SmartResponsiveHost` debug overlay (FAB + issue panel + highlight).
* Render-tree scanner for flex overflow, oversized boxes, and text overflow hints.
* `ResponsiveStaticAnalyzer` + `bin/responsive_check.dart` CLI for fixed-size source smells.
* Example app with intentional good/bad screens; unit and widget tests.
