import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../services/supabase_service.dart';
import 'dashboard_screen.dart';
import 'landing_screen.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _displayNameController = TextEditingController();
  final _teamNameController = TextEditingController();
  String _selectedAvatar = '🦁';
  bool _isLoading = false;

  final List<String> _avatars = [
    '🦁', '🐯', '🦅', '🐺', '🦊', '🐉', '⚡', '🔥', '🏹', '🗡️',
    '💎', '🚀', '🌙', '☄️', '🌊', '🎯', '🛡️', '⚔️', '🔱', '👑'
  ];

  @override
  void initState() {
    super.initState();
    final user = SupabaseService().currentUser;
    if (user != null) {
      final meta = user.userMetadata ?? {};
      final defaultName = (meta['full_name'] ?? meta['name'] ?? user.email?.split('@').first ?? '').toString();
      if (defaultName.isNotEmpty) {
        _displayNameController.text = defaultName;
      }
    }
    _displayNameController.addListener(_onFieldChanged);
    _teamNameController.addListener(_onFieldChanged);
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _displayNameController.removeListener(_onFieldChanged);
    _teamNameController.removeListener(_onFieldChanged);
    _displayNameController.dispose();
    _teamNameController.dispose();
    super.dispose();
  }

  Future<void> _handleSignOut() async {
    await SupabaseService().signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LandingScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _handleSave() async {
    final user = SupabaseService().currentUser;
    if (user == null) return;

    final displayName = _displayNameController.text.trim();
    final teamName = _teamNameController.text.trim();

    if (displayName.isEmpty || teamName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter both your name and team name')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await SupabaseService().upsertProfile(
        id: user.id,
        displayName: displayName,
        teamName: teamName,
        avatarUrl: _selectedAvatar,
      );

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save profile: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textSecondary),
          tooltip: 'Sign Out & Return',
          onPressed: _isLoading ? null : _handleSignOut,
        ),
        title: Text(
          'ONE-TIME SETUP',
          style: GoogleFonts.bebasNeue(letterSpacing: 2.0, color: AppColors.gold, fontSize: 20),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'SETUP YOUR PROFILE',
                    style: GoogleFonts.bebasNeue(
                      fontSize: 34,
                      letterSpacing: 2.0,
                      color: AppColors.gold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Choose an avatar and name your franchise to enter the auction room',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),

                  // Avatar Picker
                  Center(
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.surface,
                        border: Border.all(color: AppColors.gold, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold.withOpacity(0.25),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(_selectedAvatar, style: const TextStyle(fontSize: 44)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: _avatars.map((avatar) {
                      final isSelected = avatar == _selectedAvatar;
                      return InkWell(
                        onTap: () => setState(() => _selectedAvatar = avatar),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.gold.withOpacity(0.2) : AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? AppColors.gold : AppColors.border,
                              width: isSelected ? 1.5 : 1.0,
                            ),
                          ),
                          child: Text(avatar, style: const TextStyle(fontSize: 22)),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 28),

                  // Input Fields
                  TextField(
                    controller: _displayNameController,
                    decoration: const InputDecoration(
                      labelText: 'Your Name / Manager Handle',
                      hintText: 'e.g. Mukesh',
                      prefixIcon: Icon(Icons.badge_outlined, size: 20),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _teamNameController,
                    decoration: const InputDecoration(
                      labelText: 'Team / Franchise Name',
                      hintText: 'e.g. Bangalore Royal Challengers',
                      prefixIcon: Icon(Icons.shield_outlined, size: 20),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Live Preview Card (Mirrors auctionarena.org /setup preview)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.gold.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.gold.withOpacity(0.12),
                            border: Border.all(color: AppColors.gold, width: 2),
                          ),
                          child: Center(
                            child: Text(_selectedAvatar, style: const TextStyle(fontSize: 26)),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _displayNameController.text.trim().isNotEmpty
                                    ? _displayNameController.text.trim()
                                    : 'Your Name',
                                style: GoogleFonts.bebasNeue(
                                  fontSize: 20,
                                  letterSpacing: 1.5,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                _teamNameController.text.trim().isNotEmpty
                                    ? _teamNameController.text.trim()
                                    : 'Your Team Name',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.gold,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Text(
                                '⚡ New to the Arena',
                                style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleSave,
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.background),
                            )
                          : const Text('CONTINUE TO ARENA 🚀'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
