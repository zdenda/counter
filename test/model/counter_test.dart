import 'package:counter/model/objects/counter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Counter', () {
    test('starts at zero with no last event', () {
      final counter = Counter('Coffee');

      expect(counter.name, 'Coffee');
      expect(counter.value, 0);
      expect(counter.id, 0);
      expect(counter.lastEventTime, isNull);
    });

    test('keeps the values it is created with', () {
      final lastEvent = DateTime(2026, 12, 4, 8, 15);
      final counter = Counter('Coffee', 3, 7, lastEvent);

      expect(counter.name, 'Coffee');
      expect(counter.value, 3);
      expect(counter.id, 7);
      expect(counter.lastEventTime, lastEvent);
    });

    test('without a name is called # and its id', () {
      expect(Counter(null, 0, 5).name, '#5');
    });

    test('can be renamed', () {
      final counter = Counter('Coffee', 0, 7);

      counter.name = 'Tea';

      expect(counter.name, 'Tea');
    });

    test('inc adds one and returns the new value', () {
      final counter = Counter('Coffee', 3, 7);

      expect(counter.inc(), 4);
      expect(counter.value, 4);
      expect(counter.inc(), 5);
      expect(counter.value, 5);
    });

    test('inc records the current time as the last event', () {
      final counter = Counter('Coffee');
      final before = DateTime.now();

      counter.inc();

      final after = DateTime.now();
      expect(counter.lastEventTime, isNotNull);
      expect(counter.lastEventTime!.isBefore(before), isFalse);
      expect(counter.lastEventTime!.isAfter(after), isFalse);
    });

    test('inc starts from zero when the value is unknown', () {
      // A counter read from an export file has no value.
      final counter = Counter.fromJson({'id': 7, 'name': 'Coffee'});

      expect(counter.inc(), 1);
    });

    test('reset clears the value and the last event', () {
      final counter = Counter('Coffee', 3, 7, DateTime(2026, 12, 4));

      counter.reset();

      expect(counter.value, 0);
      expect(counter.lastEventTime, isNull);
    });

    test('toString shows the name and the value', () {
      expect(Counter('Coffee', 3, 7).toString(), 'Coffee: 3');
      expect(Counter(null, 3, 7).toString(), '#7: 3');
    });
  });

  group('Counter as a database row', () {
    test('toMap holds the id and the name', () {
      expect(Counter('Coffee', 3, 7).toMap(), {'id': 7, 'name': 'Coffee'});
    });

    test('toMap keeps a missing name as null', () {
      expect(Counter(null, 3, 7).toMap(), {'id': 7, 'name': null});
    });
  });

  group('Counter in the export format', () {
    test('toJson holds the id and the name', () {
      expect(Counter('Coffee', 3, 7).toJson(), {'id': 7, 'name': 'Coffee'});
    });

    test('toJson writes the displayed name for an unnamed counter', () {
      expect(Counter(null, 3, 7).toJson(), {'id': 7, 'name': '#7'});
    });

    test('fromJson reads the id and the name', () {
      final counter = Counter.fromJson({'id': 7, 'name': 'Coffee'});

      expect(counter.id, 7);
      expect(counter.name, 'Coffee');
    });

    test('fromJson ignores keys it does not know, such as the events', () {
      final counter = Counter.fromJson({
        'id': 7,
        'name': 'Coffee',
        'events': [
          {'id': 10, 'time': '2026-12-04T08:15:30.123', 'note': null},
        ],
      });

      expect(counter.id, 7);
      expect(counter.name, 'Coffee');
    });
  });
}
