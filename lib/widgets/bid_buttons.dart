import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../models/room_team.dart';
import '../models/player.dart';

class BidButtons extends StatefulWidget {
  final int currentBidLakhs;
  final RoomTeam? myTeam;
  final Player? player;
  final int squadLimit;
  final int maxOverseas;
  final bool isLeading;
  final bool isSkipped;
  final bool isPaused;
  final bool isBidPending;
  final bool isReconciling;
  final int skipCount;
  final int teamCount;
  final Function(int increment) onPlaceBid;
  final VoidCallback onSkip;

  const BidButtons({
    super.key,
    required this.currentBidLakhs,
    required this.myTeam,
    required this.player,
    this.squadLimit = 25,
    this.maxOverseas = 8,
    required this.isLeading,
    required this.isSkipped,
    required this.isPaused,
    this.isBidPending = false,
    this.isReconciling = false,
    required this.skipCount,
    required this.teamCount,
    required this.onPlaceBid,
    required this.onSkip,
  });

  @override
  State<BidButtons> createState() => _BidButtonsState();
}

class _BidButtonsState extends State<BidButtons> {
  bool isConfirmingSkip = false;
  Timer? _skipTimer;

  @override
  void dispose() {
    _skipTimer?.cancel();
    super.dispose();
  }

  void _handleSkipTap() {
    if (isConfirmingSkip) {
      _skipTimer?.cancel();
      setState(() => isConfirmingSkip = false);
      widget.onSkip();
    } else {
      setState(() => isConfirmingSkip = true);
      _skipTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() => isConfirmingSkip = false);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final team = widget.myTeam;
    final player = widget.player;

    final squadFull = team != null && team.squadCount >= widget.squadLimit;
    final overseasFull = team != null &&
        player != null &&
        player.isOverseas &&
        team.overseasCount >= widget.maxOverseas;
    final purseInsuff =
        team != null && team.purseRemainingLakhs <= widget.currentBidLakhs;

    String? warningMsg;
    if (squadFull) {
      warningMsg = 'Squad Limit Reached (${team.squadCount}/${widget.squadLimit})';
    } else if (overseasFull) {
      warningMsg = 'Overseas Cap Reached';
    } else if (purseInsuff) {
      warningMsg = 'Insufficient Funds in Purse';
    }

    final busy = widget.isBidPending || widget.isReconciling;
    final canBid = team != null &&
        !widget.isSkipped &&
        !widget.isLeading &&
        !squadFull &&
        !overseasFull &&
        !purseInsuff &&
        !widget.isPaused &&
        !busy;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (warningMsg != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.red.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.red.withOpacity(0.35)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.warning_amber_rounded, size: 14, color: AppColors.red),
                const SizedBox(width: 6),
                Text(
                  warningMsg,
                  style: const TextStyle(
                    color: AppColors.red,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

        // +25 Lakhs Primary Bid Button
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: canBid ? () => widget.onPlaceBid(25) : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.background,
              disabledBackgroundColor: AppColors.surfaceLight,
              disabledForegroundColor: AppColors.textMuted,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: canBid ? 8 : 0,
              shadowColor: AppColors.gold.withOpacity(0.4),
            ),
            child: busy
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.isReconciling ? 'SYNCING STATE...' : 'PLACING BID...',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  )
                : Text(
                    widget.isLeading ? 'YOU ARE LEADING BID' : '+ ₹25 LAKHS',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),

        // Optional +50 Lakhs (if current bid >= 500L)
        if (widget.currentBidLakhs >= 500) ...[
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: canBid ? () => widget.onPlaceBid(50) : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.coralLight,
                backgroundColor: AppColors.coral.withOpacity(0.12),
                side: BorderSide(color: AppColors.coral.withOpacity(canBid ? 0.4 : 0.1)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                '+ ₹50 LAKHS',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],

        // Optional +1 Crore (if current bid >= 700L)
        if (widget.currentBidLakhs >= 700) ...[
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: canBid ? () => widget.onPlaceBid(100) : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.purpleLight,
                backgroundColor: AppColors.purple.withOpacity(0.12),
                side: BorderSide(color: AppColors.purple.withOpacity(canBid ? 0.4 : 0.1)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                '+ ₹1 CRORE',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],

        // Skip Button with confirmation
        SizedBox(
          width: double.infinity,
          height: 40,
          child: TextButton(
            onPressed: (widget.isSkipped || widget.isPaused || widget.isLeading)
                ? null
                : _handleSkipTap,
            style: TextButton.styleFrom(
              backgroundColor: isConfirmingSkip
                  ? AppColors.red.withOpacity(0.15)
                  : Colors.white.withOpacity(0.04),
              foregroundColor: isConfirmingSkip ? AppColors.red : AppColors.textSecondary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isConfirmingSkip
                      ? AppColors.red.withOpacity(0.4)
                      : AppColors.border,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  widget.isSkipped
                      ? '✓ Skipped'
                      : isConfirmingSkip
                          ? 'Confirm Skip?'
                          : 'Skip Player',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                if (widget.skipCount > 0 && !isConfirmingSkip)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Text(
                      '(${widget.skipCount}/${widget.teamCount})',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
