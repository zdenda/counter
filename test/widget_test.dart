// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:counter/main.dart';
import 'package:counter/model/app_model.dart';

void main() {
  testWidgets('Counter has a plus button', (WidgetTester tester) async {
    // Build our app and trigger a frame. MyApp expects an AppModel provider
    // above it, the same as in main().
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (context) => AppModel(),
        child: const MyApp(),
      ),
    );

    // Verify that there is a plus button.
    expect(find.byIcon(Icons.add), findsOneWidget);

    // Tap the '+' icon and trigger a frame.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    //TODO: Verify that our counter was created.
  });
}
