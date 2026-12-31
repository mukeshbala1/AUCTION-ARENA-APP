import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/room.dart';
import '../models/auction_lot.dart';
import '../services/socket_service.dart';
import '../services/supabase_service.dart';
import '../widgets/app_header.dart';
import '../widgets/player_avatar.dart';
import 'auction_screen.dart';
import 'analysis_screen.dart';

class UnsoldSelectionScreen extends StatefulWidget {
  final String roomCode;

  const UnsoldSelectionScreen({super.key, required this.roomCode});

  @override
  State<UnsoldSelectionScreen> createState() => _UnsoldSelectionScreenState();
}

class _UnsoldSelectionScreenState extends State<UnsoldSelectionScreen> {
  static const int _maxSelections = 5;

  Room? _room;
  List<AuctionLot> _unsoldLots = [];
  final Set<String> _selectedLotIds = {};
  final Set<String> _doneTeamIds = {};
  String _roleFilter = 'all';
  bool _isDone = false;
  bool _isLoading = true;
  bool _isStarting = false;
  bool _navigatingToNextScreen = false;
  final SocketService _socket = SocketService();

  @override
  void initState() {
    super.initState();
    _loadUnsoldLots();
    _setupSocket();
  }

  @override
  void dispose() {
    _socket.off('auction:phase');
    _socket.off('unsold:start_auction');
    _socket.off('unsold:team_done');
    if (!_navigatingToNextScreen) {
      _socket.leaveRoom(widget.roomCode);
    }
    super.dispose();
  }

  Future<void> _loadUnsoldLots() async {
    final room = await SupabaseService().getRoomByCode(widget.roomCode);
    if (!mounted || room == null) return;

    final lots = await SupabaseService().getRoomLots(room.id, sport: room.sport);
    final unsold = lots.where((l) => l.status == 'unsold').toList();
    final nominatedIds = await SupabaseService().getNominatedLotIds(room.id);
    final userId = SupabaseService().currentUser?.id;
    final myTeam = room.teams.where((t) => t.userId == userId).firstOrNull;
    final readyTeams =
        room.teams.where((t) => t.unsoldReady).map((t) => t.id).toSet();

    if (mounted) {
      setState(() {
        _room = room;
        _unsoldLots = unsold;
        _selectedLotIds
          ..clear()
          ..addAll(nominatedIds);
        _doneTeamIds
          ..clear()
          ..addAll(readyTeams);
        _isDone = myTeam != null && readyTeams.contains(myTeam.id);
        _isLoading = false;
      });
    }
  }

