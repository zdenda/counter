import 'package:counter/model/objects/event.dart';
import 'package:counter/pages/detail/detail.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../support/fake_app_model.dart';
import '../support/fake_url_launcher.dart';
import '../support/pump_app.dart';

void main() {
  late FakeAppModel model;

  setUp(() => model = FakeAppModel());

  Finder inCard(String name, Finder matching) =>
      find.descendant(of: counterCard(name), matching: matching);

  group('counter list', () {
    testWidgets('shows a hint when there are no counters', (tester) async {
      await pumpApp(tester, model);

      expect(
        find.text('Tap on the + button to create a new counter.'),
        findsOneWidget,
      );
      expect(find.byType(Card), findsNothing);
    });

    testWidgets('shows every counter with its name and value', (tester) async {
      model.seed('Coffee', events: [
        Event(null, DateTime(2020, 5, 17, 10, 30), null),
        Event(null, DateTime(2021, 3, 2, 8, 0), null),
      ]);
      model.seed('Tea');

      await pumpApp(tester, model);

      expect(find.byType(Card), findsNWidgets(2));
      expect(inCard('Coffee', find.text('2')), findsOneWidget);
      expect(inCard('Tea', find.text('0')), findsOneWidget);
      expect(
        find.text('Tap on the + button to create a new counter.'),
        findsNothing,
      );
    });

    testWidgets('calls a counter without a name # and its id', (tester) async {
      final id = model.seed(null);

      await pumpApp(tester, model);

      expect(find.text('#$id'), findsOneWidget);
    });

    testWidgets('says when a counter was last incremented', (tester) async {
      model.seed('Coffee', events: [
        Event(null, DateTime(2020, 5, 17, 10, 30), null),
      ]);
      model.seed('Tea');

      await pumpApp(tester, model);

      expect(
        inCard('Coffee', find.textContaining('Last time: ')),
        findsOneWidget,
      );
      expect(inCard('Tea', find.textContaining('Last time: ')), findsNothing);
    });

    testWidgets('increments a counter when its + is tapped', (tester) async {
      final id = model.seed('Tea');
      await pumpApp(tester, model);

      await tester.tap(inCard('Tea', find.byIcon(Icons.add_circle_outline)));
      await tester.pumpAndSettle();

      expect(inCard('Tea', find.text('1')), findsOneWidget);
      expect(inCard('Tea', find.textContaining('Last time: ')), findsOneWidget);
      expect(model.eventsOf(id), hasLength(1));
    });

    testWidgets('only increments the counter that was tapped', (tester) async {
      model.seed('Coffee');
      model.seed('Tea');
      await pumpApp(tester, model);

      await tester.tap(inCard('Tea', find.byIcon(Icons.add_circle_outline)));
      await tester.tap(inCard('Tea', find.byIcon(Icons.add_circle_outline)));
      await tester.pumpAndSettle();

      expect(inCard('Tea', find.text('2')), findsOneWidget);
      expect(inCard('Coffee', find.text('0')), findsOneWidget);
    });

    testWidgets('opens the detail page when a counter is tapped',
        (tester) async {
      model.seed('Coffee');
      await pumpApp(tester, model);

      await tester.tap(find.text('Coffee'));
      await tester.pumpAndSettle();

      expect(find.byType(DetailPage), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Coffee'), findsOneWidget);
    });
  });

  group('new counter dialog', () {
    Future<void> openDialog(WidgetTester tester) async {
      await pumpApp(tester, model);
      await tester.tap(find.byTooltip('Create a new Counter'));
      await tester.pumpAndSettle();
    }

    bool okIsEnabled(WidgetTester tester) =>
        tester.widget<TextButton>(dialogButton('OK')).enabled;

    testWidgets('is opened by the + button', (tester) async {
      await openDialog(tester);

      expect(find.text('New counter'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('enables OK only when a name is entered', (tester) async {
      await openDialog(tester);
      expect(okIsEnabled(tester), isFalse);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      expect(okIsEnabled(tester), isFalse);

      await tester.enterText(find.byType(TextField), 'Tea');
      await tester.pump();
      expect(okIsEnabled(tester), isTrue);
    });

    testWidgets('creates the counter and confirms it', (tester) async {
      await openDialog(tester);

      await tester.enterText(find.byType(TextField), '  Tea ');
      await tester.pump();
      await tester.tap(dialogButton('OK'));
      await tester.pumpAndSettle();

      expect(find.text('New counter'), findsNothing);
      expect(model.currentCounters.map((c) => c.name), ['Tea']);
      expect(inCard('Tea', find.text('0')), findsOneWidget);
      expect(find.text('New counter "Tea" was created!'), findsOneWidget);
    });

    testWidgets('creates nothing when it is cancelled', (tester) async {
      await openDialog(tester);

      await tester.enterText(find.byType(TextField), 'Tea');
      await tester.pump();
      await tester.tap(dialogButton('CANCEL'));
      await tester.pumpAndSettle();

      expect(find.text('New counter'), findsNothing);
      expect(model.currentCounters, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('menu', () {
    Future<void> openMenu(WidgetTester tester) async {
      await pumpApp(tester, model);
      await tester.tap(find.byType(PopupMenuButton<Function>));
      await tester.pumpAndSettle();
    }

    testWidgets('offers export / import and about', (tester) async {
      await openMenu(tester);

      expect(find.text('Export / Import'), findsOneWidget);
      expect(find.text('About'), findsOneWidget);
    });

    testWidgets('About shows the name and the version of the app',
        (tester) async {
      PackageInfo.setMockInitialValues(
        appName: 'Counter',
        packageName: 'eu.zkkn.app.counter',
        version: '1.2.3',
        buildNumber: '45',
        buildSignature: '',
      );
      await openMenu(tester);

      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();

      final dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      expect(
        find.descendant(of: dialog, matching: find.text('Counter')),
        findsOneWidget,
      );
      expect(find.text('Version: 1.2.3'), findsOneWidget);

      await tester.tap(dialogButton('OK'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
    });

    group('links in About', () {
      const links = {
        'Privacy policy': 'https://github.com/zdenda/counter/wiki/Privacy-policy',
        'Source code': 'https://github.com/zdenda/counter',
      };

      late FakeUrlLauncher launcher;
      late UrlLauncherPlatform realLauncher;

      setUp(() {
        realLauncher = UrlLauncherPlatform.instance;
        launcher = FakeUrlLauncher();
        UrlLauncherPlatform.instance = launcher;
      });

      tearDown(() => UrlLauncherPlatform.instance = realLauncher);

      /// Opens the About dialog and returns its link called [label].
      Future<Finder> openAbout(WidgetTester tester, String label) async {
        await openMenu(tester);
        await tester.tap(find.text('About'));
        await tester.pumpAndSettle();
        final link = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(label),
        );
        expect(link, findsOneWidget);
        return link;
      }

      for (final MapEntry(key: label, value: address) in links.entries) {
        testWidgets('$label opens in the default browser', (tester) async {
          final link = await openAbout(tester, label);
          expect(launcher.launched, isEmpty);

          await tester.tap(link);
          await tester.pumpAndSettle();

          expect(launcher.launched,
              [(address, PreferredLaunchMode.externalApplication)]);
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(find.byType(SnackBar), findsNothing);
        });

        testWidgets('$label shows its address when no app can open it',
            (tester) async {
          launcher.opens = false;
          final link = await openAbout(tester, label);

          await tester.tap(link);
          await tester.pumpAndSettle();

          expect(launcher.launched, hasLength(1));
          expect(find.text('No app can open $address'), findsOneWidget);
        });
      }
    });

    testWidgets('Export / Import asks which of the two', (tester) async {
      await openMenu(tester);

      await tester.tap(find.text('Export / Import'));
      await tester.pumpAndSettle();

      expect(find.text('Select export or import'), findsOneWidget);
      expect(find.widgetWithText(SimpleDialogOption, 'Export'), findsOneWidget);
      expect(find.widgetWithText(SimpleDialogOption, 'Import'), findsOneWidget);

      // Neither option is tapped: both go on to plugins and the database,
      // which exist only on a device. Tapping outside dismisses the dialog.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Select export or import'), findsNothing);
    });
  });

  group('theme', () {
    const seed = Colors.teal;

    Color materialColorOf(WidgetTester tester, Type type) => tester
        .widget<Material>(
          find
              .descendant(of: find.byType(type), matching: find.byType(Material))
              .first,
        )
        .color!;

    void useDarkMode(WidgetTester tester) {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    }

    testWidgets('is light when the system is light', (tester) async {
      await pumpApp(tester, model);

      final theme = Theme.of(tester.element(find.byType(Scaffold)));
      expect(theme.brightness, Brightness.light);
      expect(
        theme.colorScheme.primary,
        ColorScheme.fromSeed(seedColor: seed).primary,
      );
    });

    testWidgets('is dark when the system is dark', (tester) async {
      useDarkMode(tester);
      await pumpApp(tester, model);

      final theme = Theme.of(tester.element(find.byType(Scaffold)));
      expect(theme.brightness, Brightness.dark);
      expect(
        theme.colorScheme.primary,
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark)
            .primary,
      );
    });

    testWidgets('draws dark cards in the adjusted surface colour',
        (tester) async {
      useDarkMode(tester);
      model.seed('Coffee');
      await pumpApp(tester, model);

      expect(materialColorOf(tester, Card), const Color(0xff1a2120));
    });

    testWidgets('draws dark dialogs in the high container colour',
        (tester) async {
      useDarkMode(tester);
      await pumpApp(tester, model);

      await tester.tap(find.byTooltip('Create a new Counter'));
      await tester.pumpAndSettle();

      expect(
        materialColorOf(tester, Dialog),
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark)
            .surfaceContainerHigh,
      );
    });
  });
}
