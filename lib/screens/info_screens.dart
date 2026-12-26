import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../widgets/app_header.dart';

class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeader(title: 'HOW IT WORKS', subtitle: 'AUCTION GUIDE'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HOW AUCTION ARENA WORKS',
              style: GoogleFonts.bebasNeue(fontSize: 28, letterSpacing: 2.0, color: AppColors.gold),
            ),
            const SizedBox(height: 14),
            _buildStep('1', 'Create or Join a Room', 'Set up budget purse in Crores, squad limit, and overseas limits. Or enter a 6-character room code to join.'),
            _buildStep('2', 'Lobby & Ready Up', 'Chat and coordinate in the live room lobby. When ready, the host starts the auction with a single tap.'),
            _buildStep('3', 'Live 15-Second Bidding', 'Players are brought up one by one. Tap +25L, +50L, or +1Cr before the 15-second clock expires!'),
            _buildStep('4', 'Voice Announcer', 'Hear high-energy live commentary for lots, bids, and dramatic "SOLD!" gavel strikes.'),
            _buildStep('5', 'Unsold Round & Analysis', 'Nominate unsold players for a rapid second chance, then review comprehensive AI squad rankings and best playing XI.'),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(String num, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.gold.withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.gold),
            ),
            child: Center(
              child: Text(
                num,
                style: GoogleFonts.spaceMono(fontWeight: FontWeight.bold, color: AppColors.gold),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white)),
                const SizedBox(height: 3),
                Text(desc, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeader(title: 'AUCTION RULES', subtitle: 'BUDGET & LIMITS'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'OFFICIAL AUCTION REGULATIONS',
              style: GoogleFonts.bebasNeue(fontSize: 28, letterSpacing: 2.0, color: AppColors.gold),
            ),
            const SizedBox(height: 14),
            _buildRuleCard('Purse Budget Constraint', 'You cannot place a bid that exceeds your remaining purse balance. Budget management is vital to fill all required slots.'),
            _buildRuleCard('Overseas Cap Rule', 'Franchises may not exceed the overseas player quota (typically 8 players max). Bidding is locked for foreign players once cap is reached.'),
            _buildRuleCard('Squad Size Cap', 'Teams cannot exceed the maximum squad size (default: 25 players). Once full, bidding is automatically disabled.'),
            _buildRuleCard('Unanimous Skip', 'If all competing franchises tap "Skip Player", the current lot is immediately resolved as Unsold without waiting for the timer.'),
          ],
        ),
      ),
    );
  }

  Widget _buildRuleCard(String title, String desc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.gold)),
          const SizedBox(height: 4),
          Text(desc, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4)),
        ],
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeader(title: 'ABOUT ARENA', subtitle: 'VERSION 1.0'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          children: [
            const Center(child: Text('🏆', style: TextStyle(fontSize: 48))),
            const SizedBox(height: 12),
            Text(
              'AUCTION ARENA',
              style: GoogleFonts.bebasNeue(fontSize: 32, letterSpacing: 2.5, color: AppColors.gold),
            ),
            const SizedBox(height: 6),
            const Text(
              'The premier real-time sports auction simulation platform. Engineered with Flutter and powered natively by Supabase.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Platform', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      Text('Flutter 3.41 Mobile App', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                  Divider(color: AppColors.border, height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Backend & Realtime', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      Text('Supabase PostgreSQL & Realtime', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                  Divider(color: AppColors.border, height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Speech Engine', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      Text('Native Device Speech Synthesis', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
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
}
