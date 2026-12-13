
import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_rc/main.dart';

void main() {
  testWidgets('JANGKREK RC app starts', (WidgetTester tester) async {
    await tester.pumpWidget(const NexusRCApp());

    expect(find.text('JANGKREK RC'), findsOneWidget);
    expect(find.text('RACING CONTROL SYSTEM'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Control'), findsOneWidget);
    expect(find.text('Monitor'), findsOneWidget);
  });
}
