import 'package:flutter_test/flutter_test.dart';
import 'package:swasthyasetu/main.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const SwasthyaSetuApp());
    expect(find.byType(SwasthyaSetuApp), findsOneWidget);
  });
}
