import 'package:flutter_test/flutter_test.dart';
import 'package:ghost_ai/main.dart';

void main() {
  testWidgets('Ghost AI home screen loads', (WidgetTester tester) async {
    await tester.pumpWidget(const GhostAIApp());

    expect(find.text('GHOST AI'), findsOneWidget);
    expect(find.text('જય શ્રી કૃષ્ણ'), findsOneWidget);
    expect(find.text('Soft & Gentle • Avatar 10'), findsOneWidget);
  });
}
