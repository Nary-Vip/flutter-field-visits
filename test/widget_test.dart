import 'package:field_visits/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('opens to an empty visits screen', (tester) async {
    await tester.pumpWidget(const FieldVisitsApp());

    expect(find.text("Today's visits"), findsOneWidget);
    expect(find.text('No visits yet'), findsOneWidget);
  });
}
