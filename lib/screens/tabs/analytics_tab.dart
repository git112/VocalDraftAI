import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/task_model.dart';
import '../../services/database_service.dart';
import '../../services/ai_service.dart';
import 'package:intl/intl.dart';

class AnalyticsTab extends StatefulWidget {
  const AnalyticsTab({super.key});

  @override
  State<AnalyticsTab> createState() => _AnalyticsTabState();
}

class _AnalyticsTabState extends State<AnalyticsTab> {
  final DatabaseService _dbService = DatabaseService();
  final AiService _aiService = AiService();
  String? _weeklyReport;
  bool _isLoadingReport = false;

  @override
  void initState() {
    super.initState();
    _fetchWeeklyReport();
  }

  Future<void> _fetchWeeklyReport() async {
    setState(() => _isLoadingReport = true);
    final tasks = await _dbService.getTasks().first;
    final lastWeekTasks = tasks.where((t) => 
      t.createdAt.isAfter(DateTime.now().subtract(const Duration(days: 7)))
    ).toList();
    
    if (lastWeekTasks.isEmpty) {
       setState(() => _isLoadingReport = false);
       return;
    }

    final report = await _aiService.generateWeeklyReport(
      lastWeekTasks.map((t) => t.toMap()).toList()
    );
    
    if (mounted) {
      setState(() {
        _weeklyReport = report;
        _isLoadingReport = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<TaskModel>>(
      stream: _dbService.getTasks(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final tasks = snapshot.data!;
        
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Productivity', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              _buildBarChart(tasks),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(child: _buildPieChart(tasks)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildStreakCounter(tasks)),
                ],
              ),
              const SizedBox(height: 32),
              _buildWeeklyReportCard(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBarChart(List<TaskModel> tasks) {
    // Last 7 days completion count
    final now = DateTime.now();
    final last7Days = List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));
    final data = last7Days.map((date) {
      final count = tasks.where((t) => 
        t.status && 
        t.date.day == date.day && 
        t.date.month == date.month && 
        t.date.year == date.year
      ).length;
      return count.toDouble();
    }).toList();

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: data.reduce((a, b) => a > b ? a : b) + 1,
          barGroups: data.asMap().entries.map((e) {
            return BarChartGroupData(
              x: e.key,
              barRods: [BarChartRodData(toY: e.value, color: Colors.blueAccent, width: 12)],
            );
          }).toList(),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, meta) {
                  final date = last7Days[val.toInt()];
                  return Text(DateFormat('E').format(date)[0], style: const TextStyle(color: Colors.grey, fontSize: 10));
                },
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }

  Widget _buildPieChart(List<TaskModel> tasks) {
    final high = tasks.where((t) => t.isHighPriority).length.toDouble();
    final normal = tasks.length - high;

    return Container(
      height: 150,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
      ),
      child: PieChart(
        PieChartData(
          sections: [
            PieChartSectionData(value: high, color: Colors.redAccent, title: 'High', radius: 40, titleStyle: const TextStyle(fontSize: 10, color: Colors.white)),
            PieChartSectionData(value: normal, color: Colors.blueAccent, title: 'Normal', radius: 40, titleStyle: const TextStyle(fontSize: 10, color: Colors.white)),
          ],
          sectionsSpace: 2,
          centerSpaceRadius: 20,
        ),
      ),
    );
  }

  Widget _buildStreakCounter(List<TaskModel> tasks) {
    // Simple streak logic: consecutive days with at least one completed task
    int streak = 0;
    DateTime checkDate = DateTime.now();
    while (true) {
      final hasCompleted = tasks.any((t) => 
        t.status && 
        t.date.day == checkDate.day && 
        t.date.month == checkDate.month && 
        t.date.year == checkDate.year
      );
      if (hasCompleted) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    return Container(
      height: 150,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.fireplace, color: Colors.orange, size: 40),
          const SizedBox(height: 8),
          Text('$streak Days', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const Text('Streak', style: TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildWeeklyReportCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1E56F5), Color(0xFF111827)]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text('Weekly AI Report', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 12),
          if (_isLoadingReport)
            const LinearProgressIndicator(color: Colors.white, backgroundColor: Colors.white24)
          else
            Text(_weeklyReport ?? 'Finish more tasks to generate a weekly report!', 
                 style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5)),
        ],
      ),
    );
  }
}
