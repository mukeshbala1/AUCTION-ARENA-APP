import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/player.dart';

/// 3D Animated Flip Card for the Bid Section of AuctionScreen.
/// Gracefully rotates and flips into view whenever a new player lot arrives.
class PlayerFlipCard extends StatefulWidget {
  final Player? player;
  final int lotNumber;
  final int totalLots;
  final String sport;
  final int basePriceLakhs;

  const PlayerFlipCard({
    super.key,
    required this.player,
    required this.lotNumber,
    required this.totalLots,
    this.sport = 'ipl',
    this.basePriceLakhs = 100,
  });

  @override
  State<PlayerFlipCard> createState() => _PlayerFlipCardState();
}

class _PlayerFlipCardState extends State<PlayerFlipCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  String? _lastPlayerId;

  @override
  void initState() {
    super.initState();
    _lastPlayerId = widget.player?.id;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(PlayerFlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.player?.id != _lastPlayerId ||
        oldWidget.lotNumber != widget.lotNumber) {
      _lastPlayerId = widget.player?.id;
      _controller.reset();
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    if (player == null) {
      return Container(
        height: 140,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('⏳', style: TextStyle(fontSize: 28)),
            const SizedBox(height: 8),
            Text(
              'WAITING FOR NEXT PLAYER…',
              style: GoogleFonts.spaceMono(
                color: AppColors.textMuted,
                fontSize: 11,
                letterSpacing: 2.0,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    final roleColor = AppColors.getRoleColor(player.role);
    final flag = AppColors.getCountryFlag(player.country);
    final sportEmoji = widget.sport == 'kabaddi'
        ? '🤼'
        : widget.sport == 'football'
            ? '⚽'
            : '🏏';

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        // 3D rotation around Y axis with perspective
        final angle = (1.0 - _animation.value) * (math.pi / 2);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001) // perspective
            ..rotateY(angle),
          child: Opacity(
            opacity: _animation.value.clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1B1824), Color(0xFF10101A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: roleColor.withOpacity(0.4), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: roleColor.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Circular Avatar with Glowing Ring and Country Flag
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceLight,
                    border: Border.all(
                      color: roleColor.withOpacity(0.8),
                      width: 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: roleColor.withOpacity(0.35),
                        blurRadius: 18,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: player.photoUrl != null &&
                            player.photoUrl!.isNotEmpty
                        ? Image.network(
                            player.photoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Center(
                              child: Text(
                                sportEmoji,
                                style: const TextStyle(fontSize: 28),
                              ),
                            ),
                          )
                        : Center(
                            child: Text(
                              sportEmoji,
                              style: const TextStyle(fontSize: 28),
                            ),
                          ),
                  ),
                ),
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF13131F),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withOpacity(0.2),
                        width: 0.8,
                      ),
                    ),
                    child: Text(flag, style: const TextStyle(fontSize: 14)),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),

            // Player Info & Badges
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Lot number
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'LOT #${widget.lotNumber} ${widget.totalLots > 0 ? "OF ${widget.totalLots}" : ""}',
                        style: GoogleFonts.spaceMono(
                          color: AppColors.textMuted,
                          fontSize: 9,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.green.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: AppColors.green.withOpacity(0.3)),
                        ),
                        child: Text(
                          'Base: ${Formatters.formatCurrency(widget.basePriceLakhs > 0 ? widget.basePriceLakhs : player.basePriceLakhs)}',
                          style: const TextStyle(
                            color: AppColors.greenLight,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),

                  // Player Name
                  Text(
                    player.name,
                    style: GoogleFonts.bebasNeue(
                      fontSize: 24,
                      letterSpacing: 1.5,
                      color: Colors.white,
                      height: 1.1,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),

                  // Batting & Bowling Style
                  if ((player.battingStyle != null &&
                          player.battingStyle != 'none') ||
                      (player.bowlingStyle != null &&
                          player.bowlingStyle != 'none'))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        [
                          if (player.battingStyle != null &&
                              player.battingStyle != 'none')
                            '${Formatters.formatStyle(player.battingStyle!)} Bat',
                          if (player.bowlingStyle != null &&
                              player.bowlingStyle != 'none')
                            Formatters.formatStyle(player.bowlingStyle!),
                        ].join(' • '),
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                  // Badges Row
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      _badge(
                        label: player.role.replaceAll('_', ' ').toUpperCase(),
                        color: roleColor,
                      ),
                      if (player.isCapped)
                        _badge(
                          label: 'CAPPED',
                          color: const Color(0xFF6495ED),
                        ),
                      if (player.isOverseas)
                        _badge(
                          label: 'OVERSEAS',
                          color: AppColors.gold,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge({required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.4), width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 8.5,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
