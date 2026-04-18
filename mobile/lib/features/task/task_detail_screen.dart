import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/cache_service.dart';

class TaskDetailScreen extends StatefulWidget {
  final Map<String, dynamic> taskData;
  final CacheService cache;

  const TaskDetailScreen({super.key, required this.taskData, required this.cache});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  bool _accepted = false;

  void _acceptTask() {
    setState(() => _accepted = true);
    // TODO: call PATCH /api/v1/tasks/{task_id}/status with in_progress
    // TODO: open map_screen.dart with route to task lat/lng
  }

  void _completeTask() async {
    // TODO: call PATCH /api/v1/tasks/{task_id}/status with completed
    await widget.cache.clearActiveTask();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final task     = widget.taskData;
    final isCrit   = task['priority'] == 'critical';
    final accentColor = isCrit ? AppColors.critical : AppColors.primary;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: accentColor.withOpacity(0.5)),
                    ),
                    child: Text((task['priority'] ?? '').toString().toUpperCase(),
                      style: TextStyle(color: accentColor, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(task['task_title'] ?? 'Task',
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),

              // AI Reasoning
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.primary.withOpacity(0.15)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('AI DISPATCH REASON', style: TextStyle(color: AppColors.primary.withOpacity(0.6), fontSize: 10, letterSpacing: 2)),
                  const SizedBox(height: 6),
                  Text(task['ai_reasoning'] ?? '—',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5)),
                ]),
              ),
              const SizedBox(height: 16),

              // Emergency Contact
              if (task['emergency_contact'] != null)
                _InfoRow('Emergency Contact', task['emergency_contact']),

              const Spacer(),

              // CTA — swipe-to-confirm style (simplified as large tap button)
              if (!_accepted)
                ElevatedButton(
                  onPressed: _acceptTask,
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  child: const Text('ACCEPT & NAVIGATE', style: TextStyle(color: AppColors.background, fontWeight: FontWeight.bold, letterSpacing: 2)),
                )
              else
                ElevatedButton(
                  onPressed: _completeTask,
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary),
                  child: const Text('MARK COMPLETE', style: TextStyle(color: AppColors.background, fontWeight: FontWeight.bold, letterSpacing: 2)),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  const _InfoRow(this.label, this.value);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Text('$label: ', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
      ]),
    );
  }
}
