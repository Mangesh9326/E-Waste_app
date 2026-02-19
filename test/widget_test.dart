import 'package:flutter_test/flutter_test.dart';
import 'package:ewaste_app/main.dart';

void main() {
  testWidgets('App loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(EWasteApp());

    expect(find.text("Login"), findsOneWidget);
  });
}