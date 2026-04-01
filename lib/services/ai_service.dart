import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/material.dart';
import '../config/app_config.dart';

class AiService {
  GenerativeModel _createModel(String modelName) {
    return GenerativeModel(model: modelName, apiKey: AppConfig.geminiApiKey);
  }

  Future<List<Map<String, dynamic>>?> enrichTask(String input) async {
    final modelsToTry = [
      'gemini-2.0-flash',
      'gemini-flash-latest',
      'gemini-pro-latest',
      'gemini-1.5-flash',
    ];

    final prompt = """
    Parse the following input and extract one or more tasks: "$input"
    Current Time: ${DateTime.now().toString()}
    
    For EACH task found, return a JSON object in a LIST. Each object must have:
    - title: A short, concise title for the task.
    - description: A detailed description of what was said.
    - priority: "high" if urgent keywords found, else "normal".
    - time: Time in 24h format (HH:mm) if specified, else null.
    - date: Date in YYYY-MM-DD format if specified, else null.
    - category: Suggest one of: Work, Personal, Shopping, Health.
    
    Return ONLY a JSON list of objects. No markdown.
    """;

    for (var modelName in modelsToTry) {
      try {
        final model = _createModel(modelName);
        final content = [Content.text(prompt)];
        final response = await model.generateContent(content);

        if (response.text != null) {
          String cleanedJson = response.text!.trim();
          if (cleanedJson.startsWith('```json')) {
            cleanedJson = cleanedJson.substring(7, cleanedJson.length - 3).trim();
          }
          final decoded = jsonDecode(cleanedJson);
          if (decoded is List) return decoded.cast<Map<String, dynamic>>();
          if (decoded is Map) return [decoded.cast<String, dynamic>()];
        }
      } catch (e) {
        continue;
      }
    }
    return null;
  }

  Future<String?> generateDailyBriefing(List<Map<String, dynamic>> tasks) async {
    final modelsToTry = [
      'gemini-2.0-flash',
      'gemini-flash-latest',
      'gemini-pro-latest',
      'gemini-1.5-flash',
    ];

    final tasksJson = jsonEncode(tasks);
    final prompt = """
    Analyze the following task list and provide a personalized morning summary.
    Current Time: ${DateTime.now().toString()}
    
    Tasks: $tasksJson
    
    The summary should include:
    1. A warm greeting.
    2. A quick overview of what's due today.
    3. A mention of any overdue tasks (if any).
    4. A short, motivational nudge to start the day.
    
    Keep the tone professional yet encouraging. Limit the response to 3-4 sentences.
    Return ONLY the text summary. No markdown.
    """;

    for (var modelName in modelsToTry) {
      try {
        final model = _createModel(modelName);
        final content = [Content.text(prompt)];
        final response = await model.generateContent(content);
        if (response.text != null) return response.text!.trim();
      } catch (e) {
        debugPrint("Daily Briefing ERROR with $modelName: $e");
        continue;
      }
    }
    return null;
  }

  Future<List<String>?> breakDownTask(String title, String description) async {
    final modelsToTry = ['gemini-2.0-flash', 'gemini-flash-latest'];
    final prompt = """
    Break down the following task into 3-5 actionable subtasks:
    Title: $title
    Description: $description
    
    Return ONLY a JSON list of strings. No markdown.
    """;

    for (var modelName in modelsToTry) {
      try {
        final model = _createModel(modelName);
        final content = [Content.text(prompt)];
        final response = await model.generateContent(content);
        if (response.text != null) {
          String cleaned = response.text!.trim();
          if (cleaned.startsWith('```json')) {
            cleaned = cleaned.substring(7, cleaned.length - 3).trim();
          }
          final decoded = jsonDecode(cleaned);
          if (decoded is List) return decoded.cast<String>();
        }
      } catch (e) {
        continue;
      }
    }
    return null;
  }

  Future<Map<String, dynamic>?> naturalLanguageEdit(
    Map<String, dynamic> currentTask,
    String command,
  ) async {
    final modelsToTry = ['gemini-2.0-flash', 'gemini-flash-latest'];
    final prompt = """
    Update the following task based on the user's command:
    Task: ${jsonEncode(currentTask)}
    Command: "$command"
    
    Return the UPDATED task as a JSON object with the same keys.
    Return ONLY the JSON. No markdown.
    """;

    for (var modelName in modelsToTry) {
      try {
        final model = _createModel(modelName);
        final content = [Content.text(prompt)];
        final response = await model.generateContent(content);
        if (response.text != null) {
          String cleaned = response.text!.trim();
          if (cleaned.startsWith('```json')) {
            cleaned = cleaned.substring(7, cleaned.length - 3).trim();
          }
          return jsonDecode(cleaned) as Map<String, dynamic>;
        }
      } catch (e) {
        continue;
      }
    }
    return null;
  }

  Future<int?> getPriorityScore(String title, String description) async {
    final modelsToTry = ['gemini-2.0-flash', 'gemini-flash-latest'];
    final prompt = """
    Rate the urgency/priority of this task from 1 to 10 (10 being most urgent).
    Title: $title
    Description: $description
    
    Return ONLY the number.
    """;

    for (var modelName in modelsToTry) {
      try {
        final model = _createModel(modelName);
        final content = [Content.text(prompt)];
        final response = await model.generateContent(content);
        if (response.text != null) {
          return int.tryParse(response.text!.trim());
        }
      } catch (e) {
        continue;
      }
    }
    return null;
  }

  Future<String?> generateWeeklyReport(List<Map<String, dynamic>> tasks) async {
    final modelsToTry = ['gemini-2.0-flash', 'gemini-flash-latest'];
    final tasksJson = jsonEncode(tasks);
    final prompt = """
    Analyze the following list of tasks from the past week:
    Tasks: $tasksJson
    
    Provide a weekly summary including:
    1. Completion rate percentage.
    2. Which day was the busiest.
    3. One personalized tip to improve productivity next week.
    
    Return ONLY the summary text (3-5 sentences). No markdown.
    """;

    for (var modelName in modelsToTry) {
      try {
        final model = _createModel(modelName);
        final content = [Content.text(prompt)];
        final response = await model.generateContent(content);
        if (response.text != null) return response.text!.trim();
      } catch (e) {
        continue;
      }
    }
    return null;
  }
}
