import 'dart:async';
import 'package:flutter/material.dart';
import 'package:battery_plus/battery_plus.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants.dart';
import '../../core/services/websocket_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/cache_service.dart';
import '../../core/services/api_service.dart';
import '../../core/services/connectivity_service.dart';
import '../../shared/widgets/pulse_indicator.dart';
import '../../shared/widgets/priority_badge.dart';
import '../task/task_detail_screen.dart';
import '../task/task_history_screen.dart';
import '../task/report_incident_screen.dart';
import '../profile/profile_screen.dart';
import 'package:resoroute_mobile/main.dart' show showDispatchNotification;

class VolunteerHomeScreen extends StatefulWidget {
  final String token;
  final String volunteerId;
  final CacheService cache;

  const VolunteerHomeScreen({
    super.key,
    required this.token,
    required this.volunteerId,
    required this.cache,
  });

  @override
  State<VolunteerHomeScreen> createState() => _VolunteerHomeScreenState();
}

class _VolunteerHomeScreenState extends State<VolunteerHomeScreen> {
  late final ApiService _api = ApiService(widget.cache);
  final _wsService       = WebSocketService();
  final _locService      = LocationService();
  final _connService     = ConnectivityService();
  final _battery         = Battery();
  Timer? _pingTimer;
  Timer? _reportPollTimer;   // polls pending reported tasks every 5s

  double _lat = 0, _lng = 0;
  int _batteryLevel = 100;
  String _status    = 'available';
  bool _isOnline    = true;
  Map<String, dynamic>? _activeTask;
  Map<String, dynamic>? _volunteerProfile;

  @override
  void initState() {
    super.initState();
    _activeTask = widget.cache.getActiveTask();
    
    // HARDCODED FALLBACK FOR CHROME WEB TESTING
    // (Overrides the 0,0 until native GPS kicks in)
    _lat = 19.0760;
    _lng = 72.8777;

    _loadBattery();       // Read real battery immediately — don't wait for first ping
    _loadProfile();
    _startLocationTracking();
    _connectWebSocket();
    _startPingLoop();
    _connService.checkOnline().then((v) => setState(() => _isOnline = v));
    _connService.listen(
      ws: _wsService,
      cache: widget.cache,
      volunteerId: widget.volunteerId,
      onStatusChange: (online) => setState(() => _isOnline = online),
    );
    _startReportPoll();   // poll pending reported tasks for status updates
  }

  Future<void> _loadBattery() async {
    final level = await _battery.batteryLevel;
    if (mounted) setState(() => _batteryLevel = level);
  }

  Future<void> _loadProfile() async {
    if (widget.volunteerId.isEmpty) return;
    try {
      final profile = await _api.getVolunteer(widget.volunteerId);
      setState(() => _volunteerProfile = profile);
    } catch (_) {}
  }

  void _startReportPoll() {
    _reportPollTimer = Timer.periodic(const Duration(seconds: 6), (_) async {
      final reported = widget.cache.getReportedTasks();
      final pending  = reported.where((t) => t['status'] == 'pending').toList();
      if (pending.isEmpty) return;
      for (final t in pending) {
        final taskId = t['task_id'] as String?;
        if (taskId == null || taskId.isEmpty) continue;
        try {
          final data = await _api.getTaskStatus(taskId);
          if (data == null) continue;
          final newStatus = data['status'] as String? ?? 'pending';
          if (newStatus != 'pending') {
            final assignedId = data['assigned_volunteer_id'] as String?;
            // Fetch volunteer name if assigned
            String volunteerName = '';
            if (assignedId != null) {
              try {
                final v = await _api.getVolunteer(assignedId);
                volunteerName = v['name'] as String? ?? '';
              } catch (_) {}
            }
            await widget.cache.updateReportedTaskStatus(taskId, {
              'status': newStatus,
              'volunteer_name': volunteerName,
              'message': volunteerName.isNotEmpty
                  ? '✅ $volunteerName has been dispatched to your location.'
                  : '✅ A volunteer has been dispatched.',
            });
            if (mounted) setState(() {});
          }
        } catch (_) {}
      }
    });
  }

  void _startLocationTracking() {
    _locService.startTracking().listen((pos) {
      if (mounted) setState(() { _lat = pos.latitude; _lng = pos.longitude; });
    });
  }

