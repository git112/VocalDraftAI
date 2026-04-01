import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'tabs/home_tab.dart';
import 'tabs/tasks_tab.dart';
import 'tabs/add_tab.dart';
import 'tabs/settings_tab.dart';
import '../services/database_service.dart';
import '../services/voice_service.dart';
import '../services/ai_service.dart';
import '../providers/session_provider.dart';
import '../models/task_model.dart';
import 'tabs/analytics_tab.dart';
import 'tabs/settings_tab.dart';
import 'splash_screen.dart';

import '../services/notification_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  final VoiceService _voiceService = VoiceService();
  final DatabaseService _dbService = DatabaseService();
  final AiService _aiService = AiService();
  final NotificationService _notifService = NotificationService();
  bool _isVoiceInitialized = false;

  final List<Widget> _screens = const [
    HomeTab(),
    TasksTab(),
    AnalyticsTab(),
    SettingsTab(),
  ];

  @override
  void initState() {
    super.initState();
    _initVoice();
    _checkOverdueTasks();
  }

  Future<void> _checkOverdueTasks() async {
    final tasks = await _dbService.getTasks().first;
    final now = DateTime.now();
    final overdueCount = tasks.where((t) => !t.status && t.date.isBefore(now)).length;
    if (overdueCount > 0) {
      await _notifService.showOverdueAlert(overdueCount);
    }
  }

  Future<void> _initVoice() async {
    _isVoiceInitialized = await _voiceService.initVoice();
  }

  void _handleLogout() async {
    final session = Provider.of<SessionProvider>(context, listen: false);
    await session.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const SplashScreen()),
        (route) => false,
      );
    }
  }

  void _startVoiceInput() {
    if (!_isVoiceInitialized) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Voice not initialized')));
      return;
    }

    _voiceService.startListening((text) {
      _processVoiceText(text);
    });

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        height: 200,
        child: Column(
          children: [
            const Icon(Icons.mic, size: 48, color: Colors.blueAccent),
            const SizedBox(height: 16),
            const Text(
              'Listening...',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'Speak your tasks or commands clearly',
              style: TextStyle(color: Colors.white.withOpacity(0.6)),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: () {
                _voiceService.stopListening();
                Navigator.pop(context);
              },
              child: const Text('Stop'),
            ),
          ],
        ),
      ),
    ).then((_) => _voiceService.stopListening());
  }

  void _processVoiceText(String text) async {
    if (text.isEmpty) return;

    // VOICE COMMAND MODE
    final lowerText = text.toLowerCase();
    if (lowerText.contains('delete last task')) {
      final tasks = await _dbService.getTasks().first;
      if (tasks.isNotEmpty) {
        await _dbService.deleteTask(tasks.first.id);
        _showFeedback('Deleted last task');
      }
      return;
    } else if (lowerText.contains("mark all today's tasks done")) {
      final tasks = await _dbService.getTasks().first;
      final now = DateTime.now();
      for (var task in tasks) {
        if (task.date.year == now.year &&
            task.date.month == now.month &&
            task.date.day == now.day) {
          await _dbService.updateTask(task.copyWith(status: true));
        }
      }
      _showFeedback("Marked today's tasks as done");
      return;
    }

    // FULL VOICE-TO-TASK PIPELINE
    final aiTasks = await _aiService.enrichTask(text);
    if (aiTasks != null && aiTasks.isNotEmpty) {
      for (var taskData in aiTasks) {
        final task = TaskModel(
          id: const Uuid().v4(),
          title: taskData['title'] ?? 'New Task',
          description: taskData['description'] ?? '',
          date: taskData['date'] != null
              ? DateTime.parse(taskData['date'])
              : DateTime.now(),
          status: false,
          createdAt: DateTime.now(),
          isHighPriority: taskData['priority'] == 'high',
          source: 'voice',
          rawVoiceText: text,
        );
        await _dbService.createTask(task);
        await _notifService.scheduleTaskReminder(task.id, task.title, task.date);
      }

      if (mounted) {
        Navigator.pop(context);
        _showFeedback('Created ${aiTasks.length} tasks via voice');
      }
    }
  }

  void _showFeedback(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.blueAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: const Text(
          'VocalDraft AI',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      drawer: Drawer(
        backgroundColor: const Color(0xFF0B0F19),
        child: Column(
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Color(0xFF111827)),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.waves, color: Color(0xFF1E56F5), size: 48),
                    const SizedBox(height: 12),
                    const Text(
                      'VocalDraft AI',
                      style: TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ],
                ),
              ),
            ),
            _buildDrawerItem(Icons.home, 'Home', 0),
            _buildDrawerItem(Icons.list, 'Tasks', 1),
            _buildDrawerItem(Icons.bar_chart, 'Analytics', 2),
            _buildDrawerItem(Icons.settings, 'Settings', 3),
            const Spacer(),
            _buildDrawerItem(
              Icons.logout,
              'Logout',
              0,
              isDestructive: true,
              onTap: _handleLogout,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
      body: SafeArea(
        child: IndexedStack(index: _selectedIndex, children: _screens),
      ),
      bottomNavigationBar: Container(
        height: 90,
        decoration: BoxDecoration(
          color: const Color(0xFF0B0F19),
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(0.05)),
          ),
        ),
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(0, Icons.home_filled, 'Home'),
                _buildNavItem(1, Icons.list_alt, 'Tasks'),
                const SizedBox(width: 60),
                _buildNavItem(2, Icons.bar_chart, 'Stats'),
                _buildNavItem(3, Icons.settings, 'Settings'),
              ],
            ),
            Positioned(top: 0, child: _buildRecordButton()),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    bool isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isSelected
                ? const Color(0xFF1E56F5)
                : const Color(0xFF6B7280),
            size: 26,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isSelected
                  ? const Color(0xFF1E56F5)
                  : const Color(0xFF6B7280),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordButton() {
    return GestureDetector(
      onTap: _startVoiceInput,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E56F5),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E56F5).withOpacity(0.4),
                  blurRadius: 15,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: const Icon(Icons.mic, color: Colors.white, size: 32),
          ),
          const SizedBox(height: 4),
          const Text(
            'Record',
            style: TextStyle(
              color: Color(0xFF1E56F5),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(
    IconData icon,
    String label,
    int index, {
    bool isDestructive = false,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isDestructive ? Colors.red : const Color(0xFF6B7280),
      ),
      title: Text(
        label,
        style: TextStyle(color: isDestructive ? Colors.red : Colors.white),
      ),
      onTap:
          onTap ??
          () {
            Navigator.pop(context);
            setState(() => _selectedIndex = index);
          },
    );
  }
}
