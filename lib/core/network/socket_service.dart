import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/app_constants.dart';

/// Wraps socket_io_client with a multi-listener-friendly API.
///
/// The underlying `socket.off(event)` removes ALL listeners for that event,
/// which breaks features when multiple BLoCs subscribe to the same event
/// (e.g. ChatListBloc and ChatRoomBloc both want `chat:new_message`).
///
/// We solve that by managing our own list of handlers per event and
/// dispatching to all of them. Callers register/unregister with
/// `subscribe()` which returns a token used to remove just that handler.
class SocketService {
  IO.Socket? _socket;
  final FlutterSecureStorage _storage;

  // Map<event, List<handler>>
  final Map<String, List<void Function(dynamic)>> _handlers = {};
  // Track which events we've already wired into the underlying socket
  final Set<String> _wiredEvents = {};

  SocketService(this._storage);

  /// Connect lazily — called by features that need real-time updates.
  /// Safe to call multiple times.
  Future<void> connect() async {
    if (_socket?.connected ?? false) return;

    final token = await _storage.read(key: AppConstants.tokenKey);
    if (token == null) return;

    _socket?.dispose();
    // New underlying socket → previous wirings are gone; reset and let
    // onConnect re-wire all currently registered handlers.
    _wiredEvents.clear();
    _socket = IO.io(
      AppConstants.socketUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .setAuth({'token': token})
          .enableReconnection()
          .setReconnectionDelay(2000)
          .build(),
    );

    _socket!.connect();
    _socket!.onConnect((_) {
      // ignore: avoid_print
      print('🟢 Socket connected');
      // Re-wire any handlers that were registered before the socket existed
      for (final ev in _handlers.keys) {
        _wireEvent(ev);
      }
    });
    _socket!.onDisconnect((_) {
      // ignore: avoid_print
      print('🔴 Socket disconnected');
    });
    _socket!.onConnectError((e) {
      // ignore: avoid_print
      print('❌ Socket connect error: $e');
    });
    _socket!.onError((e) {
      // ignore: avoid_print
      print('❌ Socket error: $e');
    });
  }

  /// Convenience for any caller that may or may not have triggered connect yet.
  Future<void> ensureConnected() async {
    if (_socket == null || !(_socket!.connected)) {
      await connect();
    }
  }

  /// Register a handler for an event. Returns a function that, when called,
  /// removes ONLY this handler (not other handlers on the same event).
  ///
  /// Usage:
  ///   final unsub = socket.subscribe('chat:new_message', myHandler);
  ///   ...
  ///   unsub();
  void Function() subscribe(String event, void Function(dynamic) handler) {
    final list = _handlers.putIfAbsent(event, () => []);
    list.add(handler);
    _wireEvent(event);
    return () {
      final list = _handlers[event];
      if (list == null) return;
      list.remove(handler);
      if (list.isEmpty) _handlers.remove(event);
      // _wiredEvents is intentionally not cleared — the underlying socket
      // callback checks _handlers[event] and short-circuits when absent,
      // so there's no functional impact, and re-wiring on reconnect is avoided.
    };
  }

  /// Wire the underlying socket once per event so it dispatches to our list.
  void _wireEvent(String event) {
    if (_socket == null) return;
    if (_wiredEvents.contains(event)) return;
    _wiredEvents.add(event);
    _socket!.on(event, (data) {
      final list = _handlers[event];
      if (list == null) return;
      // Snapshot to avoid concurrent-modification issues if a handler unsubs itself
      for (final h in List.of(list)) {
        try {
          h(data);
        } catch (_) {}
      }
    });
  }

  void emit(String event, dynamic data) {
    _socket?.emit(event, data);
  }

  void disconnect() {
    _handlers.clear();
    _wiredEvents.clear();
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  bool get isConnected => _socket?.connected ?? false;
}
