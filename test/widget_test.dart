import 'package:flutter_test/flutter_test.dart';
import 'package:gastofacil/main.dart';

void main() {
  testWidgets('La aplicación SplitPay inicia correctamente', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SplitPayApp());

    expect(find.byType(SplitPayApp), findsOneWidget);
  });
}
