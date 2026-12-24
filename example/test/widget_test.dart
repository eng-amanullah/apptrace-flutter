import 'package:apptrace_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders demo home screen', (tester) async {
    await tester.pumpWidget(const AppTraceExampleApp());
    expect(find.text('AppTrace Example Host App'), findsOneWidget);
    expect(find.text('Open Inspector Hub'), findsOneWidget);
  });
}
