import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/app/app.dart';

void main() {
  testWidgets('renders Turkish placeholder home screen by default', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: YolGozApp()));
    await tester.pumpAndSettle();

    expect(find.text('YolGöz'), findsOneWidget);
    expect(find.text('Çukur & Tümsek Haritası'), findsOneWidget);
    expect(find.text('TR'), findsOneWidget);
  });

  testWidgets('switches language between Turkish and English', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: YolGozApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();

    expect(find.text('Pothole & Bump Map'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();

    expect(find.text('Çukur & Tümsek Haritası'), findsOneWidget);
    expect(find.text('TR'), findsOneWidget);
  });
}
