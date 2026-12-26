import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/room.dart';
import '../models/auction_lot.dart';
import '../services/socket_service.dart';
import '../services/supabase_service.dart';
import '../widgets/app_header.dart';
import 'auction_screen.dart';
import 'analysis_screen.dart';

class UnsoldSelectionScreen extends StatefulWidget {
  final String roomCode;

  const UnsoldSelectionScreen({super.key, required this.roomCode});

  @override
  State<UnsoldSelectionScreen> createState() => _UnsoldSelectionScreenState();
}

class _UnsoldSelectionScreenState extends State<UnsoldSelectionScreen> {
  Room? _room;
  List<AuctionLot> _unsoldLots = [];
  final Set<String> _selectedLotIds = {};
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
    if (!mounted) return;
    if (room == null) return;

    final lots = await SupabaseService().getRoomLots(room.id);
    final unsold = lots.where((l) => l.status == 'unsold').toList();
    final nominatedIds = await SupabaseService().getNominatedLotIds(room.id);

    if (mounted) {
      setState(() {
        _room = room;
        _unsoldLots = unsold;
        _selectedLotIds.addAll(nominatedIds);
        _isLoading = false;
      });
    }
  }

  void _setupSocket() {
    // When backend emits unsold:start_auction (after admin:start re-auction),
    // all clients navigate to AuctionScreen
    _socket.on('unsold:start_auction', (_) {
      if (!mounted) return;
      _navigatingToNextScreen = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => AuctionScreen(roomCode: widget.roomCode)),
      );
    });

    // If admin triggers phase:finished directly
    _socket.on('auction:phase', (data) {
      if (!mounted) return;
      final phase = data['phase']?.toString();
      if (phase == 'finished') {
        _navigatingToNextScreen = true;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => AnalysisScreen(roomCode: widget.roomCode)),
        );
      } else if (phase == 'unsold_selection') {
        // already here — no-op
      }
    });

    // Join socket room as unsold selection page
    _socket.joinRoom(widget.roomCode, page: 'unsold');
  }

  Future<void> _toggleNominate(AuctionLot lot) async {
    final user = SupabaseService().currentUser;
    if (user == null || _room == null) return;

    final myTeam = _room!.teams.where((t) => t.userId == user.id).firstOrNull;
    if (myTeam == null) return;

    final isSelected = _selectedLotIds.contains(lot.id);
    setState(() {
      if (isSelected) {
        _selectedLotIds.remove(lot.id);
      } else {
        _selectedLotIds.add(lot.id);
      }
    });

    // Still persists nomination state to Supabase for cross-refresh consistency
    if (isSelected) {
      await SupabaseService().removeNomination(teamId: myTeam.id, lotId: lot.id);
    } else {
      await SupabaseService().nominateUnsoldPlayer(
        roomId: _room!.id,
        teamId: myTeam.id,
        lotId: lot.id,
      );
    }

    // Notify others via socket
    await _socket.markTeamDone(widget.roomCode, myTeam.id);
  }

  Future<void> _startReAuction() async {
    if (_room == null) return;
    setState(() => _isStarting = true);

    try {
      if (_selectedLotIds.isEmpty) {
        // No players selected → finish auction
        await _socket.startUnsoldAuction(
          roomCode: widget.roomCode,
          lotIds: [],
        );
        return;
      }

      // Emit via socket — backend handles lot re-initialization
      await _socket.startUnsoldAuction(
        roomCode: widget.roomCode,
        lotIds: _selectedLotIds.toList(),
      );
      // Navigation happens via 'unsold:start_auction' socket event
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
                    padding: const EdgeInsets.all(16),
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
                          'Select players you want brought back for the rapid re-auction round. (${_selectedLotIds.length} nominated)',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  Expanded(
                    child: _unsoldLots.isEmpty
                        ? const Center(
                            child: Text(
                              'No unsold players in this room',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _unsoldLots.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final lot = _unsoldLots[index];
                              final p = lot.player;
                              final isNominated = _selectedLotIds.contains(lot.id);
                              final roleColor = AppColors.getRoleColor(p?.role);

                              return InkWell(
                                onTap: () => _toggleNominate(lot),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                                          fontSize: 20,
                                          color: isNominated ? AppColors.gold : AppColors.textMuted,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              p?.name ?? 'Player',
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
                                        Formatters.formatCurrency(lot.basePriceLakhs),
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
                  const SizedBox(height: 14),

                  if (isAdmin)
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isStarting ? null : _startReAuction,
                        child: _isStarting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(color: AppColors.background, strokeWidth: 2),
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
                      padding: EdgeInsets.symmetric(vertical: 8),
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
}
