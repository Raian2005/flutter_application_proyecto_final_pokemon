import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_proyecto_final_pokemon/main.dart';

void main() {
  testWidgets('PokedexApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const PokedexApp());
    expect(find.byType(PokedexApp), findsOneWidget);
  });
}
