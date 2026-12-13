import 'package:counter/utils/extensions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isNullOrEmpty', () {
    test('is true for null and for an empty string', () {
      const String? missing = null;

      expect(missing.isNullOrEmpty(), isTrue);
      expect(''.isNullOrEmpty(), isTrue);
    });

    test('is false for any other string, also one of spaces', () {
      expect('a'.isNullOrEmpty(), isFalse);
      expect(' '.isNullOrEmpty(), isFalse);
    });
  });

  group('DateTime', () {
    final original = DateTime(2026, 12, 4, 8, 15, 30, 123, 456);

    test('copy gives an equal but separate object', () {
      final copy = original.copy();

      expect(copy, original);
      expect(identical(copy, original), isFalse);
    });

    test('applyDate takes the day and keeps the time of day', () {
      final result = original.applyDate(DateTime(2020, 5, 17, 23, 59));

      expect(result, DateTime(2020, 5, 17, 8, 15, 30, 123, 456));
    });

    test('applyTime takes hour and minute and keeps the rest', () {
      final result =
          original.applyTime(const TimeOfDay(hour: 21, minute: 5));

      expect(result, DateTime(2026, 12, 4, 21, 5, 30, 123, 456));
    });

    test('applyDate and applyTime leave the original unchanged', () {
      original.applyDate(DateTime(2020, 5, 17));
      original.applyTime(const TimeOfDay(hour: 21, minute: 5));

      expect(original, DateTime(2026, 12, 4, 8, 15, 30, 123, 456));
    });
  });
}
