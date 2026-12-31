import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../core/config/auction_modes.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/room_share.dart';
import '../models/room.dart';
import '../models/room_team.dart';
import '../services/socket_service.dart';
import '../services/supabase_service.dart';
import '../widgets/app_header.dart';
import '../widgets/app_footer.dart';
import 'auction_screen.dart';

class LobbyScreen extends StatefulWidget {
  final String roomCode;

  const LobbyScreen({super.key, required this.roomCode});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  Room? _room;
  List<RoomTeam> _teams = [];
  bool _isLoading = true;
  bool _isStarting = false;
  final SocketService _socket = SocketService();

  bool _isNavigatingToAuction = false;

  @override
  void initState() {
    super.initState();
    _loadRoom();
    _setupSocket();
  }

  @override
  void dispose() {
    _socket.off('lobby:teams');
    _socket.off('lobby:ready');
    _socket.off('auction:started');
    _socket.off('auction:error');
    if (!_isNavigatingToAuction) {
      _socket.leaveRoom(widget.roomCode);
    }
    super.dispose();
  }

  Future<void> _loadRoom() async {
    final room = await SupabaseService().getRoomByCode(widget.roomCode);
    if (!mounted) return;

    if (room != null) {
      if (room.status == 'active') {
        _isNavigatingToAuction = true;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => AuctionScreen(roomCode: widget.roomCode)),
        );
        return;
      }
      if (mounted) {
        setState(() {
          _room = room;
          _teams = room.teams;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _setupSocket() {
    // Listen for team list updates from backend
    _socket.on('lobby:teams', (data) {
      if (!mounted) return;
      final List rawTeams = data is List ? data : [];
      final teams = rawTeams.map((t) => RoomTeam.fromSocketMap(t)).toList();
      setState(() => _teams = teams);
    });

    // Listen for individual ready-state changes
    _socket.on('lobby:ready', (data) {
      if (!mounted) return;
      final teamId = data['teamId']?.toString();
      final isReady = data['isReady'] == true;
      setState(() {
        for (final t in _teams) {
          if (t.id == teamId) t.isReady = isReady;
        }
      });
    });

    // Auction started → go to AuctionScreen
    _socket.on('auction:started', (_) {
      if (!mounted) return;
      _isNavigatingToAuction = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => AuctionScreen(roomCode: widget.roomCode)),
      );
    });

    // Authoritative server error (e.g., failed lot insert / mode mismatch)
    _socket.on('auction:error', (data) {
      if (!mounted) return;
      final msg = data is Map ? (data['message']?.toString() ?? 'Auction error') : 'Auction error';
      setState(() => _isStarting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.redAccent.shade700,
          duration: const Duration(seconds: 5),
        ),
      );
    });

    // Join the room socket channel
    _socket.joinRoom(widget.roomCode, page: 'lobby');
  }

  Future<void> _toggleReady() async {
    final user = SupabaseService().currentUser;
    if (user == null) return;

    final myTeam = _teams.where((t) => t.userId == user.id).firstOrNull;
    if (myTeam == null) return;

    final newReady = !myTeam.isReady;
    // Optimistic UI
    setState(() => myTeam.isReady = newReady);
    await _socket.setReady(widget.roomCode, myTeam.id, newReady);
  }

