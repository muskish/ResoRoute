import 'dart:async';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../services/websocket_service.dart';
import '../services/cache_service.dart';

/// Watches network state. When connectivity is restored after being offline,
/// flushes any queued location pings from the offline cache.
class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _sub;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  /// [onStatusChange] → called with true (online) or false (offline)
  void listen({
    required WebSocketService ws,
    required CacheService cache,
    required String volunteerId,
    required void Function(bool online) onStatusChange,
  }) {
    _sub = _connectivity.onConnectivityChanged.listen((results) async {
      final wasOnline = _isOnline;
      _isOnline = results.any((r) => r != ConnectivityResult.none);

      onStatusChange(_isOnline);

      // Just came back online — flush queued pings
      if (!wasOnline && _isOnline) {
        debugPrint('[Connectivity] Back online — flushing ${cache.getPendingPings().length} queued pings');
        final pending = cache.getPendingPings();
        for (final ping in pending) {
          ws.sendLocationUpdate(
            volunteerId: volunteerId,
            lat: ping['lat'] as double,
            lng: ping['lng'] as double,
            battery: ping['battery'] as int,
            status: ping['status'] as String,
          );
        }
        await cache.clearPendingPings();
      }
    });
  }

  Future<bool> checkOnline() async {
    final results = await _connectivity.checkConnectivity();
    _isOnline = results.any((r) => r != ConnectivityResult.none);
    return _isOnline;
  }

  void dispose() => _sub?.cancel();
}
