class TaskModel {
  final int? id;
  final int eventId;
  final String title;
  final String dueDate;
  final int isDone;
  final String priority; // 'High', 'Medium', 'Low'

  TaskModel({
    this.id,
    required this.eventId,
    required this.title,
    required this.dueDate,
    required this.isDone,
    this.priority = 'Medium',
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'eventId': eventId,
    'title': title,
    'dueDate': dueDate,
    'isDone': isDone,
    'priority': priority,
  };

  factory TaskModel.fromMap(Map<String, dynamic> map) => TaskModel(
    id: map['id'] as int?,
    eventId: map['eventId'] as int,
    title: map['title'] as String,
    dueDate: map['dueDate'] as String,
    isDone: map['isDone'] as int,
    priority: map['priority'] as String? ?? 'Medium',
  );

  TaskModel copyWith({int? isDone, String? priority}) => TaskModel(
    id: id,
    eventId: eventId,
    title: title,
    dueDate: dueDate,
    isDone: isDone ?? this.isDone,
    priority: priority ?? this.priority,
  );
}