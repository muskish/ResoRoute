import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../constants.dart';

class WebSocketService {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;

  /// Connect and listen. [onDispatch] fires on incoming dispatch_alert events.
  /// [onRawMessage] fires for any other event (e.g. report_status_update).
  void connect({
    required String volunteerId,
    required String token,
    required void Function(Map<String, dynamic> payload) onDispatch,
    void Function(String event, Map<String, dynamic> data)? onRawMessage,
  }) {
    final uri = Uri.parse(
      '${AppConstants.volunteerWs(volunteerId)}?token=$token',
    );
    _channel = WebSocketChannel.connect(uri);

    _subscription = _channel!.stream.listen(
      (raw) {
        final msg   = jsonDecode(raw as String) as Map<String, dynamic>;
        final event = msg['event'] as String? ?? '';
        final data  = (msg['data'] ?? {}) as Map<String, dynamic>;
        if (event == 'dispatch_alert') {
          onDispatch(data);
        } else {
          onRawMessage?.call(event, data);
        }
      },
      onError: (e) => _scheduleReconnect(volunteerId: volunteerId, token: token, onDispatch: onDispatch, onRawMessage: onRawMessage),
      onDone:  () => _scheduleReconnect(volunteerId: volunteerId, token: token, onDispatch: onDispatch, onRawMessage: onRawMessage),
    );
  }

  void sendLocationUpdate({
    required String volunteerId,
    required double lat,
    required double lng,
    required int battery,
    required String status,
  }) {
    if (_channel == null) return;
    _channel!.sink.add(jsonEncode({
      'event': 'location_update',
      'data': {
        'volunteer_id': volunteerId,
        'current_lat':  lat,
        'current_lng':  lng,
        'battery_level': battery,
        'status': status,
      },
    }));
  }

  void _scheduleReconnect({
    required String volunteerId,
    required String token,
    required void Function(Map<String, dynamic>) onDispatch,
    void Function(String, Map<String, dynamic>)? onRawMessage,
  }) {
    Future.delayed(const Duration(seconds: 5), () {
      connect(volunteerId: volunteerId, token: token, onDispatch: onDispatch, onRawMessage: onRawMessage);
    });
  }

  void dispose() {
    _subscription?.cancel();
    _channel?.sink.close();
  }
}
