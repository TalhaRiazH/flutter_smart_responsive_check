import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_smart_responsive_check_example/main.dart';

void main() {
  testWidgets('example app loads home', (tester) async {
    await tester.pumpWidget(const ResponsiveCheckExampleApp());
    await tester.pump();
    expect(find.text('Responsive Check'), findsOneWidget);
  });
}
