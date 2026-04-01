import 'package:flutter/material.dart';
import '../../services/database_service.dart';
import '../../models/task_model.dart';
import '../../widgets/stat_card.dart';
import '../../services/ai_service.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final AiService _aiService = AiService();
  String? _dailyBriefing;
  bool _isLoadingBriefing = false;
  bool _showBriefing = true;

  @override
  void initState() {
    super.initState();
    _fetchDailyBriefing();
  }

  Future<void> _fetchDailyBriefing() async {
    setState(() => _isLoadingBriefing = true);
    final dbService = DatabaseService();
    // Get current tasks from stream's first value (simplified for now)
    final tasks = await dbService.getTasks().first;
    final taskMaps = tasks.map((t) => t.toMap()).toList();

    final briefing = await _aiService.generateDailyBriefing(taskMaps);
    if (mounted) {
      setState(() {
        _dailyBriefing = briefing;
        _isLoadingBriefing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final DatabaseService dbService = DatabaseService();

    return StreamBuilder<List<TaskModel>>(
      stream: dbService.getTasks(),
      builder: (context, snapshot) {
        final tasks = snapshot.data ?? [];
        final totalTasks = tasks.length;
        final completedTasks = tasks.where((t) => t.status).length;
        final progress =
            totalTasks > 0 ? (completedTasks / totalTasks * 100).toInt() : 0;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_showBriefing && (_isLoadingBriefing || _dailyBriefing != null))
                _buildBriefingCard(),
              const Text(
                'Ready to record?',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tap the microphone to start capturing your thoughts.',
                style: TextStyle(fontSize: 16, color: Color(0xFF6B7280)),
              ),
              const SizedBox(height: 40),
              // Large Microphone Button
              Center(
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1E56F5).withOpacity(0.2),
                        blurRadius: 40,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      // Handled by DashboardScreen
                    },
                    style: ElevatedButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(30),
                      backgroundColor: const Color(0xFF1E56F5),
                    ),
                    child: const Icon(Icons.mic, size: 70, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 48),
              Row(
                children: [
                  StatCard(
                    title: 'Total Tasks',
                    value: totalTasks.toString(),
                    icon: Icons.check_circle_outline,
                  ),
                  const SizedBox(width: 16),
                  StatCard(
                    title: 'Progress',
                    value: '$progress%',
                    icon: Icons.trending_up,
                  ),
                ],
              ),
              const SizedBox(height: 60),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBriefingCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E56F5).withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E56F5).withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Color(0xFF1E56F5), size: 20),
              const SizedBox(width: 8),
              const Text(
                'AI Daily Briefing',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white54, size: 18),
                onPressed: () => setState(() => _showBriefing = false),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_isLoadingBriefing)
            const LinearProgressIndicator(
              backgroundColor: Colors.transparent,
              color: Color(0xFF1E56F5),
            )
          else
            Text(
              _dailyBriefing ?? 'No briefing available.',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
        ],
      ),
    );
  }
}
