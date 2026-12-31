import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../core/utils/sound_announcer.dart';
import '../models/player.dart';
import '../models/room.dart';
import '../models/room_team.dart';
import '../models/auction_lot.dart';
import '../models/bid.dart';
import '../services/socket_service.dart';
import '../services/supabase_service.dart';
import '../widgets/timer_ring.dart';
import '../widgets/player_card.dart';
import '../widgets/player_flip_card.dart';
import '../widgets/bid_buttons.dart';
import '../widgets/teams_list_view.dart';
import '../widgets/sold_dialog.dart';
import 'unsold_selection_screen.dart';
import 'analysis_screen.dart';
import 'dashboard_screen.dart';
import 'lobby_screen.dart';

class AuctionScreen extends StatefulWidget {
  final String roomCode;

  const AuctionScreen({super.key, required this.roomCode});

  @override
  State<AuctionScreen> createState() => _AuctionScreenState();
}

class _AuctionScreenState extends State<AuctionScreen> {
  Room? _room;
  List<RoomTeam> _teams = [];

  // Current lot state driven entirely by socket events
  AuctionLot? _activeLot;
  Player? _currentPlayer;
  int _lotNumber = 0;
  int _totalLots = 0;
  int _currentBidLakhs = 0;
  String? _leaderTeamId;
  String? _leaderTeamName;
  final List<Bid> _bidHistory = [];

  // Timer is server-driven; we just mirror it
  int _secondsRemaining = 15;
  Timer? _localTimer; // local countdown only for smooth ticking
  bool _isPaused = false;
  bool _isSkipped = false;
  final Set<String> _skipsForCurrentLot = {};
  int _stateVersion = 0;
  bool _isBidPending = false;
  bool _isReconciling = false;
  int _bidSeq = 0;

  int _soldCount = 0;
  int _unsoldCount = 0;
  bool _flashBid = false;
  bool _isUnsoldRound = false;

  bool _isLoading = true;
  bool _navigatingToNextScreen = false;
  int _currentTab = 1; // 0: Teams, 1: Bid (Middle Section), 2: Player
  final SocketService _socket = SocketService();

  @override
  void initState() {
    super.initState();
    _loadRoomData();
    _setupSocket();
  }

  @override
  void dispose() {
    _localTimer?.cancel();
    _socket.off('auction:player_up');
    _socket.off('auction:timer');
    _socket.off('auction:bid');
    _socket.off('auction:skip');
    _socket.off('auction:sold');
    _socket.off('auction:unsold');
    _socket.off('auction:paused');
    _socket.off('auction:resumed');
    _socket.off('auction:error');
    _socket.off('auction:is_unsold_round');
    _socket.off('auction:phase');
    _socket.off('lobby:teams');
    if (!_navigatingToNextScreen) {
      _socket.leaveRoom(widget.roomCode);
    }
    SoundAnnouncer().stop();
    super.dispose();
  }

  // ── Initial Data Load ──────────────────────────────────────────────────