  Future<void> _startAuction() async {
    if (_room == null) return;
    setState(() => _isStarting = true);

    try {
      // admin:start fires via socket → backend initializes lots + emits 'auction:started'
      await _socket.startAuction(widget.roomCode);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to start auction: $e'),
            backgroundColor: Colors.redAccent.shade700,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  void _copyCode() {
    Clipboard.setData(ClipboardData(text: widget.roomCode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Room code ${widget.roomCode} copied to clipboard!'),
        backgroundColor: AppColors.surfaceLight,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showShareInviteSheet() {
    final inviteUrl = RoomShareHelper.buildInviteUrl(widget.roomCode);
    final plainMessage = RoomShareHelper.buildInviteMessage(
      roomCode: widget.roomCode,
      sport: _room?.sport,
      roomName: _room?.roomName,
      inviteUrl: inviteUrl,
    );
    final whatsappMessage = RoomShareHelper.buildInviteMessage(
      roomCode: widget.roomCode,
      sport: _room?.sport,
      roomName: _room?.roomName,
      inviteUrl: inviteUrl,
      whatsappFormat: true,
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'INVITE FRIENDS',
              style: GoogleFonts.bebasNeue(
                fontSize: 24,
                letterSpacing: 1.5,
                color: AppColors.gold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              inviteUrl,
              style: GoogleFonts.spaceMono(fontSize: 10, color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                SharePlus.instance.share(
                  ShareParams(
                    text: whatsappMessage,
                    subject: RoomShareHelper.buildEmailSubject(widget.roomCode),
                  ),
                );
              },
              icon: const Icon(Icons.share_rounded, size: 18),
              label: const Text('SHARE INVITE MESSAGE'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: inviteUrl));
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invite link copied!')),
                );
              },
              icon: const Icon(Icons.link_rounded, size: 18),
              label: const Text('COPY INVITE LINK'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.gold,
                side: BorderSide(color: AppColors.gold.withOpacity(0.4)),
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: plainMessage));
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Full invite message copied!')),
                );
              },
              icon: const Icon(Icons.copy_all_rounded, size: 16),
              label: const Text('COPY FULL INVITE MESSAGE'),
              style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditSettingsDialog() {
    if (_room == null) return;
    final mode = AuctionModes.getMode(_room!.sport);
    double purseCr = (_room!.purseLakhs / 100.0).clamp(
      mode.minPurseLakhs / 100.0,
      mode.maxPurseLakhs / 100.0,
    );
    double squad = _room!.squadLimit.toDouble().clamp(
      mode.minSquadLimit.toDouble(),
      mode.maxSquadLimit.toDouble(),
    );
    double overseas = _room!.maxOverseas.toDouble().clamp(
      mode.minMaxOverseas.toDouble(),
      mode.maxMaxOverseas.toDouble(),
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            'EDIT ROOM SETTINGS',
            style: GoogleFonts.bebasNeue(color: AppColors.gold, letterSpacing: 1.5),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Purse', style: TextStyle(fontSize: 12)),
                  Text('${purseCr.round()} Cr',
                      style: GoogleFonts.spaceMono(color: AppColors.gold)),
                ],
              ),
              Slider(
                value: purseCr,
                min: mode.minPurseLakhs / 100.0,
                max: mode.maxPurseLakhs / 100.0,
                divisions: ((mode.maxPurseLakhs - mode.minPurseLakhs) ~/ 500),
                activeColor: AppColors.gold,
                onChanged: (val) => setDlgState(() => purseCr = val),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Squad Limit', style: TextStyle(fontSize: 12)),
                  Text('${squad.round()} Players',
                      style: GoogleFonts.spaceMono(color: AppColors.gold)),
                ],
              ),
              if (mode.allowedSquadLimits != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Wrap(
                    spacing: 6,
                    children: mode.allowedSquadLimits!
                        .map((n) => ChoiceChip(
                              label: Text('$n', style: const TextStyle(fontSize: 11)),
                              selected: squad.round() == n,
                              selectedColor: AppColors.gold,
                              onSelected: (_) =>
                                  setDlgState(() => squad = n.toDouble()),
                            ))
                        .toList(),
                  ),
                )
              else
                Slider(
                  value: squad,
                  min: mode.minSquadLimit.toDouble(),
                  max: mode.maxSquadLimit.toDouble(),
                  divisions: mode.maxSquadLimit - mode.minSquadLimit,
                  activeColor: AppColors.gold,
                  onChanged: (val) => setDlgState(() => squad = val),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Overseas Quota', style: TextStyle(fontSize: 12)),
                  Text('${overseas.round()} Overseas',
                      style: GoogleFonts.spaceMono(color: AppColors.gold)),
                ],
              ),
              if (mode.allowedMaxOverseas != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Wrap(
                    spacing: 8,
                    children: mode.allowedMaxOverseas!
                        .map((n) => ChoiceChip(
                              label: Text('$n', style: const TextStyle(fontSize: 11)),
                              selected: overseas.round() == n,
                              selectedColor: AppColors.gold,
                              onSelected: (_) =>
                                  setDlgState(() => overseas = n.toDouble()),
                            ))
                        .toList(),
                  ),
                )
              else
                Slider(
                  value: overseas,
                  min: mode.minMaxOverseas.toDouble(),
                  max: mode.maxMaxOverseas.toDouble(),
                  divisions: mode.maxMaxOverseas - mode.minMaxOverseas,
                  activeColor: AppColors.gold,
                  onChanged: (val) => setDlgState(() => overseas = val),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('CANCEL', style: TextStyle(color: AppColors.textMuted)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await SupabaseService().updateRoomSettings(_room!.id, {
                  'purse_lakhs': (purseCr * 100).toInt(),
                  'squad_limit': squad.toInt(),
                  'max_overseas': overseas.toInt(),
                });
                _loadRoom();
              },
              child: const Text('SAVE SETTINGS'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService().currentUser;
    final isAdmin = _room != null && user != null && _room!.adminId == user.id;
    final myTeam = _teams.where((t) => t.userId == user?.id).firstOrNull;
    final readyCount = _teams.where((t) => t.isReady).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeader(
        title: 'ROOM LOBBY',
        subtitle: 'CODE: ${widget.roomCode}',
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.settings_outlined, color: AppColors.gold, size: 20),
              tooltip: 'Edit Settings',
              onPressed: _showEditSettingsDialog,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
          : RefreshIndicator(
              color: AppColors.gold,
              onRefresh: _loadRoom,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Code Banner
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF201808), Color(0xFF13131F)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.gold.withOpacity(0.4)),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold.withOpacity(0.12),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            _room?.roomName?.isNotEmpty == true
                                ? _room!.roomName!
                                : 'LIVE AUCTION ROOM',
                            style: GoogleFonts.bebasNeue(
                              fontSize: 22,
                              letterSpacing: 1.5,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                widget.roomCode,
                                style: GoogleFonts.spaceMono(
                                  fontSize: 34,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 8.0,
                                  color: AppColors.gold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.copy_rounded, color: AppColors.gold, size: 20),
                                tooltip: 'Copy Code',
                                onPressed: _copyCode,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Share this code with up to ${_room?.maxTeams ?? 10} friends to join the auction',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 36,
                            child: OutlinedButton.icon(
                              onPressed: _showShareInviteSheet,
                              icon: const Icon(Icons.share_rounded, size: 15),
                              label: const Text(
                                'INVITE FRIENDS / SHARE LINK',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.gold,
                                side: BorderSide(color: AppColors.gold.withOpacity(0.45)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Room Settings Chips
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            alignment: WrapAlignment.center,
                            children: [
                              _buildPill(
                                '${AuctionModes.getMode(_room?.sport).icon} ${AuctionModes.getMode(_room?.sport).tag}',
                                AppColors.gold,
                              ),
                              _buildPill(
                                '💰 ${(_room?.purseLakhs ?? 12000) ~/ 100} Cr Purse',
                                AppColors.greenLight,
                              ),
                              _buildPill(
                                '👥 Max ${_room?.squadLimit ?? 25} Squad',
                                AppColors.blueLight,
                              ),
                              _buildPill(
                                '✈️ Max ${_room?.maxOverseas ?? 8} Overseas',
                                AppColors.coralLight,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Teams Waiting List Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'TEAMS IN LOBBY (${_teams.length}/${_room?.maxTeams ?? 10})',
                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            letterSpacing: 2.0,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMuted,
                          ),
                        ),
                        Text(
                          '$readyCount READY',
                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            letterSpacing: 1.0,
                            fontWeight: FontWeight.bold,
                            color: readyCount == _teams.length && _teams.isNotEmpty
                                ? AppColors.greenLight
                                : AppColors.gold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Teams List
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _teams.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final team = _teams[index];
                        final isMe = team.userId == user?.id;
                        final color = AppColors.getTeamColor(index);

                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isMe ? AppColors.gold.withOpacity(0.5) : AppColors.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Row(
                                  children: [
                                    Text(
                                      team.user?.avatarUrl ?? '🦁',
                                      style: const TextStyle(fontSize: 18),
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              team.teamName,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                            if (isMe) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 5, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: AppColors.gold.withOpacity(0.2),
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: const Text(
                                                  'YOU',
                                                  style: TextStyle(
                                                    color: AppColors.gold,
                                                    fontSize: 8,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        Text(
                                          team.user?.displayName ?? 'Manager',
                                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: team.isReady
                                      ? AppColors.green.withOpacity(0.15)
                                      : Colors.white.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: team.isReady
                                        ? AppColors.green.withOpacity(0.4)
                                        : AppColors.border,
                                  ),
                                ),
                                child: Text(
                                  team.isReady ? 'READY ✓' : 'WAITING...',
                                  style: TextStyle(
                                    color: team.isReady ? AppColors.greenLight : AppColors.textMuted,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 28),

                    // Ready Toggle Button
                    if (myTeam != null)
                      SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: _toggleReady,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: myTeam.isReady ? AppColors.greenLight : AppColors.gold,
                            backgroundColor: myTeam.isReady
                                ? AppColors.green.withOpacity(0.1)
                                : AppColors.gold.withOpacity(0.1),
                            side: BorderSide(
                              color: myTeam.isReady ? AppColors.greenLight : AppColors.gold,
                            ),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(
                            myTeam.isReady ? 'READY TO AUCTION ✓ (CLICK TO UNREADY)' : 'MARK AS READY 👍',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),

                    // Start Auction Button (Admin Only)
                    if (isAdmin)
                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isStarting ? null : _startAuction,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.gold,
                            foregroundColor: AppColors.background,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 8,
                            shadowColor: AppColors.gold.withOpacity(0.4),
                          ),
                          child: _isStarting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(color: AppColors.background, strokeWidth: 2),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text('🚀', style: TextStyle(fontSize: 18)),
                                    const SizedBox(width: 8),
                                    Text(
                                      'START AUCTION NOW',
                                      style: GoogleFonts.bebasNeue(
                                        fontSize: 20,
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.02),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('⏳', style: TextStyle(fontSize: 14)),
                            SizedBox(width: 8),
                            Text(
                              'Waiting for host admin to start the auction...',
                              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    const AppFooter(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
