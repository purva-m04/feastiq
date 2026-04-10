class FoodModel {
  final int? id;
  final int eventId;
  final String itemName;
  final String category;
  final int servings;
  final int calories;
  final String healthTag;
  final double estimatedCost; // ← NEW

  FoodModel({
    this.id,
    required this.eventId,
    required this.itemName,
    required this.category,
    required this.servings,
    required this.calories,
    required this.healthTag,
    this.estimatedCost = 0.0, // ← NEW (default so old code still works)
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'eventId': eventId,
    'itemName': itemName,
    'category': category,
    'servings': servings,
    'calories': calories,
    'healthTag': healthTag,
    'estimatedCost': estimatedCost, // ← NEW
  };

  factory FoodModel.fromMap(Map<String, dynamic> map) => FoodModel(
    id: map['id'] as int?,
    eventId: map['eventId'] as int,
    itemName: map['itemName'] as String,
    category: map['category'] as String,
    servings: map['servings'] as int,
    calories: map['calories'] as int,
    healthTag: map['healthTag'] as String,
    estimatedCost: (map['estimatedCost'] as num?)?.toDouble() ?? 0.0, // ← NEW
  );
}