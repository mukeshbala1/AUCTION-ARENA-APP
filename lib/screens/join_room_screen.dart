import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../core/utils/room_share.dart';
import '../models/room.dart';
import '../services/supabase_service.dart';
import '../widgets/app_header.dart';
import '../widgets/app_footer.dart';
import 'lobby_screen.dart';
import 'auction_screen.dart';
import 'unsold_selection_screen.dart';
import 'analysis_screen.dart';

class JoinRoomScreen extends StatefulWidget {
  final String? prefillCode;

  const JoinRoomScreen({super.key, this.prefillCode});

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final _codeController = TextEditingController();
  final _teamNameController = TextEditingController();
  bool _isSearching = false;
  bool _isJoining = false;
  Room? _foundRoom;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final prefill = RoomShareHelper.sanitizeRoomCode(widget.prefillCode);
    if (prefill.isNotEmpty) {
      _codeController.text = prefill;
      WidgetsBinding.instance.addPostFrameCallback((_) => _findRoom(prefill));
    }
    final user = SupabaseService().currentUser;
    if (user != null) {
      SupabaseService().getProfile(user.id).then((p) {
        if (p != null && mounted) {
          setState(() {
            _teamNameController.text = p.teamName;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _teamNameController.dispose();
    super.dispose();
  }

  Future<void> _findRoom([String? overrideCode]) async {
    final code = RoomShareHelper.sanitizeRoomCode(overrideCode ?? _codeController.text);
    if (code.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a valid 6-character room code.';
        _foundRoom = null;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _errorMessage = null;
      _foundRoom = null;
    });

    try {
      final room = await SupabaseService().getRoomByCode(code);
      if (!mounted) return;
      if (room == null) {
        setState(() => _errorMessage = 'Room not found or expired. Check the code and try again.');
      } else {
        setState(() => _foundRoom = room);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not look up room: ${e.toString().replaceAll('Exception: ', '')}');
      }
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _handleJoin() async {
    final room = _foundRoom;
    final teamName = _teamNameController.text.trim();

    if (room == null) {
      await _findRoom();
      return;
    }
    if (teamName.isEmpty) {
      setState(() => _errorMessage = 'Please enter your team franchise name.');
      return;
    }

    setState(() {
      _isJoining = true;
      _errorMessage = null;
    });

    try {
      await SupabaseService().joinRoom(
        code: room.code,
        teamName: teamName,
        prefetchedRoom: room,
      );
      if (!mounted) return;

      Widget destination;
      if (room.status == 'active' || room.status == 'paused' || room.status == 'unsold_round') {
        destination = AuctionScreen(roomCode: room.code);
      } else if (room.status == 'unsold_selection') {
        destination = UnsoldSelectionScreen(roomCode: room.code);
      } else if (room.status == 'finished') {
        destination = AnalysisScreen(roomCode: room.code);
      } else {
        destination = LobbyScreen(roomCode: room.code);
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => destination),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString().replaceAll('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'active':
      case 'paused':
      case 'unsold_round':
        return AppColors.greenLight;
      case 'unsold_selection':
        return AppColors.coralLight;
      case 'finished':
        return AppColors.textMuted;
      default:
        return AppColors.gold;
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = _foundRoom;
    final mode = room?.modeConfig;
    final statusCol = room != null ? _statusColor(room.status) : AppColors.gold;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeader(title: 'JOIN ROOM', subtitle: 'ENTER CODE'),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(
                  child: Text('🎟️', style: TextStyle(fontSize: 48)),
                ),
                const SizedBox(height: 14),
                Text(
                  'ENTER THE ARENA',
                  style: GoogleFonts.bebasNeue(
                    fontSize: 34,
                    letterSpacing: 2.0,
                    color: AppColors.gold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Enter the 6-character room code shared by your friend to preview and join the live room.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                if (_errorMessage != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.red.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.red.withOpacity(0.4)),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: AppColors.red, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ),

                // Code input + Find button
                TextField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.spaceMono(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 8.0,
                    color: AppColors.gold,
                  ),
                  maxLength: 6,
                  onChanged: (_) {
                    if (_foundRoom != null || _errorMessage != null) {
                      setState(() {
                        _foundRoom = null;
                        _errorMessage = null;
                      });
                    }
                  },
                  onSubmitted: (_) => _findRoom(),
                  decoration: const InputDecoration(
                    labelText: '6-CHAR ROOM CODE',
                    hintText: '7X9K2P',
                    counterText: '',
                    prefixIcon: Icon(Icons.pin_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: _isSearching ? null : () => _findRoom(),
                    icon: _isSearching
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.gold,
                            ),
                          )
                        : const Icon(Icons.search_rounded, size: 18),
                    label: Text(_isSearching ? 'SEARCHING...' : 'FIND ROOM'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.gold,
                      side: BorderSide(color: AppColors.gold.withOpacity(0.5)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                // Room Preview Card
                if (room != null && mode != null) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.gold.withOpacity(0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.gold.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.gold.withOpacity(0.3)),
                              ),
                              alignment: Alignment.center,
                              child: Text(mode.icon, style: const TextStyle(fontSize: 24)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    room.code,
                                    style: GoogleFonts.spaceMono(
                                      color: AppColors.gold,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 3.0,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    room.modeLabel,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusCol.withOpacity(0.14),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: statusCol.withOpacity(0.5)),
                              ),
                              child: Text(
                                room.status.toUpperCase().replaceAll('_', ' '),
                                style: TextStyle(
                                  color: statusCol,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Teams Progress
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Players in Room',
                                style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                            Text(
                              '${room.teams.length} / ${room.maxTeams} teams',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (room.teams.length / room.maxTeams).clamp(0.0, 1.0),
                            minHeight: 6,
                            backgroundColor: Colors.white.withOpacity(0.07),
                            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Settings Summary Grid
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildStatChip('Purse', Formatters.formatCurrency(room.purseLakhs)),
                            _buildStatChip('Squad', '${room.squadLimit} players'),
                            _buildStatChip('Overseas', '${room.maxOverseas} max'),
                            _buildStatChip('Order', room.playerOrder),
                          ],
                        ),
                        const SizedBox(height: 16),

                        TextField(
                          controller: _teamNameController,
                          decoration: const InputDecoration(
                            labelText: 'Your Team Name in this Room',
                            hintText: 'e.g. Kolkata Knights',
                            prefixIcon: Icon(Icons.shield_outlined, size: 20),
                          ),
                        ),
                        const SizedBox(height: 16),

                        SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isJoining ? null : _handleJoin,
                            child: _isJoining
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      color: AppColors.background,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    room.status == 'waiting'
                                        ? 'ENTER ROOM LOBBY 🚀'
                                        : 'REJOIN ${room.status.toUpperCase()}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const AppFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 9, color: AppColors.textMuted)),
          Text(
            value,
            style: GoogleFonts.spaceMono(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
