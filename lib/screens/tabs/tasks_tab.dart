import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/database_service.dart';
import '../../models/task_model.dart';
import '../../providers/task_provider.dart';
import 'package:animate_do/animate_do.dart';
import '../edit_task_screen.dart';

class TasksTab extends StatefulWidget {
  const TasksTab({super.key});

  @override
  State<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<TasksTab> {
  String _selectedFilter = 'All';
  final DatabaseService _dbService = DatabaseService();

  Future<void> _deleteTask(String id) async {
    await context.read<TaskProvider>().deleteTask(id);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              _buildFilterChip('All'),
              _buildFilterChip('Today'),
              _buildFilterChip('Upcoming'),
              _buildFilterChip('Completed'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: StreamBuilder<List<TaskModel>>(
            stream: _dbService.getTasks(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final tasks = snapshot.data ?? [];
              final filteredTasks = tasks.where((task) {
                if (_selectedFilter == 'Completed') return task.status;
                if (_selectedFilter == 'Today') {
                  final now = DateTime.now();
                  return task.date.year == now.year &&
                      task.date.month == now.month &&
                      task.date.day == now.day;
                }
                return true;
              }).toList();

              if (filteredTasks.isEmpty) {
                return const Center(child: Text('No tasks found', style: TextStyle(color: Color(0xFF6B7280))));
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                itemCount: filteredTasks.length,
                itemBuilder: (context, index) {
                  final task = filteredTasks[index];
                  return FadeInUp(
                    duration: Duration(milliseconds: 300 + (index * 100)),
                    child: Dismissible(
                      key: Key(task.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        color: Colors.redAccent,
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) => _dbService.deleteTask(task.id),
                      child: _buildTaskItem(task),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label) {
    bool isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? Colors.blue : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.blue : const Color(0xFF6B7280),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildTaskItem(TaskModel task) {
    Color scoreColor = Colors.grey;
    if (task.priorityScore != null) {
      if (task.priorityScore! >= 8) scoreColor = Colors.redAccent;
      else if (task.priorityScore! >= 5) scoreColor = Colors.orangeAccent;
      else scoreColor = Colors.greenAccent;
    }

    return Card(
      color: const Color(0xFF1F2937).withOpacity(0.3),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: task.isHighPriority
              ? Colors.redAccent.withOpacity(0.3)
              : Colors.white.withOpacity(0.05),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: ListTile(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => EditTaskScreen(task: task)),
            );
          },
          leading: Checkbox(
            value: task.status,
            onChanged: (val) {
              _dbService.updateTask(task.copyWith(status: val));
            },
            activeColor: Colors.blueAccent,
            side: BorderSide(color: Colors.white.withOpacity(0.2)),
          ),
          title: Row(
            children: [
              if (task.isHighPriority)
                const Padding(
                  padding: EdgeInsets.only(right: 8.0),
                  child: Icon(
                    Icons.priority_high,
                    color: Colors.redAccent,
                    size: 16,
                  ),
                ),
              Expanded(
                child: Text(
                  task.title,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    decoration: task.status ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              if (task.priorityScore != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: scoreColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: scoreColor.withOpacity(0.5)),
                  ),
                  child: Text(
                    '${task.priorityScore}',
                    style: TextStyle(
                      color: scoreColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${task.date.day}/${task.date.month}/${task.date.year}${task.startTime != null ? ' at ${task.startTime}' : ''}',
                style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
              ),
              if (task.source == 'voice')
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Row(
                    children: [
                      const Icon(Icons.mic, color: Colors.blueAccent, size: 12),
                      const SizedBox(width: 4),
                      Text(
                        'Voice Input',
                        style: TextStyle(
                          color: Colors.blueAccent.withOpacity(0.6),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.edit_outlined,
                  color: Color(0xFF6B7280),
                  size: 20,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EditTaskScreen(task: task),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                  size: 20,
                ),
                onPressed: () => _deleteTask(task.id),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
