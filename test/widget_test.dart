import 'package:flutter_test/flutter_test.dart';
import 'package:hard_alarm/main.dart';

void main() {
  testWidgets('Hard Alarm home screen renders', (WidgetTester tester) async {
    await tester.pumpWidget(const HardAlarmApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('HARD ALARM'), findsOneWidget);
    expect(find.text('ADD ALARM'), findsOneWidget);
  });
}
