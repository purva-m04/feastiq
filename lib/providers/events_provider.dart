import 'package:flutter/foundation.dart';
import '../database/app_database.dart';
import '../models/event_model.dart';

/// Central reactive store for all events.
/// Any widget that calls Provider.of<EventsProvider> will rebuild
/// automatically when events change — no manual loadData() calls needed.
class EventsProvider extends ChangeNotifier {
  List<EventModel> _events = [];
  Map<String, int> _stats = {};
  bool _loading = false;

  List<EventModel> get events => _events;
  Map<String, int> get stats => _stats;
  bool get loading => _loading;

  EventsProvider() {
    refresh();
  }

  Future<void> refresh() async {
    _loading = true;
    notifyListeners();

    _events = await AppDatabase.instance.getEvents();
    _stats = await AppDatabase.instance.getOverallStats();

    _loading = false;
    notifyListeners();
  }

  Future<void> addEvent(EventModel event) async {
    await AppDatabase.instance.insertEvent(event);
    await refresh();
  }

  Future<void> editEvent(EventModel event) async {
    await AppDatabase.instance.updateEvent(event);
    await refresh();
  }

  Future<void> removeEvent(int id) async {
    await AppDatabase.instance.deleteEvent(id);
    await refresh();
  }

  List<EventModel> search(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return _events;
    return _events.where((e) {
      return e.title.toLowerCase().contains(q) ||
          e.type.toLowerCase().contains(q) ||
          e.venue.toLowerCase().contains(q) ||
          e.city.toLowerCase().contains(q);
    }).toList();
  }
}
