import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../services/database_service.dart';
import '../models/task_model.dart';
import '../services/ai_service.dart';

class EditTaskScreen extends StatefulWidget {
  final TaskModel task;
  const EditTaskScreen({super.key, required this.task});

  @override
  State<EditTaskScreen> createState() => _EditTaskScreenState();
}

class _EditTaskScreenState extends State<EditTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  final _chatController = TextEditingController();
  late DateTime _selectedDate;
  final DatabaseService _dbService = DatabaseService();
  final AiService _aiService = AiService();

  List<String> _subtasks = [];
  bool _isBreakingDown = false;
  bool _isProcessingChat = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task.title);
    _descriptionController = TextEditingController(
      text: widget.task.description,
    );
    _selectedDate = widget.task.date;
  }

  void _shareTask() {
    final text = """
    📌 Task: ${_titleController.text}
    📝 Description: ${_descriptionController.text}
    📅 Due: ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}
    🚀 Priority: ${widget.task.isHighPriority ? 'High' : 'Normal'}
    """;
    Share.share(text);
  }

  Future<void> _breakItDown() async {
    setState(() => _isBreakingDown = true);
    final subtasks = await _aiService.breakDownTask(
      _titleController.text,
      _descriptionController.text,
    );
    if (mounted && subtasks != null) {
      setState(() {
        _subtasks = subtasks;
        _isBreakingDown = false;
      });
    }
  }

  Future<void> _processChat(String command) async {
    if (command.isEmpty) return;
    setState(() => _isProcessingChat = true);

    final currentTaskMap = widget.task
        .copyWith(
          title: _titleController.text,
          description: _descriptionController.text,
          date: _selectedDate,
        )
        .toMap();

    final updatedMap =
        await _aiService.naturalLanguageEdit(currentTaskMap, command);

    if (mounted && updatedMap != null) {
      setState(() {
        _titleController.text = updatedMap['title'] ?? _titleController.text;
        _descriptionController.text =
            updatedMap['description'] ?? _descriptionController.text;
        if (updatedMap['date'] != null) {
          _selectedDate = DateTime.parse(updatedMap['date']);
        }
        _chatController.clear();
        _isProcessingChat = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _updateTask() async {
    if (_formKey.currentState!.validate()) {
      final updatedTask = widget.task.copyWith(
        title: _titleController.text,
        description: _descriptionController.text,
        date: _selectedDate,
      );

      await _dbService.updateTask(updatedTask);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task updated successfully')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        title: const Text('Edit Task'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: Colors.blueAccent),
            onPressed: _shareTask,
          ),
          IconButton(
            icon: const Icon(Icons.check, color: Colors.blueAccent),
            onPressed: _updateTask,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _titleController,
                style: const TextStyle(color: Colors.white, fontSize: 18),
                decoration: const InputDecoration(
                  labelText: 'Task Title',
                  labelStyle: TextStyle(color: Color(0xFF6B7280)),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF1F2937)),
                  ),
                ),
                validator: (val) =>
                    val!.isEmpty ? 'Please enter a title' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                style: const TextStyle(color: Colors.white70),
                decoration: const InputDecoration(
                  labelText: 'Description',
                  labelStyle: TextStyle(color: Color(0xFF6B7280)),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF1F2937)),
                  ),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 24),
              ListTile(
                title: const Text(
                  'Deadline Date',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                  style: const TextStyle(color: Color(0xFF6B7280)),
                ),
                trailing: const Icon(Icons.calendar_today, color: Colors.blue),
                onTap: _pickDate,
              ),
              const SizedBox(height: 24),
              _buildAISection(),
              const SizedBox(height: 24),
              _buildChatSection(),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _updateTask,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Update Task',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAISection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.auto_awesome, color: Colors.blueAccent, size: 20),
            const SizedBox(width: 8),
            const Text(
              'AI Task Breakdown',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: _isBreakingDown ? null : _breakItDown,
              child: _isBreakingDown
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Break it down'),
            ),
          ],
        ),
        if (_subtasks.isNotEmpty)
          ..._subtasks.map((sub) => CheckboxListTile(
                title: Text(sub,
                    style: const TextStyle(color: Colors.white70, fontSize: 14)),
                value: false,
                onChanged: (_) {},
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
              )),
      ],
    );
  }

  Widget _buildChatSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Edit (AI Chat)',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _chatController,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'e.g., "move to Friday and make high priority"',
            hintStyle: const TextStyle(color: Colors.white24),
            filled: true,
            fillColor: const Color(0xFF111827),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            suffixIcon: _isProcessingChat
                ? const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : IconButton(
                    icon: const Icon(Icons.send, color: Colors.blueAccent),
                    onPressed: () => _processChat(_chatController.text),
                  ),
          ),
          onSubmitted: _processChat,
        ),
      ],
    );
  }
}
