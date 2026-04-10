class EventModel {
  final int? id;
  final String title;
  final String type;
  final String date;
  final String venue;
  final int guestCount;
  final double budget;
  final String city;

  EventModel({
    this.id,
    required this.title,
    required this.type,
    required this.date,
    required this.venue,
    required this.guestCount,
    required this.budget,
    required this.city,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'type': type,
        'date': date,
        'venue': venue,
        'guestCount': guestCount,
        'budget': budget,
        'city': city,
      };

  factory EventModel.fromMap(Map<String, dynamic> map) => EventModel(
        id: map['id'] as int?,
        title: map['title'] as String,
        type: map['type'] as String,
        date: map['date'] as String,
        venue: map['venue'] as String,
        guestCount: map['guestCount'] as int,
        budget: (map['budget'] as num).toDouble(),
        city: map['city'] as String? ?? '',
      );

  EventModel copyWith({
    int? id,
    String? title,
    String? type,
    String? date,
    String? venue,
    int? guestCount,
    double? budget,
    String? city,
  }) {
    return EventModel(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      date: date ?? this.date,
      venue: venue ?? this.venue,
      guestCount: guestCount ?? this.guestCount,
      budget: budget ?? this.budget,
      city: city ?? this.city,
    );
  }
}
