import 'package:flutter_smart_responsive_check/flutter_smart_responsive_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('host is passthrough when disabled', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: SmartResponsiveHost.materialBuilder(
          config: const SmartResponsiveConfig(enabled: false),
        ),
        home: const Scaffold(body: Text('hello')),
      ),
    );

    expect(find.text('hello'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('host shows FAB when enabled', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: SmartResponsiveHost.materialBuilder(
          config: const SmartResponsiveConfig(
            enabled: true,
            showFab: true,
            scanInterval: Duration(days: 1),
          ),
        ),
        home: const Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              height: 80,
              child: ColoredBox(color: Colors.orange),
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('scanner reports overflow on tight flex', (tester) async {
    late Size screenSize;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            screenSize = MediaQuery.sizeOf(context);
            return const Scaffold(
              body: SizedBox(
                width: 100,
                child: Row(
                  children: [
                    SizedBox(width: 80, child: Text('AAAA')),
                    SizedBox(width: 80, child: Text('BBBB')),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pump();
    // Intentional overflow — consume the framework exception.
    final exception = tester.takeException();
    expect(exception, isNotNull);

    final scanner = const ResponsiveTreeScanner(
      config: SmartResponsiveConfig(enabled: true),
    );

    final element = tester.element(find.byType(Scaffold));
    final renderObject = element.renderObject!;
    final issues = scanner.scanRenderObject(
      renderObject,
      screenSize: screenSize,
      routeName: '/',
    );

    expect(
      issues.any((i) => i.kind == SmartResponsiveIssueKind.overflow),
      isTrue,
      reason: 'Expected overflow issue, got: $issues',
    );
  });
}