  void _connectWebSocket() {
    _wsService.connect(
      volunteerId: widget.volunteerId,
      token: widget.token,
      onDispatch: (payload) async {
        await widget.cache.saveActiveTask(payload);
        if (mounted) setState(() { _activeTask = payload; _status = 'en_route'; });

        // Fire a system-level notification (works even when app is in background)
        final taskTitle = payload['task_title'] as String? ?? 'Emergency Dispatch';
        await showDispatchNotification(
          title: '🚨 DISPATCH — $taskTitle',
          body: 'You have been selected by the AI. Tap to view task details.',
        );

        // Polite notification banner (in-app, when app is open)
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('🚨 New Dispatch Assigned!'),
              backgroundColor: AppColors.primary,
              duration: const Duration(seconds: 10),
              action: SnackBarAction(
                label: 'VIEW TASK',
                textColor: AppColors.background,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TaskDetailScreen(
                        taskData: payload,
                        cache: widget.cache,
                        api: _api,
                        currentLat: _lat,
                        currentLng: _lng,
                      ),
                    ),
                  ).then((_) {
                    setState(() {
                      _activeTask = widget.cache.getActiveTask();
                      _status = _activeTask == null ? 'available' : 'en_route';
                    });
                  });
                },
              ),
            ),
          );
        }
      },
      onRawMessage: (event, data) async {
        // Reporter gets notified when their incident is picked up
        if (event == 'report_status_update') {
          final taskId = data['task_id'] as String?;
          if (taskId != null) {
            await widget.cache.updateReportedTaskStatus(taskId, {
              'status':         data['status'] ?? 'dispatched',
              'volunteer_name': data['volunteer_name'] ?? '',
              'eta_text':       data['eta_text'] ?? '',
              'message':        data['message'] ?? '',
            });
          }
          if (mounted) {
            setState(() {}); // rebuild to show updated My Reports card
            final msg = data['message'] as String? ?? 'Help is on the way!';
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('✅ $msg'),
                backgroundColor: const Color(0xFF00C853),
                duration: const Duration(seconds: 6),
              ),
            );
          }
        }
      },
    );
  }

  void _startPingLoop() {
    _pingTimer = Timer.periodic(AppConstants.pingInterval, (_) async {
      final level = await _battery.batteryLevel;
      if (mounted) setState(() => _batteryLevel = level);

      if (_isOnline) {
        _wsService.sendLocationUpdate(
          volunteerId: widget.volunteerId,
          lat: _lat, lng: _lng,
          battery: _batteryLevel,
          status: _status,
        );
      } else {
        // Offline — queue the ping to flush when connectivity returns
        await widget.cache.queuePing({
          'lat': _lat, 'lng': _lng,
          'battery': _batteryLevel,
          'status': _status,
        });
        debugPrint('[Ping] Offline — queued (total: ${widget.cache.getPendingPings().length})');
      }
    });
  }

  @override
  void dispose() {
    _pingTimer?.cancel();
    _reportPollTimer?.cancel();
    _wsService.dispose();
    _locService.dispose();
    _connService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Column(
            children: [
              // Offline banner
              if (!_isOnline)
                Container(
                  width: double.infinity,
                  color: AppColors.critical.withValues(alpha: 0.9),
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                  child: const Row(
                    children: [
                      Icon(Icons.wifi_off, color: Colors.white, size: 14),
                      SizedBox(width: 8),
                      Text('Offline — pings queued', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              _statusBar,
              Expanded(
                child: _activeTask != null
                    ? _activeTaskSection(
                        task: _activeTask!,
                        onOpenTask: _openActiveTask,
                      )
                    : _idleSection,
              ),
            ],
          ),
        ),
      ),
      // Report Incident FAB
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ReportIncidentScreen(
              api: _api,
              cache: widget.cache,
              currentLat: _lat,
              currentLng: _lng,
            ),
          ),
        ),
        backgroundColor: AppColors.critical,
        icon: const Icon(Icons.add_alert, color: Colors.white),
        label: const Text('REPORT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1)),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      title: RichText(
        text: const TextSpan(children: [
          TextSpan(text: 'RESO', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, letterSpacing: 3, fontSize: 16)),
          TextSpan(text: 'ROUTE', style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold, letterSpacing: 3, fontSize: 16)),
        ]),
      ),
      actions: [
        // Battery
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _batteryLevel < 20 ? Icons.battery_alert : Icons.battery_full,
                color: _batteryLevel < 20 ? AppColors.critical : AppColors.primary,
                size: 16,
              ),
              const SizedBox(width: 3),
              Text('$_batteryLevel%', style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
              const SizedBox(width: 8),
            ],
          ),
        ),
        // History
        IconButton(
          icon: const Icon(Icons.history, color: AppColors.textSecondary),
          tooltip: 'Task History',
          onPressed: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => TaskHistoryScreen(cache: widget.cache),
          )),
        ),
        // Profile
        IconButton(
          icon: const Icon(Icons.person_outline, color: AppColors.textSecondary),
          onPressed: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => ProfileScreen(
              volunteerData: _volunteerProfile ?? {'name': 'Volunteer', 'email': '', 'phone': '', 'skills': [], 'status': _status},
              cache: widget.cache,
              api: _api,
            ),
          )),
        ),
      ],
    );
  }

  Widget get _statusBar {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.primary.withValues(alpha: 0.1))),
      ),
      child: Row(
        children: [
          PulseIndicator(
            color: _status == 'available' ? AppColors.primary
                : _status == 'en_route'  ? AppColors.warning
                : AppColors.secondary,
          ),
          const SizedBox(width: 10),
          Text(
            _status.replaceAll('_', ' ').toUpperCase(),
            style: TextStyle(
              color: _status == 'available' ? AppColors.primary
                  : _status == 'en_route'  ? AppColors.warning
                  : AppColors.secondary,
              fontWeight: FontWeight.w700, fontSize: 12, letterSpacing: 2,
            ),
          ),
          const Spacer(),
          Text(
            'GPS ${_lat == 0 ? "acquiring…" : "${_lat.toStringAsFixed(4)}, ${_lng.toStringAsFixed(4)}"}',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget get _idleSection {
    final reportedTasks = widget.cache.getReportedTasks();
    return SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(height: 40),
          // Radar pulse icon
          Container(
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  blurRadius: 50, spreadRadius: 20,
                )
              ],
            ),
            child: const Icon(Icons.radar, color: AppColors.primary, size: 80),
          ),
          const SizedBox(height: 20),
          const Text('Awaiting Dispatch',
            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          const SizedBox(height: 8),
          const Text('Active GPS telemetry is secured.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const Text('Monitoring secured frequencies for tasks.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 30),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _QuickStatRow(lat: _lat, lng: _lng, battery: _batteryLevel),
          ),
          // My Reports section — always shown
          _MyReportsSection(tasks: reportedTasks),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _activeTaskSection({required Map<String, dynamic> task, required VoidCallback onOpenTask}) {
    final reportedTasks = widget.cache.getReportedTasks();
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('ACTIVE TASK', style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 2.5)),
          const SizedBox(height: 12),
          _ActiveTaskCard(task: task, onTap: onOpenTask),
          const SizedBox(height: 20),
          const Text('QUICK STATS', style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 2.5)),
          const SizedBox(height: 12),
          _QuickStatRow(lat: _lat, lng: _lng, battery: _batteryLevel),
          // My Reports — always shown even when there's an active task
          Expanded(
            child: SingleChildScrollView(
              child: _MyReportsSection(tasks: reportedTasks),
            ),
          ),
        ],
      ),
    );
  }

  void _openActiveTask() {
    if (_activeTask == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TaskDetailScreen(
          taskData: _activeTask!,
          cache: widget.cache,
          api: _api,
          currentLat: _lat,
          currentLng: _lng,
        ),
      ),
    ).then((result) {
      // If volunteer completed the task, clear the card from home screen
      if (result == 'completed') {
        setState(() {
          _activeTask = null;
          _status = 'available';
        });
      } else {
        // Refresh from cache in case they accepted (so _accepted flag is restored on re-open)
        setState(() {
          _activeTask = widget.cache.getActiveTask();
        });
      }
    });
  }
}

