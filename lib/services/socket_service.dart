import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/auction_modes.dart';

/// Singleton Socket.IO service matching frontend/src/lib/socket.js and
/// the authoritative bidding protocol in AUCTION-ARENA/backend/index.js.
class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  static const String _serverUrl = AuctionModes.apiBaseUrl;
  static const Duration _ackTimeout = Duration(seconds: 6);

  io.Socket? _socket;
  String? _currentRoomCode;
  String _currentPage = 'lobby';

  io.Socket get socket {
    if (_socket == null) {
      _socket = io.io(
        _serverUrl,
        io.OptionBuilder()
            .setTransports(['websocket'])
            .enableAutoConnect()
            .enableReconnection()
            .setReconnectionAttempts(10)
            .setReconnectionDelay(1500)
            .build(),
      );

      _socket!.onConnect((_) {
        debugPrint('[SocketService] Connected to $_serverUrl');
        _rejoinCurrentRoom();
      });

      _socket!.onReconnect((_) {
        debugPrint('[SocketService] Reconnected to $_serverUrl');
        _rejoinCurrentRoom();
      });

      _socket!.onDisconnect((reason) {
        debugPrint('[SocketService] Disconnected: $reason');
      });

      _socket!.onError((err) {
        debugPrint('[SocketService] Socket error: $err');
      });
    }
    return _socket!;
  }

  bool get isConnected => _socket?.connected ?? false;

  /// Get the current user's Supabase access token for authenticating socket events.
  Future<String?> _getToken() async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      return session?.accessToken;
    } catch (_) {
      return null;
    }
  }

  String? get currentUserId {
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  // ── Room Lifecycle ─────────────────────────────────────────────────────

  Future<void> joinRoom(String roomCode, {String page = 'lobby'}) async {
    _currentRoomCode = roomCode;
    _currentPage = page;
    if (socket.connected) {
      await _emitJoin(roomCode, page);
    } else {
      socket.connect();
    }
  }

  Future<void> _rejoinCurrentRoom() async {
    if (_currentRoomCode != null) {
      await _emitJoin(_currentRoomCode!, _currentPage);
    }
  }

  Future<void> _emitJoin(String roomCode, String page) async {
    final token = await _getToken();
    final userId = currentUserId;
    if (token == null || userId == null) return;
    socket.emit('room:join', {
      'roomCode': roomCode,
      'userId': userId,
      'token': token,
      'page': page,
    });
  }

  void leaveRoom(String roomCode) {
    if (_currentRoomCode == roomCode) {
      _currentRoomCode = null;
    }
    socket.emit('room:leave', {'roomCode': roomCode});
  }

  // ── Lobby ──────────────────────────────────────────────────────────────

  Future<void> setReady(String roomCode, String teamId, bool isReady) async {
    final token = await _getToken();
    if (token == null) return;
    socket.emit('room:ready', {
      'roomCode': roomCode,
      'teamId': teamId,
      'isReady': isReady,
      'token': token,
    });
  }

  Future<void> startAuction(String roomCode) async {
    final token = await _getToken();
    final userId = currentUserId;
    if (token == null || userId == null) return;
    socket.emit('admin:start', {
      'roomCode': roomCode,
      'userId': userId,
      'token': token,
    });
  }

  // ── Bidding (Authoritative v2 protocol with ack) ───────────────────────

  Future<Map<String, dynamic>?> placeBid({
    required String roomCode,
    required String lotId,
    required String teamId,
    required int amountLakhs,
    int? incrementLakhs,
    int? expectedVersion,
    String? requestId,
  }) async {
    final token = await _getToken();
    final userId = currentUserId;
    if (token == null) {
      return {'ok': false, 'code': 'UNAUTHORIZED', 'message': 'Authentication required.'};
    }

    final payload = <String, dynamic>{
      'roomCode': roomCode,
      'lotId': lotId,
      'teamId': teamId,
      'amountLakhs': amountLakhs,
      'userId': userId,
      'token': token,
      'incrementLakhs': ?incrementLakhs,
      'expectedVersion': ?expectedVersion,
      'requestId': ?requestId,
    };

    final completer = Completer<Map<String, dynamic>?>();
    try {
      socket.emitWithAck('bid:place', payload, ack: (res) {
        if (!completer.isCompleted) {
          if (res is Map) {
            completer.complete(Map<String, dynamic>.from(res));
          } else {
            completer.complete(null);
          }
        }
      });
    } catch (e) {
      if (!completer.isCompleted) {
        completer.complete({
          'ok': false,
          'code': 'SOCKET_ERROR',
          'message': 'Could not send bid: $e',
        });
      }
    }

    return completer.future.timeout(
      _ackTimeout,
      onTimeout: () => {
        'ok': false,
        'code': 'ACK_TIMEOUT',
        'message': 'Bid confirmation timed out. Syncing live state...',
      },
    );
  }

  Future<Map<String, dynamic>?> syncAuctionState(String roomCode) async {
    final token = await _getToken();
    final userId = currentUserId;
    if (token == null || userId == null) return null;

    final completer = Completer<Map<String, dynamic>?>();
    try {
      socket.emitWithAck(
        'auction:sync_request',
        {'roomCode': roomCode, 'userId': userId, 'token': token},
        ack: (res) {
          if (!completer.isCompleted) {
            if (res is Map) {
              completer.complete(Map<String, dynamic>.from(res));
            } else {
              completer.complete(null);
            }
          }
        },
      );
    } catch (_) {
      if (!completer.isCompleted) completer.complete(null);
    }
    return completer.future.timeout(_ackTimeout, onTimeout: () => null);
  }

  Future<void> skipLot({
    required String roomCode,
    required String lotId,
    required String teamId,
  }) async {
    final token = await _getToken();
    if (token == null) return;
    socket.emit('bid:skip', {
      'roomCode': roomCode,
      'lotId': lotId,
      'teamId': teamId,
      'token': token,
    });
  }

  // ── Admin Controls ─────────────────────────────────────────────────────

  Future<void> pauseAuction(String roomCode) async {
    final token = await _getToken();
    final userId = currentUserId;
    if (token == null || userId == null) return;
    socket.emit('auction:pause', {
      'roomCode': roomCode,
      'userId': userId,
      'token': token,
    });
  }

  Future<void> resumeAuction(String roomCode) async {
    final token = await _getToken();
    final userId = currentUserId;
    if (token == null || userId == null) return;
    socket.emit('auction:resume', {
      'roomCode': roomCode,
      'userId': userId,
      'token': token,
    });
  }

  Future<void> endMainAuction(String roomCode) async {
    final token = await _getToken();
    final userId = currentUserId;
    if (token == null || userId == null) return;
    socket.emit('admin:end_main', {
      'roomCode': roomCode,
      'userId': userId,
      'token': token,
    });
  }

  // ── Unsold Round ───────────────────────────────────────────────────────

  Future<void> markTeamDone(String roomCode, String teamId) async {
    final token = await _getToken();
    if (token == null) return;
    socket.emit('unsold:team_done', {
      'roomCode': roomCode,
      'teamId': teamId,
      'token': token,
    });
  }

  Future<void> startUnsoldAuction({
    required String roomCode,
    required List<String> lotIds,
  }) async {
    final token = await _getToken();
    final userId = currentUserId;
    if (token == null || userId == null) return;
    socket.emit('unsold:start_auction', {
      'roomCode': roomCode,
      'userId': userId,
      'lotIds': lotIds,
      'token': token,
    });
  }

  // ── Event Subscription Helpers ─────────────────────────────────────────

  void on(String event, dynamic Function(dynamic) handler) {
    socket.on(event, handler);
  }

  void off(String event, [dynamic Function(dynamic)? handler]) {
    if (handler != null) {
      socket.off(event, handler);
    } else {
      socket.off(event);
    }
  }

  /// Tear down listeners for a specific room screen.
  void removeRoomListeners() {
    for (final event in [
      'lobby:teams',
      'lobby:ready',
      'auction:started',
      'auction:player_up',
      'auction:bid',
      'auction:timer',
      'auction:skip',
      'auction:sold',
      'auction:unsold',
      'auction:phase',
      'auction:paused',
      'auction:resumed',
      'auction:error',
      'auction:is_unsold_round',
      'unsold:team_done',
      'unsold:start_auction',
    ]) {
      socket.off(event);
    }
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
    _currentRoomCode = null;
  }
}
