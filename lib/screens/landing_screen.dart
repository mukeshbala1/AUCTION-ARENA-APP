import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/config/auction_modes.dart';
import '../core/theme/app_colors.dart';
import '../widgets/app_footer.dart';
import 'auth_screen.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _arenasKey = GlobalKey();
  int _openFaq = 0;

  static const List<({String icon, String title, String desc})> _features = [
    (
      icon: '⚡',
      title: 'Server-Side Timer',
      desc: '15s countdown on the server. No desync, no cheating.'
    ),
    (
      icon: '🎙️',
      title: 'Voice Announcer',
      desc: 'Optional voice engine announces bids and sales live.'
    ),
    (
      icon: '🤖',
      title: 'Deterministic Analysis',
      desc: 'v2.0.0 math rankings + Gemini commentary & Best XI.'
    ),
    (
      icon: '📊',
      title: 'PDF & CSV Export',
      desc: 'Download visual A4 squad PDFs with photos or CSV stats.'
    ),
    (
      icon: '🔴',
      title: 'Real-Time Bidding',
      desc: 'Socket.io powered — rival bids appear instantly with a flash.'
    ),
    (
      icon: '🏳️',
      title: 'Overseas Cap Rules',
      desc: 'Configurable cap (4–11 IPL / 4–6 Legends) enforced live.'
    ),
    (
      icon: '↩️',
      title: 'Unsold Round',
      desc: 'Pick up to 5 unsold players per team for re-auction.'
    ),
    (
      icon: '💰',
      title: 'Purse Enforcement',
      desc: 'Smart purse tracking — shows Insufficient Funds instantly.'
    ),
  ];

  static const List<({String num, String title, String desc})> _steps = [
    (
      num: '1',
      title: 'Create a Room (Host)',
      desc:
          'Sign in and tap "Create Room". Choose Normal IPL or IPL Legends, purse, squad limits, and player order.'
    ),
    (
      num: '2',
      title: 'Invite Friends',
      desc:
          'Share the unique 6-character room code or invite link. Friends enter the code to join your private lobby.'
    ),
    (
      num: '3',
      title: 'Mark Ready & Start',
      desc:
          'Once teams pick franchises in the lobby and tap "Ready", the admin starts the auction.'
    ),
    (
      num: '4',
      title: 'Bid to Win',
      desc:
          'Bid using official slabs (+₹25L, +₹50L, or +₹1Cr at ≥₹7Cr). The timer resets to 15s on each accepted bid.'
    ),
    (
      num: '5',
      title: 'Analysis & Export',
      desc:
          'After the unsold re-auction round, view official server squad analysis or export squads as PDF/CSV.'
    ),
  ];

  static const List<({String q, String a})> _faqs = [
    (
      q: 'Is Auction Arena a 100% free cricket auction game?',
      a: 'Yes, Auction Arena is free to play. Create private rooms for Normal IPL (235 active players) or Greatest IPL Players (150 legends), review deterministic squad analysis, and export squads at zero cost. All currency is virtual with no real-money wagering.'
    ),
    (
      q: 'How do I play the IPL auction game online with friends?',
      a: 'Tap "Create Room", choose Normal IPL or IPL Legends, customize your virtual purse (₹50–₹150 Cr, default ₹120 Cr), and share your 6-character room code with friends. They sign in, enter the code, and join the live 15-second bidding room!'
    ),
    (
      q: 'Can web and mobile app users play in the same room?',
      a: 'Yes! Both the web app (auctionarena.org) and the mobile app connect to the exact same live Socket.IO auction server and Supabase database.'
    ),
    (
      q: 'How does the live bidding timer, slabs, and team purse work?',
      a: 'Every accepted bid resets the synchronized 15-second server countdown. Increments follow official slabs: <₹5 Cr (+₹25L only), ₹5–6.99 Cr (+₹25L or +₹50L), and ≥₹7 Cr (+₹25L, +₹50L, or +₹1 Cr). Virtual purse, squad size, and overseas caps are enforced server-side.'
    ),
    (
      q: 'Can I export my cricket auction squads?',
      a: 'Yes! At the end of the auction, open Export to download visual A4-landscape PDF squad cards with player photos or spreadsheet-compatible CSV rosters.'
    ),
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToArenas() {
    final ctx = _arenasKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _openAuth({bool isSignUp = true}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AuthScreen(initialIsSignUp: isSignUp),
      ),
    );
  }

  Future<void> _openDonation() async {
    final uri = Uri.parse(AuctionModes.donationSupportUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open donation link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Ember ambient glow orbs matching web index.css / LandingPage.jsx
          Positioned(
            top: -120,
            left: -100,
            right: -100,
            child: Container(
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.ember.withOpacity(0.18),
                    AppColors.emberDim.withOpacity(0.06),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -140,
            left: -80,
            right: -80,
            child: Container(
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.ember.withOpacity(0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Fixed Glass Top Navbar matching LandingPage.jsx
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundEmber.withOpacity(0.8),
                    border: const Border(
                      bottom: BorderSide(color: Color(0x0DFFFFFF)),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      RichText(
                        text: TextSpan(
                          text: 'AUCTION ',
                          style: GoogleFonts.bebasNeue(
                            color: Colors.white,
                            fontSize: 22,
                            letterSpacing: 3.0,
                          ),
                          children: [
                            TextSpan(
                              text: 'ARENA',
                              style: GoogleFonts.bebasNeue(
                                color: AppColors.ember,
                                fontSize: 22,
                                letterSpacing: 3.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => _openAuth(isSignUp: false),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF05050A),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          minimumSize: const Size(0, 36),
                          shape: const StadiumBorder(),
                          textStyle: GoogleFonts.dmSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Log in'),
                      ),
                    ],
                  ),
                ),

                // Scrollable body
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 36),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Live mode pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.03),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.1),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: AppColors.ember,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'REAL-TIME MULTIPLAYER · UP TO 10 TEAMS · 2 LIVE MODES',
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.dmSans(
                                    color: AppColors.ember,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Hero Headline with Ember->Amber Gradient
                        Text(
                          'Free Cricket Auction Game',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.dmSans(
                            fontSize: 33,
                            fontWeight: FontWeight.w700,
                            height: 1.08,
                            letterSpacing: -0.9,
                            color: Colors.white,
                          ),
                        ),
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [AppColors.ember, AppColors.amber],
                          ).createShader(bounds),
                          child: Text(
                            'Live IPL Bidding Simulator.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.dmSans(
                              fontSize: 31,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                              letterSpacing: -0.8,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          'Host live multiplayer IPL-style bidding wars with friends! Bid across 235 active IPL players or 150 Greatest IPL Players with a ₹120 Crore virtual purse, 15s timer, deterministic squad analysis & PDF/CSV export. 100% free — no real money involved.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.dmSans(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                            height: 1.55,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 26),

                        // White SaaS primary pill CTA (.btn-theme) matching LandingPage.jsx
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: () => _openAuth(isSignUp: true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF05050A),
                              shape: const StadiumBorder(),
                              elevation: 8,
                              shadowColor: Colors.white.withOpacity(0.18),
                              textStyle: GoogleFonts.dmSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            child: const Text('Get started'),
                          ),
                        ),
                        const SizedBox(height: 10),

                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: OutlinedButton(
                            onPressed: _scrollToArenas,
                            style: OutlinedButton.styleFrom(
                              shape: const StadiumBorder(),
                              side: BorderSide(
                                color: Colors.white.withOpacity(0.12),
                              ),
                              backgroundColor: Colors.white.withOpacity(0.025),
                            ),
                            child: const Text('Explore arenas'),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Donate & Support matching LandingPage.jsx
                        InkWell(
                          onTap: _openDonation,
                          borderRadius: BorderRadius.circular(100),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.gold.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(
                                color: AppColors.gold.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('❤️', style: TextStyle(fontSize: 16)),
                                const SizedBox(width: 8),
                                Text(
                                  'DONATE & SUPPORT',
                                  style: GoogleFonts.dmSans(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Donate to help us keep this project alive and bring new updates ❤️',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 36),

                        // THE ARENAS section matching LandingPage.jsx
                        Container(
                          key: _arenasKey,
                          alignment: Alignment.centerLeft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'THE ARENAS',
                                style: GoogleFonts.jetBrainsMono(
                                  color: AppColors.ember,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 2.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Choose Your Auction Mode',
                                style: GoogleFonts.bebasNeue(
                                  fontSize: 32,
                                  letterSpacing: 2.0,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        _buildArenaCard(
                          icon: '🏏',
                          tag: 'IPL CRICKET',
                          title: 'Indian Premier League',
                          desc:
                              '235 active IPL players — capped legends, uncapped gems, overseas stars. ₹120 Crore purse per team.',
                          accent: AppColors.ember,
                          isLive: true,
                          stats: const [
                            ('235', 'Players'),
                            ('₹120Cr', 'Purse'),
                            ('8', 'Overseas Cap'),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildArenaCard(
                          icon: '🏆',
                          tag: 'IPL LEGENDS',
                          title: 'Greatest IPL Players',
                          desc:
                              '150 legendary IPL icons — 80 Indian & 70 overseas greats. 8-team battle with ₹120 Crore purse.',
                          accent: AppColors.legendsGold,
                          isLive: true,
                          stats: const [
                            ('150', 'Players'),
                            ('₹120Cr', 'Purse'),
                            ('8', 'Teams'),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildArenaCard(
                          icon: '⚽',
                          tag: 'WORLD FOOTBALL',
                          title: 'World Football',
                          desc:
                              'Planned future football transfer auction mode (coming soon).',
                          accent: AppColors.emerald,
                          isLive: false,
                          stats: const [
                            ('TBD', 'Players'),
                            ('Coming', 'Soon'),
                            ('10', 'Positions'),
                          ],
                        ),
                        const SizedBox(height: 40),

                        // FEATURES grid matching LandingPage.jsx FEATS
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KEY FEATURES',
                                style: GoogleFonts.jetBrainsMono(
                                  color: AppColors.gold,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 2.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Built for Intense Bidding',
                                style: GoogleFonts.bebasNeue(
                                  fontSize: 30,
                                  letterSpacing: 1.8,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _features.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            childAspectRatio: 1.32,
                          ),
                          itemBuilder: (_, i) {
                            final f = _features[i];
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceCard,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(f.icon, style: const TextStyle(fontSize: 20)),
                                  const SizedBox(height: 6),
                                  Text(
                                    f.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    f.desc,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      color: AppColors.textSecondary,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 40),

                        // HOW IT WORKS (5 Steps) matching LandingPage.jsx
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'HOW IT WORKS',
                            style: GoogleFonts.jetBrainsMono(
                              color: AppColors.ember,
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ..._steps.map(
                          (step) => Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceCard,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: AppColors.ember.withOpacity(0.14),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.ember.withOpacity(0.45),
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    step.num,
                                    style: GoogleFonts.jetBrainsMono(
                                      color: AppColors.ember,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        step.title,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        step.desc,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.textSecondary,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),

                        // FAQ Accordion matching LandingPage.jsx
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'FREQUENTLY ASKED QUESTIONS',
                            style: GoogleFonts.jetBrainsMono(
                              color: AppColors.gold,
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(_faqs.length, (i) {
                          final faq = _faqs[i];
                          final isOpen = _openFaq == i;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceCard,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isOpen
                                    ? AppColors.ember.withOpacity(0.4)
                                    : AppColors.border,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () =>
                                  setState(() => _openFaq = isOpen ? -1 : i),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            faq.q,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          isOpen
                                              ? Icons.remove_rounded
                                              : Icons.add_rounded,
                                          size: 18,
                                          color: isOpen
                                              ? AppColors.ember
                                              : AppColors.textMuted,
                                        ),
                                      ],
                                    ),
                                    if (isOpen) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        faq.a,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.textSecondary,
                                          height: 1.45,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 28),

                        const AppFooter(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArenaCard({
    required String icon,
    required String tag,
    required String title,
    required String desc,
    required Color accent,
    required bool isLive,
    required List<(String, String)> stats,
  }) {
    return InkWell(
      onTap: isLive ? () => _openAuth(isSignUp: true) : null,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [accent.withOpacity(0.11), AppColors.surfaceCard],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isLive ? accent.withOpacity(0.38) : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(icon, style: const TextStyle(fontSize: 28)),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tag,
                          style: GoogleFonts.jetBrainsMono(
                            color: accent,
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        Text(
                          title,
                          style: GoogleFonts.bebasNeue(
                            fontSize: 24,
                            letterSpacing: 1.2,
                            color: Colors.white,
                            height: 1.05,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isLive
                        ? accent.withOpacity(0.16)
                        : Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isLive ? accent.withOpacity(0.5) : AppColors.border,
                    ),
                  ),
                  child: Text(
                    isLive ? 'LIVE' : 'COMING SOON',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 8.5,
                      fontWeight: FontWeight.bold,
                      color: isLive ? accent : AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              desc,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: stats
                  .map(
                    (s) => Expanded(
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.28),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.$1,
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              s.$2,
                              style: const TextStyle(
                                fontSize: 9,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