// ── Sub-widgets ────────────────────────────────────────────

class _ActiveTaskCard extends StatelessWidget {
  final Map<String, dynamic> task;
  final VoidCallback onTap;
  const _ActiveTaskCard({required this.task, required this.onTap});

  // Extract distance string from reasoning text e.g. "approximately 2.3 km"
  String? _extractDistance(String reasoning) {
    final match = RegExp(r'approximately ([\d.]+ km)').firstMatch(reasoning);
    return match?.group(1);
  }

  // Extract ETA string e.g. "about 8 minute(s) away"
  String? _extractEta(String reasoning) {
    final match = RegExp(r'(less than a minute away|about [\d]+ (?:minute|hour)(?:s)? away)').firstMatch(reasoning);
    return match?.group(1);
  }

  @override
  Widget build(BuildContext context) {
    final priority  = task['priority'] as String? ?? 'medium';
    final isCrit    = priority == 'critical';
    final reasoning = task['ai_reasoning'] as String? ?? '';
    final distance  = _extractDistance(reasoning);
    final eta       = _extractEta(reasoning);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: (isCrit ? AppColors.critical : AppColors.primary).withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PriorityBadge(priority: priority),
                const Spacer(),
                const Icon(Icons.arrow_forward_ios, color: AppColors.textSecondary, size: 14),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              task['task_title'] as String? ?? 'Task',
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
            ),
            // Distance + ETA chips
            if (distance != null || eta != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  if (distance != null)
                    _InfoChip(icon: Icons.near_me, label: distance, color: AppColors.secondary),
                  if (eta != null)
                    _InfoChip(icon: Icons.access_time, label: eta, color: AppColors.warning),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Text(
              reasoning,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.6),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _InfoChip({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}


class _QuickStatRow extends StatelessWidget {
  final double lat, lng;
  final int battery;
  const _QuickStatRow({required this.lat, required this.lng, required this.battery});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatTile(label: 'Latitude',  value: lat == 0 ? '—' : lat.toStringAsFixed(5)),
        const SizedBox(width: 10),
        _StatTile(label: 'Longitude', value: lng == 0 ? '—' : lng.toStringAsFixed(5)),
        const SizedBox(width: 10),
        _StatTile(label: 'Battery',   value: '$battery%', accent: battery < 20),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label, value;
  final bool accent;
  const _StatTile({required this.label, required this.value, this.accent = false});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              (accent ? AppColors.critical : AppColors.primary).withValues(alpha: 0.1),
              AppColors.surface,
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border(top: BorderSide(color: accent ? AppColors.critical : AppColors.primary, width: 2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 1.5)),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(
              color: accent ? AppColors.critical : Colors.white,
              fontSize: 14, fontWeight: FontWeight.bold,
            )),
          ],
        ),
      ),
    );
  }
}

