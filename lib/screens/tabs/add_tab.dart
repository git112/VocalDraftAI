import 'package:flutter/material.dart';
import '../../services/database_service.dart';
import '../../models/task_model.dart';
import '../../services/voice_service.dart';
import '../../services/ai_service.dart';
import 'package:uuid/uuid.dart';

import '../../services/notification_service.dart';

class AddTab extends StatefulWidget {
  const AddTab({super.key});

  @override
  State<AddTab> createState() => _AddTabState();
}

class _AddTabState extends State<AddTab> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _titleFocusNode = FocusNode();
  final VoiceService _voiceService = VoiceService();
  final DatabaseService _dbService = DatabaseService();
  final AiService _aiService = AiService();
  final NotificationService _notifService = NotificationService();

  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  bool _isHighPriority = false;
  String _selectedCategory = 'Work';
  final List<String> _categories = ['Work', 'Personal', 'Shopping', 'Health'];
  bool _isVoiceInitialized = false;
  bool _isAiLoading = false;

  @override
  void initState() {
    super.initState();
    _initVoice();
    _titleFocusNode.addListener(() {
      if (!_titleFocusNode.hasFocus) {
        _autoFillDetails();
      }
    });
  }

  @override
  void dispose() {
    _titleFocusNode.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _initVoice() async {
    _isVoiceInitialized = await _voiceService.initVoice();
  }

  List<Map<String, dynamic>> _pendingTasks = [];

  Future<void> _autoFillDetails() async {
    if (_titleController.text.trim().isEmpty) return;

    setState(() => _isAiLoading = true);
    final results = await _aiService.enrichTask(_titleController.text);

    if (results != null && results.isNotEmpty && mounted) {
      _pendingTasks = results;
      final firstTask = results.first;

      setState(() {
        if (_descriptionController.text.isEmpty) {
          _descriptionController.text =
              firstTask['description']?.toString() ?? '';
        }
        _isHighPriority = (firstTask['priority']?.toString() == 'high');

        if (firstTask['time'] != null) {
          try {
            final parts = firstTask['time'].toString().split(':');
            _selectedTime = TimeOfDay(
              hour: int.parse(parts[0]),
              minute: int.parse(parts[1]),
            );
          } catch (_) {}
        }

        if (firstTask['date'] != null) {
          try {
            _selectedDate = DateTime.parse(firstTask['date'].toString());
          } catch (_) {}
        }

        if (firstTask['category'] != null &&
            _categories.contains(firstTask['category'].toString())) {
          _selectedCategory = firstTask['category'].toString();
        }
      });

      if (results.length > 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'AI detected ${results.length} tasks and drafted them.',
            ),
            backgroundColor: Colors.blueAccent,
          ),
        );
      }
    }
    setState(() => _isAiLoading = false);
  }

  void _startDictation(TextEditingController controller) {
    if (!_isVoiceInitialized) return;

    _voiceService.startListening((text) {
      setState(() {
        controller.text = text;
        if (controller == _titleController) {
          _autoFillDetails();
        }
      });
    });

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        height: 180,
        child: Column(
          children: [
            const Icon(Icons.mic, size: 40, color: Colors.blue),
            const SizedBox(height: 12),
            const Text(
              'Recording...',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            const Spacer(),
            TextButton(
              onPressed: () {
                _voiceService.stopListening();
                Navigator.pop(context);
              },
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    ).then((_) => _voiceService.stopListening());
  }

  Future<void> _saveTask() async {
    if (_formKey.currentState!.validate()) {
      final title = _titleController.text;
      final description = _descriptionController.text;

      // Call Priority Auto-Scorer
      final score = await _aiService.getPriorityScore(title, description);

      final task = TaskModel(
        id: Uuid().v4(),
        title: title,
        description: description,
        category: _selectedCategory,
        date: _selectedDate,
        status: false,
        createdAt: DateTime.now(),
        isHighPriority: _isHighPriority,
        priorityScore: score,
      );

      await _dbService.createTask(task);
      await _notifService.scheduleTaskReminder(task.id, task.title, task.date);
      if (mounted) {
        _titleController.clear();
        _descriptionController.clear();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task saved successfully')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Text(
                'Add Task',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Task Title',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildTextField(
              'What needs to be done?',
              controller: _titleController,
              focusNode: _titleFocusNode,
              showMic: true,
              onMicTap: () => _startDictation(_titleController),
              validator: (val) => val!.isEmpty ? 'Please enter a title' : null,
            ),
            if (_isAiLoading)
              const Padding(
                padding: EdgeInsets.only(top: 8.0),
                child: LinearProgressIndicator(
                  backgroundColor: Colors.transparent,
                  color: Colors.blue,
                ),
              ),
            const SizedBox(height: 24),
            const Text(
              'Description',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildTextField(
              'Tap to add details...',
              controller: _descriptionController,
              maxLines: 4,
              showMic: true,
              onMicTap: () => _startDictation(_descriptionController),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'High Priority',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Switch(
                  value: _isHighPriority,
                  onChanged: (value) {
                    setState(() {
                      _isHighPriority = value;
                    });
                  },
                  activeColor: Colors.blue,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Category',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF1F2937).withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.05)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedCategory,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF1F2937),
                  style: const TextStyle(color: Colors.white),
                  items: _categories.map((String category) {
                    return DropdownMenuItem<String>(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedCategory = newValue!;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildSelectorCard(
              'Select Date',
              '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
              Icons.calendar_today_outlined,
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() => _selectedDate = picked);
                }
              },
            ),
            const SizedBox(height: 16),
            _buildSelectorCard(
              'Select Time',
              _selectedTime.format(context),
              Icons.access_time,
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: _selectedTime,
                );
                if (picked != null) {
                  setState(() => _selectedTime = picked);
                }
              },
            ),
            const SizedBox(height: 48),
            ElevatedButton(
              onPressed: _saveTask,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E56F5),
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Save Task',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: TextButton(
                onPressed: () {},
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: Color(0xFF6B7280), fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    String hint, {
    int maxLines = 1,
    bool showMic = false,
    TextEditingController? controller,
    FocusNode? focusNode,
    VoidCallback? onMicTap,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1F2937).withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
          suffixIcon: showMic
              ? GestureDetector(
                  onTap: onMicTap,
                  child: const Icon(Icons.mic, color: Colors.blue),
                )
              : null,
        ),
        validator: validator,
      ),
    );
  }

  Widget _buildSelectorCard(
    String title,
    String value,
    IconData icon, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF1F2937).withOpacity(0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: Colors.blue, size: 20),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 12,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const Spacer(),
            const Icon(Icons.chevron_right, color: Color(0xFF6B7280)),
          ],
        ),
      ),
    );
  }
}
