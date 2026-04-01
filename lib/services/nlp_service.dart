import '../models/task_model.dart';
import 'package:uuid/uuid.dart';

class NLPService {
  static final List<String> priorityKeywords = [
    'urgent',
    'important',
    'high priority',
    'priority',
  ];

  static List<TaskModel> parseTasks(String text) {
    // Basic splitting by common conjunctives like "and", "then", or punctuation
    List<String> segments = text.split(RegExp(r'\s+and\s+|\s*,\s*|\s+then\s+'));
    List<TaskModel> tasks = [];

    for (var segment in segments) {
      if (segment.trim().isEmpty) continue;
      tasks.add(_parseSegment(segment.trim(), text));
    }
    return tasks;
  }

  static TaskModel _parseSegment(String segment, String fullText) {
    String title = segment;
    DateTime date = DateTime.now();
    String? startTime;
    String? endTime;
    bool isHighPriority = false;

    // Detect Priority
    for (var keyword in priorityKeywords) {
      if (segment.toLowerCase().contains(keyword)) {
        isHighPriority = true;
        title = title
            .replaceAll(RegExp(keyword, caseSensitive: false), '')
            .trim();
        break;
      }
    }

    // Detect Dates
    if (segment.toLowerCase().contains('today')) {
      date = DateTime.now();
      title = title
          .replaceAll(RegExp('today', caseSensitive: false), '')
          .trim();
    } else if (segment.toLowerCase().contains('tomorrow')) {
      date = DateTime.now().add(const Duration(days: 1));
      title = title
          .replaceAll(RegExp('tomorrow', caseSensitive: false), '')
          .trim();
    }

    // Detect Time (Simple regex for 2pm, 14:00, 6:30 am, etc.)
    final timeRegex = RegExp(r'(\d{1,2}(:\d{2})?\s*(am|pm|AM|PM)?)');
    final matches = timeRegex.allMatches(segment).toList();

    if (matches.isNotEmpty) {
      startTime = matches[0].group(0);
      title = title.replaceAll(startTime!, '').trim();

      if (matches.length > 1) {
        endTime = matches[1].group(0);
        title = title.replaceAll(endTime!, '').trim();
      }
    }

    // Remove "at", "from", "to" filler words around time/date
    title = title
        .replaceAll(RegExp(r'\b(at|from|to|on)\b', caseSensitive: false), '')
        .trim();
    title = title.replaceAll(RegExp(r'\s+'), ' '); // Normalize spaces

    return TaskModel(
      id: const Uuid().v4(),
      title: _capitalize(title),
      description: segment,
      date: date,
      status: false,
      createdAt: DateTime.now(),
      startTime: startTime,
      endTime: endTime,
      isHighPriority: isHighPriority,
      source: 'voice',
      rawVoiceText: fullText,
    );
  }

  static String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }
}
