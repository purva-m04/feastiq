class VendorModel {
  final int? id;
  final int eventId;
  final String name;
  final String category;
  final String contact;
  final double cost;

  VendorModel({
    this.id,
    required this.eventId,
    required this.name,
    required this.category,
    required this.contact,
    required this.cost,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'eventId': eventId,
        'name': name,
        'category': category,
        'contact': contact,
        'cost': cost,
      };

  factory VendorModel.fromMap(Map<String, dynamic> map) => VendorModel(
        id: map['id'] as int?,
        eventId: map['eventId'] as int,
        name: map['name'] as String,
        category: map['category'] as String,
        contact: map['contact'] as String,
        cost: (map['cost'] as num).toDouble(),
      );
}
