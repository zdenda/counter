import 'package:counter/main.dart';
import 'package:counter/model/app_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Starts the whole app on top of [model] and waits until it is idle.
///
/// The provider is typed as [AppModel] on purpose: that is the type the pages
/// look up, whatever subclass [model] is.
Future<void> pumpApp(WidgetTester tester, AppModel model) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<AppModel>.value(
      value: model,
      child: const MyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// The card of the counter called [name] in the list on the home page.
Finder counterCard(String name) => find.widgetWithText(Card, name);

/// The button labelled [label] inside the dialog that is open.
///
/// The app's own dialog buttons show their text in upper case.
Finder dialogButton(String label) => find.descendant(
      of: find.byType(Dialog),
      matching: find.widgetWithText(TextButton, label),
    );