  Future<void> _loadRoomData() async {
    final room = await SupabaseService().getRoomByCode(widget.roomCode);
    if (!mounted) return;
    if (room == null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
      return;
    }

    if (room.status == 'waiting') {
      _navigatingToNextScreen = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => LobbyScreen(roomCode: widget.roomCode)),
      );
      return;
    }
    if (room.status == 'unsold_selection') {
      _navigatingToNextScreen = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => UnsoldSelectionScreen(roomCode: widget.roomCode)),
      );
      return;
    }
    if (room.status == 'finished') {
      _navigatingToNextScreen = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => AnalysisScreen(roomCode: widget.roomCode)),
      );
      return;
    }

    // Load lots directly from Supabase so active player and stats display immediately
    List<AuctionLot> lots = [];
    try {
      lots = await SupabaseService().getRoomLots(room.id, sport: room.sport);
    } catch (_) {}

    final activeLot = lots.where((l) => l.status == 'active').firstOrNull;
    final soldCount = lots.where((l) => l.status == 'sold').length;
    final unsoldCount = lots.where((l) => l.status == 'unsold').length;

    if (!mounted) return;
    setState(() {
      _room = room;
      _teams = room.teams;
      _isLoading = false;
      if (room.status == 'unsold_round') {
        _isUnsoldRound = true;
      }
      if (room.status == 'paused') {
        _isPaused = true;
      } else if (room.status == 'active') {
        _isPaused = false;
      }
      if (_totalLots == 0 && lots.isNotEmpty) {
        _totalLots = lots.length;
      }
      if (_soldCount == 0 && _unsoldCount == 0) {
        _soldCount = soldCount;
        _unsoldCount = unsoldCount;
      }
      if (_activeLot == null && activeLot != null) {
        _activeLot = activeLot;
        _currentPlayer = activeLot.player;
        _lotNumber = activeLot.lotNumber;
        _currentBidLakhs = activeLot.basePriceLakhs;
      }
    });

    // Immediately pull authoritative live bid/leader/stateVersion on mid-auction rejoin
    if (room.status == 'active' ||
        room.status == 'paused' ||
        room.status == 'unsold_round') {
      final syncRes = await _socket.syncAuctionState(widget.roomCode);
      if (mounted && syncRes != null && syncRes['state'] is Map) {
        _applyAuthoritativeSnapshot(
          Map<String, dynamic>.from(syncRes['state'] as Map),
        );
      }
    }
  }

  // ── Socket Setup ──────────────────────────────────────────────────────

  void _setupSocket() {
    // ── player_up → new lot started by server ──
    _socket.on('auction:player_up', (data) {
      if (!mounted) return;
      final lotMap = data['lot'] is Map
          ? Map<String, dynamic>.from(data['lot'] as Map)
          : <String, dynamic>{};
      final playerMap = data['player'] is Map
          ? Map<String, dynamic>.from(data['player'] as Map)
          : null;
      final lot = AuctionLot.fromJson({
        ...lotMap,
        'player': playerMap,
      });
      final player = playerMap != null ? Player.fromJson(playerMap) : lot.player;
      final isPaused = data['isPaused'] == true;
      final serverSeconds = (data['seconds'] as num?)?.toInt() ??
          (data['timerSeconds'] as num?)?.toInt() ??
          15;
      final incomingVersion = (data['stateVersion'] as num?)?.toInt();
      final incomingLeaderId =
          data['currentLeaderId']?.toString() ?? data['teamId']?.toString();
      final incomingLeaderName =
          data['currentLeaderName']?.toString() ?? data['teamName']?.toString();
      final incomingBid =
          (data['currentBidLakhs'] as num?)?.toInt() ??
          (data['basePriceLakhs'] as num?)?.toInt() ??
          lot.basePriceLakhs;

      if (incomingVersion != null &&
          lot.id == _activeLot?.id &&
          incomingVersion < _stateVersion) {
        return;
      }

      if (mounted) {
        final isNewLot = lot.id != _activeLot?.id;
        final myTeamId = _teams
            .where((t) => t.userId == SupabaseService().currentUser?.id)
            .firstOrNull
            ?.id;
        final skippedRaw = data['skippedTeamIds'];
        final skippedList = skippedRaw is List
            ? skippedRaw.map((e) => e.toString()).toSet()
            : <String>{};

        setState(() {
          _activeLot = lot;
          _currentPlayer = player;
          _lotNumber = (data['lotNumber'] as num?)?.toInt() ?? _lotNumber + 1;
          _totalLots = (data['totalLots'] as num?)?.toInt() ?? _totalLots;
          _currentBidLakhs = incomingBid;
          _soldCount = (data['soldCount'] as num?)?.toInt() ?? _soldCount;
          _unsoldCount = (data['unsoldCount'] as num?)?.toInt() ?? _unsoldCount;
          _leaderTeamId = incomingLeaderId;
          _leaderTeamName = incomingLeaderName;
          if (incomingVersion != null) _stateVersion = incomingVersion;
          if (isNewLot) {
            _bidHistory.clear();
            _isBidPending = false;
            _isReconciling = false;
          }
          _secondsRemaining = serverSeconds;
          _skipsForCurrentLot
            ..clear()
            ..addAll(skippedList);
          _isSkipped = myTeamId != null && _skipsForCurrentLot.contains(myTeamId);
          if (data.containsKey('isPaused')) {
            _isPaused = isPaused;
          }
        });
        _localTimer?.cancel();
        if (!_isPaused) {
          _startLocalTimer();
          if (isNewLot && player != null) {
            SoundAnnouncer().announcePlayer(player, _lotNumber, _totalLots);
          }
        }
      }
    });

    // ── timer sync from server ──
    _socket.on('auction:timer', (data) {
      if (!mounted) return;
      final seconds = (data['seconds'] as num?)?.toInt() ?? _secondsRemaining;
      final isPaused = data['isPaused'] == true;
      setState(() {
        _secondsRemaining = seconds;
        if (data.containsKey('isPaused')) {
          _isPaused = isPaused;
        }
      });
      _localTimer?.cancel();
      if (!_isPaused) {
        _startLocalTimer();
      }
    });

    // ── bid placed ──
    _socket.on('auction:bid', (data) {
      if (!mounted) return;
      final teamId = data['teamId']?.toString();
      final teamName = data['teamName']?.toString();
      final amount = (data['amountLakhs'] as num?)?.toInt() ?? 0;
      final incomingVersion = (data['stateVersion'] as num?)?.toInt();

      if (incomingVersion != null && incomingVersion < _stateVersion) {
        return;
      }

      if (amount > _currentBidLakhs ||
          (incomingVersion != null && incomingVersion > _stateVersion)) {
        setState(() {
          _currentBidLakhs = amount;
          _leaderTeamId = teamId;
          _leaderTeamName = teamName;
          if (incomingVersion != null) _stateVersion = incomingVersion;
          _isBidPending = false;
          _isReconciling = false;
          if (teamId != null) _skipsForCurrentLot.remove(teamId);
          _bidHistory.insert(
            0,
            Bid(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              lotId: _activeLot?.id ?? '',
              teamId: teamId ?? '',
              teamName: teamName,
              amountLakhs: amount,
              placedAt: DateTime.now(),
            ),
          );
          _flashBid = true;
          _secondsRemaining = 15; // server resets timer on bid
        });
        _localTimer?.cancel();
        _startLocalTimer();

        Future.delayed(const Duration(milliseconds: 400), () {
          if (mounted) setState(() => _flashBid = false);
        });

        final user = SupabaseService().currentUser;
        final myTeam = _teams.where((t) => t.userId == user?.id).firstOrNull;
        if (myTeam?.id == teamId) {
          SoundAnnouncer().announceMyBid(amount);
        } else {
          SoundAnnouncer().announceBid(teamName ?? 'Team', amount);
        }
      }
    });

    // ── skip event ──
    _socket.on('auction:skip', (data) {
      if (!mounted) return;
      final teamId = data['teamId']?.toString();
      if (teamId != null) {
        setState(() => _skipsForCurrentLot.add(teamId));
      }
    });

    // ── lot SOLD ──
    _socket.on('auction:sold', (data) {
      if (!mounted) return;
      _localTimer?.cancel();

      final playerMap = data['player'] is Map
          ? Map<String, dynamic>.from(data['player'] as Map)
          : null;
      final winnerTeamMap = data['winnerTeam'] is Map
          ? Map<String, dynamic>.from(data['winnerTeam'] as Map)
          : null;
      final finalPrice = (data['finalPrice'] as num?)?.toInt() ?? _currentBidLakhs;

      final player = playerMap != null ? Player.fromJson(playerMap) : _currentPlayer;
      final winnerTeamName = winnerTeamMap?['team_name']?.toString() ?? _leaderTeamName ?? 'Team';

      setState(() {
        _soldCount = (data['soldCount'] as num?)?.toInt() ?? _soldCount + 1;
        _unsoldCount = (data['unsoldCount'] as num?)?.toInt() ?? _unsoldCount;
      });

      if (player != null) {
        SoundAnnouncer().announceSold(player.name, winnerTeamName, finalPrice);
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => SoldOverlayDialog(
              player: player,
              winnerTeamName: winnerTeamName,
              finalPriceLakhs: finalPrice,
            ),
          );
          Future.delayed(const Duration(milliseconds: 2500), () {
            if (mounted && Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          });
        }
      }

      // Refresh team purses after sale
      _refreshTeams();
    });

    // ── lot UNSOLD ──
    _socket.on('auction:unsold', (data) {
      if (!mounted) return;
      _localTimer?.cancel();

      final playerMap = data['player'] is Map
          ? Map<String, dynamic>.from(data['player'] as Map)
          : null;
      final player = playerMap != null ? Player.fromJson(playerMap) : _currentPlayer;

      setState(() {
        _soldCount = (data['soldCount'] as num?)?.toInt() ?? _soldCount;
        _unsoldCount = (data['unsoldCount'] as num?)?.toInt() ?? _unsoldCount + 1;
      });

      if (player != null) {
        SoundAnnouncer().announceUnsold(player.name);
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => SoldOverlayDialog(player: player),
          );
          Future.delayed(const Duration(milliseconds: 2000), () {
            if (mounted && Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          });
        }
      }
    });

    // ── paused / resumed / error ──
    _socket.on('auction:paused', (data) {
      if (!mounted) return;
      _localTimer?.cancel();
      setState(() {
        _isPaused = true;
        _isBidPending = false;
        if (data is Map && data['stateVersion'] is num) {
          _stateVersion = (data['stateVersion'] as num).toInt();
        }
      });
      SoundAnnouncer().stop();
    });

    _socket.on('auction:resumed', (data) {
      if (!mounted) return;
      setState(() {
        _isPaused = false;
        if (data is Map && data['stateVersion'] is num) {
          _stateVersion = (data['stateVersion'] as num).toInt();
        }
      });
      _startLocalTimer();
    });

    _socket.on('auction:error', (data) {
      if (!mounted) return;
      final msg = data is Map
          ? (data['message']?.toString() ?? 'Auction error occurred')
          : 'Auction error occurred';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.redAccent.shade700,
          duration: const Duration(seconds: 3),
        ),
      );
    });

    // ── unsold round flag ──
    _socket.on('auction:is_unsold_round', (_) {
      if (!mounted) return;
      setState(() => _isUnsoldRound = true);
    });

    // ── phase changes ──
    _socket.on('auction:phase', (data) {
      if (!mounted) return;
      _localTimer?.cancel();
      final phase = data['phase']?.toString();

      if (phase == 'unsold_selection') {
        _navigatingToNextScreen = true;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => UnsoldSelectionScreen(roomCode: widget.roomCode)),
        );
      } else if (phase == 'finished') {
        _navigatingToNextScreen = true;
        SoundAnnouncer().announcePhase('finished');
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => AnalysisScreen(roomCode: widget.roomCode)),
        );
      }
    });

    // ── lobby:teams (refreshed purses after bid resolved) ──
    _socket.on('lobby:teams', (data) {
      if (!mounted) return;
      final List rawTeams = data is List ? data : [];
      final teams = rawTeams.map((t) => RoomTeam.fromSocketMap(t)).toList();
      if (mounted) setState(() => _teams = teams);
    });

    // Join socket room as auction viewer
    _socket.joinRoom(widget.roomCode, page: 'auction');
  }

  // ── Local Timer ────────────────────────────────────────────────────────

  void _startLocalTimer() {
    _localTimer?.cancel();
    _localTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isPaused) return;
      if (_secondsRemaining > 0) {
        if (mounted) setState(() => _secondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  // ── Team Refresh ───────────────────────────────────────────────────────

  Future<void> _refreshTeams() async {
    if (_room == null) return;
    final updated = await SupabaseService().getRoomByCode(widget.roomCode);
    if (updated != null && mounted) {
      setState(() => _teams = updated.teams);
    }
  }

  // ── Actions → Authoritative Socket Ack ───────────────────────────────

  void _applyAuthoritativeSnapshot(Map<String, dynamic> snapshot) {
    final incomingVersion = (snapshot['stateVersion'] as num?)?.toInt();
    if (incomingVersion != null && incomingVersion < _stateVersion) return;

    final userId = SupabaseService().currentUser?.id;
    final myTeamId = _teams.where((t) => t.userId == userId).firstOrNull?.id;
    final skippedRaw = snapshot['skippedTeamIds'];
    final skipped = skippedRaw is List
        ? skippedRaw.map((e) => e.toString()).toSet()
        : null;

    setState(() {
      if (incomingVersion != null) _stateVersion = incomingVersion;
      if (snapshot['paused'] is bool) _isPaused = snapshot['paused'] as bool;
      if (snapshot['soldCount'] is num) _soldCount = (snapshot['soldCount'] as num).toInt();
      if (snapshot['unsoldCount'] is num) _unsoldCount = (snapshot['unsoldCount'] as num).toInt();
      if (snapshot['totalLots'] is num && (snapshot['totalLots'] as num).toInt() > 0) {
        _totalLots = (snapshot['totalLots'] as num).toInt();
      }
      if (snapshot['currentBidLakhs'] is num) {
        _currentBidLakhs = (snapshot['currentBidLakhs'] as num).toInt();
      }
      if (snapshot.containsKey('teamId')) {
        _leaderTeamId = snapshot['teamId']?.toString();
      }
      if (snapshot.containsKey('teamName')) {
        _leaderTeamName = snapshot['teamName']?.toString();
      }
      if (snapshot['timerSeconds'] is num) {
        _secondsRemaining = (snapshot['timerSeconds'] as num).toInt();
      }
      if (skipped != null) {
        _skipsForCurrentLot
          ..clear()
          ..addAll(skipped);
        _isSkipped = myTeamId != null && _skipsForCurrentLot.contains(myTeamId);
      }
    });
  }

  Future<void> _placeBid(int increment) async {
    if (_isBidPending || _isReconciling) return;
    final user = SupabaseService().currentUser;
    if (user == null || _activeLot == null) return;

    final myTeam = _teams.where((t) => t.userId == user.id).firstOrNull;
    if (myTeam == null) return;

    final nextBid = _currentBidLakhs + increment;
    if (myTeam.purseRemainingLakhs < nextBid) return;

    final requestId = 'mob-${myTeam.id}-${DateTime.now().millisecondsSinceEpoch}-${++_bidSeq}';
    setState(() => _isBidPending = true);

    final res = await _socket.placeBid(
      roomCode: widget.roomCode,
      lotId: _activeLot!.id,
      teamId: myTeam.id,
      amountLakhs: nextBid,
      incrementLakhs: increment,
      expectedVersion: _stateVersion > 0 ? _stateVersion : null,
      requestId: requestId,
    );

    if (!mounted) return;

    if (res != null && res['state'] is Map) {
      _applyAuthoritativeSnapshot(Map<String, dynamic>.from(res['state'] as Map));
    }

    final ok = res?['ok'] == true;
    final code = res?['code']?.toString();

    if (ok) {
      setState(() => _isBidPending = false);
      return;
    }

    if (code == 'ACK_TIMEOUT') {
      setState(() {
        _isBidPending = false;
        _isReconciling = true;
      });
      final syncRes = await _socket.syncAuctionState(widget.roomCode);
      if (mounted) {
        if (syncRes != null && syncRes['state'] is Map) {
          _applyAuthoritativeSnapshot(
            Map<String, dynamic>.from(syncRes['state'] as Map),
          );
        }
        setState(() => _isReconciling = false);
      }
      return;
    }

    setState(() => _isBidPending = false);
    final msg = res?['message']?.toString() ?? 'Bid rejected. Please try again.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.redAccent.shade700,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _skipCurrentLot() async {
    final user = SupabaseService().currentUser;
    if (user == null || _activeLot == null) return;

    final myTeam = _teams.where((t) => t.userId == user.id).firstOrNull;
    if (myTeam == null) return;

    setState(() {
      _isSkipped = true;
      _skipsForCurrentLot.add(myTeam.id);
    });

    SoundAnnouncer().announceSkip();
    await _socket.skipLot(
      roomCode: widget.roomCode,
      lotId: _activeLot!.id,
      teamId: myTeam.id,
    );
  }

  Future<void> _togglePause() async {
    if (_room == null) return;
    final user = SupabaseService().currentUser;
    final isAdmin = _room!.adminId == user?.id;
    if (!isAdmin) return;

    if (_isPaused) {
      setState(() => _isPaused = false);
      _startLocalTimer();
      await _socket.resumeAuction(widget.roomCode);
    } else {
      setState(() => _isPaused = true);
      _localTimer?.cancel();
      SoundAnnouncer().stop();
      await _socket.pauseAuction(widget.roomCode);
    }
  }

  Future<void> _confirmEndAuction() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'END AUCTION?',
          style: GoogleFonts.bebasNeue(color: AppColors.coral, letterSpacing: 1.5),
        ),
        content: const Text(
          'Are you sure you want to end this phase? If there are unsold players, the room will transition to the Unsold Round; otherwise the auction will finish.',
          style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('CANCEL', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('END PHASE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _socket.endMainAuction(widget.roomCode);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.gold)),
      );
    }

    final user = SupabaseService().currentUser;
    final isAdmin = _room != null && user != null && _room!.adminId == user.id;
    final myTeam = _teams.where((t) => t.userId == user?.id).firstOrNull;
    final isLeading = _leaderTeamId != null && myTeam != null && _leaderTeamId == myTeam.id;
    final displayPlayer = _currentPlayer ?? _activeLot?.player;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xF207070E),
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'ARENA',
              style: GoogleFonts.bebasNeue(
                color: AppColors.gold,
                fontSize: 20,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                widget.roomCode,
                style: GoogleFonts.spaceMono(fontSize: 10, color: AppColors.textMuted),
              ),
            ),
            if (_isUnsoldRound) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.coral.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.coral.withOpacity(0.4)),
                ),
                child: const Text(
                  'RE-AUCTION',
                  style: TextStyle(fontSize: 8, color: AppColors.coralLight, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            icon: Icon(
              SoundAnnouncer().isMuted ? Icons.volume_off : Icons.volume_up,
              size: 20,
              color: SoundAnnouncer().isMuted ? AppColors.textMuted : AppColors.gold,
            ),
            tooltip: SoundAnnouncer().isMuted ? 'Unmute Voice' : 'Mute Voice',
            onPressed: () {
              setState(() => SoundAnnouncer().toggleMute());
            },
          ),
          if (isAdmin) ...[
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              icon: Icon(
                _isPaused ? Icons.play_arrow : Icons.pause,
                size: 20,
                color: _isPaused ? AppColors.greenLight : AppColors.gold,
              ),
              tooltip: _isPaused ? 'Resume Auction' : 'Pause Auction',
              onPressed: _togglePause,
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              icon: const Icon(Icons.stop_circle_outlined, size: 20, color: AppColors.coralLight),
              tooltip: 'End Auction Phase',
              onPressed: _confirmEndAuction,
            ),
          ],
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _currentTab,
          children: [
            _buildTeamsTab(user?.id),
            _activeLot == null && displayPlayer == null
                ? _buildWaitingState()
                : _buildBidTab(myTeam, isLeading, displayPlayer),
            _buildPlayerTab(displayPlayer),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ── Tab 0: Bid Section (Flip Card + Timer + Bid Buttons + Feed) ─────────

  Widget _buildBidTab(RoomTeam? myTeam, bool isLeading, Player? displayPlayer) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildScoreboardTicker(),
          const SizedBox(height: 12),

          // 3D Flipping Player Header Card on new player arrival
          PlayerFlipCard(
            player: displayPlayer,
            lotNumber: _lotNumber,
            totalLots: _totalLots,
            sport: _room?.sport ?? 'ipl',
            basePriceLakhs: _activeLot?.basePriceLakhs ?? displayPlayer?.basePriceLakhs ?? 100,
          ),
          const SizedBox(height: 12),

          // Current Highest Bid & Countdown Ring Card
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: _flashBid ? AppColors.gold.withOpacity(0.2) : AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _flashBid ? AppColors.gold : AppColors.border,
                width: _flashBid ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isPaused ? 'AUCTION PAUSED' : 'CURRENT HIGHEST BID',
                        style: GoogleFonts.spaceMono(
                          color: _isPaused ? AppColors.red : AppColors.textMuted,
                          fontSize: 9.5,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Formatters.formatCurrency(_currentBidLakhs),
                        style: GoogleFonts.bebasNeue(
                          fontSize: 36,
                          letterSpacing: 1.5,
                          color: AppColors.gold,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.gavel_rounded, size: 13, color: AppColors.textMuted),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _leaderTeamName != null
                                  ? 'Led by: $_leaderTeamName ${isLeading ? "(YOU)" : ""}'
                                  : 'Opening Base Price',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isLeading ? AppColors.gold : AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                TimerRing(
                  seconds: _secondsRemaining,
                  size: 64,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Bidding Buttons Area
          BidButtons(
            currentBidLakhs: _currentBidLakhs,
            myTeam: myTeam,
            player: displayPlayer,
            squadLimit: _room?.squadLimit ?? 25,
            maxOverseas: _room?.maxOverseas ?? 8,
            isLeading: isLeading,
            isSkipped: _isSkipped,
            isPaused: _isPaused,
            isBidPending: _isBidPending,
            isReconciling: _isReconciling,
            skipCount: _skipsForCurrentLot.length,
            teamCount: _teams.length,
            onPlaceBid: _placeBid,
            onSkip: _skipCurrentLot,
          ),
          const SizedBox(height: 14),

          // Live Recent Bids Feed
          if (_bidHistory.isNotEmpty) ...[
            Text(
              'RECENT BIDS',
              style: GoogleFonts.spaceMono(
                color: AppColors.textMuted,
                fontSize: 10,
                letterSpacing: 1.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: _bidHistory.take(4).map((b) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Text('🔨', style: TextStyle(fontSize: 12)),
                            const SizedBox(width: 8),
                            Text(
                              b.teamName ?? 'Team',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          Formatters.formatCurrency(b.amountLakhs),
                          style: GoogleFonts.spaceMono(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.gold,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Tab 1: Full Player Data Section (All 10 Stats + Career Tabs) ────────

  Widget _buildPlayerTab(Player? displayPlayer) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildScoreboardTicker(),
          const SizedBox(height: 12),

          // Complete Player Card showing all 10 stats and career tabs
          PlayerCard(
            player: displayPlayer,
            lotNumber: _lotNumber,
            totalLots: _totalLots,
            sport: _room?.sport ?? 'ipl',
            compact: false,
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ── Tab 2: Teams Section (Purse, Squad Counts, Role Composition) ────────

  Widget _buildTeamsTab(String? currentUserId) {
    return TeamsListView(
      teams: _teams,
      leaderTeamName: _leaderTeamName,
      currentUserId: currentUserId,
      squadLimit: _room?.squadLimit ?? 25,
      maxOverseas: _room?.maxOverseas ?? 8,
      purseLakhs: _room?.purseLakhs ?? 12000,
    );
  }

  // ── Scoreboard Ticker ───────────────────────────────────────────────────

  Widget _buildScoreboardTicker() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.green.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.green.withOpacity(0.3)),
              ),
              child: Text(
                '✓ $_soldCount SOLD',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.greenLight,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.coral.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.coral.withOpacity(0.3)),
              ),
              child: Text(
                '✗ $_unsoldCount UNSOLD',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.coralLight,
                ),
              ),
            ),
          ],
        ),
        Text(
          '$_lotNumber / $_totalLots LOTS',
          style: GoogleFonts.spaceMono(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  // ── Bottom Navigation Bar (3 Sections matching Web) ─────────────────────

  Widget _buildBottomNav() {
    final timerColor = _secondsRemaining <= 5
        ? AppColors.red
        : _secondsRemaining <= 10
            ? AppColors.gold
            : AppColors.greenLight;

    final sportEmoji = _room?.sport == 'kabaddi'
        ? '🤼'
        : _room?.sport == 'football'
            ? '⚽'
            : '🏏';

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xF207070E),
        border: Border(
          top: BorderSide(color: Color(0x1FFFFFFF), width: 0.8),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              // 1. TEAMS TAB (Section 1 - moved from top right corner to bottom)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _currentTab = 0),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.group_rounded,
                            size: 19,
                            color: _currentTab == 0
                                ? AppColors.gold
                                : AppColors.textMuted,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Teams',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: _currentTab == 0
                                  ? AppColors.gold
                                  : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      // Teams Count Badge
                      Positioned(
                        top: 6,
                        right: 18,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: _currentTab == 0
                                ? AppColors.gold.withOpacity(0.2)
                                : Colors.white.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: _currentTab == 0
                                  ? AppColors.gold.withOpacity(0.5)
                                  : Colors.transparent,
                              width: 0.5,
                            ),
                          ),
                          child: Text(
                            '${_teams.length}',
                            style: TextStyle(
                              fontSize: 8.5,
                              color: _currentTab == 0
                                  ? AppColors.gold
                                  : AppColors.textMuted,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      if (_currentTab == 0)
                        Positioned(
                          bottom: 0,
                          child: Container(
                            width: 36,
                            height: 2.5,
                            decoration: BoxDecoration(
                              color: AppColors.gold,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // 2. BID TAB (Section 2 - Middle Section with live timer & current bid)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _currentTab = 1),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _currentBidLakhs > 0
                                ? Formatters.formatCurrency(_currentBidLakhs)
                                : 'BID',
                            style: GoogleFonts.bebasNeue(
                              fontSize: 18,
                              letterSpacing: 1.0,
                              color: _currentTab == 1
                                  ? AppColors.gold
                                  : _currentBidLakhs > 0
                                      ? AppColors.gold.withOpacity(0.65)
                                      : AppColors.textMuted,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Bid',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: _currentTab == 1
                                  ? AppColors.gold
                                  : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      // Live timer status dot indicator
                      Positioned(
                        top: 8,
                        right: 18,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: timerColor,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: timerColor.withOpacity(0.8),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_currentTab == 1)
                        Positioned(
                          bottom: 0,
                          child: Container(
                            width: 36,
                            height: 2.5,
                            decoration: BoxDecoration(
                              color: AppColors.gold,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // 3. PLAYER DATA TAB (Section 3 - Full Stats & Career Tabs)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _currentTab = 2),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            sportEmoji,
                            style: const TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Player',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: _currentTab == 2
                                  ? AppColors.gold
                                  : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      if (_currentTab == 2)
                        Positioned(
                          bottom: 0,
                          child: Container(
                            width: 36,
                            height: 2.5,
                            decoration: BoxDecoration(
                              color: AppColors.gold,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Standby State ───────────────────────────────────────────────────────

  Widget _buildWaitingState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppColors.gold),
            const SizedBox(height: 24),
            Text(
              'AUCTION STANDBY',
              style: GoogleFonts.bebasNeue(
                fontSize: 24,
                color: AppColors.gold,
                letterSpacing: 2.0,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Connected to room ${widget.roomCode}. Waiting for the host to present the next lot...',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.gold,
                side: const BorderSide(color: AppColors.gold),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('BACK TO LOBBY'),
              onPressed: () {
                _navigatingToNextScreen = true;
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => LobbyScreen(roomCode: widget.roomCode)),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
