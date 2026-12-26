import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/room_team.dart';

/// Teams section widget embedded directly in the bottom navigation of AuctionScreen.
/// Shows competing teams, purse status, squad limits, role breakdowns, and expandable squads.
class TeamsListView extends StatefulWidget {
  final List<RoomTeam> teams;
  final String? leaderTeamName;
  final String? currentUserId;
  final int squadLimit;
  final int maxOverseas;
  final int purseLakhs;

  const TeamsListView({
    super.key,
    required this.teams,
    this.leaderTeamName,
    this.currentUserId,
    this.squadLimit = 25,
    this.maxOverseas = 8,
    this.purseLakhs = 12000,
  });

  @override
  State<TeamsListView> createState() => _TeamsListViewState();
}

class _TeamsListViewState extends State<TeamsListView> {
  String? _expandedTeamId;

  @override
  Widget build(BuildContext context) {
    if (widget.teams.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('👥', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text(
                'NO COMPETING TEAMS YET',
                style: GoogleFonts.bebasNeue(
                  fontSize: 24,
                  letterSpacing: 2.0,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Teams that join this room will appear here in real time.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Summary Banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E1A29), Color(0xFF13131F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'COMPETING TEAMS',
                        style: GoogleFonts.bebasNeue(
                          fontSize: 18,
                          letterSpacing: 1.2,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '${widget.teams.length} Franchises In Arena',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _quotaChip('SQ', '${widget.squadLimit}'),
                    const SizedBox(width: 5),
                    _quotaChip('OS', '${widget.maxOverseas}'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Teams Cards List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.teams.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final team = widget.teams[index];
              final isLeader = widget.leaderTeamName != null &&
                  team.teamName == widget.leaderTeamName;
              final isMyTeam = widget.currentUserId != null &&
                  team.userId == widget.currentUserId;
              final isExpanded = _expandedTeamId == team.id;
              final color = AppColors.getTeamColor(index);

              // Role Breakdown
              int bat = 0, bwl = 0, wk = 0, ar = 0;
              for (final pick in team.picks) {
                final role = Formatters.normalizeRole(pick.player?.role);
                if (role == 'batsman' || role == 'st' || role == 'lw' || role == 'rw') {
                  bat++;
                } else if (role == 'bowler' || role == 'cb' || role == 'defender') {
                  bwl++;
                } else if (role == 'wicketkeeper' || role == 'gk' || role == 'raider') {
                  wk++;
                } else if (role == 'allrounder' || role == 'cm' || role == 'cdm') {
                  ar++;
                }
              }

              // Purse progress ratio
              final totalPurse = widget.purseLakhs > 0 ? widget.purseLakhs : 12000;
              final purseRatio = (team.purseRemainingLakhs / totalPurse).clamp(0.0, 1.0);

              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  gradient: isLeader
                      ? LinearGradient(
                          colors: [
                            color.withOpacity(0.18),
                            const Color(0xFF141320),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isLeader ? null : AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isLeader
                        ? AppColors.gold
                        : isMyTeam
                            ? AppColors.gold.withOpacity(0.5)
                            : AppColors.border,
                    width: isLeader ? 1.5 : 1.0,
                  ),
                  boxShadow: [
                    if (isLeader)
                      BoxShadow(
                        color: AppColors.gold.withOpacity(0.15),
                        blurRadius: 16,
                      ),
                  ],
                ),
                child: Column(
                  children: [
                    // Main Team Summary Row (Tappable to expand)
                    InkWell(
                      onTap: () {
                        setState(() {
                          _expandedTeamId = isExpanded ? null : team.id;
                        });
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Top Row: Team Name, Tags, Expand Icon
                            Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: color.withOpacity(0.6),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          team.teamName,
                                          style: GoogleFonts.bebasNeue(
                                            fontSize: 22,
                                            letterSpacing: 1.2,
                                            color: Colors.white,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (isLeader) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.gold.withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(4),
                                            border: Border.all(
                                                color: AppColors.gold.withOpacity(0.5)),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.gavel_rounded,
                                                  size: 10, color: AppColors.gold),
                                              SizedBox(width: 3),
                                              Text(
                                                'LEADER',
                                                style: TextStyle(
                                                  color: AppColors.gold,
                                                  fontSize: 8.5,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      if (isMyTeam) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.green.withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(4),
                                            border: Border.all(
                                                color: AppColors.green.withOpacity(0.4)),
                                          ),
                                          child: const Text(
                                            'YOU',
                                            style: TextStyle(
                                              color: AppColors.greenLight,
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                Icon(
                                  isExpanded
                                      ? Icons.keyboard_arrow_up
                                      : Icons.keyboard_arrow_down,
                                  color: AppColors.textMuted,
                                  size: 20,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Middle: Remaining Purse Display & Progress Bar
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Text('💰', style: TextStyle(fontSize: 12)),
                                    const SizedBox(width: 5),
                                    Text(
                                      '${Formatters.formatCurrency(team.purseRemainingLakhs)} Remaining',
                                      style: GoogleFonts.spaceMono(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.gold,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${team.squadCount}/${widget.squadLimit} Players',
                                  style: GoogleFonts.spaceMono(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: purseRatio,
                                minHeight: 4,
                                backgroundColor: Colors.white.withOpacity(0.06),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  purseRatio < 0.25
                                      ? AppColors.coral
                                      : purseRatio < 0.5
                                          ? AppColors.gold
                                          : AppColors.greenLight,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Bottom Badges: Squad details & overseas
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    _rolePill('🏏 Bat', bat),
                                    const SizedBox(width: 4),
                                    _rolePill('⚡ Bowl', bwl),
                                    const SizedBox(width: 4),
                                    _rolePill('🧤 WK', wk),
                                    const SizedBox(width: 4),
                                    _rolePill('🎯 AR', ar),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.04),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Text(
                                    '✈️ ${team.overseasCount}/${widget.maxOverseas}',
                                    style: GoogleFonts.spaceMono(
                                      fontSize: 10,
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Expandable Squad Picks List
                    if (isExpanded) ...[
                      const Divider(height: 1, color: AppColors.border),
                      if (team.picks.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'No players purchased yet.',
                            style: GoogleFonts.spaceMono(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          itemCount: team.picks.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 8, color: Colors.white10),
                          itemBuilder: (context, pIndex) {
                            final pick = team.picks[pIndex];
                            final p = pick.player;
                            return Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withOpacity(0.06),
                                  ),
                                  child: Center(
                                    child: Text(
                                      p?.role == 'bowler' ? '⚡' : '🏏',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p?.name ?? 'Player',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      Text(
                                        p?.role.replaceAll('_', ' ').toUpperCase() ??
                                            '',
                                        style: const TextStyle(
                                          fontSize: 9,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  Formatters.formatCurrency(pick.amountLakhs),
                                  style: GoogleFonts.spaceMono(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.gold,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _quotaChip(String label, String val) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 9,
              color: AppColors.textMuted,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            val,
            style: GoogleFonts.spaceMono(
              fontSize: 9,
              color: AppColors.gold,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _rolePill(String label, int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Text(
        '$label $count',
        style: const TextStyle(
          fontSize: 8.5,
          color: AppColors.textMuted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
