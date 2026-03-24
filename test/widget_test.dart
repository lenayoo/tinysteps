import 'package:flutter_test/flutter_test.dart';

import 'package:tinysteps/main.dart';

void main() {
  testWidgets('tiny steps flow moves from intro to ready screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TinyStepsApp());

    expect(find.text('tiny'), findsOneWidget);
    expect(find.text('steps'), findsOneWidget);

    await tester.tap(find.text('tap the circle'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('All you need\nis tiny baby step!'), findsOneWidget);
    expect(find.text('Ready?'), findsOneWidget);
  });
}
