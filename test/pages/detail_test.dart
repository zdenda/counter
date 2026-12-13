import 'package:counter/model/objects/event.dart';
import 'package:counter/pages/detail/detail.dart';
import 'package:counter/utils/first_day_of_week.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_app_model.dart';
import '../support/pump_app.dart';

void main() {
  late FakeAppModel model;

  // Both events are from earlier years, so the list shows them as a date
  // without the time, whatever day the test runs on.
  final older = DateTime(2020, 5, 17, 10, 30);
  final newer = DateTime(2021, 3, 2, 8, 0);

  setUp(() => model = FakeAppModel());

  /// Starts the app with one counter called Coffee that has two events, and
  /// opens its detail page. Returns the id of the counter.
  Future<int> openCoffee(WidgetTester tester, {bool withEvents = true}) async {
    final id = model.seed('Coffee', events: [
      if (withEvents) Event(null, older, 'first one'),
      if (withEvents) Event(null, newer, null),
    ]);
    await pumpApp(tester, model);
    await tester.tap(find.text('Coffee'));
    await tester.pumpAndSettle();
    return id;
  }

  /// The list row of the event that shows [text], for example its note.
  Finder eventTile(String text) => find.widgetWithText(ListTile, text);

  /// The title of the event from [date], written as the list shows it.
  Finder tileTitle(String date) => find.textContaining(date);

  group('detail page', () {
    testWidgets('shows the name of the counter and how many events it has',
        (tester) async {
      await openCoffee(tester);

      expect(find.widgetWithText(AppBar, 'Coffee'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(2));
    });

    testWidgets('lists the events newest first', (tester) async {
      await openCoffee(tester);

      final newerY = tester.getTopLeft(tileTitle('Mar 2, 2021')).dy;
      final olderY = tester.getTopLeft(tileTitle('May 17, 2020')).dy;
      expect(newerY, lessThan(olderY));
    });

    testWidgets('shows how long ago an event was, and its note',
        (tester) async {
      await openCoffee(tester);

      expect(find.textContaining('May 17, 2020 • '), findsOneWidget);
      expect(find.textContaining(' ago'), findsNWidgets(2));
      expect(find.text('first one'), findsOneWidget);
    });

    testWidgets('shows no list and no number for a counter without events',
        (tester) async {
      await openCoffee(tester, withEvents: false);

      expect(find.widgetWithText(AppBar, 'Coffee'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
      expect(find.text('0'), findsNothing);
    });

    testWidgets('adds an event when the +1 button is tapped', (tester) async {
      final id = await openCoffee(tester);

      await tester.tap(find.byIcon(Icons.plus_one));
      await tester.pumpAndSettle();

      expect(find.text('3'), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(3));
      expect(model.eventsOf(id), hasLength(3));
    });

    testWidgets('adds the first event of an empty counter', (tester) async {
      final id = await openCoffee(tester, withEvents: false);

      await tester.tap(find.byIcon(Icons.plus_one));
      await tester.pumpAndSettle();

      expect(find.text('1'), findsOneWidget);
      expect(find.byType(ListTile), findsOneWidget);
      expect(model.eventsOf(id), hasLength(1));
    });

    testWidgets('shows the new number on the home page after going back',
        (tester) async {
      await openCoffee(tester);
      await tester.tap(find.byIcon(Icons.plus_one));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(DetailPage), findsNothing);
      expect(
        find.descendant(of: counterCard('Coffee'), matching: find.text('3')),
        findsOneWidget,
      );
    });
  });

  group('rename dialog', () {
    Future<int> openDialog(WidgetTester tester) async {
      final id = await openCoffee(tester);
      await tester.tap(find.byIcon(Icons.edit));
      await tester.pumpAndSettle();
      return id;
    }

    testWidgets('starts with the current name', (tester) async {
      await openDialog(tester);

      expect(find.text('Edit counter'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Coffee'), findsOneWidget);
    });

    testWidgets('renames the counter', (tester) async {
      await openDialog(tester);

      await tester.enterText(find.byType(TextFormField), ' Latte ');
      await tester.tap(dialogButton('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Edit counter'), findsNothing);
      expect(find.widgetWithText(AppBar, 'Latte'), findsOneWidget);
      expect(model.currentCounters.single.name, 'Latte');
    });

    testWidgets('keeps the name when the field is emptied', (tester) async {
      await openDialog(tester);

      await tester.enterText(find.byType(TextFormField), '   ');
      await tester.tap(dialogButton('OK'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Coffee'), findsOneWidget);
      expect(model.currentCounters.single.name, 'Coffee');
    });

    testWidgets('keeps the name when it is cancelled', (tester) async {
      await openDialog(tester);

      await tester.enterText(find.byType(TextFormField), 'Latte');
      await tester.tap(dialogButton('CANCEL'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Coffee'), findsOneWidget);
      expect(model.currentCounters.single.name, 'Coffee');
    });

    testWidgets('leaves an unnamed counter unnamed when nothing is typed',
        (tester) async {
      final id = model.seed(null);
      await pumpApp(tester, model);
      await tester.tap(find.text('#$id'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.edit));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('OK'));
      await tester.pumpAndSettle();

      expect(model.currentCounters.single.toMap()['name'], isNull);
    });
  });

  group('remove counter dialog', () {
    Future<void> openDialog(WidgetTester tester) async {
      await openCoffee(tester);
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
    }

    testWidgets('removes the counter and returns to the home page',
        (tester) async {
      await openDialog(tester);
      expect(find.text('Remove this counter?'), findsOneWidget);

      await tester.tap(dialogButton('REMOVE'));
      await tester.pumpAndSettle();

      expect(model.currentCounters, isEmpty);
      expect(find.byType(DetailPage), findsNothing);
      expect(
        find.text('Tap on the + button to create a new counter.'),
        findsOneWidget,
      );
    });

    testWidgets('keeps the counter when it is cancelled', (tester) async {
      await openDialog(tester);

      await tester.tap(dialogButton('CANCEL'));
      await tester.pumpAndSettle();

      expect(find.text('Remove this counter?'), findsNothing);
      expect(find.byType(DetailPage), findsOneWidget);
      expect(model.currentCounters, hasLength(1));
    });
  });

  group('remove event dialog', () {
    Future<int> openDialog(WidgetTester tester) async {
      final id = await openCoffee(tester);
      await tester.tap(
        find.descendant(
          of: eventTile('first one'),
          matching: find.byIcon(Icons.delete_forever),
        ),
      );
      await tester.pumpAndSettle();
      return id;
    }

    testWidgets('removes the event', (tester) async {
      final id = await openDialog(tester);
      expect(find.text('Remove event?'), findsOneWidget);

      await tester.tap(dialogButton('REMOVE'));
      await tester.pumpAndSettle();

      expect(find.text('1'), findsOneWidget);
      expect(find.byType(ListTile), findsOneWidget);
      expect(find.text('first one'), findsNothing);
      expect(model.eventsOf(id).map((e) => e.time), [newer]);
    });

    testWidgets('keeps the event when it is cancelled', (tester) async {
      final id = await openDialog(tester);

      await tester.tap(dialogButton('CANCEL'));
      await tester.pumpAndSettle();

      expect(find.text('Remove event?'), findsNothing);
      expect(find.byType(ListTile), findsNWidgets(2));
      expect(model.eventsOf(id), hasLength(2));
    });
  });

  group('note dialog', () {
    Future<int> openDialog(WidgetTester tester, String tileText) async {
      final id = await openCoffee(tester);
      await tester.tap(tileTitle(tileText));
      await tester.pumpAndSettle();
      return id;
    }

    testWidgets('starts with the current note', (tester) async {
      await openDialog(tester, 'May 17, 2020');

      expect(find.text('Edit event note'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'first one'), findsOneWidget);
    });

    testWidgets('adds a note to an event without one', (tester) async {
      final id = await openDialog(tester, 'Mar 2, 2021');

      await tester.enterText(find.byType(TextFormField), ' with milk ');
      await tester.tap(dialogButton('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Edit event note'), findsNothing);
      expect(find.text('with milk'), findsOneWidget);
      expect(model.eventsOf(id).first.note, 'with milk');
    });

    testWidgets('changes an existing note', (tester) async {
      final id = await openDialog(tester, 'May 17, 2020');

      await tester.enterText(find.byType(TextFormField), 'changed');
      await tester.tap(dialogButton('OK'));
      await tester.pumpAndSettle();

      expect(find.text('first one'), findsNothing);
      expect(find.text('changed'), findsOneWidget);
      expect(model.eventsOf(id).last.note, 'changed');
    });

    testWidgets('keeps the note when it is cancelled', (tester) async {
      final id = await openDialog(tester, 'May 17, 2020');

      await tester.enterText(find.byType(TextFormField), 'changed');
      await tester.tap(dialogButton('CANCEL'));
      await tester.pumpAndSettle();

      expect(find.text('first one'), findsOneWidget);
      expect(model.eventsOf(id).last.note, 'first one');
    });
  });

  group('time dialog', () {
    // What Android answers when the date picker asks for the first day of
    // the week. Null stands for an answer that says nothing. Without any
    // answer the question would wait forever in a widget test.
    String? androidFirstDay;

    setUp(() {
      androidFirstDay = null;
      TestWidgetsFlutterBinding.ensureInitialized()
          .defaultBinaryMessenger
          .setMockMethodCallHandler(
              SystemFirstDayOfWeek.channel, (call) async => androidFirstDay);
    });

    tearDown(() => TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(SystemFirstDayOfWeek.channel, null));

    Future<int> openDialog(WidgetTester tester) async {
      final id = await openCoffee(tester);
      await tester.longPress(tileTitle('May 17, 2020'));
      await tester.pumpAndSettle();
      return id;
    }

    testWidgets('shows the date and the time of the event', (tester) async {
      await openDialog(tester);

      expect(find.text('Edit event time'), findsOneWidget);
      expect(find.text('May 17, 2020'), findsOneWidget);
      expect(find.text('10:30'), findsOneWidget);
    });

    testWidgets('changes the day and keeps the time of day', (tester) async {
      final id = await openDialog(tester);

      await tester.tap(find.text('May 17, 2020'));
      await tester.pumpAndSettle();
      final picker = find.byType(DatePickerDialog);
      expect(picker, findsOneWidget);

      await tester.tap(find.descendant(of: picker, matching: find.text('20')));
      await tester.tap(find.descendant(of: picker, matching: find.text('OK')));
      await tester.pumpAndSettle();
      expect(picker, findsNothing);
      expect(find.text('May 20, 2020'), findsOneWidget);

      await tester.tap(dialogButton('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Edit event time'), findsNothing);
      expect(model.eventsOf(id).last.time, DateTime(2020, 5, 20, 10, 30));
    });

    /// Opens the date picker of the dialog. It shows May 2020, in which the
    /// 17th was a Sunday and the 18th a Monday.
    Future<Finder> openDatePicker(WidgetTester tester) async {
      await openDialog(tester);
      await tester.tap(find.text('May 17, 2020'));
      await tester.pumpAndSettle();
      final picker = find.byType(DatePickerDialog);
      expect(picker, findsOneWidget);
      return picker;
    }

    /// How far from the left the cell of [day] is in the calendar.
    double leftOf(WidgetTester tester, Finder picker, String day) => tester
        .getCenter(find.descendant(of: picker, matching: find.text(day)))
        .dx;

    testWidgets('starts the week on the day that is set in Android',
        (tester) async {
      androidFirstDay = 'mon';

      final picker = await openDatePicker(tester);

      // Monday the 18th opens a row; Sunday the 17th closes the row above it.
      expect(leftOf(tester, picker, '18'), lessThan(leftOf(tester, picker, '19')));
      expect(leftOf(tester, picker, '18'), lessThan(leftOf(tester, picker, '17')));
      expect(leftOf(tester, picker, '17'), greaterThan(leftOf(tester, picker, '16')));
    });

    testWidgets('follows Android for any other day too', (tester) async {
      androidFirstDay = 'sat';

      final picker = await openDatePicker(tester);

      // Saturday the 16th opens the row and Friday the 15th closes the one above.
      expect(leftOf(tester, picker, '16'), lessThan(leftOf(tester, picker, '17')));
      expect(leftOf(tester, picker, '16'), lessThan(leftOf(tester, picker, '15')));
    });

    testWidgets('starts the week on Sunday when Android names no day',
        (tester) async {
      androidFirstDay = null;

      final picker = await openDatePicker(tester);

      // Material's own order: Sunday the 17th opens the row.
      expect(leftOf(tester, picker, '17'), lessThan(leftOf(tester, picker, '18')));
      expect(leftOf(tester, picker, '17'), lessThan(leftOf(tester, picker, '16')));
    });

    testWidgets('opens a time picker for the time', (tester) async {
      await openDialog(tester);

      await tester.tap(find.text('10:30'));
      await tester.pumpAndSettle();

      expect(find.byType(TimePickerDialog), findsOneWidget);
    });

    testWidgets('keeps the time when it is cancelled', (tester) async {
      final id = await openDialog(tester);

      await tester.tap(dialogButton('CANCEL'));
      await tester.pumpAndSettle();

      expect(find.text('Edit event time'), findsNothing);
      expect(model.eventsOf(id).last.time, older);
    });
  });
}
