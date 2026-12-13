import 'package:counter/utils/first_day_of_week.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// Makes Android answer the question about the first day with [answer].
  void androidAnswers(Future<Object?> Function() answer) {
    messenger.setMockMethodCallHandler(SystemFirstDayOfWeek.channel, (call) {
      expect(call.method, 'getFirstDayOfWeek');
      return answer();
    });
  }

  tearDown(() => messenger.setMockMethodCallHandler(SystemFirstDayOfWeek.channel, null));

  group('indexOf', () {
    test('counts the days as Material does, from Sunday', () {
      expect(SystemFirstDayOfWeek.indexOf('sun'), 0);
      expect(SystemFirstDayOfWeek.indexOf('mon'), 1);
      expect(SystemFirstDayOfWeek.indexOf('tue'), 2);
      expect(SystemFirstDayOfWeek.indexOf('wed'), 3);
      expect(SystemFirstDayOfWeek.indexOf('thu'), 4);
      expect(SystemFirstDayOfWeek.indexOf('fri'), 5);
      expect(SystemFirstDayOfWeek.indexOf('sat'), 6);
    });

    test('is null for anything that is not a code of a day', () {
      expect(SystemFirstDayOfWeek.indexOf(null), isNull);
      expect(SystemFirstDayOfWeek.indexOf(''), isNull);
      expect(SystemFirstDayOfWeek.indexOf('Monday'), isNull);
    });
  });

  group('index', () {
    test('is the day that Android answers with', () async {
      androidAnswers(() async => 'mon');
      expect(await SystemFirstDayOfWeek.index(), 1);

      androidAnswers(() async => 'sat');
      expect(await SystemFirstDayOfWeek.index(), 6);
    });

    test('is null when nothing answers on the channel', () async {
      expect(await SystemFirstDayOfWeek.index(), isNull);
    });

    test('is null when Android answers with an error', () async {
      androidAnswers(() => throw PlatformException(code: 'failed'));

      expect(await SystemFirstDayOfWeek.index(), isNull);
    });

    test('is null when Android answers with something unexpected', () async {
      androidAnswers(() async => '');

      expect(await SystemFirstDayOfWeek.index(), isNull);
    });
  });

  group('FirstDayOfWeekLocalizationsDelegate', () {
    test('gives Material\'s English texts with the chosen first day', () async {
      const delegate = FirstDayOfWeekLocalizationsDelegate(1);

      final localizations = await delegate.load(const Locale('en', 'US'));

      expect(localizations.firstDayOfWeekIndex, 1);
      expect(localizations.okButtonLabel, const DefaultMaterialLocalizations().okButtonLabel);
      expect(localizations.narrowWeekdays, const DefaultMaterialLocalizations().narrowWeekdays);
    });

    test('supports what Material\'s own delegate supports', () {
      const delegate = FirstDayOfWeekLocalizationsDelegate(1);

      expect(delegate.isSupported(const Locale('en', 'US')), isTrue);
      expect(delegate.isSupported(const Locale('cs', 'CZ')), isFalse);
    });

    test('is reloaded only when the day changes', () {
      const monday = FirstDayOfWeekLocalizationsDelegate(1);

      expect(monday.shouldReload(const FirstDayOfWeekLocalizationsDelegate(1)), isFalse);
      expect(monday.shouldReload(const FirstDayOfWeekLocalizationsDelegate(0)), isTrue);
    });
  });
}
