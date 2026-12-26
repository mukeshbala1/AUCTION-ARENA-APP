import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/player.dart';

class PlayerCard extends StatefulWidget {
  final Player? player;
  final int lotNumber;
  final int totalLots;
  final String sport;
  final bool compact;

  const PlayerCard({
    super.key,
    required this.player,
    required this.lotNumber,
    required this.totalLots,
    this.sport = 'ipl',
    this.compact = false,
  });

  @override
  State<PlayerCard> createState() => _PlayerCardState();
}

class _PlayerCardState extends State<PlayerCard> {
  String selectedTab = 'last_ipl';

  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    if (player == null) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('⏳', style: TextStyle(fontSize: 40)),
            const SizedBox(height: 12),
            Text(
              'WAITING FOR LOT TO BEGIN...',
              style: GoogleFonts.spaceMono(
                color: AppColors.textMuted,
                fontSize: 12,
                letterSpacing: 2.0,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final roleColor = AppColors.getRoleColor(player.role);
    final flag = AppColors.getCountryFlag(player.country);

    final tabs = widget.sport == 'ipl'
        ? [
            {'key': 'last_ipl', 'label': 'LAST IPL'},
            {'key': 'total_ipl', 'label': 'IPL CAREER'},
            {'key': 'total_t20', 'label': 'T20 TOTAL'},
          ]
        : widget.sport == 'kabaddi'
            ? [
                {'key': 'total_ipl', 'label': 'PKL CAREER'},
              ]
            : [
                {'key': 'total_ipl', 'label': 'CAREER'},
              ];

    final statsObj = selectedTab == 'last_ipl'
        ? player.statsLastIpl
        : selectedTab == 'total_ipl'
            ? player.statsTotalIpl
            : player.statsTotalT20;

    // Complete stats list matching web frontend
    final statFields = widget.sport == 'ipl'
        ? [
            {'key': 'matches', 'label': 'M'},
            {'key': 'runs', 'label': 'RUNS'},
            {'key': 'wickets', 'label': 'WKTS'},
            {'key': 'average', 'label': 'AVG'},
            {'key': 'strike_rate', 'label': 'SR'},
            {'key': 'economy', 'label': 'ECO'},
            {'key': 'highest_score', 'label': 'HS'},
            {'key': 'best_bowling', 'label': 'BB'},
            {'key': 'fifties', 'label': '50S'},
            {'key': 'hundreds', 'label': '100S'},
          ]
        : widget.sport == 'kabaddi'
            ? [
                {'key': 'matches', 'label': 'M'},
                {'key': 'raid_points', 'label': 'RAID PTS'},
                {'key': 'tackle_points', 'label': 'TKL PTS'},
                {'key': 'super_raids', 'label': 'S.RAIDS'},
                {'key': 'super_tackles', 'label': 'S.TACKLES'},
                {'key': 'high_5s', 'label': 'HIGH-5S'},
              ]
            : [
                {'key': 'matches', 'label': 'M'},
                {'key': 'goals', 'label': 'GOALS'},
                {'key': 'assists', 'label': 'ASSISTS'},
                {'key': 'clean_sheets', 'label': 'CS'},
                {'key': 'pass_accuracy', 'label': 'PASS %'},
                {'key': 'rating', 'label': 'RATING'},
              ];

    return Container(
      padding: EdgeInsets.all(widget.compact ? 16 : 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF161522), Color(0xFF0F0E18)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Lot Number
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'LOT #${widget.lotNumber} OF ${widget.totalLots > 0 ? widget.totalLots : "—"}',
              style: GoogleFonts.spaceMono(
                color: AppColors.textMuted,
                fontSize: 10,
                letterSpacing: 2.0,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Player Avatar with Flag & Glowing Ring
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: widget.compact ? 76 : 92,
                height: widget.compact ? 76 : 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surfaceLight,
                  border: Border.all(color: roleColor.withOpacity(0.7), width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: roleColor.withOpacity(0.3),
                      blurRadius: 25,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: player.photoUrl != null && player.photoUrl!.isNotEmpty
                      ? Image.network(
                          player.photoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _buildAvatarPlaceholder(),
                        )
                      : _buildAvatarPlaceholder(),
                ),
              ),
              Positioned(
                bottom: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Color(0xFF13131F),
                    shape: BoxShape.circle,
                  ),
                  child: Text(flag, style: const TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Player Name
          Text(
            player.name,
            style: GoogleFonts.bebasNeue(
              fontSize: widget.compact ? 28 : 34,
              letterSpacing: 2.5,
              color: Colors.white,
              height: 1.0,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),

          // Batting / Bowling styles
          if ((player.battingStyle != null && player.battingStyle != 'none') ||
              (player.bowlingStyle != null && player.bowlingStyle != 'none'))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                [
                  if (player.battingStyle != null && player.battingStyle != 'none')
                    '${Formatters.formatStyle(player.battingStyle!)} Bat',
                  if (player.bowlingStyle != null && player.bowlingStyle != 'none')
                    Formatters.formatStyle(player.bowlingStyle!),
                ].join(' • ').toUpperCase(),
                style: const TextStyle(
                  fontSize: 10.5,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
                textAlign: TextAlign.center,
              ),
            ),

          // Role, Capped, Overseas, Base Price Badges
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              _buildBadge(
                label: player.role.replaceAll('_', ' ').toUpperCase(),
                bgColor: roleColor.withOpacity(0.15),
                textColor: roleColor,
                borderColor: roleColor.withOpacity(0.4),
              ),
              if (player.isCapped)
                _buildBadge(
                  label: 'CAPPED',
                  bgColor: const Color(0xFF6495ED).withOpacity(0.12),
                  textColor: const Color(0xFF8ABCE8),
                  borderColor: const Color(0xFF6495ED).withOpacity(0.3),
                ),
              if (player.isOverseas)
                _buildBadge(
                  label: 'OVERSEAS',
                  bgColor: AppColors.gold.withOpacity(0.12),
                  textColor: AppColors.gold,
                  borderColor: AppColors.gold.withOpacity(0.35),
                ),
              _buildBadge(
                label: 'BASE: ${Formatters.formatCurrency(player.basePriceLakhs)}',
                bgColor: AppColors.green.withOpacity(0.12),
                textColor: AppColors.greenLight,
                borderColor: AppColors.green.withOpacity(0.3),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Stat Season Tabs: [LAST IPL] [IPL CAREER] [T20 TOTAL]
          if (tabs.length > 1)
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: tabs.map((tab) {
                  final isSelected = selectedTab == tab['key'];
                  return Expanded(
                    child: InkWell(
                      onTap: () => setState(() => selectedTab = tab['key']!),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.gold.withOpacity(0.15)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                          border: isSelected
                              ? Border.all(color: AppColors.gold.withOpacity(0.4))
                              : null,
                        ),
                        child: Text(
                          tab['label']!,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                            color: isSelected ? AppColors.gold : AppColors.textMuted,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 12),

          // 10-Item Stats Grid (matches web)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: statFields.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: widget.compact ? 3 : 3,
              childAspectRatio: 1.65,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
            ),
            itemBuilder: (context, index) {
              final f = statFields[index];
              final rawVal = statsObj[f['key']];
              final val = rawVal != null ? rawVal.toString() : '—';
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF141320),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white.withOpacity(0.06)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      val,
                      style: GoogleFonts.spaceMono(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      f['label']!,
                      style: const TextStyle(
                        fontSize: 8.5,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarPlaceholder() {
    return Center(
      child: Text(
        widget.sport == 'kabaddi'
            ? '🤼'
            : widget.sport == 'football'
                ? '⚽'
                : '🏏',
        style: const TextStyle(fontSize: 34),
      ),
    );
  }

  Widget _buildBadge({
    required String label,
    required Color bgColor,
    required Color textColor,
    required Color borderColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 9.5,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
