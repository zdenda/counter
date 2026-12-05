import 'dart:convert';

import 'package:counter/model/objects/counter.dart';
import 'package:counter/model/objects/event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final time = DateTime(2026, 12, 4, 8, 15, 30, 123);

  group('Event', () {
    test('keeps the values it is created with', () {
      final event = Event(10, time, 'with milk');

      expect(event.id, 10);
      expect(event.time, time);
      expect(event.note, 'with milk');
    });

    test('lets the time and the note be changed', () {
      final event = Event(10, time, null);

      event.time = DateTime(2026, 12, 5);
      event.note = 'late';

      expect(event.time, DateTime(2026, 12, 5));
      expect(event.note, 'late');
    });

    test('toString is its JSON', () {
      expect(
        Event(10, time, null).toString(),
        '{"id":10,"time":"2026-12-04T08:15:30.123","note":null}',
      );
    });
  });

  group('Event in the export format', () {
    test('toJson writes the time as ISO 8601 in local time', () {
      expect(Event(10, time, 'with milk').toJson(), {
        'id': 10,
        'time': '2026-12-04T08:15:30.123',
        'note': 'with milk',
      });
    });

    test('toJson keeps a missing note as null', () {
      expect(Event(10, time, null).toJson()['note'], isNull);
    });

    test('fromJson reads the id, the time and the note', () {
      final event = Event.fromJson({
        'id': 10,
        'time': '2026-12-04T08:15:30.123',
        'note': 'with milk',
      });

      expect(event.id, 10);
      expect(event.time, time);
      expect(event.time.isUtc, isFalse);
      expect(event.note, 'with milk');
    });

    test('fromJson accepts a missing note', () {
      final event =
          Event.fromJson({'id': 10, 'time': '2026-12-04T08:15:30.123'});

      expect(event.note, isNull);
    });

    test('fromJson rejects a time it cannot parse', () {
      expect(
        () => Event.fromJson({'id': 10, 'time': 'yesterday', 'note': null}),
        throwsFormatException,
      );
    });
  });

  group('an exported file', () {
    // The export puts the events of a counter under the key "events" of the
    // counter's JSON and encodes the whole list; the import reads it back
    // with Counter.fromJson and Event.fromJson.
    test('has the documented shape', () {
      final counter = Counter('Coffee', 1, 1).toJson();
      counter['events'] = [Event(10, time, null)];

      expect(
        jsonEncode([counter]),
        '[{"id":1,"name":"Coffee","events":'
        '[{"id":10,"time":"2026-12-04T08:15:30.123","note":null}]}]',
      );
    });

    test('can be read back', () {
      final counter = Counter('Coffee', 2, 1).toJson();
      counter['events'] = [Event(10, time, null), Event(11, time, 'second')];

      final decoded = jsonDecode(jsonEncode([counter])) as List<dynamic>;
      final counterData = decoded.single as Map<String, dynamic>;
      final events = [
        for (final e in counterData['events'] as List<dynamic>)
          Event.fromJson(e as Map<String, dynamic>),
      ];

      expect(Counter.fromJson(counterData).name, 'Coffee');
      expect(events.map((e) => e.id), [10, 11]);
      expect(events.map((e) => e.time), [time, time]);
      expect(events.map((e) => e.note), [null, 'second']);
    });
  });
}