// ── My Reports Section ─────────────────────────────────────
class _MyReportsSection extends StatelessWidget {
  final List<Map<String, dynamic>> tasks;
  const _MyReportsSection({required this.tasks});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.campaign_outlined, color: AppColors.warning, size: 14),
              SizedBox(width: 6),
              Text('MY REPORTS', style: TextStyle(color: AppColors.warning, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 10),
          if (tasks.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
              ),
              child: const Column(
                children: [
                  Icon(Icons.campaign_outlined, color: AppColors.textSecondary, size: 32),
                  SizedBox(height: 10),
                  Text('No reports filed yet',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                  SizedBox(height: 4),
                  Text('Tap the red REPORT button below to report an incident.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.5)),
                ],
              ),
            )
          else
            ...tasks.map((t) => _ReportStatusCard(task: t)),
        ],
      ),
    );
  }
}

class _ReportStatusCard extends StatelessWidget {
  final Map<String, dynamic> task;
  const _ReportStatusCard({required this.task});

  @override
  Widget build(BuildContext context) {
    final status        = task['status'] as String? ?? 'pending';
    final title         = task['task_title'] as String? ?? 'Incident';
    final message       = task['message']  as String? ?? 'Waiting for AI dispatch…';
    final volunteerName = task['volunteer_name'] as String? ?? '';
    final etaText       = task['eta_text'] as String? ?? '';
    final isDispatched  = status == 'dispatched';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDispatched
              ? const Color(0xFF00C853).withValues(alpha: 0.5)
              : AppColors.warning.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isDispatched ? Icons.check_circle : Icons.pending_outlined,
                color: isDispatched ? const Color(0xFF00C853) : AppColors.warning,
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDispatched
                      ? const Color(0xFF00C853).withValues(alpha: 0.1)
                      : AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isDispatched ? 'DISPATCHED' : 'PENDING',
                  style: TextStyle(
                    color: isDispatched ? const Color(0xFF00C853) : AppColors.warning,
                    fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(message,
            style: TextStyle(
              color: isDispatched ? const Color(0xFF00C853) : AppColors.textSecondary,
              fontSize: 12, height: 1.4,
            ),
          ),
          if (isDispatched && volunteerName.isNotEmpty) ...[  
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.directions_run, color: AppColors.secondary, size: 14),
                const SizedBox(width: 6),
                Text('$volunteerName is on the way',
                  style: const TextStyle(color: AppColors.secondary, fontSize: 12, fontWeight: FontWeight.w500)),
                if (etaText.isNotEmpty) ...[  
                  const Text(' · ', style: TextStyle(color: AppColors.textSecondary)),
                  Text('ETA $etaText',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
