import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/room.dart';
import '../services/supabase_service.dart';
import '../widgets/app_header.dart';
import 'export_screen.dart';

class SquadsScreen extends StatefulWidget {
  final String roomCode;

  const SquadsScreen({super.key, required this.roomCode});

  @override
  State<SquadsScreen> createState() => _SquadsScreenState();
}

class _SquadsScreenState extends State<SquadsScreen> {
  Room? _room;
  int _selectedTeamIndex = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRoom();
  }

  Future<void> _loadRoom() async {
    final room = await SupabaseService().getRoomByCode(widget.roomCode);
    if (mounted) {
      setState(() {
        _room = room;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.gold)),
      );
    }

    final teams = _room?.teams ?? [];
    final currentTeam = teams.isNotEmpty ? teams[_selectedTeamIndex] : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeader(
        title: 'FINAL SQUADS',
        subtitle: 'ROOM ${widget.roomCode}',
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded, color: AppColors.gold, size: 20),
            tooltip: 'Export',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ExportScreen(roomCode: widget.roomCode)),
              );
            },
          ),
        ],
      ),
      body: teams.isEmpty
          ? const Center(
              child: Text('No squads found for this room', style: TextStyle(color: AppColors.textMuted)),
            )
          : Column(
              children: [
                // Team Tabs Selector
                Container(
                  height: 48,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: teams.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final t = teams[index];
                      final isSelected = _selectedTeamIndex == index;
                      final color = AppColors.getTeamColor(index);

                      return InkWell(
                        onTap: () => setState(() => _selectedTeamIndex = index),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: isSelected ? color.withOpacity(0.18) : AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? color : AppColors.border,
                              width: isSelected ? 1.5 : 1.0,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                t.teamName,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected ? Colors.white : AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '(${t.picks.length})',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isSelected ? color : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Team Summary Card
                if (currentTeam != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatItem('PURSE REMAINING', Formatters.formatCurrency(currentTeam.purseRemainingLakhs)),
                          _buildStatItem('SQUAD PLAYERS', '${currentTeam.picks.length}/${_room?.squadLimit ?? 25}'),
                          _buildStatItem('OVERSEAS', '${currentTeam.overseasCount}/${_room?.maxOverseas ?? 8}'),
                        ],
                      ),
                    ),
                  ),

                // Player List
                Expanded(
                  child: currentTeam == null || currentTeam.picks.isEmpty
                      ? const Center(
                          child: Text(
                            'No players in this squad',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          itemCount: currentTeam.picks.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final pick = currentTeam.picks[index];
                            final p = pick.player;
                            final roleColor = AppColors.getRoleColor(p?.role);

                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    '#${index + 1}',
                                    style: GoogleFonts.spaceMono(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              p?.name ?? 'Player',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              AppColors.getCountryFlag(p?.country),
                                              style: const TextStyle(fontSize: 12),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${Formatters.getRoleLabel(p?.role)} • Base: ${Formatters.formatCurrency(p?.basePriceLakhs ?? 0)}',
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
                                    Formatters.formatCurrency(pick.pricePaidLakhs),
                                    style: GoogleFonts.spaceMono(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.gold,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.spaceMono(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.gold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 9, color: AppColors.textMuted, letterSpacing: 0.5),
        ),
      ],
    );
  }
}
