import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

part 'task_model.g.dart';

@HiveType(typeId: 0)
class TaskModel extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String title;
  @HiveField(2)
  final String description;
  @HiveField(3)
  final DateTime date;
  @HiveField(4)
  final bool status;
  @HiveField(5)
  final DateTime createdAt;
  @HiveField(6)
  final String? startTime;
  @HiveField(7)
  final String? endTime;
  @HiveField(8)
  final bool isHighPriority;
  @HiveField(9)
  final String source;
  @HiveField(10)
  final String? rawVoiceText;
  @HiveField(11)
  final int? priorityScore;
  @HiveField(12)
  final String category;        // ADDED

  TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.date,
    required this.status,
    required this.createdAt,
    this.startTime,
    this.endTime,
    this.isHighPriority = false,
    this.source = 'manual',
    this.rawVoiceText,
    this.priorityScore,
    this.category = 'Work',     // ADDED with default
  });

  factory TaskModel.fromMap(Map<String, dynamic> map, String id) {
    return TaskModel(
      id: id,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      date: map['date'] is Timestamp
          ? (map['date'] as Timestamp).toDate()
          : DateTime.parse(map['date']),
      status: map['status'] ?? false,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.parse(map['createdAt']),
      startTime: map['startTime'],
      endTime: map['endTime'],
      isHighPriority: map['isHighPriority'] ?? false,
      source: map['source'] ?? 'manual',
      rawVoiceText: map['rawVoiceText'],
      priorityScore: map['priorityScore'],
      category: map['category'] ?? 'Work',   // ADDED
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'date': date,
      'status': status,
      'createdAt': createdAt,
      'startTime': startTime,
      'endTime': endTime,
      'isHighPriority': isHighPriority,
      'source': source,
      'rawVoiceText': rawVoiceText,
      'priorityScore': priorityScore,
      'category': category,     // ADDED
    };
  }

  TaskModel copyWith({
    String? title,
    String? description,
    DateTime? date,
    bool? status,
    String? startTime,
    String? endTime,
    bool? isHighPriority,
    String? source,
    String? rawVoiceText,
    int? priorityScore,
    String? category,           // ADDED
  }) {
    return TaskModel(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      date: date ?? this.date,
      status: status ?? this.status,
      createdAt: createdAt,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isHighPriority: isHighPriority ?? this.isHighPriority,
      source: source ?? this.source,
      rawVoiceText: rawVoiceText ?? this.rawVoiceText,
      priorityScore: priorityScore ?? this.priorityScore,
      category: category ?? this.category,   // ADDED
    );
  }
}