import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/room_team.dart';

class TeamsDrawer extends StatefulWidget {
  final List<RoomTeam> teams;
  final String? leaderTeamName;
  final String? currentUserId;
  final int squadLimit;

  const TeamsDrawer({
    super.key,
    required this.teams,
    this.leaderTeamName,
    this.currentUserId,
    this.squadLimit = 25,
  });

  @override
  State<TeamsDrawer> createState() => _TeamsDrawerState();
}

class _TeamsDrawerState extends State<TeamsDrawer> {
  String? expandedTeamId;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'COMPETING TEAMS (${widget.teams.length})',
                  style: GoogleFonts.spaceMono(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    letterSpacing: 2.0,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'PURSE / SQUAD',
                  style: GoogleFonts.spaceMono(
                    color: AppColors.textMuted,
                    fontSize: 9,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: widget.teams.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final team = widget.teams[index];
                final isLeader = widget.leaderTeamName != null &&
                    team.teamName == widget.leaderTeamName;
                final isMyTeam = widget.currentUserId != null &&
                    team.userId == widget.currentUserId;
                final isExpanded = expandedTeamId == team.id;
                final color = AppColors.getTeamColor(index);

                // Role breakdown
                int bat = 0, bwl = 0, wk = 0, ar = 0;
                for (final pick in team.picks) {
                  final role = Formatters.normalizeRole(pick.player?.role);
                  if (role == 'batsman' || role == 'st' || role == 'lw' || role == 'rw') bat++;
                  else if (role == 'bowler' || role == 'cb' || role == 'defender') bwl++;
                  else if (role == 'wicketkeeper' || role == 'gk' || role == 'raider') wk++;
                  else if (role == 'allrounder' || role == 'cm' || role == 'cdm') ar++;
                }

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: isLeader ? color.withOpacity(0.08) : AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isLeader
                          ? color.withOpacity(0.6)
                          : isMyTeam
                              ? AppColors.gold.withOpacity(0.4)
                              : AppColors.border,
                      width: isLeader || isMyTeam ? 1.5 : 1.0,
                    ),
                  ),
                  child: Column(
                    children: [
                      // Team Header Card
                      InkWell(
                        onTap: () {
                          setState(() {
                            expandedTeamId = isExpanded ? null : team.id;
                          });
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              // Team color dot
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              // Team name & badges
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            team.teamName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: AppColors.textPrimary,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (isMyTeam) ...[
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
                                        if (isLeader) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 5, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.green.withOpacity(0.2),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Text(
                                              'LEADING ↑',
                                              style: TextStyle(
                                                color: AppColors.greenLight,
                                                fontSize: 8,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    // Mini role chips
                                    Row(
                                      children: [
                                        _buildMiniRoleChip('BAT', bat, AppColors.blueLight),
                                        const SizedBox(width: 4),
                                        _buildMiniRoleChip('BWL', bwl, AppColors.gold),
                                        const SizedBox(width: 4),
                                        _buildMiniRoleChip('WK', wk, AppColors.coralLight),
                                        const SizedBox(width: 4),
                                        _buildMiniRoleChip('AR', ar, AppColors.greenLight),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              // Purse & Count
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    Formatters.formatCurrency(team.purseRemainingLakhs),
                                    style: GoogleFonts.spaceMono(
                                      color: AppColors.gold,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${team.squadCount}/${widget.squadLimit}',
                                    style: GoogleFonts.spaceMono(
                                      color: AppColors.textMuted,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                isExpanded
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Expanded Squad List
                      if (isExpanded)
                        Container(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.2),
                            border: const Border(
                              top: BorderSide(color: AppColors.border),
                            ),
                          ),
                          child: team.picks.isEmpty
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: Text(
                                    'No players bought yet',
                                    style: TextStyle(
                                        fontSize: 11, color: AppColors.textMuted),
                                  ),
                                )
                              : Column(
                                  children: team.picks.map((pick) {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 4),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              pick.player?.name ?? 'Player',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textPrimary,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Text(
                                            Formatters.formatCurrency(pick.pricePaidLakhs),
                                            style: GoogleFonts.spaceMono(
                                              fontSize: 11,
                                              color: AppColors.gold,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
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

  Widget _buildMiniRoleChip(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.25), width: 0.5),
      ),
      child: Text(
        '$label $count',
        style: TextStyle(
          color: color,
          fontSize: 8,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
