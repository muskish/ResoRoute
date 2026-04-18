import 'dart:async';
import 'package:flutter/material.dart';
import 'package:battery_plus/battery_plus.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants.dart';
import '../../core/services/websocket_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/cache_service.dart';
import '../task/task_detail_screen.dart';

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
  final _wsService  = WebSocketService();
  final _locService = LocationService();
  final _battery    = Battery();
  Timer? _pingTimer;

  double _lat = 0, _lng = 0;
  int _batteryLevel = 100;
  String _status = 'available';
  Map<String, dynamic>? _activeTask;

  @override
  void initState() {
    super.initState();
    _activeTask = widget.cache.getActiveTask();
    _startLocationTracking();
    _connectWebSocket();
    _startPingLoop();
  }

  void _startLocationTracking() {
    _locService.startTracking().listen((pos) {
      setState(() { _lat = pos.latitude; _lng = pos.longitude; });
    });
  }

  void _connectWebSocket() {
    _wsService.connect(
      volunteerId: widget.volunteerId,
      token: widget.token,
      onDispatch: (payload) {
        // Save to offline cache immediately
        widget.cache.saveActiveTask(payload);
        setState(() => _activeTask = payload);

        // Navigate to task detail
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TaskDetailScreen(taskData: payload, cache: widget.cache),
            ),
          );
        }
      },
    );
  }

  void _startPingLoop() {
    _pingTimer = Timer.periodic(AppConstants.pingInterval, (_) async {
      _batteryLevel = await _battery.batteryLevel;
      _wsService.sendLocationUpdate(
        volunteerId: widget.volunteerId,
        lat: _lat,
        lng: _lng,
        battery: _batteryLevel,
        status: _status,
      );
    });
  }

  @override
  void dispose() {
    _pingTimer?.cancel();
    _wsService.dispose();
    _locService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: RichText(
          text: TextSpan(
            children: [
              TextSpan(text: 'RESO', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, letterSpacing: 3)),
              TextSpan(text: 'ROUTE', style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold, letterSpacing: 3)),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(Icons.battery_full, color: _batteryLevel < 20 ? AppColors.critical : AppColors.primary, size: 16),
                const SizedBox(width: 4),
                Text('$_batteryLevel%', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primary.withOpacity(0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Text(_status.toUpperCase(), style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 13, letterSpacing: 1.5)),
                ],
              ),
            ),
            const SizedBox(height: 32),

            if (_activeTask != null) ...[
              Text('ACTIVE TASK', style: TextStyle(color: AppColors.textSecondary, fontSize: 11, letterSpacing: 2)),
              const SizedBox(height: 8),
              _ActiveTaskCard(task: _activeTask!),
            ] else ...[
              Center(
                child: Column(
                  children: [
                    const SizedBox(height: 60),
                    Icon(Icons.radar, color: AppColors.primary.withOpacity(0.4), size: 64),
                    const SizedBox(height: 16),
                    Text('Awaiting dispatch…', style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text('GPS active · Monitoring for tasks', style: TextStyle(color: AppColors.textSecondary.withOpacity(0.6), fontSize: 12)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActiveTaskCard extends StatelessWidget {
  final Map<String, dynamic> task;
  const _ActiveTaskCard({required this.task});

  @override
  Widget build(BuildContext context) {
    final isPriorityCritical = task['priority'] == 'critical';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isPriorityCritical ? AppColors.critical.withOpacity(0.6) : AppColors.primary.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isPriorityCritical ? AppColors.critical : AppColors.primary).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  (task['priority'] ?? 'unknown').toString().toUpperCase(),
                  style: TextStyle(color: isPriorityCritical ? AppColors.critical : AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(task['task_title'] ?? 'Unknown Task', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(task['ai_reasoning'] ?? '', style: TextStyle(color: AppColors.textSecondary, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