  void _setupSocket() {
    _socket.on('unsold:team_done', (data) {
      if (!mounted) return;
      final teamId = data is Map ? data['teamId']?.toString() : null;
      if (teamId != null && teamId.isNotEmpty) {
        setState(() => _doneTeamIds.add(teamId));
      }
    });

    _socket.on('unsold:start_auction', (_) {
      if (!mounted) return;
      _navigatingToNextScreen = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => AuctionScreen(roomCode: widget.roomCode),
        ),
      );
    });

    _socket.on('auction:phase', (data) {
      if (!mounted) return;
      final phase = data is Map ? data['phase']?.toString() : null;
      if (phase == 'finished') {
        _navigatingToNextScreen = true;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => AnalysisScreen(roomCode: widget.roomCode),
          ),
        );
      }
    });

    _socket.joinRoom(widget.roomCode, page: 'unsold');
  }

  Future<void> _toggleNominate(AuctionLot lot) async {
    if (_isDone) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You already locked in your unsold selections.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final user = SupabaseService().currentUser;
    if (user == null || _room == null) return;

    final myTeam = _room!.teams.where((t) => t.userId == user.id).firstOrNull;
    if (myTeam == null) return;

    final isSelected = _selectedLotIds.contains(lot.id);
    if (!isSelected && _selectedLotIds.length >= _maxSelections) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum $_maxSelections unsold players can be selected.'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() {
      if (isSelected) {
        _selectedLotIds.remove(lot.id);
      } else {
        _selectedLotIds.add(lot.id);
      }
    });

    if (isSelected) {
      await SupabaseService().removeNomination(
        teamId: myTeam.id,
        lotId: lot.id,
      );
    } else {
      await SupabaseService().nominateUnsoldPlayer(
        roomId: _room!.id,
        teamId: myTeam.id,
        lotId: lot.id,
      );
    }
  }

  Future<void> _confirmDone() async {
    final user = SupabaseService().currentUser;
    if (user == null || _room == null || _isDone) return;

    final myTeam = _room!.teams.where((t) => t.userId == user.id).firstOrNull;
    if (myTeam == null) return;

    setState(() {
      _isDone = true;
      _doneTeamIds.add(myTeam.id);
    });

    try {
      await SupabaseService().client
          .from('room_teams')
          .update({'unsold_ready': true})
          .eq('id', myTeam.id);
    } catch (_) {}

    await _socket.markTeamDone(widget.roomCode, myTeam.id);
  }

  Future<void> _startReAuction() async {
    if (_room == null) return;
    setState(() => _isStarting = true);

    try {
      await _socket.startUnsoldAuction(
        roomCode: widget.roomCode,
        lotIds: _selectedLotIds.toList(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start unsold round: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService().currentUser;
    final isAdmin = _room != null && user != null && _room!.adminId == user.id;
    final totalTeams = _room?.teams.length ?? 0;

    final filteredLots = _roleFilter == 'all'
        ? _unsoldLots
        : _unsoldLots.where((l) {
            final role = Formatters.normalizeRole(l.player?.role);
            return role == _roleFilter;
          }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeader(
        title: 'UNSOLD ROUND',
        subtitle: 'CODE: ${widget.roomCode}',
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.gold.withOpacity(0.3)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'UNSOLD PLAYERS SELECTION',
                          style: GoogleFonts.bebasNeue(
                            fontSize: 22,
                            letterSpacing: 1.5,
                            color: AppColors.gold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Pick up to $_maxSelections unsold players for the rapid re-auction. (${_selectedLotIds.length}/$_maxSelections selected)',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'TEAMS DONE: ${_doneTeamIds.length}/$totalTeams',
                          style: GoogleFonts.spaceMono(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: _doneTeamIds.length >= totalTeams && totalTeams > 0
                                ? AppColors.greenLight
                                : AppColors.gold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Role Filter Chips
                  SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _buildFilterChip('all', 'ALL'),
                        _buildFilterChip('batsman', 'BAT'),
                        _buildFilterChip('allrounder', 'AR'),
                        _buildFilterChip('bowler', 'BOWL'),
                        _buildFilterChip('wicketkeeper', 'WK'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  Expanded(
                    child: filteredLots.isEmpty
                        ? const Center(
                            child: Text(
                              'No unsold players match this filter',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          )
                        : ListView.separated(
                            itemCount: filteredLots.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final lot = filteredLots[index];
                              final p = lot.player;
                              final isNominated = _selectedLotIds.contains(lot.id);
                              final roleColor = AppColors.getRoleColor(p?.role);

                              return InkWell(
                                onTap: () => _toggleNominate(lot),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: isNominated
                                        ? AppColors.gold.withOpacity(0.12)
                                        : AppColors.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isNominated
                                          ? AppColors.gold
                                          : AppColors.border,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        isNominated ? '☑' : '☐',
                                        style: TextStyle(
                                          fontSize: 18,
                                          color: isNominated
                                              ? AppColors.gold
                                              : AppColors.textMuted,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      PlayerAvatar(
                                        player: p,
                                        size: 38,
                                        border: Border.all(
                                          color: roleColor.withOpacity(0.5),
                                          width: 1.2,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              p?.name ?? 'Player',
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${Formatters.getRoleLabel(p?.role)} • ${p?.country ?? "—"}',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: roleColor,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        Formatters.formatCurrency(
                                            lot.basePriceLakhs),
                                        style: GoogleFonts.spaceMono(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.gold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 12),

                  if (!_isDone) ...[
                    SizedBox(
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: _confirmDone,
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: Text(
                          'DONE SELECTING (${_selectedLotIds.length}/$_maxSelections)',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.greenLight,
                          side: const BorderSide(color: AppColors.green),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: AppColors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppColors.green.withOpacity(0.35)),
                      ),
                      child: const Text(
                        '✓ Your selections are locked in',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.greenLight,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],

                  if (isAdmin)
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isStarting ? null : _startReAuction,
                        child: _isStarting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    color: AppColors.background,
                                    strokeWidth: 2),
                              )
                            : Text(
                                _selectedLotIds.isEmpty
                                    ? 'FINISH AUCTION (SKIP ROUND) 🏁'
                                    : 'START RE-AUCTION (${_selectedLotIds.length} PLAYERS) 🚀',
                              ),
                      ),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        'Waiting for admin to start the unsold re-auction round...',
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final selected = _roleFilter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: selected ? AppColors.background : AppColors.textSecondary,
          ),
        ),
        selected: selected,
        selectedColor: AppColors.gold,
        backgroundColor: AppColors.surface,
        side: BorderSide(color: selected ? AppColors.gold : AppColors.border),
        onSelected: (_) => setState(() => _roleFilter = key),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
