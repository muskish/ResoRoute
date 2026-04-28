import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/cache_service.dart';
import '../../core/services/api_service.dart';
import '../../shared/widgets/priority_badge.dart';
import '../../shared/widgets/swipe_to_confirm.dart';
import '../map/map_screen.dart';
import 'package:battery_plus/battery_plus.dart';

class TaskDetailScreen extends StatefulWidget {
  final Map<String, dynamic> taskData;
  final CacheService cache;
  final ApiService api;
  final double currentLat;
  final double currentLng;

  const TaskDetailScreen({
    super.key,
    required this.taskData,
    required this.cache,
    required this.api,
    required this.currentLat,
    required this.currentLng,
  });

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  bool _accepting = false;
  bool _accepted  = false;

  @override
  void initState() {
    super.initState();
    // Restore accepted state — if task_id in cache matches, user already accepted
    final cached = widget.cache.getActiveTask();
    final thisId = widget.taskData['task_id'] as String?;
    if (cached != null && cached['task_id'] == thisId && cached['_accepted'] == true) {
      _accepted = true;
    }
  }

  Future<void> _acceptTask() async {
    final batteryLevel = await Battery().batteryLevel;
    if (batteryLevel < 20) {
      if (!mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Row(children: [Icon(Icons.battery_alert, color: AppColors.critical), SizedBox(width: 8), Text('Low Battery', style: TextStyle(color: AppColors.critical))]),
          content: Text('Your battery is at $batteryLevel%. Are you sure you want to accept this task? You may drop offline mid-rescue.', style: const TextStyle(color: Colors.white)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL', style: TextStyle(color: AppColors.textSecondary))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ACCEPT ANYWAY', style: TextStyle(color: AppColors.critical))),
          ],
        ),
      );
      if (confirm != true) return;
    }

    final taskId = widget.taskData['task_id'] as String?;
    setState(() => _accepting = true);
    try {
      if (taskId != null) {
        await widget.api.updateTaskStatus(taskId, 'in_progress');
      }
      // Persist accepted flag so revisiting this screen shows swipe-to-complete
      final updatedTask = Map<String, dynamic>.from(widget.taskData);
      updatedTask['_accepted'] = true;
      await widget.cache.saveActiveTask(updatedTask);
      setState(() { _accepted = true; _accepting = false; });

      // Navigate to map with full route
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MapScreen(
              taskData: widget.taskData,
              currentLat: widget.currentLat,
              currentLng: widget.currentLng,
              api: widget.api,
            ),
          ),
        ).then((result) {
          if (result == 'completed') _completeTask();
        });
      }
    } catch (e) {
      setState(() => _accepting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: AppColors.critical),
        );
      }
    }
  }

  Future<void> _completeTask() async {
    final taskId = widget.taskData['task_id'] as String?;
    try {
      if (taskId != null) await widget.api.updateTaskStatus(taskId, 'completed');
    } catch (_) {}
    // Save to history before clearing
    await widget.cache.saveCompletedTask(widget.taskData);
    await widget.cache.clearActiveTask();
    // Pop with 'completed' so VolunteerHomeScreen removes the active task card
    if (mounted) Navigator.pop(context, 'completed');
  }

  @override
  Widget build(BuildContext context) {
    final task     = widget.taskData;
    final priority = task['priority'] as String? ?? 'medium';
    final isCrit   = priority == 'critical';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 16),
                    ),
                  ),
                  const Spacer(),
                  PriorityBadge(priority: priority),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      task['task_title'] as String? ?? 'Task',
                      style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, height: 1.2),
                    ),
                    const SizedBox(height: 20),

                    // AI Reasoning box
                    _GlassCard(
                      label: 'AI DISPATCH REASON',
                      labelColor: AppColors.primary.withValues(alpha: 0.6),
                      child: Text(
                        task['ai_reasoning'] as String? ?? 'No reasoning available.',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.6),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Location
                    if (task['lat'] != null && task['lng'] != null)
                      _GlassCard(
                        label: 'LOCATION',
                        labelColor: AppColors.secondary.withValues(alpha: 0.6),
                        child: Row(
                          children: [
                            const Icon(Icons.location_on, color: AppColors.secondary, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              '${(task['lat'] as num).toStringAsFixed(5)}, ${(task['lng'] as num).toStringAsFixed(5)}',
                              style: const TextStyle(color: Colors.white, fontSize: 13, fontFamily: 'monospace'),
                            ),
                          ],
                        ),
                      ),

                    if (task['lat'] != null) const SizedBox(height: 14),

                    // Reported by
                    if ((task['reported_by'] as String?)?.isNotEmpty == true)
                      _GlassCard(
                        label: 'REPORTED BY',
                        labelColor: AppColors.warning.withValues(alpha: 0.7),
                        child: Row(
                          children: [
                            const Icon(Icons.person, color: AppColors.warning, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              task['reported_by'] as String,
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.warning.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                              ),
                              child: const Text('COORDINATOR', style: TextStyle(color: AppColors.warning, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
                            ),
                          ],
                        ),
                      ),

                    if ((task['reported_by'] as String?)?.isNotEmpty == true) const SizedBox(height: 14),

                    // Emergency contact
                    if (task['emergency_contact'] != null && (task['emergency_contact'] as String).isNotEmpty)
                      _GlassCard(
                        label: 'EMERGENCY CONTACT',
                        labelColor: AppColors.warning.withValues(alpha: 0.7),
                        child: Row(
                          children: [
                            const Icon(Icons.phone, color: AppColors.warning, size: 16),
                            const SizedBox(width: 8),
                            Text(task['emergency_contact'] as String,
                              style: const TextStyle(color: Colors.white, fontSize: 14)),
                          ],
                        ),
                      ),

                    if (isCrit) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.critical.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.critical.withValues(alpha: 0.4)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: AppColors.critical, size: 18),
                            SizedBox(width: 8),
                            Expanded(child: Text('Critical priority — immediate response required',
                              style: TextStyle(color: AppColors.critical, fontSize: 12))),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),

            // Bottom CTA
            Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).padding.bottom + 20),
              child: _accepted
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Navigate button — always available after accepting
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MapScreen(
                                  taskData: widget.taskData,
                                  currentLat: widget.currentLat,
                                  currentLng: widget.currentLng,
                                  api: widget.api,
                                ),
                              ),
                            ).then((result) {
                              if (result == 'completed') _completeTask();
                            });
                          },
                          icon: const Icon(Icons.navigation, color: AppColors.background, size: 18),
                          label: const Text('NAVIGATE TO SCENE',
                              style: TextStyle(color: AppColors.background, fontWeight: FontWeight.bold, letterSpacing: 1.5, fontSize: 13)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isCrit ? AppColors.critical : AppColors.primary,
                            minimumSize: const Size(double.infinity, 52),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Swipe to complete
                        SwipeToConfirm(
                          label: 'SWIPE TO MARK COMPLETE',
                          color: AppColors.secondary,
                          onConfirmed: _completeTask,
                        ),
                      ],
                    )
                  : ElevatedButton(
                      onPressed: _accepting ? null : _acceptTask,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isCrit ? AppColors.critical : AppColors.primary,
                        minimumSize: const Size(double.infinity, 56),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _accepting
                          ? const SizedBox(width: 22, height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.background))
                          : const Text('ACCEPT & NAVIGATE',
                              style: TextStyle(color: AppColors.background, fontWeight: FontWeight.bold, letterSpacing: 2, fontSize: 14)),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  final String label;
  final Color labelColor;
  final Widget child;

  const _GlassCard({required this.label, required this.labelColor, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: labelColor, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
