import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';

class TimerRing extends StatelessWidget {
  final int seconds;
  final int maxSeconds;
  final double size;

  const TimerRing({
    super.key,
    required this.seconds,
    this.maxSeconds = 15,
    this.size = 80,
  });

  @override
  Widget build(BuildContext context) {
    final isCritical = seconds <= 5;
    final progress = (seconds / maxSeconds).clamp(0.0, 1.0);
    final timerColor = isCritical ? AppColors.red : AppColors.gold;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background track
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: 1.0,
              strokeWidth: 5,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white.withOpacity(0.06)),
            ),
          ),
          // Active animated progress
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 5,
              strokeCap: StrokeCap.round,
              valueColor: AlwaysStoppedAnimation<Color>(timerColor),
            ),
          ),
          // Inner glowing pulsing effect if critical
          if (isCritical)
            Container(
              width: size * 0.7,
              height: size * 0.7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.red.withOpacity(0.12),
              ),
            ),
          // Centered timer text
          Text(
            '$seconds',
            style: GoogleFonts.spaceMono(
              color: timerColor,
              fontSize: size * 0.32,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
