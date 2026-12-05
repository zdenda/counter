import 'dart:collection';

import 'package:counter/model/app_model.dart';
import 'package:counter/model/objects/counter.dart';
import 'package:counter/model/objects/event.dart';
import 'package:counter/model/repository.dart';

/// An [AppModel] that keeps its data in memory, for widget tests.
///
/// The real [AppModel] reads and writes through [Repository], which needs the
/// sqflite plugin and therefore a device. This class overrides every method
/// that would reach the database and answers the way the database would: a
/// counter's value is the number of its events, and events are listed newest
/// first.
///
/// It does not reproduce the real model's caching, and it runs no SQL, so it
/// says nothing about [Repository] itself.
class FakeAppModel extends AppModel {
  final List<Counter> _counters = [];
  final Map<int?, List<Event>> _events = {};
  int _lastCounterId = 0;
  int _lastEventId = 0;

  /// Adds a counter with [events] and returns its id, without notifying
  /// listeners. For setting up a test before the app is started.
  ///
  /// The ids of [events] are ignored; every event gets a new one.
  int seed(String? name, {List<Event> events = const []}) {
    final id = ++_lastCounterId;
    _events[id] = [
      for (final event in events) Event(++_lastEventId, event.time, event.note),
    ];
    _counters.add(Counter(name, 0, id));
    _recount(id);
    return id;
  }

  /// The counters as they are now, for checking the result of a test.
  List<Counter> get currentCounters => List.unmodifiable(_counters);

  /// The events of a counter as they are now, newest first.
  List<Event> eventsOf(int? counterId) => List.unmodifiable(_sorted(counterId));

  @override
  Future<UnmodifiableListView<Counter>> get counters async =>
      UnmodifiableListView(_counters);

  @override
  Future<UnmodifiableListView<Event>> getEvents(int? counterId) async =>
      UnmodifiableListView(_sorted(counterId));

  @override
  Future<Counter> createCounter(String? name) async {
    final counter = Counter(name, 0, ++_lastCounterId);
    _counters.add(counter);
    _events[counter.id] = [];
    notifyListeners();
    return counter;
  }

  @override
  Future<void> updateCounter(Counter counter) async {
    final index = _counters.indexWhere((c) => c.id == counter.id);
    _counters[index] = counter;
    notifyListeners();
  }

  @override
  Future<void> deleteCounter(Counter counter) async {
    _counters.removeWhere((c) => c.id == counter.id);
    _events.remove(counter.id);
    notifyListeners();
  }

  @override
  Future<void> incCounter(int? counterId) async {
    final counter = _counters.firstWhere((c) => c.id == counterId);
    counter.inc();
    _events
        .putIfAbsent(counterId, () => [])
        .add(Event(++_lastEventId, counter.lastEventTime!, null));
    notifyListeners();
  }

  @override
  Future<void> deleteEvent(Event event) async {
    for (final entry in _events.entries) {
      final before = entry.value.length;
      entry.value.removeWhere((e) => e.id == event.id);
      if (entry.value.length != before) _recount(entry.key);
    }
    notifyListeners();
  }

  @override
  Future<void> addNote(Event event, String note) async {
    _stored(event).note = note;
    event.note = note;
    notifyListeners();
  }

  @override
  Future<void> updateTime(Event event, DateTime time) async {
    _stored(event).time = time;
    event.time = time;
    notifyListeners();
  }

  Event _stored(Event event) => _events.values
      .expand((events) => events)
      .firstWhere((e) => e.id == event.id);

  List<Event> _sorted(int? counterId) {
    final events = [...?_events[counterId]];
    events.sort((a, b) {
      final byTime = b.time.compareTo(a.time);
      return byTime != 0 ? byTime : a.id!.compareTo(b.id!);
    });
    return events;
  }

  /// Rebuilds a counter from its events, as a fresh read of the database
  /// would: the value is their number, the last event time is the newest.
  void _recount(int? counterId) {
    final index = _counters.indexWhere((c) => c.id == counterId);
    final old = _counters[index];
    final events = _sorted(counterId);
    _counters[index] = Counter(
      old.toMap()[Repository.COL_NAME] as String?,
      events.length,
      old.id,
      events.isEmpty ? null : events.first.time,
    );
  }
}
