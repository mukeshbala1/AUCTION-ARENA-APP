import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/config/auction_modes.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/room.dart';
import '../services/supabase_service.dart';
import '../widgets/app_header.dart';
import '../widgets/player_avatar.dart';
import 'analysis_screen.dart';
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
  String _roleFilter = 'all';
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

    final room = _room;
    final teams = room?.teams ?? [];
    final currentTeam = teams.isNotEmpty
        ? teams[_selectedTeamIndex.clamp(0, teams.length - 1)]
        : null;
    final mode = AuctionModes.getMode(room?.sport);
    final totalSpent = teams.fold<int>(
      0,
      (sum, t) => sum + ((room?.purseLakhs ?? 0) - t.purseRemainingLakhs).clamp(0, 999999),
    );

    final filteredPicks = (currentTeam?.picks ?? []).where((pick) {
      if (_roleFilter == 'all') return true;
      return Formatters.normalizeRole(pick.player?.role) == _roleFilter;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeader(
        title: 'FINAL SQUADS',
        subtitle: 'ROOM ${widget.roomCode}',
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome_outlined,
                color: AppColors.greenLight, size: 20),
            tooltip: 'AI Analysis',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => AnalysisScreen(roomCode: widget.roomCode)),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.download_rounded,
                color: AppColors.gold, size: 20),
            tooltip: 'Export PDF/CSV',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => ExportScreen(roomCode: widget.roomCode)),
              );
            },
          ),
        ],
      ),
      body: teams.isEmpty
          ? const Center(
              child: Text('No squads found for this room',
                  style: TextStyle(color: AppColors.textMuted)),
            )
          : Column(
              children: [
                // Completed Summary Banner matching SquadsPage.jsx
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.green.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.green.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Text('✅', style: TextStyle(fontSize: 24)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${widget.roomCode} · ${mode.icon} ${mode.label} · ${teams.length} Teams',
                              style: const TextStyle(
                                color: AppColors.greenLight,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Total spent across all teams: ${Formatters.formatCurrency(totalSpent)}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Team Tabs Selector
                SizedBox(
                  height: 46,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                            color: isSelected
                                ? color.withOpacity(0.18)
                                : AppColors.surfaceCard,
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
                                decoration: BoxDecoration(
                                    color: color, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                t.teamName,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${t.picks.length}',
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 10,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Team Purse / Quota Summary
                if (currentTeam != null)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem('SQUAD',
                            '${currentTeam.picks.length}/${room?.squadLimit ?? 25}'),
                        _buildStatItem('OVERSEAS',
                            '${currentTeam.overseasCount}/${room?.maxOverseas ?? 8}'),
                        _buildStatItem(
                          'PURSE LEFT',
                          Formatters.formatCurrency(
                              currentTeam.purseRemainingLakhs),
                        ),
                      ],
                    ),
                  ),

                // Role Filter Pills matching SquadsPage.jsx
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _buildRoleChip('all', 'ALL'),
                      _buildRoleChip('batsman', 'BAT'),
                      _buildRoleChip('allrounder', 'ALL-R'),
                      _buildRoleChip('bowler', 'BOWL'),
                      _buildRoleChip('wicketkeeper', 'WK'),
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                // Player List
                Expanded(
                  child: filteredPicks.isEmpty
                      ? const Center(
                          child: Text(
                            'No players match this filter',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          itemCount: filteredPicks.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final pick = filteredPicks[index];
                            final p = pick.player;
                            final roleColor = AppColors.getRoleColor(p?.role);

                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceCard,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    '#${index + 1}',
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  PlayerAvatar(
                                    player: p,
                                    size: 42,
                                    border: Border.all(
                                      color: roleColor.withOpacity(0.55),
                                      width: 1.5,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                p?.name ?? 'Player',
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              AppColors.getCountryFlag(
                                                  p?.country),
                                              style:
                                                  const TextStyle(fontSize: 12),
                                            ),
                                            if (p?.isOverseas == true) ...[
                                              const SizedBox(width: 4),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 4,
                                                        vertical: 1),
                                                decoration: BoxDecoration(
                                                  color: AppColors.gold
                                                      .withOpacity(0.15),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: const Text(
                                                  'OS',
                                                  style: TextStyle(
                                                    fontSize: 8,
                                                    color: AppColors.gold,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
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
                                    Formatters.formatCurrency(
                                        pick.pricePaidLakhs),
                                    style: GoogleFonts.jetBrainsMono(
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

  Widget _buildRoleChip(String key, String label) {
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
        backgroundColor: AppColors.surfaceCard,
        side: BorderSide(color: selected ? AppColors.gold : AppColors.border),
        onSelected: (_) => setState(() => _roleFilter = key),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.jetBrainsMono(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.gold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
              fontSize: 9, color: AppColors.textMuted, letterSpacing: 0.5),
        ),
      ],
    );
  }
}
