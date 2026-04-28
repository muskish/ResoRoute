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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  blurRadius: 50,
                  spreadRadius: 20,
                )
              ],
            ),
            child: const Icon(Icons.radar, color: AppColors.primary, size: 80),
          ),
          const SizedBox(height: 30),
          const Text('Awaiting Dispatch', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          const SizedBox(height: 12),
          const Text('Active GPS telemetry is secured.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13, letterSpacing: 0.5)),
          const Text('Monitoring secured frequencies for tasks.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13, letterSpacing: 0.5)),
          const SizedBox(height: 50),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _QuickStatRow(lat: _lat, lng: _lng, battery: _batteryLevel),
          ),
        ],
      ),
    );
  }

  Widget _activeTaskSection({required Map<String, dynamic> task, required VoidCallback onOpenTask}) {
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
