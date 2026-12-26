import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import 'auth_screen.dart';
import 'info_screens.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Top Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RichText(
                    text: TextSpan(
                      text: 'AUCTION ',
                      style: GoogleFonts.bebasNeue(
                        color: AppColors.gold,
                        fontSize: 24,
                        letterSpacing: 2.0,
                      ),
                      children: [
                        TextSpan(
                          text: 'ARENA',
                          style: GoogleFonts.bebasNeue(
                            color: Colors.white,
                            fontSize: 24,
                            letterSpacing: 2.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AuthScreen(initialIsSignUp: false)),
                      );
                    },
                    style: TextButton.styleFrom(foregroundColor: AppColors.gold),
                    child: const Text('SIGN IN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 36),

              // Pill Tag
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.gold.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.gold.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('⚡', style: TextStyle(fontSize: 12)),
                    const SizedBox(width: 6),
                    Text(
                      'REAL-TIME MULTIPLAYER SPORTS AUCTIONS',
                      style: GoogleFonts.spaceMono(
                        color: AppColors.gold,
                        fontSize: 9,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Hero Heading
              Text(
                'BUILD YOUR\nDREAM SQUAD',
                style: GoogleFonts.bebasNeue(
                  fontSize: 52,
                  letterSpacing: 2.5,
                  height: 1.0,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Experience intense, high-stakes bidding against friends or AI managers. Complete with real-time timers, voice announcements, and deep statistical analysis.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 28),

              // Primary CTA Buttons
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AuthScreen(initialIsSignUp: true)),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.background,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 10,
                    shadowColor: AppColors.gold.withOpacity(0.4),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'GET STARTED FREE',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 1.0),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Demo / Guest Button
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AuthScreen(isGuestDirect: true)),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text(
                    'PLAY AS GUEST',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                  ),
                ),
              ),
              const SizedBox(height: 36),

              // Sports Available
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'SUPPORTED SPORTS',
                  style: GoogleFonts.spaceMono(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    letterSpacing: 2.0,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Sport Cards
              _buildSportCard(
                icon: '🏏',
                title: 'IPL Cricket Auction',
                subtitle: 'Full 2025 player pool with stats & retains',
                color: AppColors.gold,
                status: 'ACTIVE NOW',
                isActive: true,
              ),
              const SizedBox(height: 10),
              _buildSportCard(
                icon: '🤼',
                title: 'Pro Kabaddi League',
                subtitle: 'Raiders, defenders & category brackets',
                color: AppColors.coral,
                status: 'COMING SOON',
                isActive: false,
              ),
              const SizedBox(height: 10),
              _buildSportCard(
                icon: '⚽',
                title: 'World Football',
                subtitle: 'Top European clubs & superstar transfers',
                color: AppColors.green,
                status: 'COMING SOON',
                isActive: false,
              ),
              const SizedBox(height: 36),

              // Features Grid
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'KEY FEATURES',
                  style: GoogleFonts.spaceMono(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    letterSpacing: 2.0,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              _buildFeatureItem(
                icon: '⏱️',
                title: 'Live 15s Timer Bidding',
                desc: 'Fast paced real-time bidding with dynamic budget increments and rules.',
              ),
              _buildFeatureItem(
                icon: '🎙️',
                title: 'Native Voice Announcer',
                desc: 'Realistic audio announcements for lot intros, bids, sold and unsold calls.',
              ),
              _buildFeatureItem(
                icon: '🤖',
                title: 'AI Squad Evaluation',
                desc: 'Comprehensive post-auction analysis ranking teams, best XI, and MVP picks.',
              ),
              _buildFeatureItem(
                icon: '📊',
                title: 'Excel / CSV Squad Export',
                desc: 'Export detailed rosters and player statistics directly to your device.',
              ),
              const SizedBox(height: 24),

              // Footer Info Links
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const HowItWorksScreen()),
                      );
                    },
                    child: const Text('How It Works', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                  ),
                  const Text('•', style: TextStyle(color: AppColors.textMuted)),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const RulesScreen()),
                      );
                    },
                    child: const Text('Rules', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                  ),
                  const Text('•', style: TextStyle(color: AppColors.textMuted)),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AboutScreen()),
                      );
                    },
                    child: const Text('About', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSportCard({
    required String icon,
    required String title,
    required String subtitle,
    required Color color,
    required String status,
    required bool isActive,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isActive ? color.withOpacity(0.08) : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? color.withOpacity(0.4) : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.15),
            ),
            child: Center(
              child: Text(icon, style: const TextStyle(fontSize: 22)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isActive ? color.withOpacity(0.15) : Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isActive ? color.withOpacity(0.4) : AppColors.border,
              ),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: isActive ? color : AppColors.textMuted,
                fontSize: 9,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem({
    required String icon,
    required String title,
    required String desc,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
