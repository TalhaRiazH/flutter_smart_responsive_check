# flutter_smart_responsive_check

Find missed responsive layout — on the live screen and in source.

Runtime overlay walks the render tree for overflows and oversized fixed children. Static CLI flags `width: 400`-style literals without nearby `MediaQuery` / `LayoutBuilder`. Together you get **screen + file:line**.

**Step 1 — Add the package**

```bash
flutter pub add flutter_smart_responsive_check
```

(Or path / git dependency until published.)

**Step 2 — Turn it on in `main.dart`**

```dart
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_smart_responsive_check/flutter_smart_responsive_check.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      builder: SmartResponsiveHost.materialBuilder(
        config: SmartResponsiveConfig(
          enabled: kDebugMode,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
```

That completes setup. In debug, a FAB lists issues; tap one to highlight it on screen. When `enabled` is false (typical release), the host is a no-op.

## What more can be done

### Static scan (CI / terminal)

```bash
dart run flutter_smart_responsive_check
# or a path:
dart run flutter_smart_responsive_check lib/
```

Prints lines like:

```text
lib/screens/home.dart:42 — fixed width 400 without MediaQuery/LayoutBuilder nearby
```

Exits `1` if issues are found (CI-friendly).

Programmatic API (pure Dart — safe for CI / `dart run`):

```dart
import 'package:flutter_smart_responsive_check/static.dart';

final issues = const ResponsiveStaticAnalyzer()
    .scanDirectoryPath('lib');
```

### Configure the overlay

```dart
SmartResponsiveConfig(
  enabled: kDebugMode,
  maxWidthRatio: 0.95,
  scanInterval: Duration(milliseconds: 800),
  showFab: true,
  ignoreWidgetTypes: {'MyCustomBox'},
)
```

## What it detects

| Kind | Runtime overlay | Static scanner |
| --- | --- | --- |
| Overflow / clipped content | Yes | No |
| Widget wider than screen (minus ratio) | Yes | No |
| Fixed `width` / `height` / `SizedBox` / `EdgeInsets` without nearby MediaQuery / LayoutBuilder / `.w` helpers | Hint only | Yes (file + line) |
| Route / screen name | Yes (`ModalRoute` name) | Approx via file path |

**Honesty:** runtime finds layout *symptoms*; static finds source *smells*. Neither auto-fixes code. Use both for “this screen broke” + “this line is rigid.”

## Example

See `example/` — bad fixed-width / overflow screens and good MediaQuery / LayoutBuilder screens.

## Author

Talha Riaz  
[https://www.linkedin.com/in/talha-riaz-7a21a8219/](https://www.linkedin.com/in/talha-riaz-7a21a8219/)

## License

MIT
