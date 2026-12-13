import 'package:counter/utils/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MyTextButton', () {
    testWidgets('shows its text in upper case', (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: MyTextButton(text: 'Remove', onPressed: () {})),
      );

      expect(find.text('REMOVE'), findsOneWidget);
      expect(find.text('Remove'), findsNothing);
    });

    testWidgets('calls onPressed when it is tapped', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(home: MyTextButton(text: 'ok', onPressed: () => taps++)),
      );

      await tester.tap(find.text('OK'));

      expect(taps, 1);
    });

    testWidgets('is disabled without onPressed', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: MyTextButton(text: 'ok', onPressed: null)),
      );

      final button = tester.widget<TextButton>(find.byType(TextButton));
      expect(button.enabled, isFalse);
    });
  });
}
