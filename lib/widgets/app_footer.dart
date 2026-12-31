import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/config/auction_modes.dart';
import '../core/theme/app_colors.dart';
import '../screens/info_screens.dart';

/// Shared footer matching web Auction Arena footer screenshot & AppFooter.jsx:
/// Brand + disclaimer, Developed By (Subrata Bala & Mukesh Bala with Instagram/LinkedIn),
/// and full navigation links.
class AppFooter extends StatelessWidget {
  const AppFooter({super.key});

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $url')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = AuctionModes.productionShareOrigin;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.28),
        border: const Border(
          top: BorderSide(color: Color(0x12FFFFFF)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brand + Disclaimer (left-aligned on wide, stacked neatly on mobile)
          RichText(
            textAlign: TextAlign.center,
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
          const SizedBox(height: 6),
          Text(
            '© 2026 Auction Arena. Virtual currency only · Not affiliated with IPL, BCCI, or any franchise.',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),

          // Developed By section (Subrata Bala | Mukesh Bala)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _DeveloperCredit(
                name: 'Subrata Bala',
                instagramUrl: 'https://www.instagram.com/_itz.subrata',
                linkedinUrl:
                    'https://www.linkedin.com/in/subrata-bala-89516b302',
                onOpenUrl: (url) => _openUrl(context, url),
              ),
              Container(
                width: 1,
                height: 44,
                margin: const EdgeInsets.symmetric(horizontal: 22),
                color: Colors.white.withOpacity(0.12),
              ),
              _DeveloperCredit(
                name: 'Mukesh Bala',
                instagramUrl: 'https://www.instagram.com/mm__raj',
                linkedinUrl: 'https://www.linkedin.com/in/mukeshbala143',
                onOpenUrl: (url) => _openUrl(context, url),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Navigation Links matching the web footer screenshot
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 8,
            children: [
              _footerLink(
                label: 'Demo',
                onTap: () => _openUrl(context, '$base/demo'),
              ),
              _footerLink(
                label: 'Guides',
                onTap: () => _openUrl(context, '$base/guides'),
              ),
              _footerLink(
                label: 'Rules',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RulesScreen()),
                ),
              ),
              _footerLink(
                label: 'Help',
                onTap: () => _openUrl(context, '$base/help'),
              ),
              _footerLink(
                label: 'Changelog',
                onTap: () => _openUrl(context, '$base/changelog'),
              ),
              _footerLink(
                label: 'About',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AboutScreen()),
                ),
              ),
              _footerLink(
                label: 'How It Works',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HowItWorksScreen()),
                ),
              ),
              _footerLink(
                label: 'Gallery',
                onTap: () => _openUrl(context, '$base/gallery'),
              ),
              _footerLink(
                label: 'Privacy',
                onTap: () => _openUrl(context, '$base/privacy'),
              ),
              _footerLink(
                label: 'Terms',
                onTap: () => _openUrl(context, '$base/terms'),
              ),
              _footerLink(
                label: 'Contact',
                onTap: () => _openUrl(context, '$base/contact'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _footerLink({required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
        child: Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 11.5,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _DeveloperCredit extends StatelessWidget {
  final String name;
  final String instagramUrl;
  final String linkedinUrl;
  final void Function(String url) onOpenUrl;

  const _DeveloperCredit({
    required this.name,
    required this.instagramUrl,
    required this.linkedinUrl,
    required this.onOpenUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'DEVELOPED BY',
          style: GoogleFonts.dmSans(
            fontSize: 9,
            letterSpacing: 1.4,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          name,
          style: GoogleFonts.dmSans(
            fontSize: 12.5,
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => onOpenUrl(instagramUrl),
              borderRadius: BorderRadius.circular(6),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: SizedBox(
                  width: 17,
                  height: 17,
                  child: CustomPaint(painter: _InstagramIconPainter()),
                ),
              ),
            ),
            const SizedBox(width: 10),
            InkWell(
              onTap: () => onOpenUrl(linkedinUrl),
              borderRadius: BorderRadius.circular(6),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: SizedBox(
                  width: 17,
                  height: 17,
                  child: CustomPaint(painter: _LinkedInIconPainter()),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InstagramIconPainter extends CustomPainter {
  const _InstagramIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = AppColors.textMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final fill = Paint()
      ..color = AppColors.textMuted
      ..style = PaintingStyle.fill;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(1.5, 1.5, size.width - 3, size.height - 3),
      const Radius.circular(4.2),
    );
    canvas.drawRRect(rrect, stroke);
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.21,
      stroke,
    );
    canvas.drawCircle(
      Offset(size.width * 0.72, size.height * 0.28),
      size.width * 0.065,
      fill,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LinkedInIconPainter extends CustomPainter {
  const _LinkedInIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'in',
        style: TextStyle(
          color: AppColors.textMuted,
          fontSize: 15,
          fontWeight: FontWeight.w900,
          height: 1.0,
          letterSpacing: -0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(
        (size.width - textPainter.width) / 2,
        (size.height - textPainter.height) / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
