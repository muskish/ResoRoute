import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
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
  final mapController = MapController();
  List<LatLng> _routePoints = [];
  bool _routeLoading = true;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _fetchRoute();
  }

  Future<void> _fetchRoute() async {
    final taskLat = (widget.taskData['lat'] as num?)?.toDouble() ?? 0;
    final taskLng = (widget.taskData['lng'] as num?)?.toDouble() ?? 0;

    try {
      // OSRM requires Longitude then Latitude: {lng},{lat}
      final url = Uri.parse(
        'http://router.project-osrm.org/route/v1/driving/'
        '${widget.currentLng},${widget.currentLat};$taskLng,$taskLat?'
        'overview=full&geometries=geojson'
      );
      
      final res = await http.get(url);
      final data = jsonDecode(res.body);

      if (data['routes'] != null && (data['routes'] as List).isNotEmpty) {
        final List coordinates = data['routes'][0]['geometry']['coordinates'];
        setState(() {
          // GeoJSON returns [Lng, Lat], latlong2 takes LatLng(lat, lng)
          _routePoints = coordinates.map((coord) => LatLng(coord[1], coord[0])).toList();
          _routeLoading = false;
        });
      } else {
        _fallbackRoute(taskLat, taskLng);
      }
    } catch (_) {
      _fallbackRoute(taskLat, taskLng);
    }
  }

  void _fallbackRoute(double taskLat, double taskLng) {
    setState(() {
      _routePoints = [
        LatLng(widget.currentLat, widget.currentLng),
        LatLng(taskLat, taskLng),
      ];
      _routeLoading = false;
    });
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
    
    final initialCenter = LatLng(widget.currentLat, widget.currentLng);
    final taskCoords = LatLng(taskLat, taskLng);
    
    // Bounds for initial map view
    final bounds = LatLngBounds.fromPoints([initialCenter, taskCoords]);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // OpenStreetMap Full-screen
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: initialCenter,
              initialZoom: 13.0,
              initialCameraFit: CameraFit.bounds(
                bounds: bounds,
                padding: const EdgeInsets.all(80.0), // Give room for UI elements
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                userAgentPackageName: 'com.raunak.resoroute', // Respect policies
                // Applying dark mode color filter to match `#0B0C10` aesthetics
                tileBuilder: (context, tileWidget, tile) {
                  return ColorFiltered(
                    colorFilter: const ColorFilter.matrix([
                      -1,  0,  0, 0, 255, // Negative color
                       0, -1,  0, 0, 255, 
                       0,  0, -1, 0, 255, 
                       0,  0,  0, 1, 0,
                    ]),
                    child: ColorFiltered(
                      colorFilter: const ColorFilter.mode(AppColors.background, BlendMode.saturation),
                      child: tileWidget,
                    ),
                  );
                },
              ),
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      color: AppColors.primary,
                      strokeWidth: 4.0,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  // Volunteer Marker
                  Marker(
                    point: initialCenter,
                    width: 60, height: 60,
                    child: const Icon(Icons.person_pin_circle, color: AppColors.primary, size: 40),
                  ),
                  // Emergency Destination Marker
                  Marker(
                    point: taskCoords,
                    width: 60, height: 60,
                    child: Icon(
                      Icons.location_on, 
                      color: priority == 'critical' ? AppColors.critical : AppColors.warning, 
                      size: 40
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Route loading overlay
          if (_routeLoading)
            const Positioned(
              top: 60, left: 0, right: 0,
              child: Center(child: _RoutingChip()),
            ),

          // Back button
          Positioned(
            top: 48, left: 16,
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
              lat: taskLat,
              lng: taskLng,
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
  final double lat, lng;
  final bool completed;
  final VoidCallback onComplete;

  const _BottomTaskCard({
    required this.title,
    required this.priority,
    required this.lat,
    required this.lng,
    required this.completed,
    required this.onComplete,
  });

  Future<void> _launchMaps() async {
    final nativeUri = Uri.parse('google.navigation:q=$lat,$lng');
    final webUri    = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');
    
    if (await canLaunchUrl(nativeUri)) {
      await launchUrl(nativeUri);
    } else {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    }
  }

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
          Center(
             child: Container(
               width: 40, height: 4,
               decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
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
          // --- NAVIGATION BUTTON ---
          if (!completed)
            InkWell(
              onTap: _launchMaps,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                margin: const EdgeInsets.only(bottom: 15),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  border: Border.all(color: AppColors.primary),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.directions, color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text('START GPS NAVIGATION', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                  ],
                ),
              ),
            ),
          // --- END NAVIGATION BUTTON ---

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

