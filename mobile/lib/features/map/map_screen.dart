import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import '../../core/theme/app_theme.dart';
import '../../core/constants.dart';
import '../../core/services/api_service.dart';
import '../../shared/widgets/priority_badge.dart';
import '../../shared/widgets/swipe_to_confirm.dart';

class MapScreen extends StatefulWidget {
  final Map<String, dynamic> taskData;
  final double currentLat;
  final double currentLng;
  final ApiService api;

  const MapScreen({
    super.key,
    required this.taskData,
    required this.currentLat,
    required this.currentLng,
    required this.api,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  bool _routeLoading = true;
  bool _completed = false;

  // Dark map JSON style — matches #0B0C10 palette
  static const String _darkMapStyle = '''[
    {"elementType":"geometry","stylers":[{"color":"#0B0C10"}]},
    {"elementType":"labels.text.fill","stylers":[{"color":"#64FFDA"}]},
    {"elementType":"labels.text.stroke","stylers":[{"color":"#0B0C10"}]},
    {"featureType":"road","elementType":"geometry","stylers":[{"color":"#1F2833"}]},
    {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#212a37"}]},
    {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#2c3e50"}]},
    {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0B1929"}]},
    {"featureType":"poi","stylers":[{"visibility":"off"}]},
    {"featureType":"transit","stylers":[{"visibility":"off"}]}
  ]''';

  @override
  void initState() {
    super.initState();
    _buildMarkers();
    _fetchRoute();
  }

  void _buildMarkers() {
    final taskLat = (widget.taskData['lat'] as num?)?.toDouble() ?? 0;
    final taskLng = (widget.taskData['lng'] as num?)?.toDouble() ?? 0;

    setState(() {
      _markers = {
        // Current volunteer position
        Marker(
          markerId: const MarkerId('volunteer'),
          position: LatLng(widget.currentLat, widget.currentLng),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: const InfoWindow(title: 'You'),
        ),
        // Task destination
        Marker(
          markerId: const MarkerId('task'),
          position: LatLng(taskLat, taskLng),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            widget.taskData['priority'] == 'critical'
                ? BitmapDescriptor.hueRed
                : BitmapDescriptor.hueYellow,
          ),
          infoWindow: InfoWindow(title: widget.taskData['task_title'] ?? 'Task'),
        ),
      };
    });
  }

  Future<void> _fetchRoute() async {
    // NOTE: Replace with your actual Maps API key in AppConstants
    const key = AppConstants.mapsApiKey;
    final taskLat = (widget.taskData['lat'] as num?)?.toDouble() ?? 0;
    final taskLng = (widget.taskData['lng'] as num?)?.toDouble() ?? 0;

    if (key.isEmpty) {
      // Fallback: draw straight line
      setState(() {
        _polylines = {
          Polyline(
            polylineId: const PolylineId('route'),
            color: AppColors.primary,
            width: 3,
            points: [
              LatLng(widget.currentLat, widget.currentLng),
              LatLng(taskLat, taskLng),
            ],
          ),
        };
        _routeLoading = false;
      });
      return;
    }

    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json'
        '?origin=${widget.currentLat},${widget.currentLng}'
        '&destination=$taskLat,$taskLng'
        '&mode=driving&key=$key',
      );
      final res = await http.get(url);
      final data = jsonDecode(res.body);

      if (data['routes'] != null && (data['routes'] as List).isNotEmpty) {
        final points = _decodePolyline(data['routes'][0]['overview_polyline']['points']);
        setState(() {
          _polylines = {
            Polyline(
              polylineId: const PolylineId('route'),
              color: AppColors.primary,
              width: 4,
              points: points,
            ),
          };
        });
      }
    } catch (_) {
      // Silent fail — straight line fallback already handled above
    } finally {
      setState(() => _routeLoading = false);
    }
  }

  List<LatLng> _decodePolyline(String encoded) {
    final result = <LatLng>[];
    int index = 0;
    int lat = 0, lng = 0;
    while (index < encoded.length) {
      int shift = 0, result0 = 0, b;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result0 |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      late int dLat = (result0 & 1) != 0 ? ~(result0 >> 1) : result0 >> 1;
      lat += dLat;

      shift = 0; result0 = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result0 |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      late int dLng = (result0 & 1) != 0 ? ~(result0 >> 1) : result0 >> 1;
      lng += dLng;

      result.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return result;
  }

  Future<void> _markComplete() async {
    final taskId = widget.taskData['task_id'] as String?;
    if (taskId == null) { Navigator.pop(context); return; }
    try {
      await widget.api.updateTaskStatus(taskId, 'completed');
    } catch (_) {}
    if (mounted) Navigator.pop(context, 'completed');
  }

  @override
  Widget build(BuildContext context) {
    final taskLat = (widget.taskData['lat'] as num?)?.toDouble() ?? 0;
    final taskLng = (widget.taskData['lng'] as num?)?.toDouble() ?? 0;
    final taskTitle = widget.taskData['task_title'] as String? ?? 'Task';
    final priority  = widget.taskData['priority'] as String? ?? 'medium';

    return Scaffold(
      body: Stack(
        children: [
          // Full-screen map
          GoogleMap(
            onMapCreated: (ctrl) {
              // Fit bounds to show both volunteer and task
              ctrl.animateCamera(CameraUpdate.newLatLngBounds(
                LatLngBounds(
                  southwest: LatLng(
                    [widget.currentLat, taskLat].reduce((a, b) => a < b ? a : b) - 0.005,
                    [widget.currentLng, taskLng].reduce((a, b) => a < b ? a : b) - 0.005,
                  ),
                  northeast: LatLng(
                    [widget.currentLat, taskLat].reduce((a, b) => a > b ? a : b) + 0.005,
                    [widget.currentLng, taskLng].reduce((a, b) => a > b ? a : b) + 0.005,
                  ),
                ),
                80,
              ));
            },
            initialCameraPosition: CameraPosition(
              target: LatLng(widget.currentLat, widget.currentLng),
              zoom: 14,
            ),
            style: _darkMapStyle,
            markers: _markers,
            polylines: _polylines,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
          ),

          // Route loading overlay
          if (_routeLoading)
            const Positioned(
              top: 60,
              left: 0, right: 0,
              child: Center(
                child: _RoutingChip(),
              ),
            ),

          // Back button
          Positioned(
            top: 48,
            left: 16,
            child: SafeArea(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
                ),
              ),
            ),
          ),

          // Bottom task card
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: _BottomTaskCard(
              title: taskTitle,
              priority: priority,
              completed: _completed,
              onComplete: () {
                setState(() => _completed = true);
                _markComplete();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutingChip extends StatelessWidget {
  const _RoutingChip();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 12, height: 12,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
          ),
          SizedBox(width: 8),
          Text('Calculating route…',
            style: TextStyle(color: AppColors.primary, fontSize: 12, letterSpacing: 1)),
        ],
      ),
    );
  }
}

class _BottomTaskCard extends StatelessWidget {
  final String title, priority;
  final bool completed;
  final VoidCallback onComplete;

  const _BottomTaskCard({
    required this.title,
    required this.priority,
    required this.completed,
    required this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: AppColors.primary.withValues(alpha: 0.2))),
      ),
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).padding.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              PriorityBadge(priority: priority),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (!completed)
            SwipeToConfirm(
              label: 'SWIPE TO MARK COMPLETE',
              color: AppColors.secondary,
              onConfirmed: onComplete,
            )
          else
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, color: AppColors.primary, size: 22),
                SizedBox(width: 8),
                Text('Task Complete', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
              ],
            ),
        ],
      ),
    );
  }
}
