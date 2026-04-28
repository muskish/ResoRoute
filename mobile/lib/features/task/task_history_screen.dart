import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/cache_service.dart';
import '../../shared/widgets/priority_badge.dart';

class TaskHistoryScreen extends StatefulWidget {
  final CacheService cache;
  const TaskHistoryScreen({super.key, required this.cache});

  @override
  State<TaskHistoryScreen> createState() => _TaskHistoryScreenState();
}

class _TaskHistoryScreenState extends State<TaskHistoryScreen> {
  late List<Map<String, dynamic>> _tasks;

  @override
  void initState() {
    super.initState();
    _tasks = widget.cache.getCompletedTasks();
  }

  String _formatDate(String? isoString) {
    if (isoString == null) return '—';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      final h = dt.hour.toString().padLeft(2,'0');
      final m = dt.minute.toString().padLeft(2,'0');
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}  $h:$m';
    } catch (_) {
      return isoString;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'COMPLETED TASKS',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        actions: [
          if (_tasks.isNotEmpty)
            TextButton(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: AppColors.surface,
                    title: const Text('Clear History?', style: TextStyle(color: Colors.white)),
                    content: const Text('This will permanently delete all completed task history.', style: TextStyle(color: AppColors.textSecondary)),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL', style: TextStyle(color: AppColors.textSecondary))),
                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('CLEAR', style: TextStyle(color: AppColors.critical))),
                    ],
                  ),
                );
                if (confirm == true) {
                  await widget.cache.clearCompletedTasks();
                  setState(() => _tasks = []);
                }
              },
              child: const Text('CLEAR', style: TextStyle(color: AppColors.critical, fontSize: 12, letterSpacing: 1)),
            ),
        ],
      ),
      body: _tasks.isEmpty
          ? _buildEmpty()
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _tasks.length,
              itemBuilder: (ctx, i) => _TaskHistoryCard(
                task: _tasks[i],
                index: i,
                formatDate: _formatDate,
              ),
            ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: const Icon(Icons.check_circle_outline, color: AppColors.primary, size: 48),
          ),
          const SizedBox(height: 24),
          const Text('No Completed Tasks Yet', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Tasks you complete will appear here.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        ],
      ),
    );
  }
}

class _TaskHistoryCard extends StatelessWidget {
  final Map<String, dynamic> task;
  final int index;
  final String Function(String?) formatDate;

  const _TaskHistoryCard({required this.task, required this.index, required this.formatDate});

  @override
  Widget build(BuildContext context) {
    final priority    = task['priority'] as String? ?? 'medium';
    final title       = task['task_title'] as String? ?? 'Completed Task';
    final reasoning   = task['ai_reasoning'] as String? ?? '';
    final completedAt = task['_completedAt'] as String?;

    // Extract distance from reasoning
    final distMatch = RegExp(r'approximately ([\d.]+ km)').firstMatch(reasoning);
    final distance  = distMatch?.group(1);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Completed number badge
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.15),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                  ),
                  child: Center(
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                PriorityBadge(priority: priority),
                const Spacer(),
                // Completed checkmark
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle, size: 11, color: AppColors.primary),
                      SizedBox(width: 4),
                      Text('DONE', style: TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.access_time, size: 12, color: AppColors.textSecondary),
                const SizedBox(width: 5),
                Text(formatDate(completedAt), style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                if (distance != null) ...[
                  const SizedBox(width: 12),
                  const Icon(Icons.near_me, size: 12, color: AppColors.secondary),
                  const SizedBox(width: 4),
                  Text(distance, style: const TextStyle(color: AppColors.secondary, fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ],
            ),
            if (reasoning.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                reasoning,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 11, height: 1.5),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
