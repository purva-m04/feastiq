import 'package:flutter/foundation.dart';
import '../database/app_database.dart';
import '../models/event_model.dart';
import '../models/task_model.dart';
import '../models/vendor_model.dart';
import '../models/food_model.dart';

class EventDetailProvider extends ChangeNotifier {
  EventModel event;

  List<TaskModel> _tasks = [];
  List<VendorModel> _vendors = [];
  List<FoodModel> _foods = [];
  bool _loading = false;

  List<TaskModel> get tasks => _tasks;
  List<VendorModel> get vendors => _vendors;
  List<FoodModel> get foods => _foods;
  bool get loading => _loading;

  int get completedTasks => _tasks.where((t) => t.isDone == 1).length;

  double get totalVendorCost =>
      _vendors.fold(0.0, (sum, v) => sum + v.cost);

  // ← NEW: total estimated food spend
  double get totalFoodCost =>
      _foods.fold(0.0, (sum, f) => sum + f.estimatedCost);

  // ← NEW: combined total spend (vendors + food)
  double get totalSpend => totalVendorCost + totalFoodCost;

  double get budgetRemaining => event.budget - totalSpend;
  double get budgetUsedPercent =>
      event.budget > 0 ? (totalSpend / event.budget).clamp(0.0, 1.0) : 0;

  EventDetailProvider(this.event) {
    refresh();
  }

  Future<void> refresh() async {
    _loading = true;
    notifyListeners();

    final id = event.id!;
    _tasks = await AppDatabase.instance.getTasksByEvent(id);
    _vendors = await AppDatabase.instance.getVendorsByEvent(id);
    _foods = await AppDatabase.instance.getFoodByEvent(id);

    _loading = false;
    notifyListeners();
  }

  // Tasks
  Future<void> addTask(TaskModel task) async {
    await AppDatabase.instance.insertTask(task);
    await refresh();
  }

  Future<void> toggleTask(TaskModel task) async {
    await AppDatabase.instance
        .updateTask(task.copyWith(isDone: task.isDone == 1 ? 0 : 1));
    await refresh();
  }

  Future<void> removeTask(int id) async {
    await AppDatabase.instance.deleteTask(id);
    await refresh();
  }

  // Vendors
  Future<void> addVendor(VendorModel vendor) async {
    await AppDatabase.instance.insertVendor(vendor);
    await refresh();
  }

  Future<void> removeVendor(int id) async {
    await AppDatabase.instance.deleteVendor(id);
    await refresh();
  }

  // Food
  Future<void> addFood(FoodModel food) async {
    await AppDatabase.instance.insertFood(food);
    await refresh();
  }

  Future<void> addFoodBatch(List<FoodModel> foods) async {
    // ← NEW: save the whole AI-generated menu in one go
    for (final food in foods) {
      await AppDatabase.instance.insertFood(food);
    }
    await refresh();
  }

  Future<void> removeFood(int id) async {
    await AppDatabase.instance.deleteFood(id);
    await refresh();
  }

  String get aiContext =>
      'Event: "${event.title}" (${event.type}), '
          'Date: ${event.date}, '
          'Venue: ${event.venue} in ${event.city}, '
          'Guests: ${event.guestCount}, '
          'Budget: ₹${event.budget.toStringAsFixed(0)}, '
          'Vendor spend: ₹${totalVendorCost.toStringAsFixed(0)}, '
          'Food spend: ₹${totalFoodCost.toStringAsFixed(0)}, '
          'Tasks: $completedTasks/${_tasks.length} done, '
          'Food items: ${_foods.length}';
}