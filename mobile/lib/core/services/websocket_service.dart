import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../constants.dart';

class WebSocketService {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  Timer? _reconnectTimer;   // guard — only ONE pending reconnect at a time
  bool _disposed = false;

  void connect({
    required String volunteerId,
    required String token,
    required void Function(Map<String, dynamic> payload) onDispatch,
    void Function(String event, Map<String, dynamic> data)? onRawMessage,
  }) {
    if (_disposed) return;

    // Cancel any in-flight reconnect before opening a new connection
    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    _subscription?.cancel();
    _channel?.sink.close();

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
      onError: (_) => _scheduleReconnect(volunteerId: volunteerId, token: token, onDispatch: onDispatch, onRawMessage: onRawMessage),
      onDone:  ()  => _scheduleReconnect(volunteerId: volunteerId, token: token, onDispatch: onDispatch, onRawMessage: onRawMessage),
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
    if (_disposed || _reconnectTimer != null) return;   // already scheduled
    _reconnectTimer = Timer(const Duration(seconds: 8), () {
      _reconnectTimer = null;
      if (!_disposed) {
        connect(volunteerId: volunteerId, token: token, onDispatch: onDispatch, onRawMessage: onRawMessage);
      }
    });
  }

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _subscription?.cancel();
    _channel?.sink.close();
  }
}
