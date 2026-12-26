import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/player.dart';

class SoldOverlayDialog extends StatelessWidget {
  final Player player;
  final String? winnerTeamName;
  final int? finalPriceLakhs;

  const SoldOverlayDialog({
    super.key,
    required this.player,
    this.winnerTeamName,
    this.finalPriceLakhs,
  });

  @override
  Widget build(BuildContext context) {
    final isSold = winnerTeamName != null && finalPriceLakhs != null;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: const Color(0xF50D0D18),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSold ? AppColors.gold : AppColors.coral,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: (isSold ? AppColors.gold : AppColors.coral).withOpacity(0.35),
                blurRadius: 40,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isSold ? '🔨 SOLD!' : '❌ UNSOLD',
                style: GoogleFonts.bebasNeue(
                  fontSize: 42,
                  letterSpacing: 3.0,
                  color: isSold ? AppColors.gold : AppColors.coral,
                ),
              ),
              const SizedBox(height: 14),
              // Player Avatar
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surfaceLight,
                  border: Border.all(
                    color: (isSold ? AppColors.gold : AppColors.coral).withOpacity(0.5),
                    width: 2,
                  ),
                ),
                child: ClipOval(
                  child: player.photoUrl != null && player.photoUrl!.isNotEmpty
                      ? Image.network(
                          player.photoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Text('🏏', style: TextStyle(fontSize: 28)),
                          ),
                        )
                      : const Center(
                          child: Text('🏏', style: TextStyle(fontSize: 28)),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                player.name,
                style: GoogleFonts.bebasNeue(
                  fontSize: 26,
                  letterSpacing: 1.5,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              if (isSold) ...[
                Text(
                  'SOLD TO',
                  style: GoogleFonts.spaceMono(
                    fontSize: 10,
                    letterSpacing: 2.0,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  winnerTeamName!,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.gold.withOpacity(0.4)),
                  ),
                  child: Text(
                    Formatters.formatCurrency(finalPriceLakhs!),
                    style: GoogleFonts.spaceMono(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.gold,
                    ),
                  ),
                ),
              ] else ...[
                Text(
                  'Passed to Unsold Players Pool',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
