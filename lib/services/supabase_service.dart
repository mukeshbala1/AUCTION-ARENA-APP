import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../core/config/auction_modes.dart';
import '../core/config/supabase_config.dart';
import '../models/user_profile.dart';
import '../models/room.dart';
import '../models/room_team.dart';
import '../models/player.dart';
import '../models/auction_lot.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  SupabaseClient get client => Supabase.instance.client;

  User? get currentUser {
    try {
      return client.auth.currentUser;
    } catch (_) {
      return null;
    }
  }
  bool get isAuthenticated => currentUser != null;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
      realtimeClientOptions: const RealtimeClientOptions(
        eventsPerSecond: 10,
      ),
    );
  }

  // ── Auth ──────────────────────────────────────────────────────────

  Future<AuthResponse> signInWithEmail(String email, String password) async {
    return await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<AuthResponse> signUpWithEmail(String email, String password, {String? displayName, String? teamName}) async {
    final response = await client.auth.signUp(
      email: email.trim(),
      password: password,
    );
    if (response.user != null) {
      await upsertProfile(
        id: response.user!.id,
        displayName: displayName ?? 'Manager',
        teamName: teamName ?? 'Team Alpha',
        avatarUrl: '🦁',
      );
    }
    return response;
  }

  Future<AuthResponse> signInWithNativeGoogle() async {
    final clientIds = [
      SupabaseConfig.googleWebClientId,
      SupabaseConfig.googleWebClientIdFallback,
    ];

    Object? lastError;
    for (final clientId in clientIds) {
      try {
        final GoogleSignIn googleSignIn = GoogleSignIn(
          serverClientId: clientId.isNotEmpty ? clientId : null,
          scopes: ['email', 'profile'],
        );

        try {
          await googleSignIn.signOut();
        } catch (_) {}

        final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
        if (googleUser == null) {
          throw 'Google Sign-In was cancelled';
        }
        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        final idToken = googleAuth.idToken;
        final accessToken = googleAuth.accessToken;

        if (idToken == null) {
          throw 'Google ID token not received. Ensure SHA-1 fingerprint is registered in Google Cloud Console.';
        }

        final response = await client.auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: idToken,
          accessToken: accessToken,
        );

        return response;
      } catch (e) {
        lastError = e;
        debugPrint('Google Sign-In attempt with $clientId failed: $e');
        if (e.toString().contains('cancelled')) {
          rethrow;
        }
      }
    }

    throw lastError ?? 'Google Sign-In failed';
  }

  Future<void> signInWithGoogle() async {
    await client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'auctionarena://login-callback',
    );
  }

  Future<AuthResponse> signInAnonymously({String? name, String? teamName}) async {
    try {
      final response = await client.auth.signInAnonymously();
      if (response.user != null) {
        await upsertProfile(
          id: response.user!.id,
          displayName: name ?? 'Guest Manager',
          teamName: teamName ?? 'Challengers',
          avatarUrl: '🦁',
        );
      }
      return response;
    } catch (e) {
      // Fallback: If anonymous sign-in is disabled in Supabase console,
      // create a lightweight guest account using generated credentials
      final rand = DateTime.now().millisecondsSinceEpoch;
      final guestEmail = 'guest_$rand@auctionarena.internal';
      final guestPass = 'Guest#Arena${rand % 100000}!';
      try {
        final response = await client.auth.signUp(
          email: guestEmail,
          password: guestPass,
        );
        if (response.user != null) {
          await upsertProfile(
            id: response.user!.id,
            displayName: name ?? 'Guest Manager',
            teamName: teamName ?? 'Challengers',
            avatarUrl: '🦁',
          );
        }
        return response;
      } catch (_) {
        // If fallback also fails, rethrow original error
        rethrow;
      }
    }
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }

  Stream<AuthState> get onAuthStateChange => client.auth.onAuthStateChange;

  // ── User Profile ──────────────────────────────────────────────────

  Future<UserProfile?> getProfile(String userId) async {
    try {
      final res = await client.from('users').select('*').eq('id', userId).maybeSingle();
      if (res != null) {
        return UserProfile.fromJson(res);
      }
    } catch (_) {}
    return null;
  }

  Future<UserProfile> upsertProfile({
    required String id,
    required String displayName,
    required String teamName,
    String avatarUrl = '🦁',
  }) async {
    final data = {
      'id': id,
      'display_name': displayName,
      'team_name': teamName,
      'avatar_url': avatarUrl,
    };
    await client.from('users').upsert(data);
    return UserProfile.fromJson(data);
  }

  // ── Rooms ─────────────────────────────────────────────────────────

  static String generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    return List.generate(6, (index) => chars[random.nextInt(chars.length)]).join();
  }

  Future<Room> createRoom({
    required String sport,
    required String roomName,
    required String teamName,
    int squadLimit = 25,
    int purseLakhs = 12000,
    int maxOverseas = 8,
    String playerOrder = 'shuffled',
  }) async {
    final user = currentUser;
    if (user == null) throw Exception('Must be logged in to create a room');

    final effectiveTeamName = teamName.isNotEmpty ? teamName : 'Admin Team';

    // Prefer the authoritative backend API (validates mode rules including ipl_legends)
    final token = client.auth.currentSession?.accessToken;
    if (token != null && token.isNotEmpty) {
      try {
        final uri = Uri.parse('${AuctionModes.apiBaseUrl}/api/rooms');
        final res = await http
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $token',
              },
              body: jsonEncode({
                'sport': sport,
                'adminId': user.id,
                'teamName': effectiveTeamName,
                'roomName': roomName.isNotEmpty ? roomName : null,
                'settings': {
                  'squadLimit': squadLimit,
                  'purseLakhs': purseLakhs,
                  'maxOverseas': maxOverseas,
                  'playerOrder': playerOrder,
                },
              }),
            )
            .timeout(const Duration(seconds: 20));

        final body = jsonDecode(res.body) as Map<String, dynamic>;
        if (res.statusCode >= 200 && res.statusCode < 300 && body['room'] is Map) {
          return Room.fromJson(Map<String, dynamic>.from(body['room'] as Map));
        }
        if (res.statusCode >= 400 && res.statusCode < 500) {
          throw Exception(body['error']?.toString() ?? 'Could not create room');
        }
      } catch (e) {
        if (e.toString().contains('Exception:') &&
            !e.toString().contains('TimeoutException')) {
          rethrow;
        }
        debugPrint('API createRoom fallback to Supabase: $e');
      }
    }

    final code = generateRoomCode();
    final roomData = {
      'code': code,
      'sport': sport,
      'admin_id': user.id,
      'room_name': roomName.isNotEmpty ? roomName : null,
      'squad_limit': squadLimit,
      'purse_lakhs': purseLakhs,
      'max_overseas': maxOverseas,
      'player_order': playerOrder,
      'status': 'waiting',
    };

    final res = await client.from('rooms').insert(roomData).select().single();
    final room = Room.fromJson(res);

    // Insert Admin team
    await client.from('room_teams').insert({
      'room_id': room.id,
      'user_id': user.id,
      'team_name': effectiveTeamName,
      'purse_remaining_lakhs': purseLakhs,
      'overseas_count': 0,
      'squad_count': 0,
      'is_ready': false,
    });

    return room;
  }

  Future<Room?> getRoomByCode(String code) async {
    final normalizedCode = code.trim().toUpperCase();
    if (normalizedCode.isEmpty) return null;

    // Fetch lightweight room header first to know the player embed table (players vs ipl_legends_players)
    String? sport;
    try {
      final header = await client
          .from('rooms')
          .select('sport')
          .eq('code', normalizedCode)
          .maybeSingle();
      sport = header?['sport'] as String?;
    } catch (_) {}

    final mode = AuctionModes.getMode(sport);
    final playerEmbed = mode.playerEmbed;

    try {
      final res = await client
          .from('rooms')
          .select('''
            *,
            admin:users!rooms_admin_id_fkey(id, display_name, team_name, avatar_url),
            room_teams(
              *,
              user:users(id, display_name, team_name, avatar_url),
              squad_picks(
                *,
                $playerEmbed
              )
            )
          ''')
          .eq('code', normalizedCode)
          .maybeSingle();

      if (res != null) {
        return Room.fromJson(res);
      }
    } catch (e) {
      debugPrint('Primary getRoomByCode failed, trying backend/fallback: $e');
    }

    // Fallback to Render API (works even before room join or under stricter RLS)
    try {
      final uri = Uri.parse('${AuctionModes.apiBaseUrl}/api/rooms/${Uri.encodeComponent(normalizedCode)}');
      final apiRes = await http.get(uri).timeout(const Duration(seconds: 15));
      if (apiRes.statusCode == 200) {
        final json = jsonDecode(apiRes.body) as Map<String, dynamic>;
        return Room.fromJson(json);
      }
    } catch (_) {}

    try {
      final simpleRes = await client
          .from('rooms')
          .select('*, room_teams(*)')
          .eq('code', normalizedCode)
          .maybeSingle();
      if (simpleRes != null) {
        return Room.fromJson(simpleRes);
      }
    } catch (_) {}
    return null;
  }

  Future<RoomTeam?> joinRoom({
    required String code,
    required String teamName,
    Room? prefetchedRoom,
  }) async {
    final user = currentUser;
    if (user == null) throw Exception('Must be logged in to join a room');

    final normalizedCode = code.trim().toUpperCase();
    final room = prefetchedRoom ?? await getRoomByCode(normalizedCode);
    if (room == null) throw Exception('Room not found');

    final existing = room.teams.where((t) => t.userId == user.id).firstOrNull;
    if (existing != null) return existing;

    final token = client.auth.currentSession?.accessToken;
    if (token != null && token.isNotEmpty) {
      try {
        final uri = Uri.parse('${AuctionModes.apiBaseUrl}/api/rooms/${Uri.encodeComponent(normalizedCode)}/join');
        final res = await http
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $token',
              },
              body: jsonEncode({
                'userId': user.id,
                'teamName': teamName,
              }),
            )
            .timeout(const Duration(seconds: 15));
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final body = jsonDecode(res.body) as Map<String, dynamic>;
          if (body['team'] is Map) {
            return RoomTeam.fromJson(Map<String, dynamic>.from(body['team'] as Map));
          }
          // Already in room or succeeded without returning team row
          final refreshed = await getRoomByCode(normalizedCode);
          return refreshed?.teams.where((t) => t.userId == user.id).firstOrNull;
        }
        final errBody = jsonDecode(res.body) as Map<String, dynamic>;
        throw Exception(errBody['error']?.toString() ?? 'Failed to join room');
      } catch (e) {
        if (e.toString().contains('Room full') ||
            e.toString().contains('Failed to join')) {
          rethrow;
        }
        debugPrint('API joinRoom fallback to Supabase: $e');
      }
    }

    if (room.teams.length >= room.maxTeams) {
      throw Exception('Room is full (max ${room.maxTeams} teams)');
    }

    final teamData = {
      'room_id': room.id,
      'user_id': user.id,
      'team_name': teamName,
      'purse_remaining_lakhs': room.purseLakhs,
      'overseas_count': 0,
      'squad_count': 0,
      'is_ready': false,
    };

    final res = await client.from('room_teams').insert(teamData).select().single();
    return RoomTeam.fromJson(res);
  }

  Future<void> updateRoomSettings(String roomId, Map<String, dynamic> updates) async {
    await client.from('rooms').update(updates).eq('id', roomId);
  }

  Future<void> toggleTeamReady(String teamId, bool isReady) async {
    await client.from('room_teams').update({'is_ready': isReady}).eq('id', teamId);
  }

  Future<List<Room>> getUserRooms() async {
    final user = currentUser;
    if (user == null) return [];

    try {
      final teamRes = await client.from('room_teams').select('room_id').eq('user_id', user.id);
      final roomIds = (teamRes as List).map((r) => r['room_id'] as String).toList();
      if (roomIds.isEmpty) return [];

      final roomsRes = await client
          .from('rooms')
          .select('*, room_teams(*)')
          .inFilter('id', roomIds)
          .order('created_at', ascending: false);

      return (roomsRes as List).map((r) => Room.fromJson(r as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  // ── Players & Auction Lots ────────────────────────────────────────

  Future<List<Player>> getPlayers(String sport) async {
    final mode = AuctionModes.getMode(sport);
    var query = client
        .from(mode.playerTable)
        .select('*')
        .eq('is_active', true);
    if (mode.filterBySport) {
      query = query.eq('sport', sport);
    }
    final res = await query;
    return (res as List).map((p) => Player.fromJson(p as Map<String, dynamic>)).toList();
  }

  Future<List<AuctionLot>> getRoomLots(String roomId, {String sport = 'ipl'}) async {
    final mode = AuctionModes.getMode(sport);
    final res = await client
        .from('auction_lots')
        .select('*, ${mode.playerEmbed}')
        .eq('room_id', roomId)
        .order('lot_number', ascending: true);
    return (res as List).map((l) => AuctionLot.fromJson(l as Map<String, dynamic>)).toList();
  }

  Future<void> initializeAuctionLots(Room room) async {
    final mode = AuctionModes.getMode(room.sport);
    final players = await getPlayers(room.sport);
    List<Player> ordered = List.from(players);

    if (room.playerOrder == 'shuffled') {
      ordered.shuffle();
    } else {
      const roleOrder = {
        'batsman': 0, 'allrounder': 1, 'bowler': 2, 'wicketkeeper': 3,
        'raider': 0, 'defender': 1,
        'st': 0, 'lw': 1, 'rw': 1, 'cm': 2, 'cdm': 2, 'cam': 2, 'cb': 3, 'lb': 3, 'rb': 3, 'gk': 4,
      };
      ordered.sort((a, b) {
        final ar = roleOrder[a.role.toLowerCase()] ?? 5;
        final br = roleOrder[b.role.toLowerCase()] ?? 5;
        if (ar != br) return ar.compareTo(br);
        return b.basePriceLakhs.compareTo(a.basePriceLakhs);
      });
    }

    final lots = <Map<String, dynamic>>[];
    for (int i = 0; i < ordered.length; i++) {
      lots.add({
        'room_id': room.id,
        mode.playerFkColumn: ordered[i].id,
        'lot_number': i + 1,
        'status': 'pending',
        'base_price_lakhs': ordered[i].basePriceLakhs,
      });
    }

    // Clear prior lots if restarting
    await client.from('auction_lots').delete().eq('room_id', room.id);

    // Chunked insert for optimal network size
    const chunkSize = 50;
    for (int i = 0; i < lots.length; i += chunkSize) {
      final chunk = lots.sublist(i, min(i + chunkSize, lots.length));
      await client.from('auction_lots').insert(chunk);
    }

    await client.from('rooms').update({'status': 'active'}).eq('id', room.id);
  }

  Future<void> placeBid({
    required String lotId,
    required String teamId,
    required int amountLakhs,
  }) async {
    await client.from('bids').insert({
      'lot_id': lotId,
      'team_id': teamId,
      'amount_lakhs': amountLakhs,
    });
  }

  Future<void> skipLot({
    required String lotId,
    required String teamId,
  }) async {
    try {
      await client.from('skips').insert({
        'lot_id': lotId,
        'team_id': teamId,
      });
    } catch (_) {}
  }

  Future<void> sellLot({
    required String roomId,
    required AuctionLot lot,
    required RoomTeam team,
    required int finalPriceLakhs,
  }) async {
    // 1. Update lot
    await client.from('auction_lots').update({
      'status': 'sold',
      'final_price_lakhs': finalPriceLakhs,
      'winner_team_id': team.id,
      'sold_at': DateTime.now().toIso8601String(),
    }).eq('id', lot.id);

    // 2. Insert squad pick (respects normal players vs ipl_legends_players FK)
    final pickRow = <String, dynamic>{
      'room_id': roomId,
      'team_id': team.id,
      'lot_id': lot.id,
      'price_paid_lakhs': finalPriceLakhs,
    };
    if (lot.legendPlayerId != null) {
      pickRow['legend_player_id'] = lot.legendPlayerId;
    } else {
      pickRow['player_id'] = lot.playerId;
    }
    await client.from('squad_picks').insert(pickRow);

    // 3. Update team stats
    final newPurse = max(0, team.purseRemainingLakhs - finalPriceLakhs);
    final newSquad = team.squadCount + 1;
    final newOverseas = lot.player?.isOverseas == true ? team.overseasCount + 1 : team.overseasCount;

    await client.from('room_teams').update({
      'purse_remaining_lakhs': newPurse,
      'squad_count': newSquad,
      'overseas_count': newOverseas,
    }).eq('id', team.id);
  }

  Future<void> markLotUnsold(String lotId) async {
    await client.from('auction_lots').update({
      'status': 'unsold',
    }).eq('id', lotId);
  }

  Future<void> setRoomStatus(String roomId, String status) async {
    await client.from('rooms').update({'status': status}).eq('id', roomId);
  }

  // ── Unsold Round & Re-Auction ─────────────────────────────────────

  Future<void> nominateUnsoldPlayer({
    required String roomId,
    required String teamId,
    required String lotId,
  }) async {
    try {
      await client.from('unsold_selections').insert({
        'room_id': roomId,
        'team_id': teamId,
        'lot_id': lotId,
      });
    } catch (_) {}
  }

  Future<void> removeNomination({
    required String teamId,
    required String lotId,
  }) async {
    await client
        .from('unsold_selections')
        .delete()
        .eq('team_id', teamId)
        .eq('lot_id', lotId);
  }

  Future<List<String>> getNominatedLotIds(String roomId) async {
    try {
      final res = await client
          .from('unsold_selections')
          .select('lot_id')
          .eq('room_id', roomId);
      return (res as List).map((r) => r['lot_id'] as String).toSet().toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> startUnsoldAuction({
    required String roomId,
    required List<String> lotIds,
  }) async {
    if (lotIds.isEmpty) {
      await setRoomStatus(roomId, 'finished');
      return;
    }

    await client
        .from('auction_lots')
        .update({'is_unsold_round': false})
        .eq('room_id', roomId);

    await client
        .from('auction_lots')
        .update({'status': 'pending', 'is_unsold_round': true})
        .eq('room_id', roomId)
        .inFilter('id', lotIds);

    await client.from('unsold_selections').delete().eq('room_id', roomId);
    await client.from('rooms').update({'status': 'active'}).eq('id', roomId);
  }

  // ── Realtime Channels ─────────────────────────────────────────────

  RealtimeChannel subscribeToRoom({
    required String roomCode,
    required void Function(Map<String, dynamic> payload) onRoomUpdate,
    required void Function(Map<String, dynamic> payload) onTeamUpdate,
    required void Function(Map<String, dynamic> payload) onLotUpdate,
    required void Function(Map<String, dynamic> payload) onBidUpdate,
    required void Function(Map<String, dynamic> payload) onSkipUpdate,
    void Function(String event, dynamic data)? onBroadcast,
  }) {
    final channel = client.channel('room:$roomCode');

    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'rooms',
          callback: (payload) => onRoomUpdate(payload.newRecord),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_teams',
          callback: (payload) => onTeamUpdate(payload.newRecord),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'auction_lots',
          callback: (payload) => onLotUpdate(payload.newRecord),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'bids',
          callback: (payload) => onBidUpdate(payload.newRecord),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'skips',
          callback: (payload) => onSkipUpdate(payload.newRecord),
        );

    if (onBroadcast != null) {
      channel.onBroadcast(
        event: '*',
        callback: (payload) {
          onBroadcast(payload['event']?.toString() ?? '', payload);
        },
      );
    }

    channel.subscribe();
    return channel;
  }
}
