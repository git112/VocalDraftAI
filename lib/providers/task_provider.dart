import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/task_model.dart';

class TaskProvider with ChangeNotifier {
  static const String _boxName = 'tasks_box';
  List<TaskModel> _tasks = [];
  bool _isLoading = true;

  List<TaskModel> get tasks => _tasks;
  bool get isLoading => _isLoading;

  TaskProvider() {
    _initHive();
  }

  Future<void> _initHive() async {
    await Hive.openBox<TaskModel>(_boxName);
    await loadTasks();
  }

  Future<void> loadTasks() async {
    _isLoading = true;
    notifyListeners();

    final box = Hive.box<TaskModel>(_boxName);
    _tasks = box.values.toList();
    _tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addTask(TaskModel task) async {
    final box = Hive.box<TaskModel>(_boxName);
    await box.put(task.id, task);
    _tasks.insert(0, task);
    notifyListeners();
  }

  Future<void> addMultipleTasks(List<TaskModel> newTasks) async {
    final box = Hive.box<TaskModel>(_boxName);
    for (var task in newTasks) {
      await box.put(task.id, task);
    }
    _tasks.insertAll(0, newTasks);
    notifyListeners();
  }

  Future<void> toggleTaskStatus(String id) async {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index != -1) {
      final updatedTask = _tasks[index].copyWith(status: !_tasks[index].status);
      final box = Hive.box<TaskModel>(_boxName);
      await box.put(id, updatedTask);
      _tasks[index] = updatedTask;
      notifyListeners();
    }
  }

  Future<void> updateTask(TaskModel task) async {
    final box = Hive.box<TaskModel>(_boxName);
    await box.put(task.id, task);
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index != -1) {
      _tasks[index] = task;
      notifyListeners();
    }
  }

  Future<void> deleteTask(String id) async {
    final box = Hive.box<TaskModel>(_boxName);
    await box.delete(id);
    _tasks.removeWhere((t) => t.id == id);
    notifyListeners();
  }
}
