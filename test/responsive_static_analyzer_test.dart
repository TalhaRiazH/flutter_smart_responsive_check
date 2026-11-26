import 'package:flutter_smart_responsive_check/flutter_smart_responsive_check.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const analyzer = ResponsiveStaticAnalyzer();

  test('flags fixed width without MediaQuery nearby', () {
    const source = '''
Widget build(BuildContext context) {
  return Container(
    width: 400,
    child: const Text('hi'),
  );
}
''';
    final issues = analyzer.scanSource(source, sourceFile: 'lib/bad.dart');
    expect(issues, isNotEmpty);
    expect(issues.first.sourceLine, 3);
    expect(issues.first.message, contains('fixed width 400'));
  });

  test('skips when MediaQuery is nearby', () {
    const source = '''
Widget build(BuildContext context) {
  final w = MediaQuery.sizeOf(context).width;
  return Container(
    width: 400,
    child: Text('\$w'),
  );
}
''';
    final issues = analyzer.scanSource(source, sourceFile: 'lib/ok.dart');
    expect(issues, isEmpty);
  });

  test('skips ScreenUtil-style .w helper', () {
    const source = '''
Widget build(BuildContext context) {
  return Container(
    width: 400.w,
    child: const Text('hi'),
  );
}
''';
    final issues = analyzer.scanSource(source, sourceFile: 'lib/su.dart');
    expect(issues, isEmpty);
  });

  test('flags SizedBox and large EdgeInsets', () {
    const source = '''
Widget build(BuildContext context) {
  return Padding(
    padding: EdgeInsets.all(120),
    child: SizedBox(width: 320, height: 200),
  );
}
''';
    final issues = analyzer.scanSource(source, sourceFile: 'lib/pad.dart');
    expect(issues.length, greaterThanOrEqualTo(2));
  });

  test('flags large fontSize without textScaler', () {
    const source = '''
Text('Title', style: TextStyle(fontSize: 48));
''';
    final issues = analyzer.scanSource(source, sourceFile: 'lib/text.dart');
    expect(issues, isNotEmpty);
    expect(issues.first.kind, SmartResponsiveIssueKind.textOverflow);
  });
}
