import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/event_model.dart';
import '../models/task_model.dart';
import '../models/vendor_model.dart';
import '../models/food_model.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDB('feastiq.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return openDatabase(
      path,
      version: 2, // ← bumped from 1 to 2
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE events(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            type TEXT NOT NULL,
            date TEXT NOT NULL,
            venue TEXT NOT NULL,
            guestCount INTEGER NOT NULL,
            budget REAL NOT NULL,
            city TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE tasks(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            eventId INTEGER NOT NULL,
            title TEXT NOT NULL,
            dueDate TEXT NOT NULL,
            isDone INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE vendors(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            eventId INTEGER NOT NULL,
            name TEXT NOT NULL,
            category TEXT NOT NULL,
            contact TEXT NOT NULL,
            cost REAL NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE food_items(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            eventId INTEGER NOT NULL,
            itemName TEXT NOT NULL,
            category TEXT NOT NULL,
            servings INTEGER NOT NULL,
            calories INTEGER NOT NULL,
            healthTag TEXT NOT NULL,
            estimatedCost REAL NOT NULL DEFAULT 0
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Migrate existing installs: add the new column safely
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE food_items ADD COLUMN estimatedCost REAL NOT NULL DEFAULT 0',
          );
        }
      },
    );
  }

  // ── Events ──────────────────────────────────────────
  Future<int> insertEvent(EventModel event) async {
    final db = await database;
    return db.insert('events', event.toMap());
  }

  Future<List<EventModel>> getEvents() async {
    final db = await database;
    final maps = await db.query('events', orderBy: 'date ASC');
    return maps.map(EventModel.fromMap).toList();
  }

  Future<int> updateEvent(EventModel event) async {
    final db = await database;
    return db.update('events', event.toMap(),
        where: 'id = ?', whereArgs: [event.id]);
  }

  Future<int> deleteEvent(int eventId) async {
    final db = await database;
    await db.delete('tasks', where: 'eventId = ?', whereArgs: [eventId]);
    await db.delete('vendors', where: 'eventId = ?', whereArgs: [eventId]);
    await db.delete('food_items', where: 'eventId = ?', whereArgs: [eventId]);
    return db.delete('events', where: 'id = ?', whereArgs: [eventId]);
  }

  // ── Tasks ────────────────────────────────────────────
  Future<int> insertTask(TaskModel task) async {
    final db = await database;
    return db.insert('tasks', task.toMap());
  }

  Future<List<TaskModel>> getTasksByEvent(int eventId) async {
    final db = await database;
    final maps = await db.query('tasks',
        where: 'eventId = ?', whereArgs: [eventId], orderBy: 'id ASC');
    return maps.map(TaskModel.fromMap).toList();
  }

  Future<int> updateTask(TaskModel task) async {
    final db = await database;
    return db.update('tasks', task.toMap(),
        where: 'id = ?', whereArgs: [task.id]);
  }

  Future<int> deleteTask(int taskId) async {
    final db = await database;
    return db.delete('tasks', where: 'id = ?', whereArgs: [taskId]);
  }

  // ── Vendors ──────────────────────────────────────────
  Future<int> insertVendor(VendorModel vendor) async {
    final db = await database;
    return db.insert('vendors', vendor.toMap());
  }

  Future<List<VendorModel>> getVendorsByEvent(int eventId) async {
    final db = await database;
    final maps = await db.query('vendors',
        where: 'eventId = ?', whereArgs: [eventId], orderBy: 'id DESC');
    return maps.map(VendorModel.fromMap).toList();
  }

  Future<int> deleteVendor(int vendorId) async {
    final db = await database;
    return db.delete('vendors', where: 'id = ?', whereArgs: [vendorId]);
  }

  // ── Food ─────────────────────────────────────────────
  Future<int> insertFood(FoodModel food) async {
    final db = await database;
    return db.insert('food_items', food.toMap());
  }

  Future<List<FoodModel>> getFoodByEvent(int eventId) async {
    final db = await database;
    final maps = await db.query('food_items',
        where: 'eventId = ?', whereArgs: [eventId], orderBy: 'category ASC');
    return maps.map(FoodModel.fromMap).toList();
  }

  Future<int> deleteFood(int foodId) async {
    final db = await database;
    return db.delete('food_items', where: 'id = ?', whereArgs: [foodId]);
  }

  // ── Stats ─────────────────────────────────────────────
  Future<Map<String, int>> getOverallStats() async {
    final db = await database;
    return {
      'events': Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM events')) ??
          0,
      'tasks': Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM tasks')) ??
          0,
      'vendors': Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM vendors')) ??
          0,
      'foods': Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM food_items')) ??
          0,
    };
  }
}